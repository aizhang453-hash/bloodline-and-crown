extends RefCounted
## 见证与赴礼沿用原有加冕页。按钮绑定已展示的条件，重开窗口才会产生新报价。


static func host(ui: CampaignPanel,d: Dictionary) -> Array:
	var g := ui.w.crowning
	var p := ui.h
	var ac := ui.w.factions.accords
	var rows := []
	for id in d.attend:
		var q: Person = ui.w.people.get(id)
		if q==null:
			continue
		var side := g.response(p,q)
		var answer: String = g.STATUS[side] if side>=0 else "等待回信"
		if d.state!="prepare":
			answer=d.get("answers",{}).get(id,"受邀见证")
		elif not q.alive or q.prisoner_of!="":
			answer="无法出席"
		var t: Dictionary=d.get("terms",{}).get(id,{})
		var detail := ac.describe(t) if not t.is_empty() else "好感 %+d" % q.opinion_of(p).total
		var row := ui.note(q.name,"banner",answer+"，"+detail)
		row.person=q
		rows.append(row)
		if d.state=="prepare" and side==g.DEMAND and not t.is_empty():
			var yes := ui.button("答应"+q.name,"quill",detail+"，立即签约",ac.problem(p,q,t),
					func(ev: Array)->Dictionary:return g.resolve(p,q,t,true,ev),true)
			yes.tip=detail+"。立即兑现，典礼中断也不退还。三年内不得反悔，对方退出派系并承诺公开支持"
			rows.append(yes)
			rows.append(ui.button("拒绝条件","banner","对方将拒绝见证，典礼时威望减 5","",
					func(ev: Array)->Dictionary:return g.resolve(p,q,t,false,ev),true))
	if rows.is_empty():
		rows.append(ui.note("未邀见证人","book","本次大典按原定日期举行"))
	return rows


static func guest(ui: CampaignPanel) -> Array:
	var g := ui.w.crowning
	var q := ui.h
	var ac := ui.w.factions.accords
	var rows := []
	for id in g.s.rites:
		var x: Dictionary=g.s.rites[id]
		if x.state!="prepare" or not x.attend.has(q.id) or not ui.w.people.has(id):
			continue
		var p: Person=ui.w.people[id]
		var side := g.response(p,q)
		rows.append(ui.note(p.name+"的请帖","book",GameDate.text(int(x.day))+"    "+ui.w.by_id[x.place].name))
		if side>=0:
			var t: Dictionary=x.get("terms",{}).get(q.id,{})
			rows.append(ui.note(g.STATUS[side],"banner","已回复" if t.is_empty() else ac.describe(t)))
			continue
		var why := g.reply_problem(q,p)
		rows.append(ui.task("承诺出席","banner","亲自见证得 10 威望，双方好感加 15",why,g.decide.bind(q,p,g.ATTEND)))
		var backing := g.backing_problem(q,p)
		var subject := ui.w.liege_of(q)==p
		var desc := "亲至得 15 威望" + ("，退出派系并守约三年" if subject else "，主君额外得 10 威望")
		rows.append(ui.task("公开支持","crown",desc,why if why!="" else backing,g.decide.bind(q,p,g.SUPPORT),true))
		rows.append(ui.task("公开拒绝","quill","不赴礼，主君失去 5 威望，对你好感减 10",why,g.decide.bind(q,p,g.REFUSE),true))
		if not subject or why!="":
			continue
		var reason := ac.common(p,q)
		if reason!="":
			rows.append(ui.note("无法另议条件","book",reason))
			continue
		rows.append(ui.note("提出条件","quill","谈成即退出派系三年并公开支持，谈不拢则拒绝出席"))
		for kind in ["tax","land","seat","marry","gift"]:
			for t: Dictionary in ac.options(p,q,kind):
				rows.append(ui.button("要求"+ac.NAMES[kind],ac.ICONS[kind],ac.describe(t),"",
						func(ev: Array)->Dictionary:return g.request(q,p,t,ev),true))
	return rows
