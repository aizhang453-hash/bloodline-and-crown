extends TestCase
const Hats := preload("res://scripts/headwear_art.gd")


func _person(folk: String, woman := true, age := 28, period := 0, rank := "noble") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var genes := Portrait.random_dna(rng, "han")
	genes.style = 1
	genes.seed = 160
	return {"female":woman, "age":age, "culture":folk, "rank":rank, "garb":period, "dna":genes}


func _layer(who: Dictionary, turn := 0) -> Image:
	var painter := Portrait.Painter.new()
	painter.setup(who)
	painter.turn = turn
	Hats.apply(painter)
	return painter.img


func test_headwear_distinct_styles() -> void:
	for area in [Hats.EAST, Hats.STEPPE, Hats.WEST]:
		var seen := []
		for folk in area:
			var pixels := _layer(_person(folk)).get_data()
			check(not seen.has(pixels), folk)
			seen.append(pixels)


func test_headwear_age_rank_and_date() -> void:
	check(_layer(_person("han",true,15)).is_invisible())
	var plain := _layer(_person("han",true,25,0,"")).get_data()
	check(plain != _layer(_person("han",true,25,0,"king")).get_data())
	check(plain != _layer(_person("han",true,25,2,"")).get_data())
	check(_layer(_person("han",false,25,1)).get_data() != _layer(_person("han",false,25,0)).get_data())


func test_headwear_bounds() -> void:
	for folk in Hats.EAST + Hats.STEPPE + Hats.WEST:
		for female in [true,false]:
			for turn in [-1,1]:
				var art := _layer(_person(folk,female,45,2,"king"),turn)
				var bounds := art.get_used_rect()
				check(bounds.position.x >= 4 and bounds.end.x <= 116 and bounds.position.y >= 3 and bounds.end.y <= 101, folk)
				check(art.get_region(Rect2i(44,43,32,41)).is_invisible(), "避开五官 " + folk)


func test_headwear_animation_restores() -> void:
	for folk in ["han","yamato","bohai","tabari","qarluq","khmer"]:
		var who := _person(folk)
		var painter := Portrait.Painter.new()
		painter.prepare(who)
		var neutral := painter.expression(0, Vector4i.ZERO).get_data()
		painter.expression(1, Vector4i(1,2,-1,0))
		painter.expression(-1, Vector4i(-1,1,1,0))
		check(painter.expression(0,Vector4i.ZERO).get_data()==neutral,folk)
		eq(painter._front.size(),3)
