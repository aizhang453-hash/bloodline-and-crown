extends TestCase
## 宴会、打猎、朝圣、大祭、塔尔蒂大会、出门 (第 18 块 v1.13)。

var w: World
var ac: Activities
var k: Person    # 威塞克斯国王
var foe: Person  # 麦西亚国王


func before_each() -> void:
	Lifestyle.off = true
	Dynasties.off = true
	Activities.off = true  # 电脑不自己办
	w = World.load_867(7, {"wars": "off"})
	ac = w.activities
	ac.rng.seed = 3
	k = w.ruler("wessex")
	foe = w.ruler("mercia")
	k.gold = 500.0


func after_each() -> void:
	Lifestyle.off = false
	Dynasties.off = false
	Activities.off = false


func near(x: float, y: float, gap: float, what := "") -> void:
	check(absf(x - y) <= gap, "%.3f 应该是 %.3f %s" % [x, y, what])


## 走 n 天, 返回出的事
func go(n: int) -> Array:
	var ev := []
	for i in n:
		w.today += 1
		ac.daily(w.today, ev)
	return ev


func plain(p: Person) -> void:
	p.traits = p.traits.filter(func(t: String) -> bool: return Traits.get_trait(t).get("kind", "") == "congenital")
	p.stress = 100.0


func throw(kind := "feast", style := 0) -> Dictionary:
	var at: String = ac.places(k, kind)[0]
	var r := ac.host(k, kind, at, style, [], ac.pick_guests(k, kind, at, style), w.today, [])
	check(r.ok, r.text)
	return ac.by_id(r.act)


# ---- 能不能办、多少钱 ----

func test_data() -> void:
	for kind in Activities.KINDS:
		check(Icons.NAMES.has(Activities.KINDS[kind].icon), kind)
		eq(Activities.STYLES[kind].size(), 3)
		for t in Activities.KINDS[kind].likes:
			check(not Traits.get_trait(t).is_empty(), t)
	for f in Activities.FEATS.values():
		for i in [1, 2, 3]:
			check(Icons.NAMES.has(Traits.get_trait("%s_%d" % [f, i]).icon))
	for what in World.STRAIN:
		for t in World.STRAIN[what]:
			check(not Traits.get_trait(t).is_empty(), t)
	check(w.by_id.has(Activities.ROME_GATE) and w.by_id.has(Activities.FAIR_AT))
	for t in Land.TERRAIN:
		check(Activities.DANGER.has(t), t)


func test_kinds() -> void:
	eq(ac.kinds(k), ["feast", "hunt", "pilgrim", "inspect", "sights"])
	check(ac.kinds(w.ruler("orkney")).has("blot"), "信旧神的办大祭")
	check(not ac.kinds(w.ruler("orkney")).has("pilgrim"))


func test_problem() -> void:
	eq(ac.problem(k, "feast"), "")
	k.traits.append("severely_injured")
	has_text(ac.problem(k, "feast"), "伤太重")
	k.traits.erase("severely_injured")
	k.prisoner_of = foe.id
	has_text(ac.problem(k, "hunt"), "大牢")
	k.prisoner_of = ""
	k.traits.append("blind")
	has_text(ac.problem(k, "hunt"), "看不见")
	k.traits.erase("blind")
	w.warfare.declare(k, {"cb": "punitive", "target": "", "targets": [], "claimant": "", "cost": 0.0, "label": "x", "defender": foe.id, "ok": true, "why": "", "truce": false}, w.today, [], true)
	has_text(ac.problem(k, "feast"), "打仗")


func test_cooldown() -> void:
	throw("hunt")
	go(60)
	check(ac.current(k).is_empty())
	has_text(ac.problem(k, "hunt"), "两年内办过了")
	eq(ac.problem(k, "feast"), "", "宴会另外算")
	w.today += 2 * GameDate.YEAR_DAYS
	eq(ac.problem(k, "hunt"), "")


func test_cost() -> void:
	w.realms.wessex.titles = []
	w.realms.wessex.kingdoms = []
	var at := ac.home(k)
	eq(ac.cost(k, "feast", at, 0), 10)
	eq(ac.cost(k, "feast", at, 2), 50)
	w.realms.wessex.kingdoms = ["england"]
	eq(ac.cost(k, "feast", at, 0), 30, "有王国头衔贵")
	eq(ac.cost(k, "feast", at, 0, ["guards"]), 45, "护卫 5 乘三")
	k.mods["act_cut"] = 0.3
	eq(ac.cost(k, "feast", at, 0), 21, "传承便宜三成")
	k.mods.clear()
	k.tenet = "poverty"
	eq(ac.cost(k, "pilgrim", "canterbury", 0), 15, "守贫便宜一半")
	k.gold = 3.0
	has_text(ac.host(k, "feast", at, 0, [], [], w.today, []).text, "钱不够")


# ---- 请客 ----

func test_guests() -> void:
	var at := ac.home(k)
	var who := ac.pick_guests(k, "feast", at, 0)
	check(who.size() > 0 and who.size() <= 5)
	check(ac.pick_guests(k, "feast", at, 2).size() >= who.size(), "排场大能多请")
	for id in who:
		var q: Person = w.people[id]
		check(q.adult(w.today) and q != k)
		check(ac.willing(k, q, "feast", at).total >= 0)
	var v: Person = w.vassals_of(k)[0]
	var a: int = ac.willing(k, v, "feast", at).total
	v.remember(k.id, "测试", -80, w.today + 1000)
	check(ac.willing(k, v, "feast", at).total < a, "不喜欢你的不来")


func test_feast() -> void:
	plain(k)
	k.prestige = 0.0
	var a := throw()
	check(a.host_here, "在自己都城办, 主人不用走路")
	check(not a.guests.is_empty())
	var g: Person = w.people[a.guests[0].id]
	check(not g.journey.is_empty(), "客人上路了")
	check(not w.warfare.can_command(g, w.today, g), "路上不能带兵")
	var ev := go(90)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "act_cancel") == false)
	check(ac.list.is_empty(), "散场了")
	near(k.stress, 100.0 - 40.0 * Activities.RELAX, 0.01, "主人压力降")
	check(k.prestige >= 10.0)
	check(g.memories.any(func(m: Dictionary) -> bool: return m.who == k.id and m.text == "请我赴宴"))
	go(60)
	check(g.journey.is_empty(), "回到家了")
	check(ac.roads.is_empty())


func test_nobody_comes() -> void:
	plain(k)
	var r := ac.host(k, "feast", ac.home(k), 0, [], [], w.today, [])
	check(r.ok)
	var ev := go(3)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "act_cancel" and e.why == "一个客人都没来"))
	near(k.stress, 120.0, 0.01, "一个都没来, 压力 +20")


func test_fit() -> void:
	plain(k)
	var base := Activities.calm(k, "feast", true)
	k.traits.append("gregarious")
	check(Activities.calm(k, "feast", true) > base, "外向的人宴会降得多")
	k.traits = ["lazy"]
	eq(Activities.calm(k, "hunt", true), 0.0, "懒惰的人打猎不降")
	k.traits = ["brave"]
	near(Activities.calm(k, "hunt", true), 30.0 * 1.5 * 1.25, 0.01)


func test_war_breaks_it_up() -> void:
	throw()
	w.warfare.declare(foe, {"cb": "punitive", "target": "", "targets": [], "claimant": "", "cost": 0.0, "label": "x", "defender": k.id, "ok": true, "why": "", "truce": false}, w.today, [], true)
	var ev := go(6)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "act_cancel" and e.why == "打仗了"))
	check(ac.current(k).is_empty())


func test_host_dies() -> void:
	var a := throw()
	var g: Person = w.people[a.guests[0].id]
	w.kill(k, w.today, [])
	check(ac.list.is_empty())
	go(60)
	check(g.journey.is_empty(), "客人回家了")


func test_guest_leaves() -> void:
	var a := throw()
	var g: Person = w.people[a.guests[0].id]
	check(ac.leave(g, w.today, []).ok)
	check(ac.current(g).is_empty())
	check(ac.leave(k, w.today, []).ok)
	check(ac.list.is_empty(), "主人走了就散")


# ---- 打猎 ----

func test_hunt() -> void:
	plain(k)
	k.base_skills.prowess = 20
	var low := ac.catch_chance(k, {"place": "dorset", "style": 0}, "boar")
	check(ac.catch_chance(k, {"place": "dorset", "style": 2}, "boar") > low, "排场大容易打着")
	check(ac.catch_chance(k, {"place": "dorset", "style": 0}, "hare") > low, "兔子好打")
	k.traits.append("hunter_2")
	near(ac.catch_chance(k, {"place": "dorset", "style": 0}, "boar"), low + 10.0 + 4.0, 0.01, "好猎手 (两点武力也算)")
	var a := throw("hunt")
	go(40)
	check(not ac.list.has(a))
	check(a.game != "")
	near(k.stress, 100.0 - 30.0 * Activities.RELAX, 0.01)


func test_hunt_hurts() -> void:
	var hurt := 0
	for i in 120:
		plain(k)
		k.base_skills.prowess = 0
		var a := {"id": 1, "kind": "hunt", "host": k.id, "place": "dorset", "site": "", "style": 0, "guests": [], "host_here": true, "game": "boar", "lines": []}
		ac._hunt(a, [k], w.today, [], [])
		hurt += 1 if k.has_trait("wounded") else 0
	check(hurt > 5 and hurt < 60, "120 次野猪伤了 %d 次" % hurt)
	check(k.alive)


func test_feats() -> void:
	plain(k)
	for i in 9:
		ac._feat(k, "hunt", [])
		if i == 1:
			check(k.has_trait("hunter_1"))
	check(k.has_trait("hunter_3") and not k.has_trait("hunter_1"), "九次成了老猎手, 旧的没了")


# ---- 朝圣 ----

func test_pilgrimage() -> void:
	plain(k)
	k.traits.append(Church.OUT)
	k.piety = 0.0
	var r := ac.host(k, "pilgrim", "canterbury", 1, [], [], w.today, [])
	check(r.ok, r.text)
	eq(k.journey.to, "canterbury")
	check(not ac.host(k, "pilgrim", "iona", 1, [], [], w.today, []).ok, "已经在路上了")
	var ev := go(80)
	check(k.journey.is_empty(), "回来了")
	near(k.piety, 150.0, 0.01, "朝圣加首次到圣地")
	check(not Church.is_out(k), "教会原谅了")
	has_text(ac.problem(k, "pilgrim", "canterbury"), "五年内")
	eq(ac.problem(k, "pilgrim", "iona"), "", "别的圣地还能去")


func test_rome() -> void:
	plain(k)
	k.piety = 0.0
	ac.rng.seed = 11
	var r := ac.host(k, "pilgrim", "rome", 0, ["captain"], [], w.today, [])
	check(r.ok, r.text)
	check(ac.trip_days(k, "rome") > 130.0)
	go(200)
	if k.alive:
		near(k.piety, 575.0, 0.01, "罗马和路过的坎特伯雷各给一次虔诚")
	go(200)
	check(not k.alive or k.journey.is_empty())


# ---- 大祭、大会 ----

func test_blot() -> void:
	var d := w.ruler("orkney")
	d.gold = 100.0
	d.piety = 0.0
	for x in w.realm_order:
		if w.ruler(x).faith() == "norse" and w.ruler(x) != d:
			w.ruler(x).remember(d.id, "测试", 60, w.today + 5000)
	var at: String = ac.places(d, "blot")[0]
	var who := ac.pick_guests(d, "blot", at, 0)
	for id in who:
		eq(w.people[id].faith(), "norse")
	if who.is_empty():
		who = [w.ruler("isles").id]
	check(ac.host(d, "blot", at, 0, [], who, w.today, []).ok)
	go(110)
	check(d.piety >= 50.0 or not ac.list.is_empty())


## 王朝要开着, 才有乌伊尼尔最强的王
func with_dynasties() -> void:
	Dynasties.off = false
	w = World.load_867(7, {"wars": "off"})
	ac = w.activities
	k = w.ruler("wessex")


func test_fair() -> void:
	with_dynasties()
	var top := ac.fair_host()
	check(top != null and w.dynasties.dyn_of(top.house) == "ui_neill", "乌伊尼尔最强的王")
	top.gold = 200.0
	top.prestige = 0.0
	w.today = GameDate.to_day(868, 2, 1)
	has_text(ac.problem(top, "fair"), "七月")
	w.today = GameDate.to_day(868, 6, 1)
	eq(ac.problem(top, "fair"), "")
	check(not ac.kinds(k).has("fair"))
	var who := ac.pick_guests(top, "fair", "brega", 0)
	check(who.size() >= 2, "盖尔人的王都来")
	for id in who:
		eq(w.people[id].culture, "gaelic")
	check(ac.host(top, "fair", "brega", 0, [], who, w.today, []).ok)
	go(100)
	eq(ac.fair_year, 868)
	check(top.prestige >= 25.0)
	var q: Person = w.people[who[0]]
	check(w.warfare.truce_until(top.realm, q.realm) > w.today, "一年里不打仗")


func test_fair_missed() -> void:
	with_dynasties()
	Activities.off = false
	var top := ac.fair_host()
	ac.fair_year = 867
	top.prestige = 50.0
	ac.monthly(GameDate.to_day(869, 1, 1), [])
	near(top.prestige, 40.0, 0.01, "去年没办成")


# ---- 心思 ----

func test_friend() -> void:
	var a := throw()
	var g: Person = w.people[a.guests[0].id]
	check(not ac.set_intent(k, a, "friend", foe.id if not a.guests.any(func(x: Dictionary) -> bool: return x.id == foe.id) else "没有这个人").ok)
	check(ac.set_intent(k, a, "friend", g.id).ok)
	k.base_skills.diplomacy = 30
	g.remember(k.id, "测试", 90, w.today + 5000)
	check(ac.friend_chance(k, g) >= 80.0)
	var made := 0
	for i in 20:
		k.friends.clear()
		g.friends.clear()
		for x in a.guests:
			x.here = true
		a.host_here = true
		ac._intent(k, a, a, w.today, [], [])
		made += 1 if k.friends.has(g.id) else 0
	check(made >= 12, "二十次成了 %d 次" % made)


func test_seduce_is_adults_only() -> void:
	var a := throw()
	var girl := w.make_noble("anglo_saxon", true, 15, w.today)
	w._register(girl)
	a.guests.append({"id": girl.id, "here": true, "asked": false, "intent": "relax", "target": ""})
	has_text(ac.set_intent(k, a, "seduce", girl.id).text, "满 16 岁")
	girl.birth_day = w.today - 16 * GameDate.YEAR_DAYS
	check(ac.set_intent(k, a, "seduce", girl.id).ok)


func test_murder() -> void:
	var died := 0
	k.base_skills.intrigue = 25
	for i in 30:
		var q := w.make_noble("anglo_saxon", false, 30, w.today)
		w._register(q)
		var a := {"id": 90 + i, "kind": "feast", "host": k.id, "place": ac.home(k), "site": "", "style": 0, "phase": "on", "guests": [{"id": q.id, "here": true, "asked": false, "intent": "relax", "target": ""}],
				"host_here": true, "game": "", "lines": [], "intent": "murder", "target": q.id}
		check(ac.murder_chance(k, q) > 0.0)
		var ev := []
		ac._intent(k, a, a, w.today, ev, [])
		eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "murder").size(),1)
		check(w.intrigue.scheme_on(k.id,"murder",q.id).is_empty())
		died += 0 if q.alive else 1
	check(died > 0 and died < 30, "三十个里死了 %d 个" % died)


# ---- 路上 ----

func test_danger() -> void:
	k.journey = {"act": 1, "to": "x", "path": [], "leg": 0.0, "at": "hampshire", "back": false, "kit": [], "kind": "hunt"}
	var c: Dictionary = w.by_id.dorset
	c.terrain = "mountain"
	c.control = 80.0
	c.mood = 10.0
	c.trade.road = 0
	near(ac.danger(k, ["dorset", 3.0, false]), 14.0, 0.01)
	c.trade.road = 3
	near(ac.danger(k, ["dorset", 3.0, false]), 8.0, 0.01, "有路安全")
	c.control = 20.0
	near(ac.danger(k, ["dorset", 3.0, false]), 16.0, 0.01, "掌控低危险")
	k.journey.kit = ["guide"]
	check(ac.danger(k, ["dorset", 3.0, false]) < 8.0, "向导")
	k.journey.kit = ["guards"]
	near(ac.danger(k, ["dorset", 3.0, false]), 4.0, 0.01, "护卫")
	check(ac.speed(k, ["haste"]) > ac.speed(k, []))
	k.journey = {}


func test_arrested_on_the_road() -> void:
	var a := throw()
	var g: Person = w.people[a.guests[0].id]
	g.prisoner_of = foe.id
	go(1)
	check(g.journey.is_empty() and ac.current(g).is_empty())


func test_delay() -> void:
	k.journey = {"act": 1, "to": "dorset", "path": [["dorset", 3.0, false]], "leg": 1.0, "at": "hampshire", "back": false, "kit": [], "kind": "hunt"}
	ActivityEvents._delay(k, 4.0)
	near(k.journey.leg, -3.0, 0.001)
	k.journey = {}


# ---- 违背性格的事 ----

func test_strain() -> void:
	plain(k)
	k.traits = ["greedy", "compassionate", "just"]
	k.peace = 0.0
	k.stress = 0.0
	near(World.strain_of(k, "gift"), 10.0, 0.001)
	near(World.strain_of(k, "arrest_unjust"), 35.0, 0.001)
	w.gift(k, foe, w.today)
	near(k.stress, k.stress_gain(10.0), 0.01)
	k.traits = []
	w.gift(k, foe, w.today)
	near(k.stress, k.stress_gain(10.0) if false else 10.0, 1.6, "别的人送礼不涨")


# ---- 存档、电脑 ----

func test_save() -> void:
	throw("feast", 1)
	ac.host(foe, "hunt", ac.places(foe, "hunt")[0], 0, [], [], w.today, [])
	go(3)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(w2.activities.list.size(), ac.list.size())
	eq(w2.activities.roads.size(), ac.roads.size())
	for i in 40:
		w2.today += 1
		w2.activities.daily(w2.today, [])
	go(40)
	eq(w2.activities.list.size(), ac.list.size())
	near(w2.ruler("wessex").stress, k.stress, 0.01)
	near(w2.ruler("wessex").prestige, k.prestige, 0.01)


func test_ai_years() -> void:
	Activities.off = false
	Dynasties.off = false
	Lifestyle.off = false
	var w2 := World.load_867(4)
	var day := w2.today
	var n := {}
	for m in 72:
		day += 30
		for e in w2.advance(30, day):
			if e.type == "act_new":
				n[e.kind] = n.get(e.kind, 0) + 1
		for a in w2.activities.list:
			check(w2.people[a.host].alive, "主人活着")
			check(day - int(a.start) < 420, "没有办不完的活动")
		for id in w2.activities.roads:
			check(w2.people[id].alive and not w2.people[id].journey.is_empty())
	check(n.get("feast", 0) >= 4 and n.get("hunt", 0) >= 8, str(n))
