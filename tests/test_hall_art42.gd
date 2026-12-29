extends TestCase
const Art := preload("res://scripts/hall_art.gd")


func test_distinct_interiors() -> void:
	var art := Art.new()
	var images := []
	eq(Art.DYES.size(),22)
	for f in Art.DYES:
		art.paint(false,false,0,"","",[],10,f,f)
		var data: PackedByteArray = art.img.get_data()
		check(not images.has(data), f)
		eq(art.img.get_size(),Vector2i(390,156))
		images.append(data)
		art.paint(false,false,0,"","",[],10,f,f)
		eq(art.img.get_data()==data,true,f)


func test_collection_and_grandeur() -> void:
	var art := Art.new()
	for f in ["han","yamato","khmer","persian","arabic","qarluq","norse","welsh"]:
		art.paint(false,false,0,"","",[],10,f,f)
		var data: PackedByteArray = art.img.get_data()
		for kind in ["book","chair","cloth"]:
			art.paint(false,false,0,"","",[kind],10,f,f)
			check(data!=art.img.get_data(),f+" "+kind)
		art.paint(false,false,0,"","",[],30,f,f)
		check(data!=art.img.get_data(),f)
		art.paint(true,false,0,"","",[],10,f,f)
		check(data!=art.img.get_data(),f+" 城防")


func test_capital_sets_architecture() -> void:
	var w := World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT,1)
	var p := w.ruler("tang")
	var art := Art.new()
	var cap := w.cultures.capital_of(p)
	var original := w.rng.state
	var pic := art.interior(w,p,cap)
	eq(pic.get_size(),Vector2(390,156))
	var window := art.img.get_region(Rect2i(170,28,50,63)).get_data()
	var other := cap.duplicate()
	other.folk = "yamato"
	art.interior(w,p,other)
	check(art.img.get_region(Rect2i(170,28,50,63)).get_data()!=window)
	eq(w.rng.state,original)


func test_heritage_changes_textiles() -> void:
	var art := Art.new()
	art.paint(false,false,0,"","",[],10,"han","han")
	var timber := art.img.get_region(Rect2i(150,0,91,81)).get_data()
	var seat := art.img.get_region(Rect2i(81,70,54,29)).get_data()
	art.paint(false,false,0,"","",[],10,"han","bohai")
	eq(art.img.get_region(Rect2i(150,0,91,81)).get_data()==timber,true)
	check(art.img.get_region(Rect2i(81,70,54,29)).get_data()!=seat)
