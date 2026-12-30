extends TestCase
const YEAR := GameDate.YEAR_DAYS
var w: World
var g: Pastures
var p: Person
var q: Person
var a: Dictionary
var h: Dictionary
var heir: Person
var events: Array


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	g = w.steppe
	p = w.ruler("kimek")
	w.player = p.id
	q = w.ruler("oguz")
	var lands := g.herds()
	for id in lands:
		g.herd(id,lands)
	a = g.s.camps.kimek
	h = g.council.state(p.realm)
	heir = w.heir(p.realm,w.today)
	p.prestige = 500
	a.stock = 205
	h.tier = 2
	events = []
	g.crown(p)


func reload_game() -> void:
	w = World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	g = w.steppe
	p = w.me()
	h = g.council.state(p.realm)
	a = g.s.camps[p.realm]
	q = w.ruler("oguz")


func sign_oguz() -> void:
	g.pacts.bind_tribute(q.realm,p.realm,true)


func dispute() -> Dictionary:
	h.seats[2] = ""
	sign_oguz()
	var score := int(g.council.trust(p,q,heir).score)
	q.remember(heir.id,"旧怨",32-score,w.today+10*YEAR)
	var x := g.succession.forecast(p)
	eq(x.kind,1)
	w.kill(p,w.today,events)
	p = w.me()
	return g.s.crises.get(p.realm,{})


func rival_court() -> Dictionary:
	h.seats = ["","","",""]
	h.losses = [w.today]
	var x := g.succession.forecast(p)
	eq(x.kind,2)
	check(x.rival!="")
	w.kill(p,w.today,events)
	p = w.me()
	return g.s.crises.get(p.realm,{})


func test_stable_succession_does_not_copy_the_old_khan() -> void:
	sign_oguz()
	var old := p.id
	var saved_renown := heir.prestige
	var x := g.succession.forecast(p)
	eq(x.kind,0)
	w.kill(p,w.today,events)
	eq(w.me(),heir)
	eq(heir.prestige,saved_renown)
	eq(g.s.winner,old)
	eq(w.ruler(g.s.lord),heir)
	eq(g.s.crises,{})
	eq(g.s.tribute.oguz.to,heir.realm)
	eq(h.outcome.kind,0)
	eq(events.filter(func(e):return e.type=="khan_change").size(),1)


func test_terms_pause_on_day_one_and_live_until_assembly() -> void:
	var x := dispute()
	eq(x.opened,w.today)
	eq(g.supporter(q.realm),"")
	check(g.s.tribute.oguz.paused)
	var stock := int(a.stock)
	g.pacts.collect(events)
	eq(stock,a.stock)
	check(g.succession.concede(p,q.realm,"relief","",x.opened,events).ok)
	check(not g.succession.concede(p,q.realm,"stock","",x.opened,events).ok)
	check(not g.succession.assemble(p,x.opened,true,events).ok)
	var score := g.succession.vote(p,x,q.realm,true)
	reload_game()
	eq(g.succession.vote(p,g.s.crises.kimek,q.realm,true),score)
	eq(g.s.tribute.oguz.rate,2)
	eq(g.s.crises.kimek.pending.oguz.value,22)
	w.today += 90
	p.prestige = 120
	q.remember(p.id,"曾一同作战",20,w.today+YEAR)
	check(g.succession.vote(p,g.s.crises.kimek,q.realm,true)>=42)
	check(g.succession.assemble(p,x.opened,true,events).ok)
	check(not g.s.tribute.oguz.paused)
	eq(g.s.tribute.oguz.rate,2)
	if g.s.crises.has(p.realm):
		g.council.fill(p)
		for i in 4:
			var q2 := g.council.seat(p,i)
			if q2!=null:
				q2.remember(p.id,"保住家业",60,w.today+YEAR)
		w.today+=275
		g.succession.monthly(events)
	eq(g.s.crises,{})
	check(not g.succession.assemble(p,x.opened,true,events).ok)


func test_ceding_a_winter_pasture_is_permanent() -> void:
	var x := dispute()
	var lands := g.succession.spare(p)
	var place: String = lands[0]
	check(not g.succession.concede(p,q.realm,"pasture",w.realms[p.realm].capital,x.opened,events).ok)
	check(g.succession.concede(p,q.realm,"pasture",place,x.opened,events).ok)
	eq(w.by_id[place].holder,q.realm)
	eq(w.by_id[place].lord,q.id)
	w.today += 180
	g.succession.monthly(events)
	eq(w.by_id[place].holder,q.realm)
	check(not g.s.tribute.oguz.paused)


func test_irreconcilable_chief_can_leave_immediately() -> void:
	sign_oguz()
	q.remember(heir.id,"世仇",-125,w.today+5*YEAR)
	w.kill(p,w.today,events)
	check(not g.s.tribute.has("oguz"))
	check("oguz" in h.outcome.left)
	g.succession.settle("kimek",true,events)
	check(not g.s.tribute.has("oguz"))
	check(w.realms.has("oguz"))


func test_rival_establishes_a_real_court_and_loses_the_war() -> void:
	var n := w.counties_of(p.realm).size()
	var x := rival_court()
	check(w.realms.has(x.rival))
	var r := w.ruler(x.rival)
	eq(w.counties_of(p.realm).size()+w.counties_of(r.realm).size(),n)
	check(w.is_landed(r))
	check(not g.succession.concede(p,r.realm,"stock","",x.opened,events).ok)
	eq(w.warfare.wars,[])
	p.prestige = 200
	check(g.succession.duel(p,p.realm,x.opened,events).ok)
	var id := int(x.war)
	check(not g.succession.duel(p,p.realm,x.opened,events).ok)
	reload_game()
	var war := w.warfare.war_by_id(id)
	eq(war.cb,"khan")
	w.warfare.end_war(war,"attacker",w.today,events)
	eq(g.s.crises,{})
	eq(g.s.lord,p.realm)
	check(w.realms.has(r.realm))
	check(w.counties_of(p.realm).size()<n)
	check(not w.ruler(r.realm).claims.has("realm:kimek"))


func test_winning_challenger_takes_title_without_annexation() -> void:
	var x := rival_court()
	var rival := w.ruler(x.rival)
	var rid := p.realm
	rival.prestige = 100
	check(g.succession.duel(rival,rid,x.opened,events).ok)
	w.warfare.end_war(w.warfare.war_by_id(int(x.war)),"attacker",w.today,events)
	eq(g.s.lord,rival.realm)
	eq(w.me(),p)
	eq(w.ruler(rid),p)
	check(g.s.founders.size()==1)


func test_fragmentation_opens_the_way_to_another_khan() -> void:
	sign_oguz()
	h.seats = ["","","",""]
	h.losses = [w.today,w.today,w.today]
	h.disaster = w.today+80
	a.stock = 30
	eq(g.succession.forecast(p).kind,3)
	w.kill(p,w.today,events)
	eq(h.outcome.kind,3)
	check(w.is_landed(heir))
	eq(g.s.tribute,{})
	eq(g.s.lord,"")
	eq(g.s.winner,"")
	var newp := w.ruler("kirghiz")
	newp.prestige = 800
	g.s.camps.kirghiz.stock = 250
	for id in ["shiwei","karluk","oguz"]:
		g.s.oaths[id] = {"to":"kirghiz","until":w.today+YEAR}
	check(g.proclaim(newp,events).ok)
	eq(g.s.winner,newp.id)
	eq(g.s.founders[0].id,p.id)
	check(not g.proclaim(newp,events).ok)


func test_offices_promotions_and_specific_pledge() -> void:
	sign_oguz()
	var c := g.council
	var old := c.seat(p,0)
	var opinion := int(old.opinion_of(p).total)
	check(c.appoint(p,0,q.id).ok)
	check(old.opinion_of(p).total<opinion)
	check(not c.appoint(p,1,q.id).ok)
	check(not c.appoint(p,0,old.id).ok)
	var authority := p.prestige
	check(c.promote(p).ok)
	eq(h.tier,3)
	eq(p.prestige,authority-120)
	check(not c.promote(p).ok)
	var base := int(c.trust(p,q,heir).score)
	check(not c.mentor(p,old.id).ok)
	check(c.mentor(p,heir.id).ok)
	eq(c.trust(p,q,heir).score,base+8)
	check(not c.mentor(p,heir.id).ok)
	check(c.pledge(p,heir.id,q.id).ok)
	eq(c.trust(p,q,heir).score,base+38)
	eq(a.stock,195)
	check(not c.pledge(p,heir.id,q.id).ok)
	w.today+=5*YEAR
	eq(c.trust(p,q,heir).score,base+8)
	a.stock=250
	check(c.promote(p).ok)
	eq(h.tier,4)


func test_tribute_only_paid_once_and_locked_until_fifth_year() -> void:
	q.remember(p.id,"两家通好",70,w.today+6*YEAR)
	check(not g.pacts.offer(p,q.realm,true,"old").ok)
	check(g.pacts.offer(p,q.realm,true,q.id).ok)
	var t: Dictionary = g.s.tribute.oguz
	eq(w.warfare.truce_until(p.realm,q.realm),t.lock)
	eq(t.rate,4)
	var old := int(g.s.camps.oguz.stock)
	g.pacts.collect(events)
	eq(a.stock,209)
	eq(g.s.camps.oguz.stock,old-4)
	reload_game()
	g.pacts.collect(events)
	eq(a.stock,209)
	q.prestige=60
	check(not g.pacts.alter(q,q.realm,"exit",int(t.since),events).ok)
	w.today += YEAR
	g.s.camps.oguz.stock=20
	g.pacts.collect(events)
	eq(g.s.camps.oguz.stock,20)
	eq(g.s.tribute.oguz.arrears,1)
	w.today = int(t.lock)
	check(g.pacts.alter(q,q.realm,"exit",int(t.since),events).ok)
	eq(q.prestige,15)
	check(not g.s.tribute.has("oguz"))


func test_protection_sends_one_call_without_forcing_player_to_fight() -> void:
	sign_oguz()
	var wf := w.warfare
	var enemy := w.ruler("kirghiz")
	var goal: String = w.realms[q.realm].capital
	var offer := wf._opt(enemy,q,"conquest","county:"+goal,[goal],"",0,"争夺牧地")
	check(wf.declare(enemy,offer,w.today,events,true).ok)
	var war: Dictionary = wf.wars.back()
	eq(wf.side(war,p.id),0)
	var calls := events.filter(func(e):return e.type=="ally_call" and e.ally==p.id)
	eq(calls.size(),1)
	if not calls.is_empty():
		eq(calls[0].side,-1)
		check(calls[0].get("tribute",false))
	wf.join(war,p,-1)
	eq(wf.side(war,p.id),-1)
	wf.end_war(war,"defender",w.today,events)
	eq(g.council.defeats(g.council.state(enemy.realm)),1)


func test_shortage_real_herds_and_a_rushed_vote() -> void:
	var x := dispute()
	g.s.camps.oguz.stock = 90
	check(not g.succession.concede(p,q.realm,"stock","",x.opened,events).ok)
	g.s.camps.oguz.stock = 50
	check(g.succession.concede(p,q.realm,"stock","",x.opened,events).ok)
	eq(a.stock,180)
	eq(g.s.camps.oguz.stock,75)
	p.prestige = 100
	w.today = int(x.next)
	q.remember(p.id,"不肯赴会",-100,w.today+YEAR)
	check(g.succession.vote(p,x,q.realm,true)<42)
	check(g.succession.assemble(p,x.opened,true,events).ok)
	check(not g.s.tribute.has(q.realm))
	check(q.realm in x.left)


func test_years_of_deadlock_dissolve_the_throne() -> void:
	var x := rival_court()
	var rival: String = x.rival
	for i in 7:
		w.today = int(x.next)+90
		g.succession.round_at(p,x,false,events)
		if i<6:
			check(g.s.crises.has(p.realm))
	check(w.today-int(x.opened)>4*YEAR)
	eq(g.s.crises,{})
	eq(g.s.lord,"")
	check(w.realms.has(rival))
	check(w.realms.has(p.realm))
	check(not g.succession.duel(p,p.realm,x.opened,events).ok)


func test_refuge_and_rented_pasture_after_losing_the_last_county() -> void:
	var place: String = a.at
	a.stock = 65
	p.gold = 14
	for d in w.counties_of(p.realm).duplicate():
		w.transfer_county(d,q.realm,q,w.today,events)
	check(not w.is_landed(p))
	check(g.s.refuge.has(p.id))
	eq(g.s.lord,"")
	check(w.service.begin(p,place).ok)
	q.remember(p.id,"招抚流民",80,w.today+YEAR)
	var old := q.gold
	check(g.borrow(p,place).ok)
	eq(q.gold,old+6)
	eq(p.gold,8)
	check(not g.borrow(p,place).ok)
	w.today+=91
	g.wander()
	eq(g.s.refuge[p.id].stock,69)
	w.today=GameDate.to_day(868,12,1)
	g.wander()
	eq(g.s.refuge[p.id].stock,57)


func test_winter_warning_can_be_avoided_by_moving() -> void:
	w.today=GameDate.to_day(867,9,1)
	var start: String = a.at
	g.s.weather={"year":867,"at":start,"start":w.today+80}
	var at: String = g.herds()[p.realm][1]
	var cost := maxi(1,3-g.council.benefit(p,3))
	check(g.manage(p,"move",at).ok)
	eq(a.stock,205-cost)
	check(not g.manage(p,"move",start).ok)
	w.today=GameDate.to_day(867,12,1)
	g.winter(p.realm,a,events)
	eq(h.disaster,0)
	check(g.manage(p,"move",start).ok)
	g.winter(p.realm,a,events)
	eq(h.disaster,w.today+170)
	check("正逢牧灾" in g.succession.forecast(p).reasons)


func test_exact_threshold_uses_the_support_shown_before_the_fee() -> void:
	var x := dispute()
	p.prestige = 120
	w.today = int(x.next)
	q.remember(p.id,"同心",42-g.succession.vote(p,x,q.realm,true),w.today+YEAR)
	eq(g.succession.vote(p,x,q.realm,true),42)
	check(g.succession.assemble(p,x.opened,true,events).ok)
	check(g.s.tribute.has(q.realm))
	if g.s.tribute.has(q.realm):
		check(not g.s.tribute[q.realm].paused)
	eq(x.backing,1)


func test_second_death_during_the_war_keeps_the_same_campaign() -> void:
	var x := rival_court()
	var child := w.make_noble(p.culture,false,1,w.today,p.rite)
	child.father=p.id
	child.house=p.house
	w._register(child)
	p.prestige=170
	check(g.succession.duel(p,p.realm,x.opened,events).ok)
	var id := int(x.war)
	w.today+=10
	w.kill(p,w.today,events)
	eq(w.ruler("kimek"),child)
	eq(g.s.crises.kimek.war,id)
	eq(g.s.crises.kimek.heir,child.id)
	var war := w.warfare.war_by_id(id)
	eq(war.attacker,child.id)
	eq(w.warfare.wars.size(),1)
	w.warfare.end_war(war,"attacker",w.today,events)
	eq(g.s.crises,{})
	eq(g.s.lord,"kimek")


func test_vanished_challenger_is_not_kept_as_a_war_target() -> void:
	var x := rival_court()
	p.prestige = 180
	check(g.succession.duel(p,p.realm,x.opened,events).ok)
	var id := int(x.war)
	for place in w.counties_of(x.rival).duplicate():
		w.transfer_county(place,q.realm,q,w.today,events)
	g.succession.monthly(events)
	eq(x.rival,"")
	eq(x.war,0)
	check(w.warfare.war_by_id(id).is_empty())
	check(not g.succession.duel(p,p.realm,x.opened,events).ok)


func test_pre_update_save_keeps_old_oath_and_builds_missing_seats() -> void:
	var state := w.to_save()
	var expiry := w.today+25*YEAR
	var legacy := {"camps":{"kimek":a},"oaths":{"oguz":{"to":"kimek","until":expiry}},"winner":p.id,"lord":p.realm,"name":p.name,"day":w.today,"last":-1,"news":[],"temujin":""}
	state.steppe = legacy
	w = World.from_save(JSON.parse_string(JSON.stringify(state,"",false,true)))
	g = w.steppe
	eq(g.supporter("oguz"),"kimek")
	eq(g.s.oaths.oguz.until,expiry)
	eq(g.s.halls.kimek.seats.size(),4)
	eq(g.s.camps.kimek.stock,205)
	eq(g.s.tribute,{})
	w.today = expiry
	eq(g.supporter("oguz"),"")


func test_non_nomad_tribute_transfers_only_money() -> void:
	var rid: String = w.by_id.shash.holder
	var lord := w.ruler(rid)
	check(w.realms[rid].government!="nomad")
	g.pacts.bind_tribute(rid,p.realm,false,6)
	lord.gold=28
	var treasury := p.gold
	g.pacts.collect(events)
	eq(lord.gold,22)
	eq(p.gold,treasury+6)
	eq(a.stock,205)
	eq(g.s.tribute[rid].kind,"gold")
