extends TestCase
## 同一个世界切页，逐郡检查点击与行军，尤其是超过 255 号的东亚图。

func game() -> World:
	return World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)


func test_counties_routes_and_seats() -> void:
	var w:=game()
	eq(w.atlas.revision,1)
	eq(w.by_id.size(),740)
	eq(w.title_counties("empire","britannia").size(),230)
	eq(w.counties_of("heian_court").size(),68)
	eq(w.counties_of("silla").size(),19)
	eq(w.counties_of("tang").size(),150)
	var pm:=ProvinceMap.new()
	for n in [0,1,2,3,0]:
		var count:=0
		pm.page(w.atlas,n)
		check(not w.atlas.sheets[n].rivers.is_empty())
		for c in w.counties:
			if c.get("sheet",0)!=n:
				continue
			count+=1
			eq(pm.index_at(c.seat),c.index,c.name)
			eq(pm.index_at(c.center),c.index,c.name)
			eq(w.county_at(c.index).id,c.id)
			check(c.area_km2>0 and not c.places.is_empty(),c.id)
			check(w.people.has(c.lord) and w.trade.markets.has(c.duchy),c.name)
			check(w.duchies.has(c.duchy) and w.kingdoms.has(w.duchy_of(c).kingdom),c.name)
			for near in c.neighbors:
				var other:Dictionary=w.by_id[near]
				check(other.neighbors.has(c.id),c.id+" "+near)
				eq(other.get("sheet",0),n)
			check(is_finite(w.warfare.days_between("hampshire",c.id)),c.name)
		eq(count,[231,121,107,281][n])
	for route in w.atlas.routes:
		var a: String=route[0]
		var b: String=route[1]
		check(w.warfare._graph[a].has([b,float(route[2]),route[3]]),a+" "+b)
		check(w.warfare._graph[b].has([a,float(route[2]),route[3]]),b+" "+a)
	check(w.warfare.route("heian","changan",true).is_empty())
	check(not w.warfare.route("baghdad","suyab",true).is_empty())


func test_new_and_legacy_indices() -> void:
	var w:=game()
	w.player=w.ruler("silla").id
	w.today=GameDate.to_day(986,1,1)
	w._settle_islands(w.today,[])
	var copy:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(copy.counties.size(),742)
	eq(copy.by_id.faroe.index,740)
	eq(copy.by_id.greenland.index,742)
	eq(copy.me().id,w.player)
	eq(copy.by_id.shima_j.lord,w.by_id.shima_j.lord)
	var pm:=ProvinceMap.new()
	pm.page(copy.atlas,0)
	for id in ["iceland","faroe","greenland","bath"]:
		eq(pm.index_at(copy.by_id[id].seat),copy.by_id[id].index)
	var old:=World.load_867(7,{},false,RegionAtlas.CURRENT,0).to_save()
	old.erase("atlas_version")
	var restored:=World.from_save(old)
	eq(restored.counties.size(),234)
	eq(restored.steppe.majority(),14)
	eq(restored.orient.central_count,24)
	pm.page(restored.atlas,0)
	eq(pm.index_at(restored.by_id.faroe.seat),234)
	check(not restored.by_id.has("bath"))


func test_majorities() -> void:
	var w:=game()
	eq(w.orient.central_count,150)
	eq(w.steppe.pasture_count,107)
	eq(w.steppe.majority(),54)
	var p:=w.ruler("tang")
	p.prestige=200
	w.orient.s.mandate=""
	var lands:=w.orient.central("tang")
	for i in range(75,lands.size()):
		lands[i].holder="nanzhao"
	check(not w.orient.claim(p,[]).ok)
	lands[75].holder="tang"
	check(w.orient.claim(p,[]).ok)
	var k:=w.ruler("kirghiz")
	var herd:=w.steppe.herd(k.realm,w.steppe.herds())
	k.prestige=300
	herd.stock=180
	check(not w.steppe.proclaim(k,[]).ok)
	var total:int=w.steppe.herds()[k.realm].size()
	for c in w.counties:
		if c.get("group","")!="大草原" or c.holder==k.realm:
			continue
		if total==53:
			check(not w.steppe.proclaim(k,[]).ok)
		c.holder=k.realm
		total+=1
		if total==54:
			break
	check(w.steppe.proclaim(k,[]).ok)
