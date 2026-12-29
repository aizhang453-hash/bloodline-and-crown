extends TestCase

const Book := preload("res://scripts/chronicle.gd")
const Local := preload("res://scripts/local_lore.gd")


func test_regional_chronology_and_guests() -> void:
	var w := World.load_867(36, {}, false, RegionAtlas.CURRENT)
	var old_wars := w.warfare.wars.size()
	var here := {}
	var actors := {}
	var last := w.start_day
	var total := 0
	for item in Book.timeline:
		check(item.at >= last and item.at <= Book.END, item.id)
		last = item.at
		check(Book.data.sources[item.ref].begins_with("https://"), item.ref)
		check(Book.EFFECTS.has(item.kind) and not item.scene.is_empty(), item.id)
		w.today = item.at
		w._settle_islands(item.at, [])
		if int(item.date[0]) == 1178:
			w.steppe.appear([])
		for id in item.places:
			check(w.by_id.has(id), id)
		if item.has("region"):
			here[item.region] = int(item.date[0])
			total += 1
			if item.get("person","").begins_with("guest_"):
				var p: Dictionary = Book.data.people[item.person]
				check(Rites.BASE.has(p.rite) and w.church.all_rites().has(p.rite), p.name)
				check(w.cultures.all.has(p.culture), p.culture)
				actors[item.person] = true
		w.chronicle.on_day(w, item.at, [])
		var count := w.chronicle.entries.size()
		w.chronicle.on_day(w, item.at, [])
		eq(w.chronicle.entries.size(), count)
	eq(Book.by_id.size(), Book.timeline.size())
	eq(w.chronicle.entries.size() + w.chronicle.reports.size(), Book.timeline.size())
	for id in w.chronicle.reports:
		check(Book.EPISODES.has(id) and not w.chronicle.reports[id].is_empty(), id)
	for e in w.chronicle.entries:
		check(not w.chronicle.reports.has(e.id), e.id)
	check(w.chronicle.reports.has("rh_1177_west_lake"))
	check(not w.people.has("guest_1181_west_lake"))
	eq(here.size(), 4)
	check(total >= 190 and actors.size() >= 80)
	for year in here.values():
		check(year >= 1440)
	for entry in w.chronicle.entries:
		var item: Dictionary = Book.by_id[entry.id]
		if item.has("person"):
			var expected: String = item.person
			if expected.begins_with("@"):
				expected = w.ruler(expected.substr(1)).id
			elif expected == "steppe_temujin":
				expected = w.steppe.s.temujin
			eq(entry.who, expected, entry.id)
		check(entry.result != "", entry.id)
	eq(w.warfare.wars.size(), old_wars)
	eq(w.steppe.s.winner, "")
	var again := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(again.chronicle.entries.size(), w.chronicle.entries.size())
	eq(again.chronicle.reports, w.chronicle.reports)
	again.chronicle.on_day(again, Book.END, [])
	eq(again.chronicle.entries.size(), w.chronicle.entries.size())
	eq(again.people.guest_1443_hanju_t.name, "李祹")


func test_early_and_late_unlocks() -> void:
	var w := World.load_867(4, {}, false, RegionAtlas.CURRENT)
	var cu := w.cultures
	eq(cu.all.size(), Local.LINES.size())
	for id in Local.LINES:
		var x: Dictionary = cu.all[id]
		check(cu.has_tradition(id, "custom_" + id), id)
		check(x.traditions.size() <= Cultures.SLOTS + x.era, id)
		check(cu.knows(id, Local.tech_id(id, 0)), id)
		x.era = 3
		for phase in 4:
			var code := Local.tech_id(id, phase)
			var tech: Dictionary = Cultures.INVENTIONS[code]
			check(tech.era == phase and tech.line == id, code)
			if phase % 2 == 0:
				check(Troops.TYPES.has(code) and Troops.TYPES[code].men > 0, code)
			else:
				check(Land.DISTRICTS.has(Land.BUILDS[code].district), code)
			if phase > 0:
				w.today = GameDate.to_day(tech.year - 1, 12, 1)
				check(code not in cu.learnable(id), code)
				w.today = GameDate.to_day(tech.year, 1, 1)
				check(code in cu.learnable(id), code)
				for other in cu.all:
					if other != id:
						check(not cu.local_match(other, tech), code)
	# 验证数值通过实际领地结算，尤其是地方技艺首次采用的四项加成。
	var c: Dictionary = w.by_id.changan
	c.coastal = true
	for sample in [["yamato","local_yamato_2","tax",0.015],["yamato","local_yamato_3","sail",0.02],["oghuz","local_oghuz_1","refill",0.02],["khmer","local_khmer_2","siege",0.03]]:
		c.folk = sample[0]
		w.land.refresh(c)
		var before := float(c.out[sample[2]])
		cu._know(c.folk,sample[1],w.today,[])
		w.land.refresh(c)
		check(is_equal_approx(float(c.out[sample[2]]) - before,sample[3]),sample[1])
	w.today = GameDate.to_day(1443, 1, 1)
	var p := cu.head_of("sillan")
	check(cu.set_focus(p, "sillan", "local_sillan_3").ok)
	for i in 132:
		cu._learn("sillan", w.today + i * 30, [])
	eq(cu.knows("sillan", "local_sillan_3"), true)


func test_real_orders_and_knowledge() -> void:
	var w := World.load_867(4, {}, false, RegionAtlas.CURRENT)
	var c: Dictionary = w.by_id.changan
	var p := w.ruler("tang")
	w.player = p.id
	p.gold = 1000
	p.prestige = 1000
	w.troops.regs[p.id] = []
	check(w.troops.recruit(p, "local_han_0").ok)
	check(not w.troops.recruit(p, "local_han_2").ok)
	check("local_yamato_0" not in w.troops.shown(p))
	var d := Land._new_district("village")
	c.places[0].districts = [d]
	var order: Dictionary = w.land.options(p,c,0).filter(func(o: Dictionary) -> bool: return o.id == "local_han_1")[0]
	check(not w.land.begin(p,c,0,order,w.today).ok)
	w.today = GameDate.to_day(1023, 1, 1)
	w.cultures.all.han.progress.local_han_1 = 89.0
	w.chronicle.on_day(w,w.today,[])
	check(not w.cultures.knows("han","local_han_1"))
	w.today = GameDate.to_day(1041, 1, 1)
	w.chronicle.on_day(w,w.today,[])
	check(w.cultures.knows("han","local_han_1"))
	order = w.land.options(p,c,0).filter(func(o: Dictionary) -> bool: return o.id == "local_han_1")[0]
	check(w.land.begin(p,c,0,order,w.today).ok,order.why)
	var before: float = w.trade.makes(c).grain
	w.land._finish(c,0,w.today + order.days,[])
	check(w.trade.makes(c).grain > before)
	eq(d.builds.get("local_han_1"),1)
	var back := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(back.by_id.changan.places[0].districts[0].builds.local_han_1,1)
	eq(back.troops.of(back.ruler("tang"))[0].type,"local_han_0")


func test_shrines_and_rites_open_on_time() -> void:
	var w := World.load_867(5, {}, false, RegionAtlas.CURRENT)
	for key in Rites.CENTRES:
		for id in Rites.CENTRES[key]:
			check(w.by_id.has(id), id)
		var year := int(Rites.BASE[key].year)
		w.today = GameDate.to_day(year,1,1) - 1
		check(key not in w.church.all_rites(), key)
		w.today += 1
		check(key in w.church.all_rites(), key)
	for key in Church.PLACES:
		var site: Dictionary = Church.PLACES[key]
		if not site.has("year"):
			continue
		w.today = GameDate.to_day(site.year,1,1)
		w._settle_islands(w.today,[])
		check(w.church.site_open(site), key)
		w.today -= 1
		check(not w.church.site_open(site), key)
	var p := w.ruler("angkor")
	p.piety = 1000
	w.today = GameDate.to_day(1149,12,1)
	check("hindu_west_lake" not in w.activities.places(p,"pilgrim"))
	w.today = GameDate.to_day(1150,1,1)
	check("hindu_west_lake" in w.activities.places(p,"pilgrim"))
	w.today = GameDate.to_day(1249,1,1)
	check(not w.faith.adopt(p,"theravada",w.today,[]).ok)
	w.today = GameDate.to_day(1250,1,1)
	check(w.faith.adopt(p,"theravada",w.today,[]).ok)
	check("hindu_west_lake" not in w.activities.places(p,"pilgrim"))


func test_historical_switches_and_no_resurrection() -> void:
	var w := World.load_867(23, {"timeline":"free","wars":"off"}, false, RegionAtlas.CURRENT)
	w.today = GameDate.to_day(1443,1,1)
	w.chronicle.on_day(w,w.today,[])
	check(w.chronicle.entries.is_empty() and not w.people.has("guest_1443_hanju_t"))
	w.rules.timeline = "historical"
	w.chronicle.on_day(w,w.today,[])
	var p: Person = w.people.guest_1443_hanju_t
	w.kill(p,w.today,[],"病逝")
	w.today = GameDate.to_day(1446,1,1)
	w.chronicle.on_day(w,w.today,[])
	eq(w.chronicle.entries[-1].who,"")
	check(not w.people[p.id].alive)




func test_regional_wars_choices_and_ending() -> void:
	var w := World.load_867(10, {"wars":"on"},false,RegionAtlas.CURRENT)
	var p := w.ruler("saffarid")
	w.player = p.id
	var initial := w.warfare.wars.size()
	w.today = GameDate.to_day(873,1,1)
	w.chronicle.on_day(w,w.today,[])
	eq(w.warfare.wars.size(),initial)
	eq(w.chronicle.entries[-1].who,p.id)
	has_text(w.chronicle.entries[-1].result,"由你定夺")
	w.rules.wars = "off"
	w.player = w.ruler("tang").id
	w.today = GameDate.to_day(875,1,1)
	var ev := []
	w.chronicle.on_day(w,w.today,ev)
	var local: Array = ev.filter(func(e: Dictionary) -> bool: return e.type == "chronicle" and e.local == "changan")
	eq(local.size(),1)
	var story := Book.story(w,local[0])
	w.me().gold = 60
	check(Book.respond(story.ctx,"remit") != "")
	var after := w.me().gold
	eq(Book.respond(story.ctx,"remit"),"")
	eq(w.me().gold,after)
	var restored := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	has_text(restored.chronicle.entries[-1].choice,"减免盐户杂税")
	restored.today = GameDate.to_day(1453,1,1)
	restored.chronicle.on_day(restored,restored.today,[])
	restored.today = GameDate.to_day(1453,7,17)
	restored.chronicle.on_day(restored,restored.today,[])
	var last: Array = restored.chronicle.entries.slice(-4).map(func(e: Dictionary) -> String: return e.id)
	eq(last,["rh_1453_isfahan","rh_1453_orkhon","rh_1453_hanju_t","castillon"])
	for mode in ["1453","none"]:
		restored.rules.end_date = mode
		restored.today = Book.END - 1
		var reports := restored.advance(2, Book.END + 1)
		eq(restored.finished(),mode == "1453")
		eq(reports.filter(func(e: Dictionary) -> bool: return e.type=="end_of_era").size(),1)
		eq(restored.chronicle.entries[-1].id,"castillon")
