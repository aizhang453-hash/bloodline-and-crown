extends TestCase
const YEAR:=GameDate.YEAR_DAYS
var w:World
var p:Person
var q:Person
var k:Person
var owner:Person
var v:Dictionary
var t:Dictionary


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var j:=w.orient.jp
	p=j.premier()
	q=w.living[j.SON]
	k=j.throne()
	owner=w.living[w.by_id.izu.lord]
	w.player=p.id
	p.gold=170
	k.gold=90
	owner.gold=50
	check(j.rule.request(p,q.id,"province","izu",[]).ok)
	t=j.d.terms[q.id]
	w.today=t.arrive
	check(j.tenure.decide(p,q.id,t.id,0,"work",[]).ok)
	check(j.houses.invest(p,"izu",[]).ok)
	check(j.domains.register(p,"izu",0,[]).ok)
	check(j.roots.settle(p,"izu",q.id,[]).ok)
	v=j.roots.base(p.house,"izu")
	check(j.roots.work(p,"izu",v.id,"guard","",[]).ok)
	w.today=t.next
	check(j.tenure.decide(p,q.id,t.id,1,"light",[]).ok)


func seize() -> Dictionary:
	var j:=w.orient.jp
	j.s.unrest=52
	var res:=j.defiance.start(p,"izu",v.id,"chaos",[])
	check(res.ok,res.text)
	return j.defiance.get_hold("izu")


func descendant(years:int) -> Person:
	var mother:=w.make_noble("yamato",true,37,w.today,"kami")
	w._register(mother)
	return w._new_child(q,mother,w.today-years*YEAR,0)


func test_refusal_waits_for_term_and_redirects_real_income() -> void:
	var j:=w.orient.jp
	var a:=j.defiance
	var baseline:=w.income(owner)
	var control:float=w.by_id.izu.control
	check(not a.start(p,"izu",v.id,"refuse",[]).ok)
	w.today=t.until-100
	check(a.start(p,"izu",v.id,"refuse",[]).ok)
	check(not j.fiefs.apply(p,q.id,"keep",[]).ok)
	check(a.start(p,"izu",v.id,"withdraw",[]).ok)
	check(a.start(p,"izu",v.id,"refuse",[]).ok)
	eq(w.service.post(q),"izu")
	eq(j.d.holds.size(),0)
	w.today=t.until
	j.tenure.monthly([])
	eq(w.service.post(q),"")
	eq(j.d.log[0].outcome,"任满拒交")
	eq(w.by_id.izu.lord,owner.id)
	eq(j.roots.station(q),"izu")
	check(a.contested("izu"))
	check(j.rule.requirements(q,"province","sagami")!="")
	check(w.income(owner).gold<baseline.gold)
	check(w.income(owner).levy<baseline.levy)
	var before:=p.gold
	w._economy()
	var r:=a.get_hold("izu")
	check(is_equal_approx(p.gold-before,r.taken))
	check(r.taken>0)
	check(not w.grant_county(owner,w.by_id.izu,q,w.today,[]).ok)
	var occupied:=w.income(owner)
	check(a.local_guard(r)>0)
	check(a.act(p,"izu",r.id,"yield","",[]).ok)
	eq(a.local_guard(r),0)
	check(w.income(owner).levy>occupied.levy)
	# 收回税簿不会立刻修复失控损失。恢复当地掌控后才应与原始基线相同。
	w.by_id.izu.control=control
	w.land.refresh(w.by_id.izu)
	eq(w.income(owner).levy,baseline.levy)
	eq(j.domains.holder("izu",0),p.house)


func test_marriage_and_manor_are_alternatives_to_approval() -> void:
	var j:=w.orient.jp
	check(not j.defiance.start(p,"izu",v.id,"private",[]).ok)
	check(j.roots.work(p,"izu",v.id,"visit","",[]).ok)
	var u:Person=w.living[j.d.gentry.izu]
	eq(j.roots.kin(v),null)
	check(not j.roots.work(p,"izu",v.id,"visit","",[]).ok)
	u.remember(p.id,"旧交",70,w.today+YEAR)
	check(j.roots.work(p,"izu",v.id,"marry",u.id,[]).ok)
	eq(w.partner_of(q),u)
	eq(j.roots.kin(v),u)
	check(j.defiance.start(p,"izu",v.id,"private",[]).ok)
	eq(j.d.holds.izu.path,"private")
	eq(w.by_id.izu.lord,owner.id)
	check(j.d.requests.is_empty())


func test_enclosure_and_suit_with_no_double_registration() -> void:
	var j:=w.orient.jp
	var c:Dictionary=w.by_id.izu
	var before:float=c.mood
	check(j.roots.work(p,"izu",v.id,"encroach","",[]).ok)
	eq(j.domains.plot(p.house,"izu").fields,2)
	eq(j.domains.holder("izu",1),p.house)
	check(not j.domains.register(p,"izu",1,[]).ok)
	check(c.mood<before)
	check(not j.fiefs.apply(p,q.id,"keep",[]).ok)
	check(j.domains.manage(p,"izu","settle","keep",[]).ok)
	w.today+=91
	check(j.roots.work(p,"izu",v.id,"guard","",[]).ok)
	check(j.defiance.start(p,"izu",v.id,"private",[]).ok)


func test_recognition_and_cadet_only_after_seal() -> void:
	var r:=seize()
	var a:=w.orient.jp.defiance
	check(not a.act(p,"izu",r.id,"branch","",[]).ok)
	w.today+=91
	check(a.act(p,"izu",r.id,"branch","",[]).ok)
	check(not a.act(owner,"izu",r.id,"recognize","",[]).ok)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var j:=back.orient.jp
	eq(j.d.holds.izu.stage,"plea")
	var gold:float=back.me().gold
	check(j.defiance.act(j.throne(),"izu",r.id,"recognize","",[]).ok)
	check(not j.defiance.act(j.throne(),"izu",r.id,"recognize","",[]).ok)
	eq(back.me().gold,gold-10)
	eq(back.by_id.izu.lord,q.id)
	var son:Person=back.living[q.id]
	check(son.house!=p.house)
	eq(j.domains.holder("izu",0),son.house)
	check(j.roots.base(p.house,"izu").is_empty())
	eq(back.service.post(son),"")
	check(j.d.holds.is_empty())


func test_strong_heir_keeps_control_but_court_still_has_recourse() -> void:
	var j:=w.orient.jp
	var child:=descendant(18)
	var r:=seize()
	v.guards=3
	v.ties=6
	w.today+=91
	check(j.defiance.act(p,"izu",r.id,"keep","",[]).ok)
	var stale:int=r.id
	w.kill(q,w.today,[])
	eq(v.who,child.id)
	eq(v.ties,6)
	eq(v.guards,2)
	check(j.defiance.contested("izu"))
	check(not j.defiance.act(k,"izu",stale,"recognize","",[]).ok)
	eq(w.by_id.izu.lord,owner.id)
	eq(w.service.post(child),"")
	check(j.defiance.act(k,"izu",r.id,"dispatch","",[]).ok)
	eq(r.stage,"march")


func test_weak_heir_keeps_family_property_not_control() -> void:
	var j:=w.orient.jp
	var child:=descendant(4)
	seize()
	v.ties=1
	v.support=0
	w.kill(q,w.today,[])
	eq(v.who,child.id)
	eq(v.ties,1)
	eq(j.domains.holder("izu",0),p.house)
	check(j.d.holds.is_empty())
	eq(w.by_id.izu.lord,owner.id)


func test_march_has_cost_delay_and_effective_resistance() -> void:
	var j:=w.orient.jp
	var a:=j.defiance
	var r:=seize()
	var gold:=k.gold
	var ev:=[]
	check(a.act(k,"izu",r.id,"dispatch","",ev).ok)
	check(ev.any(func(e):return e.type=="jp_march" and e.person==p.id and e.at=="izu"))
	eq(k.gold,gold-12)
	eq(r.stage,"march")
	check(a.act(p,"izu",r.id,"rally","",[]).ok)
	check(not a.act(p,"izu",r.id,"rally","",[]).ok)
	v.guards=3
	v.ties=6
	w.by_id.izu.garrison=0
	w.today=r.due
	j.defiance.monthly([])
	eq(r.won,1)
	eq(r.stage,"hold")
	check(a.contested("izu"))
	eq(w.by_id.izu.lord,owner.id)
	check(a.act(p,"izu",r.id,"keep","",[]).ok)
	check(a.act(k,"izu",r.id,"reject","",[]).ok)
	check(a.contested("izu"))


func test_weak_hold_suppressed_and_combat_pauses_during_occupation() -> void:
	var j:=w.orient.jp
	var r:=seize()
	check(j.defiance.act(k,"izu",r.id,"dispatch","",[]).ok)
	w.today=r.due
	w.by_id.izu.occupier="tang"
	j.defiance.monthly([])
	eq(r.stage,"march")
	check(not j.defiance.contested("izu"))
	w.by_id.izu.occupier=""
	w.by_id.izu.garrison=300
	j.defiance.monthly([])
	check(j.d.holds.is_empty())
	eq(v.guards,0)
	eq(w.by_id.izu.lord,owner.id)
	check(j.kin.career(q).until>w.today+YEAR)


func test_give_back_exact_plot_after_save() -> void:
	var j:=w.orient.jp
	check(j.roots.work(p,"izu",v.id,"encroach","",[]).ok)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	j=back.orient.jp
	eq(j.domains.holder("izu",1),p.house)
	var cash:=back.me().gold
	check(j.domains.manage(back.me(),"izu","settle","waive",[]).ok)
	eq(back.me().gold,cash)
	eq(j.domains.holder("izu",1),"")
	eq(j.domains.holder("izu",0),p.house)
	eq(j.houses.record(back.me()).manors.izu,1)
	check(not j.domains.manage(back.me(),"izu","settle","waive",[]).ok)


func test_head_dies_while_son_is_already_in_charge() -> void:
	var j:=w.orient.jp
	var r:=seize()
	var stale:int=r.id
	v.guards=3
	v.ties=6
	j.houses.record(p).preferred=q.id
	var ev:=[]
	w.kill(p,w.today,ev)
	eq(j.houses.head(p.house),q)
	eq(r.head,q.id)
	eq(v.who,q.id)
	eq(j.domains.holder("izu",0),q.house)
	eq(v.ties,6)
	eq(v.guards,2)
	eq(w.service.post(q),"")
	eq(w.by_id.izu.lord,owner.id)
	check(ev.any(func(e):return e.type=="office_heir" and e.person==q.id))
	check(j.defiance.contested("izu"))
	check(not j.defiance.act(k,"izu",stale,"dispatch","",[]).ok)
	check(j.defiance.act(k,"izu",r.id,"dispatch","",[]).ok)


func test_captain_must_choose_and_court_cannot_spend_twice() -> void:
	var j:=w.orient.jp
	var a:=j.defiance
	var r:=seize()
	var candidates:=a.captains(r)
	check(not candidates.is_empty())
	if candidates.is_empty():
		return
	var captain:Person=w.living[candidates[0].id]
	w.player=captain.id
	var power:=a.force(r)
	k.gold=11
	check(not a.act(k,"izu",r.id,"summon",captain.id,[]).ok)
	k.gold=12
	check(a.act(k,"izu",r.id,"summon",captain.id,[]).ok)
	eq(r.stage,"call")
	eq(a.force(r),power)
	check(a.act(captain,"izu",r.id,"refuse","",[]).ok)
	eq(k.gold,12)
	check(a.act(k,"izu",r.id,"summon",captain.id,[]).ok)
	var invitation:int=r.id
	check(a.act(captain,"izu",invitation,"accept","",[]).ok)
	check(not a.act(captain,"izu",invitation,"accept","",[]).ok)
	eq(k.gold,0)
	check(a.force(r)>power)
	var prestige:=captain.prestige
	var ratio:=captain.levy_ratio
	w.by_id.izu.garrison=600
	w.today=r.due
	a.monthly([])
	check(j.d.holds.is_empty())
	check(captain.prestige>prestige)
	check(captain.levy_ratio<ratio)


func test_no_ai_takeover_for_players_house() -> void:
	var j:=w.orient.jp
	j.s.unrest=75
	j.s.right=20
	v.guards=2
	v.ties=5
	j.defiance.initiative([])
	check(j.d.holds.is_empty())
	w.player=k.id
	j.s.civil=""
	j.fiefs.monthly([])
	check(j.d.requests.is_empty())
	j.defiance.initiative([])
	check(j.defiance.contested("izu"))
	eq(w.by_id.izu.lord,owner.id)


func test_child_can_draw_on_living_local_parent() -> void:
	var j:=w.orient.jp
	check(j.roots.work(p,"izu",v.id,"visit","",[]).ok)
	var u:Person=w.living[j.d.gentry.izu]
	u.remember(p.id,"乡亲",70,w.today+365)
	check(j.roots.work(p,"izu",v.id,"marry",u.id,[]).ok)
	var child:=w._new_child(q,u,w.today,0)
	seize()
	v.guards=3
	v.ties=5
	w.kill(q,w.today,[])
	eq(v.who,child.id)
	eq(j.roots.local_parent(v),u)
	var strength:=j.roots.strength(v)
	w.kill(u,w.today,[])
	eq(j.roots.local_parent(v),null)
	eq(j.roots.strength(v),strength-6)
	eq(v.ties,5)
	eq(j.domains.holder("izu",0),p.house)


func test_powerful_court_can_refuse_after_defeat() -> void:
	var j:=w.orient.jp
	var a:=j.defiance
	var r:=seize()
	w.today+=91
	r.won=1
	j.s.right=98
	j.s.unrest=0
	w.by_id.izu.garrison=500
	check(a.consent(r)<0)
	check(a.act(p,"izu",r.id,"keep","",[]).ok)
	w.today+=42
	a.monthly([])
	eq(r.stage,"hold")
	check(a.contested("izu"))
	eq(w.by_id.izu.lord,owner.id)
	check(r.ask_after>w.today)
	w.by_id.izu.garrison=0
	j.s.right=10
	j.s.unrest=80
	v.guards=3
	v.ties=6
	check(a.consent(r)>0)


func test_arrival_day_and_no_appointment_during_dispute() -> void:
	var j:=w.orient.jp
	var a:=j.defiance
	var r:=seize()
	check(not w.service._install(k,"izu",p).ok)
	check(not w.service._install(k,"sagami",q).ok)
	check(a.act(k,"izu",r.id,"dispatch","",[]).ok)
	w.by_id.izu.garrison=600
	w.today=r.due-1
	a.daily([])
	check(a.contested("izu"))
	w.today+=1
	a.daily([])
	check(j.d.holds.is_empty())
	var ratio:=k.levy_ratio
	a.daily([])
	eq(k.levy_ratio,ratio)
