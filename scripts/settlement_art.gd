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
## 使用地方志的文化支系。下列名称描述画中建筑，不作为地名或新建筑类型。
const LOCAL_NAMES := {
	"anglo_saxon":"木构村舍","cornish":"石砌作坊","gaelic":"环垣圆舍","pictish":"石垒山居",
	"cumbric":"河谷木寨","norse_gael":"滨海长屋","norse":"曲脊长屋","welsh":"坡地院落",
	"arabic":"夯土庭院","persian":"拱门街巷","tabari":"架空稻仓",
	"oghuz":"毡帐马围","qarluq":"绿洲商院","kimek_folk":"河畔营棚","yenisei":"木屋炉场","shiwei_folk":"车帐营地",
	"han":"坊里瓦舍","yamato":"高床板屋","sillan":"山麓瓦院","dali":"山地吊楼",
	"khmer":"水岸高脚屋","bohai":"山城木楼"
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
	var citadel := false
	for place in c.places:
		housing = housing or Land.has_district(place, "housing")
		for district in place.districts:
			if int(district.get("lv", 0)) >= 5:
				if district.id == "walls" and culture.knows(folk, "curtain"):
					citadel = true
				if district.id == "port" and culture.knows(folk, "pilots"):
					quay = true
			if district.id == "village" and int(district.lv) >= 2:
				fields = true
		ports = ports or Land.has_district(place, "port")
		fort = fort or place.kind == "burh" or Land.has_district(place, "walls")
		church = church or place.kind == "abbey" or Land.has_district(place, "church")
		town = town or place.kind == "town" or Land.has_district(place, "market") or Land.has_district(place, "craft")
	# 区域、征服者和领主的出身不决定本地建筑。营建、改信或当地文化变化都能换景。
	var line: String = culture.all.get(folk,{}).get("line",folk)
	var faith := Rites.faith_of(c.rite)
	if LOCAL_NAMES.has(line) and (line!="anglo_saxon" or (church and faith not in ["christian","norse"])):
		var parts: Array[String] = [line]
		if citadel:
			parts.append("citadel")
		elif fort:
			parts.append("keep" if day >= 1066 * 365 and culture.knows(folk,"castle") else "fort")
		if town:
			parts.append("borough" if housing and culture.knows(folk,"charter") else "town")
		if fields:
			parts.append("mill" if culture.knows(folk,"windmill") and c.terrain in ["plains","farmland"] else "fields")
		if church:
			parts.append(faith)
			if line=="khmer" and faith=="hindu":
				parts.append("wooden" if day<881*GameDate.YEAR_DAYS else ("terraces" if day<1200*GameDate.YEAR_DAYS else "sanctum"))
			if culture.knows(folk,"cathedral"):
				parts.append("minster")
		if ports:
			parts.append("quay" if quay else "port")
		return ":".join(parts)
	if citadel:
		return "citadel"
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


## 原有的建筑样式与当地地貌分开。切换地图、领地和出行面板时用同一张小景。
static func map_key(w: World,c: Dictionary) -> String:
	var key:=style(c,w.today,w.cultures)
	var setting: String = c.get("terrain","plains")
	var capital: bool = w.realms.get(c.holder,{}).get("capital","") == c.id
	var local: String = w.cultures.all.get(c.folk,{}).get("line",c.folk)
	var extra := ""
	if capital:
		if local in ["han","sillan","bohai","dali","yamato","khmer"]:
			extra = "palace"
		elif local in ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]:
			extra = "camp"
		elif local in ["persian","arabic"]:
			extra = "arch"
		else:
			extra = "court"
	var site: String = "@"+c.id if c.id in ["seorabeol","samarra"] else ""
	return key+"@"+setting+"@"+("sea" if c.coastal else "")+"@"+extra+site


static func _surroundings(key:String) -> Image:
	var parts:=key.split("@",true)
	var img:=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	match parts[1]:
		"mountain","hills":
			for x in range(4,49):
				var ridge:=mini(11,mini(absi(14-x),absi(34-x)+3))
				var high:=6 if parts[1]=="mountain" else 11
				_block(img,x,high+ridge,1,23-high-ridge,"m" if x<=14 or (x>=25 and x<=34) else "d")
				if ridge<4 and parts[1]=="mountain":
					_block(img,x,high+ridge,1,2,"n")
		"forest":
			for x in [3,10,35,42]:
				_tree(img,x,6 if x in [10,35] else 10)
		"wetland":
			_water(img,5,21,42)
	var city:=parts[3]
	var site:=parts[4] if parts.size()>4 else ""
	match city:
		"palace":
			if parts[0].get_slice(":",0)=="khmer":
				_house(img,8,15,20,7)
				_platform(img,9,15,32)
			else:
				_pavilion(img,6,5,37,true)
				_pavilion(img,13,0,23)
		"court":
			_house(img,7,18,20,8,true)
		"camp":
			_tent(img,17,3,"v")
		"arch":
			_mud(img,13,5,24,16)
			if site!="samarra":
				_stamp(img,16,0,[".......s",".....kxxxk","...ktppxxxzk","..kttpxxxxyyk",".kttxxxxxyyyyk","kxxxxxxxxxyyyyk","kwwwwaaaaawwwwk"])
	var town:=paint(parts[0],site)
	img.blit_rect_mask(town,town,Rect2i(Vector2i.ZERO,SIZE),Vector2i.ZERO)
	if parts[2]=="sea" and not ("port" in parts[0] or "quay" in parts[0]):
		_water(img,11,27,33)
	elif parts[1]=="farmland":
		for x in range(7,44,5):
			_stamp(img,x,26,["..aj","..ji",".ji","ih"])
	elif parts[1]=="wetland":
		_stamp(img,8,24,["i.i..j","iji.j.","hih.i.",".ghh.."])
	if city!="":
		_block(img,42,3,1,13,"k")
		_stamp(img,42,1,["s","a","kvvvv","kfsffvv","kvvvvr","b..bb"])
	return img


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


## 以下小景保留相同的脚线、光源和树木比例。中央是当地建筑，两侧给后来兴建的设施留位置。
static func _palm(img:Image,x:int,y:int) -> void:
	_stamp(img,x,y,["..hi..jig","gijiihiggjg","..hijiiih",".jigawhhig","ig..ob..hg","....ab....g",
		"....ob",".....aw",".....ob",".....aw","....owb","....ab","....ob","...aob"])


static func _mud(img:Image,x:int,y:int,width:int,height:int) -> void:
	_block(img,x,y,width,height,"k")
	_block(img,x+1,y+1,width-5,height-2,"a")
	_block(img,x+width-4,y+1,3,height-2,"w")
	_block(img,x+1,y+1,width-4,1,"s")
	for j in range(2,width-4,4):
		_line(img,x+j,y+3,"bo")
	if height>=8:
		_stamp(img,x+2,y+height-5,[".w..","okbw","okkb","okkb","bbbb"])


static func _round_hut(img:Image,x:int,y:int,slate:=false) -> void:
	_stamp(img,x,y,[".......b","......ksb",".....ksaob","...kssaaowbk","..kssaaoowwbk",
		".ksaaaooowwwbk","ksaaaaoowwwwbbk",".bbbbbbbbbbbbk",".kaassobaaowbk",".koaoobkboomwk",".kbwbwkkbwwwbk","..kkkkkkkkkkk"])
	if slate:
		_stamp(img,x,y+4,["..knnnnuummdk",".knuunummmdddk","knuuumuummdddmk"])


static func _corral(img:Image,x:int,y:int) -> void:
	for i in 5:
		_stamp(img,x+3*i,y+(i%2),["s","w","aow","b","wwb","b"])


static func _tent(img:Image,x:int,y:int,belt:String="v") -> void:
	_stamp(img,x,y,[".......bbb","......kaasb","....kllssank","..klllsnssannbk",
		"klllssnssssaanuwk","kssnnnasnnaanauuk","kwwwwooooowwwwmbk","klllssnnnsssssuuk","ksnsssawwwssnauuk",
		"ksnsssbkkbssnaumk","ksnsssbkkbssnaumk","kannasbkkbssnauuk",".kkkkkkkkkkkkkkk"])
	_block(img,x+1,y+7,15,1,belt)
	_line(img,x+5,y+7,"sawsas")
	_line(img,x+8,y+5,"lsssaa")


static func _wheel(img:Image,x:int,y:int) -> void:
	_stamp(img,x,y,[".bwwb.","baobab","wobkow","bawbab",".bwwb."])


static func _tiles(img:Image,x:int,y:int,width:int,red:=false) -> void:
	_block(img,x+5,y,width-10,1,"k")
	for i in range(1,5):
		var pad:=5-i
		var front:=x+pad
		var n:=width-2*pad
		_block(img,front,y+i,n,1,"r" if red else "z")
		_block(img,front+1,y+i,n-3,1,("f" if red else "t") if i==1 else ("v" if red else "x"))
		for u in range(2,n-2,3):
			_line(img,front+u,y+i,"r" if red else "y")
	_block(img,x+1,y+5,width-2,1,"k")
	_line(img,x,y+3,"ky")
	_line(img,x+width-2,y+3,"yk")
	_line(img,x,y+4,"kb")
	_line(img,x+width-2,y+4,"bk")


static func _pavilion(img:Image,x:int,y:int,width:int,red:=false) -> void:
	_block(img,x+3,y+5,width-6,8,"k")
	_block(img,x+4,y+6,width-8,5,"a")
	for j in range(4,width-5,4):
		_stamp(img,x+j,y+6,["bbv","ssr","mmr","ssr","sar","bbv"])
	_block(img,x+width/2-1,y+7,3,5,"b")
	_block(img,x+3,y+12,width-6,1,"u")
	_line(img,x+width/2-2,y+13,"nnnnu")
	_tiles(img,x,y,width,red)


static func _water(img:Image,x:int,y:int,width:int) -> void:
	for j in 4:
		_block(img,x+j,y+j,width-2*j,1,"y" if j%2 else "x")
		for u in range(j*3+2,width-j-3,11):
			_line(img,x+u,y+j,"tx")


static func _platform(img:Image,x:int,y:int,width:int) -> void:
	for i in range(x+1,x+width,4):
		_stamp(img,i,y,["bw","ow","wb","wb","bb","kk"])
	_block(img,x,y,width,1,"a")
	_block(img,x,y+1,width,1,"k")
	for i in 4:
		_line(img,x+width/2-i,y+2+i,"oassa".left(2+i))


static func _west_village(img:Image,line:String) -> void:
	match line:
		"anglo_saxon":
			_house(img,14,22,15,6)
			_house(img,6,25,7,4)
		"cornish":
			_house(img,10,23,11,5)
			_stamp(img,30,8,["kkk","nuk","umk","mnk","nnmk","unmk","munk","nummk","nmunb",
				"numumk","nmunmk","nnuumk","ubbbmk","nbkkmk","mbkkmk","kkkkkk"])
			for x in [16,22,29]:
				_stamp(img,x,22+x%3,[".mum","unnmm","mmuubk"])
		"gaelic":
			_round_hut(img,11,10)
			_round_hut(img,26,12)
			for i in range(0,38,3):
				_stamp(img,6+i,22+mini(i,36-i)/5,["inum","muum","bggh"])
			_line(img,23,26,"ooaa")
			_line(img,22,27,"awwaow")
		"pictish":
			_round_hut(img,21,12,true)
			_stamp(img,10,6,["....kkk","...knuuk","...knmmk","...kmnnk","..kunumkk","..kunmmdk","..kunmmmk",
				"..knnnmdk",".kumnummk",".kunumumk",".knmnummbk",".knubbbmdk","kmunbkbummk","kunnbkbmunb","kunnbkbummb","kkkkkkkkkkk"])
			_line(img,16,24,"mnmumumnmumnmmnuumnmm")
			_tree(img,34,15)
		"cumbric":
			_house(img,21,23,13,5,true)
			_tower(img,10,9,false)
			_corral(img,11,21)
			_water(img,22,25,21)
		"welsh":
			_house(img,16,19,12,6,true)
			_round_hut(img,7,14,true)
			_house(img,28,24,7,4)
			_line(img,18,25,"mmnmuumnmmuummn")
			_stamp(img,20,22,[".nnn","kkbkk","kb.bb","kb.bb"])
		"norse","norse_gael":
			_house(img,9,22,18,7,line=="norse_gael")
			_stamp(img,12,4,["aw..w",".abb","..ak","...k"])
			_stamp(img,30,4,["w..wa",".bba","..ka","..k"])
			_line(img,14,8,"woaaaaaaaaooooooaow")
			if line=="norse_gael":
				_round_hut(img,31,13)
				_water(img,7,24,28)
				_stamp(img,7,20,["ab................a","ba...............ab",".kassssssssssssoak","..bawwwwbwawawwbk","...kkkkkkkkkkkkk"])
			else:
				_stamp(img,34,20,["..k",".kf","kfsf","kflsk","bbbbb"])
				_corral(img,11,22)


static func _dry_village(img:Image,line:String) -> void:
	match line:
		"arabic":
			_palm(img,5,5)
			_mud(img,27,7,12,14)
			_mud(img,12,10,17,13)
			_mud(img,22,15,14,10)
			_palm(img,34,12)
			_stamp(img,8,23,["sssosssooooooow","awwaaawwaoowwwb","wbwbwwbbwwbwbbb"])
		"persian":
			_mud(img,7,15,14,8)
			_mud(img,31,13,13,9)
			_stamp(img,15,4,[".....bbbbbb","...baassssoob","..kaaassaaowwb",".kooawwowooowbk","kbbbwwwwwwwwbbbk",
				"ksssssssssssooob","kawaaaaaaawawowb","kahwxxtttxxwoowb","kawxzzzzzzzxoowb","kawzzzbbzzzyoowb","kawzzbllbzzyoowb",
				"kawzbsuubzzyoowb","kawbuuuunbzyoowb","kawbuubbubzyoowb","kawbuukkubzyoowb","kawbuukkubzyoowb","kawbuukkubzyoowb",
				"kawbuukkubzyoowb","kawbuukkubzyoowb","ksabsssssboywawb","kkkkkkkkkkkkkkkk"])
			_line(img,16,25,"mnunnnnnnnumu")
		"tabari":
			_tree(img,9,7)
			_tree(img,31,6)
			_house(img,12,19,14,6)
			_platform(img,13,19,24)
			for i in range(7,42,6):
				_line(img,i,26,"jhia")


static func _grassland(img:Image,line:String) -> void:
	match line:
		"oghuz":
			_tent(img,7,8)
			_tent(img,19,12,"r")
			_corral(img,30,20)
			_stamp(img,34,15,[".....kw","....kobk","....boab","kbaaaaab","baaaaaab","bkwwwbbk","..w..b","..k..k"])
		"qarluq":
			_mud(img,14,7,15,14)
			_mud(img,28,12,12,12)
			_tent(img,5,12,"w")
			_stamp(img,20,16,["..bbbbbbbbbbbbbb",".krrroosssrrroow","kvvvssavvvassvvvk","..w...........b","..b.......aw..b","..b.aasaaaaaa.b","..bbbbbbbbbbbbb","..k...........k"])
		"kimek_folk":
			_tree(img,9,8)
			_tree(img,32,9)
			_tent(img,21,9,"z")
			_stamp(img,8,12,["......b",".....kbk",".....aow","....ksowk","...ksaoowk","..kssaaoowk",".ksssabbowwk","kssaaobkbwwbk","kaaoowbkbwwbk","aaoowwbkbwwwbb","bbbbbbbbbbbbbb"])
			_water(img,6,24,34)
		"yenisei":
			_house(img,17,22,13,6)
			_tree(img,12,6)
			_stamp(img,9,12,["...ss","...ob","..ksob","..kaow","..kabwk",".koooob",".kaooowb",".kaakwwb","kaokfkkwb","kowfvflwb","kwwbvvwbk","kmmmmmmmkk","kkkkkkkkkkk"])
			_stamp(img,27,21,["..osooooo","..baaaoob",".koooowwwwk","ksaaooooowk","kbbbwbbbwbk"])
		"shiwei_folk":
			_tent(img,23,7,"w")
			_tent(img,10,9,"b")
			_block(img,8,21,23,2,"w")
			_line(img,27,22,"awwwwwwwwbb")
			_wheel(img,9,21)
			_wheel(img,22,21)


static func _east_village(img:Image,line:String) -> void:
	match line:
		"han":
			_pavilion(img,11,5,29)
			_pavilion(img,5,13,18)
			_pavilion(img,28,13,18)
			_block(img,20,20,12,5,"a")
			_line(img,21,21,"bbbbbbbbb")
			_stamp(img,22,21,["rrrrrrr","asbbbsa","asbkbsa","asbkbsa","oslllso"])
		"yamato":
			_house(img,11,18,18,6)
			_line(img,13,15,"wllllbwlllbwlllbwlllbwww")
			_platform(img,11,18,30)
			for x in [14,30]:
				_stamp(img,x,2,["a....o",".s..w","..sa","..ob",".o..b"])
			_tree(img,4,16)
		"sillan":
			_pavilion(img,16,6,25,true)
			_pavilion(img,7,11,17)
			_line(img,10,24,"uuunnnnunnnnnunnnnnnnuummuuuumm")
			_stamp(img,21,22,[".nunununu",".kmmuuumk","nnnlllunn","mmsuuuumm","uumnnnuuu"])
			_tree(img,35,16)
		"dali":
			_house(img,7,15,10,5,true)
			_platform(img,7,15,20)
			_house(img,21,20,13,5)
			_platform(img,21,20,23)
			_tree(img,11,16)
		"khmer":
			_palm(img,8,4)
			_palm(img,31,5)
			_water(img,5,24,41)
			_house(img,12,18,12,7,true)
			_platform(img,13,18,24)
			_line(img,14,24,"bb..bb..bb..bb..bb..bb")
			_line(img,14,25,"bw..bw..bb..bw..bb..bw")
		"bohai":
			_tree(img,8,9)
			_pavilion(img,17,4,19)
			_pavilion(img,11,11,31)
			_line(img,12,24,"nnmnnmmnnuuuuummuumunnmmnn")
			_corral(img,7,21)

static func _additions(img:Image,flags:PackedStringArray) -> void:
	if flags.has("town") or flags.has("borough"):
		if flags.has("borough"):
			_house(img,29,21,9,5,true)
		_stamp(img,30,18,["..kkkkkkkkkk",".kvvssvvssvvk","kvvssvvssvvssk",".b.k......k.b",".b.aaaaaaao.b",".b.bwowowob.b",".k..........k"])
	if flags.has("fields"):
		for i in range(8,22,4):
			_stamp(img,i,23,["..ij","..ja",".ij",".ja","ia"])
	if flags.has("mill"):
		_stamp(img,3,10,["s.......s",".sa...sa","..akoka","...sks","..bwswb",".bbakabb","..aowaa","..wmomw","..uummw","..ubkmb","..ubkmb","..nnnum"])
	if flags.has("fort") or flags.has("keep") or flags.has("citadel"):
		var stone:=not flags.has("fort")
		for i in range(5,44,3):
			var y:=20+mini(i-5,44-i)/6
			_stamp(img,i,y,["nu.","num","umu","mmm","bbb"] if stone else ["o..","aow","bwo","wow","bwb"])
		if stone:
			_tower(img,34,11,true)
			if flags.has("citadel"):
				_tower(img,6,11,true)
		_stamp(img,20,21,[".bbbbbbbb","kssaassaak","kawkbbkwob","kawkbbkwob","kawkbbkwob","kawkbbkwob","kkkssookkk"])
	if flags.has("minster"):
		_tower(img,5,9,true)
	if flags.has("christian"):
		_stamp(img,4,4,["...b","...a",".baaal","...a","...b","..kak",".koowk","ksowwwk",".knnuk",".kunkk",".kmmuk",".kmuuk",".kmkuk",".knbuk",".kkkkk"])
	elif flags.has("islam"):
		_stamp(img,4,4,["...b","..oao",".kssab",".kssob","asssoow","kaaaawb",".ksabk",".ksabk",".kwwbk",".ksabk",".ksabk",".kwwbk",".ksabk",".ksabk",".ksabk",".kkkkk"])
	elif flags.has("buddhist"):
		for y in [15,10,5]:
			_block(img,6,y+3,6,6,"r")
			_line(img,7,y+6,"sbbs")
			_tiles(img,3,y,12)
		_stamp(img,8,1,[".a","bbb",".o","ooo"])
	elif flags.has("hindu") and flags.has("wooden"):
		_house(img,2,17,7,5,true)
		_platform(img,3,17,15)
	elif flags.has("hindu") and (flags.has("terraces") or flags.has("sanctum")):
		for i in 5:
			_block(img,2+i,18-i*2,15-2*i,2,"w")
			_block(img,2+i,18-i*2,13-2*i,1,"s")
			_line(img,8,18-i*2,"aao")
		if flags.has("sanctum"):
			_stamp(img,5,2,["....a","...sao","..saaow",".saaaoww",".waaaaww","saaaaaoow",".aobbaww",".aobbaww"])
	elif flags.has("hindu"):
		_stamp(img,4,5,["....a","...oso","...aow","..oasow","..aaaww",".osssaoo",".aaoaoww","ossasssoo","aaaaaooow","aasssaoww","aowbbaoww","aowbbaoww","aowbbaoww","bbwbbbwwb"])
	elif flags.has("shrines"):
		_stamp(img,3,11,["bbbbbbbbbbbbb",".vvvrrrvvvrr",".br.......br",".rrrrrrrrrrr",".bv.......bv",".bv.......bv",".bv.......bv",".bw.......bw"])
	elif flags.has("sky") or flags.has("norse") or flags.has("mazda"):
		_stamp(img,5,15,["...v","..vwv",".kfsf","kfsslfk","bbbbbbb",".munum","..mub",".mnnnm"])
	if flags.has("port") or flags.has("quay"):
		_water(img,5,25,42)
		_stamp(img,10,22,["kaoooooooooob",".kbkbkbkbbkbk","..k..k..k..k","..k..k..k..k"])
		_stamp(img,28,17,["......b",".....lb","....lsb","...llsb","..ssasb","......b","baaaaabaaaaaab",".krwwwwwwwwbk","..kkkkkkkkkk"])
		if flags.has("quay"):
			_stamp(img,12,12,["akkkkkkkkkkk","baaaaabaaabk","ob....bww..b","..b..ww....k","..bbb......k","..aob.....aoa","..aob.....bbb","..aob","..aob","..aob"])


static func _local(img:Image,key:String,site:String) -> void:
	var flags:=key.split(":")
	var line:=flags[0]
	if line in ["arabic","persian","tabari"]:
		if line!="tabari":
			for y in range(21,27):
				_block(img,8,y,35,1,"o" if y%2 else "w")
		_dry_village(img,line)
	elif line in ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]:
		_grassland(img,line)
	else:
		_tree(img,4,14)
		_tree(img,40,12)
		if line in ["han","yamato","sillan","dali","khmer","bohai"]:
			_east_village(img,line)
		else:
			_west_village(img,line)
	_landmark(img,site)
	_additions(img,flags)


static func paint(key: String,site:="") -> Image:
	if key.contains("@"):
		return _surroundings(key)
	if key.begins_with("land_"):
		return _relief(key.trim_prefix("land_"))
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for y in range(18, 30):
		var dx := absi(24 - y)
		var x := 1 + dx * dx / 2
		_block(img, x, y, SIZE.x - x * 2, 1, "g" if y > 26 else "h")
		for j in range(x + (y * 7) % 9, SIZE.x - x - 2, 9):
			_line(img, j, y, "ij" if y < 26 else "hi")
	if LOCAL_NAMES.has(key.get_slice(":",0)):
		_local(img,key,site)
		return img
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
	_landmark(img,site)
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


## 地标随城址保留，迁都只换背景。细部压缩到 20 像素高，前景留给城墙和港口。
static func _landmark(img:Image,site:String) -> void:
	match site:
		"seorabeol":
			# 瞻星台。石层合并表现，梁顶、方口、曲身和方基分开着色。
			_stamp(img,16,1,[
				"...kkkkkkkkkkk","..knnllnnnunmmk","...bmmmmmmmmb",
				"....knunmumk","....knnnunumk","....kunnmuumk",
				"....knnnnnumk","...knnmbbbummk","...knunbkkummk","...klnubkkuumk",
				"..knnununummumk","..knununnnumumk",".knnnununmuummdk",
				".knunnunnmuummmk","knnunununuummmmdk","klnunnunnuummmudk",
				"kummmmummmmmmmmmk","nnnnununununuuuum","kmmmmmmmmmmmddddd"])
		"samarra":
			# 圆形小阁下五道外坡逐级展开，方台在城墙之后。
			_stamp(img,16,0,[
				"......bbbbb",".....kssaaob",".....ksbawob",".....ksoaaob",".....kassawbk",".....kaaaawb"])
			for i in 5:
				var x:=21-i
				var y:=4+i*3
				var n:=7+2*i
				for j in n:
					var h:=y+2-(j*3/n)
					_block(img,x+j,h,1,4,"w" if j==0 or j==n-1 else ("o" if j>n*2/3 else "a"))
					_line(img,x+j,h,"b")
					_line(img,x+j,h+1,"a" if j>n*2/3 else "l")
			_stamp(img,15,19,["bsssssaaaaaaaaooowb","kwwwwwwwwwwwwwwwwbk"])
