extends "res://scripts/grand_art.gd"
## 390×90 的纪事插画。四个地区的照护场所分别绘制。


func _room() -> void:
	img.fill(Color("302725"))
	for y in 8:
		for x in 19:
			block(x*23-y%2*11,y*9,22,8,["4e4641","423c37","574f45"][brush.randi_range(0,2)])
	for x in [63, 329]:
		casement(x)
		block(x-33,49,67,3,"937856")
	for x in [7,108,276,376]:
		block(x,0,8,71,"31241f")
		block(x+2,0,4,67,"674b34")
		block(x+1,0,1,65,"896449")
	block(0,65,390,25,"533b2b")
	for y in [66,73,81]:
		block(0,y,390,2,"342b25")
	for i in 65:
		block(brush.randi_range(0,389),brush.randi_range(66,89),brush.randi_range(1,14),1,"714c35")


func _sickroom() -> void:
	_room()
	block(125,6,141,49,"2b2423")
	block(130,6,131,49,"514037")
	for x in [119,265]:
		block(x,3,7,82,"382923")
		block(x+1,3,4,81,"99734a")
		block(x+2,3,1,81,"c09a65")
		disc(x+3,4,4,"ccae76")
	for j in 58:
		var width := 11+absi(35-j)/2
		for side in [-1,1]:
			var x: int = 194 + side*64
			block(x-width/2,j+6,width,1,"5e332f")
			block(x-width/2+2,j+6,width/3,1,"904938")
			block(x+width/2-5,j+6,2,1,"ad855b")
	for x in range(121,261,14):
		disc(x+10,8,10,"7f4034")
		block(x+6,10,6,3,"995746")
	block(113,3,165,6,"63312b")
	block(114,5,162,2,"b59060")
	block(122,48,147,24,"6d5038")
	block(124,45,142,16,"bdad8c")
	for i in 7:
		block(137-i,39+i,28+i*2,1,"dfcca6")
		block(173-i*2,41+i,73+i*4,1,"527274")
	block(162,47,100,21,"394f51")
	block(166,48,96,14,"587675")
	for x in range(168,261,11):
		block(x,48,3,19,"496466")
		block(x+1,47,1,20,"658485")
	block(162,58,100,2,"c6ad79")
	block(162,61,100,1,"c6ad79")
	block(115,69,161,6,"473122")
	block(117,69,156,2,"b08854")
	for x in [47,306]:
		block(x,69,47,6,"815738")
		block(x,69,47,1,"c09a68")
		block(x+3,75,4,15,"402c20")
		block(x+39,75,4,15,"422e23")
	lamp(73,36)
	_bowl(331,62)
	_jar(312,56,"785133","b38857")


func _bowl(x: int,y: int) -> void:
	for j in 10:
		block(x-15+j/2,y+j,31-j,1,"91663e" if j < 8 else "533b26")
	block(x-16,y-1,33,3,"dab77a")
	block(x-12,y,25,1,"645040")
	stroke(x+3,y+1,x+17,y-16,"503e30",4)
	stroke(x+4,y,x+17,y-16,"c4b398",2)


func _jar(x: int,y: int,dark: String,light: String) -> void:
	disc(x,y+4,9,"372a20")
	disc(x,y+4,8,dark)
	disc(x-2,y+3,6,light)
	block(x-4,y-9,9,9,dark)
	block(x-3,y-9,4,9,light)
	block(x-6,y-10,13,3,"d3ae73")
	block(x-4,y-13,9,3,"6f5438")
	block(x-7,y+3,14,3,"cab27c")
	block(x-5,y+11,10,2,dark)


func _desk() -> void:
	_room()
	for shelf in [18,45]:
		block(117,shelf,160,4,"2b2220")
		block(119,shelf,156,2,"866344")
		for x in range(132,268,25):
			_jar(x,shelf-13,"485451","808570")
	block(0,63,390,27,"704a33")
	block(0,63,390,2,"bd9662")
	for i in 65:
		block(brush.randi_range(0,389),brush.randi_range(66,89),brush.randi_range(1,14),1,"96643d")
	_jar(35,60,"5c3c25","ac6834")
	_jar(59,66,"584637","996542")
	lamp(97,43)
	codex(124,69,"485246")
	codex(130,57,"954630")
	_bowl(220,68)
	for x in [255,261,267]:
		stroke(x,80,x+36,50,"697147",2)
		for j in [9,14,23,29]:
			disc(x+j+2,80-j,3,"929157")
			disc(x+j-2,84-j,3,"77814b")
	block(261,68,12,3,"d7b378")
	quill(322,72)


func make(scene: String) -> Texture2D:
	brush.seed = 147
	if scene.begins_with("shelter_"):
		_shelter(scene.trim_prefix("shelter_"))
	elif scene == "road":
		hill()
		tower(274,8)
		tower(334,11)
		block(257,31,108,23,"a58e6b")
		block(257,32,108,2,"cfbb89")
		for j in 16:
			block(303-j/2,37+j,4+j,1,"422f26")
		for y in 37:
			block(302-y*4,53+y,12+y*4,1,"af9872")
		flag(281,2,"803f34")
		steed(156,64,"835133","425669")
		steed(96,70,"ab8f61","903e31")
	elif scene == "desk":
		_desk()
	else:
		_sickroom()
	return ImageTexture.create_from_image(img)


func _roof(cx: int,y: int,span: int,east: bool) -> void:
	var tile := "33484d" if east else "713f32"
	var light := "64777a" if east else "a65a42"
	for j in 20:
		var half := span-28+int(j*1.6)
		block(cx-half,y+j,2*half,1,tile if j%4!=0 else light)
		if j%4 != 0:
			for x in range(-half+2,half,8):
				block(cx+x,y+j,1,1,light)
	block(cx-span-5,y+20,2*span+10,3,"3b2c27")
	block(cx-span+3,y+23,2*span-6,2,"86513d")
	if east:
		for sign_ in [-1,1]:
			for i in 13:
				var x: int = cx+sign_*(span-7+i)
				block(x,y+17-i*i/16,1,5,"33484d")
				block(x,y+17-i*i/16,1,1,GOLD)
			block(cx+sign_*(span-29),y-4,3,7,GOLD)


func _felt(cx: int, y: int, size: int) -> void:
	for i in 15:
		var side := 9+int((size-9)*i/14.0)
		block(cx-side,y+i,side*2,1,IVORY)
		block(cx+side/3,y+i,side*2/3,1,"ad9372")
	block(cx-size,y+15,size*2,24,"c9b390")
	block(cx+size/3,y+15,size*2/3,24,"987c61")
	for off in [15,18,35]:
		block(cx-size,y+off,size*2,2,"664139")
	block(cx-9,y+17,19,22,"6a4231")
	block(cx-6,y+20,13,19,DARK)
	block(cx-8,y-2,16,3,"654537")
	block(cx-5,y-1,10,1,"332827")
	for sign_ in [-1,1]:
		stroke(cx+sign_*7,y+1,cx+sign_*size,y+17,"78553c")


func _shelter(key: String) -> void:
	hill()
	for y in 25:
		block(205-y*3,65+y,22+y*3,1,"b99869")
	for i in 22:
		var x := brush.randi_range(6,380)
		var y := brush.randi_range(50,62)
		block(x,y-14,3,16,"513f30")
		disc(x+1,y-13,7,"42513e")
		disc(x-1,y-17,6,"5b683f")
		disc(x-4,y-18,3,"84804a")
	if key == "steppe":
		_felt(301,19,34)
		_felt(206,28,43)
		flag(150,25,"365662")
		steed(83,62,"8c5039","52636a")
	elif key == "persia":
		for x in [138,215,289]:
			disc(x,32,20,"385f60")
			disc(x-3,31,16,"467878")
			block(x,7,2,9,GOLD)
			disc(x+1,8,2,GOLD)
		block(93,29,244,38,"a77a53")
		block(93,30,244,3,"d4a96d")
		block(187,21,56,46,"c79b61")
		block(191,24,48,43,"375d64")
		for x in [114,149,180,215,250,281,316]:
			var wd := 16 if x==215 else 9
			disc(x,46,wd,"ebc386")
			block(x-wd,46,2*wd,21,"ebc386")
			disc(x,46,wd-3,"483326")
			block(x-wd+3,46,2*wd-6,21,"483326")
			block(x-wd+4,50,4,17,"765038")
	else:
		var east := key == "orient"
		var beam := "883e2e" if east else "5d4331"
		for x in [142,288,215]:
			var cy := 15 if x==215 else 23
			block(x-53,cy+20,106,45-cy,"c4a97c")
			for dx in [-40,-20,0,20,40]:
				block(x+dx-6,cy+27,12,11,"51413a")
				block(x+dx-5,cy+28,9,8,"98704d")
				block(x+dx-1,cy+27,2,11,beam)
			for dx in [-52,-31,-9,9,31,52]:
				block(x+dx-2,cy+21,4,45-cy,beam)
				block(x+dx-1,cy+21,1,45-cy,"ba8358")
			_roof(x,cy,58,east)
		block(208,40,15,26,"3b3029")
		block(208,41,5,25,"85523a")
		for i in 3:
			block(202-i*2,66+i*2,26+i*4,2,"ad9471" if i%2==0 else "806f56")
		if not east:
			block(213,2,3,15,"604737")
			block(209,6,11,3,"604737")
	# 门外的陶罐、分药木案和晾架。
	for x in [34,98]:
		block(x,35,4,49,"573a29")
	block(28,37,80,3,"8e6442")
	for x in [43,57,73,88]:
		block(x,39,1,9,"58442b")
		for i in 5:
			stroke(x,47,x+i*2-4,55+i%3,"81934c" if i%2 else "576439",2)
	block(20,71,96,5,"56392d")
	block(20,70,96,2,"c39b60")
	for x in [26,100]:
		block(x,75,5,16,"60422f")
	for x in [34,63,78,102,309,329]:
		var y := 64 if x<115 else 73
		disc(x,y,6,"794231")
		disc(x-1,y-1,5,"ae6743")
		block(x-3,y-8,7,4,"804632")
		block(x-4,y-9,9,2,"d2a166")
		block(x-4,y-3,1,4,"d7a067")
