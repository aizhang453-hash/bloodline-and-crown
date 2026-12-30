extends RefCounted
## 敕书确认当地实际掌权者，不授予郡县。请任、索贡和最终答复共用同一套资格。
const YEAR:=GameDate.YEAR_DAYS
const DUES:=6
const TERMS:=8
const TITLES:={"tribute":"纳贡请任","honor":"奉名请任","league":"邀约互保"}
const LABELS:={"accept":"应允","demand":"改索岁贡","decline":"回绝"}
var w:World


func _init(world:World) -> void:
	w=world


func state() -> Dictionary:
	return w.east.s.rivalry


func pair(a:String,b:String) -> String:
	return a+"/"+b if a<b else b+"/"+a


func ruler(rid:String) -> Person:
	return w.ruler(rid) if w.east.struggle.native(rid) else null


func able(p:Person) -> bool:
	return p!=null and p.alive and p.adult(w.today) and p.prisoner_of=="" and ruler(p.realm)==p


func safe(at:String,rid:String) -> bool:
	if not w.by_id.has(at):
		return false
	var c:Dictionary=w.by_id[at]
	return c.holder==rid and c.get("group","")=="波斯" and c.occupier=="" and not w.warfare.sieges.has(at)


func same_parties(m:Dictionary) -> bool:
	var a:=ruler(m.ra)
	var b:=ruler(m.rb)
	return a!=null and b!=null and a.id==m.a and b.id==m.b and w.by_id.has(m.at) and w.by_id[m.at].holder==m.ra


func active(m:Dictionary) -> bool:
	return not m.is_empty() and int(m.until)>w.today and same_parties(m) and not w.warfare.hostile(m.a,m.b)


func patent(rid:String) -> Dictionary:
	var doc:Dictionary=state().patents.get(rid,{})
	return doc if active(doc) else {}


func pledged(rid:String) -> bool:
	return patent(rid).get("kind","")=="tribute"


func terms(kind:String) -> String:
	match kind:
		"tribute":return "每年纳 6 金币，共八期，首期即付"+("，支持朝廷" if w.east.struggle.ongoing() else "")
		"honor":return "以讲辞与钱币尊奉哈里发，地方仍自行理政，免岁贡"
		"league":return "两家各付 10 威望，改持互保立场，停战三年"
	return ""


func days(at:String,to:String) -> int:
	if not w.by_id.has(at) or not w.by_id.has(to):
		return 0
	var distance:=w.warfare.days_between(at,to)
	return maxi(7,ceili(distance)) if is_finite(distance) else 0


func conditions(a:Person,b:Person,kind:String,at:String) -> String:
	if not able(a) or not able(b) or a==b or not TITLES.has(kind):
		return "双方须为当地成年且自由的独立领主"
	if not safe(at,a.realm) or not safe(w.east.capital(b),b.realm):
		return "治所易主、被占或遭围"
	if w.warfare.hostile(a.id,b.id):
		return "两家正在交战"
	if kind=="league":
		if not w.east.struggle.ongoing():
			return "局势已经定夺"
		if pledged(a.realm) or pledged(b.realm):
			return "有岁贡之约，须先交还敕书"
		if w.warfare.is_at_war(a.id) or w.warfare.is_at_war(b.id):
			return "互保须两家均无战事"
		if w.warfare.truce_until(a.realm,b.realm)>w.today:
			return "双方已有停战约定"
	else:
		if b.realm!="abbasid" or b.faith()!="islam" or a.faith()!="islam":
			return "须由穆斯林领主向阿拔斯哈里发请任"
		if not patent(a.realm).is_empty():
			return "已有敕书，未到期不能重请"
	return ""


func problem(p:Person,rid:String,kind:String,at:="") -> String:
	if at=="":
		at=w.east.capital(p)
	var q:=ruler(rid)
	var why:=conditions(p,q,kind,at)
	if why!="":
		return why
	if days(at,w.east.capital(q))==0:
		return "驿路不通"
	var s:=state()
	if int(s.cool.get(pair(p.realm,rid),0))>w.today:
		return GameDate.text(s.cool[pair(p.realm,rid)])+"可再议"
	for m in s.mail.values():
		if pair(p.realm,rid)==pair(m.ra,m.rb) or (kind=="league" and m.kind=="league" and (p.realm in [m.ra,m.rb] or rid in [m.ra,m.rb])):
			return "前一封国书尚未议定"
	if p.gold<(9 if kind=="tribute" else 3):
		return "须有 9 金币备足使费与首期岁贡" if kind=="tribute" else "出使须有 3 金币"
	if kind=="league" and p.prestige<10:
		return "须有 10 威望"
	return ""


func record(m:Dictionary,line:String,ev:Array,ask:=false) -> void:
	w.east.record(line)
	if m.get("history","")!="":
		for e in w.chronicle.entries:
			if e.id==m.history:
				e.followup=line
				break
	if w.player!="" and w.player in [m.a,m.b]:
		var reply:bool=ask and m.to==w.player
		ev.append({"type":"persian_letter" if reply else "ward_news","person":w.player,"text":line,"id":int(m.id)})


func post(m:Dictionary,ev:Array) -> Dictionary:
	var s:=state()
	s.serial=int(s.serial)+1
	m.id=s.serial
	m.stage="travel"
	m.due=w.today+days(m.at,m.there)
	s.mail[str(int(m.id))]=m
	var action:String="要求改纳岁贡" if m.demand else TITLES[m.kind]
	var line:String=w.people[m.b if m.demand else m.a].name+action+"，预计 "+GameDate.text(m.due)+" 送达"
	record(m,line,ev)
	return Regencies.result(true,line)


func send(p:Person,rid:String,kind:String,ev:Array,at:="",history:="") -> Dictionary:
	if at=="":
		at=w.east.capital(p)
	var why:=problem(p,rid,kind,at)
	if why!="":
		return Regencies.result(false,why)
	var q:=ruler(rid)
	p.gold-=3
	state().cool[pair(p.realm,rid)]=w.today+3*YEAR
	return post({"a":p.id,"b":q.id,"ra":p.realm,"rb":rid,"at":at,"there":w.east.capital(q),"to":q.id,
		"kind":kind,"demand":false,"history":history},ev)


func invalid(m:Dictionary) -> String:
	if not same_parties(m) or w.east.capital(ruler(m.rb))!=m.there:
		return "领主或治所有变"
	return conditions(ruler(m.ra),ruler(m.rb),m.kind,m.at)


func choices(m:Dictionary) -> Array:
	return ["accept","demand","decline"] if m.kind=="honor" else ["accept","decline"]


func reason(p:Person,m:Dictionary,mode:String) -> String:
	if m.is_empty() or p==null or p.id!=m.to or m.stage!="reply" or w.today>=m.due or mode not in choices(m):
		return "国书未到、已过期或收信人不符"
	var why:=invalid(m)
	if why!="" or mode=="decline":
		return why
	if mode=="demand":
		if p.prestige<10 or days(m.at,m.there)==0:
			return "改索岁贡须有 10 威望且驿路畅通"
	elif m.kind=="league" and (p.prestige<10 or ruler(m.ra).prestige<10):
		return "双方各须有 10 威望"
	elif m.kind=="tribute" and ruler(m.ra).gold<DUES:
		return "请任方付不起首期 6 金币"
	return ""


func finish(m:Dictionary,line:String,ev:Array) -> Dictionary:
	state().mail.erase(str(int(m.id)))
	record(m,line,ev)
	return Regencies.result(true,line)


func answer(p:Person,id:int,mode:String,ev:Array) -> Dictionary:
	var s:=state()
	var m:Dictionary=s.mail.get(str(id),{})
	var why:=reason(p,m,mode)
	if why!="":
		return Regencies.result(false,why)
	var g:=w.east.struggle
	var a:=ruler(m.ra)
	var b:=ruler(m.rb)
	if mode=="decline":
		g.shift(-2,p.name+"回绝国书")
		return finish(m,p.name+"回绝了"+("岁贡条件" if m.demand else TITLES[m.kind])+"，使费不退",ev)
	if mode=="demand":
		s.mail.erase(str(id))
		p.prestige-=10
		var reply:=m.duplicate(true)
		reply.demand=true
		reply.kind="tribute"
		reply.to=m.a
		return post(reply,ev)
	if m.kind=="league":
		for k in [a,b]:
			k.prestige-=10
			w.east.s.oaths[k.realm]="pact"
		w.warfare.set_truce(m.ra,m.rb,w.today+3*YEAR)
		a.remember(b.id,"共署互保",15,w.today+3*YEAR,true)
		b.remember(a.id,"共署互保",15,w.today+3*YEAR,true)
		g.favor("pact",8)
		g.shift(4,a.name+"与"+b.name+"共署互保")
		return finish(m,a.name+"和"+b.name+"相约互保，停战三年",ev)
	var doc:=m.duplicate(true)
	doc.until=w.today+TERMS*YEAR
	doc.next=w.today+YEAR
	doc.paid=0
	s.patents[m.ra]=doc
	if m.kind=="tribute":
		s.issued[m.ra+"/"+m.at]=w.today
	a.prestige+=18
	b.piety+=12
	var line:String=b.name+"向"+a.name+"颁给敕书"
	if m.kind=="tribute":
		a.gold-=DUES
		b.gold+=DUES
		doc.paid=1
		if g.ongoing():
			w.east.s.oaths[m.ra]="court"
		g.favor("court",5)
		g.shift(5,"朝廷收取首期岁贡")
		line+="，首期已纳 6 金币"
	else:
		g.favor("pact",4)
		g.shift(3,"朝廷承认地方自治")
		line+="，奉名免贡"
	b.remember(a.id,"请受敕书",12,doc.until,true)
	return finish(m,line,ev)


func decide(m:Dictionary) -> String:
	var p:=ruler(m.ra if m.demand else m.rb)
	var other:=ruler(m.rb if m.demand else m.ra)
	var warmth:int=p.opinion_of(other).total
	if m.history!="" and w.rules.timeline=="historical":
		warmth+=18
	if m.kind=="honor" and warmth<5 and (p.gold<25 or p.has_trait("ambitious")) and reason(p,m,"demand")=="":
		return "demand"
	var limit:=-45 if m.kind=="tribute" and not m.demand else -25
	if m.kind=="league":
		var side:String=w.east.s.oaths.get(p.realm,"")
		if side=="court":
			limit=35 if w.east.s.progress.court>=70 else 15
		elif side=="local":
			limit=5 if w.east.struggle.stable() else 15
		if m.history!="" and w.rules.timeline=="historical":
			limit-=10
	if m.demand and (p.gold<15 or (p.has_trait("ambitious") and warmth<15)):
		return "decline"
	return "accept" if warmth>=limit and reason(p,m,"accept")=="" else "decline"


func deliver(ev:Array) -> void:
	for m in state().mail.values():
		if m.stage=="travel" and w.today<m.due:
			continue
		var why:=invalid(m)
		if why!="":
			finish(m,why+"，原议作罢",ev)
			continue
		if m.stage=="travel":
			m.stage="reply"
			m.due=w.today+90
			if m.to==w.player:
				var line:String=w.people[m.b].name+"改索岁贡" if m.demand else w.people[m.a].name+"遣使"+TITLES[m.kind]
				record(m,line,ev,true)
				continue
		if w.today>=m.due:
			finish(m,"国书九十日未答，原议作罢",ev)
		elif m.to!=w.player:
			answer(w.living[m.to],m.id,decide(m),ev)


func remove(doc:Dictionary,line:String,ev:Array,upset:=false) -> void:
	state().patents.erase(doc.ra)
	if upset:
		w.east.struggle.shift(-5,line)
		w.east.struggle.favor("local",4)
		if w.east.struggle.ongoing() and doc.kind=="tribute" and w.east.s.oaths.get(doc.ra,"")=="court":
			w.east.s.oaths.erase(doc.ra)
		if w.living.has(doc.a) and w.living.has(doc.b):
			w.living[doc.a].remember(doc.b,"敕书失效",-25,w.today+4*YEAR,true)
			w.living[doc.b].remember(doc.a,"贡约破裂",-20,w.today+4*YEAR,true)
	record(doc,line,ev)


func rupture(ra:String,rd:String) -> void:
	var local:=rd if ra=="abbasid" else ra
	var doc:Dictionary=state().patents.get(local,{})
	if not doc.is_empty() and doc.rb in [ra,rd] and local!=doc.rb:
		remove(doc,"两家开战，敕书废止",[],true)


func cancel_reason(p:Person,doc:Dictionary) -> String:
	if not able(p) or not active(doc) or p.id not in [doc.a,doc.b]:
		return "敕书已失效或你无权撤回"
	if p.prestige<20:
		return "须有 20 威望"
	return ""


func cancel(p:Person,rid:String,id:int,ev:Array) -> Dictionary:
	var doc:=patent(rid)
	var why:=cancel_reason(p,doc)
	if why!="" or int(doc.id)!=id:
		return Regencies.result(false,why if why!="" else "原敕书已换发")
	p.prestige-=20
	var line:String=p.name+"撤销了给"+w.people[doc.a].name+"的敕书" if p.id==doc.b else p.name+"交还敕书"
	remove(doc,line,ev,true)
	return Regencies.result(true,line)


func clear_expired() -> void:
	var s:=state()
	for pair_id in s.cool.keys():
		if int(s.cool[pair_id])<=w.today:
			s.cool.erase(pair_id)


func settle(ev:Array) -> void:
	for doc in state().patents.values():
		if not active(doc):
			var line:String=w.by_id[doc.at].name+"的敕书"+("期满" if w.today>=doc.until else "因当事人或局势变更失效")
			remove(doc,line,ev)
			continue
		if doc.kind!="tribute" or doc.paid>=TERMS or w.today<doc.next:
			continue
		var p:=ruler(doc.ra)
		var q:=ruler(doc.rb)
		if p.gold<DUES:
			if not doc.has("arrears"):
				doc.arrears=w.today+90
				record(doc,p.name+"欠贡，宽限九十日",ev)
			elif w.today>=doc.arrears:
				remove(doc,p.name+"欠贡逾期，敕书撤销",ev,true)
			continue
		doc.erase("arrears")
		p.gold-=DUES
		q.gold+=DUES
		doc.paid+=1
		doc.next+=YEAR
		w.east.struggle.shift(1,p.name+"缴纳岁贡")
		record(doc,p.name+"已纳第 %d 期岁贡，共 %d 金币"%[doc.paid,doc.paid*DUES],ev)


func independent_action(ev:Array,year:int) -> void:
	# 四月轮值。电脑也须派出使者，不预扣玩家的岁贡或威望。
	var owners:=w.east.actors().keys()
	owners.sort()
	for i in owners.size():
		var rid:String=owners[(i+year)%owners.size()]
		var p:=ruler(rid)
		if not able(p) or p.id==w.player or p.gold<14 or w.warfare.is_at_war(p.id):
			continue
		var oath:String=w.east.s.oaths.get(rid,"")
		if rid=="abbasid":
			for doc in state().patents.values():
				if active(doc) and p.opinion_of(ruler(doc.ra)).total < -45 and cancel(p,doc.ra,doc.id,ev).ok:
					return
			continue
		if oath=="pact" and p.prestige>=15:
			for other in owners:
				var peer:=ruler(other)
				if not able(peer) or peer==p or other=="abbasid" or p.opinion_of(peer).total < -5:
					continue
				if send(p,other,"league",ev).ok:
					return
		var caliph:=ruler("abbasid")
		if not able(caliph) or p.opinion_of(caliph).total < -40:
			continue
		if oath=="local" and (p.rite!=caliph.rite or p.opinion_of(caliph).total<20):
			continue
		var aim:="tribute" if oath=="court" and p.gold>=24 else "honor"
		if send(p,"abbasid",aim,ev).ok:
			return
