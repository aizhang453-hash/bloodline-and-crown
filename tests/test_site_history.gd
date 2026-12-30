extends TestCase
const Town := preload("res://scripts/townscape.gd")
const Sites := preload("res://scripts/site_history.gd")
var w: World


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)


func view(id: String, year: int, items: Array=[]) -> Dictionary:
	var c: Dictionary = w.by_id[id].duplicate(true)
	for item in items:
		c.places[0].districts.append({"id":item,"lv":3,"builds":{}})
	return Town.details(w,c,year*GameDate.YEAR_DAYS)


func different(first: Dictionary, second: Dictionary) -> void:
	check(first.motif!=second.motif)
	check(Town.texture(first)!=Town.texture(second))
	check(Town.new().paint(first).get_data()!=Town.new().paint(second).get_data())


func test_opening() -> void:
	var state := w.rng.state
	eq(Sites.NOTES.size(),22)
	for id in Sites.NOTES:
		var d := view(id,867)
		eq(d,Town.details(w,w.by_id[id],w.today))
		eq(Sites.NOTES[id].size(),4)
		if not d.motif.is_empty():
			var plain := d.duplicate()
			plain.motif = ""
			different(d,plain)
		eq(view(id,867),d)
	eq(w.rng.state,state)


func test_palace_and_road() -> void:
	for row in [["changan",886,"hanyuan",""],["heian",980,"rajo","suzaku"],["sanggyeong",926,"balhae",""]]:
		var early := view(row[0],row[1]-1)
		var late := view(row[0],row[1])
		eq(early.motif,row[2])
		eq(late.motif,row[3])
		different(early,late)
	var city := view("heian",980)
	check(Town.new().paint(city).get_data()!=Town.new().paint(view("heian",980,["walls"])).get_data())
	w.by_id.changan.holder="oguz"
	eq(view("changan",867).motif,"")


func test_religion_and_build_date() -> void:
	for row in [["harihara",881,"wood","terraces"],["harihara",1200,"terraces","bakong"],
			["bukhara",1129,"brick","kalan"],["samarkand",1405,"brick","bibi"]]:
		var early := view(row[0],row[1]-1,["church"])
		var late := view(row[0],row[1],["church"])
		eq(early.motif,row[2])
		eq(late.motif,row[3])
		different(early,late)
		eq(view(row[0],1453).motif,"")
	eq(view("taihe",867,["church"]).motif,"qianxun")
	eq(view("taihe",867).motif,"")
	w.by_id.harihara.rite="roman"
	eq(view("harihara",1453,["church"]).motif,"")


func test_locations_and_forts() -> void:
	eq(view("seorabeol",867).motif,"cheomseongdae")
	eq(view("samarra",867).motif,"malwiya")
	w.by_id.seorabeol.holder="oguz"
	eq(view("seorabeol",1453).motif,"cheomseongdae")
	eq(view("orkhon",1453,["market"]).motif,"ruins")
	eq(view("orkhon",1453,["walls"]).motif,"ruins")
	different(view("orkhon",1234,["walls","market"]),view("orkhon",1235,["walls","market"]))
	eq(view("london",1100).motif,"")
	different(view("london",1099,["walls"]),view("london",1100,["walls"]))
	different(view("york",959),view("york",960))
	different(view("york",1049),view("york",1050))


func test_portrait_freezes_at_death() -> void:
	var p := w.ruler("tang")
	var day := 930*GameDate.YEAR_DAYS
	eq(p.looks(day).year,930)
	p.alive=false
	p.death_day=900*GameDate.YEAR_DAYS-1
	eq(p.looks(day).year,899)
	eq(Portrait.make(p.looks(day)).get_data(),Portrait.make(p.looks(1453*GameDate.YEAR_DAYS)).get_data())
