extends TestCase
var main:Node
var h:Hud
var w:World
var p:Person


func before_each()->void:
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off","generate_families":"ai"},7)
	main.close_panel()
	w=main.world
	h=main.hud
	main._on_county_clicked(w.by_id.zarang.index)
	h._start_founder()
	var f:Variant=h.founder
	f.d.p.base_skills.learning=15
	f.act("married")
	f.act("step:sons:1")
	f.act("ready")
	f.act("ready")
	p=w.me()
	main.close_panel()


func after_each()->void:
	main.free()


func tab(n:int)->void:
	h._open_window("campaign",n,{"book":"service","detail":""})


func pick(label:String,confirm:=false)->void:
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


func test_family_and_hire_on_the_board()->void:
	tab(0)
	pick("分派同伴")
	pick("掌书")
	pick("交给"+p.living_spouse().name)
	eq(w.service.company.officer(p,"scribe"),p.living_spouse())
	tab(6)
	pick("领路人")
	pick("招募当地",true)
	check(w.service.company.officer(p,"guide")!=null)
	eq(p.gold,7)
	tab(1)
	check(h.window.rows.any(func(r):return r.desc.contains("加酬")))


func test_can_pack_and_move()->void:
	tab(7)
	pick("就地采集")
	var a:=w.service.camp(p)
	check(a.stores>24)
	pick("去"+w.by_id.karkuya.name)
	pick("迁往",true)
	eq(a.job.kind,-1)
	tab(0)
	check(h.window.rows[0].name.contains("全营"))
	w.today=a.job.arrival
	w.service.daily([])
	eq(a.at,"karkuya")
	eq(a.done,0)


func test_live_invitation_to_completed_patronage()->void:
	var host:=w.ruler("saffarid")
	host.gold=40
	w.today=World.Chronicle.by_id.rh_868_zarang.at
	main.clock.day=w.today
	main.clock.paused=false
	var ev:=[]
	w.chronicle.on_day(w,w.today,ev)
	main.handle_events(ev.filter(func(e):return e.type=="chronicle" and e.entry.id=="rh_868_zarang"))
	eq(h.popup.get("kind",""),"story")
	check(main.clock.paused)
	h._pick_story(1)
	tab(8)
	eq(host.gold,32)
	var a:=w.service.camp(p)
	check(h.window.rows[0].name.contains("撰写"))
	w.today=a.job.until
	w.service.daily([])
	host.remember(p.id,"信任",55,w.today+1000,true)
	tab(8)
	pick("请求接济",true)
	eq(host.gold,30)
	eq(a.stores,38)


func test_manual_from_each_side()->void:
	var host:=w.ruler("saffarid")
	host.gold=40
	tab(8)
	pick("入廷讲读",true)
	eq(host.gold,24)
	eq(w.service.camp(p).job.kind,-2)
	var other:=w.ruler("wessex")
	other.gold=40
	h.set_player(other.id)
	tab(0)
	pick("延请文士")
	pick("撰写颂辞",true)
	check(w.service.patron.record(other).active)
	eq(other.gold,32)


func test_absent_or_deceased_companion_has_a_reason()->void:
	var q:=p.living_spouse()
	var c:=w.service.company
	check(c.assign(p,"scribe",q).ok)
	q.prisoner_of="someone"
	tab(6)
	check(h.window.rows[2].desc.contains("不在营中"))
	eq(c.strength(p,"scribe"),0)
	q.prisoner_of=""
	w.kill(q,w.today,[])
	tab(6)
	check(h.window.rows[2].desc.contains("去世"))
	eq(c.strength(p,"scribe"),0)
	pick("掌书")
	pick("招募当地",true)
	tab(6)
	check(not h.window.rows[2].desc.contains("去世"))
	check(c.officer(p,"scribe")!=null)
