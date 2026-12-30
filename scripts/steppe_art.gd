extends "res://scripts/grand_art.gd"
## 毡帐、马群、迎使和风雪。用本地图案种子，查看画面不改变推演结果。

func yurt(x: int, base: int, size: int, hue: String) -> void:
	var top := base-size
	for j in 6:
		block(x-size-j,base-3+j,2*size+8,1,"59593e")
	for j in size+1:
		var span := mini(size,5+2*j)
		block(x-span-1,top+j,span*2+3,1,"59493b")
		block(x-span,top+j,span*2,1,"ad987c" if j<size/2 else "cdb899")
		block(x-span,top+j,span+int(span*0.4),1,"e1cdaa" if j<size/2 else "d5c1a0")
	for offset in [-3,-2,-1,0,1,2,3]:
		stroke(x+offset,top+2,x+offset*size/3,top+size/2,"968668")
	block(x-6,top,12,3,DARK)
	block(x-size,top+size/2,2*size,3,hue)
	block(x-size,top+size/2+3,2*size,1,GOLD)
	block(x-size,base-3,2*size,3,hue)
	var width := maxi(3,size/4)
	block(x-width-2,top+size/2,2*width+4,size/2+1,"745037")
	block(x-width,top+size/2+2,2*width,size/2-1,"362d2a")
	block(x-width+1,top+size/2+2,width-1,size/2-1,"885a43")
	for j in 10:
		block(x-4+j+roundi(sin(j*0.6)*2),top-1-j,4,1,"b6af9a")


func goat(x:int,y:int,white:bool) -> void:
	block(x-6,y+6,16,2,"51513f")
	block(x-4,y+1,2,6,DARK)
	block(x+3,y+1,2,6,DARK)
	var coat := "e0d2b7" if white else "9e7853"
	for i in 3:
		disc(x-4+4*i,y,3,coat)
	block(x-5,y+2,9,2,"ad9a7c" if white else "775039")
	block(x+4,y-4,5,5,"483930")
	block(x+6,y-3,1,1,"e2c79f")
	stroke(x+5,y-5,x+3,y-7,"654f36")


func make(page: int, snow: bool) -> Texture2D:
	brush.seed = 5267+page
	hill()
	for i in 8:
		var x := 10+i*52
		for j in 16:
			var span := int(j*1.45)
			block(x-span,24+int(5*sin(i*2.1))+j,span*2,1,"76817c" if j>5 else "a1aaa0")
	if page in [4,5]:
		for x in [39,325]:
			yurt(x,64,26,BLUE)
		flag(150,16,BLUE)
		flag(241,16,ROSE)
		yurt(195,68,42,"7a483b")
		for x in [102,294]:
			steed(x,62,"71503b",BLUE if page==4 else ROSE)
		for x in [14,57,164,217,339,365]:
			goat(x,78,x%3!=0)
	elif page==7:
		yurt(45,62,30,ROSE)
		yurt(341,62,30,BLUE)
		flag(85,22,ROSE)
		flag(305,22,BLUE)
		for i in 4:
			steed(117+i*53,55+i%2*13,["a3815e","5a4335","b49f86","64422f"][i],ROSE if i<2 else BLUE)
	else:
		yurt(307,60,32,BLUE)
		yurt(364,65,20,"945d41")
		flag(254,18,BLUE)
		for i in 18:
			goat(12+(i%9)*25+(i/9)*12,58+(i/9)*17+brush.randi_range(-3,4),i%5!=1)
		steed(261,65,"714632",ROSE)
	if snow:
		for i in 550:
			var y := brush.randi_range(0,88)
			block(brush.randi_range(0,389),y,1 if y<55 else 3,1,"d7d7c8")
	return ImageTexture.create_from_image(img)
