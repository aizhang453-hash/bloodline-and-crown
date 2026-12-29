extends RefCounted
## 每行依次列出地方传统、四项技艺和对应的兵种与建筑。年份是本作最早研究年份。
## 在地图和政治归属改变后，军队沿用人物文化，地方建设沿用领地文化。
const LINES := {
	"anglo_saxon": {"effects":["guard","trade","levy","supply"],"heritage":"west_germanic","title":"民兵轮值","bonus":"muster","tech":["木栅军堡","市镇度量","军役清册","乡射校阅"],"years":[867,930,1181,1363],"unlock":[["郡兵","spear","plains"],["庄园长弓兵","bow","hills"],["谷物量仓","village","food"],["郡射场","barracks","levy"]]},
	"norse": {"effects":["ships","rule","coast","food"],"heritage":"north_germanic","title":"海上议事","bonus":"sea","tech":["铆接船板","地方法庭","远海帆装","盐渍干鱼"],"years":[867,930,1150,1375],"unlock":[["船队斧兵","heavy","wetland"],["甲板弩手","bow","wetland"],["船台","port","gold"],["干鱼货栈","port","food"]]},
	"norse_gael": {"effects":["trade","ships","supply","tax"],"heritage":"north_germanic","title":"港湾市集","bonus":"trade","tech":["多语通市","海湾渡船","岛屿战船","航港税簿"],"years":[867,950,1190,1350],"unlock":[["海湾矛手","spear","wetland"],["群岛斧卫","heavy","hills"],["渡船码头","port","food"],["岛港税所","market","gold"]]},
	"gaelic": {"effects":["food","books","supply","fame"],"heritage":"goidelic","title":"诗人与谱系","bonus":"books","tech":["牧地划界","修院抄写","扈从军约","家系汇编"],"years":[867,940,1100,1390],"unlock":[["标枪散兵","light","forest"],["西岛重斧兵","heavy","hills"],["石砌牛圈","village","food"],["诗学馆","church","piety"]]},
	"pictish": {"effects":["fame","food","hills","defence"],"heritage":"brythonic","title":"刻石记事","bonus":"stone","tech":["石板雕刻","山谷蓄粮","丘陵哨链","石拱砌筑"],"years":[867,910,1120,1360],"unlock":[["丘陵猎手","bow","hills"],["长矛山卫","spear","mountain"],["谷地仓房","village","food"],["刻石工坊","craft","gold"]]},
	"welsh": {"effects":["hills","rule","levy","fame"],"heritage":"brythonic","title":"吟游诗庭","bonus":"books","tech":["山口传讯","习惯法汇抄","山地长弓","文书议席"],"years":[867,945,1125,1404],"unlock":[["山谷矛队","spear","hills"],["林地长弓手","bow","forest"],["诗人会堂","manor","mood"],["山垒箭楼","walls","garrison"]]},
	"cornish": {"effects":["tax","ships","rule","trade"],"heritage":"brythonic","title":"矿区同业","bonus":"trade","tech":["冲积采锡","海崖灯标","锡矿法庭","水力捣矿"],"years":[867,970,1198,1340],"unlock":[["沿海投矛手","light","hills"],["锡区护卫","spear","forest"],["海崖望台","walls","garrison"],["水力锤坊","craft","gold"]]},
	"cumbric": {"effects":["guard","supply","hills","tax"],"heritage":"brythonic","title":"河谷盟誓","bonus":"stone","tech":["河渡木寨","山道驮运","驭马侦察","市镇桥税"],"years":[867,940,1130,1370],"unlock":[["石堡盾兵","heavy","hills"],["河谷哨骑","horse","plains"],["驮马棚","village","food"],["桥头关市","market","gold"]]},
	"persian": {"effects":["food","books","rule","fame"],"heritage":"iranian","title":"波斯诗苑","bonus":"books","tech":["坎儿井测坡","纸坊钞写","日历校算","星表推算"],"years":[867,950,1079,1420],"unlock":[["河中骑射手","horse","plains"],["具甲古拉姆","guard","farmland"],["抄书作坊","craft","gold"],["观星台","manor","prestige"]]},
	"arabic": {"effects":["books","trade","fame","tax"],"heritage":"arabic","title":"学者传授","bonus":"books","tech":["译馆校勘","驿站里程簿","经学院讲席","商旅账据"],"years":[867,900,1067,1340],"unlock":[["驿路轻骑","horse","plains"],["环甲卫队","heavy","farmland"],["驿馆","market","gold"],["法学讲堂","church","piety"]]},
	"tabari": {"effects":["food","size","defence","trade"],"heritage":"iranian","title":"山林稻作","bonus":"farm","tech":["山麓引水","林间梯田","峭壁堡门","沿海丝坊"],"years":[867,930,1100,1350],"unlock":[["代莱木盾手","light","forest"],["山地甲兵","heavy","mountain"],["梯田水闸","village","food"],["丝织工场","craft","gold"]]},
	"oghuz": {"effects":["food","supply","levy","trade"],"heritage":"turkic","title":"季节营地","bonus":"pasture","tech":["跨河放牧","冬营围栏","骑队换马","沿途牧契"],"years":[867,930,1060,1380],"unlock":[["牧帐骑弓手","horse","plains"],["换马游骑","scout","hills"],["冬营畜栏","village","food"],["牧道驿场","market","gold"]]},
	"qarluq": {"effects":["food","guard","rule","tax"],"heritage":"turkic","title":"绿洲商团","bonus":"trade","tech":["山麓渠网","商旅护送","双语书记","关津税契"],"years":[867,960,1069,1400],"unlock":[["绿洲护骑","horse","farmland"],["七河甲骑","guard","plains"],["商队庭院","market","gold"],["河谷学舍","church","piety"]]},
	"kimek_folk": {"effects":["levy","trade","supply","guard"],"heritage":"turkic","title":"河畔围猎","bonus":"pasture","tech":["林原狩猎","皮货集散","草原游射","渡口信标"],"years":[867,940,1110,1375],"unlock":[["猎骑","scout","forest"],["草原骑弓手","horse","plains"],["皮革作坊","craft","gold"],["河湾烽台","walls","garrison"]]},
	"yenisei": {"effects":["guard","supply","levy","trade"],"heritage":"turkic","title":"河谷铁作","bonus":"stone","tech":["山地冶铁","冬猎雪道","护腕锻造","河谷转运"],"years":[867,920,1120,1360],"unlock":[["铁刃山兵","light","mountain"],["披甲弓手","bow","forest"],["山道冬仓","village","food"],["铁作院","craft","gold"]]},
	"shiwei_folk": {"effects":["supply","levy","rule","trade"],"heritage":"mongolic","title":"帐下同盟","bonus":"pasture","tech":["毡帐车营","围猎协同","十进军制","北地驿传"],"years":[867,970,1206,1368],"unlock":[["林原骑射手","horse","forest"],["宿卫甲骑","guard","plains"],["车营马栏","village","food"],["接力驿站","market","control"]]},
	"han": {"effects":["books","food","trade","rule"],"heritage":"han","title":"州县取士","bonus":"books","tech":["雕版印刷","圩田水利","活字排印","赋役黄册"],"years":[867,990,1041,1381],"unlock":[["藩镇弩手","bow","farmland"],["禁军重步","heavy","plains"],["圩堤水闸","village","food"],["黄册库","manor","control"]]},
	"yamato": {"effects":["rule","books","tax","ships"],"heritage":"yamato","title":"和歌与物语","bonus":"books","tech":["律令文书","假名书写","地头检注","勘合贸易"],"years":[867,905,1185,1404],"unlock":[["国府弓手","bow","forest"],["武家弓骑","horse","hills"],["和歌书舍","manor","prestige"],["勘合会所","market","gold"]]},
	"sillan": {"effects":["fame","rule","trade","books"],"heritage":"sillan","title":"山寺讲学","bonus":"books","tech":["石塔营造","科举取士","金属活字","谚文创制"],"years":[867,958,1234,1443],"unlock":[["州城弓手","bow","hills"],["别抄精兵","heavy","mountain"],["山门讲院","church","piety"],["铸字所","craft","gold"]]},
	"dali": {"effects":["food","trade","fame","rule"],"heritage":"dali","title":"山道马市","bonus":"trade","tech":["山谷梯田","驮队栈道","佛像铸造","屯田册籍"],"years":[867,930,1160,1382],"unlock":[["山地长矛手","spear","mountain"],["滇池骑队","horse","hills"],["山道马店","market","gold"],["屯田仓","village","food"]]},
	"khmer": {"effects":["food","size","defence","tax"],"heritage":"khmer","title":"庙城水网","bonus":"farm","tech":["高棉水库","石砌引渠","砂岩叠涩","季湖圩田"],"years":[867,900,1113,1370],"unlock":[["湖岸矛兵","spear","wetland"],["象队护卫","heavy","forest"],["蓄水池","village","food"],["石寺回廊","church","piety"]]},
	"bohai": {"effects":["defence","ships","levy","trade"],"heritage":"bohai","title":"五京驿使","bonus":"sea","tech":["山城夯筑","海道使节","林地骑弓","江口转输"],"years":[867,910,1115,1409],"unlock":[["山城戍卒","spear","mountain"],["林间游骑","scout","forest"],["海东客馆","market","gold"],["江岸仓栈","village","food"]]},
}

const CUSTOMS := {
	"muster":["banner","常备兵征集有序，守军 +12","land","garrison",12],
	"sea":["ship","沿海聚落容量 +15","coast","size",15],
	"trade":["coins","货物往来，繁荣增长 +1","land","prosper",1],
	"books":["book","学者传习，学识 +1","mods","learning",1],
	"stone":["tower","山地和丘陵的掌控 +3","hill","control",3],
	"farm":["wheat","引水灌田，粮食 +12","land","food",12],
	"pasture":["banner","分牧马群，征召兵 +12","land","levy",12]
}
const BENEFIT := {
	"food":["粮食 +25",25],"gold":["每月金币 +0.08",0.08],"garrison":["守军 +45",45],
	"levy":["征召兵 +30",30],"control":["掌控 +3",3],"mood":["民心 +3",3],
	"prestige":["每月威望 +0.06",0.06],"piety":["每月虔诚 +0.12",0.12]
}
const TYPE := {
	"heavy":["heavy","t_heavy",100,34,24,4,14,"spear"],
	"bow":["bow","t_bow",100,28,14,4,6,"light"],
	"spear":["spear","t_spear",100,22,27,4,6,"horse"],
	"light":["light","t_light",100,16,19,14,17,"heavy"],
	"horse":["horse","t_horse",80,30,18,31,24,"bow"],
	"scout":["horse","t_horse",80,25,16,36,32,"light"],
	"guard":["horse","t_horse",60,68,35,20,10,"heavy"]
}
const FEATURES := {
	"guard":["martial","land","garrison",10,"守军 +10"],
	"trade":["stewardship","land","prosper",0.5,"繁荣增长 +0.5"],
	"food":["stewardship","land","food",10,"粮食 +10"],
	"rule":["diplomacy","land","control",2,"掌控 +2"],
	"levy":["martial","land","levy",8,"征召兵 +8"],
	"size":["stewardship","land","size",10,"聚落容量 +10"],
	"ships":["learning","coast","sail",0.02,"沿海船速 +2%"],
	"coast":["stewardship","coast","size",18,"沿海容量 +18"],
	"supply":["martial","land","refill",0.02,"补员速度 +2%"],
	"tax":["stewardship","land","tax",0.015,"税收 +1.5%"],
	"books":["learning","mods","xp",0.03,"生活方式经验 +3%"],
	"fame":["learning","mods","prestige_rate",0.03,"威望增长 +3%"],
	"hills":["martial","hill","adv",1,"山地丘陵防守优势 +1"],
	"defence":["learning","land","siege",0.03,"敌人围城慢 3%"]
}


static func tech_id(id:String, phase:int) -> String:
	return "local_%s_%d"%[id,phase]


static func traditions() -> Dictionary:
	var out:={}
	for id in LINES:
		var t:Dictionary=LINES[id]
		var b:Array=CUSTOMS[t.bonus]
		var val:={"name":t.title,"icon":b[0],"likes":["communal","bureaucratic" if b[0] in ["coins","book"] else "bellicose"],"only":[t.heritage],"desc":b[1]}
		val[b[2]]={b[3]:b[4]}
		out["custom_"+id]=val
	return out


static func inventions() -> Dictionary:
	var out:={}
	for id in LINES:
		var t:Dictionary=LINES[id]
		for phase in 4:
			var year:int=t.years[phase]
			var option:Array=t.unlock[[0,2,1,3][phase]]
			var title:String=t.tech[phase]
			var effect:Array=FEATURES[t.effects[phase]]
			var info:={"era":phase,"year":year,"name":title,"skill":effect[0],"line":id,"only":[t.heritage],"desc":effect[4]+("，可招" if phase%2==0 else "，可建")+option[0]}
			info[effect[1]]={effect[2]:effect[3]}
			out[tech_id(id,phase)]=info
	return out


static func units() -> Dictionary:
	var out:={}
	for id in LINES:
		for i in 2:
			var a:Array=LINES[id].unlock[i]
			var b:Array=TYPE[a[1]]
			var price:float={"heavy":34,"bow":26,"light":21,"spear":27,"horse":34,"guard":58,"scout":30}[a[1]]+i*5
			var key:=tech_id(id,i*2)
			out[key]={"name":a[0],"cat":b[0],"icon":b[1],"gold":price,"idle":price*0.017,"raised":price*0.043,
				"men":b[2],"dmg":float(b[3])+4*i,"tough":float(b[4])+2*i,"chase":float(b[5]),"screen":float(b[6]),
				"beats":{b[7]:1.0},"good":[a[2]],"bad":["wetland"] if a[2]!="wetland" else ["mountain"],"line":id}
	return out


static func buildings() -> Dictionary:
	var out:={}
	for id in LINES:
		for i in 2:
			var a:Array=LINES[id].unlock[i+2]
			var benefit:Array=BENEFIT[a[2]]
			out[tech_id(id,i*2+1)]={"name":a[0],"desc":benefit[0],"mods":{a[2]:benefit[1]},"district":a[1],"line":id}
	return out
