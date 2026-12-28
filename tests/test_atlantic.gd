extends TestCase
## 跨过设定日期时才把诺斯聚落加入可玩的世界。包括读旧档和同一个进程开两局。

var w: World


func before_each() -> void:
	w = World.load_867(42, {"wars": "off"})


func enter_year(year: int) -> Array:
	var day := GameDate.to_day(year, 1, 1)
	w.today = day - 1
	return w.advance(1, day).filter(func(e: Dictionary) -> bool: return e.type == "settlement")


func test_settlements() -> void:
	check(w.realms.has("faroe") and w.trade.hubs.has("faroe"))
	check(not w.by_id.has("iceland") and not w.realms.has("greenland"))
	eq(enter_year(869).size(), 0)
	eq(enter_year(870).size(), 1)
	eq(w.by_id.iceland.places[0].name, "雷克雅未克")
	eq(enter_year(984).size(), 0)
	eq(enter_year(985).size(), 1)
	eq(enter_year(986).size(), 0)
	eq(w.counties.size(), 133)
	var pm := ProvinceMap.new()
	for id in ["faroe", "iceland", "greenland"]:
		var c: Dictionary = w.by_id[id]
		eq(pm.index_at(c.seat), c.index)
		eq(w.trade.hub(id).id, id)
		check(c.places[0].districts.size() <= Land.slots(c.places[0]))
		check(c.coastal and c.neighbors.is_empty())
		check(w.trade.markets.has(id))
		eq(w.kingdom_of(c).id, "atlantic")
		check(not w.title_counties("empire", "").has(c))
		check(w.realms.has(c.holder))
		check(not w.troops.of(w.ruler(c.holder)).is_empty())
		check(w.people[c.lord].alive)


func test_ocean_routes() -> void:
	var wf := w.warfare
	check(wf.days_between("shetland", "iceland") == INF)
	w._settle_islands(GameDate.to_day(985, 1, 1), [])
	var route := wf.route("shetland", "greenland")
	eq(route.map(func(e: Array) -> String: return e[0]), ["faroe", "iceland", "greenland"])
	check(route.all(func(e: Array) -> bool: return e[2]))
	check(wf.days_between("iceland", "greenland") > wf.days_between("faroe", "iceland"))
	eq(wf.route("greenland", "shetland").size(), 3)
	var earlier := World.load_867(7)
	check(earlier.warfare.route("shetland", "iceland").is_empty())
	eq(wf.route("greenland", "shetland"), route_back(wf))


func route_back(wf: Warfare) -> Array:
	return wf.route("greenland", "iceland") + wf.route("iceland", "faroe") + wf.route("faroe", "shetland")


func test_island_reload() -> void:
	w.today = GameDate.to_day(985, 2, 1)
	w._settle_islands(w.today, [])
	w.player = w.ruler("faroe").id
	w.by_id.iceland.places[0].size = 137.0
	w.transfer_county(w.by_id.greenland, "iceland", w.ruler("iceland"), w.today, [])
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(loaded.counties.size(), 133)
	eq(loaded.by_id.greenland.holder, "iceland")
	check(not loaded.realms.has("greenland"), "被征服的聚落不重新建国")
	eq(loaded.by_id.iceland.places[0].size, 137.0)
	eq(loaded.me().id, w.player)
	eq(loaded.warfare.route("faroe", "greenland").size(), 2)


func test_pre_expansion_save() -> void:
	var old := World.load_867(13, {}, true)
	old.today = GameDate.to_day(900, 1, 1)
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(old.to_save())))
	eq(loaded.counties.size(), 132)
	eq(loaded.by_id.york.index, old.by_id.york.index)
	check(loaded.trade.hubs.has("iceland"))
	check(not loaded.by_id.has("greenland"))
