extends TestCase
const D := preload("res://scripts/ailments.gd")
var w: World
var m: Remembrance
var g: Remembrance.Health
var h: Person
var at: String


func before_each() -> void:
	w = World.load_867(4, {"wars":"off"})
	m = w.memory
	g = m.health
	h = w.ruler("wessex")
	h.gold = 150
	h.prestige = 100
	w.player = h.id
	at = w.activities.home(h)


func reload_world() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func open_event() -> void:
	m.strike(at,2,false,"天花",true,w.today,1)
	g.daily([])


func physician() -> Person:
	var doc := w.household.stranger(h,"physician",true,w.household.rng)
	check(w.household.appoint(h,"physician",doc,w.today).ok)
	return doc


func test_mortality_curve() -> void:
	near(Person.monthly_risk(0),0.25,0.000001)
	near(Person.monthly_risk(-1),0.25,0.000001)
	var previous := 1.0
	for i in range(81):
		var value := i / 10.0
		var risk := Person.monthly_risk(value)
		check(risk<=previous)
		previous=risk
		if value>=3.0:
			var old := clampf(0.012*exp(0.65*(5.0-value)),0.003,0.6)
			near(1.0-pow(1.0-risk,12.0),old,0.000001)
	for value in [3.0,2.0,1.0,0.0]:
		print("health ",value," monthly ", Person.monthly_risk(value))


func test_disease_effects_and_ages() -> void:
	check(D.malady("麻疹",6,1).loss>D.malady("麻疹",30,1).loss)
	check(D.malady("冬疫",61,0).loss>D.malady("冬疫",30,0).loss)
	eq(D.malady("天花",42,2).loss,3.6)
	for name in D.BOOK:
		var info := D.malady(name,30,0)
		check(info.days>0 and info.loss>0 and D.entry(name)[4]!="")
	near(D.malady("黑死病",30,2).loss,4.8,0.0001)


func test_short_stay_carries_risk() -> void:
	open_event()
	var start := w.today
	var rate: float = g.estimate(h,at,{}).daily
	check(rate>0 and rate<0.03)
	for seed in 5000:
		w.name_seed = seed
		if g.roll(h.id,at,start,start+1)<rate:
			break
	var rng := w.rng.state
	h.journey = {"at":"dorset"}
	w.today+=1
	g.daily([])
	eq(g.illness(h).text,"天花")
	eq(g.illness(h).at,at)
	eq(w.rng.state,rng)
	check(h.alive)
	check(g.exposed(h).is_empty())
	g.daily([])
	eq(h.conditions.size(),1)


func test_uneventful_first_month_still_at_risk() -> void:
	w.name_seed=7
	open_event()
	var old := w.today
	for i in 30:
		w.today+=1
		g.daily([])
	check(not g.exposed(h).is_empty())
	check(g.illness(h).is_empty())
	check(not m.s.sick[at].tested.has(h.id))
	var restored := reload_world()
	for i in 60:
		w.today+=1
		restored.today+=1
		g.daily([])
		restored.memory.health.daily([])
	check(not g.illness(h).is_empty())
	check(int(g.illness(h).until)-150>old+30)
	eq(g.illness(h).until,restored.memory.health.illness(restored.me()).until)
	eq(h.conditions.size(),1)


func test_no_accumulation_when_leaving_and_same_day_is_idempotent() -> void:
	open_event()
	for i in 20:
		g.daily([])
	check(g.illness(h).is_empty())
	eq(g.exposed(h).last,w.today)
	w.today+=1
	h.journey={"at":"dorset"}
	g.daily([])
	check(g.exposed(h).is_empty())
	for i in 25:
		w.today+=1
		g.daily([])
	check(g.illness(h).is_empty())
	h.journey.clear()
	g.daily([])
	eq(g.exposed(h).since,w.today)


func test_equivalent_thirty_day_risk() -> void:
	var rate := g.day_chance(32)
	near(1.0-pow(1.0-rate,30),0.32,0.00001)
	var counts := [0,0,0]
	for seed in 2500:
		w.name_seed=seed
		for day in range(1,91):
			if g.roll(h.id,at,w.today,w.today+day)<rate:
				counts[2]+=1
				if day<=30:
					counts[1]+=1
				if day==1:
					counts[0]+=1
				break
	print("2500 households at fixed 32 percent: ",counts)
	check(counts[0]>5 and counts[0]<70)
	check(counts[1]>700 and counts[1]<900)
	check(counts[2]>1570 and counts[2]<1860)


func test_intensity_and_grades() -> void:
	var peaks := []
	var d := w.today
	for grade in 3:
		m.s.sick.clear()
		w.today=d
		m.strike(at,3,false,"血痢",false,d,grade)
		var a := m.plagues.pressure(at)
		w.today+=45
		var b := m.plagues.pressure(at)
		w.today=int(m.s.sick[at].end)-5
		var c := m.plagues.pressure(at)
		eq([a.phase,b.phase,c.phase],["初起","正盛","渐退"])
		check(b.value>a.value and b.value>c.value)
		peaks.append(b.value)
	eq(peaks,[38,70,100])


func test_physician_exclusive_and_dismissal() -> void:
	var doc:=physician()
	open_event()
	check(m.plagues.assign(h,true).ok)
	eq(m.plagues.watch(at),doc)
	var protection: int = m.plagues.protection(w.by_id[at]).total
	check(protection>0)
	check(not g.care(h,h).ok)
	check(not m.plagues.assign(h,true).ok)
	var re:=reload_world()
	eq(re.memory.plagues.watch(at).id,doc.id)
	eq(re.memory.plagues.protection(re.by_id[at]).total,protection)
	check(m.plagues.assign(h,false).ok)
	check(g.care(h,h).ok)
	check(not m.plagues.assign(h,true).ok)
	check(g.withdraw(h,h).ok)
	check(m.plagues.assign(h,true).ok)
	check(w.household.dismiss(h,"physician",doc,w.today).ok)
	eq(m.plagues.protection(w.by_id[at]).total,0)
	eq(h.gold,147)


func test_major_illness_and_limited_care() -> void:
	open_event()
	var x:=g.exposed(h)
	g._onset(h,x,"",[])
	var doc:=physician()
	var loss: float=g.illness(h).health
	var until: int=g.illness(h).until
	check(g.care(h,h).ok)
	eq(g.illness(h).treated,doc.id)
	near(g.illness(h).health,loss+0.5,0.0001)
	eq(g.illness(h).until,until-20)
	check(not g.care(h,h).ok)


func test_black_death_options() -> void:
	var d:=GameDate.to_day(1348,1,1)
	w.rules.black_death="off"
	w.today=d
	w.chronicle.on_day(w,d,[])
	check(not m.affected("dorset"))
	w.rules.black_death="variable"
	var year:=m.plagues.black_year()
	check(year>=1200 and year<=1425)
	w.rules.timeline="free"
	w.today=GameDate.to_day(year,1,1)
	m.s.next=w.today+400
	m.plagues.monthly([])
	var src: String=m.s.calamity.at
	eq(m.s.sick[src].grade,2)
	eq(m.s.sick[src].disease,"黑死病")
	var re:=reload_world()
	eq(re.rules.black_death,"variable")
	re.memory.s.sick.clear()
	re.memory.plagues.monthly([])
	check(re.memory.s.sick.is_empty())


func test_old_warning_only_counts_future_days() -> void:
	open_event()
	var x:=g.exposed(h)
	x.erase("last")
	x.due=w.today+25
	x.since=w.today-5
	m.s.sick[at].erase("grade")
	var re:=reload_world()
	re.memory.health.daily([])
	var restored:=re.memory.health.exposed(re.me())
	check(not restored.has("due"))
	eq(restored.last,re.today)
	eq(D.grade(re.memory.s.sick[at]),1)
	check(re.memory.health.illness(re.me()).is_empty())


func near(a: float,b: float,tolerance: float) -> void:
	check(absf(a-b)<=tolerance, "数值 %.6f 应接近 %.6f" % [a,b])
