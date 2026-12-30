extends TestCase
const Book:=preload("res://scripts/chronicle.gd")
const POEM:="rh_868_zarang"
const STUDY:="rh_885_chichester"
var w:World
var k:Person
var p:Person


func before_each()->void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	k=w.ruler("saffarid")
	k.gold=50


func recruit(at:="zarang")->void:
	p=w.service.create(at)
	p.base_skills.learning=18
	w.player=p.id


func reload_world()->void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	k=w.people[k.id]
	if p!=null:
		p=w.people[p.id]


func go(id:=POEM)->Dictionary:
	w.today=Book.by_id[id].at
	var events:=[]
	w.chronicle.on_day(w,w.today,events)
	w.chronicle.on_day(w,w.today,events)
	for e in events:
		if e.type=="chronicle" and e.entry.id==id:
			return e.entry
	return {}


func choose(e:Dictionary,key:String)->String:
	return Book.respond({"entry":e,"me":w.me(),"w":w,"events":[],"day":e.day},key)


func test_completing_real_paid_work_and_one_request()->void:
	recruit()
	var gold:=p.gold
	var fame:=k.prestige
	var e:=go()
	check(e.pending)
	eq(e.decision_by,p.id)
	check(choose(e,"accept")!="")
	eq(k.gold,42)
	eq(p.gold,gold)
	eq(choose(e,"accept"),"")
	reload_world()
	var a:=w.service.camp(p)
	w.today=a.job.until-1
	w.service.daily([])
	eq(a.done,0)
	w.today+=1
	w.service.daily([])
	w.service.daily([])
	eq(a.done,1)
	eq(p.gold,gold+8)
	eq(k.prestige,fame+25)
	eq(w.service.s.merit[p.id],10)
	check(w.service.patron.record(k).line.contains("收取"))
	check(not w.service.patron.manual(k,p,"zarang","zarang","verse").ok)
	k.remember(p.id,"旧交",50,w.today+1000,true)
	check(w.service.patron.request(p,k).ok)
	check(not w.service.patron.request(p,k).ok)
	eq(k.gold,40)
	eq(a.stores,38)


func test_offsite_uses_registered_guest_and_does_not_interrupt_player()->void:
	w.player=w.ruler("wessex").id
	var e:=go()
	eq(e.get("pending",false),false)
	check(e.choice.contains("立下聘约"))
	eq(k.gold,42)
	var rec:=w.service.patron.record(k)
	check(rec.active)
	var q:Person=w.living[rec.who]
	var a:=w.service.camp(q)
	eq(a.at,"herat")
	eq(a.job.to,"zarang")
	w.today=a.job.arrival
	w.service.daily([])
	eq(a.at,"zarang")
	w.today=a.job.until
	w.service.daily([])
	check(e.choice.contains("献上颂辞"))
	check(not rec.active)
	eq(w.service.camp(q),{})
	eq(q.court,w.council.key_of(k))
	eq(q.gold,8)
	eq(w.warfare.wars.size(),0)


func test_host_or_traveller_can_decline()->void:
	w.player=k.id
	var before:=w.living.size()
	var e:=go()
	eq(e.decision_by,k.id)
	check(choose(e,"wait")!="")
	eq(k.gold,50)
	eq(w.living.size(),before)
	eq(w.service.s.camps.size(),0)
	w.player=""
	k=w.ruler("wessex")
	k.gold=50
	recruit("st_davids")
	p.tongues.append("english")
	e=go(STUDY)
	eq(e.decision_by,p.id)
	check(choose(e,"wait")!="")
	eq(k.gold,50)
	check(w.service.camp(p).job.is_empty())


func test_tutor_returns_after_half_year_with_one_payment()->void:
	k=w.ruler("wessex")
	k.gold=50
	recruit("st_davids")
	p.tongues.append("english")
	var prev:=float(k.xp.get("learning",0))
	var e:=go(STUDY)
	eq(e.decision_by,p.id)
	check(choose(e,"accept")!="")
	var a:=w.service.camp(p)
	check(a.stores<24)
	var stores:int=a.stores
	eq(k.gold,34)
	w.today=a.job.arrival
	w.service.daily([])
	eq(a.at,"chichester")
	eq(a.job.until,w.today+180)
	w.today+=180
	w.service.daily([])
	eq(a.done,1)
	eq(p.gold,28)
	eq(k.xp.learning,prev+200)
	eq(a.job.kind,-1)
	reload_world()
	a=w.service.camp(p)
	w.today=a.job.until
	w.service.daily([])
	eq(a.at,"st_davids")
	eq(a.done,1)
	eq(a.stores,stores)
	eq(p.gold,28)
	check(a.job.is_empty())


func test_reading_pending_after_reload_and_guest_has_moved()->void:
	recruit()
	go()
	reload_world()
	var ev:=[]
	w.chronicle.resume_pending(w,ev)
	var restored:=ev.filter(func(v):return v.entry.id==POEM)
	eq(restored.size(),1)
	var e:Dictionary=restored[0].entry
	w.service.camp(p).at="bust"
	check(choose(e,"accept").contains("迁走"))
	eq(k.gold,50)
	check(w.service.camp(p).job.is_empty())


func test_insufficient_funds_and_occupier()->void:
	k.gold=7
	w.player=w.ruler("wessex").id
	check(go().is_empty())
	check(w.chronicle.reports[POEM].contains("金币"))
	k.gold=10
	w.by_id.zarang.occupier="occupied"
	check(not w.service.patron.commission(k,null,"zarang","herat","verse").ok)
	eq(w.service.s.camps.size(),0)
	eq(k.gold,10)


func test_no_timeline_allows_manual_and_refunds_interrupted_work()->void:
	recruit()
	w.rules.timeline="free"
	check(go().is_empty())
	check(not w.chronicle.reports.has(POEM))
	var b:=w.service.patron
	check(b.manual(k,p,"zarang","zarang","verse").ok)
	w.warfare.sieges.zarang={}
	w.service.daily([])
	w.service.daily([])
	eq(k.gold,50)
	eq(p.gold,12)
	eq(w.service.camp(p).done,0)
	check(w.service.camp(p).job.is_empty())
	check(not b.record(k).active)
	check(b.record(k).line.contains("聘金已退"))


func test_host_changes_before_answer_and_no_overdraw()->void:
	w.player=k.id
	var e:=go()
	k.gold=1
	eq(choose(e,"accept"),"")
	k.gold=50
	w.by_id.zarang.holder="wessex"
	check(choose(e,"accept").contains("不掌管"))
	eq(k.gold,50)
	check(w.service.s.camps.is_empty())


func test_scribe_translates_and_must_stay_until_paid()->void:
	recruit()
	p.culture="welsh"
	var b:=w.service.patron
	check(b.problem(k,p,"zarang","zarang","verse").contains("波斯语"))
	check(w.service.company.hire(p,"scribe").ok)
	var q:=w.service.company.officer(p,"scribe")
	check(b.manual(k,p,"zarang","zarang","verse").ok)
	q.prisoner_of="absent"
	w.today=w.service.camp(p).job.until
	w.service.daily([])
	eq(k.gold,50)
	eq(p.gold,7)
	eq(w.service.camp(p).done,0)


func test_ruler_manually_pays_in_peacetime()->void:
	w.player=k.id
	w.rules.timeline="free"
	var at:String=w.realms[k.realm].capital
	var b:=w.service.patron
	check(b.manual(k,null,at,at,"verse").ok)
	check(not b.manual(k,null,at,at,"verse").ok)
	eq(k.gold,42)
	w.today+=30
	w.service.daily([])
	check(not b.record(k).active)
	eq(w.living[b.record(k).who].gold,8)


func test_court_can_change_before_the_tutor_arrives()->void:
	k=w.ruler("wessex")
	k.gold=50
	recruit("st_davids")
	p.tongues.append("english")
	var e:=go(STUDY)
	check(choose(e,"accept")!="")
	var a:=w.service.camp(p)
	var packed:int=a.stores
	w.by_id.chichester.holder="dyfed"
	w.today+=1
	w.service.daily([])
	check(a.job.is_empty())
	eq(k.gold,50)
	eq(a.at,"st_davids")
	eq(a.stores,packed)
	eq(p.gold,12)
	check(e.choice.contains("中止"))


func test_old_patron_can_invite_again_after_return()->void:
	k=w.ruler("wessex")
	k.gold=80
	recruit("st_davids")
	p.tongues.append("english")
	var at:String=w.realms.wessex.capital
	var b:=w.service.patron
	check(not b.manual(k,p,at,"st_davids","verse").ok)
	var e:=go(STUDY)
	check(choose(e,"accept")!="")
	var a:=w.service.camp(p)
	w.today=a.job.until
	w.service.daily([])
	w.today=a.job.until
	w.service.daily([])
	eq(a.at,"st_davids")
	check(not b.request(p,k).ok)
	w.today+=365
	check(b.manual(k,p,at,"st_davids","verse").ok)
	w.today=a.job.until
	w.service.daily([])
	eq(a.at,at)
	eq(a.done,2)
	eq(k.gold,56)
