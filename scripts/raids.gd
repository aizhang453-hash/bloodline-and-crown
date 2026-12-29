class_name Raids
extends RefCounted
## 第 20 块。劫掠军沿用军队的行军、交战和伤亡。只有受袭方能拦截，不创建战争。
## 领地按郡算，载量、收益、搜掠天数是本作的数值。冷却按出发国和郡分别记。
const YEARS := 5
const MEN_PER_LOOT := 25
var w: World
var recent := {}  # 郡 -> {劫掠方国家: 到期日}


func _init(world: World) -> void:
	w = world


func eligible(p: Person) -> bool:
	return p.realm != "" and w.realms.has(p.realm) and (w.government(p) == "tribal" or p.faith() == "norse")


func ships(p: Person) -> bool:
	return w.cultures.knows(p.culture, "longship")


func problem(p: Person) -> String:
	if not eligible(p):
		return "须为独立的部落首领或信奉北欧旧神的领主"
	if not p.adult(w.today):
		return "还不满 16 岁"
	if w.warfare.is_at_war(p.id):
		return "先打完眼下的仗"
	return w.warfare.can_raise(p)


func muster(p: Person, day: int) -> Dictionary:
	var why := problem(p)
	if why != "":
		return {"ok": false, "text": why}
	var result := w.warfare.raise(p, day)
	if result.ok:
		var a := w.warfare.army_of(p.id)
		a.raid = {"goal": "", "victim": "", "days": 0, "need": 0, "loot": 0, "foes": [], "sea": ships(p)}
		result.text = "召集了 %d 人，最多可带 %d 份战利品" % [int(w.warfare.soldiers(a)), capacity(a)]
	return result


func capacity(a: Dictionary) -> int:
	return maxi(1, int(w.warfare.soldiers(a) / MEN_PER_LOOT))


func loot(c: Dictionary) -> int:
	var n := 4 + int(c.prosper / 2.0)
	for place in c.places:
		n += int(place.size / 80.0)
		if place.kind == "abbey":
			n += 5
		for d in place.districts:
			if d.id in ["market", "church", "port"]:
				n += 2 + int(d.lv)
	return n


func until(rid: String, loc: String) -> int:
	return int(recent.get(loc, {}).get(rid, 0))


func home(p: Person, c: Dictionary) -> bool:
	return p.realm == c.holder and c.occupier == "" and w.warfare.party(c) == p.id


## 不把同一方五年的禁抢期变成全世界停战，也不让路过的军队自动搜掠。
func barred(p: Person, c: Dictionary, allies: Array) -> String:
	var wf := w.warfare
	if c.holder == p.realm:
		return "这是自己的地"
	if allies.has(c.holder):
		return "不能劫掠盟友"
	if wf.truce_until(p.realm, c.holder) > w.today:
		return "两国正在停战"
	if c.occupier != "" or wf.party(c) != w.ruler(c.holder).id or wf.sieges.has(c.id):
		return "这里正有战事"
	var left := until(p.realm, c.id) - w.today
	if left > 0:
		return "刚劫掠过，还要等 %d 天" % left
	return ""


func target_problem(a: Dictionary, c: Dictionary) -> String:
	var p: Person = w.people[a.owner]
	var r: Dictionary = a.raid
	if int(r.need) > 0:
		return "搜掠期间不能离开"
	if home(p, c):
		return ""
	if not eligible(p) or not p.adult(w.today) or p.prisoner_of != "" or w.warfare.is_at_war(p.id):
		return "先带队回国"
	if int(r.loot) >= capacity(a):
		return "已满载，请先回国"
	var why := barred(p, c, w.allies(p.realm))
	if why != "":
		return why
	if r.sea and not ships(p):
		return "已失去长船技术，先回国"
	if not r.sea and not borders(p, c):
		return "只能陆行至邻地，出海需要长船"
	return ""


func borders(p: Person, c: Dictionary) -> bool:
	for id in c.neighbors:
		if home(p, w.by_id[id]):
			return true
	return false


func preview(a: Dictionary, c: Dictionary) -> Array:
	var p: Person = w.people[a.owner]
	var why := target_problem(a, c)
	if why != "":
		return [why]
	var plan := w.warfare.march_plan(a, c.id)
	if plan.is_empty():
		return ["没有可走的路"]
	var trip := "行军 %d 天，余下船费约 %.2f 金币" % [plan.days, plan.fare]
	var stock := []
	if Warfare.Supply.enabled(w):
		stock.append("粮草 %.1f 天，预计抵达剩 %.1f 天" % [Warfare.Supply.stock(a), plan.stock])
		if plan.famine != "":
			stock.append("往%s途中可能断粮" % w.by_id[plan.famine].name)
		stock.append("预计行军损耗 %d 人，不计战斗" % roundi(plan.loss))
	if home(p, c):
		return ["回到本国，交回战利品", trip] + stock
	var total: float = plan.fare + plan.ships * w.warfare.embark_fee(a)
	return ["可带走 %d 份，守军 %d 人" % [mini(loot(c), capacity(a) - int(a.raid.loot)), int(c.garrison)],
			"行军 %d 天，搜掠 %d 天" % [plan.days, duration(c)], "原路往返还需船费约 %.2f 金币" % total] + stock


func duration(c: Dictionary) -> int:
	return 9 + 3 * w.warfare.fort(c)


func set_goal(a: Dictionary, c: Dictionary) -> void:
	var r: Dictionary = a.raid
	r.goal = c.id
	r.victim = "" if home(w.people[a.owner], c) else c.holder
	r.days = 0
	r.need = 0


func return_home(a: Dictionary) -> Dictionary:
	var p: Person = w.people[a.owner]
	var wf := w.warfare
	if int(a.raid.need) > 0:
		return {"ok": false, "text": "搜掠期间不能离开"}
	var dist: Dictionary = wf._dijkstra(a.loc, not a.raid.sea)[0]
	var best := ""
	var nearest := INF
	for c in w.counties_of(p.realm):
		if home(p, c) and dist.get(c.id, INF) < nearest:
			best = c.id
			nearest = dist[c.id]
	if best == "":
		return {"ok": false, "text": "暂时没有能回去的领地"}
	return wf.order_move(a, best)


func threat(pid: String) -> Dictionary:
	var p: Person = w.people.get(pid)
	if p != null and p.realm != "":
		for a in w.warfare.armies.values():
			if a.has("raid") and a.raid.foes.has(p.realm) and int(a.retreat) == 0:
				return a
	return {}


func enemies(a: Dictionary, b: Dictionary) -> bool:
	return a.has("raid") and a.raid.foes.has(w.people[b.owner].realm)


func _event(a: Dictionary, kind: String, day: int, value := 0) -> Dictionary:
	return {"type": "raid", "stage": kind, "owner": a.owner, "loc": a.loc, "day": day,
			"realm": w.by_id[a.loc].holder, "value": value, "men": int(w.warfare.soldiers(a))}


## 只在战斗结束、行军到站后检查载量，溃退中的士兵可能还会归队。
func trim_load(a: Dictionary, day: int, events: Array) -> void:
	var lost := int(a.raid.loot) - capacity(a)
	if lost > 0:
		a.raid.loot = int(a.raid.loot) - lost
		events.append(_event(a, "drop", day, lost))


## 先行军，后落地。抵达本土当日结算，敌国则先通知守军并检查拦截，最后才走搜掠进度。
func arrive(a: Dictionary, day: int, events: Array) -> void:
	if int(a.battle) != -1 or int(a.retreat) > 0 or int(a.gather) > 0:
		return
	var p: Person = w.people[a.owner]
	var r: Dictionary = a.raid
	var c: Dictionary = w.by_id[a.loc]
	if p.realm == "" or not w.realms.has(p.realm):
		a.erase("raid")
		a.path = []
		return
	if int(r.loot) > 0:
		trim_load(a, day, events)
	if home(p, c):
		if int(r.loot) > 0:
			var value := int(r.loot)
			p.gold += value
			p.prestige += value
			events.append(_event(a, "home", day, value))
			r.loot = 0
		r.foes.clear()
		if r.goal == c.id or (a.path.is_empty() and r.victim == ""):
			r.goal = ""
			r.victim = ""
			r.need = 0
			if a.owner != w.player or not eligible(p) or w.warfare.is_at_war(p.id):
				a.erase("raid")
			else:
				r.sea = ships(p)
			return
	# 先处理途中签订的停战和同盟，防止同郡的两军在取消搜掠前又交战。
	if not r.foes.is_empty():
		var allies := w.allies(p.realm)
		for rid in r.foes.duplicate():
			if not w.realms.has(rid) or p.realm == rid or allies.has(rid) or w.warfare.truce_until(p.realm, rid) > day:
				r.foes.erase(rid)
		if int(r.need) > 0:
			if c.holder != r.victim or r.goal != c.id or not eligible(p) or w.warfare.is_at_war(p.id) \
					or p.prisoner_of != "" or not p.adult(day) or barred(p, c, allies) != "" or (r.sea and not ships(p)):
				_cancel(a, day, events)
			return
	if not a.path.is_empty() or r.goal != c.id or r.victim == "":
		return
	if r.victim != c.holder or target_problem(a, c) != "":
		_cancel(a, day, events)
		return
	if not r.foes.has(c.holder):
		r.foes.append(c.holder)
	r.need = duration(c)
	events.append(_event(a, "start", day))
	_defend(a, day)


func _cancel(a: Dictionary, day: int, events: Array) -> void:
	a.raid.need = 0
	a.raid.days = 0
	a.raid.goal = ""
	a.raid.victim = ""
	events.append(_event(a, "cancel", day))
	return_home(a)


func progress(a: Dictionary, day: int, events: Array) -> void:
	var r: Dictionary = a.raid
	if int(a.battle) != -1 or int(a.retreat) > 0 or not a.path.is_empty():
		return
	if int(r.need) <= 0:
		if a.owner != w.player and int(a.gather) == 0 and not home(w.people[a.owner], w.by_id[a.loc]):
			return_home(a)
		return
	var p: Person = w.people[a.owner]
	var c: Dictionary = w.by_id[a.loc]
	r.days = int(r.days) + 1
	if r.days < r.need:
		return
	var take := mini(loot(c), capacity(a) - int(r.loot))
	if take <= 0:
		_cancel(a, day, events)
		return
	r.loot = int(r.loot) + take
	r.need = 0
	r.goal = ""
	r.victim = ""
	if not recent.has(c.id):
		recent[c.id] = {}
	recent[c.id][p.realm] = day + YEARS * GameDate.YEAR_DAYS
	c.raid_until = recent[c.id][p.realm]
	c.control = maxf(0.0, c.control - 5.0)
	c.prosper_xp = maxf(0.0, c.prosper_xp - 3.0)
	w.land.refresh(c)
	w.ruler(c.holder).remember(p.id, "劫掠领地", -15, day + 10 * GameDate.YEAR_DAYS)
	w.frontier.raid(p.realm, c.id, day)
	events.append(_event(a, "taken", day, take))
	if a.owner != w.player:
		return_home(a)


## 先转交战利品，后处理歼灭、退兵和将领伤亡。
func defeated(a: Dictionary, winner: String, day: int, events: Array) -> void:
	var value := int(a.raid.loot)
	if value > 0 and w.people.has(winner):
		w.people[winner].gold += value
		var e := _event(a, "recover", day, value)
		e.winner = winner
		events.append(e)
	a.erase("raid")


func _defend(a: Dictionary, day: int) -> void:
	var wf := w.warfare
	var p := w.ruler(w.by_id[a.loc].holder)
	if p.id == w.player or wf.is_at_war(p.id) or wf.strength(p) < wf.might(a) * 0.85:
		return
	var guard := wf.army_of(p.id)
	if guard.is_empty():
		if not wf.raise(p, day).ok:
			return
		guard = wf.army_of(p.id)
	if not guard.has("raid"):
		wf.order_move(guard, a.loc)


func monthly(day: int) -> void:
	for loc in recent.keys():
		for rid in recent[loc].keys():
			if int(recent[loc][rid]) <= day:
				recent[loc].erase(rid)
		if recent[loc].is_empty():
			recent.erase(loc)
	# 各国轮流找机会，不消耗人物生死和战斗用的随机数。
	var month := w._month_index(day)
	for rid in w.realm_order:
		var p := w.ruler(rid)
		if p.id == w.player or not eligible(p) or p.gold < 4.0 or p.levy_ratio < 0.75:
			continue
		var interval := 72 if ships(p) else 144
		if (month + absi(hash(rid)) + w.name_seed) % interval != 0:
			continue
		if problem(p) == "" and threat(p.id).is_empty():
			_expedition(p, day)


func _expedition(p: Person, day: int) -> void:
	var wf := w.warfare
	var start := wf.rally_point(p)
	var sea := ships(p)
	var strength := wf.strength(p)
	var men := wf.headcount(p)
	var friends := w.allies(p.realm)
	var dist: Dictionary = wf._dijkstra(start, not sea)[0]  # 无长船的路网只含陆路
	var best := ""
	var gain := 0.0
	var opponents := {}
	for c in w.counties:
		if dist.get(c.id, INF) > 16.0 or (not sea and not borders(p, c)) or barred(p, c, friends) != "":
			continue
		if not opponents.has(c.holder):
			opponents[c.holder] = wf.strength(w.ruler(c.holder))
		if opponents[c.holder] > strength * 1.2 and not wf.is_at_war(w.ruler(c.holder).id):
			continue
		var fee := 0.0
		for leg in wf.route(start, c.id, not sea):
			if leg[2]:
				fee += men / 100.0 * War.SHIP_GOLD * 2.0
		var net := float(mini(loot(c), maxi(1, men / MEN_PER_LOOT))) - fee - float(dist[c.id]) * 0.2
		if net > gain and fee <= p.gold:
			gain = net
			best = c.id
	if best != "" and muster(p, day).ok:
		var a := wf.army_of(p.id)
		if not wf.order_move(a, best).ok:
			wf.disband(a)
