extends "res://scripts/grand_art.gd"
## 同一张长案，两种手艺。画笔只在这里给木纹、书脊和水波取样。


func make(craft: bool) -> Texture2D:
	brush.seed = 1842 if craft else 1733
	img.fill(Color("282626"))
	if craft:
		_workshop()
	else:
		_scriptorium()
	return ImageTexture.create_from_image(img)


# 分级的光晕，保留小色块和硬边。
func _glow(x: int, y: int, rx: int, ry: int, hue: String, power: float) -> void:
	var light := Color(hue)
	for j in range(maxi(0,y-ry),mini(90,y+ry+1)):
		for i in range(maxi(0,x-rx),mini(390,x+rx+1)):
			var d := Vector2(float(i-x)/rx,float(j-y)/ry).length_squared()
			if d < 1.0:
				var k := floorf(9.0*(1.0-d)*(1.0-d))/9.0
				img.set_pixel(i,j,img.get_pixel(i,j).lerp(light,k*power))


func _table() -> void:
	for j in 4:
		var y := 58+j*9
		block(0,y,390,9,"332723")
		block(0,y+1,390,7,["694832","80573a","775236","604331"][j])
		block(0,y+1,390,1,"966946")
		for k in 54:
			block(brush.randi_range(0,389),y+brush.randi_range(2,7),brush.randi_range(2,27),1,
					["553a2d","966648","694932"][k%3])


# 在脸朝向的一边勾一线暖光。人物身后留出一块暗部衬托手上的器物。
func _portrait(x: int, side: int) -> void:
	var artisan := side > 0
	var robe := "763f32" if artisan else "304943"
	var fold := "a25d40" if artisan else "597267"
	var edge := "d4935f" if artisan else "8c9a78"
	for i in 23:
		var span := 20+i
		var u := x-side*(14+i/2)
		block(u-span-1,40+i,2*span+3,1,DARK)
		block(u-span,40+i,2*span,1,robe)
		block(u+side*(span-3),40+i,3,1,fold)
		block(u-side*(span-8),40+i,4,1,fold)
		block(u-side*(span-6),40+i,1,1,edge)
	disc(x,30,17,"241e1b")
	disc(x+side,29,14,"9a5d40")
	disc(x+side*4,29,11,"c58654")
	# 鼻梁、额角、侧脸和短须
	for i in 8:
		var tip := x+side*(12+i/2)
		block(tip-2,27+i,5,1,"d79c62")
		block(tip+side*2,27+i,1,1,"edbc7b")
	stroke(x+side*6,27,x+side*13,26,"4b3024",2)
	block(x+side*10,29,2,2,DARK)
	block(x+side*8,32,3,1,"e5ad73")
	for j in 13:
		var front := x+side*(14-j/4)
		var back := x+side*(j-6)
		block(mini(front,back),36+j,absi(front-back)+1,1,"382a23")
		block(front,36+j,1,1,"926344")
	block(x+side*12-1,38,4,1,"c18a60")
	disc(x-side*4,32,3,"ae704d")
	disc(x-side*4,32,1,"814535")
	# 缠头布和垂到肩头的布尾
	var wrap := "5b6661" if artisan else "987750"
	var trim := "95a193" if artisan else "d5bc8b"
	for y in range(4,23):
		var half := roundi(sqrt(256-(y-20)*(y-20)))
		block(x-side*4-half-1,y,half*2+3,1,DARK)
		block(x-side*4-half,y,half*2+1,1,wrap)
	for i in 18:
		var u := x+side*(i*2-19)
		var y := 23-i/3
		block(u,y,3,6,wrap)
		block(u,y,3,1,trim)
		block(u,y+5,3,1,GOLD)
	stroke(x-side*17,22,x-side*24,48,wrap,7)
	stroke(x-side*15,25,x-side*23,46,trim,2)
	stroke(x-side*13,13,x+side*4,8,trim,2)
	stroke(x-side*19,17,x+side*2,11,trim)
	stroke(x-side*16,42,x+side*3,52,fold,5)
	stroke(x-side*15,42,x+side*3,51,edge)


func _books() -> void:
	for shelf in [18,40,57]:
		var x := 0
		while x < 390:
			var h := brush.randi_range(10,17)
			var width := brush.randi_range(3,8)
			var hue: String = ["493a30","614237","525049","414442","64503a"][brush.randi_range(0,4)]
			block(x,shelf-h,width,h,hue)
			block(x,shelf-h+2,width,1,"856c4d")
			block(x,shelf-3,width,1,"70563d")
			x += width+1
		block(0,shelf,390,4,"281f1b")
		block(0,shelf,390,1,"896747")
	for x in [22,120,231,307,382]:
		block(x,0,8,59,"362920")
		block(x+1,0,2,58,"715038")


func _roller(x: int, y: int, length: int) -> void:
	block(x-10,y-2,length+20,7,DARK)
	block(x-10,y-1,length+20,4,"885539")
	for i in [x-9,x+length+8]:
		disc(i,y,4,"473120")
		disc(i,y,3,GOLD)
		block(i-2,y-2,3,1,"f3d294")
	for i in 10:
		var shade: String = ["7b5235","c49960","e4be7d","efd8a6","f1daac","dcc293","c3a170","b38955","916442","67432e"][i]
		block(x,y-4+i,length,1,shade)
	for u in [x+4,x+length-6]:
		block(u,y-4,2,9,"9c5240")
		block(u+2,y-3,1,7,GOLD)


# 原卷和纸页上各有一幅相同的星图。
func _chart(x: int, y: int, r: int) -> void:
	disc(x,y,r+1,"9b573e")
	disc(x,y,r,"e0b769")
	disc(x,y,r-1,"415863")
	for i in 8:
		var a := TAU*i/8
		var u := x+roundi((r-2)*cos(a))
		var v := y+roundi((r-2)*sin(a))
		stroke(x,y,u,v,"a39465")
		block(u,v,1,1,"ffe7ad")
	disc(x,y,maxi(1,r/3),"f1ce84")
	if r > 8:
		disc(x+6,y-5,3,IVORY)
		disc(x+7,y-6,2,"415863")
		for point in [[-6,3],[-9,-4],[4,8],[8,3],[-4,-8]]:
			block(x+point[0],y+point[1],1,1,IVORY)


func _lectern() -> void:
	block(94,78,162,7,"422e22")
	for i in 62:
		var x := 124-i/4
		var breadth := 105+2*(i/4)
		block(x-3,i+16,breadth+6,1,DARK)
		block(x,i+16,breadth,1,"895739")
		block(x+2,i+16,2,1,"c79859")
		block(x+breadth-6,i+16,2,1,"643f29")
		block(x+9,i+16,breadth-18,1,"d6b67f")
		block(x+11,i+16,breadth-23,1,"ecd3a2" if i < 40 else "e0c192")
		block(x+14,i+16,1,1,"a45841")
		block(x+breadth-16,i+16,1,1,"a45841")
	block(105,74,143,7,"482f23")
	block(106,74,141,2,"c1874b")
	_roller(131,17,91)
	_roller(118,68,117)
	_chart(154,43,14)
	for i in 9:
		var y := 26+4*i
		for j in 4:
			if i == 8 and j > 1:
				continue
			var x := 174+11*j
			block(x,y,brush.randi_range(6,10),1,ROSE if i == 0 else "75513a")
			block(x+2+i%3,y-1,1,2,"977346")
			block(x+5,y+1,1,1,"9e794d")


func _scriptorium() -> void:
	_books()
	casement(74)
	_portrait(337,-1)
	_table()
	_glow(92,51,97,71,"f4bd69",0.24)
	codex(7,68,"694137")
	codex(12,57,BLUE)
	lamp(89,35)
	quill(24,84)
	_lectern()
	# 第二张纸压在手肘下，笔锋正落向刚译出的一行。
	for i in 23:
		block(254-i/3,61+i,80,1,"996744")
		block(255-i/3,60+i,77,1,"d4b685")
	_chart(268,71,7)
	for j in 4:
		block(281-j,64+j*4,28-j*6,1,"70523d")
	stroke(357,48,333,65,"243732",19)
	stroke(338,65,304,63,"243732",17)
	stroke(355,48,332,64,"425e54",13)
	stroke(338,64,303,63,"506b5e",13)
	stroke(333,65,310,64,"809078",2)
	stroke(357,53,345,64,"6b8070",2)
	stroke(347,68,343,73,"2f4c45",3)
	stroke(338,75,315,74,"314740",2)
	stroke(319,67,321,73,"3e5b51",2)
	block(301,62,7,15,GOLD)
	block(303,63,3,13,ROSE)
	block(291,65,11,9,"ae7146")
	stroke(290,67,300,65,"dda16a",3)
	stroke(284,77,309,39,"3b2d22",2)
	stroke(285,75,309,39,"cfa361")
	stroke(288,70,297,68,"e1aa73",3)
	_glow(102,37,63,48,"ffcd7b",0.15)

# 背景里的河道、水磨和传动木轮遥相呼应。
func _mill() -> void:
	for j in 46:
		img.fill_rect(Rect2i(130,j,170,1),Color("778687").lerp(Color("e9cc98"),j/43.0))
	disc(199,24,9,"ecd19e")
	for x in range(130,300):
		var hi := 32+roundi(sin(x/15.0)*4+cos(x/6.0)*2)
		block(x,hi,1,24,"8e9180")
		var lo := 41+roundi(sin(x/18.0)*4)-brush.randi_range(0,3)
		block(x,lo,1,17,"57665b")
	block(130,47,170,12,"607779")
	for i in 76:
		var x := brush.randi_range(140,291)
		var ink: String = "d0b585" if absi(x-196)<10 else ["475f62","88968b"][i%2]
		block(x,brush.randi_range(48,57),brush.randi_range(2,10),1,ink)
	block(229,33,45,17,"685847")
	block(236,34,35,14,"b19874")
	for j in 12:
		block(240-j,22+j,26+j*2,1,"594b41")
		block(241-j,22+j,6,1,"85664f")
	block(228,33,51,2,"423c34")
	for x in [248,258,265]:
		block(x,38,3,5,"504a3e")
	disc(235,46,10,"453c32")
	disc(235,46,8,"957554")
	disc(235,46,7,"544a40")
	for k in 8:
		var a := TAU*k/8
		stroke(235,46,235+roundi(10*cos(a)),46+roundi(10*sin(a)),"c5a16d")
	disc(235,46,2,DARK)
	_glow(198,29,64,45,"ffde9c",0.24)


# 十六个榫齿、八根辐条。背面向左错开一截，露出齿侧和轮缘厚度。
func _wheel(x: int, y: int) -> void:
	for back in [true,false]:
		for j in range(-37,38):
			for i in range(-37,38):
				var v := Vector2(i,j)
				var r := v.length()
				var a := v.angle()
				var tooth := absf(sin(a*8.0))
				var spoke := absf(sin(a*4.0))*r
				if r > 37 or (r > 30 and tooth > 0.52) or (r < 22 and spoke > 9):
					continue
				var ink := "ba8146" if i > j else "9a6037"
				if r < 22:
					ink = "865330" if spoke < 6 else "4f321f"
				elif r > 36 or (r > 30 and tooth > 0.37) or (r > 29 and tooth > 0.52) or r < 23:
					ink = "ebc37b" if i > j else "4b3021"
				elif r > 30 or r < 25 or r > 28 or absf(sin(a*4.0+PI/2)) < 0.07:
					ink = "84502d"
				if back:
					ink = "59351e" if i > j else "38251c"
				img.set_pixel(x+i-(5 if back else 0),y+j+(2 if back else 0),Color(ink))
	for k in 8:
		var a := TAU*k/8
		var u := x+roundi(cos(a)*26)
		var v := y+roundi(sin(a)*26)
		disc(u,v,2,"6a4128")
		disc(u,v,1,"44372b")
		block(u,v-1,1,1,"d6b581")
	disc(x,y,11,"482e20")
	disc(x+1,y-1,10,"ca9254")
	disc(x+1,y-1,8,"6e4a30")
	disc(x+1,y-1,6,"a56d39")
	block(x-2,y-4,7,7,DARK)
	block(x-2,y+2,7,1,"d5a565")


func _tool_wall() -> void:
	for x in range(0,390,14):
		block(x,0,13,58,"49372c" if x%3 else "3d3029")
		block(x,0,2,58,"5b4533")
		for j in 6:
			block(x+brush.randi_range(2,10),brush.randi_range(0,49),1,brush.randi_range(3,16),"392d26")
	_mill()
	for u in [142,283]:
		block(u,0,15,59,DARK)
		block(u+2,0,10,58,"61432c")
		block(u+4,0,2,58,"987245")
		stroke(u+2,23,184 if u<200 else 247,-8,"453126",8)
		stroke(u+4,32,190 if u<200 else 247,-4,"886341",2)
	block(0,0,390,5,"322720")
	block(0,5,390,1,"84603e")
	block(307,16,78,6,"2d221d")
	block(308,16,76,1,"9e7350")
	for x in [319,335,351,371]:
		block(x-2,11,5,19,"392921")
		block(x-1,12,2,16,"ac7842")
		block(x-3,26,7,3,"917951")
		block(x-2,29,5,15,"626965")
		block(x+1,29,1,16,"abae96")
		if x<340:
			block(x-4,40,9,5,"68716e")
			block(x-4,44,9,1,"bdbb9d")
		else:
			stroke(x-1,43,x,50,"b2aa8f")


func _bench_tools() -> void:
	# 张开的圆规、刻尺和刨花
	for x in [193,223]:
		stroke(208,40,x,72,DARK,3)
		stroke(209,40,x+1,69,"bf9560",2)
		stroke(210,40,x+2,67,"ead09a")
	disc(209,40,5,"523b29")
	disc(209,40,4,GOLD)
	disc(209,40,2,DARK)
	block(184,78,61,7,"4d3124")
	block(184,77,61,5,"c79c60")
	for i in 15:
		block(186+i*4,77,1,4 if i%3==0 else 2,"77502f")
	for i in 36:
		var x := brush.randi_range(242,382)
		var y := brush.randi_range(61,86)
		block(x,y,brush.randi_range(2,5),1,"c09762")
		block(x,y+1,2,1,"ccac73")
	# 斜放的木槌和凿子
	stroke(265,62,311,80,"392a21",7)
	stroke(266,61,311,79,"9f6236",5)
	stroke(265,61,311,79,"cb9351")
	for i in 25:
		var x := 257-i/3
		block(x,51+i,28,1,"4e3223")
		block(x+2,50+i,24,1,"ac7240" if i<19 else "69432c")
		block(x+2,50+i,4,1,"d4a15d")
		block(x+19,50+i,2,1,"67412b")
	stroke(257,50,282,50,"e1b779")
	for i in [0,7,12]:
		stroke(263+i,53,259+i,66-i/2,"89522c")
		stroke(264+i,53,261+i,61-i/3,"c38a4e")
	block(254,68,19,1,"c89757")
	for x in [327,356]:
		stroke(x,85,x+6,82,"c49660")
		stroke(x+6,82,x+4,80,"dcb980")
		block(x+2,80,2,2,"d1a86c")
	block(314,67,62,6,"422c22")
	block(314,66,30,5,"80877d")
	block(314,66,29,1,IVORY)
	block(314,64,5,9,"a6a894")
	block(314,64,1,9,IVORY)
	block(342,64,35,9,"482d23")
	block(344,65,31,6,"934b32")
	block(346,65,25,2,"c38053")
	for x in [342,370]:
		block(x,64,3,9,GOLD)


func _workshop() -> void:
	_tool_wall()
	_portrait(49,1)
	_table()
	_glow(205,60,105,39,"f4c986",0.25)
	block(86,81,92,4,"493221")
	# 工匠一手扶住轮缘，另一手从下方托起。
	stroke(58,51,84,41,"482b23",12)
	stroke(59,50,84,40,"814735",9)
	stroke(59,50,84,40,"a96643",2)
	stroke(84,41,106,17,"783f2e",11)
	stroke(86,40,107,17,"b37348",3)
	_wheel(134,44)
	stroke(106,23,114,15,"aa7042",6)
	for i in 3:
		stroke(112+i*3,16-i,115+i*3,21-i,"dfa267",2)
	stroke(23,55,55,73,"442821",16)
	stroke(24,55,56,70,"854934",14)
	stroke(53,70,92,58,"593023",15)
	stroke(55,70,93,57,"925238",11)
	stroke(55,70,94,57,"ba7751",3)
	stroke(29,59,48,68,"a55c3e",2)
	stroke(49,77,57,75,"663324",3)
	stroke(35,73,45,78,"643226",2)
	stroke(83,64,87,69,"743d2b",2)
	stroke(91,56,96,69,"513d30",6)
	stroke(92,56,97,69,GOLD,3)
	block(98,57,12,10,"9a5c36")
	for i in 4:
		stroke(100,58+2*i,109+i,54+3*i,"de9b60",2)
	_bench_tools()
	_glow(165,21,44,41,"ffdc99",0.19)
	_glow(106,40,53,58,"d09759",0.13)
