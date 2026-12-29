extends TestCase

const Book := preload("res://scripts/chronicle.gd")
const TALKS := "rh_1219_shash"
const OTRAR := "rh_1219_otrar"
const CITIES := "rh_1220_bukhara"
const SOUTH := "rh_1221_herat"


func _day(w: World, id: String) -> Array:
	w.today = int(Book.by_id[id].at)
	var events := []
	w.chronicle.on_day(w, w.today, events)
	return events


func _story(w: World, events: Array, id: String) -> Dictionary:
	for event in events:
		if event.type == "chronicle" and event.entry.id == id:
			return Book.story(w, event)
	check(false, "没有收到 " + id)
	return {}


func _entry(w: World, id: String) -> Dictionary:
	for e in w.chronicle.entries:
		if e.id == id:
			return e
	return {}


func _land(c: Dictionary) -> Array:
	return [c.prosper, c.control, c.mood, c.garrison, c.scar_until, c.occupier]


func test_truce_and_envoys_survive_reload() -> void:
	var w := World.load_867(38, {"wars":"on"}, false, ["persia","steppe"])
	w.player = w.ruler("samanid").id
	w.me().gold = 20
	var peace := int(Book.by_id[SOUTH].at) + 1
	w.warfare.set_truce("samanid", "oguz", peace)
	var wars := w.warfare.wars.size()
	var story := _story(w, _day(w, TALKS), TALKS)
	if story.is_empty():
		return
	has_text(story.ctx.entry.result, "停战")
	check(Book.respond(story.ctx, "pass") != "")
	eq(Book.respond(story.ctx, "pass"), "")
	eq(w.me().gold, 16)
	eq(w.warfare.wars.size(), wars)
	eq(w.warfare.truce_until("samanid", "oguz"), peace)
	check(w.chronicle.reports.has(OTRAR) and _entry(w, OTRAR).is_empty())
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var c: Dictionary = loaded.by_id.samarkand
	var spared := _land(loaded.by_id.bukhara)
	loaded.land.sacked(c, int(Book.by_id[CITIES].at) - 10)
	var scar := int(c.scar_until)
	var after := _land(c)
	var repair := _story(loaded, _day(loaded, CITIES), CITIES)
	if repair.is_empty():
		return
	eq(repair.ctx.entry.county, "samarkand")
	eq(_land(c), after, "年表不再扣一遍损失")
	check(Book.respond(repair.ctx, "repair") != "")
	eq(loaded.me().gold, 12, "履约的商使帮忙修缮")
	eq(c.scar_until, scar - GameDate.YEAR_DAYS)
	eq(_land(loaded.by_id.bukhara), spared, "另一座城没有被连累")


func test_siege_stays_at_otrar() -> void:
	var w := World.load_867(38, {}, false, ["persia","steppe"])
	w.player = w.ruler("oguz").id
	w.me().gold = 20
	var c: Dictionary = w.by_id.otrar
	c.garrison = 0.0
	w.warfare.sieges.otrar = {"days":19, "by":w.ruler("karluk").id, "progress":15.0, "starve":0, "sick":0}
	var shash := _land(w.by_id.shash)
	var before := _land(c)
	var story := _story(w, _day(w, OTRAR), OTRAR)
	if story.is_empty():
		return
	check(w.chronicle.reports.has(TALKS) and _entry(w, TALKS).is_empty())
	eq(_land(w.by_id.shash), shash)
	eq(_land(c), before)
	check(Book.respond(story.ctx, "defend") != "")
	check(c.garrison > 0 and c.garrison <= w.warfare.max_garrison(c))
	eq(w.me().gold, 14)
	_day(w, CITIES)
	_day(w, SOUTH)
	for id in [CITIES, SOUTH]:
		check(_entry(w, id).is_empty() and w.chronicle.reports.has(id), id + "没有跟着开战")


func test_only_recent_local_traces_count() -> void:
	var w := World.load_867(38, {}, false, ["persia","steppe"])
	var winner := w.ruler("oguz")
	var loser := w.ruler("tahirid")
	w.chronicle.traces.bukhara = {"kind":"siege", "day":w.start_day, "winner":winner.id, "loser":loser.id}
	_day(w, CITIES)
	check(_entry(w, CITIES).is_empty(), "数百年前的战报不算")
	w.chronicle.traces.merv = {"kind":"battle", "day":w.today + 5, "winner":winner.id, "loser":loser.id}
	var before := _land(w.by_id.herat)
	var merv := _land(w.by_id.merv)
	_day(w, SOUTH)
	var entry := _entry(w, SOUTH)
	eq(entry.get("county"), "merv")
	has_text(entry.get("result",""), winner.name)
	eq(_land(w.by_id.herat), before)
	eq(_land(w.by_id.merv), merv, "已结束的交锋无二次扣损")


func test_real_shipment_and_closed_alternate_pass() -> void:
	var w := World.load_867(38, {}, false, ["persia","steppe"], 1)
	w.today = int(Book.by_id[TALKS].at)
	var merchant := w.merchants.start("shash")
	check(w.merchants.ship(merchant, "otrar", "wool").ok)
	w.player = w.ruler("oguz").id
	w.me().gold = 20
	w.by_id.talas.occupier = w.ruler("oguz").id
	var story := _story(w, _day(w, TALKS), TALKS)
	if story.is_empty():
		return
	has_text(story.ctx.entry.result, "羊毛")
	eq(story.ctx.entry.county, "otrar", "另一方君主也能议约")
	w.by_id.isfijab.occupier = w.ruler("oguz").id
	eq(Book.respond(story.ctx, "pass"), "", "答复时两条驿道都被占，不能继续出使")
	eq(w.me().gold, 20)
	eq(w.merchants.s.shipments.size(), 1, "在途货物仍交给商号系统结算")
