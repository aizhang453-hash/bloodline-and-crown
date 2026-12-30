extends "res://scripts/grand_art.gd"
## 三幅小画分别用议席、两城共市和封地文书表现城市生活。


func _elder(x: int, y: int, side: int, dye: String, n: int) -> void:
	for j in 21:
		var span := mini(14,5+j)
		block(x-span-1,y+7+j,2*span+2,1,"332725")
		block(x-span,y+8+j,2*span,1,dye)
		block(x+side*2,y+8+j,1,1,GOLD)
	stroke(x-side*7,y+11,x+side*3,y+15,"c29f72",2)
	disc(x,y,9,DARK)
	disc(x-1,y,8,["74523b","52423b","aea08c"][n%3])
	block(x-4+side*2,y-5,9,12,"aa7553")
	block(x-3+side*2,y-5,8,9,"d0a476")
	block(x+side*5,y,2,1,DARK)
	block(x+side*7,y+1,2,2,"d9b285")
	block(x-3+side*2,y+4,7,5,"79533b" if n%2 else "a7957a")
	disc(x-1,y-7,7,dye)
	block(x-10,y-7,20,4,"332e2a")
	block(x-9,y-6,18,1,GOLD)
	stroke(x-side*9,y+16,x+side*6,y+24,dye,5)
	block(x+side*8-2,y+24,7,4,"c5996b")


func _hall() -> void:
	img.fill(Color("3c3430"))
	for j in 8:
		for i in 21:
			block(i*20-j%2*10,j*9,19,8,["544d45","564b42","5a5048"][brush.randi_range(0,2)])
	for x in [30,93,156,228,296,360]:
		casement(x)
	for x in [0,61,125,190,258,326,388]:
		block(x-6,0,13,57,"312b25")
		block(x-4,0,8,57,"694f39")
		block(x-3,0,2,57,"a68460")
		block(x-9,12,18,3,GOLD)
		for j in 27:
			var height := maxi(1,17-j*2)
			block(x-j,0,2*j+1,height,"70523c")
	for x in range(5,391,19):
		block(x,47,16,23,"503b2f")
		block(x+1,48,14,2,"96704d")
	for i in 9:
		var x := 21+i*43
		_elder(x,35+int(i%2)*5,1 if i%4<2 else -1,["67513d","70463c","43585c","53573f"][i%4],i)
	for j in 4:
		block(0,65+7*j,390,7,"604635")
		block(0,65+7*j,390,5,"855e41")
		block(0,65+7*j,390,1,"a98157")
	for x in [14,93,158,203,294,362]:
		block(x-2,70,26,12,"563e32")
		block(x,69,24,12,"dbbf8e")
		for j in 4:
			block(x+3,71+j*2,14-j%2*3,1,"937558")
		disc(x+20,78,3,"984833")
	for x in [58,142,246,335]:
		block(x-8,59,17,22,"403028")
		block(x-7,62,13,17,"72503b")
		block(x-5,66,10,2,"392923")
		block(x-6,77,12,1,"b69056")
		for i in 3:
			disc(x+11+i*3,78+i%2*4,3,"9d7645")
			block(x+10+i*3,76+i%2*4,3,2,"debb72")


func _harbor() -> void:
	hill()
	for x in range(0,390,15):
		var y := brush.randi_range(35,52)
		block(x,y,14,64-y,"a58c6c")
		for j in 8:
			block(x+j-1,y-j-1,16-2*j,1,"834f3f")
		block(x+2,y+3,3,5,"59473d")
		block(x+9,y+2,3,9,"493b32")
	for x in [18,154,239,336]:
		tower(x,29)
		flag(x+14,5,BLUE if x==18 or x==239 else ROSE)
	block(0,62,390,28,"485f61")
	for i in 135:
		block(brush.randi_range(0,388),brush.randi_range(62,88),brush.randi_range(4,18),1,["718079","8a9283","354d53"][i%3])
	for x in [92,286]:
		stroke(x-40,73,x+40,73,DARK,3)
		for j in 9:
			block(x-38+j*2,74+j,76-j*4,1,"674737" if j%2 else "422e29")
		block(x-1,10,3,64,"4d392e")
		stroke(x-23,24,x+24,24,"46362d",2)
		for j in 40:
			var start: int = x-21+roundi(sin(j/11.0)*5)
			for k in 6:
				block(start+7*k,25+j,7,1,"a0654e" if k%2 else "debf91")
		stroke(x,10,x+38,73,"71583f")
		stroke(x,10,x-38,73,"71583f")
		block(x,9,16,6,"644039")
		block(x-19,84,44,1,"a78d66")


func _fief() -> void:
	hill()
	for x in [39,76,290,327]:
		tower(x,26)
		flag(x+10,4,ROSE)
		block(x,63,22,3,"534939")
	for x in [61,312]:
		block(x,43,15,22,"9a856a")
		disc(x+7,56,5,DARK)
		block(x+2,56,11,9,DARK)
	for x in range(0,390,17):
		for j in 9:
			stroke(x+j,69,x+j-24,89,"9c8b58" if x%2 else "706f49")
	for x in [123,217]:
		block(x-5,33,51,53,"584531")
		block(x-4,30,48,54,"dbbd8b")
		block(x,34,42,46,"e5cda2")
		for j in 9:
			block(x+5,39+3*j,29-int(j%3)*4,1,"9b7758")
		for y in [28,79]:
			block(x-8,y,55,6,"b89262")
			block(x-7,y+1,51,3,"edd2a2")
		block(x+15,64,4,22,"863e34")
		disc(x+18,70,7,"733528")
		disc(x+18,69,6,"a04a33")
		disc(x+18,69,3,"873d31")


func make(page: int) -> Texture2D:
	brush.seed = 5107
	match page:
		2: _hall()
		7: _harbor()
		8: _fief()
	return ImageTexture.create_from_image(img)
