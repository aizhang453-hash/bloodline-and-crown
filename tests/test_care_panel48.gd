extends TestCase
var main: Node
var w: World
var h: Hud
var p: Person
var before: String


func before_each() -> void:
	before = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("care_ui48_%d" % OS.get_process_id())
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	h = main.hud
	w = main.world


func after_each() -> void:
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))
	SaveGame.dir = before


func play(realm: String) -> void:
	h.close_window()
	main.play_as(realm)
	p = h.me()
	w.player = p.id


func click(label: String, twice := false) -> void:
	for i in h.window.rows.size():
		var row: Dictionary = h.window.rows[i]
		if row.name.begins_with(label):
			check(row.ok, row.get("why", ""))
			h._choose_row(i)
			if twice:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"找不到操作" + label)


func start() -> void:
	play("wessex")
	p.gold = 150
	w.memory.strike("hampshire",2,false,"天花",true,w.today,1)
	w.memory.health.daily([])
	h._open_window("campaign",5,{"book":"health","detail":""})


func test_building_orders() -> void:
	start()
	click("建造病舍",true)
	var c: Dictionary=w.by_id.hampshire
	var job: Dictionary=c.places[0].work
	eq(job.id,"sickhouse")
	eq(p.gold,150-job.cost)
	check(h.window.rows.any(func(x: Dictionary) -> bool:return x.name.contains("正在建造病舍")))
	w.land._finish(c,0,int(job.done),[])
	h.refresh_campaign()
	check(h.window.summary.contains("抵御 8"))
	click("查看聚落和建筑")
	eq(h.window.kind,"land")
	eq(h.window.county,c.id)


func test_doctor_and_disease_details() -> void:
	start()
	var doc:=w.household.stranger(p,"physician",true,w.household.rng)
	check(w.household.appoint(p,"physician",doc,w.today).ok)
	h.refresh_campaign()
	click("请医师主持防疫",true)
	eq(w.memory.plagues.watch("hampshire"),doc)
	click("召医师回廷",true)
	eq(w.memory.plagues.watch("hampshire"),null)
	click("地方疾患")
	eq(h.window.tab,6)
	click("返回病录")
	eq(h.window.rows.size(),15)
	click("黑死病")
	check(h.window.rows[0].desc.contains("25.00%"))
	h.campaign_panel.open("health",1,p.id)
	check(h.window.rows[0].name.contains("今日"))
	check(h.window.rows[0].name.contains("30 日"))
	click("查看汉普郡")
	check(h.window.summary.contains("重大"))
	click("查看当地防疫")
	click("改看其他郡")
	click("汉普郡")
	eq(h.window.detail,"hampshire")


func test_foreign_local_cases() -> void:
	start()
	w.memory.strike("altai",0,false,"冻伤",false,w.today,0,true)
	h.campaign_panel.open("health",0,"altai")
	check(h.window.summary.contains("地方疾患"))
	check(not h.window.rows[0].ok)
	click("查看当地防疫")
	check(not h.window.rows.any(func(x: Dictionary) -> bool: return x.name.begins_with("建造")))
	click("在地图上查看金山")
	eq(h.map.sheet,w.by_id.altai.sheet)
	eq(h.county,w.by_id.altai.index)


func test_new_game_choices_and_reopen() -> void:
	h.open_rules()
	h._pick_rule("epidemics","often")
	h=main.hud
	h._pick_rule("black_death","variable")
	h=main.hud
	w=main.world
	eq(w.rules.epidemics,"often")
	eq(w.rules.black_death,"variable")
	h.close_popup()
	play("wessex")
	var saved: String = main.save_game("疫年")
	main.load_game(saved)
	eq(main.world.rules.epidemics,"often")
	eq(main.world.rules.black_death,"variable")
