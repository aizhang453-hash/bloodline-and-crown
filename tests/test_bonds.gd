extends TestCase
## 往事取自真正发生过的事。跳日历只推进书信，不在这里模拟别的系统。
var w: World
var g: Bonds
var a: Person
var b: Person
var c: Person


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	g = w.bonds
	a = w.ruler("wessex")
	b = w.ruler("mercia")
	c = w.ruler("alba")
	w.player = a.id
	a.gold = 60.0


func _take(i: int) -> String:
	var st := g.story(g.letters[0])
	check(w.story.can_choose(st, i))
	return w.story.choose(st, i)


func _pass(years: int) -> void:
	w.today += years * Bonds.YEAR
	g.monthly(w.today, [])


func _inherit() -> Person:
	g.offend(a, b, "争夺渡口", w.today)
	check(g.deepen(a, b, "焚毁和书"))
	var events := []
	w.kill(a, w.today, events)
	var heir := w.ruler("wessex")
	w.player = heir.id
	eq(events.filter(func(e: Dictionary) -> bool: return e.type == "bond_letter").size(), 1)
	eq(g.letters.size(), 1)
	eq(g.letters[0].owner, heir.id)
	eq(g.letters[0].who, b.id)
	var st := g.story(g.letters[0])
	eq(st.options.size(), 3)
	has_text(st.text, "争夺渡口")
	has_text(st.text, "焚毁和书")
	check(heir.bond(b.id) == "" and b.nemesis == "")
	return heir


func test_best_friend_and_rival_are_exclusive() -> void:
	check(not g.deepen(a, b, "无中生有"))
	w.lifestyle.befriend(a, b)
	check(g.deepen(a, b, "同守一城"))
	eq(a.best_friend, b.id)
	eq(b.bond(a.id), "挚友")
	check(b.opinion_of(a).parts.has(["挚友",120]))
	w.lifestyle.befriend(a, c)
	check(not g.deepen(a, c, "二次立誓"))
	g.offend(a, b, "争执", w.today)
	check(not b.friends.has(a.id) and not a.friends.has(b.id))
	eq(a.best_friend, "")
	eq(b.best_friend, "")
	check(not g.make_friends(a, b, "不曾和解"))
	check(b.opinion_of(a).parts.has(["仇敌",-60]))
	check(g.deepen(a, b, "旧怨"))
	check(a.opinion_of(b).parts.has(["死敌",-120]))
	g.offend(a, c, "另一桩事", w.today)
	check(not g.deepen(a, c, "再立誓"))
	eq(a.nemesis, b.id)


func test_real_work_skill() -> void:
	var q := w.council.member(a, "chancellor")
	check(q != null)
	q.base_skills.diplomacy = 15
	var raw := q.skill("diplomacy", w.today)
	w.lifestyle.befriend(a, q)
	eq(w.council.work_skill(a,q,"chancellor"), roundi(raw * 1.2))
	check(g.deepen(a,q,"约定"))
	eq(w.council.work_skill(a,q,"chancellor"), roundi(raw * 1.3))
	g.offend(a,q,"断交",w.today)
	eq(w.council.work_skill(a,q,"chancellor"), roundi(raw * 0.8))
	check(g.deepen(a,q,"绝交"))
	eq(w.council.work_skill(a,q,"chancellor"), roundi(raw * 0.7))
	eq(q.skill("diplomacy", w.today), raw)


func test_bridge_return_and_old_friend() -> void:
	var ev := []
	check(g.write_to(a,b,ev).ok)
	eq(ev.size(), 1)
	eq(g.letters.front().kind, "bridge")
	check(not g.write_to(a,c,[]).ok)
	var st := g.story(g.letters[0])
	w.story.choose(st,1)
	eq(a.gold, 50.0)
	w.story.choose(st,1)
	eq(a.gold, 50.0, "只付一次")
	check(not g.write_to(a,c,[]).ok)
	_pass(1)
	eq(g.letters.front().kind, "return")
	_take(1)
	eq(a.bond(b.id),"朋友")
	_pass(1)
	check(g.letters.is_empty())
	_pass(1)
	eq(g.letters.front().kind, "friend")
	_take(1)
	eq(a.bond(b.id),"挚友")
	eq(g.topic(a,b),"best")
	check(g.write_to(a,b,[]).ok)
	var old := b.gold
	_take(1)
	eq(b.gold, old + 12.0)
	eq(a.gold, 38.0)


func test_old_grievance_leave() -> void:
	var heir := _inherit()
	heir.stress = 40
	_take(0)
	eq(heir.stress, 30.0)
	eq(heir.bond(b.id), "")
	check(w.warfare.wars.is_empty() and g.letters.is_empty())


func test_old_grievance_pursue() -> void:
	var heir := _inherit()
	_take(1)
	eq(b.bond(heir.id), "仇敌")
	check(w.warfare.wars.is_empty())
	eq(a.nemesis, "")
	eq(heir.nemesis, "")


func test_old_grievance_minor() -> void:
	w.people.alfred.birth_day = w.today - Bonds.YEAR * 12
	var heir := _inherit()
	_take(1)
	check(heir.rivals.is_empty() and not g.vows.is_empty())
	var copy := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	copy.today += Bonds.YEAR * 4
	copy.bonds.monthly(copy.today, [])
	check(copy.bonds.vows.is_empty())
	eq(copy.me().bond(b.id), "仇敌")
	check(copy.warfare.wars.is_empty())


func test_old_grievance_peace() -> void:
	var heir := _inherit()
	heir.gold = 15
	var st := g.story(g.letters[0])
	eq(w.story.cost_of(st, 2), 15)
	heir.gold = 0
	check(not w.story.can_choose(st, 2))
	heir.gold = 15
	b.remember(heir.id,"愿意和解",100,w.today+3600)
	var cash := b.gold
	_take(2)
	eq(heir.gold, 0.0)
	eq(b.gold, cash + 15)
	eq(heir.bond(b.id), "")
	check(w.warfare.wars.is_empty() and g.letters.is_empty())


func test_old_grievance_no_gold() -> void:
	var heir := _inherit()
	heir.gold = 0
	heir.stress = 10
	var cash := b.gold
	b.remember(heir.id, "愿意和解", 100, w.today + 3600)
	var st := g.story(g.letters[0])
	for i in 3:
		check(w.story.can_choose(st, i))
	has_text(st.options[2].label, "调停")
	_take(2)
	eq(heir.gold, 0.0)
	eq(b.gold, cash)
	eq(heir.stress, 25.0)
	eq(heir.bond(b.id), "")
	check(w.warfare.wars.is_empty() and g.letters.is_empty())
	eq(heir.past[0].kind, "peace")


func test_no_gold_can_help_bridge() -> void:
	a.gold = 0
	a.stress = 5
	check(g.write_to(a, b, []).ok)
	_take(1)
	eq(a.stress, 15.0)
	eq(a.gold, 0.0)
	_pass(1)
	eq(g.letters[0].kind, "return")
	_take(1)
	eq(a.bond(b.id), "朋友")


func test_no_ghost_enemy() -> void:
	_inherit()
	var st := g.story(g.letters[0])
	w.kill(b,w.today,[])
	check(g.letters.is_empty())
	w.story.choose(st,1)
	check(w.me().rivals.is_empty() and w.warfare.wars.is_empty())


func test_grievance_keeps_cause_through_reload() -> void:
	g.offend(a, b, "争夺渡口", w.today)
	g.deepen(a, b, "撕毁和书")
	for i in 30:
		g.note(a, c, "battle", "一场仗", w.today)
	var copy := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var ev := []
	copy.kill(copy.me(), copy.today, ev)
	copy.player = copy.ruler("wessex").id
	var st := copy.bonds.story(copy.bonds.letters.front())
	has_text(st.text, "争夺渡口")
	has_text(st.text, "撕毁和书")
	eq(st.options.size(), 3)


func test_pending_survives_save() -> void:
	_inherit()
	var copy := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(copy.bonds.letters, g.letters)
	var st := copy.bonds.story(copy.bonds.letters.front())
	copy.story.choose(st,1)
	eq(copy.me().bond(b.id),"仇敌")
	check(copy.bonds.letters.is_empty())
	eq(g.letters.size(),1)


func test_appeasement_is_gradual() -> void:
	g.offend(a,b,"旧事",w.today)
	check(g.deepen(a,b,"相争"))
	b.remember(a.id,"有人说和",250,w.today+8000)
	check(g.write_to(a,b,[]).ok)
	_take(1)
	eq(a.bond(b.id),"仇敌")
	eq(b.nemesis,"")
	w.today += Bonds.INTERVAL
	check(g.write_to(a,b,[]).ok)
	_take(1)
	eq(a.bond(b.id),"")
	eq(a.gold,30.0)
	check(g.make_friends(a,b,"冰释前嫌"))


func test_rejection_returns_money() -> void:
	g.offend(a,b,"失约",w.today)
	b.traits.erase("forgiving")
	b.remember(a.id,"积怨",-180,w.today+2000)
	check(g.write_to(a,b,[]).ok)
	has_text(_take(1),"奉还")
	eq(a.gold,60.0)
	eq(a.bond(b.id),"仇敌")


func test_loss_of_best_friend() -> void:
	w.lifestyle.befriend(a,b)
	g.deepen(a,b,"誓约")
	w.kill(b,w.today,[])
	eq(a.best_friend,"")
	check(not a.friends.has(b.id))
	check(a.stress > 0)
	_pass(1)
	eq(g.letters.front().kind,"grief")
	var copy := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(copy.bonds.letters,g.letters)
	var before := a.stress
	_take(0)
	check(a.stress < before)


func test_victim_can_respond_after_release() -> void:
	a.prisoner_of = b.id
	check(not g.write_to(a,b,[]).ok)
	w.release(b,a,w.today)
	eq(g.topic(a,b),"freed")
	check(g.write_to(a,b,[]).ok)
	_take(2)
	eq(a.bond(b.id),"仇敌")
	check(not w.lifestyle.scheme_problem(a,b,"friend").is_empty())


func test_gift_followup_not_duplicated() -> void:
	b.gold = 100
	check(w.gift(b,a,w.today).ok)
	eq(g.topic(a,b),"gift")
	check(g.write_to(a,b,[]).ok)
	_take(2)
	_pass(1)
	check(g.letters.is_empty())


func test_record_bound_and_old_format() -> void:
	w.lifestyle.befriend(a,b,"最初相识")
	for i in 55:
		g.note(a,c,"gift","赠礼",w.today+i)
	eq(a.past.size(),Bonds.LIMIT)
	eq(a.origins[b.id].text,"最初相识")
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	var back := World.from_save(d)
	eq(back.me().past,a.past)
	eq(back.me().origins,a.origins)
	for p in d.people:
		for key in ["past","origins","rivals","nemesis","best_friend"]:
			p.erase(key)
	d.erase("letters")
	d.erase("vows")
	var old := World.from_save(d)
	eq(old.me().bond(b.id),"朋友")
	check(old.me().past.is_empty() and old.me().origins.is_empty())
	eq(old.rng.state, w.rng.state)


func test_letter_follows_family_and_history() -> void:
	var wife: Person = w.people[a.spouse]
	var brother: Person = w.people.alfred
	eq(g.topic(a, wife), "spouse")
	eq(g.topic(a, brother), "home")
	check(g.write_to(a, wife, []).ok)
	_take(1)
	eq(g.topic(a, wife), "friend")
	g.note(a, brother, "gift", "收到馈赠", w.today)
	eq(g.topic(a, brother), "gift")
	eq(w.relation(a, wife), "妻子")


func test_role_letters() -> void:
	w.household._arrive(a, w.today, [])
	var roles := {}
	for v: Person in w.vassals_of(a) + w.household.at_court(a) + [c]:
		if not v.adult(w.today) or v == a:
			continue
		var kind := g.topic(a, v)
		if kind in ["ledger", "boundary", "guest", "verse"] and not roles.has(kind):
			roles[kind] = v
	for kind in ["ledger", "boundary", "guest", "verse"]:
		check(roles.has(kind), kind)
		if roles.has(kind):
			var q: Person = roles[kind]
			var old := a.stress
			check(g.write_to(a, q, []).ok)
			eq(g.story(g.letters.front()).title, Bonds.TITLES[kind])
			_take(1)
			eq(a.bond(q.id), "朋友")
			check(a.stress > old)
			w.today += Bonds.INTERVAL


func test_childhood_reunion() -> void:
	a.birth_day = w.today - 10 * Bonds.YEAR
	b.birth_day = w.today - 11 * Bonds.YEAR
	w.lifestyle.befriend(a,b,"儿时相伴")
	check(not g.can_deepen(a,b))
	check(not g.write_to(a,b,[]).ok)
	_pass(6)
	eq(g.letters.front().kind,"child")
	_take(1)
	eq(b.bond(a.id),"挚友")
