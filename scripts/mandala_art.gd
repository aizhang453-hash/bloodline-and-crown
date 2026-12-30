extends "res://scripts/grand_art.gd"
## 贡船过水岸。砖塔、阶台、倒影和岸边的糖棕分层绘制。
const ABUT:="503731"
const LIT:="d89a5c"
const STONE:="ad633e"
const LEAF:="1c3635"


func shrine(x:int,y:int,n:int) -> void:
	for i in 3:
		block(x-2*n+2*i,y-i*2,n*4-i*4+1,2,ABUT)
		block(x-2*n+2*i,y-i*2,n*2+2-i*2,1,LIT)
	var height:=n+3
	y-=height+3
	block(x-n,y,2*n+1,height,ABUT)
	block(x-n+1,y,n*3/2,height,STONE)
	for j in [-n+1,-n+3,n-3,n-1]:
		block(x+j,y+1,1,height-2,LIT if j<0 else "804832")
	block(x-3,y+4,7,height-4,ABUT)
	block(x-2,y+5,5,height-5,"32292a")
	block(x-4,y+2,9,2,LIT)
	for tier in 4:
		var span:=n+2-tier*(n/4)
		var rise:=maxi(3,n/2-tier/2)
		block(x-span,y-2,span*2+1,2,ABUT)
		block(x-span,y-2,span+1,1,LIT)
		for i in range(1,rise):
			var r:=span-mini(i,2)
			block(x-r,y-i-2,2*r+1,1,"794337")
			block(x-r,y-i-2,r,1,STONE)
			block(x-r,y-i-2,1,1,LIT)
		for side in [-1,1]:
			block(x+side*(span-1),y-4,1,2,STONE)
		y-=rise+1
	stroke(x,y-4,x,y,LIT)
	disc(x,y-2,1,ABUT)


func palm(x:int,y:int,height:int) -> void:
	var top:=y-height
	stroke(x,y,x+4,top,"332c25",3)
	stroke(x+2,y,x+6,top,"885738")
	for side in [-1,1]:
		for i in 4:
			var tip:int=x+5+side*(5+3*i)
			var rise:=top-9+4*i
			stroke(x+4,top,tip,rise,LEAF,2)
			for j in 5:
				stroke(tip-j*side,rise,tip+(4-j)*side,rise+2+j,LEAF if i>0 else "345049",2)


func boat(x:int,y:int) -> void:
	for j in 4:
		block(x-25+3*j,y+j,52-j*6,1,"c38243" if j==0 else "432d25")
	stroke(x-24,y,x-30,y-5,"713f2d",2)
	stroke(x+23,y,x+32,y-7,"713f2d",2)
	for a in [-16,10,17]:
		disc(x+a,y-6,2,"432f27")
		block(x+a-2,y-4,4,4,"753e34")
		stroke(x+a+1,y-3,x+a-6,y+6,"432f28")
	block(x-11,y-6,18,6,"73402f")
	for j in 6:
		block(x-7-j,y-10+j,9+2*j,1,"edbb73" if j%3 else "bb773d")
	block(x-2,y-5,5,5,ABUT)


func make() -> Texture2D:
	brush.seed=867
	hill()
	for i in 86:
		var x:=brush.randi_range(0,389)
		var y:=brush.randi_range(41,56)
		disc(x,y,brush.randi_range(3,10),["284541","39564a","536549"][i%3])
	block(0,57,390,5,"423b2d")
	for x in range(126,340,10):
		block(x,48,10,10,"6b4031")
		block(x,49,3,8,LIT)
		block(x+3,49,5,7,ABUT)
		block(x,46,10,2,"392f2a")
		block(x,46,10,1,"c37746")
	for x in [146,318]:
		shrine(x,56,5)
	for x in [185,279]:
		shrine(x,55,8)
	for i in 5:
		block(190+i*2,55-2*i,85-i*4,2,"894d36")
		block(190+i*2,55-2*i,43-i*2,1,"ca8653")
	shrine(232,46,10)
	for i in 8:
		block(228-i,47+i*2,10+2*i,2,"d2965a" if i%2 else "815038")
	for y in range(62,90):
		var dx:=brush.randi_range(-3,3)
		for x in 390:
			var tint:=img.get_pixel(clampi(x+dx,0,389),123-y)
			img.set_pixel(x,y,Color("245054").lerp(tint,0.47))
	for i in 200:
		var x:=brush.randi_range(0,389)
		block(x,brush.randi_range(62,89),brush.randi_range(3,19),1,"d7b16b" if abs(x-112)<23 else ["70877a","426461","324f51"][i%3])
	for x in [38,64,352,376]:
		palm(x,64,28+(x%23))
	for i in 3:
		boat([109,162,279][i],[79,69,76][i])
	for i in 39:
		var x:=brush.randi_range(0,45)
		var y:=brush.randi_range(69,98)
		disc(x if i%2 else 389-x,y,brush.randi_range(3,8),LEAF)
	return ImageTexture.create_from_image(img)
