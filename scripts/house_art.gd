extends "res://scripts/atlas_art.gd"
## 学舍看实际求学地，庄园看本家的设施。小景绘制独立取色，不推进世界的随机数。
const Ware := preload("res://scripts/period_goods.gd")
const LANDSCAPE := {
	"arabic":"arches","persian":"arches","tabari":"arches",
	"oghuz":"pasture","qarluq":"pasture","kimek_folk":"pasture","yenisei":"pasture","shiwei_folk":"pasture",
	"khmer":"basin","dali":"basin",
	"han":"hall","bohai":"hall","sillan":"hall","yamato":"coast",
	"norse":"fjord","norse_gael":"fjord"
}


static func setting(w: World, p: Person, win: Dictionary) -> Array:
	var tab: int = win.tab
	var place := w.activities.home(p)
	if tab == 4:
		place = w.service.s.classes.get(win.get("detail",""),{}).get("at",place)
	elif tab == 5:
		var seat := String(win.get("detail","")).get_slice("@",0)
		if w.by_id.has(seat):
			place = seat
	var culture: String = w.by_id.get(place,{}).get("folk",p.culture)
	var branch: String = w.cultures.all.get(culture,{}).get("line",culture)
	var era:=int(w.cultures.all.get(culture,{}).get("era",0))
	var scene: String = branch+":"+str(era) if Cultures.LocalLore.LINES.has(branch) else "islands"
	# 只在题材切换时改缓存键，避免每年缓存一份相同的画。
	var year:=w.today/GameDate.YEAR_DAYS
	if tab==3 and Ware.DATES.has(branch) and year>=Ware.DATES[branch]:
		scene+=":"+str(Ware.DATES[branch])
	elif tab==3 and branch=="arabic" and year>=1000:
		scene+=":1000"
	elif branch=="khmer" and year>=880:
		scene+=":880"
	elif branch=="han" and year>=886:
		scene+=":886"
	var wings: Array = w.service.s.wings.get(p.house,[]) if tab == 3 else []
	return [scene,tab,wings]


func make(scene: String,tab: int,wings: Array,year:=867) -> Texture2D:
	brush.seed = 867 + absi(hash(scene.get_slice(":",0)))
	img.fill(Color("554336"))
	var folk:=scene.get_slice(":",0)
	var scene_key:=scene
	if Cultures.LocalLore.LINES.has(folk):
		_skyline(folk,int(scene.get_slice(":",1)),int(scene.get_slice(":",2)) if scene.count(":")>=2 else year)
		scene=LANDSCAPE.get(folk,"islands")
	else:
		match scene:
			"arches": skyline()
			"pasture": picture("steppe")
			"hall": picture("orient")
			"basin": _asian("khmer",year)
			"coast": _asian("yamato",year)
			"fjord": _islands(true)
			_: _islands(false)
	# 三面开窗，远处保留学舍所在城镇的天际线。
	var wood := "613f31" if scene in ["hall","coast"] else "4a3a2e"
	for x in [0,368]:
		block(x,0,22,82,"2f2823")
		block(x+3,0,13,80,wood)
		block(x+5,0,2,73,"926944")
		for y in [1,13,59]:
			block(x-4,y,30,4,"312823")
			block(x-3,y+1,28,1,"af8c55")
		for j in 24:
			var width := int(32*pow(1.0-float(j)/24,2))
			block(x+20 if x == 0 else x-width,j,width,1,wood)
	block(0,0,390,4,"382d26")
	block(0,4,390,2,"8f6a44")
	if tab == 3 and "stud" in wings:
		steed(260,52,"9a7650","455e60")
	_tabletop()
	if tab == 3:
		_estate(wings,folk)
		var ware:=Ware.piece(folk,int(scene_key.get_slice(":",2)) if scene_key.count(":")>=2 else year)
		if ware!="":
			Ware.put(self,88,81,ware)
	elif tab == 4 and folk=="khmer":
		_leaf_bundle()
		_leaves(108,57,true)
		_leaves(114,73,false)
		block(313,69,29,12,"382e26")
		block(315,68,25,5,"7c6751")
		block(318,69,19,3,"21221d")
		stroke(284,79,315,53,"452f23",3)
		stroke(289,75,315,53,"b08b57")
	elif tab == 4 and folk in ["han","sillan","yamato"]:
		_copying(folk)
	elif tab == 4 and folk == "yenisei":
		_forge_desk()
	elif scene == "pasture" and tab == 4 and folk not in ["qarluq","shiwei_folk"]:
		_bow()
	else:
		_pages(scene,tab)
		if tab == 4 and folk in ["qarluq","cornish"]:
			_counting_board()
	return ImageTexture.create_from_image(img)


func _water(top: int) -> void:
	for y in range(top,90):
		block(0,y,390,1,"517070" if y%4 else "6d8078")
	for i in 110:
		block(brush.randi_range(0,380),brush.randi_range(top+1,88),brush.randi_range(2,16),1,["b3aa86","3f5c5f","809386"][i%3])


func _islands(north: bool) -> void:
	hill()
	if north:
		for x in [54,225,302]:
			for i in 42:
				block(x-i,8+i,2*i+1,1,"626c6b" if i>13 else "cccbbb")
				block(x-i,8+i,i,1,"7e8781" if i>11 else "dcd8be")
	_water(54)
	for x in [48,92,143,269,311,344]:
		var y := 38+int(x%7)
		block(x-17,y,34,17,"997855")
		for n in 5:
			block(x-16+n*7,y+2,2,14,"5d4634")
		for i in 15:
			block(x-i-5,y-14+i,11+2*i,1,"574534" if north else "514c42")
			block(x-i-5,y-14+i,i+5,1,"846446" if north else "736659")
		block(x-4,y+6,8,10,"382e29")
		if not north and x in [48,269]:
			tower(x+9,y-21)
	stroke(163,65,201,65,"463528",3)
	stroke(158,60,165,66,"654b33",2)
	stroke(199,66,210,58,"654b33",2)
	stroke(184,22,184,65,"493629",2)
	for i in 26:
		var x := 169+roundi(3*sin(i/9.0))
		block(x,26+i,30,1,"d9c69d")
		for j in 3:
			block(x+2+j*10,26+i,4,1,"915446" if north else "587170")


## 窗外采用同一组庭院。各地细节与推定范围见 docs/考证宫室.md。
func garden(folk:String,year:int) -> Image:
	brush.seed=867+absi(hash(folk))
	_asian(folk,year)
	return img


func _pond(x:int,y:int,w:int,h:int,bank:bool) -> void:
	for j in range(-h,h+1):
		var r:=roundi(w*sqrt(maxf(0,1-pow(float(j)/h,2))))
		var a:=x-r+roundi(5*sin(j*0.35))
		var n:=2*r+2
		if bank:
			block(a-3,y+j,n+7,2,"a39b77" if j%2 else "bdb394")
		block(a,y+j,n,1,"577372" if j%3 else "657d78")
		for i in range(a+8+j%6,a+n-7,27):
			block(i,y+j,5,1,"879588" if (i+j)%4==0 else "506967")


func _tang() -> void:
	# 含元殿前高台与两阁。将轴线上远近不同的景物压进一幅横景。
	_gate(195,25,122)
	for x in [108,282]:
		_gate(x,36,61)
	_walls(33,42,325)
	for j in 6:
		block(168-j*4,42+j*2,55+j*8,2,"b6a88d" if j%2 else "81705a")
	for x in [55,335]:
		_gate(x,25,39)
		_gate(x,39,57)
	_water(55)
	for x in [108,195,282]:
		for j in 15:
			var r:=13+j/2
			block(x-r,55+j,2*r+1,1,"aa9475" if j%3 else "89755d")
			for s in [-1,1]:
				block(x+r*s-2,52+j,4,3,"c8b799")
				if j%7==0:
					block(x+r*s-1,47+j,3,8,"ddcdab")


func _garden_hall(x:int,y:int,bays:int) -> void:
	var w:=bays*10
	var a:=x-w
	block(a,y,2*w,13,"49372b")
	for j in bays:
		block(a+5+j*20,y+3,12,10,"8a7154")
		for k in 4:
			block(a+6+j*20+k*3,y+3,1,10,"5f503f")
	for i in bays+1:
		block(a+i*20,y,3,17,"593f2e")
		block(a+i*20,y,1,16,"ad845b")
	for j in 12:
		var r:=w-13+j*2
		block(x-r,y-12+j,2*r+1,1,"5b4e40" if j%3 else "79654c")
		block(x-r,y-12+j,2,1,"a59275")
	block(a-11,y,2*w+23,2,"352d25")
	block(a-4,y+13,2*w+11,2,"a67e55")


func _heian() -> void:
	_firs([32,60,138,154,241,250,327,350],45)
	_pond(112,54,80,14,true)
	_pond(314,51,43,11,false)
	block(184,52,101,7,"7c7356")
	block(184,54,101,4,"5a7571")
	_garden_hall(105,25,5)
	_garden_hall(225,37,3)
	for j in range(24,363,9):
		if j<175 or j>300:
			block(j,66,2,6,"534334")
			block(j-1,67,9,1,"a08860")


func _wolji() -> void:
	_ridges([[37,22],[224,12],[310,18]])
	_firs([35,47,60,122,154,241,292,353],43)
	_water(43)
	for x in 390:
		var h:=roundi(3*sin(x*0.11)+2*cos(x*0.043))
		block(x,37,1,6+h,"696e4e")
		block(x,42+h,1,2,"aa9979")
	for x in [66,194,313]:
		var w:=90 if x==194 else 49
		_gate(x,26,w)
		for s in [-1,1]:
			var a:int=x+w/4*s
			for j in 7:
				block(a+s*(j/3)-2,7+j,j/2+2,1,"334745")
				block(a+s*(j/3)-2,7+j,1,1,"859280")
		block(x-w/2-3,43,w+6,2,"89775c")
	# 曲岸、三岛与近岸石砌直线。
	for x in [46,183,341]:
		var y:int=51 if x==183 else 56
		for j in range(-4,5):
			var r:=18-absi(j)*2
			block(x-r,y+j,2*r,1,"63704b" if j<2 else "8a8068")
		_firs([x-5,x+1],y)
		for i in 3:
			block(x-11+3*i,y+5+i*2,20-i*2,1,"485d57")
	block(18,46,10,24,"8e826a")
	block(18,66,359,4,"988a70")


func _roluos(year:int) -> void:
	_palms()
	for x in [26,114,218,295]:
		_hut(x,34+x%6,38,11)
	if year>=880:
		# 神牛寺仅在远处出现。错开前后两排，露出共用砖台。
		block(133,36,118,8,"74503d")
		block(127,43,139,6,"8d5a42")
		for row in [0,1]:
			for i in 3:
				var x:int=147+i*42+row*15
				var y:int=36+row*8
				var h:=14 if i==1 else 11
				block(x-9,y-h,19,h,"8c5039")
				block(x-8,y-h,15,h,"bb9975")
				block(x-4,y-h+3,8,h-3,"57372d")
				for j in 4:
					var r:=10-2*j
					block(x-r,y-h-4*j-3,2*r+1,4,"9c694c")
					block(x-r,y-h-4*j-3,2*r-4,3,"d6bd95")
					block(x-r-1,y-h-4*j,2*r+3,1,"764438")
				block(x-1,y-h-19,3,4,"b79d80")
	else:
		_hut(162,30,43,14)
	_pond(88,58,60,11,false)
	_pond(293,57,55,10,false)
	for j in 16:
		block(154-j*2,49+j,79+4*j,1,"9d8057" if j%3 else "b09a71")
	block(20,63,355,5,"5b7772")
	block(20,68,355,2,"90835f")


func _palms() -> void:
	for x in [40,66,118,261,318,338]:
		stroke(x,52,x-4,22,"66523e",3)
		for i in range(-3,4):
			stroke(x-4,22,x-4+i*5,14+absi(i)*3,"354b38",3)
			stroke(x-4+i*5,14+absi(i)*3,x-4+i*6,20+absi(i)*3,"536544",2)


func _tabletop() -> void:
	for i in 3:
		var y := 70+i*7
		block(0,y,390,7,"4c3528")
		block(0,y+1,390,5,"70513c")
		block(0,y+1,390,1,"94714e")
		for j in 30:
			block(brush.randi_range(0,385),y+brush.randi_range(2,5),brush.randi_range(1,18),1,"624330")


func _pages(scene: String, tab: int) -> void:
	var east := scene in ["hall","coast","basin"]
	for j in 3:
		codex(25+j%2*4,74-j*10,["434f54","804b37","535d42"][j])
	for j in 29:
		block(114-j/4,57+j,155+j/2,1,"d8c096" if j<26 else "987752")
	for j in 12:
		for i in 4:
			block(121+j*12,60+5*i,2 if east else brush.randi_range(4,10),3 if east else 1,"6c4c38")
	if east:
		stroke(295,76,323,30,"392b23",4)
		stroke(295,76,323,30,"bb8b4e",2)
		stroke(291,81,296,74,"262625",3)
		block(309,72,34,10,"2a2924")
		block(312,73,29,3,"464540")
	else:
		quill(298,76)
	if tab == 5:
		block(238,65,17,14,"9a4933")
		block(242,62,9,7,"b2904c")
		block(241,76,12,1,"dcad73")
	else:
		lamp(355,53)


func _bow() -> void:
	for x in range(42,173):
		var y := 58+int(pow((x-107)/14.0,2))
		block(x,y,2,4,"513d2d")
		block(x,y+1,2,1,"d7b578")
	stroke(42,80,172,80,IVORY)
	block(95,57,19,5,"443630")
	for i in 3:
		var y := 68+i*6
		stroke(217,y,351,y-4,"e4bc7b",2)
		for j in range(6):
			block(222+j,y+2-j/2,10,1,"974a36")
		stroke(349,y-6,358,y-3,"53544d",2)


func _estate(wings: Array,folk:String) -> void:
	if "library" in wings and folk in ["han","sillan","yamato"]:
		_scrolls()
	elif "library" in wings and folk=="khmer":
		_leaf_bundle()
	elif "library" in wings:
		for j in 4:
			codex(42+j%2*3,74-j*10,["5e4132","46565a","873e34","4f5e48"][j])
	if "guest" in wings:
		lamp(341,53)
		lamp(303,55)
	# 祖宅的钥匙与地契始终留在桌上。
	for j in 3:
		block(129-j*3,61+j*6,103+j*8,13,"684935")
		block(129-j*3,61+j*6,101+j*8,10,"d3bd90")
		disc(129-j*3,66+j*6,4,"ae9067")
	block(189,61,9,23,"8b4231")
	disc(193,73,7,"673627")
	disc(193,72,5,"ad6643")
	disc(243,69,7,"423324")
	disc(243,68,6,"d5ac60")
	disc(243,68,3,"584237")
	block(249,67,29,4,"c3974e")
	block(249,67,29,1,"f2d69a")
	for x in [269,275]:
		block(x,70,3,5,"8c643a")

## 文化与地方志共用一套支系。岭、林、屋舍前后分层，窗框和案上器物最后覆盖。
func _ridges(peaks: Array,snow:=false) -> void:
	for peak in peaks:
		var x:int=peak[0]
		var y:int=peak[1]
		for i in 52-y:
			var reach:=i+i/4
			block(x-reach,y+i,reach*2+1,1,"acae9f" if snow and i<10 else "515f5e")
			block(x-reach,y+i,reach+int(sin(i*0.4)*2),1,"dad8c2" if snow and i<13 else "748079")


func _firs(xs:Array,y:int) -> void:
	for x in xs:
		var n:=brush.randi_range(13,27)
		block(x,y-n/2,3,n/2+1,"493f2d")
		for i in n:
			var d:=1+i/4-(i%6)/3
			block(x-d,y-n+i,2*d+1,1,"354a3b")
			block(x-d,y-n+i,d,1,"526347" if i%4 else "677254")


func _walls(x:int,y:int,n:int) -> void:
	block(x,y,n,12,"615b4b")
	for j in 4:
		for i in range(x+(3*j)%7,x+n-7,8):
			block(i,y+j*3,7,2,"9d9277" if (i+j)%3 else "81745e")
	block(x-1,y-1,n+2,2,"b6a884")


func _docks(x:int,y:int,n:int) -> void:
	for i in range(x+4,x+n,12):
		block(i,y-2,4,18,"4f3e30")
		block(i,y,1,13,"a28861")
	block(x,y,n,4,"604937")
	for i in range(x,x+n,6):
		block(i,y-1,5,3,"ab8c62")


func _hut(x:int,y:int,n:int,depth:int,red:=false) -> void:
	# 山墙位于左侧，明暗两面沿屋脊铺茅。
	var u:=x+depth
	block(x+4,y-1,n+depth*2-8,16,"49382c")
	block(x+6,y,depth*2-10,13,"bd9d6b")
	block(u-3,y+3,7,12,"302a23")
	for i in range(x+depth*2,x+n+depth*2-11,8):
		block(i,y+1,6,12,"977448")
		block(i,y+2,5,2,"49392f")
		block(i+1,y+7,3,3,"624632")
	for i in depth:
		var v:=y-depth+i
		block(u-i,v,n+2*i,1,"573931" if red else "514231")
		block(u-i+1,v,2*i,1,"8c714e")
		block(u+i,v,n-2,1,("985648" if red else "9c7f57") if i%4 else ("78433a" if red else "776243"))
		for j in range(2,n-4,7):
			block(u+i+j,v,2,1,"b97c57" if red else "baa070")
		block(u-i,v,2,1,"d2b57b")
		block(u+i,v,2,1,"4e3d2d")
	block(x-2,y,n+2*depth+3,2,"49352a")


func _round_house(x:int,y:int,r:int) -> void:
	block(x-r+4,y,2*r-8,12,"8a6e4d")
	for i in range(-r+7,r-4,5):
		block(x+i,y,2,11,"604831")
	block(x-5,y+2,10,10,"392e29")
	for i in r:
		block(x-i,y-r+i,i*2+1,1,"654b36")
		block(x-i,y-r+i,i+3,1,"a48452" if i%4 else "8f7147")
		for j in range(1,i,4):
			block(x-j,y-r+i,1,1,"c2a266")
	block(x-r,y,2*r,2,"49362a")


func _forge_desk() -> void:
	# 冶铸课的铁砧、小锤和成排铁料。
	for y in 7:
		block(66-y*2,56+y,73+y*3,1,"8d9188" if y<2 else "475052")
	block(81,62,48,12,"384140")
	block(72,74,66,6,"373b39")
	block(76,74,34,2,"73766d")
	stroke(151,83,217,59,"4b352a",6)
	stroke(152,82,217,58,"b08a55",2)
	for i in 12:
		block(202+i,49-i/3,11,23,"606a69" if i<8 else "333d3d")
	for j in 3:
		for i in 5:
			block(251+j*8-i,57+j*7+i,62,1,"878983" if i<2 else "474944")


func _counting_board() -> void:
	block(213,56,111,31,"453729")
	block(215,58,107,27,"b39161")
	for row in 4:
		block(218,61+row*6,101,1,"7a5c40")
		for i in 9:
			var x:=222+7*i+(30 if i>row+3 else 0)
			disc(x,61+row*6,3,"583e31")
			disc(x,60+row*6,2,"925344" if i%2 else "45615b")
	for i in 6:
		disc(174+i*7,65+i%2*10,4,"7a5136")
		disc(174+i*7,64+i%2*10,3,"cfab64")


func _western(folk:String) -> void:
	if folk=="norse":
		_islands(true)
		return
	hill()
	match folk:
		"anglo_saxon":
			for x in [31,78,242,288]:
				_hut(x,40+x%5,25,12)
			_hut(123,42,73,20,true)
			tower(137,17)
			_walls(54,54,99)
			_walls(233,54,103)
		"gaelic":
			_water(57)
			for x in [62,149,237,323]:
				_round_house(x,45,21)
			_round_house(184,43,29)
			for i in 40:
				var n:=i*8
				var y:=49+roundi(sin(float(i)*PI/40)*11)
				_walls(38+n,y,9)
			_docks(165,57,49)
		"welsh":
			_ridges([[41,13],[144,29],[232,10],[329,17]])
			_firs([62,74,160,170,251,328,344],54)
			for j in 3:
				var y:=28+j*12
				_hut(253-j*75,y,41,14,j==1)
				_walls(234-j*75,y+13,96)
			_round_house(65,53,20)
			_hut(273,52,42,14)
		"cornish":
			_water(48)
			for x in [20,69,241,288]:
				_hut(x,45,29,13)
				_walls(x+5,47,44)
			for i in 2:
				var x:=95+i*184
				for y in 38:
					block(x-y/9,20+y,11+y/5,1,"564d42")
					block(x-y/9,20+y,7+y/7,1,"a89c81" if y%4 else "807566")
				for j in 11:
					disc(x+4+j*2,18-j,1+j/4,"a69c8c")
			_docks(53,57,80)
			_docks(243,57,85)
		"cumbric":
			_ridges([[92,16],[180,9],[260,21]])
			_water(54)
			for x in [41,274]:
				_hut(x,39,44,15,true)
				tower(x+16,16)
			_docks(94,49,205)
			for i in range(96,297,18):
				block(i,41,3,10,"553e30")
			block(94,42,205,2,"78543a")
		"pictish":
			_ridges([[66,11],[209,22],[284,9]],true)
			_firs([26,44,53,134,141,237,242,275,335,351],53)
			for x in [68,163,289]:
				_round_house(x+40,52,17)
				for j in 36:
					block(x-j/5,17+j,23+j*2/5,1,"514d41")
					block(x-j/5+1,17+j,15+j/5,1,"9c947d" if j%4 else "736e5b")
				block(x+6,40,7,13,"302a25")
				_walls(x-14,54,70)
		"norse_gael":
			_water(50)
			for x in [24,101,237,296]:
				_hut(x,34+x%9,43,14,true)
			_docks(37,55,107)
			_docks(254,55,76)
			_round_house(78,48,24)
			_round_house(276,46,21)
			for i in 7:
				block(132+i*3,51+i,122-i*6,1,"6a4836" if i<4 else "473328")
			block(194,12,2,40,"51392c")
			for i in 8:
				block(173+i*6,18,6,27,"d5c29e" if i%2 else "90493a")
			stroke(122,36,136,52,"53372e",3)
			stroke(266,36,252,52,"53372e",3)


func _gate(x:int,y:int,width:int,red:=false) -> void:
	# 低矮正脊、檐下木柱、逐道瓦垄。
	var a:=x-width/2
	block(a,y,width,16,"522f26")
	block(a+1,y+1,width-3,12,"b9966e")
	for u in range(a+4,a+width-3,10):
		block(u,y,3,15,"833f31")
		block(u+1,y+3,1,10,"b16b49")
		block(u+4,y+4,4,7,"453e34")
		block(u+5,y+4,1,7,"826446")
	block(x-5,y+2,11,14,"312827")
	block(a-2,y+15,width+4,2,"b1a281")
	for j in range(-width/2-10,width/2+11):
		var u:=absi(j)
		var edge:=maxi(0,u-width/2+3)
		var ridge:=maxi(0,u-width/4)
		var top:=y-14+mini(10,ridge/2)
		var down:=y-edge*edge/36
		var hue:=("954e39" if red else "415654") if j%4 else ("b47150" if red else "617575")
		block(x+j,top,1,down-top+1,hue)
		block(x+j,top-1,1,2,"333a36")
		block(x+j,down,1,2,"262e2c")
		block(x+j,down+2,1,1,"ae824d")
	block(a+6,y+3,width-12,1,"8e5438")


func _asian(folk:String,year:=867) -> void:
	hill()
	if folk=="khmer":
		_roluos(year)
		return
	if folk=="han" and year>=663 and year<886:
		_tang()
		return
	match folk:
		"han":
			for x in [60,119,267,325]:
				_gate(x,38,58)
			_gate(193,24,84)
			_gate(193,41,114)
			_walls(23,53,344)
			for i in 6:
				block(162-i*3,53+2*i,63+6*i,2,"c3ae8a" if i%2 else "736452")
			for x in [57,329]:
				_gate(x,48,41,true)
		"sillan": _wolji()
		"bohai":
			_ridges([[74,17],[190,7],[291,12]],true)
			_firs([26,32,42,63,110,155,204,224,247,307,345,359],49)
			_walls(29,45,331)
			for x in [77,190,311]:
				_gate(x,31,46)
				_gate(x,46,60)
			for i in range(23,364,6):
				block(i,55,4,13,"695139")
				block(i,53,2,12,"aa8055")
		"yamato": _heian()
		"dali":
			_ridges([[56,12],[127,27],[231,12],[274,20],[328,8]],true)
			_water(55)
			for x in [35,103,228,291]:
				var y:int=30+x%10
				_hut(x,y,36,15,x%3==1)
				_docks(x+3,y+15,59)
				stroke(x+26,y+15,x+15,y+30,"bf9a68",3)
			_firs([28,78,158,211,302,345],63)


func _mudwall(x:int,y:int,width:int,h:int) -> void:
	block(x,y,width,h,"6a4d39")
	block(x+2,y,width-11,h-2,"b19064")
	block(x+1,y,width-7,2,"dac396")
	for j in range(x+4,x+width-10,8):
		block(j,y+5,3,4,"5b4331")
		block(j,y+5,3,1,"6a503b")
		block(j,y+9,3,1,"c7ab7a")
	for i in 14:
		block(brush.randi_range(x+2,x+width-5),brush.randi_range(y+10,y+h-2),2,1,"93724d")


func _courtyard(x:int,y:int) -> void:
	_mudwall(x-23,y,47,42)
	block(x-19,y+4,31,37,"535f55")
	block(x-17,y+6,27,35,"ae9064")
	for i in 12:
		var reach:=mini(12,roundi(sqrt(1.0*i)*3.7))
		block(x-4-reach,y+7+i,2*reach+1,1,"503e31")
	block(x-16,y+19,25,23,"523b2f")
	block(x-13,y+20,17,22,"322924")
	for j in range(4,42,5):
		block(x-20,y+j,2,2,"a59a71")
		block(x+12,y+j,2,2,"a59a71")


func _persia(folk:String) -> void:
	if folk=="arabic":
		skyline()
		return
	hill()
	if folk=="tabari":
		_ridges([[82,10],[242,19],[340,18]])
		for x in range(21,365,15):
			disc(x,brush.randi_range(23,44),brush.randi_range(9,19),"42543a")
			disc(x-4,brush.randi_range(32,44),10,"667342")
		_water(53)
		for x in [40,150,254]:
			_hut(x,28+x%9,43,17)
			_docks(x+3,43+x%9,71)
		for i in range(20,370,6):
			stroke(i,65,i+2,57,"929252",2)
	else:
		_ridges([[84,16],[201,21],[310,16]])
		for x in range(22,360,28):
			_mudwall(x,brush.randi_range(29,40),36,24)
		for i in range(28,372,25):
			disc(i+10,42,10,"675342")
			disc(i+8,42,8,"aa885d")
			_mudwall(i,42,27,19)
		_courtyard(100,21)
		_courtyard(284,15)
		_water(61)
		_docks(161,58,66)
		for x in [55,136,256,334]:
			for j in 29:
				block(x-j/5,27+j,2*(j/5)+1,1,"3f5138")
				block(x-j/5,27+j,j/5+1,1,"536844")


func _felt(x:int,y:int,r:int,tone:String) -> void:
	var n:=r/2
	block(x-r+2,y,2*r-4,n+1,"634c38")
	block(x-r+3,y+1,2*r-13,n-2,"baa585")
	for i in range(-r+4,r-3,7):
		block(x+i,y+1,1,n-1,"8d7a5b")
	block(x-r+2,y+3,2*r-5,3,tone)
	block(x-7,y+5,15,n-5,"6b4935")
	block(x-4,y+6,9,n-6,"3f3127")
	for i in n:
		var reach:=r/4+i*3/2
		block(x-reach,y-n+i,2*reach+1,1,"c9b790")
		block(x+reach/3,y-n+i,reach*2/3+1,1,"a18c6d")
		if i==n-4:
			block(x-reach,y-n+i,reach*2+1,2,tone)
	for i in range(-2,3):
		stroke(x+i*2,y-n,x+i*(r/3),y,"88734e")
	block(x-r,y-1,2*r,2,"6b4937")
	block(x-r/4,y-n-2,r/2,3,"524436")


func _cart(x:int,y:int) -> void:
	_felt(x,y-14,24,"825243")
	block(x-32,y-3,64,5,"48382b")
	block(x-32,y-2,64,1,"b38350")
	stroke(x+24,y,x+44,y-3,"594330",2)
	for j in [-19,19]:
		disc(x+j,y+2,9,"372d25")
		disc(x+j,y+2,7,"736040")
		for a in range(0,360,45):
			var v:=Vector2(7,0).rotated(deg_to_rad(a))
			stroke(x+j,y+2,x+j+roundi(v.x),y+2+roundi(v.y),"b18b58")
		disc(x+j,y+2,2,"423326")


func _plains(folk:String) -> void:
	hill()
	match folk:
		"oghuz":
			_felt(86,40,40,"975344")
			_felt(274,38,32,"415b5c")
			steed(185,44,"916545","545f62")
			for x in range(110,271,14):
				block(x,41,3,18,"4f3d2e")
			block(109,47,165,2,"95734c")
			block(107,53,165,2,"624b35")
		"qarluq":
			_ridges([[31,16],[185,6],[322,18]],true)
			for x in range(34,330,58):
				_mudwall(x,31,62,24)
			_courtyard(176,18)
			for x in [44,92,246,295]:
				for j in 8:
					block(x-2-j,39+j,40+2*j,1,"825242" if j%5 else "b08d66")
				block(x+1,47,3,14,"514231")
				block(x+35,47,3,14,"514231")
			_felt(74,48,21,"6a5840")
		"kimek_folk":
			_water(47)
			_firs([33,65,80,176,205,245,305,343],47)
			for x in [76,122,272]:
				var top:int=12+x%10
				for y in range(top,53):
					var d:int=(y-top)*2/3
					block(x-d,y,d*2,1,"89735a")
					block(x-d,y,d,1,"cbb890")
				stroke(x-12,53,x+5,top-6,"5d4632",2)
				stroke(x+12,53,x-5,top-6,"5d4632",2)
				block(x-4,40,9,13,"433628")
			_docks(28,55,65)
			_docks(260,55,97)
			_felt(334,42,26,"4c5c5b")
		"yenisei":
			_ridges([[52,9],[207,18],[302,11]],true)
			_firs([31,38,49,102,147,168,218,264,324,351],51)
			for x in [56,241]:
				_hut(x,40,57,18)
				for i in 5:
					block(x+42,41+3*i,46,2,"684833")
			for i in 17:
				disc(184+i,30-i,1+i/5,"9b9b85")
			for j in 29:
				block(185-j/3,26+j,11+2*j/3,1,"5a4739")
				block(185-j/3,26+j,6+j/3,1,"8d674d")
			disc(186,51,7,"432d26")
			disc(186,52,4,"a45333")
			disc(185,53,2,"e4a953")
		"shiwei_folk":
			_firs([28,52,111,129,207,276,316,328,347],54)
			_felt(190,32,33,"735c46")
			_cart(68,52)
			_cart(143,56)
			_cart(296,50)
			steed(334,53,"a27e53","62594a")


func _skyline(folk:String,era:int,year:=867) -> void:
	match LANDSCAPE.get(folk,"islands"):
		"hall","coast","basin": _asian(folk,year)
		"pasture": _plains(folk)
		"arches": _persia(folk)
		_: _western(folk)
	# 后世随当地文化的时代添建道路、廊亭和院墙，牧地保留可迁徙的车帐。
	if era>0:
		if folk in ["norse","norse_gael","gaelic","cornish","cumbric","yamato","dali","khmer","tabari","arabic","kimek_folk"]:
			_docks(252,55,84)
		else:
			for i in range(0,17,2):
				block(183-i*2,53+i,26+i*4,2,"a69069" if i%4 else "8f7b59")
	if era>1:
		match folk:
			"han","bohai","sillan": _gate(303,43,46,true)
			"dali","tabari","yamato":
				_hut(273,37,31,14)
				_docks(274,52,59)
			"khmer":
				_hut(275,39,32,12)
			"shiwei_folk","oghuz","kimek_folk": _cart(304,54)
			"qarluq","persian","arabic": _mudwall(286,31,41,33)
			"gaelic","pictish": _round_house(296,48,22)
			_: _hut(270,46,41,13,true)
	if era>2:
		if LANDSCAPE.get(folk,"")=="pasture":
			_felt(94,46,27,"824a3c")
		else:
			_walls(54,55,106)
			_walls(238,55,106)


func _scrolls() -> void:
	for i in 3:
		var x:=31+(i%2)*5+i*3
		var y:=75-i*9
		block(x,y-4,49,10,"50392c")
		block(x,y-4,48,8,"b59c75")
		block(x,y-3,48,2,"e0c69e")
		block(x+21,y-4,4,9,"874736")
		disc(x,y,5,"503e2d")
		disc(x,y,4,"d6bf94")
		disc(x,y,2,"70543d")


func _copying(folk:String) -> void:
	_scrolls()
	block(102,58,172,30,"473529")
	block(102,57,170,29,"dcc398")
	for x in [102,267]:
		block(x,54,8,32,"b49367")
		block(x+2,54,3,32,"ead6ae")
		block(x+2,50,3,4,"5d3c27")
		block(x+2,86,3,3,"5d3c27")
	for x in range(117,266,7):
		for j in 5:
			var y:=60+j*5
			block(x,y,3,2,"644a36" if (j+x)%4 else "86634a")
			block(x+(x+j)%3,y-1,1,4,"664a36")
	# 砚台与笔。平安京宅址出土陶砚和绿釉陶。
	var ink:="795742" if folk=="yamato" else "343433"
	block(304,63,37,19,"3d2e25")
	block(305,61,35,18,ink)
	block(309,65,27,11,"272627")
	block(312,67,18,1,"53473a")
	stroke(289,74,314,41,"483429",4)
	stroke(289,74,314,41,"be965e",2)
	stroke(284,82,290,73,"252421",3)
	if folk=="yamato":
		disc(356,72,10,"48392b")
		disc(356,71,9,"697857")
		disc(354,69,6,"8e9b74")
		block(350,60,12,4,"465641")
		block(351,60,10,1,"b3b385")


func _leaf_bundle() -> void:
	for i in 5:
		block(34+i%2,62+i*4,63,4,"5d412e")
		block(34+i%2,62+i*4,63,2,"b89d6c")
	for x in [42,85]:
		block(x,60,3,23,"753d2b")
		block(x,60,1,23,"b66540")


func _leaves(x:int,y:int,marked:bool) -> void:
	block(x,y,152,14,"573820")
	block(x,y,151,12,"ceb686")
	for u in [x+23,x+128]:
		disc(u,y+6,2,"69412b")
	if marked:
		for i in range(4,149,5):
			if i in [19,24,124,129]:
				continue
			for j in [2,7]:
				block(x+i,y+j,3,2,"6a4e32")
				block(x+i+i%3,y+j,1,3,"745537")
