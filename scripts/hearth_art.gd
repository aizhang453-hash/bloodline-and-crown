extends "res://scripts/folio_art.gd"
## 屋外就是本局的城镇。房间的布置、器皿和衣纹由支系和年代决定。
const Town := preload("res://scripts/townscape.gd")
const HOMES := {
	"anglo_saxon":"织机靠着木柱，纺线在炉边晾干。",
	"norse":"长屋两侧是木榻，屋中央留给火塘。",
	"norse_gael":"枝条编墙，略高的铺台沿过道排开。",
	"gaelic":"围着炉火，圆屋里摆开了筐篮与陶罐。",
	"pictish":"石墙挡风，火塘照着墙边的纺具。",
	"cornish":"石墙下堆着柴薪，炉上悬着锅。",
	"cumbric":"横梁下挂着线束，织机立在屋角。",
	"welsh":"大梁撑起屋顶，炉边晾着新织的布。",
	"arabic":"院子里透进天光，壁龛下摆着蓝彩浅碗。",
	"persian":"弧形门洞通向院子，案上摆着陶器。",
	"tabari":"斜梁下挂着稻束，竹筐搁在抬高的木板上。",
	"oghuz":"穹顶留出烟口，炉火旁铺开了毛毡。",
	"qarluq":"织毯挂在砖墙上，行囊已收进木箱。",
	"kimek_folk":"帐门朝着开阔处，绳索与鞍具挂在一旁。",
	"yenisei":"原木垒起屋墙，炉边放着铁锤和砧座。",
	"shiwei_folk":"毡帘卷起，帐边停着装运行李的木车。",
	"han":"院里有井，檐下放着舂米的杵臼。",
	"yamato":"苇帘遮住檐下日光，木地板上铺着编席。",
	"sillan":"屋外的井边放着水桶，檐下摆着陶器。",
	"dali":"木楼上晾着染布，竹筐里收着布匹。",
	"bohai":"窗下是砖台，灶火映亮了灰瓦和陶罐。",
	"khmer":"木柱架起高屋，编席上放着盛粮的陶罐。"
}


static func description(f: String, date: int) -> String:
	match f:
		"persian":
			if date>=950: return "院门外光线正好，白地深纹碗摆上了桌。"
		"sillan":
			if date>=1275: return "井沿放着木桶，屋里多了一只青瓷梅瓶。"
		"yamato":
			if date>=1400: return "帘下铺着编席，黑釉茶盏配朱漆盏托。"
		"han":
			if date>=1400: return "窗外是井栏，屋里的木案上摆着青花碗。"
		"khmer":
			if date>=1100: return "穿过挑空的木廊，能看见一排带盖陶罐。"
		"gaelic":
			if date>=1000: return "直墙下铺开木榻，炉旁仍留着盛粮的筐篮。"
		"anglo_saxon","welsh","cornish","cumbric","pictish","norse_gael","norse":
			if date>=1250: return "斜梁落在墙脚，敞开的火塘旁堆着柴薪。"
		"oghuz","shiwei_folk","kimek_folk":
			if date>=1250: return "帐门旁堆着包箱，花毡沿帐壁铺开。"
	return HOMES.get(f,HOMES.anglo_saxon)


var street: Image


func paint(d: Dictionary,date: int) -> Image:
	setup(d,date)
	street=Town.new().paint(d)
	street.convert(Image.FORMAT_RGBA8)
	var east := folk in Town.EAST or folk=="tabari"
	var camp := folk in ["oghuz","kimek_folk","shiwei_folk"]
	var court := folk in ["persian","arabic","qarluq"]
	_floor(east,camp,court)
	if east:
		_veranda()
	elif court:
		_patio()
	elif camp:
		_felt()
	else:
		_lodge()
	# 前景先留出人物双手，再摆下手中的活计。
	_daily_work()
	_foreground()
	return img


func _floor(east:bool,camp:bool,court:bool) -> void:
	img.fill(wall.darkened(0.38))
	box(0,57,W,31,wall.darkened(0.49))
	for i in 225:
		box(rng.randi_range(0,W),rng.randi_range(58,87),rng.randi_range(1,6),1,wall.darkened(rng.randf_range(0.4,0.6)))
	if east or court:
		for y:int in [58,62,68,76,86]:
			box(0,y,W,1,DARK)
			box(0,y+1,W,1,wall.darkened(0.23))
			for x in range(y%7*12,W,53):
				line(x,y,x+roundi((x-124)*0.028),y+5,DARK)
	if camp or court:
		for i in 24:
			var r := 83+2*i
			box(124-r,60+i,r*2,1,dye.darkened(0.21 if i%2 else 0.31))
			for s:int in [-1,1]:
				box(124+(r-5)*s,60+i,3,1,STRAW)
			if i in [2,4,18,21]:
				box(124-r+6,60+i,r*2-11,1,STRAW)
		for x in range(42,215,15):
			for s:int in [-1,1]:
				line(x-6,71,x,71+s*4,LIGHT)
				line(x+6,71,x,71+s*4,LIGHT)
			oval(x,71,3,1,TEAL)


func _view(x:int,w:int,top:int,foot:int,arch:=false) -> void:
	var middle:=x+w/2
	box(x-3,top-2,w+6,foot-top+4,INK)
	for i in w:
		var high := top
		if arch:
			var a := (i-w/2)*2.0/w
			high += roundi((1.0-sqrt(maxf(0.0,1-a*a)))*w*0.39)
			box(x+i,top-1,1,high-top+1,wall)
			box(x+i,high-2,1,2,OAK)
		img.blit_rect(street,Rect2i(124-w/2+i,high-3,1,foot-high),Vector2i(x+i,high))
	beam(x-3,foot,w+6,3,PINE)
	for i in range(0,20):
		var a:=x-i*2
		var y:=foot+4+i
		if y>=H: break
		for j in range(maxi(0,a),mini(W,a+w)):
			img.set_pixel(j,y,img.get_pixel(j,y).lerp(LIGHT,0.2-i*0.007))
	glow(middle,top+8,w/2,LIGHT,0.15)


func _weave(x:int,w:int) -> void:
	for j in range(9,57,3):
		for i in range(x,x+w,6):
			box(i,j,6,2,wall.darkened(0.36 if (j+i/6)%2 else 0.53))
	for i in range(x+6,x+w,12):
		box(i,9,1,48,OAK)


func _seat(x:int,width:int,c:Color) -> void:
	for i:int in [x+3,x+width-7]:
		beam(i,58,4,10)
	beam(x,55,width,6)
	box(x+3,51,width-6,4,c.darkened(0.38))
	box(x+3,51,width-6,2,c)
	for i in 4:
		box(x+5+i*6,53,2,2,LIGHT)


func _lodge() -> void:
	var stone := folk in ["pictish","cornish"] or (folk=="welsh" and year>=1250)
	var round_room := folk in ["gaelic","pictish"] and year<1000
	if stone:
		for row in 10:
			for x in range(-9*(row%2),W,19):
				var c := Color("736761").darkened(rng.randf_range(0.0,0.42))
				box(x,6*row,18,5,c)
				box(x,6*row,15,1,c.lightened(0.13))
	elif folk in ["norse","yenisei"] or year>=1250:
		for i in range(4,57,6):
			beam(0,i,W,6,wall.darkened(0.51))
	else:
		_weave(0,W)
	for x in [12,66,148,217]:
		beam(x,0,6,60,OAK.darkened(0.2))
	if round_room:
		for x in range(-99,390,49):
			line(x,31,125+(x-125)/3,-1,DARK,5)
			line(x,31,125+(x-125)/3,-1,PINE,1)
		beam(0,27,248,4)
	else:
		for x in [2,204]:
			line(x,1,x+39,33,DARK,7)
			line(x,2,x+39,34,PINE,2)
	if year>=1250:
		for s:int in [-1,1]:
			line(124+s*101,56,124+s*48,0,INK,9)
			line(124+s*102,56,124+s*49,0,OAK,6)
			line(124+s*102,57,124+s*49,1,PINE,1)
	beam(0,2,W,6)
	_view(79,31,24 if round_room else 12,57)
	beam(76,11,3,48)
	beam(109,11,3,48)
	if folk in ["norse","norse_gael","gaelic","pictish","welsh"]:
		_seat(5,65,dye)
		_seat(158,82,dye)
	if folk in ["anglo_saxon","cumbric","pictish","welsh"]:
		_loom(27)
	else:
		cloth(24,13,28,31,dye,folk!="cornish")
	_storage(212,53)
	_hearth(127)
	if folk!="yenisei":
		_bundle(193,69)


func _loom(x:int) -> void:
	for s:int in [0,33]:
		beam(x+s,16,3,51)
		line(x+s,19,x+s-9,64,OAK,2)
	beam(x-2,17,39,4,PINE)
	for j in range(4,32,2):
		box(x+j,21,1,34,STRAW if j%3 else PAPER)
		oval(x+j,55+(j%4),1,2,OAK.lightened(0.27))
	cloth(x+4,21,28,14,dye)
	beam(x-4,41,45,2,PINE)


func _storage(x:int,y:int) -> void:
	beam(x-19,y-21,39,3)
	for i in 3:
		pot(x-11+i*11,y-23,4,8+i%2*5,[OAK,STRAW,dye][i])
	pot(x,y,9,15,OAK)
	pot(x+12,y+1,5,8,PINE)


func _bundle(x:int,y:int) -> void:
	for j in range(4):
		beam(x+j*2,y-j*3,24-j*3,3,PINE.darkened(0.12*j))
		oval(x+1+j*2,y-j*3+1,2,1,STRAW)


func _hearth(x:int) -> void:
	fire(x,74)
	for y in range(6,41,4):
		box(x,y,1,4,INK)
		box(x+1,y,1,2,STEEL)
	for s:int in [-1,1]:
		line(x,40,x+s*11,52,INK,2)
		line(x,41,x+s*11,53,STEEL)
	pot(x,62,12,10,Color("565053"),"bowl")
	box(x-11,55,23,1,INK)
	box(x-6,61,13,1,RUST)
	for i in 21:
		var pos:=x-4+roundi(sin(i*0.4)*2)
		for j in 3:
			dot(pos+j,50-i,img.get_pixel(pos+j,50-i).lerp(PAPER,0.23-i*0.008))


func _patio() -> void:
	for y in 59:
		box(0,y,W,1,wall.darkened(0.43-y*0.005))
	for j in 8:
		for i in range(-5*(j%2),W,12):
			box(i,j*7,11,1,wall.darkened(0.2))
			box(i,j*7,1,6,wall.darkened(0.27))
	for x in [4,55,132,207]:
		beam(x,0,9,58,wall.darkened(0.25))
		for y in [5,9,52]:
			box(x-3,y,15,3,wall.darkened(0.5))
			box(x-2,y,13,1,LIGHT)
	_view(69,58,9,56,true)
	beam(0,1,W,5,OAK)
	for x in range(0,W,7):
		line(x,2,x+3,5,TEAL)
		line(x+3,5,x+6,2,STRAW)
	for x in [30,227]:
		oval(x,25,11,10,OAK)
		box(x-11,25,23,15,OAK)
		oval(x,26,9,9,DARK)
		box(x-9,25,19,14,DARK)
		pot(x,39,6,14,TEAL if folk=="persian" else PINE,"bottle",true)
		box(x-14,40,29,3,STRAW)
	cloth(149,11,49,34,dye)
	_seat(143,65,dye)
	beam(29,58,6,12)
	beam(87,58,6,12)
	beam(23,57,78,4,PINE)
	pot(39,56,6,14,TEAL,"bottle")
	pot(63,56,12,8,PAPER if folk=="arabic" or year>=950 else PINE,"bowl",true)
	pot(85,56,6,4,STRAW,"bowl")
	if folk=="qarluq":
		_chest(6,77)
		_bundle(180,71)
	elif folk=="arabic":
		for x in range(12,244,9):
			oval(x,48,3,3,wall.darkened(0.31))
			dot(x,48,LIGHT)
	_lantern(122,25)


func _lantern(x:int,y:int) -> void:
	box(x,4,1,y-4,DARK)
	oval(x,y+6,4,5,STRAW)
	box(x-2,y+3,5,7,LIGHT)
	box(x-5,y,11,2,DARK)
	box(x-4,y+11,9,2,DARK)
	glow(x,y+6,22,Color("ffe59e"),0.32)


func _chest(x:int,y:int) -> void:
	beam(x,y-16,39,15,OAK)
	beam(x-1,y-19,41,4,PINE)
	for j in [4,29]:
		box(x+j,y-18,4,17,DARK)
		for k in [3,9,15]:
			dot(x+j+1,y-k,LIGHT)
	box(x+17,y-15,5,6,STRAW)
	box(x+19,y-13,1,3,INK)


func _felt() -> void:
	# 木条格架和从烟圈斜下的椽，靠墙铺毡。
	box(0,4,W,54,wall.darkened(0.25))
	for x in range(-40,288,10):
		line(x,20,x+36,56,OAK,2)
		line(x,20,x-36,56,OAK,2)
		line(x,20,x+36,56,wall)
	for x in range(-22,284,19):
		var X := 122+(x-122)/5
		line(X,0,x,19,INK,4)
		line(X,0,x,19,OAK,3)
		line(X,0,x,19,PINE)
	oval(122,-1,27,6,DARK)
	oval(122,-1,21,4,Color("acc5bb"))
	beam(0,17,W,5,OAK)
	_view(68,43,22,58)
	for x in [62,112]:
		beam(x,18,5,42,PINE)
	cloth(12,24,40,26,dye,year>=1250)
	cloth(154,23,50,19,dye,year>=1250)
	_chest(16,68)
	for j in range(3):
		box(24+j*3,45-j*4,24,5,INK)
		box(25+j*3,46-j*4,22,3,TEAL if j%2 else RUST)
	if year>=1250:
		_chest(203,64)
	if folk=="shiwei_folk":
		oval(225,45,15,15,INK)
		oval(225,45,13,13,wall.darkened(0.39))
		for j in 8:
			line(225,45,225+roundi(14*cos(j*PI/4)),45+roundi(14*sin(j*PI/4)),PINE,2)
		oval(225,45,3,3,DARK)
	elif folk=="kimek_folk":
		for j in 3:
			oval(227,39,10-j*2,13-j*2,PINE)
			oval(227,39,9-j*2,12-j*2,DARK)
		beam(225,21,3,10)
	else:
		_storage(223,57)
	_hearth(128)


func _veranda() -> void:
	var lifted:=folk in ["dali","khmer","tabari"]
	var wide:=lifted or folk=="yamato"
	var wood:=OAK if wide else Color("71372a")
	if lifted:
		_weave(0,W)
	else:
		box(0,8,W,48,wall.lightened(0.04))
		for x in range(0,248,10):
			box(x,8,2,51,OAK.darkened(0.15))
		for y in range(14,55,9):
			box(0,y,W,1,wood)
	_view(50 if wide else 69,93 if wide else 67,8,54)
	beam(1,55,246,5,wood)
	beam(0,1,W,7,wood)
	for x in [6,44 if wide else 63,144 if wide else 137,205,238]:
		beam(x,7,6,55,wood)
		box(x-2,6,10,3,PINE)
		box(x-4,9,14,2,DARK)
		box(x-1,58,8,5,INK)
	if folk=="sillan" or folk=="han":
		for j in range(3):
			beam(93+j,53-j*3,26-j*2,4,Color("837463"))
		beam(94,28,3,19)
		beam(115,28,3,19)
		beam(91,27,31,3)
		box(105,29,1,13,DARK)
		pot(106,46,4,6,PINE,"basket")
	if folk=="yamato" or lifted:
		for x in [50,112]:
			for j in range(8,26 if x==50 else 20,2):
				box(x,j,31,1,STRAW)
				box(x,j+1,31,1,OAK)
			for k in [3,26]:
				box(x+k,8,1,18 if x==50 else 12,DARK)
	if folk=="dali":
		for x in [18,52,116]:
			cloth(x,10,22,32,BLUE)
	elif folk=="tabari":
		for x in [17,36,133]:
			for i in range(-5,6):
				line(x,8,x+i,34-i%3,STRAW if i%2 else LIGHT)
			box(x-3,15,6,2,RUST)
	elif folk=="khmer":
		for x in [56,125]:
			for j in 3:
				line(x,49,x-j*3,24+j*4,Color("486242"),2)
				line(x,48,x+j*4,25+j*3,Color("678553"),3)
	elif folk=="bohai":
		for y in range(42,66,4):
			for x in range(2+y%8,77,12):
				box(x,y,11,3,Color("797067"))
		box(18,51,21,13,DARK)
		fire(28,60)
		pot(29,43,10,8,STEEL.darkened(0.62),"bowl")
	else:
		_lantern(127,15)
	_storage(222,56)
	_mat(106,65)
	_mat(137,65)
	if folk=="han":
		pot(54,76,10,15,Color("897667"),"basket")
		line(51,68,61,32,DARK,4)
		line(51,68,61,32,STRAW,2)
	if folk in ["tabari","dali","khmer"]:
		pot(22,65,11,18,PINE,"basket")
		pot(45,69,9,13,STRAW,"basket")
	beam(78,68,5,8)
	beam(126,68,5,8)
	beam(74,65,60,4)
	pot(88,64,7,12,TEAL,"bottle")
	if folk=="yamato" and year>=1400:
		box(100,62,15,3,RUST)
		pot(107,61,6,5,DARK,"bowl")
	else:
		pot(107,64,9,7,PAPER if folk=="han" and year>=1400 else OAK,"bowl",folk=="han" and year>=1400)
	if folk=="sillan" and year>=1275:
		pot(127,64,7,20,Color("74a191"),"bottle",true)
	elif folk=="khmer" and year>=1100:
		for x:int in [20,42,127]:
			pot(x,65,8,14,OAK)
			oval(x,51,6,2,PINE)
			oval(x,49,2,1,STRAW)


func _mat(x:int,y:int) -> void:
	for i in 16:
		var r := 21+i/2
		box(x-r,y+i,r*2,1,STRAW if i%2 else PINE)
		for s:int in [-1,1]:
			box(x+r*s,y+i,3,1,dye)


func _worker(x:int,y:int,standing:=false) -> void:
	# 侧身坐姿，袖子随手臂从肩到手分成两截，脚收在衣摆下。
	var skin:=Color("cc8e64")
	if standing:
		oval(x,y+18,15,2,DARK)
		for j in 23:
			var a:=7+j/5
			box(x-a,y-7+j,a*2,1,dye.darkened(0.11))
			box(x+3,y-7+j,a-3,1,dye.darkened(0.38))
			dot(x-4-j/6,y-7+j,dye.lightened(0.2))
		box(x-11,y+14,22,1,STRAW)
		box(x-11,y+16,19,2,INK)
	else:
		oval(x,y,19,3,INK)
		oval(x+4,y-11,9,11,INK)
		oval(x-4,y-4,16,5,dye.darkened(0.34))
		line(x+1,y-6,x-12,y-9,dye.lightened(0.2),3)
		line(x-1,y-3,x-11,y-6,dye.darkened(0.1),2)
	oval(x+2,y-13,8,10,dye)
	box(x-6,y-15,16,11,dye)
	oval(x-4,y-27,6,7,INK)
	box(x-9,y-28,7,7,skin)
	box(x-10,y-25,3,2,skin)
	box(x-8,y-26,2,1,INK)
	dot(x-9,y-22,RUST)
	box(x-4,y-23,4,5,skin)
	line(x-6,y-21,x,y-16,PAPER,2)
	line(x+4,y-16,x-2,y-11,dye.darkened(0.4),5)
	line(x-2,y-11,x-13,y-14,dye.lightened(0.12),4)
	box(x-16,y-14,4,3,skin)
	if folk in Town.EAST:
		oval(x,y-34,4,3,INK)
		line(x-5,y-30,x+2,y-33,STRAW)
		if folk=="dali":
			for j in 4:
				line(x-11,y-30-j,x+2,y-27-j,BLUE if j!=1 else PAPER)
	elif folk in Town.WEST or folk=="qarluq":
		for i in 5:
			line(x-10,y-30-i,x+2,y-27-i,PAPER if i%2 else wall)
		line(x+1,y-30,x+5,y-21,wall,3)
	elif folk in Town.NOMADS:
		oval(x-4,y-34,6,4,OAK)
		box(x-12,y-32,16,3,STRAW)
	else:
		if folk in ["norse_gael","norse","pictish"]:
			for i in range(5):
				oval(x+1+i,y-29+i*3,2,2,OAK if i%2 else INK)
			box(x+4,y-15,4,2,STRAW)
			return
		oval(x-3,y-32,6,3,PAPER)
		line(x,y-34,x+6,y-19,wall,4)
		line(x,y-34,x+7,y-20,PAPER,2)


func _spindle() -> void:
	line(162,65,146,49,PAPER)
	line(143,44,151,64,STRAW,2)
	for j in 4:
		oval(146+j,49+j*2,3,2,PAPER)
	oval(151,65,4,1,PINE)
	pot(148,81,8,8,PINE,"basket")
	for i in 3:
		oval(143+i*4,72+i%2,3,2,PAPER)


func _anvil() -> void:
	beam(138,71,21,8)
	box(139,68,19,4,INK)
	box(142,65,12,5,INK)
	box(134,62,23,4,INK)
	box(134,62,23,1,STEEL)
	line(160,65,148,55,PINE,2)
	line(145,59,151,51,INK,4)
	line(146,59,152,51,STEEL)


func _foreground() -> void:
	for x in [0,238]:
		beam(x,0,10,H,DARK)
		for y in [1,13,21,68]:
			box(x,y,10,3,INK)
			box(x+3,y,3,1,PINE)
	pot(226,90,16,30,OAK if folk not in Town.WEST else TEAL,"jar",true)
	pot(210,89,8,15,PINE,"basket")
	pot(11,88,10,18,OAK)
	for i in 6:
		line(12,69,5+4*i,36+rng.randi_range(0,15),STRAW)
	beam(9,82,59,7,DARK)
	pot(31,81,9,6,wall,"bowl",true)
	# 近处压暗，保留火光、窗口与手上动作的亮度。
	for i in 15:
		for x in [i,W-1-i]:
			for y in H:
				dot(x,y,img.get_pixel(x,y).lerp(INK,(15-i)*0.035))


func _daily_work() -> void:
	match folk:
		"yenisei":
			_worker(177,77)
			_anvil()
		"han":
			_worker(74,57,true)
			line(52,65,61,33,PINE,3)
			line(52,65,61,33,LIGHT)
			box(56,44,5,3,Color("d19a66"))
			_mat(181,62)
			pot(177,70,17,10,PINE,"basket")
			oval(177,59,16,2,PAPER)
			_bundle(139,76)
		"dali","welsh","norse","qarluq":
			_worker(190,58,true)
			cloth(150,45,25,28,BLUE if folk=="dali" else dye)
			line(153,44,175,44,STRAW)
			box(172,44,4,3,PAPER)
			pot(142,81,13,9,PINE,"basket")
			for j in 3:
				oval(135+j*7,71+posmod(j,2),5,2,[PAPER,dye,STRAW][j])
		"khmer","sillan","bohai","tabari":
			_worker(181,74)
			pot(159,76,11,10,PINE,"basket")
			oval(159,65,9,2,LIGHT)
			line(169,61,154,58,PINE,2)
			for j in 8:
				dot(154+j%4,59+j/2,PAPER)
			pot(136,81,9,6,STRAW,"bowl")
		"arabic","persian","yamato":
			_worker(181,74)
			beam(124,67,48,3,PINE)
			for i in [127,165]: beam(i,71,4,7)
			line(131,64,146,66,DARK,2)
			line(146,66,162,62,DARK,2)
			line(131,58,146,61,PAPER,4)
			line(146,61,161,57,PAPER,4)
			for j in 3:
				line(133,58+j*2,143,60+j*2,OAK)
				line(148,61+j*2,158,58+j*2,OAK)
			line(158,61,167,55,DARK)
			pot(128,66,3,6,INK)
		"pictish","cornish","shiwei_folk","kimek_folk":
			_worker(185,75)
			beam(145,72,25,4)
			pot(156,71,10,15,dye,"jar",true)
			line(170,63,158,60,STRAW,2)
			pot(139,81,6,7,TEAL)
		_:
			_worker(177,77)
			_spindle()
