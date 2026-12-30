extends RefCounted
## 各地盔甲的像素形制。盔顶、护颊、盔缘、胸甲、披挂、漆色、缚带。
const KITS := {
	"anglo_saxon":["rib","cheek","brow","ring","right","686e73","894939"],
	"norse":["rib","open","brow","ring","belt","626971","486579"],
	"norse_gael":["cone","open","plain","ring","check","576768","6c4743"],
	"gaelic":["cap","short","braid","hide","check","726153","455e47"],
	"pictish":["rib","short","braid","hide","left","645b53","6e5167"],
	"welsh":["cone","mail","brow","ring","both","696964","894a3e"],
	"cornish":["cap","cheek","brow","hide","belt","615851","426160"],
	"cumbric":["rib","mail","plain","ring","left","596266","737747"],
	"danelaw":["rib","cheek","brow","ring","right","636674","874336"],
	"persian":["cone","mail","plain","ring","cord","566274","45596d"],
	"arabic":["cap","mail","wrap","ring","both","545255","c4b599"],
	"tabari":["rib","mail","plain","ring","left","576364","476359"],
	"oghuz":["cone","mail","plain","laced","belt","605856","8e4b41"],
	"qarluq":["rib","flap","plain","laced","right","58666a","366664"],
	"kimek_folk":["cone","flap","plain","hide","pelt","6d5746","465e69"],
	"yenisei":["rib","flap","plain","scale","belt","605456","904939"],
	"shiwei_folk":["rib","flap","plain","laced","pelt","514b43","79644c"],
	"han":["rib","flap","peak","laced","cord","59606a","8e4035"],
	"yamato":["cap","flap","plain","laced","sleeve","403b3d","975044"],
	"sillan":["cone","flap","plain","laced","sleeve","545364","92566a"],
	"dali":["cone","flap","wrap","scale","sleeve","495361","567c72"],
	"khmer":["dome","open","bead","weave","sash","836546","924a38"],
	"bohai":["cone","flap","peak","laced","right","595669","466278"]
}
const BLACK := Color("26232a")
var folk: String
var top: String
var side: String
var brim: String
var body: String
var mantle: String
var steel: Color
var dye: Color
var edge: Color
var rich: bool
var lord: bool
var era: int
var year: int
var width: int
var center: int
var img: Image


func _init(p) -> void:
	folk = p.folk if KITS.has(p.folk) else p.culture
	var kit: Array = KITS.get(folk,KITS.anglo_saxon)
	top = kit[0]
	side = kit[1]
	brim = kit[2]
	body = kit[3]
	mantle = kit[4]
	rich = p.rank != ""
	lord = p.rank == "king"
	era = clampi(p.garb,0,2)
	year = p.year
	steel = Color(kit[5]).lightened((0.04 if rich else 0.0) + era*0.035)
	dye = Color(kit[6]).lerp(Color(Portrait.CLOTH[int(p.dna.cloth)%8]),0.24)
	edge = Color("c7a366") if lord else (Color("b7afa1") if rich else Color("918475"))
	width = roundi(p.rx) + 6
	center = 60 + int(p.turn)
	img = p.img
	_local_style()


## 年份按图录取保守的绘画节点。军装随生前经历变化，具体依据见 docs/考证军装.md。
func _local_style() -> void:
	match folk:
		"yamato":
			if year >= 1000:
				top = "studs"
				brim = "peak"
			if year >= 1350 and rich:
				top = "ridges"
				brim = "kuwagata"
				side = "fan"
				dye = Color("3e505f").lerp(dye,0.21)
			elif year >= 1100 and not rich:
				# 轻装步战省去成套的大袖。
				mantle = "strap"
		"sillan","bohai","dali","khmer":
			pass
		"han":
			if year >= 1000:
				mantle = "sleeve"
		"arabic","persian","tabari":
			if year >= 1400 and rich and folk != "arabic":
				body = "linked"
				mantle = "strap" if folk=="persian" else "left"
			elif year >= 1100 and rich and folk=="arabic":
				top = "cone"
		"oghuz","qarluq","kimek_folk","yenisei","shiwei_folk":
			if folk in ["qarluq","shiwei_folk","yenisei"] and year >= 1271:
				top = "lamella"
				brim = "leather"
			elif rich:
				top = "sections"
			if body == "hide" and rich and year >= 1200:
				body = "laced"
		_:
			if body == "hide":
				body = "ring" if rich else "scale"
			if year >= 1420 and rich:
				top = "cap"
				side = "cheek"
				brim = "raised"
				body = "plate"
				mantle = "none"
			elif year >= 1300 and rich:
				top = "bascinet"
				side = "mail"
				brim = "studs"
				body = "plate" if year >= 1390 else "rivets"
				mantle = "none"
			elif year >= 1200 and not rich:
				top = "war_hat"
				brim = "flared"
				side = "open"
			elif year >= 1050:
				top = "cone"
				side = "mail" if rich else "open"
				brim = "brow"
			elif year >= 950 and folk in ["norse","norse_gael","danelaw"]:
				top = "rib"
				brim = "spectacle"
				side = "open"


## 链环、鱼鳞、系札、皮革和整片胸甲使用不同接缝和反光。
func _surface(kind: String, x: int, y: int, base: Color) -> Color:
	var row := y % 6
	var u := posmod(x + ((y / 6) % 2)*4,8)
	match kind:
		"ring":
			var k := posmod(x + (y / 2)*2,4)
			if y % 2 == 0:
				return base.lightened(0.23) if k == 1 else base
			return base.darkened(0.42 if k < 3 else 0.12)
		"scale":
			if row >= 5 - absi(u-4)/2:
				return base.darkened(0.52 if row == 5 - absi(u-4)/2 else 0.17)
			if u == 2 or row == 0 and u < 5:
				return base.lightened(0.22)
		"laced":
			if row == 0 or x%7 == 0:
				return base.darkened(0.52)
			if row == 1:
				return base.lightened(0.21)
			if absi(x%7-3) == (row%3):
				return dye.lightened(0.22)
		"hide":
			var seam := posmod(x+y,12)
			if seam == 0 or posmod(x-y,12)==0:
				return base.darkened(0.38)
			if seam == 1:
				return base.lightened(0.15)
		"linked":
			if x%12<3 or y%8<2:
				return _surface("ring",x,y,base)
			if x%12==3 or y%8==2:
				return base.lightened(0.27)
			if x%12==11 or y%8==7:
				return base.darkened(0.43)
		"rivets":
			if u==1 and row==1:
				return edge
			if u==1 and row==2:
				return BLACK
			if row==4:
				return base.darkened(0.24)
		"weave":
			if (x+y/2)%6==0:
				return base.lightened(0.14)
			if (x+y/2)%6<3:
				return base.darkened(0.14)
		"plate":
			var glint := x - 48 + (y-120)*(y-120)/52
			if glint in [-2,-1,0,1] or x==60:
				return base.lightened(0.28)
			if absi(glint)<7:
				return base.lightened(0.12)
			if x in [61,62] or x>=77:
				return base.darkened(0.24)
	return base


func cuirass(g) -> void:
	var pad := body in ["laced","scale","plate"] and mantle != "pelt"
	for y in range(99,140):
		var half := 16 if y < 104 else mini(58,24 + roundi(sqrt(y-103)*5.7))
		var base := steel if body != "hide" else Color("73523e")
		if body in ["rivets","weave"]:
			base = dye.darkened(0.12)
		for x in range(60-half,61+half):
			var d := absi(x-60)
			var t := y - maxi(0,d-20)/2
			var col := base.lightened(0.11) if x < 49 else base.darkened(0.24 if x>75 else 0.05)
			var c := _surface(body,x,y + d*d/230,col)
			if pad and d>24:
				var n := posmod(t-102,8)
				c = col if n<6 else BLACK
				if n==0:
					c = edge if rich else dye
				elif n==3 and d%7<2:
					c = edge
				if d==25 or d==26:
					c = BLACK
			if y==99 or d==half:
				c = BLACK
			img.set_pixel(x,y,c)
	match mantle:
		"right","left","check","both":
			for s: int in [-1,1]:
				if mantle=="both" or (s==1)==(mantle=="right"):
					g._cloak(s,12+era*3,mantle=="check")
					g._clasp(60+s*21,117,5 if lord else 3,mantle=="check")
		"pelt":
			g._ruff()
		"belt":
			g._band(29,111,67,140,7,Color("604033"),true)
			g._clasp(45,126,4)
		"cord":
			for s: int in [-1,1]:
				g._band(60+s*31,108,60+s*9,125,3,dye,true)
				g._band(60+s*9,125,60+s*21,140,3,dye.darkened(0.16))
			g._band(51,125,69,125,3,dye.lightened(0.25))
			g._tie(60,126,dye)
		"strap","sash":
			g._band(33,107,81,140,10 if mantle=="sash" else 4,Color("866344"),rich)
			if mantle=="sash":
				g._band(37,106,89,140,3,edge)
		"sleeve":
			for s: int in [-1,1]:
				g._band(60+s*17,104,60+s*23,140,5,dye,true)
				g._tie(60+s*20,117,dye.lightened(0.16))
	if side == "mail":
		for x in range(36,85):
			var d := absi(60-x)
			var y0 := 104 + (24-d)/5
			for j in range(11):
				var c := _surface("ring",x,y0+j,steel.darkened(0.19))
				img.set_pixel(x,y0+j,BLACK if j==10 else c)
	elif folk == "khmer":
		g._round(9,3+era,edge if lord else dye)
	else:
		g._round(5 + era,2 + era,dye.darkened(0.18))
	if top=="ridges":
		for s: int in [-1,1]:
			for j in range(4):
				var y := 114+j*7
				g._band(60+s*28,y,60+s*48,y+3,5,dye,true)
				for k in 4:
					var x:=60+s*(30+k*5)
					g._band(x,y-1+k,x+s*2,y+3+k,2,edge.lightened(0.1))
					g._dot(x,y+3+k,BLACK)
	elif year>=1350 and rich and folk in ["dali","bohai","qarluq","yenisei","shiwei_folk","han","sillan"]:
		_laced_guards(g)
	elif rich and mantle in ["belt","left","right","check","both"] and era>=1:
		g._band(34,110,46,116,3,dye,true)


## 盔檐置于眉上，护颊收至颧骨外侧，眼窝和眉毛在所有转向都留空。
func helmet(p) -> void:
	var peak := 11 - era - (2 if lord else 0)
	var band := 3 + era + (1 if rich else 0)
	if brim == "wrap":
		band += 5
	for s: int in [-1,1]:
		_cheek(p,s)
	for i in range(-width,width+1):
		var t := absi(i)
		var hw := float(t)/width
		var roof := peak + int(21 * (1.0 - sqrt(maxf(0.0,1.0-hw*hw))))
		var brow := 38 + t*t/185
		match top:
			"cone": roof = peak - 4 + int(23*pow(hw,1.36))
			"bascinet": roof = 3 + int(23*pow(hw,1.48))
			"sections": roof = 8 + int(21*pow(hw,1.70))
			"lamella": roof = 12 + int(14*pow(hw,3.3))
			"dome": roof = 5 + int(26*pow(hw,1.72))
			"studs","ridges": roof = 10 + int(19*pow(hw,2.45))
			"rib": roof = peak - 2 + int(21*pow(hw,2.2))
		if brim == "spectacle":
			brow -= maxi(0,4-absi(int(p.eye_dx)-t)/2)
		var base := steel
		if i < -width*2/3:
			base = steel.darkened(0.19)
		elif i < -width/4:
			base = steel.lightened(0.19)
		elif i > width/3:
			base = steel.darkened(0.32)
		for y in range(roof,brow+1):
			var c := base
			var h := y-roof
			var v := brow-y
			if h < 3:
				c = base.lightened(0.28)
			if top in ["rib","cone"]:
				var seam := t - (y-peak+5)*2/3
				if seam in [-1,1] or t == 3:
					c = base.darkened(0.46)
				elif seam == 0 or t<3:
					c = edge.darkened(0.18) if rich and brim!="spectacle" else steel.lightened(0.16)
			if top in ["studs","ridges","sections","lamella"]:
				# 每片从顶心扇形展开。窄片札盔用三道横向皮条，星兜的铆钉沿纵向排列。
				var divs := 4 if top=="sections" else (13 if top=="lamella" else 9)
				var rib := posmod(roundi(i*44.0/(y+13))*divs,64)
				if rib<8:
					c = base.darkened(0.58)
				elif rib>=55:
					c = base.lightened(0.31)
				if top=="lamella":
					if y in [19,26,33] and rib>=14 and rib<42:
						c = Color("93684a")
				elif top=="studs" and rib<13 and y%5 < 2:
					c = steel.lightened(0.46) if y%5==0 else BLACK
				elif top=="sections" and (t<2 or t in [13,14] and y>21):
					c = edge.darkened(0.34) if y%7!=0 else edge
				elif top=="ridges" and t<5 and y<26:
					c = edge.darkened(0.24) if rib>10 else BLACK
			if top=="dome" and y%4==0 and posmod(i+y/4,4)==0:
				c = edge.darkened(0.08)
			if v <= band:
				c = base.darkened(0.18)
				if brim=="wrap":
					c = dye.lightened(0.19) if posmod(y+(i if v>band/2 else -i)/4,5)==1 else dye
				elif brim=="bead":
					c = edge if t%3==0 else base.darkened(0.25)
				elif brim=="leather":
					c = Color("63402e") if v!=2 or t%6>2 else edge
				elif v==band/2 and t%7<=1:
					c = steel.lightened(0.32) if brim=="spectacle" else edge.lightened(0.13)
				if v==band or v==1:
					c = edge if rich and brim!="spectacle" else steel.lightened(0.1)
			if v==0 or h==0 or t==width or v==band+1:
				c = BLACK
			p.px(center+i,y,c)
	if brim=="flared":
		_war_hat(p)
	if brim in ["peak","kuwagata","raised"]:
		_visor(p)
	if brim in ["spectacle","brow"]:
		var york := folk=="anglo_saxon" and year < 1050 and rich
		if york:
			for y in range(peak,36):
				p.px(center-1,y,edge)
				p.px(center,y,edge.darkened(0.36))
				p.px(center+1,y,edge.lightened(0.12))
			for s: int in [-1,1]:
				for i in range(18):
					var y := 37 + absi(i-10)/3
					p.px(center+s*i,y,edge)
					p.px(center+s*i,y+1,edge.darkened(0.42))
		for y in range(34,int(p.eye_y)+7+era):
			var r := 2 if y<41 or y>=int(p.eye_y)+4 else 1
			for i in range(-r,r+1):
				p.px(center+i,y,BLACK if i==r else (edge if i==-r and york else steel))
	if brim=="spectacle":
		_spectacles(p,peak)
	elif top=="sections":
		for y in range(2,12):
			var half := 1 if y<7 else y-6
			for i in range(-half,half+1):
				p.px(center+i,y,edge if i<1 else edge.darkened(0.37))
	elif top=="lamella":
		for i in range(-11,12):
			for y in range(11,15):
				p.px(center+i,y,BLACK if y==14 else steel.lightened(0.18))
	elif top=="bascinet":
		for s: int in [-1,1]:
			for j in range(6):
				var x := center+s*(width-3)
				var y := 39+j*5
				p.px(x,y,BLACK)
				p.px(x-1,y,edge)
				p.px(x-1,y+1,steel.darkened(0.34))


## 雅姆出土盔的环形护面。眉边和下缘绕开眼睛，护鼻与下缘相接。
func _spectacles(p,peak: int) -> void:
	for i in range(-2,3):
		for y in range(peak-5,peak):
			p.px(center+i,y,BLACK if absi(i)==2 else steel.lightened(0.12))
	for s: int in [-1,1]:
		var cx := int(p.eye_dx)
		var base := int(p.eye_y)
		for i in range(1,cx+10):
			var dx := absi(i-cx)
			var high := 6 + mini(3,9-dx)
			var low := 5 + mini(3,9-dx)
			for j in range(3):
				var c := BLACK if j==2 else steel.lightened(0.17 if j==0 else 0.0)
				p.px(center+s*i,base+low+j,c)
				p.px(center+s*i,base-high-j,c)
		for j in range(-10,9):
			for k in range(3):
				var x := center+s*(cx+8+k-maxi(0,absi(j)-5)/2)
				p.px(x,base+j,steel if k<2 else BLACK)
		for j in range(36,base-7):
			p.px(center+s*(cx+9),j,steel)


func _cheek(p,s: int) -> void:
	if side=="open":
		return
	var end := 78
	match side:
		"mail": end=108
		"flap": end=94+era*3
		"fan": end=66
		"cheek": end=83+era*4
	for y in range(30,end):
		var k := y-30
		var inner := maxi(int(p.eye_dx)+7,width-9)
		var outer := width+1
		if y>64:
			inner -= (y-64)/4
			if side in ["cheek","short"]:
				outer -= (y-64)/3
				inner -= (y-64)/5
				if end-y<6:
					outer -= 6-(end-y)
			elif side=="mail":
				outer = width - 2 + maxi(0,y-83)/4
		elif y<49:
			inner += (49-y)/5
		if side in ["flap","fan"]:
			outer += k*2/3 if side=="fan" else k/11
			if y>68:
				inner += (y-68)/3
		for t in range(inner,outer+1):
			var c := steel if s==-1 else steel.darkened(0.25)
			if side=="mail":
				c = _surface("ring",t,y,c)
			elif side in ["flap","fan"]:
				var row := (k+(outer-t)/4)%9
				if row==0:
					c = BLACK
				elif row<3 or t%5==0 and row<6:
					c = dye.lightened(0.12)
				elif row == 8:
					c = c.lightened(0.16)
			elif t-inner==2 or t==outer-2 and y<64:
				c = c.lightened(0.26)
			if t==inner+1 or y==end-2:
				c = edge if rich else dye
			if t==inner or t==outer or y==end-1:
				c = BLACK
			p.px(center+s*t,y,c)
	if side != "mail" and side != "fan":
		_badge(p,center+s*(width-3),47,3 if rich else 2)


func _badge(p,x: int,y: int,r: int) -> void:
	for j in range(-r,r+1):
		for i in range(-r,r+1):
			var d := absi(i)+absi(j)
			if d<=r:
				var c := dye if d<r-2 else edge
				p.px(x+i,y+j,BLACK if d==r else (c.lightened(0.3) if i+j<0 else c))


func _visor(p) -> void:
	var span := width + (9 if brim=="kuwagata" else 5)
	for s: int in [-1,1]:
		for i in range(span+1):
			var y := 37 + i*i/175
			for j in range(5):
				var c := BLACK if j==4 else (edge if j==1 else steel.darkened(0.32))
				p.px(center+s*i,y+j,c)
		if brim=="kuwagata":
			# 大袖胴丸的鍬形在额前由底座向两侧分开。吹返在盔檐外侧卷起。
			for j in range(23):
				var x := 5 + roundi(18*pow(j/22.0,0.65))
				for k in range(5 + j/7):
					p.px(center+s*(x+k),35-j,edge.lightened(0.24) if k==0 else (BLACK if k==4+j/7 else edge))
			for i in range(18):
				var y := 35 + (i-4)*(i-4)/19
				var x := center + s*(width-3+i)
				for k in range(8):
					var c := dye.lightened(0.14) if (k+i)%4==0 else dye
					p.px(x,y+k,edge if k in [0,7] else c)


## 普通士卒的带檐铁盔。檐向两侧伸展，中央略抬高，保留眼部表情。
func _war_hat(p) -> void:
	for i in range(-width-11,width+12):
		var t:=absi(i)
		var y:=31+t*t/157
		var n:=maxi(1,8-maxi(0,t-width)/2)
		for j in n:
			var c:=steel.lightened(0.18) if i<0 else steel.darkened(0.17)
			if j==0 or j==n-1:
				c=BLACK
			elif j==n-2:
				c=steel.lightened(0.32)
			elif j==2 and i%7==0:
				c=edge
			p.px(center+i,y+j,c)


func _laced_guards(g) -> void:
	for s:int in [-1,1]:
		for j in range(4):
			for k in range(4):
				var x:=60+s*(27+k*6+j)
				var y:=111+7*j+k*2
				for i in 6:
					g._band(x,y+i,x+5*s,y+1+i,1,steel.darkened(0.16 if s>0 else 0.02) if i else BLACK)
				g._band(x+s*2,y,x+4*s,y+3,1,dye.lightened(0.24))
				g._band(x+s*4,y,x+2*s,y+3,1,edge)
