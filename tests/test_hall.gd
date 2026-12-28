extends TestCase
## 王室宫廷。所有金钱和时间都在本局结算，测试不碰玩家的存档。
var w: World
var k: Person
var hall: GreatHall
var cap: Dictionary


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	k = w.ruler("wessex")
	w.player = k.id
	k.prestige = 2000.0
	k.gold = 500
	hall = w.hall
	cap = w.cultures.capital_of(k)


func _make(kind: String) -> Dictionary:
	var q: Person = hall.makers(k)[0]
	check(hall.commission(k, q, kind).ok)
	w.today = int(hall.orders[k.id].due)
	hall.monthly(w.today, [])
	return hall.collection(k).back()


func test_initial_titles() -> void:
	eq(w.realm_order.size(), 27)
	for rid in w.realm_order:
		var p := w.ruler(rid)
		eq(w.rank_bonus(p), 0)
		p.prestige = 200
		if hall.absent(p) != "":
			check(not hall.hold(p).ok)
			continue
		check(hall.hold(p).ok, rid)
		eq(hall.state(p).cases.size(), 1)
		eq(p.prestige, 165)
		check(not hall.hold(p).ok)
	var v: Person = w.vassals_of(k)[0]
	check(not hall.hold(v).ok)
	check(not hall.adjust(v, 1, 1).ok)


func test_royal_session() -> void:
	w.realms[k.realm].kingdoms = ["england"]
	check(hall.hold(k).ok)
	eq(k.prestige, 1900)
	var recorded := {}
	for i in 3:
		var a := hall.audience(k)
		check(not recorded.has(a.kind))
		recorded[a.kind] = true
		check(hall.decide(k, a.id, 0).ok)
		var gold := k.gold
		check(not hall.decide(k, a.id, 0).ok, "不能重复决定")
		eq(k.gold, gold)
	check(hall.audience(k).is_empty())
	w.today += 365 * 5 - 1
	check(not hall.hold(k).ok)
	w.today += 1
	w.realms[k.realm].empire = true
	var before := k.prestige
	check(hall.hold(k).ok)
	eq(k.prestige, before - 125)


func test_eligibility() -> void:
	k.prisoner_of = w.ruler("mercia").id
	check(not hall.hold(k).ok)
	k.prisoner_of = ""
	k.journey = {"to": "iona"}
	check(not hall.hold(k).ok)
	k.journey.clear()
	w.activities.list.append({"host": k.id, "guests": []})
	check(not hall.hold(k).ok)
	w.activities.list.clear()
	w.warfare.armies[98] = {"commander": k.id}
	check(not hall.hold(k).ok)
	w.warfare.armies.clear()
	k.birth_day = w.today - 15 * 365
	check(not hall.hold(k).ok)
	k.birth_day -= 365
	check(hall.hold(k).ok)


func test_raid_and_tax_relief() -> void:
	cap.raid_until = w.today + 365
	check(hall.hold(k).ok)
	var a := hall.audience(k)
	eq(a.kind, "raid")
	eq(a.county, cap.id)
	var old: float = w.income(k).gold
	k.gold = -1
	check(not hall.decide(k, a.id, 0).ok)
	check(hall.decide(k, a.id, 1).ok)
	check(w.income(k).gold < old)
	eq(cap.relief_until, w.today + 730)
	eq(cap.mood_bonus, 15)


func test_stale_cases() -> void:
	check(hall.hold(k).ok)
	var a := hall.audience(k)
	w.by_id[a.county].holder = "mercia"
	check(not hall.decide(k, a.id, 0).ok)
	eq(k.gold, 500)
	check(hall.audience(k).is_empty())
	w.today += 5 * 365
	check(hall.hold(k).ok)
	a = hall.audience(k)
	check(a.speaker != "")
	w.kill(w.people[a.speaker], w.today, [])
	check(not hall.decide(k, a.id, 2).ok)


func test_amenities() -> void:
	var old: float = w.income(k).gold
	check(hall.adjust(k, 0, 2).ok)
	check(not hall.adjust(k, 0, 0).ok)
	check(not hall.adjust(k, 1, 3).ok)
	check(is_equal_approx(old - w.income(k).gold, 0.4))
	eq(hall.target(k), 20)
	var n := w.ruler("great_army")
	eq(hall.limit(n), 1)
	check(not hall.adjust(n, 3, 2).ok)
	var h := hall.state(k)
	w.today += 365
	hall.monthly(w.today, [])
	check(is_equal_approx(h.grandeur, 10.2))
	h.grandeur = 35
	eq(hall.favor(k), 5)
	w.council.refresh_opinions()
	var v: Person = w.vassals_of(k)[0]
	check(v.opinion_of(k).parts.has(["宫廷气派", 5]))
	check(hall.adjust(k, 0, 0).ok)
	eq(hall.bill(k), 0.0)


func test_artifacts() -> void:
	var a := _make("chair")
	var target := hall.target(k)
	check(hall.place(k, a.id).ok)
	check(hall.target(k) > target)
	var b := _make("book")
	check(not hall.place(k, b.id).ok)
	w.today += 365
	hall.monthly(w.today, [])
	eq(a.life, 60)
	eq(b.life, 59)
	var before := k.gold
	check(hall.repair(k, b.id).ok)
	eq(k.gold, before - 1)
	eq(b.life, 60)
	check(not hall.repair(k, b.id).ok)
	var q := w.ruler("mercia")
	check(hall.give(k, a.id, q).ok)
	eq(a.place, "")
	eq(a.history, [k.id, q.id])
	check(not hall.give(k, a.id, q).ok)
	b.life = 1
	w.today += 365
	hall.monthly(w.today, [])
	check(not hall.items.has(b.id))


func test_inheritance() -> void:
	var a := _make("arm")
	var old: float = w.prestige_gain(k).total
	check(hall.place(k, a.id).ok)
	check(w.prestige_gain(k).total > old)
	check(hall.hold(k).ok)
	var next: int = hall.state(k).next
	w.kill(k, w.today, [])
	var heir := w.ruler("wessex")
	eq(a.owner, heir.id)
	eq(a.history, [k.id, heir.id])
	eq(hall.state(heir).next, next)
	check(not hall.hold(heir).ok)
	eq(hall.items.size(), 1)


func test_changed_liege() -> void:
	var a := _make("chair")
	check(hall.place(k, a.id).ok)
	check(hall.commission(k, hall.makers(k)[0], "pin").ok)
	w.subjugate(k, w.ruler("mercia"), w.today, [])
	hall.monthly(w.today, [])
	check(not hall.halls.has("wessex"))
	check(not hall.orders.has(k.id))
	eq(a.owner, k.id)
	eq(a.place, "")


func test_failed_work() -> void:
	var q: Person = hall.makers(k)[0]
	check(hall.commission(k, q, "arm").ok)
	var paid: int = hall.orders[k.id].paid
	check(not hall.commission(k, q, "chair").ok)
	w.kill(q, w.today, [])
	hall.monthly(w.today, [])
	eq(k.gold, 500 - paid + paid / 2)
	check(hall.orders.is_empty() and hall.items.is_empty())


func test_save_during_session() -> void:
	var a := _make("book")
	check(hall.place(k, a.id).ok)
	check(hall.commission(k, hall.makers(k)[0], "pin").ok)
	cap.raid_until = w.today + 365
	check(hall.hold(k).ok)
	check(hall.adjust(k, 0, 1).ok)
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	var w2 := World.from_save(d)
	var p := w2.ruler("wessex")
	eq(w2.hall.audience(p), hall.audience(k))
	eq(w2.hall.collection(p), hall.collection(k))
	eq(w2.hall.orders, hall.orders)
	eq(w2.hall.bill(p), hall.bill(k))
	w2.today += 365
	w2.hall.monthly(w2.today, [])
	eq(w2.hall.items.size(), 2)
	var legacy: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	legacy.erase("hall")
	var w3 := World.from_save(legacy)
	check(w3.hall.items.is_empty())
	eq(w3.hall.bill(w3.ruler("wessex")), 0.0)


func test_new_hybrid() -> void:
	var cu := w.cultures
	var c: Dictionary = w.lands_of(k).filter(func(x: Dictionary) -> bool: return x.id != cap.id)[0]
	cu.turn(c, "welsh")
	cu.accept[Cultures.key(k.culture, "welsh")] = 39.0
	var opt: Dictionary = cu.hybrids_for(k)[0]
	check(not cu.merge(k, opt.id, w.today, []).ok)
	cu.accept[Cultures.key(k.culture, "welsh")] = 40.0
	var preview := cu.blend(k, opt)
	check(cu.merge(k, opt.id, w.today, []).ok)
	eq(k.culture_name(), preview.name)
	eq(Cultures.language_of(k.culture), "brittonic")
	eq(c.folk, k.culture)
	eq(cap.folk, k.culture)
	eq(cu.all[k.culture].traditions, preview.traditions)
	eq(cu.accepted(k.culture, "welsh"), 100.0)
	has_text(cu.divergence_problem(k), "一百年")
	check(w.random_name(w.rng, k.culture, true) != "")
	cu.turn(c, "welsh")
	has_text(cu.hybrids_for(k)[0].why, "五十年")
	w.today += 50 * 365
	eq(cu.hybrids_for(k)[0].why, "")


func test_diverge() -> void:
	var cu := w.cultures
	var original := k.culture
	var known: Array = cu.all[original].known.duplicate()
	var t: String = cu.new_traditions(original)[0]
	check(not cu.diverge(k, cu.all[original].ethos, t, w.today, []).ok)
	check(cu.diverge(k, "communal", t, w.today, []).ok)
	eq(k.prestige, 1500)
	eq(cap.folk, k.culture)
	eq(cu.land_count(k.culture), 1)
	eq(cu.all[k.culture].known, known)
	check(cu.has_tradition(k.culture, t) and not cu.has_tradition(original, t))
	eq(cu.all[k.culture].ethos, "communal")
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(w2.ruler("wessex").culture_name(), cu.all[k.culture].name)
	eq(w2.cultures.all[k.culture].known, known)
	check(w2.random_name(w2.rng, k.culture, false) != "")
	w2.advance(31, w2.today + 31)


func test_return_of_gift() -> void:
	var a := _make("pin")
	var q := w.make_noble(k.culture, false, 35, w.today, k.own_rite())
	w._register(q)
	check(hall.give(k, a.id, q).ok)
	w.kill(q, w.today, [])
	eq(a.owner, k.id)
	eq(a.history, [k.id, q.id, k.id])
	eq(hall.items.size(), 1)


func test_ward_and_cancel() -> void:
	k.prestige = 34
	check(not hall.hold(k).ok)
	k.prestige = 35
	check(hall.hold(k).ok)
	var a := hall.audience(k)
	eq(a.kind, "watch")
	var c: Dictionary = w.by_id[a.county]
	c.garrison = w.warfare.max_garrison(c)
	has_text(hall.options(k, a)[0][1], "已满")
	c.garrison -= 10
	has_text(hall.options(k, a)[0][1], "10 名")
	check(hall.decide(k, a.id, 0).ok)
	check(is_equal_approx(c.garrison, w.warfare.max_garrison(c)))
