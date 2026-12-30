extends TestCase
var main: Node
var w: World
var h: Hud
var p: Person
var before: String


func before_each() -> void:
	before = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("health_ui47_%d" % OS.get_process_id())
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


func outbreak() -> void:
	play("wessex")
	p.gold = 65
	p.prestige = 100
	w.memory.strike("hampshire")
	w.memory.health.daily([])
	h.redraw()


func test_alert_to_heir_and_saved_doctor() -> void:
	outbreak()
	var next := w.memory.locations.heir(p)
	h._alert_click("health")
	eq(h.window.book,"health")
	eq(h.window.tab,1)
	click(next.name)
	eq(h.window.detail,next.id)
	check(not h.window.rows[1].ok)
	var doc := w.household.stranger(p,"physician",true,w.household.rng)
	check(w.household.appoint(p,"physician",doc,w.today).ok)
	h.refresh_campaign()
	click("安排医师专护")
	eq(p.gold,65)
	click("安排医师专护")
	eq(p.gold,62)
	eq(w.memory.health.attending(doc),next)
	click("宫廷照护")
	click("闭门暂避",true)
	eq(p.prestige,85)
	var save: String = main.save_game("专护")
	main.load_game(save)
	var game: World = main.world
	eq(game.memory.health.exposed(game.people[next.id]).doctor,doc.id)
	eq(game.memory.health.shelter(game.me()).at,"hampshire")
	eq(game.me().gold,62)


func test_original_ledger_relief_and_map() -> void:
	outbreak()
	h._open_window("campaign",2,{"book":"memory","detail":""})
	click("汉普郡")
	eq(h.window.book,"health")
	click("赈济汉普郡",true)
	eq(p.gold,58)
	check(w.memory.s.aid.has("hampshire"))
	eq(h.window.rows[0].name,"已开仓赈济")
	click("已开仓赈济")
	eq(p.gold,58)
	check(not h.window.rows.any(func(row: Dictionary) -> bool: return row.name == "赈济汉普郡"))
	click("在地图上查看汉普郡")
	eq(h.county,w.by_id.hampshire.index)
	check(h.window.is_empty())


func test_trip_and_staff_links() -> void:
	outbreak()
	w.memory.strike("canterbury")
	w.memory.health.daily([])
	h._open_window("campaign",3,{"book":"health","detail":""})
	click("安排活动")
	eq(h.window.kind,"acts")
	h.act_draft = {"kind":"pilgrim","place":"canterbury","style":0,"kit":[],"guests":[]}
	h._open_window("act_plan")
	check(h.window.rows[0].risk)
	check(h.window.rows[0].desc.contains("目的地"))
	h.campaign_panel.open("health",2)
	click(Household.title(p,"physician"))
	eq(h.window.kind,"court_pick")
	eq(h.window.pos,"physician")


func test_sickness_and_journal() -> void:
	outbreak()
	for n in 10000:
		w.name_seed = n
		if w.memory.health.roll(p.id,"hampshire",w.today,w.today+1)<w.memory.health.day_chance(1):
			break
	w.advance(1,w.today+1)
	main.clock.day = w.today
	h.show_person(p.id)
	h._open_window("campaign",1,{"book":"health","detail":p.id})
	check(h.window.rows[0].name.contains("时疫"))
	var doc := w.household.stranger(p,"physician",true,w.household.rng)
	check(w.household.appoint(p,"physician",doc,w.today).ok)
	h.refresh_campaign()
	click("请医师诊治",true)
	check(h.window.rows[0].name.contains("已诊治"))
	check(h.window.rows[0].name.contains("75 天"))
	check(not h.window.rows[1].ok)
	h.close_window()
	w.advance(75,w.today+75)
	main.clock.day = w.today
	h.campaign_panel.open("health",4)
	check(h.window.rows.any(func(x: Dictionary) -> bool: return x.desc.contains(p.name + "病愈")))
	check(w.memory.health.illness(p).is_empty())
