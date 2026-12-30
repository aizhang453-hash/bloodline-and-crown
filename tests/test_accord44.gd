extends TestCase
const Accords := preload("res://scripts/accords.gd")
var w: World
var k: Person
var v: Person
var f: Dictionary
var ac: Accords
var g: Crowning
var ev: Array


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"})
	ev=[]
	k=w.ruler("wessex")
	w.player=k.id
	k.dread=0
	k.gold=200
	v=w.vassals_of(k).filter(func(q: Person)->bool:return q.adult(w.today) and not q.female)[0]
	_angry(v)
	var r:=w.factions.create(v,"liberty","",w.today,ev)
	check(r.ok,r.text)
	f=w.factions.faction_of(v.id)
	ac=w.factions.accords
	g=w.crowning


func _angry(p: Person) -> void:
	p.memories=[]
	p.traits=[]
	p.contract=1
	p.remember(k.id,"不和",-30,w.today+99999,true)


func _reload() -> void:
	var id:=v.id
	var king:=k.id
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	v=w.people[id]
	k=w.people[king]
	ac=w.factions.accords
	f=w.factions.faction_of(id)
	g=w.crowning


func _start() -> void:
	check(g.invite(k,v).ok)
	check(g.start(k,"peace",false).ok)


func _end() -> Dictionary:
	var d:=g.ceremony(k)
	w.today=d.day
	g.daily(ev)
	return d


func test_one_member_shifts_power_then_contract_breaks() -> void:
	var other: Person=w.vassals_of(k).filter(func(q: Person)->bool:return q!=v and q.adult(w.today))[0]
	_angry(other)
	check(w.factions.join(other,f,ev).ok)
	var before:=w.factions.power(f)
	var t: Dictionary=ac.options(k,v,"tax")[0]
	var r:=ac.settle(k,v,f.id,t,ev)
	check(r.ok,r.text)
	eq(v.contract,0)
	eq(f.members,[other.id])
	eq(f.leader,other.id)
	check(w.factions.power(f)<before)
	check(not ac.settle(k,v,f.id,t,ev).ok)
	check(w.factions.problem(v,k)!="")
	_reload()
	check(ac.bound_to(k,v))
	check(not w.factions.create(v,"independence","",w.today,ev).ok)
	var prestige:=k.prestige
	check(w.set_contract(k,v,1,w.today).ok)
	ac.review(w.today,ev)
	check(not ac.bound_to(k,v))
	eq(k.prestige,prestige-40)
	ac.review(w.today,ev)
	eq(k.prestige,prestige-40)


func test_frozen_and_late_terms_rejected() -> void:
	var t: Dictionary=ac.options(k,v,"tax")[0]
	f.forced[v.id]=w.today+40
	check(not ac.settle(k,v,f.id,t,ev).ok)
	f.forced.clear()
	f.sent=true
	check(not ac.settle(k,v,f.id,t,ev).ok)
	f.erase("sent")
	v.contract=2
	check(not ac.settle(k,v,f.id,t,ev).ok)
	eq(v.contract,2)
	v.contract=1
	w.realms[k.realm].government="tribal"
	check(not ac.settle(k,v,f.id,t,ev).ok)
	eq(v.contract,1)
	check(f.members.has(v.id))


func test_land_requires_specific_held_county() -> void:
	var cap: String=w.realms[k.realm].capital
	check(not ac.settle(k,v,f.id,{"kind":"land","county":cap},ev).ok)
	var t: Dictionary=ac.options(k,v,"land")[0]
	var c: Dictionary=w.by_id[t.county]
	c.occupier="mercia"
	check(not ac.settle(k,v,f.id,t,ev).ok)
	c.occupier=""
	var count:=w.lands_of(k).size()
	var r:=ac.settle(k,v,f.id,t,ev)
	check(r.ok,r.text)
	eq(c.lord,v.id)
	eq(w.lands_of(k).size(),count-1)
	check(w.lands_of(v).has(c))
	check(ev.any(func(x: Dictionary)->bool:return x.type=="grant"))
	check(w.factions.faction_of(v.id).is_empty())
	check(ac.bound_to(k,v))


func test_office_and_dismissal() -> void:
	if w.council.seat_of(k,v)!="":
		w.council.fire(k,w.council.seat_of(k,v),w.today)
	v.memories=[]
	var t: Dictionary=ac.options(k,v,"seat")[0]
	var r:=ac.settle(k,v,f.id,t,ev)
	check(r.ok,r.text)
	eq(w.council.member(k,t.seat),v)
	_reload()
	eq(w.council.member(k,t.seat),v)
	check(w.council.fire(k,t.seat,w.today).ok)
	var prestige:=k.prestige
	ac.review(w.today,ev)
	eq(k.prestige,prestige-40)
	check(not ac.bound_to(k,v))


func _child(parent: Person,female: bool) -> Person:
	var q:=w.make_noble(parent.culture,female,20,w.today,parent.own_rite())
	q.father=parent.id
	q.house=parent.house
	q.traits=[]
	w._register(q)
	return q


func test_real_marriage_and_stale_proposal() -> void:
	var q:=_child(k,false)
	var b:=_child(v,true)
	var terms:=ac.options(k,v,"marry").filter(func(t: Dictionary)->bool:return t.a==q.id and t.b==b.id and not t.matri)
	check(not terms.is_empty(),"双方有可结婚的成年子女")
	var t: Dictionary=terms[0]
	b.betrothed=k.id
	check(not ac.settle(k,v,f.id,t,ev).ok)
	b.betrothed=""
	var r:=ac.settle(k,v,f.id,t,ev)
	check(r.ok,r.text)
	eq(q.living_spouse(),b)
	eq(b.living_spouse(),q)
	eq(ev.filter(func(e: Dictionary)->bool:return e.type=="marriage").size(),1)
	check(not ac.settle(k,v,f.id,t,ev).ok)


func test_ai_offer_needs_player_signature() -> void:
	w.player=v.id
	f.discontent=68
	ac.think(f,w.today,ev)
	eq(v.contract,1)
	check(f.members.has(v.id))
	check(ac.s.pending.has(v.id))
	_reload()
	var offer: Dictionary=ac.s.pending[v.id]
	check(ac.answer(v,offer,true,ev).ok)
	check(not ac.answer(v,offer,true,ev).ok)
	eq(v.contract,0)
	w.today+=ac.TERM
	ac.review(w.today,ev)
	check(not ac.bound_to(k,v))
	eq(v.contract,0,"合约期限届满，不自动加税")


func test_ai_offer_declined_and_does_not_recur_immediately() -> void:
	w.player=v.id
	f.discontent=60
	ac.think(f,w.today,ev)
	check(ac.answer(v,ac.s.pending[v.id],false,ev).ok)
	ac.think(f,w.today+1,ev)
	check(ac.s.pending.is_empty())
	eq(v.contract,1)
	check(f.members.has(v.id))


func test_ai_can_resolve_faction_without_player() -> void:
	w.player=w.ruler("mercia").id
	f.discontent=55
	ac.think(f,w.today,ev)
	check(w.factions.faction_of(v.id).is_empty())
	check(ac.bound_to(k,v))
	eq(v.contract,0)


func test_crowning_conditional_vote_roundtrip() -> void:
	_start()
	w.today+=1
	g.daily(ev)
	eq(g.response(k,v),g.DEMAND)
	eq(v.contract,1)
	_reload()
	var t: Dictionary=g.ceremony(k).terms[v.id]
	check(not g.resolve(k,v,{"kind":"gift"},true,ev).ok)
	check(g.resolve(k,v,t,true,ev).ok)
	check(not g.resolve(k,v,t,true,ev).ok)
	eq(v.contract,0)
	check(w.factions.faction_of(v.id).is_empty())
	_reload()
	var prestige:=k.prestige
	var d:=_end()
	eq(d.count,1)
	eq(d.supporters,1)
	eq(k.prestige,prestige+50)
	eq(d.answers[v.id],"公开支持")
	check(ac.bound_to(k,v))


func test_visitor_can_propose_without_ai_speaking_for_player() -> void:
	w.player=v.id
	_start()
	w.today+=1
	g.daily(ev)
	eq(g.response(k,v),-1)
	var t: Dictionary=ac.options(k,v,"tax")[0]
	check(g.request(v,k,t,ev).ok)
	check(not g.decide(v,k,g.REFUSE).ok)
	g.daily(ev)
	eq(g.response(k,v),g.SUPPORT)
	eq(v.contract,0)
	eq(_end().supporters,1)


func test_refusing_terms_loses_prestige_not_money() -> void:
	_start()
	var gold:=k.gold
	var fame:=k.prestige
	var t: Dictionary={"kind":"gift"}
	check(g.request(v,k,t,ev).ok)
	check(g.resolve(k,v,t,false,ev).ok)
	eq(k.gold,gold)
	var d:=_end()
	eq(d.count,0)
	eq(d.refusals,1)
	eq(k.prestige,fame+30)
	check(f.members.has(v.id))


func test_support_clears_faction_only_after_arrival() -> void:
	w.player=v.id
	_start()
	check(g.decide(v,k,g.SUPPORT).ok)
	check(f.members.has(v.id))
	eq(_end().supporters,1)
	check(ac.bound_to(k,v))
	check(w.factions.faction_of(v.id).is_empty())


func test_interruption_clears_reply() -> void:
	_start()
	check(g.decide(v,k,g.REFUSE).ok)
	var c: Dictionary=w.by_id[g.ceremony(k).place]
	c.occupier="mercia"
	g.daily(ev)
	c.occupier=""
	check(g.ceremony(k).is_empty())
	_start()
	eq(g.response(k,v),-1)
	check(g.decide(v,k,g.ATTEND).ok)
	eq(_end().count,1)


func test_public_support_is_lost_when_promise_broken() -> void:
	_start()
	var t: Dictionary=ac.options(k,v,"tax")[0]
	check(g.request(v,k,t,ev).ok)
	check(g.resolve(k,v,t,true,ev).ok)
	check(w.set_contract(k,v,1,w.today).ok)
	var d:=_end()
	eq(d.supporters,0)
	eq(d.count,0)
	ac.review(w.today,ev)
	check(not ac.bound_to(k,v))


func test_support_does_not_override_a_strong_hook() -> void:
	_start()
	f.forced[v.id]=w.today+500
	check(not g.decide(v,k,g.SUPPORT).ok)
	check(not g.request(v,k,{"kind":"gift"},ev).ok)
	check(g.decide(v,k,g.ATTEND).ok)
	eq(_end().supporters,0)
	check(f.members.has(v.id))


func test_signed_gift_is_paid_once_on_interruption() -> void:
	_start()
	var t: Dictionary={"kind":"gift"}
	var old:=v.gold
	check(g.request(v,k,t,ev).ok)
	check(g.resolve(k,v,t,true,ev).ok)
	eq(v.gold,old+ac.GIFT)
	var c: Dictionary=w.by_id[g.ceremony(k).place]
	c.occupier="mercia"
	g.daily(ev)
	c.occupier=""
	_start()
	check(not g.request(v,k,t,ev).ok)
	eq(v.gold,old+ac.GIFT)


func test_legacy_empty_accords_and_unanswered_player() -> void:
	var data:=w.to_save()
	data.factions.erase("accords")
	var prior:=World.from_save(JSON.parse_string(JSON.stringify(data,"",false,true)))
	check(prior.factions.accords.s.active.is_empty())
	w.player=v.id
	_start()
	var d:=_end()
	eq(d.supporters,0)
	eq(d.refusals,0)
	check(f.members.has(v.id))


func test_full_ui_member_then_crowning() -> void:
	var old:=SaveGame.dir
	SaveGame.dir=OS.get_temp_dir().path_join("accord44_ui_%d" % OS.get_process_id())
	var main: Node=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.play_as("wessex")
	var hud: Hud=main.hud
	w=main.world
	k=w.ruler("wessex")
	k.gold=200
	k.dread=0
	var vs:=w.vassals_of(k).filter(func(q: Person)->bool:return q.adult(w.today))
	var a: Person=vs[0]
	var b: Person=vs[1]
	for q: Person in [a,b]:
		_angry(q)
		check(w.factions.create(q,"liberty","",w.today,ev).ok)
	f=w.factions.faction_of(a.id)
	hud._open_faction(f.id)
	eq(hud.window.rows.size(),2)
	hud._choose_row(0)
	var envoy: Person=w.people[hud.window.envoy]
	var other:=a if envoy==b else b
	var i:=_row(hud,"减税")
	check(i>=0)
	if i>=0:
		hud._choose_row(i)
		eq(envoy.contract,1)
		hud._choose_row(i)
		eq(envoy.contract,0)
		eq(f.members,[other.id])
	g=w.crowning
	check(g.invite(k,other).ok)
	check(g.start(k,"peace",false).ok)
	w.today+=1
	g.daily(ev)
	hud._open_window("campaign",1,{"book":"crown","detail":""})
	var j:=_row(hud,"答应")
	check(j>=0)
	if j>=0:
		hud._choose_row(j)
		eq(other.contract,1)
		hud._choose_row(j)
		eq(other.contract,0)
		eq(g.response(k,other),g.SUPPORT)
		check(w.factions.faction_of(other.id).is_empty())
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))
	SaveGame.dir=old


func _row(hud: Hud,prefix: String) -> int:
	for i in hud.window.rows.size():
		if hud.window.rows[i].name.begins_with(prefix):
			return i
	return -1
