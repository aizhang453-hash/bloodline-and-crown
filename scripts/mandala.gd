extends RefCounted
## 贡使只代表两位发书人。互市、勘合和贡约则由签订的两国及约定的治所维系。
const YEAR:=GameDate.YEAR_DAYS
const SOUTH:=["harihara","west_lake","mekong_t","sambor_m","basak","sambor","wat_phu","taihe","shanchan","yongchang","dailuo"]
const SEATS:=["harihara","taihe","changan","dailuo","guangzhou","wenzhou","heian","seorabeol","sanggyeong","west_lake","mekong_t","sambor_m","basak","sambor","wat_phu","shanchan","yongchang"]
const PATRONS:=["harihara","taihe","changan"]
const TITLES:={"market":"商议互市","visit":"洽谈通商","gift":"献方物","seal":"颁发勘合","seek":"求取庇护","invite":"招请入贡","aid":"请求援助","peace":"调停战事"}
const SUBJECTS:={"market":"互市之议","visit":"通商之请","gift":"方物","seal":"勘合","seek":"庇护之请","invite":"进贡之邀","aid":"求援信","peace":"和议"}
const EXTERNAL:=["conquest","claim","de_jure","holy","vassalize","punitive"]
const CONTRACT:=["seek","invite"]
const RELIEF:=["aid","peace"]
const DUES:=3
const AID:=12
const REPLY:=90
const Calendar:=preload("res://scripts/mandala_calendar.gd")
var w:World
var calendar:Calendar


func _init(world:World) -> void:
	w=world
	calendar=Calendar.new(world)


func state() -> Dictionary:
	return w.orient.s.missions


func key(a:String,b:String) -> String:
	return a+"/"+b if a<b else b+"/"+a


func holder(at:String) -> String:
	return w.by_id[at].holder if w.by_id.has(at) else ""


func sovereign(rid:String) -> Person:
	return w.ruler(rid) if rid!="" and w.realms.has(rid) else null


func able(p:Person) -> bool:
	return p!=null and p.alive and sovereign(p.realm)==p and p.prisoner_of=="" and p.adult(w.today)


func seat(rid:String,places:=SEATS) -> String:
	for at in places:
		if holder(at)==rid:
			return at
	return ""


func targets(p:Person) -> Array:
	var out:=[]
	var seen:={}
	var south:=seat(p.realm) in SOUTH
	for at in SEATS:
		var rid:=holder(at)
		if rid=="" or rid==p.realm or seen.has(rid) or (not south and at not in SOUTH):
			continue
		seen[rid]=true
		out.append(at)
	return out


func safe(at:String) -> bool:
	return w.by_id.has(at) and w.by_id[at].occupier=="" and not w.warfare.sieges.has(at)


func path_days(a:String,b:String) -> int:
	if not w.by_id.has(a) or not w.by_id.has(b):
		return 0
	var days:=w.warfare.days_between(a,b)
	return maxi(7,ceili(days)) if is_finite(days) else 0


func intact(doc:Dictionary) -> bool:
	return not doc.is_empty() and holder(doc.origin)==doc.ra and holder(doc.target)==doc.rb and sovereign(doc.ra)!=null and sovereign(doc.rb)!=null


func active(doc:Dictionary) -> bool:
	return intact(doc) and int(doc.until)>w.today


func pact(client:String) -> Dictionary:
	var doc:Dictionary=state().pacts.get(client,{})
	return doc if active(doc) else {}


func has_seal(ra:String,rb:String) -> bool:
	return active(state().seals.get(key(ra,rb),{}))


func fee(kind:String,ra:String,rb:String) -> int:
	if kind in ["market","peace","aid"]:
		return 0
	return 1 if has_seal(ra,rb) else 3


func description(kind:String) -> String:
	match kind:
		"market","visit": return "互市四年，太平时每年各得 5 金币"
		"seal": return "勘合五年有效，普通使费降至 1 金币"
		"gift": return "送 4 金币方物，受礼方回赐 6 金币"
		"seek": return "本方每年纳 3 金币，换取五年停战和求援权"
		"invite": return "对方每年纳 3 金币，双方停战五年，遇袭可求援"
		"aid": return "请对方拨 12 金币或代为议和，接受白和条件"
		"peace": return "接受则双方白和，各自保留原有领地"
	return ""


func target_of(m:Dictionary) -> Person:
	return w.living.get(m.to)


func defensive_war(war:Dictionary,p:Person) -> bool:
	if war.is_empty() or war.defender!=p.id or war.has("f") or war.cb not in EXTERNAL:
		return false
	var enemy:Person=w.living.get(war.attacker)
	return enemy!=null and enemy.realm!="" and sovereign(enemy.realm)==enemy


func defending(p:Person,neutral:="") -> Dictionary:
	var previous:Dictionary={}
	for war in w.warfare.wars_of(p.id):
		if not defensive_war(war,p) or (neutral!="" and w.warfare.side(war,neutral)!=0):
			continue
		if not state().asked.has(str(int(war.id))):
			return war
		previous=war
	return previous


func patron_problem(client:String,patron:String) -> String:
	var post:=seat(patron,PATRONS)
	if post=="":
		return "对方没有可主持贡约的朝廷"
	if post=="harihara" and w.orient.s.influence<40:
		return "吴哥庙城影响尚未达到 40"
	var old:=pact(client)
	if not old.is_empty():
		if old.patron==patron:
			return "两国已有贡约"
		if not old.breach:
			return "旧约尚在履行，须等期满或对方失约"
	var seen:={client:true}
	var at:=patron
	while at!="":
		if seen.has(at):
			return "不能辗转向本国进贡"
		seen[at]=true
		at=pact(at).get("patron","")
	return ""


func check_pair(p:Person,q:Person,origin:String,target:String,kind:String,war_id:int,history:String) -> String:
	if not able(p) or not able(q):
		return "两国须有成年且自由的在位者"
	if p==q or holder(origin)!=p.realm or holder(target)!=q.realm:
		return "两地同主或使团原定治所已经易主"
	if not safe(target) or (not safe(origin) and (kind!="aid" or w.by_id[origin].occupier!="")):
		return "治所被占或遭围，无法通使"
	if kind!="peace" and origin not in SOUTH and target not in SOUTH:
		return "双方均不在南方贡道沿线"
	if kind!="peace" and w.warfare.hostile(p.id,q.id):
		return "双方正在交战"
	if kind=="aid":
		var war:=w.warfare.war_by_id(war_id)
		if not defensive_war(war,p) or w.warfare.side(war,q.id)!=0:
			return "没有能由对方调停的对外防御战"
		var doc:=pact(p.realm)
		if history!="rh_1414_harihara" and (doc.get("patron","")!=q.realm or doc.get("breach",true)):
			return "须有仍在履约的庇护方"
	elif kind in CONTRACT:
		var why:=patron_problem(q.realm,p.realm) if kind=="invite" else patron_problem(p.realm,q.realm)
		if why!="":
			return why
	elif kind=="seal" and seat(p.realm,PATRONS)=="":
		return "须由庙城或邻近朝廷签发"
	elif kind=="market" or kind=="visit":
		if active(state().markets.get(key(p.realm,q.realm),{})) or legacy(p.realm,q.realm):
			return "两国已有互市"
		if kind=="market" and (origin!="harihara" or w.warfare.is_at_war(p.id) or w.warfare.is_at_war(q.id)):
			return "须由庙城出面，双方均无战事"
	return ""


func legacy(ra:String,rb:String) -> bool:
	var temple:=holder("harihara")
	for at in w.orient.s.ports:
		if w.orient.s.ports[at]>w.today and key(temple,holder(at))==key(ra,rb):
			return true
	return false


func problem(p:Person,target:String,kind:String,origin:="",war_id:=-1,history:="") -> String:
	if not TITLES.has(kind) or kind=="peace" or not able(p) or target not in SEATS:
		return "须由有资格的独立领主派使"
	if origin=="":
		origin=seat(p.realm)
	if origin not in SEATS:
		return "未掌握贡道沿线治所"
	var q:=sovereign(holder(target))
	var why:=check_pair(p,q,origin,target,kind,war_id,history)
	if why!="":
		return why
	if path_days(origin,target)==0:
		return "路途不通"
	var pair:=key(p.realm,q.realm)
	var s:=state()
	if kind=="market" and w.orient.s.influence<40:
		return "庙城影响须达到 40"
	if kind=="seal" and has_seal(p.realm,q.realm):
		return "勘合仍有效"
	if kind=="aid" and s.asked.has(str(war_id)):
		return "此战已经求过援"
	if history=="" and kind!="aid" and int(s.next.get(pair,0))>w.today:
		return GameDate.text(s.next[pair])+"可再派使"
	for m in s.letters.values():
		if key(m.ra,m.rb)==pair and ((kind=="aid")==(m.kind in RELIEF)):
			return "双方已有使团在外"
		if kind in CONTRACT and m.kind in CONTRACT and m.client==(q.realm if kind=="invite" else p.realm):
			return "进贡的一方已有求约在途"
	var bill:=fee(kind,p.realm,q.realm)+(4 if kind=="gift" else (DUES if kind=="seek" else 0))
	if bill>0 and p.gold<bill:
		return "出使和备礼须有 %d 金币"%bill
	return ""


func outlook(p:Person,at:String,kind:String,origin:="") -> int:
	var q:=sovereign(holder(at))
	if not able(p) or not able(q):
		return -100
	var start:=seat(p.realm) if origin=="" else origin
	return score({"kind":kind,"ra":p.realm,"rb":q.realm,"by":p.id,"to":q.id,"days":path_days(start,at)})


func score(m:Dictionary) -> int:
	var p:Person=w.living.get(m.by)
	var q:=target_of(m)
	if p==null or q==null:
		return -100
	var value:=int(q.opinion_of(p).total)+20
	value-=mini(25,int(m.days)/5)
	if has_seal(m.ra,m.rb):
		value+=12
	if holder("harihara")==m.ra:
		value+=int(w.orient.s.influence)/4
	if m.kind in ["market","visit","seal"]:
		value+=15
	if m.kind=="seek" and w.warfare.strength(q)>w.warfare.strength(p):
		value+=10
	if m.kind=="invite":
		value+=10 if w.warfare.strength(p)>w.warfare.strength(q) else -30
	if m.kind=="aid" and pact(m.ra).get("patron","")==m.rb:
		value+=30
	if m.get("history","")!="" and w.rules.timeline=="historical":
		value+=10
	return value


func _record(m:Dictionary,line:String,ev:Array,alert:=false) -> void:
	var s:=state()
	s.log.push_front({"day":w.today,"a":m.ra,"b":m.rb,"c":m.get("client",""),"text":line})
	s.log.resize(mini(s.log.size(),32))
	if m.get("history","")!="":
		for e in w.chronicle.entries:
			if e.id==m.history:
				e.followup=line
				break
	if w.player!="" and w.me()!=null and w.me().realm in [m.ra,m.rb,m.get("client",m.ra)]:
		ev.append({"type":"mandala_reply" if alert and m.to==w.player else "ward_news","person":w.player,"text":line,"id":int(m.get("id",0))})


func issue(m:Dictionary,ev:Array) -> Dictionary:
	var s:=state()
	s.serial+=1
	m.id=int(s.serial)
	m.due=w.today+m.days
	m.stage="travel"
	s.letters[str(m.id)]=m
	var msg: String=w.by_id[m.origin].name+"遣使"+TITLES[m.kind]+"，预计 "+GameDate.text(m.due)+" 抵达"+w.by_id[m.target].name
	_record(m,msg,ev)
	return Regencies.result(true,msg)


func send(p:Person,target:String,kind:String,ev:Array,origin:="",war_id:=-1,history:="") -> Dictionary:
	var why:=problem(p,target,kind,origin,war_id,history)
	if why!="":
		return Regencies.result(false,why)
	if origin=="":
		origin=seat(p.realm)
	var q:=sovereign(holder(target))
	var m:={"kind":kind,"origin":origin,"target":target,"ra":p.realm,"rb":q.realm,"by":p.id,"to":q.id,
		"history":history,"days":path_days(origin,target),"war":war_id,"client":q.realm if kind=="invite" else p.realm}
	p.gold-=fee(kind,p.realm,q.realm)
	if kind=="market":
		w.orient.s.influence-=10
	if kind=="aid":
		state().asked[str(war_id)]=true
	else:
		state().next[key(p.realm,q.realm)]=w.today+YEAR
	if kind=="gift" or kind=="visit":
		load_cargo(m)
	return issue(m,ev)


func load_cargo(m:Dictionary) -> void:
	var a: String=w.by_id[m.origin].duchy
	var b: String=w.by_id[m.target].duchy
	if a==b:
		return
	for goods in ["cloth","honey","leather","wool","wood","grain","fish"]:
		if w.trade.supply(a,goods)>0 and w.trade.orders(b,goods).remaining>w.merchants.exchange.reserved(b,goods):
			w.trade.cargo(a,goods,"sent",1)
			m.goods=goods
			return


func finish(m:Dictionary,ev:Array,ok:bool,line:String) -> Dictionary:
	var s:=state()
	if not s.letters.has(str(int(m.id))):
		return Regencies.result(false,"原议已结")
	s.letters.erase(str(int(m.id)))
	if m.has("goods"):
		w.trade.cargo(w.by_id[m.target if ok else m.origin].duchy,m.goods,"incoming" if ok else "returned",1)
		line+="，一份"+Trade.GOODS[m.goods].name+("已交割" if ok else "已退回")
	_record(m,line,ev)
	return Regencies.result(true,line)


func invalid(m:Dictionary) -> String:
	var p:Person=w.living.get(m.by)
	var q:=target_of(m)
	if not intact(m) or p==null or q==null or sovereign(m.ra)!=p or sovereign(m.rb)!=q:
		return "原先的国主或使团目的地已变"
	if m.kind=="peace":
		var war:=w.warfare.war_by_id(m.war)
		var client:=sovereign(m.client)
		if war.is_empty() or client==null or client.id!=m.defender or war.attacker!=q.id or war.defender!=m.defender or war.has("f") or w.warfare.side(war,p.id)!=0:
			return "原来的战局已变"
		if not able(p) or not able(q) or not safe(m.origin) or not safe(m.target) or w.warfare.hostile(p.id,q.id):
			return "使者已无法面见双方"
		return ""
	if m.kind=="seal" and has_seal(m.ra,m.rb):
		return "双方已有勘合"
	return check_pair(p,q,m.origin,m.target,m.kind,m.war,m.history)


func choices(m:Dictionary) -> Array:
	if m.kind=="aid":
		return ["fund","mediate","refuse"]
	return ["accept","refuse"]


func can_answer(p:Person,m:Dictionary,mode:String) -> String:
	if p==null or m.is_empty() or m.to!=p.id or m.stage!="answer" or mode not in choices(m) or w.today>=m.due:
		return "来函尚未送达或已失效"
	var why:=invalid(m)
	if why!="" or mode=="refuse":
		return why
	var sender: Person=w.living[m.by]
	if mode=="fund" and p.gold<AID:
		return "须有 12 金币"
	if mode=="mediate":
		var war:=w.warfare.war_by_id(m.war)
		var enemy:Person=w.living.get(war.attacker)
		if not able(enemy) or not w.realms.has(enemy.realm) or w.warfare.hostile(p.id,enemy.id):
			return "对方没有能接受调停的主君"
		var capital:String=w.realms[enemy.realm].capital
		if not safe(capital) or path_days(m.target,capital)<=0:
			return "无法送达敌方朝廷"
		if p.prestige<10:
			return "出面调停须有 10 威望"
	if m.kind=="gift" and (p.gold<6 or sender.gold<4):
		return "献方须有 4 金币，回赐须有 6 金币"
	if m.kind in CONTRACT and sovereign(m.client).gold<DUES:
		return "进贡方无力交付首期"
	return ""


func sign_pact(m:Dictionary,ev:Array) -> String:
	var patron: String=m.rb if m.kind=="seek" else m.ra
	var client:=sovereign(m.client)
	var lord:=sovereign(patron)
	var old:=pact(m.client)
	if not old.is_empty():
		_record(old,client.name+"另求庇护，旧贡约已终止",ev)
	var doc:={"ra":m.client,"rb":patron,"patron":patron,
		"origin":m.origin if m.kind=="seek" else m.target,"target":m.target if m.kind=="seek" else m.origin,
		"until":w.today+5*YEAR,"next":w.today+YEAR,"paid":1,"breach":false,"history":m.history}
	state().pacts[m.client]=doc
	client.gold-=DUES
	lord.gold+=DUES
	w.warfare.set_truce(m.client,patron,doc.until)
	client.remember(lord.id,"答应庇护",10,doc.until,true)
	return "%s与%s订立五年贡约，首期 %d 金币已交"%[client.name,lord.name,DUES]


func fail_pledge(m:Dictionary,ev:Array) -> void:
	var doc:=pact(m.ra)
	if doc.is_empty() or doc.patron!=m.rb or doc.breach:
		return
	doc.breach=true
	var client:=sovereign(m.ra)
	var lord:=sovereign(m.rb)
	client.remember(lord.id,"求援未获回应",-30,w.today+5*YEAR,true)
	_record(doc,lord.name+"没有履行保护承诺，"+client.name+"可停贡或转投别国",ev)


func reply(p:Person,id:int,mode:String,ev:Array) -> Dictionary:
	var m:Dictionary=state().letters.get(str(id),{})
	var why:=can_answer(p,m,mode)
	if why!="":
		return Regencies.result(false,why)
	var sender:Person=w.living[m.by]
	if mode=="refuse":
		if m.kind=="aid":
			fail_pledge(m,ev)
		return finish(m,ev,false,p.name+"拒绝了"+sender.name+"的"+SUBJECTS[m.kind])
	if mode=="fund":
		p.gold-=AID
		sender.gold+=AID
		return finish(m,ev,true,p.name+"拨给"+sender.name+" 12 金币援防")
	if mode=="mediate":
		var war:=w.warfare.war_by_id(m.war)
		var enemy:Person=w.living[war.attacker]
		var at:String=w.realms[enemy.realm].capital
		p.prestige-=10
		finish(m,ev,true,p.name+"已答应调停，等候进攻方答复")
		var letter:={"kind":"peace","ra":p.realm,"rb":enemy.realm,"origin":m.target,"target":at,
			"by":p.id,"to":enemy.id,"war":m.war,"defender":sender.id,"client":sender.realm,
			"days":path_days(m.target,at),"history":m.history}
		return issue(letter,ev)
	var pair:=key(m.ra,m.rb)
	var record:={"origin":m.origin,"target":m.target,"ra":m.ra,"rb":m.rb,"history":m.history}
	var line:=""
	match m.kind:
		"market","visit":
			record.until=w.today+4*YEAR
			record.paid=0
			record.year=int(GameDate.from_day(w.today if m.to==w.player else m.landed)[0])+1
			state().markets[pair]=record
			p.remember(m.by,"交换贡物",15,record.until,true)
			w.cultures.bump(p.culture,sender.culture,4)
			line=p.name+"同意与"+sender.name+"互市四年"
		"seal":
			record.until=w.today+5*YEAR
			state().seals[pair]=record
			line=p.name+"收下勘合，五年内可凭文册通行"
		"gift":
			sender.gold-=4
			p.gold+=4
			p.gold-=6
			sender.gold+=6
			p.prestige+=8
			sender.remember(p.id,"回赐方物",12,w.today+4*YEAR,true)
			w.cultures.bump(p.culture,sender.culture,2)
			line=p.name+"收下方物 4 金币，回赐 6 金币"
		"seek","invite":
			line=sign_pact(m,ev)
		"peace":
			w.warfare.end_war(w.warfare.war_by_id(m.war),"white",w.today,ev)
			line=p.name+"接受调停，双方已罢兵"
	return finish(m,ev,true,line)


func decide(m:Dictionary) -> String:
	var p:=target_of(m)
	if m.kind=="peace":
		return "accept" if w.warfare.takes_white(w.warfare.war_by_id(m.war),1) else "refuse"
	if score(m)<0:
		return "refuse"
	if m.kind=="aid":
		var war:=w.warfare.war_by_id(m.war)
		if can_answer(p,m,"mediate")=="" and (p.gold<30 or w.warfare.takes_white(war,1)):
			return "mediate"
		return "fund" if can_answer(p,m,"fund")=="" else "refuse"
	return "accept" if can_answer(p,m,"accept")=="" else "refuse"


func daily(ev:Array) -> void:
	var s:=state()
	for m in s.letters.values():
		if w.today<m.due and m.stage=="travel":
			continue
		var why:=invalid(m)
		if why!="":
			finish(m,ev,false,why+"，使团折返")
		elif m.stage=="answer":
			if w.today<m.due:
				if m.to!=w.player:
					reply(target_of(m),m.id,decide(m),ev)
				continue
			if m.kind=="aid":
				fail_pledge(m,ev)
			finish(m,ev,false,SUBJECTS[m.kind]+"逾期未答，原议作罢")
		else:
			m.landed=m.due if m.to!=w.player else w.today
			m.stage="answer"
			m.due=w.today+REPLY
			if m.to==w.player:
				_record(m,w.people[m.by].name+"派使者前来"+TITLES[m.kind],ev,true)
			else:
				reply(target_of(m),m.id,decide(m),ev)
