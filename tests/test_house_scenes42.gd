extends TestCase
const Art := preload("res://scripts/house_art.gd")


func test_local_skyline_is_distinct_and_deterministic() -> void:
	for tab in [3,4]:
		var views:={}
		var artist:=Art.new()
		for folk in Cultures.LocalLore.LINES:
			var pic:=artist.make(folk,tab,[]).get_image()
			eq(pic.get_size(),Vector2i(390,90))
			var sample:=hash(pic.get_region(Rect2i(30,8,330,46)).get_data())
			check(not views.has(sample),folk)
			views[sample]=true
			eq(hash(artist.make(folk,tab,[]).get_image().get_data()),hash(pic.get_data()),folk)
		eq(views.size(),22)


func test_era_and_manor_changes() -> void:
	for folk in ["norse","arabic","tabari","qarluq","han","yamato","dali","khmer","bohai"]:
		var artist:=Art.new()
		var views:={}
		for i in 4:
			var pic:=artist.make(folk+":"+str(i),3,[]).get_image()
			views[hash(pic.get_data())]=true
		eq(views.size(),4,folk)
		var base:=artist.make(folk,3,[]).get_image()
		eq(hash(base.get_data()),hash(artist.make(folk+":0",3,[]).get_image().get_data()))
		for wing in ["library","guest","stud"]:
			var changed:=artist.make(folk,3,[wing]).get_image()
			check(hash(changed.get_data())!=hash(base.get_data()),folk+wing)
			eq(changed.get_region(Rect2i(0,0,390,20)).get_data(),base.get_region(Rect2i(0,0,390,20)).get_data())


func test_actual_school_and_seat_determine_scenery() -> void:
	var w:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var h:=w.ruler("tang")
	w.player=h.id
	h.gold=100
	var win:={"tab":3,"detail":""}
	var before:=Art.setting(w,h,win)
	eq(String(before[0]).get_slice(":",0),"han")
	check(w.service.estate(h).ok)
	check(w.service.construct(h,"library").ok)
	eq(Art.setting(w,h,win)[2],["library"])
	win.tab=5
	win.detail="heian@"
	eq(String(Art.setting(w,h,win)[0]).get_slice(":",0),"yamato")
	win.tab=4
	win.detail=h.id
	check(w.service.studies.enroll(h,h,"seorabeol","山寺讲读").ok)
	var lesson:=Art.setting(w,h,win)
	eq(String(lesson[0]).get_slice(":",0),"sillan")
	eq(lesson[2],[])
	w.cultures.all.sillan.era=3
	eq(Art.setting(w,h,win)[0],"sillan:3")
	w.by_id.seorabeol.folk="dali"
	eq(String(Art.setting(w,h,win)[0]).get_slice(":",0),"dali")
	check(w.service.studies.withdraw(h,h).ok)
	eq(Art.setting(w,h,win)[0],before[0])


func test_legacy_make_call() -> void:
	for key in ["islands","fjord","arches","pasture","basin","hall","coast"]:
		var tex:=Art.new().make(key,4,[])
		eq(tex.get_width(),390)
		eq(tex.get_height(),90)
