extends TestCase
## 常备兵、谁克谁、骑士、雇佣兵 (第 17 块 v1.12)。

var w: World
var wf: Warfare
var tr: Troops
var k: Person   # 威塞克斯国王
var foe: Person # 麦西亚国王


func before_each() -> void:
	Cultures.off = true  # 量兵自己的数字
	Lifestyle.off = true
	Dynasties.off = true
	w = World.load_867(7, {"wars": "off"})
	w.council.off = true
	w.council.refresh_opinions()
	wf = w.warfare
	tr = w.troops
	tr.rng.seed = 5
	k = w.ruler("wessex")
	foe = w.ruler("mercia")
	Cultures.off = false  # 传统和发明要看得到


func after_each() -> void:
	Troops.off = false
	Cultures.off = false
	Lifestyle.off = false
	Dynasties.off = false


func near(x: float, y: float, gap: float, what := "") -> void:
	check(absf(x - y) <= gap, "%.3f 应该是 %.3f %s" % [x, y, what])


func reg(type: String, n := 100.0) -> Dictionary:
	return {"type": type, "size": maxi(1, ceili(n / Troops.TYPES[type].men)), "men": n, "fled": 0.0}


func unit(type: String, n: float) -> Dictionary:
	return {"src": {"men": n, "fled": 0.0}, "key": "men", "type": type}


func war_on(a: Person, b: Person) -> Dictionary:
	wf.declare(a, {"cb": "punitive", "target": "", "targets": [], "claimant": "", "cost": 0.0, "label": "x", "defender": b.id, "ok": true, "why": "", "truce": false}, w.today, [], true)
	return wf.war_between(a.id, b.id)


## 两边在牛津摆开
func line_up(a: Person, b: Person, loc := "oxford") -> Array:
	war_on(a, b)
	wf.raise(a, w.today)
	wf.raise(b, w.today)
	var out := [wf.army_of(a.id), wf.army_of(b.id)]
	for x in out:
		x.gather = 0
		x.loc = loc
	return out


# ---- 数据 ----

func test_types() -> void:
	for t in Troops.TYPES:
		var i: Dictionary = Troops.TYPES[t]
		check(Icons.NAMES.has(i.icon), "图标 " + i.icon)
		for c in i.beats:
			check(Troops.CATS.has(c), c)
		for g in i.good + i.bad:
			check(Land.TERRAIN.has(g), "地形 " + g)
		if not i.has("siege"):
			check(Troops.CATS.has(i.cat))
			check(i.raised > i.idle, "打仗比平时贵: " + i.name)
	# 转一圈: 轻步兵克重步兵克长矛兵克骑兵克弓箭手克轻步兵
	var ring := ["light", "heavy", "spear", "horse", "bow", "light"]
	for i in 5:
		check(Troops.TYPES[ring[i]].beats.has(Troops.TYPES[ring[i + 1]].cat), "%s 克 %s" % [ring[i], ring[i + 1]])
	for id in Troops.BANDS:
		check(w.by_id.has(Troops.BANDS[id].home), "老家 " + id)
		check(Troops.BANDS[id].culture in ["norse", "norse_gael"], "按史料只有诺斯人和诺斯-盖尔人的船队")


# ---- 开局 ----

func test_start() -> void:
	eq(tr.of(k).size(), 3, "大国三队")
	for rid in w.realm_order:
		var r := w.ruler(rid)
		if rid != "great_army":
			check(tr.of(r).size() >= 1, "每个国王都有兵: " + w.realm_name(rid))
			check(tr.used(r) <= tr.slots(r), "没超过上限")
			for x in tr.of(r):
				eq(tr.need(r, x.type), "", "养得了")
		check(tr.candidates(r).size() >= Troops.START_MEN, "有能打的人: " + w.realm_name(rid))
	var ivar := w.ruler("great_army")
	eq(int(w.realms.great_army.special) + int(tr.men_with({"owner": ivar.id})), 2000, "维京大军一共还是 2000 人")
	eq(tr.pay(ivar), 0.0, "不用养")
	for v in w.vassals_of(k):
		eq(tr.of(v).size(), 0, "封臣开局没有")


# ---- 招兵、扩兵、养兵 ----

func test_recruit() -> void:
	tr.regs[k.id] = []
	k.gold = 100.0
	var r := tr.recruit(k, "bow")
	check(r.ok, r.text)
	eq(k.gold, 80.0, "弓箭手 20 金币")
	eq(tr.of(k)[0].men, 100.0)
	check(tr.recruit(k, "spear").ok)
	k.gold = 500.0
	while tr.used(k) < tr.slots(k):
		check(tr.recruit(k, "light").ok)
	has_text(tr.recruit_problem(k, "light"), "满了")
	var x: Dictionary = tr.of(k)[0]
	check(tr.grow(k, x).ok)
	check(tr.grow(k, x).ok)
	eq(Troops.full(x), 300.0)
	has_text(tr.grow_problem(k, x), "最多 300 人")
	k.gold = 3.0
	has_text(tr.grow_problem(k, tr.of(k)[1]), "金币不够")
	check(tr.dismiss(k, x).ok)
	check(not tr.of(k).has(x))
	has_text(tr.recruit_problem(w.make_noble("anglo_saxon", false, 30, w.today), "light"), "没有领地")


func test_who_can_have() -> void:
	eq(tr.need(k, "huscarl"), "", "盎格鲁-撒克逊人有亲兵队")
	has_text(tr.need(w.ruler("munster"), "huscarl"), "没有「亲兵队」")
	eq(tr.need(w.ruler("gwynedd"), "teulu"), "")
	has_text(tr.need(k, "teulu"), "威尔士人")
	has_text(tr.need(k, "lancer"), "还不会「骑士」")
	has_text(tr.need(k, "engine"), "还不会「投石机」")
	w.cultures.all.anglo_saxon.known.append_array(["knights", "mangonel"])
	eq(tr.need(k, "lancer"), "")
	eq(tr.need(k, "engine"), "")
	has_text(tr.need(k, "house_guard"), "传承")
	k.mods["house_guard"] = 1.0
	eq(tr.need(k, "house_guard"), "")
	tr.regs[k.id] = [reg("house_guard")]
	eq(tr.need(k, "house_guard"), "只能有一队")
	check(not tr.shown(k).has("teulu"), "别族的不列")


func test_slots() -> void:
	w.realms.wessex.titles = []
	w.realms.wessex.kingdoms = []
	eq(tr.slots(k), 2)
	w.realms.wessex.titles = ["wessex"]
	eq(tr.slots(k), 3)
	w.realms.wessex.kingdoms = ["england"]
	eq(tr.slots(k), 4)
	k.mods["regs"] = 1.0
	eq(tr.slots(k), 5)


func test_pay() -> void:
	tr.regs[k.id] = [reg("bow"), reg("heavy")]
	near(tr.pay(k), 0.9, 0.001, "平时 0.3 + 0.6")
	near(w.income(k).guard, 0.9, 0.001)
	tr.of(k)[0].men = 40.0
	near(tr.pay(k), 0.75 + 0.6, 0.001, "补人的时候按打仗的价")
	tr.of(k)[0].men = 100.0
	wf.raise(k, w.today)
	near(tr.pay(k), 0.75 + 1.5, 0.001, "征起来贵")
	near(tr.pay_out(k), 2.25, 0.001)
	k.mods["reg_upkeep"] = 0.5
	near(tr.pay(k), 1.125, 0.001)


func test_over_limit() -> void:
	w.realms.wessex.titles = []
	w.realms.wessex.kingdoms = []
	tr.regs[k.id] = [reg("bow"), reg("bow"), reg("bow")]
	near(tr.pay(k), 0.9 * 1.2, 0.001, "多一队贵两成")


func test_refill() -> void:
	tr.regs[k.id] = [reg("spear", 20.0)]
	tr.of(k)[0].size = 2
	k.gold = 10.0
	tr.monthly(w.today, [])
	eq(tr.of(k)[0].men, 40.0, "每月补满员的一成")
	k.gold = -1.0
	tr.monthly(w.today, [])
	eq(tr.of(k)[0].men, 40.0, "欠钱不补")
	var ivar := w.ruler("great_army")
	tr.of(ivar)[0].men = 50.0
	tr.monthly(w.today, [])
	eq(tr.of(ivar)[0].men, 50.0, "不用养的不补")


# ---- 打仗 ----

func test_counter() -> void:
	var c := tr.countered([unit("spear", 100.0)], [unit("heavy", 100.0)])
	near(c.spear, 0.45, 0.001, "一比一少 45%")
	c = tr.countered([unit("spear", 100.0)], [unit("heavy", 300.0)])
	near(c.spear, 0.9, 0.001, "最多九成")
	check(tr.countered([unit("heavy", 100.0)], [unit("spear", 100.0)]).is_empty(), "反过来不克")
	c = tr.countered([unit("spear", 100.0)], [unit("house_guard", 50.0)])
	near(c.spear, 0.45, 0.001, "家族卫队克得翻倍")
	c = tr.countered([unit("spear", 100.0)], [unit("heavy", 100.0)], 0.4)
	near(c.spear, 0.63, 0.001, "克制多四成")
	check(tr.countered([unit("levy", 100.0)], [unit("heavy", 100.0)]).is_empty(), "农民兵没人克")


func test_damage() -> void:
	near(tr.damage([unit("levy", 100.0)], [], "plains"), 1000.0, 0.01)
	near(tr.damage([unit("bow", 100.0)], [], "plains"), 2500.0, 0.01)
	near(tr.damage([unit("bow", 100.0)], [], "forest"), 2500.0 * 1.3, 0.01, "森林里厉害")
	near(tr.damage([unit("horse", 100.0)], [], "mountain"), 2200.0 * 0.7, 0.01, "骑兵上山不行")
	near(tr.damage([unit("bow", 100.0)], [], "plains", 1.2), 3000.0, 0.01, "常备兵厉害两成")
	near(tr.damage([unit("levy", 100.0)], [], "plains", 1.2), 1000.0, 0.01, "农民兵不沾光")


func test_take() -> void:
	var a := unit("levy", 900.0)
	var b := unit("heavy", 100.0)
	var lost := tr.take([a, b], 1000.0, "plains")
	near(a.src.men, 900.0 - 90.0, 0.01, "九成伤害分给农民兵")
	near(b.src.men, 100.0 - 100.0 / 22.0, 0.01, "重步兵耐打")
	near(lost, 90.0 + 100.0 / 22.0, 0.01)
	tr.rally([a, b], 1.0)
	near(a.src.men, 900.0 - 90.0 * War.KILLED_SHARE, 0.01, "逃散的回来了")
	eq(a.src.fled, 0.0)


func test_chase() -> void:
	near(tr.chase_more([unit("levy", 500.0)], [unit("levy", 500.0)], 300.0), 0.0, 0.0001)
	check(tr.chase_more([unit("horse", 100.0)], [unit("levy", 500.0)], 300.0) > 0.2, "骑兵追得狠")
	check(tr.chase_more([unit("levy", 500.0)], [unit("light", 100.0)], 300.0) < 0.0, "轻步兵掩护大家跑")


func test_regiments_fight() -> void:
	for p in [k, foe]:
		tr.regs[p.id] = []
		tr.orders[p.id] = {"yes": [], "no": tr.candidates(p).map(func(q: Person) -> String: return q.id)}
	tr.dirty()
	tr.regs[k.id] = [reg("heavy", 300.0)]
	var both := line_up(k, foe)
	for x in both:
		x.levy = 700.0
		x.commander = ""
	both[1].levy = 1000.0
	eq(wf.soldiers(both[0]), 1000.0, "常备兵算在人数里")
	check(wf.might(both[0]) > 1300.0, "比一千个农民兵强")
	var ev := []
	var day := w.today
	wf._check_battle(both[0], day, ev)
	while int(both[0].battle) != -1 and day < w.today + 200:
		day += 1
		wf._battle_day(wf.battles[both[0].battle], day, ev)
	var e: Dictionary = ev.filter(func(x: Dictionary) -> bool: return x.type == "battle")[0]
	eq(e.winner, k.id, "一样多人, 有重步兵的赢")
	eq(tr.of(k)[0].fled, 0.0, "打完了没有还在逃的")
	check(tr.of(k)[0].men < 300.0 and tr.of(k)[0].men > 150.0, "死了一些 %d" % tr.of(k)[0].men)


func test_wiped_out() -> void:
	tr.regs[k.id] = [reg("bow", 200.0)]
	wf.raise(k, w.today)
	wf._destroy(wf.army_of(k.id))
	eq(tr.of(k)[0].men, 0.0, "人死光了")
	eq(tr.of(k)[0].size, 2, "队伍还在")


func test_attrition() -> void:
	tr.regs[k.id] = [reg("bow", 200.0)]
	wf.raise(k, w.today)
	var a := wf.army_of(k.id)
	var n := wf.soldiers(a)
	wf._lose(a, n * 0.5)
	near(wf.soldiers(a), n * 0.5, 0.5)
	near(tr.of(k)[0].men, 100.0, 0.1, "路上掉人一起掉")


func test_engine() -> void:
	tr.regs[k.id] = [reg("engine", 20.0), reg("bow")]
	wf.raise(k, w.today)
	var a := wf.army_of(k.id)
	near(tr.siege_bonus(a), 0.6, 0.001, "两台一共每天多 0.6")
	check(not tr.units(a).any(func(u: Dictionary) -> bool: return u.type == "engine"), "投石机不打仗")
	near(wf.soldiers(a), a.levy + 100.0, 0.01, "也不算人数")


func test_only_regs_can_march() -> void:
	k.levy_ratio = 0.0
	tr.regs[k.id] = []
	has_text(wf.can_raise(k), "没有兵可征")
	tr.regs[k.id] = [reg("bow")]
	eq(wf.can_raise(k), "", "只有常备兵也能出征")


func test_join() -> void:
	k.gold = 500.0
	tr.regs[k.id] = []
	var both := line_up(k, foe)
	has_text(tr.recruit_problem(k, "bow"), "先回到自己人的地上")
	has_text(tr.hire_problem(k, "man"), "先回到自己人的地上")
	both[0].loc = w.realms.wessex.capital
	eq(tr.recruit_problem(k, "bow"), "")
	both[0].loc = "oxford"
	wf._check_battle(both[0], w.today, [])
	has_text(tr.recruit_problem(k, "bow"), "正在打仗")
	tr.regs[k.id] = [reg("bow")]
	check(not tr.dismiss(k, tr.of(k)[0]).ok, "打着仗不能解散")


# ---- 骑士 ----

func test_knights() -> void:
	var list := tr.knights_of(k)
	check(not list.is_empty())
	check(list.size() <= tr.knight_slots(k))
	for i in range(1, list.size()):
		check(list[i - 1].skill("prowess", w.today) >= list[i].skill("prowess", w.today), "武力高的在前")
	check(not list.has(k), "国王自己不算")
	check(not list.has(w.heir("wessex", w.today)), "继承人不自动上")
	for q in list:
		check(q.adult(w.today) and not q.female and not q.clergy)


func test_orders() -> void:
	var best: Person = tr.knights_of(k)[0]
	check(tr.order(k, best, "no").ok)
	check(not tr.knights_of(k).has(best))
	eq(tr.ordered(k, best), "no")
	var heir := w.heir("wessex", w.today)
	tr.order(k, heir, "yes")
	eq(tr.knights_of(k)[0], heir, "点了名的先上")
	tr.order(k, heir, "")
	check(not tr.knights_of(k).has(heir))


func test_who_cannot() -> void:
	var q: Person = tr.knights_of(k)[0]
	q.traits.append("severely_injured")
	check(not tr.knights_of(k).has(q), "重伤的不上")
	q.traits.erase("severely_injured")
	q.prisoner_of = foe.id
	check(not tr.knights_of(k).has(q), "关着的不上")
	q.prisoner_of = ""
	w.player = q.id
	tr.index()
	check(not tr.candidates(k).has(q), "玩家自己不当别人的骑士")


func test_knight_damage() -> void:
	tr.regs[k.id] = []
	wf.raise(k, w.today)
	var a := wf.army_of(k.id)
	a.commander = ""
	var sum := 0
	for q in tr.knights_of(k):
		sum += q.skill("prowess", w.today)
	near(tr.knight_damage([a]), sum * 50.0, 0.1, "武力每点 50")
	k.mods["knight_power"] = 0.5
	near(tr.knight_damage([a]), sum * 75.0, 0.1)
	a.commander = tr.knights_of(k)[0].id
	check(not tr.knights_in(a).has(tr.knights_of(k)[0]), "带兵的不算骑士")


func test_after_battle() -> void:
	wf.raise(k, w.today)
	var a := wf.army_of(k.id)
	a.commander = ""
	var n := {"dead": 0, "captured": 0, "hurt": 0}
	for i in 60:
		for q in tr.candidates(k):
			for t in World.WOUNDS:
				q.traits.erase(t)
		tr.dirty()
		var r := tr.after_battle(a, true, false, foe.id, w.today, [])
		for x in n:
			n[x] += r[x].size()
	check(n.dead > 2 and n.captured > n.dead and n.hurt > n.dead, str(n))
	var safe := 0
	for i in 60:
		for q in tr.candidates(k):
			for t in World.WOUNDS:
				q.traits.erase(t)
		tr.dirty()
		safe += tr.after_battle(a, false, false, k.id, w.today, []).captured.size()
	eq(safe, 0, "赢了不会被抓")


func test_invite() -> void:
	k.gold = 100.0
	var n := tr.candidates(k).size()
	var r := tr.invite(k)
	check(r.ok, r.text)
	eq(k.gold, 70.0)
	eq(tr.candidates(k).size(), n + 2)
	has_text(tr.invite_problem(k), "五年内")
	check(Decisions.list_for(w, k).any(func(x: Dictionary) -> bool: return x.id == "invite"))


func test_knights_stay() -> void:
	tr.invite_problem(k)
	k.gold = 100.0
	tr.invite(k)
	var q: Person = tr.knights_of(k).filter(func(x: Person) -> bool: return x.court == "r:wessex")[0]
	for i in 200:
		w.household._people_come_and_go(w.today, [])
		if not tr.is_knight(k, q):
			break
	eq(q.court, "r:wessex", "骑士不会自己走")


# ---- 雇佣兵 ----

func test_hire() -> void:
	k.gold = 150.0
	var n := wf.headcount(k)
	var r := tr.hire(k, "dublin")
	check(r.ok, r.text)
	eq(k.gold, 50.0)
	eq(wf.headcount(k), n + 500)
	near(w.income(k).guard, tr.pay(k), 0.001)
	has_text(tr.hire_problem(foe, "dublin"), "雇着")
	k.base_skills.martial = 0
	has_text(tr.hire_problem(k, "man"), "满了" if tr.band_limit(k) == 1 else "")
	k.gold = 10.0
	has_text(tr.extend_problem(k, "dublin"), "钱不够")
	k.gold = 200.0
	var until: int = tr.bands.dublin.until
	check(tr.extend(k, "dublin").ok)
	eq(int(tr.bands.dublin.until), until + 3 * GameDate.YEAR_DAYS)


func test_contract_ends() -> void:
	k.gold = 500.0
	w.player = k.id
	tr.hire(k, "man")
	var ev := []
	tr.monthly(w.today + 3 * GameDate.YEAR_DAYS - 20, ev)
	eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "band_ask").size(), 1, "快到期了问一次")
	tr.monthly(w.today + 3 * GameDate.YEAR_DAYS - 10, ev)
	eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "band_ask").size(), 1, "只问一次")
	tr.monthly(w.today + 3 * GameDate.YEAR_DAYS + 5, ev)
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "band_left"))
	eq(tr.bands.man.by, "")


func test_only_rulers_hire() -> void:
	var v: Person = w.vassals_of(k)[0]
	v.gold = 500.0
	has_text(tr.hire_problem(v, "man"), "只有国王")


func test_ai_hires() -> void:
	foe.gold = 400.0
	foe.levy_ratio = 0.3
	w.player = ""
	war_on(k, foe)
	tr._ai_hire(foe)
	check(not tr.hired(foe).is_empty(), "打不过又有钱就雇")
	for id in tr.hired(foe):
		tr.let_go(id)
	k.gold = 400.0
	tr._ai_hire(k)
	check(tr.hired(k).is_empty(), "打得过不雇")


# ---- 继承、造反、存档 ----

func test_inherit() -> void:
	tr.regs[k.id] = [reg("heavy"), reg("bow"), reg("spear")]
	k.gold = 200.0
	tr.hire(k, "man")
	var next := w.heir("wessex", w.today)
	w.kill(k, w.today, [])
	var n := w.ruler("wessex")
	eq(n, next)
	eq(tr.of(n).size(), 3, "常备兵传给继承人")
	eq(tr.bands.man.by, n.id, "雇来的接着干")
	check(not tr.regs.has(k.id))


func test_vassal_dies_without_heir() -> void:
	var v: Person = w.vassals_of(k)[0]
	tr.regs[v.id] = [reg("heavy")]
	for q in w.house_members(v.house):
		if q != v:
			w.kill(q, w.today, [])
	var had := tr.of(k).size()
	w.kill(v, w.today, [])
	eq(tr.of(k).size(), had, "没人继承, 兵散了")
	check(not tr.regs.has(v.id))


func test_rebels() -> void:
	var v: Person = w.vassals_of(k)[0]
	tr.regs[v.id] = [reg("heavy")]
	var pow := w.factions.troops(v)
	tr.regs[v.id] = []
	check(pow > w.factions.troops(v), "封臣的常备兵算在派系的力量里")


func test_save() -> void:
	k.gold = 300.0
	tr.hire(k, "isles")
	tr.order(k, tr.knights_of(k)[0], "no")
	tr.of(k)[0].men = 61.0
	var text := JSON.stringify(w.to_save())
	var w2 := World.from_save(JSON.parse_string(text))
	var t2 := w2.troops
	eq(t2.of(w2.ruler("wessex")).map(func(r: Dictionary) -> String: return r.type), tr.of(k).map(func(r: Dictionary) -> String: return r.type))
	eq(t2.of(w2.ruler("wessex"))[0].men, 61.0)
	eq(t2.bands.isles.by, k.id)
	eq(t2.knights_of(w2.ruler("wessex")).map(func(q: Person) -> String: return q.id), tr.knights_of(k).map(func(q: Person) -> String: return q.id))
	eq(JSON.stringify(w2.to_save().troops), JSON.stringify(w.to_save().troops))
	# 这个月里受伤又好了、武力变了, 读档以后名单也一样
	var last: Person = tr.candidates(k)[-1]
	last.base_skills.prowess = 40
	var w4 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(w4.troops.candidates(w4.ruler("wessex")).map(func(q: Person) -> String: return q.id), tr.candidates(k).map(func(q: Person) -> String: return q.id), "名单照存的先后")
	var old: Dictionary = JSON.parse_string(text)
	old.erase("troops")
	var w3 := World.from_save(old)
	check(w3.troops.of(w3.ruler("wessex")).size() > 0, "旧存档读进来也有常备兵")


func test_off() -> void:
	Troops.off = true
	var w2 := World.load_867(7, {"wars": "off"})
	eq(w2.troops.regs.size(), 0)
	eq(w2.troops.knights_of(w2.ruler("wessex")).size(), 0)
	eq(int(w2.realms.great_army.special), 2000)


## 走几年: 数字都正常
func test_years() -> void:
	var w2 := World.load_867(11)
	var t := w2.troops
	var day := w2.today
	var n := {"knights": 0}
	for m in 48:
		day += 30
		for e in w2.advance(30, day):
			if e.type == "battle":
				for x in e.knights.values():
					n.knights += x.dead.size() + x.hurt.size() + x.captured.size()
		for id in t.regs:
			check(w2.people[id].alive, "死人没有兵")
			for r in t.regs[id]:
				check(r.men >= 0.0 and r.men <= Troops.full(r) + 0.01, "%s %.1f 人" % [r.type, r.men])
				check(r.fled >= 0.0)
		for id in t.bands:
			check(t.bands[id].men >= 0.0 and t.bands[id].men <= Troops.BANDS[id].men + 0.01)
			if t.bands[id].by != "":
				check(w2.people[t.bands[id].by].alive, "雇船队的人活着")
	check(n.knights > 0, "骑士有死伤")
