extends RefCounted
## 窗前的书案。390 × 90 像素，二倍显示。绘画不使用世界的随机数。
const DARK := "292321"
const GOLD := "b6955e"
var img := Image.create(390, 90, false, Image.FORMAT_RGBA8)
var brush := RandomNumberGenerator.new()


func block(x: int, y: int, width: int, height: int, ink: String) -> void:
	var r := Rect2i(x, y, width, height).intersection(Rect2i(0,0,390,90))
	if r.has_area():
		img.fill_rect(r, Color(ink))


func disc(x: int, y: int, radius: int, ink: String) -> void:
	for i in range(-radius, radius + 1):
		var half := floori(sqrt(radius * radius - i * i))
		block(x - half, y + i, 2 * half + 1, 1, ink)


func casement(x: int) -> void:
	for i in range(-32, 33):
		var y := 23 - roundi(sqrt(32 * 32 - i * i))
		block(x + i, y, 1, 48 - y, "211e20")
		if absi(i) < 29:
			block(x + i, y + 4, 1, 48 - y - 4, "73756d")
		if absi(i) < 26:
			block(x + i, y + 8, 1, 46 - y - 8, "9ca7a2")
			block(x + i, 19, 1, 23, "d1c7ae")
			block(x + i, 25, 1, 20, "e0cc9f")
			var h := 31 + roundi(sin(i * 0.13) * 3)
			block(x + i, h, 1, 46 - h, "71796e")
			h += 5 + brush.randi_range(-1,2)
			block(x + i, h, 1, 46 - h, "465651")
	block(x + 7, 22, 9, 18, "626360")
	for i in 5:
		block(x + 7 + i,22 - i * 2,9 - 2*i,2,"575552")
	block(x+11,25,2,5,"373f40")
	block(x-26,19,52,2,"473f36")
	block(x-2,0,4,46,"3c3a35")
	block(x-32,46,65,3,"7b6e58")
	block(x-30,49,61,3,"332c29")


func lamp(x: int, y: int) -> void:
	for i in range(30, 2, -1):
		var f := (1.0 - i / 30.0) * 0.38
		for j in range(-i, i + 1):
			var yy := y + j
			if yy < 0 or yy >= 90:
				continue
			var dx := roundi(sqrt(i*i - j*j))
			for xx in [x - dx, x + dx]:
				if xx >= 0 and xx < 390:
					img.set_pixel(xx, yy, img.get_pixel(xx,yy).lerp(Color("ebb463"), f))
	block(x-11,y+30,23,3,DARK)
	block(x-8,y+29,17,2,"947344")
	block(x-2,y+22,5,7,"996e42")
	block(x-7,y+21,15,3,"523a25")
	block(x-7,y+20,15,2,"cea665")
	block(x-4,y+4,9,16,"95744e")
	block(x-4,y+4,6,16,"d3b379")
	block(x-3,y+4,2,17,"ebd198")
	block(x+2,y+4,2,7,"e2c888")
	block(x,y+1,1,4,DARK)
	disc(x,y-1,3,"d99b51")
	block(x-1,y-7,3,8,"f4cb7a")
	block(x+1,y-10,1,5,"e7b571")
	block(x-1,y-3,2,5,"fcebb0")


func shield(x: int, hue: String, vertical: bool) -> void:
	for i in 38:
		var dx := 16 - maxi(0,i - 15) * maxi(0,i - 15) / 32
		block(x-dx-1,7+i,dx*2+3,1,DARK)
		block(x-dx,7+i,dx*2+1,1,GOLD)
		if i < 2 or dx < 3:
			continue
		block(x-dx+2,7+i,dx*2-3,1,hue)
		if vertical:
			block(x-2,7+i,5,1,"c7b595")
			if i in range(12,17):
				block(x-dx+2,7+i,dx*2-3,1,"c7b595")
		else:
			var d := i-11
			for j in [-1,1]:
				var at: int = x + j*d
				if d >= 0 and d+4 < dx:
					block(at-2,7+i,5,1,"ccba8e")


func codex(x: int, y: int, hue: String) -> void:
	block(x-1,y-1,59,12,DARK)
	block(x,y,57,10,hue)
	block(x+2,y+2,55,6,"847058")
	block(x+7,y+2,49,5,"c6ae81")
	block(x+16,y+4,37,1,"ac916b")
	block(x+3,y,3,10,GOLD)
	block(x+47,y+1,4,9,"877047")
	block(x+48,y,2,6,"d9b372")


func quill(x: int, y: int) -> void:
	block(x-10,y,22,5,DARK)
	block(x-8,y-10,18,14,"202424")
	block(x-6,y-14,13,5,"716452")
	block(x-6,y-12,13,2,GOLD)
	block(x-6,y-6,4,6,"49514c")
	for i in 45:
		var at := x + i * 3 / 4 + i*i / 160
		var dy := y-14-i
		if i > 9:
			var low := mini(8, mini((i-9)*2,45-i))
			block(at-low,dy,low,1,"bbb6a2" if i % 7 else "9d9889")
			if i % 11 != 0:
				block(at,dy,low+1,1,"827f77")
		block(at,dy,2,1,"e1cfaa")


func leaves(sealed: bool) -> void:
	block(107,81,176,8,"362820")
	for j in 52:
		var span := 67+j/4
		var y := 35+j
		block(195-span,y,2*span,1,DARK)
		block(197-span,y,2*span-4,1,"693f33")
		if j<3 or j>48:
			continue
		block(200-span,y,2*span-10,1,"957751")
		if j>45:
			continue
		for side in [-1,1]:
			var x := 196 if side==1 else 202-span
			block(x,y,span-7,1,"c9af81" if side==-1 else "baa079")
			block(x+3,y,span-14,1,"ddc79e" if side==-1 else "d6bc90")
			if not sealed and j in range(9,42,4):
				for i in 5:
					var p := x + 9 + i*10
					if i == 0 and j<=17:
						continue
					block(p,y,brush.randi_range(4,9),1,"695945")
					block(p+1,y-1,1,1,"9c835e")
				if j==9:
					block(x+7,y-1,8,9,"904c3a")
					block(x+10,y,3,5,"dcc08a")
	if sealed:
		for i in 32:
			block(133+i*2,43+i,2,1,"97754e")
			block(257-i*2,43+i,2,1,"97754e")
		block(193,39,4,44,"8e4331")
		block(124,55,141,3,"8e4331")
		disc(195,57,15,"79422d")
		disc(195,56,13,"a25039")
		disc(195,56,10,"743425")
		disc(195,56,8,"934431")
		for i in 3:
			block(189+i*5,52,3,7,"c18c60")
		block(189,58,13,3,"c18c60")
	else:
		block(193,40,2,44,"755036")
		block(207,72,6,18,"853e31")
		block(208,73,1,16,"c28c62")


func paint(tab: int) -> Texture2D:
	brush.seed = 119
	img.fill(Color("302c2a"))
	for y in 6:
		for i in 14:
			var x := i*33 - (y%2)*15
			block(x,y*10,32,9,["46433b","48443e","514a41","534d43"][brush.randi_range(0,3)])
			block(x,y*10,30,1,"62564a")
	for x in [22,119,263,352]:
		block(x,0,16,56,DARK)
		block(x+2,0,8,56,"584334")
		block(x+3,0,1,56,"806649")
	casement(77)
	casement(314)
	for x in [156,195,234]:
		block(x-14,0,28,48,"433231")
		block(x-11,0,22,46,"694337" if x==195 else "3e4844")
		block(x-10,0,1,48,"897050")
		block(x+9,0,1,48,"897050")
	if tab == 1:
		shield(153,"774337",true)
		shield(237,"42575a",false)
	for y in 40:
		block(0,50+y,390,1,["422f24","785238","705036","6a4933","674730","674831","60422e","553926"][y%8])
		for i in 4:
			block(brush.randi_range(0,389),50+y,brush.randi_range(2,34),1,"583d2a")
	codex(6,64,"49534d")
	codex(12,53,"653c30")
	lamp(92,36)
	lamp(365,22)
	leaves(tab==2)
	quill(300,77)
	return ImageTexture.create_from_image(img)
