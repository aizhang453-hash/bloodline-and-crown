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


func residence() -> Dictionary:
	var j:=w.orient.jp
	var f:=j.premier()
	f.gold=155
	k.gold=60
	h.set_player(f.id)
	check(j.rule.request(f,j.SON,"province","izu",[]).ok)
	var t:Dictionary=j.d.terms[j.SON]
	w.today=t.arrive
	main.clock.day=w.today
	h._open_window("campaign",1,{"book":"japan","detail":"duty:"+j.SON})
	choose("出资修渠",true)
	choose("伊豆庄簿")
	choose("置办伊豆庄园",true)
	choose("登记滨田",true)
	choose("扎根伊豆")
	choose("让藤原基经留居伊豆",true)
	choose("招募庄兵",true)
	w.today=t.next
	main.clock.day=w.today
	h.campaign_panel.open("japan",1,"duty:"+j.SON)
	choose("灾户缓缴",true)
	choose("扎根伊豆")
	return t


func test_local_marriage_and_mobilize() -> void:
	var j:=w.orient.jp
	residence()
	choose("与当地豪族结亲")
	choose("请媒人走访乡里",true)
	var guest:Person=w.living[j.d.gentry.izu]
	guest.remember(h.me().id,"爱重",65,w.today+365)
	h.refresh_campaign()
	choose("与"+guest.name+"成婚",true)
	eq(w.partner_of(guest),w.people[j.SON])
	while not h.popup.is_empty():
		h.close_popup()
	h.campaign_panel.open("japan",2,"local:izu")
	choose("掌控国府")
	choose("凭庄兵把持国府",true)
	check(j.defiance.contested("izu"))
	h.set_player(k.id)
	h.campaign_panel.open("japan",0)
	choose("伊豆国府之争")
	choose("发兵追讨",true)
	h.set_player(j.FOUNDER)
	h.campaign_panel.open("japan",0)
	choose("伊豆国府之争")
	choose("出粮动员乡兵",true)
	eq(j.d.holds.izu.rally,10)
	choose("交还税簿",true)
	check(j.d.holds.is_empty())


func test_reject_then_concede() -> void:
	var j:=w.orient.jp
	var t:=residence()
	w.today=t.until-90
	main.clock.day=w.today
	choose("掌控国府")
	choose("拒交国府",true)
	choose("撤回拒交决定",true)
	choose("拒交国府",true)
	w.today=t.until
	main.clock.day=w.today
	j.tenure.monthly([])
	w.today+=91
	h.campaign_panel.open("japan",0)
	choose("伊豆国府之争")
	choose("追认并另立分家",true)
	h.set_player(k.id)
	h.campaign_panel.open("japan",0)
	choose("伊豆国府之争")
	choose("追认藤原基经领有伊豆",true)
	eq(w.by_id.izu.lord,j.SON)
	check(w.living[j.SON].house!=j.KIN)
	h.set_player(j.FOUNDER)
	h.campaign_panel.open("japan",0)
	choose("跟随藤原基经",true)
	eq(w.player,j.SON)
