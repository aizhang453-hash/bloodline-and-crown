extends TestCase
var w: World
var p: Person
var g: MerchantHouses
var f: Dictionary
var d: Dictionary
var c: MerchantHouses.Civic


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	g = w.merchants
	p = g.start("london")
	p.gold = 170
	w.player = p.id
	f = g.shop(p)
	c = g.civic
	d = c.home(p)


func restore() -> void:
	w = World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	g = w.merchants
	p = w.me()
	f = g.shop(p)
	c = g.civic
	d = c.home(p)


func commerce(n:=3) -> void:
	for i in n:
		w.trade.clear_freight()
		check(g.ship(p,"bodmin","leather").ok)
		w.today += 30
		g.deliver([])
		if i==0:
			check(g.expand(p,"bodmin").ok)


func promise() -> void:
	for i in 9:
		if not c.ballot(p,d.debate).rows[i].yes:
			check(c.persuade(p,i,int(d.debate.opened),true).ok)


func pass_bill(kind: String, key: String) -> void:
	w.today = maxi(w.today,int(d.next_bill))
	var res := c.propose(p,kind,key)
	check(res.ok,res.text)
	if not res.ok:
		return
	promise()
	w.today += 90
	c.daily([])


func test_nine_seats_and_canvass_expire() -> void:
	check(not c.canvass(p,0,0).ok)
	check(g.campaign(p).ok)
	var votes := g.board(p)
	eq(votes[0]+votes[1]+votes[2],9)
	for i in 3:
		check(c.canvass(p,i,0).ok)
		check(not c.canvass(p,i,0).ok)
	check(not c.canvass(p,3,0).ok)
	eq(g.board(p)[0],3)
	eq(d.coffers,32)
	eq(p.gold,153)
	restore()
	eq(g.board(p)[0],3)
	w.today = d.term
	g.monthly([])
	eq(d.round,1)
	eq(d.pledges,{})
	check(not f.office)
	eq(d.poll.votes[0],3)
	check(g.campaign(p).ok)
	check(not c.canvass(p,4,0).ok)


func test_ballot_changes_and_saved_deadline() -> void:
	var original := int(d.term)
	check(c.propose(p,"years","5").ok)
	check(not c.propose(p,"years","7").ok)
	eq(p.gold,168)
	var first := int(d.debate.opened)
	check(c.persuade(p,0,first,false).ok)
	check(not c.ballot(p,d.debate).rows[0].yes)
	promise()
	eq(c.ballot(p,d.debate).yes,9)
	check(not c.persuade(p,8,first,false).ok)
	w.today += 89
	c.daily([])
	eq(d.years,3)
	restore()
	w.today += 1
	c.daily([])
	c.daily([])
	eq(d.years,5)
	eq(d.term,original)
	eq(d.annals.size(),1)
	check(not c.propose(p,"years","7").ok)
	check(not c.persuade(p,0,first,false).ok)
	w.today = d.term
	g.monthly([])
	eq(d.term,w.today+5*g.YEAR)


func test_threshold_rejection_and_budget_recheck() -> void:
	pass_bill("need","9")
	eq(d.need,9)
	w.today = d.next_bill
	check(c.propose(p,"style","civic").ok)
	eq(d.debate.need,9)
	c.persuade(p,0,int(d.debate.opened),false)
	w.today += 90
	c.daily([])
	eq(d.style,"common")
	eq(d.coffers,20)
	w.today = d.next_bill
	check(c.propose(p,"style","guild").ok)
	promise()
	f.standing=45
	d.coffers=4
	eq(c.ballot(p,d.debate).yes,9)
	w.today += 90
	c.daily([])
	eq(d.coffers,4)
	eq(d.style,"common")
	has_text(d.annals[0].line,"搁置")
	check(not c.propose(p,"style","port").ok)


func test_city_policies_in_receipts_and_health() -> void:
	var x := g.offer(p,"bodmin","leather")
	pass_bill("style","guild")
	eq(d.coffers,12)
	eq(g.offer(p,"bodmin","leather").xp,x.xp+1)
	var shipment := g.ship(p,"bodmin","leather")
	check(shipment.ok,shipment.text)
	w.today += 20
	g.deliver([])
	eq(f.expertise.get("leather",0),x.xp+1)
	var start: int = w.memory.plagues.protection(w.by_id.london).total
	pass_bill("act","health")
	eq(w.memory.plagues.protection(w.by_id.london).total,mini(50,start+15))
	var s := g.exchange.strength(p,"bodmin","leather")
	d.coffers += 10
	check(not c.propose(p,"act","fair").ok)
	w.today=d.end
	eq(w.memory.plagues.protection(w.by_id.london).total,start)
	eq(g.exchange.strength(p,"bodmin","leather"),s+5)
	pass_bill("style","civic")
	eq(c.works_price(d),11)


func test_npc_debate_and_separate_office() -> void:
	w.today=d.ai_day
	g.monthly([])
	check(not d.debate.is_empty())
	check(not d.debate.stance)
	check(d.debate.sponsor!=p.house)
	var first := int(d.debate.opened)
	c.persuade(p,0,first,true)
	check(d.debate.stance)
	f.standing=45
	g.campaign(p)
	g.elect(p,f,[])
	check(f.office)
	var events := []
	w.kill(p,w.today,events)
	check(f.master!=p.id)
	check(not f.office)
	eq(d.speaker,"")
	eq(d.term,w.today+90)
	eq(d.debate.opened,first)
	check(g.shop(w.living[f.master])==f)


func test_old_city_keeps_cash_term_and_office() -> void:
	var old := w.to_save()
	var city: Dictionary = old.merchants.cities.london
	var term: int = city.term
	for key in ["style","years","need","annals","poll","pledges","speaker","debate","next_bill","ai_day","end","edict","next_edict"]:
		city.erase(key)
	old.merchants.erase("leagues")
	var re := World.from_save(JSON.parse_string(JSON.stringify(old,"",false,true)))
	var start := re.merchants.civic.home(re.me())
	eq(start.term,term)
	eq(start.need,5)
	eq(start.years,3)
	eq(start.coffers,20)
	eq(start.style,"common")
	eq(re.merchants.s.leagues,{})
	check(start.speaker in start.rivals)


func test_grant_from_trade_and_succession() -> void:
	var lord := w.ruler("cornwall")
	check(not g.grants.request(p,"penwith",lord.id).ok)
	commerce()
	check("penwith" in g.grants.holdings(p))
	check(not "bodmin" in g.grants.holdings(p))
	check(not g.grants.request(p,"bodmin",lord.id).ok)
	check(not g.grants.request(p,"penwith",lord.id).ok)
	var gold := p.gold
	check(g.grants.serve(p,"penwith",lord.id).ok)
	check(not g.grants.serve(p,"tintagel",lord.id).ok)
	eq(p.gold,gold-8)
	check(g.grants.request(p,"penwith",lord.id).ok)
	check(not g.grants.request(p,"tintagel",lord.id).ok)
	w.today += 29
	c.daily([])
	check(not w.is_landed(p))
	restore()
	var events := []
	w.today += 1
	c.daily(events)
	c.daily(events)
	eq(events.filter(func(e):return e.type=="merchant_grant").size(),1)
	check(w.is_landed(p))
	eq(w.by_id.penwith.lord,p.id)
	eq(w.liege_of(p),w.ruler("cornwall"))
	eq(p.liege_realm,"cornwall")
	check(not g.grants.request(p,"tintagel",w.ruler("cornwall").id).ok)
	var expected: Person = Succession.distribution(w,p,w.today).heir
	check(expected!=null)
	f.standing=45
	g.campaign(p)
	g.elect(p,f,[])
	check(f.office)
	g.elect(p,f,[])
	check(not f.office)
	eq(w.by_id.penwith.lord,p.id)
	check(f.posts.has("bodmin"))
	events.clear()
	w.kill(p,w.today,events)
	eq(f.master,expected.id)
	eq(w.by_id.penwith.lord,expected.id)
	eq(w.player,expected.id)
	check(not f.office)
	eq(events.filter(func(e):return e.type=="vassal_succession").size(),1)
	check(not events.any(func(e):return e.type=="office_heir"))


func test_grant_rechecks_liege_and_occupation() -> void:
	commerce(6)
	var lord := w.ruler("cornwall")
	check(g.grants.request(p,"penwith",lord.id).ok)
	w.by_id.penwith.occupier="wessex"
	w.today += 30
	c.daily([])
	check(not w.is_landed(p))
	w.by_id.penwith.occupier=""
	check(g.grants.request(p,"penwith",lord.id).ok)
	var rival := g.competition.rival(p,g.competition.rivals(p)[0])
	check(w.grant_county(lord,w.by_id.penwith,rival,w.today,[]).ok)
	w.today += 30
	c.daily([])
	eq(w.by_id.penwith.lord,rival.id)
	check(not w.is_landed(p))
	check(f.petition.is_empty())


func test_grant_does_not_pass_to_applicants_heir() -> void:
	commerce(6)
	var king := w.ruler("cornwall")
	check(g.grants.request(p,"penwith",king.id).ok)
	w.kill(p,w.today,[])
	eq(f.petition,{})
	w.today += 30
	c.daily([])
	eq(w.by_id.penwith.lord,king.id)
	eq(f.petition,{})
	check(not w.is_landed(w.me()))


func test_league_invite_and_old_contract() -> void:
	check(not c.propose(p,"invite","bodmin").ok)
	commerce()
	check(c.propose(p,"invite","bodmin").ok)
	promise()
	w.today += 89
	w.trade.clear_freight()
	var x := g.offer(p,"bodmin","leather")
	check(g.ship(p,x.at,x.key).ok)
	var before := p.gold
	eq(x.allied,0)
	w.today+=1
	c.daily([])
	var l := g.pacts.league(f.home)
	eq(l.members,["london","bodmin"])
	eq(l.unity,0)
	eq(g.offer(p,x.at,x.key).allied,1)
	w.today=x.due
	g.deliver([])
	eq(l.flow,0)
	eq(p.gold,before+x.sales)
	w.trade.clear_freight()
	var next := g.offer(p,x.at,x.key)
	check(g.ship(p,x.at,x.key,next).ok)
	w.today=next.due
	g.deliver([])
	eq(l.flow,1)
	eq(l.shares.london,1)
	w.today=l.next_month
	g.pacts.monthly([])
	eq(l.unity,3)
	g.pacts.monthly([])
	eq(l.unity,3)
	eq(l.flow,0)
	w.today+=31
	g.pacts.monthly([])
	eq(l.unity,2)


func test_league_sharing_leadership_and_exit() -> void:
	commerce()
	pass_bill("invite","bodmin")
	var l := g.pacts.league("london")
	check(not g.pacts.lesson(p,"bodmin","leather").ok)
	l.unity=80
	var old := int(f.expertise.leather)
	check(g.pacts.lesson(p,"bodmin","leather").ok)
	eq(f.expertise.leather,old+2)
	check(not g.pacts.lesson(p,"bodmin","leather").ok)
	eq(g.pacts.earning("london","bodmin"),4)
	pass_bill("handover","bodmin")
	eq(l.leader,"bodmin")
	eq(g.pacts.earning("london","bodmin"),3)
	check(not g.pacts.option(p,"claim","london").why.is_empty())
	l.shares.london = 3
	pass_bill("claim","london")
	eq(l.leader,"london")
	w.by_id.bodmin.occupier="wessex"
	eq(g.pacts.earning("london","bodmin"),0)
	check(not g.pacts.option(p,"leave","london").why.is_empty())
	w.by_id.bodmin.occupier=""
	pass_bill("leave","london")
	eq(g.s.leagues,{})
	eq(g.pacts.earning("london","bodmin"),0)
	check(f.posts.has("bodmin"))


func test_league_stops_sending_when_siege_ends() -> void:
	commerce()
	pass_bill("invite","bodmin")
	var l := g.pacts.league(f.home)
	var ev := []
	w.warfare.sieges.bodmin={"by":w.ruler("wessex").id,"days":1,"sick":0,"starve":1,"progress":2.0}
	l.unity=19
	g.pacts.daily(ev)
	eq(ev,[])
	l.unity=20
	g.pacts.daily(ev)
	g.pacts.daily(ev)
	eq(ev.size(),1)
	var sum := int(d.coffers)
	var when := w.today
	restore()
	l = g.pacts.league(f.home)
	eq(l.requests.size(),1)
	d.coffers=2
	check(not g.pacts.answer(p,"bodmin",when,true).ok)
	d.coffers=sum
	check(g.pacts.answer(p,"bodmin",when,false).ok)
	eq(l.unity,17)
	eq(d.coffers,sum)
	check(not g.pacts.answer(p,"bodmin",when,true).ok)
	w.warfare.sieges.erase("bodmin")
	w.today+=5
	g.pacts.daily([])
	l.unity=20
	w.warfare.sieges.bodmin={"by":w.ruler("wessex").id,"days":1,"sick":0,"starve":1,"progress":2.0}
	g.pacts.daily(ev)
	eq(ev.size(),2)
	w.warfare.sieges.clear()
	check(not g.pacts.answer(p,"bodmin",w.today,true).ok)
	g.pacts.daily([])
	eq(l.requests,{})
	eq(d.coffers,sum)


func test_league_aid_touches_only_public_purse_and_this_siege() -> void:
	commerce()
	pass_bill("invite","bodmin")
	var l := g.pacts.league(f.home)
	l.unity=20
	var wf := w.warfare
	var enemy := w.ruler("wessex")
	check(wf.raise(enemy,w.today).ok)
	var a := wf.army_of(enemy.id)
	a.loc="bodmin"
	a.gather=0
	w.by_id.bodmin.garrison=80
	wf.wars.append({"id":87,"attackers":[enemy.id],"defenders":[wf.party(w.by_id.bodmin)]})
	wf._siege_day(w.today,[])
	var s: Dictionary = wf.sieges.bodmin
	var pace := float(s.progress)
	s.starve=1
	var before := wf.wars.duplicate(true)
	var purse := int(d.coffers)
	var own := p.gold
	g.pacts.daily([])
	check(g.pacts.answer(p,"bodmin",w.today,true).ok)
	check(not g.pacts.answer(p,"bodmin",w.today,true).ok)
	eq(s.starve,0)
	eq(d.coffers,purse-8)
	eq(p.gold,own)
	eq(l.unity,25)
	wf._siege_day(w.today+1,[])
	check(is_equal_approx(float(s.progress),pace*1.75))
	wf._siege_day(w.today+31,[])
	check(is_equal_approx(float(s.progress),pace*2.75))
	eq(wf.wars,before)
	eq(wf.armies_of(p.id).size(),0)


func test_league_third_city_and_departure() -> void:
	commerce()
	pass_bill("invite","bodmin")
	var third: String = w.trade.hubs.kent
	f.calls.kent = {"wool":2}
	f.posts[third] = w.today
	d.coffers += 25
	pass_bill("invite",third)
	eq(g.pacts.league("london").members.size(),3)
	pass_bill("leave","london")
	check(g.pacts.league("london").is_empty())
	var rest := g.pacts.league("bodmin")
	eq(rest.get("members",[]),["bodmin",third])
	eq(rest.get("leader",""),"bodmin")
	w.today += 35
	g.pacts.monthly([])
	g.pacts.daily([])
	restore()
	eq(g.pacts.league(third).get("seat",""),"bodmin")


func test_ballot_in_running_world() -> void:
	check(c.propose(p,"style","guild").ok)
	promise()
	w.advance(89,w.today+89)
	eq(d.style,"common")
	check(not d.debate.is_empty())
	w.advance(1,w.today+1)
	eq(d.style,"guild")
	check(d.debate.is_empty())
	eq(d.annals.size(),1)
