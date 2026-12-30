extends RefCounted
## 贡部仍由自己的首领统治。停战期限、贡献和保护分开记录。
const YEAR := GameDate.YEAR_DAYS
var w: World


func _init(world: World) -> void:
	w = world


func followers(rid: String) -> Array:
	var s := w.steppe.s
	var ids := []
	for id in s.tribute:
		if s.tribute[id].to==rid and w.realms.has(id):
			ids.append(id)
	return ids


func bind_tribute(rid: String, to: String, protect: bool, rate := 5) -> void:
	var s := w.steppe.s
	s.oaths.erase(rid)
	var kind := "stock" if w.realms[rid].government=="nomad" else "gold"
	s.tribute[rid] = {"to":to,"kind":kind,"rate":rate,"protect":protect,"lock":w.today+5*YEAR,
		"since":w.today,"paused":false,"last":-1,"arrears":0,"paid":0}
	w.warfare.set_truce(rid,to,w.today+5*YEAR)


func unit(t: Dictionary) -> String:
	return "头牲畜" if t.kind=="stock" else "金币"


func available(p: Person, rid: String, protect: bool) -> String:
	var g := w.steppe
	if not g.council.active(p) or not p.adult(w.today) or not w.realms.has(rid) or rid==p.realm:
		return "须由成年首领与他部议约"
	var q := w.ruler(rid)
	if q.id==w.player or not q.adult(w.today) or q.prisoner_of!="":
		return "对方无法应允"
	if g.s.tribute.has(rid) or g.s.tribute.has(p.realm) or not followers(rid).is_empty():
		return "已有宗主或属部"
	var oath: Dictionary = g.s.oaths.get(rid,{})
	if (oath.get("until",0)>w.today and (oath.to!=p.realm or oath.get("paused",false))) or g.s.oaths.get(p.realm,{}).get("until",0)>w.today or g.s.crises.has(p.realm) or g.s.crises.has(rid):
		return "另有誓约或汗位未定"
	var warden := g.council.state(p.realm)
	var reach := 65+25*int(warden.tier)
	if w.warfare.days_between(w.realms[p.realm].capital,w.realms[rid].capital)>reach:
		return "超出使者行程"
	if w.warfare.is_at_war(p.id) or w.warfare.is_at_war(q.id):
		return "须两国太平"
	if q.realm==g.s.lord or p.prestige<25:
		return "对方是大汗，或威望不足 25"
	var stance := 15*int(protect)+15*int(g.supporter(rid)==p.realm)
	if g.council.trust(p,q).score+stance<53:
		return "对方不肯接受，可改善关系或提供保护"
	return ""


func offer(p: Person, rid: String, protect: bool, expected: String) -> Dictionary:
	if not w.realms.has(rid) or w.ruler(rid).id!=expected:
		return Regencies.result(false,"对方已经换人")
	var why := available(p,rid,protect)
	if why!="":
		return Regencies.result(false,why)
	p.prestige -= 25
	bind_tribute(rid,p.realm,protect,4 if protect else 6)
	return Regencies.result(true,"贡约成立，停战五年，换汗后仍可继承")


func release(rid: String, why: String, events: Array) -> void:
	var g := w.steppe
	var t: Dictionary = g.s.tribute.get(rid,{})
	if t.is_empty():
		return
	g.s.tribute.erase(rid)
	var x: Dictionary = g.s.crises.get(t.to,{})
	if not x.is_empty():
		x.pending.erase(rid)
	if w.realms.has(rid) and w.realms.has(t.to):
		w.ruler(t.to).remember(w.ruler(rid).id,"贡约结束",-20,w.today+3*YEAR)
		g.news(t.to,w.realm_name(rid)+why,events,rid)


func alter(p: Person, id: String, action: String, when: int, ev: Array) -> Dictionary:
	var g := w.steppe
	var t: Dictionary = g.s.tribute.get(id,{})
	if t.is_empty() or t.since!=when or not w.realms.has(id) or not w.realms.has(t.to) or not p.alive or p.prisoner_of!="" or p.realm not in [t.to,id] or w.ruler(p.realm)!=p:
		return Regencies.result(false,"贡约已变")
	if action=="exit":
		if p.realm==id:
			if t.lock>w.today or p.prestige<45:
				return Regencies.result(false,"停战期满后可花 45 威望退出")
			p.prestige -= 45
		release(id,"脱离贡约",ev)
		return Regencies.result(true,"双方解除贡约，原有停战保留")
	if p.realm!=t.to or t.paused or action!="reduce" or t.rate<=2:
		return Regencies.result(false,"无法继续减贡")
	t.rate = maxi(2,int(t.rate)-2)
	w.ruler(id).remember(p.id,"减免岁贡",15,w.today+5*YEAR)
	return Regencies.result(true,"本约每年少纳两份，换代后照旧")


func collect(ev: Array) -> void:
	var g := w.steppe
	var year := int(GameDate.from_day(w.today)[0])
	for id in g.s.tribute.keys():
		var t: Dictionary = g.s.tribute[id]
		if not w.realms.has(id) or not w.realms.has(t.to) or w.realms[t.to].government!="nomad":
			release(id,"贡约中止",ev)
			continue
		var q := w.ruler(id)
		var p := w.ruler(t.to)
		if w.warfare.hostile(q.id,p.id):
			release(id,"与宗主交战，贡约中止",ev)
			continue
		if t.paused or int(t.last)>=year:
			continue
		t.last = year
		t.paid = 0
		var dest: Dictionary = g.s.camps.get(t.to,{})
		var src: Dictionary = g.s.camps.get(id,{})
		if dest.is_empty():
			continue
		if w.today>=t.lock and q.id!=w.player and (g.council.trust(p,q).score<24 or t.arrears>=2):
			release(id,"因积怨或无力纳贡而退出",ev)
			continue
		if t.kind=="stock":
			if not src.is_empty() and src.stock>=int(t.rate)+20:
				src.stock -= int(t.rate)
				dest.stock += int(t.rate)
				t.paid = t.rate
		elif q.gold>=int(t.rate):
			q.gold -= int(t.rate)
			p.gold += int(t.rate)
			t.paid = t.rate
		t.arrears = 0 if t.paid>0 else int(t.arrears)+1
		var line := "交来 %d %s"%[t.paid,unit(t)] if t.paid>0 else "无力缴纳今年的岁贡"
		g.news(t.to,w.realm_name(id)+line,ev,id)


func protect_call(war: Dictionary, ev: Array) -> void:
	var q: Person = w.living.get(war.defender)
	var att: Person = w.living.get(war.attacker)
	if q==null or att==null:
		return
	var g := w.steppe
	for rid in [q.realm,att.realm]:
		var t: Dictionary = g.s.tribute.get(rid,{})
		if t.is_empty() or not w.realms.has(t.to):
			continue
		var p := w.ruler(t.to)
		if p==q or p==att:
			release(rid,"与宗主交战，贡约中止",ev)
		elif rid==q.realm and t.protect and not t.paused and w.warfare.side(war,p.id)==0:
			if p.id==w.player:
				if not ev.any(func(e):return e.type=="ally_call" and e.war==war.id and e.ally==p.id):
					ev.append({"type":"ally_call","war":war.id,"ally":p.id,"leader":q.id,"side":-1,"day":w.today,"tribute":true})
			elif w.warfare.ally_accepts(p,q,-1):
				w.warfare.join(war,p,-1)
			else:
				q.remember(p.id,"未履行保护承诺",-45,w.today+5*YEAR)
