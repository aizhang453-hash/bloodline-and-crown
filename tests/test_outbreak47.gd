extends TestCase
var w: World
var m: Remembrance
var g: Remembrance.Health
var h: Person
var at: String
var next: Person


func before_each() -> void:
	w = World.load_867(7, {"wars":"off"})
	h = w.ruler("wessex")
	h.gold = 100
	h.prestige = 100
	w.player = h.id
	m = w.memory
	g = m.health
	at = w.activities.home(h)
	next = m.locations.heir(h)


func start() -> Array:
	var ev := []
	m.strike(at)
	g.daily(ev)
	return ev


func load_game(save: Dictionary) -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(save, "", false, true)))


func hire() -> Person:
	var doc := w.household.stranger(h,"physician",true,w.household.rng)
	check(w.household.appoint(h,"physician",doc,w.today).ok)
	return doc


## 固定一个下一日会染病的本局种子，便于单测病程；不改变世界随机数。
func next_sick() -> void:
	for n in 10000:
		w.name_seed=n
		if g.roll(h.id,at,int(m.s.sick[at].since),w.today+1)<g.day_chance(1):
			w.today+=1
			g.daily([])
			return
	check(false,"没有找到测试用种子")


func test_first_warning_and_short_visit() -> void:
	var chance := h.yearly_death_chance(w.today)
	var rng := w.rng.state
	var ev := start()
	eq(h.yearly_death_chance(w.today),chance)
	eq(w.rng.state,rng)
	eq(g.exposed(next).since,w.today)
	check(ev.any(func(e: Dictionary)->bool:return e.text.contains("继承人")))
	check(g.illness(h).is_empty())
	next.journey = {"at":"dorset"}
	g.daily([])
	check(g.exposed(next).is_empty())
	w.today+=1
	g.daily([])
	check(g.illness(next).is_empty())
	check(not m.s.sick[at].tested.has(next.id))


func test_compare_same_save() -> void:
	hire()
	start()
	var save := w.to_save().duplicate(true)
	var log := []
	for style in ["wait","relief","doctor","shelter","all","reload"]:
		var re := load_game(save)
		var h2 := re.me()
		var care := re.memory.health
		if style in ["relief","all"]:
			check(re.memory.relief(h2,at).ok)
		if style in ["doctor","all"]:
			check(care.care(h2,h2).ok)
		if style in ["shelter","all"]:
			check(care.retreat(h2).ok)
		var chance: int = care.estimate(h2,at,{}).chance
		for i in 30:
			re.today += 1
			care.daily([])
		var sick := not care.illness(h2).is_empty()
		log.append([chance,sick])
		if style == "all":
			eq(chance,1)
			eq(h2.gold,90)
			eq(h2.prestige,85)
			check(not sick)
	eq(log.front(),log.back())
	eq(log[1][0],maxi(1,log[0][0]-12))
	eq(log[2][0],maxi(1,log[0][0]-15))
	eq(log[3][0],maxi(1,log[0][0]-20))
	print("paired outcomes ",log)


func test_condition_then_recovery_and_no_repeat() -> void:
	m.strike(at,2,false,"时疫",false,w.today,1)
	g.daily([])
	var base := h.health(w.today)
	var chance := h.yearly_death_chance(w.today)
	var rng := w.rng.state
	next_sick()
	check(h.alive)
	eq(w.rng.state,rng)
	check(not g.illness(h).is_empty())
	eq(h.health(w.today),base-2)
	check(h.yearly_death_chance(w.today)>chance)
	var until: int = g.illness(h).until
	g.daily([])
	eq(h.conditions.size(),1)
	var re := load_game(w.to_save())
	eq(re.memory.health.illness(re.me()).until,until)
	re.today = until
	re.memory.health.daily([])
	check(re.memory.health.illness(re.me()).is_empty())
	eq(re.me().health(re.today),base)
	eq(re.memory.s.patients.has(h.id),false)
	re.memory.health.daily([])
	check(re.memory.health.exposed(re.me()).is_empty())
	check(re.memory.s.sick[at].tested.has(h.id))


func test_prevent_one_and_reassign() -> void:
	var doc := hire()
	start()
	check(g.care(h,next).ok)
	check(not g.care(h,h).ok)
	check(not g.care(h,next).ok)
	eq(g.attending(doc),next)
	check(g.withdraw(h,next).ok)
	check(g.care(h,h).ok)
	eq(h.gold,94)
	check(w.household.dismiss(h,"physician",doc,w.today).ok)
	g.daily([])
	check(not g.exposed(h).has("doctor"))
	eq(g.estimate(h,at,{}).chance,4+roundi(0.72*m.plagues.pressure(at).value))


func test_treat_after_onset_only_once() -> void:
	start()
	next_sick()
	hire()
	var before: int = g.illness(h).until
	check(g.care(h,h).ok)
	eq(g.illness(h).health,-1.0)
	eq(g.illness(h).until,before-45)
	check(not g.care(h,h).ok)
	eq(h.gold,97)
	var re := load_game(w.to_save())
	check(not re.memory.health.care(re.me(),re.me()).ok)
	re.today=before-45
	re.memory.health.daily([])
	check(re.memory.health.illness(re.me()).is_empty())


func test_hostage_and_shelter() -> void:
	var child: Person = w.people.aethelhelm
	child.hostage_of="mercia"
	start()
	eq(m.locations.place(child,{}),w.activities.home(w.ruler("mercia")))
	check(g.exposed(child).is_empty())
	check(g.retreat(h).ok)
	check(not g.retreat(h).ok)
	check(not g.protected_at_home(child))
	check(g.protected_at_home(h))
	check(w.activities.free_problem(h).contains("暂避"))
	check(w.hall.absent(h).contains("暂避"))
	check(g.reopen(h).ok)
	check(not g.protected_at_home(h))
	eq(h.prestige,85)
	check(g.retreat(h).ok)
	check(m.relief(h,at).ok)
	w.today+=45
	g.daily([])
	check(g.shelter(h).is_empty())
	check(not m.s.sick.has(at))
	check(m.s.safe.has(at))
	check(not m.relief(h,at).ok)


func test_1348_and_shared_relief() -> void:
	var day:=GameDate.to_day(1348,1,1)
	w.today=day
	var before:=h.health(day)
	var ev:=[]
	w.chronicle.on_day(w,day,ev)
	eq(h.health(day),before)
	g.daily(ev)
	eq(g.exposed(h).since,day)
	var story: Dictionary
	for e in ev:
		if e.type == "chronicle" and e.entry.id == "black_death":
			story = World.Chronicle.story(w,e)
	check(not story.is_empty())
	var county: String = story.ctx.county
	eq(w.story.cost_of(story,0),7)
	check(w.story.choose(story,0).contains("7"))
	eq(h.gold,93)
	check(m.s.aid.has(county))
	check(not m.relief(h,county).ok)
	eq(w.story.choose(story,0),"")
	eq(h.gold,93)
	eq(m.s.sick[county].end,day+45)
	eq(m.s.sick[at].disease,"黑死病")


func test_old_save_gets_a_warning() -> void:
	var d:=w.to_save().duplicate(true)
	d.memory.sick[at]={"level":0,"end":w.today+90,"move":w.today-10}
	for key in ["exposed","patients","journal","shelter","moving"]:
		d.memory.erase(key)
	var re:=load_game(d)
	re.memory.health.daily([])
	eq(re.memory.health.exposed(re.me()).since,re.today)
	check(re.memory.health.illness(re.me()).is_empty())
	re.kill(re.me(),re.today,[])
	check(not re.memory.s.exposed.has(h.id))


func test_brief_visit_and_invalid_payment() -> void:
	hire()
	next.journey = {"at":"dorset"}
	start()
	w.today += 110
	next.journey.clear()
	m.s.moving[next.id] = true
	g.daily([])
	check(not g.exposed(next).is_empty())
	check(g.estimate(next,at,{}).daily > 0.0)
	next.journey = {"at":"dorset"}
	g.daily([])
	check(not g.care(h,next).ok)
	eq(h.gold,100)
	h.prestige = 14
	check(not g.retreat(h).ok)
	eq(h.prestige,14)
	h.gold = 6
	check(not m.relief(h,at).ok)
	eq(h.gold,6)


func test_child_and_attendant_absent() -> void:
	var young: Person = w.people.aethelhelm
	var nurse := w.household.stranger(h,"nurse",true,w.household.rng)
	check(w.household.appoint(h,"nurse",nurse,w.today).ok)
	var doc := hire()
	start()
	check(young.age(w.today)<10)
	w.today += 40
	var level := w.household.level(h,"nurse")
	check(level > 0)
	eq(g.estimate(young,at,{}).chance, g.estimate(h,at,{}).chance-level)
	eq(g.estimate(young,at,{nurse.id:at}).chance,g.estimate(h,at,{}).chance)
	check(g.care(h,young).ok)
	doc.journey = {"at":"dorset"}
	var ev: Array = []
	g.daily(ev)
	check(not g.exposed(young).has("doctor"))
	eq(g.estimate(young,at,{}).chance,4+roundi(0.72*m.plagues.pressure(at).value)-level)
	check(ev.any(func(e: Dictionary) -> bool: return e.text.contains("专护已中断")))
	check(not g.care(h,young).ok)
	eq(h.gold,97)


func test_cough_does_not_exclude_outbreak_or_change_injury() -> void:
	hire()
	var wound := {"text":"落马受伤","health":-1.0,"until":w.today+260}
	h.conditions.append(wound)
	check(not g.care(h,h).ok)
	var cough := {"text":"咳嗽拖成了重病","health":-2.0,"until":w.today+100}
	h.conditions.append(cough)
	check(g.care(h,h).ok)
	eq(cough.until,w.today+55)
	eq(wound.until,w.today+260)
	start()
	check(not g.exposed(h).is_empty())
	next_sick()
	check(not g.illness(h).is_empty())
	w.today += 54
	g.daily([])
	eq(h.conditions.size(),2)
	eq(g.complaint(h).text,"时疫")
	w.today += 95
	g.daily([])
	eq(h.conditions,[wound])


func test_warning_for_neighbor_and_clear() -> void:
	var source := ""
	for c in w.counties:
		if c.holder == h.realm or c.lord == h.id:
			continue
		if c.neighbors.any(func(id: String) -> bool: return w.by_id[id].holder == h.realm):
			source = c.id
			break
	check(source != "")
	m.strike(source)
	check(g.nearby(h,source) != "")
	eq(g.alert(h).tab,0)
	check(g.alert(h).tip.contains("邻近 1 处"))
	check(not m.relief(h,source).ok)
	m.s.sick[source].level = 0
	check(g.alert(h).is_empty())


func test_succession_mid_warning() -> void:
	start()
	check(g.retreat(h).ok)
	var since: int = g.exposed(next).since
	w.kill(h,w.today,[])
	g.daily([])
	eq(w.me(),next)
	eq(g.exposed(next).viewer,next.id)
	eq(g.exposed(next).since,since)
	check(not g.shelter(next).is_empty())
	check(g.alert(next).count > 0)


func test_same_result_through_daily_and_batched_advance() -> void:
	w.name_seed = 4
	m.strike(at,2,false,"天花",true,w.today,1)
	g.daily([])
	var re := load_game(w.to_save())
	for n in [9,10,10,1]:
		re.advance(n,re.today+n)
	w.advance(30,w.today+30)
	check(not g.illness(h).is_empty())
	eq(g.illness(h).until,re.memory.health.illness(re.me()).until)
	eq(m.s.sick[at].tested,re.memory.s.sick[at].tested)
