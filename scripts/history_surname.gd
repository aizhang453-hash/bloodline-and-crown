extends RefCounted
## 唐廷赐姓。沿用原来的家族编号，不改父母、所属王朝、封地或继承顺序。
const YEAR:=GameDate.YEAR_DAYS
const COST:=20


static func emperor(w:World) -> Person:
	var rid:String=w.orient.s.mandate
	if rid=="" or not w.realms.has(rid) or not w.by_id.has("changan") or w.by_id.changan.holder!=rid:
		return null
	return w.ruler(rid)


static func place(w:World,p:Person) -> String:
	var post:=w.service.post(p)
	return post if post!="" else w.activities.home(p)


static func title(w:World,k:Person,at:String) -> String:
	var surname:=w.house_name(k.house).trim_suffix("家族").trim_suffix("氏")
	# 自建君主按其填写的家名，保留复姓。唐李家在原开局显示为李家族。
	return w.by_id[at].name+surname+"氏"


static func problem(w:World,k:Person,p:Person,at:String) -> String:
	if k==null or emperor(w)!=k or not k.alive or not k.adult(w.today) or k.prisoner_of!="":
		return "须有成年且自由的长安天子"
	if p==null or not p.alive or not p.adult(w.today) or p.prisoner_of!="" or p.hostage_of!="" or p.realm!="":
		return "须由成年且自由的地方臣属受赐"
	if not w.by_id.has(at) or w.by_id[at].holder!=k.realm or not w.orient.bureau(at):
		return "须在朝廷辖下的中原任职"
	var c:Dictionary=w.by_id[at]
	if c.lord!=p.id and w.service.post(p)!=at:
		return "须实际领有此地或在此任官"
	if c.occupier!="" or w.warfare.sieges.has(at) or w.warfare.hostile(k.id,p.id):
		return "驻地遭围、被占或正在与朝廷交战"
	if not w.houses.has(p.house) or w.dynasties.house_head(p.house)!=p or w.dynasties.same(k.house,p.house):
		return "须由异姓家主受赐"
	if w.houses[p.house].has("bestowal"):
		return "此家已受赐姓"
	if p.skill("martial",w.today)<8 and int(w.service.s.merit.get(p.id,0))<20:
		return "须有军事 8 或累积 20 功绩"
	if k.prestige<COST:
		return "朝廷须有 20 威望"
	return ""


static func refusal(w:World,k:Person,p:Person) -> String:
	if w.player!=k.id and k.opinion_of(p).total < -35:
		return "朝廷不信任这位臣属"
	if w.player!=p.id and p.opinion_of(k).total < -35:
		return p.name+"不愿改用朝廷赐姓"
	return ""


static func grant(w:World,k:Person,p:Person,at:String,ev:Array) -> Dictionary:
	var why:=problem(w,k,p,at)
	if why!="":
		return Regencies.result(false,why)
	why=refusal(w,k,p)
	if why!="":
		return Regencies.result(false,why)
	var hs:Dictionary=w.houses[p.house]
	var original:String=hs.name
	k.prestige-=COST
	p.prestige+=30
	hs.bestowal={"former":original,"by":k.id,"who":p.id,"at":at,"day":w.today}
	hs.name=title(w,k,at)
	p.remember(k.id,"赐姓之恩",25,w.today+8*YEAR,true)
	k.remember(p.id,"受赐家门",12,w.today+8*YEAR,true)
	var line:String=k.name+"赐姓，"+original+"改称"+hs.name
	w.orient.news(line,ev if w.player in [k.id,p.id] else [])
	return Regencies.result(true,line)


static func evaluate(w:World,item:Dictionary,_day:int,_ev:Array,_state:Dictionary) -> Dictionary:
	var at:String=item.places[0]
	var k:=emperor(w)
	var p:Person=w.living.get(w.by_id[at].lord)
	var office:Person=w.living.get(w.service.s.seats.get(at,{}).get("who",""))
	if office!=null and (office.id==w.player or problem(w,k,p,at)!="") and problem(w,k,office,at)=="":
		p=office
	var why:=problem(w,k,p,at)
	if why!="":
		return {"active":false,"result":why}
	var recipient:=w.player==p.id
	if recipient and refusal(w,k,p)!="":
		return {"active":false,"result":refusal(w,k,p)}
	var actor:=p if recipient else k
	var label:="接受赐姓" if recipient else "赐予国姓"
	var text:=k.name+"拟赐"+p.name+"一家新姓，称"+title(w,k,at)
	return {"active":true,"decision_by":actor.id,"who":actor.id,"grantor":k.id,"recipient":p.id,"house":p.house,
		"county":at,"scene":item.scene,"result":text,"ai":"proceed",
		"options":[{"key":"wait","label":"保留原姓" if recipient else "暂不赐姓","gold":0,"tip":"仍用原家名。"},
			{"key":"proceed","label":label,"tip":"朝廷付 20 威望，受赐者得 30 威望。增进交情，血亲和继承仍照原例。","gold":0}]}


static func choose(w:World,e:Dictionary,key:String,actor:Person,_day:int,ev:Array,_state:Dictionary) -> String:
	if w.rules.timeline!="historical" or actor.id!=e.decision_by:
		return ""
	if key=="wait":
		return "保留原姓"
	var k:Person=w.living.get(e.grantor)
	var p:Person=w.living.get(e.recipient)
	if p==null or p.house!=e.house:
		return "原议作罢，受赐之家有变"
	var r:=grant(w,k,p,e.county,ev)
	return r.text if r.ok else "未能赐姓，"+r.text


static func submit(ev:Array,w:World,actor:Person,k:Person,p:Person,at:String) -> Dictionary:
	if w.me()!=actor or actor not in [k,p]:
		return Regencies.result(false,"经办人已变")
	return grant(w,k,p,at,ev)


static func rows(menu:CampaignPanel) -> Array:
	var w:=menu.w
	var k:=emperor(w)
	var h:=menu.h
	menu.win.summary="朝廷赐姓    受赐者须为异姓家主，军事达 8 或功绩达 20"
	var out:=[menu.link("返回朝政","book","查看地方政务","orient",2)]
	if k==null:
		out.append(menu.note("天命未定","throne","须有掌握长安的天子"))
	elif h==k:
		var seen:={}
		for c in w.orient.central(k.realm):
			for id in [c.lord,w.service.s.seats.get(c.id,{}).get("who","")]:
				var q:Person=w.living.get(id)
				if q==null or q==h or seen.has(id) or not w.orient.bureau(c.id):
					continue
				seen[id]=true
				var why:=problem(w,k,q,c.id)
				var desc:String=w.house_name(q.house)+"改称"+title(w,k,c.id)+"，花 20 威望"
				var row:=menu.button("赐姓给"+q.name,"quill",desc,why,submit.bind(w,h,k,q,c.id),true)
				row.person=q
				out.append(row)
		if out.size()==1:
			out.append(menu.note("暂时无人","book","暂无在任的地方臣属"))
	elif w.houses.has(h.house) and w.houses[h.house].has("bestowal"):
		var record:Dictionary=w.houses[h.house].bestowal
		out.append(menu.note(w.house_name(h.house),"quill",record.former+"于"+GameDate.text(int(record.day))+"受赐"))
	else:
		var at:=place(w,h)
		var desc:="须得朝廷认可，家谱和继承顺序不变"
		if w.by_id.has(at):
			desc="请改称"+title(w,k,at)+"，须得朝廷认可，家谱不变"
		out.append(menu.button("请赐国姓","quill",desc,problem(w,k,h,at),submit.bind(w,h,k,h,at),true))
	return out
