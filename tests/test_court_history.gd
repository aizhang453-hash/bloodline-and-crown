extends TestCase
const Hall := preload("res://scripts/hall_art.gd")
const Estate := preload("res://scripts/house_art.gd")


func test_court_dates() -> void:
	var h:=Hall.new()
	for f in ["han","khmer"]:
		var year:=886 if f=="han" else 880
		h.paint(false,false,1,"","",[],10,f,f)
		var view:=h.img.get_region(Rect2i(168,39,54,46)).get_data()
		h.paint(false,false,1,"","",[],10,f,f,year-1)
		eq(h.img.get_region(Rect2i(168,39,54,46)).get_data()==view,true)
		h.paint(false,false,1,"","",[],10,f,f,year)
		check(h.img.get_region(Rect2i(168,39,54,46)).get_data()!=view,f)


func test_school_and_manor_dates() -> void:
	var e:=Estate.new()
	for f in ["han","khmer"]:
		var year:=886 if f=="han" else 880
		for tab in [3,4,5]:
			var a:=e.make(f+":0",tab,[]).get_image().get_data()
			eq(e.make(f+":0",tab,[],year-1).get_image().get_data()==a,true)
			var b:=e.make(f+":0",tab,[],year).get_image().get_data()
			check(b!=a,f)
			eq(e.make(f+":0:"+str(year),tab,[]).get_image().get_data()==b,true)


func test_scene_cache() -> void:
	var world:=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var p:=world.ruler("tang")
	var win:={"tab":3}
	var old:=Estate.setting(world,p,win)
	world.today=GameDate.to_day(885,12,28)
	eq(Estate.setting(world,p,win),old)
	world.today=GameDate.to_day(886,1,1)
	var next:=Estate.setting(world,p,win)
	check(next!=old)
	world.today=GameDate.to_day(887,1,1)
	eq(Estate.setting(world,p,win),next)


func test_scholar_materials() -> void:
	var views:=[]
	for f in ["han","yamato","khmer"]:
		var e:=Estate.new()
		e.make(f,4,[])
		var data:=e.img.get_region(Rect2i(109,70,260,20)).get_data()
		check(not views.has(data),f)
		views.append(data)
