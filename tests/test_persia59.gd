extends TestCase
const YEAR:=GameDate.YEAR_DAYS
const Book:=preload("res://scripts/chronicle.gd")
const Struggle:=preload("res://scripts/persian_struggle.gd")
const Office:=preload("res://scripts/persian_diplomas.gd")
var w:World
var g:Struggle
var o:Office
var s:Dictionary
var k:Person
var a:Person
var b:Person
var h:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	w.player=w.ruler("wessex").id
	bind_world()
	for p in [k,a,b,h]:
		p.gold=100
		p.prestige=100
		for q in [k,a,b,h]:
			if p!=q:
				p.remember(q.id,"旧交",85,w.today+70*YEAR,true)


func bind_world() -> void:
	g=w.east.struggle
	o=g.office
	s=g.state()
	k=w.ruler("abbasid")
	a=w.ruler("saffarid")
	b=w.ruler("samanid")
	h=w.ruler("tahirid")


func reload_world() -> void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	bind_world()


func history(id:String) -> Dictionary:
	var ev:=[]
	w.today=Book.by_id[id].at
	w.chronicle.on_day(w,w.today,ev)
	w.chronicle.on_day(w,w.today,ev)
	for e in ev:
		if e.type=="chronicle" and e.entry.id==id:
			return e.entry
	return {}


func letter() -> Dictionary:
	eq(s.mail.size(),1)
	return s.mail.values()[0]


func arrive(m:Dictionary) -> Array:
	w.today=int(m.due)
	var ev:=[]
	g.daily(ev)
	g.daily(ev)
	return ev


func attack(p:Person,q:Person,at:String) -> Dictionary:
	var id:=w.warfare.next_id
	check(w.warfare.declare(p,{"cb":"conquest","target":at,"targets":[at],"claimant":"","cost":0.0,
		"label":w.by_id[at].name,"defender":q.id,"ok":true},w.today,[],true).ok)
	return w.warfare.war_by_id(id)


func test_two_phase_warning_real_costs_and_save() -> void:
	# 让转期落在五月，避开四月轮值使团，单测两次转期的花费。
	w.today+=31
	eq(s.phase,"unrest")
	eq(g.cost("local"),20)
	check(w.east.act(a,"court").ok)
	check(w.east.act(b,"court").ok)
	check(w.east.act(h,"court").ok)
	eq(s.due,w.today+90)
	reload_world()
	w.today=int(s.due)-2
	w.advance(1,w.today+1)
	eq(s.phase,"unrest")
	w.advance(1,w.today+1)
	eq(s.phase,"stable")
	eq(s.meter,0)
	eq(g.cost("local"),30)
	eq(g.cost("canal"),15)
	k.gold=15
	check(w.east.act(k,"canal").ok)
	eq(k.gold,0)
	w.today+=3*YEAR
	check(s.mail.is_empty())
	for p in [a,b,h]:
		var before:float=p.prestige
		check(w.east.act(p,"local").ok)
		eq(p.prestige,before-30)
	eq(s.due,w.today+90)
	w.today=s.due
	g.daily([])
	eq(s.phase,"unrest")
	eq(g.cost("study"),15)
	eq(w.warfare.wars.size(),0)


func test_declaring_war_cancels_forecast_and_peace_renews_it() -> void:
	g.shift(12,"局势将定")
	var first:int=s.due
	w.today+=15
	var war:=attack(a,h,"herat")
	eq(s.meter,9)
	eq(s.due,0)
	var before:int=w.east.s.progress.pact
	w.warfare.end_war(war,"white",w.today,[])
	eq(s.due,first+15)
	eq(w.east.s.progress.pact,before+5)
	w.warfare.end_war(war,"white",w.today,[])
	eq(w.east.s.progress.pact,before+5)
	w.today=first
	g.daily([])
	eq(s.phase,"unrest")
	w.today=first+15
	g.daily([])
	eq(s.phase,"stable")


func test_foreign_wars_and_repeated_gifts_do_not_farm_progress() -> void:
	g.shift(6,"试验")
	attack(w.ruler("wessex"),w.ruler("mercia"),"tamworth")
	eq(s.meter,6)
	a.gold=1000
	check(w.gift(a,k,w.today).ok)
	check(w.gift(a,k,w.today).ok)
	eq(s.meter,7)
	eq(w.east.s.progress.pact,2)
	w.today+=3*YEAR
	check(w.gift(a,k,w.today).ok)
	eq(s.meter,8)
	w.kill(k,w.today,[])
	eq(s.meter,3)
	eq(w.east.s.progress.pact,7)


func test_charge_once_across_two_saves() -> void:
	w.player=k.id
	check(o.send(a,k.realm,"tribute",[]).ok)
	var m:=letter()
	check(not o.send(a,k.realm,"tribute",[]).ok)
	check(not o.answer(k,m.id,"accept",[]).ok)
	eq(a.gold,97)
	reload_world()
	var ev:=arrive(letter())
	eq(ev.filter(func(e):return e.type=="persian_letter").size(),1)
	reload_world()
	check(not o.answer(h,m.id,"accept",[]).ok)
	check(o.answer(k,m.id,"accept",[]).ok)
	check(not o.answer(k,m.id,"accept",[]).ok)
	eq(s.mail.size(),0)
	eq(w.east.s.oaths[a.realm],"court")
	eq(w.by_id.zarang.holder,a.realm)
	eq(a.gold,91)
	eq(k.gold,106)
	check(not w.east.act(a,"local").ok)
	for i in range(1,9):
		w.today+=YEAR
		o.settle([])
		o.settle([])
		eq(k.gold,100+6*mini(i+1,8))
		eq(a.gold+k.gold,197)
	check(o.patent(a.realm).is_empty())


func test_counteroffer_is_a_new_letter_not_a_payment() -> void:
	w.player=k.id
	check(o.send(a,k.realm,"honor",[]).ok)
	var first:=letter()
	arrive(first)
	check(o.answer(k,first.id,"demand",[]).ok)
	var m:=letter()
	check(m.demand and m.id!=first.id)
	eq(m.to,a.id)
	eq(k.prestige,90)
	eq(k.gold,100)
	w.player=a.id
	reload_world()
	arrive(letter())
	check(not o.answer(k,first.id,"accept",[]).ok)
	check(o.answer(a,m.id,"decline",[]).ok)
	eq(a.gold,97)
	eq(k.gold,100)
	eq(w.east.s.oaths[a.realm],"local")
	check(s.patents.is_empty())


func test_counteroffer_acceptance_and_default() -> void:
	w.player=k.id
	check(o.send(a,k.realm,"honor",[]).ok)
	arrive(letter())
	check(o.answer(k,letter().id,"demand",[]).ok)
	w.player=a.id
	arrive(letter())
	var m:=letter()
	a.gold=5
	check(not o.answer(a,m.id,"accept",[]).ok)
	a.gold=6
	check(o.answer(a,m.id,"accept",[]).ok)
	eq(k.gold,106)
	w.today+=YEAR
	o.settle([])
	eq(s.patents[a.realm].arrears,w.today+90)
	w.today+=90
	o.settle([])
	check(s.patents.is_empty())
	eq(k.gold,106)
	check(not w.east.s.oaths.has(a.realm))


func test_expiry_siege_and_changed_holder() -> void:
	w.player=k.id
	check(o.send(a,k.realm,"tribute",[]).ok)
	arrive(letter())
	arrive(letter())
	eq(s.mail.size(),0)
	eq(k.gold,100)
	w.today+=3*YEAR
	check(o.send(a,k.realm,"tribute",[]).ok)
	w.warfare.sieges.samarra={}
	arrive(letter())
	eq(s.mail.size(),0)
	w.warfare.sieges.erase("samarra")
	w.today+=3*YEAR
	check(o.send(a,k.realm,"tribute",[]).ok)
	w.transfer_county(w.by_id.zarang,h.realm,h,w.today,[])
	arrive(letter())
	eq(s.mail.size(),0)
	eq(k.gold,100)
	check(s.patents.is_empty())


func test_league_consent_and_no_war() -> void:
	w.player=h.id
	check(o.send(b,h.realm,"league",[]).ok)
	eq(w.warfare.truce_until(b.realm,h.realm),0)
	arrive(letter())
	check(o.answer(h,letter().id,"accept",[]).ok)
	eq(w.east.s.oaths[h.realm],"pact")
	eq(w.warfare.truce_until(b.realm,h.realm),w.today+3*YEAR)
	eq(b.prestige,90)
	eq(h.prestige,90)
	eq(s.meter,4)
	eq(w.warfare.wars.size(),0)


func test_distant_observer_all_five_decisions() -> void:
	var e:=history("rh_879_zarang")
	eq(e.get("sender",""),a.id)
	eq(a.gold,97)
	arrive(letter())
	eq(o.patent(a.realm).get("kind",""),"tribute")
	check(e.get("followup","").contains("首期"))
	reload_world()
	e=history("rh_885_baghdad")
	eq(e.get("sender",""),k.id)
	eq(k.prestige,80)
	check(o.patent(a.realm).is_empty())
	var m:=letter()
	eq(m.history,"rh_885_bukhara")
	eq(m.a,b.id)
	eq(m.b,h.id)
	arrive(m)
	eq(w.warfare.truce_until(b.realm,h.realm),w.today+3*YEAR)
	e=history("rh_888_zarang")
	eq(e.get("sender",""),a.id)
	arrive(letter())
	eq(o.patent(a.realm).get("kind",""),"tribute")
	e=history("rh_892_bukhara")
	eq(e.get("sender",""),b.id)
	arrive(letter())
	eq(o.patent(b.realm).get("kind",""),"honor")
	eq(b.gold,94)
	eq(w.by_id.bukhara.holder,b.realm)
	eq(w.by_id.zarang.holder,a.realm)
	eq(w.warfare.wars.size(),0)


func test_persisting_a_historical_choice_and_declining() -> void:
	w.player=a.id
	var e:=history("rh_879_zarang")
	check(e.get("pending",false))
	eq(a.gold,100)
	reload_world()
	var ev:=[]
	w.chronicle.resume_pending(w,ev)
	eq(ev.size(),1)
	e=ev[0].entry
	var ctx:={"entry":e,"me":a,"w":w,"events":[],"day":e.day}
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"proceed"),"")
	check(s.mail.is_empty())
	eq(a.gold,100)
	check(history("rh_885_baghdad").is_empty())
	check(history("rh_888_zarang").is_empty())
	check(w.chronicle.reports.has("rh_888_zarang"))


func test_history_respects_funds_and_site() -> void:
	a.gold=8
	check(history("rh_879_zarang").is_empty())
	check(w.chronicle.reports.has("rh_879_zarang"))
	check(s.mail.is_empty())
	a.gold=100
	check(o.send(a,k.realm,"honor",[]).ok)
	arrive(letter())
	check(history("rh_885_baghdad").is_empty())
	eq(o.patent(a.realm).get("kind",""),"honor")
	check(history("rh_888_zarang").is_empty())
	eq(k.prestige,100)


func test_free_mode_and_closed_legacy_result() -> void:
	w.rules.timeline="free"
	check(history("rh_879_zarang").is_empty())
	check(s.mail.is_empty())
	check(not w.chronicle.reports.has("rh_879_zarang"))
	var save:=w.to_save()
	save.east.erase("rivalry")
	save.east.ending="local"
	w=World.from_save(JSON.parse_string(JSON.stringify(save,"",false,true)))
	bind_world()
	g.shift(15,"无效")
	eq(s.due,0)
	eq(g.cost("local"),30)
	check(not o.send(b,h.realm,"league",[]).ok)
	check(o.send(a,k.realm,"tribute",[]).ok)
	arrive(letter())
	eq(w.east.s.ending,"local")
	eq(w.east.s.oaths[a.realm],"local")
	eq(s.meter,0)
	eq(a.gold,91)
	eq(k.gold,106)


func test_local_war_voids_a_paid_patent() -> void:
	check(o.send(a,k.realm,"tribute",[]).ok)
	arrive(letter())
	var id:int=o.patent(a.realm).id
	attack(a,k,"baghdad")
	check(s.patents.is_empty())
	check(not o.cancel(k,a.realm,id,[]).ok)
	w.today+=YEAR
	o.settle([])
	eq(k.gold,106)
	eq(k.prestige,100)


func test_actual_payment_day_grace_and_reload() -> void:
	check(o.send(a,k.realm,"tribute",[]).ok)
	arrive(letter())
	var due:int=o.patent(a.realm).next
	w.today=due-2
	w.advance(1,due-1)
	eq(k.gold,106)
	reload_world()
	w.advance(1,due)
	eq(k.gold,112)
	eq(a.gold,85)
	var doc:=o.patent(a.realm)
	eq(doc.paid,2)
	a.gold=2
	w.today=int(doc.next)-1
	w.advance(1,w.today+1)
	var last:int=doc.arrears
	eq(last,w.today+90)
	reload_world()
	w.today=last-2
	a.gold=6
	w.advance(1,last-1)
	doc=o.patent(a.realm)
	eq(doc.paid,3)
	check(not doc.has("arrears"))
	eq(doc.next,due+2*YEAR)
	w.advance(1,last)
	eq(k.gold,118)
	eq(a.gold,0)
	eq(doc.paid,3)


func test_replacement_ruler_cannot_answer_or_inherit_a_decree() -> void:
	w.player=k.id
	check(o.send(a,k.realm,"tribute",[]).ok)
	arrive(letter())
	var m:=letter()
	w.kill(a,w.today,[])
	g.daily([])
	check(s.mail.is_empty())
	check(not o.answer(k,m.id,"accept",[]).ok)
	eq(k.gold,100)
	check(o.send(h,k.realm,"tribute",[]).ok)
	arrive(letter())
	check(o.answer(k,letter().id,"accept",[]).ok)
	w.kill(h,w.today,[])
	g.daily([])
	check(s.patents.is_empty())
	eq(k.gold,106)
