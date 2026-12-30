extends TestCase
## 领地建设: 聚落、繁荣、掌控、地形、区和楼、新聚落、打仗打穷 (第 15 块第一版 v1.8, 用户 2026-12-26 说「按你推荐来」)。

var w: World
var ld: Land
var k: Person
var c: Dictionary


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	ld = w.land
	ld.rng.seed = 1
	k = w.ruler("wessex")
	k.mods = {}
	k.gold = 2000.0
	c = w.by_id.berkshire
	c.lord = k.id
	w._feudal_dirty = true


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func opt(id: String, i := 0, county := {}) -> Dictionary:
	var cc: Dictionary = county if not county.is_empty() else c
	for o in ld.options(k, cc, i):
		if o.id == id:
			return o
	return {}


## 马上盖好
func put(id: String, i := 0) -> void:
	var o := opt(id, i)
	check(not o.is_empty() and o.why == "", "%s: %s" % [id, o.get("why", "没有")])
	check(ld.begin(k, c, i, o, w.today).ok)
	ld._finish(c, i, w.today + 100000, [])


func test_start() -> void:
	var sum := 0.0
	var men := 0
	for x in w.counties:
		check(Land.TERRAIN.has(x.terrain), x.id)
		eq(x.places.size(), 1, "开局一个聚落")
		check(Land.has_district(x.places[0], "village"), "都有村庄")
		check(x.places[0].districts.size() <= Land.slots(x.places[0]), "%s 的区放得下" % x.id)
		check(ld.hungry(x) == 0.0, "%s 开局不缺粮" % x.id)
		check(x.prosper >= 0.0 and x.control >= 20.0 and x.control <= 100.0, x.id)
		sum += x.out.gold
		men += x.out.levy
	near(sum / w.counties.size(), 1.0, 0.06, "平均每块地每月 1 金币")
	near(men / float(w.counties.size()), 200.0, 8.0, "平均 200 个兵")
	var towns: Array = w.counties.filter(func(x: Dictionary) -> bool: return Land.level(x.places[0]) >= 3).map(func(x: Dictionary) -> String: return x.id)
	towns.sort()
	eq(towns, ["hampshire", "ipswich", "london", "york"], "867 年像样的城镇只有这几处")


func test_levels_and_slots() -> void:
	var p := Land._new_place("seat", "试", 0.0)
	var got := []
	for s in [0, 99, 100, 299, 300, 500, 700, 999, 1000]:
		p.size = float(s)
		got.append([Land.level(p), Land.slots(p)])
	eq(got, [[0, 1], [0, 1], [1, 2], [2, 2], [3, 3], [5, 4], [7, 5], [9, 6], [10, 6]])
	eq(Land.LEVELS.size(), 11)
	eq(Land.NEED.size(), 11)


func test_build_district_and_house() -> void:
	c.places[0].size = 250.0
	var gold := k.gold
	var o := opt("housing")
	eq(o.why, "")
	near(o.cost, 50.0, 0.01)
	eq(opt("market").why, "要先有住宅")
	check(ld.begin(k, c, 0, o, w.today).ok)
	near(k.gold, gold - 50.0, 0.01)
	eq(opt("field").why, "正在盖别的", "一次盖一样")
	var ev := []
	ld._finish(c, 0, w.today + 100, ev)
	check(ev.is_empty(), "还没到日子")
	ld._finish(c, 0, w.today + 180, ev)
	eq(ev[0].type, "built")
	check(Land.has_district(c.places[0], "housing"))
	eq(opt("market").why, "聚落太小, 放不下了", "村子只能有两个区")
	var before: float = c.out.gold
	put("mill")
	check(c.out.gold > before, "水磨坊多出税")
	put("field")
	eq(opt("pasture").why, "这个区满了", "一级的村庄两座楼")
	o = opt("village")
	eq(o.lv, 2)
	put("village")
	eq(Land.rooms(c.places[0].districts[0]), 3)
	put("mill")
	eq(c.places[0].districts[0].builds.mill, 2)
	check(opt("mill").is_empty(), "现在只到二级")


func test_who_can_build() -> void:
	c.places[0].size = 250.0
	var v := w.make_noble("anglo_saxon", false, 30, w.today)
	w._register(v)
	w._set_lord(c, v)
	v.liege_realm = "wessex"
	v.gold = 500.0
	eq(ld.order_problem(v, c), "")
	eq(ld.order_problem(k, c), "", "国王能出钱给封臣盖")
	check(ld.order_problem(w.ruler("mercia"), c) != "")
	var o: int = v.opinion_of(k).total
	check(ld.begin(k, c, 0, opt("housing"), w.today).ok)
	eq(v.opinion_of(k).total, mini(100, o + Land.FUND_OPINION), "封臣高兴")
	k.gold = 10.0
	c.places[0].work = {}
	has_text(opt("housing").why, "钱不够")


func test_cancel_gives_back() -> void:
	c.places[0].size = 250.0
	ld.begin(k, c, 0, opt("housing"), w.today)
	var gold := k.gold
	check(ld.cancel(c, 0, w.today + 90).ok)
	near(k.gold, gold + 25.0, 0.6, "盖了一半退一半")
	check(c.places[0].work.is_empty())
	check(not ld.cancel(c, 0, w.today).ok)


func test_pull_down() -> void:
	c.places[0].size = 350.0
	put("housing")
	put("market")
	check(not ld.pull_down(c, 0, 0).ok, "村庄拆不了")
	check(not ld.pull_down(c, 0, 1).ok, "有市集就不能拆住宅")
	check(ld.pull_down(c, 0, 2).ok)
	check(ld.pull_down(c, 0, 1).ok)
	eq(c.places[0].districts.size(), 1)


func test_where_things_go() -> void:
	c.places[0].size = 900.0
	put("housing")
	check(opt("port").why == ("" if c.coastal else "不靠海"))
	check(opt("manor").why == "", opt("manor").why)
	var inland: Dictionary = w.by_id.bedford
	eq(ld.district_problem(inland, 0, "border"), "" if inland.neighbors.any(func(n: String) -> bool: return w.by_id[n].holder != inland.holder) else "不在边境上")
	put("craft")
	eq(opt("mint").why, "", "大聚落能铸币")
	c.places[0].size = 250.0
	has_text(ld.build_problem(c, 0, c.places[0].districts[-1], "mint"), "镇子")


func test_found_second_place() -> void:
	var gold := k.gold
	check(ld.found(k, c, "burh", w.today).ok)
	near(k.gold, gold - 200.0, 0.01)
	check(ld.found_problem(k, c, "town", 200.0) != "", "一次建一个")
	var fort := w.warfare.fort(c)
	var ev := []
	ld.monthly(w.today + 1000, ev)
	eq(c.places.size(), 1, "要五年")
	ld.monthly(w.today + 1825, ev)
	eq(c.places.size(), 2)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "founded"))
	eq(w.warfare.fort(c), fort + 1, "堡寨多一级城墙")
	has_text(c.places[1].name, "堡寨")
	check(ld.found_problem(k, c, "burh", 200.0) != "", "同一种只能有一个")
	check(ld.found(k, c, "abbey", w.today).ok)
	ld._founded(c, w.today, [])
	eq(c.places.size(), 3)
	has_text(ld.found_problem(k, c, "town", 200.0), "最多 3 个")


func test_shrunk_place_loses_district() -> void:
	c.places[0].size = 350.0
	put("housing")
	put("market")
	var with_market: float = c.out.gold
	c.places[0].size = 250.0
	ld.refresh(c)
	check(c.out.gold < with_market - 0.15, "聚落变小, 市集用不了")
	c.places[0].size = 350.0
	ld.refresh(c)
	near(c.out.gold, with_market, 0.01, "长回来又能用")


func test_food() -> void:
	c.places[0].size = 200.0
	near(ld.food(c)[1], 100.0, 0.01, "200 要 100 (照三代)")
	c.places[0].size = 250.0
	near(ld.food(c)[1], 125.0, 0.01)
	c.places[0].size = 700.0
	check(ld.hungry(c) > 200.0, "大城靠一块地养不活")
	check(ld.size_base(c, 0).parts.any(func(x: Array) -> bool: return x[0] == "缺粮食" and x[1] < 0))
	check(w.factions.mood_base(c).parts.any(func(x: Array) -> bool: return x[0] == "缺粮食"))
	var have: float = ld.food(c)[0]
	k.mods = {"food": 0.2}
	near(ld.food(c)[0], have * 1.2, 0.01, "技能「满仓」")


func test_control() -> void:
	near(Land.control_rate(50.0), 1.0, 0.001)
	near(Land.control_rate(0.0), 0.1, 0.001)
	near(Land.control_rate(25.0), 0.55, 0.001)
	var cap: Dictionary = w.by_id[w.realms.wessex.capital]
	check(ld.control_base(cap).total >= ld.control_base(c).total + 10.0, "都城掌控高")
	c.control = 60.0
	ld.refresh(c)
	var full: float = c.out.gold
	c.control = 25.0
	ld.refresh(c)
	near(c.out.gold, full * 0.55, 0.01)
	w.transfer_county(w.by_id.surrey, "mercia", w.ruler("mercia"), w.today, [])
	check(w.by_id.surrey.control <= 40.0, "打下来的地掌控掉 20: %.0f" % w.by_id.surrey.control)


func test_marshal_and_steward() -> void:
	var m := w.ruler("mercia")
	var x: Dictionary = w.lands_of(m)[0]
	x.control = 5.0
	check(w.council.set_task(m, "marshal", "order", x.id).ok)
	var plain: float = Land.CONTROL_DRIFT
	ld._grow(x)
	check(x.control > 5.0 + plain + 0.25, "元帅帮着恢复 %.2f" % x.control)
	var before: float = ld.prosper_gain(x).total
	check(w.council.set_task(m, "steward", "prosper", x.id).ok)
	check(ld.prosper_gain(x).total > before + 1.0, "管家兴旺这里")
	x.prosper = 60.0
	check(ld.prosper_gain(x).parts.any(func(p: Array) -> bool: return p[0] == "管家在兴旺这里" and p[1] < 2.0), "越繁荣越慢")


func test_prosper_spreads() -> void:
	c.prosper = 0.0
	for n in c.neighbors:
		w.by_id[n].prosper = 0.0
	var alone: float = ld.prosper_gain(c).total
	w.by_id[c.neighbors[0]].prosper = 50.0
	near(ld.prosper_gain(c).total, alone + 5.0 * Land.terrain(c).prosper, 0.01, "邻近的繁荣传过来")
	c.prosper_xp = 99.0
	ld._grow(c)
	near(c.prosper, 1.0, 0.001)


func test_size_grows_and_shrinks() -> void:
	c.places[0].size = 100.0
	ld._grow(c)
	near(c.places[0].size, 100.25, 0.001)
	c.places[0].size = 800.0
	ld._grow(c)
	near(c.places[0].size, 799.75, 0.001)


func test_sacked() -> void:
	c.prosper = 20.0
	c.control = 50.0
	c.places[0].size = 200.0
	var gold: float = c.out.gold
	ld.sacked(c, w.today)
	near(c.prosper, 14.0, 0.01, "繁荣掉三成")
	near(c.places[0].size, 170.0, 0.01, "聚落小一成半")
	near(c.control, 40.0, 0.01)
	check(c.out.gold < gold, "出的钱少了")
	c.places[0].size = 100.0
	ld._grow(c)
	near(c.places[0].size, 100.125, 0.001, "十年里长得慢一半")


func test_occupied_is_sacked() -> void:
	var x: Dictionary = w.by_id.leicester
	var p: float = x.prosper
	w.warfare._occupy(x, k.id, w.today, [])
	check(x.prosper < p, "围下来就打穷了")
	check(x.scar_until > w.today)


func test_income_uses_land() -> void:
	w.council.off = true
	w.household.off = true
	var sum := 0.0
	for x in ld.active(k):
		sum += x.out.gold
	near(w.income(k).own_gold, sum, 0.001)
	var n := ld.active(k).size()
	check(n <= Feudal.domain_limit(k, w.today, w.rank_bonus(k)), "超过上限的不算")
	var x: Dictionary = ld.active(k)[0]
	x.occupier = w.ruler("mercia").id
	check(not ld.active(k).has(x), "被占的不出钱")


func test_war_effects() -> void:
	c.places[0].size = 250.0
	var fort := w.warfare.fort(c)
	var need := w.warfare.siege_needed(c)
	c.garrison = w.warfare.max_garrison(c)
	put("walls")
	c.garrison = w.warfare.max_garrison(c)
	eq(w.warfare.fort(c), fort + 1)
	check(w.warfare.siege_needed(c) > need)
	var a := {"owner": k.id, "commander": "", "loc": c.id, "gather": 0, "landed": -100}
	check(w.warfare.advantage_parts([a], w.today, false).parts.any(func(x: Array) -> bool: return x[0] == "城墙和堡寨"))
	a.loc = "badenoch"
	check(w.warfare.advantage_parts([a], w.today, false).parts.any(func(x: Array) -> bool: return x[0] == "高山" and x[1] == 7), "守高山占便宜")
	check(not w.warfare.advantage_parts([a], w.today, true).parts.any(func(x: Array) -> bool: return x[0] == "高山"), "进攻的不算")
	k.gold = 500.0
	c.places[0].districts[-1] = Land._new_district("barracks")
	ld.refresh(c)
	near(ld.total(k, "damage"), 0.02, 0.0001)


func test_church_gives_piety() -> void:
	c.places[0].size = 250.0
	var g: float = w.faith.piety_gain(k).total
	var mood: float = w.factions.mood_base(c).total
	put("church")
	near(w.faith.piety_gain(k).total, g + 0.15, 0.03)
	near(w.factions.mood_base(c).total, mood + 2.0, 0.01)
	c.rite = "norse"
	eq(Land.called("church", c), "神庙")


func test_burhs() -> void:
	var rows := ld.decisions(k)
	eq(rows.size(), 1)
	check(rows[0].ok, rows[0].why)
	var gold := k.gold
	check(rows[0].do.call([]).ok)
	near(k.gold, gold - Land.BURH_COST, 0.01)
	eq(w.counties.filter(func(x: Dictionary) -> bool: return not x.founding.is_empty()).size(), 3, "一次三座")
	check(not ld.decisions(k)[0].ok, "十年一次")
	check(ld.decisions(w.ruler("alba")).is_empty(), "只有盎格鲁-撒克逊的国王")


func test_architect() -> void:
	c.places[0].size = 250.0
	k.points = {"any": 9}
	for i in 9:
		check(w.lifestyle.learn(k, Lifestyle.perk_id("architect", i)).ok)
	near(opt("housing").cost, 38.0, 0.01, "便宜 25%")
	eq(opt("housing").days, 117, "快 20%, 传统「爱城镇」再快 15%")
	check(k.has_trait("life_architect"))
	check(k.mod("buy_truce") != 0.0)


func test_ai_builds() -> void:
	w.player = k.id
	var m := w.ruler("mercia")
	for p in w.living.values():
		if p.realm != "":
			p.gold = 600.0
	for i in 40:
		ld._ai(w.today, [])
	var busy := w.counties.filter(func(x: Dictionary) -> bool: return not x.places[0].work.is_empty() or not x.founding.is_empty())
	check(busy.size() >= 10, "电脑有钱就盖 (%d 处)" % busy.size())
	check(busy.all(func(x: Dictionary) -> bool: return x.lord != k.id), "不替玩家盖")
	check(m.gold >= 0.0)


func test_every_mod_is_used() -> void:
	var known := ["gold", "tax", "levy", "fort", "garrison", "adv", "siege", "piety", "prestige", "damage", "refill", "sail", "mood", "control", "prosper", "food", "size", "grow", "resist"]
	var icons := Icons.NAMES
	for t in [Land.DISTRICTS, Land.BUILDS, Land.KINDS]:
		for id in t:
			for key in t[id].mods:
				check(known.has(key), "%s 的 %s 没有地方用" % [id, key])
			if t[id].has("icon"):
				check(icons.has(t[id].icon), "%s 没有图标 %s" % [id, t[id].icon])
	var used := []
	for id in Land.DISTRICTS:
		eq(Land.DISTRICTS[id].builds.size(), 4 if id in ["village","church"] else 3, id)
		used.append_array(Land.DISTRICTS[id].builds)
	for b in Land.BUILDS:
		if Land.BUILDS[b].has("line"):
			check(Land.DISTRICTS.has(Land.BUILDS[b].district))
			check(not used.has(b))
			used.append(b)
	eq(used.size(), Land.BUILDS.size(), "每座楼都有一个区")


func test_save() -> void:
	c.places[0].size = 250.0
	put("housing")
	ld.begin(k, c, 0, opt("well"), w.today)
	ld.found(k, c, "town", w.today)
	c.prosper = 12.0
	c.control = 33.3
	ld.refresh(c)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var c2: Dictionary = w2.by_id.berkshire
	eq(c2.places.size(), 1)
	near(c2.places[0].size, 250.0, 0.001)
	eq(c2.places[0].districts.map(func(d: Dictionary) -> String: return d.id), ["village", "housing"])
	eq(c2.places[0].work.id, "well")
	eq(c2.founding.kind, "town")
	near(c2.control, 33.3, 0.001)
	near(c2.out.gold, c.out.gold, 0.001)
	for i in 8:
		w2.advance(30, w2.today + 30)
	check(c2.places[0].districts[1].builds.has("well"), "读档以后接着盖")


func test_old_save_without_land() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	for x in s.counties:
		x.resize(9)
	s.erase("land")
	var w2 := World.from_save(s)
	eq(w2.by_id.london.places.size(), 1, "旧存档用开局的样子")
	check(w2.by_id.london.out.gold > 0.0)


func test_words() -> void:
	var all := Land.LEVELS.duplicate()
	for t in [Land.DISTRICTS, Land.BUILDS, Land.KINDS, Land.TERRAIN]:
		for id in t:
			all.append_array([t[id].name, t[id].get("desc", "")])
	for s in all:
		for bad in ["·", "——", "→", "三代", "史料", "随机"]:
			check(not s.contains(bad), "%s 里有 %s" % [s, bad])
