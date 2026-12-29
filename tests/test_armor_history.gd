extends TestCase
## 锁定军装参考所在的时段，防止后世装饰重新套在开局人物身上。
const Armor := preload("res://scripts/armor_art.gd")
const Head := preload("res://scripts/headwear_art.gd")
var dna: Dictionary


func before_each() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	dna = Portrait.random_dna(rng,"han")


func _painter(folk: String, year: int, rank := "king") -> Portrait.Painter:
	var p := Portrait.Painter.new()
	p.setup({"culture":folk, "age":30, "rank":rank, "armed":true, "garb":0 if year<1200 else (1 if year<1350 else 2), "year":year, "dna":dna})
	return p


func _kit(folk: String, year: int, rank := "king") -> Armor:
	return Armor.new(_painter(folk,year,rank))


func test_hoshi_and_kuwagata() -> void:
	eq(_kit("yamato",867).top,"cap")
	eq(_kit("yamato",999).brim,"plain")
	eq(_kit("yamato",1000).top,"studs")
	eq(_kit("yamato",1349).brim,"peak")
	eq(_kit("yamato",1350).brim,"kuwagata")
	eq(_kit("yamato",1453,"").brim,"peak")
	eq(_kit("yamato",1453,"").mantle,"strap")
	eq(_kit("sillan",1453).brim,"plain")


func test_english_and_norse() -> void:
	for folk in ["danelaw","norse","norse_gael"]:
		check(_kit(folk,867).brim!="spectacle")
		eq(_kit(folk,950).brim,"spectacle")
		eq(_kit(folk,1050).brim,"brow")
	eq(_kit("anglo_saxon",975).brim,"brow")
	eq(_kit("welsh",1299).body,"ring")
	eq(_kit("welsh",1300).body,"rivets")
	eq(_kit("welsh",1389).side,"mail")
	eq(_kit("welsh",1390).body,"plate")
	check(_kit("welsh",1420,"").body!="plate")
	eq(_kit("welsh",1420).brim,"raised")


func test_steppe_and_west_asia() -> void:
	for folk in ["persian","tabari"]:
		eq(_kit(folk,867).body,"ring")
		eq(_kit(folk,1399).body,"ring")
		eq(_kit(folk,1400).body,"linked")
		eq(_kit(folk,1400,"").body,"ring")
	eq(_kit("arabic",1453).body,"ring")
	for folk in ["yenisei","shiwei_folk","qarluq"]:
		eq(_kit(folk,1269).top,"sections")
		eq(_kit(folk,1271).top,"lamella")
		check(_kit(folk,1453).body!="plate")


func test_east_and_southeast() -> void:
	eq(_kit("han",867).mantle,"cord")
	eq(_kit("han",1200).mantle,"sleeve")
	for year in [867,1200,1453]:
		var kh := _kit("khmer",year)
		eq(kh.side,"open")
		eq(kh.top,"dome")
		eq(kh.body,"weave")


func test_year_changes_real_pixels_within_one_period() -> void:
	for pair in [["yamato",999,1000],["norse",949,950],["qarluq",1270,1271],["persian",1399,1400],["anglo_saxon",1389,1390]]:
		var a := _painter(pair[0],pair[1])
		var b := _painter(pair[0],pair[2])
		eq(a.garb,b.garb)
		a._torso()
		b._torso()
		Head.apply(a)
		Head.apply(b)
		check(a.img.get_data()!=b.img.get_data(),pair[0])


func test_new_helmet_eye_clearance() -> void:
	for f in ["norse","yamato","welsh","qarluq","khmer"]:
		for year in [975,1200,1350,1453]:
			for s: int in [-1,1]:
				var p := _painter(f,year)
				p.turn = s
				Head.apply(p)
				for eye: int in [-1,1]:
					check(p.img.get_region(Rect2i(60+s+eye*p.eye_dx-6,p.eye_y-5,13,10)).is_invisible(),f)
