extends TestCase
## 只走文化月份，隔离税收和战争的随机影响。威塞克斯可从坎特伯雷出发去萨迈拉。
var w: World
var p: Person
var e: CulturalExchange


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"}, false, ["persia"])
	w.player = w.ruler("wessex").id
	_bind()
	p.gold = 100.0
	p.piety = 150.0
	p.tongues.append("arabic")
	w.cultures.all.anglo_saxon.focus = "plough"


func _bind() -> void:
	p = w.me()
	e = w.cultures.exchange


func _snapshot() -> Dictionary:
	return JSON.parse_string(JSON.stringify(w.to_save(), "", false, true))


func _months(n: int) -> void:
	for i in n:
		var date := GameDate.from_day(w.today)
		var month := int(date[1]) % 12 + 1
		w.today = GameDate.to_day(int(date[0]) + (1 if month == 1 else 0), month, 1)
		w.cultures.monthly(w.today, [])


func _envoy() -> Person:
	var q := w.council.make_local(p, "chancellor", w.rng)
	w.council._bring_in(p, q)
	q.tongues.append("arabic")
	return q


func _chaplain(opinion: int) -> Person:
	var q := w.council.member(p, "chaplain")
	var raw := 0
	for part in q.opinion_of(p).parts:
		raw += int(part[1])
	q.remember(p.id, "此前的交往", opinion - raw, w.today + 3 * GameDate.YEAR_DAYS)
	eq(q.opinion_of(p).total, opinion)
	return q


func _book() -> void:
	var r := e.start(p, "arabic", "stars", p.id, "book", false)
	check(r.ok, r.text)


func _refuse(who: String, inv := "stars", mode := "book", aid := false) -> void:
	var before := [p.gold, p.piety]
	check(not e.start(p, "arabic", inv, who, mode, aid).ok, inv)
	eq([p.gold, p.piety], before, "申请未通过不能扣费")
	check(e.job(p).is_empty())


func _neighbor(folk: String) -> String:
	# 在西边地图的一处边境建立另一条交流途径，保留原有的跨区路线。
	for c: Dictionary in w.counties_of(p.realm):
		if c.id == "canterbury":
			continue
		for id in c.neighbors:
			var other: Dictionary = w.by_id[id]
			if other.holder != p.realm and other.id != "samarra":
				w.cultures.turn(other, folk)
				return other.id
	check(false, "需要一处陆地邻境")
	return ""


func test_book_studies_in_parallel_with_cultural_focus() -> void:
	check(w.cultures.head_of(p.culture) != p)
	var route: Dictionary = e.routes(p).get("arabic", {})
	eq(route.get("a"), "canterbury")
	eq(route.get("b"), "samarra")
	var x: Dictionary = w.cultures.all[p.culture]
	var plough := float(x.progress.plough)
	_book()
	eq(p.gold, 82.0)
	check(not e.start(p, "arabic", "chronicle", p.id, "craft", false).ok)
	eq(p.gold, 82.0)
	_months(1)
	var job := e.job(p)
	eq(job.source, "arabic")
	eq(job.who, p.id)
	eq(job.inv, "stars")
	eq(job.mode, "book")
	check(not job.aid and job.gain > 0.0)
	eq(job.months, 1)
	check(float(x.progress.stars) >= float(job.gain))
	check(x.focus == "plough" and float(x.progress.plough) > plough)
	_months(10)
	eq(e.job(p).months, 11)
	_months(1)
	check(e.job(p).is_empty())
	eq([p.gold, p.piety], [82.0, 150.0])


func test_craft_runs_eighteen_working_months() -> void:
	var q := _envoy()
	check(e.start(p, "arabic", "stars", q.id, "craft", false).ok)
	eq(p.gold, 70.0)
	_months(17)
	eq(e.job(p).months, 17)
	eq(e.job(p).mode, "craft")
	_months(1)
	check(e.job(p).is_empty())
	eq(p.gold, 70.0)


func test_payments_require_full_amount_in_selected_currency() -> void:
	_chaplain(20)
	p.gold = 17.0
	_refuse(p.id)
	p.gold = 29.0
	_refuse(p.id, "stars", "craft")
	p.piety = 59.0
	_refuse(p.id, "stars", "book", true)
	p.piety = 89.0
	_refuse(p.id, "stars", "craft", true)


func test_chaplain_can_back_either_project_without_gold() -> void:
	_chaplain(0)
	p.gold = 0.0
	check(e.start(p, "arabic", "stars", p.id, "book", true).ok)
	check(e.job(p).aid)
	_months(2)
	eq([p.gold, p.piety], [0.0, 90.0])
	check(e.cancel(p).ok)
	check(e.start(p, "arabic", "stars", p.id, "craft", true).ok)
	_months(2)
	eq([p.gold, p.piety], [0.0, 0.0])


func test_aid_needs_available_friendly_chaplain_of_same_faith() -> void:
	var q := _chaplain(-1)
	_refuse(p.id, "stars", "book", true)
	_chaplain(80)
	var old := q.rite
	q.rite = "norse"
	_refuse(p.id, "stars", "book", true)
	q.rite = old
	q.prisoner_of = w.ruler("mercia").id
	_refuse(p.id, "stars", "book", true)
	q.prisoner_of = ""
	check(w.council.fire(p, "chaplain", w.today).ok)
	_refuse(p.id, "stars", "book", true)
	_book()


func test_source_must_know_and_recipient_must_be_able_to_learn() -> void:
	check(not w.cultures.knows("arabic", "mail"))
	_refuse(p.id, "mail")
	_refuse(p.id, "coinage")
	check(w.cultures.knows("arabic", "local_arabic_0"))
	_refuse(p.id, "local_arabic_0")
	# 即便供方的旧档里有这两项，仍须检查本族传承与时代。
	w.cultures.all.arabic.known.append_array(["longship", "windmill"])
	_refuse(p.id, "longship")
	_refuse(p.id, "windmill")


func test_year_gate_still_applies_in_late_era() -> void:
	w.cultures.all.anglo_saxon.era = 3
	w.cultures.all.arabic.era = 3
	w.cultures.all.arabic.known.append("bombards")
	w.today = GameDate.to_day(1369, 12, 31)
	_refuse(p.id, "bombards")
	w.today = GameDate.to_day(1370, 1, 1)
	check(e.start(p, "arabic", "bombards", p.id, "craft", false).ok)


func test_envoy_needs_both_languages() -> void:
	var q := _envoy()
	q.tongues.clear()
	q.learning = {"lang":"arabic", "done":99.0}
	_refuse(q.id)
	q.learning = {}
	q.culture = "arabic"
	_refuse(q.id)
	q.tongues.append("english")
	check(e.start(p, "arabic", "stars", q.id, "book", false).ok)


func test_only_available_adult_residents_can_be_sent() -> void:
	var other := w.ruler("mercia")
	other.tongues.append("arabic")
	_refuse(other.id)
	var q := _envoy()
	q.guest_until = w.today + 30
	_refuse(q.id)
	q.guest_until = 0
	q.prisoner_of = other.id
	_refuse(q.id)
	q.prisoner_of = ""
	q.hostage_of = "mercia"
	_refuse(q.id)
	q.hostage_of = ""
	q.journey = {"away":true, "to":"york", "until":w.today + 10}
	_refuse(q.id)
	q.journey = {}
	var birth := q.birth_day
	q.birth_day = w.today - 15 * GameDate.YEAR_DAYS
	_refuse(q.id)
	q.birth_day = birth
	w.player = q.id
	q.gold = 100.0
	check(not e.start(q, "arabic", "stars", q.id, "book", false).ok, "无地使者不能自己发起交流")
	eq(q.gold, 100.0)


func test_blocked_endpoints_pause_and_resume_without_restarting() -> void:
	_book()
	_months(2)
	var gain := float(e.job(p).gain)
	w.by_id.canterbury.occupier = w.ruler("mercia").id
	_months(2)
	eq(e.job(p).months, 2)
	check(e.job(p).paused != "")
	w.by_id.canterbury.occupier = ""
	w.warfare.sieges.samarra = {"days":5, "by":w.ruler("saffarid").id, "progress":15.0, "starve":0, "sick":0}
	_months(1)
	eq(e.job(p).months, 2)
	eq(e.job(p).gain, gain)
	w.warfare.sieges.erase("samarra")
	_months(1)
	eq(e.job(p).months, 3)
	eq(e.job(p).paused, "")
	check(e.job(p).gain > gain)
	eq(p.gold, 82.0)


func test_war_blocks_otherwise_open_route() -> void:
	var foe := w.ruler("abbasid")
	var goal := {"cb":"conquest", "target":"samarra", "targets":["samarra"], "claimant":"",
			"label":"争夺萨迈拉", "defender":foe.id}
	check(w.warfare.declare(p, goal, w.today, [], true).ok)
	check(not e.routes(p).has("arabic"))
	_refuse(p.id)


func test_another_neighbor_of_same_culture_keeps_project_running() -> void:
	_book()
	_months(1)
	var next := _neighbor("arabic")
	w.by_id.samarra.occupier = w.ruler("saffarid").id
	eq(e.routes(p).get("arabic", {}).get("b"), next)
	_months(1)
	eq(e.job(p).months, 2)
	eq(e.job(p).paused, "")
	eq(p.gold, 82.0)


func test_replacement_after_envoy_death_preserves_work() -> void:
	var q := _envoy()
	check(e.start(p, "arabic", "stars", q.id, "craft", false).ok)
	_months(2)
	var gain := float(e.job(p).gain)
	w.kill(q, w.today, [])
	_months(1)
	check(e.job(p).paused != "")
	eq(e.job(p).months, 2)
	check(not e.change(p, "arabic", q.id).ok)
	check(e.change(p, "arabic", p.id).ok)
	eq(e.job(p).gain, gain)
	eq(e.job(p).who, p.id)
	_months(1)
	eq(e.job(p).months, 3)
	eq([p.gold, p.piety], [70.0, 150.0])


func test_source_change_validates_language_before_mutating_job() -> void:
	_book()
	_months(2)
	_neighbor("persian")
	w.by_id.samarra.occupier = w.ruler("saffarid").id
	_months(1)
	var before := e.job(p).duplicate(true)
	check(not e.change(p, "persian", p.id).ok)
	eq(e.job(p), before)
	var q := _envoy()
	q.tongues = ["farsi"]
	check(e.change(p, "persian", q.id).ok)
	eq(e.job(p).source, "persian")
	eq(e.job(p).who, q.id)
	eq(e.job(p).gain, before.gain)
	_months(1)
	eq(e.job(p).months, 3)
	eq([p.gold, p.piety], [82.0, 150.0])


func test_paused_job_survives_reload_and_snapshot_is_repeatable() -> void:
	_book()
	_months(3)
	w.by_id.samarra.occupier = w.ruler("saffarid").id
	_months(1)
	var gain := float(e.job(p).gain)
	var data := _snapshot()
	for i in 2:
		w = World.from_save(data.duplicate(true))
		_bind()
		check(e.job(p).paused != "")
		eq(e.job(p).months, 3)
		check(is_equal_approx(float(e.job(p).gain), gain))
		eq(e.job(p).who, p.id)
		w.by_id.samarra.occupier = ""
		_months(1)
		eq(e.job(p).months, 4)
		eq(e.job(p).paused, "")
		eq(p.gold, 82.0)
		check(e.cancel(p).ok)
		check(e.job(p).is_empty())


func test_cancel_leaves_existing_progress_and_stops_bonus() -> void:
	_book()
	_months(1)
	var x: Dictionary = w.cultures.all[p.culture]
	var done := float(x.progress.stars)
	check(e.cancel(p).ok)
	eq(x.progress.stars, done)
	check(e.job(p).is_empty())
	var ordinary := float(w.cultures.learn_rate(p.culture, "stars").total)
	_months(1)
	check(is_equal_approx(float(x.progress.stars), done + ordinary))


func test_existing_research_completes_once_and_closes_job() -> void:
	_book()
	var x: Dictionary = w.cultures.all[p.culture]
	x.progress.stars = 99.9999
	_months(2)
	eq(x.known.count("stars"), 1)
	check(not x.progress.has("stars"))
	check(e.job(p).is_empty())
	_refuse(p.id)


func test_old_save_without_exchange() -> void:
	var data := _snapshot()
	data.cultures.erase("exchange")
	w = World.from_save(data)
	_bind()
	check(e.job(p).is_empty())
	_book()
	_months(1)
	eq(e.job(p).months, 1)


func test_inherited_commission_needs_a_new_translator() -> void:
	_book()
	_months(2)
	var old := p
	var gain: float = e.job(p).gain
	var ev := []
	w.kill(old,w.today,ev)
	w.player = w.ruler("wessex").id
	_bind()
	check(e.job(old).is_empty())
	eq(e.job(p).months,2)
	_months(1)
	check(e.job(p).paused != "")
	p.tongues.append("arabic")
	var gold := p.gold
	check(e.change(p,"arabic",p.id).ok)
	_months(1)
	eq(e.job(p).months,3)
	check(e.job(p).gain > gain)
	eq(gold,p.gold)


func test_interpreter_training_and_existing_course() -> void:
	var q := _envoy()
	q.tongues.clear()
	q.learning = {"lang":"norse","done":42.0}
	check(not e.train(p,q,"arabic").ok)
	eq(q.learning.done,42.0)
	q.learning = {}
	check(e.train(p,q,"arabic").ok)
	check(not e.envoys(p,"arabic").has(q))
	q.learning.done = 99.9
	_months(1)
	check(e.envoys(p,"arabic").has(q))
	check(not e.train(p,q,"arabic").ok)
	check(e.start(p,"arabic","stars",q.id,"book",false).ok)


func test_guest_cannot_start_language_training() -> void:
	var q := _envoy()
	q.tongues.clear()
	q.guest_until = w.today+10
	check(not e.train(p,q,"arabic").ok)
	q.guest_until = 0
	q.court = "r:mercia"
	check(not e.train(p,q,"arabic").ok)
	check(not e.train(p,w.ruler("mercia"),"arabic").ok)
	check(q.learning.is_empty())


func test_course_finishes_research_once_and_records_work() -> void:
	_book()
	var x: Dictionary = w.cultures.all[p.culture]
	x.progress.stars = 99.6
	_months(1)
	eq(x.known.count("stars"),1)
	check(e.job(p).is_empty())
	eq(e.records[p.id].size(),1)
	has_text(e.records[p.id][0].title,"已经掌握")
	_months(2)
	eq(x.known.count("stars"),1)
	w = World.from_save(_snapshot())
	_bind()
	eq(e.records[p.id].size(),1)
	check(not e.cancel(p).ok)
