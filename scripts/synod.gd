class_name Synod
extends RefCounted
var w:World
## 罗马与君士坦丁堡以教座表示，不占用地图上的其他领土。
const YEAR:=GameDate.YEAR_DAYS
const ISSUES:={"relief":["赈济贫民","为教区开仓，缓和争端"],"schools":["修院讲学","增进学识，缓和争端"],"primacy":["罗马首席权","扩大教皇权威，东西分歧加深"],"union":["重开共融谈判","消除分歧后可恢复共融"]}
const SEES:={"rome":"教皇","canterbury":"坎特伯雷大主教","east":"东方宗主教"}
var s:={"sees":{},"college":[],"patron":{},"students":{},"council":{},"tension":35,"schism":"","next":0,"funds":45,"news":[],"outreach":{},"year":0}


func _init(world:World) -> void:
	w=world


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


func voters() -> Array:
	var ids:Array=s.sees.values()
	for id in s.college:
		if not ids.has(id) and w.living.has(id):
			ids.append(id)
	for id in w.realms:
		var q:=w.ruler(id)
		if q.faith()=="christian" and (q.id==w.player or ids.size()<9) and not ids.has(q.id):
			ids.append(q.id)
	return ids


func hold(p:Person,issue:String) -> Dictionary:
	if not ISSUES.has(issue) or p.faith()!="christian" or p.prisoner_of!="" or not p.alive or not p.adult(w.today) or (seat(p)=="" and p.realm==""):
		return Regencies.result(false,"须是成年基督徒统治者或主教")
	if not s.council.is_empty() or w.today<s.next or p.piety<35 or (issue=="union" and s.schism==""):
		return Regencies.result(false,"须有 35 虔诚，距上次大会满两年且议题可用")
	prepare()
	p.piety-=35
	var votes:={}
	votes[p.id]=true
	s.council={"topic":issue,"convener":p.id,"due":w.today+90,"votes":votes,"ids":voters()}
	return Regencies.result(true,"九十天后点票")


func vote(p:Person,yes:bool) -> Dictionary:
	var a:Dictionary=s.council
	if a.is_empty() or w.today>=a.due or not a.ids.has(p.id) or a.votes.has(p.id) or p.faith()!="christian" or p.prisoner_of!="":
		return Regencies.result(false,"没有表决资格或已经投票")
	a.votes[p.id]=yes
	return Regencies.result(true,"表决已记录")


func willing(p:Person,a:Dictionary) -> bool:
	if a.votes.has(p.id):
		return a.votes[p.id]
	if p.id==w.player or not w.people.has(a.convener):
		return false
	if a.topic=="primacy" and (seat(p)=="east" or p.own_rite()=="insular"):
		return false
	return p.opinion_of(w.people[a.convener]).total>=(0 if a.topic=="primacy" else -25) or s.college.has(p.id)


func intervene(p:Person,q:Person) -> Dictionary:
	var a:Dictionary=s.council
	if a.is_empty() or not a.ids.has(q.id) or not a.ids.has(p.id) or q.id==w.player or a.votes.has(q.id) or not q.alive or p.piety<15 or w.today>=a.due:
		return Regencies.result(false,"须有 15 虔诚，且对方尚未表决")
	p.piety-=15
	q.remember(p.id,"会前磋商",10,w.today+3*YEAR,true)
	a.votes[q.id]=true
	return Regencies.result(true,q.name+"愿意支持议案")


func rift(events:Array) -> void:
	if s.schism!="" or s.tension<85:
		return
	var id:="oriental_rite_%d_%d"%[w.name_seed,w.church.list.size()]
	Rites.register(id,{"name":"东方正教","faith":"christian","color":"876595","doctrines":Rites.info("roman").doctrines.duplicate(),"tenets":["communal","asceticism","mendicant"],"parent":"roman","founder":s.sees.east,"divergence":5,"day":w.today})
	w.church.list.append(id)
	s.schism=id
	w.faith.change_rite(w.people[s.sees.east],id,w.today,events)
	report("东西教会断绝共融，各地可自行选择归属",events)


func resolve(events:Array) -> void:
	var a:Dictionary=s.council
	if a.is_empty() or w.today<a.due:
		return
	var yes:=0
	var n:=0
	for id in a.ids:
		var p:Person=w.living.get(id)
		if p!=null and p.faith()=="christian" and p.prisoner_of=="":
			n+=1
			if willing(p,a):
				yes+=1
	var ok:=yes*2>n
	s.council={}
	s.next=w.today+2*YEAR
	report("%s    %d / %d 赞成，%s"%[ISSUES[a.topic][0],yes,n,"通过" if ok else "未通过"],events)
	if not ok:
		s.tension=mini(100,s.tension+8)
	elif a.topic=="primacy":
		s.tension=mini(100,s.tension+30)
		w.people[s.sees.rome].prestige+=70
	elif a.topic=="union":
		s.tension=maxi(0,s.tension-40)
		if s.tension<=30:
			w.faith.change_rite(w.people[s.sees.east],"roman",w.today,events)
			s.schism=""
			report("两地教座重新共融，地方礼仪仍可保留",events)
	else:
		s.tension=maxi(0,s.tension-15)
		if a.topic=="relief":
			for c in w.counties:
				if Rites.faith_of(c.rite)=="christian":
					c.mood=minf(100,c.mood+6)
		else:
			for id in a.ids:
				if w.living.has(id):
					var q:Person=w.people[id]
					w.lifestyle.add_xp(q,"learning",80,w.today,events)
	rift(events)


func outreach(p:Person,id:String) -> Dictionary:
	if seat(p)=="" or not w.by_id.has(id) or Rites.faith_of(w.by_id[id].rite)!="christian" or s.funds<8 or w.today<s.outreach.get(id,0):
		return Regencies.result(false,"限主教和教皇，须有 8 教产，同地每年一次")
	s.funds-=8
	s.outreach[id]=w.today+YEAR
	var c:Dictionary=w.by_id[id]
	c.mood=minf(100,c.mood+15)
	c.prosper=minf(100,c.prosper+2)
	w.land.refresh(c)
	p.piety+=20
	w.ruler(c.holder).remember(p.id,"教区济贫",15,w.today+3*YEAR,true)
	return Regencies.result(true,c.name+"开设施济院")


func support(p:Person,q:Person) -> Dictionary:
	if not s.college.has(q.id) or not q.alive or p.faith()!="christian" or p.piety<25 or s.patron.has(p.id):
		return Regencies.result(false,"每次选举前只能支持一人，需 25 虔诚")
	s.patron[p.id]=q.id
	p.piety-=25
	return Regencies.result(true,"已支持"+q.name)


func score(q:Person) -> int:
	return q.skill("learning",w.today)*2+q.skill("diplomacy",w.today)+s.patron.values().count(q.id)*15


func monthly(events:Array) -> void:
	if s.sees.is_empty():
		return
	resolve(events)
	var year:int=GameDate.from_day(w.today)[0]
	if s.year!=year:
		s.year=year
		s.funds=mini(150,s.funds+12)
		if year==1054 and w.rules.timeline=="historical":
			s.tension=mini(100,s.tension+25)
			report("两地使团争论礼仪，分歧加深",events)
			rift(events)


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
