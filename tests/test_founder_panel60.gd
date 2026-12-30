extends TestCase
const Book:=preload("res://scripts/chronicle.gd")
var main:Node
var h:Hud
var w:World
var panel:Variant


func before_each() -> void:
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off","generate_families":"ai"},7)
	main.close_panel()
	w=main.world
	h=main.hud
	main._on_county_clicked(w.by_id.yunzhou.index)
	h._start_founder()
	panel=h.founder


func after_each() -> void:
	main.free()


func pick(label:String,confirm:=false) -> void:
	for i in h.window.rows.size():
		var r:Dictionary=h.window.rows[i]
		if r.ok and r.name.contains(label):
			h.window.page=int(i/h._win_rows())
			h._choose_row(i)
			if confirm:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"无法选择"+label)


func test_cancel_is_safe_for_world_and_map() -> void:
	var before:=w.people.size()
	var state:=w.rng.state
	check(h._founder_spot.visible)
	panel.act("name")
	panel.act("face")
	panel.act("role:king")
	panel.act("ready")
	check(panel.review)
	panel.act("back")
	check(not panel.review)
	panel.act("back")
	check(h.founder==null)
	check(h.map.is_processing())
	eq(w.player,"")
	eq(w.people.size(),before)
	eq(w.rng.state,state)
	eq(h.county,w.by_id.yunzhou.index)
	h._start_camp()
	check(not w.service.camp(w.me()).is_empty())
	check(not h._founder_spot.visible)
	h._start_founder()
	check(h.founder==null)


func test_character_creation_all_tabs_and_ai_family_setting() -> void:
	panel.name_box.text="明月"
	panel.name_box.text_changed.emit("明月")
	panel.house_box.text="云中赵氏"
	panel.house_box.text_changed.emit("云中赵氏")
	panel.act("sex:f")
	var prior:int=panel.d.p.dna.jaw
	panel.act("tab:1")
	panel.act("step:jaw:1")
	panel.act("skin:6")
	panel.act("tab:2")
	panel.act("step:learning:1")
	panel.act("tab:3")
	panel.act("trait:calm")
	panel.act("trait:brave")
	panel.act("tab:4")
	panel.act("mark:7")
	panel.act("field:2")
	panel.act("metal")
	panel.act("married")
	panel.act("step:sons:1")
	panel.act("step:daughters:1")
	panel.act("ready")
	check(panel.review and w.player=="")
	panel.act("ready")
	eq(h.window.book,"service")
	eq(w.me().name,"明月")
	eq(w.me().base_skills.learning,7)
	check(w.me().has_trait("brave"))
	eq(w.me().dna.jaw,(prior+1)%3)
	eq(w.me().dna.skin,6)
	eq(w.houses[w.me().house].design,16)
	eq(w.house_name(w.me().house),"云中赵氏")
	eq(w.kids_of[w.player].size(),2)
	check(h.founder==null)


func test_lord_can_request_an_honour() -> void:
	panel.act("role:lord")
	panel.d.p.base_skills.martial=18
	panel.act("ready")
	panel.act("ready")
	var p:=w.me()
	var k:=w.ruler("tang")
	k.remember(p.id,"协力",80,w.today+3000,true)
	eq(w.by_id.yunzhou.lord,p.id)
	h._open_window("campaign",2,{"book":"orient","detail":""})
	pick("朝廷赐姓")
	pick("请赐国姓",true)
	check(w.houses[p.house].has("bestowal"))
	check(not w.dynasties.same(k.house,p.house))
	eq(k.prestige,80)


func test_custom_tang_receives_historical_choice() -> void:
	panel.act("role:king")
	panel.act("ready")
	panel.act("ready")
	eq(w.me().realm,"tang")
	var p:Person=w.people[w.by_id.yunzhou.lord]
	p.base_skills.martial=16
	p.remember(w.player,"协力",80,w.today+5000,true)
	w.today=Book.by_id.rh_870_yunzhou.at
	main.clock.day=w.today
	main.clock.paused=false
	var ev:=[]
	w.chronicle.on_day(w,w.today,ev)
	main.handle_events(ev.filter(func(e):return e.type=="chronicle" and e.entry.id=="rh_870_yunzhou"))
	eq(h.popup.get("kind",""),"story")
	check(main.clock.paused)
	h._pick_story(1)
	eq(w.me().prestige,80)
	check(w.houses[p.house].has("bestowal"))
