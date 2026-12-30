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
	k=w.ruler("angkor")
	q=w.ruler("nanzhao")
	w.orient.s.influence=60
	k.gold=80
	q.gold=80
	q.prestige=100


func after_each() -> void:
	main.free()


func view(p:Person) -> void:
	h.set_player(p.id)
	h._open_window("campaign",4,{"book":"orient","detail":""})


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
	var m:Dictionary=w.orient.sea.state().letters.values()[0]
	w.today=m.due
	main.clock.day=w.today
	main.clock.paused=false
	w.orient.sea.daily(ev)
	main.handle_events(ev)
	check(main.clock.paused)
	eq(h.popup.get("yes",""),"查看国书")
	h._answer(now)
	if now:
		eq(h.window.detail,"reply:"+str(int(m.id)))
	else:
		check(h.window.is_empty())
		view(p)
		choose("来使")


func test_request_and_mediation_using_the_window() -> void:
	view(k)
	choose("出使太和城")
	choose("求取庇护",true)
	eq(k.gold,77)
	receive(q,false)
	choose("同意",true)
	eq(w.orient.sea.pact(k.realm).patron,q.realm)
	eq(q.gold,83)
	var t:=w.ruler("tang")
	w.warfare.declare(t,{"cb":"conquest","target":"west_lake","targets":["west_lake"],"claimant":"",
		"cost":0.0,"label":"湖区","defender":k.id,"ok":true},w.today,[],true)
	view(k)
	choose("向太和城进贡")
	choose("请求援助",true)
	receive(q)
	choose("出面调停",true)
	eq(q.prestige,90)
	receive(t)
	choose("同意白和",true)
	eq(w.warfare.wars.size(),0)
	eq(w.orient.sea.state().letters.size(),0)
	choose("使团往来")
	check(h.window.rows.size()>4)


func test_sending_a_gift_and_refusing_on_arrival() -> void:
	view(k)
	choose("出使太和城")
	choose("献方物")
	eq(k.gold,77)
	receive(q)
	choose("拒绝")
	eq(w.orient.sea.state().letters.size(),0)
	eq(q.gold,80)
	eq(k.gold,77)
