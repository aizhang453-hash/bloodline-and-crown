extends TestCase
## 立新教派、异端、男女平等、逐出教会、朝圣、信条和心安 (第 13 块第二版 v1.5, 用户 2026-12-26 说「按推荐」)。

var w: World
var ch: Church


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	ch = w.church
	w.faith.rng.seed = 1


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func king(rid: String) -> Person:
	return w.ruler(rid)


## 立一个新教派: changes 盖过原来的教义
func found(rid: String, changes: Dictionary, tenets := []) -> String:
	var k := king(rid)
	k.piety = 99999.0
	var d: Dictionary = Rites.info(k.own_rite()).doctrines.duplicate()
	d.merge(changes, true)
	var r := ch.found(k, "测试教派", d, tenets if not tenets.is_empty() else Rites.info(k.own_rite()).tenets, w.today, [])
	check(r.ok, r.text)
	return r.get("rite", "")


func test_price() -> void:
	var base: Dictionary = Rites.BASE.roman
	eq(Rites.price("roman", base.doctrines, base.tenets), {"cost": 0, "div": 0})
	var d: Dictionary = base.doctrines.duplicate()
	d.kin = "cousin"
	eq(Rites.price("roman", d, base.tenets), {"cost": 600, "div": 5}, "隔两档")
	d.kin = "sibling"
	d.gender = "equal"
	eq(Rites.price("roman", d, ["pacifism", "armed", "communal"]), {"cost": 1350 + 600 + 200, "div": 10 + 20 + 15})


func test_found() -> void:
	var k := king("wessex")
	k.piety = 700.0
	var d: Dictionary = Rites.BASE.roman.doctrines.duplicate()
	check(not ch.found(k, "甲", d, Rites.BASE.roman.tenets, w.today, []).ok, "至少改一条")
	d.gender = "equal"
	var ev := []
	var r := ch.found(k, "威塞克斯教派", d, Rites.BASE.roman.tenets, w.today, ev)
	check(r.ok, r.text)
	near(k.piety, 100.0, 0.01)
	eq(k.own_rite(), r.rite)
	eq(Rites.rite_name(r.rite), "威塞克斯教派")
	eq(w.by_id[w.realms.wessex.capital].rite, r.rite, "都城马上改信")
	eq(k.living_spouse().own_rite(), r.rite)
	check(k.equal_rite())
	check(not Rites.apart("roman", r.rite), "只改一条不算异端")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "rite_founded"))
	check(ch.found_problem(k) != "", "一辈子一次")
	check(ch.all_rites().has(r.rite))
	ch.rename(r.rite, "新名字")
	eq(Rites.rite_name(r.rite), "新名字")


func test_who_can_found() -> void:
	var k := king("wessex")
	eq(ch.found_problem(k), "")
	eq(ch.found_problem(king("great_army")), "", "维京大军占着约克")
	check(ch.found_problem(king("orkney")) != "", "没占着约克")
	check(ch.found_problem(w.vassals_of(k)[0]) != "", "封臣不能立")


func test_heresy() -> void:
	var id := found("wessex", {"gender": "equal", "marriage": "concubine", "divorce": "never"}, ["pacifism", "armed", "communal"])
	eq(int(Rites.info(id).divergence), 20 + 20 + 5 + 15)
	eq(Rites.level(id), 1, "异端")
	eq(Rites.view("roman", id), -20)
	check(king("mercia").opinion_of(king("wessex")).parts.any(func(x: Array) -> bool: return x[0] == "异端"))
	king("mercia").piety = 500.0
	check(w.warfare.cb_options(king("mercia"), king("wessex")).any(func(o: Dictionary) -> bool: return o.cb == "holy"), "能对异端打圣战")
	check(not w.warfare.cb_options(king("wessex"), king("mercia")).any(func(o: Dictionary) -> bool: return o.cb == "holy"), "信条「和平」不能打圣战")
	var id2 := found("gwynedd", {"gender": "equal", "marriage": "concubine", "divorce": "free", "kin": "sibling", "bastard": "none"}, ["asceticism", "mendicant", "legalism"])
	eq(Rites.level(id2), 2, "改到头是新信仰")
	eq(Rites.view("roman", id2), -30)


func test_spread() -> void:
	var id := found("wessex", {"gender": "equal"})
	var ev := []
	for i in 400:
		ch._spread(w.today, ev)
	var n: int = w.counties.filter(func(c: Dictionary) -> bool: return c.rite == id).size()
	check(n > 5, "自己传开了 (%d 块地)" % n)
	check(w.counties.all(func(c: Dictionary) -> bool: return c.rite != id or c.folk not in ["norse", "norse_gael"]), "不会传到信旧神的地")
	w = World.load_867(7, {"wars": "off"})
	var before: Array = w.counties.map(func(c: Dictionary) -> String: return c.rite)
	for i in 200:
		w.church._spread(w.today, [])
	eq(w.counties.map(func(c: Dictionary) -> String: return c.rite), before, "没人立新教派就没有异端")


func test_kin_rules() -> void:
	var sib := [1, 1]
	var uncle := [1, 2]
	var cousin := [2, 2]
	var far := [5, 6]
	for k in Rites.DOCTRINES.kin.options:
		check(Rites.kin_forbidden(k, [0, 1]) and Rites.kin_forbidden(k, [2, 0]), "直系哪一档都不行")
		check(not Rites.kin_forbidden(k, []), "没有亲戚关系都行")
	eq(Rites.DOCTRINES.kin.options.map(func(k: String) -> bool: return Rites.kin_forbidden(k, sib)), [true, true, true, true, false])
	eq(Rites.DOCTRINES.kin.options.map(func(k: String) -> bool: return Rites.kin_forbidden(k, uncle)), [true, true, true, false, false])
	eq(Rites.DOCTRINES.kin.options.map(func(k: String) -> bool: return Rites.kin_forbidden(k, cousin)), [true, true, false, false, false])
	eq(Rites.DOCTRINES.kin.options.map(func(k: String) -> bool: return Rites.kin_forbidden(k, far)), [true, false, false, false, false])
	eq(Rites.stricter("uncle", "church"), "church", "两边不一样照严的")


func test_close_kin_must_be_18() -> void:
	var id := found("wessex", {"kin": "uncle"})
	var k := king("wessex")
	var girl := w._new_child(k, k.living_spouse(), w.today - 17 * GameDate.YEAR_DAYS, 1)
	var uncle: Person = w.siblings_of(k).filter(func(s: Person) -> bool: return s.alive and not s.female)[0]
	uncle.rite = id
	girl.rite = id
	uncle.birth_day = w.today - 25 * GameDate.YEAR_DAYS
	check(Marriage.kin_problem(w, uncle, girl) != "", "17 岁不行")
	girl.birth_day = w.today - 18 * GameDate.YEAR_DAYS - 5
	eq(Marriage.kin_problem(w, uncle, girl), "")
	check(Marriage.kin_problem(w, k, girl) != "", "父女不行")
	uncle.birth_day = w.today - 17 * GameDate.YEAR_DAYS
	check(Marriage.kin_problem(w, uncle, girl) != "", "两个人都要满 18")
	uncle.rite = "roman"
	uncle.birth_day = w.today - 25 * GameDate.YEAR_DAYS
	check(Marriage.kin_problem(w, uncle, girl) != "", "另一个人的教派不准也不行")
	check(w.love.close_kin(uncle, girl), "情人不管教派, 近亲都不行")


func test_gender_equality() -> void:
	var k := king("wessex")
	var lady := w.make_noble("anglo_saxon", true, 30, w.today, "roman")
	check(w.grant_problem(k, lady, w.today) != "", "男人主导: 不能封给女人")
	check(w.gender_law_problem(k, "equal") != "")
	var id := found("wessex", {"gender": "equal"})
	lady.rite = id
	eq(w.grant_problem(k, lady, w.today), "")
	var dom: Array = w.lands_of(k).filter(func(c: Dictionary) -> bool: return c.id != w.realms.wessex.capital)
	check(w.grant_county(k, dom[0], lady, w.today, []).ok)
	check(w.vassals_of(k).has(lady))
	eq(w.council.problem(k, "marshal", lady), "", "女人能进议会")
	check(w.warfare.can_command(lady, w.today, k), "也能带兵")
	check(not w.warfare.can_command(lady, w.today, king("mercia")), "别人那里不行")
	k.prestige = 2000.0
	var r := w.change_gender_law(k, "equal")
	check(r.ok, r.text)
	near(k.prestige, 1500.0, 0.01)
	eq(w.next_gender_law(k), "male_only", "到头了回到最严的")
	var names: Array = Succession.candidates(w, "wessex", k, w.today).map(func(p: Person) -> bool: return p.female)
	check(names.has(true) and names.has(false), "儿子女儿一样排")


func test_doctrine_marriage_divorce_bastard() -> void:
	found("mercia", {"marriage": "concubine", "divorce": "free", "bastard": "none"})
	var k := king("mercia")
	eq(w.faith.can_keep(k), "", "教派准纳妾")
	eq(w.faith.divorce_problem(k, k.living_spouse()), "")
	near(w.faith.divorce_cost(k), 100.0, 0.01)
	var kid := w._new_child(k, k.living_spouse(), w.today)
	kid.traits.append("bastard")
	kid.acknowledged = true
	check(kid.can_inherit(), "认了就能继承")
	found("ailech", {"divorce": "never", "bastard": "never"})
	var a := king("ailech")
	var wife := a.living_spouse()
	if wife == null:
		wife = w.make_noble("gaelic", true, 25, w.today, a.own_rite())
		w._register(wife)
		w.marry(a, wife, w.today, [])
	check(w.faith.divorce_problem(a, wife) != "", "不准离, 爱尔兰也不行")
	var kid2 := w._new_child(a, wife, w.today)
	kid2.traits.append("bastard")
	kid2.acknowledged = true
	check(not kid2.can_inherit())
	check(w.love.legit_problem(a, kid2) != "")


func test_tenet_effects() -> void:
	var k := king("wessex")
	k.traits = ["humble"]
	eq(Church.virtues(k).has("humble"), false)
	check(ch.set_tenet(k, "mendicant").ok)
	check(Church.virtues(k).has("humble"), "信条多一个美德")
	check(Church.sins(k).has("arrogant"))
	check(not ch.set_tenet(k, "asceticism").ok, "三年内不能再换")
	check(not ch.set_tenet(k, "armed").ok, "教派里有了")
	near(w.faith.mission_rate(k, {"folk": "anglo_saxon", "rite": "norse"}), 1.83, 0.001, "布道和抱团")
	near(w.faith.mission_rate(k, {"folk": "gaelic", "rite": "insular"}), 0.53, 0.001, "不同文化, 又避世")
	var inc: int = w.income(k).own_levy
	k.tenet = "unrelenting"
	check(w.income(k).own_levy > inc, "坚信多出兵")
	var c: Dictionary = w.lands_of(k)[0]
	var mood: float = w.factions.mood_base(c).total
	k.tenet = "pacifism"
	near(w.factions.mood_base(c).total - mood, 10.0, 0.01)
	var dane := king("great_army")
	var q := w.make_noble("anglo_saxon", false, 30, w.today)
	w._register(q)
	q.prisoner_of = dane.id
	dane.piety = 0.0
	w.execute(dane, q, w.today, [])
	near(dane.piety, 10.0, 0.01, "人祭")


func test_peace() -> void:
	var k := king("wessex")
	k.traits = ["forgiving", "compassionate", "chaste"]
	k.peace = 0.0
	eq(int(Church.peace(k).total), 45)
	eq(Church.peace_level(45.0)[1], "安心")
	near(k.stress_gain(100.0), 90.0, 0.01)
	near(k.stress_gain(-100.0), -100.0, 0.01, "降的时候不变")
	k.traits = ["sadistic", "vengeful", "lustful"]
	near(k.stress_gain(100.0), 110.0, 0.01)
	k.peace = -100.0
	eq(Church.peace_level(Church.peace(k).total)[1], "绝望")
	eq(Church.peace_level(70.0)[1], "蒙恩")
	eq(Church.peace_level(0.0)[1], "平常")
	ch.monthly(w.today, [])
	near(k.peace, -99.5, 0.01, "慢慢淡掉")


func test_excommunicate() -> void:
	var k := king("wessex")
	var t := king("mercia")
	k.traits = ["chaste"]
	t.traits = []
	t.piety = 0.0
	k.piety = 1000.0
	check(ch.excom_problem(k, t) != "", "没理由教会不肯")
	t.traits = ["adulterer", "sadistic"]
	eq(ch.excom_problem(k, t), "")
	var before: int = king("east_anglia").opinion_of(t).total
	var ev := []
	check(ch.excommunicate(k, t, w.today, ev).ok)
	near(k.piety, 875.0, 0.01, "圣餐便宜一半")
	check(Church.is_out(t))
	eq(int(king("east_anglia").opinion_of(t).total) - before, -20)
	check(Feudal.has_crime(t, w.today), "关他不算暴政")
	check(ch.excom_problem(k, king("great_army")) != "", "维京人不归教会管")
	t.prestige = 300.0
	check(ch.repent(t, w.today, ev).ok)
	near(t.prestige, 100.0, 0.01)
	check(not Church.is_out(t) and not Feudal.has_crime(t, w.today))
	check(ch.excom_problem(k, t) != "", "十年内不会再被逐出")


## 旧存档里在朝圣路上的人: 到日子回来 (现在的朝圣在 test_activities)
func test_old_pilgrimage() -> void:
	var k := king("wessex")
	k.piety = 0.0
	k.stress = 60.0
	k.peace = 0.0
	k.traits = [Church.OUT]
	k.journey = {"to": "canterbury", "until": w.today + 60}
	check(not w.warfare.can_command(k, w.today, k), "路上不能带兵")
	ch._come_back(k, w.today + 60, [])
	check(k.journey.is_empty())
	near(k.piety, 50.0, 0.01)
	near(k.stress, 45.0, 0.01)
	check(not Church.is_out(k), "朝圣回来, 教会原谅了")


func test_rome_can_kill() -> void:
	var died := 0
	for i in 200:
		var q := w.make_noble("anglo_saxon", false, 30, w.today)
		w._register(q)
		q.journey = {"to": "rome", "until": w.today}
		ch._come_back(q, w.today, [])
		died += 0 if q.alive else 1
	check(died > 0 and died < 30, "200 个人里死在路上 %d 个" % died)


func test_changing_church() -> void:
	var d := king("great_army")
	d.tenet = "ancestors"
	d.traits = [Church.OUT]
	w.faith.change_rite(d, "roman", w.today, [])
	check(not Church.is_out(d), "换了宗教, 原来的教会管不着")
	eq(d.tenet, "ancestors", "哪种宗教都有的信条留着")
	d.tenet = "armed"
	w.faith.change_rite(d, "norse", w.today, [])
	eq(d.tenet, "", "基督教的信条没了")


func test_save() -> void:
	var id := found("wessex", {"gender": "equal"})
	var k := king("wessex")
	ch.set_tenet(k, "legalism")
	k.peace = 12.5
	k.journey = {"to": "rome", "until": w.today + 100}
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	Rites.made.clear()
	var w2 := World.from_save(s)
	eq(w2.church.list, [id])
	eq(Rites.rite_name(id), "测试教派")
	check(w2.ruler("wessex").equal_rite())
	eq(w2.ruler("wessex").tenet, "legalism")
	near(w2.ruler("wessex").peace, 12.5, 0.01)
	eq(int(w2.ruler("wessex").journey.until), w.today + 100)


func test_ai_ten_years() -> void:
	w = World.load_867(13)
	var day := w.start_day
	var n := {}
	for i in 120:
		day += 30
		for e in w.advance(30, day):
			n[e.type] = int(n.get(e.type, 0)) + 1
	check(w.church.list.is_empty(), "电脑不立新教派")
	check(int(n.get("pilgrim", 0)) > 0, "有人去朝圣")
	check(w.living.values().any(func(p: Person) -> bool: return p.tenet != ""), "有人挑了信条")
	for p in w.living.values():
		check(p.peace >= -100.0 and p.peace <= 100.0 and p.piety >= 0.0)
		check(p.journey.is_empty() or p.journey.has("act"), "出门的人都在路上")
