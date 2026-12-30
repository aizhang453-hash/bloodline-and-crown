extends TestCase
const Draft:=preload("res://scripts/founder_draft.gd")
var w:World
var g:HouseService
var p:Person
var a:Dictionary
var spouse:Person


func before_each()->void:
	w=World.load_867(7,{"wars":"off"},false,["persia"])
	var d:=Draft.new(w,"zarang")
	d.married=true
	d.sons=1
	d.daughters=1
	check(d.begin().ok)
	w.player=d.p.id
	sync()


func sync()->void:
	g=w.service
	p=w.me()
	a=g.camp(p)
	spouse=p.living_spouse()


func reload_world()->void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	sync()


func test_real_companions_and_exclusive_duties()->void:
	var c:=g.company
	eq(c.members(p).size(),3)
	var child:Person=w.legal_children(p)[0]
	check(not c.assign(p,"scribe",child).ok)
	check(not c.assign(p,"guide",w.ruler("saffarid")).ok)
	check(c.assign(p,"guide",spouse).ok)
	check(c.days(p,20)<20)
	check(c.assign(p,"scribe",spouse).ok)
	eq(c.officer(p,"guide"),null)
	eq(c.officer(p,"scribe"),spouse)
	spouse.prisoner_of="absent"
	eq(c.strength(p,"scribe"),0)
	spouse.prisoner_of=""
	eq(c.officer(p,"scribe"),spouse)
	check(c.assign(p,"scribe",null).ok)
	eq(c.strength(p,"scribe"),0)


func test_local_recruit_and_old_job_payment()->void:
	var c:=g.company
	var old:=p.gold
	check(c.hire(p,"steward").ok)
	var q:=c.officer(p,"steward")
	eq(q.culture,w.by_id.zarang.folk)
	eq(w.memory.locations.home(q),"zarang")
	eq(p.gold,old-c.HIRE)
	var base:=12+int(p.skill("stewardship",w.today)/2)
	var extra:=c.bonus(p,1)
	check(extra>0)
	a.stores=0
	check(g.depart(p,"farah",1).ok)
	check(not c.dismiss(p,q).ok)
	eq(w.memory.locations.place(spouse,{}),"")
	eq(w.memory.locations.place(q,{}),"")
	w.today=a.job.until
	g.daily([])
	eq(p.gold,old-c.HIRE+base+extra)
	eq(a.stores,0)
	eq(w.memory.locations.home(q),"farah")
	check(c.dismiss(p,q).ok)
	eq(c.officer(p,"steward"),null)
	check(not c.dismiss(p,q).ok)


func test_stores_foraging_and_capacity()->void:
	var c:=g.company
	eq(c.stock(a),24)
	check(c.supply(p,false).ok)
	check(not c.supply(p,false).ok)
	check(c.supply(p,true).ok)
	eq(c.stock(a),c.capacity(a))
	check(not c.supply(p,true).ok)
	eq(p.gold,10)
	check(g.improve(p).ok)
	eq(c.capacity(a),50)
	check(not c.supply(p,true).ok)
	w.today+=30
	check(c.supply(p,false).ok)
	reload_world()
	check(not g.company.supply(p,false).ok)


func test_migration_consumes_once_and_is_not_a_job()->void:
	var c:=g.company
	check(c.hire(p,"guide").ok)
	var travel:=c.route(p,"zarang","herat")
	check(travel.food>0)
	eq(travel.family,5)
	a.stores=travel.food-1
	check(not c.march(p,"zarang","herat").ok)
	a.stores=travel.food
	check(c.march(p,"zarang","herat").ok)
	check(not c.march(p,"zarang","herat").ok)
	eq(a.stores,0)
	eq(a.at,"zarang")
	var guide:=c.officer(p,"guide").id
	reload_world()
	check(not g.depart(p,"herat",0).ok)
	eq(g.company.officer(p,"guide").id,guide)
	w.today=a.job.until
	g.daily([])
	g.daily([])
	eq(a.at,"herat")
	eq(a.done,0)
	eq(a.stores,0)
	eq(w.memory.locations.home(w.people[guide]),"herat")
	check(not g.company.march(p,"zarang","herat").ok)


func test_death_preserves_equipment_but_not_contract()->void:
	var k:=w.ruler("saffarid")
	k.gold=30
	check(g.company.hire(p,"guide").ok)
	var mate:=g.company.officer(p,"guide")
	a.stores=13
	p.base_skills.learning=15
	check(g.patron.manual(k,p,"zarang","zarang","verse").ok)
	w.kill(p,w.today,[])
	eq(k.gold,30)
	eq(g.s.camps.size(),1)
	var next:Person=w.living[g.s.camps.keys()[0]]
	eq(g.company.officer(next,"guide"),mate)
	eq(g.company.stock(g.camp(next)),13)
	check(g.camp(next).job.is_empty())
	check(not g.patron.record(k).active)


func test_settling_takes_followers_to_court()->void:
	check(g.company.hire(p,"guide").ok)
	var q:=g.company.officer(p,"guide")
	p.gold=60
	a.done=3
	a.at="hampshire"
	check(g.settle(p,[]).ok)
	check(g.camp(p).is_empty())
	eq(q.court,w.council.key_of(p))
	eq(w.council.owner_of(q.court),p)
	check(not g.company.hire(p,"guide").ok)


func test_old_camp_and_job_missing_all_new_fields()->void:
	var d:Dictionary=JSON.parse_string(JSON.stringify(w.to_save(),"",false,true))
	d.service.erase("books")
	d.service.camps[p.id]={"at":"zarang","level":1,"last":"","done":0,"job":{"kind":1,"to":"farah","arrival":w.today,"until":w.today+10,"landed":false}}
	w=World.from_save(d)
	sync()
	eq(g.company.stock(a),24)
	w.today+=10
	g.daily([])
	eq(a.done,1)
	eq(a.at,"farah")
	check(g.patron.record(w.ruler("saffarid")).is_empty())


func test_camp_skills_and_headcount_in_travel_budget()->void:
	var c:=g.company
	var solo:=c.route(null,"zarang","herat")
	var family:=c.route(p,"zarang","herat")
	check(family.food>solo.food)
	spouse.base_skills.stewardship=23
	check(c.assign(p,"steward",spouse).ok)
	var planned:=c.route(p,"zarang","herat")
	check(planned.food<family.food)
	var round_trip:=c.route(p,"zarang","herat",true)
	eq(round_trip.food,2*planned.food)
	p.gold=30
	for id in c.CRAFTS:
		check(c.hire(p,id).ok)
	check(not c.hire(p,"guide").ok)
	eq(a.crew.size(),3)
	eq(p.gold,15)
	var q:Person=w.living[a.crew[0]]
	w.kill(q,w.today,[])
	check(c.hire(p,"guide").ok)
	eq(c.members(p).size(),6)
	eq(a.crew.size(),3)
