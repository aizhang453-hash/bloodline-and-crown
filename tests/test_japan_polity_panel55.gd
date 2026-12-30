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


func test_retire_as_elder_and_return_to_current_emperor() -> void:
	var j:=w.orient.jp
	var n:=j.insei.heir(k)
	k.gold=115
	h.set_player(k.id)
	h._open_window("campaign",0,{"book":"japan","detail":""})
	choose("让位与院政")
	choose("商议让位")
	choose("让位后继续扮演上皇",true)
	eq(h.me(),k)
	eq(w.me(),k)
	eq(j.throne(),n)
	choose("开设院厅",true)
	choose("延请院司")
	choose("延请"+p.name+"任院司",true)
	choose("回到院厅")
	choose("招揽北面武士")
	choose("延请"+q.name+"任北面武士",true)
	choose("回到院厅")
	choose("发院宣请掌任官",true)
	w.today+=50
	main.clock.day=w.today
	j.insei.monthly([])
	h.refresh_campaign()
	choose("裁定国司")
	choose("伊豆国司出缺")
	choose("任命藤原基经",true)
	eq(w.service.post(w.people[j.SON]),"izu")
	var ev:=[]
	w.kill(k,w.today,ev)
	main.handle_events(ev)
	eq(h.me(),n)
	eq(w.me(),n)
	eq(h.popup.title,"回到御座")


func test_retire_as_young_emperor() -> void:
	var j:=w.orient.jp
	var n:=j.insei.heir(k)
	k.gold=90
	h.set_player(k.id)
	h._open_window("campaign",0,{"book":"japan","detail":"retire"})
	choose("让位后扮演新天皇",true)
	eq(h.me(),n)
	eq(w.me(),n)
	eq(j.throne(),n)
	var i:=j.insei
	check(i.establish(k,[]).ok)
	var a:=i.house()
	check(i.decide(k,a.id,"scribe",p.id,[]).ok)
	check(i.decide(k,a.id,"guard",q.id,[]).ok)
	check(i.decide(k,a.id,"press","",[]).ok)
	h.campaign_panel.open("japan",0,"palace")
	choose("驳回院宣",true)
	check(not a.seal)
	check(a.defied>w.today)


func test_board_from_commission_to_judgement() -> void:
	var j:=w.orient.jp
	h.set_player(p.id)
	q.prestige=200
	z.prestige=200
	check(j.houses.invite(p,q.id,false,[]).ok)
	check(j.houses.invite(p,z.id,false,[]).ok)
	j.rule.install(p,"sagami",[])
	h._open_window("campaign",6,{"book":"japan","detail":""})
	choose("幕府评定")
	choose("择任执权")
	choose("请"+q.name+"任执权",true)
	choose("回到评定")
	choose("委任执权掌职",true)
	h.set_player(q.id)
	h.campaign_panel.open("japan",6)
	choose("伊豆任官")
	choose(z.name+"任地头",true)
	h.campaign_panel.open("japan",6,"board")
	choose("提请评定")
	choose("追索伊豆年贡",true)
	choose("回到评定")
	h.set_player(p.id)
	h.campaign_panel.open("japan",6,"board")
	choose("伊豆地头")
	choose("赞成提议",true)
	w.today+=92
	main.clock.day=w.today
	h.refresh_campaign()
	choose("依评定裁决",true)
	eq(j.board.steward("izu").contract,q.id)
