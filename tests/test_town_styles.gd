extends TestCase
const Art:=preload("res://scripts/settlement_art.gd")


func test_cultural_silhouettes() -> void:
	var views:={}
	for folk in Cultures.LocalLore.LINES:
		check(Art.LOCAL_NAMES.has(folk),folk)
		var img:=Art.paint(folk)
		eq(img.get_size(),Vector2i(52,32))
		check(img.get_used_rect().size.x>=40,folk)
		var signature:=hash(img.get_data())
		check(not views.has(signature),folk)
		views[signature]=true
		for y in 32:
			for x in 52:
				var pixel:=img.get_pixel(x,y)
				if pixel.a>0.0 and pixel.s>0.51:
					check(false,folk)
					return
	eq(views.size(),22)


func test_upgraded_and_religious_buildings() -> void:
	var keys:={}
	for feature in ["fort","keep","citadel","town","borough","fields","mill","christian","islam","sky","hindu","buddhist","shrines","port","quay"]:
		var img:=Art.paint("han:"+feature)
		var signature:=hash(img.get_data())
		check(not keys.has(signature),feature)
		keys[signature]=true
		check(signature!=hash(Art.paint("han").get_data()),feature)


func test_current_map_follows_county_and_districts() -> void:
	var w:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var keys:={}
	for c in w.counties:
		var key:=Art.style(c,w.today,w.cultures)
		if c.folk!="anglo_saxon":
			eq(key.get_slice(":",0),c.folk,c.name)
		if not keys.has(key):
			keys[key]=true
			eq(Art.paint(key).get_size(),Art.SIZE)
	var place:={"kind":"seat","districts":[]}
	var c:={"folk":"han","rite":"roman","places":[place],"terrain":"plains","group":"大草原"}
	eq(Art.style(c,w.today,w.cultures),"han")
	c.folk="yamato"
	eq(Art.style(c,w.today,w.cultures),"yamato")
	place.districts=[{"id":"walls","lv":5},{"id":"port","lv":5},{"id":"church","lv":1}]
	eq(Art.style(c,w.today,w.cultures),"yamato:fort:christian:port")
	w.cultures.all.yamato.known.append_array(["curtain","pilots"])
	eq(Art.style(c,w.today,w.cultures),"yamato:citadel:christian:quay")
