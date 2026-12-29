extends TestCase
## 本地候选人只在确定招募、说亲或封地之后入册。

var w: World
var hud: Hud
var king: Person


func before_each() -> void:
	w = World.load_867(867)
	king = w.ruler("wessex")
	w.player = king.id
	hud = Hud.new(w, Clock.new(w.today), null)
	hud.player_id = king.id
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)


func after_each() -> void:
	hud.free()


func _locals(rows: Array) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row.get("new", false))


func test_browsing_does_not_change_world_or_random_sequence() -> void:
	var before := JSON.stringify(w.to_save(), "", false, true)
	var first := {}
	for i in 3:
		var choices := _locals(hud._match_rows(w.people.alfred, 0))
		eq(choices.size(), 3)
		var person: Person = choices[0].person
		if i == 0:
			first = person.to_save()
		eq(person.to_save(), first, "同一局面再次查看同一批人")
		eq(_locals(hud._concubine_rows(w.ruler("great_army"), 0)).size(), 3)
		eq(_locals(hud._grant_rows(king, {"county":"test"})).size(), 3)
		hud._court_pick_rows(king, "poet")
		hud._council_pick_rows(king, "marshal")
	check(JSON.stringify(w.to_save(), "", false, true) == before, "反复浏览不消耗编号、随机数，也不留下空家族")


func test_grant_after_other_person_arrives() -> void:
	var land: Dictionary = w.lands_of(king)[1]
	var options := _locals(hud._grant_rows(king, {"county":land.id}))
	var q: Person = options[0].person
	var other := w.make_noble(w.realms.wessex.culture, false, 22, w.today, king.own_rite())
	w._register(other)
	eq(q.name, other.name, "与原有实际生成顺序一致")
	eq(q.dna, other.dna)
	var count := w.houses.size()
	var ev := []
	check(w.grant_county(king, land, q, w.today, ev).ok)
	eq(w.houses.size(), count + 1)
	check(q.house != other.house and q.id != other.id)
	eq(w.people[other.id], other)
	eq(w.people[land.lord], q)
	eq(ev.back().target, q.id)


func test_chosen_spouse_keeps_name_traits_and_lineage() -> void:
	var p: Person = w.people.alfred
	var q: Person = _locals(hud._match_rows(p, 0))[0].person
	var count := w.houses.size()
	var genes := q.dna.duplicate(true)
	var traits := q.traits.duplicate()
	var chosen := q.name
	check(w.propose(p, q, w.today, []).ok)
	eq(w.houses.size(), count + 1)
	eq(w.house_name(q.house), chosen + "家族")
	var restored := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var spouse: Person = restored.people[p.id].living_spouse()
	eq(spouse.id, q.id)
	eq(spouse.name, chosen)
	eq(spouse.traits, traits)
	eq(JSON.stringify(spouse.dna), JSON.stringify(JSON.parse_string(JSON.stringify(genes))))
	eq(restored.house_members(q.house)[0], spouse)


func test_hire_only_creates_family_on_success() -> void:
	var count := w.houses.size()
	var row: Dictionary = hud._court_pick_rows(king, "poet").back()
	var q: Person = row.person
	king.gold = 0.0
	check(not row["do"].call([]).ok)
	eq(w.houses.size(), count)
	check(not w.people.has(q.id))
	king.gold = 100.0
	check(row["do"].call([]).ok)
	eq(w.houses.size(), count + 1)
	eq(w.household.holders(king, "poet")[0], q)
	eq(w.house_members(q.house)[0], q)


func test_council_registers_one_house_and_none_for_clergy() -> void:
	var count := w.houses.size()
	var marshal: Person = _locals(hud._council_pick_rows(king, "marshal"))[0].person
	var priest: Person = _locals(hud._council_pick_rows(king, "chaplain"))[0].person
	check(w.council.appoint(king, "marshal", marshal, w.today).ok)
	check(w.council.appoint(king, "chaplain", priest, w.today).ok)
	eq(w.houses.size(), count + 1)
	eq(w.house_members(marshal.house)[0], marshal)
	eq(priest.house, "")
	check(priest.clergy and priest.id != marshal.id)
	eq(w.council.member(king, "chaplain"), priest)
