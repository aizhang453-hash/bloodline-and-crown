extends RefCounted
## 390 × 156 原生像素。建筑取决于首府，织物和陈设取决于当地文化和实物。
var img := Image.create(390, 156, false, Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
const DARK := "211e1d"
const GOLD := "b39a6d"
const WOOD := "644936"
const Ware := preload("res://scripts/period_goods.gd")


func interior(w: World, p: Person, cap: Dictionary) -> Texture2D:
	var stone := false
	for site in cap.places:
		if Land.has_district(site, "walls") and w.today >= 1066 * 365 and w.cultures.knows(cap.folk, "castle"):
			stone = true
	var display := []
	for a in w.hall.collection(p):
		if a.place == "display":
			display.append(a.kind)
	var folk: String = w.cultures.all[cap.folk].get("line",cap.folk)
	var host: String = w.cultures.all[p.culture].get("line",p.culture)
	paint(stone, w.government(p) == "tribal", w.rank_bonus(p), w.cultures.all[cap.folk].heritage, w.cultures.all[p.culture].heritage, display, int(w.hall.state(p).grandeur),folk,host,w.today/GameDate.YEAR_DAYS)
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


func paint(stone: bool, tribal: bool, rank: int, heritage: String, patron: String, display: Array, grandeur: int, folk := "", host := "", year:=867) -> void:
	rng.seed = 63
	if folk in EAST or folk in WEST or folk in PLAIN:
		if folk in EAST:
			_timber(folk,stone,year)
		elif folk in WEST:
			_arcades(folk,stone)
		else:
			_felt(folk,stone)
		_furnish(folk,rank,display,grandeur,host,year)
		return
	var hue: String = {"goidelic":"485548", "north_germanic":"404e57", "brythonic":"65513f"}.get(heritage, "663d36")
	hue = DYES.get(folk,hue)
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
	_insular(folk,stone)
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


## 分区共享远景与地面透视。开口的宽窄、高度和遮挡由当地建筑决定。
const EAST := ["han","yamato","sillan","bohai","dali","khmer"]
const WEST := ["arabic","persian","tabari"]
const PLAIN := ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]
const DYES := {
	"han":"743b2e","yamato":"624c3e","sillan":"42635b","bohai":"495769","dali":"744e42","khmer":"80613c",
	"arabic":"825c3a","persian":"365d63","tabari":"475c43","oghuz":"794432","qarluq":"455970",
	"kimek_folk":"4b5948","yenisei":"67432d","shiwei_folk":"534442","norse":"455968","norse_gael":"486159",
	"anglo_saxon":"733e34","gaelic":"46553e","pictish":"4c5660","welsh":"773e34","cornish":"66543a","cumbric":"494d56"
}


func _diamond(x:int,y:int,n:int,tone:String) -> void:
	for s:int in [-1,1]:
		ray(x,y-n,s*n,n,tone)
		ray(x,y+n,s*n,-n,tone)


func _landscape(x:int,w:int,y:int,f:String) -> void:
	var dry := f in ["arabic","persian","oghuz"]
	var snow := f in ["bohai","yenisei","shiwei_folk"]
	var grove := f in ["khmer","tabari","yamato","sillan","han"]
	var horizon := 72 if f in PLAIN else 66
	for i in range(-w,w+1):
		var at := x+i
		var h := horizon - int(5*sin(at*0.09)+3*cos(at*0.18)+2*sin(at*0.4))
		block(at,y,1,h-y,"ac9a7c" if dry else ("88999e" if snow else "929b92"))
		block(at,h,1,111-h,"88745a" if dry else "637678")
		if snow:
			block(at,h,1,2,"b4b9ac")
		h = 79 + int(3*sin(at*0.13)+cos(at*0.5))
		block(at,h,1,111-h,"6a6043" if dry else ("5b6653" if not snow else "7e8d87"))
		if i%3==0:
			block(at,h+5,2,1,"978865" if dry else "869082")
	if grove or snow:
		for i in 6:
			var tx := x-w+6 + (i*13+6)%(2*w-10)
			var ty := rng.randi_range(53,75)
			ray(tx,86,0,ty-86,"4a493e",2)
			for k in range(0,19,3):
				var a := 1+k/4 if snow else 2+int(4*sin(k*0.16))
				block(tx-a,ty+k,2*a+1,3,"425950" if k%2 else "53675b")
				if snow:
					block(tx-a,ty+k,2*a,1,"a4ae9e")
	elif f in WEST:
		for j in range(x-w+1, x+w-7, 9):
			var top := rng.randi_range(64,77)
			block(j,top,9,84-top,"755743")
			block(j,top,6,84-top,"a38863")
			block(j+2,top+3,2,4,"534338")
			block(j,top,8,1,"c1a980")
	if f in ["yamato","dali","khmer","qarluq"]:
		block(x-w,87,2*w+1,18,"587171")
		for j in 23:
			block(rng.randi_range(x-w+1,x+w-6),rng.randi_range(87,100),4,1,"7c8b7e")


func _star(x:int,y:int,c:String) -> void:
	_diamond(x,y,5,c)
	for s:int in [-1,1]:
		block(x-3,y+s*3,7,1,c)
		block(x+s*3,y-3,1,7,c)
	block(x-1,y-1,3,3,c)


func _lamp(x:int,y:int,asian:bool) -> void:
	ray(x,13,0,y-13,"352b25")
	for i in range(20):
		var r := 6 if asian else (3+mini(i,19-i)/2)
		if i in [0,1,18,19]:
			r = 6
		block(x-r-1,y+i,2*r+3,1,DARK)
		if i>1 and i<18:
			block(x-r,y+i,2*r+1,1,"895639" if asian else "8e744d")
			block(x-r+2,y+i,2*r-4,1,"b47242" if asian else "c9aa71")
			if i%5 != 0:
				block(x-r+3,y+i,r,1,"dda963" if asian else "dfc38d")
		else:
			block(x-r+1,y+i,2*r-1,1,GOLD if i%2==0 else WOOD)
	block(x-1,y+20,3,8,"79422e" if asian else WOOD)
	light(x,y+9,31,Color("d79a51"))


func _paving(dye:String,light_stone:bool,mat:bool) -> void:
	for j in range(107,156):
		var d := j-107
		var w := 49+d
		block(0,j,390,1,"766851" if light_stone else "584536")
		if d in [0,6,15,27,43]:
			block(0,j,390,2,DARK)
		for i in range(-6,7):
			block(195+i*24+roundi(i*d*0.5),j,1,1,"392f26")
		if mat:
			block(195-w,j,2*w,1,DARK)
			block(197-w,j,2*w-4,1,dye)
			for s:int in [-1,1]:
				block(195+s*(w-6),j,2,1,GOLD)
				block(195+s*(w-15),j,2,1,"382a24")
		for i in 8:
			block(rng.randi_range(0,389),j,2,1,"5d4936")
	if mat:
		for x in range(132,267,14):
			_diamond(x,148,6,"ae8e63")
			_diamond(x,148,3,DARK)


func _pillar(x:int,c:String,w:int,stone:bool) -> void:
	block(x-w-2,14,2*w+4,111,DARK)
	block(x-w,16,2*w,104,c)
	var shade := Color(c).darkened(0.28).to_html(false)
	var sun := Color(c).lightened(0.2).to_html(false)
	block(x-w+1,17,3,102,sun)
	block(x+2,17,w-2,102,shade)
	if stone:
		for y in range(38,111,13):
			block(x-w,y,w*2,1,shade)
			_diamond(x,y+5,4,sun)
	for y in [27,110]:
		for k in 3:
			var r := w+k*2
			block(x-r,y+3*k,2*r+1,4,DARK)
			block(x-r+1,y+3*k,2*r-1,2,sun if k==0 else "675444")
	block(x-w-7,120,2*w+14,5,"46403a")
	block(x-w-7,120,2*w+14,1,"827667")


func _timber(f:String, stone:bool, year:int) -> void:
	# 宫院与庄园采用同一庭景，窗框、柱网和坐席按大殿比例另绘。
	var view:Image
	if f in ["han","yamato","sillan","khmer"]:
		view=preload("res://scripts/house_art.gd").new().garden(f,year)
	var dye: String = DYES[f]
	var tropical := f=="khmer"
	var paper := f=="yamato"
	var pillar := "874333" if f in ["han","sillan"] else ("806346" if paper else ("745136" if tropical else "58402f"))
	var trim := "4d6b63" if f in ["han","sillan"] else ("866745" if tropical else "63503e")
	img.fill(Color("42372d"))
	for x in range(0,390,10):
		block(x,0,9,110,"664b36" if x%30 else "5b4435")
	for cx:int in [40,195,350]:
		var w := 26 if cx!=195 else (43 if paper else 36)
		if view:
			img.blit_rect(view,Rect2i(cx-w,0,2*w+1,90),Vector2i(cx-w,17))
		else:
			_landscape(cx,w,21,f)
		if tropical:
			# 木构敞廊，避免把寺庙石窗移进住处。
			for k in range(-w,w+1,9):
				block(cx+k,86,3,15,"553b2d")
				block(cx+k,86,1,14,"a77d4d")
			block(cx-w,83,2*w+1,4,"64432d")
			block(cx-w,83,2*w+1,1,"ad8559")
			for s in [-1,1]:
				ray(cx+(w-2)*s,47,-s*18,-18,WOOD,4)
		elif paper:
			for j in range(22,37 if cx==195 else 47,3):
				block(cx-w,j,w*2,2,"a48859")
			for i in [-w+3,0,w-3]:
				block(cx+i,19,1,18 if cx==195 else 28,"594332")
			for i in range(-w,w,14):
				block(cx+i,78,3,26,"473326")
			block(cx-w,78,w*2,4,WOOD)
			block(cx-w,78,w*2,1,"bc9263")
		elif f=="sillan":
			for i in range(13):
				var r := w-i
				for s:int in [-1,1]:
					block(cx+s*w-(i if s==1 else 0),29+i,i+1,1,trim)
					block(cx+s*r,29+i,2,1,GOLD)
					block(cx+s*w-(i if s==1 else 0),103-i,i+1,1,trim)
					block(cx+s*r,103-i,2,1,GOLD)
			for c in [cx-w+6,cx+w-6]:
				block(c,20,2,80,"453227")
		elif f=="han":
			for s in [-1,1]:
				for i in range(0,11,5):
					block(cx+(w-i)*s,22,2,77,"542d25")
			for y in [30,35,87,93]:
				block(cx-w,y,2*w,2,"59332a")
		else:
			for x in range(cx-w,cx+w+1,13):
				block(x,24,2,74,"472c24")
				if f=="bohai":
					ray(x,38,12,14,"4d3f34",2)
					ray(x,52,12,-14,"4d3f34",2)
			for y in [42,50,83,90]:
				block(cx-w,y,2*w,2,"443128")
		block(cx-w-2,99,2*w+5,7,"35261e")
		block(cx-w-2,99,2*w+5,2,"896042")
	for x in [82,253]:
		block(x,26,55,81,DARK)
		for j in range(5):
			var left:int=x+2+j*10
			block(left,28,9,74,["827156","988363","b09a75"][j%3] if paper else dye)
			block(left,28,2,74,"795039" if not paper else "625545")
		if paper:
			ray(x+4,75,35,-28,WOOD,3)
			for i in range(0,32,3):
				block(x+12+i,62-i/2,8,6,"52624a")
		else:
			_star(x+26,47,"b39b70")
			_diamond(x+26,47,12,GOLD)
	block(0,0,390,24,DARK)
	if stone:
		for x in range(0,390,11):
			block(x,99,10,7,"706956")
			block(x,99,10,1,"a19275")
	for y in [2,13]:
		block(0,y,390,8,trim)
		block(0,y,390,1,"987b53")
	for x in range(10,390,21):
		_star(x,11,"97825d")
	for x:int in [6,74,147,243,316,384]:
		_pillar(x,pillar,9 if tropical else 7,stone)
		for i in range(2 if tropical else 4):
			var w := (13 if tropical else 23)-i*4
			var y := 18+i*4
			block(x-w,y,2*w+1,5,DARK)
			block(x-w+1,y,2*w-1,3,pillar if i%2 else trim)
			for s:int in [-1,1]:
				block(x+(w-3)*s-1,y,3,2,GOLD)
	for x in [40,350]:
		if not tropical:
			_lamp(x,26 if paper else 30,true)


func _arcades(f:String,stone:bool) -> void:
	var hue: String = DYES[f]
	var tile := f=="persian"
	img.fill(Color("453931"))
	for y in range(0,112,7):
		for x in range(-7 if y%2 else 0,390,14):
			block(x,y,13,6,"755f4b" if (x+y)%3 else "846b52")
	for x in range(0,390,14):
		for y in range(12,94,14):
			if tile or y in [12,26]:
				_star(x,y,hue)
	for cx:int in [39,111,195,279,351]:
		var w := 34 if cx==195 else 23
		_landscape(cx,w,20,f)
		for i in range(-w,w+1):
			var u := absf(float(i)/w)
			var y := 24+roundi(36*(1-sqrt(maxf(0,1-u*u))))
			if tile:
				y = 18+roundi(16*u+20*u*u)
			elif f=="tabari":
				y = 34 + roundi(15*u*u)
			block(cx+i,12,1,y-12,hue)
			block(cx+i,y-8,1,7,"997b58" if i%6 else "584231")
			block(cx+i,y-6,1,1,"c9af7b")
			block(cx+i,y-2,1,4,DARK)
			if cx!=195 and i%6==0:
				block(cx+i,y,1,98-y,WOOD)
		if cx!=195:
			for y in range(63,99,8):
				block(cx-w,y,w*2,1,WOOD)
		block(cx-w,99,w*2,10,hue)
	for x:int in [6,75,149,241,315,384]:
		_pillar(x,"7d6550" if f!="tabari" else WOOD,7,stone or f!="tabari")
	if stone:
		for x in range(0,390,16):
			block(x,96,15,11,"756b5f")
			block(x,96,15,1,GOLD)
	for y in [0,11]:
		block(0,y,390,4,"48362b")
		block(0,y,390,1,GOLD)
	for x in range(6,390,10):
		_diamond(x,7,4,"ac905d")
	for x in [39,351,195]:
		_lamp(x,45 if x!=195 else 42,false)


func _felt(f:String, stone:bool) -> void:
	var hue:String = DYES[f]
	var logs := f in ["yenisei","shiwei_folk"]
	img.fill(Color("352b26"))
	for y in range(21,112,8):
		block(0,y,390,7 if logs or stone else 8,"6d5641" if logs else "857861")
		if logs:
			block(0,y+1,390,1,"81694e")
	for i in range(-40,390,17 if f=="qarluq" else 25):
		ray(i,109,48,-61,"4f3b2e",2)
		ray(i+48,109,-48,-61,"59402d",2)
	var w := 27 if logs else 39
	_landscape(195,w,34,f)
	for i in range(-w,w):
		var y:= 40+i*i/90
		block(195+i,0,1,y,hue)
		block(195+i,y,1,3,DARK)
		block(195+i,y-3,1,1,GOLD)
	for j in range(48):
		var gap := maxi(0,53-j)
		block(0,j,195-gap,1,"6d5947" if logs else "988567")
		block(195+gap,j,195-gap,1,"544637" if logs else "786950")
	for x in range(-100,510,30):
		var anchor := 195+(x-195)/5
		ray(anchor,6,x-anchor,41,DARK,4)
		ray(anchor,7,x-anchor,41,"806044",2)
	for i in range(-61,62):
		var h := roundi(sqrt(maxf(0,1.0-i*i/3721.0))*9)
		block(195+i,0,1,h+8,DARK)
		block(195+i,0,1,h,"818986")
		block(195+i,h+2,1,3,GOLD)
		if i%11==0:
			block(195+i,0,2,h,WOOD)
	for x in [0,254]:
		block(x,44,136,10,hue)
		for i in range(5,135,10):
			_diamond(x+i,49,4,GOLD)
	for s:int in [-1,1]:
		var x:=195+s*(w+4)
		_pillar(x,WOOD,6,stone)
		var rack:=195+s*158
		if f in ["oghuz","shiwei_folk","qarluq"]:
			cloth(rack,53,37,49,hue)
			if f=="qarluq":
				_star(rack,76,"b99e73")
		else:
			for i in range(-15,16):
				var j:=int(sqrt(225-i*i))
				block(rack-j-1,76+i,2*j+3,1,DARK)
				block(rack-j,76+i,2*j+1,1,hue)
			_diamond(rack,76,11,GOLD)
			_star(rack,76,"b6a074")
		for i in range(-15,16):
			var y := 19+i*i/12 if logs else 29+i*i/22
			block(x+i,y,1,5,hue)
			block(x+i,y,1,1,GOLD)
	if stone:
		for x in range(0,390,12):
			block(x,101,11,5,"695f50")
	if logs:
		for x in [6,383]:
			_pillar(x,WOOD,5,stone)
	for x in [109,281]:
		cloth(x,32,44,63,hue)


func _furnish(f:String,rank:int,display:Array,grandeur:int,patron:String,year:int) -> void:
	var hue:String = DYES[f]
	var seat:String = DYES.get(patron, hue)
	_paving(hue,f in WEST or f=="khmer",f!="yamato")
	if "cloth" in display or grandeur>=25:
		for x in [109,281]:
			cloth(x,14,39,60,seat)
	if grandeur>=55:
		for x in [18,372]:
			cloth(x,18,19,49,seat)
	# 坐席露在人物两旁。书册与陶器在姓名框外。
	for x in [109,281]:
		var ornate: bool = x==109 and (rank>0 or "chair" in display)
		block(x-34,64,68,61,"362820")
		block(x-31,66,62,54,seat)
		for k in range(68,116,5):
			block(x-29,k,58,1,Color(seat).darkened(0.10).to_html(false))
		for j in [-28,28]:
			block(x+j,68,1,52,GOLD)
		_diamond(x,88,17,"9f8057")
		_star(x,88,GOLD)
		for s:int in [-1,1]:
			var upright:int=x+s*34
			post(upright-3,54,7,78)
			if ornate:
				_star(upright,49,GOLD)
				_diamond(upright,49,8,GOLD)
		if ornate:
			block(x-33,57,66,5,WOOD)
			block(x-30,58,60,2,GOLD)
	for x:int in [38,352]:
		block(x-24,115,48,7,DARK)
		block(x-24,115,48,2,"94714c")
		for s:int in [-1,1]:
			block(x+s*19-2,121,6,13,"302521")
		var ware := Ware.piece(f,year)
		if x==38 and ware!="":
			Ware.put(self,x,114,ware)
		elif x==352 and "book" in display and f in ["han","yamato","sillan"]:
			for j in 2:
				var l:=x-13+j*4
				var t:=109-j*6
				block(l,t,25,6,"a98e69")
				block(l,t,25,2,"d0b991")
				block(l+12,t,3,6,"8b4935")
				block(l-2,t+1,5,4,"d8be88")
				block(l,t+2,2,2,"705338")
		elif x==352 and "book" in display and f=="khmer":
			for j in 4:
				block(x-17,103+3*j,34,3,"533d28")
				block(x-17,103+3*j,34,2,"bea56f")
			for k in [-12,11]:
				block(x+k,102,2,13,"873e32")
		elif x==352 and "book" in display:
			block(x-13,103,26,12,"392b21")
			block(x-12,103,24,10,"b6a079")
			block(x,103,2,10,"705b46")
			for j in [105,108,111]:
				block(x-10,j,7,1,WOOD)
		else:
			for j in 16:
				var r:= 4 if j<6 else 5+int(sin((j-6)*0.35)*3)
				block(x-r,99+j,r*2+1,1,"3f3830")
				block(x-r+1,99+j,r+1,1,"658076" if f in EAST else "87583e")
				block(x-r+2,99+j,2,1,"ab9878")
			block(x-5,98,11,2,GOLD)
	if f in PLAIN:
		for s:int in [-1,1]:
			ray(195,79,s*25,48,DARK,2)
		for i in range(7):
			block(191,82+i*3,8,1,DARK)
	# 与界面火星同一位置。炭盆不挡两边肖像。
	for i in 7:
		flame(178+i*6,118,8+rng.randi_range(1,8))
	light(195,113,41,Color("ce8248"))
	for i in 11:
		var w:=24-i
		block(195-w,118+i,2*w,1,DARK)
		block(197-w,118+i,2*w-5,1,"72543a" if i%5 else GOLD)
	for x in [182,204]:
		block(x,129,4,5,DARK)
	block(175,133,40,2,"332920")


func _insular(f:String,stone:bool) -> void:
	if f not in DYES:
		return
	var dye:String = DYES[f]
	for s:int in [-1,1]:
		var x:=195+s*158
		if f in ["norse","norse_gael"]:
			ray(195,3,s*121,41,DARK,7)
			ray(195,4,s*121,41,"895f41",3)
			ray(x,40,s*23,33,DARK,3)
			ray(x+23*s,40,-s*23,33,WOOD,3)
			if f=="norse_gael":
				_star(x,28,"a6895c")
		elif f in ["cornish","cumbric","pictish"]:
			_pillar(x-s*23,"675f52",5,true)
			if f=="pictish":
				cloth(x+s*4,29,23,58,dye)
			else:
				var size:=14 if f=="cornish" else 10
				for i in range(-size,size+1):
					var y:=36+i*i/15
					block(x+i,y,1,57-y,"373431")
					if i%5:
						block(x+i,y+3,1,57-y,"888c81")
		else:
			var t:=0 if f=="anglo_saxon" else (16 if f=="welsh" else 28)
			ray(195,0,46*s,22+t/2,DARK,7)
			ray(195,0,46*s,22+t/2,WOOD,4)
			for i in range(8,45,12):
				_diamond(195+s*i,4+(22+t/2)*i/46,3,GOLD)
			if f=="gaelic":
				_star(x,32,GOLD)
	if stone:
		block(0,24,390,1,"5e5346")
