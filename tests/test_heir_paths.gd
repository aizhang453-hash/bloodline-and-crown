extends TestCase
## 在世家主选择偏爱的子孙，死亡后另选族人。无论选谁，领地归属都按已结算结果。
var w: World
var p: Person
var q: Person


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"})
	p = w.ruler("wessex")
	w.player = p.id
	q = kin(w,p)


static func kin(world: World, parent: Person, age := 18) -> Person:
	var c := world.make_noble(parent.culture,true,age,world.today,parent.own_rite())
	c.house = parent.house
	c.father = parent.id
	c.homeland = parent.homeland
	world._register(c)
	return c


func test_favourite_is_not_a_grant() -> void:
	var heir := w.heir(p.realm,w.today)
	var before := w.rng.state
	var assets := [q.gold,q.prestige]
	check(HeirPaths.prefer(w,p,q.id).ok)
	eq(w.heir(p.realm,w.today),heir)
	eq(w.rng.state,before)
	eq(assets,[q.gold,q.prestige])
	check(HeirPaths.prefer(w,p,"").ok)
	eq(HeirPaths.favourite(w,p),"")


func test_only_descendants_and_only_player() -> void:
	var other := w.ruler("mercia")
	check(not HeirPaths.prefer(w,p,other.id).ok)
	check(not HeirPaths.prefer(w,q,q.id).ok)
	var c := kin(w,q,8)
	check(HeirPaths.prefer(w,p,c.id).ok)
	q.alive = false
	check(c in HeirPaths.relatives(w,p))
	check(not HeirPaths.prefer(w,p,q.id).ok)


func test_landless_picks_do_not_steal_assets() -> void:
	check(HeirPaths.prefer(w,p,q.id).ok)
	var who := w.heir(p.realm,w.today)
	w.kill(p,w.today,[])
	eq(w.player,who.id)
	eq(HeirPaths.options(w)[0].id,q.id)
	var before := [who.gold,q.gold,who.prestige,q.prestige]
	var lands := w.lands_of(who).size()
	check(HeirPaths.follow(w,q.id).ok)
	eq(w.player,q.id)
	eq(w.ruler("wessex"),who)
	eq(w.lands_of(who).size(),lands)
	eq(before,[who.gold,q.gold,who.prestige,q.prestige])
	check(not w.service.camp(q).is_empty())
	check(not HeirPaths.follow(w,who.id).ok)
	eq(w.player,q.id)


func test_preferences_and_pending_survive_save() -> void:
	HeirPaths.prefer(w,p,q.id)
	var loaded := World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var owner: Person = loaded.people[p.id]
	eq(HeirPaths.favourite(loaded,owner),q.id)
	loaded.kill(owner,loaded.today,[])
	var again := World.from_save(JSON.parse_string(JSON.stringify(loaded.to_save())))
	eq(HeirPaths.options(again)[0].id,q.id)
	check(HeirPaths.follow(again,again.player).ok)
	eq(again.player,again.ruler("wessex").id)
	eq(again.lineage,{})
	eq(again.rules.local_laws,"on")
	eq(again.rules.supplies,"on")


func test_old_rules_are_not_overwritten() -> void:
	var d := w.to_save().duplicate(true)
	d.erase("lineage")
	d.rules.erase("local_laws")
	d.rules.erase("supplies")
	var loaded := World.from_save(d)
	eq(loaded.rules.local_laws,"off")
	eq(loaded.rules.supplies,"off")
	eq(loaded.rules.wars,"off")
	eq(loaded.lineage,{})
	d.rules.supplies = "on"
	var partial := World.from_save(d)
	eq(partial.rules.local_laws,"off")
	eq(partial.rules.supplies,"on")


func test_minors_hostages_and_captives() -> void:
	var young := kin(w,p,6)
	check(HeirPaths.problem(w,young) != "")
	q.prisoner_of = p.id
	check(HeirPaths.problem(w,q) != "")
	q.prisoner_of = ""
	q.hostage_of = "wessex"
	check(HeirPaths.problem(w,q) != "")
	q.hostage_of = ""
	q.journey = {"kind":"study"}
	check(HeirPaths.problem(w,q) != "")
	q.journey = {}
	w.east.s.envoys.append({"who":q.id})
	check(HeirPaths.problem(w,q) != "")
	w.east.s.envoys.clear()
	q.clergy = true
	check(HeirPaths.problem(w,q) != "")


func test_rechecks_before_switch_and_no_unrelated_person() -> void:
	w.kill(p,w.today,[])
	var current := w.player
	check(not HeirPaths.follow(w,w.ruler("mercia").id).ok)
	q.prisoner_of = current
	check(not HeirPaths.follow(w,q.id).ok)
	eq(w.player,current)
	check(w.service.camp(q).is_empty())
	check(HeirPaths.follow(w,current).ok)


func test_landed_relative_keeps_holdings() -> void:
	var c: Dictionary = w.lands_of(p)[0]
	w._set_lord(c,q)
	q.liege_realm = "wessex"
	w.kill(p,w.today,[])
	check(HeirPaths.follow(w,q.id).ok)
	eq(c.lord,q.id)
	check(w.service.camp(q).is_empty())
	eq(q.liege_realm,"wessex")


func test_no_choice_from_other_deaths() -> void:
	HeirPaths.prefer(w,p,q.id)
	w.kill(w.ruler("mercia"),w.today,[])
	eq(HeirPaths.favourite(w,p),q.id)
	check(HeirPaths.options(w).is_empty())
	check(not w.lineage.has("choice"))
