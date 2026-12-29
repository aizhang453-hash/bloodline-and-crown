extends TestCase
## 从真实交情和继承事件走到葬礼。读档前后都只通过当事人的编号联系。
const YEAR := GameDate.YEAR_DAYS
const FIRST := "冰河解冻时一同修桥"
const LATER := "饥年互借种粮"
var w: World
var dead: Person
var friend: Person
var heir: Person
var kid: Person


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	dead = w.ruler("wessex")
	friend = w.ruler("mercia")
	w.player = dead.id


func _befriend() -> void:
	check(w.bonds.make_friends(dead, friend, FIRST))
	check(w.bonds.deepen(dead, friend, LATER))


func _inherit() -> void:
	w.kill(dead, w.today, [])
	heir = w.ruler("wessex")
	w.player = heir.id
	kid = w.people.aethelhelm
	kid.birth_day = w.today - 9 * YEAR
	kid.guardian = kid.mother
	for p: Person in w.living.values():
		if p.guardian == friend.id:
			p.guardian = ""


func _waiting() -> void:
	_befriend()
	_inherit()
	check(w.memory.funeral(heir, dead, false).ok)
	eq(_stage(), "waiting")


func _stage() -> String:
	return w.memory.s.friends.get(dead.id, {}).get("stage", "")


func _reload() -> void:
	w = World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	dead = w.people[dead.id]
	friend = w.people[friend.id]
	heir = w.me()
	kid = w.people[kid.id]


func _opinion(target: int) -> void:
	var value := 0
	for part in friend.opinion_of(heir).parts:
		value += int(part[1])
	friend.remember(heir.id, "往日相处", target - value, w.today + YEAR)
	eq(friend.opinion_of(heir).total, target)


func test_old_friend_keeps_both_origins_after_the_diary_fills() -> void:
	_befriend()
	for i in Bonds.LIMIT + 1:
		w.bonds.pair(dead, friend, "gift", "岁末回礼 %d" % i, w.today)
	eq(dead.past.size(), Bonds.LIMIT)
	_inherit()
	eq(heir.id, "alfred", "威塞克斯按长幼由弟弟继位")
	var link: Dictionary = w.memory.s.friends.get(dead.id, {})
	eq(link.get("owner"), heir.id)
	eq(link.get("who"), friend.id)
	has_text(link.get("cause", ""), FIRST)
	has_text(link.get("cause", ""), LATER)
	_reload()
	check(w.memory.can_mourn(friend, dead))
	has_text(w.bonds.cause_of(friend,dead.id), FIRST)
	has_text(w.bonds.cause_of(dead,friend.id), LATER)
	check(w.memory.funeral(heir, dead, false).ok)
	_reload()
	var story := w.memory.story(dead.id)
	has_text(story.get("text", ""), FIRST)
	has_text(story.get("text", ""), LATER)


func test_elected_stranger_does_not_inherit_old_friend() -> void:
	dead = w.ruler("east_anglia")
	w.player = dead.id
	for child: Person in w.children_of(dead):
		if child.alive:
			w.kill(child, w.today, [])
	_befriend()
	var events := []
	w.kill(dead, w.today, events)
	check(events.any(func(e: Dictionary) -> bool: return e.type == "extinct" and e.dead == dead.id))
	w.player = w.ruler("east_anglia").id
	eq(w.memory.s.friends.get(dead.id, {}).get("owner", ""), "")
	check(not w.memory.answer(w.me(), dead.id, "keep").ok)


func test_ordinary_friend_does_not_become_a_best_friend() -> void:
	check(w.bonds.make_friends(dead, friend, FIRST))
	_inherit()
	check(w.memory.funeral(heir, dead, false).ok)
	check(not w.memory.s.friends.has(dead.id))
	check(w.memory.story(dead.id).is_empty())


func test_unburied_and_wrong_recipient_cannot_answer() -> void:
	_befriend()
	_inherit()
	heir.gold = 14.0
	check(not w.memory.funeral(heir, dead, true).ok)
	check(w.memory.story(dead.id).is_empty())
	check(not w.memory.answer(heir, dead.id, "keep").ok)
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(_stage(), "before")
	eq(kid.guardian, kid.mother)
	heir.gold = 30.0
	check(w.memory.funeral(heir, dead, true).ok)
	check(not w.memory.funeral(heir, dead, true).ok)
	eq(heir.gold, 15.0)
	check(not w.memory.answer(w.people.aethelswith, dead.id, "leave").ok)
	check(not w.memory.answer(heir, dead.id, "teach").ok)
	eq(_stage(), "waiting")


func test_keep_then_ask_after_reload() -> void:
	_waiting()
	check(w.memory.answer(heir, dead.id, "keep").ok)
	_reload()
	eq(_stage(), "keep")
	eq(kid.guardian, kid.mother)
	_opinion(-20)
	kid.birth_day = w.today - 6 * YEAR
	check(w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, friend.id)
	eq(_stage(), "taught")
	_reload()
	eq(kid.guardian, friend.id)
	var other: Person = w.people.aethelwold
	other.birth_day = w.today - 8 * YEAR
	var old := other.guardian
	check(not w.memory.answer(heir, dead.id, "teach", other.id).ok)
	eq(other.guardian, old)
	eq(_stage(), "taught")


func test_child_ruler_can_ask_in_person() -> void:
	w.people.alfred.birth_day = w.today - 12 * YEAR
	_waiting()
	check(not heir.adult(w.today))
	_opinion(40)
	check(w.memory.answer(heir, dead.id, "teach", heir.id).ok)
	eq(_stage(), "taught")
	eq(heir.guardian, friend.id)


func test_leaving_friendship_does_not_settle_inherited_grievance() -> void:
	var foe := w.ruler("alba")
	w.bonds.offend(dead, foe, "渡口争执", w.today)
	check(w.bonds.deepen(dead, foe, "撕毁和书"))
	_waiting()
	check(w.memory.answer(heir, dead.id, "leave").ok)
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(_stage(), "leave")
	eq(kid.guardian, kid.mother)
	eq(w.bonds.letters.size(), 1)
	if not w.bonds.letters.is_empty():
		var letter: Dictionary = w.bonds.letters[0]
		eq(letter.owner, heir.id)
		eq(letter.who, foe.id)
		has_text(w.bonds.story(letter).text, "撕毁和书")
	check(w.warfare.wars.is_empty())


func test_cold_reply_ends_request_without_creating_rivals() -> void:
	_waiting()
	_opinion(-21)
	check(w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(_stage(), "refused")
	check(not heir.rivals.has(friend.id) and not friend.rivals.has(heir.id))
	_opinion(50)
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, kid.mother)
	eq(_stage(), "refused")


func test_existing_rival_refuses_without_becoming_a_nemesis() -> void:
	_waiting()
	w.bonds.offend(heir, friend, "牧地争执", w.today)
	_opinion(40)
	check(w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(_stage(), "refused")
	eq(friend.bond(heir.id), "仇敌")
	eq(heir.bond(friend.id), "仇敌")
	eq(kid.guardian, kid.mother)


func _blocked() -> void:
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, kid.mother)
	eq(_stage(), "keep")


func test_travel_hostage_prison_and_age_allow_later_retry() -> void:
	_waiting()
	_opinion(50)
	check(w.memory.answer(heir, dead.id, "keep").ok)
	for p: Person in [friend, kid]:
		p.prisoner_of = w.ruler("alba").id
		_blocked()
		p.prisoner_of = ""
		p.journey = {"away":true, "to":"york", "until":w.today + 30}
		_blocked()
		p.journey = {}
		p.hostage_of = "alba"
		_blocked()
		p.hostage_of = ""
	for age in [5, 16]:
		kid.birth_day = w.today - age * YEAR
		_blocked()
	kid.birth_day = w.today - 15 * YEAR
	check(w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, friend.id)


func test_full_teacher_and_unrelated_child() -> void:
	_waiting()
	_opinion(50)
	var pupils := []
	for i in 3:
		var pupil := w._new_child(friend, w.people[friend.spouse], w.today - (7 + i) * YEAR)
		pupil.guardian = friend.id
		pupils.append(pupil)
	eq(w.wards_of(friend), 3)
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, kid.mother)
	pupils[0].guardian = ""
	check(not w.memory.answer(heir, dead.id, "teach", pupils[0].id).ok)
	eq(pupils[0].guardian, "")
	eq(_stage(), "waiting")
	check(w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(w.wards_of(friend), 3)
	eq(kid.guardian, friend.id)


func test_dead_student_or_teacher_cannot_be_assigned() -> void:
	_waiting()
	_opinion(50)
	var other: Person = w.people.aethelwold
	other.birth_day = w.today - 10 * YEAR
	w.kill(other, w.today, [])
	check(not w.memory.answer(heir, dead.id, "teach", other.id).ok)
	eq(_stage(), "waiting")
	w.kill(friend, w.today, [])
	check(not w.memory.answer(heir, dead.id, "teach", kid.id).ok)
	eq(kid.guardian, kid.mother)


func test_court_of_unlanded_friend_blocks_lesson_during_war() -> void:
	friend = w._new_child(friend,w.people[friend.spouse],w.today-20*YEAR)
	friend.court = "r:alba"
	_waiting()
	_opinion(50)
	check(w.memory.answer(heir, dead.id, "keep").ok)
	w.warfare.wars.append({"attackers":[heir.id],"defenders":[w.ruler("alba").id]})
	eq(w.memory.lesson_problem(heir,dead.id,kid),"双方仍在交战")
	_blocked()
	w.warfare.wars.clear()
	check(w.memory.answer(heir,dead.id,"teach",kid.id).ok)
	eq(w.wards.teacher(kid),friend)


func test_letter_title_and_early_save_with_no_date() -> void:
	check(w.bonds.make_friends(dead,friend,Bonds.TITLES["return"]))
	check(w.bonds.deepen(dead,friend,"立誓彼此相助"))
	dead.origins[friend.id].erase("first_day")
	_inherit()
	var past := w.memory.account(dead.id)
	has_text(past,"修桥")
	has_text(past,"立誓彼此相助")
	check(not past.contains(" 年，"))
	check(w.memory.funeral(heir,dead,false).ok)
	var old := w.memory.story(dead.id)
	check(w.memory.answer(heir,dead.id,"leave").ok)
	w.memory._respond(old.ctx,"pick")
	check(old.ctx.events.is_empty())
