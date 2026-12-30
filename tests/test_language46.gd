extends TestCase
var w: World
var p: Person
var g: GreatHall.Speech


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	p = w.ruler("alba")
	w.player = p.id
	g = w.hall.speech
	p.prestige = 100


func official() -> Person:
	var q := w.household.stranger(p, "tutor", true, w.household.rng)
	q.culture = p.culture
	q.traits = []
	q.education = {}
	q.base_skills.learning = 10
	check(w.household.appoint(p, "tutor", q, w.today).ok)
	return q


func save_world() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))


func test_home_and_choice() -> void:
	eq(g.current(p), "gaelic")
	eq(g.fixed(p), "")
	eq(g.bonus(p), 0)
	check(g.choices(p).has("brittonic"))
	var info := g.effect(p, "brittonic")
	eq(info.count, 12)
	eq(info.total, 19)
	check(not g.decree(p, "brittonic").ok)
	eq(p.prestige, 100)
	check(not g.decree(p,"not_a_language").ok)
	check(not g.decree(w.vassals_of(p)[0],"gaelic").ok)
	check(g.decree(p,"gaelic").ok)
	check(not g.decree(p,"gaelic").ok)
	eq(p.prestige, 80)
	eq(w.hall.target(p), 10 + g.bonus(p))


func test_training_and_posts() -> void:
	var q := official()
	eq(w.household.fit(p, "tutor", q).total, 40)
	check(g.study(p, q, "brittonic").ok)
	check(not g.study(p, q, "english").ok)
	check(not g.study(p, w.ruler("wessex"), "gaelic").ok)
	check(not g.study(p, w.vassals_of(p)[0], "brittonic").ok)
	eq(g.interpreter(p, "brittonic"), null)
	q.learning.done = 100
	w.cultures._study(q, w.today, [])
	eq(g.interpreter(p, "brittonic"), q)
	check(g.decree(p,"brittonic").ok)
	check(not Cultures.speaks(p, "brittonic"))
	eq(w.household.fit(p, "tutor", q).total, 50)
	eq(g.fit(p, "physician", q), 0)
	eq(g.fit(p, "guard", q), 0)
	var from_official := g.bonus(p)
	q.prisoner_of = w.ruler("wessex").id
	eq(g.bonus(p), -4)
	q.prisoner_of = ""
	eq(g.bonus(p), from_official)
	check(w.household.dismiss(p,"tutor",q,w.today).ok)
	eq(g.bonus(p), -4)
	p.tongues.append("brittonic")
	eq(g.bonus(p), from_official + 2)


func test_lesson_updates_ability() -> void:
	var q := official()
	p.tongues.append("brittonic")
	check(g.decree(p, "brittonic").ok)
	eq(w.household.fit(p, "tutor", q).total, 30)
	eq(w.household.level(p, "tutor"), 2)
	check(g.study(p, q, "brittonic").ok)
	q.learning.done = 100
	w.cultures.monthly(w.today, [])
	w.household.monthly(w.today, [])
	eq(w.household.level(p, "tutor"), 3)
	check(Cultures.speaks(q, "gaelic"))
	check(Cultures.speaks(q, "brittonic"))


func test_succession_and_term() -> void:
	p.tongues.append("brittonic")
	check(g.decree(p,"brittonic").ok)
	var before := w.today
	w.kill(p, w.today, [])
	var next := w.ruler("alba")
	check(next != p)
	eq(g.fixed(next), "brittonic")
	var re := save_world()
	var heir := re.ruler("alba")
	heir.prestige = 100
	heir.birth_day = before - GameDate.YEAR_DAYS * 30
	heir.culture = "gaelic"
	eq(re.hall.speech.current(heir), "brittonic")
	re.today = before + g.TERM - 1
	check(not re.hall.speech.decree(heir, "gaelic").ok)
	re.today += 1
	check(re.hall.speech.decree(heir, "gaelic").ok)


func test_legacy_and_stale() -> void:
	w.hall.state(p)
	var re := save_world()
	eq(re.hall.speech.bonus(re.me()), 0)
	eq(re.hall.speech.fixed(re.me()), "")
	var q := official()
	check(not g.study(p, q, "nonexistent").ok)
	q.journey = {"to":"outside"}
	check(not g.study(p, q, "brittonic").ok)
	p.prestige = 19
	check(not g.decree(p,"gaelic").ok)
	eq(p.prestige, 19)
