extends TestCase
## 旅路按实际行走逐段核算，不以军队或界面显示作替代。

var w: World
var p: Person
var ac: Activities
var r: Activities.TravelRoutes


func before_each() -> void:
	w = World.load_867(4, {"wars": "off"}, false, RegionAtlas.CURRENT)
	p = w.ruler("wessex")
	p.gold = 500
	w.player = p.id
	ac = w.activities
	r = ac.routes


func go(days: int) -> Array:
	var ev := []
	for i in days:
		w.today += 1
		ac.daily(w.today, ev)
	return ev


func ids(path: Array) -> Array:
	return path.map(func(e: Array) -> String: return e[0])


func test_compare_and_keep_marches_intact() -> void:
	var unchanged := w.warfare.route(ac.home(p), "canterbury").duplicate(true)
	var seed_before := ac.rng.state
	var prior := p.visited.duplicate()
	var plain := r.quote(p, "canterbury", [], {})
	var safe := r.quote(p, "canterbury", [], {"mode":"safe"})
	check(plain.ok and safe.ok)
	eq(plain.path, unchanged)
	eq(plain.fee, 0)
	check(safe.risk < plain.risk)
	check(safe.days > plain.days)
	eq(safe.fee, 1)
	eq(ac.rng.state, seed_before)
	eq(p.visited, prior)
	check(p.journey.is_empty() and ac.roads.is_empty())
	safe.path[0][1] = 0
	plain.path[0][1] = 0
	eq(w.warfare.route(ac.home(p), "canterbury"), unchanged)


func test_inspect_each_leg() -> void:
	var kit := ["captain", "haste"]
	var target := "york"
	var q := r.quote(p, target, kit, {"via":["london"]})
	check(q.ok)
	var chance := 1.0
	var days := 0
	var water := 0
	for e in q.path:
		var walked := 0.0
		while walked < e[1]:
			walked += ac.speed(p, kit)
			days += 1
		water += int(e[2])
		chance *= 1.0 - ac.danger_with(p, e, kit) * Activities.RISK * 0.01
	eq(q.days, days)
	eq(q.sea, water)
	check(is_equal_approx(float(q.risk), 100.0 * (1.0 - chance)))
	eq(q.legs.back().arrival, days)
	eq(Activities.TravelRoutes.duration([["x",2.1,false],["y",2.1,false]],1.0,1.0),5)


func test_avoid_and_required_outbreak() -> void:
	w.memory.strike("hamwic", 1, false, "天花", true, w.today, 1)
	var plain := r.book(p, "canterbury", [], {})
	has_text(r.warning(plain), "途经疫区")
	var plan := {"out":{"mode":"avoid"}}
	var half := r.book(p, "canterbury", [], plan)
	eq(half.out.outbreaks, [])
	has_text(r.warning(half), "回程")
	plan.back = {"mode":"avoid"}
	var full := r.book(p, "canterbury", [], plan)
	eq(r.warning(full), "")
	plan.out.via = ["hamwic"]
	var forced := r.book(p, "canterbury", [], plan)
	check(forced.ok)
	eq(forced.out.outbreaks, ["hamwic"])
	w.memory.strike("canterbury", 2, false, "麻疹", true, w.today, 1)
	has_text(r.warning(r.book(p, "canterbury", [], plan)), "目的地")
	w.memory.s.sick.canterbury.end = w.today
	w.memory.s.sick.hamwic.end = w.today
	eq(r.warning(r.book(p,"canterbury",[],plan)), "")


func test_no_partial_commit() -> void:
	var before := ac.next_id
	var used := p.decision_used.duplicate()
	var ev := []
	for choice in [{"via":["nowhere"]},{"mode":"xyz"},{"via":["london","london"]},{"via":[ac.home(p)]},
			{"via":["canterbury"]},{"via":["london","york","gwent","brega"]}]:
		for key in ["out", "back"]:
			check(not ac.host(p,"pilgrim","canterbury",0,[],[],w.today,ev,{key:choice}).ok)
	eq(p.gold,500)
	var plan := {"out":{"via":["york"]}}
	var trip := r.book(p,"canterbury",[],plan)
	check(trip.ok and trip.fee > 0)
	p.gold = ac.cost(p,"pilgrim","canterbury",0)
	var expected := {"trip":trip,"total":p.gold + trip.fee}
	var before_gold := p.gold
	check(not ac.host(p,"pilgrim","canterbury",0,[],[],w.today,ev,plan).ok)
	eq(p.gold, before_gold)
	p.gold = 500
	w.memory.strike("york", 1, false, "天花", true, w.today, 1)
	var stale := ac.host(p,"pilgrim","canterbury",0,[],[],w.today,ev,plan,expected)
	check(not stale.ok)
	has_text(stale.text, "重新确认")
	eq(p.gold, 500)
	eq(ac.next_id, before)
	eq(p.decision_used, used)
	check(p.journey.is_empty() and ac.list.is_empty() and ac.roads.is_empty() and ev.is_empty())


func test_round_trip_after_save() -> void:
	var kit := ["haste"]
	var plan := {"out":{"via":["berkshire","london"]},"back":{"via":["york"]}}
	var trip := r.book(p, "canterbury", kit, plan)
	check(trip.ok)
	var cost := ac.cost(p,"pilgrim","canterbury",0,kit) + int(trip.fee)
	var done := ac.host(p,"pilgrim","canterbury",0,kit,[],w.today,[],plan,{"total":cost,"trip":trip})
	check(done.ok, done.text)
	eq(p.gold,500-cost)
	eq(p.journey.path,trip.out.path)
	check(not p.visited.has("london"))
	go(1)
	var restored := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	w = restored
	p = w.me()
	ac = w.activities
	eq(ac.remaining(p),trip.out.days-1)
	eq(ac.routes.remaining(p).days,trip.out.days-1)
	eq(ids(p.journey.home_path), ids(trip.back.path))
	go(trip.out.days-2)
	check(not ac.current(p).host_here)
	go(1)
	check(ac.current(p).host_here)
	check(p.visited.has("london"))
	for i in 100:
		if p.journey.get("back", false):
			break
		go(1)
	check(p.journey.get("back", false))
	eq(ids(p.journey.path),ids(trip.back.path))
	check(ids(p.journey.path).has("york"))
	go(ac.remaining(p))
	check(p.journey.is_empty() and not ac.roads.has(p.id))
	check(p.visited.has("york"))


func test_cancel_returns_directly() -> void:
	var plan := {"out":{"via":["london"]},"back":{"via":["york"]}}
	check(ac.host(p,"pilgrim","canterbury",0,[],[],w.today,[],plan).ok)
	go(3)
	var from: String = p.journey.at
	check(from != ac.home(p))
	check(ac.leave(p,w.today,[]).ok)
	eq(p.journey.path, ac._path(from,ac.home(p)))
	check(not p.journey.has("home_path"))
	go(ac.remaining(p))
	check(p.journey.is_empty())


func test_same_home_and_ordinary_legacy_return() -> void:
	var at := ac.home(p)
	var trip := r.book(p,at,[],{})
	eq(trip.out.days,0)
	eq(trip.fee,0)
	check(not r.book(p,at,[],{"out":{"via":["london"]}}).ok)
	check(ac.host(p,"pilgrim","canterbury",0,[],[],w.today,[]).ok)
	check(not p.journey.has("home_path"))
	go(ac.remaining(p))
	ac.go_home(p,true)
	eq(p.journey.path, ac._path("canterbury",at))


func test_rome_gate_and_separate_maps() -> void:
	var plan := {"out":{"via":["london"]},"back":{"mode":"safe"}}
	var trip := r.book(p,"rome",[],plan)
	check(trip.ok)
	eq(trip.out.path[-1],["rome", Activities.ROME_DAYS, true])
	eq(trip.out.path[-2][0], Activities.ROME_GATE)
	eq(trip.back.path[0], [Activities.ROME_GATE, Activities.ROME_DAYS, true])
	check(not r.book(p,"rome",[],{"back":{"via":[Activities.ROME_GATE]}}).ok)
	var over := r.book(p,"changan",[],{"out":{"via":["samarra","altai"]}})
	check(over.ok, over.why)
	var path := ids(over.out.path)
	check(path.has("samarra") and path.has("altai") and path.find("samarra") < path.find("altai"))
	eq(path.back(),"changan")
	eq(over.back.path[-1][0],ac.home(p))


func test_child_takes_parents_path() -> void:
	w.lifestyle.hand_over(p)
	p.points = {"any":27}
	check(w.lifestyle.set_way(p,"domestic",w.today).ok)
	for i in 9:
		check(w.lifestyle.learn(p,Lifestyle.perk_id("inspector",i)).ok)
	var kid := w._new_child(p,p.living_spouse(),w.today-9*GameDate.YEAR_DAYS)
	var target: String = ac.roam.inspect_places(p).filter(func(id: String) -> bool: return id != ac.home(p))[0]
	var plan := {"out":{"via":["london"]}, "back":{"via":["york"]}}
	check(ac.host(p,"inspect",target,0,["haste"],[kid.id],w.today,[],plan).ok)
	eq(kid.journey.escort, p.id)
	eq(kid.journey.path,p.journey.path)
	for i in 120:
		if p.journey.is_empty():
			break
		eq(p.journey.at,kid.journey.at)
		eq(p.journey.leg,kid.journey.leg)
		go(1)
		eq(p.journey.is_empty(),kid.journey.is_empty())
	check(kid.feats.has("inspect"))
	check(p.journey.is_empty() and kid.journey.is_empty())


func test_guests_travel_from_their_own_home_and_host_can_move() -> void:
	var guest := w.ruler("mercia")
	var plan := {"out":{"via":["london"]}, "back":{"via":["york"]}}
	check(ac.host(p,"hunt","canterbury",0,["haste"],[],w.today,[],plan).ok)
	var a := ac.current(p)
	ac.join(guest,a)
	eq(guest.journey.path,ac._path(ac.home(guest),"canterbury"))
	check(not guest.journey.has("home_path") and not guest.journey.has("escort"))
	check(ids(p.journey.path).has("london"))
	go(ac.remaining(p))
	check(a.host_here)
	w.realms.wessex.capital = "berkshire"
	ac.go_home(p,true)
	eq(p.journey.path,ac._path("canterbury","berkshire"))
	check(not ids(p.journey.path).has("york"))
