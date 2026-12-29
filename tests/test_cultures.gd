extends TestCase
## 文化: 精神、传统、发明、文化首领、接纳度、推广、改文化、合成、学话、刺瞎和阉割看传统 (第 14 块 v1.10)。

var w: World
var cu: Cultures
var k: Person     # 威塞克斯国王
var m: Person     # 麦西亚国王 (盎格鲁-撒克逊的文化首领)


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	cu = w.cultures
	cu.rng.seed = 3
	k = w.ruler("wessex")
	m = w.ruler("mercia")
	m.prestige = 2000.0


func near(a: float, b: float, gap: float, what := "") -> void:
	check(absf(a - b) <= gap, "%.3f 应该是 %.3f %s" % [a, b, what])


func test_start() -> void:
	eq(cu.all.size(), 8, "八族 (丹麦法区人以后才有)")
	for c in w.counties:
		check(cu.all.has(c.folk), c.folk)
	eq(w.by_id.york.folk, "anglo_saxon", "约克的百姓是盎格鲁-撒克逊人")
	eq(w.by_id.dublin.folk, "gaelic")
	eq(w.by_id.fife.folk, "pictish", "苏格兰东部是皮克特人")
	eq(w.by_id.scone.folk, "gaelic", "王廷是盖尔人")
	for id in cu.all:
		check(cu.all[id].traditions.size() <= cu.slots(id))
		check(cu.all[id].focus != "", id + " 开局在学东西")
		for t in cu.all[id].traditions:
			check(Cultures._allowed(Cultures.TRADITIONS[t], cu.all[id].heritage), "%s 的 %s" % [id, t])
	check(cu.knows("anglo_saxon", "coinage"), "英格兰会铸币")
	check(not cu.knows("gaelic", "coinage"))
	check(cu.knows("norse", "longship") and not cu.knows("anglo_saxon", "longship"), "长船只有北边的人会")


func test_head() -> void:
	eq(cu.head_of("anglo_saxon"), m, "地最多")
	eq(cu.head_of("cornish"), w.ruler("cornwall") if w.realms.has("cornwall") else cu.head_of("cornish"))
	m.culture = "norse"
	check(cu.head_of("anglo_saxon") != m, "自己不是这一族的不算")


func test_gifts_to_people() -> void:
	w.lifestyle.refresh(k)
	check(k.mod("xp") >= 0.1, "精神「重文书」")
	near(k.mod("council_fame"), 0.04, 0.001, "贤人会议")
	check(k.life_skills.prowess.any(func(x: Array) -> bool: return x[0].contains("亲兵队")), "亲兵队的武力写清楚哪来的")
	Cultures.off = true
	w.lifestyle.refresh(k)
	eq(k.mod("council_fame"), 0.0)
	Cultures.off = false


func test_every_effect_is_used() -> void:
	var src := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "cultures.gd":
			src += FileAccess.get_file_as_string("res://scripts/" + f)
	var icons := FileAccess.get_file_as_string("res://scripts/icons.gd")
	var land := ["garrison", "levy", "prosper", "size", "control", "food", "mood", "adv", "tax", "refill", "sail", "siege"]
	for t in [Cultures.ETHOS, Cultures.TRADITIONS, Cultures.INVENTIONS]:
		for id in t:
			var x: Dictionary = t[id]
			check(x.desc != "" and not x.desc.contains("·"), id)
			if x.has("icon"):
				check(Icons.NAMES.has(x.icon) or icons.contains("\"%s\"" % x.icon), "%s 没有图标 %s" % [id, x.icon])
			for key in x.get("mods", {}):
				check(Traits.SKILLS.has(key) or src.contains("\"%s\"" % key), "%s 的 %s 没有地方用" % [id, key])
			for part in ["land", "coast", "hill"]:
				for key in x.get(part, {}):
					check(land.has(key), "%s 的 %s 没有地方用" % [id, key])
			for g in x.get("makes", {}):
				check(Trade.GOODS.has(g), g)
			for d in x.get("unlock", []):
				check(Land.DISTRICTS.has(d), d)
	for d in Land.DISTRICTS:
		check(Cultures.unlocks(d, 3) != "" and Cultures.unlocks(d, 4) != "" and Cultures.unlocks(d, 5) != "", d + " 三级至五级都有发明")


func test_gifts_to_land() -> void:
	var c: Dictionary = w.by_id.cashel
	var before: float = w.land.food(c)[0]
	var wool: float = w.trade.makes(c).wool
	cu.all.gaelic.traditions.erase("herding")
	cu._refresh("gaelic")
	near(before - w.land.food(c)[0], 10.0, 0.01, "放牧多 10 粮食")
	near(wool / w.trade.makes(c).wool, 1.2, 0.001, "羊毛多两成")


func test_learning() -> void:
	var x: Dictionary = cu.all.anglo_saxon
	check(not cu.set_focus(k, "anglo_saxon", "mail").ok, "不是首领不能挑")
	check(cu.set_focus(m, "anglo_saxon", "mail").ok)
	check(not cu.set_focus(m, "anglo_saxon", "windmill").ok, "还没到盛期")
	check(not cu.set_focus(m, "norse", "mail").ok, "别人的文化管不着")
	var focus: float = cu.learn_rate("anglo_saxon", "mail").total
	var slow: float = cu.learn_rate("anglo_saxon", "horseshoe").total
	check(focus > slow * 10.0, "专心学快得多: %.3f %.3f" % [focus, slow])
	x.progress["mail"] = 99.9
	var events := []
	cu._learn("anglo_saxon", w.today, events)
	check(cu.knows("anglo_saxon", "mail"))
	eq(events[0].type, "culture_news")
	has_text(events[0].text, "锁子甲")
	w.lifestyle.refresh(k)
	check(k.mod("reg_tough") >= 0.05, "学会了马上有好处")


func test_player_head_must_choose() -> void:
	w.player = m.id
	cu.all.anglo_saxon.focus = ""
	cu._learn("anglo_saxon", w.today, [])
	eq(cu.all.anglo_saxon.focus, "", "玩家当首领, 等他自己挑")
	w.player = k.id
	cu._learn("anglo_saxon", w.today, [])
	check(cu.all.anglo_saxon.focus != "", "电脑当首领自己挑")


func test_spread() -> void:
	cu.accept[Cultures.key("anglo_saxon", "welsh")] = 80.0
	cu.all.welsh.known.append("rotation")
	cu.all.cornish.known = []
	cu._pick_spread("anglo_saxon")
	eq(cu.all.anglo_saxon.spread.get("inv", ""), "chronicle" if cu.knows("welsh", "chronicle") else "rotation", "从处得最好的邻居传来")
	eq(cu.all.anglo_saxon.spread.from, "welsh")
	check(cu.learn_rate("anglo_saxon", "rotation").parts[0][0].contains("威尔士"))


func test_era() -> void:
	var x: Dictionary = cu.all.anglo_saxon
	x.known = Cultures.INVENTIONS.keys().filter(func(i: String) -> bool: return Cultures.INVENTIONS[i].era == 1)
	cu._learn("anglo_saxon", GameDate.to_day(1049, 1, 1), [])
	eq(int(x.era), 1, "年份没到")
	var slots := cu.slots("anglo_saxon")
	cu._learn("anglo_saxon", GameDate.to_day(1050, 1, 1), [])
	eq(int(x.era), 2, "1050 年进盛期")
	eq(cu.slots("anglo_saxon"), slots + 1, "多一条传统")
	check(cu.learnable("anglo_saxon").has("windmill"))


func test_levels_need_inventions() -> void:
	var c: Dictionary = w.by_id.berkshire
	c.lord = k.id
	k.gold = 5000.0
	c.places[0].size = 950.0
	c.places[0].districts[0].lv = 2
	eq(cu.max_level(c, "village"), 2)
	var opt := func() -> Dictionary: return w.land.options(k, c, 0).filter(func(o: Dictionary) -> bool: return o.what == "district" and o.id == "village")[0]
	has_text(opt.call().why, "重犁")
	cu.all.anglo_saxon.known.append("plough")
	eq(cu.max_level(c, "village"), 3)
	eq(opt.call().why, "", "学会重犁, 村庄能到三级")
	check(w.land.begin(k, c, 0, opt.call(), w.today).ok)
	w.land._finish(c, 0, w.today + 100000, [])
	eq(int(c.places[0].districts[0].lv), 3)
	c.places[0].size = 250.0
	c.places[0].districts[0].lv = 2
	has_text(opt.call().why, "大镇", "聚落也要够大")


func test_coinage_ends_discount() -> void:
	var c: Dictionary = w.by_id.cashel
	check(not w.trade.has_coin(c))
	cu.all.gaelic.known.append("coinage")
	check(w.trade.has_coin(c), "学会铸币就不打折")


func test_traditions() -> void:
	has_text(cu.tradition_problem(k, "anglo_saxon", "miners"), "首领")
	has_text(cu.tradition_problem(m, "anglo_saxon", "witan"), "已经有了")
	has_text(cu.tradition_problem(m, "anglo_saxon", "ting"), "北日耳曼")
	near(cu.tradition_cost("anglo_saxon", "miners"), 500.0, 0.1)
	near(cu.tradition_cost("anglo_saxon", "eunuchs"), 750.0, 0.1, "精神不合贵一半")
	check(cu.add_tradition(m, "anglo_saxon", "eunuchs", w.today).ok)
	near(m.prestige, 1250.0, 0.1)
	has_text(cu.tradition_problem(m, "anglo_saxon", "miners"), "传开")
	eq(cu.tradition_years("anglo_saxon"), 10)
	eq(cu.tradition_years("cornish"), 3, "人少传得快")
	var events := []
	cu.monthly(w.today + 9 * GameDate.YEAR_DAYS, events)
	check(not cu.has_tradition("anglo_saxon", "eunuchs"))
	cu.monthly(w.today + 10 * GameDate.YEAR_DAYS, events)
	check(cu.has_tradition("anglo_saxon", "eunuchs"))
	check(events.any(func(ev: Dictionary) -> bool: return ev.type == "culture_news" and ev.text.contains("宫廷宦官")))
	w.today += 11 * GameDate.YEAR_DAYS
	has_text(cu.tradition_problem(m, "anglo_saxon", "miners"), "以后再加")


func _jail(jailer: Person) -> Person:
	var p := w.make_noble("gaelic", false, 30, w.today, "insular")
	w._register(p)
	p.prisoner_of = jailer.id
	return p


func test_blind_and_castrate_need_traditions() -> void:
	var p := _jail(k)
	has_text(w.punish_problem(k, p, "blind"), "刺瞎代死")
	has_text(w.punish_problem(k, p, "castrate"), "宫廷宦官")
	cu.all.anglo_saxon.traditions.append("eunuchs")
	eq(w.punish_problem(k, p, "castrate"), "", "加了传统就能做")
	var irish := w.ruler("munster")
	var q := _jail(irish)
	eq(w.punish_problem(irish, q, "blind"), "", "盖尔人开局就能刺瞎")
	check(w.punish_problem(irish, q, "castrate") != "", "阉割谁开局都不能")
	q.crimes["抗命"] = w.today + 10000
	var before := irish.piety
	check(w.blind(irish, q, w.today).ok)
	near(irish.piety - before, 25.0, 0.1, "该死的人留他一条命")
	for id in cu.all:
		if id != "anglo_saxon":
			check(not cu.has_tradition(id, "eunuchs"), id)


func test_acceptance() -> void:
	near(cu.accepted("gaelic", "gaelic"), 100.0, 0.01)
	near(cu.accepted("gaelic", "pictish"), 60.0, 0.01)
	near(cu.base_accept("welsh", "cornish"), 40.0, 0.01, "同祖源、同语言、同信仰")
	eq(cu.dislike("gaelic", "pictish"), 0, "接纳度过了 50 就不扣")
	eq(cu.dislike("anglo_saxon", "norse"), 8)
	var before := cu.accepted("anglo_saxon", "norse")
	cu.bump("anglo_saxon", "norse", 5.0)
	near(cu.accepted("norse", "anglo_saxon"), before + 5.0, 0.01, "两边一样")
	cu.accept[Cultures.key("gaelic", "norse")] = 0.0
	cu.accept[Cultures.key("anglo_saxon", "welsh")] = 95.0
	cu._yearly_accept()
	check(cu.accepted("gaelic", "norse") >= 0.0)
	check(cu.accepted("anglo_saxon", "welsh") < 95.0, "高过基准慢慢退回去")
	for x in cu.accept:
		check(cu.accept[x] >= 0.0 and cu.accept[x] <= 100.0, x)


func test_opinion_and_tongue() -> void:
	var n := w.ruler("great_army")
	Cultures.now = cu
	var parts: Array = k.opinion_of(n).parts
	check(parts.any(func(x: Array) -> bool: return x[0] == "文化不同" and x[1] < 0), str(parts))
	var before: int = k.opinion_of(n).total
	n.tongues.append("english")
	eq(k.opinion_of(n).total, before + Cultures.TONGUE_OPINION, "会说我们的话")


func test_study() -> void:
	check(cu.study(k, "norse").ok)
	has_text(cu.tongue_problem(k, "norse"), "正在学")
	has_text(cu.tongue_problem(k, "english"), "会了")
	var events := []
	for i in 60:
		if k.learning.is_empty():
			break
		cu._study(k, w.today, events)
	check(k.tongues.has("norse"))
	eq(events[0].type, "tongue")
	k.base_skills.learning = 0
	k.mods = {}
	k.life_skills = {}
	if cu.tongue_limit(k) == 1:
		has_text(cu.tongue_problem(k, "gaelic"), "学识只够")


func test_mood() -> void:
	var c: Dictionary = w.by_id.york
	var lord: Person = w.people[c.lord]
	var far := func() -> float:
		var v := 0.0
		for x in w.factions.mood_base(c).parts:
			if x[0].contains("文化不同"):
				v = x[1]
		return v
	var before: float = far.call()
	check(before < -10.0, "接纳度低, 扣得多")
	lord.tongues.append("english")
	check(far.call() > before, "主人会说当地话, 扣得少")
	cu.accept[Cultures.key(lord.culture, c.folk)] = 100.0
	eq(far.call(), 0.0, "处得好就不扣")
	lord.traits = ["brave", "generous"]
	near(cu.ting_mood(lord), 6.0, 0.01, "庭会: 勇敢、慷慨")
	eq(cu.ting_mood(k), 0.0)


func test_promote() -> void:
	var n := w.ruler("great_army")
	var co := w.council
	check(co.target_options(n, "promote").has("york"))
	check(co.task_problem(m, "promote") != "", "全是自己人就没活干")
	var c: Dictionary = w.by_id.york
	var fast := cu.promote_rate(w.by_id.dunbar, 10)
	check(cu.promote_rate(c, 10) < fast, "大地方慢")
	check(cu.promote_rate(c, 20) > cu.promote_rate(c, 5))
	var was := cu.accepted("norse", "anglo_saxon")
	cu.promoted(n, c)
	eq(c.folk, "norse")
	check(cu.accepted("norse", "anglo_saxon") < was)
	eq(cu.land_count("norse") > 0, true)


func test_adopt() -> void:
	var n := w.ruler("great_army")
	var kid := w.make_noble("norse", false, 8, w.today, "norse")
	w._register(kid)
	kid.father = n.id
	kid.house = n.house
	w.kids_of = {}
	w._kin_dirty = true
	n.prestige = 500.0
	near(cu.convert_cost(n, "anglo_saxon"), 63.0, 0.6, "入乡随俗便宜 75%")
	var row: Array = cu.decisions(n).filter(func(r: Dictionary) -> bool: return r.id == "culture:anglo_saxon")
	eq(row.size(), 1)
	check(row[0].do.call([]).ok)
	eq(n.culture, "anglo_saxon")
	check(n.tongues.has("norse"), "原来的话还会说")
	has_text(cu.convert_problem(n, "norse"), "一辈子")
	eq(cu.decisions(k).filter(func(r: Dictionary) -> bool: return r.id.begins_with("culture:")).size(), 0, "都城是自己人就没这个决议")


func test_hybrid() -> void:
	var n := w.ruler("great_army")
	n.prestige = 500.0
	var o: Dictionary = cu.hybrids_for(n)[0]
	eq(o.id, "danelaw")
	near(o.need, 20.0, 0.1, "入乡随俗只要一半")
	has_text(o.why, "接纳度")
	cu.accept[Cultures.key("norse", "anglo_saxon")] = 30.0
	var events := []
	check(cu.merge(n, "danelaw", w.today, events).ok)
	eq(n.culture, "danelaw")
	eq(n.culture_name(), "丹麦法区人")
	eq(w.by_id[w.realms[n.realm].capital].folk, "danelaw")
	check(cu.knows("danelaw", "coinage") and cu.knows("danelaw", "longship"), "两族会的都会")
	check(cu.accepted("danelaw", "norse") >= 80.0)
	eq(cu.head_of("danelaw"), n)
	check(w._norse(n), "还能划丹麦法区")
	check(w.random_name(w.rng, "danelaw", false) != "" and w.random_name(w.rng, "pictish", true) != "")
	Portrait.make(n.looks(w.today))
	for i in 3:
		w.advance(30, w.today + 30)


func test_runes() -> void:
	var n := w.ruler("great_army")
	n.gold = 100.0
	var before := n.prestige
	var row: Dictionary = cu.decisions(n).filter(func(r: Dictionary) -> bool: return r.id == "runes")[0]
	check(row.ok and row.do.call([]).ok)
	near(n.prestige - before, 75.0, 0.1)
	near(n.gold, 50.0, 0.1)
	check(not cu.decisions(n).filter(func(r: Dictionary) -> bool: return r.id == "runes")[0].ok, "十年一次")
	check(not cu.decisions(k).any(func(r: Dictionary) -> bool: return r.id == "runes"))


func test_highland() -> void:
	var a := {"owner": w.ruler("gwynedd").id, "loc": "", "commander": "", "gather": 0, "landed": -100}
	for c in w.counties:
		if c.terrain == "mountain":
			a.loc = c.id
			break
	check(w.warfare.advantage_parts([a], w.today, true).parts.any(func(x: Array) -> bool: return x[0] == "高地战士"))
	a.loc = "hampshire"
	check(not w.warfare.advantage_parts([a], w.today, true).parts.any(func(x: Array) -> bool: return x[0] == "高地战士"))


func test_picts_fade() -> void:
	for i in 60:
		cu._fade(w.today)
	cu._count()
	check(cu.land_count("pictish") < 12, "皮克特人慢慢变成盖尔人")


func test_save() -> void:
	cu.set_focus(m, "anglo_saxon", "horseshoe")
	cu.add_tradition(m, "anglo_saxon", "miners", w.today)
	cu.study(k, "norse")
	k.tongues.append("gaelic")
	cu.turn(w.by_id.york, "norse")
	for i in 3:
		w.advance(30, w.today + 30)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var c2 := w2.cultures
	eq(c2.all.anglo_saxon.focus, cu.all.anglo_saxon.focus)
	eq(c2.all.anglo_saxon.adding.id, "miners")
	eq(c2.all.gaelic.known, cu.all.gaelic.known)
	eq(w2.by_id.york.folk, "norse")
	eq(w2.by_id.fife.folk, w.by_id.fife.folk)
	near(c2.accepted("gaelic", "pictish"), cu.accepted("gaelic", "pictish"), 0.001)
	eq(w2.people[k.id].tongues, k.tongues)
	eq(w2.people[k.id].learning.lang, "norse")
	near(w2.income(w2.ruler("wessex")).gold, w.income(k).gold, 0.001)
	for i in 14:
		w.advance(30, w.today + 30)
		w2.advance(30, w2.today + 30)
	for id in cu.all:
		eq(c2.all[id].known, cu.all[id].known, id + " 接着走也一样")
		for i in cu.all[id].progress:
			near(c2.all[id].progress[i], cu.all[id].progress[i], 0.001, i)


func test_old_save() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.erase("cultures")
	for x in s.counties:
		x.resize(10)
	var w2 := World.from_save(s)
	eq(w2.cultures.all.size(), 8, "旧存档用开局的文化")
	w2.advance(30, w2.today + 30)


func test_words() -> void:
	for t in [Cultures.ETHOS, Cultures.TRADITIONS, Cultures.INVENTIONS]:
		for id in t:
			for bad in ["·", "——", "→", "三代", "史料", "随机"]:
				check(not (t[id].name + t[id].desc).contains(bad), "%s 里有 %s" % [id, bad])
	eq(Cultures.effect_text("plough"), "粮食 +10，村庄可升三级")
