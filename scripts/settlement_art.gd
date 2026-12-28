extends RefCounted
## 近景和领地页共用同一套小景。52 × 32 原生像素, 一个样式只做一张图。
## 按实际建成的建筑换景。沿海不等于有港口, 诺斯祭祀地也不画十字架。

const SIZE := Vector2i(52, 32)
const PAL := {
	"k": "242326", "b": "403833", "w": "645345", "o": "806c54", "a": "a28d6a",
	"s": "b9a983", "l": "c9bfa2", "v": "87554a", "r": "613f39", "f": "a47257",
	"d": "32363e", "m": "5e5d57", "u": "86857a", "n": "a7a496",
	"g": "33382f", "h": "505540", "i": "6d7352", "j": "8d8b64",
	"z": "253236", "y": "36494b", "x": "536969", "t": "7c8c81", "p": "a0a99b",
}
static var _textures := {}


static func style(c: Dictionary, day: int, culture: Cultures) -> String:
	var pagan := Rites.faith_of(c.rite) == "norse"
	var folk: String = c.folk
	var fields := false
	var quay := false
	var housing := false
	var ports := false
	var fort := int(c.get("fort_bonus", 0)) > 0
	var church := false
	var town := false
	for place in c.places:
		housing = housing or Land.has_district(place, "housing")
		for district in place.districts:
			if int(district.get("lv", 0)) >= 5:
				if district.id == "walls" and culture.knows(folk, "curtain"):
					return "citadel"
				if district.id == "port" and culture.knows(folk, "pilots"):
					quay = true
			if district.id == "village" and int(district.lv) >= 2:
				fields = true
		ports = ports or Land.has_district(place, "port")
		fort = fort or place.kind == "burh" or Land.has_district(place, "walls")
		church = church or place.kind == "abbey" or Land.has_district(place, "church")
		town = town or place.kind == "town" or Land.has_district(place, "market") or Land.has_district(place, "craft")
	if c.get("group","")=="东亚":
		return "temple_city" if folk=="khmer" else ("pagoda" if town or fort else "eaves")
	if c.get("group","")=="大草原":
		return "pasture"
	if c.get("group","")=="波斯":
		return "orient_port" if ports else ("orient_city" if town or fort else "orient_town")
	if ports:
		return "quay" if quay else "port"
	if fort and day >= 1066 * 365 and culture.knows(folk, "castle"):
		return "keep"
	if church and not pagan:
		return "minster" if culture.knows(folk, "cathedral") else "abbey"
	if town:
		return "borough" if housing and culture.knows(folk, "charter") else "town"
	if fort:
		return "burh"
	if fields and culture.knows(folk, "windmill") and c.terrain in ["plains", "farmland"]:
		return "mill"
	if pagan:
		return "hall"
	return {"forest":"wood", "farmland":"farm", "hills":"croft", "mountain":"croft",
			"wetland":"marsh"}.get(c.get("terrain",""), "stead")


static func texture(key: String) -> Texture2D:
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(paint(key))
	return _textures[key]


static func _line(img: Image, x: int, y: int, s: String) -> void:
	for i in s.length():
		if s[i] != ".":
			img.set_pixel(x + i, y, Color(PAL[s[i]]))


static func _block(img: Image, x: int, y: int, w: int, h: int, ink: String) -> void:
	img.fill_rect(Rect2i(x, y, w, h), Color(PAL[ink]))


static func _stamp(img: Image, x: int, y: int, rows: Array) -> void:
	for i in rows.size():
		_line(img, x, y + i, rows[i])


static func _tree(img: Image, x: int, y: int) -> void:
	_stamp(img, x, y, ["...g", "..gig", "..jhgg", ".gijhg", "..ihg", ".jihhgg", "gihhhgg", ".gighg", "..gbg", "...b"])


## 山墙朝左。茅顶的明暗跟随屋脊, 正面留出木柱和门洞。
static func _roof(img: Image, x: int, y: int, n: int, high: int, red := false) -> void:
	_block(img, x + high, y - high, n, 1, "k")
	for i in range(1, high + 1):
		var u := x + high - i
		var v := y - high + i
		_block(img, u, v, i * 2 + n, 1, "k")
		_block(img, u + 1, v, i * 2 - 1, 1, "w")
		_block(img, u + i, v, 1, 1, "o" if i < 4 else "b")
		_block(img, u + 1, v, 1, 1, "s")
		_block(img, u + i * 2 - 1, v, 1, 1, "a")
		var roof := u + i * 2 + 1
		_block(img, roof, v, n - 2, 1, ("v" if red else "a") if i < high - 1 else ("r" if red else "o"))
		for j in range((i * 5) % 4, n - 2, 5):
			_block(img, roof + j, v, 1, 1, ("r" if red else "o") if i % 2 == 0 else ("f" if red else "s"))
	_block(img, x, y + 1, n + high * 2, 1, "k")


static func _house(img: Image, x: int, y: int, n: int, high: int, red := false) -> void:
	var w := n + high * 2 - 2
	_block(img, x + 1, y - high, w, high + 1, "k")
	_block(img, x + 2, y - high, high * 2 - 2, high, "a")
	_block(img, x + high * 2, y - high, n - 2, high, "w")
	for j in range(x + high * 2, x + w, 4):
		_block(img, j, y - high, 1, high, "b")
		if j + 2 < x + w:
			_line(img, j + 1, y - high + 2, "ka")
	_block(img, x + high - 1, y - high + 2, 3, high - 1, "b")
	_block(img, x + high, y - high + 2, 2, high - 2, "k")
	_roof(img, x, y - high - 1, n, high, red)


static func _tower(img: Image, x: int, y: int, stone: bool) -> void:
	_block(img, x, y, 11, 14, "k")
	for i in range(1, 10):
		_block(img, x + i, y + 1, 1, 12, (("n" if i < 6 else "u") if i % 3 else "m") if stone else ("o" if i % 2 else "w"))
	for i in [3, 4, 9]:
		_line(img, x, y + i, "kbkbbkbbkbk")
	if stone:
		_stamp(img, x - 1, y - 2, ["kkk..kkk..kkk", "knkkkknkkkukk", "knnnnnnnuuukk", ".kmmmmmmmmmk"])
	else:
		_roof(img, x - 1, y, 5, 4, true)


static func _flag(img: Image, x: int, y: int) -> void:
	_stamp(img, x, y, ["a", "kffffrr", "kvvsrvvvrr", "kvvsr..vv", "krvr", "k", "k"])


static func paint(key: String) -> Image:
	if key.begins_with("land_"):
		return _relief(key.trim_prefix("land_"))
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y in range(18, 30):
		var dx := absi(24 - y)
		var x := 1 + dx * dx / 2
		_block(img, x, y, SIZE.x - x * 2, 1, "g" if y > 26 else "h")
		for j in range(x + (y * 7) % 9, SIZE.x - x - 2, 9):
			_line(img, j, y, "ij" if y < 26 else "hi")
	_tree(img, 5, 12)
	_tree(img, 38, 10)
	_tree(img, 42, 14)
	_tree(img, 1, 16)
	match key:
		"pasture":
			for x in [13,36,24]:
				var y:=14 if x!=24 else 17
				for j in 5:
					_block(img,x-1-2*j,y-4+j,4*j+3,1,"s" if j<4 else "r")
				_block(img,x-7,y+1,15,6,"l")
				_block(img,x-7,y+2,15,1,"v")
				_block(img,x-2,y+3,5,4,"b")
		"temple_city":
			for x in [13,37,25]:
				var y:=10 if x!=25 else 3
				for i in 5:
					_block(img,x-i*2,y+i*3,4*i+1,3,"o")
					_block(img,x-i*2,y+i*3,4*i+1,1,"s")
				_block(img,x-6,y+13,13,24-y-13,"a")
				_block(img,x-2,18,5,6,"b")
		"pagoda","eaves":
			for x in [14,36,25]:
				for i in (3 if x==25 and key=="pagoda" else 1):
					var y:=18-6*i
					_block(img,x-6,y,13,6,"r")
					_block(img,x-4,y+1,9,5,"s")
					_block(img,x-1,y+1,3,5,"b")
					for j in 4:
						_block(img,x-3-j*2,y-4+j,7+j*4,1,"z" if j%2 else "x")
					_line(img,x-10,y-2,"zz.................zz")
		"orient_town","orient_city","orient_port":
			for x in [10,17,26,33]:
				var y:int=15+x%4
				_block(img,x,y,9,24-y,"b")
				_block(img,x,y,6,23-y,"a")
				_line(img,x,y,"sssssswoo")
				_block(img,x+2,20,2,4,"k")
			if key=="orient_city":
				_stamp(img,18,4,[".......o",".......s","......ovo","....byxxxzb","...byxtttxyz","..byxxttxxxyz",".byxxxxxxxxxyz","byyyyyyyyyyyyyz","boaaaaaaaaaaawb","boaaaaaaaaaaawb","boaaaaaaaaaaawb","boaaabbkbaaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","boaabkkkkbaaawb","bbbbbbbbbbbbbbb"])
				_block(img,11,7,4,14,"b")
				_block(img,11,6,2,15,"s")
				_line(img,10,10,"oaaaaw")
				_line(img,11,5,"byyz")
			if key=="orient_port":
				for i in 4:
					_block(img,6+i,25+i,36-2*i,1,"y" if i%2 else "x")
		"mill":
			_house(img, 6, 24, 11, 5)
			_block(img, 29, 10, 10, 16, "k")
			_block(img, 30, 12, 6, 13, "u")
			_block(img, 36, 12, 2, 13, "m")
			_roof(img, 27, 10, 6, 4, true)
			_block(img, 32, 21, 3, 4, "b")
			for dx in [-1, 1]:
				for dy in [-1, 1]:
					for t in range(1, 11):
						var x: int = 33 + dx * t
						var y: int = 13 + dy * t
						_line(img, x, y, "kb")
						if t >= 4:
							_line(img, x + dy * 2, y, "sl")
			_stamp(img, 32, 12, ["kbk", "bob", "kbk"])
		"minster":
			_house(img, 8, 22, 18, 5)
			for x in [10, 30]:
				_tower(img, x, 10, true)
				_roof(img, x - 1, 9, 5, 4, true)
				_stamp(img, x + 3, 0, ["..b", "..a", "baaal", "..a", "..b"])
				_stamp(img, x + 2, 13, ["..k", ".kbk", ".kbk", ".kbk"])
			_roof(img, 16, 18, 10, 4, true)
			_stamp(img, 19, 20, ["nnnnnnnnnnnuu", "nunnkkunnknuu", "nunkbbkunukuu", "nunkbbkunukuu", "nunkbbkunukuu", "mmmkbbkmmmmmm"])
		"borough":
			_house(img, 15, 17, 15, 5, true)
			_house(img, 6, 22, 9, 5)
			_house(img, 20, 24, 10, 5, true)
			_house(img, 34, 25, 6, 4)
			for i in 4:
				_line(img, 9 + 5 * i, 21, "ubunb")
			_stamp(img, 11, 22, ["..kkkkkkkkkk", ".kvvssvvssvvk", "kvvssvvssvvssk", ".b.k......k.b", ".b.aaaaaaao.b", ".b.bwowowob.b"])
		"wood":
			_tree(img, 8, 10)
			_tree(img, 14, 8)
			_tree(img, 11, 14)
			_tree(img, 32, 9)
			_house(img, 17, 24, 9, 5)
			_tree(img, 36, 17)
			_tree(img, 41, 16)
			_stamp(img, 12, 22, ["..aoooo", ".oooobbb", "aoobbbbb", "babbbbbb"])
		"farm":
			_house(img, 9, 21, 12, 5)
			_house(img, 27, 22, 7, 4)
			for i in 6:
				_stamp(img, 7 + i * 4, 22, ["..ij", "..ja", ".ij", ".ja", "ia"])
			_stamp(img, 33, 19, ["..oo...oo", ".oaaao.aoo", "ooaaooaaooo", "oaaoowooobw", "woowbwoowbb", "bbbbbbbbbbb"])
		"croft":
			_house(img, 11, 23, 10, 5)
			_house(img, 30, 21, 6, 3)
			for i in 3:
				_stamp(img, 26 + i * 6, 23 - i % 2, ["nnnnk", "unnum", ".b.b"])
			_line(img, 7, 25, "mummdmmuumummm")
		"marsh":
			_house(img, 7, 22, 8, 4)
			_house(img, 20, 21, 8, 5)
			for i in 4:
				_line(img, 9 + 3 * i, 23 + i, "yyxyyyxxyyxyyyyxyyyxxyyxyy")
			for x in [8, 14, 33, 37, 41]:
				_stamp(img, x, 19 + x % 3, ["..o", "j.j", "hij", "ihh", "hhg"])
		"hall":
			_house(img, 9, 24, 17, 7)
			_stamp(img, 12, 5, ["aw..w", ".abb", "..ak", "...k"])
			_stamp(img, 29, 5, ["w..wa", ".bba", "..ka", "..k"])
			_stamp(img, 37, 20, ["..k", ".kf", "kfsf", "kflsk", "bbbbb"])
		"abbey":
			_house(img, 8, 23, 11, 5)
			_tower(img, 25, 9, false)
			_stamp(img, 28, 0, ["..b", "..a", "baaal", "..a", "..b"])
			_house(img, 23, 25, 9, 4, true)
			_line(img, 25, 20, "nnkbnu")
			_line(img, 25, 21, "nukkku")
		"burh", "keep":
			var stone := key == "keep"
			_house(img, 17, 20, 10, 5)
			_tower(img, 11, 11, stone)
			_tower(img, 31, 11, stone)
			_flag(img, 15, 1)
			for x in range(6, 45, 2):
				var y := 19 + mini(x - 6, 44 - x) / 5
				_block(img, x, y - 1, 1, 6, "n" if stone else "a")
				_block(img, x + 1, y, 1, 5, "m" if stone else "b")
				_block(img, x, y + 4, 2, 1, "k")
			_stamp(img, 21, 19, ["..kkkkkk", ".kaaaaaak", "kbboooobbk", "kokkkkkkok", "kokkkkkkok", "kokkkkkkok", "kokkkkkkok", "kokkkkkkok", "kkkaaaakkk"])
		"citadel":
			_house(img, 17, 19, 12, 6, true)
			for x in [11, 30]:
				_tower(img, x, 7, true)
			_flag(img, 15, 0)
			for x in range(7, 44, 3):
				_stamp(img, x, 16, ["knk", "unk", "num", "uuu", "umm", "unu", "nuk", "uum", "mmm", "kkk"])
			for x in [4, 37]:
				_tower(img, x, 13, true)
			_stamp(img, 18, 13, ["kkk..kkk..kkk", "knnkknnnkknnk", "knnnnnnnnuuuk", "kmmmmmmmmmmmk", "knknnunnknuuk", "knknnunnknuuk", "knunnnnnunuuk", "knnnkbbkunnuk", "knnkbaabkmnuk", "knkbaaaabkmuk", "kukbwbwwbkmuk", "kukbwbwwbkmuk", "kmkbwbwwbkmmk", "kkkbwbwwbkkkk", "..kssssssk", ".kssaaasssk"])
		"port", "quay":
			_house(img, 4, 20, 10, 5)
			if key == "quay":
				_tower(img, 5, 7, true)
				_roof(img, 4, 6, 5, 4, true)
				_stamp(img, 17, 4, ["kkkkkkkkkkkk", "naaaabaaaak", ".b.bwb...b", ".b..ab...b", ".b...b...b", "bbb..b...b", "bab..b...b", ".b...b..bbb", ".....b..aaa", ".....b..aaa", ".....b..bbb"])
			_house(img, 15, 22, 7, 4, true)
			for i in 7:
				_block(img, 4 + i, 22 + i, 45 - 2 * i, 1, "y" if i < 5 else "z")
			_line(img, 4, 23, "kakoooooooooooobok")
			_line(img, 6, 24, "bkbkkbkkbkkbkkbkk")
			_line(img, 6, 25, "k...k....k....k")
			_stamp(img, 24, 3, [
				"...........a", "...........bvvrrrvv", "...........b", "..bbooooooobooooooob",

				"...knnllsslllllllnnk", "....knllsslllllllnnk", "....knllsslllllllnnk",
				".....kllssllllllnnnk", ".....knllsslllllsnnnk", "....knlllsslllllsnnnk",
				"....knlllsslllllsnnnk", "....knllssllllllnnnk", "...knnllsslllllsnnnk",
				"...knnnnaannnnnannnk", "..kbkkkkkkkbkkkkkkk", ".k.........b.......k",
				"k..........b........k..ao", "bo.........b.........bb.k", ".badadadadadadadadadobk",
				"..kwoooooooooooooowbk", "...kbbbbbbbbbbbbbbbk", "....kkkkkkkkkkkkkkk"])
			_line(img, 23, 25, "xpttxyxxxxxxxyyxxxxxttp")
			_line(img, 12, 27, "ttxx..xx..xxxpt...xxyy..txxt")
		_:
			_house(img, 16, 19, 10, 5)
			_house(img, 6, 24, 7, 4)
			_house(img, 22, 25, 9, 5, key == "town")
			if key == "town":
				_stamp(img, 11, 21, ["..kkkkkkkkkk", ".kvvssvvssvvk", "kvvssvvssvvssk", ".b.k......k.b", ".b.aaaaaaao.b", ".b.bwowowob.b"])
			else:
				for i in 4:
					_stamp(img, 12 + 3 * i, 24, ["a", "ooo", "b"])
	return img

## 地形小图是地图的底纹。只在近景铺到同一领地内。
static func _relief(kind: String) -> Image:
	var img := Image.create(32, 20, false, Image.FORMAT_RGBA8)
	match kind:
		"mountain", "hills":
			for x in [0, 13, 8]:
				var high := (14 if x == 8 else 9) if kind == "mountain" else (8 if x == 8 else 5)
				var y := (18 if x == 8 else 14) - high
				for k in high:
					var w := mini(8, 1 + roundi(k * 8.0 / high))
					_block(img, x + 8 - w, y + k, w + 1, 1, "u" if k > 3 else "n")
					_block(img, x + 8, y + k, w, 1, "m" if k > 2 else "u")
					_line(img, x + 8 - w, y + k, "g")
					_line(img, x + 8 + w, y + k, "g")
		"forest":
			for xy in [Vector2i(9, 0), Vector2i(3, 4), Vector2i(17, 3), Vector2i(11, 7), Vector2i(23, 8)]:
				_tree(img, xy.x, xy.y)
		"wetland":
			for x in [3, 14, 21]:
				_stamp(img, x, 4 + x % 7, ["..o", "i.i.g", ".ihh", "xyyxxxyyy"])
		"farmland":
			for i in 5:
				for j in 8:
					_line(img, 11 + 4 * i - j, 5 + j, "ijih")
		_:
			for i in [3, 14, 20]:
				_stamp(img, i, 4 + i % 8, ["...i", "i.h.", ".hh.j", "ghhhgg"])
	return img
