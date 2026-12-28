extends TestCase
## 宫廷: 职位、客人、人质 (第 10 块 v1.6, 用户 2026-12-26 说「都按推荐」)。

var w: World
var hh: Household
var k: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	hh = w.household
	hh.rng.seed = 1
	k = king("wessex")
	k.gold = 500.0
	k.prestige = 500.0


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func king(rid: String) -> Person:
	return w.ruler(rid)


## 请一个外人来当 (本事写死)
func hire(pos: String, skill := 15, owner: Person = null) -> Person:
	var o := owner if owner != null else k
	var q := hh.stranger(o, pos, true, hh.rng)
	q.traits = []
	q.education = {}
	if pos != "nurse":
		q.base_skills[Household.POSITIONS[pos].skill] = skill
	var r := hh.appoint(o, pos, q, w.today)
	check(r.ok, r.text)
	return q


func test_hire_and_fit() -> void:
	var q := hh.stranger(k, "physician", true, hh.rng)
	q.traits = ["compassionate"]
	q.education = {}
	q.base_skills.learning = 10
	var before := k.gold
	check(hh.appoint(k, "physician", q, w.today, 30.0).ok)
	near(k.gold, before - 30.0, 0.01)
	eq(hh.fit(k, "physician", q).total, 40 + 15)
	eq(Household.rank(55), 3)
	eq(hh.level(k, "physician"), 3)
	eq(hh.job_of(k, q), "physician")
	check(hh.at_court(k).has(q))
	check(not hh.appoint(k, "physician", hh.stranger(k, "physician", true, hh.rng), w.today).ok, "只能一个")
	near(hh.pay(k), 0.3, 0.001)
	near(w.income(k).wages, 0.3, 0.001)
	k.gold = 5.0
	check(not hh.appoint(k, "poet", hh.stranger(k, "poet", true, hh.rng), w.today, 30.0).ok, "钱不够")


func test_ranks() -> void:
	eq([0, 19, 20, 40, 60, 80, 100].map(func(x: int) -> int: return Household.rank(x)), [1, 1, 2, 3, 4, 5, 5])


func test_who_can() -> void:
	check(hh.problem(k, "poet", k) != "")
	check(hh.problem(k, "poet", k.living_spouse()) != "" if k.married() else true, "配偶不行")
	var v: Person = w.vassals_of(k)[0]
	var seat := w.council.seat_of(k, v)
	if seat == "":
		eq(hh.problem(k, "tutor", v), "")
		check(hh.fit(k, "tutor", v).parts.any(func(x: Array) -> bool: return x[1] == Household.VASSAL), "封臣差一档")
	check(hh.problem(k, "poet", king("mercia")) != "", "别国的国王不行")
	var lady := w.make_noble("anglo_saxon", true, 30, w.today, "roman")
	lady.court = w.council.key_of(k)
	w._register(lady)
	eq(hh.problem(k, "physician", lady), "", "女人能当医生")
	check(hh.problem(k, "guard", lady) != "", "男人主导: 不能当护卫")
	eq(hh.problem(k, "nurse", lady), "")
	lady.birth_day = w.today - 17 * GameDate.YEAR_DAYS
	check(hh.problem(k, "nurse", lady) != "", "奶妈要满 18")
	var q := hire("poet")
	check(hh.problem(k, "tutor", q) != "", "一个人一个职位")
	check(w.council.problem(k, "steward", q) != "", "有职位的不进议会")


func test_dismiss() -> void:
	var q := hire("champion")
	var p0 := k.prestige
	check(hh.dismiss(k, "champion", q, w.today).ok)
	near(k.prestige, p0 - Household.FIRE_PRESTIGE, 0.01)
	eq(hh.level(k, "champion"), 0)
	check(q.opinion_of(k).parts.any(func(x: Array) -> bool: return x[1] == Household.FIRE_OPINION))


func test_local_names() -> void:
	eq(Household.title(k, "seneschal"), "司膳")
	eq(Household.title(king("great_army"), "poet"), "吟唱诗人")
	eq(Household.title(king("gwynedd"), "guard"), "卫队长")
	eq(Household.title(king("ailech"), "guard"), "护卫")


func test_effects() -> void:
	hire("physician", 20)
	hh._look_after()
	near(k.care, 0.05 * hh.level(k, "physician"), 0.001)
	check(k.health_parts(w.today).any(func(x: Array) -> bool: return x[0] == "有人照顾"))
	hire("champion", 20)
	hh._look_after()
	near(k.awe, 2.0 * hh.level(k, "champion"), 0.001)
	k.traits = []
	near(k.natural_dread(), k.awe, 0.001)
	var before: float = w.faith.piety_gain(k).total
	hire("almoner", 20)
	check(w.faith.piety_gain(k).total > before, "虔诚涨得快")
	var trained: float = w.troops.knight_power(k)
	hire("horse", 20)
	near(w.troops.knight_power(k) - trained, 0.03 * hh.level(k, "horse"), 0.0001, "养马官让骑士厉害")
	var s := {"kind": "sway", "owner": k.id, "target": king("mercia").id}
	k.base_skills.diplomacy = 0
	var days: float = w.intrigue.phase_days(s)
	hire("cupbearer", 20)
	near(days - w.intrigue.phase_days(s), 3.0 * hh.level(k, "cupbearer"), 0.01)


func test_seneschal_helps() -> void:
	var q := hire("poet", 10)
	eq(hh.fit(k, "poet", q).total, 40)
	hire("seneschal", 20)
	eq(hh.fit(k, "poet", q).total, 40 + 2 * hh.level(k, "seneschal"))
	check(q.opinion_of(k).parts.any(func(x: Array) -> bool: return x[0] == "宫廷里过得好"))


func test_guards_block_murder() -> void:
	eq(hh.block_chance(k), 0.0)
	hire("guard", 30)
	hire("guard", 30)
	near(hh.block_chance(k), minf(0.5, 0.05 * hh.level(k, "guard")), 0.001)
	var foe := king("mercia")
	foe.base_skills.intrigue = 60
	k.base_skills.intrigue = 0
	var seed := 0
	while true:  # 找一个护卫挡得住的种子
		seed += 1
		hh.rng.seed = seed
		if hh.rng.randf() < 0.3:
			break
	var ev := []
	for i in 30:  # 成功率不是十成, 多试几次, 总有一次本来能得手
		var r := w.intrigue.start(foe, k, "murder", w.today, [])
		var sc: Dictionary = w.intrigue.schemes[int(r.scheme)]
		sc.advantages = Schemes.MAX_ADVANTAGES
		hh.rng.seed = seed
		ev = []
		w.intrigue.execute(sc, w.today, ev)
		if ev[0].blocked:
			break
	check(ev[0].blocked and not ev[0].ok, "护卫挡住了")
	check(k.alive, "挡住了就没死")


func test_tutor() -> void:
	var kid := w._new_child(k, k.living_spouse(), w.today - 8 * GameDate.YEAR_DAYS)
	kid.focus = "learning"
	kid.guardian = ""
	w._kin_dirty = true
	eq(w.teacher_skill(kid, w.today), World.SELF_STUDY)
	var q := hire("tutor", 14)
	eq(hh.tutor_for(kid), q)
	eq(w.teacher_skill(kid, w.today), 14)


func test_nurse() -> void:
	var baby := w._new_child(k, k.living_spouse(), w.today)
	hire("nurse")
	hh._look_after()
	near(baby.care, 0.1 * hh.level(k, "nurse"), 0.001)
	eq(k.care, 0.0, "大人不归奶妈管")


func test_monthly() -> void:
	hire("poet", 20)
	hire("champion", 20)
	var p0 := k.prestige
	k.stress = 50.0
	hh.monthly(w.today, [])
	check(k.prestige > p0, "威望涨")
	check(k.stress < 50.0, "压力降")
	var q: Person = hh.holders(k, "poet")[0]
	w.player = k.id
	w.kill(q, w.today, [])
	check(hh.holders(k, "poet").is_empty(), "死了就空出来")
	k.gold = -10.0
	for i in 400:
		hh.monthly(w.today, [])
		k.gold = -10.0
	check(hh.holders(k, "champion").is_empty(), "一直不发工资, 人就走了")


func test_guests() -> void:
	w.player = k.id
	var ev := []
	for i in 12:
		hh._arrive(k, w.today, ev)
	check(ev.size() == 12 and ev.all(func(e: Dictionary) -> bool: return e.type == "guest"))
	var g: Array = hh.guests(k)
	check(g.size() == 12)
	var q: Person = g[0]
	q.traits = []
	q.memories = []
	eq(hh.keep_problem(k, q), "")
	check(hh.keep(k, q).ok)
	eq(q.guest_until, 0)
	check(q.court != "", "留下了")
	var b: Person = g[1]
	b.traits = []
	for pos in Household.POSITIONS:
		if hh.problem(k, pos, b) == "":
			check(hh.appoint(k, pos, b, w.today).ok)
			eq(b.guest_until, 0, "有了职位就不走了")
			break
	for i in 300:
		hh._people_come_and_go(w.today + 4 * GameDate.YEAR_DAYS, [])
	check(not g.slice(2).any(func(x: Person) -> bool: return x.court == w.council.key_of(k) and x.guest_until > 0 and x.guest_until <= w.today + 3 * GameDate.YEAR_DAYS), "住够了就走")


func test_exile_can_stay() -> void:
	var q := w.make_noble("anglo_saxon", false, 30, w.today, "roman")
	w._register(q)
	q.claims = ["realm:mercia"]
	q.court = w.council.key_of(k)
	q.guest_until = w.today + 100
	check(hh.keep(k, q).ok)
	check(w.warfare.claimants(k).any(func(x: Array) -> bool: return x[0] == q), "能替他宣战")


func test_hostage() -> void:
	var foe := king("gwynedd")
	var kid := hh.hostage_pick(foe)
	if kid == null:
		kid = w._new_child(foe, foe.living_spouse() if foe.married() else null, w.today - 8 * GameDate.YEAR_DAYS, 0) if foe.married() else null
	check(kid != null and not kid.adult(w.today))
	var ev := []
	hh.take_hostage(k, foe, w.today, ev)
	eq(kid.hostage_of, "wessex")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "hostage"))
	eq(hh.hostages(k), [kid])
	eq(hh.hostage_between(foe, k), kid)
	check(w.intrigue.start_problem(k, kid, "murder") != "", "人质不能害")
	foe.prestige = 9999.0
	var opts := w.warfare.cb_options(foe, k)
	for o in opts:
		check(o.hostage and o.cost >= War.HOSTAGE_BREAK, "再打要多丢威望")
	var p0 := k.prestige
	hh.monthly(w.today, [])
	check(k.prestige - p0 >= 0.29, "有人质涨威望")
	kid.birth_day = w.today - 17 * GameDate.YEAR_DAYS
	hh._check_hostages(w.today, ev)
	eq(kid.hostage_of, "", "满 16 岁回家")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "hostage_home"))


func test_war_takes_hostage() -> void:
	var foe := king("gwynedd")
	w.player = k.id
	k.claims = ["county:" + w.counties_of("gwynedd")[0].id]
	k.prestige = 999.0
	var o: Dictionary = w.warfare.cb_options(k, foe).filter(func(x: Dictionary) -> bool: return x.ok)[0]
	w.warfare.declare(k, o, w.today, [])
	var war := w.warfare.war_between(k.id, foe.id)
	var kid := hh.hostage_pick(foe)
	w.warfare.end_war(war, "attacker", w.today, [])
	if kid != null:
		eq(kid.hostage_of, "", "没说要就不要")
	k.claims = ["county:" + w.counties_of("gwynedd")[0].id]
	w.warfare.truces.clear()
	o = w.warfare.cb_options(k, foe).filter(func(x: Dictionary) -> bool: return x.ok)[0]
	w.warfare.declare(k, o, w.today, [])
	war = w.warfare.war_between(k.id, foe.id)
	war.hostage = true
	w.warfare.end_war(war, "attacker", w.today, [])
	if kid != null:
		eq(kid.hostage_of, "wessex")


func test_save() -> void:
	var q := hire("poet")
	var foe := king("gwynedd")
	hh.take_hostage(k, foe, w.today, [])
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var k2 := w2.ruler("wessex")
	eq(w2.household.holders(k2, "poet").map(func(x: Person) -> String: return x.id), [q.id])
	eq(w2.household.level(k2, "poet"), hh.level(k, "poet"))
	eq(w2.household.hostages(k2).size(), hh.hostages(k).size())
	eq(w2.household.rng.state, hh.rng.state)
	var old: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	old.erase("household")
	check(World.from_save(old).household.courts.is_empty(), "旧存档没有宫廷也能读")


func test_ten_years() -> void:
	w = World.load_867(17)
	var day := w.start_day
	var seen := {}
	for i in 120:
		day += 30
		for e in w.advance(30, day):
			seen[e.type] = int(seen.get(e.type, 0)) + 1
	hh = w.household
	check(not hh.courts.is_empty(), "电脑也请人")
	for key in hh.courts:
		var owner: Person = w.council.owner_of(key)
		for pos in hh.courts[key]:
			check(hh.courts[key][pos].size() <= int(Household.POSITIONS[pos].max))
			for q in hh.holders(owner, pos):
				check(q.alive and hh.job_of(owner, q) == pos)
	for q in w.living.values():
		check(q.hostage_of == "" or (not q.adult(day - 31) and w.realms.has(q.hostage_of)), "人质都没成年")
