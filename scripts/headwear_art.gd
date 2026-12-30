extends RefCounted
## 与胡须同层，头饰跟随头部运动。每个人的式样只由本人的资料决定。
const Armor := preload("res://scripts/armor_art.gd")
const EAST := ["han","yamato","bohai","sillan","dali","khmer"]
const WEST := ["arabic","persian","tabari"]
const STEPPE := ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]
const THREAD := [Color("734038"), Color("42566b"), Color("405e57"), Color("785e49"), Color("674653")]
const FELT := [Color("754c39"), Color("445669"), Color("5c5c45"), Color("603e34"), Color("615342")]


static func apply(p) -> void:
	if p.age < 16:
		return
	if p.armed:
		Armor.new(p).helmet(p)
		return
	var folk: String = p.folk
	if folk not in EAST and folk not in WEST and folk not in STEPPE:
		folk = p.culture
	var cut := posmod(int(p.dna.style) + (int(p.seed) >> 3) + int(p.garb), 4)
	var metal := Color("bd9a5c") if p.rank == "king" else (Color("b9ac92") if p.rank == "noble" else Color("906945"))
	var cloth: Color = THREAD[posmod(int(p.dna.cloth) + int(p.seed) + int(p.garb), THREAD.size())]
	if _local_hair(p,folk,cut,metal,cloth):
		return
	if folk == "khmer":
		_khmer_knot(p,cut,metal)
		return
	if folk in ["han","sillan"] and not p.female:
		_futou(p,folk,cut)
		return
	if folk in EAST:
		if p.female:
			_coiffure(p, folk, cut, metal, cloth)
		else:
			_cap(p, folk, cut, metal, cloth)
	elif folk in STEPPE:
		_felt(p, folk, cut, metal)
	elif folk in WEST:
		_wrap(p, folk, cut, metal, cloth)
	elif p.female and p.culture in ["gaelic","norse","norse_gael"]:
		if cut != 0 and p.rank != "king":
			_plait(p, metal, cloth)
	elif p.female and p.culture in ["anglo_saxon","welsh"] and cut == 1:
		_flower(p, 78 + int(p.turn), 28, metal, cloth)
	if folk in EAST or folk in STEPPE or folk in WEST:
		_court(p,folk,metal,cloth)
	else:
		_island_crown(p,cloth,metal)


static func _stroke(p, x: int, y: int, u: int, v: int, c: Color) -> void:
	var n := maxi(1, maxi(absi(u - x), absi(v - y)))
	for i in n + 1:
		p.px(x + roundi(float((u - x) * i) / n), y + roundi(float((v - y) * i) / n), c)


static func _gem(p, x: int, y: int, c: Color) -> void:
	for j in range(-2,3):
		for i in range(-2,3):
			var d := absi(i) + absi(j)
			if d <= 2:
				p.px(x+i,y+j,c.darkened(0.47) if d==2 else (c.lightened(0.42) if i+j<0 else c))


static func _flower(p, x: int, y: int, metal: Color, c: Color) -> void:
	for d in [Vector2i(-3,0), Vector2i(3,0), Vector2i(-2,-3), Vector2i(2,-3), Vector2i(0,3)]:
		_gem(p, x + d.x, y + d.y, metal)
	_gem(p,x,y,c)


## 发髻的亮面沿盘发方向弯曲，随发色一起变灰。
static func _bun(p, x: int, y: int, w: int, h: int, lean: int) -> void:
	var hair: Array = p.hair
	for j in range(-h, h+1):
		var t := float(j) / h
		var r := roundi(w * sqrt(maxf(0.0,1.0 - t*t)))
		var dx := roundi(t * lean)
		for i in range(-r, r+1):
			var k := 1 if i < 1 and j < h/2 else 2
			var lock := posmod(i - int(t*t*4) + dx, 5)
			if lock == 0 and i < w/2 and j < 2:
				k = 0
			elif lock == 4:
				k = mini(k + 1, 3)
			if absi(i) == r or j > h - 3:
				k = 3
			p.px(x+i+dx, y+j, hair[k])


static func _locks(p, braided: bool, metal: Color, cloth: Color) -> void:
	for s: int in [-1,1]:
		var x := 60 + s * (roundi(p.rx) + 3)
		var end := 89 + int(p.seed) % 6 if braided else 100
		for y in range(32, end):
			var bend := (1 if (y / 3) % 2 == 1 else 0) if braided else int(sin(y * 0.08))
			var w := 3 if braided else mini(6, (end-y)/3)
			var mid := x + s * (bend - maxi(0, 48-y)/4)
			if not braided:
				mid -= s * maxi(0, y-78)/2
				if y <= 84:
					mid = 60 + s * maxi(absi(mid-60), 17 + w)
			for i in range(-w, w+1):
				var k := 3 if absi(i) == w else 1
				if absi(i) < w:
					k = 1 + int(posmod(i + (y if (y/4)%2 == 0 else -y), 5) < 2) if braided else (0 if i == -2 else (2 if i > 1 else 1))
				p.px(mid+i,y,p.hair[k])
		if braided:
			_stroke(p,x-3,end-3,x+3,end-3,metal)
			_stroke(p,x-3,end-2,x+3,end-2,cloth)
			_gem(p,x,end,metal)


static func _plait(p, metal: Color, cloth: Color) -> void:
	var hw := mini(24,roundi(p.rx)+2)
	for i in range(-hw, hw+1):
		var y := 24 + i*i/52
		for j in range(6):
			var c: Color = p.hair[0 if posmod(i+j,5) == 0 else 2]
			if j == 0 or j == 5:
				c = p.hair[3]
			elif posmod(i-j,5) < 2:
				c = cloth.lightened(0.16)
			p.px(60+i,y+j,c)
	_gem(p,60-hw+2,26+(hw-2)*(hw-2)/52,metal)


static func _coiffure(p, folk: String, cut: int, metal: Color, cloth: Color) -> void:
	var origin := 60 + int(p.turn)
	var s := -1 if cut % 2 == 1 else 1
	match folk:
		"yamato":
			_locks(p,false,metal,cloth)
			if p.year >= 1185 and cut >= 2:
				_bun(p,origin,22,13,6,s)
			return
		"dali":
			_wrap(p,folk,cut,metal,cloth)
			return
		"sillan":
			_bun(p,origin,17,17,9,s*2)
			_plait(p,metal,cloth)
		"bohai":
			_bun(p,origin+s*8,17,15,9,-s*4)
			_locks(p,true,metal,cloth)
		_:
			if p.year < 907 and p.rank != "":
				_bun(p,origin+s*5,15,13,11,-6*s)
				_bun(p,origin,24,18,6,s*2)
				# 取敦煌壁画常见的顶梳和两鬓梳，保留发髻轮廓。
				for edge: int in [-1,0,1]:
					var at := origin+edge*16
					var high := 23 if edge else 14
					var r := 5 if edge else 7
					for i in range(-r,r+1):
						var rim := high-4+i*i*r/80+i*edge/2
						_stroke(p,at+i,rim,at+i,high+i*edge/2,metal.darkened(0.28))
						p.px(at+i,rim,metal.lightened(0.24))
						if i%3==0:
							p.px(at+i,rim+1,cloth)
				_stroke(p,origin-s*21,16,origin-s*9,23,metal)
				_gem(p,origin-s*21,16,metal)
				return
			elif cut < 2 and p.age < 40:
				for side: int in [-1,1]:
					_bun(p,origin+side*13,17,10,10,-side*4)
			else:
				_bun(p,origin+s*3,15,12+cut,10,-4*s)
				_bun(p,origin-s*4,21,15,6,s*2)
	# 横簪压在发髻的根部，侧边缀花或垂珠。
	var x := origin+s*19
	_stroke(p,origin-s*18,25,x,16,metal.darkened(0.4))
	_stroke(p,origin-s*18,24,x,15,metal)
	if p.rank != "" and (cut != 0 or p.rank == "king"):
		_flower(p,x,16,metal,cloth)
	else:
		_gem(p,x,16,metal)
	if p.rank == "king" or p.garb == 2:
		_stroke(p,x+s*3,17,x+s*3,30,metal)
		_gem(p,x+s*3,30,Color("95a38b"))


## 帽脚随年代变形。边缘保留一像素缝线，形制按史料分期近似。
static func _futou(p, folk: String, cut: int) -> void:
	var korea := folk == "sillan"
	var x := 60 + int(p.turn)
	var ming: bool = not korea and p.year >= 1368 and p.rank != ""
	var upturned: bool = ming and p.rank == "king"
	var stiff: bool = p.year >= 960 and p.rank != ""
	var raised: bool = not korea and p.year >= 907 and p.year < 960
	var short: bool = p.year >= (1270 if korea else 1368)
	var dye := Color("383437") if p.rank == "" else Color("292831" if korea else "242329")
	var ink := dye.darkened(0.48)
	var light := dye.lightened(0.13)
	for s: int in [-1,1]:
		if upturned:
			# 早期翼善冠两角向上，角端偏尖。
			for j in range(18):
				var half := 1+mini(3,j/3)
				var mid := x+s*(16-j/5)
				_stroke(p,mid-half,j+3,mid+half,j+3,ink)
				_stroke(p,mid-half+1,j+3,mid+half-1,j+3,dye)
				p.px(mid+s*(half-1),j+3,light)
			continue
		if ming:
			for i in range(20):
				var w := roundi(4.0*sqrt(maxf(0.0,1.0-pow((i-10)/10.0,2))))
				for j in range(-w,w+1):
					p.px(x+s*(20+i),25+j,ink if absi(j)==w else (light if j==1-w else dye))
			continue
		var length := (14 if short else (29 if p.rank=="king" else 26)) if stiff else (16 if raised else 12)
		for i in range(length):
			var mid := 25 - (i/5 if short else 0)
			if not stiff:
				mid = 27 - i*i/15 if raised else 25 + i*i/(7 if korea else 10)
			var w := (2 if not short else 4) if stiff else 3
			if i >= length-2:
				w -= i-length+3
			for j in range(-w,w+1):
				p.px(x+s*(20+i),mid+j,ink if absi(j)==w else (light if j==-1 else dye))
	for i in range(-26,27):
		var t := absi(i)
		var top := (9 if korea else 11) + t*t/45
		if not stiff and not korea:
			top += maxi(0,4-t/2) + (cut%2)*i/11
		if stiff and t < 16:
			top = 6 + i*i/63
		if ming:
			top = 6+i*i/36 if t<=19 else 17+(t-19)*(t-19)/6
		var brim := 36 - i*i/130
		for j in range(top,brim+1):
			var c := dye if i>3 else dye.lightened(0.065)
			var fold := 24 - i/5 if not stiff else 20+i*i/190
			if ming:
				fold = 17+i*i/92
			if j == fold-1 or j==brim-3:
				c = light
			if j in [fold,top,brim]:
				c = ink
			if korea and p.rank != "" and j == brim-2 and i%3==0:
				c = dye.lightened(0.22)
			p.px(x+i,j,c)


static func _khmer_knot(p, cut: int, metal: Color) -> void:
	var x := 60 + int(p.turn)
	_bun(p,x,22,17,10,0)
	_bun(p,x,14,10+cut,10,1)
	var cord := metal if p.rank != "" else Color("78523c")
	for i in range(-13,14):
		var y := 18-i*i/62
		p.px(x+i,y,cord.darkened(0.4))
		p.px(x+i,y-1,cord)
		if p.rank!="" and i%3==0:
			p.px(x+i,y-1,Color("dfd0b5"))
	if p.rank!="" and p.year>=900:
		for i in range(-23,24):
			var y := 30 + i*i/98
			for j in range(4):
				p.px(x+i,y-j,metal.darkened(0.32) if j==0 else metal.lightened(0.17 if j==2 else 0))
		for offset: int in [-16,-8,0,8,16]:
			_gem(p,x+offset,25+offset*offset/98,metal)


## 帽耳与侧带留在头部的活动范围之内，日常装束只缝一道帽缘。
static func _cap(p, folk: String, cut: int, metal: Color, cloth: Color) -> void:
	if cut == 0 and p.rank != "king":
		return
	var ink := Color("242224")
	var side := Color("424248")
	var x := 60 + int(p.turn)
	for s: int in [-1,1]:
		var base := 60 + s*19
		if folk == "yamato":
			_stroke(p,x+s*8,7,x+s*6,22,ink)
			_stroke(p,x+s*6,22,base,30,ink)
			_stroke(p,x+s*7,7,x+s*5,22,side)
		else:
			for i in range(-2,3):
				_stroke(p,base+3*s,26+i,base+9*s,42+i,cloth if i<1 else cloth.darkened(0.4))
		for j in range(23):
			var y := 31 - j*j/112
			p.px(x+s*j,y,cloth.lightened(0.16))
			p.px(x+s*j,y+1,ink)
	if p.rank == "king" or (p.rank == "noble" and cut >= 2):
		_gem(p,x,29,metal)


static func _felt(p, folk: String, cut: int, metal: Color) -> void:
	var cloth: Color = FELT[STEPPE.find(folk)]
	if p.female:
		cloth = cloth.lerp(THREAD[int(p.dna.cloth)%5], 0.48)
	if p.female and (cut != 0 or p.age < 30):
		_locks(p,true,metal,cloth)
	var fur := Color("b5a082") if p.age >= 40 or cut < 2 else Color("7b6858")
	var width := 5 + (cut % 3)*2
	var x := 60 + int(p.turn)
	for i in range(-30,31):
		var t := absi(i)
		var edge := 37 - t / 6
		if folk == "shiwei_folk":
			edge += t/7
		elif folk == "qarluq":
			edge += t/12
		var peak := 5 + int(pow(t*0.18,1.9))
		if folk == "shiwei_folk" or cut == 2:
			peak = mini(peak,8 + i*i/62)
		elif folk == "yenisei":
			peak = mini(peak,6 + t/2)
		for y in range(peak,edge):
			var c := cloth.lightened(0.09) if i < 0 else cloth.darkened(0.14)
			if absi(t - (y-5)/2) <= 1:
				c = cloth.darkened(0.35) if t < (y-5)/2 else cloth.lightened(0.17)
			if folk == "qarluq" and y < edge-width and t <= 12 and absi(y - (16+t/2)) < 2:
				c = metal.darkened(0.2)
			if folk == "kimek_folk" and y < edge-width and t in [2,3]:
				c = cloth.lightened(0.25)
			if y >= edge-width:
				c = fur.darkened(0.14 * float(posmod(i*3+y*2+int(p.seed),4)))
				if y == edge-width:
					c = cloth.darkened(0.35)
			if y == peak or y == edge-1:
				c = Color("352a24")
			p.px(60+i,y,c)
	if folk == "yenisei" or (folk=="oghuz" and cut==1):
		var point := 20 if cut == 0 else -20
		_stroke(p,60+point,24,60+point*3/2,7,metal.darkened(0.3))
		for i in range(13):
			var at := 60 + point*3/2 - signi(point)*i/2
			for j in range(-2,3):
				if absi(j) <= mini(2,i/2):
					p.px(at+j,6+i,Color("ad9375") if j<0 else Color("735547"))
	if p.rank == "king" or p.female:
		_gem(p,x,35-width,metal)
		if cut > 0:
			for s: int in [-1,1]:
				_stroke(p,x+s*24,30,x+s*27,46+cut,metal.darkened(0.1))
				_gem(p,x+s*27,46+cut,metal)


static func _wrap(p, folk: String, cut: int, metal: Color, cloth: Color) -> void:
	var s := -1 if cut % 2 == 0 else 1
	var base := cloth
	if folk == "arabic":
		base = Color("bcae94") if cut < 2 else Color("514e4d")
	elif folk == "tabari":
		base = Color("47605a") if cut < 2 else Color("735449")
	elif folk == "dali":
		base = Color("43566a")
	var w := roundi(p.rx)+6 if p.female else 28
	var top := 13 if p.female else 10
	if folk == "dali":
		top = 8
	for i in range(-w,w+1):
		var t := absi(i)
		var roof := top + i*i/50
		if folk=="persian" or folk=="dali":
			roof = top + i*i/80 - s*i/6
		var edge := 30 + t/5
		for y in range(roof,edge):
			var slope := s*i if y < edge-7 else -s*i
			var pleat := posmod(y + int(slope*0.25),6)
			var c := base.darkened(0.055*pleat + maxf(0.0,i/150.0))
			if pleat == 0:
				c = base.lightened(0.19)
			if folk == "dali" and (y == edge-6 or y == edge-5):
				c = Color("9f5a4f") if (i+y)%3 else metal
			if folk == "arabic" and cut>0 and y >= edge-7 and y < edge-4:
				c = Color("423834") if cut==1 else cloth
			if y == edge-2:
				c = metal if p.rank == "king" or folk == "dali" else base.lightened(0.24)
			if y == edge-1 or y == roof:
				c = base.darkened(0.5)
			p.px(60+i,y,c)
	var x := 60+s*(w-6)+int(p.turn)
	if folk == "persian" and p.female:
		_flower(p,x,27,metal,cloth)
	elif p.rank == "king" or cut == 3 or folk == "dali":
		_gem(p,x,27,metal)
	if p.female and (p.garb > 0 or p.rank == "king" or folk == "dali"):
		_stroke(p,x,27,x+4*s,43,metal)
		_gem(p,x+4*s,44,metal.lightened(0.12))


## 海岛诸国的冠箍从窄带到带叶冠，普通晚期帽有向一侧折下的帽顶。
static func _island_crown(p, cloth: Color, metal: Color) -> void:
	var age := clampi(p.garb,0,2)
	var x := 60 + int(p.turn)
	var half := roundi(p.rx) + 2
	var north: bool = p.folk in ["norse","norse_gael","danelaw"]
	if p.rank == "":
		if age==0 or p.female:
			return
		for i in range(-half,half+1):
			var peak := 11 + i*i/51 if age==1 else 10 + i*i/100 - i/4
			var brim := 33 + i*i/99
			for y in range(peak,brim+1):
				var c := cloth if i<4 else cloth.darkened(0.28)
				if y >= brim-7:
					c = cloth.lightened(0.16 if i<4 else 0.04)
				if y in [peak,brim,brim-8]:
					c = cloth.darkened(0.55)
				p.px(x+i,y,c)
		return
	if p.rank != "king" and age==0:
		return
	var king: bool = p.rank=="king"
	var h := 3 + age if king else 2
	for i in range(-half,half+1):
		var base := 34 + i*i/175
		var s := metal if king else cloth
		for j in range(-h,2):
			var c := s if i < 12 else s.darkened(0.22)
			if j==-h:
				c = metal.lightened(0.25)
			if j==1:
				c = s.darkened(0.48)
			p.px(x+i,base+j,c)
	if king and age>0:
		for dx: int in [-20,-11,0,11,20]:
			var height := 6 + age*3 - absi(dx)/5
			for j in range(height):
				var w := maxi(1,4-j/2) if north else 1+mini(absi(j-height/2)/2,2)
				_stroke(p,x+dx-w,31-j,x+dx+w,31-j,metal)
				p.px(x+dx-w,31-j,metal.lightened(0.3))
			if not north:
				_gem(p,x+dx,31-height,metal)
	for dx: int in [-15,0,15]:
		_gem(p,x+dx,33+dx*dx/175,cloth if king else metal)


## 在帽身之外加官阶式样，避免同一时期宫廷人物和普通人使用相同的装饰。
static func _court(p, folk: String, metal: Color, cloth: Color) -> void:
	var period := clampi(p.garb,0,2)
	var x := 60 + int(p.turn)
	var king: bool = p.rank=="king"
	if p.female and folk=="han" and p.year<907:
		return
	if p.female and folk=="yamato" and p.year < 1185:
		return
	if p.rank=="" or not king and period==0:
		return
	if folk in WEST or folk=="dali":
		var side := 1 if folk in ["arabic","dali"] else -1
		var pin := x + side*15
		for i in range(4+period*4):
			var y := 25-i
			var w := mini(2,1+i/4)
			_stroke(p,pin+side*i/3-w,y,pin+side*i/3+w,y,metal if i%3==0 else cloth)
		_gem(p,pin,25,metal)
		if king:
			_flower(p,pin,25,metal,cloth)
	elif folk in STEPPE:
		for s: int in [-1,1]:
			var at := x+s*(14+period*2)
			_stroke(p,at,29,at+s*4,23-period*3,metal)
			_gem(p,at+s*4,23-period*3,metal)
			if king:
				_gem(p,at,29,cloth)
	elif p.female:
		for s: int in [-1,1]:
			var at := x+s*12
			_stroke(p,at,22,at+s*(7+period*2),11,metal)
			_gem(p,at+s*(7+period*2),11,metal)
			if king:
				_flower(p,at+s*(7+period*2),11,metal,cloth)
	elif folk!="khmer":
		var h := 6+period*2
		for j in range(0,h):
			var w := (6 if king else 4)-j/4
			_stroke(p,x-w,24-j,x+w,24-j,metal if j in [0,h-1] else cloth)
		_gem(p,x,24-h/2,metal)


static func _local_hair(p,folk:String,cut:int,metal:Color,cloth:Color) -> bool:
	var x:=60+int(p.turn)
	if not p.female and folk in WEST:
		if folk=="arabic" and p.rank=="king" and p.year<950:
			_round_cap(p,x,Color("393943"),metal,true)
			return true
		if folk=="tabari" and p.rank=="":
			_round_cap(p,x,Color("544135"),cloth,false)
			return true
	if folk=="han" and p.female and p.year>=1050 and p.year<1279 and p.age<33 and p.rank!="king":
		for s:int in [-1,1]:
			var at:=x+s*(roundi(p.rx)+4)
			_stroke(p,at,38,at,74,p.hair[2])
			_bun(p,at,78,7,9,-s*2)
			for j in 22:
				var r:=6.0-j*0.24
				p.px(at+roundi(cos(j*0.51)*r),78+roundi(sin(j*0.51)*r),p.hair[0])
			_stroke(p,at-4,70,at+3,70,cloth)
		_flower(p,x+18,24,metal,Color("ba6357"))
		return true
	if p.rank=="":
		if not p.female and p.year>=1350 and folk not in EAST and folk not in WEST and folk not in STEPPE:
			_wool(p,x,cloth)
			return true
		if folk=="yamato" and p.female and p.year>=1185:
			_bun(p,x-4,22,12,7,cut-2)
			_stroke(p,x-16,24,x+12,21,cloth)
			return true
		if folk=="dali" and p.female:
			_wrap(p,folk,cut,Color("7087a5"),cloth)
			for i in range(-19,21,5):
				var y:=26+absi(i)/5
				_stroke(p,60+i-1,y,60+i+1,y,Color("ece2c7"))
				_stroke(p,60+i,y-1,60+i,y+1,Color("ece2c7"))
			return true
	if p.year>=1270 and p.rank!="" and folk in ["persian","tabari","shiwei_folk","qarluq","oghuz","kimek_folk","yenisei"]:
		if folk in STEPPE:
			_felt(p,folk,cut,metal)
		else:
			_wrap(p,folk,cut,metal,cloth)
		if p.female:
			for s:int in [-1,1]:
				_gem(p,x+s*18,27,metal)
				for j in 6:
					var pos:=x+s*(20+j)
					var y:=30+j*3
					_stroke(p,pos,y,pos+1,y+1,Color("e6dcbf"))
		else:
			var at:=x+17
			for j in range(21):
				var w:=mini(3,mini(j,20-j)/2)
				var u:=at+j/2
				var y:=24-j
				_stroke(p,u-w,y,u+w,y,Color("d7cab0") if j%4 else cloth)
				p.px(u,y,Color("60473b"))
			_gem(p,at,25,metal)
		_court(p,folk,metal,cloth)
		return true
	return false


static func _round_cap(p,x:int,c:Color,thread:Color,tall:bool) -> void:
	for i in range(-30,31):
		var upper:=4+i*i/58 if tall else 11+i*i/42
		var lower:=35+absi(i)/8
		for y in range(upper,lower):
			var k:=c.darkened(0.21) if i>10 else c
			if i in [-14,-13,-4]:
				k=c.lightened(0.10)
			if y==upper or y==lower-1 or absi(i)==30:
				k=c.darkened(0.58)
			elif y>=lower-6:
				k=thread if tall and y==lower-4 else c.lightened(0.17 if y==lower-6 else 0.04)
			p.px(x+i,y,k)


static func _wool(p,x:int,cloth:Color) -> void:
	var half:=roundi(p.rx)+7
	for j in range(8,112):
		var w:=mini(half,9+(j-8)*2)+maxi(0,j-87)/2
		var opening:=0 if j<33 else (maxi(19,half-10) if j<45 else half-6)
		if j>77:
			opening=maxi(9,opening-(j-77)/2)
		for i in range(-w,w+1):
			if absi(i)<opening: continue
			var edge:=w-absi(i)
			var c:=cloth.darkened(0.19 if i>0 else 0.0)
			if edge==0 or absi(i)==opening: c=Color("302829")
			elif absi(i)==opening+2 or edge==5: c=cloth.lightened(0.24)
			elif edge<5 or j<12: c=cloth.darkened(0.39)
			p.px(x+i,j,c)
