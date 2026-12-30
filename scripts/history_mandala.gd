extends RefCounted
## 地名决定本局的发书人和收书人。年表能促成遣使，不能替收书人答应条件。
const MISSIONS := {
	"rh_1296_west_lake":["wenzhou","west_lake","visit","遣使通商"],
	"rh_1371_mekong_t":["mekong_t","guangzhou","gift","进献方物"],
	"rh_1383_guangzhou":["guangzhou","harihara","seal","颁发勘合"],
	"rh_1414_harihara":["harihara","guangzhou","aid","遣使求援"]
}


static func evaluate(w:World,item:Dictionary,day:int,_ev:Array,_state:Dictionary) -> Dictionary:
	var g:=w.orient.sea
	var row:Array=MISSIONS[item.id]
	var origin:String=row[0]
	var target:String=row[1]
	var kind:String=row[2]
	var p:=g.sovereign(g.holder(origin))
	var q:=g.sovereign(g.holder(target))
	if p==null or q==null or p==q:
		return {"active":false,"result":"两地已无可以互通国书的两座朝廷"}
	var war_id:=-1
	if kind=="aid":
		war_id=g.defending(p,q.id).get("id",-1)
		if war_id<0:
			return {"active":false,"result":"真腊一带没有需要外廷调停的对外防御战"}
	var why:=g.problem(p,target,kind,origin,war_id,item.id)
	if why!="":
		return {"active":false,"result":why}
	var face:=p
	if item.has("person"):
		face=w.chronicle._actor(w,item,w.by_id[origin],day)
		if face==null or face.prisoner_of!="":
			return {"active":false,"result":"原定的随员无法出行"}
	var bill:=g.fee(kind,p.realm,q.realm)
	var price:=bill+(4 if kind=="gift" else 0)
	var tip:=g.description(kind)+"。"+("另付使费 %d 金币。"%bill if bill>0 else "")+"须等对方答复。"
	var note:="%s拟从%s遣使去%s，路程约 %d 日"%[p.name,w.by_id[origin].name,w.by_id[target].name,g.path_days(origin,target)]
	return {"active":true,"who":face.id,"county":origin,"origin":origin,"target":target,"sender":p.id,"peer":q.id,
		"purpose":kind,"war_id":war_id,"fee":bill,"ruler_only":true,"result":note,"scene":item.scene,"ai":"send",
		"options":[{"key":"wait","label":"暂不派使","tip":"不动用府库，也不改变两国关系。","gold":0},
			{"key":"send","label":row[3],"tip":tip,"gold":price}]}


static func choose(w:World,e:Dictionary,key:String,p:Person,_day:int,ev:Array,_state:Dictionary) -> String:
	if p.id!=e.sender or w.rules.timeline!="historical":
		return ""
	if key=="wait":
		return "暂不派使"
	var g:=w.orient.sea
	var peer:=g.sovereign(g.holder(e.target))
	var face:Person=w.living.get(e.who)
	if peer==null or peer.id!=e.peer or face==null or face.prisoner_of!="" or g.fee(e.purpose,p.realm,peer.realm)!=e.fee:
		return p.name+"撤回原议，出使条件已经改变"
	var sent:=g.send(p,e.target,e.purpose,ev,e.origin,e.war_id,e.id)
	if not sent.ok:
		return p.name+"未能派使，"+sent.text
	return p.name+"派使者前往"+w.by_id[e.target].name
