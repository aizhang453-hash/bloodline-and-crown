extends TestCase
var w: World
var p: Person
var g: Synod
var chair: Person


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	g = w.synod
	p = w.ruler("wessex")
	w.player = p.id
	check(g.contact(p).ok)
	chair = w.people[g.s.sees.east]


func save_world() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func pass_issue(issue: String) -> void:
	check(g.hold(chair,issue).ok)
	for id in g.s.council.ids:
		g.vote(w.people[id],true)
	w.today = int(g.s.council.due)
	g.resolve([])


func test_invitation_and_abstention() -> void:
	var ev := []
	w.today = int(g.s.invite) - 1
	g.monthly(ev)
	check(g.s.council.is_empty())
	w.today += 1
	g.monthly(ev)
	var a: Dictionary = g.s.council
	check(not a.is_empty())
	check(ev.any(func(x:Dictionary)->bool:return x.type == "ward_news"))
	check(a.convener != p.id and a.ids.has(p.id))
	check(not a.votes.has(p.id))
	check(not g.intervene(w.people[a.convener],p).ok)
	var re := save_world()
	re.today = int(re.synod.s.council.due)
	re.synod.resolve([])
	re.synod.resolve([])
	eq(re.synod.s.minutes.size(),1)
	var t: Dictionary = re.synod.s.minutes[0]
	eq(t["pass"],[p.id])
	check(p.id not in t.no)
	eq(t.members,t.yes.size()+t.no.size()+1)
	eq(t.convener,a.convener)
	eq(re.synod.s.invite,g.s.invite)


func test_no_and_lobby() -> void:
	check(g.hold(chair,"schools").ok)
	var a: Dictionary = g.s.council
	var q: Person = w.people[g.s.college[1]]
	var start := p.piety
	check(not g.intervene(p,q).ok)
	check(g.vote(p,false).ok)
	check(not g.vote(p,true).ok)
	check(g.intervene(p,q).ok)
	eq(a.votes[q.id],false)
	eq(a.negotiated[q.id],p.id)
	check(not g.intervene(p,q).ok)
	eq(p.piety,start-15)
	for id in a.ids:
		g.vote(w.people[id], false)
	w.today = a.due
	check(not g.intervene(p,chair).ok)
	g.resolve([])
	var t: Dictionary = g.s.minutes[0]
	check(not t.passed)
	check(not g.active("schools"))
	eq(t.yes,[chair.id])
	check(t.no.has(q.id))
	eq(t.negotiated[q.id],p.id)
	eq(g.s.tension,43)


func test_chair_and_voter_leave() -> void:
	check(g.hold(chair,"primacy").ok)
	check(g.vote(p,true).ok)
	var a: Dictionary = g.s.council
	p.prisoner_of = w.ruler("mercia").id
	w.kill(chair,w.today,[])
	var next: Person = w.people[g.s.sees.east]
	check(not g.vote(next,true).ok)
	check(not g.vote(chair,false).ok)
	w.today = a.due
	g.resolve([])
	var t: Dictionary = g.s.minutes[0]
	eq(t.convener,chair.id)
	check(t.away.has(chair.id) and t.away.has(p.id))
	check(not t.yes.has(chair.id) and not t.yes.has(p.id))
	eq(t.members,a.ids.size()-2)


func test_schools_real_discount_and_expiry() -> void:
	pass_issue("schools")
	check(g.active("schools"))
	eq(g.accounts.price(p,"schools"),4)
	eq(g.accounts.price(chair,"schools"),8)
	eq(g.accounts.price(chair,"relief"),8)
	var id: String = g.accounts.sites(p)[0]
	p.gold = 50
	check(g.accounts.build(p,"rome",id,"schools").ok)
	eq(g.accounts.balance("rome"),11)
	var re := save_world()
	eq(re.synod.accounts.price(re.me(),"schools"),4)
	eq(re.synod.s.minutes[0].yes.size(),re.synod.s.minutes[0].members)
	re.today += 3 * g.YEAR
	check(not re.synod.active("schools"))
	eq(re.synod.accounts.price(re.me(),"schools"),6)


func test_primacy_union_and_income() -> void:
	g.s.tension = 80
	pass_issue("primacy")
	eq(g.accounts.income("rome"),6)
	eq(g.accounts.income("east"),4)
	check(g.s.schism != "")
	w.today = g.s.next
	pass_issue("union")
	eq(g.accounts.income("rome"),7)
	eq(g.accounts.income("canterbury"),5)
	w.today += g.YEAR
	eq(g.accounts.income("rome"),5)
	w.today += 2*g.YEAR
	eq(g.accounts.income("rome"),4)


func test_tie_is_rejected_and_no_double_spend() -> void:
	check(g.hold(p, "relief").ok)
	var a: Dictionary = g.s.council
	var cost := p.piety
	check(not g.hold(p,"schools").ok)
	eq(p.piety, cost)
	var half := int(a.ids.size() / 2)
	var count := 1
	for id in a.ids:
		if id == p.id:
			continue
		check(g.vote(w.people[id],count < half).ok)
		count += 1
	w.today = a.due
	g.resolve([])
	check(not g.active("relief"))
	eq(g.s.minutes[0].yes.size(),half)
	eq(g.accounts.price(chair,"relief"),8)
	w.today = g.s.next
	pass_issue("relief")
	eq(g.accounts.price(chair,"relief"),6)


func test_old_agenda_and_absent_player() -> void:
	check(g.hold(chair,"schools").ok)
	g.s.council.erase("negotiated")
	var re := save_world()
	check(re.synod.vote(re.me(),true).ok)
	var q: Person = re.people[re.synod.s.college[1]]
	check(re.synod.intervene(re.me(),q).ok)
	re.today = re.synod.s.council.due
	re.synod.resolve([])
	check(re.synod.s.minutes[0].yes.has(q.id))
	eq(re.synod.s.minutes[0].negotiated[q.id],p.id)
