extends TestCase
## 第 24 块。只提前到指定活动的下一次抉择，保留真实逐日路线。
var w: World
var g: GrandGatherings
var h: Person
var ac: Activities
var ev: Array


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	h = w.ruler("wessex")
	w.player = h.id
	ac = w.activities
	g = w.grand
	h.gold = 400
	h.prestige = 400
	ev = []


func reload_world() -> void:
	w = World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	g = w.grand
	ac = w.activities
	h = w.me()


func advance(n: int) -> void:
	for i in n:
		w.today += 1
		ac.daily(w.today, ev)


func wait_choice() -> Dictionary:
	for i in 200:
		var a := ac.current(h)
		if a.is_empty():
			break
		if a.prompt != "":
			return g.story(a)
		advance(1)
	check(false, "未等到活动抉择")
	return {}


func answer(n := 0) -> void:
	var st := wait_choice()
	if not st.is_empty():
		check(w.story.can_choose(st, n))
		w.story.choose(st, n)


func route(mode := 0) -> Dictionary:
	var d := g.plan(h, "progress")
	d.route = g.stops(h).slice(0, 3)
	d.mode = mode
	return d


func ceremony() -> Array:
	var p: Person = w.people.alfred
	var q := w.make_noble(h.culture, true, 20, w.today)
	var r := w.propose(p, q, w.today, ev, false, true)
	check(r.ok, r.text)
	return [p, q]


func test_route_and_arrivals() -> void:
	var d := route()
	check(g.stages(h,d.route) > 15)
	var cost := g.price(h,d)
	check(g.open(h,d,ev).ok)
	d.route.reverse()
	var a := ac.current(h)
	check(h.journey.away)
	var old: String = a.place
	var st := wait_choice()
	eq(st.face, d.route[2])
	eq(h.journey.at, old)
	w.story.choose(st,1)
	eq(h.journey.at, old)
	eq(h.journey.to, ac.home(w.people[d.route[1]]))
	eq(h.gold, 395.0 - cost)
	w.story.choose(st,1)
	eq(h.gold, 395.0 - cost)
	answer()
	answer()
	eq(g.records[h.id][0].lines.size(), 4)
	check(h.journey.back)
	advance(180)
	check(h.journey.is_empty())
	check(g.available(h,"progress") != "")


func test_invalid_route_does_not_charge() -> void:
	var d := route()
	d.route[0] = d.route[1]
	check(not g.open(h,d,ev).ok)
	d.route.pop_back()
	check(not g.open(h,d,ev).ok)
	eq(h.gold, 400.0)
	check(not h.decision_used.has("progress"))
	check(ac.list.is_empty())


func test_tax_limited_and_tribal() -> void:
	var d := route(2)
	var p: Person = w.people[d.route[0]]
	p.gold = 8
	check(g.open(h,d,ev).ok)
	var before := h.gold
	answer()
	eq(p.gold,0.0)
	eq(h.gold,before+8)
	var k := w.ruler("alba")
	k.gold = 500
	var plan := g.plan(k,"progress")
	plan.route = g.stops(k).slice(0,3)
	plan.mode = 2
	has_text(g.check(k,plan),"部落")
	plan.mode = 0
	eq(g.check(k,plan),"")


func test_coercion_and_refusal() -> void:
	var d := route(1)
	h.dread = 40
	check(g.open(h,d,ev).ok)
	answer()
	eq(h.dread,48.0)
	var old := h.gold
	answer(2)
	eq(h.gold,old)
	eq(h.dread,48.0)


func test_stop_lost_while_travelling() -> void:
	var d := route()
	check(g.open(h,d,ev).ok)
	w.by_id[ac.current(h).place].occupier = "mercia"
	advance(1)
	check(ac.list.is_empty())
	advance(60)
	check(h.journey.is_empty())


func test_pending_stop_survives_save() -> void:
	check(g.open(h,route(),ev).ok)
	answer()
	var st := wait_choice()
	reload_world()
	eq(g.story(ac.current(h)).text, st.text)
	answer(2)
	answer()
	check(ac.list.is_empty())
	eq(g.records[h.id].size(),1)


func test_joust_unlock_and_ground() -> void:
	var d := g.plan(h,"tourney")
	d.games = ["joust"]
	var known: Array = w.cultures.all[h.culture].known
	known.erase("horseshoe")
	known.erase("knights")
	has_text(g.check(h,d),"马掌")
	known.append("horseshoe")
	has_text(g.check(h,d),"骑士")
	check(not g.open(h,d,ev).ok)
	eq(h.gold,400.0)
	known.append("knights")
	w.by_id[d.place].terrain = "wetland"
	has_text(g.check(h,d),"湿地")
	w.by_id[d.place].terrain = "plains"
	eq(g.check(h,d),"")
	check(g.open(h,d,ev).ok)
	answer(2)
	eq(g.records[h.id][0].played[0].game, "joust")


func test_compete_and_persist() -> void:
	var d := g.plan(h,"tourney")
	d.games = ["archery","foot","board"]
	var r := g.open(h,d,ev)
	check(r.ok,r.text)
	advance(20)
	check(ac.current(h).prompt == "")
	answer(1)
	reload_world()
	eq(ac.current(h).cursor,1)
	answer(2)
	answer()
	var result: Dictionary = g.records[h.id][0]
	eq(result.played.size(),3)
	eq(w.hall.items.size(),3)
	for row in result.played:
		eq(row.podium.size(),3)
		check(not row.hurt.has(h.id))
	check(ac.current(h).is_empty())
	check(not g.open(h,d,ev).ok)
	advance(100)
	check(ac.roads.is_empty())


func test_watch_without_competing() -> void:
	var d := g.plan(h,"tourney")
	d.entry = ""
	h.base_skills.prowess = 100
	check(g.open(h,d,ev).ok)
	advance(120)
	check(not ev.any(func(e: Dictionary) -> bool: return e.type == "grand_choice"))
	check(g.records[h.id][0].played[0].winner != h.id)
	check(not h.feats.has("won_archery"))


func test_champion_prize_and_glory() -> void:
	var q: Person = g.candidates(h)[0]
	q.base_skills.prowess = 100
	check(g.grant(h,q,GrandGatherings.TITLES[0]).ok)
	var d := g.plan(h,"tourney")
	d.entry = q.id
	d.games = ["archery","foot"]
	check(g.open(h,d,ev).ok)
	answer(2)
	answer(2)
	eq(g.rank(g.honours[h.id]),2)
	eq(w.hall.collection(h).size(),2)
	var item: Dictionary = w.hall.collection(h)[0]
	eq(item.maker,q.id)
	check(w.hall.place(h,item.id).ok)
	check(w.hall.worn(h) > 0)


func test_honour_continuity() -> void:
	var pool := g.candidates(h)
	var q: Person = pool[0]
	var next: Person = pool[1]
	var name: String = GrandGatherings.TITLES[1]
	check(g.grant(h,q,name).ok)
	check(g.grant(h,next,name).ok)
	g.glory(q,500)
	eq(h.prestige,325.0)
	reload_world()
	w.kill(w.people[q.id],w.today,ev)
	var x: Dictionary = g.honours[h.id]
	eq(x.who,next.id)
	eq(x.name,name)
	eq(x.glory,510)
	eq(g.rank(x),2)


func test_honour_requires_knight_and_prestige() -> void:
	check(not g.grant(h,w.ruler("mercia"),"灰鹰骑士").ok)
	h.prestige = 99
	check(not g.grant(h,g.candidates(h)[0],"灰鹰骑士").ok)
	check(g.honours.is_empty())


func test_grand_wedding_and_reload() -> void:
	var pair := ceremony()
	w._betrothals_due(w.today,ev)
	check(not pair[0].married())
	var d := g.plan(h,"wedding")
	var r := g.open(h,d,ev)
	check(r.ok, r.text)
	var st := wait_choice()
	eq(st.id,"grand_wedding")
	reload_world()
	answer(1)
	var p: Person = w.people[pair[0].id]
	eq(p.spouse, pair[1].id)
	eq(w.people[p.spouse].spouse, p.id)
	check(g.promises.is_empty() and ac.list.is_empty())
	eq(h.gold,380.0-g.price(h,d))
	eq(p.past[0].kind,"celebration")


func test_simple_and_duplicate_promise() -> void:
	var pair := ceremony()
	var q := w.make_noble(h.culture, true, 24, w.today)
	check(not w.propose(pair[0],q,w.today,ev,false,true).ok)
	check(not w.propose(pair[0],pair[1],w.today,ev).ok)
	check(not pair[0].married() and g.reserved(pair[0],pair[1]))
	var before := h.prestige
	check(g.simple(h,ev).ok)
	check(pair[0].married())
	eq(h.prestige,before-40)
	check(not g.simple(h,ev).ok)


func test_expiry_and_ordinary_marriage() -> void:
	var pair := ceremony()
	w.today = int(g.promises[h.id].due)
	g.check_promises(ev)
	check(g.promises.is_empty())
	eq(pair[0].spouse,pair[1].id)


func test_wedding_waits_for_both_adults() -> void:
	var p: Person = w.people.alfred
	var q := w.make_noble(h.culture,true,13,w.today)
	var r := w.propose(p,q,w.today,ev,false,true)
	check(r.ok,r.text)
	eq(g.promises[h.id].due,q.birth_day+19*GrandGatherings.YEAR)
	check(not g.open(h,g.plan(h,"wedding"),ev).ok)
	w.today = q.birth_day+16*GrandGatherings.YEAR
	w._betrothals_due(w.today,ev)
	check(not p.married())
	eq(g.available(h,"wedding"),"")


func test_loss_of_spouse_cancels() -> void:
	var pair := ceremony()
	check(g.open(h,g.plan(h,"wedding"),ev).ok)
	w.kill(pair[1],w.today,ev)
	advance(1)
	check(ac.list.is_empty() and g.promises.is_empty())
	check(not pair[0].married())


func test_guests_return_when_host_dies() -> void:
	var d := g.plan(h, "tourney")
	check(g.open(h, d, ev).ok)
	var visitors := ac.members(ac.current(h))
	check(visitors.size() >= 3)
	advance(2)
	w.kill(h,w.today,ev)
	check(ac.list.is_empty())
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "act_cancel" and e.kind == "tourney"))
	advance(120)
	for id in visitors:
		check(w.people[id].journey.is_empty())
	check(ac.roads.is_empty())


func test_annual_cooldown_is_independent() -> void:
	var d := g.plan(h, "tourney")
	h.gold = 1
	check(not g.open(h,d,ev).ok)
	check(not h.decision_used.has("tourney"))
	h.gold = 250
	var day := w.today
	check(g.open(h,d,ev).ok)
	answer(2)
	advance(120)
	eq(g.available(h, "progress"), "")
	w.today = day + 10 * GameDate.YEAR_DAYS - 1
	check(g.available(h,"tourney") != "")
	w.today += 1
	eq(g.available(h,"tourney"),"")


func test_accolade_in_real_battle() -> void:
	var q: Person = g.candidates(h)[0]
	check(g.grant(h,q,"灰鹰骑士").ok)
	w.warfare.raise(h,w.today)
	var a := w.warfare.army_of(h.id)
	a.commander = ""
	check(w.troops.knights_in(a).has(q))
	w.troops.after_battle(a,false,false,h.id,w.today,ev)
	eq(g.honours[h.id].glory,160)
	w.troops.after_battle(a,true,false,"",w.today,ev)
	eq(g.honours[h.id].glory,160)


func test_knight_succeeds_when_lord_dies() -> void:
	var q: Person = g.candidates(h)[0]
	check(g.grant(h,q,"白鹿骑士").ok)
	w.kill(h,w.today,ev)
	var heir := w.ruler("wessex")
	check(not g.honours.has(h.id))
	eq(g.honours[heir.id].who, q.id)
	eq(g.honours[heir.id].name,"白鹿骑士")


func test_ai_viewer_remains_a_spectator() -> void:
	var host := w.ruler("mercia")
	host.gold = 300
	check(g.open(host,g.plan(host,"tourney"),ev).ok)
	var a := ac.current(host)
	check(not ac.members(a).has(h.id))
	check(g.visit(h,a.id,true).ok)
	advance(150)
	check(not ev.any(func(e: Dictionary) -> bool: return e.type == "grand_choice"))
	check(g.records.has(h.id))
	check(g.records[h.id][0].played[0].winner != h.id)
	check(h.journey.is_empty())


func test_visiting_a_tournament() -> void:
	var other := w.ruler("mercia")
	other.gold = 300
	var d := g.plan(other,"tourney")
	check(g.open(other,d,ev).ok)
	var a := ac.current(other)
	check(g.visit(h,a.id,false).ok)
	check(not g.visit(h,a.id,false).ok)
	answer()
	check(g.records.has(h.id) and g.records.has(other.id))
	advance(90)
	check(h.journey.is_empty())
