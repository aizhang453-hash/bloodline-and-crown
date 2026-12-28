class_name Crowning
extends RefCounted
var w:World
const YEAR:=GameDate.YEAR_DAYS
const OATHS:={"peace":["守土","三年后仍保有立誓时的所有领地，且无敌军占据"],"fields":["丰年","三年内让典礼所在郡的繁荣增加 5，或达到百点"],"mercy":["仁政","三年后所有领地民心均不低于 45，且国库不欠债"]}
var s:={"rites":{},"invitations":{},"guests":{},"seen":{},"records":[]}


func _init(world:World) -> void:
	w=world


func ceremony(p:Person) -> Dictionary:
	return s.rites.get(p.id,{})


func eligible(p:Person) -> bool:
	return p.alive and p.realm!="" and p.adult(w.today) and ceremony(p).is_empty() and p.prisoner_of=="" and not w.warfare.is_at_war(p.id) and p.journey.is_empty() and w.activities.current(p).is_empty()


func invite(p:Person,guest:Person) -> Dictionary:
	if not eligible(p) or guest==p or not guest.alive or not guest.adult(w.today) or guest.prisoner_of!="" or not guests(p).has(guest):
		return Regencies.result(false,"这位宾客无法赴会")
	if not s.invitations.has(p.id):
		s.invitations[p.id]=[]
	var list:Array=s.invitations[p.id]
	if list.has(guest.id):
		list.erase(guest.id)
		return Regencies.result(true,"已收回请帖")
	if list.size()>=6:
		return Regencies.result(false,"最多六位见证人")
	list.append(guest.id)
	return Regencies.result(true,"请帖已送出")


func guests(p:Person) -> Array:
	var people:=[]
	if p.realm=="":
		return people
	for q:Person in w.vassals_of(p)+w.regency.council(p)+w.household.at_court(p)+w.children_of(p):
		if q!=p and q.alive and q.adult(w.today) and q.prisoner_of=="" and not people.has(q):
			people.append(q)
	for id in w.realms:
		var q:=w.ruler(id)
		if q!=p and q.adult(w.today) and q.prisoner_of=="" and not people.has(q) and w.warfare.days_between(w.activities.home(p),w.activities.home(q))<=40:
			people.append(q)
	return people


func start(p:Person,oath:String,grand:bool) -> Dictionary:
	var cost:=35 if grand else 12
	if not eligible(p) or not OATHS.has(oath) or p.gold<cost:
		return Regencies.result(false,"须成年、太平、在家且备足金币，每人一次")
	var at:String=w.realms[p.realm].capital
	if not w.by_id.has(at) or w.by_id[at].occupier!="":
		return Regencies.result(false,"首府失守")
	var ids:Array=s.invitations.get(p.id,[]).duplicate()
	var holder:=w.ruler(p.realm)
	if holder!=p:
		return Regencies.result(false,"须为当权者")
	p.gold-=cost
	s.rites[p.id]={"state":"prepare","kind":oath,"place":at,"realm":p.realm,"grand":grand,"day":w.today+60,"attend":ids,"cost":cost,"host":p.id,"help":false}
	s.invitations.erase(p.id)
	return Regencies.result(true,"两个月后举行典礼")


func decide(q:Person,p:Person,side:int) -> Dictionary:
	var d:=ceremony(p)
	if d.get("state","")!="prepare" or w.today>=d.day or not d.attend.has(q.id) or s.guests.has(p.id+"|"+q.id) or side not in [0,1] or not q.alive or q.prisoner_of!="":
		return Regencies.result(false,"没有可答复的请帖")
	s.guests[p.id+"|"+q.id]=side
	return Regencies.result(true,"已向使者答复")


func contribute(p:Person) -> Dictionary:
	var d:=ceremony(p)
	if d.get("state","")!="pledged" or d.help or p.gold<15 or p.realm!=d.realm or not p.alive:
		return Regencies.result(false,"每次誓约只能开仓一次，需 15 金币")
	p.gold-=15
	d.help=true
	for c in w.counties_of(p.realm):
		c.mood=minf(100,c.mood+10)
		if c.id==d.place:
			c.prosper=minf(100,c.prosper+3)
			w.land.refresh(c)
	return Regencies.result(true,"各郡民心 +10，典礼所在郡繁荣 +3")


func fulfilled(d:Dictionary) -> bool:
	var lands:=w.counties_of(d.realm)
	var at:Dictionary=w.by_id[d.place]
	match d.kind:
		"peace":
			return d.lands.all(func(id:String)->bool:return w.by_id[id].holder==d.realm and w.by_id[id].occupier=="")
		"fields":
			return at.holder==d.realm and at.prosper>=minf(100,d.base+5)
		"mercy":
			return w.ruler(d.realm).gold>=0 and lands.all(func(c:Dictionary)->bool:return c.mood>=45)
	return false


func describe(p:Person,d:Dictionary,text:String,events:Array) -> void:
	var msg:=p.name+"    "+text
	s.records.push_front(GameDate.text(w.today)+"    "+msg)
	s.records.resize(mini(40,s.records.size()))
	if w.player==p.id or d.attend.has(w.player):
		events.append({"type":"ward_news","person":w.player,"text":msg})


func update(p:Person,d:Dictionary,events:Array) -> void:
	var c:Dictionary=w.by_id[d.place]
	if not p.alive or p.realm!=d.realm or (d.state=="prepare" and (c.holder!=p.realm or c.occupier!="" or p.prisoner_of!="" or w.warfare.is_at_war(p.id) or not p.journey.is_empty())):
		if d.state=="prepare":
			p.gold+=floori(d.cost/2.0)
			s.rites.erase(p.id)
			describe(p,d,"典礼中断，收回一半费用",events)
		else:
			d.state="ended"
			describe(p,d,"誓约随统治终结",events)
		return
	if w.today<d.day:
		return
	if d.state=="prepare":
		var n:=0
		for id in d.attend:
			var q:Person=w.living.get(id)
			if q==null or q.prisoner_of!="" or not q.journey.is_empty() or w.warfare.is_at_war(q.id):
				continue
			var pick:int=s.guests.get(p.id+"|"+id,0 if q.opinion_of(p).total>=-20 else 1)
			if id==w.player and not s.guests.has(p.id+"|"+id):
				continue
			if pick==0:
				q.remember(p.id,"亲见加冕",15,w.today+5*YEAR,true)
				p.remember(q.id,"前来见证",15,w.today+5*YEAR,true)
				q.prestige+=10
				n+=1
		d.count=n
		d.state="pledged"
		d.day=w.today+3*YEAR
		d.lands=w.counties_of(p.realm).map(func(t:Dictionary)->String:return t.id)
		d.base=c.prosper
		p.prestige+=(80 if d.grand else 35)+5*n
		p.fresh=maxf(0,p.fresh-(20 if d.grand else 10))
		describe(p,d,"加冕，%d 人见证「%s」"%[n,OATHS[d.kind][0]],events)
	else:
		var ok:=fulfilled(d)
		d.state="kept" if ok else "broken"
		p.prestige+=80 if ok else -60
		for q:Person in w.vassals_of(p):
			q.remember(p.id,"信守誓言" if ok else "违背誓言",20 if ok else -20,w.today+5*YEAR,true)
		describe(p,d,"践行誓约，威望 +80" if ok else "誓约未成，威望 -60",events)


func daily(events:Array) -> void:
	for id in s.rites.keys():
		var d:Dictionary=s.rites[id]
		if d.state in ["prepare","pledged"]:
			update(w.people[id],d,events)


func monthly(events:Array) -> void:
	if w.me()==null or w.me().realm!="" or w.me().liege_realm=="" or not w.realms.has(w.me().liege_realm):
		return
	var p:=w.ruler(w.me().liege_realm)
	if not s.seen.has(p.id) and p.gold>=40 and eligible(p) and invite(p,w.me()).ok and start(p,"peace",false).ok:
		s.seen[p.id]=true
		events.append({"type":"ward_news","person":w.player,"text":p.name+"邀请你出席加冕礼，可到加冕页答复"})
