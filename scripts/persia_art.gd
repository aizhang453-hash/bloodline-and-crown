extends "res://scripts/grand_art.gd"
## 九世纪萨迈拉。螺旋塔隔水而立，前景随局势变换。
const SHADE:="56382f"
const BRICK:="ae673e"
const SUN:="e6aa68"
const LEAVES:="233932"


func minaret(x:int) -> void:
	block(x-20,47,40,8,SHADE)
	block(x-20,46,32,8,BRICK)
	block(x-20,46,39,2,SUN)
	for i in 5:
		var r:=16-i*3
		var y:=46-i*7
		for j in range(-r,r+1):
			var top:=y-7+roundi(float(j)*3/r)
			block(x+j,top,1,y+3-top,SHADE)
			if j<r*2/3:
				block(x+j,top+1,1,y+2-top,BRICK if j>=-r/2 else "c9864b")
			block(x+j,top,1,1,SUN)
			block(x+j,top+1,1,1,"7a4231")
	for i in 5:
		var r:=16-i*3
		var y:=44-i*7
		stroke(x-r,y,x+r,y-6,SHADE,2)
		stroke(x-r,y-1,x+r,y-7,"f0b464")
		stroke(x-r,y,x+r,y-6,BRICK)
	block(x-4,8,9,7,SHADE)
	block(x-4,8,6,7,BRICK)
	block(x-4,8,9,1,SUN)
	for i in [-3,0,3]:
		block(x+i,10,1,3,DARK)
	stroke(x-25,52,x-13,45,SUN,2)


func palm(x:int,y:int,h:int) -> void:
	var top:=y-h
	stroke(x-2,y,x+4,top,"392b27",4)
	stroke(x-2,y,x+4,top,"9a5f39")
	for side in [-1,1]:
		for i in 4:
			var span:int=side*(8+i*4)
			for j in 16:
				var at:int=top+roundi((0.055*j-1.6+i*0.34)*j)
				var u:int=x+5+(span*j)/16
				block(u,at,2,3+j%3,LEAVES)
				block(u,at,2,1,"777245" if side>0 else "415136")
				if j%3==0:
					stroke(u,at,u+side*2,at+6,LEAVES)
	for i in [-1,1]:
		disc(x+5+i*3,top+5,2,"a46230")


func waterwheel(x:int,y:int) -> void:
	disc(x,y,15,SHADE)
	disc(x,y,13,"786044")
	disc(x,y,12,"618378")
	for i in 14:
		var to:=Vector2.from_angle(i*TAU/14)*14
		var u:=x+roundi(to.x)
		var v:=y+roundi(to.y)
		stroke(x,y,u,v,SHADE,2)
		stroke(x,y,u,v,"b58147")
		block(u-2,v-1,5,3,"412e29")
		block(u-2,v-1,4,1,"dfaf72")
	for d in [-8,8]:
		stroke(x,y,x+d,y+14,DARK,3)
	disc(x,y,3,SHADE)
	disc(x,y,1,SUN)


func make(stable:bool) -> Texture2D:
	brush.seed=879
	var sky:=Color("668f97" if stable else "624855")
	var haze:=Color("f6d6a0" if stable else "ef9758")
	for y in 56:
		img.fill_rect(Rect2i(0,y,390,1),sky.lerp(haze,float(y)/55))
	var sy:=19 if stable else 32
	disc(139,sy,12,"eeb775")
	disc(139,sy,10,"ffe6a7")
	for i in 33:
		block(brush.randi_range(2,376),brush.randi_range(3,38),brush.randi_range(6,36),1,"e4c59b" if stable else "d38359")
	for i in 96:
		var x:=brush.randi_range(0,385)
		var y:=brush.randi_range(39,52)
		block(x,y,brush.randi_range(5,23),57-y,"a67d5f" if stable else "965743")
	for i in 110:
		disc(brush.randi_range(0,389),53,brush.randi_range(2,6),"4c5740" if stable else "593d33")
	minaret(223)
	for x in range(247,365,9):
		block(x,38,9,18,BRICK)
		block(x,38,9,1,SUN)
		block(x+2,41,5,13,"723f30")
		block(x+3,40,3,14,SHADE)
		block(x+1,37,2,1,SUN)
		block(x+5,37,2,1,SUN)
	for x in range(245,366,36):
		block(x,35,6,20,SHADE)
		block(x,35,4,19,"c67a45")
		block(x,35,6,1,SUN)
	block(0,55,390,2,"43352d")
	var water:=Color("245661" if stable else "493740")
	for y in range(57,78):
		var dx:=brush.randi_range(-3,3)
		for x in 390:
			img.set_pixel(x,y,water.lerp(img.get_pixel(clampi(x+dx,0,389),113-y),0.48))
	for i in 175:
		var x:=brush.randi_range(0,385)
		block(x,brush.randi_range(57,77),brush.randi_range(3,15),1,"f5c070" if abs(x-135)<18 else ("89afa0" if stable else "985c42"))
	for x in 390:
		var y:=roundi(69+5*sin((x-105)/64.0))
		block(x,y,1,90-y,"57432e")
		block(x,y,1,4,"a7834e" if stable else "9a6444")
	for i in 160:
		block(brush.randi_range(0,384),brush.randi_range(77,89),brush.randi_range(3,9),1,"796139")
	for x in [26,53,328,363]:
		palm(x,74,38+x%19)
	if stable:
		waterwheel(281,60)
		block(296,53,20,3,SHADE)
		stroke(295,57,311,71,SHADE,2)
		for x in range(193,264,6):
			stroke(x,80,x-3,74,"a09346",2)
			stroke(x,81,x+4,75,"6b823d",2)
	else:
		flag(273,37,"39252b")
		flag(302,33,"893f32")
		for x in [262,285,310]:
			disc(x,62,4,DARK)
			block(x-4,63,9,12,"472b28")
			stroke(x+4,70,x+8,44,"382e28")
			disc(x-3,70,5,"ab6944")
			disc(x-3,70,4,"59312f")
			disc(x-3,70,1,SUN)
	steed(98,65,"ad7449","25615d" if stable else "7c3231")
	disc(98,40,5,"c4a681")
	block(93,39,11,2,"ffe2b2")
	block(97,43,5,3,"8d5137")
	block(77,61,12,5,IVORY)
	block(82,61,2,5,"992f27")
	for j in 50:
		var x:=brush.randi_range(0,68)
		disc(x if j%2 else 389-x,brush.randi_range(78,94),brush.randi_range(3,8),LEAVES)
	return ImageTexture.create_from_image(img)
