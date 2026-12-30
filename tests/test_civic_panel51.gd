extends TestCase
var main: Node
var w: World
var h: Hud
var p: Person
var g: MerchantHouses
var f: Dictionary


func before_each() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	main.close_panel()
	w = main.world
	h = main.hud
	main._on_county_clicked(w.by_id.london.index)
	h._start_merchant()
	p = h.me()
	p.gold = 150
	g = w.merchants
	f = g.shop(p)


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


func test_cast_vote_and_fund_a_seat() -> void:
	eq(h.window.labels.slice(7),["同盟","封地"])
	h.campaign_panel.open("merchant",2)
	choose("参选")
	choose("九席选情")
	choose("行商代表",true)
	eq(g.civic.home(p).pledges.size(),1)
	choose("返回议会")
	choose("议会提案")
	choose("施政方向")
	choose("行会兴业",true)
	var d := g.civic.home(p)
	check(not d.debate.is_empty())
	h.campaign_panel.open("merchant",2)
	choose("参与表决")
	eq(h.window.cargo_chart.series[0][1],4)
	choose("行商代表",true)
	eq(h.window.cargo_chart.series[0][1],5)
	w.today = d.debate.due
	g.civic.daily([])
	eq(d.style,"guild")
	eq(d.coffers,16)


func test_landed_and_merchant_navigation() -> void:
	for i in 3:
		w.trade.clear_freight()
		check(g.ship(p,"bodmin","leather").ok)
		w.today+=30
		g.deliver([])
		if i==0:
			g.expand(p,"bodmin")
	h.campaign_panel.open("merchant",8)
	choose("彭威斯")
	choose("赈济彭威斯",true)
	choose("请封彭威斯",true)
	eq(f.petition.at,"penwith")
	w.today+=30
	var ev := []
	g.civic.daily(ev)
	main.handle_events(ev)
	eq(h.player,"cornwall")
	eq(h.popup.title,"商人受封")
	h.close_popup()
	h.campaign_panel.open("merchant",8)
	choose("管理领地")
	eq(h.window.kind,"realm")
	var i: int = h.window.rows.find_custom(func(row):return row.type=="merchant_house")
	check(i>=0)
	if i>=0:
		h._choose_row(i)
		eq(h.window.book,"merchant")
		eq(h.window.tab,0)
		choose("领地与家业")
		choose("彭威斯")
		eq(h.window.kind,"land")


func test_alliance_invitation_and_prompt() -> void:
	f.calls.cornwall={"leather":4}
	f.posts.bodmin=w.today
	h.campaign_panel.open("merchant",7)
	choose("邀请盟城")
	choose("与博德明结盟",true)
	var d := g.civic.home(p)
	for i in 9:
		if not g.civic.ballot(p,d.debate).rows[i].yes:
			g.civic.persuade(p,i,int(d.debate.opened),true)
	w.today+=90
	g.civic.daily([])
	var l := g.pacts.league(f.home)
	eq(l.leader,"london")
	l.unity=50
	w.warfare.sieges.bodmin={"by":w.ruler("wessex").id,"days":1,"sick":0,"starve":1,"progress":2.0}
	var ev := []
	g.pacts.daily(ev)
	main.handle_events(ev)
	eq(h.popup.kind,"ask")
	eq(h.popup.yes,"拨款援防")
	var money := p.gold
	h._answer(true)
	eq(d.coffers,4)
	eq(p.gold,money)
	check(l.requests.is_empty())
	eq(w.warfare.sieges.bodmin.starve,0)
	eq(w.warfare.wars.size(),0)


func test_escheat_keeps_family_business() -> void:
	var lord := w.ruler("cornwall")
	var kin: Person = w.house_members(p.house).filter(func(q):return q!=p and q.alive)[0]
	kin.female = true
	w.realms.cornwall.gender_law = "male_only"
	check(w.grant_county(lord,w.by_id.penwith,p,w.today,[]).ok)
	h.sync_player()
	eq(Succession.distribution(w,p,w.today).heir,null)
	var events := []
	w.kill(p,w.today,events)
	main.handle_events(events)
	eq(w.by_id.penwith.lord,lord.id)
	eq(w.player,kin.id)
	eq(h.player_id,kin.id)
	eq(f.master,kin.id)
	check(not w.is_landed(kin))
	eq(h.popup.get("title",""),"商号交接")
	check(not h.popup.get("over",false))
	eq(h._popup_queue.filter(func(e):return e.get("kind","")=="vassal_over").size(),0)
