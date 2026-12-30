extends RefCounted
## 史料描述、显示条件、绘制分开。年代只筛选可用画样，绝不写入地块或触发历史事件。
## 每条记录依次为地标、景物、生活侧写与可见的画样。资料和断代另见 docs。
const NOTES := {
	"changan":["大明宫含元殿","殿前分出三层高台，两翼是翔鸾阁与栖凤阁。沿廊道而行，可以从两阁通往正殿。","从殿前回望，重重屋脊沿着长街向远处铺开。",["hanyuan"]],
	"heian":["罗城门","朱雀大路通向城南，南端横着一座宽大的门楼。","穿过门洞，开阔的大路直向城中延伸。",["rajo"]],
	"seorabeol":["瞻星台","方形台基上叠砌二十七层石材。台身上窄下宽，方窗开在半腰。","抬头细看，顶上还有两层交错的石梁。",["cheomseongdae"]],
	"sanggyeong":["渤海宫城","沿着中轴望去，五座殿堂前后相接，宫墙由石块砌成。","走到正南门前，须从两侧的门洞通行。",["balhae"]],
	"taihe":["洱海西岸","佛塔平面方正，塔身高而瘦。层层密檐向上收拢。","从檐角往上数，一直能数到第十六层。",["qianxun"]],
	"harihara":["层台上的寺院","石阶沿着五层台基直上，两旁各有一段宽阔的平台。","登上高处，木屋和水岸尽在脚下。",["terraces","bakong"]],
	"samarra":["螺旋塔","方台托起高耸的砖塔。坡道从塔外绕行，一圈圈通向顶端。","塔与礼拜殿相隔一段空地，远处的院墙上凸堡相间。",["malwiya"]],
	"bukhara":["卡兰宣礼塔","砖塔由下而上逐渐收窄，一道道砖纹环绕塔身。","越过街边的低屋，能望见塔顶一圈通风的拱窗。",["kalan"]],
	"samarkand":["庭院与穹顶","从高耸的拱门望进去，庭院深处露出一座蓝色穹顶。","沿着院墙往两侧走，还能看到高塔。",["bibi"]],
	"orkhon":["鄂尔浑河谷","旧城的残墙还立在草地上。沿河行走，能辨出从前的城垣。","营帐之间留出了车马穿行的空地。",["ruins","karakorum"]],
	"york":["铜门街","沿街的宅地窄而深，临街的屋子一座紧挨着一座。","木柱撑着屋顶，枝条交错编成墙面。",["wattle","cellar"]],
	"london":["白塔","厚重的石墙围成方形主楼，四角各有一座角塔。","其中三座角塔方正，东北角却是一座圆塔。",["white_tower"]],
	"dumbarton":["双岩之间","两座高低不同的岩峰在水边拔地而起。岩壁陡峭，山脊之间只有一道狭窄的凹口。","沿着凹口往上走，可以望见山脚下的聚落。",["twin_rock"]],
	"tintagel":["海边的岬角","沿岸的峭壁伸进海里，岩岬与陆地之间隔着一道深沟。","崖下浪花翻涌，崖顶的草却长得密密匝匝。",["headland","tintagel_keep"]],
	"arfon":["石砌角楼","城墙两端的塔楼折出好几道棱角。颜色深浅不一的石料沿墙砌成横带。","近看一座塔的墙面，窄窗藏在向外突起的棱角之间。",["seiont"]],
	"glendalough":["谷中的圆塔","高挑的石塔上窄下宽，塔壁开着几道小窗。塔门高出地面一截。","塔里用木板分层，上下要靠梯子。",["round_tower"]],
	"dublin":["河边的编墙屋","屋里留出一条过道，两侧铺台略高。柱间交错编入枝条，再把墙缝糊紧。","沿着狭长的屋舍往里走，能见到纺线和缝衣用的工具。",["quay_house"]],
	"baghdad":["圆城的绿穹顶","圆城中央，高大的门廊后面露出绿色穹顶。城墙围成两圈，路从四方的城门通向中心。","从街巷间抬头望去，圆顶上还有一尊小小的骑士像。",["green_dome"]],
	"siraf":["西拉夫的商宅","沿着岸边的街巷，商宅一重接着一重。高墙内留有院落，楼上开着成排的小窗。","远行归来的商旅从海边上岸，带回各地的货物。",["port_houses"]],
	"gurgan":["山丘上的砖塔","塔身由砖砌成，一道道凸棱沿塔壁升到尖顶之下。","阳光照过塔身，棱与棱之间的阴影格外分明。",["qabus"]],
	"suyab":["河谷中的城垣","城内还有一道围墙，墙后能望见覆瓦的屋顶。沿外墙行走，可以看清城内外的高差。","驮马穿过城门，歇脚的商旅在屋前卸货。",["suyab_walls"]],
	"preah_vihear":["山道上的神庙","山坡上铺着笔直的石道。几重门楼依山而建，每一段石阶都通往更高一层的平台。","登到上层，脚下的来路尽收眼底。",["hill_shrine"]]
}


static func local_note(name: String, county_id: String, d: Dictionary, dwelling: String) -> Array:
	var item: Array = NOTES.get(county_id,[])
	if not item.is_empty() and d.motif in item[3]:
		var last: String = item[2]
		match d.motif:
			"tintagel_keep":
				last = "高处城墙依着岩石修筑，狭道把前后两座院落连在一起。"
			"karakorum":
				last = "沿河走远些，又能望见新城。商贩带着货物赶往城里的市集。"
			"cellar":
				last = "临街的木屋下还有一层。推开低门，顺着台阶就能走进地下室。"
			"bakong":
				last = "沿石阶向上看，中央的祠堂立在最高一层台基上。"
		return [item[0],item[1],last]
	if d.motif=="suzaku":
		return ["朱雀大路","门楼已不在了。宽阔的道路通向城南，两旁仍能看到沟渠。",dwelling]
	var sights := PackedStringArray()
	if d.port>0:
		sights.append("船只沿码头停靠")
	elif d.coast:
		sights.append("从岸边可以望见海面")
	if d.town:
		sights.append("街上搭着商贩的摊棚")
	if d.forge:
		sights.append("作坊的炉烟飘过屋脊")
	if d.work:
		sights.append("工匠正在脚手架旁忙碌")
	if d.fort>0:
		sights.append("守卫在围墙边巡视")
	if sights.is_empty():
		sights.append("小路在住处之间穿行")
		sights.append("几户人家沿路而居")
	return [name+"人家","，".join(sights.slice(0,3))+"。",dwelling]


const BRICK := Color("be8b60")
const LIGHT := Color("edc18b")
const SHADE := Color("855438")
const STONE := Color("bbaa8b")
const TILE := Color("347483")
const BLUE := Color("30516b")


static func choose(id: String, year: int, d: Dictionary) -> String:
	match id:
		"dumbarton": return "twin_rock"
		"tintagel": return "tintagel_keep" if year>=1250 and d.fort>=3 else "headland"
		"arfon":
			if year>=1330 and d.fort>=3: return "seiont"
		"glendalough":
			if year>=1120 and d.cult=="christian": return "round_tower"
		"dublin":
			if year>=917 and year<1170 and d.folk in ["gaelic","norse_gael","norse"]: return "quay_house"
		"baghdad":
			if year<941 and d.folk=="arabic": return "green_dome"
		"siraf":
			if year<1000 and d.folk in ["persian","arabic"]: return "port_houses"
		"gurgan":
			if year>=1006: return "qabus"
		"suyab":
			if year<1100 and d.folk=="qarluq": return "suyab_walls"
		"preah_vihear":
			if year>=1050 and d.cult=="hindu": return "hill_shrine"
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
		"twin_rock","headland","tintagel_keep","seiont","round_tower","port_houses","qabus","suyab_walls","hill_shrine":
			_later_sites(p,motif)
		"green_dome":
			pass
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
	if motif=="green_dome":
		_round_city(p,x)
		return true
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
	if motif=="quay_house":
		p.box(x-11,y-14,22,14,p.TIMBER)
		for i in 6:
			for j in 7:
				p.box(x-10+j*3,y-12+2*i,3,1,p.CLOTH if (i+j)%2 else SHADE)
		for s:int in [-1,1]:
			p.box(x+9*s,y-14,2,14,p.DARK)
		p._eaves(x,y-13,25,12,Color("8b704e"),false)
		p.box(x-3,y-10,7,10,p.INK)
		p.box(x-6,y-2,12,2,p.CLOTH)
		p.box(x-3,y-2,6,2,p.TIMBER)
		return true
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


static func _round_city(p,x:int) -> void:
	# 从城门朝宫殿望去，前后两道弧墙在街区中错开。
	p._flat(x,57,56,22,false)
	p.box(x-17,29,34,23,BRICK)
	p.box(x+10,29,7,23,SHADE)
	p.oval(x,29,15,14,BLUE)
	p.oval(x-3,29,12,14,Color("3c7762"))
	p.oval(x-7,24,4,5,Color("548b70"))
	p.box(x-18,29,37,3,LIGHT)
	p.box(x-16,32,33,5,SHADE)
	for i in range(-14,16,5):
		p.box(x+i,33,3,4,p.DARK)
	p.box(x,9,1,6,p.INK)
	p.box(x-3,10,7,2,p.INK)
	p.box(x+2,8,2,3,p.INK)
	p.box(x-1,7,2,4,p.INK)
	p.line(x-3,7,x+6,5,p.INK)
	for k in 2:
		for i in range(-51,52):
			var y:=42+k*11-i*i/360
			p.box(x+i,y,1,12,BRICK if k==0 else SHADE)
			p.dot(x+i,y,LIGHT)
			if i%5==0: p.box(x+i,y-2,3,2,BRICK)
	for i in [-42,-26,26,42]:
		p._flat(x+i,53,13,7,false)
	p.box(x-11,40,23,20,LIGHT)
	p.box(x-8,42,17,19,SHADE)
	p.oval(x,49,5,6,p.INK)
	p.box(x-5,49,11,13,p.INK)
	p.box(x-12,39,25,2,BRICK)


static func _later_sites(p,motif:String) -> void:
	match motif:
		"twin_rock","headland","tintagel_keep":
			var inland:=motif=="twin_rock"
			for i in range(8,86):
				var h:=0
				if inland:
					h=maxi(42-(i-34)*(i-34)/16,32-(i-64)*(i-64)/11)
				else:
					h=30-absi(i-26)/5 if i<49 else 22-absi(i-70)/4
					if i>45 and i<60: h-=maxi(0,22-absi(i-53)*3)
				h=maxi(1,h+i%3)
				var shade:=Color("646163") if i%13>7 else Color("7d746a")
				p.box(i,58-h,1,h,shade)
				p.box(i,58-h,1,3,p.HERB)
				if i%6==0:
					p.box(i,61-h,1,h*2/3,p.DARK)
				if h>9:
					p.box(i,61-h+i%5,1,2,Color("918b73"))
					if i%4==0:
						p.line(i,65-h,i-2,62-h+h/2,p.ROCK)
					if i%5<2:
						p.box(i,54-i%5,1,i%5+5,p.LEAVES)
				p.dot(i,57-h,p.LEAVES)
			if inland and p.place.fort>0:
				for i in range(27,43,2):
					p.box(i,11+i%3,1,9,p.TIMBER)
				p.box(26,14,17,2,p.DARK)
			if not inland:
				p.box(49,55,10,4,p.TEAL)
				p.line(47,56,58,57,p.SUN)
			if motif=="tintagel_keep":
				for x:int in [27,69]:
					var y:=27 if x<40 else 35
					p.box(x-13,y-8,27,11,STONE)
					p.box(x-13,y+1,27,3,p.ROCK)
					p.box(x+3,y-8,11,11,p.ROCK)
					p.box(x-8,y-13,13,11,p.ROCK)
					p._eaves(x-2,y-13,15,4,p.TILE,false)
					for j in range(-11,12,4):
						p.box(x+j,y-8,1,5,p.TIMBER)
						p.box(x+j,y-10,3,2,STONE)
					p.box(x-4,y-4,4,7,p.DARK)
		"seiont":
			p.box(12,33,70,25,STONE)
			for x:int in [25,54]:
				var y:=21 if x==25 else 16
				p.box(x-12,y,25,42,p.ROCK)
				p.box(x-7,y,15,42,STONE)
				p.box(x-12,y,5,42,p.CLOTH)
				for j in range(0,37,8):
					p.box(x-12,y+j,25,2,p.TIMBER)
					p.box(x-7,y+j,15,2,SHADE)
				for j in range(-12,13,5):
					p.box(x+j,y-3,3,4,STONE)
				for j in range(6,34,10):
					p.box(x-1,y+j,2,5,p.DARK)
			p.box(75,28,8,32,STONE)
		"round_tower","qabus":
			var brick:=motif=="qabus"
			var x:=44
			var radius:=11 if brick else 7
			for y in range(19,58):
				var r:=radius+(y-19)/17
				p.box(x-r,y,2*r+1,1,SHADE if brick else p.ROCK)
				p.box(x-r+1,y,r+3,1,BRICK if brick else STONE)
				if brick:
					for k in [-2,-1,0,1,2]:
						var at:int=x+k*r/3
						p.dot(at,y,SHADE)
						p.dot(at-1,y,LIGHT if k<=0 else BRICK)
				elif y%3==0:
					p.box(x-r+3+y%7,y,4,1,p.ROCK)
			if brick:
				for y in [24,48]:
					p.box(x-11,y,23,2,p.TIMBER)
					for j in range(-10,10,3):
						p.dot(x+j,y,BRICK)
			else:
				for y in [24,32,39]:
					p.box(x-2,y,2,3,p.DARK)
				p.box(x-3,45,4,7,p.DARK)
			for i in range(-radius-1,radius+2):
				var h:=15-absi(i)*14/(radius+1)
				var color:Color=BRICK if brick else p.TILE
				p.box(x+i,20-h,1,h,color if i<0 else color.darkened(0.32))
		"suyab_walls":
			for k in 2:
				var y:=30+k*15
				for i in 3:
					p._frame(24+i*21,y+6,21,9,p.CLOTH,p.TIMBER)
					p._eaves(24+i*21,y-3,22,6,p.TILE,true)
				p.box(10,y,73,12,BRICK)
				for x in range(10,83,19):
					p.box(x,y-3,9,15,SHADE)
					p.box(x,y-3,6,14,BRICK)
					p.box(x-1,y-4,10,2,LIGHT)
				p.box(10,y,73,1,LIGHT)
				p.box(37,y+4,9,8,p.DARK)
		"port_houses":
			for j in 3:
				for k in 2:
					var x:=26+j*21+5*k
					var y:=40+k*16+j%2*3
					p._flat(x,y,20,18,false)
					for u in range(-7,9,5):
						p.box(x+u,y-14,3,5,p.TIMBER)
						p.box(x+u,y-14,2,4,p.DARK)
		"hill_shrine":
			for i in 4:
				var x:=26+i*15
				var y:=29+i*9
				for j in range(0,60-y,3):
					p.box(x-18,y+j,35,3,p.ROCK)
					p.box(x-18+j%4,y+j,31,1,STONE)
					for k in range(-14+j%5,17,7):
						p.box(x+k,y+j,1,3,p.DARK)
				p.box(x-18,y,35,2,p.CLOTH)
				p.box(x-8,y-8,17,8,STONE)
				p._eaves(x,y-8,20,9,p.ROCK,true)
				p.box(x-3,y-7,7,7,p.INK)
				for s:int in [-1,1]:
					p.box(x+s*5,y-7,2,7,p.CLOTH)
					p.box(x+s*4,y-11,1,3,p.INK)
				for j in 5:
					p.box(x-4+j*2,y+j*2,10,1,p.PARCH)
