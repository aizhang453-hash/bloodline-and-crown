extends TestCase
var main: Node
var w: World
var h: Hud
var p: Person
var before: String


func before_each() -> void:
	before = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("language_ui46_%d" % OS.get_process_id())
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


func test_full_map_study_and_decree() -> void:
	play("alba")
	var n := w.people.size()
	var rng := w.rng.state
	var g := w.hall.speech
	h._open_window("court",4)
	eq(g.effect(p,"gaelic").count,18)
	eq(g.effect(p,"brittonic").count,12)
	eq(g.effect(p,"gaelic").total,30)
	click("不列颠话")
	check(not h.window.rows[0].ok)
	click("安排学不列颠话")
	h.refresh_hall()
	check(h.window.train_language)
	eq(w.people.size(),n)
	eq(w.rng.state,rng)
	click(p.name+"学不列颠话")
	eq(p.learning.lang,"brittonic")
	eq(g.fixed(p),"")
	p.learning.done = 100
	w.cultures._study(p,w.today,[])
	click("不列颠话")
	var fame := p.prestige
	click("定不列颠话为通用语",true)
	eq(p.prestige,fame-20)
	eq(g.fixed(p),"brittonic")
	eq(Cultures.language_of(p.culture),"gaelic")
	var path: String = main.save_game("用语")
	main.load_game(path)
	eq(main.world.hall.speech.fixed(main.hud.me()),"brittonic")


func test_all_independent_courts() -> void:
	var regions := {}
	for rid in w.realm_order:
		var owner := w.ruler(rid)
		if not w.hall.independent(owner):
			continue
		var g := w.hall.speech
		var lang := g.current(owner)
		check(lang in g.choices(owner))
		regions[lang] = true
		eq(g.bonus(owner),0)
	for id in ["gaelic","english","han","farsi","arabic","yamato","turkic","khmer"]:
		check(id in regions,id)


func test_account_navigation_and_charge() -> void:
	play("wessex")
	var n := w.people.size()
	h._open_window("campaign",0,{"book":"synod","detail":""})
	check(w.synod.s.sees.is_empty())
	eq(w.people.size(),n)
	click("联络教座")
	click("坎特伯雷大主教")
	click("设立学舍")
	check(not h.window.rows[1].ok)
	w.advance(90,w.today+90)
	main.clock.day=w.today
	h.refresh_campaign()
	check(p.gold >= 9)
	var before_gold := p.gold
	var label: String = h.window.rows[1].name
	click(label,true)
	eq(p.gold,before_gold-4)
	eq(w.synod.accounts.balance("canterbury"),9)
	check(not h.window.rows[1].ok)
	click("返回坎特伯雷")
	click("捐赠教产",true)
	eq(p.gold,before_gold-9)
	click("坎特伯雷账本")
	eq(h.window.rows.size(),4)
	eq(w.synod.accounts.balance("canterbury"),14)
	eq(w.synod.accounts.balance("rome"),15)


func test_record_and_voter_navigation() -> void:
	play("wessex")
	var g := w.synod
	check(g.contact(p).ok)
	check(g.hold(w.people[g.s.sees.rome],"relief").ok)
	h._open_window("campaign",1,{"book":"synod","detail":""})
	click("反对议案",true)
	eq(g.s.council.votes[p.id],false)
	var q: Person = w.people[g.s.sees.canterbury]
	click(q.name,true)
	eq(g.s.council.votes[q.id],false)
	var end := int(g.s.council.due)
	w.advance(end - w.today,end)
	main.clock.day = w.today
	h.refresh_campaign()
	click("上次大会")
	click("赈济贫民")
	check(h.window.summary.contains("反对"))
	check(h.window.rows.any(func(row: Dictionary) -> bool: return row.name == q.name and row.desc.contains("磋商")))
	click("返回会录")
	eq(h.window.tab,4)
