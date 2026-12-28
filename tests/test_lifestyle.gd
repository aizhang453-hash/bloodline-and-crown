extends TestCase
## 生活方式: 重点、经验、技能树、朋友、绑架、单独结盟 (第 12 块 v1.7, 用户 2026-12-26 说「按你推荐的来」)。

var w: World
var lf: Lifestyle
var k: Person


func after_each() -> void:
	Cultures.off = false
	Dynasties.off = false


func before_each() -> void:
	Cultures.off = true  # 量技能自己的数字, 不算文化和传承的加成
	Dynasties.off = true
	w = World.load_867(7, {"wars": "off"})
	lf = w.lifestyle
	lf.rng.seed = 1
	k = king("wessex")
	blank(k)
	k.gold = 500.0
	k.prestige = 100.0
	w.player = k.id


func king(rid: String) -> Person:
	return w.ruler(rid)


## 洗成一张白纸: 没重点、没技能
func blank(p: Person) -> void:
	for id in p.perks:
		p.traits.erase("life_" + Lifestyle.perk_tree(id))
	p.way = ""
	p.perks = []
	p.points = {}
	p.xp = {}
	p.friends = []
	lf.refresh(p)


## 学一棵树的前 n 项
func teach(p: Person, tree: String, n := 9) -> void:
	p.points["any"] = int(p.points.get("any", 0)) + n
	for i in n:
		var r := lf.learn(p, Lifestyle.perk_id(tree, i))
		check(r.ok, r.text)


## 直接给一样好处
func give(p: Person, key: String, v: float) -> void:
	p.mods = p.mods.duplicate()
	p.mods[key] = v


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func test_data() -> void:
	eq(Lifestyle.TREES.size(), 15)
	eq(Lifestyle.WAYS.size(), 15)
	for t in Lifestyle.TREES:
		eq(Lifestyle.TREES[t].perks.size(), 9, t)
		check(not Traits.get_trait("life_" + t).is_empty(), t + " 有特点")
		eq(Traits.get_trait("life_" + t).name, Lifestyle.TREES[t].perks[8][0], "特点跟第九项同名")
		for x in Lifestyle.TREES[t].perks:
			check(x[0].length() <= 5, "名字太长: " + x[0])
			check(not x[2].is_empty(), x[0] + " 要有好处")
	for path in Lifestyle.PATHS:
		eq(Lifestyle.ways_of(path).size(), 3, path)
		eq(Lifestyle.trees_of(path).size(), 3, path)


## 每样好处都真的有地方用 (不然学了没用)
func test_every_effect_is_used() -> void:
	var code := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			code += FileAccess.get_file_as_string("res://scripts/" + f)
	var seen := {}
	for t in Lifestyle.TREES:
		for x in Lifestyle.TREES[t].perks:
			seen.merge(x[2])
	for x in Lifestyle.WAYS:
		seen.merge(Lifestyle.WAYS[x].mods)
	for key in seen:
		if Traits.SKILLS.has(key):
			continue
		var used: bool = ["mod(\"%s\")", "mods.has(\"%s\")", "m.has(\"%s\")", "_mod(a, \"%s\")", "_mod(list, \"%s\")", "_mod(side, \"%s\")", "_mod(W, \"%s\")", "_mod(L, \"%s\")", "_mod(foes, \"%s\")", "_mod(mine, \"%s\")", "[\"%s\", "].any(func(s: String) -> bool: return code.contains(s % key))
		if String(key).begins_with("task_"):
			used = Councils.TASK_INFO.has(String(key).trim_prefix("task_"))
		check(used, "没有地方用: " + key)


func test_starting_perks() -> void:
	eq([17, 18, 20, 21, 57, 90].map(func(a: int) -> int: return Lifestyle.by_age(a)), [0, 1, 1, 2, 14, 20])
	var m := king("mercia")
	eq(m.perks.size(), Lifestyle.by_age(m.age(w.today)), "电脑的国王按年纪学好")
	eq(Lifestyle.total_points(m), 0)
	check(m.way != "")
	var trees := {}
	for id in m.perks:
		trees[Lifestyle.perk_tree(id)] = Lifestyle.learned(m, Lifestyle.perk_tree(id))
	check(trees.values().filter(func(n: int) -> bool: return n < 9).size() <= 1, "先学完一棵再学下一棵 %s" % str(trees))
	eq(w.people.alfred.way, "scholarship", "阿尔弗雷德开局学学问")
	var kid: Array = w.living.values().filter(func(p: Person) -> bool: return not p.adult(w.today))
	check(kid.all(func(p: Person) -> bool: return p.perks.is_empty()), "小孩不学")


func test_player_picks_own() -> void:
	var m := king("mercia")
	var n := m.perks.size()
	w.player = m.id
	lf.hand_over(m)
	eq(m.perks.size(), 0)
	eq(m.way, "")
	eq(Lifestyle.points(m, "martial"), n, "哪个方向都能用")
	k.birth_day = w.today - 17 * GameDate.YEAR_DAYS
	k.life_begun = false
	w.player = m.id
	lf.begin(k)
	check(k.way != "")
	lf.hand_over(k)
	eq(k.way, "", "十七岁还没有技能, 重点也能自己挑")


func test_way() -> void:
	var before := k.skill("learning", w.today)
	check(lf.set_way(k, "scholarship", w.today).ok)
	eq(k.skill("learning", w.today), before + 3)
	check(k.skill_parts("learning", w.today).any(func(x: Array) -> bool: return x[0] == "重点「学问」"), "写得出是哪来的")
	check(not lf.set_way(k, "medicine", w.today).ok, "五年能换一次")
	w.today += 5 * GameDate.YEAR_DAYS
	check(lf.set_way(k, "medicine", w.today).ok)
	near(k.mod("health"), 0.25, 0.001)


func test_xp() -> void:
	k.education = {"skill": "martial", "level": 3}
	k.traits = ["intellect_good_2"]
	lf.set_way(k, "strategy", w.today)
	near(lf.xp_gain(k).total, 25.0 * (1.0 + 0.3 + 0.2), 0.01, "教育第 3 档 +30%, 很聪明 +20%")
	k.traits = ["intellect_bad_1"]
	near(lf.xp_gain(k).total, 25.0 * 1.2, 0.01)
	var ev := []
	lf.add_xp(k, "martial", 1050.0, w.today, ev)
	eq(int(k.points.martial), 1)
	near(k.xp.martial, 50.0, 0.01)
	eq(ev[0].type, "perk_point")
	eq(Lifestyle.points(k, "learning"), 0, "别的方向用不了")
	blank(k)
	ev = []
	lf.add_xp(k, Lifestyle.path_of(k), 5000.0, w.today, ev)
	check(ev.is_empty() and Lifestyle.total_points(k) == 0, "没挑重点就不涨")


func test_order_and_trait() -> void:
	k.points = {"martial": 9}
	check(not lf.learn(k, "strategist1").ok, "要先学上面的")
	check(lf.learn(k, "strategist0").ok)
	check(not lf.learn(k, "strategist0").ok, "学过了")
	check(not lf.learn(k, "scholar0").ok, "军事的点不能学学识的")
	for i in range(1, 8):
		check(lf.learn(k, Lifestyle.perk_id("strategist", i)).ok)
	check(not k.has_trait("life_strategist"))
	var before := k.skill("martial", w.today)
	check(lf.learn(k, "strategist8").ok)
	check(k.has_trait("life_strategist"), "学满得特点")
	eq(k.skill("martial", w.today), before + 2)
	eq(Lifestyle.total_points(k), 0)


func test_reset() -> void:
	teach(k, "strategist")
	k.stress = 0.0
	var gain := k.stress_gain(100.0)
	check(lf.reset(k).ok)
	eq(k.perks.size(), 0)
	eq(int(k.points.martial), 9)
	check(not k.has_trait("life_strategist"))
	near(k.stress, gain, 0.5, "压力 +100")
	teach(k, "strategist", 1)
	check(not lf.reset(k).ok, "一辈子一次")


func test_income() -> void:
	w.council.off = true
	w.household.off = true
	k.stress = 0.0
	var a := w.income(k)
	teach(k, "avaricious")
	var b := w.income(k)
	near(b.own_gold, a.own_gold * 1.2, 0.01, "直辖 5% + 15%")
	near(b.from_gold, a.from_gold * 1.1, 0.01, "封臣的税 +10%")
	k.stress = 250.0
	near(w.income(k).own_gold, a.own_gold * 1.4, 0.01, "压力两档再 +20%")
	k.stress = 0.0
	blank(k)
	teach(k, "administrator", 3)
	var c := w.income(k)
	near(c.own_levy, a.own_levy * 1.1, 1.0)
	near(c.from_levy, a.from_levy * 1.2, 8.0)
	eq(Feudal.domain_limit(k, w.today) + 1, _with(k, "domain", 1.0, func() -> int: return Feudal.domain_limit(k, w.today)), "直辖上限")


func _with(p: Person, key: String, v: float, f: Callable) -> Variant:
	var keep: Dictionary = p.mods
	give(p, key, v)
	var out: Variant = f.call()
	p.mods = keep
	return out


func test_fear_tax() -> void:
	w.council.off = true
	var v: Person = w.vassals_of(k)[0]
	v.traits = []
	k.dread = 0.0
	var a: float = w.income(k).from_gold
	var paid: float = w.income(v).paid_gold
	give(k, "fear_tax", 0.15)
	v.traits = ["craven"]
	var more: float = w.vassals_of(k).filter(func(q: Person) -> bool: return q != v and q.has_trait("craven")).reduce(func(s: float, q: Person) -> float: return s + w.income(q).paid_gold * 0.3, 0.0)
	near(w.income(k).from_gold, a + paid * 0.3 + more, 0.01, "吓坏的多交 30%")


func test_dread() -> void:
	var q := king("mercia")
	k.traits = []
	near(w.execute_dread(k, q), 15.0, 0.01)
	teach(k, "torturer", 2)
	near(w.execute_dread(k, q), 19.5, 0.01, "吓人 +30%")
	blank(k)
	teach(k, "overseer", 1)
	near(k.natural_dread(), 15.0, 0.01, "立规矩")
	k.dread = 60.0
	give(k, "dread_keep", 1.0)
	w._monthly(GameDate.from_day(w.today)[0] * 12 + 1, [])
	check(k.dread >= 59.5 or not k.alive, "不会掉 %.1f" % k.dread)


func test_gift_and_title() -> void:
	var v: Person = w.vassals_of(k)[0]
	teach(k, "diplomat", 3)
	eq(int(World.gift_cost(k)), 19)
	eq(World.gift_opinion(k), 25)
	var before := k.gold
	check(w.gift(k, v, w.today).ok)
	near(k.gold, before - 19.0, 0.01)
	eq(World.title_cost(k, "duchy"), 80)


func test_opinions() -> void:
	var v: Person = w.vassals_of(k)[0]
	var a: int = v.opinion_of(k).total
	teach(k, "administrator", 4)
	eq(v.opinion_of(k).total, mini(100, a + 5), "好相处")
	var g := king("mercia")
	var b: int = g.opinion_of(k).total
	lf.set_way(k, "foreign", w.today)
	eq(g.opinion_of(k).total, mini(100, b + 5), "外事")
	give(k, "charm", 20.0)
	var kid := w.make_noble("anglo_saxon", not k.female, 17, w.today)
	check(not kid.opinion_of(k).parts.any(func(x: Array) -> bool: return x[0] == "会讨异性喜欢"), "不满 18 岁不算")
	var grown := w.make_noble("anglo_saxon", not k.female, 25, w.today)
	check(grown.opinion_of(k).parts.any(func(x: Array) -> bool: return x[0] == "会讨异性喜欢"))


func test_prestige() -> void:
	near(w.prestige_gain(k).total, 1.0, 0.001)
	k.dread = 50.0
	give(k, "prestige", 0.5)
	give(k, "dread_fame", 0.004)
	near(w.prestige_gain(k).total, 1.5 * 1.2, 0.001)
	var v: Person = w.vassals_of(k)[0]
	blank(v)
	near(w.prestige_gain(v).total, 0.5, 0.001)


func test_stress() -> void:
	k.traits = []
	k.peace = 0.0
	near(k.stress_gain(100.0), 100.0, 0.01)
	teach(k, "body", 2)
	near(k.stress_gain(100.0), 80.0, 0.01, "想得开")
	near(k.stress_gain(-30.0), -30.0, 0.01, "降的时候不变")
	blank(k)
	teach(k, "patriarch", 3)
	lf.befriend(k, king("mercia"))
	near(k.stress_gain(100.0), 95.0, 0.01, "一个朋友少 5%")


func test_friends() -> void:
	var m := king("mercia")
	check(w.intrigue.start_problem(k, m, "friend") != "", "没学不行")
	teach(k, "patriarch", 1)
	eq(w.intrigue.start_problem(k, m, "friend"), "")
	var a: int = m.opinion_of(k).total
	var ev := []
	check(w.intrigue.start(k, m, "friend", w.today, ev).ok)
	check(w.intrigue.start_problem(k, king("alba"), "friend") != "", "一次一个")
	w.intrigue.schemes.clear()
	lf.befriend(k, m)
	eq(m.opinion_of(k).total, mini(100, a + 60))
	check(m.friends.has(k.id))
	var s := m.stress
	lf.on_death(k)
	check(m.stress > s and m.friends.is_empty(), "朋友死了难过")


func test_friend_skill() -> void:
	teach(k, "patriarch", 7)
	var m := king("mercia")
	m.base_skills = {"diplomacy": 1, "martial": 2, "stewardship": 20, "intrigue": 3, "learning": 4, "prowess": 5}
	var before := k.skill("stewardship", w.today)
	lf.befriend(k, m)
	eq(k.skill("stewardship", w.today), before + 2)


func test_fabricate_hook() -> void:
	var v: Person = w.vassals_of(k)[0]
	teach(k, "schemer", 1)
	k.traits = ["just"]
	near(Intrigue.start_stress(k, "hook"), 40.0, 0.01)
	var got := false
	for i in 40:
		k.scheme_blocked = []
		v.hooks = {}
		k.hooks = {}
		lf.finish(k, v, "hook", w.today, [])
		if not k.hooks.is_empty():
			got = true
			check(not k.hooks[v.id].strong, "弱把柄")
			check(k.hooks[v.id].until > w.today)
			break
	check(got, "总有成的时候")


func test_abduct() -> void:
	var m := king("mercia")
	teach(k, "schemer", 5)
	eq(w.intrigue.start_problem(k, m, "abduct"), "")
	var young := w.make_noble("anglo_saxon", false, 17, w.today)
	w._register(young)
	check(w.intrigue.start_problem(k, young, "abduct") != "", "不满 18 岁不行")
	var ev := []
	var r := w.intrigue.start(k, m, "abduct", w.today, ev)
	check(r.ok, r.text)
	var s: Dictionary = w.intrigue.schemes[r.scheme]
	s.advantages = 20
	k.base_skills.intrigue = 40
	m.base_skills.intrigue = 0
	m.mods = {}
	var done := false
	for i in 60:
		var copy := s.duplicate(true)
		w.intrigue.schemes[copy.id] = copy
		w.intrigue.execute(copy, w.today, ev)
		if m.prisoner_of == k.id:
			done = true
			break
	check(done, "关进了大牢")
	check(k.crimes.has("绑架"), "算有罪")
	check(k.secrets.any(func(x: Dictionary) -> bool: return x.type == "kidnap"))
	has_text(w.intrigue.secret_text(k, k.secrets[-1]), "绑架")


func test_twice() -> void:
	var a := king("mercia")
	var b := king("alba")
	var ev := []
	check(w.intrigue.start(k, a, "murder", w.today, ev).ok)
	check(w.intrigue.start_problem(k, b, "murder") != "")
	give(k, "twice", 1.0)
	eq(w.intrigue.start_problem(k, b, "murder"), "")
	check(w.intrigue.start(k, b, "murder", w.today, ev).ok)
	check(w.intrigue.start_problem(k, king("munster"), "murder") != "", "最多两个")
	eq(w.intrigue.scheme_on(k.id, "murder", b.id).target, b.id)


func test_murder_numbers() -> void:
	var a := king("mercia")
	a.mods = {}
	var ev := []
	w.intrigue.start(k, a, "murder", w.today, ev)
	var s := w.intrigue.scheme_on(k.id, "murder", a.id)
	s.advantages = 5
	var base: float = w.intrigue.success(s).total
	give(k, "hostile", 15.0)
	near(w.intrigue.success(s).total, base + 15.0, 0.01)
	give(a, "guarded", 100.0)
	near(w.intrigue.success(s).total, 0.0, 0.01, "防着")
	var sec := w.intrigue.secrecy(s)
	give(k, "secrecy", 15.0)
	near(w.intrigue.secrecy(s), minf(95.0, sec + 15.0), 0.01)


func test_pact() -> void:
	var m := king("alba")
	check(not w.allies("wessex").has("alba"))
	teach(k, "diplomat", 5)
	m.remember(k.id, "测试", 100, w.today + 99999)
	var ev := []
	var r := lf.make_pact(k, m, w.today, ev)
	check(r.ok, r.text)
	check(w.allies("wessex").has("alba") and w.allies("alba").has("wessex"), "两边都是盟国")
	check(lf.pact_problem(k, king("mercia")) != "", "只能一个")
	lf.on_death(m)
	check(not w.allies("wessex").has("alba"), "人死了就没了")


func test_buy_truce() -> void:
	var m := king("alba")
	m.memories = []
	var cost := lf.truce_price(k, m)
	var before := k.gold
	var r := lf.buy_truce(k, m, w.today)
	check(r.ok, r.text)
	near(k.gold, before - cost, 0.01)
	check(w.warfare.truce_until("wessex", "alba") > w.today)
	check(lf.truce_problem(k, m) != "", "已经停战")


func test_war_reasons() -> void:
	var small := ""
	for rid in w.realm_order:
		if w.counties_of(rid).size() <= 5 and not Rites.apart(k.own_rite(), king(rid).own_rite()) and rid != "wessex":
			for o in w.warfare.cb_options(k, king(rid)):
				check(o.cb != "vassalize", "没学没有")
			give(k, "vassalize", 1.0)
			if w.warfare.cb_options(k, king(rid)).any(func(o: Dictionary) -> bool: return o.cb == "vassalize"):
				small = rid
			k.mods = {}
			if small != "":
				break
	check(small != "", "有一个小国能逼他称臣")
	var p := king(small)
	var lands := w.counties_of(small).size()
	var mine := w.counties_of("wessex").size()
	var ev := []
	w.subjugate(p, k, w.today, ev)
	eq(p.realm, "")
	eq(w.liege_of(p), k)
	check(w.is_landed(p), "地还是他管")
	eq(w.counties_of("wessex").size(), mine + lands)
	check(not w.realms.has(small))
	give(k, "cb_cut", 0.5)
	var o := w.warfare._opt(k, king("mercia"), "claim", "", [], "", 50.0, "")
	near(o.cost, 25.0, 0.01, "宣战便宜一半")


func test_rescue() -> void:
	var m := king("mercia")
	var bro: Person = w.people.alfred
	bro.prisoner_of = m.id
	give(k, "rescue", 1.0)
	var opts := w.warfare.cb_options(k, m).filter(func(o: Dictionary) -> bool: return o.cb == "rescue")
	eq(opts.size(), 1)
	has_text(opts[0].label, "阿尔弗雷德")
	var ev := []
	check(w.warfare.declare(k, opts[0], w.today, ev).ok)
	w.warfare.end_war(w.warfare.wars[-1], "attacker", w.today, ev)
	eq(bro.prisoner_of, "")


func test_army() -> void:
	k.traits = []
	var a := {"owner": k.id, "commander": k.id, "loc": w.realms.wessex.capital, "gather": 0, "landed": -100}
	var base: int = w.warfare.advantage_parts([a], w.today, true).total
	teach(k, "gallant", 5)
	var skill := 0
	eq(w.warfare.advantage_parts([a], w.today, true).total, base + 3 + skill, "不退")
	teach(k, "overseer", 2)
	eq(w.warfare.advantage_parts([a], w.today, false).total, base + 6, "守土只算防守")
	give(k, "march", 0.15)
	near(w.warfare.army_mod(a, "march"), 0.15, 0.001)
	var c: Dictionary = w.by_id[w.realms.wessex.capital]
	var f := w.warfare.fort(c)
	give(k, "fort", 1.0)
	eq(w.warfare.fort(c), f + 1)


func test_faith_and_factions() -> void:
	k.traits = []
	var c: Dictionary = w.lands_of(k)[0]
	var mood: float = w.factions.mood_base(c).total
	lf.set_way(k, "domain", w.today)
	near(w.factions.mood_base(c).total, mood + 5.0, 0.01)
	var g: float = w.faith.piety_gain(k).total
	give(k, "piety", 1.0)
	near(w.faith.piety_gain(k).total, g + 1.0, 0.01)
	var p: float = Church.peace(k).total
	give(k, "serenity", 15.0)
	near(Church.peace(k).total, p + 15.0, 0.01)
	near(w.factions.need({"realm": "wessex", "kind": "liberty"}), 0.8, 0.001)
	give(k, "faction_need", 0.2)
	near(w.factions.need({"realm": "wessex", "kind": "liberty"}), 1.0, 0.001)


func test_seduce_numbers() -> void:
	var q := w.make_noble("anglo_saxon", not k.female, 25, w.today)
	w._register(q)
	k.traits = []
	q.traits = []
	var d := w.love.days(k)
	give(k, "seduce_days", 20.0)
	near(w.love.days(k), maxf(15.0, d - 20.0), 0.01)
	var ch: float = w.love.chance(k, q).total
	give(k, "seduce", 15.0)
	near(w.love.chance(k, q).total, minf(95.0, ch + 15.0), 0.01)
	var young := w.make_noble("anglo_saxon", not k.female, 17, w.today)
	w._register(young)
	give(k, "seduce_free", 1.0)
	check(w.love.problem(k, young) != "", "技能也不能勾引不满 18 岁的人")
	q.celibate = true
	check(w.love.problem(k, q) != "", "守贞的人不行")


func test_celibacy() -> void:
	teach(k, "body", 3)
	var rows := lf.decisions(k).filter(func(r: Dictionary) -> bool: return r.id == "life:celibacy")
	eq(rows.size(), 1)
	check(k.fertility(w.today) > 0.0)
	check(rows[0].do.call([]).ok)
	near(k.fertility(w.today), 0.0, 0.001)
	near(k.mod("piety"), 0.5, 0.001)
	lf.toggle_celibacy(k)
	check(k.fertility(w.today) > 0.0)


func test_foretold() -> void:
	give(k, "foretold", 1.0)
	k.doom = w.today + 10
	var ev := []
	w.advance(40, w.today + 40)
	check(not k.alive, "到日子就死")
	check(ev.is_empty())


func test_money_deeds() -> void:
	teach(k, "avaricious")
	var v: Person = w.vassals_of(k)[0]
	v.gold = 200.0
	k.hooks[v.id] = {"strong": false, "used": -100000, "secret": ["", "", 0], "until": w.today + 9999}
	var before := k.gold
	check(lf.cash_hook(k, v, w.today).ok)
	near(k.gold, before + 25.0, 0.01)
	check(k.hooks.is_empty(), "弱把柄用掉了")
	k.tyranny = 0.0
	before = k.gold
	var n := lf.extort_gold(k)
	check(lf.extort(k).ok)
	near(k.gold, before + n, 1.5)
	near(k.tyranny, 15.0, 0.01)
	check(not lf.decisions(k).filter(func(r: Dictionary) -> bool: return r.id == "life:extort")[0].ok, "五年一次")
	k.prestige = 100.0
	check(lf.sell(k).ok)
	near(k.prestige, 60.0, 0.01)


func test_beseech() -> void:
	teach(k, "scholar", 7)
	k.piety = 200.0
	var row: Dictionary = lf.decisions(k).filter(func(r: Dictionary) -> bool: return r.id == "life:beseech")[0]
	check(row.ok, row.why)
	var n := k.claims.size()
	check(row.do.call([]).ok)
	eq(k.claims.size(), n + 1)
	near(k.piety, 50.0, 0.01)


func test_events() -> void:
	for path in Lifestyle.PATHS:
		eq(LifeEvents.defs().filter(func(d: Dictionary) -> bool: return d.path == path).size(), 3, path)
	for d in LifeEvents.defs():
		blank(k)
		lf.set_way(k, Lifestyle.ways_of(d.path)[0], w.today)
		k.way_day = -100000
		var c := {"w": w, "me": k, "day": w.today, "events": []}
		check(d.when.call(c), d.id)
		var s := w.story.build(d, c)
		for i in s.options.size():
			k.gold = 500.0
			k.xp = {}
			k.points = {}
			var tip := w.story.tip_of(s, i)
			check(w.story.choose(s, i) != "", d.id)
			var got := float(k.xp.get(d.path, 0.0))
			if tip.contains("经验 +"):
				near(got, float(tip.get_slice("经验 +", 1).get_slice(",", 0).get_slice(";", 0).get_slice("\n", 0)), 0.01, d.id + " 说多少给多少")
			else:
				near(got, 0.0, 0.01, d.id)


func test_words() -> void:
	var all := []
	for t in Lifestyle.TREES:
		for x in Lifestyle.TREES[t].perks:
			all.append_array([x[0], x[1]])
	for x in Lifestyle.WAYS:
		all.append(Lifestyle.WAYS[x].desc)
	for d in LifeEvents.defs():
		all.append_array([d.title, d.text.call({})])
	for s in all:
		for bad in ["·", "——", "→", "三代", "史料", "随机", "以后才有"]:
			check(not s.contains(bad), "%s 里有 %s" % [s, bad])


func test_save() -> void:
	teach(k, "patriarch")
	lf.set_way(k, "wealth", w.today)
	k.xp = {"stewardship": 321.0}
	lf.befriend(k, king("mercia"))
	teach(king("mercia"), "diplomat", 0)
	lf.pacts = [{"a": k.id, "b": king("alba").id}]
	k.celibate = true
	lf.refresh(k)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var k2 := w2.ruler("wessex")
	eq(k2.perks, k.perks)
	eq(k2.way, "wealth")
	near(k2.xp.stewardship, 321.0, 0.01)
	eq(k2.mods.size(), k.mods.size())
	for s in Traits.SKILLS:
		eq(k2.skill(s, w.today), k.skill(s, w.today), s)
	check(k2.friends == k.friends and k2.celibate)
	check(w2.allies("wessex").has("alba"))


func test_monthly_and_heir() -> void:
	lf.set_way(k, "strategy", w.today)
	var m := king("mercia")
	var before := m.perks.size() * 1000.0 + float(m.xp.get(Lifestyle.path_of(m), 0.0))
	for i in 12:
		w.advance(30, w.today + 30)
	if m.alive and m.realm != "":
		check(m.perks.size() * 1000.0 + float(m.xp.get(Lifestyle.path_of(m), 0.0)) >= before + 200.0, "电脑每月涨经验")
	if k.alive:
		check(float(k.xp.get("martial", 0.0)) >= 200.0 or int(k.points.get("martial", 0)) > 0)
	# 没领地的人当上领主, 按年纪补
	var q := w.make_noble("anglo_saxon", false, 40, w.today)
	w._register(q)
	check(not lf.learns(q))
	w._set_lord(w.lands_of(king("mercia"))[-1], q)
	q.liege_realm = "mercia"
	check(lf.learns(q))
	lf.begin(q)
	eq(q.perks.size(), Lifestyle.by_age(q.age(w.today)))
	lf.begin(q)
	eq(q.perks.size(), Lifestyle.by_age(q.age(w.today)), "只补一次")
