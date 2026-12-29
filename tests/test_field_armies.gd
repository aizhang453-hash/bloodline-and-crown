extends TestCase
## 以同一批真实征召的兵核对分合、返乡、围城、军粮、改道和旧档。
const Supply := preload("res://scripts/field_supplies.gd")

var w: World
var wf: Warfare
var p: Person
var a: Dictionary


func _setup(id := "wessex", regions: Array = [], supply := "on") -> void:
	w = World.load_867(7, {"wars":"off", "supplies":supply}, false, regions)
	wf = w.warfare
	p = w.ruler(id)
	w.player = p.id
	check(wf.raise(p, w.today).ok)
	a = wf.army_of(p.id)
	a.gather = 0


func _second(siege := false) -> Dictionary:
	var r := wf.split(a, siege)
	check(r.ok, r.text)
	return wf.armies[r.id]


func _near(x: float, y: float) -> void:
	check(is_equal_approx(x, y), "%.4f 与 %.4f 应相等" % [x, y])


func _save() -> Dictionary:
	return JSON.parse_string(JSON.stringify(w.to_save(), "", false, true))


func test_split_and_merge_keep_men_charges_knights() -> void:
	_setup("great_army")
	var count := wf.soldiers(a)
	var fee := wf.upkeep(a)
	var worth := wf.strength(p)
	var special: float = a.special
	var trains := w.troops.men_with(a)
	check(trains > 0.0)
	var b := _second()
	_near(wf.soldiers(a) + wf.soldiers(b), count)
	_near(wf.upkeep(a) + wf.upkeep(b), fee)
	_near(wf.strength(p), worth)
	_near(a.special + b.special, special)
	_near(w.troops.men_with(a), trains)
	eq(w.troops.men_with(b), 0.0)
	eq(w.troops.knights_in(b), [])
	eq(w.troops.siege_bonus(b), 0.0)
	eq(wf.headcount(p), int(count))
	check(not wf.raise(p, w.today).ok)
	a.rations = 15.0
	b.rations = 25.0
	var stores := wf.soldiers(a) * 15 + wf.soldiers(b) * 25
	check(wf.merge(b, a).ok)
	_near(wf.soldiers(a) * a.rations, stores)
	_near(wf.soldiers(a), count)
	check(not wf.merge(b, a).ok)
	check(not wf.split(b).ok)
	check(not wf.disband(b).ok)
	eq(wf.armies_of(p.id).size(), 1)


func test_separate_orders_and_commander() -> void:
	_setup()
	var b := _second()
	check(a.commander != "")
	check(not wf.set_commander(b, w.people[a.commander]).ok)
	check(a.commander != b.commander)
	check(not wf.commander_candidates(p, b.id).has(w.people[a.commander]))
	check(wf.order_move(b, "york").ok)
	check(not wf.merge(a, b).ok)
	check(a.path.is_empty())
	eq(b.path.back()[0], "york")
	check(not wf.split(b).ok)
	b.path = []
	b.loc = "york"
	check(not wf.merge(a, b).ok)
	b.loc = a.loc
	b.retreat = 3
	check(not wf.merge(a, b).ok)
	b.retreat = 0
	b.battle = 1
	check(not wf.merge(a, b).ok)
	check(not wf.disband(a).ok)


func test_no_split_while_busy_or_raiding() -> void:
	_setup("dublin")
	a.gather = 2
	check(not wf.split(a).ok)
	a.gather = 0
	a.raid = {}
	check(not wf.split(a).ok)
	a.erase("raid")
	a.pool = [p.id]
	check(not wf.split(a).ok)
	eq(wf.armies_of(p.id).size(), 1)


func test_losses_and_recruitment_are_shared() -> void:
	_setup("great_army")
	var full: float = a.full
	var trains := w.troops.men_with(a)
	var b := _second()
	var surviving: float = a.levy
	var special: float = a.special
	wf._destroy(b)
	_near(a.full, full)
	_near(w.troops.men_with(a), trains)
	check(wf.disband(a).ok)
	if full > 0.0:
		_near(p.levy_ratio, surviving / full)
	eq(int(w.realms[p.realm].special), int(special))
	check(wf.raise(p, w.today).ok)
	_near(wf.army_of(p.id).levy, surviving)


func test_losing_main_does_not_wipe_other_armies() -> void:
	_setup()
	var full: float = a.full
	var b := _second()
	var n := wf.soldiers(b)
	wf._destroy(a)
	_near(wf.soldiers(b), n)
	_near(b.full, full)
	check(not b.get("detached", false))
	check(wf.disband(b).ok)
	_near(p.levy_ratio, b.levy / full)


func test_disband_accounts_for_all_survivors() -> void:
	_setup()
	var full: float = a.full
	var b := _second()
	var c := _second()
	wf._lose(c, 13)
	b.loc = "london"
	var living: float = a.levy + b.levy + c.levy
	check(wf.disband(c).ok)
	eq(wf.armies_of(p.id).size(), 0)
	_near(p.levy_ratio, living / full)


func test_leaving_siege_guard() -> void:
	_setup()
	check(not wf.split(a, true).ok)
	var c: Dictionary = w.by_id.london
	var foe := wf.controller(c)
	check(foe != p.id)
	wf.wars.append({"id":84, "attackers":[p.id], "defenders":[foe]})
	c.garrison = 120.0
	a.loc = c.id
	var b := _second(true)
	check(wf.soldiers(b) > c.garrison)
	check(wf.order_move(a, "york").ok)
	wf._siege_day(w.today + 1, [])
	check(wf.sieges.has(c.id))
	eq(b.loc, c.id)
	check(b.path.is_empty())


func test_all_armies_inherit_together() -> void:
	_setup()
	var b := _second()
	var heir := w.heir(p.realm, w.today)
	check(heir != null)
	w.kill(p, w.today, [], "病逝")
	eq(w.ruler("wessex"), heir)
	eq(wf.armies_of(heir.id).size(), 2)
	eq(wf.armies_of(p.id).size(), 0)
	eq(a.owner, b.owner)
	check(a.commander != p.id)


func test_provisions_shared_and_recovered() -> void:
	_setup()
	var c: Dictionary = w.by_id[a.loc]
	var cap: int = Supply.district(w, c, w.today).cap
	a.levy = float(cap) * 1.3
	a.rations = 40.0
	var day := w.today + 1
	var rate: float = Supply.condition(w, a).rate
	check(rate < 0)
	var b := _second()
	Supply.daily(w, day, [])
	_near(a.rations, 40.0 + rate)
	_near(a.rations, b.rations)
	# 原地分队无益，分开驻扎才能补粮。
	b.loc = "york"
	Supply.daily(w, day + 1, [])
	check(a.rations > 40.0)
	check(b.rations < 40.0)
	check(Supply.stock(a) <= Supply.RATIONS)


func test_empty_train_hurts_strength_and_old_rules_do_not() -> void:
	_setup()
	a.rations = 0.0
	a.levy = 50000.0
	var strength := wf.soldiers(a)
	var penalty := wf.advantage_parts([a], w.today, false)
	Supply.daily(w, w.today + 1, [])
	_near(wf.soldiers(a), strength * (1.0 - Supply.STARVATION))
	w.rules.supplies = "off"
	var old := wf.advantage_parts([a], w.today, false)
	eq(int(penalty.total) - int(old.total), Supply.HUNGER_PENALTY)
	var remaining := wf.soldiers(a)
	Supply.daily(w, w.today + 2, [])
	_near(wf.soldiers(a), remaining)


func test_route_stops_fare_food_and_forecast() -> void:
	_setup("gwynedd")
	a.loc = "aberffraw"
	a.rations = 1.0
	var total := wf.soldiers(a)
	var balance := p.gold
	var via := ["dublin"]
	var plan := wf.march_plan(a, "york", via)
	check(a.path.is_empty())
	eq(a.rations, 1.0)
	eq(p.gold, balance)
	check(plan.path.any(func(e: Array) -> bool: return e[0] == "dublin"))
	check(plan.loss > 0.0 and plan.famine != "")
	check(not wf.order_move(a, "york", ["gone"]).ok)
	check(wf.order_move(a, "york", via).ok)
	for i in plan.days:
		w.today += 1
		wf.daily(w.today, [])
	eq(a.loc, "york")
	_near(total - wf.soldiers(a), plan.loss)
	_near(a.rations, plan.stock)
	_near(balance - p.gold, plan.fare)
	eq(wf.wars_of(p.id).size(), 0)


func test_no_double_fare_even_at_start_of_crossing() -> void:
	_setup("gwynedd")
	a.loc = "aberffraw"
	check(wf.order_move(a, "dublin").ok)
	check(a.sea)
	var before := p.gold
	var fee := wf.embark_fee(a)
	wf._move_day(a, w.today + 1, [])
	check(a.leg > 0.0 and a.leg < a.leg_days / 2.0)
	_near(wf.march_plan(a, "dublin").fare, 0.0)
	check(wf.order_move(a, "dublin").ok)
	for d in 20:
		wf._move_day(a, w.today + 2 + d, [])
	eq(a.loc, "dublin")
	_near(before - p.gold, fee)


func test_save_preserves_two_armies_destinations_and_stock() -> void:
	_setup()
	var b := _second()
	a.rations = 23.5
	b.rations = 32.25
	check(wf.order_move(b, "york", ["london"]).ok)
	var old := _save()
	var other := World.from_save(old)
	var main: Dictionary = other.warfare.armies[a.id]
	var part: Dictionary = other.warfare.armies[b.id]
	_near(main.rations, a.rations)
	_near(part.rations, b.rations)
	check(part.detached)
	check(main.path.is_empty())
	eq(part.path.back()[0], "york")
	_near(other.warfare.soldiers(part), wf.soldiers(b))
	eq(other.warfare.headcount(other.me()), wf.headcount(p))


func test_old_army_without_food_data() -> void:
	_setup("wessex", [], "off")
	var copy := _save()
	copy.warfare.armies[0].erase("rations")
	var old := World.from_save(copy)
	var guard := old.warfare.army_of(p.id)
	guard.levy = 45000.0
	var size := old.warfare.soldiers(guard)
	Supply.daily(old, old.today + 1, [])
	_near(size, old.warfare.soldiers(guard))
	check(not guard.has("rations"))
	check(old.warfare.split(guard).ok)


func test_four_regions_and_seasons() -> void:
	_setup("oguz", RegionAtlas.CURRENT)
	var winter := GameDate.to_day(867, 1, 1)
	var summer := GameDate.to_day(867, 7, 1)
	var pasture: Dictionary = w.by_id.yengi
	var east: Dictionary = w.by_id.changan
	var gulf: Dictionary = w.by_id.baghdad
	var isles: Dictionary = w.by_id.dublin
	has_text(Supply.district(w, isles, winter).name, "沿海")
	has_text(Supply.district(w, gulf, winter).name, "灌溉")
	has_text(Supply.district(w, pasture, winter).name, "冬牧场")
	has_text(Supply.district(w, east, winter).name, "粮运")
	check(Supply.district(w, pasture, summer).cap > Supply.district(w, pasture, winter).cap)
	var base: int = Supply.district(w, east, winter).cap
	east.trade.road += 1
	check(Supply.district(w, east, winter).cap > base)
	east.raid_until = summer
	check(Supply.district(w, east, winter).cap < base)


func test_known_enemy_corridor_loss_matches_forecast() -> void:
	_setup("wessex")
	var steps := wf.route("london", "york")
	check(steps.size() > 1)
	a.loc = "london"
	var enemy := w.ruler("mercia")
	for c in w.counties:
		c.occupier = enemy.id
	wf.wars = [{"id":99, "attackers":[p.id], "defenders":[enemy.id]}]
	var plan := wf.march_plan(a, "york")
	var before := wf.soldiers(a)
	check(plan.loss > 0.0)
	check(wf.order_move(a, "york").ok)
	for i in plan.days:
		if wf.active(a):
			wf._move_day(a, w.today + i, [])
	_near(before - wf.soldiers(a), plan.loss)


func _main() -> Node:
	SaveGame.dir = OS.get_temp_dir().path_join("bloodline_test_saves_%d" % OS.get_process_id())
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.play_as("wessex")
	w = main.world
	wf = w.warfare
	w.rules.supplies = "on"
	p = w.ruler("wessex")
	w.player = p.id
	check(wf.raise(p, w.today).ok)
	a = wf.army_of(p.id)
	a.gather = 0
	return main


func _press(hud: Hud, title: String) -> void:
	for i in hud.window.rows.size():
		var row: Dictionary = hud.window.rows[i]
		if row.name.begins_with(title):
			check(row.ok, row.get("why", ""))
			hud._choose_row(i)
			return
	check(false, "缺少按钮" + title)


func test_army_panel_separate_flags_and_commander() -> void:
	var main := _main()
	var hud: Hud = main.hud
	var view: MapView = main.map
	hud._open_army_window()
	_press(hud, "分出一队")
	var b: Dictionary = wf.armies[view.selected_army]
	check(b.get("detached", false))
	check(view.army_rect(a).get_center() != view.army_rect(b).get_center())
	eq(view.army_at(view.army_rect(a).get_center()), a.id)
	eq(view.army_at(view.army_rect(b).get_center()), b.id)
	main._on_army_clicked(a.id)
	has_text(hud.window.rows[0].name, "主力")
	main._on_army_clicked(b.id)
	has_text(hud.window.rows[0].name, "分队")
	var old: String = a.commander
	_press(hud, "带兵的人")
	eq(hud.window.kind, "commander")
	eq(hud.window.army_id, b.id)
	for row in hud.window.rows:
		check(row.person.id != a.commander)
	if not hud.window.rows.is_empty():
		var leader: String = hud.window.rows[0].person.id
		hud._choose_row(0)
		eq(b.commander, leader)
		eq(a.commander, old)
	else:
		hud._open_army_window()
	_press(hud, "切换至主力")
	eq(view.selected_army, a.id)
	_press(hud, "与分队")
	eq(view.selected_army, a.id)
	eq(wf.armies_of(p.id).size(), 1)
	main.free()


func _map_click(view: MapView, county: Dictionary, shift: bool) -> void:
	view.focus(county.seat, 2.0)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = view.map_to_screen(county.seat)
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.shift_pressed = shift
		ev.pressed = pressed
		view._unhandled_input(ev)


func test_map_shift_right_click_sets_and_clears_a_stop() -> void:
	var main := _main()
	var hud: Hud = main.hud
	var view: MapView = main.map
	hud._open_army_window()
	_press(hud, "查看行军路线")
	eq(view.selected_army, a.id)
	_map_click(view, w.by_id.london, true)
	eq(view.march_stops, ["london"])
	check(a.path.is_empty())
	_map_click(view, w.by_id.london, true)
	eq(view.march_stops, [])
	_map_click(view, w.by_id.london, true)
	var estimate := int(wf.march_plan(a, "york", ["london"]).days)
	_map_click(view, w.by_id.york, false)
	has_text(hud._army_status(a), "还要 %d 天" % estimate)
	eq(view.march_stops, [])
	check(a.path.any(func(e: Array) -> bool: return e[0] == "london"))
	eq(a.path.back()[0], "york")
	_map_click(view, w.by_id.london, true)
	view.selected_army = -1
	eq(view.march_stops, [])
	main.free()


func test_guard_keeps_enough_men_after_siege_attrition() -> void:
	_setup()
	var c: Dictionary = w.by_id.london
	wf.wars.append({"id":84, "attackers":[p.id], "defenders":[wf.controller(c)]})
	a.loc = c.id
	c.garrison = 180.0
	var days := ceili(wf.siege_needed(c) / War.SIEGE_DAILY)
	var guard := wf.split_size(a, true)
	a.rations = 0.0
	var hungry := wf.split_size(a, true)
	check(hungry > guard)
	var b := _second(true)
	a.loc = "hampshire"
	for i in days:
		if i % 28 == 0:
			wf._lose(b, wf.soldiers(b) * War.ATTRITION_SIEGE)
		Supply.daily(w, w.today + i + 1, [])
	check(wf.soldiers(b) > c.garrison)
	a.loc = c.id
	wf.sieges[c.id] = {"progress":wf.siege_needed(c) - 2.0}
	check(wf.split_size(a, true) < guard)
	a.levy = 5.0
	a.special = 0.0
	has_text(wf.split_problem(a, true), "预计需留")
	has_text(wf.split_problem(a, true), "可分出")


func test_other_rulers_also_use_food_and_can_disband_safely() -> void:
	_setup()
	var other := w.ruler("mercia")
	check(wf.raise(other, w.today).ok)
	var host := wf.army_of(other.id)
	host.gather = 0
	host.levy = 10000.0
	var detachment: Dictionary = wf.armies[wf.split(host).id]
	Supply.daily(w, w.today + 1, [])
	check(host.rations < Supply.RATIONS)
	_near(host.rations, detachment.rations)
	detachment.levy = 1.0
	detachment.special = 0.0
	detachment.rations = 0.0
	var events := []
	Supply.daily(w, w.today + 2, events)
	check(not wf.active(detachment))
	eq(events[0].cause, "famine")
	check(wf.active(host))
	check(wf.split(host).ok)
	wf._ai_armies(w.today, [])
	eq(wf.armies_of(other.id), [])
	check(wf.active(a))
