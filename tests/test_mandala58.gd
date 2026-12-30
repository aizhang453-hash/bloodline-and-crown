extends TestCase
const YEAR:=GameDate.YEAR_DAYS
const Book:=preload("res://scripts/chronicle.gd")
const Sea:=preload("res://scripts/mandala.gd")
var w:World
var k:Person
var q:Person
var t:Person
var g:Sea


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	w.player=w.ruler("wessex").id
	connect_courts()
	w.orient.s.influence=65
	for p in [k,q,t]:
		p.gold=100
		p.prestige=100
		for other in [k,q,t]:
			if p!=other:
				p.remember(other.id,"故交",100,w.today+700*YEAR,true)


func connect_courts() -> void:
	g=w.orient.sea
	k=w.ruler("angkor")
	q=w.ruler("nanzhao")
	t=w.ruler("tang")


func reload_world() -> void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	connect_courts()


func arrival(m:Dictionary) -> Array:
	var ev:=[]
	w.today=m.due
	g.daily(ev)
	g.daily(ev)
	return ev


func letter() -> Dictionary:
	eq(g.state().letters.size(),1)
	return g.state().letters.values()[0]


func protected_court() -> void:
	check(g.send(k,"taihe","seek",[]).ok)
	arrival(letter())
	eq(g.pact(k.realm).get("patron",""),q.realm)
	eq(w.warfare.truce_until(k.realm,q.realm),w.today+5*YEAR)


func attack(enemy:Person) -> int:
	var result:=w.warfare.declare(enemy,{"cb":"conquest","target":"west_lake","targets":["west_lake"],
		"claimant":"","cost":0.0,"label":"争夺湖区","defender":k.id,"ok":true},w.today,[],true)
	check(result.ok)
	return g.defending(k).id


func relief() -> int:
	protected_court()
	w.player=q.id
	var id:=attack(t)
	check(g.send(k,"taihe","aid",[],"",id).ok)
	arrival(letter())
	return id


func history(id:String) -> Dictionary:
	var ev:=[]
	w.today=Book.by_id[id].at
	w.chronicle.on_day(w,w.today,ev)
	w.chronicle.on_day(w,w.today,ev)
	for x in ev:
		if x.type=="chronicle" and x.entry.id==id:
			return x.entry
	return {}


func test_reply_across_two_saves_and_five_actual_payments() -> void:
	w.player=q.id
	check(g.send(k,"taihe","seek",[]).ok,"能向南诏求取庇护")
	check(not g.send(k,"taihe","seek",[]).ok,"不能重复派使")
	var m:=letter()
	check(not g.reply(q,m.id,"accept",[]).ok,"国书未到不能答复")
	eq(k.gold,97)
	reload_world()
	w.today=int(m.due)-1
	var ev:=w.advance(1,w.today+1)
	eq(ev.filter(func(e):return e.type=="mandala_reply").size(),1)
	eq(letter().stage,"answer")
	eq(q.gold,100)
	reload_world()
	check(not g.reply(t,m.id,"accept",[]).ok,"第三国不能代答")
	check(g.reply(q,m.id,"accept",[]).ok,"读档后能签约")
	check(not g.reply(q,m.id,"accept",[]).ok,"签过的国书不能再用")
	eq(g.state().letters.size(),0)
	var start:=w.today
	eq(k.gold,94)
	eq(q.gold,103)
	eq(w.by_id.harihara.holder,k.realm)
	eq(g.problem(q,"harihara","seek"),"不能辗转向本国进贡")
	for i in range(1,6):
		w.today=start+i*YEAR
		g.calendar.monthly([])
		g.calendar.monthly([])
		eq(q.gold,100+3*mini(i+1,5))
		eq(k.gold+q.gold,197)
	check(g.pact(k.realm).is_empty(),"到期不再收款")
	eq(w.warfare.truce_until(k.realm,q.realm),w.today)


func test_tribute_grace_and_changed_county() -> void:
	protected_court()
	k.gold=1
	w.today+=YEAR
	g.calendar.monthly([])
	eq(g.pact(k.realm).grace,w.today+90)
	w.today+=92
	g.calendar.monthly([])
	check(g.pact(k.realm).is_empty())
	eq(k.gold,1)
	eq(q.gold,103)
	check(g.send(q,"harihara","invite",[]).ok)
	k.gold=80
	arrival(letter())
	eq(g.pact(k.realm).paid,1)
	w.transfer_county(w.by_id.taihe,t.realm,t,w.today,[])
	w.today+=YEAR
	g.calendar.monthly([])
	check(g.state().pacts.is_empty())
	eq(t.gold,100)


func test_patron_funds_once_stays_neutral() -> void:
	var id:=relief()
	var m:=letter()
	q.gold=11
	check(not g.reply(q,m.id,"fund",[]).ok)
	q.gold=12
	check(g.reply(q,m.id,"fund",[]).ok)
	eq(q.gold,0)
	eq(k.gold,106)
	eq(w.warfare.side(w.warfare.war_by_id(id),q.id),0)
	check(not g.send(k,"taihe","aid",[],"",id).ok)
	check(not g.calendar.drop(k,[]).ok)


func test_mediation_needs_the_attacker_and_the_original_war() -> void:
	var id:=relief()
	check(g.reply(q,letter().id,"mediate",[]).ok)
	eq(q.prestige,90)
	w.player=t.id
	var m:=letter()
	eq(m.kind,"peace")
	arrival(m)
	check(not w.warfare.war_by_id(id).is_empty())
	check(not g.reply(q,m.id,"accept",[]).ok)
	w.player=k.id
	var ev:=[]
	check(g.reply(t,m.id,"accept",ev).ok)
	check(w.warfare.war_by_id(id).is_empty())
	eq(w.by_id.west_lake.holder,k.realm)
	check(ev.any(func(x):return x.type=="ward_news" and x.person==k.id))


func test_decline_and_replacement() -> void:
	protected_court()
	w.player=q.id
	var id:=attack(w.ruler("silla"))
	check(g.send(k,"taihe","aid",[],"",id).ok)
	arrival(letter())
	check(g.reply(q,letter().id,"refuse",[]).ok)
	check(g.pact(k.realm).breach)
	w.player=k.id
	check(g.send(k,"changan","seek",[]).ok)
	arrival(letter())
	eq(g.pact(k.realm).patron,t.realm)
	check(w.warfare.truce_until(k.realm,q.realm)>w.today)
	eq(q.gold,103)


func test_timeout_and_changed_war() -> void:
	var id:=relief()
	arrival(letter())
	check(g.pact(k.realm).breach)
	check(g.calendar.drop(k,[]).ok)
	check(not g.calendar.drop(k,[]).ok)
	w.warfare.end_war(w.warfare.war_by_id(id),"white",w.today,[])
	check(not g.send(k,"taihe","aid",[],"",id).ok)


func test_observer_1296_1371_1383() -> void:
	var e:=history("rh_1296_west_lake")
	eq(e.who,"guest_1296_west_lake")
	eq(e.county,"wenzhou")
	check(e.choice!="")
	eq(letter().target,"west_lake")
	eq(letter().by,t.id)
	arrival(letter())
	var pair:=g.key(k.realm,t.realm)
	check(g.active(g.state().markets[pair]))
	check("互市" in e.followup)
	e=history("rh_1371_mekong_t")
	eq(e.sender,k.id)
	eq(letter().kind,"gift")
	eq(k.gold,97)
	arrival(letter())
	eq(k.gold,99)
	eq(t.gold,95)
	check("回赐" in e.followup)
	e=history("rh_1383_guangzhou")
	arrival(letter())
	check("勘合" in e.followup)
	eq(g.fee("gift",k.realm,t.realm),1)
	w.today+=5*YEAR
	eq(g.fee("gift",k.realm,t.realm),3)
	check(history("rh_1414_harihara").is_empty())
	check(w.chronicle.reports.has("rh_1414_harihara"))
	eq(w.warfare.wars.size(),0)


func test_1414_actual_defense_and_rejected_mediation() -> void:
	w.today=Book.by_id.rh_1414_harihara.at-1
	var id:=attack(q)
	w.player=t.id
	var e:=history("rh_1414_harihara")
	eq(e.war_id,id)
	arrival(letter())
	check(g.reply(t,letter().id,"mediate",[]).ok)
	w.player=q.id
	var m:=letter()
	arrival(m)
	check(g.reply(q,m.id,"refuse",[]).ok)
	check(not w.warfare.war_by_id(id).is_empty())
	check(g.pact(k.realm).is_empty())
	check("拒绝" in e.followup)
	eq(w.warfare.side(w.warfare.war_by_id(id),t.id),0)


func test_pending_history_reload_then_stay_home() -> void:
	w.player=t.id
	var e:=history("rh_1296_west_lake")
	check(e.pending)
	eq(g.state().letters.size(),0)
	reload_world()
	var ev:=[]
	w.chronicle.resume_pending(w,ev)
	eq(ev.size(),1)
	e=ev[0].entry
	var ctx:={"w":w,"entry":e,"day":e.day,"me":t,"events":[]}
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"send"),"")
	eq(g.state().letters.size(),0)
	eq(t.gold,100)
	w.player=k.id
	e=history("rh_1371_mekong_t")
	ctx={"w":w,"entry":e,"day":e.day,"me":k,"events":[]}
	check(Book.respond(ctx,"send")!="")
	eq(k.gold,97)
	w.player=t.id
	arrival(letter())
	check(g.reply(t,letter().id,"refuse",[]).ok)
	eq(t.gold,100)
	eq(k.gold,97)
	check("拒绝" in e.followup)


func test_insufficient_funds_or_occupation() -> void:
	t.gold=0
	check(history("rh_1296_west_lake").is_empty())
	check(not w.people.has("guest_1296_west_lake"))
	check(w.chronicle.reports.has("rh_1296_west_lake"))
	w.by_id.guangzhou.occupier=q.id
	check(history("rh_1371_mekong_t").is_empty())
	eq(g.state().letters.size(),0)
	w.by_id.guangzhou.occupier=""
	t.gold=80
	check(g.send(k,"guangzhou","gift",[],"mekong_t").ok)
	var m:=letter()
	w.by_id.guangzhou.occupier=q.id
	arrival(m)
	eq(g.state().letters.size(),0)
	eq(t.gold,80)
	eq(k.gold,97)
	check("折返" in g.state().log[0].text)
	if m.has("goods"):
		eq(w.trade.freight[w.by_id.mekong_t.duchy][m.goods].returned,1)


func test_legacy_and_free_campaign() -> void:
	var save:=w.to_save()
	save.orient.erase("missions")
	save.orient.ports.taihe=w.today+3*YEAR
	w=World.from_save(JSON.parse_string(JSON.stringify(save,"",false,true)))
	connect_courts()
	check(g.state().letters.is_empty())
	check(not g.send(k,"taihe","market",[]).ok)
	w.rules.timeline="free"
	check(history("rh_1296_west_lake").is_empty())
	check(history("rh_1383_guangzhou").is_empty())
	check(not w.chronicle.reports.has("rh_1383_guangzhou"))
	eq(g.state().letters.size(),0)
	check(g.send(t,"harihara","seal",[]).ok)
	arrival(letter())
	check(g.has_seal(t.realm,k.realm))
	w.today+=YEAR
	check(g.send(k,"changan","gift",[]).ok)
	eq(k.gold,99)
	arrival(letter())
	eq(k.gold,101)
	for year in range(1385,1396):
		w.today=GameDate.to_day(year,4,1)
		g.calendar.monthly([])
		if not g.state().letters.is_empty():
			break
	check(not g.state().letters.is_empty())
	check(letter().history=="")
	check(letter().by!=w.player)


func test_route_endpoints_and_court_changed_on_arrival() -> void:
	check("seorabeol" not in g.targets(t))
	check("seorabeol" in g.targets(k))
	check(not g.send(t,"seorabeol","seal",[]).ok)
	check(g.send(k,"taihe","market",[]).ok)
	var m:=letter()
	w.transfer_county(w.by_id.taihe,t.realm,t,w.today,[])
	arrival(m)
	eq(g.state().markets.size(),0)
	eq(g.state().letters.size(),0)
	eq(q.gold,100)
	eq(t.gold,100)


func test_mediation_cannot_stop_a_later_war() -> void:
	var id:=relief()
	check(g.reply(q,letter().id,"mediate",[]).ok)
	w.player=t.id
	var m:=letter()
	arrival(m)
	w.warfare.end_war(w.warfare.war_by_id(id),"white",w.today,[])
	var later:=attack(t)
	check(later!=id)
	check(not g.reply(t,m.id,"accept",[]).ok)
	g.daily([])
	eq(g.state().letters.size(),0)
	check(not w.warfare.war_by_id(later).is_empty())


func test_1414_computer_requests_mediation_at_a_distance() -> void:
	w.today=Book.by_id.rh_1414_harihara.at-1
	var id:=attack(q)
	var war:=w.warfare.war_by_id(id)
	war.months=5
	t.gold=0
	var e:=history("rh_1414_harihara")
	eq(letter().by,k.id)
	eq(letter().to,t.id)
	arrival(letter())
	eq(letter().kind,"peace")
	eq(letter().to,q.id)
	arrival(letter())
	eq(t.prestige,90)
	eq(w.warfare.wars.size(),0)
	check("罢兵" in e.followup)
	check(g.state().letters.is_empty())
