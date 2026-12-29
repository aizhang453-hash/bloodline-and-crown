extends TestCase
## 相同人物只改变地域、身份、年龄或服装时期，单独比较衣裳这一层。
const Garb := preload("res://scripts/garb_art.gd")
var dna: Dictionary


func before_each() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	dna = Portrait.random_dna(rng, "han")


func _shirt(folk: String, period := 0, rank := "king", female := false, age := 30) -> Image:
	var artist := Portrait.Painter.new()
	artist.setup({"culture":folk, "age":age, "rank":rank, "female":female, "garb":period, "dna":dna})
	artist._torso()
	return artist.img


func test_region_not_only_face_style() -> void:
	var samples := []
	for folk in Garb.FABRICS:
		var shirt := _shirt(folk).get_data()
		check(not samples.has(shirt), "%s在同样长相下仍有自己的衣饰" % folk)
		samples.append(shirt)
	eq(samples.size(), 23, "22 种开局文化和丹麦法区")
	for pair in [["cornish","welsh"],["cumbric","welsh"],["pictish","gaelic"],["danelaw","norse"]]:
		check(_shirt(pair[0]).get_data() != _shirt(pair[1]).get_data())


func test_period_and_rank() -> void:
	for folk in Garb.FABRICS:
		var early := _shirt(folk).get_data()
		var middle := _shirt(folk, 1).get_data()
		var late := _shirt(folk, 2).get_data()
		check(early != middle and middle != late and early != late, "%s 服装分期" % folk)
		var noble := _shirt(folk, 0, "noble").get_data()
		check(early != noble and noble != _shirt(folk, 0, "").get_data(), "%s 衣料与配饰体现身份" % folk)


func test_child_and_adult_silhouettes() -> void:
	for folk in Garb.FABRICS:
		var adult := _shirt(folk)
		var child := _shirt(folk, 0, "king", false, 8)
		var female := _shirt(folk, 0, "king", true)
		check(child.get_used_rect().size.x < adult.get_used_rect().size.x, "%s 孩子的肩宽" % folk)
		check(female.get_data() != adult.get_data(), "%s 男装与女装" % folk)
		check(child.get_pixel(60,139).a == 1.0 and adult.get_pixel(60,139).a == 1.0)


func test_head_untouched_and_deterministic() -> void:
	var before := dna.duplicate(true)
	for folk in ["anglo_saxon","arabic","yenisei","khmer","custom_42"]:
		var artist := Portrait.Painter.new()
		artist.setup({"culture":folk, "age":62, "rank":"noble", "female":true, "garb":2, "dna":dna})
		artist._neck()
		var rect := Rect2i(0,0,120,99)
		var face := artist.img.get_region(rect).get_data()
		Garb.apply(artist)
		eq(artist.img.get_region(rect).get_data(), face)
		check(artist.img.get_data() == _shirt(folk, 2, "noble", true, 62).get_data())
	eq(dna, before)
