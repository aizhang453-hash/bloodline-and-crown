class_name RegionAtlas
extends RefCounted
## 一场游戏一份图集。各页保留自己的公里比例，大西洋聚落按原顺序排在各页之后。
const CURRENT := ["persia","steppe","orient"]
const STRIDE := 12000
var sheets := [{"id":"west","label":"群岛","name":"不列颠与北大西洋","offset":0,"start":0,"rivers":[]}]
var ids := []
var routes := []
var added := 0


const DETAIL := "res://data/atlas/detail/"
var revision := 0
var west_count := 130


func _rivers(sheet: Dictionary, m: Dictionary) -> void:
	for row in m.get("rivers", []):
		var pts:=PackedVector2Array()
		var line: Array = row[1] if revision > 0 else row
		for xy in line:
			pts.append(Vector2(xy[0]+sheet.offset,xy[1]))
		if pts.size() > 1:
			sheet.rivers.append({"points":pts,"rank":int(row[0]) if revision > 0 else 3})


func _west(data: Dictionary, geography: Dictionary) -> void:
	var m := World._read_json(DETAIL+"west_map.json")
	var extra := World._read_json(DETAIL+"west.json")
	var original := {}
	for c in data.counties:
		original[c.id] = c
	for row in extra.towns:
		var shape: Dictionary = m.counties[data.counties.size()]
		assert(shape.id == row[0])
		var parent: Dictionary = original[shape.parent]
		data.counties.append({"id":row[0],"name":row[1],"duchy":parent.duchy,"holder":parent.holder,"lon":row[2],"lat":row[3]})
		data.land.terrain[row[0]]=row[5]
		data.land.size[row[0]]=int(row[6])
	geography.counties = m.counties
	_rivers(sheets[0], m)


func prepare(data: Dictionary, geography: Dictionary, names: Dictionary, wanted: Array, version: int) -> void:
	if version == 1:
		revision = 1
		_west(data,geography)
	west_count = data.counties.size()
	sheets[0].size = Vector2i(geography.width,geography.height)
	sheets[0].km = geography.km_per_px
	for slug in wanted:
		if slug not in CURRENT or ids.has(slug):
			continue
		var path := "res://data/atlas/"+String(slug)
		var info := World._read_json(path+".json")
		var m := World._read_json((DETAIL+String(slug) if revision > 0 else path)+"_map.json")
		if revision > 0:
			var extra := World._read_json(DETAIL+String(slug)+".json")
			info.towns.append_array(extra.towns)
			info.duchies.append_array(extra.duchies)
			info.routes.append_array(extra.routes)
			for town in info.towns:
				town[4] = extra.districts.get(town[0],town[4])
		var n := sheets.size()
		var dx := n*STRIDE
		var base: int = data.counties.size()
		var sheet := {"id":slug,"label":info.label,"name":info.name,"offset":dx,"start":base,"km":float(info.km),"size":Vector2i(m.width,m.height),"rivers":[]}
		_rivers(sheet,m)
		sheets.append(sheet)
		ids.append(slug)
		routes.append_array(info.routes)
		for row in info.kingdoms:
			data.kingdoms.append({"id":row[0],"name":row[1],"color":row[2]})
		for row in info.duchies:
			data.duchies.append({"id":row[0],"name":row[1],"kingdom":row[2]})
		for row in info.lands:
			var house: String = "house_"+row[0]
			data.houses.append({"id":house,"name":row[1]+"家族","desc":row[7]})
			data.realms.append({"id":row[0],"title":row[3],"ruler":row[2],"born":int(row[4]),"born_estimated":true,"culture":row[5],"color":row[6],"note":row[7],"house":house})
		for culture in info.names:
			names.male[culture]=info.names[culture][0]
			names.female[culture]=info.names[culture][1]
		if slug=="persia":
			for sex in ["male","female"]:
				names[sex].tabari=names[sex].persian
		for i in info.towns.size():
			var row: Array=info.towns[i]
			var shape: Dictionary=m.counties[i]
			assert(row[0]==shape.id)
			for tag in ["center","seat","rect"]:
				shape[tag][0]+=dx
			shape.index=base+i+1
			geography.counties.append(shape)
			var country: Array=info.lands[int(row[5])]
			data.counties.append({"id":row[0],"name":row[1],"duchy":row[4],"holder":country[0],"sheet":n,
				"group":info.empire,"folk":row[8] if row.size()>8 else country[5]})
			data.land.terrain[row[0]]=row[6]
			data.land.size[row[0]]=int(row[7])
			if row[7]>=160:
				data.land.districts[row[0]]=["walls"]
		added+=info.towns.size()
	if added>0:
		for c in geography.counties:
			if c.id in ["faroe","iceland","greenland"]:
				c.index+=added


func at(p: Vector2) -> int:
	return clampi(roundi(p.x/STRIDE),0,sheets.size()-1)
