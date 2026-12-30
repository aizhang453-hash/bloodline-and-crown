extends TestCase
const D := preload("res://scripts/ailments.gd")
var w: World
var m: Remembrance
var h: Person
var c: Dictionary


func before_each() -> void:
	w=World.load_867(4,{"wars":"off"},false,RegionAtlas.CURRENT)
	h=w.ruler("wessex")
	h.gold=200
	w.player=h.id
	m=w.memory
	c=w.by_id.hampshire


func test_four_regions_and_local_conditions() -> void:
	var names := {}
	for county in w.counties:
		var entry:=m.plagues.local(county)
		names[entry[0]]=true
		check(D.is_local(entry[0]))
		check(D.BOOK.has(entry[0]))
	eq(names.size(),8)
	for pair in [["heian","脚气病"],["guangzhou","瘴疠"],["suyab","疟疾"],["gobi","暑病"],["altai","冻伤"],["hampshire","圣火病"],["changan","冬咳"]]:
		eq(m.plagues.local(w.by_id[pair[0]])[0],pair[1])
	for pair in [["baghdad","医馆"],["heian","施药院"],["changan","养病坊"],["altai","安养毡帐"],["hampshire","病舍"]]:
		eq(Land.called("sickhouse",w.by_id[pair[0]]),pair[1])
	m.strike("heian",3,false,"脚气病",false,w.today,0,true)
	eq(m.s.sick.heian.level,0)
	w.today+=75
	m.monthly([])
	eq(m.s.sick.size(),1)
	eq(m.health.nearby(w.ruler(w.by_id.heian.holder),"heian"),"")


func test_build_finish_upgrade_and_persistence() -> void:
	var job: Dictionary=w.land.options(h,c,0).filter(func(o: Dictionary) -> bool:return o.id=="sickhouse")[0]
	eq(m.plagues.protection(c).total,0)
	check(w.land.begin(h,c,0,job,w.today).ok)
	check(not w.land.begin(h,c,0,job,w.today).ok)
	eq(h.gold,200-job.cost)
	w.land._finish(c,0,w.today+int(job.days)-1,[])
	eq(m.plagues.protection(c).total,0)
	w.land._finish(c,0,w.today+int(job.days),[])
	eq(m.plagues.protection(c).total,8)
	check(not w.land.begin(h,c,0,job,w.today).ok)
	c.places[0].districts[0].lv=2
	var expansion: Dictionary=w.land.options(h,c,0).filter(func(o: Dictionary) -> bool:return o.id=="sickhouse")[0]
	eq(expansion.lv,2)
	check(w.land.begin(h,c,0,expansion,w.today).ok)
	w.land._finish(c,0,w.today+int(expansion.days),[])
	eq(m.plagues.protection(c).total,16)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(re.memory.plagues.protection(re.by_id[c.id]).total,16)


func test_care_works_and_capacity_limit() -> void:
	m.strike(c.id,3,false,"黑死病",true)
	m.health.daily([])
	var danger: int=m.health.estimate(h,c.id,{}).chance
	c.places[0].districts[0].builds.sickhouse=2
	c.places[0].districts.append({"id":"church","lv":3,"builds":{"alms":3}})
	c.places[0].size=500
	eq(m.plagues.protection(c).total,28)
	check(m.health.estimate(h,c.id,{}).chance<danger)
	c.places[0].size=50
	eq(m.plagues.protection(c).total,16)
	m.s.charity[c.id]=w.today+365
	eq(m.plagues.protection(c).total,22)
	c.places[0].size=500
	c.places[0].districts[0].builds.sickhouse=5
	eq(m.plagues.protection(c).total,50)
	eq(m.plagues.pressure(c.id).limit,50)


func test_chronicle_dates_and_local_play() -> void:
	for pair in [[995,"heian","大疫"],[1258,"baghdad","大疫"],[1338,"suyab","黑死病"],[1348,"hampshire","黑死病"]]:
		var day := GameDate.to_day(pair[0],1,1)
		w.today=day
		var owner:=w.ruler(w.by_id[pair[1]].holder)
		var value:=owner.health(day)
		w.chronicle.on_day(w,day,[])
		eq(m.s.sick[pair[1]].disease,pair[2])
		eq(m.s.sick[pair[1]].grade,2 if pair[2]=="黑死病" else 1)
		eq(owner.health(day),value)
		m.health.daily([])
		check(m.health.illness(owner).is_empty())


func test_independent_calendars_and_frequency() -> void:
	var interval: Array=[]
	for mode in ["often","normal","rare"]:
		m.s.regional.clear()
		m.s.sick.clear()
		m.s.next=w.today
		w.rules.epidemics=mode
		for page in w.atlas.sheets:
			m.s.regional[page.id]=w.today
		m.plagues.monthly([])
		eq(m.s.regional.size(),4)
		eq(m.s.sick.size(),4)
		var touched := {}
		for id in m.s.sick:
			touched[m.plagues.sheet(w.by_id[id])]=true
		eq(touched.size(),4)
		interval.append(int(m.s.regional.west)-w.today)
		var dates: Dictionary=m.s.regional.duplicate()
		m.plagues.monthly([])
		eq(m.s.regional,dates)
	check(interval[0]<interval[1] and interval[1]<interval[2])


func test_local_condition_does_not_block_subsequent_epidemic() -> void:
	m.strike(c.id,0,false,"圣火病",false,w.today,0,true)
	m.health.daily([])
	check(not m.health.retreat(h).ok)
	eq(h.prestige,100)
	w.today+=106
	m.health.daily([])
	check(m.s.recent_local[c.id])
	m.strike(c.id,2,false,"麻疹",true)
	check(m.affected(c.id))
	eq(m.s.sick[c.id].disease,"麻疹")
	check(not m.s.recent_local.has(c.id))
