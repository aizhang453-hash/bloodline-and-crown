extends "res://scripts/bond_art.gd"
## 390 × 90 的四幅像素横画。沿用书案的盾牌、烛台与旧铜色。
const ROSE := "874d40"
const BLUE := "40555b"
const IVORY := "d8c7a3"


func stroke(x: int, y: int, u: int, v: int, ink: String, width := 1) -> void:
	var n := maxi(absi(u-x), absi(v-y))
	for i in n+1:
		var k := float(i) / maxf(n, 1)
		block(roundi(lerpf(x,u,k)),roundi(lerpf(y,v,k)),width,width,ink)


func flag(x: int, y: int, hue: String) -> void:
	block(x,y,2,37,"533f2e")
	block(x,y,1,36,"af8a59")
	disc(x,y,2,"cea967")
	for i in 22:
		var at := y+3+roundi(sin(i*0.3)*1.3)
		block(x+2+i,at,1,10-i/3,hue)
		block(x+2+i,at,1,1,"bf9d6e")
	block(x+6,y+4,2,8,IVORY)


func hill() -> void:
	for y in 56:
		img.fill_rect(Rect2i(0,y,390,1),Color("65797f").lerp(Color("e1ceb0"),y/48.0))
	disc(116,22,14,"bda988")
	disc(116,22,12,"e8d6a8")
	for i in 27:
		block(brush.randi_range(0,382),brush.randi_range(5,30),brush.randi_range(5,44),1,"bdb4a1")
	for x in 390:
		var y := roundi(39 + sin(x/31.0)*5 + cos(x/13.0)*3)
		block(x,y,1,19,"7c8880")
		y = roundi(49+sin(x/49.0)*5+sin(x/24.0)*2)
		block(x,y-brush.randi_range(0,4),1,18,"535e54")
		block(x,y+5,1,40,"7e8059")
	for i in 440:
		block(brush.randi_range(0,389),brush.randi_range(60,89),brush.randi_range(1,4),1,["636644","96915e","55593c"][i%3])


func steed(x: int,y: int,coat: String,caparison: String) -> void:
	var trim := "392f29"
	block(x-18,y+16,43,3,"4d4836")
	for leg in [[-11,-15],[-8,-5],[9,4],[12,17]]:
		var l: int = x+leg[0]
		var f: int = x+leg[1]
		stroke(l,y+2,f,y+15,trim,3)
		stroke(l,y+2,f,y+13,coat,2)
		block(f,y+15,4,2,trim)
	stroke(x-13,y-4,x-21,y+11,trim,3)
	stroke(x-15,y-3,x-23,y+7,trim,2)
	for j in range(-6,7):
		var d := 15 - j*j/7
		block(x-d-1,y+j,2*d+3,1,trim)
		block(x-d,y+j,2*d+1,1,coat)
	stroke(x+6,y-5,x+12,y-17,trim,9)
	stroke(x+8,y-4,x+14,y-15,coat,7)
	block(x+13,y-17,8,6,trim)
	block(x+14,y-16,7,5,coat)
	stroke(x+19,y-15,x+24,y-11,coat,5)
	block(x+24,y-10,5,3,"4f392d")
	block(x+15,y-20,2,4,trim)
	block(x+19,y-15,2,2,trim)
	stroke(x+21,y-9,x,y-15,"513c29")
	block(x-9,y-6,17,11,GOLD)
	block(x-8,y-6,15,9,caparison)
	block(x-3,y-4,3,12,trim)
	block(x-1,y+5,4,2,trim)
	# 骑手、披风、头盔和盾
	for j in 14:
		block(x-6-j/2,y-20+j,10+j/2,1,caparison)
		block(x-7-j/2,y-20+j,1,1,GOLD)
	block(x-3,y-24,7,6,"b88f67")
	disc(x,y-25,5,trim)
	disc(x,y-25,4,"8e9390")
	block(x-5,y-25,11,3,"636c6d")
	block(x-3,y-28,4,1,IVORY)
	block(x+3,y-23,1,4,"6c7881")
	stroke(x+1,y-17,x+10,y-15,trim,3)
	disc(x-3,y-12,7,trim)
	disc(x-3,y-12,6,"bea16d")
	disc(x-3,y-12,5,caparison)
	disc(x-3,y-12,2,IVORY)


func tower(x: int,y: int) -> void:
	block(x,y,23,41,"534a3e")
	block(x+1,y+1,15,39,"ac9879")
	block(x+16,y+1,6,38,"746455")
	for i in 4:
		block(x+6*i,y-4,5,7,"5e5141")
		block(x+6*i+1,y-3,4,5,"af9b7e")
	for i in 7:
		block(x+1,y+4+i*5,14,1,"948368")
		block(x+3+(i%2)*6,y+5+i*5,1,4,"99846b")
	for dx in [5,11,18]:
		block(x+dx,y+8,2,7,DARK)
	block(x-1,y,25,2,"ceb58d")


func procession() -> void:
	hill()
	for y in 30:
		var pos := roundi(290-y*7+sin(y*0.16)*30)
		block(pos-y*4,60+y,4+y*9,1,"af9368")
	block(281,34,77,29,"736553")
	block(281,36,76,24,"a69275")
	for x in range(282,355,6):
		block(x,31,4,5,"9e8e78")
	tower(296,21)
	tower(332,24)
	disc(325,49,7,DARK)
	block(319,48,13,15,DARK)
	for x in range(319,332,3):
		block(x,44,1,8,"816349")
	flag(308,3,ROSE)
	for i in 34:
		var x := brush.randi_range(0,65) if i%2 else brush.randi_range(363,390)
		disc(x,brush.randi_range(48,59),brush.randi_range(4,9),"404d3d" if i%3 else "535e3e")
	for x in [37,61,92,120]:
		block(x-4,55,10,21,BLUE if x%3 else ROSE)
		block(x-3,75,2,8,DARK)
		block(x+2,75,2,8,DARK)
		disc(x,52,4,"8b8c80")
		stroke(x+6,71,x+9,30,"594730",2)
		disc(x,66,6,GOLD)
		disc(x,66,5,ROSE)
	flag(142,8,BLUE)
	steed(151,61,"795640",BLUE)
	steed(199,66,"cbb998",ROSE)
	steed(250,60,"665046","595b48")
	flag(246,5,ROSE)


func tent(x: int,y: int,width: int,color: String) -> void:
	flag(x,y-16,color)
	for j in width:
		block(x-j,y+j,2*j+1,1,IVORY)
		block(x-j+1,y+j,j/2,1,color)
		block(x+j/3,y+j,j/2,1,color)
	block(x-width,y+width,width*2,18,"c2ac85")
	block(x+1,y+width,width-1,18,"9a8269")
	block(x-width,y+width,width*2,2,color)
	for j in 16:
		block(x-j/2,y+width+2+j,j+1,1,DARK)


func lists() -> void:
	hill()
	block(0,60,390,30,"ac8d64")
	for i in 270:
		block(brush.randi_range(0,389),brush.randi_range(61,89),4,1,"9b805a")
	tent(71,20,23,ROSE)
	tent(116,29,16,BLUE)
	tent(288,24,20,ROSE)
	tent(348,17,26,BLUE)
	for x in range(5,386,5):
		if x in range(148,248):
			continue
		var y := brush.randi_range(46,54)
		disc(x,y,2,"bc976b")
		block(x-2,y+2,5,7,[ROSE,BLUE,"655448","806e4d"][x%4])
	block(0,55,390,5,"57402e")
	block(0,55,390,1,"bc9060")
	for x in range(3,390,16):
		block(x,54,3,11,"69482e")
	steed(163,62,"805c46",BLUE)
	stroke(165,47,262,31,"684526",2)
	stroke(165,47,262,31,"d0b278")
	for x in [231,254]:
		stroke(242,52,x,79,DARK,3)
	for i in 6:
		disc(242,52,18-3*i,[DARK,"c8ad7e",ROSE,IVORY,ROSE,GOLD][i])
	stroke(213,49,242,52,DARK)
	block(5,77,380,4,"674933")
	block(5,77,380,1,"bd9462")
	for x in range(8,390,43):
		block(x,73,6,17,"664633")
		block(x,73,6,2,"be996b")
		if x%2:
			continue
		for y in 10:
			block(x+9+y/3,80+y,22-y/2,1,ROSE if x<180 else BLUE)


func ring(x: int,y: int) -> void:
	for r in [19,18,17,16,15,14]:
		for i in 160:
			var phase := TAU*i/160
			var ink: String = {19:DARK,18:"825b30",17:"dcbb74",16:"a6783e",15:"e6c88d",14:"704a2a"}[r]
			block(x+roundi(r*cos(phase)),y+roundi(r*sin(phase)),1,1,ink)
	block(x-5,y-20,11,5,GOLD)
	disc(x,y-19,4,"543c2a")
	disc(x,y-19,3,"9b5140")
	block(x-1,y-21,3,2,IVORY)


func chamber(wedding: bool) -> void:
	img.fill(Color("302f2b"))
	for y in 8:
		for x in range(-1,16):
			block(x*29+12*(y%2),y*10,28,9,["4c473e","575046","50483e"][brush.randi_range(0,2)])
	for x in [4,101,272,369]:
		block(x,0,17,79,DARK)
		block(x+2,0,11,71,"82694b")
		block(x+3,0,3,71,"9d8262")
		block(x-3,11,23,6,"977551")
	for x in [61,329]:
		block(x-22,0,44,66,DARK)
		block(x-20,0,40,65,ROSE if x<150 else BLUE)
		block(x-17,0,2,65,GOLD)
		block(x+15,0,2,65,GOLD)
		shield(x,BLUE if x<150 else ROSE,x<150)
	for j in 6:
		block(0,65+5*j,390,5,["78583e","5d4534","473429"][j%3])
		for i in 23:
			block(brush.randi_range(1,380),65+5*j,brush.randi_range(3,15),1,"8c6b46")
	if wedding:
		block(135,57,120,23,DARK)
		block(137,55,116,21,"844735")
		block(139,59,112,2,"c59b56")
		block(139,72,112,2,"c59b56")
		for x in range(143,250,9):
			block(x,64,4,4,"c6935b")
		ring(181,39)
		ring(209,39)
		for x in range(5,388,4):
			var y := int(10.0+cos((x-195)/26.0)*6)
			disc(x,y,3,"586342")
			if x%3 == 0:
				disc(x,y+1,2,"dacaa9")
	else:
		for side in [-1,1]:
			var x: int = 195 + side*48
			stroke(x,19,195-side*51,74,DARK,8)
			stroke(x,20,195-side*50,74,"7e8988",5)
			stroke(x,20,195-side*50,74,"bdc3b9",2)
			stroke(x-6,33,x+11*side,9,"ad874f",4)
		disc(195,43,29,"2b2624")
		disc(195,42,27,"757e7b")
		block(169,41,53,30,"40484c")
		block(172,40,45,26,"808683")
		block(174,41,39,12,"252627")
		block(164,34,62,6,GOLD)
		block(166,34,58,2,IVORY)
		block(193,15,5,54,GOLD)
		block(193,16,1,51,IVORY)
		for x in [177,182,187,201,206,211]:
			block(x,55,2,9,"384249")
		block(165,66,60,6,"b09264")
		block(165,71,60,2,DARK)
	for x in [30,122,268,360]:
		lamp(x,39 if x in [122,268] else 48)


func paint(tab: int) -> Texture2D:
	brush.seed = 941 + tab
	match tab:
		0: procession()
		1: lists()
		_: chamber(tab == 2)
	return ImageTexture.create_from_image(img)
