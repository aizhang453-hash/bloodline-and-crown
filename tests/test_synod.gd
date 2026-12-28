extends TestCase
var w:World
var g:Synod
var p:Person
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"})
	g=w.synod
	p=g.start("rome")
	w.player=p.id


func test_cleric_and_service() -> void:
	eq(w.title_of(p),"教皇")
	check(p.clergy)
	check(g.outreach(p,"canterbury").ok)
	check(not g.outreach(p,"canterbury").ok)
	eq(g.s.funds,37)
	w.by_id.york.rite="norse"
	check(not g.outreach(p,"york").ok)


func test_elect_protege() -> void:
	check(g.mentor(p).ok)
	check(not g.mentor(p).ok)
	var q:Person=w.people[g.s.students[p.id]]
	q.base_skills.learning=24
	eq(q.house,p.house)
	check(g.support(p,q).ok)
	check(not g.support(p,q).ok)
	var ev:=[]
	w.kill(p,w.today,ev)
	eq(g.seat(q),"rome")
	check(ev.any(func(e:Dictionary)->bool:return e.type=="office_heir" and e.person==q.id))
	check(not g.s.college.has(q.id))


func test_other_house_succeeds() -> void:
	var next:Person=w.people[g.s.sees.canterbury]
	next.base_skills.learning=45
	w.kill(p,w.today,[])
	eq(g.seat(next),"rome")
	check(g.s.sees.canterbury!=next.id)
	check(next.house!=p.house)


func test_split_save_and_rejoin() -> void:
	g.s.tension=80
	check(g.hold(p,"primacy").ok)
	check(not g.hold(p,"schools").ok)
	for id in g.s.council.ids:
		g.vote(w.people[id],true)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	re.today=re.synod.s.council.due
	re.synod.resolve([])
	check(re.synod.s.schism!="")
	check(re.church.list.has(re.synod.s.schism))
	eq(re.people[re.synod.s.sees.east].rite,re.synod.s.schism)
	eq(re.me().rite,"roman")
	for i in 2:
		re.today=re.synod.s.next
		check(re.synod.hold(re.me(),"union").ok)
		for id in re.synod.s.council.ids:
			re.synod.vote(re.people[id],true)
		re.today=re.synod.s.council.due
		re.synod.resolve([])
	eq(re.synod.s.schism,"")
	eq(re.people[re.synod.s.sees.east].rite,"roman")


func test_speaker_and_voter() -> void:
	var q:=w.ruler("wessex")
	check(g.hold(p,"relief").ok)
	check(g.vote(q,false).ok)
	check(not g.vote(q,true).ok)
	var m:float=w.by_id.canterbury.mood
	w.today+=90
	g.resolve([])
	check(w.by_id.canterbury.mood>m)
	check(not g.hold(p,"schools").ok)
