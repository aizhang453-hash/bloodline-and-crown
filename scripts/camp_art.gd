extends "res://scripts/grand_art.gd"
## 不同驻地的日暮营地。远山、屋顶和帐篷随地区变换。
const NIGHT:="24232d"
const EMBER:="e6803b"


func road_rider(x:int,y:int,region:String)->void:
	var cloak:String={"west":"77403a","orient":"404b5e","steppe":"426665","persia":"954437"}[region]
	steed(x,y,"b1764c" if region=="steppe" else "89503b",cloak)
	if region=="west":
		return
	# 披风从肩头垂下，身前系着行囊。
	for j in 14:
		block(x-10,y-19+j,14,1,cloak)
		block(x-10,y-19+j,1,1,NIGHT)
		block(x+2-j/3,y-19+j,1,1,"d7ab60")
	block(x-11,y-9,10,6,"723e2e")
	block(x-11,y-9,10,2,"bf8047")
	block(x-6,y-9,2,7,"462e2b")
	stroke(x+2,y-17,x+9,y-15,"c79365",2)
	block(x-4,y-25,9,7,NIGHT)
	block(x-2,y-24,6,6,"bf8455")
	block(x+3,y-23,2,1,NIGHT)
	if region=="persia":
		disc(x,y-26,6,"674241")
		disc(x-1,y-27,5,"dcc3a1")
		stroke(x-6,y-25,x+4,y-28,"b08d6e",3)
		stroke(x-5,y-25,x+5,y-27,"ffe3a8")
		stroke(x-4,y-23,x-11,y-15,"e1b878",2)
	elif region=="orient":
		for j in 8:
			block(x-j-1,y-32+j,3+j*2,1,"92704c" if j>4 else "d0a063")
		block(x-10,y-25,21,2,"553c34")
		block(x-10,y-26,21,1,"f6c274")
	else:
		for j in 8:
			block(x-1-j/2,y-33+j,2+j,1,"5a3930")
		block(x-5,y-27,11,4,"d8b281")
		stroke(x-15,y-30,x-6,y-9,NIGHT,2)
		for i in 3:
			stroke(x-20+i*3,y-23,x-8,y-12,"c3aa7a")
		stroke(x-13,y-18,x-9,y-11,"7c3f2d",4)


func palms(x:int,y:int)->void:
	stroke(x,y,x+4,y-33,"382932",3)
	stroke(x,y,x+4,y-33,"926040")
	for side in [-1,1]:
		for i in 4:
			var span:int=side*(6+i*3)
			for t in 16:
				var k:=t/15.0
				var h:=roundi(k*k*13-k*(8+4*i))
				block(x+3+roundi(k*span),y-36+h,2,4,"39343a" if i%2 else "4b403c")


func ridge(region:String)->void:
	var sky:Color=Color({"west":"475667","persia":"705165","steppe":"425871","orient":"514765"}[region])
	var light:Color=Color({"west":"eeaa77","persia":"f4c380","steppe":"9fbdbd","orient":"e09e8c"}[region])
	for y in 62:
		img.fill_rect(Rect2i(0,y,390,1),sky.lerp(light,minf(y/45.0,1.0)))
	for i in 34:
		block(brush.randi_range(5,385),brush.randi_range(1,19),1,1,"ceb5a1")
	disc(125,30,15,"efb274")
	disc(125,30,12,"ffe1a2")
	for i in 25:
		var x:=brush.randi_range(1,380)
		var y:=brush.randi_range(17,40)
		block(x,y,brush.randi_range(5,41),1,"d79772" if i%2 else "f1bb85")
	for x in 390:
		var height:=7 if region!="steppe" else 3
		var y:=roundi(37+height*sin(x/20.0)+sin(x/11.0)*3+cos(x/6.0)*2)
		block(x,y,1,26,"9b6b6b")
		y=roundi(47+sin(x/47.0)*4+cos(x/21.0)*3)
		block(x,y,1,33,"624f5b")
		y=roundi(54+sin(x/31.0)*4)
		block(x,y,1,38,"423b47")
		block(x,y+6,1,38,"41353a" if region=="persia" else "30323b")
	for i in 330:
		block(brush.randi_range(0,389),brush.randi_range(58,89),brush.randi_range(1,6),1,["52484b","6a5146","272532"][i%3])
	for x in [135,146,157]:
		var y:int=10+int(x)%6
		stroke(x,y,x+3,y+2,NIGHT)
		stroke(x+3,y+2,x+6,y,NIGHT)


func skyline(region:String)->void:
	var ink:="493f50"
	if region=="persia":
		for i in 13:
			var x:=155+i*8
			var y:=brush.randi_range(35,45)
			block(x,y,11,17,ink)
			block(x+1,y+3,2,3,"db9555")
			if i%4==0:
				disc(x+5,y,5,ink)
				block(x+4,y-9,1,7,ink)
		for x in [179,231]:
			block(x,24,6,26,ink)
			block(x-1,25,8,3,ink)
			block(x+1,21,4,5,ink)
			block(x+2,18,1,5,ink)
	elif region=="orient":
		for x in [177,214,238]:
			var levels:=3 if x==214 else 1
			for i in levels:
				var y:=40-i*9
				block(x-9,y,19,10,ink)
				for j in range(-14,15):
					var b:=y-5+mini(5,absi(j)/2)-maxi(0,absi(j)-10)
					block(x+j,b,1,y-b+2,ink)
				block(x+2,y+3,3,4,"dd8c4e")
			block(x,40-levels*9,1,9,ink)
	elif region=="west":
		for i in 39:
			block(157+2*i,42+i%2,2,13,ink)
		for x in [176,213]:
			block(x-15,34,31,11,ink)
			for j in 10:
				block(x-j-8,25+j,17+2*j,1,ink)
			for j in 4:
				block(x-11+7*j,38,2,3,"c18953")
		block(196,25,6,21,ink)
		block(198,18,2,9,ink)
		block(196,20,6,2,ink)
	else:
		for i in 4:
			var x:=158+i*26
			disc(x,48,9,ink)
			block(x-9,47,19,7,ink)
			block(x,47,3,6,"d58a57")
			stroke(x-2,37,x-7,29,"967677")
	for i in 22:
		var x:=brush.randi_range(90,346)
		var y:=brush.randi_range(47,53)
		block(x,y,1,8,"39343f")
		disc(x,y,brush.randi_range(1,4),"39343f")


func canvas(x:int,y:int,r:int,round_top:bool,red:bool)->void:
	var cloth:="a55642" if red else "d8b480"
	var shade:="6c3d41" if red else "89604e"
	var roof:=y-15
	var apex:=roof-r+2
	for s in [-1,1]:
		stroke(x,apex,x+s*(r+12),y,"a67b57")
		block(x+s*(r+12),y-4,2,6,NIGHT)
	block(x-r-2,roof-1,2*r+4,18,NIGHT)
	block(x-r,roof,2*r,15,cloth)
	block(x,roof,r,15,shade)
	for j in range(-r-1,r+2):
		var q:=absi(j)
		var rise:=r*0.67*sqrt(maxf(0.0,1.0-pow(q/float(r+1),2))) if round_top else float(r-q)
		var top:=roof-maxi(1,roundi(rise))
		block(x+j,top,1,roof-top+1,shade if j>0 else cloth)
		block(x+j,top,1,1,"f2ce8b" if j<0 else "b17c56")
	for d in [-8,0,9]:
		stroke(x,roof-roundi(r*0.65) if round_top else apex,x+d,roof,shade)
	if round_top:
		block(x-5,roof-roundi(r*0.65)-2,11,3,NIGHT)
	else:
		block(x-1,apex-9,2,11,NIGHT)
		for j in 15:
			block(x+j,apex-8+roundi(sin(j*0.5)),1,6-j/3,"b35138")
	block(x-r,roof+1,2*r,3,"723e39")
	block(x-r,roof+1,2*r,1,"eeb773")
	block(x-r,roof+11,2*r,2,shade)
	for j in 15:
		var span:=5 if round_top else 1+j/2
		block(x-span,roof+j,span*2+1,1,NIGHT)
		block(x-span,roof+j,1,1,"f4b662")
	block(x-3,y-10,5,10,"7e4734")
	block(x-2,y-5,3,5,"e48a3c")


func sitter(x:int,y:int,s:int,hue:String)->void:
	block(x-8,y-4,18,6,NIGHT)
	for j in 14:
		block(x-4-j/4,y-18+j,10+j/2,1,NIGHT)
		block(x-3-j/4,y-17+j,8+j/2,1,hue)
		block(x+(3+j/4)*s,y-17+j,2,1,"cd804c")
	disc(x,y-21,5,NIGHT)
	block(x-2,y-23,6,6,"b0714c")
	block(x+3*s,y-22,2,4,"f9b96b")
	block(x-5,y-25,11,3,hue)
	stroke(x+2*s,y-13,x+9*s,y-8,"da9453",2)
	stroke(x+8*s,y-6,x+12*s,y,NIGHT,3)


func fireside()->void:
	for j in range(-6,7):
		var span:=36-j*j
		block(207-span,78+j,2*span+1,1,"80503b" if absi(j)<4 else "593c36")
	sitter(181,75,1,"65695a")
	sitter(233,76,-1,"8f4239")
	stroke(184,67,193,66,IVORY,3)
	for i in range(-8,9):
		var flame:=brush.randi_range(8,20)-absi(i)
		block(207+i,78-flame,1,flame,"cf5431")
		if absi(i)<6:
			block(207+i,78-flame/2,1,flame/2,"ffac43")
	for x in [205,208,210]:
		block(x,72,2,6,"ffe199")
	for i in 16:
		block(brush.randi_range(201,215),brush.randi_range(44,63),1,1,"ef9e55")
	stroke(196,77,215,80,NIGHT,3)
	stroke(201,81,218,76,"422b2d",2)
	for x in [202,210]:
		block(x,79,2,2,EMBER)


func make(region:String)->Texture2D:
	brush.seed=1461
	ridge(region)
	skyline(region)
	canvas(71,61,16,region=="steppe",true)
	canvas(35,74,27,region=="steppe",false)
	canvas(352,67,20,region=="steppe",region=="orient")
	road_rider(119,55,region)
	if region=="persia":
		palms(317,61)
		palms(2,69)
	elif region=="orient":
		for x in [10,15,365,372,380]:
			var top:=brush.randi_range(5,34)
			stroke(x,89,x+6,top,"242c31",2)
			for j in range(top,73,10):
				block(x+2,j,5,1,"635146")
				stroke(x+4,j,x-6,j-9,"323738",2)
				stroke(x+4,j,x+14,j-7,"222c32",3)
		for x in [16,54,333]:
			block(x,47,2,28,NIGHT)
			block(x-3,46,8,3,NIGHT)
			block(x-8,49,7,10,"b4442d")
			block(x-7,51,5,5,"fea74e")
	elif region=="steppe":
		for x in [37,354]:
			for j in 5:
				block(x-18+7*j,67 if x==37 else 61,4,2,"873b31")
		flag(327,29,"346065")
	fireside()
	# 木轮车、行箱、卷毡
	block(260,61,50,8,"966541")
	for i in 3:
		block(259,59+i*4,53,2,"432e2b")
	block(260,58,51,2,"d59d62")
	stroke(304,65,336,72,"7e513a",3)
	for x in [268,292]:
		block(x-4,48,18,10,"5a3830")
		block(x-3,49,16,8,"b27647")
		block(x-3,52,16,2,"895436")
		for d in [0,9]:
			block(x+d,48,2,10,"584034")
	for x in [270,299]:
		disc(x,69,11,NIGHT)
		disc(x,69,9,"a77047")
		disc(x,69,8,"3a2f34")
		for i in 8:
			stroke(x,69,x+roundi(9*cos(PI*i/4)),69+roundi(9*sin(PI*i/4)),"956045")
		disc(x,69,3,"c18650")
		disc(x,69,1,NIGHT)
	for x in range(0,390,3):
		var rise:=brush.randi_range(1,6) if x>95 and x<301 else brush.randi_range(5,15)
		stroke(x,89,x-4,90-rise,NIGHT,2)
		stroke(x,89,x+5,91-rise,NIGHT,2)
	return ImageTexture.create_from_image(img)
