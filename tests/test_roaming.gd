extends TestCase
## 漫游、巡查、名胜、见小伙伴 (第 18 块 v1.14)。

var w: World
var ac: Activities
var k: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	k = w.ruler("wessex")
	w.player = k.id
	w.lifestyle.hand_over(k)
	k.gold = 500
	k.points = {"any": 27}
	ac = w.activities


func go(days: int) -> Array:
	var events := []
	for i in days:
		w.today += 1
		ac.daily(w.today, events)
	return events


func teach(tree: String, n := 9) -> void:
	for i in n:
		var r := w.lifestyle.learn(k, Lifestyle.perk_id(tree, i))
		check(r.ok, r.text)


func child(age: int) -> Person:
	return w._new_child(k, k.living_spouse(), w.today - age * GameDate.YEAR_DAYS)


func test_wander() -> void:
	eq(Lifestyle.PATHS.size(), 6)
	eq(Lifestyle.path_name("wander"), "漫游")
	eq(Lifestyle.ways_of("wander"), ["destination", "journey", "domestic"])
	eq(Lifestyle.trees_of("wander"), ["inspector", "traveler", "voyager"])
	check(w.lifestyle.set_way(k, "destination", w.today).ok)
	eq(Lifestyle.path_of(k), "wander")
	for t in Lifestyle.trees_of("wander"):
		teach(t)
		check(k.has_trait("life_" + t))
	eq(k.mod("sight_fame"), 60.0)
	check(w.lifestyle.reset(k).ok)
	eq(k.points.wander, 27)
	eq(k.mod("sight_fame"), 50.0)


func test_inspect() -> void:
	var at := ac.home(k)
	var c: Dictionary = w.by_id[at]
	c.control = 25
	c.mood = -10
	c.prosper = 8
	check(w.lifestyle.set_way(k, "domestic", w.today).ok)
	var cost := ac.cost(k, "inspect", at, 0)
	teach("inspector")
	eq(ac.cost(k, "inspect", at, 0), roundi(cost * 0.5))
	var kid := child(9)
	var skill := int(kid.base_skills.get("stewardship", 0))
	check(ac.invitees(k, "inspect").has(kid))
	check(ac.host(k, "inspect", at, 0, [], [kid.id], w.today, []).ok)
	go(15)
	eq(c.control, 40)
	eq(c.mood, 10)
	eq(c.prosper, 10)
	eq(kid.base_skills.stewardship, skill + 1)
	eq(k.xp.wander, 100)
	has_text(ac.problem(k, "inspect"), "两年")
	w.today += 2 * GameDate.YEAR_DAYS
	eq(ac.problem(k, "inspect"), "")


func test_inspect_lost_land() -> void:
	var other := ac.home(w.ruler("mercia"))
	check(not ac.host(k, "inspect", other, 0, [], [], w.today, []).ok)
	eq(k.gold, 500)
	var c: Dictionary = w.by_id[ac.home(k)]
	var before: float = c.control
	check(ac.host(k, "inspect", c.id, 0, [], [], w.today, []).ok)
	c.occupier = "mercia"
	check(go(12).any(func(e: Dictionary) -> bool: return e.type == "act_cancel"))
	eq(c.control, before)
	check(ac.current(k).is_empty())


func test_peers_only() -> void:
	var a := child(4)
	var b := child(13)
	var little := child(3)
	var older := child(14)
	eq(ac.kinds(a), ["peers"])
	eq(ac.kinds(b), ["peers"])
	for q in [k, little, older]:
		check(ac.problem(q, "peers") != "")
		check(not ac.invitees(a, "peers").has(q))
	check(not ac.host(a, "peers", ac.home(a), 0, [], [k.id], w.today, []).ok)
	check(ac.problem(a, "feast") != "")
	b.remember(a.id, "测试", 40, w.today + 500)
	var before: int = a.opinion_of(b).total
	var other: int = b.opinion_of(a).total
	check(ac.host(a, "peers", ac.home(a), 0, [], [b.id, k.id], w.today, []).ok)
	var act := ac.current(a)
	eq(ac.members(act), [a.id, b.id])
	for intent in ["seduce", "murder"]:
		check(not ac.set_intent(a, act, intent, b.id).ok)
		check(not ac.set_intent(b, act, intent, a.id).ok)
	go(12)
	eq(a.opinion_of(b).total, mini(100, before + 10))
	eq(b.opinion_of(a).total, mini(100, other + 10))
	has_text(ac.problem(a, "peers"), "三年")
	w.today += 3 * GameDate.YEAR_DAYS
	eq(ac.problem(a, "peers"), "")


func test_birthday() -> void:
	var a := child(13)
	var b := child(11)
	a.birth_day = w.today - 14 * GameDate.YEAR_DAYS + 2
	b.remember(a.id, "测试", 80, w.today + 100)
	check(ac.host(a, "peers", ac.home(a), 0, [], [b.id], w.today, []).ok)
	check(go(3).any(func(e: Dictionary) -> bool: return e.type == "act_cancel"))
	check(a.journey.is_empty() and b.journey.is_empty())


func test_visit_once() -> void:
	var at := ac.home(w.ruler("mercia"))
	check(ac.places(k, "sights").has(at))
	check(not ac.places(k, "sights").has(ac.home(k)))
	check(w.lifestyle.set_way(k, "destination", w.today).ok)
	var fame := k.prestige
	var ev := []
	ac.roam.visit(k, at, w.today, ev)
	ac.roam.visit(k, at, w.today, ev)
	eq(k.prestige, fame + 50)
	eq(k.xp.wander, 100)
	eq(ev.filter(func(e:Dictionary)->bool:return e.type=="sight").size(), 1)
	eq(ac.roam.journal(k).pages.size(),1)
	has_text(ac.roam.describe(k, at), "去过了")
	ac.roam.battles[at] = w.today
	has_text(ac.roam.describe(k, at), "古战场")
	ac.roam.visit(k, at, w.today, ev)
	eq(k.xp.martial, 100)
	eq(k.xp.wander, 100)
	eq(k.prestige, fame + 100)
	eq(ev.filter(func(e:Dictionary)->bool:return e.type=="sight").size(), 2)
	eq(ac.roam.journal(k).pages.size(),1)


func test_travel_perks() -> void:
	var price := ac.kit_price(k, "guards")
	var tongues := w.cultures.tongue_limit(k)
	var rate := w.cultures.tongue_rate(k)
	teach("voyager", 8)
	eq(w.cultures.tongue_limit(k), tongues + 1)
	check(w.cultures.tongue_rate(k) > rate)
	teach("traveler")
	teach("inspector")
	check(ac.kit_price(k, "guards") < price)
	eq(ac.danger(k, ["rome", 130.0, true]), 2.0)
	check(w.lifestyle.learn(k, "voyager8").ok)
	eq(ac.danger(k, ["rome", 130.0, true]), 0)
	var at := "canterbury"
	var army := [{"owner": k.id, "loc": at}]
	eq(w.warfare._known_ground(army), 0.0)
	k.stress = 60
	k.journey = {"act": 1, "away": true}
	var c: Dictionary = w.by_id[at]
	var old: float = c.mood
	var home: Dictionary = w.by_id[ac.home(k)]
	var xp: float = home.prosper_xp
	var piety := k.piety
	ac.roam.visit(k, at, w.today, [])
	ac.roam.visit(k, at, w.today, [])
	eq(w.warfare._known_ground(army), 0.1)
	eq(k.stress, 52.5)
	eq(c.mood, old + 20)
	eq(home.prosper_xp, xp + 25)
	eq(k.piety, piety + 100)
	eq(k.xp.diplomacy, 50)
	eq(k.xp.wander, 50)
	var start: float = w.factions.mood_base(c).total
	w.today += 2 * GameDate.YEAR_DAYS
	eq(w.factions.mood_base(c).total, start - 20)


func test_save_midway() -> void:
	var at := "canterbury"
	ac.roam.battles[at] = w.today
	teach("traveler")
	check(ac.host(k, "sights", at, 0, ["guards"], [], w.today, []).ok)
	var events := go(1)
	check(not k.journey.is_empty())
	var copy := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	events.append_array(go(60))
	for i in 60:
		copy.today += 1
		copy.activities.daily(copy.today, [])
	check(events.any(func(e: Dictionary) -> bool: return e.type == "sight"))
	eq(copy.me().piety, k.piety)
	eq(copy.me().xp.wander, k.xp.wander)
	eq(copy.me().xp.martial, k.xp.martial)
	eq(int(copy.me().visited[at]), Roaming.FIELD | Roaming.HOLY)
	eq(int(copy.activities.roam.welcome[at]), int(ac.roam.welcome[at]))
	check(copy.me().journey.is_empty())
	var copy2 := World.from_save(JSON.parse_string(JSON.stringify(copy.to_save())))
	copy2.activities.roam.visit(copy2.me(), at, w.today, [])
	eq(copy2.me().piety, k.piety)
	eq(copy2.me().xp.martial, k.xp.martial)


func test_old_fields() -> void:
	var d := w.to_save()
	d.activities.erase("battles")
	d.activities.erase("welcome")
	for p in d.people:
		p.erase("visited")
	var copy := World.from_save(JSON.parse_string(JSON.stringify(d)))
	check(copy.me().visited.is_empty())
	check(copy.activities.roam.battles.is_empty())
	check(copy.activities.roam.welcome.is_empty())
