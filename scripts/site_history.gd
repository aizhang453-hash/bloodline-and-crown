extends RefCounted
## 史料描述、显示条件、绘制分开。年代只筛选可用画样，绝不写入地块或触发历史事件。
const NOTES := {
	"changan": ["大明宫含元殿","主殿下有三层台基。翔鸾阁、栖凤阁分立两翼，廊道与正殿相连。","867 年仍存。886 年起改用地方殿堂。只在都城画这组建筑，檐色与坡道走向据画幅推定。","文化和旅游部、盘锦市住建局"],
	"heian": ["朱雀大路南端的罗城门","京都市记载，门楼约宽三十五米，高二十一米。980 年毁于暴风，此后未再建。","门楼两侧只画一段墙。980 年起留出道路和沟渠。后来加筑的城防另画。","京都市历史资料馆"],
	"seorabeol": ["庆州瞻星台","方基上砌二十七层石材，腰部开方窗，顶部石梁交叠。建筑可上溯到七世纪。","西侧圆台按石层逐行绘制，略放大窗洞。周围房屋的位置和色彩是示意。","韩国国家遗产门户、韩国观光公社"],
	"sanggyeong": ["渤海宫城","遗址中轴上有五座殿基，宫墙用石砌成。正南门中央不开门，只在两侧通行。","都城近景压缩了五殿间距。926 年起改用地方殿堂。屋顶高度和瓦色是推定。","黑龙江省文化和旅游厅"],
	"taihe": ["洱海西岸的千寻塔","崇圣寺千寻塔塔身方正，十六层密檐。南北两座小塔的平面与层数都不同。","本地建佛寺后借用主塔式样。寺址与太和城分处两地，小塔的年代未定，画面只取主塔。","文化和旅游部、云南省资料"],
	"harihara": ["巴空寺的五层台基","巴空寺于 881 年奉献。现存塔顶中央祠属于更晚的营造阶段，可追溯到十二世纪。","当地建印度教寺院后，881 年起可见五层台基。为免过早出现，现存式样的中央祠从 1200 年起才画。","吴哥古迹保护与管理局"],
	"samarra": ["大清真寺的螺旋塔","大清真寺约于 860 年建成。塔与礼拜殿相隔，方台之上，外坡道绕塔身盘旋上升。","远处保留砖塔与带凸堡的院墙。塔身为便于辨认而放大，不占本局的建筑栏位。","阿迦汗建筑档案 Archnet"],
	"bukhara": ["卡兰宣礼塔","十二世纪的砖塔向上收窄，多道砖纹环绕塔身，顶层开有一圈拱窗。","采用 1129 年作为画面分界。本地建清真寺后才会画这座塔，正面只露出部分拱窗。","阿迦汗建筑档案 Archnet"],
	"samarkand": ["比比哈努姆清真寺","这组建筑兴建于 1399 至 1405 年间。巨大拱门、穹顶与两侧高塔围绕庭院布置。","1405 年起，本地建有清真寺时才借用这一式样。近景把门廊和远处的穹顶压在同一视线上。","阿迦汗建筑档案 Archnet"],
	"orkhon": ["两座草原古城","回鹘都城在九世纪中叶已成废墟。十三世纪的哈剌和林另选新址，两地相距约三十公里。","左侧留旧城残墙。1235 年起，已有城防和市集时，远处才另画新城。两城同框是对河谷的缩绘。","德国考古研究院、联合国教科文组织"],
	"york": ["铜门街的住宅","考古发掘发现早期住宅以立柱和枝条编墙。十世纪六七十年代，有地下室的木屋逐渐取代旧屋。","左前街屋从 960 年起画下沉入口，1050 年起回到地方民居。867 年的房子也据邻近年代推绘。","约维克维京中心"],
	"london": ["伦敦塔的白塔","白塔的四座角塔中有三座方塔，东北角为圆塔。塔楼原型建于十一世纪后期。","1100 年起，须有三级城墙或边防设施，或有城堡技术和既有工事。画面只露出三座角塔，塔顶和窗距作了简化。","英国历史皇家宫殿管理局"],
}
const BRICK := Color("be8b60")
const LIGHT := Color("edc18b")
const SHADE := Color("855438")
const STONE := Color("bbaa8b")
const TILE := Color("347483")
const BLUE := Color("30516b")


static func choose(id: String, year: int, d: Dictionary) -> String:
	match id:
		"changan":
			if d.seat and d.folk=="han" and year<886:
				return "hanyuan"
		"heian":
			if d.folk=="yamato":
				return "rajo" if year<980 else "suzaku"
		"seorabeol":
			return "cheomseongdae"
		"sanggyeong":
			if d.seat and d.folk=="bohai" and year<926:
				return "balhae"
		"taihe":
			if d.cult=="buddhist":
				return "qianxun"
		"harihara":
			if d.cult=="hindu":
				return "bakong" if year>=1200 else ("terraces" if year>=881 else "wood")
		"samarra":
			return "malwiya"
		"bukhara":
			if d.cult=="islam":
				return "kalan" if year>=1129 else "brick"
			if year<1129 and d.folk=="persian" and (d.seat or d.homes>2):
				return "sogd"
		"samarkand":
			if d.cult=="islam":
				return "bibi" if year>=1405 else "brick"
			if year<1405 and d.folk=="persian" and (d.seat or d.homes>2):
				return "sogd"
		"orkhon":
			return "karakorum" if year>=1235 and d.fort>0 and d.town else "ruins"
		"york":
			if year<1050:
				return "wattle" if year<960 else "cellar"
		"london":
			if year>=1100 and d.fort>=3:
				return "white_tower"
	return ""


static func backdrop(p, motif: String) -> bool:
	match motif:
		"hanyuan","balhae":
			pass # 让出中轴和两翼，不重叠画一组通用楼阁。
		"brick","bibi","kalan","sogd":
			p._flat(42,53,38,18,false)
			p._flat(55,58,24,12,false)
			p._flat(33,35,16,6,false)
			for k in 4:
				p.box(28+6*k,44,4,9,SHADE)
				p.box(28+6*k,45,2,8,p.DARK)
		"cheomseongdae":
			var x := 48
			p.box(x-13,53,27,3,p.ROCK)
			p.box(x-12,52,25,2,STONE)
			for i in 27:
				var r := 6+roundi(5.0*pow(1.0-i/26.0,2.2))
				p.box(x-r,51-i,2*r+1,1,STONE if i%2 else Color("a89980"))
				p.box(x+r-2,51-i,3,1,p.ROCK)
				for k in range(2+i%3,r*2-2,5):
					p.dot(x-r+k,51-i,p.CLOTH if i%3 else p.ROCK)
			p.box(x-2,37,5,5,p.DARK)
			p.box(x-1,37,3,4,p.INK)
			p.box(x-3,42,7,1,p.PARCH)
			for i in 2:
				p.box(x-8,21+i*2,17,2,p.ROCK)
				p.box(x-8+i,21+i*2,15,1,p.PARCH)
				for s in [-1,1]:
					p.box(x+5*s-1,20+i*2,3,2,STONE)
		"malwiya":
			var x := 47
			p.box(x-18,50,37,6,BRICK)
			p.box(x-18,49,37,2,LIGHT)
			p.box(x+12,51,7,5,SHADE)
			for i in 5:
				var y := 49-6*i
				var r := 13-2*i
				p.box(x-r+1,y-6,r*2-1,7,BRICK)
				p.box(x+r-4,y-6,4,7,SHADE)
				for k in range(-r,r+1):
					var h := y-4-roundi(2.3*k/r)
					p.box(x+k,h,1,4,SHADE)
					p.box(x+k,h,1,2,LIGHT if k<r/2 else BRICK)
			p.box(x-4,13,9,7,BRICK)
			p.box(x-5,12,11,2,LIGHT)
			for k in range(-3,4,2):
				p.box(x+k,15,1,3,SHADE)
			p.box(12,56,81,5,BRICK)
			for k in range(12,93,10):
				p.box(k,53,5,8,SHADE)
				p.box(k,53,3,8,BRICK)
				p.box(k,53,4,1,LIGHT)
		"ruins","karakorum":
			if motif=="karakorum":
				p.box(77,39,80,10,p.ROCK)
				for i in 4:
					var x := 85+i*21
					p._frame(x,42,16,7,STONE,p.TIMBER)
					p._eaves(x,35,16,5,p.TILE,true)
				p.box(78,42,80,3,STONE)
			for i in 56:
				var h := 7+(i*3+i/5)%3
				if i>=8 and i<24:
					h+=16-absi(i-14)/2-(4 if i in [17,18,22,23] else 0)
				if i>=30 and i<44:
					h+=9-(i-30)/3-(3 if i in [31,32,38] else 0)
				p.box(15+i,54-h,1,h,Color("92694c") if i<18 or (i>29 and i<35) else Color("76553f"))
				p.box(15+i,54-h,1,2,Color("c79b6f"))
				for j in range(3,h,5):
					p.dot(15+i,54-h+j,p.TIMBER)
			for i in 3:
				p.box(27+i,41+i*4,10,1,BRICK)
			p.box(29,35,2,5,p.DARK)
			p.box(34,41,1,5,p.DARK)
			p.box(37,43,1,4,p.DARK)
			p.box(51,46,3,3,p.DARK)
		"white_tower":
			var ash := Color("b8ac94")
			p.box(21,28,49,31,ash)
			p.box(55,28,15,31,p.ROCK)
			p.box(21,28,49,2,p.PARCH)
			for x in [30,39,48,61]:
				for y in [34,44]:
					p.box(x,y,3,6,p.DARK)
					p.dot(x+1,y-1,p.DARK)
					p.box(x+1,y+1,1,5,STONE)
			for x in [21,55,69]:
				if x==69:
					p.oval(x,23,5,2,p.PARCH)
					p.box(x-4,23,9,33,STONE)
					p.box(x+2,23,3,33,p.ROCK)
				else:
					p.box(x-4,20,9,37,p.ROCK)
					p.box(x-4,20,6,37,ash)
					p.box(x-5,20,11,2,p.PARCH)
				p.box(x-2,25,2,4,p.DARK)
		_:
			return false
	return true


static func palace(p, motif: String, x: int) -> bool:
	if p.folk=="khmer" and p.place.seat:
		# 高床木构，栋下和两侧廊柱留空。
		for k in range(-21,22,6):
			p.box(x+k,50,2,9,p.DARK)
		p.box(x-22,49,45,3,p.TIMBER)
		p._frame(x,49,39,11,p.stucco,p.TIMBER)
		p._eaves(x,38,41,15,p.roof,false)
		p._eaves(x,31,27,12,p.TIMBER,false)
		for k in range(-18,19,6):
			p.box(x+k,39,2,11,p.DARK)
		p.line(x-3,50,x-8,58,p.PARCH)
		p.line(x+3,50,x-2,58,p.PARCH)
		return true
	if motif=="hanyuan":
		for s:int in [-1,1]:
			var wing := x+54*s
			p.box(wing-15,44,31,11,p.ROCK)
			p._frame(wing,45,24,11,p.PARCH,p.RED)
			p._eaves(wing,34,25,6,p.TILE,true)
			p._frame(wing,30,18,7,p.CLOTH,p.RED)
			p._eaves(wing,23,19,6,p.TILE,true)
			for k in 20:
				var bx := x+(24+k)*s
				var by := 34+k/3
				p.box(bx,by,1,9,p.RED if k%4==0 else p.DARK)
				p.box(bx,by,1,3,p.TILE)
				p.dot(bx,by-1,STONE)
		for i in 3:
			p.box(x-38+4*i,53-5*i,77-8*i,6,p.ROCK)
			p.box(x-38+4*i,53-5*i,77-8*i,2,p.PARCH)
		for k in 16:
			var w := 8+k/2
			p.box(x-w,43+k,w*2+1,1,p.CLOTH if k%2 else p.PARCH)
			for s:int in [-1,1]:
				p.box(x+s*w-1,43+k,2,1,p.SUN)
		p.box(x-27,27,55,16,p.DARK)
		for i in 12:
			p.box(x-28+i*5,27,2,16,p.RED)
			p.box(x-29+i*5,29,4,2,p.GILT)
		p.box(x-29,27,59,2,p.RED)
		p._eaves(x,26,60,10,p.TILE,true)
		return true
	if motif=="balhae":
		# 斜望中轴，殿基向远处收窄，侧廊与院墙之间留出庭院。
		for row in 39:
			var ax := x-40+row
			var half := 20+row
			p.box(ax-half,17+row,half*2,1,Color("8d805f") if row%8<6 else p.ROCK)
			p.box(ax-half,17+row,3,1,p.ROCK)
			p.box(ax-half+4,17+row,1,1,p.PARCH)
			if row%2==0:
				p.box(ax+half-9,17+row,9,1,p.CLOTH)
		for i in 5:
			var w := 16+i*5
			var y := 19+i*8
			var cx := x-40+i*12
			p.box(cx-w/2-3,y,w+6,3,p.ROCK)
			p.box(cx-w/2-3,y,w+6,1,STONE)
			p._frame(cx,y,w,5+i/2,p.CLOTH,p.RED)
			p._eaves(cx,y-5-i/2,w,4+i/2,p.roof,true)
			for s:int in [-1,1]:
				var bx := cx+s*(16+i*5)
				p.box(bx-6,y+1,13,5,p.RED)
				p.box(bx-7,y,15,2,p.TILE)
				p.box(bx-4,y+2,9,4,p.CLOTH)
		p.box(x-50,53,101,8,p.ROCK)
		p.box(x-50,52,101,2,p.CLOTH)
		for s:int in [-1,1]:
			p._frame(x+s*31,53,12,7,p.PARCH,p.RED)
			p._eaves(x+s*31,46,12,5,p.roof,true)
			p.box(x+s*31-3,54,7,7,p.INK)
		p.oval(x+62,59,11,3,p.TEAL)
		p.box(x+57,58,9,1,p.SCREEN)
		return true
	return false


static func shrine(p, motif: String, x: int, y: int) -> bool:
	match motif:
		"qianxun":
			for i in 16:
				var r := 8-i/4
				var base := y-2*i-(5 if i>0 else 0)
				p.box(x-r,base-2,2*r+1,7 if i==0 else 3,p.PARCH)
				p.box(x+r-3,base-2,4,7 if i==0 else 3,p.ROCK)
				p.box(x-1,base-2,2,6 if i==0 else 2,p.DARK)
				p.box(x-r-2,base-2,2*r+5,1,p.INK)
			p.box(x-2,y-40,5,3,p.GILT)
			p.box(x,y-46,1,7,p.DARK)
			for k in 3:
				p.box(x-1,y-46+2*k,3,1,p.GILT)
		"wood":
			p._frame(x,y-4,19,11,p.CLOTH,p.TIMBER)
			p._eaves(x,y-15,20,13,p.TIMBER,false)
			for k in range(-9,10,6):
				p.box(x+k,y-4,2,5,p.DARK)
			p.line(x,y-5,x-6,y,p.PARCH)
		"bakong","terraces":
			for i in 5:
				var r := 26-4*i
				var base := y-5*i
				p.box(x-r,base-5,2*r+1,5,Color("9c7761"))
				p.box(x-r-1,base-5,2*r+3,1,p.PARCH)
				p.box(x-r,base-4,2*r+1,1,p.DARK)
				p.box(x+r-4,base-3,5,3,p.TIMBER)
				for k in 5:
					p.box(x-5+i/2,base-k,11-i/2*2,1,p.CLOTH if k%2 else p.ROCK)
			if motif=="bakong":
				p.box(x-7,y-33,15,8,BRICK)
				p.box(x-2,y-32,5,7,p.INK)
				for i in 5:
					var r := 7-i
					p.box(x-r,y-35-3*i,2*r+1,3,BRICK)
					p.box(x-r-1,y-35-3*i,2*r+3,1,SHADE)
					p.box(x-r,y-36-3*i,1,2,p.CLOTH)
				p.box(x-1,y-50,3,3,p.GILT)
		"brick","kalan":
			p._flat(x+5,y,30,14,false)
			if motif=="kalan":
				x-=14
				for k in 35:
					var r := 7-k/11
					p.box(x-r,y-k,2*r+1,1,BRICK if k%4 else SHADE)
					p.box(x+r-2,y-k,3,1,SHADE)
					p.dot(x-r+2,y-k,LIGHT)
					if k%7==0:
						p.box(x-r,y-k,2*r,1,LIGHT)
				for i in 4:
					p.box(x-5-i,y-35-i,11+i*2,1,LIGHT if i%2 else SHADE)
				p.box(x-8,y-46,17,8,BRICK)
				for k in range(-7,8,2):
					p.box(x+k,y-44,1,5,p.DARK)
				p.box(x-9,y-47,19,2,SHADE)
				p.box(x-8,y-48,17,1,LIGHT)
		"bibi":
			p.oval(x+10,y-32,16,15,BLUE)
			p.oval(x+8,y-34,14,13,TILE)
			p.line(x+1,y-42,x-3,y-33,p.SCREEN)
			p.box(x+9,y-51,2,6,p.GILT)
			p.box(x-18,y-30,45,30,p.CLOTH)
			p.box(x-18,y-30,45,4,BLUE)
			p.box(x-24,y-38,31,38,TILE)
			p.box(x-23,y-37,29,37,p.GILT)
			p.box(x-22,y-36,27,36,BLUE)
			for i in 11:
				p.box(x-9-i,y-31+i,i*2+1,31-i,p.DARK)
			for s:int in [-1,1]:
				var edge := x-9+16*s
				p.box(edge-2,y-41,5,41,TILE)
				p.box(edge-2,y-41,2,41,BLUE)
				for k in 7:
					p.box(edge-2,y-40+5*k,5,1,p.GILT)
		_:
			return false
	return true


static func entrance(p, motif: String, x: int) -> bool:
	if motif=="hanyuan" and p.place.fort==1:
		for s:int in [-1,1]:
			var start := x-119 if s==-1 else x+8
			p.box(start,63,111,7,STONE)
			p.box(start,61,111,2,p.TILE)
			p.box(start,68,111,2,p.ROCK)
			p.box(x+s*10-2,60,5,10,p.RED)
			p.box(x+s*10-3,59,7,2,p.TILE)
		p.box(x-7,61,15,8,p.ground.lerp(p.PARCH,0.59))
		return true
	if motif not in ["rajo","suzaku"] or (motif=="suzaku" and p.place.fort>=2):
		return false
	for s:int in [-1,1]:
		var start := x-90 if s==-1 else x+12
		p.box(start,64,78,4,p.TIMBER)
		p.box(start,66,78,2,p.TEAL)
		p.box(start,66,47,1,p.SCREEN)
		if motif=="rajo" or p.place.fort>0:
			var left := x-54 if s==-1 else x+11
			p.box(left,59,43,8,p.CLOTH)
			p.box(left,58,43,2,p.roof)
	if motif=="rajo":
		p.box(x-21,55,43,14,p.DARK)
		for k in range(-21,22,6):
			p.box(x+k-1,54,2,15,p.RED)
			p.box(x+k-1,68,3,2,p.PARCH)
		p.box(x-22,55,45,2,p.RED)
		p._eaves(x,53,45,6,p.roof,true)
		p._frame(x,49,37,8,p.PARCH,p.RED)
		p.box(x-20,46,41,1,p.RED)
		p._eaves(x,41,40,8,p.roof,true)
	return true


static func street_house(p, motif: String, x: int, y: int) -> bool:
	if motif!="cellar" and motif!="wattle":
		return false
	p.box(x-12,y-12,25,12,p.TIMBER)
	for i in 5:
		p.box(x-11,y-11+i*2,23,1,p.CLOTH if motif=="wattle" else BRICK)
		if motif=="wattle":
			for n in range(-11+i%2,12,3):
				p.dot(x+n,y-11+i*2,SHADE)
	for i in range(-12,13,6):
		p.box(x+i,y-12,1,12,p.DARK)
	p._eaves(x,y-12,24,10,Color("a88a59"),false)
	p.box(x-2,y-9,6,9,p.INK)
	if motif=="cellar":
		p.box(x-5,y-3,11,7,p.INK)
		for i in 4:
			p.box(x-5-i,y+i,10+i*2,1,p.DARK if i%2 else p.CLOTH)
	return true
