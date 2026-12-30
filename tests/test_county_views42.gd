extends TestCase
var main: Node
var hud: Hud
var before: String


func before_each() -> void:
	before = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("local_views_%d" % OS.get_process_id())
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	hud = main.hud


func after_each() -> void:
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for f in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(f))
	SaveGame.dir = before


func _press(r: Rect2) -> void:
	for s in hud._county_spots:
		if s.visible and s.position==r.position and s.size==r.size:
			var event:=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			event.position=r.size/2
			s._gui_input(event)
			return
	check(false, "缺少领地按钮")


func test_view_and_all_pages() -> void:
	var w:World=main.world
	var big:=[]
	for id in w.duchies:
		var areas:=w.counties_in_duchy(id)
		if areas.size()>big.size():
			big=areas
	check(big.size()>Hud.COUNTY_ROWS)
	hud.show_county(big[-1].index)
	eq(hud.county_view,0)
	check(not hud._county_arrows[0].visible)
	_press(Hud.COUNTY_VIEWS[1])
	eq(hud.county_view,1)
	eq(hud.county_page,(big.size()-1)/Hud.COUNTY_ROWS)
	_press(Hud.COUNTY_PAGES[1])
	eq(hud.county_page,0)
	_press(Hud.COUNTY_PAGES[0])
	eq(hud.county_page,(big.size()-1)/Hud.COUNTY_ROWS)
	hud.show_county(big[0].index)
	eq(hud.county_page,0)
	_press(Hud.COUNTY_VIEWS[2])
	eq(hud.county_view,2)
	check(not hud._county_arrows[0].visible)
	hud._turn_county_page(1)
	eq(hud.county_page,0)
	_press(Hud.COUNTY_VIEWS[0])
	check(not hud._county_arrows[1].visible)
	hud.close_county()
	check(not hud._county_arrows[0].visible)
	hud.show_county(w.by_id.changan.index)
	eq(hud.county_view,0)
	_press(Rect2(286,890,234,50))
	eq(hud.window.kind,"land")


func test_folio_controls_stay_inside_county() -> void:
	hud.show_county(main.world.by_id.samarra.index)
	check(not hud._folio_tabs[0].visible)
	_press(Hud.COUNTY_VIEWS[3])
	eq(hud.county_view,3)
	for i in [1,2,0,1]:
		_press(Hud.FOLIO_TABS[i])
		eq(hud.county_folio,i)
	hud.show_county(main.world.by_id.changan.index)
	eq(hud.county_view,3)
	eq(hud.county_folio,1)
	_press(Hud.COUNTY_VIEWS[1])
	for tab in hud._folio_tabs: check(not tab.visible)
	hud._choose_folio(2)
	eq(hud.county_folio,1)
	_press(Hud.COUNTY_VIEWS[3])
	_press(Hud.FOLIO_TABS[2])
	hud.close_county()
	for tab in hud._folio_tabs: check(not tab.visible)
	hud.show_county(main.world.by_id.dumbarton.index)
	eq(hud.county_view,0)
	eq(hud.county_folio,0)
