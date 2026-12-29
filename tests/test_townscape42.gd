extends TestCase
const Town := preload("res://scripts/townscape.gd")
const Art := preload("res://scripts/settlement_art.gd")


func test_all_places() -> void:
	var w := World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var before := w.rng.state
	var keys := {}
	var styles := {}
	var roofs := {}
	for c:Dictionary in w.counties:
		var data := Town.details(w,c,w.today)
		eq(data.folk,c.folk,c.name)
		styles[c.folk] = true
		var key := Art.map_key(w,c)
		if not keys.has(key):
			var tile := Art.paint(key)
			eq(tile.get_size(),Vector2i(52,32))
			keys[key] = true
			roofs[hash(tile.get_data())] = true
		var pan := Town.texture(data)
		eq(pan.get_size(),Vector2(248,98))
		check(not Town.caption(c,data).is_empty(),c.name)
		check(Town.texture(data)==pan)
		check(Town._cache.size()<=48)
	eq(w.counties.size(),740)
	eq(styles.size(),22)
	check(roofs.size()>100)
	eq(w.rng.state,before)


func test_national_border_does_not_replace_houses() -> void:
	var w := World.load_867(7,{},false,RegionAtlas.CURRENT)
	var c:Dictionary=w.by_id.changan
	var town := Town.details(w,c,w.today)
	check(town.seat)
	var key := Art.map_key(w,c)
	var unaltered := Town.new().paint(town).get_data()
	w.ruler("tang").culture="oghuz"
	eq(Town.details(w,c,w.today),town)
	eq(Art.map_key(w,c),key)
	c.holder="oguz"
	var after:=Town.details(w,c,w.today)
	eq(after.folk,"han")
	check(not after.seat)
	check(Art.map_key(w,c)!=key)
	check(Town.new().paint(after).get_data()!=unaltered)
	c.folk="yamato"
	check(Town.details(w,c,w.today).folk=="yamato")
	check(Town.new().paint(Town.details(w,c,w.today)).get_data()!=Town.new().paint(after).get_data())


func test_real_buildings_and_epochs() -> void:
	var w := World.load_867()
	var c:Dictionary=w.counties[0].duplicate(true)
	c.places=[{"kind":"seat","size":72.0,"districts":[],"work":{}}]
	c.fort_bonus=0
	c.coastal=true
	var d := Town.details(w,c,w.today)
	check(d.port==0 and d.fort==0 and d.cult=="")
	var start:=Town.new().paint(d).get_data()
	for item in ["market","barracks","craft","walls","church","port","housing"]:
		c.places[0].districts=[{"id":item,"lv":3,"builds":{}}]
		var changed := Town.details(w,c,w.today)
		check(Town.new().paint(changed).get_data()!=start,item)
	for y in [1200,1350]:
		var out := Town.details(w,c,y*365)
		eq(out.epoch,1 if y==1200 else 2)
		check(Town.new().paint(out).get_data()!=start)
	c.places[0].districts=[]
	c.places[0].work={"id":"village"}
	var work := Town.details(w,c,w.today)
	check(work.work and work.port==0)
	check(Town.new().paint(work).get_data()!=start)


func test_religious_silhouettes_and_walls() -> void:
	var w := World.load_867()
	var d:=Town.details(w,w.counties[0],w.today)
	var seen:={}
	for faith in ["","sky","norse","mazda","hindu","buddhist","christian","islam","shrines"]:
		d.cult=faith
		var pixels:=Town.new().paint(d).get_data()
		check(not seen.has(pixels),faith)
		seen[pixels]=true
	d.cult=""
	seen.clear()
	for level in 6:
		d.fort=level
		var pixels:=Town.new().paint(d).get_data()
		check(not seen.has(pixels))
		seen[pixels]=true
