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
	if page==3:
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
