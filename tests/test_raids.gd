extends TestCase
## 劫掠用现有军队，不宣战、不占地。分开测搜掠、截击、返航和存档。
var w: World
var wf: Warfare
var raids: Raids
var p: Person
var foe: Person
var a: Dictionary
var events := []


func before_each() -> void:
	w = World.load_867(7, {"wars": "off"})
	wf = w.warfare
	raids = wf.raids
	p = w.ruler("dublin")
	w.player = p.id
	foe = w.ruler("dyfed")
	foe.prisoner_of = w.ruler("wessex").id  # 默认不派兵，拦截另测


func tick(n: int) -> void:
	for i in n:
		w.today += 1
		wf.daily(w.today, events)


func depart() -> void:
	check(raids.muster(p, w.today).ok)
	a = wf.army_of(p.id)
	check(wf.order_move(a, "dyfed").ok)
	check(a.path.any(func(e: Array) -> bool: return e[2]))
	for i in 40:
		tick(1)
		if a.raid.need > 0:
			break
	check(a.raid.need > 0)


func test_access() -> void:
	eq(w.realm_order.filter(func(id: String) -> bool: return raids.ships(w.ruler(id))).size(), 7)
	check(not raids.eligible(w.ruler("wessex")))
	check(raids.eligible(w.ruler("alba")))
	check(not raids.ships(w.ruler("alba")))
	check(raids.ships(w.ruler("faroe")))
	check(raids.ships(p))
	w.realms.dublin.government = "feudal"
	check(raids.eligible(p), "旧神信徒改制后也可以劫掠")
	w.realms.alba.government = "feudal"
	check(not raids.eligible(w.ruler("alba")))
	p.prisoner_of = foe.id
	check(not raids.muster(p, w.today).ok)


func test_land_only() -> void:
	p = w.ruler("alba")
	w.player = p.id
	check(raids.muster(p, w.today).ok)
	a = wf.army_of(p.id)
	check(not wf.order_move(a, "faroe").ok)
	check(not wf.order_move(a, "iceland").ok)
	check(wf.route(a.loc, "faroe", true).is_empty())
	check(not wf.route(a.loc, "faroe").is_empty())
	var found := false
	for c in w.counties:
		if c.holder != p.realm and wf.order_move(a, c.id).ok:
			found = true
			check(raids.borders(p, c))
			check(not a.path.any(func(e: Array) -> bool: return e[2]))
	check(found)


func test_costs_and_truce() -> void:
	wf.raise(p, w.today)
	var levy := wf.upkeep(wf.army_of(p.id))
	var guard := w.troops.pay(p)
	wf.disband(wf.army_of(p.id))
	raids.muster(p, w.today)
	a = wf.army_of(p.id)
	check(is_equal_approx(levy, 2.0 * wf.upkeep(a)))
	check(is_equal_approx(guard, 2.0 * w.troops.pay(p)))
	check(raids.barred(p, w.by_id.dyfed, ["dyfed"]) != "")
	wf.set_truce("dyfed", "dublin", w.today + 30)
	check(not wf.order_move(a, "dyfed").ok)
	check(wf.order_move(a, "dublin").ok)
	tick(30)
	check(wf.order_move(a, "dyfed").ok)


func test_raid_and_return() -> void:
	var c: Dictionary = w.by_id.dyfed
	var control: float = c.control
	var days := w.land.days_of(foe, c, "district", 1)
	depart()
	check(not wf.order_move(a, "dublin").ok)
	check(not wf.disband(a).ok)
	check(not raids.return_home(a).ok)
	var before := p.gold
	tick(a.raid.need - 1)
	var haul := int(a.raid.loot)
	check(haul > 0 and haul <= raids.capacity(a))
	eq(p.gold, before, "尚未入账")
	eq(c.holder, "dyfed")
	eq(c.occupier, "")
	eq(c.control, maxf(0.0, control - 5.0))
	check(wf.sieges.is_empty() and wf.wars.is_empty())
	check(w.land.days_of(foe, c, "district", 1) > days)
	eq(raids.until(p.realm, c.id), w.today + 5 * GameDate.YEAR_DAYS)
	eq(raids.until("man", c.id), 0)
	check(not wf.disband(a).ok)
	check(raids.return_home(a).ok)
	var ship_cost := wf.soldiers(a) / 100.0 * War.SHIP_GOLD
	var prestige := p.prestige
	tick(20)
	eq(a.loc, "dublin")
	eq(a.raid.loot, 0)
	eq(p.prestige, prestige + haul)
	check(is_equal_approx(p.gold, before + haul - ship_cost))
	check(not wf.order_move(a, c.id).ok)
	eq(events.filter(func(e: Dictionary) -> bool: return e.type == "raid" and e.stage == "home").size(), 1)
	w.today = raids.until(p.realm, c.id)
	eq(w.land.days_of(foe, c, "district", 1), days)
	check(wf.order_move(a, c.id).ok)


func test_interception() -> void:
	depart()
	tick(a.raid.need - 1)
	var amount := int(a.raid.loot)
	foe.prisoner_of = ""
	check(wf.raise(foe, w.today).ok)
	var b := wf.army_of(foe.id)
	b.loc = a.loc
	b.gather = 0
	var balance := foe.gold
	wf._check_battle(b, w.today, events)
	eq(wf.battles.size(), 1)
	var clash: Dictionary = wf.battles[a.battle]
	eq(clash.war, -1)
	eq(clash.a, [a.id])
	var restored := reload_world()
	eq(restored.warfare.battles[clash.id].a[0], a.id)
	wf._end_battle(clash, false, w.today, events)
	eq(foe.gold, balance + amount)
	check(not a.has("raid"))
	check(wf.wars.is_empty())
	check(events.any(func(e: Dictionary) -> bool: return e.type == "raid" and e.stage == "recover"))


func reload_world() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(), "", false, true)))


func test_save_in_both_directions() -> void:
	depart()
	var other := reload_world()
	var copy := other.warfare.army_of(p.id)
	eq(copy.raid, a.raid)
	for i in 30:
		tick(1)
		other.today += 1
		other.warfare.daily(other.today, [])
	eq(a.raid, copy.raid)
	eq(raids.recent, other.warfare.raids.recent)
	check(raids.return_home(a).ok)
	tick(1)
	other = reload_world()
	for i in 20:
		tick(1)
		other.today += 1
		other.warfare.daily(other.today, [])
	check(is_equal_approx(other.people[p.id].gold, p.gold))
	eq(other.warfare.army_of(p.id).raid.loot, 0)
	eq(other.by_id.dyfed.raid_until, w.by_id.dyfed.raid_until)


func test_legacy_save() -> void:
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.to_save()))
	s.warfare.erase("raided")
	for row in s.counties:
		row[9].erase("raid_until")
	var other := World.from_save(s)
	check(other.warfare.raids.recent.is_empty())
	eq(other.by_id.dyfed.raid_until, 0)
	check(other.warfare.raids.muster(other.ruler("dublin"), other.today).ok)


func test_invalidated_mid_raid() -> void:
	depart()
	wf.set_truce("dublin", "dyfed", w.today + 60)
	foe.prisoner_of = ""
	check(wf.raise(foe, w.today).ok)
	tick(1)
	check(wf.battles.is_empty(), "停战当日不能再拦截")
	check(raids.threat(foe.id).is_empty())
	tick(29)
	eq(a.loc, "dublin")
	eq(a.raid.loot, 0)
	check(raids.recent.is_empty())


func test_ai_defence() -> void:
	foe.prisoner_of = ""
	w.realms.dyfed.special = 5000
	depart()
	check(not wf.army_of(foe.id).is_empty())
	check(wf.battles.size() == 1)
	tick(50)
	eq(raids.until("dublin", "dyfed"), 0)
	check(wf.wars.is_empty())


func test_ai_expedition() -> void:
	w.player = ""
	p.gold = 100.0
	w.realms.dublin.special = 500
	raids._expedition(p, w.today)
	check(wf.army_of(p.id).has("raid"))
	tick(135)
	check(wf.army_of(p.id).is_empty())
	check(events.any(func(e: Dictionary) -> bool: return e.type == "raid" and e.stage == "start"))


func test_multiple_targets() -> void:
	depart()
	tick(a.raid.need - 1)
	var first := int(a.raid.loot)
	check(first > 0 and first < raids.capacity(a))
	var other := w.ruler("wessex")
	other.prisoner_of = p.id
	check(wf.order_move(a, "wiltshire").ok)
	tick(45)
	eq(a.raid.foes, ["dyfed", "wessex"])
	eq(a.raid.loot, raids.capacity(a))
	check(not wf.order_move(a, "man").ok)
	check(raids.return_home(a).ok)
	tick(45)
	var deliveries := events.filter(func(e: Dictionary) -> bool: return e.type == "raid" and e.stage == "home")
	eq(deliveries.size(), 1)
	if not deliveries.is_empty():
		eq(deliveries[0].value, raids.capacity(a))
	check(a.raid.foes.is_empty())


func test_overload_after_victory() -> void:
	depart()
	tick(a.raid.need - 1)
	var haul := int(a.raid.loot)
	foe.prisoner_of = ""
	check(wf.raise(foe, w.today).ok)
	wf._check_battle(wf.army_of(foe.id), w.today, events)
	wf._lose(a, 200.0)
	wf._end_battle(wf.battles[a.battle], true, w.today, events)
	check(haul > raids.capacity(a))
	eq(a.raid.loot, raids.capacity(a))
	var drops := events.filter(func(e: Dictionary) -> bool: return e.type == "raid" and e.stage == "drop")
	eq(drops.size(), 1)
	if not drops.is_empty():
		eq(drops[0].value, haul - int(a.raid.loot))
	var prestige := p.prestige
	check(raids.return_home(a).ok)
	tick(30)
	eq(p.prestige, prestige + raids.capacity(a))


func test_lone_county_retreat() -> void:
	depart()
	tick(a.raid.need - 1)
	foe.prisoner_of = ""
	check(wf.raise(foe, w.today).ok)
	var guard := wf.army_of(foe.id)
	guard.gather = 0
	wf._check_battle(guard, w.today, events)
	var fight: Dictionary = wf.battles[a.battle]
	fight.day = War.MANEUVER_DAYS + War.EARLY_DAYS + 1
	wf._lose(guard, 50.0)
	wf._end_battle(fight, true, w.today, events)
	check(wf.army_of(foe.id).is_empty())
	check(foe.levy_ratio > 0.0 and foe.levy_ratio < 1.0)
	tick(1)
	check(wf.battles.is_empty(), "无处可退的守军不能在同一天被打第二次")
