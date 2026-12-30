extends RefCounted
## 本部头衔依现有继承法交接。共主地位由仍愿追随的各部承认。
const YEAR := GameDate.YEAR_DAYS
const OUTCOMES := ["平稳继承","继承争议","汗位争夺","汗国瓦解"]
var w: World


func _init(world: World) -> void:
	w = world


func choose_rival(p: Person, heir: Person, order: Array) -> Person:
	var best: Person
	var high := -100
	for q: Person in order:
		if q==heir or q==p or not q.alive or not q.adult(w.today) or q.prisoner_of!="" or q.hostage_of!="" or q.house!=p.house or q.clergy:
			continue
		if q.liege_realm!="" and q.liege_realm!=p.realm and w.is_landed(q):
			continue
		if not (w.legal_child(p,q) or q in w.siblings_of(p) or q in w.siblings_of(heir)):
			continue
		var weight := q.skill("martial",w.today)+16*int(q.has_trait("ambitious"))+15*int(w.is_landed(q))-int(q.opinion_of(heir).total/3.0)
		if weight>high:
			best = q
			high = weight
	return best


func forecast(p: Person, division := {}) -> Dictionary:
	var g := w.steppe
	if p==null or not w.realms.has(p.realm) or w.realms[p.realm].government!="nomad":
		return {}
	var rid := p.realm
	var a: Dictionary = g.s.camps.get(rid,{})
	if a.is_empty():
		return {}
	if division.is_empty():
		division = Succession.distribution(w,p,w.today)
	var heir: Person = division.heir
	var c := g.council
	var h := c.state(rid)
	var reasons := []
	var obj := {"rid":rid,"old":p.id,"heir":"","rival":"","risk":0,"kind":0,"seats":[],
		"reasons":reasons,"parts":[],"chief":g.s.lord==rid,"stock":a.stock,"vassals":[]}
	if heir==null or (heir.realm!="" and heir.realm!=rid):
		obj.kind = 3
		reasons.append("没有留在本部的合法继承人")
		return obj
	obj.heir = heir.id
	var challenger := choose_rival(p,heir,division.heirs)
	var dissent := 0
	var empty := 0
	for i in 4:
		var q := c.seat(p,i)
		var now := 0
		var after := 0
		if q==null:
			empty += 1
		else:
			now = c.trust(p,q).score
			after = 100 if q==heir else c.trust(p,q,heir).score
			if after<42:
				dissent += 1
		obj.seats.append({"id":q.id if q!=null else "","now":now,"after":after})
	var risk := empty+2*dissent
	if empty+dissent>0:
		reasons.append("空席 %d，不服 %d 席"%[empty,dissent])
	if not heir.adult(w.today):
		risk += 2
		reasons.append("继承人年幼")
	if a.stock<75:
		risk += 2
		reasons.append("牧群衰弱")
	if h.disaster>w.today:
		risk += 2
		reasons.append("正逢牧灾")
	if c.defeats(h)>0:
		risk += c.defeats(h)
		reasons.append("近三年败仗 %d 场"%c.defeats(h))
	var loss := maxi(0,int(a.get("peak",0))-w.counties_of(rid).size())
	if loss>=2:
		risk += 1
		reasons.append("连失牧地")
	var places := g.pacts.followers(rid)
	for id in g.s.oaths:
		if c.subject(rid,id) and not id in places and w.realms.has(id):
			places.append(id)
	var doubtful := 0
	for id in places:
		var q := w.ruler(id)
		var now := c.trust(p,q)
		var after := c.trust(p,q,heir)
		obj.parts.append({"id":id,"person":q.id,"now":now.score,"after":after.score,"terms":after})
		if after.score<42:
			doubtful += 1
	if doubtful>0:
		reasons.append("另有 %d 部在观望"%doubtful)
		risk += mini(2,doubtful)
	for q: Person in w.vassals_of(p):
		if q!=heir and q.adult(w.today) and q.prisoner_of=="" and c.trust(p,q,heir).score<32:
			obj.vassals.append(q.id)
	if not obj.vassals.is_empty():
		risk += mini(2,obj.vassals.size())
		reasons.append("%d 位封臣动摇"%obj.vassals.size())
	if challenger!=null:
		obj.rival = challenger.id
		if challenger.has_trait("ambitious") or challenger.opinion_of(heir).total< -15:
			risk += 2
			reasons.append(challenger.name+"有意争位")
	var can_split := challenger!=null and (w.is_landed(challenger) or not spare(p).is_empty())
	if reasons.is_empty():
		reasons.append("各席认可继承人")
	obj.risk = risk
	if risk>=10 and (obj.chief or not places.is_empty() or obj.vassals.size()>=2):
		obj.kind = 3
	elif risk>=5 and can_split:
		obj.kind = 2
	elif risk>0:
		obj.kind = 1
	return obj


func spare(p: Person) -> Array:
	var lands := []
	var cap: String = w.realms[p.realm].capital
	for c: Dictionary in w.lands_of(p):
		if c.id!=cap and c.get("group","")=="大草原" and c.occupier=="" and not w.warfare.sieges.has(c.id):
			lands.append(c.id)
	return lands


func breakaway(p: Person, q: Person, ev: Array) -> String:
	if q==null or q==p or q.id==w.player or q.prisoner_of!="" or w.warfare.is_rebel(q.id):
		return ""
	if q.realm!="":
		return q.realm if w.realms.has(q.realm) and w.realms[q.realm].government=="nomad" else ""
	if not w.is_landed(q):
		var free := spare(p)
		if free.is_empty() or not w.grant_county(p,w.by_id[free.back()],q,w.today,ev).ok:
			return ""
	if q.liege_realm!=p.realm or w.counties_of(p.realm).size()<=w.lands_of(q).size() or w.liege_of(q)!=p:
		return ""
	if w.lands_of(q).any(func(c):return c.id==w.realms[p.realm].capital or c.occupier!="" or w.warfare.sieges.has(c.id)):
		return ""
	var rid := w.make_independent(q,w.today,ev)
	if rid!="":
		var g := w.steppe
		var a: Dictionary = g.s.camps[p.realm]
		var b := g.herd(rid,g.herds())
		if not b.is_empty():
			b.stock = maxi(0,mini(int(a.stock/4.0),int(a.stock)-8))
			a.stock -= b.stock
			g.council.fill(q)
			w.realms[rid].title = w.by_id[w.realms[rid].capital].name+"部首领"
	return rid


func change(x: Dictionary, ev: Array) -> void:
	if x.is_empty():
		return
	var g := w.steppe
	var rid: String = x.rid
	if not w.realms.has(rid):
		return
	var p := w.ruler(rid)
	var h := g.council.state(rid)
	var n := int(x.kind)
	var previous: Dictionary = g.s.crises.get(rid,{})
	var rival := ""
	if not previous.is_empty() and w.realms.has(previous.rival):
		rival = previous.rival
		n = maxi(n,2)
	elif n>=2 and x.heir==p.id and x.rival!="":
		rival = breakaway(p,w.living.get(x.rival),ev)
		if rival!="" and rival!=rid:
			var q := w.ruler(rival)
			q.remember(p.id,"另立汗廷",-65,w.today+8*YEAR)
			g.news(rid,q.name+"据守"+w.by_id[w.realms[rival].capital].name+"，另立汗廷",ev,rival)
		else:
			rival = ""
	if n==2 and rival=="":
		n = 1
	var steward := ""
	for row in x.seats:
		if row.after>=42 and row.id!=p.id and w.living.has(row.id) and w.regency.eligible(p,w.living[row.id]):
			steward = row.id
			break
	var case := {"old":x.old,"heir":p.id,"opened":w.today,"next":w.today+90,"kind":n,"risk":x.risk,
		"rival":rival,"round":0,"pending":{},"regent":steward,"reasons":x.reasons,"left":[],"war":0,"backing":0}
	# 战事以双方部族为准，阵中换汗不能重开一场战争。
	if rival!="" and rival==previous.get("rival","") and n==2:
		case.war = previous.war
	g.s.crises.erase(rid)
	if n==3 and previous.get("war",0)!=0:
		var war := w.warfare.war_by_id(int(previous.war))
		if not war.is_empty():
			w.warfare.end_war(war,"invalid",w.today,ev)
	for item in x.parts:
		var id: String = item.id
		var t: Dictionary = g.s.tribute.get(id,{})
		if not w.realms.has(id) or id==rid:
			continue
		if n==3 or item.after<15 or id==rival:
			g.pacts.release(id,"拒绝承认新汗，当日脱离",ev)
			g.s.oaths.erase(id)
			case.left.append(id)
		elif item.after<42 and n>0:
			case.pending[id] = {"turns":0,"concession":"","value":0,"chief":w.ruler(id).id}
			if not t.is_empty():
				t.paused = true
			elif g.s.oaths.has(id):
				g.s.oaths[id].paused = true
		elif not t.is_empty():
			t.paused = false
		elif g.s.oaths.has(id):
			g.s.oaths[id].paused = false
	if n>=2:
		for uid in x.vassals:
			var lord: Person = w.living.get(uid)
			if lord==null or lord.realm!="" or lord.liege_realm!=rid or lord.id==p.id:
				continue
			if n==3 or g.council.trust(p,lord).score<12:
				var away := breakaway(p,lord,ev)
				if away!="":
					case.left.append(away)
	if n==3:
		# 绝嗣时没有候选人评分，原来的贡约和誓约也须解开。
		for id in g.pacts.followers(rid):
			g.pacts.release(id,"退出汗廷",ev)
			case.left.append(id)
		for id in g.s.oaths.keys():
			if g.s.oaths[id].to==rid:
				g.s.oaths.erase(id)
		if x.chief:
			g.dissolve(rid,ev)
		h.tier = 0
		g.s.camps[rid].stock = maxi(8,int(g.s.camps[rid].stock*0.65))
	elif n>0:
		g.s.crises[rid] = case
		h.tier = maxi(0,int(h.tier)-1)
		if x.chief:
			w.realms[rid].title = "汗位待定"
	elif x.chief:
		w.realms[rid].title = "草原大可汗"
	h.outcome = {"day":w.today,"kind":n,"who":p.id,"left":case.left.duplicate(),"pending":case.pending.size(),"reasons":x.reasons}
	var line := "%s接掌本部，%s。离去 %d 部，观望 %d 部"%[p.name,OUTCOMES[n],case.left.size(),case.pending.size()]
	g.news(rid,line,ev)
	if w.player in [x.old,p.id] and (n>0 or x.chief):
		ev.append({"type":"khan_change","person":p.id,"line":line,"why":"，".join(x.reasons),"kind":n})


func back(p: Person, x: Dictionary, id: String, yes: bool, ev: Array) -> void:
	var g := w.steppe
	if not x.pending.has(id):
		return
	x.pending.erase(id)
	if not yes:
		g.pacts.release(id,"退出汗廷",ev)
		g.s.oaths.erase(id)
		x.left.append(id)
		return
	if g.s.tribute.has(id):
		g.s.tribute[id].paused = false
	if g.s.oaths.has(id):
		g.s.oaths[id].paused = false
	x.backing += 1
	g.news(p.realm,w.realm_name(id)+"承认"+p.name+"，恢复往来",ev,id)


func concede(p: Person, rid: String, action: String, value: String, opened: int, ev: Array) -> Dictionary:
	var g := w.steppe
	var x: Dictionary = g.s.crises.get(p.realm,{})
	if not g.council.active(p) or x.get("opened",-1)!=opened or not x.pending.has(rid) or not w.realms.has(rid) or not g.council.subject(p.realm,rid):
		return Regencies.result(false,"局势已变")
	var entry: Dictionary = x.pending[rid]
	var q := w.ruler(rid)
	if entry.chief!=q.id or q.id==w.player or w.warfare.hostile(p.id,q.id):
		return Regencies.result(false,"对方已换人或两部正在交战")
	if action=="free":
		back(p,x,rid,false,ev)
		return Regencies.result(true,"允许该部自行离去")
	if entry.concession!="":
		return Regencies.result(false,"已经许诺，等待对方表态")
	if action=="pasture":
		if value not in spare(p) or not p.adult(w.today):
			return Regencies.result(false,"只能交出自己直辖的无争议牧地")
		w.transfer_county(w.by_id[value],rid,q,w.today,ev,true)
		g.herd(p.realm,g.herds())
		ev.append({"type":"pasture_grant","at":value})
		entry.value = 43
		entry.concession = "割让"+w.by_id[value].name
	elif action=="relief":
		var t: Dictionary = g.s.tribute.get(rid,{})
		if t.get("rate",0)<=2:
			return Regencies.result(false,"没有可减的岁贡")
		t.rate = 2
		entry.value = 22
		entry.concession = "此后每年只纳两份贡物"
	elif action=="stock":
		var a: Dictionary = g.s.camps[p.realm]
		var b: Dictionary = g.s.camps.get(rid,{})
		if a.stock<45 or b.is_empty() or b.stock>=85:
			return Regencies.result(false,"对方不缺牲畜或本部不足 45 头")
		a.stock -= 25
		b.stock += 25
		entry.value = 16
		entry.concession = "赠畜越冬"
	else:
		return Regencies.result(false,"无此议项")
	g.news(p.realm,w.realm_name(rid)+"所得许诺为"+entry.concession,ev,rid)
	return Regencies.result(true,"条件已兑现，等下次会盟表态")


func settle(rid: String, success: bool, ev: Array) -> void:
	var g := w.steppe
	var x: Dictionary = g.s.crises.get(rid,{})
	if x.is_empty() or not w.realms.has(rid):
		return
	var p := w.ruler(rid)
	for id in x.pending.keys():
		back(p,x,id,false,ev)
	g.s.crises.erase(rid)
	var t := g.council.state(rid)
	t.outcome.closed = w.today
	t.outcome.success = success
	if success:
		if g.s.lord==rid:
			w.realms[rid].title = "草原大可汗"
		p.prestige += 50
		g.news(rid,p.name+"获得承认，已离去的部族仍然自立",ev)
	else:
		p.prestige -= 50
		t.tier = maxi(0,int(t.tier)-1)
		if g.s.lord==rid:
			g.dissolve(rid,ev)
			if w.realms.has(x.rival) and w.realms[x.rival].government=="nomad":
				g.crown(w.ruler(x.rival))
		for id in g.pacts.followers(rid):
			g.pacts.release(id,"离开失势的汗廷",ev)
		g.news(rid,p.name+"失去拥戴，仍保留本部领地",ev)


func assemble(p: Person, opened: int, call: bool, ev: Array) -> Dictionary:
	var g := w.steppe
	var x: Dictionary = g.s.crises.get(p.realm,{})
	if not g.council.active(p) or x.get("opened",-1)!=opened or x.heir!=p.id or x.war!=0:
		return Regencies.result(false,"大会资格已变或正在争汗")
	if not call:
		settle(p.realm,false,ev)
		return Regencies.result(true,"放弃共主之争，本部仍归你")
	if not p.adult(w.today) or p.prestige<25 or w.today<x.next:
		return Regencies.result(false,"须到会期，成年并有 25 威望")
	round_at(p,x,true,ev)
	p.prestige -= 25
	return Regencies.result(true,"本次大会已结束")


func backing(p: Person, x: Dictionary) -> int:
	var c := w.steppe.council
	var score := int(x.backing)+int(p.adult(w.today))+int(p.prestige>=100)
	for i in 4:
		var q := c.seat(p,i)
		if q!=null and c.trust(p,q).score>=42:
			score += 1
	return score


func caretaker(p: Person, x: Dictionary) -> Person:
	var regent := w.regency.current(p)
	var q: Person = w.living.get(regent.get("agent",x.regent))
	return q if q!=null and w.regency.eligible(p,q) else null


func vote(p: Person, x: Dictionary, id: String, early: bool) -> int:
	var steward := caretaker(p,x)
	var support := 0
	if steward!=null:
		support = 5 if steward.opinion_of(p).total>=0 else -5
	return int(w.steppe.council.trust(p,w.ruler(id)).score)+int(x.pending[id].value)+support+int(early)*3


func round_at(p: Person, x: Dictionary, early: bool, ev: Array) -> void:
	var g := w.steppe
	x.round += 1
	x.next = w.today+180
	for id in x.pending.keys():
		if not w.realms.has(id) or not g.council.subject(p.realm,id):
			x.pending.erase(id)
			continue
		var q := w.ruler(id)
		var a: Dictionary = x.pending[id]
		a.chief = q.id
		a.turns += 1
		var score := vote(p,x,id,early)
		if score>=42:
			back(p,x,id,true,ev)
		elif score<12 or a.turns>=3 or early:
			back(p,x,id,false,ev)
	if w.realms.has(x.rival):
		if x.round>=7:
			x.rival = ""
			settle(p.realm,false,ev)
		else:
			g.news(p.realm,w.ruler(x.rival).name+"仍争汗位，拖延将使各部各自为政",ev)
		return
	x.rival = ""
	if x.pending.is_empty() and backing(p,x)>=4:
		settle(p.realm,true,ev)
	elif x.round>=6:
		settle(p.realm,false,ev)
	else:
		g.news(p.realm,"诸部尚未共推新汗，下次会期为"+GameDate.text(int(x.next)),ev)


func duel(p: Person, target: String, opened: int, ev: Array) -> Dictionary:
	var g := w.steppe
	var x: Dictionary = g.s.crises.get(target,{})
	if x.get("opened",-1)!=opened or not w.realms.has(target) or not w.realms.has(x.rival) or p.realm not in [target,x.rival] or x.war!=0:
		return Regencies.result(false,"争汗形势已变")
	var q := w.ruler(x.rival if p.realm==target else target)
	var wf := w.warfare
	var opt := wf._opt(p,q,"khan",target,[w.realms[q.realm].capital],"",15.0,"争夺诸部拥戴")
	if not g.council.active(p) or opt.truce or wf.hostile(p.id,q.id):
		return Regencies.result(false,"须由在位首领出面，两部不能有停战或战事")
	var result := wf.declare(p,opt,w.today,ev)
	if result.ok:
		x.war = wf.next_id-1
	return result


func war_end(war: Dictionary, result: String, ra: String, rd: String, ev: Array) -> void:
	var g := w.steppe
	if result in ["attacker","defender"]:
		var loser := rd if result=="attacker" else ra
		if g.s.halls.has(loser):
			var h := g.council.state(loser)
			h.losses.push_front(w.today)
			h.losses.resize(mini(h.losses.size(),3))
	if war.cb!="khan":
		return
	var x: Dictionary = g.s.crises.get(war.target,{})
	if x.get("war",-1)!=war.id or x.get("rival","")=="" or not w.realms.has(x.rival):
		return
	x.war = 0
	if result in ["attacker","defender"]:
		settle(war.target,war.target==(ra if result=="attacker" else rd),ev)
	elif result!="invalid":
		x.rival = ""
		settle(war.target,false,ev)


func monthly(ev: Array) -> void:
	var g := w.steppe
	for rid in g.s.crises.keys():
		var x: Dictionary = g.s.crises[rid]
		if not w.realms.has(rid):
			g.s.crises.erase(rid)
			continue
		var p := w.ruler(rid)
		if p.id!=x.heir:
			# 外部索位改变了本部的统治者，先前的争汗对象已经不存在。
			var battle := w.warfare.war_by_id(int(x.war))
			if not battle.is_empty():
				w.warfare.end_war(battle,"invalid",w.today,ev)
			for id in x.pending.keys():
				back(p,x,id,false,ev)
			g.s.crises.erase(rid)
			g.dissolve(rid,ev)
			continue
		for id in x.pending.keys():
			if not w.realms.has(id) or not g.council.subject(rid,id):
				x.pending.erase(id)
			elif w.ruler(id).id!=x.pending[id].chief:
				x.pending[id].chief = w.ruler(id).id
		var ai := p.id!=w.player
		if x.war!=0:
			var war := w.warfare.war_by_id(int(x.war))
			if not war.is_empty():
				if w.realms.has(x.rival):
					continue
				w.warfare.end_war(war,"invalid",w.today,ev)
			x.war = 0
		if ai and not x.pending.is_empty():
			for id in x.pending.keys():
				if x.pending[id].concession=="":
					concede(p,id,"relief","",int(x.opened),ev)
					break
		if w.realms.has(x.rival) and w.today>=x.next:
			var q := w.ruler(x.rival)
			for who: Person in [q,p]:
				if who.id!=w.player and not w.warfare.is_at_war(who.id) and w.warfare.strength(who)>=0.70*w.warfare.strength(p if who==q else q):
					if duel(who,rid,int(x.opened),ev).ok:
						break
		if x.war==0 and w.today>=x.next+90:
			round_at(p,x,false,ev)
