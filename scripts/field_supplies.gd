extends RefCounted
## 每支军队以当前人数可用的口粮天数记账。两军会合按人数加权，拆分不改变每人份额。
## 行军前按出发地取粮，海上只能吃随军口粮。预览和每日结算都按同一顺序计算。
const RATIONS := 90.0
const STARVATION := 0.003
const HUNGER_PENALTY := -10


static func enabled(w: World) -> bool:
	return w.rules.get("supplies", "off") == "on"


static func stock(a: Dictionary) -> float:
	return clampf(float(a.get("rations", RATIONS)), 0.0, RATIONS)


## 当地粮食已计入建筑、农耕技艺、沿海渔获与市集。先保留居民的口粮，额外看季节和交通。
static func district(w: World, c: Dictionary, day: int) -> Dictionary:
	var food := w.land.food(c)
	var road := int(c.trade.get("road", 0))
	var amount := 5.0 * float(food[0]) + 7.0 * maxf(0.0, food[0] - food[1])
	amount += 12.0 * float(c.prosper) + 140.0 * road
	amount *= Land.control_rate(float(c.control))
	var season := int(GameDate.from_day(day)[1]) % 12 / 3
	var local: String = Land.terrain(c).name
	var area: String = w.atlas.sheets[int(c.get("sheet", 0))].id
	match area:
		"steppe":
			var pasture := w.steppe.yield_at(c.id, season)
			amount = amount * (0.62 if season == 0 else 0.85) + 55.0 * pasture
			local = Pastures.SEASONS[season] + "牧场"
			var camp: Dictionary = w.steppe.s.camps.get(c.holder, {})
			if camp.get("at", "") == c.id and c.occupier == "":
				amount += minf(400.0, float(camp.stock) * 3.0 + float(camp.hay) * 6.0)
				local += "与营地"
		"persia":
			if c.terrain == "farmland":
				local = "灌溉农田"
				amount *= 1.15
			elif season == 2:
				local = "暑季驿路"
				amount *= 0.78
			amount += 110.0 * road
		"orient":
			if c.terrain == "farmland":
				local = "粮运"
				amount += 80.0 * (1 + road)
			elif c.coastal:
				local = "海港"
				amount += 120.0
		"west":
			if c.coastal:
				local = "沿海渔获"
				amount += 180.0
			elif season == 0:
				local = "冬储"
				amount *= 0.83
	if day < int(c.get("raid_until", 0)):
		amount *= 0.6
		local += "受劫"
	if w.warfare.sieges.has(c.id):
		amount *= 0.7
		local += "围城"
	return {"name":local, "cap":maxi(1, roundi(amount))}


static func at_sea(a: Dictionary) -> bool:
	return not a.path.is_empty() and a.sea and int(a.gather) == 0 and int(a.battle) == -1


## 同一地点的各方部队共用当地供应量。仅友方控制的地方能补充随军储备。
static func load_at(w: World, omit := -1) -> Dictionary:
	var demand := {}
	for a in w.warfare.armies.values():
		if a.id != omit and not at_sea(a):
			demand[a.loc] = float(demand.get(a.loc, 0.0)) + w.warfare.soldiers(a)
	return demand


static func access(w: World, a: Dictionary, c: Dictionary) -> int:
	var host := w.warfare.controller(c)
	if w.warfare.friendly(a.owner, host):
		return 1
	return -1 if w.warfare.hostile(a.owner, host) else 0


static func rate(total: float, ceiling: int, relation: int) -> float:
	if total > ceiling:
		return -minf(1.0, 0.25 + (total - ceiling) / maxf(total, 1.0))
	if relation == 1:
		return 1.5
	return -0.4 if relation == -1 else -0.15


static func condition(w: World, a: Dictionary) -> Dictionary:
	if at_sea(a):
		return {"name":"海上", "cap":0, "rate":-1.0}
	var c: Dictionary = w.by_id[a.loc]
	var data := district(w, c, w.today)
	data.rate = rate(load_at(w).get(a.loc, 0.0), data.cap, access(w, a, c))
	return data


## 在日初统一计算总人数，避免分两支军队原地驻扎就凭空多领一份。
static func daily(w: World, day: int, events: Array) -> void:
	if not enabled(w) or w.warfare.armies.is_empty():
		return
	var demand := load_at(w)
	var caps := {}
	for a in w.warfare.armies.values():
		if int(a.gather) > 0 or int(a.battle) >= 0:
			continue
		var change := -1.0
		if not at_sea(a):
			var c: Dictionary = w.by_id[a.loc]
			if not caps.has(c.id):
				caps[c.id] = district(w, c, day).cap
			change = rate(demand[c.id], caps[c.id], access(w, a, c))
		var left := stock(a) + change
		a.rations = clampf(left, 0.0, RATIONS)
		if left < 0.0:
			w.warfare._lose(a, w.warfare.soldiers(a) * STARVATION)
			if w.warfare.soldiers(a) < 1.0:
				events.append({"type":"army_lost", "cause":"famine", "owner":a.owner, "loc":a.loc, "day":day})
				w.warfare._destroy(a)


## 路上兵力、费用和粮草都按当前局势预测。未知的战斗、围城事件、每月补员与友军改道不作假设。
static func forecast(w: World, a: Dictionary, path: Array, leg: float) -> Dictionary:
	var men := w.warfare.soldiers(a)
	var start := men
	var reserve := stock(a)
	var use := enabled(w)
	var demand := load_at(w, int(a.id)) if use else {}
	var day := w.today + int(a.gather)
	var place: String = a.loc
	var days := 0
	var ships := 0
	var cost := 0.0
	var famine := ""
	var pinch := ""
	var excess := 0
	for i in path.size():
		var step: Array = path[i]
		var duration := maxi(1, ceili(float(step[1]) - (leg if i == 0 else 0.0)))
		if step[2]:
			ships += 1
		days += duration
		if men < 1.0:
			continue
		var source: Dictionary = w.by_id[place]
		var target: Dictionary = w.by_id[step[0]]
		var charge: bool = step[2] and (i != 0 or leg == 0.0)
		if use:
			var area := access(w, a, source)
			var others := float(demand.get(place, 0.0))
			var cap := 0
			var next_month := 0
			for j in duration:
				day += 1
				if not step[2] and day >= next_month:
					var date := GameDate.from_day(day)
					next_month = day + GameDate.MONTH_DAYS[int(date[1]) - 1] - int(date[2]) + 1
					cap = district(w, source, day).cap
				var delta := -1.0 if step[2] else rate(others + men, cap, area)
				if not step[2] and ceili(others + men) - cap > excess:
					excess = ceili(others + men) - cap
					pinch = place
				if reserve + delta < 0.0:
					men *= 1.0 - STARVATION
					if famine == "":
						famine = target.id if step[2] else place
				reserve = clampf(reserve + delta, 0.0, RATIONS)
				if j == 0 and charge and men >= 1.0:
					cost += men / 100.0 * War.SHIP_GOLD
		elif charge:
			cost += men / 100.0 * War.SHIP_GOLD
		men -= w.warfare.crossing_loss(a, source, target, men)
		if men < 1.0:
			men = 0.0
		place = target.id
	return {"path":path, "leg":leg, "days":days, "ships":ships, "fare":cost, "loss":start - men,
			"stock":reserve, "famine":famine, "pinch":pinch, "excess":excess}
