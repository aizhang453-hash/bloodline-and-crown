extends "res://scripts/grand_art.gd"
## 四幅 390 × 90 小景。随机数仅用于墙上的斑驳和木纹。


func _room(red: bool) -> void:
	for y in 7:
		for x in 13:
			var left := x*34-y%2*17
			block(left,y*10,33,9,["4a463e","554f47","47453e","5c564d"][brush.randi_range(0,3)])
			block(left+1,y*10,31,1,"655e51")
	for x in [30,109,272,353]:
		block(x,0,10,59,"291f19")
		block(x+1,0,6,58,"5d432f")
		block(x+2,0,1,58,"866944")
	for x in [72,317]:
		casement(x)
	for x in [127,219]:
		block(x,0,43,55,"31241f")
		block(x+2,0,39,53,ROSE if red else BLUE)
		for i in [4,37]:
			block(x+i,0,1,51,"b18d5e")
		for i in 8:
			block(x+6+i*4,47+i%2*2,4,2,"b18d5e")
	for y in range(57,90):
		block(0,y,390,1,["473425","745139","674934","684831","603f2d","5d402d","63432f","6b4931"][y%8])
	for i in 80:
		block(brush.randi_range(0,389),brush.randi_range(59,89),brush.randi_range(2,30),1,"533a2a")


func _primer() -> void:
	_room(false)
	lamp(90,35)
	codex(7,69,"555f53")
	codex(14,58,"673e31")
	quill(294,76)
	for signum in [-1,1]:
		for i in 79:
			var x: int = 194+signum*i
			var y := 22 + (i-30)*(i-30)/180
			block(x,y-3,1,58,DARK)
			block(x,y,1,54,"894b39")
			if i>73:
				continue
			block(x,y-1,1,51,"937552")
			block(x,y-1,1,47,"ccaf7f")
			block(x,y-1,1,45,"e2c89b" if i>3 else "a38c69")
			if i in [8,9,66,67]:
				block(x,y+2,1,37,"905840")
			if i>11 and i<65:
				block(x,y+3,1,1,"ad7644")
				block(x,y+39,1,1,"ad7644")
				if signum>0 or i<24 or i>54:
					for line in 7:
						if i%11!=0 and (line<6 or i<41):
							block(x,y+7+line*4,1,1,"604838")
	for x in range(141,170):
		block(x,30,1,25,"9b7740")
		block(x,31,1,23,"687569")
	disc(155,42,7,"354955")
	disc(161,36,4,"395464")
	block(162,35,1,1,IVORY)
	stroke(165,36,170,38,"e4b766")
	for i in 3:
		stroke(156,43+i*2,144,33+i*3,"8193a0",2)
	stroke(153,46,145,51,"2e4149",3)
	stroke(195,64,198,86,"86402e",3)


func _cradle() -> void:
	_room(false)
	lamp(83,33)
	lamp(302,30)
	for i in 94:
		var y := 7+absf(46.0-i)*0.37
		block(148+i,int(y),1,8,"30251e")
		block(148+i,int(y),1,6,"6d4831")
		block(148+i,int(y)+2,1,2,GOLD)
	for side in [-1,1]:
		for j in 45:
			var x: int = 194 + side*(15+mini(21,j*2/3))
			block(x-10,15+j,20,1,"33504c")
			block(x-8,15+j,4,1,"617267")
			block(x+4,15+j,4,1,"455e57")
			block(x-9,15+j,1,1,GOLD)
		block(187+side*36,45,16,3,"c69856")
	disc(194,8,5,"a18250")
	disc(193,7,3,"d6b472")
	for x in [132,256]:
		block(x-2,39,5,27,"68452e")
		disc(x,38,4,GOLD)
	block(134,44,120,14,"392b20")
	block(136,45,115,12,"7c5036")
	for i in 109:
		var y := 50+roundi(2*sin(i/10.0))
		block(139+i,y,1,9,IVORY)
		block(139+i,y+2,1,7,"a7916e")
	for x in [138,244]:
		block(x,65,7,12,"422c20")
	block(128,56,134,14,"402e26")
	block(131,57,128,10,"99653f")
	for j in 10:
		var x := 136 + j*13
		block(x,59,4,7,"653d2b")
		block(x,58,1,8,"ce9f62")
	for i in 140:
		var y := 79-(i-70)*(i-70)/390
		block(124+i,y,1,6,"40291e")
		block(124+i,y,1,3,"a97947")
	disc(324,73,8,"523021")
	disc(323,72,7,"9b5140")
	stroke(317,70,327,75,"ccac6b",2)


func _quay() -> void:
	hill()
	block(0,55,390,35,"536a71")
	for i in 110:
		block(brush.randi_range(0,390),brush.randi_range(55,87),brush.randi_range(3,24),1,["455d65","849594","707e7b"][i%3])
	for x in [3,34,69,95,310,347,380]:
		tower(x,52)
	for side in [0,1]:
		block(side*304,54,86,12,"60594c")
		block(side*304,56,86,2,"90836b")
	for i in 119:
		var y := 64-(i-59)*(i-59)/260
		block(137+i,y,1,9,"38271e")
		block(137+i,y+1,1,2,GOLD)
		block(137+i,y+4,1,3,"73503b")
	block(194,6,3,60,DARK)
	stroke(148,55,195,11,"45382c")
	stroke(195,11,247,55,"45382c")
	for i in 33:
		var x:=165+roundi(sin(i*0.099)*5)
		for stripe in 7:
			block(x+stripe*9,17+i,9,1,"954f42" if stripe%2 else "d1b995")
	block(161,15,74,3,"523b2b")
	for i in 9:
		var x:=156+10*i
		disc(x,65,5,"422e25")
		disc(x,65,4,BLUE if i%2 else ROSE)
		disc(x,65,1,GOLD)
	for x in [22,341]:
		block(x,0,25,90,DARK)
		block(x+2,0,17,90,"664631")
		block(x+3,0,2,90,"a67849")
	block(0,81,390,9,"4a3325")
	block(0,81,390,2,"ad8151")
	block(54,64,59,20,"39281e")
	block(56,65,54,17,"d2b68a")
	stroke(57,65,84,76,"936f4e")
	stroke(84,76,110,65,"936f4e")
	disc(84,75,5,"8a3c30")
	disc(83,74,2,"aa6043")


func _seal() -> void:
	_room(true)
	shield(148,"563637",false)
	shield(240,"394e5c",true)
	lamp(84,33)
	lamp(303,33)
	block(127,56,134,22,DARK)
	block(129,55,130,20,"754039")
	block(129,55,130,2,"aa8757")
	block(129,72,130,2,"ad8757")
	for i in 71:
		var x:=159+i
		var y := 35+mini(i%17,17-i%17)*2
		block(x,y,1,66-y,"332a20")
		block(x,y+1,1,62-y,"a37943")
		block(x,y+1,1,2,"e0bc7d")
	block(158,51,73,12,"906231")
	block(158,52,73,2,"ecc78a")
	block(158,60,73,2,"d7ad68")
	for x in [159,176,193,210,227]:
		disc(x,34,3,"c39a61")
		disc(x-1,33,1,"ebc88d")
		disc(x+1,57,4,"6e512b")
		disc(x+1,57,3,"384a55" if x!=193 else "824237")
		block(x,55,2,1,IVORY)
	block(249,64,59,17,"ddc498")
	for j in 3:
		block(253,67+j*4,29,1,"866845")
	disc(295,76,8,"833325")
	disc(295,76,6,"b05d42")
	disc(295,76,4,"8b3d31")
	quill(21,69)
	codex(316,65,"3f5353")


func paint(tab: int) -> Texture2D:
	brush.seed = 2467+tab
	img.fill(Color("312d28"))
	match tab:
		0: _primer()
		1: _cradle()
		2: _quay()
		3: _seal()
	return ImageTexture.create_from_image(img)
