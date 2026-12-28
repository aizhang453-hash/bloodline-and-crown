extends TestCase
## 派系、最后通牒、内战、民心、农民起义 (第 11 块, 用户 2026-12-25 说「都按推荐」): 照三代, 威望是三代的四分之一。

var w: World
var fs: Factions


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	fs = w.factions
	fs.off = true
	w.council.off = true
	w.love.rng.seed = 1


func king(rid: String) -> Person:
	return w.ruler(rid)


## 国王和他的封臣 (都是大人), 让他们都恨他
func setup(rid := "wessex", hate := -60) -> Array:
	var k := king(rid)
	k.dread = 0.0
	var vs := w.vassals_of(k).filter(func(v: Person) -> bool: return v.adult(w.today))
	for v in vs:
		v.memories = []
		v.traits = []
		v.contract = 1
		if hate != 0:
			v.remember(k.id, "测试", hate, w.today + 99999)
	return [k, vs]


## 拉一个派系, 参加的人全放进去
func faction(kind: String, vs: Array, claimant := "") -> Dictionary:
	var r := fs.create(vs[0], kind, claimant, w.today, [])
	check(r.ok, r.text)
	var f := fs.faction_of(vs[0].id)
	for v in vs.slice(1):
		var j := fs.join(v, f, [])
		check(j.ok, j.text)
	return f


func test_power_and_discontent() -> void:
	var s := setup()
	var f := faction("liberty", [s[1][0]])
	check(fs.power(f) < 0.8, "一个人力量不够 (%.2f)" % fs.power(f))
	check(fs.change(f) < 0.0, "不够八成, 不满往下掉")
	for v in s[1].slice(1):
		fs.join(v, f, [])
	check(fs.power(f) > 0.8, "都参加就够了 (%.2f)" % fs.power(f))
	check(fs.change(f) > 0.0 and fs.change(f) <= 10.0)
	f.discontent = 50.0
	fs.monthly(w.today, [])
	check(f.discontent > 50.0, "不满涨了")


func test_king_freed_after_war() -> void:
	for result in ["attacker", "white", "defender"]:
		before_each()
		var s := setup()
		var f := faction("liberty", s[1])
		fs.refuse(f, w.today, [])
		var war: Dictionary = w.warfare.wars_of(s[0].id)[-1]
		s[0].prisoner_of = f.leader
		w.warfare.end_war(war, result, w.today, [])
		eq(s[0].prisoner_of, "", "打完了国王放出来 (%s)" % result)


func test_who_cannot_join() -> void:
	var s := setup()
	var k: Person = s[0]
	var v: Person = s[1][0]
	eq(fs.problem(v, k), "")
	v.memories = []
	v.remember(k.id, "恩人", 100, w.today + 9999)
	check(fs.problem(v, k) != "", "好感 80 以上不参加")
	v.memories = []
	w.intrigue.give_hook(k, v)
	has_text(fs.problem(v, k), "把柄")
	k.hooks = {}
	k.dread = 100.0
	has_text(fs.problem(v, k), "吓坏")
	k.dread = 0.0
	v.prisoner_of = k.id
	has_text(fs.problem(v, k), "大牢")
	v.prisoner_of = ""
	fs.truces[v.id] = w.today + 100
	has_text(fs.problem(v, k), "刚闹过")


func test_one_faction_only() -> void:
	var s := setup()
	var f := faction("liberty", s[1].slice(0, 2))
	check(not fs.create(s[1][0], "independence", "", w.today, []).ok, "一个人只能在一个派系")
	check(fs.leave(s[1][0]).ok)
	eq(f.leader, s[1][1].id, "带头的走了换人")
	check(fs.leave(s[1][1]).ok)
	check(fs.list.is_empty(), "没人就散了")
	s[1][2].contract = 0
	check(not fs.create(s[1][2], "liberty", "", w.today, []).ok, "合同已经最少了")


func test_yield_liberty() -> void:
	var s := setup()
	var k: Person = s[0]
	k.prestige = 200.0
	var f := faction("liberty", s[1])
	k.dread = 50.0
	var ev := []
	fs.accept(f, w.today, ev)
	for v in s[1]:
		eq(v.contract, 0, "合同降一档")
	eq(k.prestige, 150.0, "威望 -50")
	eq(k.dread, 30.0, "恐惧 -20")
	check(fs.problem(s[1][0], k) != "", "五年内不能再闹")
	check(ev.any(func(e: Dictionary) -> bool: return e.type == "faction_end"))


func test_yield_independence() -> void:
	var s := setup()
	var n := w.realms.size()
	var two: Array = s[1].slice(0, 2)
	fs.accept(faction("independence", two), w.today, [])
	eq(w.realms.size(), n + 2, "两个人各自独立")
	for v in two:
		check(v.realm != "" and w.ruler(v.realm) == v)


func test_yield_claimant() -> void:
	var s := setup()
	var k: Person = s[0]
	var q: Person = w.people["alfred"]
	q.claims = ["realm:wessex"]
	q.birth_day -= 10 * GameDate.YEAR_DAYS
	check(fs.claimants("wessex").has(q), "对王位有宣称的能拥立")
	var f := faction("claimant", s[1].slice(0, 3), q.id)
	fs.accept(f, w.today, [])
	eq(w.ruler("wessex"), q, "换了国王")
	eq(k.realm, "")
	for v in s[1].slice(0, 3):
		check(not w.intrigue.hook_on(v, q).is_empty() and not w.intrigue.hook_on(v, q).strong, "参加的人攥着新国王一个弱把柄")


func revolt(kind := "liberty") -> Array:
	var s := setup()
	var f := faction(kind, s[1])
	var ev := []
	fs.refuse(f, w.today, ev)
	var wars := w.warfare.wars_of(s[0].id)
	eq(wars.size(), 1, "打起来了")
	return [s[0], s[1], wars[0], ev]


func test_revolt_no_tax_one_army() -> void:
	var s := setup()
	var k: Person = s[0]
	var before: Dictionary = w.income(k)
	check(before.from_gold > 0.0)
	var f := faction("liberty", s[1])
	fs.refuse(f, w.today, [])
	var now: Dictionary = w.income(k)
	check(now.from_gold < before.from_gold * 0.5, "造反的不交钱 (%.1f 变成 %.1f)" % [before.from_gold, now.from_gold])
	check(w.warfare.levy_of(k).levy < before.levy, "也不交兵")
	var lead: Person = w.people[f.leader]
	var sum := 0.0
	for v in s[1]:
		sum += fs.troops(v)
		if v != lead:
			check(w.warfare.can_raise(v) != "", "兵都在带头的那里")
	eq(roundf(w.warfare.levy_of(lead).full), roundf(sum), "兵合成一支")
	check(w.warfare.raise(lead, w.today).ok)
	var a := w.warfare.army_of(lead.id)
	eq(a.pool.size(), s[1].size())
	a.levy = a.full * 0.5
	a.gather = 0
	w.warfare.armies[a.id].loc = w.lands_of(lead)[0].id
	w.warfare.disband(a)
	for v in s[1]:
		eq(snappedf(v.levy_ratio, 0.01), 0.5, "一起掉兵")


func test_king_wins() -> void:
	var r := revolt()
	var k: Person = r[0]
	k.dread = 10.0
	w.warfare.end_war(r[2], "defender", w.today, [])
	for v in r[1]:
		eq(v.prisoner_of, k.id, "都关起来了")
		check(Feudal.has_crime(v, w.today))
		eq(Feudal.revoke_tyranny(w, v, w.today), 0.0, "收回他们的地不算暴政")
	eq(k.dread, 30.0, "恐惧 +20")


func test_white_peace_is_crime() -> void:
	var r := revolt()
	w.warfare.end_war(r[2], "white", w.today, [])
	for v in r[1]:
		eq(v.prisoner_of, "")
		check(Feudal.has_crime(v, w.today), "平局: 都算有罪")
		eq(v.contract, 1)


func test_rebel_prisoner_freed_when_war_ends() -> void:
	var r := revolt("independence")
	var k: Person = r[0]
	var war: Dictionary = r[2]
	k.prisoner_of = war.attacker
	k.dungeon = true
	check(w.warfare.hostile(k.id, k.prisoner_of))
	eq(w.realm_of_person(w.people[k.prisoner_of]), k.realm)
	w.warfare.end_war(war, "white", w.today, [])
	eq(k.prisoner_of, "")
	check(not k.dungeon)


func test_rebels_win() -> void:
	var r := revolt("independence")
	var n := w.realms.size()
	w.warfare.end_war(r[2], "attacker", w.today, [])
	eq(w.realms.size(), n + r[1].size(), "打赢了各自独立")


func test_rebels_all_captured() -> void:
	var r := revolt()
	for v in r[1]:
		if v.id != r[2].attacker:
			v.prisoner_of = r[0].id
	w.warfare._war_month(r[2], w.today, [])
	check(r[2].attackers.size() == 1, "被抓的不算在里面了")
	r[2].attackers = []
	r[2].battle = -30.0
	w.warfare._war_month(r[2], w.today, [])
	check(w.warfare.wars_of(r[0].id).is_empty(), "人都没了, 仗打完了")


func test_leader_dies_in_war() -> void:
	var r := revolt()
	var lead: Person = w.people[r[2].attacker]
	w.kill(lead, w.today, [])
	check(w.warfare.wars.has(r[2]), "带头的死了接着打")
	check(r[2].attacker != "" and r[2].attacker != lead.id and r[2].attackers.has(r[2].attacker))


func test_unjust_arrest_sends_early() -> void:
	var s := setup("mercia")
	var k: Person = s[0]
	var f := faction("liberty", s[1].slice(1))
	check(fs.power(f) >= 0.8)
	fs.rng.seed = 3
	var ev := []
	fs.on_unjust_arrest(k, w.today, ev)
	check(not fs.list.has(f), "没理由关人, 够强的派系马上送最后通牒")


func test_force_with_hook() -> void:
	var s := setup()
	var a: Person = s[1][0]
	var b: Person = s[1][1]
	faction("liberty", [a])
	check(not fs.force(a, b, w.today, []).ok, "没把柄不行")
	w.intrigue.give_hook(a, b)
	check(fs.force(a, b, w.today, []).ok)
	check(not fs.leave(b).ok, "十年不能退")


func test_player_leader_decides() -> void:
	var s := setup()
	w.player = s[1][0].id
	var f := faction("liberty", s[1])
	f.discontent = 100.0
	fs.monthly(w.today, [])
	check(fs.list.has(f), "玩家带头的不会自己送")
	check(fs.send(f, w.today, []).ok)
	check(not fs.list.has(f))


func test_player_king_is_asked() -> void:
	var s := setup()
	w.player = s[0].id
	var f := faction("liberty", s[1])
	var ev := []
	fs.send(f, w.today, ev)
	eq(ev[0].type, "ultimatum")
	check(fs.list.has(f), "等玩家回话")
	fs.send(f, w.today, ev)
	check(not w.warfare.wars_of(s[0].id).is_empty(), "过了一个月没回话就打")


func test_new_king_is_shaky() -> void:
	var k := king("wessex")
	eq(k.fresh, 0.0, "开局的国王不算刚继位")
	w.kill(k, w.today, [])
	var n := king("wessex")
	eq(n.fresh, 30.0)
	var v: Person = w.vassals_of(n)[0]
	check(v.opinion_of(n).parts.any(func(x: Array) -> bool: return x[0] == "刚继位" and x[1] == -30))
	for m in 72:
		w.today += 30
		w._monthly(w._month_index(w.today), [])
	check(not n.alive or n.realm != "wessex" or n.fresh < 1.0, "六年就稳了")


func test_ai_waits_first_year() -> void:
	setup()
	fs.off = false
	for i in 20:
		fs.monthly(w.start_day + 200, [])
	check(fs.list.is_empty(), "开局第一年没有派系")
	for i in 4:
		fs.monthly(w.start_day + 400, [])
	check(not fs.against("wessex").is_empty(), "都恨国王, 过了一年就拉起来了")


func test_mood() -> void:
	var york: Dictionary = w.by_id.york
	w.cultures.accept[Cultures.key("norse", "anglo_saxon")] = 0.0  # 接纳度 0, 文化不同扣满 (第 14 块)
	for c in [york, w.by_id.berkshire]:
		w.people[c.lord].mods = {}  # 不算重点和技能、聚落 (第 12、15 块)
		c.places = []
	eq(york.folk, "anglo_saxon", "约克的当地人是英格兰人")
	eq(fs.mood_base(york).total, -35.0, "10 - 30 信仰 - 15 文化")
	eq(fs.mood_base(w.by_id.berkshire).total, 10.0)
	fs.monthly(w.today, [])
	eq(york.mood, 9.5, "每月走 0.5")
	w.realms.wessex.weary = 12.0
	eq(fs.mood_base(w.by_id.berkshire).total, -2.0, "打仗打久了民心低")


func test_peasants_yield() -> void:
	var york: Dictionary = w.by_id.york
	york.mood = -30.0
	var k := king("great_army")
	fs._peasants(w.start_day + 400, [])
	check(fs.list.is_empty(), "开局五年里没有")
	fs._peasants(w.start_day + 6 * GameDate.YEAR_DAYS, [])
	eq(fs.list.size(), 1, "聚起来了")
	var gold: float = w.income(k).own_gold
	w.today = w.start_day + 6 * GameDate.YEAR_DAYS
	fs.accept(fs.list[0], w.today, [])
	eq(w.income(k).own_gold, gold * 0.5, "十年里少交一半钱")
	w.cultures.accept[Cultures.key("norse", "anglo_saxon")] = 0.0
	eq(fs.mood_base(york).total, 9.0, "民心基准 +50, 约克是个镇子 -6")


func uprising() -> Array:
	w.today = w.start_day + 6 * GameDate.YEAR_DAYS
	w.by_id.york.mood = -30.0
	fs._peasants(w.today, [])
	var k := king("great_army")
	fs.refuse(fs.list[0], w.today, [])
	var war: Dictionary = w.warfare.wars_of(k.id)[0]
	return [k, war, w.people[war.attacker]]


func test_uprising_army() -> void:
	var u := uprising()
	eq(u[1].cb, "peasants")
	eq(w.warfare.soldiers(w.warfare.army_of(u[2].id)), 300.0, "一块地聚起 300 人")
	w.warfare._war_month(u[1], w.today, [])
	check(w.warfare.wars.has(u[1]), "带头的没有领地也能打")
	w.warfare._destroy(w.warfare.army_of(u[2].id))
	w.warfare._war_month(u[1], w.today, [])
	check(not w.warfare.wars.has(u[1]), "农民军没了就输了")
	eq(u[2].prisoner_of, u[0].id, "带头的关起来")
	w.cultures.accept[Cultures.key("norse", "anglo_saxon")] = 0.0
	eq(fs.mood_base(w.by_id.york).total, -21.0, "十年民心 +20, 约克是个镇子 -6")


func test_uprising_wins_independence() -> void:
	var u := uprising()
	w.warfare.end_war(u[1], "attacker", w.today, [])
	check(u[2].realm != "" and w.ruler(u[2].realm) == u[2], "信仰文化不一样的地独立了")
	eq(w.by_id.york.lord, u[2].id)
	check(not w.realms.has("great_army"), "维京大军只有约克一块地, 就没了")


func test_uprising_same_culture() -> void:
	var k := king("wessex")
	var c: Dictionary = w.lands_of(k)[0]
	var f := {"id": 1, "realm": "wessex", "kind": "peasants", "leader": "", "members": [], "claimant": "", "discontent": 100.0, "forced": {}, "start": 0, "counties": [c.id]}
	fs.refuse(f, w.today, [])
	var war: Dictionary = w.warfare.wars_of(k.id)[0]
	w.warfare.end_war(war, "attacker", w.today, [])
	eq(c.holder, "wessex", "同一种人不独立")
	check(int(c.relief_until) > w.today, "照要求少交钱")


func test_heir_carries_on() -> void:
	var s := setup()
	var f := faction("liberty", s[1])
	var v: Person = s[1][1]
	w.kill(v, w.today, [])
	check(not f.members.has(v.id), "死了的不在了")
	for id in f.members:
		check(w.people[id].alive)


func test_save_and_load() -> void:
	var s := setup()
	faction("liberty", s[1].slice(0, 3))
	w.by_id.york.mood = -12.5
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(w2.factions.list.size(), 1)
	eq(w2.factions.list[0].members.size(), 3)
	eq(w2.by_id.york.mood, -12.5)
	eq(w2.by_id.york.folk, "anglo_saxon")
	eq(w2.factions.rng.state, fs.rng.state)


func test_save_during_revolt() -> void:
	var r := revolt()
	w.warfare.raise(w.people[r[2].attacker], w.today)
	var w2 := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var war: Dictionary = w2.warfare.wars[w2.warfare.wars.size() - 1]
	check(w2.warfare.is_rebel(r[1][1].id), "读档以后还在造反")
	w2.warfare.end_war(war, "defender", w2.today, [])
	eq(w2.people[r[1][1].id].prisoner_of, r[0].id)


func test_twenty_years_consistent() -> void:
	fs.off = false
	w.council.off = false
	var day := w.start_day
	for m in 20 * 12:
		day += 30
		w.advance(30, day)
		for f in fs.list:
			check(w.realms.has(f.realm) or f.kind == "", "派系的国家还在")
			for id in f.members:
				check(w.people[id].alive, "参加的人活着")
				check(fs.list.filter(func(g: Dictionary) -> bool: return g.members.has(id)).size() == 1, "一个人只在一个派系")
			check(f.kind == "peasants" or f.members.has(f.leader), "带头的在里面")
		for war in w.warfare.wars:
			if war.has("f"):
				check(war.attackers.has(war.attacker), "带头的在打")
		if not failures.is_empty():
			return
