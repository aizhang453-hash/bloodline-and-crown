extends TestCase
const Garb := preload("res://scripts/garb_art.gd")
const Head := preload("res://scripts/headwear_art.gd")
const Armor := preload("res://scripts/armor_art.gd")
var dna: Dictionary


func before_each() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 621
	dna = Portrait.random_dna(rng,"han")


func _person(folk: String, era:=0, rank:="king", female:=false, age:=30) -> Dictionary:
	return {"culture":folk, "garb":era, "rank":rank, "female":female, "age":age, "dna":dna, "armed":true}


func _layer(who: Dictionary, head: bool) -> PackedByteArray:
	var p := Portrait.Painter.new()
	p.setup(who)
	if head:
		Head.apply(p)
	else:
		Garb.apply(p)
	return p.img.get_data()


func test_all_regions_have_equipment() -> void:
	var kits := []
	var shirts := []
	eq(Armor.KITS.size(), 23)
	for folk in Garb.FABRICS:
		check(Armor.KITS.has(folk),folk)
		var pixels := _layer(_person(folk),false)
		check(not shirts.has(pixels),folk)
		check(not kits.has(Armor.KITS[folk]),folk)
		kits.append(Armor.KITS[folk])
		shirts.append(pixels)


func test_eyes_visible_in_motion() -> void:
	for folk in Garb.FABRICS:
		for turn in [-1,0,1]:
			var p := Portrait.Painter.new()
			p.setup(_person(folk,turn+1,"king",turn==1))
			p.turn = turn
			Head.apply(p)
			check(not p.img.is_invisible(),folk)
			for s: int in [-1,1]:
				check(p.img.get_region(Rect2i(60+s*p.eye_dx+turn-6,p.eye_y-5,13,10)).is_invisible(),folk)


func test_armor_period_and_rank() -> void:
	for folk in Garb.FABRICS:
		for head in [true,false]:
			var seen := []
			for who in [_person(folk),_person(folk,1),_person(folk,2),_person(folk,0,"noble"),_person(folk,0,"")]:
				var pixels := _layer(who,head)
				check(not seen.has(pixels),folk)
				seen.append(pixels)


func test_no_armor_for_children() -> void:
	for folk in ["norse","han","persian","khmer"]:
		var who := _person(folk,2,"king",true,15)
		var child := Portrait.make(who)
		who.armed = false
		check(child.get_data()==Portrait.make(who).get_data(),folk)
		who.age = 16
		var adult := Portrait.make(who)
		who.armed = true
		check(adult.get_data()!=Portrait.make(who).get_data(),folk)


func test_armor_animation_stable() -> void:
	var before := dna.duplicate(true)
	for folk in ["han","norse","welsh","arabic","kimek_folk","custom_42"]:
		var p := Portrait.Painter.new()
		p.prepare(_person(folk,2))
		var first := p.expression(0,Vector4i.ZERO).get_data()
		p.expression(1,Vector4i(1,2,0,0))
		check(first==p.expression(0,Vector4i.ZERO).get_data(),folk)
	eq(before,dna)
