class_name GreatHall
extends RefCounted
## 第 21 块。厅堂和朝会属于领地，工单和宝物属于个人。
const YEAR := GameDate.YEAR_DAYS
const FEES := [35, 100, 125]
const AMENITIES := ["衣饰", "膳食", "住处", "侍从"]
const LEVELS := ["从简", "齐备", "讲究", "华贵", "盛大"]
const PRICES := [0.0, 0.15, 0.4, 0.75, 1.2]
const TITLES := {"raid": "劫后重建", "watch": "添置哨岗", "market": "修缮集市", "school": "收徒传艺", "peace": "乡里纠纷"}
const WORKS := {
	"arm": ["刻纹银臂环", "rings", 30, 180, true],
	"pin": ["银制披风扣", "rings", 35, 210, true],
	"book": ["手抄编年史", "book", 50, 365, false],
	"chair": ["雕花高背椅", "hut", 45, 270, false],
	"cloth": ["羊毛挂毯", "banner", 60, 420, false],
}
const Speech := preload("res://scripts/court_language.gd")
var speech: Speech
var w: World
var halls := {}
var orders := {}
var items := {}
var serial := 0
var off := false


func _init(world: World) -> void:
	w = world
	speech = Speech.new(world)


func independent(p: Person) -> bool:
	return p != null and p.alive and p.realm != "" and w.realms.has(p.realm) and w.ruler(p.realm) == p


func state(p: Person) -> Dictionary:
	if not independent(p):
		return {}
	if not halls.has(p.realm):
		halls[p.realm] = {"levels": [0, 0, 0, 0], "changed": [0, 0, 0, 0], "grandeur": 10.0,
			"next": 0, "cases": [], "held": 0}
	return halls[p.realm]


func limit(p: Person) -> int:
	return 1 if w.government(p) == "tribal" else (2 if w.rank_bonus(p) == 0 else 4)


func bill(p: Person) -> float:
	if off or not halls.has(p.realm):
		return 0.0
	var total := 0.0
	var top := limit(p)
	for n in halls[p.realm].levels:
		total += PRICES[mini(int(n), top)]
	return total


func expected(p: Person) -> int:
	return [10, 30, 50][w.rank_bonus(p)]


func target(p: Person) -> int:
	var value := 10
	for n in state(p).levels:
		value += 5 * mini(int(n), limit(p))
	for a in collection(p):
		if a.place == "display":
			value += int(a.quality) * 2
	return clampi(value + speech.bonus(p), 0, 100)


func favor(p: Person) -> int:
	if off or not halls.has(p.realm):
		return 0
	return clampi(int((halls[p.realm].grandeur - expected(p)) / 5.0), -8, 8)


func opinions() -> void:
	for rid in halls:
		if not w.realms.has(rid):
			continue
		var king := w.ruler(rid)
		var v := favor(king)
		if v != 0:
			for q in w.vassals_of(king):
				w.council._add_opinion(q, king, "宫廷气派", v)


func absent(p: Person) -> String:
	if w.memory != null and w.memory.health.protected_at_home(p):
		return "正在闭门暂避，可在疫病页提前结束"
	if not p.alive or not p.adult(w.today):
		return "须由成年领主主持"
	if p.prisoner_of != "":
		return "正在囚禁中"
	if not p.journey.is_empty() or not w.activities.current(p).is_empty():
		return "正在参加活动或旅行"
	if w.warfare._commanding(p.id):
		return "正在领兵"
	return ""


func adjust_problem(p: Person, i: int, n: int) -> String:
	if not independent(p) or i < 0 or i >= 4:
		return "只有独立领主能安排排场"
	if n < 0 or n > limit(p):
		return "部落最多二档" if w.government(p) == "tribal" else "建国后才能提高排场"
	var h := state(p)
	if int(h.levels[i]) == n:
		return "已是这一档"
	if int(h.changed[i]) + YEAR > w.today:
		return "%s 后才能再改" % GameDate.text(int(h.changed[i]) + YEAR)
	if n > int(h.levels[i]) and p.gold < 0:
		return "还清债再增加排场"
	return absent(p)


func adjust(p: Person, i: int, n: int) -> Dictionary:
	var why := adjust_problem(p, i, n)
	if why != "":
		return fail(why)
	var h := state(p)
	h.levels[i] = n
	h.changed[i] = w.today
	return success("%s改为%s，排场每月 %.2f 金币" % [AMENITIES[i], LEVELS[n], bill(p)])


static func fail(why: String) -> Dictionary:
	return {"ok": false, "text": why}


static func success(msg: String) -> Dictionary:
	return {"ok": true, "text": msg}


func problem(p: Person) -> String:
	if off or not independent(p):
		return "独立后才能开设大厅"
	var h := state(p)
	if not h.cases.is_empty():
		return "先听完这次的请愿"
	if w.today < int(h.next):
		return "下次朝会在" + GameDate.text(int(h.next))
	if absent(p) != "":
		return absent(p)
	if p.prestige < FEES[w.rank_bonus(p)]:
		return "威望不足，现有 %d，需要 %d" % [int(p.prestige), FEES[w.rank_bonus(p)]]
	return ""


func _petitioner(p: Person, c: Dictionary) -> String:
	if c.lord != p.id and w.living.has(c.lord) and absent(w.living[c.lord]) == "":
		return c.lord
	for q in w.household.at_court(p):
		if q != p and q.hostage_of == "" and absent(q) == "":
			return q.id
	for q in w.vassals_of(p):
		if absent(q) == "":
			return q.id
	return ""  # 没有代为陈情的廷臣时由当地居民出面


func hold(p: Person) -> Dictionary:
	var why := problem(p)
	if why != "":
		return fail(why)
	var h := state(p)
	var land := w.counties_of(p.realm).filter(func(c: Dictionary) -> bool: return c.occupier == "")
	if land.is_empty():
		return fail("领地都被占领了")
	land.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.control < b.control)
	var types := ["watch", "market", "school", "peace"]
	var raided := land.filter(func(c: Dictionary) -> bool: return int(c.get("raid_until", 0)) > w.today)
	var rank := w.rank_bonus(p)
	var count := 1 if rank == 0 else 3
	for i in count:
		var c: Dictionary = land[(int(h.held) + i) % land.size()]
		var kind: String = types[(int(h.held) + i) % types.size()]
		if i == 0 and not raided.is_empty():
			c = raided[0]
			kind = "raid"
		h.cases.append({"kind": kind, "county": c.id, "lord": c.lord, "speaker": _petitioner(p, c),
			"id": "%s/%d/%d" % [p.realm, w.today, i]})
	p.prestige -= FEES[rank]
	h.next = w.today + YEAR * 5
	h.held += 1
	h.grandeur = minf(100.0, h.grandeur + (2 if rank == 0 else 6))
	w.council.refresh_opinions()
	return success("朝会开始，共 %d 件请愿" % count)


func valid(p: Person, petition: Dictionary) -> bool:
	var c: Dictionary = w.by_id.get(petition.county, {})
	if c.is_empty() or c.holder != p.realm or c.lord != petition.lord or c.occupier != "":
		return false
	if petition.kind == "raid" and int(c.get("raid_until", 0)) <= w.today:
		return false
	var q: Person = w.living.get(petition.speaker)
	return petition.speaker == "" or (q != null and q != p and q.prisoner_of == "" and (q.liege_realm == p.realm or q.court == "r:" + p.realm or w.household.at_court(p).has(q)))


func audience(p: Person) -> Dictionary:
	if not independent(p):
		return {}
	var h := state(p)
	while not h.cases.is_empty():
		if valid(p, h.cases[0]):
			return h.cases[0]
		h.cases.pop_front()
	return {}


func options(p: Person, petition: Dictionary) -> Array:
	var price := maxi(6, 18 - favor(p))
	var c: Dictionary = w.by_id[petition.county]
	var guard := clampi(ceili(w.warfare.max_garrison(c) - c.garrison), 0, 50)
	var action: Array = {
		"raid": ["拨款重建", "掌控 +12，民心 +10"],
		"watch": ["修建哨岗", "掌控 +10" + ("，补充 %d 名守军" % guard if guard > 0 else "，守军已满")],
		"market": ["重铺集市", "繁荣 +1，民心 +5"],
		"school": ["资助学徒", "繁荣 +1，威望 +10"],
		"peace": ["出资和解", "掌控 +5，民心 +10"],
	}[petition.kind]
	var has_speaker: bool = petition.speaker != ""
	return [[action[0], "%d 金币，%s%s" % [price, action[1], "，陈情人好感 +10" if has_speaker else ""], price],
		["减免当地赋税", "两年内当地税款减半，民心 +15" + ("，陈情人好感 +5" if has_speaker else ""), 0],
		["驳回请愿", "民心 -5" + ("，陈情人好感 -10" if has_speaker else ""), 0]]


func decide(p: Person, id: String, choice: int) -> Dictionary:
	var a := audience(p)
	if a.is_empty() or a.id != id or choice < 0 or choice > 2:
		return fail("这件请愿已撤下")
	if absent(p) != "":
		return fail(absent(p))
	var opt: Array = options(p, a)[choice]
	if opt[2] > 0 and p.gold < opt[2]:
		return fail("国库不足")
	var c: Dictionary = w.by_id[a.county]
	var bonus := 0
	if choice == 0:
		p.gold -= opt[2]
		match a.kind:
			"watch":
				c.control = minf(100.0, c.control + 10)
				c.garrison = maxf(c.garrison, minf(w.warfare.max_garrison(c), c.garrison + 50))
			"raid":
				c.control = minf(100.0, c.control + 12)
				bonus = 10
			"market", "school":
				c.prosper = minf(100.0, c.prosper + 1)
				if a.kind == "school":
					p.prestige += 10
				else:
					bonus = 5
			"peace":
				c.control = minf(100.0, c.control + 5)
				bonus = 10
	elif choice == 1:
		c.relief_until = maxi(int(c.relief_until), w.today + 2 * YEAR)
		bonus = 15
	else:
		bonus = -5
	if bonus != 0:
		c.mood_bonus = (c.mood_bonus if c.mood_until > w.today else 0.0) + bonus
		c.mood_until = maxi(int(c.mood_until), w.today + 2 * YEAR)
	if a.speaker != "":
		w.people[a.speaker].remember(p.id, TITLES[a.kind], [10, 5, -10][choice], w.today + 5 * YEAR)
	w.land.refresh(c)
	state(p).cases.pop_front()
	return success("%s的裁决已传达，%s" % [c.name, opt[0]])


func collection(p: Person) -> Array:
	return items.values().filter(func(a: Dictionary) -> bool: return a.owner == p.id)


func worn(p: Person) -> float:
	if not off:
		for a in items.values():
			if a.owner == p.id and a.place == "wear":
				return 0.05 * int(a.quality)
	return 0.0


func makers(p: Person) -> Array:
	var list := w.household.at_court(p)
	for seat in Councils.SEATS:
		var q := w.council.member(p, seat)
		if q != null and not list.has(q):
			list.append(q)
	return list.filter(func(q: Person) -> bool: return q != p and q.hostage_of == "" and absent(q) == "" and not busy(q))


func busy(q: Person) -> bool:
	for job in orders.values():
		if job.maker == q.id:
			return true
	return false


func craft(q: Person) -> int:
	return clampi(1 + int((q.skill("learning", w.today) + q.skill("stewardship", w.today)) / 10), 1, 4)


func quote(q: Person, kind: String) -> Array:
	var lv := craft(q)
	return [int(WORKS[kind][2]) + 5 * (lv - 1), int(WORKS[kind][3]) - (lv - 1) * 20, lv]


func commission(p: Person, q: Person, kind: String) -> Dictionary:
	if not independent(p) or absent(p) != "" or not WORKS.has(kind) or not makers(p).has(q):
		return fail("工匠或领主不在厅中")
	if orders.has(p.id):
		return fail("上一件委托还没完成")
	var offer := quote(q, kind)
	if p.gold < offer[0]:
		return fail("国库不足")
	p.gold -= offer[0]
	orders[p.id] = {"realm": p.realm, "maker": q.id, "kind": kind, "quality": offer[2],
		"paid": offer[0], "due": w.today + offer[1]}
	return success("%s接下了委托，约 %d 天完工" % [q.name, offer[1]])


func space(p: Person) -> int:
	return 1 + 2 * w.rank_bonus(p) if independent(p) else 0


func place(p: Person, id: String) -> Dictionary:
	var a: Dictionary = items.get(id, {})
	if a.is_empty() or a.owner != p.id or not p.alive:
		return fail("没有这件宝物")
	if a.place != "":
		a.place = ""
		return success("已收入箱中")
	var wear: bool = WORKS[a.kind][4]
	var slot := "wear" if wear else "display"
	var used := collection(p).filter(func(x: Dictionary) -> bool: return x.place == slot).size()
	if used >= (1 if wear else space(p)):
		return fail("只能佩戴一件饰物" if wear else "没有空的陈列位")
	a.place = slot
	return success("已佩戴" if wear else "已陈列在大厅中")


static func repair_cost(a: Dictionary) -> int:
	return ceili((60 - int(a.life)) * 0.5)


func repair(p: Person, id: String) -> Dictionary:
	var a: Dictionary = items.get(id, {})
	if a.is_empty() or a.owner != p.id or not p.alive:
		return fail("没有这件宝物")
	var price := repair_cost(a)
	if price <= 0 or p.gold < price:
		return fail("完好无损" if price <= 0 else "国库不足")
	p.gold -= price
	a.life = 60
	a.wear_day = w.today + YEAR
	return success("已经修复，花了 %d 金币" % price)


func _transfer(a: Dictionary, q: Person) -> void:
	a.place = ""
	a.owner = q.id
	a.history.append(q.id)


func give(p: Person, id: String, q: Person) -> Dictionary:
	var a: Dictionary = items.get(id, {})
	if a.is_empty() or a.owner != p.id or q == null or q == p or not q.alive or not p.alive or q.prisoner_of != "":
		return fail("现在无法赠送")
	_transfer(a, q)
	q.remember(p.id, "赠送" + WORKS[a.kind][0], 5 * int(a.quality), w.today + 5 * YEAR, true)
	return success("%s收下了%s" % [q.name, WORKS[a.kind][0]])


func _notice(pid: String, msg: String, events: Array) -> void:
	events.append({"type": "treasure", "person": pid, "day": w.today, "text": msg})


func _cancel(pid: String, reason: String, events: Array) -> void:
	var refund := int(orders[pid].paid) / 2
	orders.erase(pid)
	w.people[pid].gold += refund
	_notice(pid, "%s，工坊退回 %d 金币" % [reason, refund], events)


func succession(p: Person, heir: Person, events: Array) -> void:
	if orders.has(p.id):
		var job: Dictionary = orders[p.id]
		if heir != null and heir.realm == job.realm and not orders.has(heir.id):
			orders[heir.id] = job
			orders.erase(p.id)
		else:
			_cancel(p.id, "委托中止", events)
	if items.is_empty():
		return
	var owned := collection(p)
	if owned.is_empty():
		return
	if heir == null:
		for q in w.children_of(p) + w.siblings_of(p) + [w.people.get(p.spouse), w.council.owner_of(p.court) if p.court != "" else null]:
			if q != null and q.alive and q != p:
				heir = q
				break
	for a in owned:
		if heir == null:
			# 无亲族和所属宫廷时交还赠主。没人能接手时仍保留来源和损耗。
			a.place = ""
			for j in range(a.history.size() - 2, -1, -1):
				if w.living.has(a.history[j]):
					_transfer(a, w.living[a.history[j]])
					break
		else:
			_transfer(a, heir)
	if heir != null:
		_notice(heir.id, "继承了%s的 %d 件宝物" % [p.name, owned.size()], events)


## 赛场奖品与宫廷藏品共用保养、佩戴、赠送及继承规则。记录获奖人以便追溯。
func tournament_prize(owner: Person, winner: Person, kind: String, quality: int) -> void:
	serial += 1
	var id := "piece_%d" % serial
	items[id] = {"id": id, "kind": kind, "maker": winner.id, "won": true, "year": w.today / YEAR,
		"owner": owner.id, "quality": quality, "history": [owner.id], "life": 60, "wear_day": w.today + YEAR, "place": ""}


func _finish(events: Array) -> void:
	for pid in orders.keys():
		var p: Person = w.people[pid]
		var job: Dictionary = orders[pid]
		var q: Person = w.living.get(job.maker)
		if p.realm != job.realm or not independent(p):
			_cancel(pid, "失去原来的领地", events)
		elif q == null:
			_cancel(pid, "工匠去世", events)
		elif q.prisoner_of != "" or (not w.household.at_court(p).has(q) and w.council.seat_of(p, q) == ""):
			_cancel(pid, "工匠离开", events)
		elif w.today >= int(job.due):
			serial += 1
			var id := "piece_%d" % serial
			items[id] = {"id": id, "kind": job.kind, "maker": job.maker, "year": w.today / YEAR,
				"owner": pid, "quality": job.quality, "history": [pid], "life": 60, "wear_day": w.today + YEAR, "place": ""}
			orders.erase(pid)
			_notice(pid, "%s做好了%s" % [q.name, WORKS[job.kind][0]], events)
			if pid != w.player:
				place(p, id)


func _upkeep(events: Array) -> void:
	var shown := {}
	for id in items.keys():
		var a: Dictionary = items[id]
		if a.place == "display":
			shown[a.owner] = int(shown.get(a.owner, 0)) + 1
			if shown[a.owner] > space(w.people[a.owner]):
				a.place = ""
		if w.today >= int(a.wear_day):
			a.wear_day += YEAR
			if a.place != "display":
				a.life -= 1
				if a.life <= 0:
					_notice(a.owner, "%s已经损坏" % WORKS[a.kind][0], events)
					items.erase(id)
				elif a.life == 5:
					_notice(a.owner, "%s快损坏了" % WORKS[a.kind][0], events)


func _ai(p: Person, events: Array) -> void:
	var h := state(p)
	var net: float = w.income(p).gold
	var budget := 0.0 if p.gold < 45 else maxf(0, (net + bill(p)) * 0.15)
	var tier := 0
	while tier < limit(p) and PRICES[tier + 1] * 4 <= budget:
		tier += 1
	for i in AMENITIES.size():
		if int(h.levels[i]) != tier:
			adjust(p, i, tier)
	if p.gold >= 90 and net > 0.5 and p.prestige >= FEES[w.rank_bonus(p)] + 65 and problem(p) == "":
		hold(p)
	while not audience(p).is_empty():
		if not decide(p, h.cases[0].id, 0 if p.gold >= 65 else 2).ok:
			break
	if p.gold > 145 and net >= 1.5 and not orders.has(p.id) and collection(p).size() < space(p) + 1:
		var choices := makers(p)
		if not choices.is_empty():
			var type: String = "pin" if worn(p) == 0 else ["chair", "book", "cloth"][serial % 3]
			commission(p, choices[0], type)


func monthly(day: int, events: Array) -> void:
	if off:
		return
	_finish(events)
	_upkeep(events)
	for rid in w.realm_order:
		var p := w.ruler(rid)
		if not independent(p):
			continue
		var h := state(p)
		for i in AMENITIES.size():
			h.levels[i] = mini(int(h.levels[i]), limit(p))
		h.grandeur = move_toward(h.grandeur, target(p), 0.2)
		if not h.cases.is_empty():
			audience(p)
		if day % YEAR == 0 and p.id != w.player and absent(p) == "":
			_ai(p, events)


func to_save() -> Dictionary:
	return {"halls": halls, "orders": orders, "items": items, "serial": serial}


func from_save(data: Dictionary) -> void:
	halls = data.get("halls", {})
	items = data.get("items", {})
	orders = data.get("orders", {})
	serial = int(data.get("serial", 0))
	for h in halls.values():
		for key in ["next", "held"]:
			h[key] = int(h[key])
		for i in 4:
			h.levels[i] = int(h.levels[i])
			h.changed[i] = int(h.changed[i])
	for a in items.values():
		for key in ["year", "quality", "life", "wear_day"]:
			a[key] = int(a[key])
	for job in orders.values():
		for key in ["quality", "paid", "due"]:
			job[key] = int(job[key])
