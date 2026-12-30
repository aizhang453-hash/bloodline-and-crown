extends TestCase
const Art := preload("res://scripts/county_folio.gd")
const Town := preload("res://scripts/townscape.gd")
const Home := Art.Home
const Hall := preload("res://scripts/hall_art.gd")
const Estate := preload("res://scripts/house_art.gd")
const Armour := preload("res://scripts/armor_art.gd")
const Ware := preload("res://scripts/period_goods.gd")
var w:World


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)


func _view(id:String,year:int,add:="") -> Dictionary:
	var county:Dictionary=w.by_id[id].duplicate(true)
	if add!="":
		county.places[0].districts.append({"id":add,"lv":3,"builds":{}})
	return Town.details(w,county,year*GameDate.YEAR_DAYS)


func test_all_counties_and_cultures() -> void:
	var seen:={}
	var homes:={}
	var state:=w.rng.state
	var population:=w.people.size()
	for c in w.by_id.values():
		var d:=Town.details(w,c,w.today)
		check(Home.HOMES.has(d.folk))
		check(Art.FAMILIES.has(d.folk))
		if seen.has(d.folk): continue
		seen[d.folk]=true
		for year in [867,1453]:
			var v:=_view(c.id,year)
			for mode in Art.PAGES.size():
				var tex:=Art.texture(v,year,mode)
				eq(tex.get_size(),Vector2(248,88))
				check(not Art.caption(v,year,mode).is_empty())
				check(Art.texture(v.duplicate(true),year,mode)==tex)
				if mode==0 and year==867:
					var code:=hash(tex.get_image().get_data())
					check(not homes.has(code),c.id)
					homes[code]=true
	eq(homes.size(),22)
	eq(seen.size(),22)
	check(Art.cache.size()<=36)
	eq(population,w.people.size())
	eq(state,w.rng.state)


func test_visible_landmarks_only() -> void:
	for id in Town.Sites.NOTES:
		var c:Dictionary=w.by_id[id]
		for year in [867,975,1150,1350,1453]:
			var d:=_view(id,year)
			var note:=Town.Sites.local_note(c.name,id,d,Home.description(d.folk,year))
			eq(note.size(),3)
			for text in note:
				for tag in ["推定","推绘","画样","考证","借用","示意","史料","像素","推拟"]:
					check(not text.contains(tag),id)
			eq(note[0]==Town.Sites.NOTES[id][0],d.motif in Town.Sites.NOTES[id][3],id)
	var d:=_view("london",867)
	var note:=Town.Sites.local_note("伦敦","london",d,"炉旁摆着木凳。")
	check(not "".join(note).contains("白塔"))
	eq(Town.Sites.local_note("长安","changan",_view("changan",900),"院墙。")[0],"长安人家")


func test_new_sites_switch_at_the_right_time() -> void:
	for row in [["baghdad",941,"green_dome",""],["siraf",1000,"port_houses",""],["suyab",1100,"suyab_walls",""],["gurgan",1006,"","qabus"],["dublin",917,"","quay_house"],["dublin",1170,"quay_house",""]]:
		var before:=_view(row[0],row[1]-1)
		var after:=_view(row[0],row[1])
		eq(before.motif,row[2],row[0])
		eq(after.motif,row[3],row[0])
		check(Town.new().paint(before).get_data()!=Town.new().paint(after).get_data(),row[0])
	eq(_view("dumbarton",867).motif,"twin_rock")


func test_castles_and_shrines_follow_construction() -> void:
	w.by_id.preah_vihear.rite="shaiva"
	for row in [["arfon",1330,"","seiont","walls"],["tintagel",1250,"headland","tintagel_keep","walls"],["glendalough",1120,"","round_tower","church"],["preah_vihear",1050,"","hill_shrine","church"]]:
		var plain:=_view(row[0],row[1])
		var before:=_view(row[0],row[1]-1,row[4])
		var after:=_view(row[0],row[1],row[4])
		eq(plain.motif,row[2],row[0])
		eq(before.motif,row[2],row[0])
		eq(after.motif,row[3],row[0])
		check(Town.new().paint(before).get_data()!=Town.new().paint(after).get_data())
	w.by_id.preah_vihear.rite="roman"
	eq(_view("preah_vihear",1100,"church").motif,"")


func test_work_and_furnishings() -> void:
	for row in [["bukhara",950],["fife",1250],["changan",1400],["heian",1400],["seorabeol",1275],["harihara",1100],["scone",1000],["deluun",1250]]:
		var d:=_view(row[0],867)
		var before:=Home.new().paint(d,row[1]-1)
		var after:=Home.new().paint(d,row[1])
		check(before.get_data()!=after.get_data(),row[0])
		eq(after.get_data(),Home.new().paint(d,row[1]).get_data())


func test_estate_and_hall_dates() -> void:
	var p:=w.ruler("tang")
	var win:={"tab":3}
	var seat:Dictionary=w.by_id[w.activities.home(p)]
	for f in Ware.DATES.keys()+["arabic"]:
		seat.folk=f
		var date:int=Ware.DATES.get(f,1000)
		var hall:=Hall.new()
		hall.paint(false,false,1,"","",["book"],10,f,f,date-1)
		var side:=hall.img.get_region(Rect2i(20,84,36,31))
		hall.paint(false,false,1,"","",["book"],10,f,f,date)
		check(side.get_data()!=hall.img.get_region(Rect2i(20,84,36,31)).get_data(),f)
		var manor:=Estate.new()
		w.today=(date-1)*GameDate.YEAR_DAYS
		var early:=Estate.setting(w,p,win)
		var a:=manor.make(early[0],3,[]).get_image()
		w.today=date*GameDate.YEAR_DAYS
		var late:=Estate.setting(w,p,win)
		var b:=manor.make(late[0],3,[]).get_image()
		check(a.get_data()!=b.get_data(),f)
		check(early[0]!=late[0])
		w.today+=GameDate.YEAR_DAYS
		eq(Estate.setting(w,p,win)[0],late[0])


func _painter(f:String,year:int,armed:bool,rank:String,woman:=false) -> Portrait.Painter:
	var seed_rng:=RandomNumberGenerator.new()
	seed_rng.seed=4521
	var p:=Portrait.Painter.new()
	p.setup({"age":25,"culture":f,"female":woman,"rank":rank,"year":year,"dna":Portrait.random_dna(seed_rng,f),"armed":armed,"garb":0})
	return p


func test_cloth_and_hair_dates_independent_of_era() -> void:
	var head:=preload("res://scripts/headwear_art.gd")
	for row in [["arabic",950,"king",false],["han",1050,"",true],["han",1279,"",true],["yamato",1185,"",true],["persian",1270,"noble",false],["shiwei_folk",1270,"noble",true],["norse",1350,"",false]]:
		var a:=_painter(row[0],row[1]-1,false,row[2],row[3])
		var b:=_painter(row[0],row[1],false,row[2],row[3])
		head.apply(a)
		head.apply(b)
		check(a.img.get_data()!=b.img.get_data(),row[0])
		for s:int in [-1,1]:
			check(b.img.get_region(Rect2i(60+s*b.eye_dx-6,b.eye_y-5,13,10)).is_invisible(),row[0])
	for row in [["pictish",1100,"king"],["gaelic",1100,""],["persian",1300,"noble"],["welsh",1350,""]]:
		var a:=_painter(row[0],row[1]-1,false,row[2])
		var b:=_painter(row[0],row[1],false,row[2])
		a._torso()
		b._torso()
		check(a.img.get_data()!=b.img.get_data(),row[0])


func test_weapons_and_helmets() -> void:
	for row in [["welsh",1337,"sword","longbow"],["yamato",1150,"longbow","tachi"],["norse",1100,"axe","spear"],["persian",1250,"round","sabre"],["khmer",1150,"spear","hook"]]:
		eq(Art.equipment(row[0],row[1]-1),row[2])
		eq(Art.equipment(row[0],row[1]),row[3])
	eq(Armour.new(_painter("norse",1200,true,"")).top,"war_hat")
	check(Armour.new(_painter("norse",1199,true,"")).top!="war_hat")
	check(Armour.new(_painter("norse",1200,true,"king")).top!="war_hat")
	for f in ["dali","bohai","qarluq","yenisei","shiwei_folk","han","sillan"]:
		var a:=_painter(f,1349,true,"king")
		var b:=_painter(f,1350,true,"king")
		a._torso()
		b._torso()
		check(a.img.get_data()!=b.img.get_data(),f)
