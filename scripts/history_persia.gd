extends RefCounted
## 年表只发起提议。请任要经由本局驿路、持有人、岁贡与正式答复。
const PLAN:={
	"rh_879_zarang":["tribute","纳贡请任"],
	"rh_885_baghdad":["withdraw","撤回敕书"],
	"rh_885_bukhara":["league","向呼罗珊邀约"],
	"rh_888_zarang":["tribute","重请敕书"],
	"rh_892_bukhara":["honor","奉名请任"]
}


static func blocked(why:String) -> Dictionary:
	return {"active":false,"result":why}


static func evaluate(w:World,item:Dictionary,_day:int,_ev:Array,_state:Dictionary) -> Dictionary:
	var g:=w.east.struggle.office
	var plan:Array=PLAN[item.id]
	var kind:String=plan[0]
	var at:String=item.places[0]
	var p:=g.ruler(w.by_id[at].holder)
	if not g.able(p):
		return blocked("当地没有可以主持交涉的独立领主")
	var rid:String=w.by_id[item.places[1]].holder if kind in ["league","withdraw"] else "abbasid"
	var other:=g.ruler(rid)
	if other==null or p==other:
		return blocked("两地没有分立的朝廷")
	var text:String
	var tip:String
	var price:=0
	var doc_id:=-1
	if kind=="withdraw":
		var doc:=g.patent(rid)
		if p.realm!="abbasid" or not g.safe(at,p.realm) or doc.get("kind","")!="tribute" or doc.get("at","")!=item.places[1]:
			return blocked("巴格达一方没有可撤回的锡斯坦纳贡敕书")
		var why:=g.cancel_reason(p,doc)
		if why!="":
			return blocked(why)
		doc_id=doc.id
		text="朝臣请"+p.name+"撤回给"+other.name+"的敕书"
		tip="花 20 威望，失去后续岁贡。两家失和，地方自立声势上升。"
	else:
		if item.id=="rh_888_zarang" and not g.state().issued.has(p.realm+"/"+at):
			return blocked("本局此地未曾受纳贡敕书，无从复授")
		var why:=g.problem(p,rid,kind,at)
		if why!="":
			return blocked(why)
		price=9 if kind=="tribute" else 3
		text="%s拟向%s派使，路程约 %d 日"%[p.name,other.name,g.days(at,w.east.capital(other))]
		tip="先付使费 3 金币。"+g.terms(kind)+"。须等对方答复。"
	return {"active":true,"who":p.id,"county":at,"sender":p.id,"other":other.id,"target":rid,"office":kind,
		"serial":doc_id,"ruler_only":true,"result":text,"scene":item.scene,"ai":"proceed",
		"options":[{"key":"wait","label":"维持原状" if kind=="withdraw" else "暂不派使","tip":"不改变两家原有关系。","gold":0},
			{"key":"proceed","label":plan[1],"tip":tip,"gold":price}]}


static func choose(w:World,e:Dictionary,key:String,p:Person,_day:int,ev:Array,_state:Dictionary) -> String:
	if p.id!=e.sender or w.rules.timeline!="historical":
		return ""
	if key=="wait":
		return "维持原状" if e.office=="withdraw" else "暂不派使"
	var g:=w.east.struggle.office
	var q:=g.ruler(e.target)
	var target:String=w.chronicle.by_id[e.id].places[1]
	if q==null or q.id!=e.other or not g.safe(e.county,p.realm) or (e.office in ["withdraw","league"] and w.by_id[target].holder!=e.target):
		return p.name+"撤回原议，当事人或治所已经改变"
	var r:Dictionary
	if e.office=="withdraw":
		r=g.cancel(p,e.target,e.serial,ev)
	else:
		r=g.send(p,e.target,e.office,ev,e.county,e.id)
	if not r.ok:
		return p.name+"未能办理，"+r.text
	return r.text if e.office=="withdraw" else p.name+"派使者前往"+w.by_id[w.east.capital(q)].name
