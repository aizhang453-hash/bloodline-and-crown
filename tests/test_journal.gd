extends TestCase
var w:World
var k:Person
var g:Roaming
func before_each() -> void:
	w=World.load_867(17,{"wars":"off"})
	k=w.ruler("wessex")
	w.player=k.id
	k.gold=30
	g=w.activities.roam


func test_one_visit_per_place() -> void:
	for at in ["berkshire","berkshire","york","rome"]:
		g.visit(k,at,w.today,[])
	eq(g.journal(k).pages.size(),2)
	k.gold=0
	check(not g.respond([],k,"york",0).ok)
	check(g.respond([],k,"york",1).ok)
	check(not g.respond([],k,"york",1).ok)
	check(not g.bind_book(k).ok)


func test_collection() -> void:
	for at in ["berkshire","york","london"]:
		g.visit(k,at,w.today,[])
		check(g.respond([],k,at,0).ok)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	check(re.activities.roam.bind_book(re.me()).ok)
	check(not re.activities.roam.bind_book(re.me()).ok)
	g.visit(k,"berkshire",w.today,[])
	eq(re.activities.roam.journal(re.me()).volumes[0].places.size(),3)


func test_summit() -> void:
	var c:Dictionary=w.counties.filter(func(x:Dictionary)->bool:return x.terrain=="mountain")[0]
	check(g.sights(c.id)&Roaming.PEAK!=0)
	g.visit(k,c.id,w.today,[])
	check(k.visited[c.id]&Roaming.PEAK!=0)
	eq(Roaming.unseen(k,c.id,g.sights(c.id)),0)


func test_camp_trips() -> void:
	w.player=""
	var p:=w.service.create("hampshire")
	w.player=p.id
	check(w.service.depart(p,"berkshire",0).ok)
	w.today=w.service.camp(p).job.until
	w.service.daily([])
	check(g.journal(p).pages.has("berkshire"))
	check(w.activities.host(p,"sights",g.destinations(p)[0],0,[],[],w.today,[]).ok)
