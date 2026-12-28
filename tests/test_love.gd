extends TestCase
## 勾引、情人、私生子、避孕 (第 12 块的一部分, 用户 2026-12-25 定的): 照三代, 私生子能不能继承按史料。

var w: World
var ig: Intrigue
var love: Love


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	ig = w.intrigue
	love = w.love
	w.council.off = true


func king(rid: String) -> Person:
	return w.ruler(rid)


## 造一个大人 (住在 realm, 默认 25 岁)
func make(id: String, female: bool, realm := "wessex", culture := "anglo_saxon", homeland := "england", age := 25) -> Person:
	var p := Person.new()
	p.id = id
	p.name = id
	p.female = female
	p.culture = culture
	p.homeland = homeland
	p.birth_day = w.today - age * GameDate.YEAR_DAYS - 10
	p.dna = Portrait.random_dna(w.rng, culture)
	p.rank = "noble"
	p.house = "house_" + id
	p.liege_realm = realm
	p.base_skills = {"diplomacy": 5, "martial": 5, "stewardship": 5, "intrigue": 5, "learning": 5, "prowess": 5}
	w._register(p)
	return p


## 一对情人 (刚成时先不让怀上)
func pair(a: Person, b: Person) -> void:
	var woman := a if a.female else b
	woman.last_birth = w.today
	love.begin(a, b, w.today, [])
	woman.last_birth = -100000


## 让她马上生 (孩子父亲是 man)
func birth(woman: Person, man: Person, events: Array = []) -> Person:
	var h := woman.living_spouse()
	woman.pregnant = {"father": man.id, "due": w.today, "lover": true, "husband": h.id if h != null else ""}
	w._give_birth(woman, w.today, events)
	for e in events:
		if e.type == "birth":
			return w.people[e.children[0]]
	return null


func test_who_can_be_seduced() -> void:
	var a := make("a", false)
	var b := make("b", true)
	eq(love.problem(a, b), "", "两个大人可以")
	eq(love.problem(b, a), "", "女的也能勾引男的")
	for age in [15, 16, 17]:
		var young := make("y%d" % age, true, "wessex", "anglo_saxon", "england", age)
		if age < 16:
			has_text(love.problem(a, young), "16")
			has_text(love.problem(young, a), "16")
			check(ig.start_problem(a, young, "seduce") != "")
		else:
			eq(love.problem(a, young), "")
			eq(love.problem(young, a), "")
	check(love.problem(a, make("c", false)) != "", "要一男一女")
	b.prisoner_of = a.id
	has_text(love.problem(a, b), "大牢", "关着的人不行")
	b.prisoner_of = ""
	a.clergy = true
	has_text(love.problem(a, b), "修士")
	a.clergy = false
	w.marry(a, b, w.today, [])
	has_text(love.problem(a, b), "夫妻")


func test_no_close_kin() -> void:
	var k := king("wessex")
	var dad := make("dad", false)
	var kid := make("kid", true)
	kid.father = dad.id
	check(love.close_kin(dad, kid), "父女")
	var hidden := make("hidden", true)
	hidden.real_father = dad.id
	hidden.father = k.id
	has_text(love.problem(dad, hidden), "近亲", "没公开的亲生女儿也不行")
	var son := make("son", false)
	son.father = dad.id
	has_text(love.problem(son, hidden), "近亲", "同一个亲生父亲")
	check(Marriage.kin_problem(w, son, hidden) != "", "也不能结婚")


func test_days_and_chance() -> void:
	var a := make("a", false)
	var b := make("b", true)
	a.base_skills.intrigue = 10
	eq(love.days(a), 70.0, "90 - 10 点密谋 × 2")
	a.traits = ["chaste"]
	eq(love.days(a), 110.0, "贞洁 +40 天")
	a.traits = ["lustful"]
	a.base_skills.intrigue = 8   # 好色自己 +2
	eq(love.days(a), 60.0, "好色 -10 天")
	a.traits = []
	var plain: float = love.chance(a, b).total
	b.traits = ["lustful"]
	check(love.chance(a, b).total > plain, "对方好色容易")
	b.traits = ["chaste"]
	check(love.chance(a, b).total < plain, "对方贞洁难")
	b.traits = []
	w.marry(make("h", false), b, w.today, [])
	check(love.chance(a, b).total < plain, "结了婚的难")


func test_scheme_runs_to_lovers() -> void:
	var a := make("a", false)
	var b := make("b", true)
	b.traits = ["lustful"]
	a.base_skills.intrigue = 40
	b.remember(a.id, "x", 100, w.today + 9999)
	var r := ig.start(a, b, "seduce", w.today, [])
	check(r.ok, r.text)
	check(ig.start_problem(a, make("c", true), "seduce") != "", "一次只能勾引一个")
	var ev := []
	love.rng.seed = 1
	for i in 40:
		w.today += 1
		ig.daily(w.today, ev)
	var got: Array = ev.filter(func(e: Dictionary) -> bool: return e.type == "seduce")
	eq(got.size(), 1, "时间到了见分晓")
	if got[0].ok:
		check(a.lovers.has(b.id) and b.lovers.has(a.id), "两边都记着")
	else:
		check(a.scheme_blocked.has("seduce:b"))


func test_failure_outcomes() -> void:
	var seen := {}
	for i in 60:
		var a := make("a%d" % i, false)
		var b := make("b%d" % i, true)
		b.traits = ["chaste"]
		b.remember(a.id, "x", -100, w.today + 9999)
		var ev := []
		love.finish(a, b, w.today, ev)
		if ev[0].ok:
			continue
		check(a.scheme_blocked.has("seduce:" + b.id), "以后不能再勾引")
		has_text(love.problem(a, b), "不能再勾引")
		var angry: bool = b.memories.any(func(m: Dictionary) -> bool: return m.text == "勾引过我")
		seen["%s %s" % [angry, a.has_trait("fornicator")]] = true
	eq(seen.size(), 4, "四种结果都出过: 掉好感、坏名声、两样都有、没事")


func test_lovers_opinion_death_break() -> void:
	var a := make("a", false)
	var b := make("b", true)
	var before: int = b.opinion_of(a).total
	pair(a, b)
	eq(b.opinion_of(a).total, mini(100, before + 60), "情人 +60")
	eq(w.relation(a, b), "情人")
	a.traits = ["compassionate"]
	var r := love.break_up(a, b, w.today)
	check(r.ok and a.lovers.is_empty() and b.lovers.is_empty())
	eq(a.stress, 20.0, "仁慈的人压力 +20")
	check(b.memories.any(func(m: Dictionary) -> bool: return int(m.value) == -30), "本来喜欢他的 -30")
	pair(a, b)
	love.part_all(a)
	check(a.lovers.is_empty() and b.lovers.is_empty(), "出家就断了")
	pair(a, b)
	b.stress = 0.0
	w.kill(a, w.today, [])
	eq(b.stress, 10.0, "情人死了压力 +10")
	check(b.lovers.is_empty())


func test_secret_strength_by_faith() -> void:
	var a := make("a", false)
	var b := make("b", true)
	pair(a, b)
	var sa: Dictionary = a.secrets[0]
	var sb: Dictionary = b.secrets[0]
	check(not ig.hook_strong(a, sa), "基督徒男人: 弱把柄")
	check(ig.hook_strong(b, sb), "基督徒女人: 强把柄")
	var n := make("n", false, "great_army", "norse")
	eq(Love.severity(n, "lover"), "crime", "北欧旧神男人也算犯罪")
	var spy := make("spy", false)
	sa.known.append(spy.id)
	sb.known.append(spy.id)
	ig.give_hook(spy, a, sa)
	ig.give_hook(spy, b, sb)
	check(not spy.hooks.a.strong and spy.hooks.b.strong)
	love.monthly(w.today + 10 * GameDate.YEAR_DAYS + 1, [])
	check(not spy.hooks.has("a") and spy.hooks.has("b"), "弱把柄十年就没了, 强的还在")


func test_lover_cannot_blackmail_own_affair() -> void:
	var a := make("a", false)
	var b := make("b", true)
	pair(a, b)
	a.secrets[0].known.append(b.id)
	check(ig.secrets_known_by(b).is_empty(), "情人自己不会拿这件事要挟")


func test_expose_affair() -> void:
	var a := make("a", false)
	var b := make("b", true)
	var h := make("h", false)
	w.marry(h, b, w.today, [])
	pair(a, b)
	var spy := make("spy", false)
	b.secrets[0].known.append(spy.id)
	var pa := a.prestige
	var pb := b.prestige
	var ev := []
	var r := ig.expose(spy, b, b.secrets[0], w.today, ev)
	check(r.ok, r.text)
	check(b.has_trait("adulterer") and not b.has_trait("fornicator"), "结了婚的: 通奸")
	check(a.has_trait("fornicator"), "没结婚的: 私通")
	eq(b.prestige, pb - 50.0)
	eq(a.prestige, pa - 25.0)
	check(Feudal.has_crime(b, w.today), "女人算有罪")
	check(not Feudal.has_crime(a, w.today), "基督徒男人不算有罪")
	check(h.memories.any(func(m: Dictionary) -> bool: return m.who == b.id and int(m.value) == -40), "丈夫记恨")
	check(a.secrets[0].exposed, "两个人的秘密一起传出去")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "exposed"))


func test_spouse_finds_out() -> void:
	var a := make("a", false)
	var wife := make("wife", true)
	var b := make("b", true)
	w.marry(a, wife, w.today, [])
	pair(a, b)
	var ev := []
	for i in 600:
		love._found_out(a, w.today, ev)
	eq(ev.size(), 1, "妻子发现了, 只发现一次")
	check(a.secrets[0].known.has(wife.id))


func test_open_bastard_and_claim() -> void:
	var a := make("a", false)
	var b := make("b", true)
	w.player = a.id
	var ev := []
	var kid := birth(b, a, ev)
	check(kid.has_trait("bastard"), "没结婚的女人生的是私生子")
	eq(kid.father, "", "还没认")
	eq(kid.real_father, a.id)
	eq(kid.house, b.house, "没认的算母亲家")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "child_ask"), "问玩家认不认")
	var wife := make("wife", true)
	w.marry(a, wife, w.today, [])
	var r := love.acknowledge(a, kid, w.today)
	check(r.ok, r.text)
	eq(kid.father, a.id)
	eq(kid.house, a.house, "认了算父亲家")
	check(w.children_of(a).has(kid))
	check(wife.memories.any(func(m: Dictionary) -> bool: return int(m.value) == -40), "妻子知道了")
	check(not love.acknowledge(a, kid, w.today).ok, "不能认两次")


func test_inherit_by_custom() -> void:
	var cases := [["gaelic", "ireland", true], ["welsh", "wales", true], ["norse", "scotland", true], ["norse_gael", "ireland", true],
			["anglo_saxon", "england", false], ["gaelic", "scotland", false], ["welsh", "scotland", false]]
	var i := 0
	for c in cases:
		i += 1
		var a := make("a%d" % i, false, "wessex", c[0], c[1])
		var b := make("b%d" % i, true, "wessex", c[0], c[1])
		w.player = a.id
		var kid := birth(b, a)
		check(not kid.can_inherit(), "没认的都不能继承 (%s)" % c[0])
		love.acknowledge(a, kid, w.today)
		eq(kid.can_inherit(), c[2], "认了以后 %s %s" % [c[0], c[1]])


func test_legitimize() -> void:
	var k := king("wessex")
	w.player = k.id
	var b := make("b", true)
	var kid := birth(b, k)
	kid.female = false
	love.acknowledge(k, kid, w.today)
	var law := Succession.candidates(w, "wessex", k, w.today)
	check(not law.has(kid), "英格兰的私生子不能继承")
	k.prestige = 100.0
	has_text(love.legit_problem(k, kid), "威望不够")
	k.prestige = 200.0
	k.traits = ["arrogant"]
	k.stress = 0.0
	check(love.legitimize(k, kid).ok)
	eq(k.prestige, 50.0, "花 150 威望")
	eq(k.stress, 20.0, "傲慢的人压力 +20")
	check(kid.has_trait("legitimized") and not kid.has_trait("bastard"))
	check(Succession.candidates(w, "wessex", k, w.today).has(kid), "立为合法就能继承")


func test_no_claims_for_bastard() -> void:
	var k := king("wessex")
	w.player = k.id
	var kid := birth(make("b", true), k)
	love.acknowledge(k, kid, w.today)
	w.kill(k, w.today, [])
	check(kid.claims.is_empty(), "私生子没有宣称")


func test_husband_thinks_it_is_his() -> void:
	var a := make("a", false)
	var b := make("b", true)
	var h := make("h", false)
	w.marry(h, b, w.today, [])
	var ev := []
	var kid := birth(b, a, ev)
	eq(kid.father, h.id, "大家以为是丈夫的")
	eq(kid.real_father, a.id)
	eq(kid.house, h.house)
	check(not kid.has_trait("bastard") and kid.can_inherit())
	var told: Array = ev.filter(func(e: Dictionary) -> bool: return e.type == "birth")
	eq(told[0].father, h.id, "消息里不说穿")
	# 一胎可能有两个孩子，每个孩子的身世要和自己的记录配对。
	var spy := make("spy", false)
	for child_id in told[0].children:
		var child: Person = w.people[child_id]
		var secrets := b.secrets.filter(func(s: Dictionary) -> bool: return s.type == "child" and s.target == child_id)
		eq(secrets.size(), 1, "每个孩子有一条身世记录")
		if secrets.size() != 1:
			continue
		var sec: Dictionary = secrets[0]
		sec.known.append(spy.id)
		check(ig.expose(spy, b, sec, w.today, []).ok)
		check(child.has_trait("disputed"), "来历有争议")
		check(child.can_inherit(), "还能继承 (照三代)")
	check(h.memories.any(func(m: Dictionary) -> bool: return m.who == b.id and int(m.value) == -40))


func test_marrying_the_lover() -> void:
	var a := make("a", false)
	var b := make("b", true)
	pair(a, b)
	b.pregnant = {"father": a.id, "due": w.today, "lover": true, "husband": ""}
	w.marry(a, b, w.today, [])
	check(a.lovers.is_empty() and a.secrets.is_empty(), "结了婚就不是偷情了")
	var ev := []
	w._give_birth(b, w.today, ev)
	var kid: Person = w.people[ev[0].children[0]]
	eq(kid.father, a.id)
	check(not kid.has_trait("bastard"), "生之前结了婚, 不是私生子")


func test_status_traits_listed() -> void:
	var ids: Array = Traits.data().status.map(func(t: Dictionary) -> String: return t.id)
	eq(ids, Person.STATUS_TRAITS, "人物里列的跟数据文件一样")


func test_avoid_lowers_pregnancy() -> void:
	var a := make("a", false)
	var b := make("b", true)
	pair(a, b)
	var count := func() -> int:
		var n := 0
		for i in 6000:
			b.pregnant = {}
			love.conceive(b, w.today)
			if not b.pregnant.is_empty():
				n += 1
		return n
	var normal: int = count.call()
	check(love.toggle_avoid(a, b).ok and love.avoiding(b, a), "两个人里一个避孕就算")
	var less: int = count.call()
	check(less < normal * 0.2 and less > 0, "避孕以后少得多 (%d → %d)" % [normal, less])
	love.toggle_avoid(a, b)
	check(not love.avoiding(a, b))
	eq(love.avoid_factor(a, b), 1.0)


func test_queen_bastard_is_her_house() -> void:
	var k := king("wessex")
	k.female = true
	k.spouse = ""
	k.spouse_ref = null
	w.player = k.id
	var ev := []
	var kid := birth(k, make("a", false), ev)
	eq(kid.house, k.house, "女统治者的孩子算她家")
	check(kid.has_trait("bastard") and not kid.can_inherit(), "还是私生子")
	k.prestige = 500.0
	eq(love.legit_problem(k, kid), "", "她自己能立为合法")


func test_player_is_asked() -> void:
	var a := make("a", false)
	var b := make("b", true)
	w.player = b.id
	var ev := []
	love.finish(a, b, w.today, ev)
	eq(ev[0].type, "seduce_ask", "电脑勾引玩家要问")
	check(b.lovers.is_empty(), "没答应就不算")
	love.refuse(a, b)
	check(love.problem(a, b) != "")


func test_save_and_load() -> void:
	var a := king("wessex")
	var b := make("b", true)
	pair(a, b)
	love.toggle_avoid(a, b)
	var kid := birth(b, make("c", false))
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var a2: Person = w2.people[a.id]
	check(a2.lovers.has("b") and a2.avoid.has("b"), "情人和避孕存下来了")
	eq(w2.people[kid.id].real_father, kid.real_father)
	eq(w2.people[kid.id].acknowledged, kid.acknowledged)
	eq(w2.love.rng.state, love.rng.state)


func test_thirty_years() -> void:
	# 30 年里电脑自己会有情人、私生子, 但不多; 每个月情人两边对得上, 都满 16 岁
	var day := w.start_day
	var born := 0
	var affairs := 0
	for m in 30 * 12:
		day += 30
		for e in w.advance(30, day):
			if e.type == "seduce" and e.ok:
				affairs += 1
			if e.type == "birth":
				for id in e.children:
					if w.people[id].real_father != "" or w.people[id].has_trait("bastard"):
						born += 1
		for p in w.living.values():
			for id in p.lovers:
				var q: Person = w.people[id]
				check(q.alive and q.lovers.has(p.id), "%s 和 %s 对得上" % [p.name, q.name])
				check(p.age(day) >= 16 and q.age(day) >= 16, "都满 16 岁")
		if not failures.is_empty():
			return
	print("  30 年: 电脑勾引成了 %d 次, 情人的孩子 %d 个" % [affairs, born])
	check(affairs >= 5 and affairs <= 250, "30 年里 %d 次" % affairs)
	check(born >= 1 and born <= 200, "情人的孩子 %d 个" % born)
