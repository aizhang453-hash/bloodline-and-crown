extends RefCounted
## 「波斯风云」里的局势、敕书和互保。按钮在翻页后仍须重新查验本人和当事方。
const Struggle:=preload("res://scripts/persian_struggle.gd")
const Diplomas:=preload("res://scripts/persian_diplomas.gd")
var menu:CampaignPanel
var win:Dictionary
var w:World
var h:Person
var g:Struggle
var letters:Diplomas
var s:Dictionary


func _init(panel:CampaignPanel) -> void:
	menu=panel
	w=menu.w
	win=menu.win
	h=menu.h
	g=w.east.struggle
	letters=g.office
	s=g.state()


func link(label:String,icon:String,description:String,detail:String) -> Dictionary:
	return menu.link(label,icon,description,"east",0,detail)


func back() -> Dictionary:
	return link("返回局势","book","查阅诸家立场、敕书和往来国书","")


func title() -> String:
	if not g.ongoing():
		return "大局已定    "+w.east.END[w.east.s.ending]
	if s.due>0:
		return "波斯"+g.NAMES[s.phase]+"    预计 "+GameDate.text(s.due)+" 转入"+g.NAMES[g.next_phase()]
	return "波斯"+g.NAMES[s.phase]+"    转向%s    %d / %d"%[g.NAMES[g.next_phase()],s.meter,g.LIMIT]


func rows() -> Array:
	var detail:String=win.get("detail","")
	if detail.begins_with("reply:"):
		var m:Dictionary=s.mail.get(detail.trim_prefix("reply:"),{})
		if m.get("to","")==h.id and m.get("stage","")=="reply":
			return reply(m)
	match detail:
		"chancery": return chancery()
		"phases": return phases()
		"houses": return houses()
		"compacts": return compacts()
	win.summary=title()
	var out:=[]
	for m in s.mail.values():
		if m.to==h.id and m.stage=="reply":
			var who:Person=w.people[m.b if m.demand else m.a]
			var label:String=who.name+"来信"+("改索岁贡" if m.demand else letters.TITLES[m.kind])
			out.append(link(label,"quill",GameDate.text(m.due)+" 前答复","reply:"+str(int(m.id))))
	var desc:="判定后不再积累声势，旧有敕书按约办理"
	if g.ongoing():
		desc="安定时治水、延师和互保各省 5，查看转期缘由" if g.stable() else "动荡时自署官员少用 10 威望，查看转期缘由"
	out.append(link("局势推移","banner",desc,"phases"))
	var count:=0
	for m in s.patents.values():
		if letters.active(m):
			count+=1
	out.append(link("总督敕书","quill","现有 %d 份敕书，%d 封国书在办。可查岁贡、请任与撤任"%[count,s.mail.size()],"chancery"))
	out.append(link("各家立场","throne","查看各家持地、声势和定局条件","houses"))
	if g.ongoing():
		out.append(link("邀约互保","rings","两家共同署名，停战三年。双方独立，不自动参战","compacts"))
	return out


func phases() -> Array:
	win.summary=title()
	var out:=[back()]
	if g.ongoing():
		out.append(menu.note("转期前有九十日预告","banner","进度达到 12 后开始计时。期间若低于 12，取消本次转期"))
		out.append(menu.note("安定的契机","wheat","治水、平乱、纳贡、互保及白和有助安定。安定有利于朝廷和互保派"))
		out.append(menu.note("动荡的起因","swords","自署官员、内战、征伐和撤任加剧动荡。动荡有利于地方自立"))
	for n in s.notes:
		out.append(menu.note(GameDate.text(int(n[0])),"book",n[1]))
	return out


func houses() -> Array:
	var country:=w.east.actors()
	var total:=w.east.local_land().size()
	var old:=w.east.s
	win.summary="波斯诸家    共 %d 郡    %s"%[total,"各持己见" if g.ongoing() else w.east.END[old.ending]]
	var out:=[back()]
	for key in w.east.END:
		var count:=0
		var lands:=0
		for rid in country:
			if w.east.supports(rid,key):
				count+=1
				lands+=country[rid]
		var desc:="%d 家支持，掌握 %d 郡"%[count,lands]
		if g.ongoing():
			desc+="，按现状每年声势 %+d"%(g.gain(key,lands,count,total) if count>0 else -3)
		out.append(menu.note("%s    声势 %d / 80"%[w.east.END[key],old.progress[key]],"crown",desc))
	out.append(menu.note("定局条件","book","开局十年后，声势达 80 且持地过半。互保须至少三家没有战事"))
	for rid in country:
		var p:=w.ruler(rid)
		var side:String=g.SIDES.get(old.oaths.get(rid,""),"未表态")
		var desc:String=p.name+"    %d 郡    "%country[rid]+side
		if not g.native(rid):
			desc+="，治所在区外"
		elif w.warfare.is_at_war(p.id):
			desc+="，交战中"
		var row:=menu.note(w.realm_name(rid),"throne",desc)
		row.person=p
		out.append(row)
	return out


static func send(ev:Array,o:Diplomas,person:Person,peer:Person,kind:String,at:String) -> Dictionary:
	if o.w.me()!=person or o.ruler(peer.realm)!=peer or o.w.east.capital(person)!=at:
		return Regencies.result(false,"双方治所或主事者已变")
	return o.send(person,peer.realm,kind,ev,at)


func propose(p:Person,kind:String) -> Dictionary:
	var why:=letters.problem(h,p.realm,kind)
	var name:String="邀请"+p.name if kind=="league" else letters.TITLES[kind]
	var at:=w.east.capital(h)
	var n:=letters.days(at,w.east.capital(p))
	var desc:="使费 3 金币，约 %d 日送达。"%n+letters.terms(kind)
	if kind=="league":
		desc="使费 3 金币，约 %d 日送达。各付 10 威望，改持互保，停战三年"%n
	return menu.button(name,"quill",desc,why,send.bind(letters,h,p,kind,at),true)


static func cancel(ev:Array,o:Diplomas,p:Person,rid:String,id:int) -> Dictionary:
	return o.cancel(p,rid,id,ev) if o.w.me()==p else Regencies.result(false,"主事者已变")


func chancery() -> Array:
	win.summary="朝廷与地方    敕书有效八年    治权仍在当地"
	var out:=[back()]
	var caliph:=letters.ruler("abbasid")
	if caliph==null:
		out.append(menu.note("朝廷失势","throne","阿拔斯朝廷已无在本地的治所"))
	elif caliph==h:
		out.append(menu.note("批答请任","quill","可承认地方奉名自治，也可以用 10 威望改索岁贡，等对方再答"))
	elif letters.able(h) and letters.patent(h.realm).is_empty():
		out.append(propose(caliph,"tribute"))
		out.append(propose(caliph,"honor"))
	else:
		if not letters.able(h):
			out.append(menu.note("观望局势","book","须在波斯独立执政，成年且自由，才可向朝廷请任"))
	for m in s.mail.values():
		var label:String="改索岁贡" if m.demand else letters.TITLES[m.kind]
		var party:Person=w.people[m.b if m.demand else m.a]
		var name:String=party.name+"的国书"
		if m.to==h.id and m.stage=="reply":
			out.append(link(name,"quill",label+"，"+GameDate.text(m.due)+" 前答复","reply:"+str(int(m.id))))
		else:
			var status:="，预计送达 " if m.stage=="travel" else "，答复期限 "
			out.append(menu.note(name,"quill",label+status+GameDate.text(m.due)))
	for doc in s.patents.values():
		if not letters.active(doc):
			continue
		var name:String=w.by_id[doc.at].name+"    "+w.people[doc.a].name
		var desc:="奉名免贡，"+GameDate.text(doc.until)+" 期满"
		if doc.kind=="tribute":
			desc="已交 %d 期，共 %d 金币"%[doc.paid,doc.paid*letters.DUES]
			if doc.has("arrears"):
				desc+="，欠贡宽限至 "+GameDate.text(doc.arrears)
			elif doc.paid<letters.TERMS:
				desc+="，下期 "+GameDate.text(doc.next)
			else:
				desc+="，"+GameDate.text(doc.until)+" 期满"
		out.append(menu.note(name,"coins",desc))
		if h.id in [doc.a,doc.b]:
			var label:="撤回敕书" if h.id==doc.b else "交还敕书"
			out.append(menu.button(label,"banner","付 20 威望，余贡中止。双方失和，地方自立声势上升",letters.cancel_reason(h,doc),cancel.bind(letters,h,doc.ra,int(doc.id)),true))
	return out


func compacts() -> Array:
	win.summary="两家互保    同意后各付 10 威望，不代为出兵"
	var out:=[back()]
	for rid in w.east.actors():
		var p:=letters.ruler(rid)
		if p!=null and p!=h:
			out.append(propose(p,"league"))
	return out


static func respond(ev:Array,o:Diplomas,p:Person,id:int,mode:String) -> Dictionary:
	return o.answer(p,id,mode,ev) if o.w.me()==p else Regencies.result(false,"收信人已变")


func reply(m:Dictionary) -> Array:
	var party:Person=w.people[m.b if m.demand else m.a]
	win.summary=party.name+"的国书    "+GameDate.text(m.due)+" 前答复"
	var out:=[back()]
	var heading:String="朝廷改索岁贡" if m.demand else letters.TITLES[m.kind]
	var row:=menu.note(heading,"quill",letters.terms(m.kind))
	row.person=party
	out.append(row)
	for mode in letters.choices(m):
		var desc:String={"accept":"按来信的条件立约","demand":"用 10 威望提出每年收 6 金币，须等对方答复","decline":"使费不退，局势趋向动荡" if g.ongoing() else "不签署，使费不退"}[mode]
		out.append(menu.button(letters.LABELS[mode],"quill",desc,letters.reason(h,m,mode),respond.bind(letters,h,int(m.id),mode),mode!="decline"))
	return out
