extends TestCase
const JourneyUI := preload("res://scripts/route_panel.gd")
var main: Node
var w: World
var h: Hud
var p: Person
var before: String


func before_each() -> void:
	before = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("journey_panel49_%d" % OS.get_process_id())
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},4)
	main.play_as("wessex")
	h = main.hud
	w = main.world
	p = h.me()
	p.gold = 150
	w.player = p.id
	h.close_popup()


func after_each() -> void:
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))
	SaveGame.dir = before


func plan(dest := "canterbury", kind := "pilgrim") -> void:
	h.act_draft = {"kind":kind,"place":dest,"style":0,"kit":[],"guests":[]}
	h._open_window("act_plan")


func click(rect: Rect2) -> void:
	var spots := h._window_spots.duplicate()
	spots.reverse()
	for s in spots:
		if not s.visible or not Rect2(s.position,s.size).has_point(rect.get_center()):
			continue
		if not s.on_click.is_valid():
			break
		var event := InputEventMouseButton.new()
		event.position = rect.get_center() - s.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		s._gui_input(event)
		return
	check(false,"找不到按钮 " + str(rect))


func test_stops_are_drafts_and_do_not_command_armies() -> void:
	plan()
	click(JourneyUI.OPEN)
	eq(h.window.kind,"act_route")
	var map := h.map
	map.selected_army = 421
	map.march_stops = ["york"]
	main._on_county_clicked(0)
	main._on_county_clicked(w.by_id.canterbury.index)
	main._on_county_clicked(w.by_id.hampshire.index)
	eq(h.window.edit.out.via, [])
	for id in ["london","berkshire","york","gwent"]:
		main._on_county_clicked(w.by_id[id].index)
	eq(h.window.edit.out.via,["london","berkshire","york"])
	click(JourneyUI._box(407,297,56,48))
	eq(h.window.edit.out.via,["berkshire","london","york"])
	main._on_county_right_clicked(w.by_id.gwent.index)
	eq(h.window.edit.out.via,["berkshire","london"])
	main._on_county_clicked(w.by_id.berkshire.index)
	eq(h.window.edit.out.via,["london"])
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	main._unhandled_key_input(esc)
	eq(h.window.kind,"act_plan")
	eq(map.selected_army,421)
	eq(map.march_stops,["york"])
	check(not h.act_draft.has("route"))
	check(map.travel_preview.is_empty())
	eq(p.gold,150)


func test_pay_once_and_follow_on_road() -> void:
	w.memory.strike("hamwic", 2, false, "天花", true, w.today, 1)
	plan()
	check(h.window.rows[0].risk)
	click(JourneyUI.OPEN)
	click(JourneyUI.card(2))
	eq(h.window.trip.out.outbreaks,[])
	check(not h.window.trip.back.outbreaks.is_empty())
	click(JourneyUI._box(124,368,116,42))
	check(h.window.suggest and h._win_pages() > 1)
	eq(h.window.rows[0].id,"london")
	click(JourneyUI.row_rect(0))
	check(not h.window.suggest)
	eq(h.window.edit.out.via,["london"])
	click(JourneyUI._box(420,18,94))
	click(JourneyUI.card(1))
	eq(h.window.edit.back.mode, "safe")
	click(JourneyUI._box(460,813,240,60))
	eq(h.window.kind,"act_plan")
	check(not h.window.rows[0].risk)
	var price: int = h.window.rows[-1].total
	eq(price,22)
	click(h._plan_row(2))
	check(h.window.trip.out.risk < 2.8)
	eq(h.act_draft.route.out.via, ["london"])
	var due: int = h.window.rows[-1].total
	check(due > price)
	var trip: Dictionary = h.window.trip
	var start := h._plan_row(h.window.rows.size()-1)
	click(start)
	eq(p.gold, 150)
	click(start)
	eq(p.gold, 150-due)
	eq(p.journey.path,trip.out.path)
	eq(h.window.kind,"acts")
	h._choose_row(0)
	eq(h.window.kind,"act_route")
	check(h.window.tracking)
	eq(h.window.trip.out.days, trip.out.days)
	w.today += 1
	w.activities.daily(w.today,[])
	JourneyUI.track(h)
	eq(h.window.trip.out.days,trip.out.days-1)
	var snapshot := p.journey.duplicate(true)
	main._on_county_clicked(w.by_id.gwent.index)
	main._on_county_right_clicked(w.by_id.gwent.index)
	eq(p.journey,snapshot)
	click(JourneyUI._box(460,813,240,60))
	eq(h.window.kind,"acts")
	eq(p.gold,150-due)


func test_cross_map_pages_and_new_target() -> void:
	plan("changan","sights")
	click(JourneyUI.OPEN)
	eq(h.map.sheet,0)
	check(h._win_pages() >= 3)
	h._turn_page(1)
	eq(h.window.page,1)
	click(JourneyUI.row_rect(5))
	eq(h.map.sheet,w.by_id[h.window.rows[5].id].sheet)
	h._turn_sheet()
	eq(h.window.kind,"act_route")
	main._on_county_clicked(w.by_id.samarra.index)
	eq(h.window.edit.out.via,["samarra"])
	click(JourneyUI._box(460,813,240,60))
	check(h.map.travel_preview.is_empty())
	eq(h.act_draft.route.out.via,["samarra"])
	h._choose_row(0)
	eq(h.window.kind,"act_place")
	h._choose_row(0)
	check(h.act_draft.place != "changan")
	check(not h.act_draft.has("route"))
	h.close_window()
	eq(h.map.plan_county,"")


func test_stale_price_and_home_event() -> void:
	plan()
	var end := h._plan_row(h.window.rows.size()-1)
	click(end)
	w.memory.strike("hamwic",2,false,"天花",true,w.today,1)
	click(end)
	eq(p.gold,150)
	eq(h.window.kind,"act_plan")
	check(h.window.rows[0].risk)
	check(p.journey.is_empty())
	plan("hampshire","inspect")
	check(not h.window.travel)
	check(not h._window_spots.any(func(s: Control) -> bool: return s.position == JourneyUI.OPEN.position))
