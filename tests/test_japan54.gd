extends TestCase
const YEAR:=GameDate.YEAR_DAYS
var w:World
var p:Person
var q:Person
var k:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	p=w.orient.jp.premier()
	q=w.people[w.orient.jp.SON]
	k=w.ruler("heian_court")
	w.player=p.id
	p.gold=160


func child(f:Person,years:int) -> Person:
	var mother:=w.make_noble("yamato",true,35,w.today,"kami")
	w._register(mother)
	return w._new_child(f,mother,w.today-years*YEAR,0)


func serve(at:="izu",second:="regular") -> Dictionary:
	var j:=w.orient.jp
	check(j.rule.request(p,q.id,"province",at,[]).ok)
	var t:Dictionary=j.d.terms[q.id]
	check(t.arrive>w.today)
	check(not j.tenure.decide(p,q.id,t.id,0,"work",[]).ok)
	check(at not in j.houses.seats(p))
	w.today=t.arrive
	eq(j.tenure.stationed(q),at)
	check(j.tenure.decide(p,q.id,t.id,0,"work",[]).ok)
	check(not j.tenure.decide(p,q.id,t.id,0,"work",[]).ok)
	check(j.houses.invest(p,at,[]).ok)
	check(j.domains.register(p,at,0,[]).ok)
	check(not j.domains.register(p,at,0,[]).ok)
	w.today=t.next
	check(j.tenure.decide(p,q.id,t.id,1,second,[]).ok)
	return t


func request(at:String,mode:String) -> Dictionary:
	var j:=w.orient.jp
	var res:=j.fiefs.apply(p,q.id,mode,[])
	check(res.ok,res.text)
	check(not j.fiefs.apply(p,q.id,mode,[]).ok)
	return j.d.requests.get(at,{})


func test_consent_save_and_local_succession() -> void:
	var t:=serve()
	var heir:=child(q,9)
	var r:=request("izu","branch")
	var j:=w.orient.jp
	var owner:Person=w.living[r.owner]
	var gold:=p.gold
	check(not j.fiefs.review(k,r.at,r.id,"court",true,[]).ok)
	check(j.fiefs.review(owner,r.at,r.id,"lord",true,[]).ok)
	check(not j.fiefs.review(owner,r.at,r.id,"lord",true,[]).ok)
	eq(w.by_id.izu.lord,owner.id)
	eq(p.gold,gold)
	var v:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var a:=v.orient.jp
	var f:Person=v.people[p.id]
	var son:Person=v.people[q.id]
	eq(a.d.requests.izu.stage,"court")
	check(a.fiefs.review(a.throne(),r.at,r.id,"court",true,[]).ok)
	check(not a.fiefs.review(a.throne(),r.at,r.id,"court",true,[]).ok)
	eq(f.gold,gold-8)
	eq(v.by_id.izu.lord,son.id)
	check(f.house!=son.house)
	eq(v.dynasties.dyn_of(son.house),v.dynasties.dyn_of(f.house))
	eq(v.living[heir.id].house,son.house)
	eq(a.domains.holder("izu",0),son.house)
	check(a.houses.record(f).manors.has("heian"))
	check(not a.houses.record(f).manors.has("izu"))
	eq(v.service.post(son),"izu")
	v.today=t.until
	v.service.monthly([])
	a.monthly([])
	eq(v.service.post(son),"")
	eq(v.by_id.izu.lord,son.id)
	v.kill(son,v.today,[])
	eq(v.by_id.izu.lord,heir.id)
	eq(a.houses.head(son.house),v.living[heir.id])
	eq(v.service.post(v.living[heir.id]),"")


func test_one_owner_two_decisions_keep() -> void:
	serve("musashi")
	var j:=w.orient.jp
	var r:=request("musashi","keep")
	eq(r.owner,k.id)
	w.player=k.id
	w.today+=65
	j.fiefs.monthly([])
	eq(r.stage,"lord")
	check(j.fiefs.review(k,r.at,r.id,"lord",true,[]).ok)
	w.today+=40
	j.fiefs.monthly([])
	eq(w.by_id.musashi.lord,k.id)
	check(not j.fiefs.review(k,r.at,r.id,"lord",true,[]).ok)
	check(j.fiefs.review(k,r.at,r.id,"court",true,[]).ok)
	eq(w.by_id.musashi.lord,q.id)
	eq(p.house,q.house)
	eq(j.domains.holder(r.at,0),p.house)
	eq(j.houses.record(p).preferred,q.id)


func test_land_and_lord_checked_again() -> void:
	var j:=w.orient.jp
	check(j.fiefs.land_problem("sagami")!="")
	check(j.fiefs.land_problem("heian")!="")
	serve()
	var r:=request("izu","keep")
	var gold:=p.gold
	check(j.fiefs.review(w.people[r.owner],r.at,r.id,"lord",true,[]).ok)
	w._set_lord(w.by_id.izu,k)
	check(not j.fiefs.review(k,r.at,r.id,"court",true,[]).ok)
	eq(w.by_id.izu.lord,k.id)
	eq(p.gold,gold)
	eq(j.d.requests.size(),0)
	check(not j.fiefs.apply(p,q.id,"keep",[]).ok)


func test_recall_prevents_grant_and_confiscates() -> void:
	var gold:=q.gold
	var t:=serve("izu","graft")
	var j:=w.orient.jp
	eq(q.gold,gold+9)
	check(not j.fiefs.apply(p,q.id,"keep",[]).ok)
	check(j.tenure.audit(p,q.id,t.id,[]).ok)
	eq(q.gold,gold)
	eq(w.service.post(q),"")
	check(not j.tenure.audit(p,q.id,t.id,[]).ok)
	check(j.rule.requirements(q,"province","izu")!="")
	w.today+=3*YEAR
	eq(j.rule.requirements(q,"province","izu"),"")
	eq(j.kin.career(q).bad,1)
	eq(j.domains.holder("izu",0),p.house)


func test_income_dispute_and_post_legacy() -> void:
	var t:=serve()
	var j:=w.orient.jp
	check(j.domains.manage(p,t.at,"rent","heavy",[]).ok)
	var lord:Person=w.living[w.by_id.izu.lord]
	check(j.domains.manage(p,t.at,"patron",lord.id,[]).ok)
	var gold:=lord.gold
	eq(j.domains.revenue(p,[]),11)
	eq(j.domains.revenue(p,[]),0)
	eq(lord.gold,gold+1)
	check(not j.fiefs.apply(p,q.id,"branch",[]).ok)
	check(j.domains.manage(p,t.at,"settle","waive",[]).ok)
	check(not j.domains.manage(p,t.at,"settle","waive",[]).ok)
	w.today=t.next
	check(j.tenure.decide(p,q.id,t.id,2,"guard",[]).ok)
	var rank:=j.kin.rank(q)
	w.today=t.until
	w.service.monthly([])
	j.monthly([])
	eq(j.kin.rank(q),rank+1)
	eq(j.d.log[0].score,9)
	eq(w.service.post(q),"")
	check(not j.tenure.decide(p,q.id,t.id,3,"check",[]).ok)
	check("izu" not in j.houses.seats(p))
	check(j.domains.own(p,"izu"))


func test_court_education_ranks_and_old_save() -> void:
	var j:=w.orient.jp
	var toru:Person=w.living.jp_toru
	eq(w.people.jp_yukihira.father,w.people.jp_narihira.father)
	eq(w.people.jp_narihira.father,"jp_abo")
	eq(w.people[j.SON].father,"jp_nagara")
	check(w.legal_child(p,q))
	eq(toru.father,"jp_saga")
	eq(w.dynasties.dyn_of(w.people.jp_yasunori.house),p.house)
	eq(j.tenure.stationed(w.people.jp_yasunori),"bitchu")
	check(j.kin.standing(p.house)>j.kin.standing(w.people.jp_yasunori.house))
	var c:=child(k,7)
	k.gold=30
	var fame:=j.kin.influence(toru.house)
	check(j.kin.mentor(k,c.id,toru.id,[]).ok)
	check(not j.kin.mentor(k,c.id,p.id,[]).ok)
	eq(c.guardian,toru.id)
	w.today+=YEAR
	j.kin.pupils([])
	eq(j.kin.influence(toru.house),fame)
	w.today+=YEAR
	j.kin.pupils([])
	eq(j.kin.influence(toru.house),fame+5)
	var save:=w.to_save()
	save.orient.japan.erase("provinces")
	var back:=World.from_save(JSON.parse_string(JSON.stringify(save,"",false,true)))
	eq(back.orient.jp.d.requests.size(),0)
	check(back.orient.jp.d.terms.has("jp_yasunori"))
	eq(back.orient.jp.d.careers.size(),1)


func retainer(owner:Person) -> Person:
	w.player=owner.id
	owner.gold=220
	var u:=w.make_noble("yamato",false,38,w.today,"kami")
	u.court="p:"+owner.id
	w._register(u)
	check(w.orient.jp.houses.marshal(owner,u.id,[]).ok)
	return u


func test_stipend_service_passes_to_child() -> void:
	var j:=w.orient.jp
	var lord:Person=w.people[w.by_id.izu.lord]
	var v:=retainer(lord)
	check(w.is_player_court(v))
	var son:=child(v,15)
	check(j.houses.invest(lord,"izu",[]).ok)
	check(j.domains.register(lord,"izu",0,[]).ok)
	check(j.kin.serve(lord,v.id,"pension","izu",[]).ok)
	check(j.kin.serve(lord,v.id,"promise",son.id,[]).ok)
	var gold:=v.gold
	eq(j.domains.revenue(lord,[]),3)
	eq(v.gold,gold+2)
	w.kill(v,w.today,[])
	var a:=j.houses.record(lord)
	check(a.get("waiting",{}).has(son.id))
	eq(j.domains.plot(lord.house,"izu").stipend,"")
	w.today+=YEAR
	j.kin.year([])
	check(son.id in a.retainers)
	eq(j.domains.plot(lord.house,"izu").stipend,son.id)
	check(j.kin.sworn(lord,son))
	check(j.kin.serve(lord,son.id,"reward","",[]).ok)
	j.d.bonds[son.id].loyal=70
	check(j.kin.reward_land(lord,son.id,"izu",[]).ok)
	eq(w.by_id.izu.lord,son.id)
	eq(j.domains.plot(lord.house,"izu").stipend,"")
	check(not son.id in a.retainers)


func test_lord_dies_retainer_decides() -> void:
	var j:=w.orient.jp
	var lord:Person=w.people[w.by_id.sagami.lord]
	var v:=retainer(lord)
	var z:=retainer(lord)
	j.d.bonds[v.id].loyal=70
	j.d.bonds[z.id].loyal=45
	var heir:=child(lord,19)
	w.kill(lord,w.today,[])
	heir=w.people[w.by_id.sagami.lord]
	eq(v.court,"p:"+heir.id)
	eq(z.court,"")
	j.houses.clean([])
	check(v.id in j.houses.record(heir).retainers)
	check(not j.d.bonds.has(z.id))
	eq(j.kin.loyal(heir,v),55)


func test_lord_can_decline_and_expired_consent_never_grants() -> void:
	var t:=serve()
	var r:=request("izu","keep")
	var j:=w.orient.jp
	w.player=r.owner
	w.today+=65
	j.fiefs.monthly([])
	eq(r.stage,"lord")
	check(j.fiefs.review(w.me(),r.at,r.id,"lord",false,[]).ok)
	eq(w.by_id.izu.lord,r.owner)
	eq(j.d.requests.size(),0)
	w.today+=181
	w.player=p.id
	var second:=request("izu","branch")
	check(j.fiefs.review(w.people[r.owner],r.at,second.id,"lord",true,[]).ok)
	w.today=t.until
	j.monthly([])
	eq(w.by_id.izu.lord,r.owner)
	eq(j.d.requests.size(),0)
	check(not j.fiefs.review(k,r.at,second.id,"court",true,[]).ok)
	eq(q.house,p.house)


func test_same_plot_and_households_are_exclusive() -> void:
	var j:=w.orient.jp
	var t:=serve()
	var owner:Person=w.people[w.by_id.izu.lord]
	owner.gold=90
	check(j.houses.invest(owner,t.at,[]).ok)
	check(not j.domains.register(owner,t.at,0,[]).ok)
	check(j.domains.register(owner,t.at,1,[]).ok)
	eq(j.domains.holder(t.at,1),owner.house)
	check(not j.domains.manage(p,t.at,"manager",q.id,[]).ok)
	var steward:=child(p,24)
	check(j.domains.manage(p,t.at,"manager",steward.id,[]).ok)
	check(j.domains.manage(p,t.at,"rent","light",[]).ok)
	var old:=steward.gold
	j.domains.revenue(p,[])
	eq(steward.gold,old+1)


func test_stronger_house_can_contest_the_regency() -> void:
	var j:=w.orient.jp
	var toru:Person=w.people.jp_toru
	j.s.civil=""
	toru.prestige=120
	j.kin.change(toru.house,50)
	j.s.edicts[toru.house]=w.today+YEAR
	j.kin.change(p.house,30)
	check(j.rule.mandate(toru,"civil")>=j.rule.threshold("civil"))
	check(j.rule.mandate(p,"civil")>j.rule.mandate(toru,"civil"))
	w.player=toru.id
	check(j.rule.request(toru,toru.id,"civil","",[]).ok)
	w.today+=65
	j.rule.petitions([])
	eq(j.premier(),null)
	check(j.s.petitions.has(p.id))
	w.today+=65
	j.rule.petitions([])
	eq(j.premier(),p)


func test_royal_pupil_inherits_and_remembers() -> void:
	var j:=w.orient.jp
	var c:=child(k,7)
	var t:Person=w.people.jp_toru
	k.gold=25
	check(j.kin.mentor(k,c.id,t.id,[]).ok)
	for year in 2:
		w.today+=YEAR
		j.kin.pupils([])
	var bonus:=j.kin.support(t)
	w.realms.heian_court.ruler_id=c.id
	c.realm="heian_court"
	k.realm=""
	eq(j.kin.support(t),bonus+12)
