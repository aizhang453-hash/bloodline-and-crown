extends "res://scripts/grand_art.gd"
## 清晨的河畔。墙面、布幔、河流分层绘制。
func skyline() -> void:
	hill()
	for x in range(0,390,6):
		var y := brush.randi_range(38,52)
		block(x,y,8,23,"81664c")
		block(x,y,6,22,"b09875")
		block(x+2,y+3,2,3,"534138")
	for x in [37,302,347]:
		block(x,23,9,36,"715744")
		block(x+1,22,5,34,"b69771")
		block(x-2,29,13,3,"675241")
		block(x-2,27,13,2,"bca079")
		disc(x+4,21,4,"516964")
		stroke(x+4,17,x+4,12,"654934")
	for x in [110,231]:
		disc(x,44,26,"385456")
		disc(x-3,43,23,"536f6e")
		disc(x-7,43,19,"637e78")
		block(x-1,11,2,9,"614e39")
		disc(x,13,2,"cdab6b")
		block(x-34,41,68,25,"71503c")
		block(x-34,42,62,23,"b39570")
	for x in range(0,390,2):
		block(x,60,2,7,"856b54")
		block(x,57,1,4,"ad9169")
	for x in range(12,389,14):
		block(x-4,52,9,12,"443938")
		disc(x,52,4,"443938")
		block(x,52,4,12,"5f5147")
	for y in range(67,90):
		block(0,y,390,1,"475d60" if y%3 else "586d6a")
	for i in 97:
		block(brush.randi_range(0,389),brush.randi_range(69,89),brush.randi_range(1,20),1,"827b66")
	for y in 6:
		block(139+y,73+y,74-y*2,1,"694634" if y<4 else "422d26")
	block(173,33,2,40,"513f32")
	for y in 34:
		block(176,35+y,y+1,1,"ddc9a3" if y%8 else "8f6b50")
	stroke(177,34,211,68,"785337")
	for x in [3,13,364,377]:
		block(x,78,4,12,"453a2d")


func picture(key: String, region := "", tab := 0) -> Texture2D:
	if region != "":
		key = {"west":"tour","orient":"orient","steppe":"steppe","persia":"east"}[region]
	brush.seed=851
	img.fill(Color("584838"))
	match key:
		"tour":
			hill()
			for x in [55,117,303,245]:
				for y in 61:
					block(x-y,8+y,2*y+1,1,"495558" if y>=16 else "b2b5a5")
					block(x-y,8+y,y,1,"737e7a" if y>=13 else "dad6c2")
			for x in [24,59,288,331,359]:
				for y in 30:
					block(x-y/3,42+y,y*2/3+1,1,"364837")
			steed(180,57,"904e36","3b5961")
			steed(138,60,"aa9074","764e3c")
		"steppe":
			hill()
			for i in 130:
				var x:=brush.randi_range(0,389)
				var y:=brush.randi_range(63,89)
				stroke(x,y,x+1,y-3,"88794f")
			for x in [78,278]:
				for y in 20:
					block(x-12-2*y,28+y,25+4*y,1,"c4ae86" if y%8!=2 else "785045")
				block(x-45,48,90,23,"ad9675")
				block(x-45,50,90,4,"825441")
				block(x-9,50,18,21,"48352b")
				flag(x,3,"54787b")
			steed(160,61,"563c2c","457073")
			steed(208,59,"b39572","793f32")
		"crown":
			for i in 9:
				for j in 18:
					block(j*24-12*(i%2),i*10,23,9,"4f4944")
			for x in [55,145,245,335]:
				casement(x)
			block(0,66,390,24,"5d4131")
			block(130,66,130,23,"653734")
			block(130,66,130,2,"ac844d")
			for i in range(-35,36):
				var y:=25+int(absf(sin(float(i)*PI/17.0))*18)
				block(195+i,y,1,68-y,"885d34" if i>20 else "c09850")
				if i%17==0:
					disc(195+i,y,4,"eac785")
					disc(195+i,55,3,"673d35")
			block(160,62,71,3,"ecd092")
			lamp(83,44)
			lamp(291,44)
		"orient":
			hill()
			for x in [40,328,191]:
				for i in (3 if x==191 else 2):
					var y:int=58-i*21
					block(x-33,y,67,19,"653d2f")
					for j in 5:
						block(x-29+j*13,y+2,9,14,"b99e73")
						block(x-26+j*13,y+2,1,14,"775440")
					for j in 13:
						block(x-23-j*2,y-13+j,47+j*4,1,"385454" if j%3 else "4b6966")
					for side in [-1,1]:
						stroke(x+side*35,y-3,x+side*53,y-7,"273a38",2)
					block(x-47,y,95,2,"a37b49")
			block(0,73,390,17,"5f5346")
			for j in 5:
				block(154-j*4,74+j*3,75+j*8,2,"a09074")
			for x in [103,279]:
				block(x,51,3,28,"4b382c")
				disc(x+1,52,7,"8e4636")
				block(x,46,3,12,"ca875c")
		"synod":
			for i in 10:
				for j in 18:
					block(j*24-i%2*12,i*10,23,9,"4f4e49")
			for x in [50,132,258,340]:
				casement(x)
			block(0,64,390,26,"554234")
			block(191,9,8,55,"b58f5e")
			block(173,21,44,6,"cba86c")
			block(107,57,176,32,"723d35")
			block(104,54,182,5,"c8b78f")
			block(191,65,7,21,"ba945a")
			block(183,71,23,5,"ba945a")
			codex(159,55,"66523a")
			lamp(115,38)
			lamp(253,38)
		"merchant":
			hill()
			for y in range(49,90):
				block(0,y,390,1,"496568" if y%3 else "5e7878")
			for i in 95:
				block(brush.randi_range(0,385),brush.randi_range(52,88),brush.randi_range(2,20),1,"838773")
			for x in [68,240]:
				for i in 10:
					block(x-47+i,53+i,94-i*2,1,"6b4933" if i<7 else "382c26")
				block(x-3,5,4,48,"4d392b")
				for y in 38:
					block(x+2,11+y,y+1,1,"ccc0a1" if y%9 else "9c6846")
					block(x-6-y,11+y,y,1,"9a6a4d" if y%6 else "825444")
			block(0,76,390,14,"6b503a")
			for x in [25,45,139,310,331,350]:
				block(x,60,20,19,"45392b")
				block(x+1,61,17,16,"976e48")
				stroke(x,60,x+16,76,"b69366",2)
				stroke(x+17,60,x+1,76,"634830",1)
		"service":
			hill()
			for x in [74,226,297]:
				for i in 41:
					block(x-7-i,29+i,14+2*i,1,"af976e" if i%9!=1 else "786546")
					block(x,29+i,6+i,1,"846d51")
					block(x-i/3,29+i,i/2+1,1,"453b31")
				flag(x-6,4,"6a4b40")
			steed(140,58,"71503c","3d5558")
		"memory":
			for y in 9:
				for x in 18:
					block(x*25-y%2*12,y*10,24,9,["403e39","4e4741","514b44"][brush.randi_range(0,2)])
			casement(63)
			casement(327)
			block(0,64,390,26,"50392b")
			block(0,65,390,2,"94714c")
			for i in 4:
				codex(124+i%2*6,68-i*11,["4a5057","66523a","4d584a","70433c"][i])
			quill(215,68)
			lamp(85,46)
			lamp(278,45)
			for i in 4:
				stroke(325+i*4,84,338+i*5,57,"737852",2)
				disc(338+i*5,57,3,"a99072")
		_: skyline()
	if region != "":
		_folio(region,tab)
	return ImageTexture.create_from_image(img)




## 地方志沿用各地的天际线。前景的灯盏、军旗和脚手架按所在页绘制。
func _folio(region: String, tab: int) -> void:
	var pigment: String = {"west":"815344", "persia":"42726a", "steppe":"485d7a", "orient":"863e37"}[region]
	match tab:
		1, 6:
			# 卷轴、镇纸与墨线。沿用同一把尺，每开一卷描不同的河道。
			block(0,55,390,35,"594031")
			for y in [56,64,78,85]:
				block(0,y,390,1,"886449")
			for j in 5:
				codex(9+j%2*5,83-j*10,pigment if j%2==0 else "735736")
			for y in 49:
				var edge := y/5
				block(108-edge,y+37,167+2*edge,1,"d1b688" if y<45 else "846846")
				if y > 1 and y < 43:
					block(111-edge,y+37,161+2*edge,1,"d9c29a")
			for x in [101,278]:
				block(x+1,32,10,57,"694a30")
				block(x,37,11,47,"a07b53")
				block(x+2,37,7,46,"eddbac")
				block(x+3,33,5,4,GOLD)
			for j in 9:
				for k in 5:
					block(124+j*9,45+k*6,brush.randi_range(3,7),2,"715643" if k>0 else pigment)
			for i in 52:
				var y := 57 + int(5*sin(i*0.13)+6*cos(i*0.2))
				block(210+i,y,2,2,"587370")
				if i%15==9:
					disc(211+i,y+2,3,pigment)
					disc(211+i,y+2,1,"eed499")
			quill(311,78)
			lamp(84,52)
		2:
			for x in [45,315]:
				block(x-16,82,63,7,"40342a")
				for i in 4:
					block(x-12+i*2,77-i*4,55-i*4,4,"a28259" if i%2==0 else "695540")
				for i in 8:
					block(x+i,56+i,32-2*i,1,"705139" if i%3==1 else "bd955c")
				disc(x+16,51,7,"d0843b")
				disc(x+17,53,4,"efd294")
				for i in 13:
					block(x+12+i/3,54-i,6-i/3,1,"e9ad4e")
				for i in 24:
					block(x+16+roundi(3*sin(i*0.29)),38-i,2,1,"c9bda6")
		3:
			for x in [23,315]:
				for j in 4:
					var u: int = x + j*13
					var y: int = 13 + j%2*6
					stroke(u,y,u+10,89,"382b20",3)
					stroke(u+1,y,u+11,89,"b59462")
					for i in 12:
						block(u-i/4,y-11+i,1+i/2,1,"d2c7a8" if i<8 else "77786e")
				flag(x+42,13,pigment)
				for i in 3:
					var u: int = x + i*19
					disc(u,71,17,DARK)
					disc(u,71,15,GOLD)
					disc(u,71,13,pigment)
					stroke(u,59,u,82,"d3b588",2)
					disc(u,71,6,"5c5444")
					disc(u-1,70,4,"c5b68f")
					disc(u-2,69,2,"efe2bc")
		4:
			for x in [8,291]:
				for i in 3:
					var u: int = x+i*30
					block(u,15,4,75,"583e30")
					block(u,15,1,74,"b89c73")
					for y in [25,50,75]:
						block(u-5,y,39,3,"775b3d")
						if i < 2:
							stroke(u+4,y+1,u+30,y-22,"534537",2)
				for i in 3:
					block(x+67+i*2,73+5*i,24,4,"b58e5f")
					disc(x+67+i*2,75+5*i,2,"e2c18b")
		5:
			for x in [16,337]:
				flag(x,11,pigment)
				steed(x+14,66,"9f704c",pigment)
