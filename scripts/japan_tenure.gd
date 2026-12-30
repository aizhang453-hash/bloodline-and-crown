extends RefCounted
## 国司仍占用原任所。赴任、处置、考课按这一任的编号登记。
const YEAR:=GameDate.YEAR_DAYS
const TITLES:=["春耕的水次","坊市的税簿","驿路的护送","仓廪的亏空"]
const SCENES:=["上游新垦田截走了水。下游三村捧着旧图来求重分水次。","市吏想把过路商旅也计入常住户，多收的一份税可以不入公账。","山路上的驮队连日遇劫，沿途庄主想派自家的武士巡守。","仓中存粮少了两车。仓吏愿出一笔钱，请你在旧账上盖印。"]
const ACTS:={"work":"出资修渠","hearing":"听取两村证词","regular":"照册征税","light":"灾户缓缴","guard":"派兵护送","villages":"沿途联保","check":"核对仓单","graft":"私收余钱"}
const CHOICES:=[["work","hearing"],["regular","light","graft"],["guard","villages"],["check","graft"]]
var w:World


func _init(world:World) -> void:
	w=world


func start(q:Person,at:String,since:int,arrived:=false) -> void:
	var j:=w.orient.jp
	var seat:Dictionary=w.service.s.seats[at]
	j.d.serial+=1
	var origin:=w.activities.home(q)
	if not j.province(origin):
		origin="heian"
	var days:=clampi(12+int(w.by_id[origin].seat.distance_to(w.by_id[at].seat)/3.0),12,100)
	if origin==at:
		days=0
	var eta:=since if arrived else since+days
	j.d.terms[q.id]={"id":j.d.serial,"who":q.id,"at":at,"from":origin,"start":since,"until":seat.until,
		"arrive":eta,"next":eta,"score":0,"support":0,"cases":0,"tax":0,"graft":0,"loot":0,"paid":0,
		"done":"","audited":false,"year":0}
	j.kin.career(q)


func recover() -> void:
	var j:=w.orient.jp
	for uid in j.s.office:
		if j.d.terms.has(uid) or not w.living.has(uid):
			continue
		var at:String=j.s.office[uid]
		if w.service.s.seats.get(at,{}).get("who","")==uid and j.province(at):
			start(w.living[uid],at,w.today,true)


func valid(t:Dictionary) -> bool:
	if t.is_empty():
		return false
	var j:=w.orient.jp
	var seat:Dictionary=w.service.s.seats.get(t.at,{})
	var q:Person=w.living.get(t.who)
	return j.throne()!=null and j.province(t.at) and seat.get("who","")==t.who and j.s.office.get(t.who,"")==t.at and seat.get("until",0)==t.until and j.able(q) and q.realm==""


func stationed(q:Person) -> String:
	var t:Dictionary=w.orient.jp.d.get("terms",{}).get(q.id,{})
	return t.at if not t.is_empty() and t.arrive<=w.today and t.until>w.today and valid(t) else ""


func control(p:Person,q:Person) -> bool:
	var j:=w.orient.jp
	return j.able(p) and q!=null and (p==q or (p.house==q.house and j.houses.head(p.house)==p))


func scenario(t:Dictionary) -> int:
	return int(t.cases)%TITLES.size()


func reason(p:Person,t:Dictionary,key:String) -> String:
	var j:=w.orient.jp
	if not valid(t) or w.today>=t.until or not control(p,w.living.get(t.who)):
		return "任期或主事人已变"
	if w.today<t.arrive:
		return GameDate.text(t.arrive)+"到任"
	if not j.secure(t.at):
		return "当地战事未平"
	if not w.living[t.who].journey.is_empty() or w.east.travelling(w.living[t.who]):
		return "国司正在外出"
	if t.next>w.today:
		return GameDate.text(t.next)+"再议地方事务"
	if key not in CHOICES[scenario(t)]:
		return "这份公文已结"
	if key in ["work","guard"] and p.gold<5:
		return "须备 5 金币"
	return ""


func decide(p:Person,uid:String,term:int,turn:int,key:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var t:Dictionary=j.d.terms.get(uid,{})
	if t.get("id",-1)!=term or t.cases!=turn:
		return j.result(false,"任期或公文已变")
	var why:=reason(p,t,key)
	if why!="":
		return j.result(false,why)
	var q:Person=w.living[uid]
	var c:Dictionary=w.by_id[t.at]
	var points:=2
	var trust:=1
	var income:=0
	var mood:=0
	var order:=0
	match key:
		"work":
			p.gold-=5
			c.prosper=mini(100,int(c.prosper)+5)
			mood=6
			trust=3
			points=3
		"hearing":
			mood=3
			order=3
			points=2 if q.skill("diplomacy",w.today)>=7 else 1
		"regular":
			income=6
			mood=-2
			points=3
		"light":
			income=2
			mood=8
			trust=4
		"guard":
			p.gold-=5
			order=10
			points=3
			j.houses.record(q).arms+=1
		"villages":
			mood=4
			order=4
			trust=3
		"check":
			income=4
			points=3
			order=4
		"graft":
			trust=-4
			mood=-8
			points=-4
			t.graft+=1
			t.loot+=9
			q.gold+=9
			j.change(-2,4)
	c.mood=clampf(c.mood+mood,-100,100)
	c.control=clampf(c.control+order,0,100)
	w.land.refresh(c)
	j.throne().gold+=income
	t.tax+=income
	t.score+=points
	t.support+=trust
	t.cases+=1
	t.next=w.today+160
	t.done=ACTS[key]
	if points>0:
		q.prestige+=4
		w.service.s.merit[uid]=int(w.service.s.merit.get(uid,0))+points
	j.note(q.name+"在"+c.name+ACTS[key]+"，考绩 %d"%t.score,ev,q.house)
	if t.graft>=2:
		end(t,"dismiss",ev)
		return j.result(true,"再犯被查明，朝廷追缴私款并罢官")
	return j.result(true,"考绩 %+d，地方支持 %+d，入库 %d 金币"%[points,trust,income])


func audit(p:Person,uid:String,term:int,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var t:Dictionary=j.d.terms.get(uid,{})
	if not valid(t) or t.id!=term or p not in [j.throne(),j.premier()] or not j.able(p) or p==w.living[uid] or t.audited or t.cases<2 or t.until<=w.today:
		return j.result(false,"须审查他人任内已办两项事务的账簿，每任一次")
	if p.gold<4:
		return j.result(false,"查账须花 4 金币")
	p.gold-=4
	t.audited=true
	if t.graft>0:
		end(t,"dismiss",ev)
		return j.result(true,"查出私收钱粮，追缴并罢官")
	t.score+=1
	return j.result(true,"账实相符，考绩加 1")


func lost(q:Person,ev:Array) -> void:
	var t:Dictionary=w.orient.jp.d.terms.get(q.id,{})
	if not t.is_empty():
		end(t,"lost",ev)


func end(t:Dictionary,kind:String,ev:Array) -> void:
	var j:=w.orient.jp
	var uid:String=t.who
	if j.d.terms.get(uid,{}).get("id",-1)!=t.id:
		return
	var q:Person=w.people[uid]
	var seat:Dictionary=w.service.s.seats.get(t.at,{})
	if seat.get("who","")==uid and seat.until==t.until:
		w.service.s.seats.erase(t.at)
	j.d.terms.erase(uid)
	j.s.office.erase(uid)
	var career:=j.kin.career(q)
	var outcome:="遭逐" if kind=="ousted" else "中止"
	if kind=="rebel":
		outcome="据守抗命"
	var resisted:=j.defiance.leaving(t,kind,ev)
	if kind=="dismiss" or (kind=="term" and t.graft>0):
		outcome="贪墨罢官"
		var fine:=minf(maxf(q.gold,0),float(t.loot))
		q.gold-=fine
		if j.throne()!=null:
			j.throne().gold+=fine
		career.bad+=1
		career.until=w.today+3*YEAR
		career.rank=maxi(0,career.rank-1)
		j.kin.change(q.house,-8)
		q.prestige-=35
		j.change(-2,5)
	elif resisted:
		outcome="任满拒交"
	elif kind=="term":
		if t.score>=7:
			outcome="上考升阶"
			career.good+=1
			career.rank=mini(6,career.rank+1)
			q.prestige+=24
			j.kin.change(q.house,5)
			j.houses.record(q).court+=2
		elif t.score>=3:
			outcome="称职"
			j.kin.change(q.house,2)
		else:
			outcome="下考"
			career.bad+=1
			career.rank=maxi(0,career.rank-1)
			j.kin.change(q.house,-3)
			career.until=w.today+YEAR
	career.last=w.by_id[t.at].name+"国司"+outcome
	j.d.log.push_front({"id":t.id,"who":uid,"at":t.at,"day":w.today,"outcome":outcome,"score":t.score,"tax":t.tax,"support":t.support})
	j.d.log.resize(mini(j.d.log.size(),36))
	j.note(q.name+"的"+career.last+"，任内入库 %d 金币"%t.tax,ev,q.house)


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	for id in j.d.terms.keys():
		var t:Dictionary=j.d.terms[id]
		if not valid(t):
			end(t,"lost",ev)
			continue
		var q:Person=w.living[id]
		if w.today>=t.until:
			end(t,"term",ev)
			continue
		if w.today<t.arrive or not j.secure(t.at):
			continue
		var seat:Dictionary=w.service.s.seats[t.at]
		if seat.next<=w.today:
			seat.next+=YEAR
			q.gold+=3
			t.paid+=3
			if t.score>=3:
				var bonus:=clampi(int(t.score)/3,1,5)
				j.throne().gold+=bonus
				t.tax+=bonus
		if t.next>w.today or control(w.me(),q):
			continue
		var choice:String=CHOICES[scenario(t)][0]
		if q.gold<5 and choice in ["work","guard"]:
			choice=CHOICES[scenario(t)][1]
		if "greedy" in q.traits and "graft" in CHOICES[scenario(t)] and not t.audited:
			choice="graft"
		decide(q,id,t.id,t.cases,choice,ev)
	if j.throne()!=null:
		j.kin.pupils(ev)
