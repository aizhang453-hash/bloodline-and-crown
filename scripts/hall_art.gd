extends RefCounted
## 390 × 156 原生像素。建筑取决于首府，织物和陈设取决于当地文化和实物。
var img := Image.create(390, 156, false, Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
const DARK := "211e1d"
const GOLD := "b39a6d"
const WOOD := "644936"


func interior(w: World, p: Person, cap: Dictionary) -> Texture2D:
	var stone := false
	for site in cap.places:
		if Land.has_district(site, "walls") and w.today >= 1066 * 365 and w.cultures.knows(cap.folk, "castle"):
			stone = true
	var display := []
	for a in w.hall.collection(p):
		if a.place == "display":
			display.append(a.kind)
	paint(stone, w.government(p) == "tribal", w.rank_bonus(p), w.cultures.all[cap.folk].heritage, w.cultures.all[p.culture].heritage, display, int(w.hall.state(p).grandeur))
	return ImageTexture.create_from_image(img)


func block(x: int, y: int, width: int, height: int, color: String) -> void:
	img.fill_rect(Rect2i(x, y, width, height).intersection(Rect2i(0, 0, 390, 156)), Color(color))


func ray(x: int, y: int, dx: int, dy: int, ink: String, thickness := 1) -> void:
	var n := maxi(absi(dx), absi(dy))
	for i in n + 1:
		block(x + roundi(dx * float(i) / n), y + roundi(dy * float(i) / n), thickness, thickness, ink)


func post(x: int, y: int, width: int, height: int) -> void:
	block(x - 2, y, width + 4, height, DARK)
	block(x, y, width, height, WOOD)
	block(x + 1, y, 2, height, "896447")
	block(x + width - 4, y, 4, height, "443128")
	for i in height / 4:
		block(x + rng.randi_range(2, width - 3), y + rng.randi_range(0, height - 8), 1, rng.randi_range(3, 8), "523b2c")
	for band in [y + 2, y + height - 10]:
		block(x - 1, band, width + 2, 7, "2c2927")
		block(x, band + 1, width, 2, "63594c")
		block(x + 2, band + 3, 2, 2, GOLD)


func cloth(cx: int, y: int, width: int, height: int, hue: String) -> void:
	block(cx - width / 2 - 1, y, width + 2, height + 2, "2a2320")
	block(cx - width / 2, y, width, height, hue)
	for s in [-1, 1]:
		var x: int = cx + s * (width / 2 - 3)
		block(x, y, 1, height, "ac8e61")
		for i in range(6, height - 4, 7):
			block(x - 1, y + i, 3, 2, "ad9268")
		for j in range(-1, 2):
			ray(cx, y + 12 + j * 5 + 4, 8 * s, 9, GOLD)
			ray(cx, y + 34 + j * 5, 8 * s, -9, GOLD)
	for i in range(-width / 2, width / 2, 3):
		block(cx + i, y + height, 1, 3, "927750")


func light(cx: int, cy: int, radius: int, ink: Color) -> void:
	for y in range(maxi(0, cy - radius), mini(156, cy + radius)):
		for x in range(maxi(0, cx - radius), mini(390, cx + radius)):
			var d := Vector2(cx - x, cy - y).length() / radius
			if d < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(ink, (1.0 - d) * (1.0 - d) * 0.52))


func flame(cx: int, y: int, size: int) -> void:
	for i in size:
		var k := (size - i) / 3
		var x := cx + roundi(sin(i * 0.5))
		block(x - k, y - i, k * 2 + 1, 1, "bb7044")
		if k > 1:
			block(x - k + 1, y - i, 2 * k - 1, 1, "ecc58b")


func paint(stone: bool, tribal: bool, rank: int, heritage: String, patron: String, display: Array, grandeur: int) -> void:
	rng.seed = 63
	var hue: String = {"goidelic":"485548", "north_germanic":"404e57", "brythonic":"65513f"}.get(heritage, "663d36")
	img.fill(Color(DARK))
	if stone:
		for j in 14:
			for i in 21:
				var x := 20 * i - 10 * (j % 2)
				block(x, 9 * j, 19, 8, ["575451", "65625b", "535352", "5d5851"][rng.randi_range(0, 3)])
				block(x, 9 * j, 18, 1, "777368")
	else:
		for i in 49:
			block(i * 8, 0, 7, 122, ["4b382d", "42342b", "503c30", "544131"][rng.randi_range(0, 3)])
		for i in 400:
			block(rng.randi_range(0, 389), rng.randi_range(0, 110), 1, 10, "392d27")
		for y in [43, 90, 108]:
			block(0, y, 390, 6, "302622")
			block(0, y, 390, 1, WOOD)
	for cx in [46, 197, 345]:
		if stone:
			for j in range(20, 89):
				var r := mini(14, (j - 20) / 2 + 1)
				block(cx - r - 3, j, r * 2 + 6, 1, "242322")
				block(cx - r, j, 2 * r, 1, "97a09a" if j < 64 else "6d7b73")
			for j in range(44, 88, 11):
				block(cx - 14, j, 28, 2, "413833")
			block(cx - 1, 20, 3, 69, "36312d")
			block(cx - 19, 89, 38, 4, "302a25")
			light(cx, 58, 54, Color("a3aa9e"))
		else:
			# 木厅墙上有带木板活扇的窄开口，火塘上方挂铁索。
			if cx == 197:
				for j in range(24, 87, 7):
					block(195, j, 3, 5, "797063")
					block(196, j + 1, 1, 3, DARK)
					block(196, j + 4, 1, 4, "564e45")
				continue
			block(cx - 11, 39, 22, 32, DARK)
			block(cx - 8, 43, 16, 24, "939a90")
			for j in range(-8, 8):
				var ridge := 54 + int(sin(j * 0.4) * 3)
				block(cx + j, ridge, 1, 67 - ridge, "636f64")
				block(cx + j, ridge + 5, 1, 62 - ridge, "495548")
			block(cx - 13, 69, 26, 3, "755b42")
			block(cx - 9, 35, 18, 5, "7a5b3f")
			light(cx, 54, 27, Color("a2aa99"))
	for cx in [109, 281]:
		cloth(cx, 16, 50, 79, hue)
	if "cloth" in display or grandeur >= 25:
		for cx in [17, 372]:
			cloth(cx, 30, 27, 58, hue)
	for y in range(116, 156):
		block(0, y, 390, 1, "45382e" if y % 6 else "2b2623")
		for k in 10:
			var x := rng.randi_range(0, 389)
			block(x, y, 9, 1, "534438")
	for s in [-1, 1]:
		for x in range(40, 190, 38):
			ray(195 + s * x, 116, x * s / 2, 40, "272421")
	for x in [0, 70, 149, 232, 308, 379]:
		for sign_x in [-1, 1]:
			ray(x + 3, 52, 40 * sign_x, -43, DARK, 9)
			ray(x + 3, 52, 40 * sign_x, -43, WOOD, 5)
		post(x, 0, 12, 126)
	for j in [0, 15]:
		block(0, j, 390, 11, DARK)
		block(0, j, 390, 7, "483528")
		block(0, j + 1, 390, 1, "795a41")
	for x in [25, 362]:
		block(x - 2, 70, 5, 26, DARK)
		block(x - 5, 69, 11, 5, "745d43")
		light(x, 65, 34, Color("c78a50"))
		flame(x, 69, 14)
	for x in [60, 277]:
		block(x, 113, 60, 7, "30241f")
		block(x, 112, 60, 2, "916847")
		for leg in [x + 4, x + 50]:
			block(leg, 120, 6, 13, "2b2320")
	# 座椅靠背、铜钉和扶手
	var ornate := rank > 0 or "chair" in display
	block(71, 50, 76, 81, DARK)
	block(74, 52, 70, 73, "49342b")
	for x in [69, 139]:
		post(x, 40, 11, 99)
		if ornate:
			for i in 9:
				var n := mini(i, 8 - i)
				block(x + 5 - n, 31 + i, n * 2 + 1, 1, GOLD)
	if tribal:
		var dye: String = {"goidelic": "505547", "north_germanic": "45545b"}.get(patron, hue)
		for x in [45, 345]:
			for i in range(-16, 17):
				var n := int(sqrt(256 - i * i))
				block(x - n - 1, 100 + i, n * 2 + 3, 2, DARK)
				block(x - n, 100 + i, n * 2 + 1, 1, "796045")
				if absi(i) < 15:
					block(x - n + 1, 100 + i, n - 1, 1, dye if i < 0 else "765844")
					block(x, 100 + i, n, 1, "765844" if i < 0 else dye)
					for a in range(-12, 13, 6):
						if absi(a) < n:
							block(x + a, 100 + i, 1, 1, "433b33")
			for i in 12:
				var rad := i * TAU / 12
				block(x + roundi(14 * cos(rad)), 100 + roundi(14 * sin(rad)), 1, 1, "b49870")
			block(x - 4, 96, 9, 9, DARK)
			block(x - 5, 98, 11, 5, DARK)
			block(x - 3, 97, 7, 7, "605e55")
			block(x - 4, 98, 8, 4, "858174")
			block(x - 2, 98, 3, 2, "b5ac92")
	else:
		# 靠墙长桌上的木碗和陶壶。
		block(288, 106, 15, 2, "a77b51")
		block(290, 108, 11, 3, "735037")
		block(292, 111, 7, 1, DARK)
		block(310, 98, 6, 8, "8f6342")
		block(309, 98, 8, 2, "b18a67")
		block(307, 104, 12, 7, "694936")
		block(308, 104, 3, 6, "a47853")
		block(316, 101, 5, 2, "744c35")
		block(320, 102, 2, 6, "744c35")
		block(318, 107, 3, 1, WOOD)
	# 刻纹柱头与王座横木
	for x in [70, 149, 232, 308]:
		for j in range(30, 43, 4):
			ray(x + 3, j, 3, 3, "a27c54")
			ray(x + 6, j + 3, 3, -3, "a27c54")
	if ornate:
		for x in range(83, 137, 6):
			block(x, 51, 2, 2, GOLD)
	# 火塘、铁架、烟熏锅
	for j in 7:
		block(163 + j, 125 + j, 66 - j * 2, 1, "30251f" if j < 4 else "5b4f42")
	for i in 8:
		flame(173 + 6 * i, 124, rng.randi_range(7, 18))
	light(195, 115, 48, Color("d08a4e"))
	for s in [-1, 1]:
		ray(196, 86, s * 25, 44, DARK, 2)
	block(196, 86, 2, 13, DARK)
	for i in 11:
		var n := mini(11, 16 - i)
		block(197 - n, 99 + i, 2 * n, 1, DARK)
	block(185, 100, 24, 1, "736657")
	if "book" in display:
		block(329, 102, 26, 13, "392b21")
		block(330, 101, 24, 10, "b6a079")
		block(341, 101, 2, 10, "705b46")
		for i in range(103, 110, 3):
			block(332, i, 7, 1, "6a5142")
	for i in range(0, 390, 2):
		var width := maxi(0, int(absf(i - 195) / 9.0) - 14)
		block(i, 156 - width, 2, width, DARK)


## 宝物图按原生像素绘制，展示和委托共用同一幅图。
static func object(ci: CanvasItem, kind: String, at: Vector2) -> void:
	var gold := Color("b79d70")
	var pale := Color("ccc2a2")
	var silver := Color("adb6b2")
	var shade := Color("626562")
	var brown := Color("876248")
	var ox := Color("804d42")
	var black := Color("211e1d")
	var pt := func(x: int, y: int, a: int, b: int, tint: Color) -> void:
		ci.draw_rect(Rect2(at + Vector2(x, y) * 2, Vector2(a, b) * 2), tint)
	match kind:
		"chair":
			pt.call(-8, -10, 16, 14, brown)
			pt.call(-6, -8, 12, 12, ox)
			for x in [-9, 6]:
				pt.call(x, -11, 3, 23, brown)
				pt.call(x, -12, 3, 3, gold)
				pt.call(x, -2, 3, 3, gold)
			for j in range(-3, 4):
				pt.call(j, -7 + absi(j), 1, 2, gold)
			pt.call(-10, 3, 20, 3, gold)
			pt.call(-8, 6, 16, 2, brown)
		"book":
			pt.call(-9, -11, 17, 22, brown)
			pt.call(-8, 7, 15, 3, pale)
			pt.call(-8, -10, 17, 18, ox)
			pt.call(-8, -10, 2, 18, gold)
			for x in [-5, 6]:
				for y in [-9, 5]:
					pt.call(x, y, 2, 2, gold)
			pt.call(0, -7, 2, 11, gold)
			pt.call(-3, -4, 8, 2, gold)
			pt.call(0, -4, 2, 2, pale)
		"cloth":
			pt.call(-12, -11, 24, 2, gold)
			pt.call(-9, -9, 18, 18, ox)
			for x in range(-9, 9, 3):
				pt.call(x, 9, 1, 3, pale)
			for i in range(-6, 7):
				pt.call(i, -6 + absi(i), 1, 2, gold)
				pt.call(i, 6 - absi(i), 1, 2, gold)
			pt.call(-1, -1, 3, 3, pale)
		"arm", "pin":
			for i in 58:
				var angle := 0.57 + i * 0.089
				var x := roundi(sin(angle) * 9)
				var y := roundi(-cos(angle) * (7 if kind == "arm" else 9))
				pt.call(x - 1, y, 3, 3, shade)
				pt.call(x - 1, y - 1, 3, 2, gold if i % 5 == 0 else silver)
			for side in [-6, 4]:
				pt.call(side - 1, -9, 5, 5, gold)
				pt.call(side, -8, 3, 3, black)
				pt.call(side + 1, -7, 1, 1, pale)
			if kind == "pin":
				for i in range(-10, 12):
					pt.call(i, i, 2, 1, silver)
