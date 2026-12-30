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


func test_choose_steward_route_and_delivery() -> void:
	eq(h.window.labels.slice(0,7),["商号","商路","议会","账本","管事","同行","专营"])
	choose("商路管事")
	choose("更换管事")
	choose("委任")
	check(f.manager!=p.id)
	h.campaign_panel.open("merchant",4)
	choose("传授行艺")
	eq(f.job,"train")
	h.campaign_panel.open("merchant",1)
	choose("博德明")
	choose("查看份额")
	choose("皮革")
	eq(h.window.cargo_chart.series.size(),3)
	choose("设为常跑")
	eq(f.route.key,"leather")
	choose("发运皮革",true)
	eq(f.active,1)
	var item: Dictionary = g.s.shipments[0]
	main.clock.day = item.due
	w.today = item.due
	g.deliver([])
	h.campaign_panel.open("merchant",3)
	has_text(h.window.rows[0].desc,"交割")
	check(f.expertise.leather>=2)
	h.campaign_panel.open("merchant",4)
	eq(h.window.cargo_chart.series[0][1],f.expertise.leather)


func test_deal_licensing_and_council() -> void:
	f.trade = 8
	f.standing = 45
	f.calls.cornwall = {"leather":1}
	h.campaign_panel.open("merchant",6)
	choose("博德明")
	choose("申请专营",true)
	eq(g.s.rights.cornwall.leather.house,p.house)
	choose("放弃专营",true)
	eq(g.s.rights.cornwall,{})
	h.campaign_panel.open("merchant",2)
	choose("参选")
	check(f.election)
	h.campaign_panel.open("merchant",5)
	var target: String = g.competition.rivals(p)[0]
	choose(g.exchange.title(target))
	choose("争取合伙人",true)
	check(g.s.plans.has(p.house))
	w.today += 120
	g.competition.resolve([])
	h.refresh_campaign()
	choose("折价兼并",true)
	eq(g.competition.rivals(p).size(),1)
	check(not g.s.companies.has(target))
	h.campaign_panel.open("merchant",2)
	eq(h.window.cargo_chart.series.size(),2)


func test_market_owner_recalls_only_the_selected_good() -> void:
	var owner := w.trade.owner_of("cornwall")
	owner.prestige = 80
	f.standing = 45
	f.calls.cornwall = {"leather":2,"wool":1}
	check(g.competition.charter(p,"cornwall","leather").ok)
	check(g.competition.charter(p,"cornwall","wool").ok)
	h.close_window()
	h.set_player(owner.id)
	w.player = owner.id
	h._open_window("market",0,{"duchy":"cornwall"})
	choose("收回皮革专营",true)
	check(not g.s.rights.cornwall.has("leather"))
	eq(g.s.rights.cornwall.wool.house,p.house)
	eq(owner.prestige,50)
