class_name Synod
extends RefCounted
var w:World
## 罗马与君士坦丁堡以教座表示，不占用地图上的其他领土。
const YEAR:=GameDate.YEAR_DAYS
const ISSUES:={"relief":["赈济贫民","为教区开仓，缓和争端"],"schools":["修院讲学","增进学识，缓和争端"],"primacy":["罗马首席权","扩大教皇权威，东西分歧加深"],"union":["重开共融谈判","消除分歧后可恢复共融"]}
const POLICY := {"relief":"施济院少用 2 教产", "schools":"学舍少用 2 教产", "primacy":"罗马年收入 +2", "union":"每处教座年收入 +1"}
const Accounts := preload("res://scripts/see_accounts.gd")
var accounts: Accounts
const SEES:={"rome":"教皇","canterbury":"坎特伯雷大主教","east":"东方宗主教"}
var s:={"sees":{},"college":[],"patron":{},"students":{},"council":{},"tension":35,"schism":"","next":0,"funds":45,"news":[],"outreach":{},"year":0,
	"accounts":{}, "partners":{}, "decrees":{}, "minutes":[], "invite":0, "rotation":0}


func _init(world:World) -> void:
	w=world
	accounts = Accounts.new(w)


func seat(p:Person) -> String:
	if p!=null:
		for id in s.sees:
			if s.sees[id]==p.id:
				return id
	return ""


func cleric(place:String,name:="",age:=45) -> Person:
	var p:=w.make_noble("anglo_saxon",false,age,w.today,s.schism if place=="east" and s.schism!="" else "roman")
	if name!="":
		p.name=name
		w.houses[p.house].name=name+"家族"
	p.clergy=true
	p.celibate=true
	p.piety=125
	p.prestige=65
	p.gold=16
	p.base_skills.learning=maxi(9,int(p.base_skills.get("learning",0)))
	w._register(p)
	w.dynasties._entry(w.dynasties.dyn_of(p.house))
	return p


func prepare() -> void:
	if not s.sees.is_empty():
		return
	var early:bool=GameDate.from_day(w.today)[0]==867
	for pair in [["rome","尼古拉一世",47],["canterbury","切奥尔诺斯",61],["east","佛提乌",47]]:
		var p:=cleric(pair[0],pair[1] if early else "",pair[2])
		s.sees[pair[0]]=p.id
	s.college.append(s.sees.canterbury)
	for name in ["利奥","本笃","格里高利"]:
		s.college.append(cleric("rome",name).id)
	prepare_accounts()


func start(key:String) -> Person:
	if w.player!="" or key not in ["rome","canterbury"]:
		return null
	prepare()
	return w.people[s.sees[key]]


func report(line:String,events:Array) -> void:
	s.news.push_front(GameDate.text(w.today)+"    "+line)
	s.news.resize(mini(32,s.news.size()))
	if w.me()!=null and w.me().faith()=="christian":
		events.append({"type":"ward_news","person":w.player,"text":line})


func prepare_accounts() -> void:
	accounts.prepare()
	if not s.sees.is_empty() and int(s.invite) == 0:
		s.invite = w.today + 5 * YEAR


func lord(p: Person) -> bool:
	return p != null and p.alive and p.faith() == "christian" and p.adult(w.today) and p.prisoner_of == "" and (seat(p) != "" or w.is_landed(p))


func contact(p: Person) -> Dictionary:
	if not lord(p) or not s.sees.is_empty():
		return Regencies.result(false,"须由成年基督徒领主首次联络")
	prepare()
	return Regencies.result(true,"三处教座已回信，可查看账本与议程")


func active(issue: String) -> bool:
	return int(s.decrees.get(issue,0)) > w.today


func voters(convener: Person = null) -> Array:
	var ids: Array = s.sees.values()
	for id in s.college:
		if id not in ids and w.living.has(id):
			ids.append(id)
	for id in w.realms:
		var q := w.ruler(id)
		if lord(q) and (q.id == w.player or ids.size() < 9) and q.id not in ids:
			ids.append(q.id)
	for participant: Person in [convener, w.me()]:
		if lord(participant) and participant.id not in ids:
			ids.append(participant.id)
	return ids


func proposal_problem(p: Person, issue: String) -> String:
	if issue not in ISSUES or not lord(p) or (seat(p) == "" and not w.hall.independent(p)):
		return "须由成年基督徒君主或主教提案"
	if not s.council.is_empty():
		return "大会尚未散会"
	if w.today < int(s.next):
		return GameDate.text(int(s.next)) + "可召开"
	if p.piety < 35:
		return "需要 35 虔诚"
	if issue == "union" and s.schism == "":
		return "教会仍共融"
	return ""


func hold(p: Person, issue: String) -> Dictionary:
	var why := proposal_problem(p, issue)
	if why != "":
		return Regencies.result(false,why)
	prepare()
	p.piety -= 35
	var votes := {}
	votes[p.id] = true
	s.council = {"topic":issue, "convener":p.id, "due":w.today + 90, "votes":votes, "ids":voters(p), "negotiated":{}}
	return Regencies.result(true,"九十天后点票")


func eligible(p: Person, a: Dictionary) -> bool:
	return not a.is_empty() and p != null and p.alive and p.id in a.ids and p.faith() == "christian" and p.prisoner_of == "" and p.adult(w.today) and (lord(p) or (p.id in s.college and p.clergy))


func vote(p: Person, yes: bool) -> Dictionary:
	var a: Dictionary = s.council
	if not eligible(p, a) or w.today >= int(a.due) or a.votes.has(p.id):
		return Regencies.result(false,"没有表决资格或已经投票")
	a.votes[p.id] = yes
	return Regencies.result(true,"表决已记录")


## 计票使用布尔结果，议场的文字只解释当前立场。
func position(p: Person, a: Dictionary) -> Dictionary:
	if not eligible(p, a):
		return {"yes":false, "label":"离席", "reason":"不计入本次表决"}
	if a.votes.has(p.id):
		var label := "已赞成" if a.votes[p.id] else "已反对"
		var reason := "会前磋商" if a.get("negotiated",{}).has(p.id) else "已投票"
		return {"yes":a.votes[p.id], "label":label, "reason":"提案人" if p.id == a.convener else reason}
	if p.id == w.player:
		return {"yes":false, "label":"未表态", "reason":"到期未投按弃权计"}
	if a.topic == "primacy" and (seat(p) == "east" or p.own_rite() == "insular"):
		return {"yes":false, "label":"倾向反对", "reason":"维护本地礼仪"}
	if p.id in s.college:
		return {"yes":true, "label":"倾向赞成", "reason":"枢机支持议程"}
	var sponsor: Person = w.people.get(a.convener)
	if sponsor == null:
		return {"yes":false, "label":"倾向反对", "reason":"提案人不在场"}
	var opinion: int = p.opinion_of(sponsor).total
	var need := 0 if a.topic == "primacy" else -25
	return {"yes":opinion >= need, "label":"倾向赞成" if opinion >= need else "倾向反对",
		"reason":"对提案人好感 %d，须达 %d" % [opinion, need]}


func willing(p: Person, a: Dictionary) -> bool:
	return position(p, a).yes


func lobby_problem(p: Person, q: Person) -> String:
	var a: Dictionary = s.council
	if not eligible(p,a) or not eligible(q,a) or w.today >= int(a.due):
		return "须双方都在席"
	if p == q or q.id == w.player or a.votes.has(q.id):
		return "不可代投或改票"
	if not a.votes.has(p.id):
		return "请先表态"
	if p.piety < 15:
		return "需要 15 虔诚"
	return ""


func intervene(p: Person, q: Person) -> Dictionary:
	var why := lobby_problem(p, q)
	if why != "":
		return Regencies.result(false,why)
	p.piety -= 15
	q.remember(p.id,"会前磋商",10,w.today + 3 * YEAR,true)
	var a: Dictionary = s.council
	a.votes[q.id] = a.votes[p.id]
	a.get_or_add("negotiated", {})[q.id] = p.id
	return Regencies.result(true,q.name + ("愿意支持议案" if a.votes[p.id] else "同意反对议案"))


func rift(events:Array) -> void:
	if s.schism!="" or s.tension<85:
		return
	var id:="oriental_rite_%d_%d"%[w.name_seed,w.church.list.size()]
	Rites.register(id,{"name":"东方正教","faith":"christian","color":"876595","doctrines":Rites.info("roman").doctrines.duplicate(),"tenets":["communal","asceticism","mendicant"],"parent":"roman","founder":s.sees.east,"divergence":5,"day":w.today})
	w.church.list.append(id)
	s.schism=id
	w.faith.change_rite(w.people[s.sees.east],id,w.today,events)
	report("东西教会断绝共融，各地可自行选择归属",events)


## 按到期时的本人资格点票。换届不转票，提案人去世仍保留署名。
func roll(a: Dictionary) -> Dictionary:
	var tally := {"yes":[], "no":[], "pass":[], "away":[], "members":0}
	for id in a.ids:
		var q: Person = w.people.get(id)
		if not eligible(q,a):
			tally.away.append(id)
		elif id == w.player and not a.votes.has(id):
			tally["pass"].append(id)
		elif willing(q,a):
			tally.yes.append(id)
		else:
			tally.no.append(id)
	tally.members = tally.yes.size() + tally.no.size() + tally["pass"].size()
	return tally


func resolve(events: Array) -> void:
	var a: Dictionary = s.council
	if a.is_empty() or w.today < int(a.due):
		return
	var t := roll(a)
	var issue: String = a.topic
	var ok: bool = t.yes.size() * 2 > int(t.members)
	s.council = {}
	s.next = w.today + 2 * YEAR
	t.merge({"date":w.today,"topic":issue,"convener":a.convener,"passed":ok,"negotiated":a.get("negotiated",{}).duplicate()})
	s.minutes.push_front(t)
	if s.minutes.size() > 20:
		s.minutes.pop_back()
	report("%s    %d / %d 赞成，%s" % [ISSUES[issue][0],t.yes.size(),t.members,"通过" if ok else "未通过"],events)
	if not ok:
		s.tension = mini(100, int(s.tension) + 8)
		rift(events)
		return
	s.decrees[issue] = w.today + 3 * YEAR
	if issue == "primacy":
		s.tension = mini(100,int(s.tension) + 30)
		w.people[s.sees.rome].prestige += 70
	elif issue == "union":
		s.tension = maxi(0,int(s.tension) - 40)
		if s.tension <= 30:
			w.faith.change_rite(w.people[s.sees.east],"roman",w.today,events)
			s.schism = ""
			report("两地教座重新共融，地方礼仪仍可保留",events)
	else:
		s.tension = maxi(0,int(s.tension) - 15)
		if issue == "relief":
			for c in w.counties:
				if Rites.faith_of(c.rite) == "christian":
					c.mood = minf(100, c.mood + 6)
					w.land.refresh(c)
		else:
			for id in t.yes + t.no + t["pass"]:
				w.lifestyle.add_xp(w.living[id],"learning",80,w.today,events)
	rift(events)


func outreach(p: Person, id: String) -> Dictionary:
	return accounts.build(p, seat(p), id, "relief")


func support(p:Person,q:Person) -> Dictionary:
	if p == null or q == null or not p.alive or p.prisoner_of != "" or not s.college.has(q.id) or not q.alive or q.prisoner_of != "" or not q.clergy or q.faith() != "christian" or p.faith()!="christian" or p.piety<25 or s.patron.has(p.id):
		return Regencies.result(false,"每次选举前只能支持一人，需 25 虔诚")
	s.patron[p.id]=q.id
	p.piety-=25
	return Regencies.result(true,"已支持"+q.name)


func score(q:Person) -> int:
	return q.skill("learning",w.today)*2+q.skill("diplomacy",w.today)+s.patron.values().count(q.id)*15


## 已联络的教座会主动来函。玩家始终亲自投票，未表态算弃权。
func _invite(events: Array) -> void:
	if w.today < maxi(int(s.invite), int(s.next)) or not s.council.is_empty():
		return
	var player := w.me()
	if not lord(player):
		return
	var index := int(s.rotation)
	for i in SEES.size():
		var key: String = SEES.keys()[(index + i) % SEES.size()]
		var q: Person = w.living.get(s.sees[key])
		if q == player or not lord(q) or q.piety < 35:
			continue
		var issue: String = "union" if s.schism != "" else ("schools" if index % 2 else "relief")
		if hold(q, issue).ok:
			s.rotation = index + 1
			s.invite = w.today + 5 * YEAR
			report(q.name + "提议" + ISSUES[issue][0] + "，请在九十日内到宗教大会表决",events)
			return
	s.invite = w.today + YEAR


func monthly(events:Array) -> void:
	if s.sees.is_empty():
		return
	resolve(events)
	var year:int=GameDate.from_day(w.today)[0]
	if s.year!=year:
		s.year=year
		accounts.collect()
		if year==1054 and w.rules.timeline=="historical":
			s.tension=mini(100,s.tension+25)
			report("两地使团争论礼仪，分歧加深",events)
			rift(events)
	_invite(events)


func mentor(p:Person) -> Dictionary:
	if seat(p)=="" or not p.alive or p.piety<40 or w.living.has(s.students.get(p.id,"")) or p.prisoner_of!="":
		return Regencies.result(false,"每位主教可培养一名在世门生，须有 40 虔诚")
	p.piety-=40
	var q:=w.make_noble(p.culture,false,22,w.today,p.own_rite())
	w.houses.erase(q.house)
	q.house=p.house
	q.clergy=true
	q.celibate=true
	q.note="同族门生，受"+p.name+"教导。"
	q.base_skills.learning=maxi(10,int(q.base_skills.get("learning",0)))
	q.remember(p.id,"传道授业",40,w.today+20*YEAR,true)
	w._register(q)
	s.students[p.id]=q.id
	s.college.append(q.id)
	return Regencies.result(true,"本家门生"+q.name+"进入候选之列")


func on_death(p:Person,events:Array) -> void:
	if s.sees.is_empty():
		return
	var key:=seat(p)
	s.college.erase(p.id)
	s.patron.erase(p.id)
	for backer in s.patron.keys():
		if s.patron[backer] == p.id:
			s.patron.erase(backer)
	s.partners.erase(p.id)
	if key=="":
		return
	var next:Person
	var best:=-100
	var previous:Dictionary=s.sees.duplicate()
	for id in s.college:
		var q:Person=w.living.get(id)
		if q==null or q.prisoner_of!="" or not q.clergy or q.faith()!="christian" or (key!="rome" and seat(q)!="") or (q.id==w.player and p.id!=w.player):
			continue
		var v:=score(q)+(9 if s.students.get(p.id,"")==q.id else 0)
		if key=="east":
			continue
		if v>best:
			best=v
			next=q
	if next==null:
		next=cleric(key)
	if key=="rome":
		s.patron.clear()
		s.college.erase(next.id)
		if previous.canterbury==next.id:
			var deputy:=cleric("canterbury")
			s.sees.canterbury=deputy.id
			s.college.append(deputy.id)
	elif key=="canterbury" and not s.college.has(next.id):
		s.college.append(next.id)
	s.sees[key]=next.id
	while s.college.size()<4:
		s.college.append(cleric("rome").id)
	s.students.erase(p.id)
	var line:String=next.name+"接任"+SEES[key]+"。"
	report(line,events)
	if p.id==w.player:
		events.append({"type":"office_heir","dead":p.id,"person":next.id,"icon":"cross","title":"教座继任","text":line+"教产由新任者管理。"})
