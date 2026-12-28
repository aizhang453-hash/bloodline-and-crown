extends TestCase
## 第 25 块。实际用游戏的日期、议会、老师、活动与存档。
var w: World
var h: Person
var kid: Person
var g: Wardship
var r: Regencies
var ev := []
const Y := GameDate.YEAR_DAYS


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"})
	w.player = w.ruler("wessex").id
	_bind()
	h.gold = 500
	h.prestige = 200


func _bind() -> void:
	h = w.me()
	kid = w.people.aethelhelm
	g = w.wards
	r = w.regency


func reload_world() -> void:
	w = World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	_bind()


func hire(pos: String) -> Person:
	var q := w.household.stranger(h,pos,true,w.household.rng)
	check(w.household.appoint(h,pos,q,w.today).ok)
	return q


func school(age := 8) -> void:
	kid.birth_day = w.today-age*Y
	kid.guardian = h.id
	w._grow(kid,w.today,ev)


func answer(p: Person,key: String,choice: int) -> void:
	check(g.request(h,p,key,ev).ok,key)
	if not g.pending.is_empty():
		var st := g.story(g.pending[0])
		check(not st.is_empty())
		if not st.is_empty():
			check(w.story.tip_of(st,choice)!="")
			w.story.choose(st,choice)
			ev.append_array(st.ctx.events)


func test_book_keeps_lesson() -> void:
	school()
	var old := kid.edu_points
	answer(kid,"verse",1)
	eq(kid.edu_points,old+0.5)
	check(kid.taught.has("patient"))
	check(kid.past[0].text.begins_with("卷首"))
	check(not g.request(h,kid,"verse",ev).ok)


func test_unanswered_lesson_reloads_once() -> void:
	school(10)
	check(g.request(h,kid,"purse",ev).ok)
	check(not g.request(h,kid,"purse",ev).ok)
	reload_world()
	eq(g.pending.size(),1)
	var st := g.story(g.pending[0])
	eq(st.id,"ward_purse")
	w.story.choose(st,0)
	var count := kid.past.size()
	w.story.choose(st,0)
	eq(kid.past.size(),count)
	reload_world()
	check(g.pending.is_empty())


func test_changes_teacher_before_answer() -> void:
	school(13)
	check(g.request(h,kid,"ford",ev).ok)
	var st := g.story(g.pending[0])
	kid.guardian = "alfred"
	w.story.choose(st,2)
	check(not kid.decision_used.has("lesson_ford"))
	check(g.pending.is_empty())
	answer(kid,"ford",2)


func test_birthdays_and_adulthood() -> void:
	school(15)
	g.monthly(ev)
	eq(g.pending.size(),1)
	if not g.pending.is_empty():
		eq(g.pending[0].kind,"seal")
		w.story.choose(g.story(g.pending[0]),2)
	g.monthly(ev)
	check(g.pending.is_empty())
	w.today += Y
	w._come_of_age(kid,w.today,ev)
	check(kid.education.size()>0 and kid.personality().size()==3)
	check(not g.request(h,kid,"seal",ev).ok)


func test_nurse_three_memories() -> void:
	check(not g.request(h,kid,"word",ev).ok)
	var q := hire("nurse")
	for age in [1,4,7]:
		kid.birth_day = w.today-age*Y
		answer(kid,g.episode(kid,true),1)
	eq(h.prestige,215.0)
	eq(kid.past[0].who,q.id)
	kid.birth_day = w.today-10*Y
	check(not g.attends(h,kid))


func test_nurse_leaving_cancels_pending() -> void:
	var q := hire("nurse")
	check(g.request(h,kid,"word",ev).ok)
	w.kill(q,w.today,ev)
	check(g.pending.is_empty())
	check(not g.request(h,kid,"word",ev).ok)


func test_court_tutor_fills_in() -> void:
	school()
	kid.guardian = ""
	check(g.teacher(kid)==null)
	check(not g.request(h,kid,"verse",ev).ok)
	var tutor := hire("tutor")
	eq(g.teacher(kid),tutor)
	answer(kid,"verse",0)
	eq(kid.past[0].who,tutor.id)


func test_lessons_use_teachers_traits_and_cooldown() -> void:
	school()
	kid.taught.clear()
	h.traits = ["just","patient","brave"]
	var old := w.rng.state
	check(not g.influence(h,kid,"lazy").ok)
	check(g.influence(h,kid,"just").ok)
	eq(old,w.rng.state)
	check(not g.influence(h,kid,"patient").ok)
	reload_world()
	check(not g.influence(h,kid,"patient").ok)
	w.today += 2*Y
	check(g.influence(h,kid,"patient").ok)


func guest() -> Person:
	var foe := w.ruler("gwynedd")
	var p := w.household.hostage_pick(foe)
	w.household.take_hostage(h,foe,w.today,ev)
	eq(p.hostage_of,h.realm)
	return p


func test_guest_education_endures() -> void:
	var p := guest()
	check(p.guardian=="")
	check(g.teach_guest(h,p,h).ok)
	var old := p.edu_points
	answer(p,g.episode(p),1)
	eq(p.edu_points,old+0.5)
	check(w.household.send_home(h,p,w.today,ev,true).ok)
	check(p.guardian=="" and p.hostage_of=="")
	check(not g.teach_guest(h,p,h).ok)
	check(not w.household.send_home(h,p,w.today,ev,true).ok)
	reload_world()
	eq(w.people[p.id].edu_points,old+0.5)


func test_hostage_keeps_friend() -> void:
	var p := guest()
	kid.birth_day = p.birth_day
	answer(p,"letter",1)
	check(kid.friends.has(p.id))
	p.birth_day = w.today-16*Y
	w.household._check_hostages(w.today,ev)
	check(p.hostage_of=="")
	eq(kid.bond(p.id),"朋友")
	eq(p.bond(kid.id),"朋友")


func test_home_letter_and_return() -> void:
	var q := guest()
	var dad: Person = w.people[q.father]
	answer(q,"letter",0)
	check(dad.memories.any(func(m: Dictionary) -> bool: return m.text=="捎回家书"))
	check(not g.request(h,q,"letter",ev).ok)
	var p := guest()
	answer(p,"letter",2)
	eq(p.hostage_of,"")
	check(ev.any(func(e: Dictionary) -> bool: return e.type=="hostage_home" and e.person==p.id))


func test_guest_nurse_and_tutor() -> void:
	var p := guest()
	p.birth_day = w.today-8*Y
	var q := hire("tutor")
	hire("nurse")
	eq(w.household.tutor_for(p),q)
	w.household._look_after()
	check(p.care>0)
	answer(p,"winter",1)
	check(g.request(h,p,"letter",ev).ok)
	w.household.send_home(h,p,w.today,ev)
	check(g.pending.is_empty())


func test_ward_limit() -> void:
	var p := guest()
	for i in 3:
		var t := w._new_child(h,h.living_spouse(),w.today-8*Y)
		t.guardian = h.id
	check(not g.teach_guest(h,p,h).ok)


func minor(years := 12) -> Person:
	h.birth_day = w.today-years*Y
	var q: Person = w.people.alfred
	q.traits = ["ambitious","brave","patient"]
	r.check(h,ev,q.id)
	eq(r.current(h).agent,q.id)
	return q


func delay() -> Person:
	var q := minor(15)
	r.current(h).power = 78
	w.today = h.birth_day+16*Y
	r.daily(ev)
	check(r.current(h).delayed)
	return q


func test_handover_on_birthday() -> void:
	minor()
	w.today = h.birth_day+16*Y-1
	r.daily(ev)
	check(not r.current(h).is_empty())
	w.advance(1,w.today+1)
	check(r.current(h).is_empty())


func test_weak_ambitious_and_powerful_loyal() -> void:
	minor()
	r.current(h).power = 69
	w.today = h.birth_day+16*Y
	r.daily(ev)
	check(r.current(h).is_empty())
	var q := minor()
	q.traits = ["just","patient"]
	q.remember(h.id,"扶养",150,w.today+20*Y,true)
	r.current(h).power = 89
	w.today = h.birth_day+16*Y
	r.check(h,ev)
	check(r.current(h).is_empty())


func test_automatic_at_eighteen_after_save() -> void:
	delay()
	h.prestige = 0
	w.today = h.birth_day+18*Y-1
	reload_world()
	check(r.current(h).delayed)
	w.advance(1,w.today+1)
	check(r.current(h).is_empty())
	check(not r.negotiate(h,ev).ok)


func test_counsel_hands_on() -> void:
	minor()
	var old := int(h.base_skills.get("stewardship",0))
	check(g.request(h,h,"counsel",ev).ok)
	reload_world()
	var st := g.story(g.pending[0])
	eq(st.id,"ward_counsel")
	w.story.choose(st,0)
	eq(h.base_skills.stewardship,old+1)
	eq(r.current(h).power,35)
	check(not g.request(h,h,"counsel",ev).ok)


func test_lord_can_negotiate() -> void:
	var q := delay()
	h.prestige = 24
	check(not r.negotiate(h,ev).ok)
	h.prestige = 25
	var old := q.prestige
	check(r.negotiate(h,ev).ok)
	eq(h.prestige,0.0)
	eq(q.prestige,old+25)
	check(not r.negotiate(h,ev).ok)
	check(r.current(h).is_empty())


func test_council_and_reload() -> void:
	var q := delay()
	var vote := r.backing(h)
	check(vote.members.size()>=3)
	check(not vote.members.has(q))
	check(not r.persuade(h,q,ev).ok)
	var first: Person = vote.members.front()
	check(r.persuade(h,first,ev).ok)
	check(not r.persuade(h,first,ev).ok)
	reload_world()
	var before := r.backing(h)
	eq(before.yes,1)
	for i in range(1,before.need):
		check(r.persuade(h,before.members[i],ev).ok)
	check(r.current(h).is_empty())
	check(h.stress>0)


func test_replaced_councillor_cannot_vote() -> void:
	delay()
	var q: Person = r.backing(h).members.front()
	var seat := w.council.seat_of(h,q)
	check(r.persuade(h,q,ev).ok)
	w.council.council_of(h)[seat].who = ""
	eq(r.backing(h).yes,0)
	check(not r.persuade(h,q,ev).ok)


func test_extending_cannot_survive_regent_death() -> void:
	var q := delay()
	w.kill(q,w.today,ev)
	check(r.current(h).is_empty())


func test_minor_gets_new_regent() -> void:
	var q := minor()
	w.kill(q,w.today,ev)
	check(r.current(h).agent != q.id)
	check(w.living.has(r.current(h).agent))
	check(not r.current(h).delayed)


func test_review_and_annual_restriction() -> void:
	minor()
	r.current(h).power = 73
	check(r.review(h,ev).ok)
	eq(r.current(h).power,58)
	check(not r.review(h,ev).ok)
	reload_world()
	check(not r.review(h,ev).ok)
	w.today += Y
	check(r.review(h,ev).ok)
	eq(r.current(h).power,52)


func test_minor_real_succession() -> void:
	var q: Person = r.candidates(h).filter(func(t:Person)->bool:return t.id!="alfred").front()
	check(r.appoint(h,q).ok)
	w.kill(w.people.alfred,w.today,ev)
	w.kill(h,w.today,ev)
	var next := w.ruler("wessex")
	check(not next.adult(w.today))
	eq(r.current(next).get("agent",""),q.id)
	check(not r.active.has(h.id))
	check(not r.designated.has(h.id))


func test_temporary_regency_abroad_only() -> void:
	var q: Person = w.people.alfred
	check(r.appoint(h,q).ok)
	h.journey = {"at":"wiltshire","kind":"pilgrim","act":1,"path":[]}
	w.activities.roads[h.id] = true
	r.daily(ev)
	check(r.current(h).is_empty())
	h.journey.at = "rome"
	r.daily(ev)
	check(r.current(h).trip)
	eq(r.current(h).agent,q.id)
	check(not r.review(h,ev).ok)
	h.journey.at = "wiltshire"
	r.daily(ev)
	check(r.current(h).is_empty())


func test_old_save_minority() -> void:
	h.birth_day = w.today-9*Y
	var d := w.to_save()
	d.erase("wards")
	d.erase("regency")
	w = World.from_save(JSON.parse_string(JSON.stringify(d,"",false,true)))
	_bind()
	check(not r.current(h).is_empty())
	check(g.pending.is_empty())
	check(not w.wards.request(h,h,"word",ev).ok)
