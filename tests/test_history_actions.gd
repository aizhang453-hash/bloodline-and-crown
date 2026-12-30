extends TestCase
const Book:=preload("res://scripts/chronicle.gd")
const Routes:=preload("res://scripts/history_routes.gd")
const YEAR:=GameDate.YEAR_DAYS
var w: World


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	w.player=w.ruler("wessex").id


func at(id: String) -> Dictionary:
	w.today=Book.by_id[id].at
	var events:=[]
	w.chronicle.on_day(w,w.today,events)
	for e in events:
		if e.type=="chronicle" and e.entry.id==id:
			return e
	return {}


func reload_world() -> void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func record(id: String) -> Dictionary:
	for e in w.chronicle.entries:
		if e.id==id:
			return e
	return {}


func next_step(id: String) -> Array:
	var events:=[]
	w.today=w.chronicle.threads.orders[id].due
	w.chronicle.on_day(w,w.today,events)
	w.chronicle.on_day(w,w.today,events)
	return events


func frontier() -> Array:
	var p:=w.ruler("tang")
	var q:=w.ruler("silla")
	w.transfer_county(w.by_id.youzhou,q.realm,q,w.today,[])
	p.gold=100
	q.gold=40
	return [p,q]


func test_every_record_has_one_route_even_in_remote_courts() -> void:
	eq(Book.by_id.size(),359)
	eq(Book.EPISODES.size(),37)
	eq(Routes.BY_ID.size(),322)
	for r in w.realms:
		var p:=w.ruler(r)
		p.gold=5000
		p.prestige=300
	w.player=""
	var acted:={}
	var denied:={}
	for item in Book.timeline:
		check((item.id in Book.EPISODES)!=(item.id in Routes.BY_ID),item.id)
		w.today=item.at
		w._settle_islands(w.today,[])
		w.chronicle.on_day(w,w.today,[])
	for e in w.chronicle.entries:
		if not e.has("route"):
			continue
		check(e.result!="",e.id)
		if e.options.is_empty():
			denied[e.route]=int(denied.get(e.route,0))+1
			continue
		acted[e.route]=int(acted.get(e.route,0))+1
		check(e.choice!="" and not e.get("pending",false),e.id)
		check(e.options[0].key=="wait" and e.options.size()>=2,e.id)
		check(w.people.has(e.decision_by),e.id)
	eq(w.chronicle.entries.size()+w.chronicle.reports.size(),359)
	eq(w.warfare.wars.size(),0)
	check(acted.has("mutiny") and acted.has("voyage") and acted.has("academy"))
	print("史事行动 ",acted,"  未成议 ",denied)


func test_chenqiao_keeps_the_throne_contested() -> void:
	var k:=w.ruler("tang")
	var v: Person=w.people[w.by_id.bianzhou.lord]
	var key:="realm:"+k.realm
	var msg:=at("rh_960_bianzhou")
	var e: Dictionary=msg.entry
	eq(msg.local,"")
	eq(e.decision_by,v.id)
	eq(e.who,"guest_960_bianzhou")
	eq(w.ruler(k.realm),k)
	var f:=w.factions.faction_of(v.id)
	eq(f.kind,"claimant")
	eq(f.claimant,v.id)
	check(v.weak_claims.has(key))
	eq(w.warfare.wars.size(),0)
	w.factions._check(f,w.today,[])
	check(w.factions.list.has(f))
	next_step(e.id)
	check(e.get("followup","")!="" or e.get("answer",false))
	eq(w.ruler(k.realm),k)


func test_mutiny_player_declines_and_history_off() -> void:
	var v: Person=w.people[w.by_id.bianzhou.lord]
	w.player=v.id
	var msg:=at("rh_907_bianzhou")
	eq(msg.local,"bianzhou")
	var ctx: Dictionary=Book.story(w,msg).ctx
	eq(Book.respond(ctx,"not_an_option"),"")
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"organize"),"")
	check(w.factions.faction_of(v.id).is_empty() and not v.weak_claims.has("realm:tang"))
	w.rules.timeline="free"
	w.rules.wars="on"
	check(at("rh_960_bianzhou").is_empty())
	check(at("rh_1405_shengzhou").is_empty())
	check(not w.people.has("guest_960_bianzhou") and w.chronicle.threads.get("orders",{}).is_empty())


func test_chanyuan_signs_then_pays_each_year_with_save() -> void:
	var parties:=frontier()
	var e: Dictionary=at("rh_1005_youzhou").entry
	eq(e.sender,parties[0].id)
	eq(e.peer,parties[1].id)
	eq(parties[0].gold,100.0)
	reload_world()
	var p:=w.ruler("tang")
	var q:=w.ruler("silla")
	next_step(e.id)
	eq(record(e.id).paid,1)
	eq(w.warfare.truce_until(p.realm,q.realm),w.today+5*YEAR)
	for n in range(2,6):
		next_step(e.id)
		eq(record(e.id).paid,n)
		eq(p.gold,100.0-6*n)
		eq(q.gold,40.0+6*n)
	check(not w.chronicle.threads.get("orders",{}).has(e.id))


func test_chanyuan_player_can_decline_after_envoy_arrives() -> void:
	var parties:=frontier()
	w.player=parties[1].id
	var msg:=at("rh_1005_youzhou")
	eq(msg.local,"")
	var id: String=msg.entry.id
	next_step(id)
	check(record(id).pending)
	reload_world()
	var ev:=[]
	w.chronicle.resume_pending(w,ev)
	eq(ev.size(),1)
	var ctx: Dictionary=Book.story(w,ev[0]).ctx
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"accept"),"")
	eq(w.warfare.truce_until("tang","silla"),0)
	eq(w.me().gold,40.0)
	eq(w.ruler("tang").gold,100.0)


func test_chanyuan_united_or_taken_over() -> void:
	var k:=w.ruler("tang")
	k.gold=100
	var id:="rh_1005_youzhou"
	var msgs:=[]
	w.today=Book.by_id[id].at
	w.chronicle._fire(w,Book.by_id[id],w.today,msgs)
	has_text(msgs[0].entry.result,"同属一国")
	eq(k.gold,100.0)
	w.chronicle.entries.clear()
	frontier()
	at(id)
	w.transfer_county(w.by_id.youzhou,"tang",k,w.today,[])
	next_step(id)
	has_text(record(id).followup,"易主")
	eq(k.gold,100.0)
	eq(w.warfare.truce_until("tang","silla"),0)


func test_voyage_supplies_return_if_second_port_falls() -> void:
	var k:=w.ruler("tang")
	k.gold=100
	var id:="rh_1405_shengzhou"
	var e: Dictionary=at(id).entry
	eq(k.gold,82.0)
	eq(e.port,"quanzhou")
	eq(e.stops.size(),2)
	var d: String=w.by_id.quanzhou.duchy
	eq(w.trade.freight[d][e.goods].sent,2)
	reload_world()
	next_step(id)
	eq(record(id).delivered.size(),1)
	eq(w.trade.freight[w.by_id.basak.duchy][e.goods].incoming,1)
	w.by_id.mekong_t.occupier=w.ruler("silla").id
	next_step(id)
	eq(w.trade.freight[d][e.goods].returned,1)
	eq(w.ruler("tang").gold,82.0)
	has_text(record(id).followup,"中断")


func test_player_offers_have_costs_and_recheck_local_control() -> void:
	var k:=w.ruler("tang")
	w.player=k.id
	k.gold=12
	var msg:=at("rh_1405_shengzhou")
	check(msg.entry.pending)
	var ctx: Dictionary=Book.story(w,msg).ctx
	eq(Book.respond(ctx,"ship"),"")
	k.gold=100
	w.by_id.quanzhou.occupier=w.ruler("silla").id
	has_text(Book.respond(ctx,"ship"),"失守")
	eq(k.gold,100.0)
	check(not w.chronicle.threads.get("orders",{}).has(msg.entry.id))


func test_new_general_can_offer_a_real_seat() -> void:
	var j:=w.orient.jp
	var g: Person=w.living[w.by_id.sagami.lord]
	var a: Person=w.living[w.by_id.izu.lord]
	var b: Person=w.living[w.by_id.kazusa.lord]
	var id:="rh_1449_heian"
	w.today=Book.by_id[id].at
	w.player=g.id
	for person: Person in [g,a,b]:
		person.prestige=300
		person.gold=100
		person.birth_day=w.today-21*YEAR
		person.remember(g.id,"同盟",90,w.today+5*YEAR)
	check(j.houses.invite(g,a.id,false,[]).ok)
	check(j.houses.invite(g,b.id,false,[]).ok)
	j.rule.install(g,"sagami",[])
	w.player=w.ruler("wessex").id
	var before:=g.prestige
	var msg:=at(id)
	eq(msg.entry.jp_actor,g.id)
	check(j.board.chief() in [a,b])
	eq(g.prestige,before-15)
	eq(j.general(),g)


func test_works_occupy_real_slots_and_studies_take_time() -> void:
	var k:=w.ruler("tang")
	w.player=k.id
	k.gold=500
	var e:=at("rh_1041_bianzhou")
	var choice: Dictionary=Book.story(w,e).ctx
	var school: Array=e.entry.options.filter(func(o):return o.key=="study")
	check(not school.is_empty())
	check(Book.respond(choice,"study")!="")
	eq(k.gold,492.0)
	var before:=float(w.cultures.all.han.progress.get(school[0].tech,0.0))
	reload_world()
	next_step(e.entry.id)
	check(w.cultures.knows("han",school[0].tech) or is_equal_approx(w.cultures.all.han.progress[school[0].tech],before+12.0))
	var c: Dictionary=w.by_id.gwent
	var owner:=w.ruler(c.holder)
	w.player=owner.id
	owner.gold=500
	c.places[0].districts=[Land._new_district("walls")]
	var offer:=at("chepstow")
	var orders: Array=offer.entry.options.filter(func(o):return o.key=="build")
	eq(orders.size(),1)
	var o: Dictionary=orders[0]
	check(Book.respond(Book.story(w,offer).ctx,"build")!="")
	eq(owner.gold,500.0-o.gold)
	eq(c.places[o.place].work.id,o.build)
	eq(c.places[o.place].work.done,w.today+o.days)


func test_war_peace_and_unpaid_annual_payment() -> void:
	var pair:=frontier()
	var p: Person=pair[0]
	var q: Person=pair[1]
	var id:="rh_1005_youzhou"
	w.player=p.id
	check(w.warfare.declare(q,{"cb":"conquest","target":"bianzhou","targets":["bianzhou"],"claimant":"","cost":0.0,"label":"边境争端","defender":p.id,"ok":true},w.today,[],true).ok)
	var war:=w.warfare.war_between(q.id,p.id)
	war.months=6
	var event:=at(id)
	check(Book.respond(Book.story(w,event).ctx,"send")!="")
	check(w.warfare.hostile(p.id,q.id))
	w.player=q.id
	next_step(id)
	check(record(id).pending)
	var ctx:={"w":w,"entry":record(id),"day":w.today,"events":[],"me":q}
	check(Book.respond(ctx,"accept")!="")
	check(not w.warfare.hostile(p.id,q.id))
	eq(p.gold,94.0)
	p.gold=2
	next_step(id)
	eq(p.gold,2.0)
	eq(q.gold,46.0)
	check(not w.chronicle.threads.get("orders",{}).has(id))
	has_text(record(id).followup,"中止")


func test_dual_decision_keeps_player_control_of_japanese_task() -> void:
	w.player=w.orient.jp.throne().id
	var msg:=at("jp_east")
	var q: Person=w.living[msg.entry.target]
	q.gold=50
	var ctx: Dictionary=Book.story(w,msg).ctx
	check(Book.respond(ctx,"2")!="")
	w.player=q.id
	next_step("jp_east")
	var e:=record("jp_east")
	eq(e.jp_actor,q.id)
	check(e.pending and w.orient.jp.houses.record(q).job.is_empty())
	reload_world()
	var events:=[]
	w.chronicle.resume_pending(w,events)
	eq(events.size(),1)
	check(Book.respond(Book.story(w,events[0]).ctx,"patrol")!="")
	eq(w.me().gold,45.0)
	eq(w.orient.jp.houses.record(w.me()).job.kind,"guard")
