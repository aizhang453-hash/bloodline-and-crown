extends RefCounted
## 史书提供时机。立约、出行、履约和退费由营地自身办理。
const TERMS:={"rh_868_zarang":"verse","rh_885_chichester":"read"}


static func evaluate(w:World,item:Dictionary,_day:int,_events:Array,_state:Dictionary)->Dictionary:
	var at:String=item.places[0]
	var from:String=item.places[1]
	var k:=w.ruler(w.by_id[at].holder)
	var b:=w.service.patron
	var kind:String=TERMS[item.id]
	var terms:Array=b.TERMS[kind]
	var why:=b.host_problem(k,at)
	if why!="":
		return {"active":false,"result":why}
	# 在约定的会面地或寻访地可以接下差事。旁观时由当地另请行脚文士。
	var p:Person
	var loc:String=w.service.camp(w.me()).get("at","")
	if loc in item.places or (kind=="read" and loc=="dyfed"):
		if b.problem(k,w.me(),at,loc,kind)=="":
			p=w.me()
			from=loc
	why=b.problem(k,p,at,from,kind)
	if why!="":
		return {"active":false,"result":why}
	var lang:String=Cultures.LANGUAGES.get(b.language(k,kind),"当地话")
	var lead:String=k.name+"要请人用"+lang+"写一篇颂辞" if kind=="verse" else k.name+"想请学者用"+lang+"讲读半年，期满可返乡"
	var detail:String="先留出 %d 金币，办完后东家得到%s。"%[terms[2],"25 威望" if kind=="verse" else "200 学识经验"]
	var actor:=k
	if p!=null:
		actor=p
		var trip:=w.service.company.route(p,from,at,kind=="read")
		detail="用粮 %d 份，路上 %d 天，在任 %d 天。交差得 %d 金币和 15 威望。"%[trip.food,trip.days*(2 if kind=="read" else 1),terms[1],terms[2]]
	var label:String="应下聘约" if p!=null else ("延请文士" if kind=="verse" else "约定半年讲席")
	return {"active":true,"decision_by":actor.id,"who":actor.id,"host":k.id,"traveller":p.id if p!=null else "",
		"county":at,"origin":from,"scene":item.scene,"result":lead,"ai":"accept",
		"options":[{"key":"wait","label":"婉拒聘请" if p!=null else "暂不延请","gold":0,"tip":"双方保留钱粮。"},
			{"key":"accept","label":label,"tip":detail,"gold":terms[2] if p==null else 0}]}


static func choose(w:World,e:Dictionary,key:String,actor:Person,_day:int,_events:Array,_state:Dictionary)->String:
	if w.rules.timeline!="historical" or actor.id!=e.decision_by:
		return ""
	if key=="wait":
		return "婉拒聘请" if e.traveller!="" else "暂不延请"
	var k:Person=w.living.get(e.host)
	var p:Person=w.living.get(e.traveller)
	if e.traveller!="" and p==null:
		return "作罢，文士已故"
	var r:=w.service.patron.commission(k,p,e.county,e.origin,TERMS[e.id],e.id)
	return "立下聘约，"+r.text if r.ok else "未能立约，"+r.text
