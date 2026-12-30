extends TestCase

const Book := preload("res://scripts/chronicle.gd")


func test_four_endings_and_old_rules() -> void:
	for mode in ["historical", "free"]:
		for end_date in ["1453", "none"]:
			var w := World.load_867(22, {"timeline":mode, "end_date":end_date})
			w.today = Book.END - 1
			var ev := w.advance(3, Book.END + 2)
			eq(w.finished(), end_date == "1453")
			eq(w.today, Book.END if w.finished() else Book.END + 2)
			eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "end_of_era").size(), 1)
			var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_save(), "", false, true))
			var back := World.from_save(d)
			eq(back.rules.end_date, end_date)
			eq(back.rules.timeline, mode)
			check(not back.advance(1, back.today + 1).any(func(e: Dictionary) -> bool: return e.type == "end_of_era"))
			d.rules.erase("end_date")
			d.today = Book.END - 1
			eq(World.from_save(d).rules.end_date, "none" if mode == "free" else "1453")


func test_default_events_no_forced_battle() -> void:
	var w := World.load_867(5)
	eq(w.warfare.wars.size(), 1)
	eq(w.history_wars.size(), 1)
	check(w.history_reinforcements.is_empty())
	var when := GameDate.to_day(1066, 9, 28)
	var c: Dictionary = w.by_id.lewes
	var before: float = c.control
	var ev := []
	w.today = when
	w.chronicle.on_day(w, when, ev)
	eq(w.warfare.wars.size(), 1)
	eq(c.control, before, "没有实际交战，不扣掌控")
	check(w.chronicle.reports.has("norman"))
	check(not w.chronicle.entries.any(func(x: Dictionary) -> bool: return x.id == "norman"))
	check(w.people.hc_william.court != "")
	check(not ev.any(func(e: Dictionary) -> bool: return e.type == "chronicle"))
	check(not ev.any(func(e: Dictionary) -> bool: return e.type == "war"))


func test_player_can_never_be_scripted_attacker() -> void:
	for player in [true, false]:
		var w := World.load_867(5, {"wars":"on"})
		var day := GameDate.to_day(878, 5, 1)
		w.transfer_county(w.by_id.wiltshire, "mercia", w.ruler("mercia"), day, [])
		w.player = w.ruler("wessex").id if player else ""
		w.today = day
		var ev := []
		w.chronicle.on_day(w, day, ev)
		eq(w.warfare.hostile(w.ruler("wessex").id, w.ruler("mercia").id), not player)
		eq(w.chronicle.entries[-1].war == -1, player)
		if player:
			has_text(w.chronicle.entries[-1].result, "由你定夺")


func test_wars_without_chronicle() -> void:
	var w := World.load_867(5, {"timeline":"free", "history":"on", "wars":"on"})
	check(not w.history_marriages.is_empty())
	var when := GameDate.to_day(1066, 9, 28)
	w.today = when
	w.chronicle.on_day(w, when, [])
	check(w.chronicle.entries.is_empty())
	check(w.warfare.wars.any(func(war: Dictionary) -> bool: return war.cb == "landing"))


func test_whole_chronicle() -> void:
	var w := World.load_867(7)
	var realms := {}
	var ids := {}
	var people := {}
	var last := w.start_day
	for item in Book.data.events:
		check(not ids.has(item.id) and item.at >= last and item.at <= Book.END, item.id)
		ids[item.id] = true
		last = item.at
		check(Book.data.sources[item.ref].begins_with("https://") and not item.fact.is_empty(), item.id)
		check(Book.EFFECTS.has(item.kind), item.id)
		w.today = item.at
		w._settle_islands(item.at, [])
		for id in item.places:
			check(w.by_id.has(id), id)
			realms[w.by_id[id].holder] = true
		var events := []
		w.chronicle.on_day(w, item.at, events)
		w.chronicle.on_day(w, item.at, events)
		for ev in events:
			if ev.type == "chronicle":
				var entry: Dictionary = ev.entry
				var row: Dictionary = Book.by_id[entry.id]
				if row.has("person"):
					check(w.people.has(entry.who), entry.id + " 人物登场")
					people[entry.who] = true
				check(entry.result != "", entry.id)
		for war in w.warfare.wars.duplicate():
			w.warfare.end_war(war, "white", item.at, [])
	eq(w.chronicle.entries.size() + w.chronicle.reports.size(), ids.size(), "每一条只处理一次")
	for id in ["hardrada", "norman", "hastings"]:
		check(w.chronicle.reports.has(id))
	eq(realms.size(), 29, "27 个开局势力和两个后续聚落")
	check(people.size() > 50)
	var saved := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(saved.chronicle.entries.size(), w.chronicle.entries.size())
	eq(saved.chronicle.reports, w.chronicle.reports)
	eq(saved.chronicle.entries[-1].id, "castillon")
	eq(saved.chronicle.entries[0].id, "york")


func test_free_mode_and_voyage() -> void:
	var w := World.load_867(72, {"timeline":"free", "end_date":"none", "history":"off", "wars":"off"})
	eq(w.rules.wars, "off")
	eq(w.rules.history, "off")
	check(w.history_marriages.is_empty() and w.history_wars.is_empty() and w.history_schemes.is_empty())
	check(w.warfare.wars.is_empty() and w.chronicle.entries.is_empty())
	w._settle_islands(Book.END, [])
	eq(w.counties.size(), 131)
	check(not w.story._ready({"id":"eclipse", "window":[0, Book.END]}, w.today))
	var p := w.ruler("faroe")
	p.gold = 100
	var act: Dictionary = w.sea_decision(p)[0]
	var ev := []
	check(act.do.call(ev).ok)
	check(not act.do.call(ev).ok)
	eq(w.counties.size(), 132)
	eq(p.gold, 50)
	check(w.sea_decision(p)[0].do.call(ev).ok)
	eq(w.counties.size(), 133)
	eq(w.sea_decision(p).size(), 0)
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(loaded.rules.timeline, "free")
	loaded.today = Book.END - 1
	loaded.advance(4, Book.END + 3)
	eq(loaded.today, Book.END + 3)
	check(not loaded.finished() and loaded.chronicle.entries.is_empty())


func test_calendar_end_and_old_saves() -> void:
	var w := World.load_867(19)
	w.today = Book.END - 2
	var ev := w.advance(7, Book.END + 5)
	eq(w.today, Book.END)
	eq(ev.filter(func(e: Dictionary) -> bool: return e.type == "end_of_era").size(), 1)
	check(w.advance(1, Book.END+1).is_empty() and w.finished())
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.erase("chronicle")
	s.rules.erase("timeline")
	s.rules.erase("end_date")
	s.today = Book.END + 1
	var old := World.from_save(s)
	eq(old.rules.timeline, "free", "晚于结局的旧档仍能继续")
	s.today = GameDate.to_day(1300,1,1)
	old = World.from_save(s)
	check(old.chronicle.entries.is_empty() and old.chronicle.cursor > 0)
	old.chronicle.on_day(old, s.today, [])
	check(old.chronicle.entries.is_empty(), "旧档不重播")


func test_invasion_and_historical_person() -> void:
	var w := World.load_867(9, {"wars":"on"})
	var date := GameDate.to_day(1066,9,28)
	var c: Dictionary = w.by_id.lewes
	w.player = w.ruler(c.holder).id
	w.today = date - 1
	var ev := w.advance(1, date)
	var msg: Dictionary = ev.filter(func(e: Dictionary) -> bool: return e.type == "chronicle")[0]
	var st := Book.story(w,msg)
	eq(st.face, "hc_william")
	eq(w.people[st.face].name,"诺曼底的威廉")
	eq(w.people[st.face].age(date),38)
	check(w.warfare.army_of(st.face).special > 0)
	w.me().gold = 60.0
	var original := w.me().gold
	w.story.choose(st,0)
	eq(w.me().gold, original-10)
	w.story.choose(st,0)
	eq(w.me().gold, original-10, "同一个选择只扣一次")
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var war := loaded.warfare.war_by_id(int(msg.entry.war))
	check(war.cb == "landing" and not loaded.chronicle.entries[-1].choice.is_empty())
	loaded.warfare.end_war(war, "attacker",date,[])
	eq(loaded.ruler(c.holder).id, st.face)
	eq(loaded.chronicle.entries[-1].peace,"进攻方获胜")
	eq(loaded.chronicle.entries.size(),2)


func test_no_resurrection_and_retarget() -> void:
	var w := World.load_867(11)
	var old: Person = w.people.alfred
	w.kill(old,w.today,[])
	var day := GameDate.to_day(878,5,1)
	w.transfer_county(w.by_id.wiltshire, "mercia", w.ruler("mercia"), day, [])
	w.player = w.ruler("mercia").id
	var ev := []
	w.chronicle.on_day(w,day,ev)
	var e: Dictionary = ev[-1]
	eq(e.type, "chronicle")
	eq(e.local, "wiltshire")
	eq(e.entry.who, "")
	check(not w.people.alfred.alive and w.people.alfred == old)
	eq(Book.story(w,e).face, w.by_id.wiltshire.lord)


func test_minor_event_and_persistent_consequence() -> void:
	var w := World.load_867(7)
	var day := GameDate.to_day(1298,1,1)
	var before: float = w.by_id.faroe.mood
	w.chronicle.on_day(w, day, [])
	eq(w.by_id.faroe.mood, before+2)
	var c: Dictionary = w.by_id.dorset
	var h: float = w.people[c.lord].health(day)
	var sick := GameDate.to_day(1348,1,1)
	w.chronicle.on_day(w,sick,[])
	check(w.memory.s.sick.has("dorset"))
	eq(w.memory.s.sick.dorset.since, sick)
	eq(w.memory.s.sick.dorset.disease, "黑死病")
	check(not w.people[c.lord].conditions.any(func(x: Dictionary) -> bool: return x.text == "南岸的黑死病"))
	eq(w.people[c.lord].health(day), h, "疫病事件本身不直接扣领主健康")
