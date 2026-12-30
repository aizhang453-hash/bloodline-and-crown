extends RefCounted
## 领地小画。使用本地画布和单独的随机数，尺寸与领地近景相配。
const W := 248
const H := 88
const INK := Color("241e23")
const DARK := Color("39292a")
const OAK := Color("784936")
const PINE := Color("aa7045")
const STRAW := Color("d39957")
const LIGHT := Color("f1cb83")
const PAPER := Color("e4d3ac")
const TEAL := Color("4c8880")
const RUST := Color("af4e33")
const BLUE := Color("3b5769")
const STEEL := Color("93a3a2")
const FAMILIES := {
	"anglo_saxon":["a15336","c39562"], "norse":["376578","c48f58"], "norse_gael":["3b7566","ad6541"],
	"gaelic":["567144","c67b49"], "pictish":["735071","9a8b73"], "welsh":["974536","7c9473"],
	"cornish":["377276","c48e62"], "cumbric":["6d703e","b68358"],
	"arabic":["506754","d7ba8d"], "persian":["306d7c","b37655"], "tabari":["575e39","a97349"],
	"oghuz":["963f2e","c2a77e"], "qarluq":["377973","c1ab8c"], "shiwei_folk":["826146","c3af8d"],
	"kimek_folk":["4c5a73","bd9969"], "yenisei":["924637","997153"],
	"han":["a14b37","b19264"], "yamato":["635475","c3aa73"], "sillan":["607c74","b69067"],
	"dali":["364e71","b68755"], "bohai":["485877","ad8262"], "khmer":["a14f2d","bd8e4b"]
}
var img := Image.create(W,H,false,Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
var folk: String
var year: int
var dye: Color
var wall: Color


func setup(d: Dictionary, date: int) -> void:
	folk = d.folk
	year = date
	rng.seed = int(d.seed) + 129
	var palette: Array = FAMILIES.get(folk,FAMILIES.anglo_saxon)
	dye = Color(palette[0])
	wall = Color(palette[1])
	img.fill(INK)


func box(x:int,y:int,w:int,h:int,c:Color) -> void:
	if w<=0 or h<=0:
		return
	var r := Rect2i(x,y,w,h).intersection(Rect2i(0,0,W,H))
	if r.has_area():
		img.fill_rect(r,c)


func dot(x:int,y:int,c:Color) -> void:
	if x>=0 and x<W and y>=0 and y<H:
		img.set_pixel(x,y,c)


func line(x:int,y:int,u:int,v:int,c:Color,t:=1) -> void:
	var n := maxi(1,maxi(absi(u-x),absi(v-y)))
	for i in n+1:
		box(x+roundi((u-x)*i/float(n)),y+roundi((v-y)*i/float(n)),t,t,c)


func oval(x:int,y:int,w:int,h:int,c:Color) -> void:
	for j in range(-h,h+1):
		var r := roundi(w*sqrt(maxf(0.0,1.0-j*j/float(h*h+0.5))))
		box(x-r,y+j,2*r+1,1,c)


func beam(x:int,y:int,w:int,h:int,c:=OAK) -> void:
	box(x-1,y-1,w+2,h+2,INK)
	box(x,y,w,h,c.darkened(0.34))
	box(x,y,maxi(1,w-1),maxi(1,h-1),c)
	if w>h:
		box(x,y,w,1,c.lightened(0.19))
		for i in w/5:
			box(x+rng.randi_range(0,w-6),y+rng.randi_range(1,maxi(1,h-2)),rng.randi_range(2,6),1,c.darkened(0.26))
	else:
		box(x,y,1,h,c.lightened(0.18))
		for i in h/6:
			box(x+rng.randi_range(1,maxi(1,w-2)),y+rng.randi_range(0,h-6),1,4,c.darkened(0.23))


func glow(x:int,y:int,r:int,c:Color,amount:float) -> void:
	for j in range(maxi(y-r,0),mini(y+r,H)):
		for i in range(maxi(x-r,0),mini(x+r,W)):
			var m := 1.0 - ((i-x)*(i-x)+(j-y)*(j-y))/float(r*r)
			if m>0:
				img.set_pixel(i,j,img.get_pixel(i,j).lerp(c,m*m*m*amount))


func cloth(x:int,y:int,w:int,h:int,c:Color,embroidered:=true) -> void:
	box(x-1,y-1,w+2,h+2,DARK)
	box(x,y,w,h,c)
	for i in range(x,x+w,4):
		box(i,y,1,h,c.darkened(0.17))
	for edge:int in [x+1,x+w-2]:
		box(edge,y,1,h,STRAW)
	for j:int in [y+1,y+h-3]:
		box(x,j,w,2,c.darkened(0.4))
		for i in range(x+2,x+w-1,3):
			dot(i,j,STRAW)
	if embroidered:
		for j in range(y+6,y+h-5,8):
			for i in range(x+6,x+w-4,8):
				for s:int in [-1,1]:
					line(i-3,j,i,j+s*3,STRAW)
					line(i+3,j,i,j+s*3,STRAW)
				dot(i,j,LIGHT)
	for i in range(x+1,x+w,3):
		box(i,y+h,1,2+(i%3),PAPER.darkened(0.25))


func fire(x:int,y:int) -> void:
	oval(x,y,20,4,INK)
	for j in range(-16,18,5):
		oval(x+j,y+1,3,2,OAK)
		oval(x+j,y,2,1,RUST)
	for i in range(-11,12,3):
		var h := rng.randi_range(6,15)-absi(i)/3
		for j in h:
			var a := x+i+roundi(sin(i+j*0.65))
			var b := 1+(h-j)/5
			box(a-b,y-j,b*2,1,Color("d95a22") if j>h/2 else Color("fe9a35"))
			if j<h*2/3:
				box(a-1,y-j,2,1,Color("ffe9a4"))
	for j in range(-16,18,6):
		oval(x+j,y+3-(j*j/92),3,1,OAK.lightened(0.09))
	glow(x,y-7,38,Color("ff982e"),0.25)
	glow(x,y-6,17,Color("ffd36c"),0.26)


func pot(x:int,y:int,r:int,h:int,c:Color,kind:="jar",band:=false) -> void:
	oval(x+2,y,r+2,1,DARK)
	for j in h:
		var t := j/float(h)
		var width := roundi(r*(0.4+0.62*sin((t+0.07)*PI)))
		if kind=="bowl":
			width=roundi(r*(0.43+0.59*sqrt(t)))
		elif kind=="bottle":
			width = roundi(r*(0.4+0.61*sin(t*3.7))) if t<0.74 else maxi(2,r/3)
		elif kind=="basket":
			width=r-2+j*2/h
		width = maxi(2,width)
		box(x-width,y-j,width*2+1,1,INK)
		box(x-width+1,y-j,width*2-1,1,c.darkened(0.39))
		box(x-width+1,y-j,width+width/3,1,c)
		box(x-width+2,y-j,2,1,c.lightened(0.35))
		if kind=="basket" and j%3==1:
			box(x-width+1,y-j,2*width-1,1,OAK)
			for k in range(-width+1,width-1,4):
				dot(x+k+j%2,y-j,STRAW)
		if band and (j==h/2 or j==h/2-3):
			box(x-width+1,y-j,2*width-1,1,BLUE if c==PAPER else LIGHT)
		if j==h-1:
			box(x-width,y-h,2*width+1,1,c.lightened(0.25))
			box(x-width+1,y-h-1,width*2-1,1,DARK)
