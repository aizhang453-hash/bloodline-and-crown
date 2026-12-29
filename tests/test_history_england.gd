extends TestCase
const Book := preload("res://scripts/chronicle.gd")


func _on(w: World, id: String) -> Dictionary:
	w.today = Book.by_id[id].at
	var ev := []
	w.chronicle.on_day(w, w.today, ev)
	for event in ev:
		if event.type == "chronicle" and event.entry.id == id:
			return event
	return {}


func _snapshot(w: World) -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))


func _coast(w: World) -> Array:
	var a := []
	for id in ["york", "beverley", "orkney", "lewes", "chichester", "hampshire", "london"]:
		var c: Dictionary = w.by_id[id]
		var p: Person = w.people[c.lord]
		a.append([c.prosper, c.control, c.mood, c.garrison, p.gold, p.prestige])
	return a


func test_quiet_coast_no_levy() -> void:
	var w := World.load_867(67)
	w.player = w.ruler(w.by_id.lewes.holder).id
	var before := _coast(w)
	for id in ["hardrada", "norman", "hastings"]:
		check(_on(w, id).is_empty(), id)
		check(w.chronicle.reports.has(id))
	eq(_coast(w), before)
	eq(w.chronicle.entries.size(), 1)
	var r := _snapshot(w)
	eq(r.chronicle.reports, w.chronicle.reports)
	check(_on(r, "hastings").is_empty())
	eq(r.chronicle.entries.size(), 1)


func test_petition_leaves_crown_in_place() -> void:
	var w := World.load_867(67)
	var c: Dictionary = w.by_id.london
	var k := w.ruler(c.holder)
	w.player = k.id
	var event := _on(w, "vacancy")
	var story := Book.story(w, event)
	check(Book.respond(story.ctx, "hear") != "")
	eq(w.ruler(c.holder), k)
	check(w.people.hc_harold.weak_claims.has("realm:" + c.holder))
	eq(Book.respond(story.ctx, "house"), "")


func test_two_fronts_and_a_battle_away_from_hastings() -> void:
	var w := World.load_867(68, {"wars":"on"})
	w.player = w.ruler(w.by_id.lewes.holder).id
	var n: Dictionary = _on(w, "hardrada").entry
	var s := _on(w, "norman")
	check(n.war != s.entry.war)
	var f := w.warfare
	f.end_war(f.war_by_id(n.war), "white", w.today, [])
	eq(n.peace, "双方讲和")
	eq(s.entry.peace, "")
	check(Book.respond(Book.story(w,s).ctx,"evacuate") != "")
	check(f.raise(w.me(), w.today).ok)
	var army := f.army_of(w.me().id)
	var host := f.army_of(s.entry.who)
	army.loc = "dorset"
	host.loc = "dorset"
	f._begin_battle(s.entry.war, "dorset", [army.id], [host.id], -1, w.today)
	var b: Dictionary = f.battles[army.battle]
	f._end_battle(b, true, w.today, [])
	eq(w.chronicle.traces.dorset.kind, "battle")
	eq(s.entry.field, "dorset")
	f.end_war(f.war_by_id(s.entry.war), "defender", w.today, [])
	var r := _snapshot(w)
	var before := _coast(r)
	var report: Dictionary = _on(r,"hastings").entry
	has_text(report.result, r.by_id.dorset.name)
	has_text(report.result, "北方已停战")
	eq(report.peace, "守方获胜")
	eq(_coast(r), before)


func test_load_mid_invasion_and_evacuate_only_one_county() -> void:
	var w := World.load_867(69, {"wars":"on"})
	w.player = w.ruler(w.by_id.lewes.holder).id
	var s := _on(w, "norman")
	var r := _snapshot(w)
	var events := []
	r.chronicle.on_day(r, r.today + 1, events)
	eq(events.size(), 1)
	var story := Book.story(r, events[0])
	check(Book.respond(story.ctx,"evacuate") != "")
	eq(Book.respond(story.ctx,"evacuate"), "")
	var back := _snapshot(r)
	var f := back.warfare
	var c: Dictionary = back.by_id.lewes
	var war := f.war_by_id(s.entry.war)
	check(back.chronicle.sheltered(war, c.id))
	check(not back.chronicle.sheltered(war, "chichester"))
	c.places[0].size = 100.0
	f._occupy(c, s.entry.who, back.today, [])
	check(is_equal_approx(c.places[0].size, 92.5))
	eq(back.chronicle.traces.lewes.kind, "siege")
	has_text(back.chronicle.entries[-1].siege, "减半")
	f.end_war(war,"white",back.today,[])
	check(not back.chronicle.sheltered(war, c.id))
	events.clear()
	back.chronicle.on_day(back, back.today + 2, events)
	check(events.is_empty())


func test_do_not_send_a_player_or_a_dead_claimant() -> void:
	for dead in [true,false]:
		var w := World.load_867(72, {"wars":"on"})
		var item: Dictionary = Book.by_id.norman
		w.today = item.at - 1
		var p := w.chronicle._actor(w, item, w.by_id.lewes, w.today)
		if dead:
			w.kill(p,w.today,[])
		else:
			w.player = p.id
		var before := w.warfare.wars.size()
		check(_on(w,"norman").is_empty())
		eq(w.warfare.wars.size(), before)
		eq(p.alive, not dead)
		check(_on(w,"hastings").is_empty())


func test_rules_independent_and_old_save() -> void:
	for mode in ["historical","free"]:
		for wars in ["on","off"]:
			for marriages in ["on","off"]:
				var w := World.load_867(101, {"wars":wars, "timeline":mode, "history":marriages})
				var before := w.warfare.wars.size()
				var data := w.to_save()
				data.erase("history_state")
				var r := World.from_save(data)
				var e := _on(r,"norman")
				eq(r.warfare.wars.size() - before, 1 if wars=="on" else 0)
				eq(e.is_empty(), wars=="off" or mode=="free")
				eq(r.chronicle.reports.has("norman"), wars=="off" and mode=="historical")
				eq(r.rules.history, marriages)


func test_occupied_coast_has_no_unusable_prompt() -> void:
	var w := World.load_867(6, {"wars":"on"})
	w.player = w.ruler("wessex").id
	w.by_id.lewes.occupier = w.ruler("mercia").id
	var old := w.warfare.wars.size()
	check(_on(w, "norman").is_empty())
	eq(w.warfare.wars.size(), old)
	has_text(w.chronicle.reports.norman, "占领")


func test_player_heir_controls_decision_on_succession_day() -> void:
	var w := World.load_867(9, {"wars":"on"})
	var old := w.ruler("wessex")
	w.player = old.id
	var events := []
	w.kill(old, w.today, events)
	var heir := w.ruler("wessex")
	eq(w.player, heir.id)
	var before := heir.gold
	var e := _on(w, "norman")
	eq(e.local, "lewes")
	eq(e.entry.choice, "")
	eq(heir.gold, before)
	check(e.entry.pending)


func test_pending_ordinary_choice_keeps_first_charge() -> void:
	var w := World.load_867(9)
	w.player = w.ruler("wessex").id
	w.today = GameDate.to_day(1348, 1, 1)
	var events := []
	w.chronicle.on_day(w, w.today, events)
	var saved := _snapshot(w)
	var before: float = saved.by_id.dorset.prosper
	events.clear()
	saved.chronicle.resume_pending(saved, events)
	check(not events.is_empty())
	var r: Dictionary = events[0]
	var s := Book.story(saved,r)
	saved.me().gold = 30
	check(Book.respond(s.ctx, "救济") != "")
	eq(saved.me().gold,18.0)
	eq(Book.respond(s.ctx, "救济"), "")
	check(saved.by_id.dorset.prosper >= before)
	events.clear()
	var again := _snapshot(saved)
	again.chronicle.resume_pending(again, events)
	check(not events.any(func(x: Dictionary) -> bool: return x.entry.id == r.entry.id))
	eq(again.me().gold,18.0)
