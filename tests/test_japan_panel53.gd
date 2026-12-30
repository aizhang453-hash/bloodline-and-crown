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


func test_fujiwara_button_nomination_and_house_heir() -> void:
	h.set_player("")
	h.show_county(w.by_id.heian.index)
	check(h._fuji_spot.visible)
	h._start_fujiwara()
	var j:=w.orient.jp
	eq(h.me(),j.premier())
	eq(h.window.book,"japan")
	choose("裁定国司")
	choose("相模国司出缺")
	choose("任命藤原基经",true)
	eq(w.service.post(w.people[j.SON]),"sagami")
	var ev:=[]
	w.kill(h.me(),w.today,ev)
	main.handle_events(ev)
	eq(h.me().id,j.SON)
	eq(h.me(),w.me())
	eq(j.premier(),null)
	check(not h.popup.is_empty())


func test_japan_tabs_inside_and_outside() -> void:
	for v in [k,p,w.ruler("tang")]:
		h.set_player(v.id)
		h._book()
		choose("武家与朝廷")
		eq(h.window.labels.size(),9)
		for i in 9:
			h.campaign_panel.open("japan",i)
			check(not h.window.rows.is_empty(),"第 %d 页"%i)
		h.campaign_panel.open("japan",7)
		choose("承久之乱")
		has_text(h.window.rows[1].desc,"讨幕")


func test_direct_retainer_duty_and_pledge() -> void:
	var j:=w.orient.jp
	h.set_player(p.id)
	h._book()
	h.campaign_panel.open("japan",2)
	choose("相模庄园",true)
	eq(j.houses.built(p),1)
	choose("到相模办差")
	choose("整顿巡守",true)
	h.campaign_panel.open("japan",3)
	choose("招募国府弓手",true)
	check(j.rule.men(p)>0)
	choose("招来武士",true)
	choose("收为家臣",true)
	eq(j.houses.record(p).retainers.size(),1)
	h.campaign_panel.open("japan",4,"invite:"+q.id)
	choose("许诺下次举荐",true)
	eq(j.houses.record(p).pledge,q.house)
	h.campaign_panel.open("japan",1,"seat:sagami")
	choose("举荐"+p.name,true)
	check(j.rule.judge_request(j.premier(),p.id,j.s.serial,true,[]).ok)
	eq(j.houses.leader(q.house),"")
	w.today+=95
	j.monthly([])
	eq(j.houses.record(p).arms,1)


func test_player_court_consent_and_posts() -> void:
	var j:=w.orient.jp
	var a:=j.houses.record(p)
	a.arms=5
	a.manors.sagami=2
	w.troops.recruit(p,"local_yamato_0")
	check(j.houses.invite(p,q.id,false,[]).ok)
	check(j.houses.invite(p,z.id,false,[]).ok)
	h.set_player(p.id)
	h._book()
	h.campaign_panel.open("japan",5)
	choose("请命开府",true)
	h.set_player(k.id)
	h.campaign_panel.open("japan",0)
	choose("准奏",true)
	eq(j.general(),p)
	h.set_player(p.id)
	h.campaign_panel.open("japan",6)
	choose("伊豆任官")
	choose(q.name+"任守护",true)
	eq(j.rule.levies(q),60)
	h.campaign_panel.open("japan",6)
	choose("交还兵权",true)
	eq(j.rule.levies(q),0)
	check(j.s.bakufu.is_empty())
