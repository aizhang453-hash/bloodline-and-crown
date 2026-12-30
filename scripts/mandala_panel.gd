extends RefCounted
## 所有答复都针对来函编号，发信前再核验治所与费用。
const Sea:=preload("res://scripts/mandala.gd")
var menu:CampaignPanel
var w:World
var h:Person
var g:Sea
var win:Dictionary
var s:Dictionary


func _init(panel:CampaignPanel) -> void:
	menu=panel
	w=menu.w
	h=menu.h
	g=w.orient.sea
	win=menu.win
	s=g.state()


func back() -> Dictionary:
	return menu.link("回到贡使","book","查看来信、贡约与各国往来","orient",4)


func rows() -> Array:
	var detail:String=win.get("detail","")
	if detail.begins_with("reply:"):
		var m:Dictionary=s.letters.get(detail.trim_prefix("reply:"),{})
		if not m.is_empty() and m.stage=="answer" and m.to==h.id:
			return answer(m)
	if detail.begins_with("court:"):
		var at:=detail.trim_prefix("court:")
		if at in g.SEATS and g.holder(at)!=h.realm and g.sovereign(g.holder(at))!=null and g.seat(h.realm)!="":
			return audience(at)
	if detail=="letters":
		return records()
	var out:=[]
	var local:=g.able(h) and g.seat(h.realm)!=""
	var count:=0
	for m in s.letters.values():
		if m.to==h.id and m.stage=="answer":
			var label:String=w.by_id[m.origin].name+"来使"+g.TITLES[m.kind]
			out.append(menu.link(label,"quill",GameDate.text(m.due)+"前答复，逾期作罢","orient",4,"reply:"+str(int(m.id))))
			count+=1
	win.summary="南方贡使    待答 %d 封    吴哥庙城影响 %d / 100"%[count,w.orient.s.influence]
	for doc in s.pacts.values():
		if not g.active(doc) or h.realm not in [doc.ra,doc.rb]:
			continue
		var client:bool=h.realm==doc.ra
		var at:String=doc.target if client else doc.origin
		var side:String="向"+w.by_id[at].name+"进贡" if client else "庇护"+w.by_id[at].name
		var terms:="已交 %d 期，%s期满"%[doc.paid,GameDate.text(doc.until)]
		if doc.breach:
			terms="庇护方失约，已停缴贡金" + ("，可离约或转投他国" if client else "")
		elif doc.has("grace"):
			terms="欠缴 3 金币，须在"+GameDate.text(doc.grace)+"前付清"
		elif client and not g.defending(h).is_empty():
			terms="本国正遭进攻，可查阅求援条件"
		out.append(menu.link(side,"banner",terms,"orient",4,"court:"+at))
	for m in s.letters.values():
		if h.id==m.by or (m.kind=="peace" and m.client==h.realm):
			var eta:=("将抵达" if m.stage=="travel" else "前等候答复")
			out.append(menu.note(g.SUBJECTS[m.kind]+"送往"+w.by_id[m.target].name,"quill",GameDate.text(m.due)+eta))
	if local:
		if g.holder("harihara")==h.realm:
			out.append(menu.link("营建蓄水池","wheat","庙城影响增加 12，达到 40 可用影响促成互市或招请入贡","orient",2))
		for at in g.targets(h):
			var q:=g.sovereign(g.holder(at))
			if q==null:
				continue
			var n:=g.path_days(g.seat(h.realm),at)
			var info:="约 %d 日可达"%n if n>0 else "路途不通"
			if g.has_seal(h.realm,q.realm):
				info+="，有勘合"
			if g.active(s.markets.get(g.key(h.realm,q.realm),{})) or g.legacy(h.realm,q.realm):
				info+="，已互市"
			var row:=menu.link("出使"+w.by_id[at].name,"quill",w.realm_name(q.realm)+" "+q.name+"    "+info,"orient",4,"court:"+at)
			row.person=q
			out.append(row)
	else:
		out.append(menu.note("南方贡道","banner","沿线有治所的成年独立领主可派遣使者，双方各自治国"))
	out.append(menu.link("使团往来","book","查阅各国贡约、互市、勘合与近来的消息","orient",4,"letters"))
	return out


func records() -> Array:
	win.summary="南方诸国的往来"
	var out:=[back()]
	for kind in ["pacts","markets","seals"]:
		for doc in s[kind].values():
			if not g.active(doc):
				continue
			var terms:="到"+GameDate.text(doc.until)
			var route:String=w.realm_name(doc.ra)+"与"+w.realm_name(doc.rb)
			if kind=="pacts":
				route=w.realm_name(doc.ra)+"向"+w.realm_name(doc.rb)+"进贡"
				terms+="，失约停贡" if doc.breach else "，已交 %d 金币"%(doc.paid*g.DUES)
			else:
				route+="互市" if kind=="markets" else "互验勘合"
			out.append(menu.note(route,"banner",terms))
	for m in s.letters.values():
		out.append(menu.note(w.by_id[m.origin].name+"致"+w.by_id[m.target].name,"quill",g.SUBJECTS[m.kind]+("在途" if m.stage=="travel" else "待答")))
	for line in s.log:
		out.append(menu.note(GameDate.text(line.day),"book",line.text))
	if out.size()==1:
		out.append(menu.note("尚无来往","quill","使者启程后，可在这里查看去向和结果"))
	return out


static func dispatch(ev:Array,sea:Sea,ruler:Person,at:String,kind:String,peer:String,cost:int,war:int,origin:String) -> Dictionary:
	var q:=sea.sovereign(sea.holder(at))
	if ruler!=sea.w.me() or q==null or peer!=q.id or sea.fee(kind,ruler.realm,q.realm)!=cost:
		return Regencies.result(false,"出使条件有变，请重新查阅")
	return sea.send(ruler,at,kind,ev,origin,war)


func offer(at:String,kind:String,war:=-1,origin:="") -> Dictionary:
	var q:=g.sovereign(g.holder(at))
	if origin=="":
		origin=g.seat(h.realm)
	var bill:=g.fee(kind,h.realm,q.realm)
	var title:String=g.TITLES[kind]
	var cost:="使费 %d 金币。"%bill if bill>0 else ""
	if kind=="market":
		title="庙城互市"
		cost="用 10 影响。"
	var why:=g.problem(h,at,kind,origin,war)
	var icon:="banner" if kind in g.CONTRACT or kind=="aid" else ("coins" if kind in ["market","visit","gift"] else "quill")
	var row:=menu.button(title,icon,cost+g.description(kind),why,dispatch.bind(g,h,at,kind,q.id,bill,war,origin),kind in g.CONTRACT or kind=="aid")
	if why=="":
		var value:=g.outlook(h,at,kind,origin)
		var attitude:="有望谈成" if value>=10 else ("尚可一试" if value>=0 else "对方不大情愿")
		row.name+="    "+attitude
		row.tip=row.desc+"\n使者抵达时会重新核对交情、路程、庙城影响和勘合。"
	return row


static func dissolve(ev:Array,sea:Sea,ruler:Person) -> Dictionary:
	return sea.calendar.drop(ruler,ev) if ruler==sea.w.me() else Regencies.result(false,"主君已变")


func audience(at:String) -> Array:
	var q:=g.sovereign(g.holder(at))
	var pair:=g.key(h.realm,q.realm)
	var n:=g.path_days(g.seat(h.realm),at)
	win.summary="出使%s    路程约 %d 日    对方好感 %+d    府库 %d 金币"%[w.by_id[at].name,n,q.opinion_of(h).total,int(h.gold)]
	var out:=[back()]
	var doc:=g.pact(h.realm)
	if doc.get("patron","")==q.realm:
		if doc.breach:
			out.append(menu.button("解除贡约","banner","停止进贡，原停战期限不变。也可以直接改投他国","",dissolve.bind(g,h),true))
		else:
			var war:=g.defending(h,q.id)
			if war.is_empty():
				out.append(menu.note("庇护生效中","banner","遭外敌进攻时可求援，每场战事一次"))
			else:
				out.append(offer(doc.target,"aid",war.id,doc.origin))
	for m in s.letters.values():
		if g.key(m.ra,m.rb)!=pair or m.kind in g.RELIEF:
			continue
		if m.stage=="answer" and m.to==h.id:
			out.append(menu.link("查看国书","quill",GameDate.text(m.due)+"前答复","orient",4,"reply:"+str(int(m.id))))
		else:
			var state:="预计 "+GameDate.text(m.due)+" 抵达" if m.stage=="travel" else "等候对方答复"
			out.append(menu.note(g.SUBJECTS[m.kind]+"已送出","quill",state))
		return out
	var market:Dictionary=s.markets.get(pair,{})
	if g.active(market):
		out.append(menu.note("两国互市","coins","已结算 %d 次，%s到期"%[market.paid,GameDate.text(market.until)]))
	elif g.holder("harihara")==h.realm:
		out.append(offer(at,"market"))
	else:
		out.append(offer(at,"visit"))
	out.append(offer(at,"gift"))
	if g.has_seal(h.realm,q.realm):
		out.append(menu.note("勘合可用","book",GameDate.text(s.seals[pair].until)+"前使费减至 1 金币"))
	elif g.seat(h.realm,g.PATRONS)!="":
		out.append(offer(at,"seal"))
	if g.seat(q.realm,g.PATRONS)!="" and doc.get("patron","")!=q.realm:
		out.append(offer(at,"seek"))
	if g.seat(h.realm,g.PATRONS)!="" and g.pact(q.realm).get("patron","")!=h.realm:
		out.append(offer(at,"invite"))
	return out


static func respond(ev:Array,sea:Sea,ruler:Person,id:int,mode:String) -> Dictionary:
	if ruler!=sea.w.me():
		return Regencies.result(false,"收信人有变")
	return sea.reply(ruler,id,mode,ev)


func answer(m:Dictionary) -> Array:
	win.summary=w.by_id[m.origin].name+"来使    "+GameDate.text(m.due)+"前答复"
	var out:=[back()]
	var p:Person=w.people[m.by]
	var terms:=g.description(m.kind)
	match m.kind:
		"seek": terms="对方每年进贡 3 金币，双方停战五年，你须受理求援"
		"invite": terms="每年付 3 金币，首期即付。双方停战五年，遇袭可求援"
		"gift": terms="对方献 4 金币方物，你回赐 6 金币，得 8 威望"
		"aid","peace":
			var war:=w.warfare.war_by_id(m.war)
			terms="原先的战事已经结束"
			if not war.is_empty():
				terms=w.people[war.attacker].name+"进攻"+w.people[war.defender].name+"，目标是"+war.label
	var row:=menu.note(p.name+"的国书","quill",terms)
	row.person=p
	out.append(row)
	for mode in g.choices(m):
		var name:String={"accept":"同意","fund":"拨款援防","mediate":"出面调停","refuse":"拒绝"}[mode]
		var tip:="按国书约定办理"
		if mode=="fund":
			tip="拨 12 金币给守方，本国不参战"
		elif mode=="mediate":
			tip="用 10 威望说合，须进攻方同意才能罢兵"
		elif mode=="refuse":
			tip="不接受此次请求"
			if m.kind=="aid" and g.pact(m.ra).get("patron","")==h.realm:
				tip="庇护失信，对方可停贡或改投他国"
			elif m.kind=="peace":
				tip="继续作战"
		elif m.kind=="peace":
			name="同意白和"
			tip=g.description("peace")
		var why:=g.can_answer(h,m,mode)
		out.append(menu.button(name,"banner" if m.kind in g.RELIEF else "quill",tip,why,respond.bind(g,h,int(m.id),mode),m.kind in g.RELIEF or m.kind in g.CONTRACT))
	return out
