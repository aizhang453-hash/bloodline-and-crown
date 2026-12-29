extends RefCounted
## 领地近景只读本地的聚落、信仰和营建。用固定的地方种子绘图，避免消耗世界随机数。
const Sites := preload("res://scripts/site_history.gd")
const Art := preload("res://scripts/settlement_art.gd")
const SIZE := Vector2i(248,98)
const EAST := ["han","yamato","sillan","dali","bohai","khmer"]
const NOMADS := ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]
const WEST := ["arabic","persian","tabari"]
const WALLS := ["外墙","围墙","城墙","重墙","高城"]
const INK := Color("343633")
const ROCK := Color("837569")
const PARCH := Color("d4bd95")
const SUN := Color("ecd5a8")
const DARK := Color("4c4438")
const RED := Color("994e3d")
const TILE := Color("415457")
const TEAL := Color("517171")
const TIMBER := Color("735443")
const GILT := Color("d3a95f")
const HERB := Color("657154")
const LEAVES := Color("3c5042")
const SCREEN := Color("abbeae")
const CLOTH := Color("bba485")
const SHADES := [Color("444d50"),Color("4f6063"),Color("735249"),Color("594e43")]
const HUES := [Color("ae6149"),Color("535c65"),Color("ac8b51"),Color("826256")]
var canvas := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
var rng := RandomNumberGenerator.new()
var place: Dictionary
var folk: String
var dry := false
var camp := false
var east := false
var palms := false
var roof := TILE
var stucco := PARCH
var ground := HERB
var gate := 120
var bend := 0
var river := false
static var _cache := {}


static func details(w: World, c: Dictionary, day: int) -> Dictionary:
	var original: String = w.cultures.all.get(c.folk,{}).get("line",c.folk)
	var folk_id: String = original if Art.LOCAL_NAMES.has(original) else Portrait.style(c.folk)
	if folk_id == "danelaw":
		folk_id = "norse"
	if not Art.LOCAL_NAMES.has(folk_id):
		folk_id = "anglo_saxon"
	var districts := {}
	var structures := {}
	var fort := int(c.get("fort_bonus",0))
	var temple := false
	var market := false
	var growth := 0
	for site in c.places:
		temple = temple or site.kind == "abbey"
		market = market or site.kind == "town"
		if site.kind == "burh":
			fort = maxi(1,fort)
		growth = maxi(growth,Land.level(site))
		for d in site.districts:
			districts[d.id] = maxi(int(districts.get(d.id,0)),int(d.lv))
			for b in d.get("builds",{}):
				if int(d.builds[b]) > 0:
					structures[b] = true
	fort = maxi(fort,maxi(int(districts.get("walls",0)),int(districts.get("border",0))))
	if fort > 0 and w.cultures.knows(c.folk,"castle") and day >= 1066*365:
		fort = maxi(3,fort)
	var cult := Rites.faith_of(c.rite) if temple or districts.has("church") else ""
	var province: Dictionary = w.realms.get(c.holder,{})
	var epoch := 2 if day >= 1350*365 else (1 if day >= 1200*365 else 0)
	var quay := int(districts.get("port",0))
	if quay > 0 and structures.has("quay"):
		quay += 1
	var view := {"folk":folk_id, "seed":int(hash(c.id)) & 65535, "seat":province.get("capital","")==c.id,
		"fort":clampi(fort,0,5), "citadel":fort>=5 and w.cultures.knows(c.folk,"curtain"),
		"cult":cult, "steeple":structures.has("bell") or int(districts.get("church",0)) >= 3 or w.cultures.knows(c.folk,"cathedral"),
		"town":market or districts.has("market"),"port":quay, "coast":c.coastal,
		"terrain":c.terrain, "homes":mini(5,growth+int(districts.get("housing",0))),
		"epoch":epoch,"forge":districts.has("craft") or structures.has("smith"),
		"guard":districts.has("barracks"),"work":c.places.any(func(site):return not site.work.is_empty()),
		"mill":structures.has("mill") or (int(districts.get("village",0)) >= 2 and w.cultures.knows(c.folk,"windmill") and c.terrain in ["plains","farmland"])}
	view.motif = Sites.choose(c.id,day/365,view)
	return view


static func caption(c: Dictionary, d: Dictionary) -> String:
	var parts := PackedStringArray([Art.LOCAL_NAMES[d.folk]])
	if d.seat:
		parts.append("都城")
	if d.fort > 0:
		var wall: String = "城堡" if d.citadel else WALLS[int(d.fort)-1]
		if d.fort == 1 and not (d.folk in EAST or d.folk in ["arabic","persian"]):
			wall = "木栅"
		parts.append(wall)
	if d.cult != "":
		parts.append(Land.called("church",c))
	if d.port > 0:
		parts.append("码头" if d.port > 1 else "港口")
	if d.town:
		parts.append("市集")
	if d.work:
		parts.append("正在营建")
	return "    ".join(parts)


static func texture(d: Dictionary) -> Texture2D:
	var key := d.values()
	if not _cache.has(key):
		if _cache.size() >= 48:
			_cache.erase(_cache.keys()[0])
		_cache[key] = ImageTexture.create_from_image(new().paint(d))
	return _cache[key]


func box(x: int, y: int, width: int, height: int, ink: Color) -> void:
	if width <= 0 or height <= 0:
		return
	var rect := Rect2i(x,y,width,height).intersection(Rect2i(Vector2i.ZERO,SIZE))
	if rect.has_area():
		canvas.fill_rect(rect,ink)


func dot(x: int, y: int, ink: Color) -> void:
	if x>=0 and x<SIZE.x and y>=0 and y<SIZE.y:
		canvas.set_pixel(x,y,ink)


func line(x: int, y: int, x2: int, y2: int, ink: Color) -> void:
	var length := maxi(absi(x2-x),absi(y2-y))
	for i in length+1:
		var t := i/float(maxi(length,1))
		dot(roundi(lerpf(x,x2,t)),roundi(lerpf(y,y2,t)),ink)


func oval(x: int,y: int,a: int,b: int,ink: Color) -> void:
	for i in range(-b,b+1):
		var span := roundi(a*sqrt(maxf(0,1.0-pow(i/float(maxi(b,1)),2))))
		box(x-span,y+i,span*2+1,1,ink)


func tree(x: int,y: int,h: int) -> void:
	box(x,y-h,2,h,TIMBER)
	if palms:
		for side: int in [-1,1]:
			for i in 3:
				var end_x := x+side*(7-i)
				line(x,y-h,end_x,y-h-3+i*3,LEAVES)
				line(end_x,y-h-3+i*3,end_x+side*2,y-h+i*3,HERB)
	elif (camp and folk!="qarluq") or folk in ["bohai","norse","yamato","pictish","norse_gael"]:
		for i in 3:
			for n in range(5+i):
				var b := n/2+1
				box(x-b,y-h+i*3+n,2*b+1,1,LEAVES)
				box(x-b,y-h+i*3+n,b,1,HERB)
	else:
		var width := 3 if dry or folk=="qarluq" else 5
		oval(x+1,y-h,width,6,LEAVES)
		oval(x-1,y-h-2,width-1,5,HERB)
		oval(x-2,y-h-4,2,2,Color("87905c"))
		box(x,y-h,1,h,DARK)


func _distance() -> void:
	var high: bool = place.terrain in ["mountain","hills"] or folk in ["sillan","tabari","bohai","dali","yenisei"]
	var horizon := Color("e1c89e") if dry else Color("e7d0aa")
	var sky := Color("7c939a") if not dry else Color("95a3a0")
	for j in 14:
		box(0,j*4,248,4,sky.lerp(horizon,minf(1,j*0.088)))
	var sun_x := 50+int(place.seed)%148
	oval(sun_x,19,10,10,Color("f7e1af"))
	for i in 18:
		var x := rng.randi_range(5,246)
		var y := rng.randi_range(4,29)
		var band := Color("e5d5bb").lerp(horizon,0.04*i)
		box(x-15,y+2,rng.randi_range(13,42),1,band)
		box(x-4,y,rng.randi_range(8,22),2,band)
		box(x,y-1,6,1,band)
	var ridge := Color("b79672") if dry else Color("778886")
	for n in 3:
		var off := rng.randf()*7.0
		var slope := 0.0
		for x in 248:
			var swell := (1.0+sin(x*0.055+off))*0.5
			var ampl := 16 if high else (5 if camp else 9)
			if n==0 and high:
				ampl += 7
			var y := 36+n*7-roundi(ampl*swell+sin(x*0.16+off)*2.3)
			slope=clampf(slope+rng.randf_range(-0.8,0.8),-1.6,1.6)
			y+=roundi(slope)
			var tone := ridge.lerp(horizon,0.51-n*0.21)
			box(x,y,1,65-y,tone)
			if y<21 and high and not dry:
				box(x,y,1,1+int((22-y)*0.47),Color("d3d2bc"))
			if n==2 and not dry and not camp:
				box(x,y-rng.randi_range(1,5),1,14,LEAVES.lerp(tone,0.52))
	box(0,54,248,44,ground)
	for i in 135:
		box(rng.randi_range(-4,246),rng.randi_range(54,97),rng.randi_range(2,16),1,ground.lightened(rng.randf_range(-0.1,0.17)))
	for i in 14:
		var x:=rng.randi_range(2,245)
		if camp:
			box(x,49,6,4,CLOTH)
			box(x+1,48,4,1,PARCH)
		else:
			var h:=rng.randi_range(5,11)
			box(x,55-h,9,h,stucco.darkened(0.26))
			box(x-1,55-h,11,3,roof.lightened(0.12))
			box(x+3,57-h,2,3,ROCK)


func _banner(x:int,y:int,shade:Color) -> void:
	box(x,y-13,1,14,INK)
	box(x+1,y-12,7,4,shade)
	box(x+7,y-11,3,2,shade)
	box(x+2,y-12,1,4,GILT)
	dot(x,y-14,GILT)


func _eaves(x:int,y:int,w:int,h:int,shade:Color,curve:bool) -> void:
	var full := w/2 + 3
	var ridge := maxi(1,full - (h+2))
	for n in h:
		var half := ridge+roundi((full-ridge)*n/float(maxi(1,h-1)))
		var color := shade.lightened(0.1) if n==0 else shade
		box(x-half,y-h+n,half*2+1,1,color)
		box(x+half-n/2,y-h+n,1+n/2,1,shade.darkened(0.25))
		for k in range(-half+2,half-1,4):
			dot(x+k,y-h+n,shade.lightened(0.15))
	box(x-full,y,2*full+1,2,INK)
	box(x-full,y,2*full+1,1,shade.lightened(0.22))
	box(x-ridge-1,y-h-1,2*ridge+3,1,shade.lightened(0.28))
	if curve:
		var lip := 4 if folk=="han" else (3 if folk in ["bohai","sillan"] else 2)
		for s:int in [-1,1]:
			for k in lip:
				box(x+(full-lip+k+1)*s,y-k,1,2+k,shade)
			dot(x+s*(full+1),y-lip,INK)
			box(x+s*(ridge+1),y-h-2,1,2,GILT if folk!="yamato" else INK)


func _frame(x:int,y:int,w:int,h:int,ink:Color,beam:Color) -> void:
	var left := x-w/2
	box(left,y-h,w,h,ink)
	box(left+w-3,y-h,4,h,ink.darkened(0.28))
	box(left,y-h,w,3,ink.darkened(0.28))
	box(left,y-2,w,2,beam)
	var interval := 5 if w<=27 else 7
	for n in range(1,w-2,interval):
		box(left+n,y-h,1,h-1,beam)
		box(left+n+2,y-h+4,2,maxi(2,h/3),DARK)
		dot(left+n+2,y-h+4,PARCH)
	box(x-2,y-h/2-2,5,h/2+2,INK)
	box(x-1,y-h/2,1,h/2,beam.darkened(0.2))
	box(left-1,y,w+2,1,DARK)


func _tent(x:int,y:int,w:int,great:bool) -> void:
	var h:=w/3
	var shade:=CLOTH if folk!="yenisei" else Color("a69172")
	var band:Color={"oghuz":RED,"kimek_folk":TEAL,"qarluq":TIMBER,"yenisei":DARK,"shiwei_folk":Color("634c4a")}[folk]
	oval(x+2,y,w/2+3,3,ground.darkened(0.3))
	box(x-w/2,y-h,w,h,shade)
	box(x+w/3,y-h,w/6,h,shade.darkened(0.25))
	var pitch:=h if folk in ["shiwei_folk","yenisei"] else h/2+1
	_eaves(x,y-h,w-4,pitch,shade.lightened(0.19),false)
	box(x-2,y-h-pitch-2,6,2,DARK)
	for i in range(-w/2+3,w/2,5):
		line(x+i,y,x+i,y-h,shade.darkened(0.23))
		line(x+i,y-h,x+i/2,y-h-pitch,shade.darkened(0.08))
	for j:int in [-h,-3]:
		box(x-w/2,y+j,w,2,band)
	box(x-3,y-h+2,7,h-2,band)
	box(x-2,y-h+3,5,h-3,INK)
	if great:
		for k in range(-w/2+1,w/2-1,4):
			dot(x+k,y-h+1,GILT)
		for s:int in [-1,1]:
			_banner(x+s*(w/2-1),y-h-1,band)
			line(x+s*(w/2-2),y-h,x+s*(w/2+4),y,DARK)
	if folk=="shiwei_folk":
		for k:int in [-1,1]:
			oval(x+k*w/3,y,3,3,DARK)
			oval(x+k*w/3,y,1,1,CLOTH)


func _flat(x:int,y:int,w:int,h:int,grand:bool) -> void:
	var edge:=x-w/2
	var clay:=stucco
	box(edge,y-h,w,h,clay)
	box(edge+w-4,y-h,5,h,clay.darkened(0.27))
	box(edge-1,y-h-1,w+2,2,clay.lightened(0.23))
	box(edge,y-h+1,w,1,clay.darkened(0.2))
	for k in range(2,w-2,6):
		box(edge+k,y-h+4,2,4,DARK)
		box(edge+k,y-h+4,1,3,TIMBER)
		if grand:
			box(edge+k-1,y-h-3,3,2,PARCH)
	if folk=="arabic":
		box(edge+2,y-h-6,w/3,6,clay)
		box(edge+1,y-h-6,w/3+2,1,PARCH)
	var arch:=TEAL if folk=="persian" else ROCK
	var high:=h/2+2
	for i in range(1,w-8,9):
		var center:=edge+i+4
		box(center-3,y-high+2,7,high-2,arch)
		box(center-2,y-high,5,high,arch)
		box(center-2,y-high+3,5,high-3,INK)
		box(center-1,y-high+2,3,2,DARK)
		box(center-2,y-high+4,1,high-4,TIMBER)
	box(edge-1,y,w+2,1,DARK)
	if grand:
		oval(x,y-h-3,w/4,h/2,arch)
		box(x-w/4,y-h-2,w/2+1,3,arch)
		box(x-w/4-1,y-h-1,w/2+3,2,GILT)
		box(x,y-h-h/2-7,1,5,DARK)
		dot(x,y-h-h/2-8,GILT)
		line(x-w/5,y-h-4,x-2,y-h-h/2-2,arch.lightened(0.35))


func _building(x:int,y:int,w:int,grand:=false) -> void:
	var h:=w/3+1
	var side:=1 if x<124 else -1
	var color:=roof
	var timber:=TIMBER
	if not grand:
		color = roof.lerp(SHADES[rng.randi_range(0,3)],0.16)
	if camp and (folk not in ["qarluq","yenisei"] or grand or x<93):
		_tent(x,y,w,grand)
		return
	oval(x+3,y,w/2+3,2,ground.darkened(0.36))
	if folk in ["persian","arabic"] or folk=="qarluq":
		_flat(x,y,w,h+3,grand)
		return
	if folk in ["gaelic","pictish"] and not grand:
		oval(x,y-2,w/2,4,ROCK)
		_eaves(x,y-5,w-2,h+2,color,false)
		box(x-2,y-4,4,5,INK)
		if folk=="pictish":
			box(x+w/2-2,y-10,4,11,ROCK)
			box(x+w/2-2,y-11,5,2,INK)
		return
	if folk in ["tabari","dali","khmer","yamato"]:
		for k in range(-w/2,w/2,5):
			box(x+k,y-5,2,6,DARK)
		box(x-w/2-1,y-5,w+2,2,TIMBER)
		line(x,y-4,x-4,y,CLOTH)
		y-=6
	if east:
		timber=RED if folk in ["han","sillan","bohai"] else TIMBER
		if folk=="sillan":
			timber=Color("7b4641")
		if folk in ["dali","khmer"]:
			timber=DARK
		if grand:
			box(x-w/2-4,y-3,w+8,5,ROCK)
			box(x-w/2-4,y-4,w+8,2,CLOTH)
			for i in 4:
				box(x-6-i,y-4+i*2,12+i*2,1,PARCH)
			y-=5
		_frame(x,y,w,h,stucco,timber)
		var pitch := h/2+1 if folk in ["han","sillan","bohai"] else h
		_eaves(x,y-h,w,pitch,color,true)
		if grand:
			if folk=="yamato":
				for s:int in [-1,1]:
					line(x+s*9,y-h-pitch+1,x+s*13,y-h-pitch-5,TIMBER)
					line(x+s*13,y-h-pitch+1,x+s*9,y-h-pitch-5,TIMBER)
			else:
				var tier:=y-h-pitch+2
				_frame(x,tier,w-12,7,stucco,timber)
				_eaves(x,tier-7,w-10,6,color,true)
				if folk=="bohai":
					box(x-9,tier-7,18,2,TEAL)
		elif folk=="khmer":
			line(x-w/2,y-h-3,x-4,y-2,CLOTH)
		return
	var pitch := h if folk in ["norse","norse_gael","tabari","yenisei"] else (h*2/3+1)
	_frame(x,y,w,h,stucco,timber)
	_eaves(x,y-h,w,pitch,color,false)
	if folk in ["norse","norse_gael","cumbric"]:
		for s:int in [-1,1]:
			line(x+s*(w/2+1),y-h-1,x+s*2,y-h-pitch-3,INK)
			box(x+s*(w/2),y-h+1,2,h-1,TIMBER)
		if grand:
			for i in range(-w/2+2,w/2-1,5):
				oval(x+i,y-h+3,1,1,HUES[absi(i)%4])
	elif folk=="cornish" or folk=="welsh":
		box(x+side*(w/3),y-h-pitch-2,3,pitch+1,ROCK)
		box(x+side*(w/3)-1,y-h-pitch-3,5,2,INK)
	elif folk=="anglo_saxon":
		line(x-w/2+1,y-2,x-4,y-h+2,DARK)
		line(x+w/2-1,y-2,x+4,y-h+2,DARK)
	if grand:
		_banner(x,y-h-pitch,RED)


func _sanctuary(x:int,y:int) -> void:
	var top := y-30
	match place.cult:
		"christian":
			_frame(x,y,25,13,Color("b7ac90"),ROCK)
			_eaves(x,y-13,25,7,SHADES[0],false)
			box(x-13,top,10,30,CLOTH)
			box(x-6,top,3,30,ROCK)
			_eaves(x-8,top,7,9,SHADES[1],false)
			box(x-8,top-13,1,6,DARK)
			box(x-10,top-11,5,1,DARK)
			box(x-10,top+3,3,6,INK)
			oval(x+5,y-8,3,3,INK)
			box(x+4,y-10,2,4,GILT)
		"islam":
			_flat(x,y,28,14,true)
			box(x-17,top-3,5,33,PARCH)
			box(x-13,top-2,2,32,ROCK)
			box(x-19,top-2,10,2,TIMBER)
			box(x-16,top-9,4,7,PARCH)
			oval(x-14,top-10,3,2,TEAL)
			box(x-14,top-13,1,3,GILT)
		"buddhist":
			var stages := 5 if place.steeple else 3
			for i in stages:
				var w:=19-i*3
				var floor_y:=y-7*i
				_frame(x,floor_y,w,6,stucco,RED)
				_eaves(x,floor_y-6,w,4,TILE,true)
			box(x,y-stages*7-9,1,6,GILT)
			oval(x,y-stages*7-10,1,1,GILT)
		"hindu":
			for i in 6:
				var span:=13-i*2
				box(x-span,y-5*(i+1),2*span+1,5,Color("ad8970"))
				box(x-span-1,y-5*(i+1),2*span+3,2,DARK)
				for k in range(-span+1,span,4):
					box(x+k,y-5*(i+1)+2,1,3,PARCH)
			box(x-2,y-11,5,11,INK)
			box(x-1,y-36,3,6,GILT)
		"shrines":
			_frame(x,y,26,11,CLOTH,RED)
			_eaves(x,y-11,26,12,SHADES[0],true)
			for s:int in [-1,1]:
				box(x+s*7,y-15,3,18,RED)
			box(x-11,y-16,24,3,RED)
			box(x-12,y-17,26,1,INK)
			box(x-8,y-11,18,1,RED)
		"mazda":
			_frame(x,y,26,15,PARCH,ROCK)
			box(x-15,y-17,31,3,DARK)
			box(x-5,y-21,11,4,ROCK)
			oval(x,y-24,3,5,RED)
			oval(x,y-22,2,3,GILT)
		"norse":
			_frame(x,y,22,15,TIMBER,DARK)
			_eaves(x,y-15,23,10,DARK,false)
			_eaves(x,y-22,14,9,ROCK,false)
			for i:int in [-1,1]:
				line(x+i*4,y-32,x-i*3,y-27,GILT)
		"sky":
			for k in 4:
				oval(x,y-k*4,12-k*3,3,ROCK)
				box(x-9+k*3,y-1-k*4,13-k*3,1,CLOTH)
			box(x,y-28,1,17,DARK)
			for s:int in [-1,1]:
				line(x,y-25,x+s*20,y-8,TIMBER)
				for i in range(4,20,4):
					box(x+s*i,y-25+roundi(i*0.84),2,4,HUES[i/4%4])
	if place.steeple:
		for s:int in [-1,1]:
			box(x+s*15,y-7,2,7,ROCK)
			dot(x+s*15,y-8,SUN)


func _rampart() -> void:
	var h:=4+int(place.fort)*2
	var y:=69-h
	var stone:bool=place.fort>=3 or place.citadel
	var material:Color=ROCK if stone else TIMBER
	if dry:
		material=Color("a68461")
	elif east:
		material=Color("9f9278") if not stone else Color("7f8179")
	box(5,y,238,h,material)
	for i in range(6,242,2):
		if stone or east or dry:
			for n in range(1,h-1,3):
				if (i+n)%7<=1:
					box(i,y+n,3,1,material.lightened(0.19))
		else:
			box(i,y-1,1,h+1,DARK)
			dot(i+1,y-2,material)
	box(5,y,238,1,material.lightened(0.34))
	box(5,68,238,2,DARK)
	if east:
		box(5,y-2,238,2,roof)
	elif stone or dry:
		for i in range(5,240,6):
			box(i,y-3,4,3,material)
			box(i,y-3,4,1,CLOTH)
	for x:int in [36,gate,213]:
		var w:=26 if x==gate else 12
		if place.citadel:
			w+=4
		var upper:=y-6
		box(x-w/2,upper,w,h+8,material.lightened(0.15))
		box(x+w/2-3,upper,4,h+8,material.darkened(0.22))
		if east or (not stone and not dry):
			if east:
				_frame(x,upper,w-2,8,CLOTH,RED)
				upper-=8
			_eaves(x,upper,w,6,roof,east)
		else:
			for j in range(-w/2,w/2,5):
				box(x+j,upper-3,3,4,material.lightened(0.2))
			box(x-w/2,upper+1,w,1,DARK)
		for s:int in [-1,1]:
			box(x+s*(w/2-3),y-3,1,4,INK)
		if x==gate:
			oval(x,64,6,5,DARK)
			box(x-6,64,13,7,DARK)
			oval(x,65,4,5,INK)
			box(x-4,65,9,6,INK)
		if place.citadel or place.guard:
			_banner(x,upper-5,RED)


func _dock() -> void:
	for y in range(70,98):
		var left := 191-int((y-70)*1.85)
		box(left,y,249-left,1,Color("617d7e") if y<85 else Color("486667"))
		box(left-2,y,3,1,Color("adab8c"))
		for i in 3:
			box(rng.randi_range(left,244),y,rng.randi_range(2,10),1,SCREEN.darkened(rng.randf_range(0.02,0.44)))
	if int(place.port)==0:
		return
	for i in range(158,208,4):
		box(i,84,3,5,TIMBER)
		box(i,84,3,1,CLOTH)
		if i%12==2:
			box(i,82,1,10,INK)
	var x:=222
	oval(x,85,16,2,Color("3d5151"))
	box(x-14,81,28,4,DARK)
	box(x-16,80,32,2,TIMBER)
	box(x-14,81,27,1,CLOTH)
	box(x,61,1,20,INK)
	for k in 14:
		if east:
			box(x+1,64+k,7+k/3,1,RED if k%4!=3 else TIMBER)
			box(x-7,69+k/2,6,1,PARCH)
		else:
			box(x+1,63+k,k,1,PARCH)
			box(x-k/2,67+k,1+k/2,1,CLOTH)
	if place.port>=2:
		box(168,69,3,18,DARK)
		line(168,68,184,74,TIMBER)
		line(170,77,178,72,TIMBER)
		box(184,74,1,7,DARK)
		box(182,80,5,3,CLOTH)


func _street() -> void:
	for y in range(69,98):
		var dx:=y-69
		var x:=gate+roundi(bend*dx/28.0)+roundi(sin(dx*0.17)*3.0)
		box(x-5-dx/2,y,11+dx,1,ground.lerp(PARCH,0.59))
		if y%2==0:
			box(x+dx/4,y,2,1,ground.lerp(PARCH,0.22))
	if place.town:
		for x:int in [76,146]:
			box(x-8,82,17,7,TIMBER)
			box(x-8,81,17,2,PARCH)
			for side:int in [-1,1]:
				box(x+side*8,72,1,17,DARK)
			for i in 5:
				box(x-10+4*i,71,4,5,RED if i%2==0 else CLOTH)
				dot(x-8+4*i,80,GILT)
	if place.forge:
		box(53,61,5,20,ROCK)
		box(52,60,7,2,DARK)
		for j in 5:
			oval(54-j,58-j*3,2+j/2,2,SCREEN.darkened(0.10*j))
	if place.mill:
		box(21,65,10,15,stucco)
		_eaves(26,65,9,6,roof,false)
		for s:int in [-1,1]:
			line(26,67,26+9*s,67+5*s,DARK)
			line(26,67,26-5*s,67+9*s,DARK)
			line(26+4*s,67+3*s,26+9*s,67+6*s,SUN)
			line(26-3*s,67+4*s,26-6*s,67+9*s,SUN)
	if place.work:
		for x:int in [139,148,157]:
			box(x,58,1,21,DARK)
		for y:int in [60,68,76]:
			box(137,y,23,1,TIMBER)
		line(139,60,157,76,TIMBER)
	if place.guard:
		_banner(91,79,RED)
		_banner(156,80,HUES[1])
	for j in 7:
		var y := rng.randi_range(75,96)
		var x := gate+roundi(bend*(y-69)/28.0)+rng.randi_range(-14,14)
		box(x-1,y+1,6,1,ground.darkened(0.13))
		box(x,y-4,1,6,DARK)
		box(x+2,y-3,1,5,INK)
		box(x,y-5,3,5,HUES[j%4])
		box(x+1,y-7,2,2,PARCH)
		box(x,y-8,4,1,INK)
	if not place.coast and place.port==0 and not river:
		for x in range(169,235,8):
			box(x,84,1,7,DARK)
		box(169,86,65,1,TIMBER)
		box(169,88,65,1,DARK)
		if camp:
			for x:int in [181,207,218]:
				box(x,80,7,4,TIMBER)
				box(x+1,83,1,3,DARK)
				box(x+6,83,1,3,DARK)
				box(x+5,77,2,4,TIMBER)
				box(x+5,76,5,2,DARK)



func _water_edge() -> void:
	# 河畔聚落的平台连着河面。沿海出海口由港区单独绘制。
	for y in range(74,98):
		var edge := 224-(y-74)*2
		box(edge,y,248-edge,1,Color("51736e"))
		box(edge,y,3,1,SCREEN)
		for n in 3:
			var x:=rng.randi_range(edge+4,246)
			box(x,y,rng.randi_range(1,5),1,Color("819987"))
	box(174,84,50,4,TIMBER)
	for x in range(179,225,10):
		box(x,83,2,10,INK)
		box(x,83,2,1,CLOTH)
	if folk=="khmer":
		_building(210,82,25)
		oval(229,93,11,1,DARK)
		line(221,90,225,93,TIMBER)


func _landmark() -> void:
	match folk:
		"persian":
			var x:=46
			box(x-11,28,23,33,stucco)
			box(x-11,28,23,2,TEAL)
			box(x-9,31,19,30,TEAL)
			box(x-7,39,15,22,DARK)
			for j in 7:
				box(x-j,32+j,2*j+1,1,DARK)
				dot(x-j-2,32+j,GILT)
			for k:int in [-1,1]:
				box(x+k*11,25,3,36,ROCK)
				box(x+k*11,24,3,4,PARCH)
		"arabic":
			for x:int in [37,58]:
				box(x,31,9,27,stucco)
				box(x+6,31,3,27,ROCK)
				box(x-1,32,11,1,PARCH)
				box(x+2,33,2,4,DARK)
				box(x+1,27,6,4,stucco)
		"norse","norse_gael":
			var x:=64
			for k:int in [-1,1]:
				line(x+16*k,45,x-5*k,28,DARK)
				oval(x-6*k,27,2,1,DARK)
				dot(x-7*k,26,GILT)
			_frame(x,57,23,12,stucco,DARK)
			_eaves(x,45,25,12,roof,false)
			if folk=="norse_gael":
				for k in range(3):
					box(x-7+k*6,45,3,5,Color("5d776d"))
		"bohai":
			for x:int in [22,71]:
				_frame(x,50,15,20,ROCK,INK)
				_eaves(x,30,18,5,TILE,true)
				_frame(x,27,11,6,CLOTH,TIMBER)
				_eaves(x,21,12,5,TILE,true)
		"sillan":
			for x:int in [48,207]:
				for t in 3:
					box(x-5+t,49-t*6,11-2*t,7,ROCK)
					box(x-8+t,46-t*6,17-2*t,3,CLOTH)
					box(x-8+t,48-t*6,17-2*t,1,DARK)
				box(x,29,2,7,DARK)
		"han":
			for x:int in [55,188]:
				_frame(x,50,34,9,PARCH,RED)
				_eaves(x,41,36,7,roof,true)
				for k:int in [-1,1]:
					oval(x+k*13,44,2,2,RED)
					dot(x+k*13,46,GILT)
		"yamato":
			_frame(50,53,62,9,CLOTH,TIMBER)
			_eaves(50,44,62,10,roof,true)
			box(19,48,62,1,TIMBER)
		"pictish","cornish","cumbric":
			box(61,35,14,24,ROCK)
			box(61,35,4,24,Color("a49884"))
			box(70,35,5,24,DARK)
			for k in 3:
				box(67,38+k*6,1,3,INK)
			_eaves(68,35,13,6,roof,false)
		"gaelic":
			for n in 4:
				oval(43+n*6,57,7,6,ROCK)
				_eaves(43+n*6,54,10,6,roof,false)
		"qarluq":
			_flat(47,54,29,12,false)
			_flat(63,50,16,12,false)
			for x:int in [26,36,71]:
				tree(x,57,18)
		"shiwei_folk":
			_tent(50,53,31,false)
			box(30,54,40,3,DARK)
			for x:int in [38,58]:
				oval(x,56,5,5,DARK)
				oval(x,56,4,4,ROCK)
				line(x,51,x,60,TIMBER)
				line(x-5,56,x+5,56,TIMBER)
		"yenisei":
			_frame(58,55,39,12,TIMBER,DARK)
			_eaves(58,43,39,11,roof,false)
			for j in 4:
				box(38,45+2*j,40,1,Color("916f57"))
			box(47,44,6,11,DARK)


func paint(d:Dictionary) -> Image:
	place=d
	folk=d.folk
	dry=folk in WEST and folk!="tabari"
	camp=folk in NOMADS
	east=folk in EAST
	palms=folk in ["khmer","arabic"]
	rng.seed=int(d.seed)+482
	roof={"han":Color("485961"),"bohai":Color("344249"),"sillan":Color("815247"),
		"yamato":Color("514942"),"khmer":Color("936140"),"dali":Color("5e5950"),
		"persian":TEAL,"tabari":Color("985f46"),"norse":Color("775445"),
		"norse_gael":Color("506052"),"welsh":Color("54595b"),"pictish":Color("6a704b"),
		"cornish":Color("795f4d"),"cumbric":Color("51493c")}.get(folk,Color("91805a"))
	stucco={"sillan":Color("cba579"),"bohai":Color("b8b49a"),"yamato":Color("e2cfac"),
		"khmer":Color("aa8159"),"han":Color("d0b28b"),"norse":Color("9c7955"),
		"persian":Color("c79d76"),"arabic":Color("b99268"),"pictish":ROCK,
		"gaelic":Color("ac9872"),"dali":Color("9f8161")}.get(folk,PARCH)
	ground=Color("ae915f") if dry else (Color("888353") if camp or d.terrain=="farmland" else Color("75805d"))
	if d.epoch>0:
		roof=roof.lerp(Color("45424a"),0.13*int(d.epoch))
	_distance()
	for x:int in [8,17,58,83,157,175,224,243]:
		tree(x,59,rng.randi_range(8,15))
	gate=119+int(d.seed)%35-17
	bend=16 if gate<117 else -15
	river=folk in ["khmer","kimek_folk"] and d.port==0 and not d.coast
	var motif: String = d.get("motif","")
	if folk=="han" or motif in ["rajo","suzaku","balhae"]:
		gate=124
		bend=0
	var main_x:=gate
	var large:bool=d.seat
	for x:int in [25,62,87,155,214]:
		_building(x,57+int(x%4),rng.randi_range(16,23))
	if d.homes>0 or d.town or d.epoch>0:
		for x:int in [44,75,167,229]:
			_building(x,62,16+int(d.epoch)*2)
	if not Sites.backdrop(self,motif) and (large or d.homes>2):
		_landmark()
	if not Sites.palace(self,motif,main_x):
		if large:
			for s:int in [-1,1]:
				_building(main_x+31*s,57,22)
		_building(main_x,58,40 if large else 26,large)
	if not large and d.cult=="":
		_building(184,56,24)
	if d.cult!="" and not Sites.shrine(self,motif,186,56):
		_sanctuary(186,56)
	if Sites.entrance(self,motif,gate):
		pass
	elif d.fort>0:
		_rampart()
	elif camp:
		for x in range(5,112,8):
			box(x,61,1,7,TIMBER)
		box(5,64,105,1,DARK)
	for x:int in [6,38,88,156,207,237]:
		if x>165 and (d.coast or d.port>0 or river):
			continue
		tree(x,77,rng.randi_range(10,18))
	for x:int in [27,54,171,196,226]:
		if (x>180 and (d.coast or d.port>0 or river)) or (x==27 and d.mill):
			continue
		var width := rng.randi_range(20,26)
		if x<=54 and Sites.street_house(self,motif,x,79+(x%3)):
			continue
		_building(x,79+(x%3),width)
	if d.port>0 or d.coast:
		_dock()
	elif river:
		_water_edge()
	if d.homes>=3 or d.epoch==2:
		_building(78,77,18)
	_street()
	for n in 4:
		var x:=n*19
		for j in 5:
			line(x-6+4*j,98,x+3+4*j,89,ground.lerp(GILT,0.6 if n%2 else 0.3))
	for x:int in [1,13,45,68,151,236,247]:
		if x<151 or (not d.coast and d.port==0 and not river):
			oval(x,96,8,5,LEAVES)
			oval(x-2,93,5,3,HERB)
	return canvas
