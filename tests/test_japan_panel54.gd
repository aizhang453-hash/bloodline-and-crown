extends TestCase
var main:Node
var h:Hud
var w:World
var k:Person
var p:Person
var q:Person
var z:Person


func before_each() -> void:
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	main.close_panel()
	main.clock.paused=true
	w=main.world
	h=main.hud
	k=w.ruler("heian_court")
	p=w.people[w.by_id.sagami.lord]
	q=w.people[w.by_id.izu.lord]
	z=w.people[w.by_id.kazusa.lord]
	p.prestige=280
	p.gold=420
	for v:Person in [q,z]:
		v.remember(p.id,"旧友",60,w.today+5*GameDate.YEAR_DAYS)


func after_each() -> void:
	main.free()


func choose(title:String,confirm:=false) -> void:
	for i in h.window.rows.size():
		var row:Dictionary=h.window.rows[i]
		if row.name.contains(title) and row.ok:
			h.window.page=int(i/h._win_rows())
			h._choose_row(i)
			if confirm:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"找不到可用操作"+title)


func test_tour_and_starting_roles() -> void:
	var j:=w.orient.jp
	h.set_player("")
	h.show_county(w.by_id.heian.index)
	check(h._bitchu_spot.visible)
	check(h._ariwara_spot.visible)
	h._start_province("jp_yasunori")
	eq(h.me(),w.living.jp_yasunori)
	eq(h.window.detail,"duty:jp_yasunori")
	choose("出资修渠",true)
	eq(j.d.terms.jp_yasunori.score,3)
	choose("备中庄簿")
	choose("登记堤内水田",true)
	eq(j.domains.holder("bitchu",0),h.me().house)
	choose("加收一季",true)
	eq(j.domains.plot(h.me().house,"bitchu").kind,"heavy")
	h.close_window()
	h.set_player("")
	h.show_county(w.by_id.heian.index)
	h._start_province("jp_yukihira")
	eq(h.me(),w.living.jp_yukihira)
	choose("为皇子女择师")
	choose("皇室与亲族")
	eq(h.window.detail,"kin")


func test_full_fief_route_follow_founder() -> void:
	var j:=w.orient.jp
	var f:=j.premier()
	f.gold=90
	h.set_player(f.id)
	h._open_window("campaign",1,{"book":"japan","detail":""})
	choose("伊豆国司出缺")
	choose("任命藤原基经",true)
	var t:Dictionary=j.d.terms[j.SON]
	w.today=t.arrive
	main.clock.day=w.today
	h.campaign_panel.open("japan",1)
	choose("伊豆国司")
	choose("出资修渠",true)
	choose("伊豆庄簿")
	choose("置办伊豆庄园",true)
	choose("登记滨田",true)
	w.today=t.next
	main.clock.day=w.today
	choose("返回伊豆国府")
	choose("灾户缓缴",true)
	choose("为藤原基经请封")
	choose("另立同宗分家",true)
	eq(w.by_id.izu.lord,q.id)
	h.set_player(q.id)
	h.campaign_panel.open("japan",0)
	choose("同意割让伊豆",true)
	eq(w.by_id.izu.lord,q.id)
	h.set_player(k.id)
	h.campaign_panel.open("japan",0)
	choose("朝廷核准伊豆",true)
	eq(w.by_id.izu.lord,j.SON)
	h.set_player(f.id)
	h.campaign_panel.open("japan",0)
	choose("跟随藤原基经",true)
	eq(w.me().id,j.SON)
	eq(h.me(),w.me())
	check(j.houses.eligible(h.me()))


func test_guard_and_book() -> void:
	var j:=w.orient.jp
	h.set_player(p.id)
	h._open_window("campaign",2,{"book":"japan","detail":""})
	choose("相模庄园",true)
	choose("相模庄簿")
	choose("登记滨田",true)
	h.campaign_panel.open("japan",3)
	choose("招来武士",true)
	choose("收为家臣",true)
	var id:String=j.houses.record(p).retainers[0]
	choose("家臣    "+w.people[id].name)
	choose("给付相模田禄",true)
	eq(j.domains.plot(p.house,"sagami").stipend,id)
	check(w.is_player_court(w.people[id]))


func test_royal_choice_in_a_vacancy() -> void:
	var j:=w.orient.jp
	h.set_player(k.id)
	j.s.civil=""
	h._open_window("campaign",0,{"book":"japan","detail":""})
	choose("任命辅政")
	choose("任命源融辅政",true)
	eq(j.premier(),w.living.jp_toru)
