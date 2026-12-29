extends TestCase
## 每个例子先看预览，再让当事人交接，逐项核对实际的新主人。


func _world(regions := []) -> World:
	return World.load_867(7, {"wars":"off", "local_laws":"on"}, false, regions, int(not regions.is_empty()))


func _find(a: Dictionary, kind: String, id: String) -> Dictionary:
	for row in a.rows:
		if row.kind == kind and row.id == id:
			return row
	check(false, "缺少预览 %s %s" % [kind, id])
	return {}


func _die(w: World, p: Person, a: Dictionary) -> Array:
	var events := []
	w.kill(p, w.today, events)
	for row in a.rows:
		if row.heir == "":
			continue
		match row.kind:
			"county":
				eq(w.by_id[row.id].lord, row.heir, row.name)
			"vice":
				eq(w.viceroy_duchy(w.people[row.heir]), row.id)
			"kingdom", "duchy", "empire":
				var rid := w.title_holder(row.kind, row.id)
				if rid == "" and row.kind == "kingdom" and w.realms.has(row.id):
					rid = row.id
				check(w.realms.has(rid), row.name)
				if w.realms.has(rid):
					eq(w.ruler(rid).id, row.heir, row.name)
	for c in w.counties:
		check(w.living.has(c.lord), c.name)
		eq(w.realm_of_person(w.people[c.lord]), c.holder, c.name)
	return events


func _child(w: World, p: Person, age: int) -> Person:
	var q := w.make_noble(p.culture, false, age, w.today)
	q.house = p.house
	q.father = p.id
	q.traits = []
	w._register(q)
	return q


func _statesman(w: World, p: Person) -> Person:
	# 独立于长者继承的强候选人。阿尔弗雷德年长，仍接威塞克斯。
	w.people.alfred.birth_day = w.today - 20 * GameDate.YEAR_DAYS
	var q := _child(w, p, 17)
	q.base_skills.stewardship = 80
	q.base_skills.martial = 80
	return q


func _feel(w: World, p: Person, value: int) -> void:
	for q: Person in w.house_members(p.house):
		if q != p and q.adult(w.today):
			q.remember(p.id, "族中旧事", value, w.today + 365, true)


func test_preview_has_no_side_effects() -> void:
	var w := _world()
	var before := JSON.stringify(w.to_save(), "", false, true)
	for rid in w.realm_order:
		var p := w.ruler(rid)
		var a := Succession.preview(w, p)
		var heir := w.heir(rid, w.today)
		eq(a.heir, heir.id if heir != null else "")
		eq(a.rows.filter(func(row: Dictionary) -> bool: return row.kind == "county").size(), w.lands_of(p).size())
		eq(a, Succession.preview(w, p))
	eq(JSON.stringify(w.to_save(), "", false, true) == before, true, "预览不改人、存档和随机数")


func test_partition_and_empty_titles() -> void:
	var w := _world()
	var p := w.ruler("gwynedd")
	var a := Succession.preview(w, p)
	eq(_find(a, "duchy", "powys").heir, "gwriad")
	check(_find(a, "duchy", "powys").election.is_empty(), "没有议事传统")
	for c in w.counties_of(p.realm):
		if c.duchy == "powys":
			c.holder = "mercia"
			c.lord = w.ruler("mercia").id
	w._feudal_dirty = true
	a = Succession.preview(w, p)
	eq(_find(a, "duchy", "powys").heir, "anarawd", "不能封出空国")
	_die(w, p, a)


func test_primary_and_local_conditions() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	check(not Succession.set_election(w, p, "duchy", "wessex", true).ok)
	check(not Succession.set_election(w, p, "duchy", "powys", true).ok)
	check(not Succession.set_election(w, p, "kingdom", "kent", true).ok)
	var a := Succession.preview(w, p)
	eq(_find(a,"duchy","kent").election.style, "贤人会议")
	eq(_find(Succession.preview(w,w.ruler("alba")),"duchy","argyll").election.style, "宗族推举")
	for c in w.counties_in_duchy("kent"):
		c.folk = "norse"
	eq(_find(Succession.preview(w, p),"duchy","kent").election.style, "庭会")
	p.prisoner_of = w.ruler("mercia").id
	check(not Succession.set_election(w, p, "duchy", "kent", true).ok)
	p.prisoner_of = ""
	p.birth_day = w.today - 10 * 365
	check(not Succession.set_election(w, p, "duchy", "kent", true).ok)


func test_elected_duchy_keeps_main_heir_and_roundtrips() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	var q := _statesman(w, p)
	w._set_lord(w.counties_in_duchy("kent")[0], p)
	check(Succession.set_election(w, p, "duchy", "kent", true).ok)
	var a := Succession.preview(w, p)
	eq(a.heir, "alfred")
	eq(_find(a, "duchy", "kent").heir, q.id)
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(Succession.preview(loaded, loaded.ruler("wessex")), a)
	_die(loaded, loaded.ruler("wessex"), a)
	eq(loaded.ruler("wessex").id, "alfred")
	check(loaded.people[q.id].realm != "wessex")
	check(not loaded.realms.wessex.elections.has("duchy:kent"))


func test_two_elections_one_new_realm() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	var q := _statesman(w, p)
	for d in ["kent","essex"]:
		check(Succession.set_election(w, p, "duchy", d, true).ok)
	var before := w.realm_order.size()
	var a := Succession.preview(w, p)
	_die(w, p, a)
	eq(w.realm_order.size(), before + 1)
	eq(w.realms[q.realm].titles, ["kent", "essex"])


func test_election_suspends_and_can_be_removed() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	_statesman(w, p)
	check(Succession.set_election(w, p, "duchy", "kent", true).ok)
	for c in w.counties_in_duchy("kent"):
		c.folk = "welsh"
	var row := _find(Succession.preview(w, p), "duchy", "kent")
	eq(row.heir, "alfred")
	check(row.election.on and not row.election.active)
	check(Succession.set_election(w, p, "duchy", "kent", false).ok)
	check(not Succession.set_election(w, p, "duchy", "kent", true).ok)
	check(_find(Succession.preview(w, p), "duchy", "kent").election.is_empty())


func test_elected_kingdom_includes_its_own_duchies_only() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	var q := _statesman(w, p)
	w.realms.wessex.kingdoms = ["england", "wales"]
	w.realms.wessex.empire = true
	w._update_title("wessex")
	w._set_dejure("kent", "wales")
	check(not Succession.set_election(w, p, "kingdom", "england", true).ok)
	check(Succession.set_election(w, p, "kingdom", "wales", true).ok)
	check(not Succession.set_election(w, p, "duchy", "kent", true).ok)
	var a := Succession.preview(w, p)
	eq(_find(a, "kingdom", "wales").heir, q.id)
	eq(_find(a, "duchy", "kent").heir, q.id)
	eq(_find(a, "empire", "").heir, "alfred")
	_die(w, p, a)
	eq(w.realms[q.realm].kingdoms, ["wales"])
	eq(w.realms.wessex.kingdoms, ["england"])
	eq(w.realms.wessex.title, w.empire.name + "皇帝")


func test_no_eligible_elector_falls_back_without_rewriting_law() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	check(Succession.set_election(w, p, "duchy", "kent", true).ok)
	w.people.alfred.prisoner_of = w.ruler("mercia").id
	var row := _find(Succession.preview(w, p), "duchy", "kent")
	eq(row.heir, "alfred")
	check(row.election.on and not row.election.active)
	has_text(row.election.detail,"成年")


func test_extinction_mutates_no_preview() -> void:
	var w := _world()
	var p := w.ruler("east_anglia")
	for q: Person in w.children_of(p):
		w.kill(q, w.today, [])
	var before := w._next_id
	var a := Succession.preview(w, p)
	eq(a.heir, "")
	eq(a.candidates, [])
	has_text(a.note, "新主")
	eq(w._next_id, before)
	_die(w, p, a)
	check(w.ruler("east_anglia").house != p.house)


func test_family_already_holds_foreign_crown() -> void:
	var w := _world()
	var p := w.ruler("gwynedd")
	_die(w, p, Succession.preview(w, p))
	p = w.people.anarawd
	for id in ["cadell", "merfyn_ap_rhodri", "tudwal", "meurig_ap_rhodri", "gwyddelig"]:
		w.people[id].traits.append("disinherited")
	var a := Succession.preview(w, p)
	eq(a.heir, "gwriad")
	has_text(a.note, "合并")
	_die(w, p, a)
	check(not w.realms.has("gwynedd"))


func test_clan_unity_changes_only_secondary_descent() -> void:
	var w := _world()
	var p := w.ruler("gwynedd")
	w.realms.gwynedd.government = "clan"
	_feel(w, p, 250)
	var high := Succession.preview(w, p)
	eq(high.unity, 100)
	eq(_find(high, "duchy", "powys").heir, "anarawd")
	has_text(_find(high, "duchy", "powys").reason, "团结")
	_feel(w, p, -250)
	var low := Succession.preview(w, p)
	eq(low.unity, 0)
	eq(low.heir, high.heir)
	eq(_find(low, "duchy", "powys").heir, "gwriad")
	_feel(w, p, 250)
	_die(w, p, high)
	eq(w.title_holder("duchy", "powys"), "gwynedd")


func test_abbasid_low_unity_grants_a_county_not_a_crown() -> void:
	var w := _world(["persia"])
	var p := w.ruler("abbasid")
	_child(w, p, 28)
	_child(w, p, 24)
	_feel(w, p, -250)
	var low := Succession.preview(w, p)
	eq(low.unity, 0)
	var junior: Array = low.rows.filter(func(row: Dictionary) -> bool: return row.kind == "county" and row.heir != low.heir)
	eq(junior.size(), 1)
	check(junior[0].id != w.realms.abbasid.capital)
	var size := w.realm_order.size()
	_die(w, p, low)
	eq(w.realm_order.size(), size)
	eq(w.people[junior[0].heir].liege_realm, "abbasid")


func test_old_rules_and_absent_key_preserve_splits() -> void:
	var w := _world()
	var p := w.ruler("gwynedd")
	w.realms.gwynedd.government = "clan"
	_feel(w, p, 250)
	w.rules.local_laws = "off"
	var a := Succession.preview(w, p)
	eq(_find(a, "duchy", "powys").heir, "gwriad")
	check(not Succession.set_election(w, w.ruler("wessex"), "duchy", "kent", true).ok)
	w.rules.erase("local_laws")
	eq(Succession.preview(w, p), a)
	_die(w, p, a)


func test_steppe_nomads_elect_where_they_control_grazing_land() -> void:
	var w := _world(["steppe"])
	var p := w.ruler("oguz")
	var r: Dictionary = w.realms.oguz
	var primary: String = w.by_id[r.capital].duchy
	var secondary := "syr" if primary == "ustyurt" else "ustyurt"
	r.titles = [primary, secondary]
	_child(w, p, 26)
	var younger := _child(w, p, 23)
	younger.base_skills.martial = 90
	check(Succession.set_election(w, p, "duchy", secondary, true).ok)
	var a := Succession.preview(w, p)
	var row := _find(a, "duchy", secondary)
	eq(row.election.style, "部族会盟")
	eq(row.heir, younger.id)
	_die(w, p, a)
	eq(w.government(younger), "nomad")


func test_administrative_county_and_appointment_are_different() -> void:
	var w := _world(["orient"])
	var p := w.ruler("tang")
	var q := w.make_noble("han", false, 40, w.today)
	w._register(q)
	q.liege_realm = "tang"
	var land: Dictionary = w.counties_of("tang")[0]
	w._set_lord(land, q)
	var child := _child(w, q, 18)
	check(w.service.appoint(p, land.id, q).ok)
	var a := Succession.preview(w, q)
	eq(_find(a, "county", land.id).heir, child.id)
	eq(_find(a, "post", land.id).heir, "")
	has_text(a.note, "官职")
	_die(w, q, a)
	eq(w.service.post(child), "")
	eq(w.by_id[land.id].lord, child.id)
	var r := Succession.preview(w, w.ruler("angkor"))
	has_text(r.note, "贡使")
	eq(Succession.preview(w, w.ruler("heian_court")).unity, 50)


func test_viceroy_loses_eligibility_as_an_independent_king() -> void:
	var w := _world()
	var p := w.ruler("wessex")
	var q := _statesman(w, p)
	check(Succession.set_election(w, p, "duchy", "kent", true).ok)
	check(w.grant_viceroy(p, "kent", q, w.today, []).ok)
	check(not w.realms.wessex.elections.has("duchy:kent"))
	var child := _child(w, q, 1)
	q.culture = "welsh"
	var a := Succession.preview(w, q)
	eq(a.heir, child.id)
	eq(_find(a, "vice", "kent").heir, child.id)
	_die(w, q, a)
	eq(w.viceroy_duchy(child), "kent")


func test_unavailable_vassal_heirs_revert_to_liege() -> void:
	var w := _world()
	var p := w.make_noble("welsh", false, 42, w.today)
	w._register(p)
	p.liege_realm = "wessex"
	w._set_lord(w.by_id.hampshire, p)
	var q := _child(w, p, 20)
	q.prisoner_of = w.ruler("mercia").id
	var a := Succession.preview(w, p)
	eq(a.heir, "")
	eq(_find(a, "county", "hampshire").heir, w.ruler("wessex").id)
	_die(w, p, a)


func test_maternal_partition_and_equality() -> void:
	var w := _world()
	var p := w.make_noble("welsh", true, 38, w.today)
	w._register(p)
	p.liege_realm = "wessex"
	for i in 2:
		w._set_lord(w.counties_of("wessex")[i], p)
		var q := w.make_noble("welsh", true, 20 - i, w.today)
		q.house = p.house
		q.mother = p.id
		q.traits = []
		w._register(q)
	w.realms.wessex.gender_law = "equal"
	var a := Succession.preview(w, p)
	eq(a.rows.size(), 2)
	check(a.rows[0].heir != a.rows[1].heir)
	_die(w, p, a)
