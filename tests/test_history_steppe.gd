extends TestCase
const Steppe := preload("res://scripts/history_steppe.gd")
const Book := preload("res://scripts/chronicle.gd")


func _world() -> World:
	var w := World.load_867(7, {"wars":"off"}, false, ["persia", "steppe"])
	w.player = w.ruler("shiwei").id
	return w


func _on(w: World, id: String) -> Dictionary:
	w.today = Book.by_id[id].at
	var events := []
	w.chronicle.on_day(w, w.today, events)
	for e in events:
		if e.type == "chronicle" and e.entry.id == id:
			return e
	return {}


func _support(w: World, king: Person, allies: Array) -> void:
	king.prestige = 300
	var g := w.steppe
	var camp := g.herd(king.realm, g.herds())
	camp.stock = 200
	for rid in allies:
		g.s.oaths[rid] = {"to":king.realm, "until":w.today + 6 * GameDate.YEAR_DAYS}


func _local(w: World, at: String) -> Array:
	var c: Dictionary = w.by_id[at]
	var p: Person = w.people[c.lord]
	return [c.prosper, c.control, c.mood, c.garrison, p.gold, p.prestige]


func test_youth_appears_once_and_never_returns_from_death() -> void:
	var w := _world()
	var n := w.counties_of("shiwei").size()
	var current := _local(w, "deluun")
	w.today = Book.by_id[Steppe.YOUTH].at
	w.steppe.monthly([])
	var id: String = w.steppe.s.temujin
	var count := w.people.size()
	var e := _on(w, Steppe.YOUTH)
	eq(e.entry.who, id)
	eq(w.people[id].age(w.today), 16)
	eq(w.people[id].realm, "")
	eq(w.counties_of("shiwei").size(), n)
	eq(w.people.size(), count)
	eq(_local(w, "deluun"), current)
	w.today = GameDate.to_day(1192, 1, 1)
	w.kill(w.people[id], w.today, [])
	current = _local(w, "deluun")
	check(_on(w, Steppe.ASSEMBLY).is_empty())
	has_text(str(w.chronicle.reports[Steppe.ASSEMBLY]), "铁木真已故")
	eq(w.steppe.s.winner, "")
	check(not w.living.has(id))
	eq(_local(w, "deluun"), current)


func test_another_khan_already_reigns() -> void:
	var w := _world()
	var king := w.ruler("karluk")
	_support(w, king, ["oguz", "kimek"])
	check(w.steppe.proclaim(king, []).ok)
	_on(w, Steppe.YOUTH)
	var prestige := king.prestige
	var current := _local(w, "deluun")
	check(_on(w, Steppe.ASSEMBLY).is_empty())
	has_text(str(w.chronicle.reports[Steppe.ASSEMBLY]), king.name)
	eq(_local(w, "deluun"), current)
	eq(king.prestige, prestige)
	eq(w.steppe.s.winner, king.id)
	check(_on(w, Steppe.MARCH).is_empty())
	check(w.warfare.wars.is_empty())


func test_ai_needs_a_real_gathering() -> void:
	var w := _world()
	var king := w.ruler("karluk")
	w.today = Book.by_id[Steppe.ASSEMBLY].at - 1
	_support(w, king, ["oguz", "kimek"])
	var before := _local(w, "deluun")
	var cold := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	# 同一批盟约，只有设过会盟宴的电脑首领会发出邀请。
	check(_on(cold, Steppe.ASSEMBLY).is_empty())
	eq(cold.steppe.s.winner, "")
	has_text(cold.chronicle.reports[Steppe.ASSEMBLY], "未设会盟宴")
	check(w.steppe.manage(king, "fair").ok)
	var prestige := king.prestige
	var e := _on(w, Steppe.ASSEMBLY)
	eq(e.entry.who, king.id)
	eq(e.local, "")
	eq(w.steppe.s.winner, king.id)
	eq(king.prestige, prestige + 300)
	eq(_local(w, "deluun"), before)


func test_tuul_oath_and_player_decision_survive_reload() -> void:
	var w := _world()
	var king := w.ruler("karluk")
	w.player = king.id
	w.today = Book.by_id[Steppe.TUUL].at
	_support(w, king, ["oguz", "shiwei"])
	var before := _local(w, "tuul")
	check(_on(w, Steppe.TUUL).is_empty())
	eq(_local(w, "tuul"), before)
	var back := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var e := _on(back, Steppe.ASSEMBLY)
	eq(e.entry.who, king.id)
	eq(e.entry.votes, 15)
	has_text(e.entry.scene, "三年前")
	eq(back.steppe.s.winner, "")
	var story := Book.story(back, e)
	check(Book.respond(story.ctx, "summon") != "")
	eq(back.steppe.s.winner, king.id)
	eq(back.me().prestige, king.prestige + 300)
	eq(Book.respond(story.ctx, "summon"), "")
	eq(back.me().prestige, king.prestige + 300)
	check(_on(back, Steppe.ASSEMBLY).is_empty())


func test_expired_pledge_and_occupied_pasture_do_not_count() -> void:
	var w := _world()
	w.today = Book.by_id[Steppe.ASSEMBLY].at
	_support(w, w.me(), ["oguz", "kimek"])
	w.steppe.s.oaths.oguz.until = w.today
	check(_on(w, Steppe.ASSEMBLY).is_empty())
	eq(w.steppe.s.winner, "")
	# 发出邀请之后临时失去牧地，也要在作答时复核。
	w = _world()
	w.today = Book.by_id[Steppe.ASSEMBLY].at
	_support(w, w.me(), ["oguz", "kimek"])
	var e := _on(w, Steppe.ASSEMBLY)
	var story := Book.story(w, e)
	for id in w.steppe.herds().oguz:
		w.by_id[id].occupier = w.ruler("kirghiz").id
	eq(Book.respond(story.ctx, "summon"), "")
	eq(w.steppe.s.winner, "")
	eq(w.me().prestige, 300)


func test_tuul_relief_needs_actual_fighting() -> void:
	var w := _world()
	w.chronicle.traces.tuul = {"kind":"siege", "day":Book.by_id[Steppe.TUUL].at - 8, "winner":"", "loser":""}
	w.me().gold = 10
	var before := _local(w, "tuul")
	var e := _on(w, Steppe.TUUL)
	eq(_local(w, "tuul"), before)
	var story := Book.story(w, e)
	check(Book.respond(story.ctx, "hay") != "")
	eq(w.me().gold, 4)
	eq(w.by_id.tuul.mood, minf(100, before[2] + 6))
	eq(w.by_id.tuul.prosper, before[0])
	eq(w.by_id.tuul.control, before[1])


func test_mobilization_only_after_real_southern_war() -> void:
	var w := World.load_867(7, {"wars":"off"}, false, RegionAtlas.CURRENT, 0)
	var king := w.ruler(w.by_id.kerulen.holder)
	w.player = king.id
	_support(w, king, ["oguz", "kimek"])
	check(w.steppe.proclaim(king, []).ok)
	var before := _local(w, "kerulen")
	var other := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	other.rules.wars = "on"
	check(_on(other, Steppe.MARCH).is_empty())
	eq(_local(other, "kerulen"), before)
	check(other.warfare.wars.is_empty())
	var foe := w.ruler(w.by_id.youzhou.holder)
	king.gold = 12
	var goal := {"cb":"conquest", "target":"youzhou", "targets":["youzhou"], "claimant":"", "label":"进军幽州", "defender":foe.id}
	check(w.warfare.declare(king, goal, w.today, [], true).ok)
	var e := _on(w, Steppe.MARCH)
	eq(e.entry.war, w.warfare.wars[0].id)
	var story := Book.story(w, e)
	check(Book.respond(story.ctx, "purchase") != "")
	eq(king.gold, 4)
	eq(w.warfare.wars.size(), 1)
	eq(w.by_id.kerulen.mood, minf(100, before[2] + 5))
