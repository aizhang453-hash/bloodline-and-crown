extends RefCounted
## 一家在一地的私产和人脉。官职、庄田、实际把持国府分别记录。
const YEAR:=GameDate.YEAR_DAYS
var w:World


func _init(world:World) -> void:
	w=world


func base(h:String,at:String) -> Dictionary:
	return w.orient.jp.d.get("locals",{}).get(h,{}).get(at,{})


func station(q:Person) -> String:
	var j:=w.orient.jp
	for v in j.d.get("locals",{}).get(q.house,{}).values():
		if v.who==q.id and j.province(v.at) and not w.is_landed(q) and w.service.post(q)=="":
			return v.at
	return ""


func candidate(p:Person,at:String) -> Person:
	var j:=w.orient.jp
	var v:=base(p.house,at)
	if not v.is_empty():
		return w.living.get(v.who)
	for t in j.d.terms.values():
		if t.at==at and w.living.has(t.who) and w.living[t.who].house==p.house:
			return w.living[t.who]
	for t in j.d.log:
		if t.at==at and w.living.has(t.who) and w.living[t.who].house==p.house and not w.is_landed(w.living[t.who]):
			return w.living[t.who]
	return p


func available(p:Person,q:Person,at:String) -> String:
	var j:=w.orient.jp
	if not j.houses.eligible(p) or not j.able(q) or p.house!=q.house or not j.secure(at):
		return "须由本家家主和成年亲族在安定的任所办理"
	if q==j.premier() or q==j.general() or w.is_landed(q) or j.d.bonds.has(q.id) or not q.journey.is_empty() or w.east.travelling(q):
		return "须由无地且能留居当地的家人主持"
	if w.service.post(q)!="" and j.tenure.stationed(q)!=at:
		return "须先到任，不能同时经营两个任所"
	for other in j.d.locals.get(p.house,{}).values():
		if other.at!=at and other.who==q.id:
			return "此人已驻在"+w.by_id[other.at].name
	if w.people[w.by_id[at].lord].house==p.house:
		return "此地已有本家领主"
	return ""


func settle_problem(p:Person,q:Person,at:String) -> String:
	var j:=w.orient.jp
	var why:=available(p,q,at)
	if why!="":
		return why
	if not base(p.house,at).is_empty() or q!=candidate(p,at):
		return "庄里已有主事人或人选已变"
	if not j.domains.own(p,at) or j.domains.plot(p.house,at).is_empty():
		return "先在当地置庄，登记一处田地"
	if p.gold<3:
		return "迁居须备 3 金币"
	return ""


func settle(p:Person,at:String,uid:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	var why:=settle_problem(p,q,at)
	if why!="":
		return j.result(false,why)
	var book:Dictionary=j.d.locals.get_or_add(p.house,{})
	var support:=0
	for t in j.d.log:
		if t.at==at and t.who==uid:
			support=int(t.get("support",0))
			break
	p.gold-=3
	j.d.serial+=1
	book[at]={"id":j.d.serial,"house":p.house,"at":at,"who":uid,"since":w.today,"support":support,"guards":0,
		"ties":0,"until":0,"next":0,"paid":w.today+YEAR,"shun":0,"last":"置办宅院"}
	if q.court=="":
		q.court="r:"+j.REALM
	j.note(q.name+"在"+w.by_id[at].name+"安家，卸任后仍可在庄上招人垦田",ev,p.house)
	return j.result(true,"已迁入庄园，官职照常到期")


func support(v:Dictionary) -> int:
	var t:Dictionary=w.orient.jp.d.terms.get(v.who,{})
	return int(t.support) if t.get("at","")==v.at else int(v.support)


func houses(at:String) -> Array:
	var j:=w.orient.jp
	var out:=[]
	if not j.province(at):
		return out
	var lord:Person=w.living.get(w.by_id[at].lord)
	if lord!=null:
		out.append(lord.house)
	for h in j.d.plots.get(at,{}):
		if h not in out:
			out.append(h)
	var g:Person=w.people.get(j.d.gentry.get(at,""))
	if g!=null and g.house not in out:
		out.append(g.house)
	return out


func kin(v:Dictionary) -> Person:
	var q:Person=w.living.get(v.who)
	if q==null:
		return null
	var local:=houses(v.at)
	for spouse:Person in w.wives_of(q):
		if spouse.house!=q.house and spouse.house in local:
			return spouse
	return null


func local_parent(v:Dictionary) -> Person:
	var q:Person=w.living.get(v.who)
	if q==null:
		return null
	var local:=houses(v.at)
	for id in [q.mother,q.father]:
		var adult:Person=w.living.get(id)
		if adult!=null and adult.house!=v.house and adult.house in local and w.legal_child(adult,q):
			return adult
	return null


func matches(v:Dictionary) -> Array:
	var j:=w.orient.jp
	var q:Person=w.living.get(v.who)
	var out:=[]
	if q==null or not Marriage.free_to_marry(w,q):
		return out
	for h in houses(v.at):
		if h==q.house or h==j.throne().house:
			continue
		for u:Person in w.house_members(h):
			if w.is_landed(u) or u.id==w.player or u.hostage_of!="" or not u.adult(w.today) or u.betrothed!="" or not u.journey.is_empty():
				continue
			if u.court not in ["","r:"+j.REALM,"p:"+str(w.by_id[v.at].lord)] or w.service.post(u)!="" or j.d.bonds.has(u.id):
				continue
			if Marriage.problem(w,q,u,w.today)=="":
				out.append(u)
	return out


func willing(p:Person,q:Person,u:Person) -> int:
	return int(Marriage.acceptance(w,p,q,u,w.today,q.female).total)


func allowed(p:Person,v:Dictionary,action:String) -> String:
	var j:=w.orient.jp
	if v.is_empty() or p==null or p.house!=v.house:
		return "庄园归属已变"
	var q:Person=w.living.get(v.who)
	var why:=available(p,q,v.at)
	if why!="":
		return why
	if action=="visit":
		if not Marriage.free_to_marry(w,q) or q.betrothed!="" or w.living.has(j.d.gentry.get(v.at,"")):
			return "本地已有人选，或主事人已有婚约"
		return "须备 3 金币" if p.gold<3 else ""
	if action=="marry":
		return "" if Marriage.free_to_marry(w,q) and q.betrothed=="" else "已有婚约"
	if v.next>w.today:
		return GameDate.text(v.next)+"后再办庄务"
	match action:
		"guard":
			if v.guards>=3:
				return "庄兵已有三队"
			return "募兵须备 6 金币" if p.gold<6 else ""
		"aid":
			if v.ties>=6:
				return "乡里已有六户相助"
			return "须备 4 金币" if p.gold<4 else ""
		"encroach":
			if j.domains.plot(p.house,v.at).case!="":
				return "先处理庄户诉状"
			if j.d.holds.has(v.at) or v.shun>w.today:
				return "当地正有争端，或尚在追责"
			if v.guards<1:
				return "须有一队庄兵"
			if j.houses.record(p).manors[v.at]>=3 or j.d.plots[v.at].values().reduce(func(n,l):return int(n)+int(l.fields),0)>=3:
				return "已无可围占的空地"
			return "须备 3 金币" if p.gold<3 else ""
	return "没有这项庄务"


func work(p:Person,at:String,id:int,action:String,ref:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var v:=base(p.house,at)
	if v.get("id",-1)!=id:
		return j.result(false,"主事人已变")
	var why:=allowed(p,v,action)
	if why!="":
		return j.result(false,why)
	var q:Person=w.living[v.who]
	var c:Dictionary=w.by_id[at]
	match action:
		"visit":
			# 每地只保留一名在世的本地豪族人选，不自动订婚。
			var u:=w.make_noble(q.culture,not q.female,24,w.today,q.own_rite())
			u.homeland="yamato_k"
			u.court="r:"+j.REALM
			u.note=c.name+"当地豪族出身，家中经营田地。"
			w._register(u)
			j.d.gentry[at]=u.id
			p.gold-=3
			return j.result(true,"媒人引见了"+u.name+"，可另行商议婚事")
		"marry":
			var u:Person=w.living.get(ref)
			if u==null or u not in matches(v) or willing(p,q,u)<=0 or q.betrothed!="":
				return j.result(false,"双方未能议定婚事")
			if p==w.me():
				if not w.is_player_court(q):
					return j.result(false,"此人自行决定婚事")
				var res:=w.propose(q,u,w.today,ev,q.female)
				if not res.ok:
					return res
			else:
				if w.is_player_court(u) or w.is_player_court(q):
					return j.result(false,"须由玩家主婚")
				w.marry(q,u,w.today,ev,"",q.female)
			v.ties=mini(6,v.ties+1)
			v.last="与"+w.house_name(u.house)+"结亲"
			j.note(q.name+"在"+c.name+v.last+"，姻亲愿协助经营庄田",ev,p.house)
			return j.result(true,"姻亲可支援庄兵，双方子女仍按家法继承")
		"guard":
			p.gold-=6
			v.guards+=1
			v.last="招募一队庄兵"
		"aid":
			p.gold-=4
			v.ties=mini(6,v.ties+2)
			c.mood=minf(100,c.mood+4)
			v.last="出粮赈济，乡里来投"
		"encroach":
			var l:=j.domains.plot(p.house,at)
			for idx in j.domains.strips(at).size():
				if j.domains.holder(at,idx)=="":
					p.gold-=3
					j.houses.record(p).manors[at]+=1
					l.lots.append(idx)
					l.fields=l.lots.size()
					l.squat=idx
					l.case=p.id
					l.kind="normal"
					v.ties=maxi(0,v.ties-2)
					c.control=maxf(0,c.control-8)
					c.mood=maxf(-100,c.mood-12)
					v.last="围占"+j.domains.strips(at)[idx]+"，庄户已告到国府"
					j.change(-1,5)
					break
	v.next=w.today+90
	w.land.refresh(c)
	j.note(q.name+"在"+c.name+v.last,ev,p.house)
	return j.result(true,v.last)


func strength(v:Dictionary) -> int:
	var j:=w.orient.jp
	var q:Person=w.living.get(v.who)
	if q==null or q.house!=v.house or not j.province(v.at) or q.prisoner_of!="" or q.hostage_of!="" or q.clergy:
		return 0
	var l:=j.domains.plot(v.house,v.at)
	var captains:=0
	for uid in j.s.houses.get(v.house,{}).get("retainers",[]):
		if w.living.has(uid) and j.d.bonds.get(uid,{}).get("loyal",0)>=50:
			captains+=1
	var backing:=int(l.get("fields",0))*5+int(v.guards)*12+int(v.ties)*3+mini(12,support(v)*2)
	var skill:=mini(9,q.skill("martial",w.today)/2) if q.adult(w.today) else -9
	var dispute:=8 if l.get("case","")!="" else 0
	var ties:=12 if kin(v)!=null else (6 if local_parent(v)!=null else 0)
	return maxi(0,backing+skill-dispute+captains*3+ties)


func upkeep(ev:Array) -> void:
	var j:=w.orient.jp
	for h in j.d.locals.keys():
		var p:=j.houses.head(h)
		for v in j.d.locals[h].values():
			if p==null or not j.province(v.at) or j.domains.plot(h,v.at).is_empty() or w.people[w.by_id[v.at].lord].house==h:
				j.d.locals[h].erase(v.at)
				continue
			if v.paid>w.today:
				continue
			v.paid=w.today+YEAR
			var due:=int(v.guards)*2
			var kept:=clampi(int(p.gold/2),0,int(v.guards))
			if due>p.gold and int(v.guards)>kept:
				j.note(w.by_id[v.at].name+"庄兵缺饷，部分人离开了",ev,h)
				v.guards=kept
			p.gold-=kept*2
			if kin(v)!=null:
				v.ties=mini(6,v.ties+1)
		if j.d.locals[h].is_empty():
			j.d.locals.erase(h)
