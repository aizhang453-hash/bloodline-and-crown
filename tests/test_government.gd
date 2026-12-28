extends TestCase
## 政府、税兵、改制。以阿尔巴为例，切换政府后仍由原来的首领统治。

var w: World
var k: Person
var v: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	k = w.ruler("alba")
	v = w.vassals_of(k)[0]
	w.by_id[w.realms.alba.capital].control = 75.0
	k.prestige = 200.0


func test_governments() -> void:
	for rid in ["wessex", "gwynedd", "cornwall"]:
		eq(w.government(w.ruler(rid)), "feudal")
	for rid in ["alba", "great_army", "dublin", "munster"]:
		eq(w.government(w.ruler(rid)), "tribal")
	eq(w.government(v), "tribal")
	check(not w.set_contract(k, v, 2, w.today).ok)
	check(not w.factions.create(v, "liberty", "", w.today, []).ok)
	v.contract = 0
	for pair in [[49, 0.10, 0.15], [50, 0.20, 0.25], [199, 0.20, 0.25], [200, 0.30, 0.40]]:
		k.prestige = pair[0]
		eq(Feudal.rates(w, v), [pair[1], pair[2]])
		var inc := w.income(v)
		check(is_equal_approx(inc.paid_gold, (inc.own_gold + inc.from_gold) * pair[1]))
		eq(inc.paid_levy, roundi((inc.own_levy + inc.from_levy) * pair[2]))


func test_tribal_retinue() -> void:
	var tr := w.troops
	tr.regs.erase(k.id)
	var gain: float = w.prestige_gain(k).total
	k.gold = 0.0
	var cost := tr.cost(k, "bow")
	check(tr.recruit(k, "bow").ok)
	check(tr.grow(k, tr.of(k)[0]).ok)
	eq(k.gold, 0.0)
	eq(k.prestige, 200.0 - 2 * cost)
	eq(w.income(k).guard, 0.0)
	check(is_equal_approx(w.prestige_gain(k).total, gain - tr.pay(k)))
	k.gold = 500.0
	k.prestige = 0.0
	has_text(tr.grow_problem(k, tr.of(k)[0]), "威望不够")
	k.prestige = 200.0
	check(Feudal.reform(w, k, "feudal").ok)
	eq(w.income(k).guard, tr.pay(k))
	check(is_equal_approx(w.prestige_gain(k).total, gain))
	check(tr.grow(k, tr.of(k)[0]).ok)
	eq(k.gold, 500.0 - cost)


func test_reform_requirements() -> void:
	check(not Feudal.reform(w, v, "clan").ok)
	check(not Feudal.reform(w, k, "unknown").ok)
	var c: Dictionary = w.by_id[w.realms.alba.capital]
	c.control = 59
	check(not Feudal.reform(w, k, "feudal").ok)
	eq(k.prestige, 200.0)
	c.control = 60
	k.prestige = 149.0
	check(not Feudal.reform(w, k, "feudal").ok)
	k.prestige = 150.0
	check(Feudal.reform(w, k, "feudal").ok)
	eq(k.prestige, 0.0)
	check(w.set_contract(k, v, 2, w.today).ok)
	eq(Feudal.rates(w, v), [0.30, 0.35])
	check(not Feudal.reform(w, k, "clan").ok)


func test_clan() -> void:
	check(Feudal.reform(w, k, "clan").ok)
	var seat: Dictionary = w.council.council_of(k).steward
	seat.task = "taxes"
	var taxer := w.council.member(k, "steward")
	check(taxer != null)
	eq(Feudal.collector(w, k), taxer)
	var full := Feudal.rates(w, v)
	seat.task = "prosper"
	check(Feudal.collector(w, k) == null)
	check(Feudal.rates(w, v)[0] < full[0])
	eq(Feudal.rates(w, v)[1], full[1])
	var q := w.make_noble("gaelic", false, 25, w.today)
	q.house = k.house
	w._register(q)
	q.remember(k.id, "怨恨", -200, w.today + 30)
	var low := Feudal.rates(w, v)
	q.memories.clear()
	q.remember(k.id, "感激", 200, w.today + 30)
	check(Feudal.rates(w, v)[0] > low[0])
	check(Feudal.rates(w, v)[1] > low[1])


func test_saved_government() -> void:
	check(Feudal.reform(w, k, "clan").ok)
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.realms.dublin.erase("government")
	var loaded := World.from_save(s)
	eq(loaded.government(loaded.ruler("alba")), "clan")
	eq(loaded.government(loaded.ruler("dublin")), "tribal")
	eq(loaded.government(loaded.people[v.id]), "clan")
