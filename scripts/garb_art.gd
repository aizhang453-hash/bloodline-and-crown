extends RefCounted
## 胸像衣饰。色组是本作的像素画设定，衣式随当地文化变，染色和缀饰由人物自身决定。
## 本层只在准备立绘时绘制一次，表情、胡须、佩戴的冠帽仍由肖像层负责。
const Armor := preload("res://scripts/armor_art.gd")
const FABRICS := {
	"anglo_saxon":["75493f","455467","a68b59"],
	"norse":["405f71","64473b","a98e68"],
	"norse_gael":["3e5f56","674a4f","b69872"],
	"gaelic":["455d46","854f3e","c0a870"],
	"pictish":["594561","445867","b7aba1"],
	"welsh":["723e39","506343","baa673"],
	"cornish":["325b5d","735438","b9b6a5"],
	"cumbric":["545f41","794c3d","c6a676"],
	"danelaw":["4c5c6b","7d4c3c","aa8d62"],
	"persian":["535278","355f60","c1a36e"],
	"arabic":["45454b","5f6e55","b99c66"],
	"tabari":["35535c","734843","ba9d79"],
	"oghuz":["69403d","3e5a68","b89461"],
	"qarluq":["305659","754741","baa078"],
	"kimek_folk":["465b63","644f3d","b7a48b"],
	"yenisei":["80473a","514347","ae8e66"],
	"shiwei_folk":["434f51","775944","b5a18a"],
	"han":["773e3c","56516b","c3a564"],
	"yamato":["554564","385f59","ba9d7c"],
	"sillan":["774557","455776","bf9d69"],
	"dali":["374f67","47645e","c4b89f"],
	"khmer":["7b473d","754f62","c4a05e"],
	"bohai":["42516a","674343","b49263"]
}
const DYES := ["964e41","495b7b","5f7453","856346","75495e","9a7c4e","3a7070","777369"]
const INK := Color("332932")
const IVORY := Color("d4ccba")
const FUR := Color("a59276")
const JADE := Color("75a096")


static func apply(p) -> void:
	var art := Garment.new()
	art.draw(p)


class Garment:
	var img: Image
	var main: Color
	var coat: Color
	var trim: Color
	var stone: Color
	var folk: String
	var garb: int
	var year: int
	var rich: bool
	var royal: bool
	var young: bool
	var female: bool
	var phase: int
	var width: int

	func draw(p) -> void:
		img = p.img
		folk = p.folk if FABRICS.has(p.folk) else p.culture
		var fabric: Array = FABRICS.get(folk, FABRICS.anglo_saxon)
		young = p.age < 16
		female = p.female
		rich = p.rank != ""
		royal = p.rank == "king"
		year = p.year
		garb = clampi(p.garb, 0, 2)
		phase = posmod(int(p.seed), 13)
		var dye := Color(DYES[posmod(int(p.dna.cloth), DYES.size())])
		var other := Color(DYES[(phase + int(p.dna.cloth) + 2) % DYES.size()])
		main = Color(fabric[0]).lerp(dye, 0.41 if rich else 0.60)
		coat = Color(fabric[1]).lerp(other, 0.35)
		trim = Color(fabric[2]) if royal else Color(fabric[2]).lerp(IVORY, 0.32)
		stone = [JADE, Color("a56354"), Color("667c9a"), Color("a17856")][phase % 4]
		if folk=="han" and year>=1368 and rich and not young and not p.armed and not female:
			main = Color("ae8540") if royal else Color("783d36").lerp(dye,0.3)
			coat = main.darkened(0.13)
		if not rich:
			trim = IVORY.lerp(main, 0.42)
			coat = coat.lerp(main, 0.32)
		if female:
			main = main.lerp(Color("b58285"), 0.18)
			coat = coat.lightened(0.07)
		if p.age > 55:
			main = main.lerp(Color("665c50"), 0.18)
		if young:
			main = main.lightened(0.12)
		width = (2 if young else (5 if royal else (4 if rich else 3))) + garb
		if p.armed and not young:
			Armor.new(p).cuirass(self)
			return
		_base()
		match folk:
			"persian","arabic","tabari":
				_west_asia()
			"oghuz","qarluq","kimek_folk","yenisei","shiwei_folk":
				_steppe()
			"han","yamato","sillan","dali","khmer","bohai":
				_east()
			_:
				_isles()
		if young:
			# 幼年用系绳，弱化成人的大片金属装饰。
			_tie(59, 117, trim)
		elif rich and garb > 0:
			# 越晚期的礼服越多层，衣襟下露出袍领。统治者另外佩局部织金章。
			for s: int in [-1,1]:
				var x := 60 + 16*s
				_band(x,104,x+s*(7+garb),107+garb,garb+2,coat,true)
				if royal and garb==2:
					_flower(60+s*31,125,trim)
					_flower(60+s*36,132,trim)
		elif not rich and garb==2:
			_round(3,4,main.lightened(0.15))
		if not young:
			_local_finish()

	## 底衣保留颈部，儿童肩宽收窄。背光一边加深，袖缝与衣褶随姿态偏移。
	func _base() -> void:
		var span := 28 if young else (35 if female else 38)
		var lit := main.lightened(0.11)
		var shade := main.darkened(0.24)
		var deep := main.darkened(0.41)
		var slope := phase % 3 - 1
		for y in range(104,140):
			var dy := y - 104
			var half := 19 + roundi(span * pow((dy + 1) / 36.0, 0.56))
			var nx := 60 - half
			_span(nx, 60 + half, y, main)
			_span(nx, nx + half / 3, y, lit)
			_span(60 + half / 3, 60 + half, y, shade)
			_span(60 + half * 4 / 5, 60 + half, y, deep)
			if dy < 8:
				_span(45, 74, y, shade)
			for side in [-1,1]:
				var fold: int = 60 + side * (15 + dy / 4) + dy * slope / 8
				_span(fold - 2, fold - 2, y, lit if side < 0 else main)
				_span(fold - 1, fold + dy / 15, y, deep if side > 0 else shade)
				if dy > 6:
					var seam: int = 60 + side * (28 + dy / 3)
					_span(seam, seam+1, y, deep)
					_dot(seam-1, y, main if side > 0 else lit)
			if dy > 12:
				_dot(54 + dy / 5, y, lit)
				_span(55 + dy / 5, 56 + dy / 5, y, shade)
		if rich and not young:
			for side in [-1,1]:
				for j in range(1 + garb):
					var x: int = 60 + side * (29 + j * 7)
					_flower(x, 122 + (phase % 3) + j * 6, main.lerp(trim, 0.4 if royal else 0.21))

	func _span(x0: int, x1: int, y: int, color: Color) -> void:
		img.fill_rect(Rect2i(x0, y, x1 - x0 + 1, 1), color)

	func _dot(x: int, y: int, color: Color) -> void:
		if x >= 0 and x < 120 and y >= 99 and y < 140 and img.get_pixel(x, y).a > 0.5:
			img.set_pixel(x, y, color)

	## 摆放斜襟、缘边与织带。上下边分别绘出压线和阴影。
	func _band(x0: int, y0: int, x1: int, y1: int, n: int, fabric: Color, stitched := false) -> void:
		var tall := absi(y1-y0) >= absi(x1-x0)
		var length := maxi(absi(y1-y0), absi(x1-x0))
		var shade := fabric.darkened(0.43)
		var gleam := fabric.lightened(0.15)
		var thread := trim if rich else fabric.lightened(0.3)
		for i in range(length + 1):
			var x := x0 + roundi((x1-x0) * i / float(maxi(length, 1)))
			var y := y0 + roundi((y1-y0) * i / float(maxi(length, 1)))
			for d in range(-1,n + 1):
				var c := fabric
				if d < 0:
					c = gleam
				elif d >= n - 1:
					c = shade
				elif stitched and (d == 0 or (d == n-3 and (i + phase) % 5 < 3)):
					c = thread
				_dot(x + (d if tall else 0), y + (0 if tall else d), c)

	## 罩袍、肩披和轻纱可搭在一侧或两侧。外缘跟随人物身形。
	func _cloak(side: int, spread: int, striped := false) -> void:
		var base := coat if side < 0 else coat.darkened(0.09)
		var shade := base.darkened(0.34)
		var light := base.lightened(0.16)
		for y in range(104,140):
			var dy := y - 104
			var start := 13 + dy * spread / 34
			for i in range(start, 59):
				var x := 60 + side * i
				if img.get_pixel(x,y).a < 0.5:
					break
				var fold := i - start - dy / 6
				var c := base
				if i == start or fold in [5,6,13,14,15]:
					c = shade
				elif fold in [3,12]:
					c = light
				elif striped and ((i + dy / 2) % 11 < 2 or dy % 10 < 2):
					c = base.lerp(trim, 0.27)
				if rich and (i == start + 1 or (i == start + 3 and dy % 5 < 2)):
					c = trim.darkened(0.12 if side < 0 else 0.3)
				if garb == 2 and i >= start + 7 and (i - start) % 12 == 7 and dy % 8 < 2:
					c = light
				img.set_pixel(x, y, c)

	func _round(depth: int, n: int, dye: Color) -> void:
		for x in range(44,77):
			var a := absi(x-60)
			var top := 104 + roundi(depth * (1.0 - a*a / 256.0))
			for i in range(n + 2):
				var c := dye
				if i == 0:
					c = IVORY if a < 13 else dye.lightened(0.15)
				elif i == n + 1:
					c = dye.darkened(0.48)
				elif i == n and rich:
					c = trim
				elif i == n / 2 and garb > 0 and x % 4 == 0:
					c = dye.lightened(0.33)
				_dot(x, top + i, c)

	func _cross(side: int, angle: int, dye: Color) -> void:
		var depth := 119 + garb + (2 if female else 0)
		_band(60 + 13 * side,104,60,depth,width + 1,dye.darkened(0.20),rich)
		_band(60 - 14 * side,104,60 + angle * side,140, width + 2,dye,true)
		_band(60 - 15 * side,104,60 + (angle-2) * side,139,2,IVORY)

	func _ruff() -> void:
		for x in range(16,105):
			var d := absi(x-60)
			var top := 114 - mini(d,18) / 2 + maxi(0,d-18) / 2
			for i in range(6 + garb + (x*7 + phase) % 3):
				var c := FUR.darkened(0.1 * ((i + x * 5 + phase) % 4) + (0.1 if x>60 else 0.0))
				_dot(x,top + i, c.darkened(0.35) if i > 5 else c)

	func _clasp(x: int, y: int, r: int, ring := false) -> void:
		var tone := trim if rich else Color("92795e")
		for j in range(-r-1,r+2):
			for i in range(-r-1,r+2):
				var d := i*i + j*j
				if d > (r+1)*(r+1):
					continue
				if ring and (d < (r-1)*(r-1) or (j > 0 and absi(i)<2)):
					continue
				var c := tone.lightened(0.22) if i+j < 0 else tone.darkened(0.22)
				if d > r*r:
					c = INK
				elif d <= (r-2)*(r-2) and r > 2 and rich:
					c = stone.lightened(0.3) if i+j < -1 else stone.darkened(0.2)
				_dot(x+i, y+j, c)
		if ring:
			_band(x+3,y-4,x-3,y+6,1,tone)

	func _tie(x: int, y: int, color: Color) -> void:
		for side in [-1,1]:
			_band(x,y,x + 5*side,y-2,2,color)
			_band(x,y,x + 3*side,y+6,2,color.darkened(0.15))
		_clasp(x,y,1)

	func _flower(x: int, y: int, c: Color) -> void:
		for side in [-1,1]:
			for n in [1,2]:
				_dot(x+side*n,y,c)
				_dot(x,y+side*n,c)
		_dot(x,y,c.lightened(0.25))

	func _chain(radius: int, y: int, bead: Color) -> void:
		for d in range(-radius, radius + 1):
			var b := y - d*d / (radius * 3)
			_dot(60+d,b+1,bead.darkened(0.5))
			_dot(60+d,b,bead if d%4 != 0 else IVORY)

	## 以现存衣物、墓葬及雕像为轮廓参照。色阶与分期见《考证衣冠》。
	func _oval_pin(x: int) -> void:
		var bronze := Color("b28b55") if rich else Color("95735b")
		for j in range(-7,8):
			for i in range(-5,6):
				var r := i*i*2+j*j
				if r>51:
					continue
				var c := bronze.lightened(0.17) if i+j < -1 else bronze.darkened(0.18)
				if r>38 or absi(i)*2+absi(j)==5:
					c = INK
				elif i==0 or absi(j)==3 or r>29:
					c = bronze.lightened(0.42 if i <= 0 else 0.12)
				_dot(x+i,122+j,c)

	func _strap_dress() -> void:
		for s: int in [-1,1]:
			_band(57+s*18,105,57+s*14,128,6,main.darkened(0.25),rich)
		_band(41,123,79,123,4,coat,true)
		_chain(15,131,trim)
		for j in range(-12,13,3):
			var c := stone if j%2 else Color("977047")
			var b := 131-j*j/45
			_dot(60+j,b,c.lightened(0.27))
			_dot(60+j,b+1,c)
			_dot(61+j,b,c)
		for x: int in [45,75]:
			_oval_pin(x)

	func _silver_disc() -> void:
		var silver := Color("bab7a8")
		for j in range(-7,8):
			for i in range(-7,8):
				var d := i*i+j*j
				if d>49:
					continue
				var tone := silver.lightened(0.29) if i+j<0 else silver.darkened(0.16)
				if d>=43 or d in [16,17,18,20] or (d<16 and absi(i)==absi(j)):
					tone = INK
				elif d>21 and (i==0 or j==0 or absi(i)==absi(j)):
					tone = silver.darkened(0.54)
				_dot(80+i,116+j,tone)

	func _stole() -> void:
		for s: int in [-1,1]:
			var cloth := coat.lightened(0.1) if s<0 else coat.darkened(0.13)
			for y in range(105,140):
				var t := y-105
				var x := 60+s*(19+t*3/4-t*t/85)
				for i in range(-6,7):
					var c := cloth
					if i in [-6,6,3]:
						c = cloth.darkened(0.44)
					elif i in [-5,2]:
						c = cloth.lightened(0.21)
					# 莫高窟第十二窟的网状帔，以底衣透色、两向细线表现。
					if absi(i)<5 and i not in [2,3]:
						var mesh := posmod(t+i,6)==0 or posmod(t-i,6)==0
						c = cloth.lerp(IVORY,0.42) if mesh else cloth.lerp(img.get_pixel(x+i,y),0.54)
					_dot(x+i,y,c)

	func _tiraz() -> void:
		var ground := Color("b7a185") if folk=="arabic" else coat.lightened(0.29)
		var thread := Color("455746") if folk=="arabic" else trim
		for s: int in [-1,1]:
			for i in range(18):
				var x := 60+s*(28+i)
				var y := 122+i/3
				for j in range(9):
					var c := ground
					if j in [0,8]:
						c = thread.darkened(0.5)
					elif j in [1,7]:
						c = thread
					elif j in [3,4,5] and posmod(i-2*j,6)<3:
						c = thread.darkened(0.27)
					_dot(x,y+j,c)

	func _silk_border() -> void:
		var s := 1 if folk == "oghuz" else -1
		for y in range(105,140):
			var x := 60+s*(y-116)
			for i in range(-5,6):
				var c := Color("594033")
				if absi(i)==5:
					c=INK
				elif absi(i)==4:
					c=trim.darkened(0.26)
				_dot(x+i,y,c)
		for y: int in [111,121,131]:
			var x := 60+s*(y-116)
			for pt: Vector2i in [Vector2i(-2,-2),Vector2i(0,-3),Vector2i(2,-2),Vector2i(3,0),Vector2i(2,2),Vector2i(0,3),Vector2i(-2,2),Vector2i(-3,0)]:
				_dot(x+pt.x,y+pt.y,trim)
			_flower(x,y,Color("ad6451"))

	func _isles() -> void:
		var side := -1 if (phase % 2 == 1) != female else 1
		if rich and garb >= 1 and not young and folk in ["anglo_saxon","welsh","cumbric","danelaw"]:
			_cloak(-1,9)
			_cloak(1,9)
			_ruff()
			_chain(21,126,trim)
			_clasp(60,126,4 if royal else 3)
			if garb == 2:
				_chain(23,133,trim)
			_band(57,130,57,139,width,coat,true)
			return
		match folk:
			"anglo_saxon":
				_cloak(1,14)
				_round(8,width,main.darkened(0.3))
				_band(58,114,58,130,width,coat,true)
				if year<1050 and rich and not young:
					_silver_disc()
				else:
					_clasp(79,114,5 if royal else 3)
			"gaelic","norse_gael":
				_cloak(side, -6 if folk=="gaelic" else 7, true)
				_round(7,width,main.darkened(0.21))
				if folk=="gaelic" or not female or year>=1050 or young:
					_clasp(60 + side*16,116,5,true)
				if folk=="norse_gael":
					if female and year<1050 and not young:
						_strap_dress()
					else:
						_chain(19,126,trim)
			"norse","danelaw":
				_cloak(-1,10)
				_round(9,width,coat)
				if female and year<1050 and not young:
					_strap_dress()
				elif female:
					_chain(15,129,trim)
					_chain(15,133,stone)
					for dx in [-15,15]:
						_clasp(60+dx,123,4)
				else:
					_band(78,106,53,139,width+1,Color("594235"),true)
					_clasp(42,114,4,true)
			"pictish":
				_cloak(1, -12, true)
				_cloak(-1, 15)
				_band(47,106,63,126,width,coat,true)
				_clasp(69,120,5,true)
			"cornish":
				_round(9,width,coat)
				_band(27,114,92,129,width,coat,true)
				_clasp(78,125,3,true)
			"cumbric":
				_cloak(-1,5,true)
				_cloak(1,15)
				_round(6,width,main)
				_tie(58,119,trim)
			_:
				_cloak(-1,18)
				_cloak(1,18)
				_round(12,width,coat)
				_clasp(60,120,4)
		if female and folk != "norse" or garb >= 1:
			_chain(14,128,trim)
		if garb == 2:
			_clasp(60,130,3)

	func _west_asia() -> void:
		match folk:
			"arabic":
				_cloak(1, 2)
				_cloak(-1, 2)
				_round(4,width,IVORY.darkened(0.22))
				_band(59,109,59,140,3,main.darkened(0.35),true)
				for i in range(3 + garb):
					_clasp(60,115 + i*6,1)
				if year>=1100:
					for x in [25,95]:
						_band(x-8,120,x+8,115,3+garb,trim.darkened(0.20),rich)
			"persian":
				_cloak(-1, 8)
				_cloak(1, 8)
				_cross(1,21,coat)
				for dx in [-1,1]:
					for y in [119,132]:
						_clasp(60+dx*31,y,4 if rich else 2)
			_:
				_cloak(-1, -6,true)
				_cross(-1,17,coat)
				_band(72,112,93,139,width,main.darkened(0.23),true)
				_clasp(76,118,3)
		if female:
			_chain(17,125,trim)
			_clasp(60,127,3)
		if garb >= 1:
			_band(14,127,32,125,3,trim if rich else coat)
			_band(88,125,106,127,3,trim if rich else coat)

		if rich and not young and not female and year<1100 and (folk=="arabic" or (folk=="persian" and year>=900)):
			_tiraz()

	func _steppe() -> void:
		match folk:
			"oghuz":
				_cross(1, 21, coat)
				_band(78,109,88,140,4,coat,true)
			"qarluq":
				_cloak(-1,16)
				_cross(-1,23,coat)
				_band(56,121,91,111,3,trim)
			"kimek_folk":
				_cloak(1,5)
				_cloak(-1,5)
				_ruff()
				_band(59,119,59,139,width,coat,true)
			"yenisei":
				_round(4,width,coat)
				_band(72,106,52,139,width + 3,coat,true)
				_band(33,112,54,140,5,Color("6d513c"),true)
			_:
				_cloak(1,-1)
				_cross(1,12,FUR.darkened(0.25))
				_clasp(78,118,4)
		if year<975 and rich and not young and folk in ["oghuz","qarluq"]:
			_silk_border()
		for i in range(2 + garb):
			var x := 63 + i*4 if folk == "oghuz" else (53-i*4 if folk == "qarluq" else 60)
			_band(x-4,120+i*5,x+3,120+i*5,2,trim)
			_clasp(x+3,120+i*5,1)
		if female:
			_chain(20,133,stone)
		if garb == 2:
			_band(44,103,74,103,3,coat,true)

	func _east() -> void:
		match folk:
			"han":
				if female or (garb == 2 and year < 1368) or not rich:
					_cross(1,19,coat)
					if female and rich and not young and year<907:
						_stole()
					elif female:
						_band(22,132,99,132,width+2,coat,true)
				else:
					_round(8,width,coat)
					_band(70,110,89,116,2,main.darkened(0.3))
					_clasp(77,112,1)
			"yamato":
				if not rich:
					_cross(1,15,coat.lightened(0.19))
					return
				if female:
					var layers := 2 if year<950 or not rich else 3
					for i in range(layers):
						_band(46-i*4,104,68-i*5,139,4,[IVORY,stone,coat][i],true)
						_band(74+i*4,104,61+i*3,124+i*4,4,[IVORY,stone,coat][i],true)
				else:
					_round(5,width+2,Color("393738"))
					_band(48,104,71,104,2,IVORY)
					_band(73,108,87,116,2,coat,true)
			"sillan":
				_cross(1,15,coat)
				_band(70,110,70,135,width,coat,true)
				_tie(71,118,trim)
			"dali":
				if not rich:
					_cross(1,17,Color("395372"))
					return
				_cloak(-1,7)
				_cloak(1,7)
				_round(11,width,IVORY.darkened(0.2))
				_chain(19,127,trim)
				_chain(19,131,trim)
				_clasp(60,131,4 if rich else 2)
			"khmer":
				_band(29,109,80,139,10+garb,coat,true)
				if not rich:
					_tie(47,119,IVORY.darkened(0.22))
					return
				_round(6,width,trim.darkened(0.23))
				_chain(22,120,trim)
				if rich:
					_chain(24,126,trim)
					for dx in [-12,-6,0,6,12]:
						_clasp(60+dx,127-dx*dx/72,2)
			"bohai":
				_cloak(-1,17)
				_round(5,width,coat)
				_band(65,112,80,139,width,coat,true)
				_clasp(71,121,2)
		if rich and not young and garb >= 1:
			for dx in [-1,1]:
				_flower(60+dx*21,130,trim)
		if garb == 2 and royal and folk != "khmer":
			_band(48,134,72,134,4,coat,true)


	## 贴近领口和肩头的小件在最后落笔，避免被外披盖住。
	func _local_finish() -> void:
		if folk in ["gaelic","pictish","norse_gael"] and year<1100:
			if folk=="pictish" and rich:
				_terminals(69,120)
			elif folk=="norse_gael" and not female:
				_ring_pin(60+(-16 if phase%2 else 16),116)
			elif not rich and folk=="gaelic":
				_ring_pin(60+(-16 if (phase%2==1)!=female else 16),116)
		if not rich and not female and folk in ["norse","norse_gael","anglo_saxon","welsh","cumbric","cornish","pictish","danelaw","gaelic"] and year>=1350:
			_hood()
		if folk=="dali":
			_indigo()
		if folk=="tabari" and not rich:
			# 两片斜门襟，领口折回露出麻布里子。
			_band(44,106,57,119,6,IVORY.darkened(0.14))
			_band(75,105,45,137,6,coat,true)
			_tie(48,132,trim)
		if folk in ["kimek_folk","yenisei","shiwei_folk","qarluq","oghuz"] and not rich:
			var s:= -1 if folk in ["qarluq","yenisei"] else 1
			for j in range(3):
				var x:=60+s*(5+j*6)
				var y:=115+j*8
				_band(x-5,y+1,x+6,y,2,Color("6c442b"))
				_clasp(x+4*s,y,1)
		if folk in ["persian","qarluq","shiwei_folk","oghuz","kimek_folk","yenisei","tabari"] and rich and year>=1300:
			_brocade()
		if folk=="sillan" and not rich:
			_band(45,104,73,133,3,IVORY.darkened(0.07))
			_tie(74,130,coat)
		if folk=="bohai" and not rich:
			_round(8,3,coat.darkened(0.18))
			_band(74,109,87,137,4,coat)
		if folk=="han" and female and year>=1050 and year<1279:
			for s:int in [-1,1]:
				_band(60+s*15,104,60+s*10,139,6,coat,rich)


	func _terminals(x:int,y:int) -> void:
		var gilt:=Color("ceb378")
		_clasp(x,y,8,true)
		for s:int in [-1,1]:
			for j in 7:
				var at:=x+s*5
				_band(at-j/2,y+4+j,at+j/2,y+4+j,1,gilt)
			_flower(x+s*5,y+9,IVORY)
		_band(x+6,y-7,x-1,y+12,2,gilt)


	func _ring_pin(x:int,y:int) -> void:
		_band(x-4,y,x+6,y+16,3,coat)
		_band(x,y,x+6,y+16,2,Color("ce975e"))
		for i in range(-5,6):
			for j in range(-5,6):
				var d:=i*i+j*j
				if d<26:
					_dot(x+i,y+j,coat if d<10 else (INK if d>20 else Color("c08652").lightened(0.24 if j<0 else 0.0)))


	func _hood() -> void:
		for x in range(10,111):
			var a:=absi(60-x)
			var depth:=19+mini(7,a/3)-maxi(0,a-19)/2
			for j in range(-3,depth):
				var shade:=coat.lightened(0.09) if x<56 else coat.darkened(0.12)
				var fold:=posmod(2*a-j,19)
				if fold<4: shade=shade.darkened(0.21)
				if j==depth-1 or j==-3: shade=INK
				if j==depth-2: shade=trim
				_dot(x,104+j,shade)


	func _indigo() -> void:
		for s:int in [-1,1]:
			var ink:=Color("364d74") if s<0 else Color("2e405f")
			_band(60+s*19,105,60+s*36,139,10,ink,true)
			for i in 4:
				var x:=60+s*(21+4*i)
				var y:=111+i*8
				for d:int in [-1,1]:
					_dot(x+d,y,IVORY)
					_dot(x,y+d,IVORY)
					_dot(x+2*d,y+2,IVORY.darkened(0.22))
					_dot(x+2*d,y-2,IVORY.darkened(0.22))


	func _brocade() -> void:
		for s:int in [-1,1]:
			for j in 3:
				var x:=60+s*(24+9*(j%2))
				var y:=116+j*10
				for i in range(-5,6):
					for k in range(-5,6):
						var d:=k*k+i*i
						if d<32 and (d>=21 or d<9 and (absi(i)==absi(k) or i==0)):
							_dot(x+i,y+k,trim.lightened(0.2) if royal else trim.darkened(0.13))
