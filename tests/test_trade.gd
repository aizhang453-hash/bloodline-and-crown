extends TestCase
## 市场、货物、价钱、调货和路 (第 15 块第二版 v1.9, 用户 2026-12-26 说「都按推荐」)。

var w: World
var tr: Trade
var k: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	tr = w.trade
	k = w.ruler("wessex")
	k.gold = 1000.0


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func test_start() -> void:
	eq(tr.markets.size(), w.duchies.size(), "每个公国一个市场")
	for d in w.duchies:
		eq(tr.hub(d).duchy, d, "市场就在自己的公国里")
		for c in w.counties_in_duchy(d):
			check(Trade._size(c) <= Trade._size(tr.hub(d)), "市场设在最大的聚落")
	eq(tr.hub("essex").id, "london")
	eq(tr.road("kent", "essex"), 2, "华特林大道")
	eq(tr.road("wessex", "hwicce"), 2, "福斯大道")
	eq(tr.road("deira", "lindsey"), 2, "厄明街")
	eq(tr.road("mide", "connacht"), 1, "通塔拉的大道")
	eq(tr.road("wessex", "cornwall"), 0)
	var gold := 0.0
	for c in w.counties:
		gold += c.out.gold
		check(c.trade.sales > 0.0, c.name + "卖得出东西")
	near(gold / w.counties.size(), 1.0, 0.1, "平均还是每块地 1 金币左右")


func test_start_roads_are_neighbors() -> void:
	for x in Trade.START_ROADS:
		var ds: PackedStringArray = x.split("|")
		eq(Trade.key(ds[0], ds[1]), x, "按字母排")
		check(tr._adj[ds[0]].has(ds[1]), x + " 挨着")


func test_rate() -> void:
	near(Trade.rate(10.0, 0.0), 0.6, 0.001, "没人要就便宜")
	near(Trade.rate(0.0, 3.0), 1.8, 0.001, "没有就贵")
	near(Trade.rate(1.0, 99.0), 1.8, 0.001)
	check(Trade.rate(10.0, 12.0) > Trade.rate(10.0, 5.0))
	eq(Trade.rate_name(0.6), "便宜")
	eq(Trade.rate_name(1.2), "平常")
	eq(Trade.rate_name(1.8), "贵")


func test_what_lands_make() -> void:
	check(tr.makes(w.by_id.worcester).get("salt", 0.0) >= 12.0, "德罗伊特威奇的盐")
	check(tr.makes(w.by_id.derby).get("lead", 0.0) >= 8.0, "德比的铅")
	check(tr.makes(w.by_id.hampshire).has("fish"), "靠海有鱼")
	var c: Dictionary = w.by_id.berkshire
	check(not c.coastal and not tr.makes(c).has("fish"), "内陆没有")
	var before: Dictionary = tr.makes(c)
	c.places[0].districts[0].builds["pasture"] = 1
	near(tr.makes(c).wool - before.get("wool", 0.0), 2.0, 0.001, "牧场多出羊毛")
	near(tr.makes(c).cattle - before.get("cattle", 0.0), 1.0, 0.001, "也多出牛")
	c.places[0].size = 900.0
	c.places[0].districts.append(Land._new_district("craft"))
	c.places[0].districts[-1].builds["loom"] = 2
	near(tr.makes(c).cloth, 6.0, 0.001, "织坊两级")
	near(tr.uses(c).wool, 8.0, 0.001, "织布要羊毛")


func test_market_feeds_the_city() -> void:
	var c: Dictionary = w.by_id.london
	eq(c.trade.food, 0.0, "够吃就不买")
	c.places[0].size = 520.0
	check(w.land.appetite(c) > w.land.food(c)[0], "自己的地养不活")
	tr.recount()
	check(c.trade.food > 0.0, "从市场买粮")
	near(w.land.food(c)[0], w.land.appetite(c), 0.5, "埃塞克斯的粮够它吃")
	check(not w.land.hungry(c))
	check(tr.markets.essex.goods.grain.price > 0.6, "有人买, 粮食就贵一点")
	for x in w.counties_in_duchy("essex"):
		if x.id != "london":
			x.occupier = "danes"
	tr.recount()
	check(w.land.hungry(c), "周围都被占了, 就断粮了")


func test_occupied_sells_nothing() -> void:
	var c: Dictionary = w.by_id.berkshire
	c.occupier = "danes"
	tr.recount()
	eq(c.trade.sales, 0.0)


func test_prosper_sells_dearer() -> void:
	var before: float = w.by_id.berkshire.trade.sales
	for c in w.counties_in_duchy("wessex"):
		c.prosper = 100.0
	tr.recount()
	check(w.by_id.berkshire.trade.sales > before * 1.3, "繁荣的地方卖得贵")


func test_no_coin() -> void:
	var c: Dictionary = w.by_id.cashel
	check(tr.has_coin(w.by_id.berkshire), "英格兰铸钱")
	check(not tr.has_coin(c), "爱尔兰不铸钱")
	check(not tr.has_coin(w.by_id[w.realms.gwynedd.capital]), "威尔士也不")
	var before: float = c.trade.sales
	c.places[0].districts[0].builds["mint"] = 1
	tr.recount()
	check(tr.has_coin(c), "盖了铸币所")
	near(before / c.trade.sales, 0.7, 0.02, "没有钱币只卖七成")
	c.places[0].districts[0].builds.erase("mint")
	w.today = GameDate.to_day(997, 1, 1)
	check(tr.has_coin(c), "都柏林 997 年起铸钱")
	check(not tr.has_coin(w.by_id[tr.hubs.gowrie]), "苏格兰要到 1136 年")


func test_toll() -> void:
	var hub := tr.hub("wessex")
	eq(hub.lord, k.id)
	var toll: float = hub.trade.toll
	var other: Dictionary = w.counties_in_duchy("wessex").filter(func(c: Dictionary) -> bool: return c.lord != k.id)[0]
	var sold: float = other.trade.sales
	var slow: float = w.land.prosper_gain(other).total
	check(tr.set_toll(k, "wessex", 5).ok)
	near(hub.trade.toll / toll, 2.5, 0.01, "2% 变 5%")
	check(other.trade.sales < sold, "别人的地少卖一点")
	near(w.land.prosper_gain(other).total, slow - 3 * Trade.TOLL_PROSPER, 0.01, "繁荣慢一点")
	tr.set_toll(k, "wessex", 99)
	eq(int(tr.tolls.wessex), 5, "最多 5%")
	check(not tr.set_toll(k, "essex", 0).ok, "别人的市场")


func test_link_rules() -> void:
	eq(tr.markets_of(k).size(), 3)
	check(tr.link_problem(k, "wessex", "mercia").contains("不在你国家里"))
	check(tr.link_problem(k, "wessex", "wessex") != "")
	check(tr.link_problem(w.people[tr.hub("kent").lord], "wessex", "kent") != "", "封臣不能连")
	check(tr.link(k, "wessex", "kent").ok)
	has_text(tr.link_problem(k, "kent", "wessex"), "已经连着")
	has_text(tr.link_problem(k, "wessex", "sussex"), "最多连 1 条")
	w.realms.wessex.kingdoms = ["england"]
	eq(tr.link_problem(k, "wessex", "sussex"), "", "有王国头衔能连两条")


func test_link_moves_goods() -> void:
	# 肯特缺木头, 萨塞克斯多的是
	tr.markets.kent.goods.wood = {"make": 1.0, "use": 9.0, "price": 1.8}
	tr.markets.sussex.goods.wood = {"make": 12.0, "use": 2.0, "price": 0.7}
	tr.links = [{"realm": "wessex", "a": "kent", "b": "sussex", "moved": 0.0}]
	for g in Trade.GOODS:
		if g != "wood":
			for d in ["kent", "sussex"]:
				tr.markets[d].goods[g] = {"make": 1.0, "use": 1.0, "price": 1.0}
	for d in ["kent", "sussex"]:
		tr.markets[d].short = 0.0
	tr._move_goods()
	near(tr.links[0].moved, 8.0, 0.01, "只调缺的那么多")
	near(tr.markets.kent.goods.wood.make, 9.0, 0.01)
	near(tr.markets.sussex.goods.wood.use, 10.0, 0.01)


func test_link_carries_food() -> void:
	var c := tr.hub("kent")
	c.places[0].size = 990.0
	for x in w.counties_in_duchy("kent"):
		if x.id != c.id:
			x.occupier = "danes"
	tr.recount()
	var alone: float = c.trade.food
	check(w.land.hungry(c), "肯特自己养不活")
	tr.link(k, "wessex", "kent")
	check(c.trade.food > alone, "威塞克斯的粮运过来")


func test_road_grows() -> void:
	tr.link(k, "wessex", "sussex")
	check(tr.links[0].moved > 0.0, "有货走")
	var events := []
	for m in 24:
		w.today += 30
		tr.compute()
		tr._wear(w.today, events)
		if not events.is_empty():
			break
	eq(tr.road("wessex", "sussex"), 1, "走两年修出一级路")
	eq(events[0].type, "road")
	has_text(events[0].text, "1 级")
	eq(tr.path("wessex", "kent").size() > 0, true)
	eq(tr.path("orkney", "kent"), [], "海岛没有陆路")
	tr.roads["sussex|wessex"].lv = 5
	tr._wear(w.today, [])
	eq(tr.road("wessex", "sussex"), 5, "最多五级")


func test_road_speeds_march() -> void:
	near(tr.road_speed(w.by_id.berkshire, tr.hub("hwicce")), 0.1, 0.001, "二级路快一成")
	tr.roads = {}
	w.warfare.rebuild_graph()
	var slow: float = w.warfare.days_between("canterbury", "london")
	tr.roads["essex|kent"] = {"lv": 5, "months": 0.0}
	w.warfare.rebuild_graph()
	var fast: float = w.warfare.days_between("canterbury", "london")
	check(fast < slow, "五级路走得快: %.1f 天变 %.1f 天" % [slow, fast])


func test_supplies_matter() -> void:
	var c: Dictionary = w.by_id.berkshire
	c.places[0].size = 900.0
	c.places[0].districts.append(Land._new_district("market"))
	c.trade.supplied = 0.0
	w.land.refresh(c)
	var poor: float = c.out.gold
	c.trade.supplied = 1.0
	w.land.refresh(c)
	check(c.out.gold > poor, "用料齐了, 区和楼出钱多")


func test_links_lost() -> void:
	w.player = k.id
	tr.link(k, "wessex", "kent")
	tr.hub("kent").holder = "mercia"
	var events := []
	tr.monthly(w.today, events)
	eq(tr.links.filter(func(l: Dictionary) -> bool: return key_has(l, "kent")).size(), 0, "市场丢了就断了")
	check(events.any(func(ev: Dictionary) -> bool: return ev.type == "link_lost"))


func key_has(l: Dictionary, d: String) -> bool:
	return l.a == d or l.b == d


func test_market_moves() -> void:
	var c: Dictionary = w.counties_in_duchy("wessex").filter(func(x: Dictionary) -> bool: return x.id != tr.hubs.wessex)[0]
	c.places[0].size = Trade._size(tr.hub("wessex")) + 30.0
	w.today = GameDate.to_day(868, 1, 15)
	tr.monthly(w.today, [])
	check(tr.hubs.wessex != c.id, "只大一点不搬")
	c.places[0].size += 40.0
	tr.monthly(w.today, [])
	eq(tr.hubs.wessex, c.id, "大得多, 市场就搬过去")


func test_ai_links() -> void:
	w.today = GameDate.to_day(868, 1, 15)
	tr.monthly(w.today, [])
	check(not tr.links.is_empty(), "电脑的国王会连市场")
	for l in tr.links:
		check(tr.hub(l.a).holder == l.realm and tr.hub(l.b).holder == l.realm)
		check(tr.links_of(w.ruler(l.realm)).size() <= tr.max_links(w.ruler(l.realm)))


func test_mint_anywhere() -> void:
	var c: Dictionary = w.by_id.cashel
	c.places[0].size = 900.0
	c.places[0].districts.append(Land._new_district("market"))
	for d in c.places[0].districts:
		if Land.DISTRICTS[d.id].builds.has("mint"):
			eq(w.land.build_problem(c, 0, d, "mint"), "", "爱尔兰的大聚落也能盖铸币所")


func test_save() -> void:
	tr.set_toll(k, "wessex", 4)
	tr.link(k, "wessex", "sussex")
	for i in 4:
		w.advance(30, w.today + 30)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var t2 := w2.trade
	eq(int(t2.tolls.wessex), 4)
	eq(t2.links.size(), tr.links.size())
	near(t2.links[0].moved, tr.links[0].moved, 0.001)
	eq(t2.hubs, tr.hubs)
	eq(t2.road("kent", "essex"), 2)
	near(t2.roads["sussex|wessex"].months, tr.roads["sussex|wessex"].months, 0.001)
	for i in w.counties.size():
		near(w2.counties[i].out.gold, w.counties[i].out.gold, 0.0001, w.counties[i].name)
	for i in 6:
		w.advance(30, w.today + 30)
		w2.advance(30, w2.today + 30)
	for i in w.counties.size():
		near(w2.counties[i].out.gold, w.counties[i].out.gold, 0.001, w.counties[i].name + "接着走也一样")


func test_old_save_without_trade() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.erase("trade")
	for x in s.counties:
		x[9].erase("trade")
	var w2 := World.from_save(s)
	eq(w2.trade.markets.size(), w.duchies.size(), "旧存档用开局的市场")
	check(w2.trade.markets.has("faroe"), "新增离岸市场也能恢复")
	check(w2.by_id.london.out.gold > 0.0)
	w2.advance(30, w2.today + 30)


func test_icons_and_words() -> void:
	for g in Trade.GOODS:
		check(Icons.NAMES.has(Trade.GOODS[g].icon), "%s 没有图标" % g)
	for t in [Trade.MAKES, Trade.USES, Trade.FOOD_KIND]:
		for id in t:
			check(Land.DISTRICTS.has(id) or Land.BUILDS.has(id), "%s 不是区也不是楼" % id)
	for t in [Trade.MAKES, Trade.USES]:
		for id in t:
			check(Trade.goods_text(id) != "")
			for g in t[id]:
				check(Trade.GOODS.has(g), g)
	for id in Land.DISTRICTS.keys() + Land.BUILDS.keys():
		var x: Dictionary = Land.DISTRICTS[id] if Land.DISTRICTS.has(id) else Land.BUILDS[id]
		if x.mods.get("food", 0.0) != 0.0:
			check(Trade.FOOD_KIND.has(id), "%s 出的是哪种粮食" % id)
	eq(Trade.goods_text("loom"), "出布, 用羊毛")
