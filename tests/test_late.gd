extends TestCase
## 晚期的时代门槛、建设、军制和继承在同一世界规则下验证。
var w: World
var cu: Cultures
var king: Person


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	cu = w.cultures
	king = w.ruler("wessex")


func teach(p: Person, inventions: Array) -> void:
	for i in inventions:
		if not cu.knows(p.culture, i):
			cu._know(p.culture, i, w.today, [])
	w.lifestyle.refresh(p)


func test_era_requires_both_year_and_ten() -> void:
	var id := king.culture
	var x: Dictionary = cu.all[id]
	x.era = 2
	var high := cu.learnable(id).filter(func(i: String) -> bool: return Cultures.INVENTIONS[i].era == 2)
	check(high.size() >= 10)
	teach(king, high.slice(0, 9))
	w.today = GameDate.to_day(1200, 1, 1)
	cu._learn(id, w.today, [])
	eq(x.era, 2)
	teach(king, high.slice(9, 10))
	w.today -= 1
	cu._learn(id, w.today, [])
	eq(x.era, 2)
	w.today += 1
	var ev := []
	cu._learn(id, w.today, ev)
	eq(x.era, 3)
	eq(ev.size(), 1)
	check(cu.learnable(id).has("primogeniture"))
	check(not cu.learnable(id).has("curtain"))
	check(not cu.learnable(id).has("bombards"))


func test_time_gates_and_final_era() -> void:
	var id := king.culture
	var x: Dictionary = cu.all[id]
	x.era = 3
	var chief := cu.head_of(id)
	for i in ["curtain", "notes", "contracts", "deep_mines", "bombards", "plate"]:
		var year: int = Cultures.INVENTIONS[i].year
		w.today = GameDate.to_day(year, 1, 1) - 1
		check(not cu.learnable(id).has(i))
		has_text(cu.focus_problem(chief, id, i), str(year))
		w.today += 1
		check(cu.set_focus(chief, id, i).ok)
		x.progress[i] = 99.9999
		cu._learn(id, w.today, [])
		check(cu.knows(id, i))
	teach(king, cu.learnable(id))
	w.today = GameDate.to_day(1500, 1, 1)
	cu._learn(id, w.today, [])
	eq(x.era, 3)
	eq(cu.era_count(id), 14, "十三种通用晚期发明和一种地方技艺")


func test_upgrade_and_draw_city() -> void:
	var c: Dictionary = w.by_id.berkshire
	c.lord = king.id
	w._feudal_dirty = true
	king.gold = 3000.0
	var place: Dictionary = c.places[0]
	var walls := Land._new_district("walls")
	walls.lv = 4
	place.districts = [walls]
	place.size = 699.0
	teach(king, ["curtain"])
	check(cu.max_level(c, "walls") < 5, "不能越过早期技术")
	teach(king, [Cultures.unlocks("walls", 3), Cultures.unlocks("walls", 4)])
	eq(cu.max_level(c, "walls"), 5)
	check(w.land.options(king, c, 0)[0].why != "")
	place.size = 700.0
	var upgrade: Dictionary = w.land.options(king, c, 0)[0]
	eq(upgrade.id, "walls")
	eq(upgrade.lv, 5)
	eq(upgrade.why, "")
	check(w.land.begin(king, c, 0, upgrade, w.today).ok)
	w.land._finish(c, 0, w.today + upgrade.days, [])
	eq(walls.lv, 5)
	eq(MapView.Art.style(c, w.today, cu), "citadel")
	check(not w.land.options(king, c, 0).any(func(opt: Dictionary) -> bool: return opt.id == "walls"))
	teach(king, ["pilots"])
	var quay := Land._new_district("port")
	quay.lv = 5
	place.districts = [quay]
	eq(MapView.Art.style(c, w.today, cu), "quay")
	for style in ["citadel", "quay"]:
		eq(MapView.Art.paint(style).get_size(), MapView.Art.SIZE)


func test_technology_affects_real_capacity() -> void:
	var c: Dictionary = w.by_id.berkshire
	var old: float = w.land.size_base(c, 0).total
	teach(king, ["cranes"])
	eq(w.land.size_base(c, 0).total, old + 65.0)


func test_siege_units_and_retinue_size() -> void:
	var tr := w.troops
	king.gold = 8000.0
	tr.regs.erase(king.id)
	var slots := tr.slots(king)
	eq(tr.size_limit(king), 3)
	for t in ["crossbow", "trebuchet", "bombards"]:
		check(not tr.recruit(king, t).ok)
	teach(king, ["contracts", "crossbow", "trebuchet", "bombards"])
	eq(tr.slots(king), slots + 1)
	eq(tr.size_limit(king), 5)
	var army := {"owner": king.id}
	check(tr.recruit(king, "trebuchet").ok)
	var old := tr.siege_bonus(army)
	check(old > 0.0)
	check(tr.recruit(king, "bombards").ok)
	check(tr.siege_bonus(army) > 2.0 * old)
	eq(tr.men_with(army), 0.0)
	eq(tr.units(army).size(), 0)
	check(tr.recruit(king, "crossbow").ok)
	var crossbow: Dictionary = tr.of(king).back()
	for i in 4:
		check(tr.grow(king, crossbow).ok)
	check(not tr.grow(king, crossbow).ok)
	eq(tr.units(army).size(), 1)
	eq(tr.units(army)[0].type, "crossbow")


func test_law_decision_save_and_succession() -> void:
	var p := w.ruler("gwynedd")
	p.prestige = 149.0
	check(not Succession.enact(w, p).ok)
	teach(p, ["primogeniture"])
	check(not Succession.enact(w, p).ok)
	p.prestige = 150.0
	var option: Dictionary = Decisions.list_for(w, p).filter(func(r: Dictionary) -> bool: return r.id == "primogeniture")[0]
	check(option.ok and option.harsh and option.do.call([]).ok)
	eq(p.prestige, 0.0)
	check(not Succession.enact(w, p).ok)
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(Succession.realm_law(loaded, "gwynedd"), "primogeniture")
	var n := loaded.realm_order.size()
	loaded.kill(loaded.ruler("gwynedd"), loaded.today + 1, [])
	eq(loaded.ruler("gwynedd").id, "anarawd")
	eq(loaded.realm_order.size(), n)
	eq(loaded.by_id.mathrafal.holder, "gwynedd")
	eq(Succession.realm_law(loaded, "gwynedd"), "primogeniture")


func test_elder_branch_before_younger_son() -> void:
	var p := w.ruler("gwynedd")
	var elder: Person = w.people.anarawd
	var grandson: Person = w.people.cadell
	grandson.father = elder.id
	w.kids_of[p.id].erase(grandson.id)
	w.kids_of[elder.id] = [grandson.id]
	elder.alive = false
	var order := Succession.candidates_for(w, p, "primogeniture", w.today)
	eq(order[0], grandson)
	grandson.female = true
	order = Succession.candidates_for(w, p, "primogeniture", w.today, "male_only")
	eq(order[0].id, "gwriad")
	check(not order.has(grandson))
	eq(Succession.candidates_for(w, p, "primogeniture", w.today, "equal")[0], grandson)


func test_tribal_ai_guards_player_and_treasury() -> void:
	var k := w.ruler("alba")
	var cap: Dictionary = w.by_id[w.realms.alba.capital]
	k.prestige = 250.0
	k.gold = 900.0
	cap.control = 80.0
	cu.all[k.culture].era = 2
	var ev := []
	Feudal.annual(w, GameDate.to_day(1049, 1, 1), ev)
	eq(w.government(k), "tribal")
	w.today = GameDate.to_day(1050, 1, 1)
	w.player = k.id
	Feudal.annual(w, w.today, ev)
	eq(w.government(k), "tribal")
	w.player = ""
	k.gold = 49.0
	Feudal.annual(w, w.today, ev)
	eq(w.government(k), "tribal")
	k.gold = 900.0
	cap.control = 59.0
	Feudal.annual(w, w.today, ev)
	eq(w.government(k), "tribal")
	cap.control = 80.0
	Feudal.annual(w, w.today, ev)
	eq(w.government(k), "feudal")
	eq(k.prestige, 100.0)
	check(ev.any(func(e: Dictionary) -> bool: return e.realm == "alba"))


func test_ai_law_preserves_player_choice() -> void:
	var p := w.ruler("gwynedd")
	p.prestige = 300.0
	teach(p, ["primogeniture"])
	w.today = GameDate.to_day(1250, 1, 1)
	w.player = p.id
	Feudal.annual(w, w.today, [])
	eq(Succession.realm_law(w, "gwynedd"), "partition")
	w.player = ""
	Feudal.annual(w, w.today, [])
	eq(Succession.realm_law(w, "gwynedd"), "primogeniture")
	eq(p.prestige, 150.0)


func test_clothes_age_and_freeze() -> void:
	var original := king.looks(w.today)
	var images := []
	for year in [1199, 1200, 1350]:
		king.birth_day = GameDate.to_day(year - 30, 1, 1)
		var look := king.looks(GameDate.to_day(year, 1, 1))
		eq(look.garb, images.size())
		images.append(Portrait.make(look).get_data())
	check(images[0] != images[1] and images[1] != images[2])
	eq(original.garb, 0)
	king.alive = false
	king.death_day = GameDate.to_day(1349, 12, 31)
	eq(king.looks(GameDate.to_day(1453, 12, 31)).garb, 1)
