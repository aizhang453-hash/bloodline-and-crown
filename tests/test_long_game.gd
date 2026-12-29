extends TestCase
## 长局里反复发生的继承、再婚、转封与存读。


func test_widowed_and_secondary_marriage_survive_reload() -> void:
	var w := World.load_867(37)
	var king := w.ruler("wessex")
	var women := w.living.values().filter(func(p: Person) -> bool: return p.female and p.adult(w.today) and p.realm == "" and not p.married())
	var first: Person = women[0]
	var second: Person = women[1]
	var late: Person = women[2]
	king.spouse = first.id
	first.spouse = king.id
	king.secondary = [second.id]
	second.spouse = king.id
	late.spouse = king.id
	late.alive = false
	late.death_day = w.today
	w.living.erase(late.id)
	king.former_spouses = [late.id]
	var restored := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var spouse := restored.ruler("wessex").living_spouse()
	check(spouse != null)
	if spouse != null:
		eq(spouse.id, first.id)
	eq(restored.ruler("wessex").secondary, [second.id])
	eq(restored.people[late.id].spouse, king.id)
	eq(restored.people[second.id].spouse, king.id)


func test_land_transfer_and_de_jure_refresh() -> void:
	var w := World.load_867(37)
	var lands := w.counties_of("wessex")
	var count := lands.size()
	var c: Dictionary = lands.back()
	var dest := "mercia"
	var prior := w.counties_of(dest).size()
	lands.clear()
	eq(w.counties_of("wessex").size(), count)
	w.transfer_county(c, dest, w.ruler(dest), w.today, [])
	eq(w.counties_of("wessex").size(), count - 1)
	eq(w.counties_of(dest).size(), prior + 1)
	var source: String = w.duchies[c.duchy].kingdom
	var other: String = "ireland" if source != "ireland" else "england"
	check(w.title_counties("kingdom", source).has(c))
	w._set_dejure(c.duchy, other)
	check(not w.title_counties("kingdom", source).has(c))
	check(w.title_counties("kingdom", other).has(c))


func test_guardians_match_the_unindexed_order() -> void:
	var w := World.load_867(37)
	var before := {}
	for p in w.living.values():
		if not p.adult(w.today):
			before[p.id] = w.teacher_candidates(p, w.today)
	for p in w.living.values():
		w._index_student(p)
	check(not before.is_empty())
	for id in before:
		eq(w.teacher_candidates(w.people[id], w.today), before[id], id)
	eq(w._school_load, w._ward_counts())


func test_person_defaults_and_history_are_kept() -> void:
	var p := Person.new()
	p.id = "late_ruler"
	p.alive = false
	p.death_day = 999999
	p.former_spouses = ["first", "second"]
	p.claims = ["realm:wessex"]
	p.past = [{"day": 300, "text": "继承"}]
	var data := p.to_save()
	check(not data.has("pregnant"))
	var q := Person.from_save(JSON.parse_string(JSON.stringify(data, "", false, true)))
	for field in Person.SAVE_FIELDS:
		eq(q.get(field), p.get(field), field)
	q.pregnant["due"] = 123
	check(Person.from_save(data).pregnant.is_empty())


func test_travel_rolls_stay_in_departure_order() -> void:
	var w := World.load_867(37)
	var ids := w.living.keys().slice(0, 4)
	ids.reverse()
	for id in ids:
		w.people[id].journey = {"act": 37, "path": []}
		w.activities.roads[id] = true
	var data: Dictionary = JSON.parse_string(JSON.stringify(w.to_save(), "", false, true))
	var restored := World.from_save(data)
	eq(restored.activities.roads.keys(), ids)
	# 旧档可重建在途名单。坏记录不能把已离队者加回去。
	var partial := restored.activities.to_save()
	partial.roads = ["unlisted", ids[1]]
	restored.activities.from_save(partial)
	eq(restored.activities.roads.keys(), [ids[1], ids[3], ids[2], ids[0]])
	partial.erase("roads")
	restored.activities.from_save(partial)
	ids.reverse()
	eq(restored.activities.roads.keys(), ids)


func test_last_day_after_reload_and_free_play() -> void:
	var w := World.load_867(37)
	var end := World.Chronicle.END
	w.today = end - 1
	var restored := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var events := restored.advance(3, end + 2)
	eq(restored.today, end)
	eq(events.filter(func(e: Dictionary) -> bool: return e.type == "end_of_era").size(), 1)
	check(restored.finished())
	eq(restored.advance(1, end + 1).size(), 0)
	restored.rules.end_date = "none"
	restored.advance(1, end + 1)
	eq(restored.today, end + 1)
	check(not restored.finished())


func _new_count(w: World, liege: String) -> Person:
	var p := w.make_noble("anglo_saxon", false, 35, w.today)
	w._register(p)
	p.liege_realm = liege
	return p


func test_vassal_crosses_a_partition() -> void:
	var w := World.load_867(37)
	var p := _new_count(w, "gwynedd")
	var a: Dictionary = w.by_id.arwystli
	var b: Dictionary = w.by_id.aberffraw
	w._set_lord(a, p)
	w._set_lord(b, p)
	w.kill(w.ruler("gwynedd"), w.today, [])
	check(a.holder != b.holder)
	eq(w.lands_of(p).size(), 1)
	for c in [a, b]:
		eq(w.realm_of_person(w.people[c.lord]), c.holder)
		if c.lord != p.id:
			eq(c.lord, w.ruler(c.holder).id)


func test_missing_liege_with_no_heir() -> void:
	var w := World.load_867(37)
	var p := _new_count(w, "")
	var c: Dictionary = w.by_id.hampshire
	w._set_lord(c, p)
	w.kill(p, w.today, [])
	eq(c.lord, w.ruler(c.holder).id)
	check(w.living.has(c.lord))


func test_load_fixes_broken_county_links() -> void:
	var w := World.load_867(37)
	var a := _new_count(w, "")
	var b := _new_count(w, "mercia")
	var dead := _new_count(w, "wessex")
	w.kill(dead, w.today, [])
	var lands := w.counties_of("wessex")
	w._set_lord(lands[0], a)
	w._set_lord(lands[1], b)
	w._set_lord(lands[2], dead)
	var saved := JSON.stringify(w.to_save(), "", false, true)
	var r := World.from_save(JSON.parse_string(saved))
	for p in [a, b]:
		eq(r.people[p.id].liege_realm, "wessex")
		eq(r.lands_of(r.people[p.id]).size(), 1)
	eq(r.by_id[lands[2].id].lord, r.ruler("wessex").id)


func test_grant_outside_realm_is_blocked() -> void:
	var w := World.load_867(37)
	var king := w.ruler("wessex")
	var c: Dictionary = w.counties_of("mercia").back()
	w._set_lord(c, king)
	var q := _new_count(w, "")
	check(not w.grant_county(king, c, q, w.today, []).ok)
	eq(c.holder, "mercia")
	eq(c.lord, king.id)
	eq(q.liege_realm, "")


func test_county_claim_after_inheriting_abroad() -> void:
	var w := World.load_867(37)
	var att := w.ruler("wessex")
	var father := _new_count(w, "gwynedd")
	w._set_lord(w.by_id.arwystli, father)
	var q := w.make_noble("anglo_saxon", false, 18, w.today)
	q.father = father.id
	q.house = father.house
	q.liege_realm = att.realm
	q.claims = ["county:london"]
	w._register(q)
	var wf := w.warfare
	var opt := {"cb": "claim", "target": "county:london", "targets": ["london"], "claimant": q.id, "label": "伦敦", "defender": w.ruler("mercia").id}
	check(wf.declare(att, opt, w.today, [], true).ok)
	var war: Dictionary = wf.wars.back()
	w.kill(father, w.today, [])
	eq(w.by_id.arwystli.lord, q.id)
	var ev := []
	wf.end_war(war, "attacker", w.today, ev)
	eq(ev.back().result, "invalid")
	eq(w.by_id.london.holder, "mercia")
	eq(q.liege_realm, "gwynedd")
	check(q.claims.has("county:london"))
	var r := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(r.by_id.arwystli.lord, q.id)
	eq(r.people[q.id].liege_realm, "gwynedd")


func test_county_claim_with_new_local_fief() -> void:
	var w := World.load_867(37)
	var att := w.ruler("wessex")
	var q := _new_count(w, "wessex")
	q.claims = ["county:london"]
	var wf := w.warfare
	var opt := {"cb": "claim", "target": "county:london", "targets": ["london"], "claimant": q.id, "label": "伦敦", "defender": w.ruler("mercia").id}
	check(wf.declare(att, opt, w.today, [], true).ok)
	var war: Dictionary = wf.wars.back()
	w._set_lord(w.by_id.hampshire, q)
	wf.end_war(war, "attacker", w.today, [])
	eq(w.by_id.london.lord, q.id)
	eq(w.by_id.hampshire.lord, q.id)
	check(not q.claims.has("county:london"))


func test_viceroy_keeps_office_when_other_duchy_splits() -> void:
	var w := World.load_867(37)
	var k := w.ruler("mercia")
	var p := _new_count(w, "mercia")
	p.house = k.house
	check(w.grant_viceroy(k, "lindsey", p, w.today, []).ok)
	w._set_lord(w.by_id.gloucester, p)
	w._set_lord(w.by_id.lincoln, p)
	var v := _new_count(w, "mercia")
	w._set_lord(w.by_id.louth, v)
	eq(w.lands_of(p)[0].id, "gloucester")
	var son := _new_count(w, "mercia")
	w._split_realm("mercia", "hwicce", son)
	eq(p.liege_realm, "mercia")
	eq(w.liege_of(v), p)
	eq(w.liege_of(p), k)
	eq(w.by_id.lincoln.lord, p.id)
	eq(w.by_id.gloucester.lord, son.id)
	var r := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	eq(r.people[p.id].liege_realm, "mercia")
	eq(r.by_id.lincoln.lord, p.id)
	eq(r.viceroy_duchy(r.people[p.id]), "lindsey")
