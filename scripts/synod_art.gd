extends "res://scripts/grand_art.gd"
## 大会与教产的两张案头画，只使用画笔自己的随机数。


func _cleric(x: int, y: int, side: int, dye: String, shadow: String, hair: String) -> void:
	var light := "e2ba86" if x % 3 else "cfa177"
	for d in 24:
		var width := mini(15, 6 + d)
		block(x - width - 1,y + 7 + d,width * 2 + 3,1,"302524")
		block(x - width,y + 8 + d,width * 2 + 1,1,shadow)
		block(x - width + 2,y + 8 + d,width + 6,1,dye)
		block(x + side * 5,y + 8 + d,2,1,"b2884f")
	stroke(x-7, y+9, x+side*3, y+14, "dbbf86")
	stroke(x+7, y+9, x+side*3, y+14, "dbbf86")
	block(x + side*3, y+14, 2, 5, "f3cf8f")
	block(x + side*3-1, y+15, 4, 1, "f3cf8f")
	disc(x,y,8,"3c2920")
	disc(x,y,7,hair)
	block(x-4+side,y-5,10,11,"976346")
	block(x-3+side*2,y-5,8,10,light)
	block(x-4,y-7,9,2,light)
	block(x-1+side*5,y,2,1,"42322a")
	block(x+side*6,y+1,2,2,light)
	block(x-3+side*3,y+5,8,3,hair)
	block(x-4+side*3,y+4,7,3,hair)
	block(x-2+side*5,y+4,3,1,"85513a")
	stroke(x-side*11, y+18,x+side*6,y+24,shadow,4)
	block(x+side*7-2, y+22, 7, 4, light)


func _paper(x: int, y: int, width: int, rows: int) -> void:
	for j in rows * 3 + 7:
		var left := x - j / 5
		block(left - 1,y+j,width+j*2/5+2,2,"5d3d25")
		block(left,y+j,width+j*2/5,1,"d6b781")
		block(left+1,y+j,width+j*2/5-3,1,"ecd29e")
	for j in rows:
		block(x+4,y+4+j*3,width-10-j%3*2,1,"957451")
	block(x+4,y+4,3,4,"a35335")


func _bench() -> void:
	for j in range(41,90):
		var half := 58 + (j - 41) * 2
		block(195-half,j,half*2,1,"795038" if j % 7 else "916646")
		block(195-half,j,3,1,"c29a5d")
		block(192+half,j,3,1,"bd9058")
		block(195-half/3,j,2*half/3,1,"773a37")
		block(195-half/3,j,2,1,"c29255")
		block(193+half/3,j,2,1,"c29255")
	_cleric(195,20,1,"a2523b","713428","d4c29f")
	for side in [-1, 1]:
		_cleric(195+side*58, 29, -side, "ac976c", "675548", "47382e")
		_cleric(195+side*91, 43, -side, "48616a", "2e3f49", "b69873")
		_cleric(195+side*129, 62, -side, "875044", "5c3531", "5c4735")
		_paper(185+side*41,56,22,2)
		_paper(181+side*78,73,26,3)
		lamp(195+side*148, 25)
	_paper(181,46,28,3)
	codex(166,73,"494136")
	for side in [-1,1]:
		block(195+side*44,70,6,4,"d7ad62")
		block(196+side*44,69,4,1,"fcdda1")


func _desk(coins: bool) -> void:
	for y in range(57,90):
		block(0,y,390,1,"71442a" if y % 7 == 0 else "83593c")
	for i in 90:
		block(brush.randi_range(0,389),brush.randi_range(58,89),brush.randi_range(3,16),1,"70452f")
	for i in 4:
		codex(34+i%2*7,70-i*11,["4d4a54","824a36","445952","744438"][i])
	for j in 6:
		block(131,53+j*5,117,4,"885536")
		block(135,53+j*5,109,3,"b98d5d")
	_paper(140,51,49,7)
	_paper(192,51,49,7)
	block(189,53,3,28,"9f774f")
	disc(231,73,5,"69271c")
	disc(231,72,4,"a23d2c")
	block(229,70,3,2,"d66a46")
	quill(258,73)
	lamp(110,35)
	if coins:
		for i in 5:
			var x := 302+i*14
			var base := 69 + i%2*9
			for j in [4,2,6,3,5][i]:
				block(x,base-j*3,13,4,"553b26")
				block(x+1,base-j*3,11,3,"b47b39")
				block(x+2,base-j*3,9,1,"f2ca79")
				block(x+3,base-j*3,2,2,"ffe0a2")
	else:
		codex(305,69,"493043")
		codex(309,59,"494938")
		lamp(338,25)


func make(scene: String) -> Texture2D:
	brush.seed = 4671
	img.fill(Color("312b28"))
	for j in 9:
		for i in 17:
			block(i*25-j%2*12,j*10,24,9,["4f4841","514b43","49463e"][brush.randi_range(0,2)])
	for x in [42,124,266,348]:
		casement(x)
	for x in [82,166,224,308]:
		block(x-6,0,12,62,"3c3530")
		block(x-4,0,7,62,"73604e")
		block(x-2,0,2,62,"94826d")
		block(x-8,49,16,4,"916f51")
		block(x-7,53,14,9,"59483a")
	block(177,0,36,45,"773735")
	block(179,0,2,45,"c29860")
	block(209,0,2,45,"c29860")
	block(194,2,3,20,"e0b86b")
	block(188,6,15,3,"e0b86b")
	block(0,62,390,28,"46362d")
	if scene == "meeting":
		_bench()
	else:
		_desk(scene == "ledger")
	return ImageTexture.create_from_image(img)
