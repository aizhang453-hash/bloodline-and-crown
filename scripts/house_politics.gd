class_name HousePolitics
extends RefCounted
## 宗亲只议曲直，不会改写宣称、继承结果或战争。房支的钱、地和职位仍取自原系统。
const YEAR:=GameDate.YEAR_DAYS
const AID:=20
const PERSONAL:=15
const ELDERS:=5
const STATES:={"settled":"有家业","landless":"未立业","lost":"家道中落","back":"重振家门","gone":"已绝嗣"}
var w: World
var s:={"disputes":{},"branches":{},"history":{},"quiet":{},"last":-1}


func _init(world:World) -> void:
	w=world


func _dyn(p:Person) -> String:
	return w.dynasties.dyn_of(p.house) if p!=null else ""


func _sorted(dict:Dictionary) -> Array:
	var ids:=dict.keys()
	ids.sort()
	return ids


func _record(d:String,day:int,line:String,events:Array,announce:=false) -> void:
	var book:Array=s.history.get_or_add(d,[])
	book.push_front({"day":day,"text":line})
	if book.size()>12:
		book.pop_back()
	if announce and d==_dyn(w.me()):
		events.append({"type":"house_news","text":line,"day":day})


func _available(p:Person,day:int) -> bool:
	return p!=null and p.alive and p.adult(day) and p.prisoner_of=="" and _dyn(p)!=""


func _busy(p:Person) -> bool:
	return w.lineage.get("challenges",{}).has(p.id)


## 只接受有共同父母或真实叔侄关系的两人。没有亲属记录的同姓人不会凭空结怨。
func _kin(a:Person,b:Person) -> bool:
	return w.relation(a,b) in ["哥哥","弟弟","姐姐","妹妹","叔伯","姑姑","舅舅","姨妈","侄子","侄女","外甥","外甥女"]


func _owner(key:String) -> Person:
	if key.begins_with("realm:") and w.realms.has(key.substr(6)):
		return w.ruler(key.substr(6))
	if key.begins_with("county:") and w.by_id.has(key.substr(7)):
		return w.living.get(w.by_id[key.substr(7)].lord)
	return null


func _reason(a:Person,b:Person,kind:String,day:int) -> String:
	if a==b or not _available(a,day) or not _available(b,day) or _dyn(a)!=_dyn(b):
		return ""
	if _busy(a) or _busy(b) or not _kin(a,b):
		return ""
	if kind=="rival":
		return "两人结了仇" if a.rivals.has(b.id) or b.rivals.has(a.id) else ""
	if kind=="disinherit":
		if a.has_trait(Dynasties.OUT):
			for m in a.memories:
				if m.who==b.id and m.text=="剥夺了我的继承权" and int(m.until)>day:
					return "%s剥夺了%s的继承权"%[b.name,a.name]
		return ""
	if not a.claims.has(kind) or not a.can_inherit() or _owner(kind)!=b:
		return ""
	var place:=w.realm_name(kind.substr(6)) if kind.begins_with("realm:") else String(w.by_id[kind.substr(7)].name)
	return "%s对%s有宣称"%[a.name,place]


func _proposal(a:Person,b:Person,kind:String,day:int) -> Dictionary:
	var why:=_reason(a,b,kind,day)
	if why=="":
		return {}
	return {"a":a.id,"b":b.id,"kind":kind,"why":why,"start":day,"next":day+60,"voices":{}}


func proposal(p:Person,day:int) -> Dictionary:
	var d:=_dyn(p)
	if Dynasties.off or not _available(p,day) or _busy(p) or s.disputes.has(d) or day<int(s.quiet.get(d,0)):
		return {}
	if p.has_trait(Dynasties.OUT):
		for m in p.memories:
			if m.text=="剥夺了我的继承权":
				var challenge:=_proposal(p,w.living.get(m.who),"disinherit",day)
				if not challenge.is_empty():
					return challenge
	for title in p.claims:
		var b:=_owner(title)
		if b==null or b==p or _dyn(b)!=d:
			continue
		if p.id!=w.player and (p.friends.has(b.id) or (not p.has_trait("ambitious") and p.opinion_of(b).total>-15)):
			continue
		var challenge:=_proposal(p,b,title,day)
		if not challenge.is_empty():
			return challenge
	for id in p.rivals:
		var challenge:=_proposal(p,w.living.get(id),"rival",day)
		if not challenge.is_empty():
			return challenge
	return {}


func _start(d:String,c:Dictionary,events:Array) -> void:
	s.disputes[d]=c
	_record(d,c.start,"%s与%s请宗亲评理，%s"%[w.people[c.a].name,w.people[c.b].name,c.why],events,true)


func _player(p:Person) -> bool:
	return not Dynasties.off and p==w.me() and _available(p,w.today)


func petition(p:Person,c:Dictionary,events:Array) -> Dictionary:
	var current:=proposal(p,w.today)
	if not _player(p) or current.is_empty() or current.b!=c.get("b") or current.kind!=c.get("kind"):
		return Regencies.result(false,"这桩争执已不能提出")
	_start(_dyn(p),current,events)
	return Regencies.result(true,"已请宗亲评理")


func _valid(d:String,c:Dictionary,day:int) -> bool:
	var a:Person=w.living.get(c.a)
	return _dyn(a)==d and _reason(a,w.living.get(c.b),c.kind,day)!=""


func _voter(q:Person,c:Dictionary,d:String,day:int) -> bool:
	return _available(q,day) and _dyn(q)==d and q.id not in [c.a,c.b,w.player] and not _busy(q)


func elder(c:Dictionary,day:int) -> Person:
	var d:=_dyn(w.people[c.a])
	var best:Person
	for q:Person in w.dynasties.members(d):
		if not _voter(q,c,d,day) or c.voices.has(q.id) or q.age(day)<45:
			continue
		if q.rivals.has(c.a) or q.rivals.has(c.b):
			continue
		if best==null or q.birth_day<best.birth_day or (q.birth_day==best.birth_day and q.id<best.id):
			best=q
	return best


func _affinity(q:Person,target:Person,day:int) -> int:
	var score:=int(q.opinion_of(target).total)+target.skill("diplomacy",day)
	if q.house==target.house:
		score+=6
	if w.legal_child(target,q) or w.legal_child(q,target):
		score+=12
	return score


## 每两个月争取一位亲友。留下最年长的中立族老，玩家自己表态。
func _rally(d:String,c:Dictionary,day:int,events:Array) -> void:
	var a:Person=w.people[c.a]
	var b:Person=w.people[c.b]
	var arbiter:=elder(c,day)
	var voice:Person
	var weight:=0
	for q:Person in w.dynasties.members(d):
		if q==arbiter or not _voter(q,c,d,day) or c.voices.has(q.id):
			continue
		var lean:=_affinity(q,a,day)-_affinity(q,b,day)
		if lean==0:
			continue
		if absi(lean)>absi(weight) or (absi(lean)==absi(weight) and q.id<voice.id):
			voice=q
			weight=lean
	c.next=day+60
	if voice!=null:
		var side:=a if weight>0 else b
		c.voices[voice.id]=side.id
		_record(d,day,"%s说服了%s为自己说话"%[side.name,voice.name],events)


func votes(c:Dictionary,day:int) -> Array:
	var d:=_dyn(w.people[c.a])
	var tally:=[0,0]
	for id in c.voices:
		if _voter(w.living.get(id),c,d,day):
			tally[0 if c.voices[id]==c.a else 1]+=1
	return tally


func _close(d:String,day:int,line:String,events:Array) -> void:
	s.disputes.erase(d)
	s.quiet[d]=day+3*YEAR
	_record(d,day,line,events,true)


func _mend(d:String,c:Dictionary,broker:Person,day:int,events:Array) -> void:
	var a:Person=w.people[c.a]
	var b:Person=w.people[c.b]
	for x in [a,b]:
		var other:Person=b if x==a else a
		x.remember(other.id,"听从宗亲劝解",20,day+5*YEAR,true)
		if broker!=x and broker!=other:
			x.remember(broker.id,"替族人解围",10,day+5*YEAR,true)
	w.dynasties.good(a,b,"宗亲劝和",true)
	_close(d,day,"%s劝和，%s和%s彼此好感加20，持续五年"%[broker.name,a.name,b.name],events)


func _judge(d:String,c:Dictionary,day:int,events:Array,backed:Person=null) -> void:
	var a:Person=w.people[c.a]
	var b:Person=w.people[c.b]
	var tally:=votes(c,day)
	if backed!=null:
		tally[0 if backed==a else 1]+=2
	for x in [a,b]:
		var other:Person=b if x==a else a
		if backed!=null and w.me()!=a and w.me()!=b:
			x.remember(w.player,"在宗亲面前为我说话" if backed==x else "偏帮我的对手",15 if backed==x else -15,day+5*YEAR,true)
		x.remember(other.id,"争执伤了和气",-10,day+5*YEAR,true)
	for id in c.voices:
		if _voter(w.living.get(id),c,d,day):
			w.people[c.voices[id]].remember(id,"在族会上支持我",10,day+5*YEAR,true)
	w.dynasties.bad(a,b,"宗亲分成两派",false)
	var result:="%s与%s票数相同，彼此好感减10"%[a.name,b.name]
	if tally[0]!=tally[1]:
		var winner:=a if tally[0]>tally[1] else b
		var loser:=b if winner==a else a
		winner.prestige+=10
		loser.prestige-=10
		result="%s以%d票对%d票获胜，威望加10，%s减10"%[winner.name,maxi(tally[0],tally[1]),mini(tally[0],tally[1]),loser.name]
	_close(d,day,result,events)


func problem(p:Person,c:Dictionary,choice:String) -> String:
	if not _player(p):
		return "需本人已成年且行动自由"
	var d:=_dyn(p)
	var live:Dictionary=s.disputes.get(d,{})
	if live.is_empty() or c.get("start")!=live.start or c.get("a")!=live.a or c.get("b")!=live.b or not _valid(d,live,w.today):
		return "这桩争执已不成立"
	if w.today>=int(live.start)+YEAR:
		return "评议期限已过"
	if choice=="elder" and elder(live,w.today)==null:
		return "需要一位满45岁、尚未站队的族老"
	if choice not in ["a","b","elder","mend"]:
		return "无此选项"
	var price:=ELDERS if choice=="elder" else (PERSONAL if choice=="mend" else 0)
	return "需要%d威望"%price if price>0 and p.prestige<price else ""


func respond(p:Person,c:Dictionary,choice:String,events:Array) -> Dictionary:
	var why:=problem(p,c,choice)
	if why!="":
		return Regencies.result(false,why)
	var d:=_dyn(p)
	var live:Dictionary=s.disputes[d]
	if choice in ["a","b"]:
		_judge(d,live,w.today,events,w.people[live[choice]])
	else:
		var broker:=p if choice=="mend" else elder(live,w.today)
		p.prestige-=PERSONAL if choice=="mend" else ELDERS
		_mend(d,live,broker,w.today,events)
	return Regencies.result(true,s.history[d][0].text)


## 无地不等于衰落。任官、经商、保有祖业都能支撑一房。
func condition(h:String,day:int) -> Dictionary:
	var old:Dictionary=s.branches.get(h,{})
	var members:=w.house_members(h)
	var manor:=int(w.service.s.houses.get(h,0))
	var base:="庄园%d级"%manor if manor>0 else ""
	var status:="settled"
	if members.is_empty():
		status="gone"
	else:
		for q:Person in members:
			if w.is_landed(q):
				base="有领地"
				break
			if base=="" and w.service.post(q)!="":
				base="在任官职"
			if base=="" and not w.merchants.shop(q).is_empty():
				base="经营商号"
		if base=="":
			status="lost" if old.get("state","") in ["lost","settled","back"] else "landless"
		elif old.get("state","")=="lost" or (old.get("state","")=="back" and day<int(old.since)+5*YEAR):
			status="back"
	var since:=int(old.since) if old.get("state","")==status else day
	return {"state":status,"since":since,"base":base,"size":members.size(),"level":manor}


func _track(h:String,day:int,events:Array) -> void:
	var d:=w.dynasties.dyn_of(h)
	if d=="":
		return
	var prev:Dictionary=s.branches.get(h,{})
	if prev.get("state")=="gone" and w.house_members(h).is_empty():
		return
	var info:=condition(h,day)
	if prev.get("state")==info.state:
		return
	s.branches[h]={"state":info.state,"since":day}
	if prev.is_empty():
		# 旧档第一次看见的家族只登记现况。
		return
	var name:=w.house_name(h)
	var head:=w.dynasties.house_head(h)
	match info.state:
		"gone":
			_record(d,day,name+"已无在世族人",events,true)
		"lost":
			if head!=null:
				head.add_stress(10)
			_record(d,day,name+"失去最后一份家业"+("，家长压力增加" if head!=null else ""),events,true)
		"back":
			if head!=null:
				head.add_stress(-10)
			_record(d,day,"%s重振家门，%s"%[name,info.base],events,true)


func aid_problem(p:Person,h:String) -> String:
	if not _player(p) or _dyn(p)!=w.dynasties.dyn_of(h):
		return "只能由成年的本族人出资"
	var info:=condition(h,w.today)
	if info.state!="lost":
		return "仅能资助失去家业且仍有族人的房支"
	return "需要%d金币"%AID if p.gold<AID else ""


func aid(p:Person,h:String,events:Array) -> Dictionary:
	var why:=aid_problem(p,h)
	if why!="":
		return Regencies.result(false,why)
	_track(h,w.today,events)
	# 直接支付首级庄园的造价，不向家长转钱再扣款。
	p.gold-=AID
	w.service.s.houses[h]=1
	var head:=w.dynasties.house_head(h)
	if head!=null and head!=p:
		head.remember(p.id,"出资重建庄园",25,w.today+10*YEAR,true)
		w.dynasties.good(p,head,"出资扶持家业",true)
	var line:="%s出资%d金币，在%s建起庄园"%[p.name,AID,w.house_name(h)]
	_record(_dyn(p),w.today,line,events)
	_track(h,w.today,events)
	return Regencies.result(true,line)


func branch_problem(p:Person) -> String:
	if not _player(p):
		return "需本人已成年且行动自由"
	if _busy(p):
		return "请先处理继位争议"
	return w.dynasties.branch_problem(p)


func branch(p:Person,old:String,events:Array) -> Dictionary:
	var why:=branch_problem(p)
	if why!="" or p.house!=old:
		return Regencies.result(false,why if why!="" else "所属家族已经改变")
	var result:=w.dynasties.branch(p,w.today,events)
	if result.ok:
		_track(p.house,w.today,events)
		_track(old,w.today,events)
		_record(_dyn(p),w.today,"%s从%s另立%s"%[p.name,w.house_name(old),w.house_name(p.house)],events)
		return Regencies.result(true,"已另立"+w.house_name(p.house))
	return result


func _review(d:String,day:int,events:Array) -> void:
	var c:Dictionary=s.disputes[d]
	if not _valid(d,c,day):
		_close(d,day,"评议条件有变，宗亲散会",events)
		return
	if day>=int(c.start)+YEAR:
		var senior:=elder(c,day)
		if senior!=null and (senior.has_trait("forgiving") or senior.skill("diplomacy",day)>=11):
			_mend(d,c,senior,day,events)
		else:
			_judge(d,c,day,events)
	elif day>=int(c.next):
		_rally(d,c,day,events)


func monthly(day:int,events:Array) -> void:
	if Dynasties.off:
		return
	var date:=GameDate.from_day(day)
	var month:=int(date[0])*12+int(date[1])
	if month<=int(s.last):
		return
	var first:=int(s.last)<0
	s.last=month
	for d in _sorted(s.disputes):
		_review(d,day,events)
	for d in _sorted(s.quiet):
		if int(s.quiet[d])<=day:
			s.quiet.erase(d)
	# 王朝系统先处理自立门户。沿用其结果，不再另建一次。
	for ev in events.duplicate():
		if ev.get("type")=="branch" and w.houses.has(ev.house) and not s.branches.has(ev.house):
			var d:=w.dynasties.dyn_of(ev.house)
			_record(d,day,"%s从%s另立%s"%[w.people[ev.person].name,w.house_name(ev.from),w.house_name(ev.house)],events)
			_track(ev.house,day,events)
	var own:=_dyn(w.me())
	var lineages:=_sorted(w.dynasties.all)
	if own!="" and not w.dynasties.all.has(own):
		lineages.append(own)
	for d in lineages:
		# 玩家本族每月查看。其他王朝分季轮查，绝嗣后不留人物副本。
		if not first and d!=own and absi(hash(d))%3!=month%3:
			continue
		for h in w.dynasties.houses_of(d):
			_track(h,day,events)
		if s.disputes.has(d) or s.quiet.has(d):
			continue
		var chosen:={}
		for q:Person in w.dynasties.members(d):
			if q.id==w.player or (q.claims.is_empty() and q.rivals.is_empty() and not q.has_trait(Dynasties.OUT)):
				continue
			if not chosen.is_empty() and q.id>=chosen.a:
				continue
			var proposal_now:=proposal(q,day)
			if not proposal_now.is_empty():
				chosen=proposal_now
		if not chosen.is_empty():
			_start(d,chosen,events)


func on_death(p:Person,heir:Person) -> void:
	if Dynasties.off or s.disputes.is_empty():
		return
	var d:=_dyn(p)
	if not s.disputes.has(d):
		return
	var c:Dictionary=s.disputes[d]
	c.voices.erase(p.id)
	if p.id in [c.a,c.b]:
		var note:=p.name+"去世，宗亲散会"
		if heir!=null and heir.alive:
			note+="，"+heir.name+"不承继旧争"
		_close(d,maxi(w.today,p.death_day),note,[])



## 平时也可联络手足与叔侄。好感会进入日后站队的计算，不保证对方支持。
func visit_problem(p:Person,q:Person) -> String:
	if not _player(p) or not _available(q,w.today) or _dyn(p)!=_dyn(q) or not _kin(p,q):
		return "双方须是成年且行动自由的手足或叔侄"
	var next:=int(p.decision_used.get("kin_visit",-3*YEAR))+3*YEAR
	if w.today<next:
		return GameDate.text(next)+"后可再联络"
	if s.disputes.has(_dyn(p)):
		return "请先了结族议"
	return ""


func visit(p:Person,q:Person) -> Dictionary:
	var why:=visit_problem(p,q)
	if why!="":
		return Regencies.result(false,why)
	p.decision_used["kin_visit"]=w.today
	q.remember(p.id,"平日常来往",15,w.today+3*YEAR,true)
	var msg:="%s联络%s，后者好感加15，持续三年"%[p.name,q.name]
	_record(_dyn(p),w.today,msg,[])
	return Regencies.result(true,msg)
