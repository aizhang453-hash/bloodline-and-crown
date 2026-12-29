extends TestCase
const Book := preload("res://scripts/chronicle.gd")
const SALT := "rh_875_changan"
const COURT := "rh_881_changan"
const BOATS := "rh_1177_west_lake"
const WORKS := "rh_1181_west_lake"


func _world(realm: String) -> World:
	var w := World.load_867(38, {"wars":"off"}, false, RegionAtlas.CURRENT)
	w.player = w.ruler(realm).id
	w.me().gold = 40.0
	return w


func _fire(w: World, id: String) -> Dictionary:
	w.today = int(Book.by_id[id].at)
	var events := []
	w.chronicle.on_day(w, w.today, events)
	for e in events:
		if e.type == "chronicle" and e.entry.id == id:
			return e
	return {}


func _pick(w: World, event: Dictionary, key: String) -> String:
	if event.is_empty() or event.local == "":
		return ""
	return Book.respond(Book.story(w, event).ctx, key)


func _land(c: Dictionary) -> Array:
	return [c.control, c.mood, c.prosper, c.garrison, c.scar_until, c.occupier]


func test_changan_stays_safe() -> void:
	var w := _world("tang")
	var wars := w.warfare.wars.size()
	var before := _land(w.by_id.changan)
	var salt := _fire(w, SALT)
	eq(_land(w.by_id.changan), before, "请愿本身不会伤及长安")
	check(_pick(w, salt, "inspect") != "")
	var shu := _land(w.by_id.chengdu)
	var e := _fire(w, COURT)
	check(not e.is_empty())
	if not e.is_empty():
		has_text(e.entry.result, "在京议政")
		has_text(e.entry.result, "巡查")
		eq(e.local, "", "京城无事，不弹出逃难选项")
	eq(w.warfare.wars.size(), wars)
	eq(_land(w.by_id.chengdu), shu)
	eq(w.me().gold, 40)


func test_chengdu_aid_survives_reload() -> void:
	var w := _world("tang")
	check(_pick(w, _fire(w, SALT), "remit") != "")
	var back := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	back.by_id.changan.occupier = back.ruler("nanzhao").id
	var e := _fire(back, COURT)
	eq(back.me().gold, 30, "车驾尚未启程")
	check(_pick(back, e, "refuge") != "")
	eq(_pick(back, e, "refuge"), "")
	eq(back.me().gold, 26, "减征后盐户接济，一次扣款")
	eq(back.realms.tang.capital, "changan")
	eq(back.by_id.changan.occupier, back.ruler("nanzhao").id)


func test_refuge_requires_both_loss_and_safe_destination() -> void:
	var w := _world("tang")
	check(_pick(w, _fire(w, SALT), "inspect") != "")
	w.by_id.changan.occupier = w.ruler("nanzhao").id
	w.warfare.sieges.chengdu = {"by":w.ruler("nanzhao").id}
	check(_fire(w, COURT).is_empty())
	check(w.chronicle.reports.has(COURT))
	eq(w.me().gold, 40)
	eq(w.realms.tang.capital, "changan")


func test_liberated_before_reply() -> void:
	var w := _world("tang")
	check(_pick(w, _fire(w, SALT), "inspect") != "")
	w.by_id.changan.occupier = w.ruler("nanzhao").id
	var e := _fire(w, COURT)
	check(not e.is_empty())
	w.by_id.changan.occupier = ""
	eq(_pick(w, e, "refuge"), "")
	eq(w.me().gold, 40)


func test_quiet_lake_does_not_charge_or_replace_king() -> void:
	var w := _world("angkor")
	var king := w.me()
	w.by_id.west_lake.prosper = 10.0
	var before := _land(w.by_id.west_lake)
	for id in [BOATS, WORKS]:
		check(_fire(w, id).is_empty())
		check(w.chronicle.reports.has(id))
		check(not w.chronicle.entries.any(func(e: Dictionary) -> bool: return e.id == id))
	eq(_land(w.by_id.west_lake), before)
	eq(w.ruler("angkor"), king)
	eq(king.gold, 40)
	check(not w.people.has("guest_1181_west_lake"))


func test_attack_and_repair_count_once() -> void:
	var w := _world("angkor")
	var c: Dictionary = w.by_id.west_lake
	w.land.sacked(c, int(Book.by_id[BOATS].at) - 3)
	var damaged := _land(c)
	var nearby := _land(w.by_id.sambor)
	var e := _fire(w, BOATS)
	eq(_land(c), damaged, "战损已经结算")
	check(_pick(w, e, "boats") != "")
	var back := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))
	var repair := _fire(back, WORKS)
	check(_pick(back, repair, "canal") != "")
	eq(_pick(back, repair, "canal"), "")
	eq(back.me().gold, 31, "转移船具花 5，修水道只花 4")
	eq(_land(back.by_id.sambor), nearby)
	eq(back.ruler("angkor").id, w.player)
	check(back.people.has("guest_1181_west_lake"))


func test_sambor_raid_cannot_rebuild_west_lake() -> void:
	var w := _world("angkor")
	check(_fire(w, BOATS).is_empty())
	var before := _land(w.by_id.west_lake)
	w.by_id.sambor.raid_until = w.today + 1 + Raids.YEARS * GameDate.YEAR_DAYS
	var e := _fire(w, WORKS)
	eq(e.get("local", ""), "sambor")
	eq(_pick(w, e, "walls"), "")
	check(_pick(w, e, "canal") != "")
	eq(_land(w.by_id.west_lake), before)
	eq(w.me().gold, 32)


func test_battle_without_damage_requires_no_repairs() -> void:
	var w := _world("angkor")
	w.chronicle.battle(w, {"loc":"west_lake", "day":int(Book.by_id[BOATS].at) - 4, "war":-1,
			"winner":w.player, "loser":w.ruler("nanzhao").id})
	check(_pick(w, _fire(w, BOATS), "watch") != "")
	check(_fire(w, WORKS).is_empty() and w.chronicle.reports.has(WORKS))
	eq(w.me().gold, 40)
