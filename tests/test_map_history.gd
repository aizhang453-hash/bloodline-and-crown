extends TestCase
const Art := preload("res://scripts/settlement_art.gd")


func test_landmarks_follow_the_site() -> void:
	var w:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	for id in ["samarra","seorabeol"]:
		var c:Dictionary=w.by_id[id]
		var realm:Dictionary=w.realms[c.holder]
		var capital:=Art.map_key(w,c)
		eq(capital.get_slice("@",4),id)
		var before:=Art.paint(capital)
		realm.capital=""
		var moved:=Art.map_key(w,c)
		eq(moved.get_slice("@",3),"")
		eq(moved.get_slice("@",4),id)
		var after:=Art.paint(moved)
		check(after.get_data()!=before.get_data(),id)
		var tower:=Rect2i(22,2,5,14)
		eq(after.get_region(tower).get_data(),before.get_region(tower).get_data())
		var near:=c.duplicate()
		near.id="another"
		var other:=Art.map_key(w,near)
		check(Art.paint(other).get_data()!=after.get_data(),id)


func test_silhouettes_and_upgrades() -> void:
	for spec in [["sillan","seorabeol","buddhist"],["arabic","samarra","islam"]]:
		var end:String="@plains@@@"+spec[1]
		var img:=Art.paint(spec[0]+end)
		var view:=Rect2i(17,0,17,8)
		for extra in ["fort","keep","citadel","town","port","quay",spec[2]]:
			var upgraded:=Art.paint(spec[0]+":"+extra+end)
			eq(upgraded.get_size(),Vector2i(52,32))
			eq(upgraded.get_region(view).get_data(),img.get_region(view).get_data())
			check(upgraded.get_data()!=img.get_data(),extra)
		for y in 32:
			for x in 52:
				if img.get_pixel(x,y).s>0.51:
					check(false,spec[1])
					return


func test_khmer_shrine_dates() -> void:
	var w:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var c:Dictionary=w.by_id.harihara.duplicate(true)
	c.rite="shaiva"
	var old:=Art.map_key(w,c)
	w.today=GameDate.to_day(1200,1,1)
	eq(Art.map_key(w,c),old)
	c.places=[{"kind":"abbey","districts":[]}]
	var images:=[]
	for year in [867,881,1200]:
		var key:=Art.style(c,GameDate.to_day(year,1,1),w.cultures)
		var data:=Art.paint(key).get_data()
		check(not images.has(data),str(year))
		images.append(data)
		if year>867:
			check(Art.style(c,GameDate.to_day(year,1,1)-1,w.cultures)!=key)
		eq(Art.style(c,GameDate.to_day(year+1,1,1),w.cultures),key)


func test_county_images() -> void:
	var w:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var keys:={}
	var pixels:={}
	for c in w.counties:
		var key:=Art.map_key(w,c)
		if key.get_slice("@",4)!="":
			check(c.id in ["seorabeol","samarra"])
		if not keys.has(key):
			var img:=Art.paint(key)
			eq(img.get_size(),Art.SIZE)
			keys[key]=true
			pixels[img.get_data()]=true
	eq(w.counties.size(),740)
	print("地图组合 %d 幅，画面不同的有 %d 幅" % [keys.size(),pixels.size()])
	check(pixels.size()>=178)
