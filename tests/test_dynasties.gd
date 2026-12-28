extends TestCase
## 王朝、名望、声势、传承、家长和王朝长、自立门户、恩怨 (第 16 块 v1.11)。

var w: World
var dy: Dynasties
var k: Person     # 威塞克斯国王 (塞尔迪克家族的家长)
var a: Person     # 艾莱赫国王 (北乌伊尼尔)
var mide: Person  # 米斯国王 (科尔曼)


func before_each() -> void:
	Cultures.off = true  # 量传承自己的数字
	Lifestyle.off = true
	w = World.load_867(7, {"wars": "off"})
	dy = w.dynasties
	dy.rng.seed = 5
	Dynasties.now = dy
	k = w.ruler("wessex")
	a = w.ruler("ailech")
	mide = w.ruler("mide")


func after_each() -> void:
	Dynasties.off = false
	Cultures.off = false
	Lifestyle.off = false


func near(x: float, y: float, gap: float, what := "") -> void:
	check(absf(x - y) <= gap, "%.3f 应该是 %.3f %s" % [x, y, what])


## 让 p 当王朝长, 手里有 n 名望
func rich(p: Person, n := 5000.0) -> String:
	var d := dy.dyn_of(p.house)
	w.houses[p.house].head = p.id
	dy.all[d].head = p.id
	dy.all[d].renown = n
	return d


func kid_of(p: Person, day := -1) -> Person:
	return w._new_child(p, p.living_spouse() if p.living_spouse() != null else w.living.values().filter(func(q: Person) -> bool: return q.female and q.adult(w.today))[0], day if day >= 0 else w.today, 0)


# ---- 开局 ----

func test_ui_neill() -> void:
	for h in ["cenel_neogain", "clann_cholmain", "brega"]:
		eq(dy.dyn_of(h), "ui_neill", h)
	eq(dy.houses_of("ui_neill").size(), 3)
	eq(dy.dyn_name("ui_neill"), "乌伊尼尔王朝")
	eq(dy.dyn_name("cerdicing"), "塞尔迪克王朝")
	check(dy.same("brega", "cenel_neogain") and not dy.same("brega", "cerdicing") and not dy.same("", ""))
	eq(dy.houses_of("cerdicing"), ["cerdicing"])


func test_start_levels() -> void:
	eq(dy.level("cerdicing"), 3, "老王族小有名气")
	eq(dy.level("burgred"), 2)
	eq(dy.level(w.people.wulfhere_wiltshire.house), 1, "封臣")
	eq(dy.renown("cerdicing"), 0.0, "手里从 0 开始攒")
	eq(dy.level("没有的"), 0)


func test_levels() -> void:
	for i in Dynasties.LEVELS.size():
		eq(Dynasties.level_at(Dynasties.LEVELS[i]), i)
		if i > 0:
			eq(Dynasties.level_at(Dynasties.LEVELS[i] - 1), i - 1)
	eq(Dynasties.LEVELS.size(), Dynasties.LEVEL_NAMES.size())


func test_heads() -> void:
	eq(dy.house_head("cerdicing"), k)
	eq(dy.dynasty_head("cerdicing"), k)
	eq(dy.house_head("clann_cholmain"), mide)
	check(dy.dynasty_head("ui_neill") in [a, mide], "最强的家长")
	check(dy.is_dynasty_head(k) and not dy.is_dynasty_head(w.people.alfred))


# ---- 名望 ----

func test_gain() -> void:
	near(dy.title_gain(k), 1.0, 0.001, "国王")
	eq(dy.title_gain(w.people.alfred), 0.0 if not w.is_landed(w.people.alfred) else dy.title_gain(w.people.alfred))
	var g := dy.gain_parts("cerdicing")
	check(g.total > 1.0 and g.total < 4.0, str(g))
	near(float(dy._gain.cerdicing), g.total, 0.001, "每月算的跟写给人看的一样")
	check(g.parts.any(func(x: Array) -> bool: return String(x[0]).ends_with("的婚事")), "埃塞尔斯维斯嫁给了麦西亚国王: " + str(g.parts))


func test_same_dynasty_liege() -> void:
	var b := w.people.alfred as Person
	w.grant_county(k, w.lands_of(k)[-1], b, w.today, [])
	check(w.is_landed(b))
	eq(dy.title_gain(b), 0.0, "国王是同一个王朝的, 封臣不算")
	var v: Person = w.people.wulfhere_wiltshire
	near(dy.title_gain(v), 0.25, 0.001)


func test_monthly() -> void:
	var before := dy.fame("cerdicing")
	var ev := []
	w.today += 31
	dy.monthly(w.today, ev)
	check(dy.fame("cerdicing") > before + 1.0)
	near(dy.renown("cerdicing"), dy.fame("cerdicing") - before, 0.001)
	dy.all.cerdicing.fame = 3999.9
	w.player = k.id
	dy.monthly(w.today, ev)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "house_news" and e.text.contains("名声不错")), str(ev))


func test_head_prestige() -> void:
	var parts := dy.head_prestige(k)
	eq(parts.size(), 2)
	check(parts[0][1] > parts[1][1] and parts[1][1] > 0.0)
	eq(dy.head_prestige(w.people.alfred), [])
	check(w.prestige_gain(k).parts.any(func(x: Array) -> bool: return x[0] == "家长"))


# ---- 传承 ----

func test_every_effect_is_used() -> void:
	var src := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "dynasties.gd":
			src += FileAccess.get_file_as_string("res://scripts/" + f)
	src += FileAccess.get_file_as_string("res://scripts/dynasties.gd").get_slice("# ---- 开局 ----", 1)
	for t in Dynasties.TRACKS:
		eq(Dynasties.TRACKS[t].perks.size(), Dynasties.STEPS)
		for p in Dynasties.TRACKS[t].perks:
			for m in p[2]:
				check(Traits.SKILLS.has(m) or src.contains("\"%s\"" % m) or m.begins_with("xp_") or m.contains("_blood"), "%s 的 %s 没有用上" % [p[0], m])


func test_words() -> void:
	for t in Dynasties.TRACKS:
		for p in Dynasties.TRACKS[t].perks:
			for bad in ["·", "——", "→", "三代", "史料", "随机"]:
				check(not (p[0] + p[1]).contains(bad), p[1])


func test_learn() -> void:
	var d := rich(k, 1000.0)
	eq(dy.next_cost(d), 250.0)
	check(not dy.learn(w.people.alfred, "war").ok, "要王朝长来定")
	var before := k.skill("prowess", w.today)
	check(dy.learn(k, "war").ok)
	eq(dy.renown(d), 750.0)
	eq(dy.next_cost(d), 750.0, "第二样贵 500")
	eq(k.skill("prowess", w.today), before + 2, "武力 +2")
	eq(w.people.alfred.mod("knight_power"), 0.15, "全王朝都有")
	eq(w.ruler("mercia").mod("knight_power"), 0.0, "别家没有")
	check(dy.learn(k, "war").ok)
	eq(dy.learn_problem(k, "war"), "名望不够 (有 0, 要 1250)")
	near(k.mod("cb_cut"), 0.2, 0.001)
	Dynasties.off = true
	w.lifestyle.refresh(k)
	eq(k.mod("cb_cut"), 0.0)


func test_look() -> void:
	var d := rich(k, 99999.0)
	for i in 3:
		check(dy.learn(k, "blood").ok)
	var r := dy.learn(k, "blood")
	check(not r.ok and r.get("pick", false), "要先挑")
	check(dy.learn(k, "blood", "physique_good_1").ok)
	eq(dy.all[d].look, "physique_good_1")
	var n := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var luck := dy.blood_luck(w.people.alfred)
	for i in 4000:
		if Traits.inherit_congenital(rng, null, null, luck).has("physique_good_1"):
			n += 1
	near(n / 4000.0, 0.05 + 0.95 * 0.04 * 1.3, 0.015, "5% 加上平常的")


func test_blood() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var dad := Person.new()
	var mum := Person.new()
	dad.traits = ["intellect_good_1", "beauty_bad_1"]
	mum.traits = ["intellect_good_1"]
	var luck := {"good": 1.3, "bad": 0.7, "better": 0.3, "look": "", "look_chance": 0.0}
	var n := {"base_good": 0, "base_bad": 0, "good": 0, "bad": 0, "up": 0}
	for i in 5000:
		var x := Traits.inherit_congenital(rng, dad, mum)
		var y := Traits.inherit_congenital(rng, dad, mum, luck)
		n.base_good += int(x.has("intellect_good_1"))
		n.base_bad += int(x.has("beauty_bad_1"))
		n.good += int(y.has("intellect_good_1") or y.has("intellect_good_2"))
		n.up += int(y.has("intellect_good_2"))
		n.bad += int(y.has("beauty_bad_1"))
	near(n.good / float(n.base_good), 1.3, 0.12, "好特点")
	near(n.bad / float(n.base_bad), 0.7, 0.12, "坏特点")
	near(n.up / float(n.good), 0.3, 0.05, "更上一档")


func test_long_life() -> void:
	var d := rich(k, 99999.0)
	k.birth_day = w.today - 60 * GameDate.YEAR_DAYS
	k.traits = []
	var before := k.health(w.today)
	dy.all[d].look = "giant"
	dy.all[d].legacies = {"blood": 5}
	dy._refresh(d)
	w.lifestyle.refresh(k)
	near(k.health(w.today) - before, (20.0 * 20.0 - 15.0 * 15.0) / 400.0, 0.02, "老得晚 5 年")


func test_kin_track() -> void:
	var d := rich(k, 99999.0)
	k.birth_day = w.today - 60 * GameDate.YEAR_DAYS
	k.traits = []
	var before := k.skill("prowess", w.today)
	var alf: Person = w.people.alfred
	var op: int = alf.opinion_of(k).total
	dy.all[d].legacies = {"kin": 5}
	dy._refresh(d)
	w.lifestyle.refresh(k)
	w.lifestyle.refresh(alf)
	eq(k.skill("prowess", w.today), before + 4, "武力不因为老下降")
	check(alf.opinion_of(k).total >= op + 15, "弟弟: 近亲 +10, 同王朝 +5")
	var sum := 0
	for s in Traits.SKILLS:
		sum += int(alf.base_skills.get(s, 0))
	alf.birth_day = w.today - 35 * GameDate.YEAR_DAYS - 3
	dy._birthday(alf, w.today)
	var after := 0
	for s in Traits.SKILLS:
		after += int(alf.base_skills.get(s, 0))
	eq(after, sum + 1, "35 岁那年一样本事 +1")
	dy._birthday(alf, w.today + 31)
	var again := 0
	for s in Traits.SKILLS:
		again += int(alf.base_skills.get(s, 0))
	eq(again, after, "一年只涨一次")


func test_luck() -> void:
	var d := rich(k, 99999.0)
	dy.all[d].legacies = {"guile": 5}
	dy._refresh(d)
	var t: Person = w.people.alfred
	w.lifestyle.refresh(t)
	near(t.mod("luck"), 0.77, 0.001)
	var foe := w.ruler("mercia")
	var saved := false
	for i in 60:
		var s := {"id": 9000 + i, "kind": "murder", "owner": foe.id, "target": t.id, "start": w.today, "agents": [], "progress": 0.0, "advantages": 12, "breaches": 0, "revealed": false}
		w.intrigue.schemes[s.id] = s
		var r := w.intrigue.execute(s, w.today, [])
		if String(r.text).contains("命硬"):
			saved = true
			check(t.alive)
			check(dy.spared.has(t.id), "一辈子一次")
			break
		if not t.alive:
			break
	check(saved or not t.alive)


func test_ai_learns() -> void:
	var d := dy.dyn_of("mercia")
	d = dy.dyn_of(w.ruler("mercia").house)
	dy.all[d].renown = 260.0
	dy._ai_learn(d, w.today, [])
	eq(dy.total_learned(d), 1)
	var t: String = dy.all[d].legacies.keys()[0]
	dy.all[d].renown = 2100.0
	dy._ai_learn(d, w.today, [])
	eq(dy.learned(d, t), 2, "接着学进度最多的那条")
	w.player = w.ruler("mercia").id
	dy._ai_learn(d, w.today, [])
	eq(dy.total_learned(d), 2, "玩家自己挑")


# ---- 孩子、说亲 ----

func test_birth() -> void:
	var kid := kid_of(w.people.alfred)
	eq(kid.house, "cerdicing")
	eq(kid.prestige, 75.0, "小有名气: 一出生 75 威望")
	check(k.hooks.has(kid.id) and not k.hooks[kid.id].strong, "欠家长一个弱把柄")
	var d := rich(k, 300.0)
	dy.learn(k, "lore")
	check(kid_of(k).mods.has("court_liked"), "新生的孩子也有传承")
	eq(d, "cerdicing")


func test_match() -> void:
	var small: Person = w.people.wulfhere_wiltshire
	var parts := dy.match_parts(k, small)
	check(parts.any(func(x: Array) -> bool: return x[0] == "你家的声势比他家高" and x[1] == 10), str(parts))
	check(dy.match_parts(small, k).any(func(x: Array) -> bool: return x[1] == -10))
	eq(dy.match_parts(a, mide), [], "同一个王朝不比")
	check(dy.match_parts(k, w.ruler("mercia")).any(func(x: Array) -> bool: return x[0] == "两家客气" and x[1] == 25))
	eq(dy.marry_prestige("cerdicing"), 50.0)
	eq(dy.marry_prestige("没有的"), 0.0)


# ---- 王朝长办事 ----

func test_disinherit() -> void:
	var d := rich(k, 500.0)
	k.prestige = 500.0
	k.traits.erase("compassionate")
	k.traits.erase("forgiving")
	var alf: Person = w.people.alfred
	eq(w.heir("wessex", w.today), alf, "长者继承: 弟弟是继承人")
	eq(dy.cost_of("disinherit", alf), [150, 75], "继承人贵一些")
	var r := dy.act(k, alf, "disinherit", w.today, [])
	check(r.ok, r.text)
	eq(dy.renown(d), 350.0)
	eq(k.prestige, 425.0)
	check(not alf.can_inherit())
	check(w.heir("wessex", w.today) != alf)
	check(alf.opinion_of(k).total < 0, "恨他")
	check(not dy.act(k, alf, "disinherit", w.today, []).ok)
	check(dy.act(k, alf, "restore", w.today, []).ok)
	eq(w.heir("wessex", w.today), alf)
	eq(dy.renown(d), 275.0)
	check(not alf.memories.any(func(m: Dictionary) -> bool: return m.text.contains("剥夺")))


func test_bastard_is_free() -> void:
	rich(k, 0.0)
	k.prestige = 0.0
	var kid := kid_of(k)
	kid.traits.append("bastard")
	eq(dy.cost_of("disinherit", kid), [0, 0])
	check(dy.act(k, kid, "disinherit", w.today, []).ok)


func test_denounce() -> void:
	rich(k, 500.0)
	k.prestige = 500.0
	var alf: Person = w.people.alfred
	check(dy.act(k, alf, "denounce", w.today, []).ok)
	check(alf.has_trait("denounced"))
	check(Feudal.has_crime(alf, w.today), "关他不算暴政")
	check(dy.act(k, alf, "forgive", w.today, []).ok)
	check(not alf.has_trait("denounced") and not Feudal.has_crime(alf, w.today))


func test_claim() -> void:
	rich(a, 200.0)
	eq(dy.claim_on(mide), "realm:mide")
	check(dy.act(a, mide, "claim", w.today, []).ok)
	check(a.claims.has("realm:mide"))
	eq(dy.act_problem(a, mide, "claim"), "你已经有宣称了")
	check(w.warfare.cb_options(a, mide).any(func(o: Dictionary) -> bool: return o.cb == "claim"), "能拿它宣战")
	check(not dy.act(a, k, "claim", w.today, []).ok, "不是一个王朝")


func test_stop_war() -> void:
	rich(a, 200.0)
	var fl: Person = w.people.values().filter(func(p: Person) -> bool: return p.house == "brega" and w.is_landed(p))[0]
	var war := {"id": 777, "cb": "claim", "attacker": mide.id, "defender": a.id, "attackers": [mide.id], "defenders": [a.id], "target": "", "targets": [], "claimant": "", "label": "", "start": w.today, "battle": 0.0, "tick": 0.0, "months": 0}
	w.warfare.wars.append(war)
	check(dy.act_problem(a, mide, "stop") != "", "自己在打的不能叫停")
	war.defender = fl.id
	war.defenders = [fl.id]
	var r := dy.act(a, mide, "stop", w.today, [])
	check(r.ok, r.text)
	check(w.warfare.wars.is_empty())
	eq(dy.renown("ui_neill"), 125.0)


func test_call_kin() -> void:
	rich(a, 100.0)
	w.warfare.truces.clear()
	var foe := w.ruler("ulaid")
	var war := {"id": 778, "cb": "claim", "attacker": foe.id, "defender": a.id, "attackers": [foe.id], "defenders": [a.id], "target": "", "targets": [], "claimant": "", "label": "", "start": w.today, "battle": 0.0, "tick": 0.0, "months": 0}
	w.warfare.wars.append(war)
	var list := dy.callable(a, war)
	if not w.allies("ailech").has("mide"):
		check(list.any(func(x: Array) -> bool: return x[0] == mide and x[1] == 75), str(list))
	mide.remember(a.id, "测试", 100, w.today + 999)
	mide.gold = 10.0
	var r := dy.call_kin(a, war, mide, 75)
	check(r.ok, r.text)
	eq(dy.renown("ui_neill"), 25.0)
	eq(w.warfare.side(war, mide.id), -1)
	check(not dy.call_kin(a, war, mide, 75).ok, "名望不够")


# ---- 自立门户、继承 ----

func test_branch() -> void:
	var r := w.ruler("gwynedd")
	var c: Person = w.people.cadell
	check(dy.branch_problem(c) != "")
	eq(dy.branch_problem(r), "你就是家长")
	c.birth_day = w.today - 30 * GameDate.YEAR_DAYS
	check(w.grant_county(r, w.lands_of(r)[-1], c, w.today, []).ok)
	var kid := kid_of(c)
	eq(dy.branch_problem(c), "长辈%s还在" % r.name)
	for old in Marriage.ancestors(w, c):
		if w.people.has(old) and w.people[old].alive and old != c.id:
			w.people[old].alive = false
			w.living.erase(old)
	w._house_dirty = true
	w.houses.merfyn.head = "anarawd"
	eq(dy.branch_problem(c), "")
	var before := c.prestige
	var ev := []
	var out := dy.branch(c, w.today, ev)
	check(out.ok, out.text)
	eq(w.house_name(c.house), "迪内弗尔家族", "照史料")
	eq(kid.house, c.house, "孩子跟着去")
	eq(dy.dyn_of(c.house), "merfyn", "还是一个王朝")
	eq(dy.house_head(c.house), c)
	eq(c.prestige, before + 90.0)
	eq(ev[-1].type, "branch")
	check(dy.members("merfyn").has(c) and dy.members("merfyn").has(w.people.anarawd))


func test_other_house_inherits() -> void:
	for p in w.house_members("clann_cholmain").duplicate():
		if p != mide:
			p.clergy = true
	var heir := w.heir("mide", w.today)
	check(heir != null and heir.house in ["cenel_neogain", "brega"], "自己家没人了, 同王朝别的家族接")
	Dynasties.off = true
	eq(w.heir("mide", w.today), null)


func test_head_dies() -> void:
	var ev := []
	w.kill(k, w.today, ev)
	var now := w.ruler("wessex")
	eq(dy.house_head("cerdicing"), now, "接班的人当家长")
	eq(dy.dynasty_head("cerdicing"), now)


func test_head_legitimizes() -> void:
	var kid := kid_of(w.people.alfred)
	kid.traits.append("bastard")
	k.prestige = 500.0
	eq(w.love.legit_problem(k, kid), "")


# ---- 恩怨 ----

func test_start_ties() -> void:
	eq(dy.tie_level("lodbrok", "aella"), -3, "死仇")
	eq(dy.tie_level("aella", "lodbrok"), -3)
	eq(dy.tie_level("cerdicing", "burgred"), 1)
	eq(dy.tie_level("cerdicing", "aella"), 0)
	var ella := w.ruler("northumbria")
	var ivar := w.ruler("great_army")
	check(ella.opinion_of(ivar).parts.any(func(x: Array) -> bool: return x[0] == "两家死仇" and x[1] == -30))


func test_bump() -> void:
	var foe := w.ruler("strathclyde")
	for i in 2:
		dy.bad(k, foe, "测试")
	eq(dy.tie_level(k.house, foe.house), 0)
	dy.bad(k, foe, "测试")
	eq(dy.tie_level(k.house, foe.house), -1, "满 100 走一级")
	near(dy.ties[Dynasties._key(k.house, foe.house)].xp, -20.0, 0.01, "多的留着")
	for i in 20:
		dy.bad(k, foe, "测试")
	eq(dy.tie_level(k.house, foe.house), -3, "最多死仇")
	check(dy.ties[Dynasties._key(k.house, foe.house)].log.size() <= Dynasties.TIE_LOG)
	for i in 40:
		dy.good(foe, k, "测试", true)
	eq(dy.tie_level(k.house, foe.house), 3)
	dy.ties[Dynasties._key(k.house, foe.house)].day = w.today - 51 * GameDate.YEAR_DAYS
	dy._cool(w.today)
	eq(dy.tie_level(k.house, foe.house), 2, "五十年没事, 往平淡走一级")


func test_who_counts() -> void:
	var n := dy.ties.size()
	dy.bad(k, w.people.alfred, "一家人")
	var poor := w.make_noble("anglo_saxon", false, 30, w.today, "")
	dy.bad(k, poor, "没有领地的家族")
	eq(dy.ties.size(), n)


func test_deeds() -> void:
	var foe := w.ruler("strathclyde")
	foe.prisoner_of = k.id
	w.release(k, foe, w.today)
	near(dy.ties[Dynasties._key(k.house, foe.house)].xp, 40.0, 0.01, "放了人")
	k.gold = 500.0
	w.gift(k, foe, w.today)
	near(dy.ties[Dynasties._key(k.house, foe.house)].xp, 80.0, 0.01, "两边家长送礼")
	w.gift(k, foe, w.today)
	near(dy.ties[Dynasties._key(k.house, foe.house)].xp, 80.0, 0.01, "接着送不算")
	foe.prisoner_of = k.id
	w.execute(k, foe, w.today, [])
	near(dy.ties[Dynasties._key(k.house, foe.house)].xp, 40.0, 0.01, "处死")


func test_tie_effects() -> void:
	var ella := w.ruler("northumbria")
	var ivar := w.ruler("great_army")
	var s := {"id": 1, "kind": "murder", "owner": ivar.id, "target": ella.id, "start": w.today, "agents": [], "progress": 0.0, "advantages": 5, "breaches": 0, "revealed": false}
	check(w.intrigue.success(s).parts.any(func(x: Array) -> bool: return x[0] == "两家有仇"))
	check(not w.intrigue.success({"id": 1, "kind": "murder", "owner": k.id, "target": ella.id, "start": w.today, "agents": [], "progress": 0.0, "advantages": 5, "breaches": 0, "revealed": false}).parts.any(func(x: Array) -> bool: return x[0] == "两家有仇"))
	var o := w.warfare._opt(ivar, ella, "conquest", "york", ["york"], "", 100.0, "")
	near(o.cost, 100.0 * (1.0 - ivar.mod("cb_cut")) * 0.85, 1.0, "死仇宣战便宜")


# ---- 存档、关掉 ----

func test_save() -> void:
	rich(k, 5000.0)
	dy.learn(k, "war")
	dy.learn(k, "kin")
	dy.bad(k, w.ruler("strathclyde"), "测试")
	dy.spared["alfred"] = true
	var text := JSON.stringify(w.to_save())
	var w2 := World.from_save(JSON.parse_string(text))
	var d2 := w2.dynasties
	eq(d2.learned("cerdicing", "war"), 1)
	near(d2.renown("cerdicing"), dy.renown("cerdicing"), 0.01)
	eq(d2.ties.size(), dy.ties.size())
	eq(d2.tie_level("lodbrok", "aella"), -3)
	check(d2.spared.has("alfred"))
	eq(w2.people.alfred.mod("knight_power"), 0.15)
	eq(d2.house_head("cerdicing").id, k.id)
	eq(d2.houses_of("ui_neill").size(), 3)


func test_old_save() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.erase("dynasties")
	for h in s.houses:
		s.houses[h].erase("dynasty")
		s.houses[h].erase("head")
	var w2 := World.from_save(s)
	eq(w2.dynasties.house_head("cerdicing").id, k.id)
	eq(w2.dynasties.dyn_of("brega"), "ui_neill")
	check(w2.dynasties.level("cerdicing") >= 3)


func test_years() -> void:
	var day := w.today
	for i in 36:
		day += 30
		w.advance(30, day)
	for h in dy._known:
		var p := dy.house_head(h)
		check(p == null or (p.alive and p.house == h), h)
	for d in dy.all:
		check(dy.renown(d) >= 0.0 and dy.fame(d) >= dy.renown(d), d)
	check(dy.renown("cerdicing") > 20.0)
