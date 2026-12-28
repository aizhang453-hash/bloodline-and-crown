extends TestCase
## 宗教 (第 13 块第一版, 用户 2026-12-26 说「都按推荐」): 教派、虔诚、改信、传教、逼人改信、受洗、离婚、纳妾。

var w: World
var fa: Faith


func before_each() -> void:
	Cultures.off = true  # 量宗教自己的数字, 不算文化的加成
	w = World.load_867(7, {"wars": "off"})
	fa = w.faith
	fa.rng.seed = 1


func after_each() -> void:
	Cultures.off = false


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func king(rid: String) -> Person:
	return w.ruler(rid)


func woman(age := 22, rite := "norse", culture := "norse") -> Person:
	var q := w.make_noble(culture, true, age, w.today, rite)
	q.traits = []
	w._register(q)
	return q


func test_start_rites() -> void:
	eq(king("wessex").own_rite(), "roman")
	eq(king("ailech").own_rite(), "insular")
	eq(king("gwynedd").own_rite(), "insular")
	eq(king("cornwall").own_rite(), "insular")
	eq(king("great_army").own_rite(), "norse")
	eq(w.by_id.york.rite, "roman", "约克的主人是维京人, 当地人是基督徒")
	eq(w.by_id.dublin.rite, "insular")
	eq(w.by_id.orkney.rite, "norse")
	for p in w.people.values():
		check(Rites.has(p.rite), "%s 有教派" % p.name)
	check(king("wessex").faith() == king("ailech").faith(), "两个教派是一个信仰")


func test_piety_gain() -> void:
	var k := king("wessex")
	k.traits = []
	w.council.off = true
	w.by_id.canterbury.holder = "mercia"  # 先不算圣地
	w._feudal_dirty = true
	near(fa.piety_gain(k).total, k.skill("learning", w.today) * 0.1, 0.001)
	k.traits = ["chaste", "sadistic", "forgiving"]
	near(fa.piety_gain(k).total, k.skill("learning", w.today) * 0.1 + 1.0, 0.001)
	w.by_id.canterbury.holder = "wessex"
	near(fa.piety_gain(k).total, k.skill("learning", w.today) * 0.1 + 2.0, 0.001, "占着坎特伯雷 +1")
	k.traits = ["lustful", "vengeful", "sadistic"]
	k.piety = 0.5
	fa.monthly(w.today, [])
	eq(k.piety, 0.0, "虔诚不会变成负的")
	k.traits = ["chaste"]
	k.piety = 0.0
	fa.monthly(w.today, [])
	check(k.piety > 1.0, "每月涨")


func test_chaplain_helps() -> void:
	var k := king("wessex")
	var before: float = fa.piety_gain(k).total
	var r := w.council.set_task(k, "chaplain", "relations")
	check(r.ok, r.text)
	var q := w.council.member(k, "chaplain")
	near(fa.piety_gain(k).total - before, q.skill("learning", w.today) * 0.05, 0.001)


func test_opinions() -> void:
	var a := king("wessex")
	var b := king("mercia")
	var irish := king("ailech")
	var dane := king("great_army")
	for p in [a, b, irish, dane]:
		p.traits = []
	var ab: int = b.opinion_of(a).total
	var ia: int = irish.opinion_of(a).total
	a.traits = ["compassionate"]
	eq(b.opinion_of(a).total - ab, 10, "同教派的人喜欢美德")
	eq(irish.opinion_of(a).total - ia, 0, "别的教派不管美德")
	a.traits = ["sadistic"]
	eq(irish.opinion_of(a).total - ia, -10, "同信仰的人都讨厌罪过")
	a.traits = []
	var has := func(p: Person, o: Person, v: int) -> bool: return p.opinion_of(o).parts.any(func(x: Array) -> bool: return x[0] == "信仰不同" and x[1] == v)
	check(has.call(a, dane, -30), "基督徒看维京人 -30")
	check(has.call(dane, a, -20), "维京人看基督徒 -20")
	check(not a.opinion_of(irish).parts.any(func(x: Array) -> bool: return x[0] == "信仰不同"), "两个教派不敌对")


func test_adopt() -> void:
	var k := king("dublin")
	k.traits = []
	k.piety = 100.0
	check(not fa.adopt(k, "insular", w.today, []).ok, "虔诚不够")
	k.piety = 260.0
	var girl := woman()
	check(fa.take_concubine(k, girl, w.today, []).ok)
	var kids := w.children_of(k).filter(func(c: Person) -> bool: return c.alive and not c.adult(w.today))
	var ev := []
	var r := fa.adopt(k, "insular", w.today, ev)
	check(r.ok, r.text)
	near(k.piety, 10.0, 0.01)
	eq(k.faith(), "christian")
	check(k.concubines.is_empty() and girl.concubine_of == "", "基督徒不能有妾")
	for c in kids:
		eq(c.own_rite(), "insular", "没成年的孩子跟着改")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "converted" and e.person == k.id))
	check(not fa.adopt(k, "insular", w.today, []).ok, "已经信了")


func test_far_costs_more() -> void:
	eq(fa.reach(king("great_army"), "roman"), Faith.CONVERT, "自己的地里有人信")
	eq(fa.reach(king("wessex"), "insular"), Faith.CONVERT_FAR, "只有挨着的康沃尔信")
	eq(fa.reach(king("orkney"), "roman"), -1.0, "奥克尼附近没有罗马教派")
	king("orkney").piety = 9999.0
	check(not fa.adopt(king("orkney"), "roman", w.today, []).ok)


func test_zealous_stress() -> void:
	var k := king("great_army")
	k.traits = ["zealous"]
	k.stress = 0.0
	k.piety = 300.0
	check(fa.adopt(k, "roman", w.today, []).ok)
	near(k.stress, 50.0, 0.01)


func test_mission() -> void:
	var k := king("wessex")
	var c: Dictionary = w.by_id.berkshire
	check(w.council.task_problem(k, "convert") != "", "都信一样的教, 没地方传")
	c.rite = "norse"
	eq(w.council.best_target(k, "convert"), "berkshire")
	var r := w.council.set_task(k, "chaplain", "convert")
	check(r.ok, r.text)
	near(w.council.monthly_progress("convert", 10), 1.5, 0.001)
	var s: Dictionary = w.council.council_of(k).chaplain
	eq(s.target, "berkshire")
	s.progress = 99.9
	w.player = k.id
	var ev := []
	w.council._work(k, w.council.council_of(k), w.today, ev)
	eq(c.rite, "roman", "传教成了")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "council_done" and e.map))
	w.council._work(k, w.council.council_of(k), w.today, ev)
	eq(s.target, "", "没有地方可传了")


func test_mood_follows_rite() -> void:
	var c: Dictionary = w.by_id.york
	var parts: Array = w.factions.mood_base(c).parts
	check(parts.any(func(x: Array) -> bool: return x[1] == Factions.MOOD_FAITH), "主人跟当地人信仰不同")
	w.people[c.lord].rite = "roman"
	parts = w.factions.mood_base(c).parts
	check(not parts.any(func(x: Array) -> bool: return x[1] == Factions.MOOD_FAITH), "改信以后就没有了")
	w.people[c.lord].rite = "insular"
	check(not w.factions.mood_base(c).parts.any(func(x: Array) -> bool: return x[1] == Factions.MOOD_FAITH), "教派不同不算")


func test_demand() -> void:
	var k := king("wessex")
	var q := w.make_noble("norse", false, 30, w.today)
	w._register(q)
	q.traits = ["cynical"]
	check(w.punish_problem(k, q, "convert") != "", "没关着")
	q.prisoner_of = k.id
	eq(w.punish_problem(k, q, "convert"), "")
	var ok := false
	for i in 20:
		q.decision_used.erase("asked_convert")
		var r := fa.demand(k, q, w.today, [])
		if r.ok:
			ok = true
			break
		eq(q.prisoner_of, k.id, "不肯就接着关")
		check(w.punish_problem(k, q, "convert") != "", "一年只能逼一次")
	check(ok, "愤世的人多试几次总会肯")
	eq(q.own_rite(), "roman")
	eq(q.prisoner_of, "", "放出来了")
	var eng := king("mercia")
	eng.prisoner_of = k.id
	check(w.punish_problem(k, eng, "convert") != "", "信一样的教")


func _war(att: Person, def: Person) -> Dictionary:
	att.prestige = 9999.0
	att.piety = 9999.0
	att.gold = 100.0
	def.gold = 100.0
	var opts := w.warfare.cb_options(att, def).filter(func(o: Dictionary) -> bool: return o.ok)
	check(not opts.is_empty(), "%s 能打 %s" % [att.name, def.name])
	w.warfare.declare(att, opts[0], w.today, [])
	return w.warfare.war_between(att.id, def.id)


func test_baptism() -> void:
	var att := king("great_army")
	var def := king("northumbria")
	var war := _war(att, def)
	var piety := def.piety
	var gold := att.gold
	war.baptize = true
	var ev := []
	w.warfare.end_war(war, "defender", w.today, ev)
	eq(att.own_rite(), "roman", "受洗了")
	near(def.piety - piety, Faith.BAPTISM_PIETY, 0.01)
	near(att.gold, gold, 0.01, "受了洗就不赔钱")
	check(w.warfare.wars.is_empty() and w.warfare.truce_until(att.realm, def.realm) > w.today, "停战")
	check(att.memories.any(func(m: Dictionary) -> bool: return m.who == def.id and m.value == 20), "认了义子")
	check(w.warfare.cb_options(att, def).all(func(o: Dictionary) -> bool: return o.cb not in ["conquest", "holy"]), "都是基督徒, 不能再抢地")


func test_ai_baptism_asks_player() -> void:
	var att := king("great_army")
	var def := king("northumbria")
	var war := _war(att, def)
	check(not fa.can_baptize(att, def), "维京人不能给别人施洗")
	w.player = att.id
	var asked := false
	for i in 200:
		var ev := []
		w.warfare._defended(war, att, def, w.today, ev)
		if ev.any(func(e: Dictionary) -> bool: return e.type == "baptism_ask"):
			asked = true
			break
		if not w.warfare.wars.has(war):
			war = _war(att, def)
	check(asked, "输的是玩家, 先问")
	check(w.warfare.wars.has(war), "没回答以前仗还在")
	eq(att.own_rite(), "norse")


func test_holy_war_costs_piety() -> void:
	var k := king("northumbria")
	var dane := king("great_army")
	k.piety = 10.0
	k.prestige = 500.0
	var holy := func() -> Dictionary: return w.warfare.cb_options(k, dane).filter(func(o: Dictionary) -> bool: return o.cb == "holy")[0]
	var o: Dictionary = holy.call()
	check(not o.ok, "虔诚不够")
	k.piety = 60.0
	o = holy.call()
	check(o.ok, o.why)
	w.warfare.declare(k, o, w.today, [])
	near(k.piety, 20.0, 0.01, "武装朝圣便宜两成: 花 40")
	near(k.prestige, 500.0, 0.01, "不花威望")


func test_divorce_english() -> void:
	var k := king("mercia")
	var s := k.living_spouse()
	check(s != null)
	check(fa.divorce_problem(k, s) != "", "平白不能离")
	s.traits.append("adulterer")
	eq(fa.divorce_problem(k, s), "")
	var allies := w.allies(k.realm)
	var ev := []
	check(fa.divorce(k, s, w.today, ev).ok)
	check(not k.married() and not s.married())
	eq(w.relation(k, s), "前妻")
	eq(w.relation(s, k), "前夫")
	check(Marriage.free_to_marry(w, k) and Marriage.free_to_marry(w, s), "都能再结婚")
	check(allies.has("wessex") and not w.allies(k.realm).has("wessex"), "埃塞尔斯维思是威塞克斯国王的姐妹, 离了同盟就没了")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "divorce"))


func test_divorce_irish_and_norse() -> void:
	var a := king("ailech")
	var wife := a.living_spouse()
	if wife == null:
		wife = woman(25, "insular", "gaelic")
		w.marry(a, wife, w.today, [])
	eq(fa.divorce_problem(a, wife), "", "爱尔兰古法准离")
	var second := woman(25, "insular", "gaelic")
	w.marry(a, second, w.today, [])
	check(a.secondary.has(second.id))
	check(fa.divorce(a, wife, w.today, []).ok)
	eq(a.spouse, second.id, "次妻当了正妻")
	check(a.secondary.is_empty())
	var d := king("orkney")
	var ds := d.living_spouse()
	if ds == null:
		ds = woman()
		w.marry(d, ds, w.today, [])
	d.piety = 50.0
	check(fa.divorce_problem(d, ds) != "")
	d.piety = 120.0
	check(fa.divorce(d, ds, w.today, []).ok)
	near(d.piety, 20.0, 0.01)


func test_concubines() -> void:
	var d := king("orkney")
	eq(Faith.CONCUBINE_AGE, 16)
	check(fa.can_keep(king("wessex")) != "", "基督徒不能纳妾")
	check(fa.concubine_problem(d, woman(15)) != "", "不满 16 岁不行")
	eq(fa.concubine_problem(d, woman(16)), "")
	var tied := woman()
	tied.prisoner_of = d.id
	check(fa.concubine_problem(d, tied) != "", "关着的人不行")
	var girls := []
	for i in 3:
		var g := woman()
		var ev := []
		var r := fa.take_concubine(d, g, w.today, ev)
		check(r.ok, r.text)
		eq(w.relation(d, g), "妾")
		eq(w.relation(g, d), "夫主")
		check(not Marriage.free_to_marry(w, g), "当了妾就不能嫁人")
		girls.append(g)
	check(fa.concubine_problem(d, woman()) != "", "最多三个")
	var kid := w._new_child(d, girls[0], w.today)
	check(kid.has_trait("concubine_child") and kid.can_inherit(), "妾生的能继承")
	eq(kid.house, d.house)
	eq(kid.own_rite(), "norse")
	check(fa.let_go(d, girls[0], w.today).ok)
	eq(d.concubines.size(), 2)
	check(Marriage.free_to_marry(w, girls[0]))
	w.kill(d, w.today, [])
	eq(girls[1].concubine_of, "", "他死了她就自由了")


func test_she_can_refuse() -> void:
	var d := king("orkney")
	var g := woman()
	g.remember(d.id, "测试", -80, w.today + 9999)
	check(fa.concubine_acceptance(d, g).total <= 0)
	check(not fa.take_concubine(d, g, w.today, []).ok, "不肯就是不肯")
	var nun := woman(22, "roman", "anglo_saxon")
	check(fa.concubine_acceptance(d, nun).total <= 0, "基督徒不肯")


func test_concubine_can_conceive() -> void:
	var d := king("orkney")
	d.birth_day = w.today - 30 * GameDate.YEAR_DAYS
	var g := woman()
	check(fa.take_concubine(d, g, w.today, []).ok)
	for i in 600:
		w._try_conceive(g, w.today)
		if not g.pregnant.is_empty():
			break
	eq(g.pregnant.get("father", ""), d.id)
	var ev := []
	w._give_birth(g, w.today, ev)
	var kid: Person = w.people[ev[0].children[0]]
	eq(kid.father, d.id)
	check(not kid.has_trait("bastard"), "不是私生子")


func test_wife_dislikes_concubines() -> void:
	var d := king("orkney")
	var wife := d.living_spouse()
	if wife == null:
		wife = woman()
		w.marry(d, wife, w.today, [])
	wife.rite = "insular"
	var before: int = wife.opinion_of(d).total
	check(fa.take_concubine(d, woman(), w.today, []).ok)
	eq(int(wife.opinion_of(d).total) - before, Faith.CONCUBINE_WIFE)


func test_child_rite() -> void:
	var d := king("dublin")
	var irish := woman(22, "insular", "gaelic")
	eq(w._new_child(d, irish, w.today).own_rite(), "norse", "跟父亲")
	irish.matrilineal = true
	eq(w._new_child(d, irish, w.today).own_rite(), "insular", "随母婚跟母亲")


func test_save() -> void:
	var d := king("orkney")
	var g := woman()
	fa.take_concubine(d, g, w.today, [])
	d.piety = 77.5
	king("wessex").rite = "insular"
	w.by_id.york.rite = "norse"
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var d2 := w2.ruler("orkney")
	eq(d2.concubines, [g.id])
	eq(w2.people[g.id].concubine_of, d.id)
	near(d2.piety, 77.5, 0.01)
	eq(w2.ruler("wessex").own_rite(), "insular")
	eq(w2.by_id.york.rite, "norse")
	eq(w2.faith.rng.state, w.faith.rng.state)


func test_old_save() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.erase("faith")
	for c in s.counties:
		c.resize(8)
	for p in s.people:
		p.erase("rite")
		p.erase("piety")
	var w2 := World.from_save(s)
	eq(w2.ruler("great_army").own_rite(), "norse", "旧存档照文化补上")
	eq(w2.by_id.york.rite, "roman")


func test_ten_years() -> void:
	w = World.load_867(11)
	var day := w.start_day
	for i in 120:
		day += 30
		w.advance(30, day)
	for p in w.living.values():
		check(p.piety >= 0.0 and Rites.has(p.rite))
		check(p.concubines.size() <= Faith.CONCUBINES, "最多三个妾")
		if not p.concubines.is_empty():
			eq(p.faith(), "norse")
		for id in p.concubines:
			var g: Person = w.people[id]
			check(g.alive and g.concubine_of == p.id and not g.married() and g.age(day) >= 16, "两边对得上")
		if p.concubine_of != "":
			check(w.people[p.concubine_of].concubines.has(p.id), "两边对得上")
