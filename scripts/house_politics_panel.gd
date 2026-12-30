extends RefCounted
## 王朝的宗族页。变动发生时重查当事人和账目，回到本族的最新议程。
const TAB:=6


static func _button(ui:Hud,title:String,icon:String,desc:String,why:String,action:Callable,confirm:=false) -> Dictionary:
	var row:=ui._look_row(title,icon,desc,desc)
	row.ok=why==""
	row.why=why
	row.harsh=confirm
	row.do=func(events:Array)->Dictionary:
		var result:Dictionary=action.call(events)
		ui._open_dynasty_window(TAB)
		return result
	return row


static func _kin(ui:Hud,p:Person,c:Dictionary) -> Array:
	var w:=ui.world
	var politics:=w.house_politics
	var a:Person=w.people[c.a]
	var b:Person=w.people[c.b]
	var voices:=politics.votes(c,w.today)
	var title:="%s与%s%s"%[a.name,w.relation(a,b),b.name]
	var desc:="%s，%s前定议"%[c.why,GameDate.text(int(c.start)+GameDate.YEAR_DAYS)]
	var row:=ui._look_row(title,"tree",desc,desc+"。若不表态，一年后由族老劝和或按支持人数定议。")
	row.person=a
	row.do=func(_ev:Array)->Dictionary:
		ui.show_person(a.id)
		return Regencies.result(true,"")
	var list:=[row]
	for i in 2:
		var key:="a" if i==0 else "b"
		var who:=a if i==0 else b
		var action:="支持"+who.name if who!=p else "坚持自己的主张"
		var note:="已有%d人支持。再加两票，胜方威望加10，败方减10"%voices[i]
		var choice:=_button(ui,action,"crown",note,politics.problem(p,c,key),politics.respond.bind(p,c,key),true)
		choice.person=who
		choice.tip=note+"。立即表决，双方好感减10。局外人站队还会得罪另一方。头衔和宣称不变。"
		list.append(choice)
	var senior:=politics.elder(c,w.today)
	var consult:="请族老调停" if senior==null else "请族老%s调停"%senior.name
	list.append(_button(ui,consult,"council","花5威望，双方彼此好感加20，持续五年",politics.problem(p,c,"elder"),politics.respond.bind(p,c,"elder")))
	list.append(_button(ui,"主动弥合嫌隙","quill","花15威望，双方彼此好感加20，保留原有宣称",politics.problem(p,c,"mend"),politics.respond.bind(p,c,"mend")))
	for id in c.voices:
		var q:Person=w.living.get(id)
		if politics._voter(q,c,w.dynasties.dyn_of(p.house),w.today):
			var voice:=ui._look_row(q.name,"tree","支持"+w.people[c.voices[id]].name)
			voice.person=q
			list.append(voice)
	return list


static func rows(ui:Hud,p:Person) -> Array:
	var w:=ui.world
	var politics:=w.house_politics
	var d:=w.dynasties.dyn_of(p.house)
	var win:=ui.window
	if d=="" or Dynasties.off:
		win.summary="暂无宗族事务"
		return []
	if w.dynasties.dyn_of(win.get("house",p.house))!=d:
		win.summary="只可参与本族的评议"
		var home:=ui._look_row("返回本族","tree",w.dynasties.dyn_name(d))
		home.do=func(_ev:Array)->Dictionary:
			ui._open_dynasty_window(TAB)
			return Regencies.result(true,"")
		return [home]
	var list:=[]
	var c:Dictionary=politics.s.disputes.get(d,{})
	win.summary="%s共%d房，你有%d金币和%d威望"%[w.dynasties.dyn_name(d),w.dynasties.houses_of(d).size(),p.gold,p.prestige]
	if not c.is_empty():
		list.append_array(_kin(ui,p,c))
	else:
		var offer:=politics.proposal(p,w.today)
		if not offer.is_empty():
			list.append(_button(ui,"请宗亲评理","council",offer.why+"，请族人表态", "",politics.petition.bind(p,offer),true))
		elif politics.s.quiet.has(d):
			list.append(ui._look_row("宗亲休议","tree",GameDate.text(int(politics.s.quiet[d]))+"后可再请族人评理"))
		else:
			list.append(ui._look_row("暂无争议","tree","手足或叔侄因宣称、结仇或失去继承权争执时，可在此调停"))
	if c.is_empty():
		for q:Person in w.dynasties.members(d):
			if q==p or not q.adult(w.today) or not politics._kin(p,q):
				continue
			var remark:="三年可联络一人，好感加15，今后评议时更愿支持你"
			var link:=_button(ui,"联络"+w.relation(p,q)+q.name,"quill",remark,politics.visit_problem(p,q),politics.visit.bind(p,q).unbind(1))
			link.person=q
			list.append(link)
	var why:=politics.branch_problem(p)
	if w.dynasties.house_head(p.house)!=p:
		list.append(_button(ui,"自立门户","house","你和后代另立一房，原庄园留在本家",why,politics.branch.bind(p,p.house),true))
	var houses:=w.dynasties.houses_of(d).duplicate()
	houses.erase(p.house)
	houses.push_front(p.house)
	for h in houses:
		if not w.houses.has(h):
			continue
		var info:=politics.condition(h,w.today)
		var status:String=politics.STATES[info.state]
		var owner:=w.dynasties.house_head(h)
		var details:="%d人在世"%info.size
		if owner!=null:
			details+="，家长"+owner.name
		if info.base!="":
			details+="，"+info.base
		if info.state in ["lost","back","gone"]:
			details+="，始于%d年"%(int(info.since)/GameDate.YEAR_DAYS)
		var row:=ui._look_row(w.house_name(h)+"，"+status,"house",details,details+"。保有领地、官职、商号或庄园可维持家业。")
		if owner!=null:
			row.person=owner
		list.append(row)
		if info.state=="lost":
			list.append(_button(ui,"扶持"+w.house_name(h),"coins","出资20金币修建一级庄园，归这一房共有",politics.aid_problem(p,h),politics.aid.bind(p,h),true))
	for item in politics.s.history.get(d,[]):
		list.append(ui._look_row(GameDate.text(int(item.day)),"book",item.text,item.text))
	return list
