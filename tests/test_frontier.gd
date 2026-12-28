extends TestCase
## 局势不消费世界随机数。这里有意推进独立的日历，跨代全局另由家族组检查。
var w: World
var f: Frontier
var a: Person
var b: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	f = w.frontier
	a = w.ruler("wessex")
	b = w.ruler("mercia")
	a.gold = 200
	a.prestige = 500


func _give(rid: String, ids: Array) -> void:
	for id in ids:
		w.transfer_county(w.by_id[id], rid, w.ruler(rid), w.today, [])


func _pact() -> void:
	_give("great_army", ["beverley", "elmet", "lincoln"])
	a = w.ruler("great_army")
	b = w.danelaw_partner(a)
	a.prestige = 1000
	b.remember(a.id, "愿意谈和", 100, w.today + 3650)
	check(w.special_decision(a, "danelaw", w.today, []).ok)


func _london() -> Dictionary:
	for o in w.warfare.cb_options(a, b):
		if o.cb == "de_jure" and o.targets.has("london"):
			return o
	return {}


func test_region_is_geographic() -> void:
	eq(f.region.size(), 53)
	eq(f.counts().size(), 6)
	eq(f.counts().great_army, 1)
	eq(f.status("dublin"), "局外人")
	_give("dublin", ["london"])
	eq(f.status("dublin"), "外来领主")
	check(not f.act(w.ruler("dublin"), "watch", []).ok)
	_pact()
	eq(w.duchies.deira.kingdom, "danelaw")
	check(f.region.has("york"))
	eq(f.counts().great_army, 4)


func test_phase_delay_and_lock() -> void:
	var day := GameDate.to_day(867, 11, 30)
	f._score(day, true, Frontier.LIMIT)
	eq(f.due, GameDate.to_day(868, 2, 28))
	f._score(day + 1, false, 999)
	eq(f.pending, "war")
	f.daily(f.due - 1, [])
	eq(f.phase, "open")
	f.daily(f.due, [])
	eq(f.phase, "war")
	eq(f.points.war, 0)
	f._score(day + 100, false, 144)
	f.daily(f.due, [])
	eq(f.phase, "rest")
	f._score(day + 200, true, 144)
	f.daily(f.due, [])
	eq(f.phase, "open")


func test_months_alone_and_ai() -> void:
	for m in 144:
		w.today = GameDate.to_day(867 + m / 12, 1 + m % 12, 1)
		f.monthly(w.today, [])
	eq(f.pending, "trade")
	f.daily(f.due, [])
	eq(f.phase, "trade")
	w.player = a.id
	w.today = GameDate.to_day(880, 1, 1)
	f.monthly(w.today, [])
	check(not f.pledges.has(a.realm), "电脑不替玩家签字")
	eq(f.ending, "league")


func test_real_cost_and_truce() -> void:
	var base: float = _london().cost
	f.phase = "war"
	var o := _london()
	eq(o.cost, roundf(base * 0.8))
	eq(f.cost_rate("wessex", "mercia", ["london"], "holy"), 1.0)
	eq(f.cost_rate("isles", "man", ["man"], "conquest"), 1.0)
	check(w.warfare.declare(a, o, w.today, []).ok)
	w.warfare.end_war(w.warfare.wars[0], "white", w.today, [])
	eq(w.warfare.truce_until(a.realm, b.realm), w.today + 3 * 365)
	eq(f.points.rest, 18)
	f.phase = "trade"
	eq(_london().cost, roundf(base * 1.2) + War.TRUCE_BREAK)


func test_prosperity_and_occupation() -> void:
	var c: Dictionary = w.by_id.hampshire
	var base: float = w.land.prosper_gain(c).total
	f.phase = "trade"
	check(base > 0 and absf(w.land.prosper_gain(c).total - 1.1 * base) < 0.001)
	eq(f.prosperity("dublin"), 1.0)
	c.occupier = b.id
	eq(w.land.prosper_gain(c).total, 0.0)


func test_policy_shared_cooldown() -> void:
	var c: Dictionary = w.by_id[w.realms.wessex.capital]
	c.prosper_xp = 97.0
	var old: float = c.prosper
	check(f.act(a, "fair", []).ok)
	eq(a.gold, 175.0)
	eq(c.prosper_xp, 5.0)
	eq(c.prosper, old + 1)
	eq(f.points.trade, 24)
	check(not f.act(a, "watch", []).ok)
	w.today += 5 * 365
	c.garrison = 0
	check(f.act(a, "watch", []).ok)
	eq(a.prestige, 470.0)
	eq(c.garrison, w.warfare.max_garrison(c) * 0.25)
	eq(f.points.war, 24)
	check(not f.act(w.people.aethelwulf_berkshire, "fair", []).ok)


func test_treaty_anniversary() -> void:
	_pact()
	var due := int(f.treaty.until)
	eq(due, w.today + Frontier.TERMS)
	w.warfare.set_truce(a.realm, b.realm, w.today + 365)
	eq(w.warfare.truce_until(a.realm, b.realm), due)
	f.daily(due - 1, [])
	eq(f.ending, "")
	w.today = due - 1
	var ev := w.advance(1, due)
	eq(f.ending, "border")
	eq(f.ended, due)
	eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "frontier").size(), 1)
	var after := a.prestige
	f.daily(due + 1, [])
	eq(a.prestige, after, "不能重复领奖")
	eq(f.prosperity("york"), 1.0)


func test_treaty_survives_inheritance() -> void:
	_pact()
	var rid := b.realm
	var due := int(f.treaty.until)
	w.kill(b, w.today, [])
	f.daily(w.today + 1, [])
	check(w.ruler(rid) != b and f.partners(a.realm, rid))
	var heir := w.ruler(rid)
	var before := heir.prestige
	f.daily(due, [])
	eq(heir.prestige, before + 100.0)


func test_breach_even_without_truce_cost() -> void:
	_pact()
	var day := w.today + 400
	var ev := []
	var forced := {"cb":"conquest", "target":"london", "targets":["london"], "claimant":"", "label":"伦敦", "defender":b.id}
	check(w.warfare.declare(a, forced, day, ev, true).ok)
	check(f.treaty.is_empty())
	eq(w.warfare.truce_until(a.realm, b.realm), 0)
	w.warfare.end_war(w.warfare.wars[0], "white", day, [])
	f.daily(w.today + Frontier.TERMS, [])
	eq(f.ending, "")


func test_ally_breach() -> void:
	_pact()
	var third := w.ruler("wessex")
	var war := {"cb":"claim", "target":"london", "targets":["london"], "claimant":third.id, "label":"伦敦", "defender":b.id}
	w.warfare.declare(third, war, w.today, [], true)
	w.warfare.join(w.warfare.wars[0], a, 1)
	check(f.treaty.is_empty())


func test_destroyed_partner() -> void:
	_pact()
	var lands := w.counties_of(a.realm).map(func(c: Dictionary) -> String: return c.id)
	_give(b.realm, lands)
	f.daily(w.today + 1, [])
	check(f.treaty.is_empty() and f.ending == "")


func test_league_proof_and_rewards() -> void:
	f.phase = "trade"
	w.today += 10 * 365
	check(f.act(a, "pledge", []).ok)
	check(not f.act(a, "pledge", []).ok)
	check(f.act(b, "pledge", []).ok)
	eq(f.ending, "", "两国土地过半也不能共治")
	check(f.act(w.ruler("northumbria"), "pledge", []).ok)
	eq(f.ending, "league")
	eq(w.warfare.truce_until(a.realm, b.realm), w.today + 3650)
	eq(a.prestige, 600.0)


func test_united_needs_york() -> void:
	w.today += 10 * 365
	var ids := []
	for id in f.region:
		if id != "york" and w.by_id[id].holder != a.realm:
			ids.append(id)
	_give(a.realm, ids)
	check(not f.act(a, "united", []).ok)
	_give(a.realm, ["york"])
	check(f.act(a, "united", []).ok)
	eq(f.ending, "united")
	eq(a.prestige, 750.0)
	check(not f.act(a, "united", []).ok)


func test_archive_roundtrip_and_legacy() -> void:
	_pact()
	f._score(w.today, false, 144)
	var data: Dictionary = JSON.parse_string(JSON.stringify(w.to_save(), "", false, true))
	var back := World.from_save(data)
	eq(back.frontier.to_save(), f.to_save())
	eq(back.frontier.region, f.region)
	data.erase("frontier")
	data.rules.erase("end_date")
	data.rules.wars = "on"  # 旧版默认开历史战争，读档时不再生成 867 年开战的局势分数
	var old := World.from_save(data)
	eq(old.frontier.treaty, f.treaty)
	eq(old.frontier.pending, "")
	eq(old.frontier.points.war, 0)
	eq(old.warfare.wars.size(), 0)
	eq(old.rules.end_date, "1453")


func test_local_trigger_only() -> void:
	var other := World.load_867(7, {"timeline": "free", "wars": "off"})
	var g := other.frontier
	eq(g.start, 0)
	g.raid("man", "dublin", other.today)
	eq(g.start, 0)
	g.raid("man", "london", other.today)
	eq(g.start, other.today)
	eq(g.points.war, 8)
