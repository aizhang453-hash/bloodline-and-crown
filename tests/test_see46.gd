extends TestCase
var w: World
var g: Synod
var p: Person
var a: Synod.Accounts
var bishop: Person


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"})
	g = w.synod
	a = g.accounts
	p = w.ruler("wessex")
	p.gold = 100
	w.player = p.id
	check(g.contact(p).ok)
	bishop = w.people[g.s.sees.rome]


func reloaded(save := {}) -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save() if save.is_empty() else save,"",false,true)))


func test_initial_year_and_cap() -> void:
	check(not g.contact(p).ok)
	eq(g.s.funds, 45)
	g.monthly([])
	eq(g.s.funds, 45)
	w.today += g.YEAR
	g.monthly([])
	g.monthly([])
	eq(a.balance("rome"), 19)
	eq(g.s.funds, 57)
	for i in 6:
		check(a.donate(p,"rome").ok)
	eq(a.balance("rome"), 49)
	eq(a.balance("east"), 19)
	check(not a.donate(p,"rome").ok)
	eq(p.gold, 70)
	w.today += g.YEAR
	g.monthly([])
	eq(a.balance("rome"), 50)
	eq(g.s.accounts.rome.ledger[0][1],1)


func test_old_funds_split_once() -> void:
	var d := w.to_save().duplicate(true)
	d.synod.funds = 37
	d.synod.erase("accounts")
	d.synod.erase("decrees")
	d.synod.erase("partners")
	d.synod.erase("minutes")
	d.synod.year = 0
	var re := reloaded(d)
	var cash := re.synod.accounts
	eq(cash.balance("rome"),13)
	eq(cash.balance("canterbury"),12)
	eq(cash.balance("east"),12)
	re.synod.monthly([])
	eq(re.synod.s.funds,37)
	var twice := reloaded(re.to_save())
	eq(twice.synod.s.funds,37)
	eq(twice.synod.s.accounts.rome.ledger.size(),1)


func test_office_preserves_entries() -> void:
	check(not a.build(bishop, "east","canterbury","schools").ok)
	check(g.outreach(bishop,"canterbury").ok)
	eq(a.balance("rome"),7)
	check(not g.outreach(bishop,"mull").ok)
	check(not a.build(w.people[g.s.sees.canterbury], "canterbury","canterbury","schools").ok)
	w.kill(bishop,w.today,[])
	check(g.s.sees.rome != bishop.id)
	eq(a.balance("rome"),7)
	eq(a.balance("canterbury"),15)
	var re := reloaded()
	eq(re.synod.accounts.balance("rome"),7)
	eq(re.synod.s.accounts.rome.ledger[0][1],-8)
	eq(re.synod.s.funds,37)


func test_joint_project_and_no_remote_spend() -> void:
	var ids := a.sites(p)
	check(ids.size() >= 2)
	var c: Dictionary = w.by_id[ids[0]]
	var before: float = c.prosper
	c.control = 80
	var far: Dictionary = w.lands_of(w.ruler("mercia"))[0]
	check(not a.build(p, "rome", far.id, "schools").ok)
	check(a.build(p, "east", c.id, "schools").ok)
	eq(a.balance("east"),9)
	eq(a.balance("rome"),15)
	eq(p.gold,96)
	eq(c.prosper,before+5)
	eq(c.control,85)
	check(not a.build(p,"rome",ids[1],"relief").ok)
	check(not g.outreach(bishop,c.id).ok)
	var re := reloaded()
	check(not re.synod.accounts.build(re.me(),"rome",ids[1],"relief").ok)
	re.today += GameDate.YEAR_DAYS
	check(re.synod.accounts.build(re.me(),"rome",ids[1],"relief").ok)
	eq(re.synod.accounts.balance("rome"),11)


func test_recheck_changed_site_and_gold() -> void:
	var c: Dictionary = w.by_id[a.sites(p)[0]]
	eq(a.problem(p,"rome",c.id,"relief"),"")
	c.occupier = "mercia"
	check(not a.build(p,"rome",c.id,"relief").ok)
	c.occupier = ""
	p.gold = 3
	check(not a.build(p,"rome",c.id,"relief").ok)
	p.gold = 20
	c.rite = "norse"
	check(not a.build(p,"rome",c.id,"relief").ok)
	check(not a.build(p,"bad_seat",c.id,"schools").ok)
	p.prisoner_of = bishop.id
	check(not a.donate(p,"east").ok)
	eq(p.gold,20)
	eq(g.s.funds,45)
	eq(g.s.accounts.rome.ledger.size(),1)


func test_clergy_dismissal_frees_patron() -> void:
	var candidate: Person = w.people[g.s.college[1]]
	check(g.support(p,candidate).ok)
	w.kill(candidate,w.today,[])
	check(not g.s.patron.has(p.id))
	check(g.support(p,w.people[g.s.college[0]]).ok)
