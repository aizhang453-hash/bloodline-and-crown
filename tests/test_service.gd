extends TestCase
var w: World
var g: HouseService
var k: Person
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,["persia"])
	g=w.service
	k=w.ruler("wessex")


func test_fresh_adventurer() -> void:
	var p:=g.create("hampshire")
	w.player=p.id
	check(not w.is_landed(p))
	eq(w.activities.home(p),"hampshire")
	check(g.improve(p).ok)
	check(not g.improve(p).ok)
	check(g.depart(p,"berkshire",0).ok)
	check(not g.depart(p,"london",1).ok)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	for i in 75:
		re.advance(1,re.today+1)
	eq(re.service.camp(re.me()).done,1)
	eq(re.activities.home(re.me()),"berkshire")
	check(re.me().gold>12)
	check(re.service.service(re.me()).ok)
	eq(re.service.post(re.me()),"berkshire")


func test_service_leads_to_a_real_fief() -> void:
	var p:=g.create("berkshire")
	w.player=p.id
	for dest in ["hampshire","berkshire","hampshire"]:
		check(g.depart(p,dest,1).ok)
		w.today=g.camp(p).job.until
		g.daily([])
	check(g.settle(p,[]).ok)
	check(w.is_landed(p))
	eq(w.liege_of(p),k)
	check(g.camp(p).is_empty())
	check(not g.settle(p,[]).ok)


func test_governor_expires() -> void:
	check(g.reform(k).ok)
	check(not g.reform(k).ok)
	eq(w.government(k),"administrative")
	var q:Person=g.candidates(k)[0]
	var owner:String=w.by_id.hampshire.lord
	check(g.appoint(k,"hampshire",q).ok)
	check(not g.appoint(k,"berkshire",q).ok)
	var before:=q.gold
	for i in 3:
		w.today+=365
		g.monthly()
	eq(q.gold,before+9)
	eq(g.post(q),"")
	eq(w.by_id.hampshire.lord,owner)


func test_appointment_cleared() -> void:
	check(g.reform(k).ok)
	var q:Person=g.candidates(k)[0]
	check(g.appoint(k,"hampshire",q).ok)
	q.prisoner_of="someone"
	g.monthly()
	eq(g.post(q),"")


func test_private_estate() -> void:
	k.gold=100
	var score:=g.ability(k)
	for i in 3:
		check(g.estate(k).ok)
	check(not g.estate(k).ok)
	eq(g.ability(k),score+3)
	eq(k.gold,40.0)
