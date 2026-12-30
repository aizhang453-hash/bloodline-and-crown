extends "res://scripts/grand_art.gd"
## 朱廊、郊庄与武家驻地。以横卷呈现不同季节。
func hall(x:int,y:int,r:int,red:bool) -> void:
	var wood:="a9422f" if red else "6d4938"
	block(x-r,y-1,2*r,6,"48322e")
	block(x-r+1,y-26,r*2-2,25,"432f31")
	for i in range(x-r+3,x+r-7,11):
		block(i,y-24,9,17,"b89a69" if i<x-12 or i>x+8 else "392931")
		for k in 5:
			block(i,y-24+k*3,9,1,"866044")
		block(i-2,y-27,3,28,wood)
		block(i-2,y-23,1,20,"d77748" if red else "a77950")
	for k in 3:
		block(x-r-6+k,y-30+k*2,2*r+12-2*k,2,["402832",wood,"c48854"][k])
	for i in range(-r-10,r+11):
		var end:=y-32-roundi(6*pow(absf(i)/float(r+11),6))
		var top:=y-48+maxi(0,absi(i)-r/2)*12/(r/2+10)
		block(x+i,top,1,maxi(2,end-top),"3c4851" if red else "826241")
		block(x+i,end,1,3,"222732")
		block(x+i,end+3,1,1,"c49563")
		if i%5==0:
			stroke(x+i*2/3,y-47,x+i,end,"566269" if red else "b08a60")
	block(x-r/2-2,y-50,r+4,3,"292a31")
	for sign_x in [-1,1]:
		block(x+sign_x*(r/2+2),y-53,2,5,"926c4a")
	for k in 5:
		block(x-11-k,y+k*2,23+2*k,2,"c6ac8b" if k%2==0 else "8d7864")
	for k in [-1,1]:
		var u:=x+15 if k==1 else x-r-2
		for i in range(0,r-11,7):
			block(u+i,y-10,2,12,wood)
		block(u,y-8,r-11,2,wood)
		block(u,y-4,r-11,2,"c77d50")


func bough(x:int,y:int,pink:bool) -> void:
	for k in 7:
		var u:=x+brush.randi_range(-25,25)
		var v:=y+brush.randi_range(-16,8)
		stroke(x,y+35,u,v,"493634",3)
		for i in 22:
			var ink:String=(["ca8578","dfab96","f1d4b7"] if pink else ["233c39","364c42","526044"])[i%3]
			disc(u+brush.randi_range(-12,12),v+brush.randi_range(-6,6),brush.randi_range(2,5),ink)


func courtier(x:int,y:int,ink:String) -> void:
	disc(x,y-20,4,"ca9264")
	block(x-4,y-27,7,5,"1f2029")
	block(x-4,y-31,4,5,"262631")
	for i in 17:
		var r:=4+i/4
		block(x-r,y-16+i,r*2,1,ink)
	block(x-6,y-13,16,7,"352e3c")
	block(x-6,y-14,15,7,ink)
	block(x+8,y-13,3,3,"d8a875")
	stroke(x+10,y-10,x+12,y-20,"e2c48b",2)
	block(x-8,y-1,18,1,"2b2630")


func make(page:int) -> Texture2D:
	brush.seed=5318+page
	hill()
	if page==8:
		mountain_court()
	elif page==9:
		truce_hall()
	elif page==6:
		detached_palace()
	elif page==7:
		hearing_room()
	elif page==3:
		granary()
	elif page==4:
		deeds()
	elif page==5:
		watch()
	elif page==0:
		block(0,54,390,36,"baa384")
		for i in 300:
			block(brush.randi_range(0,389),brush.randi_range(59,89),brush.randi_range(2,6),1,"ae9274")
		hall(39,62,49,true)
		hall(344,62,52,true)
		hall(195,63,77,true)
		bough(28,27,true)
		bough(360,27,false)
		for x in [66,94,281,311]:
			courtier(x,82,"573950" if x<195 else "384d53")
		for k in 55:
			block(brush.randi_range(0,150),brush.randi_range(10,89),2,1,"f7d5b6")
	elif page==1:
		for i in 31:
			var y:=59+i
			block(0,y,390,1,"8ba19a" if i%10!=0 else "737343")
			for x in range(0,390,12):
				if i%4==0:
					var u:=x+i*2
					stroke(u,y,u-2,y-3,"556036")
					stroke(u,y,u+2,y-4,"b5ad57")
		hall(284,59,52,false)
		bough(360,33,false)
		for i in 13:
			block(0,65+i,115+i*3,1,"9c895b")
		courtier(93,72,"584052")
		bough(12,36,false)
		courtier(59,75,"355154")
	else:
		hall(311,56,46,false)
		bough(379,34,false)
		for x in [45,117,193,261]:
			var hue:="843832" if x<180 else "344452"
			var y:=65 if x%3==0 else 71
			steed(x,y,"704735" if x<150 else "57443c",hue)
			block(x-10,y-18,14,12,hue)
			for i in 4:
				block(x-10,y-17+i*3,14,1,"ae8153")
			block(x-5,y-27,12,4,"262632")
			for d in [-1,1]:
				stroke(x+2,y-26,x+2+d*5,y-33,"d2a453",2)
			stroke(x+10,y-34,x+14,y-15,"ad804e")
			stroke(x+14,y-15,x+10,y+1,"ad804e")
			stroke(x+10,y-34,x+10,y+1,IVORY)
			block(x-20,y-49,2,44,"574130")
			block(x-31,y-49,11,24,hue)
			disc(x-26,y-40,3,IVORY)
	return ImageTexture.create_from_image(img)


# 国府仓前。米俵、木桥和水渠。
func granary() -> void:
	for i in 37:
		var y:=53+i
		var x:=178-i*2
		block(0,y,390,1,"b8a068")
		block(x-3,y,32+i*2,1,"695538")
		block(x,y,26+i*2,1,"638488")
		block(x+brush.randi_range(1,20+i*2),y,brush.randi_range(2,6),1,"bac2a2")
		for u in [brush.randi_range(0,91),brush.randi_range(213,384)]:
			block(u,y,5,1,"8c7348")
	hall(282,54,50,false)
	hall(51,56,38,false)
	bough(373,25,false)
	for i in 17:
		var x:=118+i*6
		block(x,62,5,13,"986438")
		block(x,62,1,13,"623e28")
		block(x,75,6,3,"56372c")
	for x in [120,165,215]:
		block(x,52,3,22,"673b28")
		block(x,51,3,3,"ddb35f")
	block(119,56,99,2,"7a4131")
	courtier(153,71,"404761")
	courtier(101,79,"6a4149")
	for row in 3:
		for n in 4-row:
			var x:=250+row*9+n*18
			var y:=79-row*10
			block(x,y,17,10,"694934")
			block(x+1,y,15,8,"cc9a52")
			block(x+1,y+2,14,2,"f0ce82")
			for offset in [3,12]:
				block(x+offset,y,2,9,"88603d")
	courtier(339,79,"485547")
	bough(9,33,false)


# 省厅案前。展开的田图、绳界、朱印与持笏的官员。
func deeds() -> void:
	hall(191,57,69,true)
	for x in [0,67,319,381]:
		block(x,0,11,90,"452e26")
		block(x+2,0,6,83,"9d3e2b")
	for i in 4:
		block(0,i*3,390,3,"61322a" if i%2==0 else "a55532")
	for i in 8:
		block(0,57+i*5,390,5,"986840" if i%2==0 else "8a5c3d")
		block(0,57+i*5,390,1,"62402f")
	for x in [26,79,284,340]:
		courtier(x,70 if x>60 and x<300 else 79,"3c4456" if x<190 else "733f4c")
	block(108,66,163,24,"50342b")
	for i in 34:
		block(131-i/2,53+i,119+i,1,"e8cc90")
	for i in 6:
		stroke(149+i*12,58,141+i*13,82,"ad8655")
		stroke(141,59+i*4,218,59+i*4,"ad8655")
	stroke(159,54,186,69,"3a7b7e",3)
	stroke(186,69,182,84,"3a7b7e",3)
	for i in 4:
		stroke(229+i*5,57,229+i*5,65+i,"5d4334")
	block(229,70,12,11,"a63526")
	block(230,71,10,9,"e2b472")
	for i in 3:
		block(231+3*i,72+i,2,7-i,"a63526")
	for x in [128,250]:
		stroke(x,53,x+(-17 if x<150 else 17),86,"64472e",5)
		stroke(x,54,x+(-17 if x<150 else 17),86,"f7ddaa",3)


# 国府闭门。堤外追讨使到达，寨上以火把传讯。
func watch() -> void:
	block(0,61,390,29,"917854")
	for i in range(61,90):
		block(0,i,152+(i-61)*3,1,"828678")
		stroke(brush.randi_range(0,60),i,brush.randi_range(62,121),i,"727866")
	hall(285,57,60,false)
	for x in range(202,390,6):
		if x>264 and x<310:
			continue
		var y:=brush.randi_range(39,44)
		block(x,y,5,71-y,"4e3931")
		block(x,y,2,65-y,"946c44")
		block(x+1,y-2,3,2,"b08754")
		block(x,55,6,3,"3c302a")
	block(260,33,54,41,"39252a")
	for x in range(264,311,4):
		block(x,36,3,37,"80422e")
	block(265,49,44,3,"34282a")
	block(264,57,46,4,"aa7141")
	block(285,35,4,38,"52362e")
	for i in 7:
		block(251-i,24+i,72+2*i,2,"313139" if i%2==0 else "626063")
	for x in [249,323]:
		block(x,34,3,41,"45322d")
		disc(x+1,34,5,"be612e")
		disc(x+1,31,3,"ecad4b")
		disc(x+2,30,1,IVORY)
	for x in [50,111,170]:
		var y:=74 if x==111 else 69
		steed(x,y,"583b31" if x==111 else "654b37","3a484d")
		block(x-7,y-17,11,14,"313543")
		block(x-5,y-24,9,7,"b5926f")
		block(x-8,y-27,13,5,"322a2a")
		stroke(x+7,y,x+9,y-48,"4e3830",2)
		stroke(x+9,y-48,x+10,y-54,IVORY,2)
		block(x-17,y-49,2,36,"5c4736")
		block(x-32,y-49,15,23,"743631")
		disc(x-25,y-40,3,"d6b782")
	bough(379,21,false)


# 池边的院御所。廊柱外能看见水中屋影，案前摊着院宣。
func detached_palace() -> void:
	for y in range(0,45):
		img.fill_rect(Rect2i(0,y,390,1),Color("8d6a76").lerp(Color("e7ad72"),y/44.0))
	disc(283,25,14,"ffe0a1")
	for x in 390:
		var crest:=35+roundi(4*sin(x/22.0)+5*cos(x/38.0))
		block(x,crest,1,55-crest,"665968")
		block(x,crest+9,1,49-crest,"3c4746")
	for x in range(0,390,7):
		disc(x,51,brush.randi_range(3,10),"384740")
	hall(199,58,52,false)
	block(0,58,390,32,"496267")
	for i in 200:
		var x:=brush.randi_range(10,388)
		var y:=brush.randi_range(59,89)
		var col:="d79a63" if absi(x-282)<17 else ("41454a" if absi(x-195)<47 else "638082")
		block(x,y,brush.randi_range(3,11),1,col)
	bough(380,27,true)
	for x in [128,349]:
		block(x,3,9,87,"472c2e")
		block(x+5,3,2,87,"994931")
	for y in [0,7,14]:
		block(0,y,390,5,"382635")
		block(0,y+4,390,2,"ab643e")
	for x in range(4,126,8):
		block(x,17,9,55,"8a5436" if x%16==4 else "61392e")
		for y in range(20,56,3):
			block(x,y,8,1,"ad7950")
	for y in range(72,91,4):
		block(0,y,390,4,"844731")
		block(0,y,390,1,"bc7540")
	for x in range(135,390,28):
		block(x,61,3,15,"672a28")
	block(135,62,255,2,"bb5235")
	courtier(53,75,"533e60")
	courtier(111,78,"37444d")
	block(61,71,43,5,"492f28")
	block(63,76,3,6,"402831")
	block(98,76,3,6,"402831")
	block(65,67,31,5,"f0d69a")
	for x in range(69,90,4):
		block(x,68,1,3,"6b4731")
	block(91,68,3,3,"b33423")
	for x in [24,321]:
		block(x,7,1,22,"402732")
		block(x-6,27,13,14,"cd6332")
		block(x-4,27,9,13,"ffda87")
		for y in [25,31,37,41]:
			block(x-7,y,15,1,"552e27")


# 两列御家人分坐议事，文书和朱印置于执权身前。
func hearing_room() -> void:
	block(0,0,390,90,"463239")
	for x in range(0,390,32):
		block(x+2,9,29,40,"b38c5e")
		for y in range(14,49,7):
			block(x+3,y,27,1,"79513a")
		block(x+16,9,1,40,"79513a")
	block(129,8,132,41,"8d4232")
	for x in range(137,255,7):
		block(x,10,3,39,"a44c33")
	for x in [26,110,274,357]:
		block(x,0,8,60,"3b2730")
		block(x+1,3,3,54,"66392e")
	block(0,6,390,5,"3f2a2a")
	block(0,11,390,2,"b17940")
	for y in range(49,90):
		block(0,y,390,1,"c7a976" if y%3 else "b49560")
	for x in range(-4,412,42):
		stroke(195+(x-195)*2/3,49,x,89,"584339",2)
	for y in [49,61,78]:
		block(0,y,390,2,"714a35")
	for x in [141,244]:
		block(x,12,9,33,"3f4b55")
		disc(x+4,24,3,"d8ad6a")
		block(x+3,21,3,7,"644436")
	block(164,49,63,7,"503649")
	courtier(194,50,"443954")
	for side in [-1,1]:
		for i in 3:
			var x:int=195+side*(72+42*i)
			var y:=61+i*11
			block(x-14,y-3,29,7,"523736")
			courtier(x,y,["354958","813f32","516248"][i])
			block(x-11,y-4,25,5,"2a2e37")
			stroke(x-10,y,x+9,y,"b18549")
	for y in [55,75]:
		block(162,y,67,6,"532b24")
		block(164,y+6,4,6,"37252b")
		block(223,y+6,4,6,"37252b")
		block(172,y-4,39,6,"f6daa2")
		for x in range(176,204,4):
			block(x,y-3,1,4,"735437")
		block(205,y-2,4,3,"b02c22")
		block(215,y-2,9,4,"2e2930")


# 山中行朝。重叠的山脊和杉木掩着别院，谷口是一队送信的骑手。
func mountain_court() -> void:
	for y in 90:
		img.fill_rect(Rect2i(0,y,390,1),Color("647781").lerp(Color("e1cbb0"),minf(1,y/43.0)))
	disc(244,23,13,"dfc59d")
	disc(244,23,11,"e8d5af")
	for n in 19:
		block(brush.randi_range(0,380),brush.randi_range(9,33),brush.randi_range(13,58),1,"cec2ab")
	for ridge in 4:
		var ink:String=["8a9190","728081","55676a","374e50"][ridge]
		for x in 390:
			var y:=roundi(21+ridge*10+sin(x*0.031+ridge*1.6)*7+cos(x*0.089+ridge)*3+13*sin(x*0.009))
			block(x,y+brush.randi_range(-1,1),1,90-y,ink)
		for n in 12:
			block(brush.randi_range(0,376),brush.randi_range(30,38)+ridge*8,brush.randi_range(6,59),1,["afb0a5","94a19b","798887","657875"][ridge])
	for x in 390:
		var y:=mini(80,roundi(56+x*0.080+sin(0.046*x)*5))
		block(x,y,1,34,"383f3b")
		block(x,y+3,1,10,"59604c")
		block(x,y+12,1,11,"877658")
		block(x,y+14,1,4,"b69a73")
	for n in 82:
		var x:=brush.randi_range(0,399)
		var y:=brush.randi_range(52,68)
		var size:=brush.randi_range(6,24)
		for i in size:
			var spread:=maxi(0,i/4-i%4)
			block(x-spread,y-size+i,2*spread+1,1,"364840" if n%3 else "46564a")
	block(8,52,130,14,"433630")
	for x in range(13,138,7):
		block(x,54,3,14,"836548")
	stroke(9,63,136,52,"b28f61",2)
	stroke(9,52,136,63,"896749",2)
	hall(66,58,55,false)
	for x in range(127,187,4):
		var step:=61+(x-127)/4
		block(x,step,7,4,"554841")
		block(x,step,6,1,"bdac89")
	for x in [136,179]:
		block(x,29,2,38,"483831")
		block(x-16,30,19,2,"624b37")
		block(x-15,32,14,24,"733f3c")
		block(x-14,33,11,21,"8d5047")
		disc(x-9,41,4,"c89a5e")
		disc(x-9,41,2,"8d5047")
		block(x-10,46,2,6,"c89a5e")
	courtier(108,67,"514054")
	steed(230,66,"77513e","783938")
	steed(287,71,"aa9377","444058")
	for x in [230,287]:
		var y:=44 if x==230 else 49
		disc(x,y,5,"c3956d")
		block(x-5,y-7,10,5,"242931")
		block(x-6,y-10,6,4,"2d3135")
		block(x-7,y+4,13,12,"4d4b48")
		for i in 3:
			block(x-7,y+6+i*4,13,1,"9b7550")
		stroke(x+1,y+5,x+10,y+11,"583a30",3)
		stroke(x-2,y+13,x+6,y+24,"493637",4)
		block(x+4,y+23,6,3,"2a272a")
		stroke(x-6,y+7,x-17,y-6,"392d2a",2)
		block(x-10,y+3,4,6,"ba8950")
	for x in [7,340,372,389]:
		stroke(x+3,90,x-6,-3,"302e2e",7)
		stroke(x+5,90,x-4,0,"51413b",2)
		for i in 20:
			var y:=brush.randi_range(1,63)
			var u:int=x+brush.randi_range(-23,16)
			stroke(x-2,y+8,u,y,"312e2c",2)
			disc(u,y,brush.randi_range(3,9),"233c39" if i%3 else "344944")
	for i in 65:
		block(brush.randi_range(0,389),brush.randi_range(78,89),2,1,"b5a374")


# 京都的交接。缄封的仪箱、书契和两方使者。
func truce_hall() -> void:
	block(0,44,390,46,"635046")
	block(0,24,390,7,"423233")
	for x in range(0,390,16):
		block(x,20,2,29,"89523b")
	block(0,21,390,2,"ba774c")
	block(0,42,390,4,"814430")
	for x in [0,288]:
		block(x,0,102,49,"442932")
		for i in 12:
			block(x,2+i*4,99,3,"98734f")
			block(x,2+i*4,99,1,"b59761")
		for k in [11,63,94]:
			block(x+k,0,3,49,"564033")
	for x in [6,95,282,376]:
		block(x,0,12,60,"39262b")
		block(x+2,0,6,56,"753e34")
		block(x+3,0,2,52,"a45e43")
	block(0,0,390,10,"493332")
	block(0,9,390,2,"ad7e51")
	for i in 7:
		block(0,48+i*7,390,6,"976f51" if i%2 else "87644c")
	for x in range(0,390,48):
		stroke(x,47,x+int((x-190)*0.36),89,"534035",2)
	for x in [65,141,250,330]:
		block(x-15,62,32,5,"533237")
		courtier(x,62,"523949" if x<195 else "36455a")
	for x in [39,350]:
		block(x-1,12,2,13,"9b7956")
		disc(x,30,9,"523432")
		disc(x,30,7,"cb8143")
		disc(x,30,5,"e3ba6e")
		for y in [25,29,33]:
			block(x-7,y,15,1,"ab6940")
		block(x-5,37,11,3,"35252c")
		block(x,40,1,5,"c58949")
	for y in range(56,83):
		block(121-(y-56),y,148+(y-56)*2,1,"512d2e" if y>77 else "783f36")
	block(96,80,199,2,"bf9056")
	for x in [103,275]:
		block(x,82,12,9,"39282d")
	for x in [140,178,216]:
		block(x,53,28,17,"2a2930")
		block(x+2,54,24,13,"433539")
		block(x-1,51,30,5,"30292e")
		block(x,51,28,1,"c99856")
		block(x+3,57,22,1,"9c7342")
		block(x+12,51,3,18,"b58745")
		disc(x+13,60,3,"bb8f54")
		disc(x+13,60,1,"713f36")
	block(148,70,89,9,"ddc49a")
	for x in range(152,231,4):
		block(x,71,1,brush.randi_range(3,6),"63513e")
	block(228,73,6,5,"9b4836")
	for x in [146,237]:
		block(x,68,3,12,"c8ab7b")
		block(x+1,68,1,12,"f3deb0")
