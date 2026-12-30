extends RefCounted
const Law:=preload("res://scripts/family_law.gd")
const Case:=preload("res://scripts/succession_dispute.gd")
const TAB:=5


static func open(ui: Hud, page: String, id: String="") -> void:
	ui._open_window("dynasty",TAB,{"house":ui.me().house,"kin_page":page,"candidate":id})


static func refresh(ui: Hud) -> void:
	var win:=ui.window
	if win.get("kind","")!="dynasty" or int(win.tab) not in [TAB,6] or ui.me()==null or not ui.popup.is_empty():
		return
	var page: int=win.page
	if int(win.tab)==6:
		ui._open_dynasty_window(6)
	else:
		open(ui,win.get("kin_page",""),win.get("candidate",""))
	if page>0 and not ui.window.is_empty():
		ui.window.page=mini(page,ui._win_pages()-1)
		ui._make_window_spots()


static func _go(ui: Hud,label: String,desc: String,where: String,id: String="") -> Dictionary:
	var row:=ui._look_row(label,"tree",desc,desc)
	row.do=func(_ev: Array)->Dictionary:
		open(ui,where,id)
		return {"ok":true,"text":""}
	return row


static func _action(ui: Hud,label: String,desc: String,why: String,action: Callable) -> Dictionary:
	var row:=ui._look_row(label,"decree",desc,desc)
	row.ok=why==""
	row.why=why
	row.harsh=true
	row.nav=false
	row.do=func(_ev: Array)->Dictionary:return action.call()
	return row


static func _case(ui: Hud,p: Person,d: Dictionary) -> Array:
	var w:=ui.world
	var q: Person=w.people[d.rival]
	var v:=Case.support(w,p)
	var faith:=Rites.faith_of(p.own_rite())=="christian"
	var cost:="55 虔诚" if faith else "60 威望"
	var why:="" if (p.piety>=Case.BLESSING if faith else p.prestige>=Case.STANDING) else "还缺评议所需的"+("虔诚" if faith else "威望")
	var main:=ui._look_row(q.name+"提出异议","crown",d.reason+"。请在"+GameDate.text(int(d.until))+"前回应")
	main.person=q
	main.do=func(_ev:Array)->Dictionary:
		ui.show_person(q.id)
		return {"ok":true,"text":""}
	var report:="封臣支持 %d 人，共 %d 人。%s" % [v.yes,v.all,"族长支持你" if v.elder else "未获额外支持"]
	var forecast:="预计通过" if v.accepted else "预计不通过，对方保有宣称"
	return [main,ui._look_row("本次评议", "council",report,"平票比较外交。认可不撤销已有宣称，也不改动已分的土地。"),
		_action(ui,"补偿"+q.name,"给对方 45 金币，换取承认，缓和封臣疑虑","金币不足" if p.gold<Case.PAYMENT else "",Case.settle.bind(w,p,"grant",w.today)),
		_action(ui,"请"+Case.court(w,p)+"评议",cost+"，"+forecast,why,Case.settle.bind(w,p,"hearing",w.today)),
		_action(ui,"驳回异议","威望加 15。对方保有宣称，封臣疑虑加深","",Case.settle.bind(w,p,"deny",w.today))]


static func _record(ui: Hud,q: Person) -> Dictionary:
	var w:=ui.world
	var rec: Dictionary=w.lineage.adoptions[q.id]
	var elder: Person=w.people[rec.parent]
	var text:=w.relation(elder,q)+"，"+("入家承嗣" if rec.formal else "保留生家")+"，原属"+w.house_name(rec.birth_house)
	if rec.get("remote",false):
		text+="，推演人物"
	var info:="生父%s，生母%s。%s于%s接入家中。" % [w.people[q.father].name if w.people.has(q.father) else "不详",w.people[q.mother].name if w.people.has(q.mother) else "不详",elder.name,GameDate.text(int(rec.day))]
	var row:=ui._look_row(q.name+"与"+elder.name,"house",text,info)
	row.person=q
	row.do=func(_ev: Array)->Dictionary:
		ui.show_person(q.id)
		return {"ok":true,"text":""}
	return row


static func rows(ui: Hud,p: Person) -> Array:
	var w:=ui.world
	var win:=ui.window
	var style:=Law.tradition(w,p)
	win.heading=Law.LOCAL[style][0]
	win.summary=Law.LOCAL[style][1]
	var page: String=win.get("kin_page","")
	var list:=[]
	if page!="":
		list.append(_go(ui,"返回继嗣","查看继承争议和本家记录",""))
		if page=="remote":
			win.heading="寻访同宗"
			win.summary="以下为本局推演的远房晚辈，生亲失考。选定后才载入家谱。"
			var reason:=Law.search_problem(w,p)
			if reason!="":
				list.append(ui._look_row("无法立嗣","tree",reason))
				return list
			for girl: bool in [false,true]:
				var info:=Law.petition(w,p,girl)
				if not info.has("candidate"):
					continue
				var candidate: Person=info.candidate
				var fee:="35 威望"+("和 25 虔诚" if style=="church" else "")
				var tag:="嗣女" if girl else "嗣子"
				var desc:="%d 岁。%s。入家后按本局继承法排序" % [candidate.age(w.today),fee]
				var row:=_action(ui,"立"+candidate.name+"为"+tag,desc,info.text,Law.petition.bind(w,p,girl,true))
				row.person=candidate
				list.append(row)
			list.append(ui._look_row("一生只能寻访一人","book","不会补写生父母，也不会改变已经颁行的继承法"))
			return list
		if page=="record":
			win.heading="养亲与生家"
			for id in w.lineage.get("adoptions",{}):
				var rec: Dictionary=w.lineage.adoptions[id]
				if w.people.has(id) and w.people.has(rec.parent) and (rec.parent==p.id or id==p.id or w.people[rec.parent].house==p.house or rec.birth_house==p.house):
					list.append(_record(ui,w.people[id]))
			if list.size()==1:
				list.append(ui._look_row("尚无登记","tree","正式过继和接入抚养后在这里查阅"))
			return list
		if page=="review" and w.living.has(win.get("candidate","")):
			var q: Person=w.living[win.candidate]
			var rel:="已成婚的女婿" if Law.groom(w,p,q) else ("同宗下一辈" if Law.kin(w,p,q) else "受教的孩子")
			var target:=ui._look_row(q.name+"    %d 岁"%q.age(w.today),"bust",rel+"，来自"+w.house_name(q.house))
			target.person=q
			target.do=func(_ev:Array)->Dictionary:
				ui.show_person(q.id)
				return {"ok":true,"text":""}
			list.append(target)
			var obstacle:=Law.problem(w,p,q,true)
			var can:=w.gender_law(w.realm_of_person(p))
			var right:="列入本家候选，仍按继承法排序"
			if q.female and can!="equal":
				right="现行继承法只许男性继承" if can=="male_only" else "只有无合资格男性时才能继承"
			var fee:="35 威望"+("和 25 虔诚" if style=="church" else "")
			list.append(_action(ui,"正式过继",fee+"。"+right if obstacle=="" else obstacle,obstacle,Law.receive.bind(w,p,q,true)))
			if not q.adult(w.today):
				var issue:=Law.problem(w,p,q,false)
				list.append(_action(ui,"接来抚养","给孩子 15 金币。家族和继承权不变" if issue=="" else issue,issue,Law.receive.bind(w,p,q,false)))
			list.append(ui._look_row("亲属意见","council",_family_note(w,p,q)))
			list.append(_go(ui,"另选人选","返回候选名单","picks"))
			return list
		for q: Person in Law.candidates(w,p):
			var why:=Law.problem(w,p,q,true)
			var row:=_go(ui,q.name+"    %d 岁"%q.age(w.today),"可办理过继，查看家业影响" if why=="" else why,"review",q.id)
			row.person=q
			list.append(row)
		if list.size()==1:
			list.append(ui._look_row("暂无适合的亲属或门生","house","可从同宗下一辈中寻找人选，也能在继嗣页收留孤儿"))
		return list
	for id in w.lineage.get("challenges",{}):
		var king: Person=w.living.get(id)
		var petition:=Case.current(w,king)
		if petition.get("rival","")==p.id:
			list.append(_action(ui,"撤回对"+king.name+"的异议","承认本次交接，原有宣称不变。不表态将于"+GameDate.text(int(petition.until))+"到期","",Case.settle.bind(w,king,"withdraw",w.today)))
	var dispute:=Case.current(w,p)
	if not dispute.is_empty():
		win.heading="王位继承有争议"
		win.summary="逾期将加深异议。评议结果不会重新分配已交接的土地。"
		list.append_array(_case(ui,p,dispute))
	elif w.lineage.get("rulings",{}).has(p.id):
		list.append(ui._look_row("继位评议结果","crown",w.lineage.rulings[p.id]))
	var branch:="留意旁支和其他候选人"
	if w.is_landed(p):
		var h: Person=Succession.distribution(w,p,w.today).heir
		branch="暂无合资格的家族继承人" if h==null else "当前排在首位的是"+h.name
	var peek:=ui._look_row("查看分家", "crown",branch)
	peek.do=func(_ev: Array)->Dictionary:
		ui._open_dynasty_window(4)
		return {"ok":true,"text":""}
	list.append(peek)
	list.append(_go(ui,"商议过继与抚养","先看亲属意见、登记费用和继承资格","picks"))
	if Law.search_problem(w,p)=="":
		list.append(_go(ui,"寻访同宗","为无直系继承人的家主寻访远房晚辈，候选人为本局推演","remote"))
	var why:=Law.shelter_problem(w,p)
	list.append(_action(ui,"收留本地孤儿","安置一名六岁孤儿，给孩子 15 金币，不授予继承权" if why=="" else why,why,Law.shelter.bind(w,p)))
	list.append(_go(ui,"养亲与生家","查看登记日期、亲生父母和养亲","record"))
	return list


static func _family_note(w: World,p: Person,q: Person) -> String:
	var parts:=PackedStringArray()
	for id in [q.father,q.mother]:
		if w.living.has(id):
			var elder: Person=w.living[id]
			parts.append(elder.name+"好感%+d" % int(elder.opinion_of(p).total))
	for child: Person in w.legal_children(p):
		if child.alive and child.can_inherit() and child!=q and not Law.groom(w,p,q):
			parts.append(child.name+"可能质疑继承")
			break
	return "没有在世生亲提出异议" if parts.is_empty() else "，".join(parts)
