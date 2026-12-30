extends TestCase
var main: Node
var w: World
var h: Hud
var k: Person
var g: Pastures
var hall: Dictionary


func before_each() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	main.close_panel()
	w = main.world
	h = main.hud
	main.clock.paused = true
	k = w.ruler("kimek")
	h.set_player(k.id)
	g = w.steppe
	var lands := g.herds()
	for id in lands:
		g.herd(id,lands)
	k.prestige = 500
	k.gold = 150
	g.s.camps.kimek.stock = 205
	hall = g.council.state(k.realm)
	hall.tier = 2
	g.crown(k)
	g.pacts.bind_tribute("oguz","kimek",true)
	h._open_window("campaign",0,{"book":"steppe","detail":""})


func after_each() -> void:
	main.free()


func choose(title: String, confirm := false) -> void:
	for i in h.window.rows.size():
		var row: Dictionary = h.window.rows[i]
		if row.name.contains(title) and row.ok:
			h.window.page = int(i/h._win_rows())
			h._choose_row(i)
			if confirm:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"找不到可用操作"+title)


func inherit() -> void:
	var events := []
	w.kill(k,w.today,events)
	main.handle_events(events)
	k = w.me()
	eq(h.me(),k)
	check(not h.popup.is_empty())
	for i in 8:
		if h.popup.is_empty():
			break
		h.close_popup()
	k.prestige = 140
	h.campaign_panel.open("steppe",7)


func test_navigation_and_a_vow_for_the_heir() -> void:
	eq(h.window.labels.size(),9)
	for i in 9:
		h.campaign_panel.open("steppe",i)
		check(not h.window.rows.is_empty())
	h.campaign_panel.open("steppe")
	choose("部族议事")
	choose("提高支配力",true)
	eq(hall.tier,3)
	choose("查看身后拥戴")
	choose("带继承人议事",true)
	var heir := w.heir(k.realm,w.today)
	eq(hall.trained[heir.id],1)
	choose(w.realm_name("oguz"))
	eq(h.window.page,0)
	check(h.window.rows.size()<=h._win_rows())
	check(h.window.rows[1].name.contains("对继承人的服从"))
	choose("请他拥立",true)
	eq(hall.promise[w.ruler("oguz").id].to,heir.id)


func test_cede_land_once_from_the_negotiation_page() -> void:
	var heir:=w.heir("kimek",w.today)
	hall.seats[2]=""
	var q:=w.ruler("oguz")
	q.remember(heir.id,"旧怨",32-int(g.council.trust(k,q,heir).score),w.today+10*GameDate.YEAR_DAYS)
	inherit()
	choose("正在观望")
	var id: String = g.succession.spare(k)[0]
	choose("割让"+w.by_id[id].name,true)
	eq(w.by_id[id].holder,q.realm)
	eq(g.s.crises.kimek.pending.oguz.value,43)
	check(not h.window.rows.any(func(row):return row.name.contains("减免岁贡")))
	choose("返回争位")
	w.today = int(g.s.crises.kimek.next)
	h.refresh_campaign()
	choose("提前召开大会",true)
	eq(w.by_id[id].holder,q.realm)


func test_conflicting_courts_wait_for_the_player() -> void:
	hall.seats = ["","","",""]
	hall.losses = [w.today]
	inherit()
	eq(w.warfare.wars.size(),0)
	choose("起兵争汗",true)
	eq(w.warfare.wars.size(),1)
	var war: Dictionary = w.warfare.wars[0]
	eq(war.cb,"khan")
	check(h.window.rows.any(func(row):return row.name=="正在争汗"))


func test_protected_tribute_can_be_reduced_or_released() -> void:
	h.campaign_panel.open("steppe",6)
	choose(w.realm_name("oguz"))
	choose("减轻岁贡",true)
	eq(g.s.tribute.oguz.rate,3)
	choose("解除贡约",true)
	check(not g.s.tribute.has("oguz"))
