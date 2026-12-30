class_name Crowning
extends RefCounted
var w:World
const YEAR:=GameDate.YEAR_DAYS
const OATHS:={"peace":["守土","三年后仍保有立誓时的所有领地，且无敌军占据"],"fields":["丰年","三年内让典礼所在郡的繁荣增加 5，或达到百点"],"mercy":["仁政","三年后所有领地民心均不低于 45，且国库不欠债"]}
const ATTEND := 0
const REFUSE := 1
const SUPPORT := 2
const DEMAND := 3
const STATUS := ["承诺出席","公开拒绝","公开支持","提出条件"]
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
	for id in ids.duplicate():
		if not w.living.has(id) or w.people[id].prisoner_of!="":
			ids.erase(id)
		s.guests.erase(p.id+"|"+id)
	p.gold-=cost
	s.rites[p.id]={"state":"prepare","kind":oath,"place":at,"realm":p.realm,"grand":grand,"day":w.today+60,"attend":ids,"cost":cost,"host":p.id,"help":false,"terms":{},"signed":{},"answers":{}}
	s.invitations.erase(p.id)
	return Regencies.result(true,"两个月后举行典礼")


func response(p: Person,q: Person) -> int:
	return int(s.guests.get(p.id+"|"+q.id,-1))


func reply_problem(q: Person,p: Person) -> String:
	var d:=ceremony(p)
	if d.get("state","")!="prepare" or w.today>=int(d.day) or not d.attend.has(q.id) or response(p,q)>=0:
		return "没有可答复的请帖"
	if not p.alive or p.realm!=d.realm or not q.alive or not q.adult(w.today) or q.prisoner_of!="":
		return "无法答复请帖"
	return ""


func backing_problem(q: Person,p: Person) -> String:
	if w.liege_of(q)==p and not w.factions.accords.bound_to(p,q):
		return w.factions.accords.common(p,q)
	return ""


func decide(q: Person,p: Person,side: int) -> Dictionary:
	var why := reply_problem(q,p)
	if why=="" and side==SUPPORT:
		why=backing_problem(q,p)
	if why!="" or side not in [ATTEND,REFUSE,SUPPORT]:
		return Regencies.result(false,why if why!="" else "没有这种答复")
	s.guests[p.id+"|"+q.id]=side
	return Regencies.result(true,STATUS[side])


func request(q: Person,p: Person,t: Dictionary,events: Array) -> Dictionary:
	var why := reply_problem(q,p)
	if why=="":
		why=w.factions.accords.problem(p,q,t)
	if why!="":
		return Regencies.result(false,why)
	var d := ceremony(p)
	d.get_or_add("terms",{})[q.id]=t.duplicate(true)
	s.guests[p.id+"|"+q.id]=DEMAND
	describe(p,d,q.name+"要求"+w.factions.accords.describe(t),events)
	return Regencies.result(true,"已向主君提出条件")


func resolve(p: Person,q: Person,t: Dictionary,yes: bool,events: Array) -> Dictionary:
	var d := ceremony(p)
	if d.get("state","")!="prepare" or w.today>=int(d.day) or response(p,q)!=DEMAND or not d.attend.has(q.id) or d.get("terms",{}).get(q.id,{})!=t:
		return Regencies.result(false,"请帖或条件已变")
	if not yes:
		s.guests[p.id+"|"+q.id]=REFUSE
		describe(p,d,"驳回%s的请求，对方拒绝出席" % q.name,events)
		return Regencies.result(true,"已拒绝条件")
	if p.realm!=d.realm or not p.journey.is_empty() or w.warfare.is_at_war(p.id) or w.by_id[d.place].occupier!="" or w.by_id[d.place].holder!=p.realm:
		return Regencies.result(false,"筹备已中断")
	var r := w.factions.accords._seal(p,q,t,"crown",events)
	if not r.ok:
		return r
	d.get_or_add("signed",{})[q.id]=true
	s.guests[p.id+"|"+q.id]=SUPPORT
	describe(p,d,q.name+"已签约，承诺公开支持",events)
	return r


## 使者第二天才回来。有人参与派系，先谈实惠。玩家未回信不视为同意。
func _replies(p: Person,d: Dictionary,events: Array) -> void:
	var ac:=w.factions.accords
	for id: String in d.attend:
		var q: Person = w.living.get(id)
		if q==null or q.prisoner_of!="":
			continue
		if response(p,q)<0 and q.id!=w.player:
			var liking := int(q.opinion_of(p).total)
			var member := not w.factions.faction_of(q.id).is_empty()
			if w.liege_of(q)==p and (member or liking<5) and liking>=-80 and ac.common(p,q)=="":
				var kinds := ["tax","seat","marry","land","gift"] if q.contract>=1 else ["seat","land","marry","gift"]
				for kind in kinds:
					var terms := ac.options(p,q,kind)
					if terms.is_empty():
						continue
					if request(q,p,terms[0],events).ok:
						break
			if response(p,q)<0:
				var side := REFUSE if member or liking < -20 else ATTEND
				if liking>=35 and not member and backing_problem(q,p)=="":
					side=SUPPORT
				decide(q,p,side)
		if response(p,q)==DEMAND:
			# 玩家在其他页面履行了同一条件，直接承认这份约定。
			var term: Dictionary = d.get("terms",{}).get(id,{})
			if ac.bound_to(p,q) and ac.s.active[id].term==term:
				s.guests[p.id+"|"+q.id]=SUPPORT
				d.get_or_add("signed",{})[q.id]=true
			elif p.id!=w.player:
				var need := 60 if d.grand or not w.factions.faction_of(q.id).is_empty() else 45
				resolve(p,q,term,ac.affordable(p,q,term,need),events)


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
	if w.player!=p.id and not d.attend.has(w.player):
		return
	var msg:=p.name+"    "+text
	s.records.push_front(GameDate.text(w.today)+"    "+msg)
	s.records.resize(mini(40,s.records.size()))
	events.append({"type":"ward_news","person":w.player,"text":msg})


func update(p:Person,d:Dictionary,events:Array) -> void:
	var c:Dictionary=w.by_id[d.place]
	if not p.alive or p.realm!=d.realm or (d.state=="prepare" and (c.holder!=p.realm or c.occupier!="" or p.prisoner_of!="" or w.warfare.is_at_war(p.id) or not p.journey.is_empty())):
		if d.state=="prepare":
			p.gold+=floori(d.cost/2.0)
			for id in d.attend:
				s.guests.erase(p.id+"|"+id)
			s.rites.erase(p.id)
			describe(p,d,"典礼中断，收回一半费用",events)
		else:
			d.state="ended"
			describe(p,d,"誓约随统治终结",events)
		return
	if d.state=="prepare" and w.today>int(d.day)-60 and w.today<int(d.day):
		_replies(p,d,events)
	if w.today<int(d.day):
		return
	if d.state=="prepare":
		var n:=0
		var supporters:=0
		var refusals:=0
		var outcomes: Dictionary=d.get_or_add("answers",{})
		for id in d.attend:
			var q:Person=w.living.get(id)
			var key: String=p.id+"|"+id
			if q==null or q.prisoner_of!="":
				outcomes[id]="缺席"
				continue
			var pick := int(s.guests.get(key,-1))
			if pick==-1 and id!=w.player:
				pick=ATTEND if q.opinion_of(p).total>=-20 else REFUSE
			if pick in [REFUSE,DEMAND]:
				refusals+=1
				outcomes[id]="公开拒绝" if pick==REFUSE else "未谈拢"
				p.remember(id,"拒绝见证",-10,w.today+3*YEAR,true)
				continue
			if pick<0 or not q.journey.is_empty() or w.warfare.is_at_war(q.id):
				outcomes[id]="缺席"
				continue
			if pick==SUPPORT:
				var ac := w.factions.accords
				if d.get("signed",{}).has(id) and (not ac.bound_to(p,q) or ac.broken(p,q,ac.s.active[id])):
					outcomes[id]="约定已失效"
					continue
				if w.liege_of(q)==p and not ac.support(p,q):
					outcomes[id]="未能兑现支持"
					continue
				supporters+=1
				q.prestige+=5
			outcomes[id]="公开支持" if pick==SUPPORT else "到场见证"
			q.remember(p.id,"亲见加冕",15,w.today+5*YEAR,true)
			p.remember(q.id,"前来见证",15,w.today+5*YEAR,true)
			q.prestige+=10
			n+=1
		d.count=n
		d.supporters=supporters
		d.refusals=refusals
		d.state="pledged"
		d.day=w.today+3*YEAR
		d.lands=w.counties_of(p.realm).map(func(t:Dictionary)->String:return t.id)
		d.base=c.prosper
		p.prestige+=(80 if d.grand else 35)+5*n+10*supporters-5*refusals
		p.fresh=maxf(0,p.fresh-(20 if d.grand else 10))
		describe(p,d,"加冕，%d 人到场，%d 人公开支持，%d 人拒绝"%[n,supporters,refusals],events)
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
	# 已故统治者的礼典留在纪事里，清掉已完成的日程和答复，避免逐日翻遍历代名册。
	for id in s.rites.keys():
		if not w.living.has(id) and s.rites[id].state not in ["prepare","pledged"]:
			for guest in s.rites[id].attend:
				s.guests.erase(id+"|"+guest)
			s.rites.erase(id)
			s.seen.erase(id)
	# 直属玩家封臣优先收到请帖，无论他是否参加派系，均由本人作答。
	var me:=w.me()
	if me!=null and me.realm=="" and me.liege_realm!="" and w.realms.has(me.liege_realm):
		var p:=w.ruler(me.liege_realm)
		if not s.seen.has(p.id) and p.gold>=40 and eligible(p) and invite(p,me).ok and start(p,"peace",false).ok:
			s.seen[p.id]=true
			events.append({"type":"ward_news","person":w.player,"text":p.name+"邀请你出席加冕礼，可到加冕页答复"})
	# 每月轮到一国，优先邀请本国有分量的封臣。避免在开局同时举行大量典礼。
	if w.today-w.start_day<YEAR or w.realm_order.is_empty() or w.factions.off:
		return
	var rid: String=w.realm_order[w._month_index(w.today)%w.realm_order.size()]
	if not w.realms.has(rid):
		return
	var king:=w.ruler(rid)
	if king.id==w.player or king.gold<60 or not eligible(king) or s.seen.has(king.id):
		return
	var guests_here:=w.council.powerful_vassals(king)
	if guests_here.is_empty() or guests_here.has(me):
		return
	var ids: Array=[]
	for v: Person in guests_here:
		if v.prisoner_of=="" and v.journey.is_empty():
			ids.append(v.id)
	if ids.is_empty():
		return
	s.invitations[king.id]=ids
	var oath: String=OATHS.keys()[w._month_index(w.today)%OATHS.size()]
	if start(king,oath,king.gold>=120).ok:
		s.seen[king.id]=true
