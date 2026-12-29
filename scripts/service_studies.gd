extends RefCounted
## 课程是本作按地方传统设计的进修内容。沿用领地现有文化，混合文化沿用传习的支系。
const COURSES := {
	"anglo_saxon":["郡庭判例","stewardship"],
	"norse":["海上布阵","martial"],
	"norse_gael":["港口议价","diplomacy"],
	"gaelic":["口述谱系","learning"],
	"pictish":["刻石与碑文","learning"],
	"welsh":["吟游与答辩","diplomacy"],
	"cornish":["矿场核算","stewardship"],
	"cumbric":["河谷守备","martial"],
	"persian":["诗文与书札","diplomacy"],
	"arabic":["译注与算学","learning"],
	"tabari":["山地灌溉","stewardship"],
	"oghuz":["转场与骑射","martial"],
	"qarluq":["绿洲商账","stewardship"],
	"kimek_folk":["围猎与合击","martial"],
	"yenisei":["铁作与器用","learning"],
	"shiwei_folk":["诸帐结盟","diplomacy"],
	"han":["经义与策论","learning"],
	"yamato":["和歌与仪礼","diplomacy"],
	"sillan":["山寺讲读","learning"],
	"dali":["山道护运","martial"],
	"khmer":["水利与田赋","stewardship"],
	"bohai":["驿传与使节","diplomacy"]
}

var w: World


func _init(world: World) -> void:
	w=world


func course(c: Dictionary) -> Array:
	var line: String = w.cultures.all.get(c.folk,{}).get("line",c.folk)
	return COURSES.get(line,["地方文书","learning"])


func family(h: Person) -> Array:
	var rows := [h]
	for q: Person in w.children_of(h)+w.house_members(h.house):
		if rows.has(q) or not q.alive or not q.adult(w.today) or w.is_landed(q):
			continue
		if q.court!="" and q.court!=w.council.key_of(h):
			continue
		if h.id in [q.father,q.mother] or w.council.at_court(h,q):
			rows.append(q)
	return rows


func availability(h: Person, q: Person) -> String:
	if h==null or not h.alive or h.prisoner_of!="" or q==null or not family(h).has(q):
		return "须由本家安排"
	if w.service.s.classes.has(q.id):
		return "正在进修"
	var why:=w.activities.free_problem(q)
	if why!="":
		return why
	if q.guest_until>0 or w.east.travelling(q):
		return "客居或出使中"
	if w.service.post(q)!="":
		return "须先卸任行省官"
	if w.service.s.diplomas.get(q.id,{}).size()>=3:
		return "已修满三门"
	if not w.by_id.has(origin(h,q)):
		return "须先安顿下来"
	return ""


func origin(h: Person,q: Person) -> String:
	var from:=w.activities.home(q)
	return from if w.by_id.has(from) else w.activities.home(h)


func blocked(q: Person,at: String) -> String:
	if not w.by_id.has(at):
		return "学舍已撤"
	var c: Dictionary=w.by_id[at]
	if c.occupier!="" or w.warfare.sieges.has(at):
		return "学舍遭到围攻或占领"
	for battle in w.warfare.battles.values():
		if battle.loc==at:
			return "当地正在交战"
	if w.warfare.hostile(w.ruler(c.holder).id,q.id):
		return "两家正在交战"
	return ""


## 优先本地，再列出各文化最近的治所。没有独立朝廷的文化也可在当地郡城开课。
func destinations(h: Person,q: Person) -> Array:
	var start:=origin(h,q)
	if not w.by_id.has(start):
		return []
	var choices: Dictionary={}
	var costs: Dictionary={}
	var land: Dictionary=w.by_id[start]
	var distances: Dictionary=w.warfare._dijkstra(start)[0]
	for c in w.counties:
		if c.folk==land.folk or not distances.has(c.id) or distances[c.id]>180:
			continue
		var score: float=distances[c.id]
		if c.id!=w.realms[c.holder].get("capital",""):
			score+=180
		if score>=costs.get(c.folk,INF) or blocked(q,c.id)!="":
			continue
		costs[c.folk]=score
		choices[c.folk]=c.id
	var result:=choices.values()
	result.sort_custom(func(a:String,b:String)->bool:return distances[a]<distances[b])
	result.push_front(start)
	return result


func mentor(q: Person,c: Dictionary,skill: String) -> Person:
	var lord:=w.ruler(c.holder)
	var best: Person
	for p:Person in [lord]+w.regency.council(lord)+w.household.at_court(lord):
		if p==q or not p.alive or not p.adult(w.today) or p.prisoner_of!="" or p.hostage_of!="" or not p.journey.is_empty():
			continue
		if best==null or p.skill(skill,w.today)>best.skill(skill,w.today):
			best=p
	return best


func offer(h: Person,q: Person,at: String) -> Dictionary:
	var c:Dictionary=w.by_id[at]
	var subject:=course(c)
	var skill:String=subject[1]
	var from:=origin(h,q)
	var days:=ceili(w.warfare.days_between(from,at)/w.activities.speed(q))
	var speaks:=Cultures.speaks(q,w.cultures.all[c.folk].language)
	var fee:=12+ceili(days/10.0)
	if days>0 and w.service.has_wing(h,"stud"):
		fee=maxi(12,fee-4)
	var span:=180+(0 if speaks else 30)-(30 if w.service.has_wing(h,"library") else 0)
	var tutor:=mentor(q,c,skill)
	var why:=blocked(q,at)
	if why=="" and w.service.s.diplomas.get(q.id,{}).has(skill):
		why="已修过"+Traits.skill_info(skill).name
	if why=="" and h.gold<fee:
		why="金币不足"
	return {"at":at,"home":from,"culture":c.folk,"subject":subject[0],"skill":skill,"days":days,"span":span,
			"fee":fee,"why":why,"master":tutor.id if tutor!=null else "","patron":h.id,"start":-1}


func enroll(h: Person,q: Person,at: String,subject: String) -> Dictionary:
	var why:=availability(h,q)
	if why!="":
		return Regencies.result(false,why)
	if not destinations(h,q).has(at):
		return Regencies.result(false,"地点已不可选")
	var x:=offer(h,q,at)
	if x.why!="" or x.subject!=subject:
		return Regencies.result(false,x.why if x.why!="" else "当地所授课程有变")
	h.gold-=x.fee
	w.service.s.classes[q.id]=x
	w.activities._set_out(q,{"host":q.id,"place":at,"site":"","kind":"study","id":-2,"origin":x.home},[])
	if q.journey.path.is_empty():
		x.start=w.today
	return Regencies.result(true,q.name+"前往"+w.by_id[at].name+"研习"+x.subject)


func arrive(q:Person,day:int) -> void:
	var x: Dictionary=w.service.s.classes.get(q.id,{})
	if x.is_empty():
		w.activities.go_home(q)
	else:
		x.start=day


func _back(q: Person) -> void:
	w.service.s.classes.erase(q.id)
	if q.journey.get("kind","")=="study" and not q.journey.back:
		w.activities.go_home(q)


func withdraw(h: Person,q: Person) -> Dictionary:
	var x: Dictionary=w.service.s.classes.get(q.id,{})
	if x.is_empty() or (h.id!=x.patron and h!=q):
		return Regencies.result(false,"已不在学舍")
	_back(q)
	return Regencies.result(true,q.name+"中止进修，束脩不退")


func _report(q: Person,x: Dictionary,text: String,events: Array) -> void:
	if w.player in [x.patron,q.id] or (w.me()!=null and w.is_player_family(q)):
		events.append({"type":"ward_news","person":w.player,"text":q.name+text})


func monthly(events: Array) -> void:
	var s:=w.service.s
	for pid in s.classes.keys():
		var q:Person=w.living.get(pid)
		if q==null:
			s.classes.erase(pid)
			continue
		var x:Dictionary=s.classes[pid]
		var why:=blocked(q,x.at)
		if q.journey.get("kind","")!="study" or q.journey.back or q.hostage_of!="" or q.prisoner_of!="":
			why="无法继续就读"
		elif why=="" and course(w.by_id[x.at])[0]!=x.subject:
			why="学舍更换课程"
		if why!="":
			_back(q)
			_report(q,x,"因"+why+"中止进修",events)
			continue
		if x.start<0 or w.today<x.start+x.span:
			continue
		var skill:String=x.skill
		q.base_skills[skill]=int(q.base_skills.get(skill,0))+1
		s.merit[pid]=int(s.merit.get(pid,0))+10
		var tutor:Person=w.living.get(x.master)
		if tutor!=null:
			tutor.remember(q.id,"曾在门下求学",15,w.today+5*GameDate.YEAR_DAYS,true)
			q.remember(tutor.id,"授业之恩",15,w.today+5*GameDate.YEAR_DAYS,true)
		s.diplomas.get_or_add(pid,{})[skill]={"at":x.at,"subject":x.subject,"day":w.today,"master":x.master}
		_back(q)
		_report(q,x,"修完%s，%s +1，功绩 +10"%[x.subject,Traits.skill_info(skill).name],events)
