extends TestCase
const Hats := preload("res://scripts/headwear_art.gd")

func _layer(folk:String, year:int, woman:bool=false, hat:bool=false, rank:String="noble", age:int=33, armed:bool=false) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var p := Portrait.Painter.new()
	p.setup({"culture":folk,"female":woman,"age":age,"rank":rank,"dna":Portrait.random_dna(rng,folk),"garb":0,"year":year,"armed":armed})
	if hat:
		Hats.apply(p)
	else:
		p._torso()
	return p.img


func test_futou() -> void:
	var soft := _layer("han",867,false,true)
	var rise := _layer("han",940,false,true)
	var long := _layer("han",1060,false,true)
	var short := _layer("han",1420,false,true)
	check(soft.get_pixel(30,35).a>0.5)
	check(rise.get_pixel(30,18).a>0.5)
	check(long.get_used_rect().size.x>rise.get_used_rect().size.x)
	check(long.get_used_rect().size.x>short.get_used_rect().size.x)
	var crown := _layer("han",1420,false,true,"king")
	check(crown.get_used_rect().size.x<short.get_used_rect().size.x)
	check(crown.get_pixel(44,3).a>0.5 and crown.get_pixel(76,3).a>0.5)
	check(short.get_pixel(24,25).a>0.5 and short.get_pixel(96,25).a>0.5)
	check(soft.get_data()!=_layer("sillan",867,false,true).get_data())
	check(_layer("sillan",1000,false,true).get_used_rect().size.x>_layer("sillan",1320,false,true).get_used_rect().size.x)


func test_womens_court_dress() -> void:
	check(_layer("han",867,true).get_region(Rect2i(22,108,24,32)).get_data()!=_layer("han",960,true).get_region(Rect2i(22,108,24,32)).get_data())
	check(_layer("yamato",867,true,true).get_used_rect().position.y>=30)
	check(_layer("yamato",867,true).get_data()!=_layer("yamato",1060,true).get_data())
	check(_layer("yamato",867,true,false,"").get_data()==_layer("yamato",1060,true,false,"").get_data())


func test_angkor_cord() -> void:
	for sex in [true,false]:
		check(_layer("khmer",867,sex,true).get_used_rect().size.x<_layer("khmer",1050,sex,true).get_used_rect().size.x)
		check(_layer("khmer",867,sex,true,"").get_data()==_layer("khmer",1050,sex,true,"").get_data())


func test_brooches() -> void:
	for folk in ["norse","norse_gael","danelaw"]:
		for x in [45,75]:
			var patch := Rect2i(x-4,115,9,15)
			check(_layer(folk,867,true).get_region(patch).get_data()!=_layer(folk,1100,true).get_region(patch).get_data())
	check(_layer("anglo_saxon",867).get_pixel(80,112)!=_layer("anglo_saxon",1100).get_pixel(80,112))


func test_embroidered_bands() -> void:
	for folk in ["arabic","persian"]:
		var sleeve := Rect2i(87,122,15,14)
		check(_layer(folk,950).get_region(sleeve).get_data()!=_layer(folk,1120).get_region(sleeve).get_data())
	for folk in ["oghuz","qarluq"]:
		check(_layer(folk,867).get_data()!=_layer(folk,990).get_data())
		check(_layer(folk,867,false,false,"").get_data()==_layer(folk,990,false,false,"").get_data())


func test_leave_children_unchanged() -> void:
	for folk in ["sillan","khmer","han","norse","oghuz"]:
		check(_layer(folk,867,true,true,"noble",10).is_invisible())
		check(_layer(folk,867,true,false,"noble",10).get_data()==_layer(folk,1100,true,false,"noble",10).get_data())


func test_headroom() -> void:
	for folk in ["sillan","khmer","han","yamato"]:
		for year in [867,930,1000,1360,1453]:
			for woman in [true,false]:
				var fig := _layer(folk,year,woman,true,"king")
				check(fig.get_region(Rect2i(44,43,32,41)).is_invisible())
				var rect := fig.get_used_rect()
				check(rect.position.x>=4 and rect.end.x<=116 and rect.position.y>=3 and rect.end.y<=101)
