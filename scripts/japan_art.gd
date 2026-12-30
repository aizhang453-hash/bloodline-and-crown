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
	if page==0:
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
