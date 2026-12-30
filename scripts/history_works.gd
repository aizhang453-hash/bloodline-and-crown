extends RefCounted
const O := preload("res://scripts/history_options.gd")
const PROJECTS := {
	"fort":["gate","ditch","tower","walls","palisade","border"],
	"capital":["gate","street","walls","housing"],
	"market":["weigh","market","mint","craft","housing"],
	"canal":["quay","port","mill","market","housing"],
	"shrine":["relic","bell","church","scriptorium"],
	"mission":["scriptorium","church","bell"],
	"hospital":["sickhouse","alms","well","village","church"],
	"academy":["scriptorium","church","housing"],
	"press":["scriptorium","craft","church"],
	"grant":["border","barracks","field","village"],
	"survey":["reeve","manor","weigh","market"],
}
const STUDY := {
	"books":"整理抄本", "press":"试印校本", "academy":"开设讲席",
	"science":"资助观测与校算", "language":"编写读本", "hospital":"资助医师授业"
}
const DESCRIPTION := {
	"books":"文士请人出资传抄", "press":"刻工带着样本来请示", "academy":"学者想安顿生徒",
	"science":"学者请求拨给器具和人手", "language":"学官请议本地语言的用法", "hospital":"医者请求安置病人",
	"survey":"地方呈上了新账册", "council":"各家推人入廷议事", "charter":"领主与地方代表商议权责",
	"grant":"地方请朝廷委人治理", "capital":"官员提议先在当地设署备粮", "canal":"船户请疏通运道",
	"market":"商户请求整顿市集", "shrine":"当地信众请求修建礼拜场所", "mission":"教士前来议事",
	"fort":"守将请修缮城防", "pilgrim":"信众准备上路"
}


static func prepare(w: World, item: Dictionary, e: Dictionary, p: Person) -> void:
	var c: Dictionary=w.by_id[e.county]
	if c.occupier!="":
		e.result="当地被占，原议无法办理"
		return
	e.result=c.name+"的"+DESCRIPTION[e.route] if e.route in ["books","science","language","fort"] else DESCRIPTION[e.route]
	match e.route:
		"pilgrim":
			var site: String={"becket":"canterbury","margaret_shrine":"iona"}.get(e.id,"rome")
			if site in w.activities.places(p,"pilgrim") and w.activities.problem(p,"pilgrim",site)=="":
				var cost:=w.activities.cost(p,"pilgrim",site,0,[])
				O.add(e,"pilgrim","前往"+Church.PLACES[site].name+"朝圣","花 %d 金币，按寻常行程出发，途中可能遇险。" % cost,cost,{"site":site})
			work(w,e,p,c,"shrine")
		"charter","council","survey","grant","capital":
			administration(w,e,p,c)
		"language":
			var lang:=Cultures.language_of(c.folk)
			var s:=w.hall.speech
			if lang in s.choices(p):
				if s.problem(p,lang)=="":
					O.add(e,"decree","准用"+Cultures.LANGUAGES[lang]+"议事","须有译员或本人通晓，花 20 威望颁令。",0,{"lang":lang})
				else:
					for q: Person in w.cultures.exchange.court(p):
						if q.id!=w.player and s.study_problem(p,q,lang)=="":
							O.add(e,"language","让"+q.name+"学习"+Cultures.LANGUAGES[lang],"按学识逐月修习。",0,{"pupil":q.id,"lang":lang})
							break
		"mission":
			job(w,e,p,c,"chaplain","convert")
			job(w,e,p,c,"chaplain","relations")
		"market","canal":
			if e.id in ["rh_971_guangzhou","tin","rh_1000_suyab"]:
				market_law(w,e,p,c)
			if item.places.size()>1:
				var other: Dictionary=w.by_id[item.places[1]]
				if w.trade.hubs.get(c.duchy,"")!="" and w.trade.hubs.get(other.duchy,"")!="" and w.trade.link_problem(p,c.duchy,other.duchy)=="":
					O.add(e,"link","开通两地调货","用一条市集商路，每月按余缺调货。",0,{"a":c.duchy,"b":other.duchy})
	if e.route in PROJECTS and e.options.size()<2:
		work(w,e,p,c,e.route)
	if e.route in STUDY:
		scholarship(w,e,p,c)
	if e.options.is_empty():
		match e.route:
			"fort": job(w,e,p,c,"marshal","order")
			"shrine","pilgrim","mission": job(w,e,p,c,"chaplain","relations")
			"market","canal","grant","capital","hospital": job(w,e,p,c,"steward","prosper")
	if e.options.is_empty():
		e.result+="。"+e.get("block","现任人选、在办事务或地方条件不容另作安排")


static func work(w: World, e: Dictionary, p: Person, c: Dictionary, type: String) -> void:
	var priorities: Array=PROJECTS[type]
	var best: Dictionary={}
	var rank:=priorities.size()
	for i in c.places.size():
		for o in w.land.options(p,c,i):
			var ix:=priorities.find(o.id)
			if ix<0 or ix>=rank:
				continue
			if o.why!="":
				if not e.has("block"):
					e.block=Land.called(o.id,c)+"暂不能开工，"+o.why
				continue
			best={"place":i,"build":o.id,"lv":o.lv,"d":o.d,"price":int(o.cost),"days":o.days}
			rank=ix
	if best.is_empty():
		return
	var name:=Land.called(best.build,c)
	O.add(e,"build","在"+c.places[best.place].name+"修建"+name,"%d 金币，工期 %d 天。使用当地工位，完工后生效。" % [best.price,best.days],best.price,best)


static func job(w: World, e: Dictionary, p: Person, c: Dictionary, seat: String, task: String) -> void:
	if e.options.size()>=2:
		return
	var officer:=w.council.member(p,seat)
	if officer==null or w.council.task_problem(p,task)!="":
		return
	var old: Dictionary=w.council.council_of(p)[seat]
	var target: String=c.id if Councils.TASK_INFO[task].has("target") else ""
	if target!="" and target not in w.council.target_options(p,task):
		return
	if old.task==task and old.target==target:
		return
	O.add(e,"job_"+task,"请"+officer.name+"主持"+Councils.TASK_INFO[task].name,"改派"+w.council.seat_name(p,seat)+"，原任务进度重置。",0,
		{"officer":officer.id,"seat":seat,"job":task,"target":target,"old_task":old.task,"old_target":old.target})


static func market_law(w: World, e: Dictionary, p: Person, c: Dictionary) -> void:
	if w.trade.hubs.get(c.duchy,"")=="" or w.trade.toll_problem(p,c.duchy)!="":
		return
	var old:=int(w.trade.tolls[c.duchy])
	var rate:=clampi(old+(1 if e.id in ["rh_1275_london","rh_971_guangzhou"] else -1),0,Trade.TOLL_MAX)
	if rate!=old:
		O.add(e,"toll","将市税调至 %d%%" % rate,"现为 %d%%，会改变商户上缴和市集收入。" % old,0,{"rate":rate,"was":old})


static func administration(w: World, e: Dictionary, p: Person, c: Dictionary) -> void:
	if e.id=="rh_1275_london":
		market_law(w,e,p,c)
	if e.route=="grant" and w.government(p)=="feudal" and c.lord==p.id and c.id!=w.realms[p.realm].capital:
		var excess:=w.lands_of(p).size()>Feudal.domain_limit(p,w.today,w.rank_bonus(p))
		if p.id==w.player or excess:
			for q: Person in w.house_members(p.house):
				if q.id!=w.player and not w.is_landed(q) and q.court in ["",w.council.key_of(p)] and q.hostage_of=="" and w.grant_problem(p,q,w.today)=="":
					O.add(e,"enfeoff","将"+c.name+"封给"+q.name,"授予本家成员实地，往后依当地家法继承。",0,{"person":q.id})
					break
	if e.route in ["capital","grant"] and w.government(p)=="administrative" and not w.service.s.seats.has(c.id) and not w.service.disputed(c.id):
		for q: Person in w.service.candidates(p):
			if q.id!=w.player:
				O.add(e,"govern","派"+q.name+"赴任","在"+c.name+"任职三年，任所仍属原主。",0,{"person":q.id})
				break
	if e.route=="charter" and w.government(p)=="feudal":
		var subjects:=w.vassals_of(p)
		var local: Person=w.living.get(c.lord)
		if local in subjects:
			subjects.erase(local)
			subjects.push_front(local)
		for q: Person in subjects:
			if q.contract<=0 or w.factions.accords.bound_to(p,q):
				continue
			O.add(e,"charter","减轻"+q.name+"的义务","契约降低一档，今后征税与征兵按新约办理。",0,{"person":q.id,"level":q.contract})
			break
	if e.route=="council":
		var seat: String="marshal" if e.id=="rh_1453_hanju_t" else "chancellor"
		var old:=w.council.member(p,seat)
		var pool:=w.council.candidates(p,seat)
		pool.sort_custom(func(a: Person,b: Person) -> bool: return w.council.work_skill(p,a,seat)>w.council.work_skill(p,b,seat))
		for q: Person in pool:
			if q.id==w.player or (old!=null and (old.id==w.player or w.council.work_skill(p,q,seat)<w.council.work_skill(p,old,seat))):
				continue
			O.add(e,"seat","请"+q.name+"出任"+w.council.seat_name(p,seat),"按议会的任职资格办理。"+("现任"+old.name+"将离职。" if old!=null else ""),0,
				{"person":q.id,"seat":seat,"previous":old.id if old!=null else ""})
			break
	if e.route in ["council","charter"]:
		job(w,e,p,c,"chancellor","domestic")
	elif e.route=="survey":
		job(w,e,p,c,"steward","taxes")
	elif e.route=="capital" and c.lord==p.id and w.realms[p.realm].capital!=c.id and not w.warfare.is_at_war(p.id) and w.activities.current(p).is_empty() and p.journey.is_empty():
		O.add(e,"move","迁治"+c.name,"花 25 金币，将首府迁到直辖的"+c.name+"。军队今后在新都集结。",25,{"old":w.realms[p.realm].capital})


const SUBJECTS := {
	"voyage":["远海帆装","铆接船板","海道使节","海崖灯标","看星行船"],
	"cargo":["勘合贸易","商旅护送","驮队栈道","海道使节","海湾渡船","多语通市","商旅账据","皮货集散"],
	"market":["市镇度量","航港税簿","关津税契","市镇桥税","商旅账据","皮货集散","铸币"],
	"canal":["江口转输","河谷转运","圩田水利","石砌引渠","山麓渠网"],
	"fort":["木栅军堡","丘陵哨链","石拱砌筑","河渡木寨","峭壁堡门","山城夯筑","冬营围栏"],
	"shrine":["石塔营造","佛像铸造","石板雕刻","砂岩叠涩","修院抄写","修道"],
	"mission":["译馆校勘","修院抄写","经学院讲席","双语书记","修道"],
	"science":["星表推算","日历校算","看星行船","译馆校勘"],
	"press":["活字排印","金属活字","雕版印刷","纸坊钞写","修院抄写"],
	"academy":["科举取士","经学院讲席","译馆校勘","修院抄写","写编年史"],
	"hospital":["译馆校勘","经学院讲席","修院抄写"],
	"books":["纸坊钞写","假名书写","修院抄写","家系汇编","雕版印刷","写编年史"],
	"language":["谚文创制","双语书记","多语通市","假名书写","译馆校勘"],
}


static func subject(pool: Array, route: String, focus: String) -> String:
	var match_name: Array=SUBJECTS.get(route,[])
	if focus in pool and Cultures.INVENTIONS[focus].name in match_name:
		return focus
	for title in match_name:
		for inv in pool:
			if Cultures.INVENTIONS[inv].name==title:
				return inv
	return ""


static func scholarship(w: World, e: Dictionary, p: Person, c: Dictionary) -> void:
	var pos: String={"books":"poet","hospital":"physician"}.get(e.route,"tutor")
	var guest: Person=w.living.get(e.who)
	if guest!=null and guest.id!=w.player and w.household.holders(p,pos).is_empty() and w.household.problem(p,pos,guest)=="" and e.options.size()<2:
		O.add(e,"retain","请"+guest.name+"出任"+Household.title(p,pos),"留在宫廷，每月支付 %.1f 金币。" % Household.POSITIONS[pos].pay,0,{"post":pos})
	if e.options.size()>=2 or not w.cultures.all.has(c.folk):
		return
	var known:=w.cultures.learnable(c.folk)
	if known.is_empty():
		e.block="当前时代没有尚待研习的技艺"
		return
	var focus: String=w.cultures.all[c.folk].focus
	var inv:=subject(known,e.route,focus)
	if inv=="":
		inv=focus if focus in known else known[0]
	var name: String=Cultures.INVENTIONS[inv].name
	O.add(e,"study",STUDY[e.route],"花 8 金币。选用「"+name+"」课本，三个月后按当地条件结算。",8,{"tech":inv,"folk":c.folk})


static func resolve(w: World, e: Dictionary, o: Dictionary, p: Person, ev: Array) -> String:
	var c: Dictionary=w.by_id[e.county]
	if c.occupier!="" or c.lord!=e.lord:
		return "当地易手，原议作罢"
	match o.key:
		"build":
			if int(o.place)<c.places.size():
				for order in w.land.options(p,c,o.place):
					if order.id==o.build and order.d==o.d and order.lv==o.lv and order.cost==o.price and order.days==o.days and order.why=="":
						return w.land.begin(p,c,o.place,order,w.today).text
			return "工位、造价或开工条件已变"
		"study":
			if c.folk!=o.folk or o.tech not in w.cultures.learnable(c.folk):
				return "当地已经不需这门课业"
			p.gold-=o.gold
			O.queue(w,e,"study",90,{"tech":o.tech,"folk":o.folk})
			return o.label+"，三个月后验收"
		"pilgrim":
			if w.activities.cost(p,"pilgrim",o.site,0,[])!=o.gold:
				return "盘缠有变"
			var trip:=w.activities.host(p,"pilgrim",o.site,0,[],[],w.today,ev)
			return "已启程往"+Church.PLACES[o.site].name+"朝圣" if trip.ok else trip.text
		"link":
			if w.trade.hubs.get(o.a,"")=="" or w.trade.hubs.get(o.b,"")=="":
				return "市集已迁"
			return w.trade.link(p,o.a,o.b).text
		"decree":
			return w.hall.speech.decree(p,o.lang).text
		"language":
			if not w.living.has(o.pupil) or o.pupil==w.player:
				return "学生不能前来"
			return w.hall.speech.study(p,w.living[o.pupil],o.lang).text
		"retain":
			if not w.living.has(e.who) or e.who==w.player:
				return "来客已离去"
			return w.household.appoint(p,o.post,w.living[e.who],w.today).text
		"move":
			if c.lord!=p.id or w.realms[p.realm].capital!=o.old or w.warfare.is_at_war(p.id) or not w.activities.current(p).is_empty() or not p.journey.is_empty():
				return "迁治条件已变"
			p.gold-=o.gold
			w.realms[p.realm].capital=c.id
			if e.id=="rh_892_baghdad":
				w.east.struggle.shift(3,"官署迁回巴格达")
			return "官署迁至"+c.name
		"enfeoff":
			var heir: Person=w.living.get(o.person)
			if heir==null or heir.id==w.player or heir.house!=p.house or w.is_landed(heir) or heir.hostage_of!="" or heir.court not in ["",w.council.key_of(p)] or w.government(p)!="feudal":
				return "受封资格已变"
			return w.grant_county(p,c,heir,w.today,ev).text
		"toll":
			if w.trade.hubs.get(c.duchy,"")=="" or w.trade.tolls.get(c.duchy,-1)!=o.was:
				return "市集或税率已变"
			return w.trade.set_toll(p,c.duchy,o.rate).text
		"seat","govern","charter":
			var q: Person=w.living.get(o.person)
			if q==null:
				return "当事人已故"
			if o.key=="charter":
				if q.contract!=o.level or w.factions.accords.bound_to(p,q):
					return "原契约已变"
				return w.set_contract(p,q,q.contract-1,w.today).text
			if q.id==w.player:
				return "当事人须亲自决定"
			if o.key=="govern":
				return w.service.appoint(p,c.id,q).text
			var old:=w.council.member(p,o.seat)
			if (old.id if old!=null else "")!=o.previous:
				return "任职者已更换"
			return w.council.appoint(p,o.seat,q,w.today).text
	if o.key.begins_with("job_"):
		var current: Dictionary=w.council.council_of(p).get(o.seat,{})
		if current.get("who","")!=o.officer or current.task!=o.old_task or current.target!=o.old_target:
			return "大臣或原有差事已变"
		return w.council.set_task(p,o.seat,o.job,o.target).text
	return ""


static func complete(w: World, e: Dictionary, deal: Dictionary, ev: Array) -> void:
	var c: Dictionary=w.by_id[e.county]
	if c.occupier!="" or c.folk!=deal.folk or c.holder!=e.owner:
		O.news(w,e,ev,"当地易手或陷入战乱，课业中断")
		return
	if deal.tech not in w.cultures.learnable(c.folk):
		O.news(w,e,ev,"原课题已结业或不再具备条件，不重复计入进展")
		return
	var cu: Dictionary=w.cultures.all[c.folk]
	var progress:=float(cu.progress.get(deal.tech,0.0))+12.0
	var name: String=Cultures.INVENTIONS[deal.tech].name
	if progress>=100.0:
		w.cultures._know(c.folk,deal.tech,w.today,ev)
		O.news(w,e,ev,cu.name+"已学会"+name)
	else:
		cu.progress[deal.tech]=progress
		O.news(w,e,ev,name+"的研习进度达到 %d%%" % progress)
