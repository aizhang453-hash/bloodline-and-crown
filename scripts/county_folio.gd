extends "res://scripts/folio_art.gd"
## 只制作画样，不向世界里添人，也不取用玩家、军队和人物的随机序列。
const Home := preload("res://scripts/hearth_art.gd")
const Town := preload("res://scripts/townscape.gd")
const PAGES := ["民居","衣冠","武备"]
static var cache := {}


static func equipment(f:String,date:int) -> String:
	match f:
		"yamato":
			return "tachi" if date>=1150 else "longbow"
		"khmer":
			return "hook" if date>=1150 else "spear"
		"han","dali","sillan","bohai":
			return "east"
		"arabic","persian","tabari":
			return "sabre" if date>=1250 else "round"
		"oghuz","qarluq","kimek_folk","yenisei","shiwei_folk":
			return "mounted"
		"norse","norse_gael":
			if date<1100:
				return "axe"
		"anglo_saxon","welsh","cornish","cumbric":
			if date>=1337:
				return "longbow"
	return "sword" if date>=1150 else "spear"


static func caption(d:Dictionary,date:int,page:int) -> String:
	if page==0:
		return Home.description(d.folk,date)
	if page==1:
		return "左边是平民的常服，右边是贵族的衣饰。"
	var gear := equipment(d.folk,date)
	return {
		"tachi":"太刀略带弧度，刀刃朝下悬挂。",
		"longbow":"长弓斜倚木架，旁边备着一束羽箭。",
		"hook":"曲刃长兵与长矛靠在小盾旁。",
		"spear":"长矛立在架边，木盾中央装着盾脐。",
		"east":"长矛立在中间，两边是弓和箭囊。",
		"round":"直剑与圆盾并列，盾面嵌着金属饰钉。",
		"sabre":"弯刀挂在架上，圆盾边缘饰有一圈细纹。",
		"mounted":"短弓挂在架旁，箭囊里露出一排箭羽。",
		"axe":"斧刃在外侧展开，旁边立着包边木盾。",
		"sword":"长剑有横格护手，旁边的盾牌下端收尖。"
	}[gear]


static func texture(d:Dictionary,date:int,page:int) -> Texture2D:
	# 存一张近景快照。不会因领地反复切换而无限积累。
	var key:=[page,date,d.values()] if page==0 else [page,date,d.folk,d.seed]
	if not cache.has(key):
		if cache.size()>=36:
			cache.erase(cache.keys()[0])
		var img:Image = Home.new().paint(d,date) if page==0 else new().display(d,date,page)
		cache[key]=ImageTexture.create_from_image(img)
	return cache[key]


func display(d:Dictionary,date:int,page:int) -> Image:
	setup(d,date)
	for x in range(0,W,8):
		beam(x,0,8,H,Color("4e3330") if x%3 else Color("553f34"))
	for y:int in [3,79]:
		beam(0,y,W,5,DARK)
	if page==1:
		for j in 4:
			var x:=31+j*62
			_niche(x,j>=2)
			_example(x,"noble" if j>=2 else "",j%2!=0,false)
		beam(122,1,4,H-2,PINE)
	else:
		_niche(33,false)
		_niche(215,true)
		_example(33,"",false,true)
		_example(215,"noble",false,true)
		_rack(equipment(folk,year))
	beam(0,80,W,7,DARK)
	box(0,80,W,1,STRAW)
	return img


func _niche(x:int,rich:bool) -> void:
	var c:=dye if rich else wall.darkened(0.34)
	cloth(x-26,4,52,73,c,rich)
	glow(x,38,47,Color("edb476"),0.36 if rich else 0.22)
	beam(x-29,3,58,3,PINE)


func _example(x:int,rank:String,female:bool,armed:bool) -> void:
	var dna:=Portrait.random_dna(rng,folk)
	var who:={"culture":folk,"age":32,"rank":rank,"female":female,"garb":int(year>=1200)+int(year>=1350),"year":year,"armed":armed,"dna":dna}
	var sample:=Portrait.make(who)
	sample.resize(60,70,Image.INTERPOLATE_BILINEAR)
	img.blend_rect(sample,Rect2i(0,0,60,70),Vector2i(x-30,10))


func _rack(gear:String) -> void:
	for x:int in [70,174]:
		beam(x,9,4,70,OAK)
		oval(x+2,8,3,2,STRAW)
		beam(x-4,77,12,2,PINE)
	for y:int in [18,54]:
		beam(69,y,110,5,OAK)
		for x in range(72,178,13):
			oval(x,y+2,1,1,LIGHT)
		if y==18:
			for x:int in [94,151]:
				box(x,22,2,10,INK)
				box(x,32,4,2,PINE)
	match gear:
		"axe","spear","hook":
			_pole(82,67,"spear")
			_pole(164,180,gear)
			_shield(123,47,20 if gear=="hook" else 26,false,false)
		"sword":
			_blade(83,11,false,true)
			_shield(139,43,24,false,true)
		"sabre","round":
			_blade(85,12,gear=="sabre",true)
			_shield(138,46,26,true,false)
		"mounted","east","longbow","tachi":
			_arrows(153 if gear!="tachi" else 162)
			if gear=="east":
				_pole(118,114,"spear")
			if gear=="tachi":
				for i:int in [99,136]:
					box(i,22,2,44,DARK)
					box(i,32,3,3,STRAW)
					box(i,57,3,3,STRAW)
				_blade(116,32,true,false)
				_blade(116,57,true,false)
			else:
				_bow(99 if gear=="longbow" else 94,gear=="longbow")
				if gear=="mounted":
					_blade(122,11,true,true)


func _pole(x:int,base:int,kind:String) -> void:
	line(x,12,base,79,INK,4)
	line(x,12,base,79,PINE,2)
	line(x,12,base,79,STRAW)
	if kind=="spear":
		for i in 17:
			var a:=mini(i/3,16-i)
			box(x-a,4+i,2*a+1,1,INK)
			box(x-a,4+i,a,1,STEEL)
			dot(x,4+i,PAPER)
	else:
		for j in 13:
			var edge:=x+10+mini(j,12-j)/2
			var start:=x-3+mini(6,j*j/8)
			if kind=="hook":
				start=x+j*2/3
				edge=x+14-j/2
			box(start,8+j,edge-start,1,STEEL.darkened(0.25))
			box(edge-1,8+j,2,1,PAPER)
		if kind=="hook":
			line(x+8,20,x+6,27,STEEL,3)
	for j in 4:
		box(x-1,20+j*2,5,1,DARK)


func _shield(x:int,y:int,r:int,metal:bool,kite:bool) -> void:
	var panel:=STEEL.darkened(0.27) if metal else dye
	for i in range(-r,r+1+(9 if kite else 0)):
		var a:=roundi(sqrt(maxi(0,r*r-mini(i*i,r*r))))
		if kite:
			a=r if i<0 else maxi(1,r-i*i/44)
		box(x-a-1,y+i,2*a+3,1,INK)
		for j in range(-a,a+1):
			var c:=panel
			if absi(j)>a-2 or (kite and i<-r+3):
				c=STRAW
			elif metal:
				if posmod(i*i+j*j,120)<18:
					c=STEEL
			elif (i<0)==(j<0):
				c=wall
			if j%6==0 and not metal and absi(j)<a-3:
				c=c.darkened(0.22)
			dot(x+j,y+i,c.lightened(0.12) if i+j<0 else c.darkened(0.18))
	if not kite:
		for j in 18:
			var a := j*TAU/18.0
			oval(x+roundi((r-4)*cos(a)),y+roundi((r-4)*sin(a)),1,1,LIGHT)
		oval(x,y,8,8,INK)
		oval(x,y,7,7,STEEL.darkened(0.32))
		oval(x-2,y-2,4,4,STEEL)
		oval(x-3,y-4,2,1,PAPER)
	else:
		for k in [-4,4]:
			line(x-r+3,y-8+k,x,y+5+k,PAPER,2)
			line(x+r-3,y-8+k,x,y+5+k,PAPER,2)


func _blade(x:int,y:int,bent:bool,up:bool) -> void:
	# 横向刀刃向下，纵向剑柄在上。
	for i in 68:
		var t:=maxi(0,i-19)
		var a:=t*t/250 if bent else 0
		var w:=maxi(0,mini(3,(68-i)/2))
		var c:=STEEL if i>=19 else (OAK if i%3 else STRAW)
		if i<4 or i in [16,17,18]:
			c=STRAW
			w=4 if i<4 else (7 if bent else 11)
		for j in range(-w,w+1):
			var shade:=c.lightened(0.45) if j==w else (c.darkened(0.37) if j<0 else c)
			if up:
				dot(x+a+j,y+i,shade)
			else:
				dot(x-34+i,y+a+j,shade)


func _arrows(x:int) -> void:
	for j in range(-9,10,4):
		var h:=10+posmod(j,8)
		line(x+j,h,x+j/2,64,STRAW)
		for k in range(0,9):
			box(x+j-1,h+k,3,1,PAPER if k%3 else STEEL)
	for j in 40:
		var a := 11-j/8
		box(x-a-1,j+31,a*2+2,1,INK)
		box(x-a,j+31,a*2,1,OAK)
		box(x-a+2,j+31,a,1,PINE)
		if j in [2,5,33,35]:
			box(x-a,j+31,a*2,1,STRAW)


func _bow(x:int,straight:bool) -> void:
	var high:=35 if straight else 30
	for j in range(-high,high+1):
		var f:=absf(j/float(high))
		var w:=roundi(25.0-24.0*f*f) if straight else roundi(20.0-13.0*f+6*sin(f*5.7))
		if f>0.83 and not straight:
			w+=roundi(32.0*(f-0.83))
		box(x-w-1,43+j,5,1,INK)
		box(x-w,43+j,3,1,PINE if absi(j)>6 else RUST)
		dot(x-w,43+j,LIGHT)
		dot(x-1 if straight else x-9,43+j,PAPER)
		if absi(j)==high:
			line(x-w,43+j,x-1 if straight else x-9,43+j,PAPER)
