extends RefCounted
## 每月核对治所、战事与贡期。迟到的月结只记一次，不用跳年的日期追收旧账。
const YEAR:=GameDate.YEAR_DAYS
var w: World


func _init(world:World) -> void:
	w=world


func drop(client:Person,ev:Array) -> Dictionary:
	var g:=w.orient.sea
	if not g.able(client) or not g.pact(client.realm).get("breach",false):
		return Regencies.result(false,"须对方未履行保护承诺，才可提前离约")
	var doc:=g.pact(client.realm)
	g.state().pacts.erase(client.realm)
	g._record(doc,client.name+"停止进贡，余下停战期仍有效",ev)
	return Regencies.result(true,"已解除贡约")


func cancel(doc:Dictionary,ev:Array,why:String) -> void:
	var g:=w.orient.sea
	g.state().pacts.erase(doc.ra)
	g._record(doc,why+"，贡约终止",ev)


func settle(ev:Array,year:int) -> void:
	var g:=w.orient.sea
	var s:=g.state()
	for pair in s.seals.keys():
		if not g.active(s.seals[pair]):
			s.seals.erase(pair)
	for pair in s.markets.keys():
		var m:Dictionary=s.markets[pair]
		if not g.intact(m) or w.today>int(m.until):
			s.markets.erase(pair)
			continue
		var a:=g.sovereign(m.ra)
		var b:=g.sovereign(m.rb)
		if w.warfare.hostile(a.id,b.id):
			s.markets.erase(pair)
			g._record(m,"双方交战，互市关闭",ev)
		elif int(m.year)<=year and GameDate.from_day(w.today)[1]==1:
			m.year=year+1
			if g.safe(m.origin) and g.safe(m.target) and not w.warfare.is_at_war(a.id) and not w.warfare.is_at_war(b.id) and int(m.paid)<4:
				a.gold+=5
				b.gold+=5
				m.paid+=1
				g._record(m,"%s与%s互市，双方各获 5 金币，已结算 %d 次"%[a.name,b.name,m.paid],ev)
	for doc in s.pacts.values():
		if not g.active(doc):
			cancel(doc,ev,"约期已满" if g.intact(doc) else "原定治所易主")
			continue
		var client:=g.sovereign(doc.ra)
		var lord:=g.sovereign(doc.rb)
		if w.warfare.hostile(client.id,lord.id):
			cancel(doc,ev,"双方开战")
			continue
		if doc.breach or doc.paid>=5 or w.today<int(doc.next):
			continue
		if client.gold<g.DUES:
			if not doc.has("grace"):
				doc.grace=w.today+90
				g._record(doc,client.name+"缺少贡金，宽限九十天",ev)
			elif w.today>=int(doc.grace):
				cancel(doc,ev,"宽限期满仍未付清")
			continue
		doc.erase("grace")
		doc.next+=YEAR
		doc.paid+=1
		client.gold-=g.DUES
		lord.gold+=g.DUES
		g._record(doc,"%s已向%s纳贡 %d 期，合计 %d 金币"%[client.name,lord.name,doc.paid,doc.paid*g.DUES],ev)


func monthly(ev:Array) -> void:
	var g:=w.orient.sea
	var s:=g.state()
	var date:=GameDate.from_day(w.today)
	var month:=int(date[0])*12+int(date[1])
	g.daily(ev)
	if month==s.month:
		return
	s.month=month
	settle(ev,date[0])
	for id in s.asked.keys():
		if w.warfare.war_by_id(int(id)).is_empty():
			s.asked.erase(id)
	for pair in s.next.keys():
		if int(s.next[pair])<=w.today:
			s.next.erase(pair)
	for r in s.pacts.keys():
		var doc:Dictionary=s.pacts[r]
		var client:=g.sovereign(r)
		if not g.able(client) or client.id==w.player:
			continue
		if doc.breach:
			if not s.letters.values().any(func(m): return m.kind in g.CONTRACT and m.client==r) and not seek(client,ev):
				drop(client,ev)
			continue
		var war:=g.defending(client,g.sovereign(doc.patron).id)
		if not war.is_empty() and not s.asked.has(str(int(war.id))):
			g.send(client,doc.target,"aid",ev,doc.origin,war.id)
	# 本地势力有发动外交的机会，不依赖年表。每年轮到不同治所。
	if int(date[1])!=4:
		return
	var origin: String=g.SOUTH[int(date[0])%g.SOUTH.size()]
	var p:=g.sovereign(g.holder(origin))
	if not g.able(p) or p.id==w.player or p.gold<18:
		return
	if g.pact(p.realm).is_empty() and (w.warfare.is_at_war(p.id) or w.counties_of(p.realm).size()<8) and seek(p,ev):
		return
	# 派使前权衡本方需求和对方态度，抵达时仍以当日局势为准。
	var best:={}
	var highest:=-1000.0
	for at in g.targets(p):
		var q:=g.sovereign(g.holder(at))
		if not g.able(q) or p.opinion_of(q).total < -40:
			continue
		var kinds:=["market" if g.holder("harihara")==p.realm else "visit","seal","invite","gift"]
		for kind in kinds:
			if g.problem(p,at,kind)!="":
				continue
			var welcome:=g.outlook(p,at,kind)
			if welcome < -10:
				continue
			var benefit:int={"visit":10,"market":10,"seal":8,"invite":16,"gift":2}[kind]
			var value:=float(benefit+welcome)+float(p.opinion_of(q).total)/3.0
			if value>highest:
				highest=value
				best={"at":at,"kind":kind}
	if not best.is_empty():
		g.send(p,best.at,best.kind,ev)


func seek(p:Person,ev:Array) -> bool:
	var g:=w.orient.sea
	var best:=""
	var score:=-1000.0
	for at in g.PATRONS:
		if g.problem(p,at,"seek")!="":
			continue
		var q:=g.sovereign(g.holder(at))
		var welcome:=g.outlook(p,at,"seek")
		if welcome < -10 and not w.warfare.is_at_war(p.id):
			continue
		var value:=minf(35.0,w.warfare.strength(q)/100.0)+float(p.opinion_of(q).total)+welcome-g.path_days(g.seat(p.realm),at)*0.3
		if value>score:
			score=value
			best=at
	return best!="" and g.send(p,best,"seek",ev).ok
