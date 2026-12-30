extends TestCase
var main:Node
var h:Hud
var w:World
var k:Person
var q:Person


func before_each() -> void:
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	main.close_panel()
	main.clock.paused=true
	w=main.world
	h=main.hud
	k=w.ruler("abbasid")
	q=w.ruler("saffarid")
	k.prestige=100
	k.gold=80
	q.gold=80
	q.prestige=100


func after_each() -> void:
	main.free()


func view(p:Person) -> void:
	h.set_player(p.id)
	h._open_window("campaign",0,{"book":"east","detail":""})


func choose(label:String,confirm:=false) -> void:
	for i in h.window.rows.size():
		var row:Dictionary=h.window.rows[i]
		if row.ok and row.name.contains(label):
			h.window.page=int(i/h._win_rows())
			h._choose_row(i)
			if confirm:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"找不到操作"+label)


func receive(p:Person,now:=true) -> void:
	h.close_window()
	h.set_player(p.id)
	var ev:=[]
	var m:Dictionary=w.east.struggle.state().mail.values()[0]
	w.today=m.due
	main.clock.day=w.today
	main.clock.paused=false
	w.east.struggle.daily(ev)
	main.handle_events(ev)
	check(main.clock.paused)
	eq(h.popup.get("yes",""),"查看国书")
	h._answer(now)
	if now:
		eq(h.window.detail,"reply:"+str(int(m.id)))
	else:
		check(h.window.is_empty())
		view(p)
		choose("来信")


func test_counteroffer_in_both_courts() -> void:
	view(q)
	choose("总督敕书")
	choose("奉名请任",true)
	eq(q.gold,77)
	receive(k,false)
	choose("改索岁贡",true)
	eq(k.prestige,90)
	eq(k.gold,80)
	receive(q)
	choose("应允",true)
	eq(q.gold,71)
	eq(k.gold,86)
	choose("总督敕书")
	choose("交还敕书",true)
	check(w.east.struggle.state().patents.is_empty())
	eq(q.prestige,98)


func test_bilateral_pact_and_decline() -> void:
	var b:=w.ruler("samanid")
	var peer:=w.ruler("tahirid")
	b.gold=100
	b.prestige=100
	peer.prestige=80
	view(b)
	choose("邀约互保")
	choose("邀请"+peer.name,true)
	receive(peer)
	choose("应允",true)
	eq(w.warfare.truce_until(peer.realm,b.realm),w.today+3*GameDate.YEAR_DAYS)
	eq(b.prestige,90)
	eq(peer.prestige,70)
	view(q)
	choose("总督敕书")
	choose("纳贡请任",true)
	receive(k)
	choose("回绝")
	eq(q.gold,77)
	eq(k.gold,80)
	check(w.east.struggle.state().mail.is_empty())


func test_open_panel_tracks_new_phase() -> void:
	view(q)
	choose("局势推移")
	var ev:=[]
	var g:=w.east.struggle
	g.shift(12,"诸家息兵")
	w.today=g.state().due
	main.clock.day=w.today
	g.daily(ev)
	main.handle_events(ev)
	check(h.window.summary.begins_with("波斯安定"))
	choose("返回局势")
	choose("各家立场")
	check(h.window.rows.size()>=9)
