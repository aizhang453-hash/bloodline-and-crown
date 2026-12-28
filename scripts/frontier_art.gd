extends RefCounted
## 河湾。单独的画笔和种子，打开窗口不会改变世界的随机序列。
var paper := Image.create(390, 90, false, Image.FORMAT_RGBA8)
var brush := RandomNumberGenerator.new()
const INK := "302e2a"


func rect(x: int, y: int, width: int, height: int, ink: String) -> void:
	var box := Rect2i(x, y, width, height).intersection(Rect2i(0, 0, 390, 90))
	if box.has_area():
		paper.fill_rect(box, Color(ink))


func village(x: int, y: int, stone: bool, color: String) -> void:
	rect(x - 9, y - 13, 24, 14, INK)
	rect(x - 8, y - 12, 10, 12, "b49a76")
	rect(x + 2, y - 12, 12, 12, "776450")
	for i in 4:
		rect(x + i * 4, y - 10, 1, 10, "493e33")
	rect(x - 5, y - 7, 4, 7, "45372e")
	for i in 11:
		var span := i * 3 / 4
		rect(x - 3 - span, y - 21 + i, 15 + 2 * span, 1, INK)
		if i > 0 and i < 10:
			rect(x - 2 - span, y - 21 + i, 2 * span, 1, "8d7553")
			rect(x + span, y - 21 + i, 11, 1, "64513e" if i % 3 else "796145")
	if stone:
		rect(x + 11, y - 28, 14, 29, INK)
		rect(x + 12, y - 27, 12, 26, "8b8678")
		rect(x + 19, y - 27, 5, 26, "635e54")
		for j in 4:
			rect(x + 11 + j * 4, y - 31, 3, 4, "767163")
		for j in 3:
			rect(x + 15, y - 23 + j * 7, 2, 4, INK)
	else:
		rect(x + 13, y - 25, 11, 25, INK)
		for j in 3:
			rect(x + 14 + j * 3, y - 13, 2, 12, "6c523c")
		rect(x + 12, y - 17, 13, 4, "937350")
		for j in 8:
			rect(x + 18 - j, y - 32 + j, 2 * j + 1, 1, "493930" if j % 2 else "62503d")
	rect(x + 18, y - 46, 1, 17, INK)
	for j in 15:
		rect(x + 19 + j, y - 45 + roundi(1.5 * sin(j * 0.4)), 1, 8 - j / 2, color)
	rect(x + 21, y - 43, 3, 3, "d2bf93")


func ship(x: int, y: int, striped: bool) -> void:
	for j in 7:
		rect(x - 24 + j, y - 7 + j, 49 - j * 2, 1, "342e29" if j % 2 == 0 else "664938")
	for side in [-1, 1]:
		rect(x + 24 * side, y - 12, 2, 6, INK)
		rect(x + 25 * side, y - 13, 3, 2, INK)
		for i in 20:
			rect(x + i * side, y - 32 + i, 1, 2, "5c5142")
	rect(x, y - 40, 2, 36, INK)
	rect(x + 2, y - 40, 9, 3, "874e40")
	rect(x - 17, y - 34, 35, 2, "544233")
	for i in 20:
		var shift := roundi(sin(i * 0.16) * 3)
		for k in 7:
			var cloth := "bdae8e" if k % 2 == 0 else ("8d5142" if striped else "8f8b76")
			rect(x - 14 + shift + k * 4, y - 32 + i, 4, 1, cloth)
			if i % 4 == 0:
				rect(x - 14 + shift + k * 4, y - 32 + i, 1, 1, "94836a")
	for i in 8:
		rect(x - 17 + i * 5, y - 8, 4, 4, "382c25")
		rect(x - 16 + i * 5, y - 8, 2, 3, "b69a6c" if i % 2 else "854e3c")


func panorama(w: World) -> Texture2D:
	brush.seed = 867
	var g := w.frontier
	var battle := g.phase == "war" and g.ending == ""
	var sky := ["68777a", "89908b", "a8a794", "c2b498", "d4bc93"] if not battle else ["4e5659", "6d6b68", "958371", "b18968", "c09e7d"]
	for j in 5:
		rect(0, j * 8, 390, 10, sky[j])
	for y in range(-10, 11):
		var span := roundi(sqrt(108 - y * y))
		rect(176 - span, 24 + y, span * 2, 1, "e4d1a7")
	for i in 76:
		var y := brush.randi_range(2, 34)
		rect(brush.randi_range(0, 385), y, brush.randi_range(4, 44), brush.randi_range(1, 2), sky[mini(4, y / 8 + 1)])
	for x in 390:
		var ridge := 37 + roundi(sin(x * 0.065) * 3 + sin(x * 0.026) * 6)
		rect(x, ridge, 1, 26, "797e71")
		var hill := 43 + roundi(sin(x * 0.032) * 5 + sin(x * 0.08)) + brush.randi_range(-1, 1)
		rect(x, hill, 1, 22, "525f53")
		rect(x, hill + 7, 1, 15, "747857")
		if x % 7 == 0:
			rect(x, hill + 10, 6, 1, "969066")
	for i in 5:
		var x := 118 + i * 11
		var y := 14 + (i * 13 % 8)
		rect(x, y, 2, 1, "494d45")
		rect(x + 2, y + 1, 1, 1, "494d45")
		rect(x + 3, y, 2, 1, "494d45")
	for j in 30:
		rect(0, 60 + j, 390, 1, ["7c8b86", "637d7d", "506d73", "405b62"][mini(j / 8, 3)])
	for i in 240:
		var x := brush.randi_range(0, 386)
		rect(x, brush.randi_range(61, 89), brush.randi_range(1, 10), 1, "c6b897" if absi(x - 171) < 16 else ("80938a" if i % 3 else "435a59"))
	for side in [0, 1]:
		var land: Dictionary = w.by_id["hampshire" if side == 0 else "york"]
		var stone: bool = w.today >= 1066 * 365 and w.cultures.knows(land.folk, "castle") and land.places.any(func(place: Dictionary) -> bool: return Land.has_district(place, "walls"))
		var hue := "844c40" if w.cultures.all[land.folk].heritage == "north_germanic" else "415c67"
		for j in 112:
			var x := 389 - j if side else j
			var y := 53 + int(18.0 * j / 112) + roundi(sin(j * 0.07) * 4)
			rect(x, y, 1, 19 - j / 8, "4a4937")
			rect(x, y, 1, 13 - j / 9, "777349")
			if j < 76 and j % 3 == 0:
				var h := brush.randi_range(8, 11)
				rect(x, y - h, 3, h + 2, INK)
				rect(x + 1, y - h + 1, 1, h, "94754f")
		village(319 if side else 35, 55, stone, hue)
		if battle:
			for j in 25:
				rect((301 if side else 15) + j / 2, 48 - j, 4 + j / 3, 2, "67574b" if j < 12 else "796e60")
		elif g.phase == "trade" or g.ending != "":
			for j in 3:
				var px := (292 if side else 68) + j * 14
				rect(px, 58, 11, 9, "554337")
				for z in 5:
					rect(px - 2 + z * 3, 57, 3, 4, "c7ae80" if z % 2 else hue)
	if g.phase != "rest" or g.ending != "":
		ship(226, 83, g.phase != "trade" and g.ending == "")
	for x in 390:
		var bank := 80 + roundi(21.0 * sin(x * PI / 390) + 4.0 * sin(x * 0.046))
		rect(x, bank - brush.randi_range(0, 3), 1, 20, "383e31")
		if x % 4 == 0:
			rect(x, bank + 1, 2, 1, "8a8054")
	return ImageTexture.create_from_image(paper)
