extends TestCase
var w: World
var e: EasternAffairs
var p: Person
const Y:=GameDate.YEAR_DAYS

func before_each() -> void:
	w=World.load_867(7,{},false,["persia"])
	w.player=w.ruler("saffarid").id
	p=w.me()
	p.gold=50
	e=w.east


func test_regions_and_dates() -> void:
	eq(w.atlas.sheets.size(),2)
	eq(w.counties.size(),160)
	eq(w.realm_order.size(),32)
	eq(w.realms.abbasid.capital,"samarra")
	eq(w.ruler("alavid").rite,"zaydi")
	eq(w.ruler("abbasid").faith(),"islam")
	eq(w.by_id.herat.holder,"tahirid")
	eq(w.by_id.faroe.index,160)
	eq(e.local_land().size(),29)


func test_each_seat() -> void:
	var pm:=ProvinceMap.new()
	for i in w.atlas.sheets.size():
		pm.page(w.atlas,i)
		for c in w.counties:
			if c.get("sheet",0)!=i:
				continue
			eq(pm.index_at(c.seat),c.index,c.name)
			eq(w.county_at(c.index).id,c.id)
			for n in c.neighbors:
				check(w.by_id[n].neighbors.has(c.id))
			check(is_finite(w.warfare.days_between("canterbury",c.id)))


func test_old_world_stays_on_its_map() -> void:
	var s:=World.load_867(7).to_save()
	s.erase("regions")
	s.erase("east")
	var r:=World.from_save(s)
	eq(r.atlas.sheets.size(),1)
	eq(r.by_id.faroe.index,131)
	check(not r.realms.has("abbasid"))


func test_delayed_islands() -> void:
	w.today=GameDate.to_day(986,1,1)
	w._settle_islands(w.today,[])
	var copy:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(copy.counties.size(),162)
	eq(copy.by_id.greenland.index,162)
	eq(copy.by_id.samarra.index,131)
	eq(copy.rng.state,w.rng.state)
	eq(copy.me().id,p.id)


func test_travel_goes_both_directions() -> void:
	eq(w.warfare.route("canterbury","samarra").size(),1)
	eq(w.warfare.days_between("samarra","canterbury"),184.0)
	check(w.warfare.route("canterbury","samarra",true).is_empty())
	check(e.travel(p,"canterbury")>184)
	check(not e.send(p,"samarra").ok)


func test_envoy_does_not_replace_ruler() -> void:
	check(e.send(p,"canterbury").ok)
	eq(p.gold,40.0)
	check(not e.send(p,"canterbury").ok)
	check(p.journey.is_empty())
	var a:Dictionary=e.s.envoys.front()
	w.today=a.arrive
	e.daily([])
	check(a.met)
	var r:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var old:=r.me().prestige
	r.today=a.back
	r.east.daily([])
	r.east.daily([])
	eq(r.me().prestige,old+25)
	check(r.east.s.envoys.is_empty())
	check(r.east.s.reports.has(p.id))


func test_economy_and_cooldown() -> void:
	var control:float=w.by_id.zarang.control
	check(e.act(p,"canal").ok)
	eq(p.gold,30.0)
	eq(w.by_id.zarang.control,control+8)
	check(not e.act(p,"study").ok)
	w.today+=3*Y
	var value:=p.skill("learning",w.today)
	check(e.act(p,"study").ok)
	eq(p.skill("learning",w.today),value+1)


func test_oath_is_not_a_war() -> void:
	var n:=w.warfare.wars.size()
	var q:=w.ruler("abbasid")
	var old:=q.gold
	check(e.act(p,"court").ok)
	eq(q.gold,old+10)
	eq(e.s.oaths[p.realm],"court")
	eq(w.warfare.wars.size(),n)
	check(not e.act(w.ruler("wessex"),"pact").ok)


func test_three_endings_require_realms_and_time() -> void:
	for key in e.END:
		var tally:=e.actors()
		e.s.ending=""
		for k in e.END:
			e.s.progress[k]=0
		for rid in tally:
			e.s.oaths[rid]=key
		e.s.progress[key]=90
		w.today=w.start_day+10*Y-1
		e.resolve(tally)
		eq(e.s.ending,"")
		w.today+=1
		e.resolve(tally)
		eq(e.s.ending,key)
		var before:=p.prestige
		e.monthly([])
		eq(before,p.prestige)


func test_pact_needs_three_signatories() -> void:
	w.today+=20*Y
	e.s.progress.pact=120
	e.s.oaths={"abbasid":"pact","tahirid":"pact"}
	e.resolve(e.actors())
	eq(e.s.ending,"")
