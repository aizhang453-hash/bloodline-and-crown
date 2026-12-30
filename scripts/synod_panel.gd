extends RefCounted
## 教座、议场和历次会录共用同一份议程和收支记录。
var menu: CampaignPanel
var w: World
var h: Person
var g: Synod
var win: Dictionary
var funds: Synod.Accounts


func _init(panel: CampaignPanel) -> void:
	menu = panel
	w = menu.w
	h = menu.h
	g = w.synod
	win = menu.win
	funds = g.accounts


func _link(title: String, icon: String, desc: String, tab: int, detail := "") -> Dictionary:
	return menu.link(title, icon, desc, "synod", tab, detail)


func _person(id: String) -> String:
	return w.people[id].name if w.people.has(id) else "无名氏"


func _accounts() -> Array:
	var s := g.s
	var r := []
	win.summary = "三处教座合计 %d 教产    各自收支，分别传给下一任" % s.funds
	if s.sees.is_empty():
		win.summary = "教座尚未来信"
		r.append(menu.task("联络教座", "cross", "接洽罗马、坎特伯雷和东方教座，此后会收到大会议案",
			"" if g.lord(h) else "须为成年基督徒领主", g.contact.bind(h)))
		r.append(menu.note("担任教职", "book", "开局时可直接扮演教皇或坎特伯雷大主教"))
		return r
	var keys := funds.SEATS.keys()
	if g.seat(h) != "":
		keys.erase(g.seat(h))
		keys.push_front(g.seat(h))
	for key in keys:
		var p: Person = w.people[s.sees[key]]
		var row := _link(g.SEES[key] + "    " + p.name, "cross",
			"教产 %d / %d    年收入 %d    %s    查看账本和事务" % [funds.balance(key), funds.LIMIT, funds.income(key), Rites.rite_name(p.own_rite())], 0, key)
		row.person = p
		r.append(row)
	if not s.council.is_empty():
		r.append(_link("前往大会", "decree", _person(s.council.convener) + "提议" + g.ISSUES[s.council.topic][0], 1))
	return r


func _seat(key: String, page: String) -> Array:
	var r := []
	var s := g.s
	var name: String = funds.SEATS[key]
	var home := g.seat(h)
	var share := home == ""
	var allowed := funds.party_problem(h, key)
	var holder: Person = w.people[s.sees[key]]
	win.summary = "%s    教产 %d / %d    年收入 %d    个人持有 %d 金币" % [name,funds.balance(key),funds.LIMIT,funds.income(key),h.gold]
	if page == "ledger":
		r.append(_link("返回" + name, "cross", "查看教区事务和捐赠", 0, key))
		for entry in s.accounts[key].ledger:
			r.append(menu.note(entry[3], "coins", "%s    收支 %+d    结余 %d" % [GameDate.text(int(entry[0])),entry[1],entry[2]]))
		return r
	if page in funds.PROJECTS:
		var info: Array = funds.PROJECTS[page]
		var cost := funds.price(h, page)
		win.summary = "%s    %s    教产 %d    %s" % [name, info[0], funds.balance(key), "合办需 4 金币" if share else "由本座出资"]
		r.append(_link("返回" + name, "cross", info[2] + "。同一地方每年限办一项", 0, key))
		for id in funds.sites(h):
			var c: Dictionary = w.by_id[id]
			r.append(menu.task(info[0] + "    " + c.name, info[3],
				"%s%d 教产    民心 %d    繁荣 %d    掌控 %d" % ["4 金币和 " if share else "",cost,c.mood,c.prosper,c.control],
				funds.problem(h,key,id,page), funds.build.bind(h,key,id,page), true))
		if r.size() == 1:
			r.append(menu.note("暂无合适的地方","book","领主只能在直辖的基督徒领地合办，主教可选择各地圣所"))
		return r
	r.append(_link(name + "账本", "coins", holder.name + "掌管此处教产，可查最近三十笔收支", 0, key + ":ledger"))
	if allowed == "":
		for kind in funds.PROJECTS:
			var info: Array = funds.PROJECTS[kind]
			var cost := "合办出 4 金币和 " if share else ""
			cost += "%d 教产" % funds.price(h, kind)
			if g.active(kind):
				cost += "，已减免"
			r.append(_link(info[0], info[3], cost + "    " + info[2], 0, key + ":" + kind))
		r.append(menu.task("捐赠教产", "coins", "出 5 金币，教产 +5" + ("，主教对你好感 +10，持续三年" if share else ""),
			funds.donate_problem(h,key), funds.donate.bind(h,key), true))
	else:
		r.append(menu.note("教区事务","cross",allowed))
	r.append(_link("返回各地教座", "book", "领主每年可合办一次，同一领地每年只能办一项" if share else "罗马与东方教座在图外，旅途从坎特伯雷出发", 0))
	return r


func _meeting() -> Array:
	var s := g.s
	var a: Dictionary = s.council
	var r := []
	if a.is_empty():
		win.summary = "虔诚 %d    提案需 35 虔诚    九十日后点票，在席者过半赞成方可通过" % h.piety
		for issue in g.ISSUES:
			r.append(menu.task(g.ISSUES[issue][0], "cross", g.ISSUES[issue][1] + "。通过后三年" + g.POLICY[issue],
				g.proposal_problem(h,issue), g.hold.bind(h,issue), true))
		if not s.minutes.is_empty():
			r.append(_link("上次大会", "book", "查看表决结果和现行决议", 4))
		return r
	var t := g.roll(a)
	win.summary = "%s    %s点票    预计 %d / %d 赞成" % [g.ISSUES[a.topic][0], GameDate.text(int(a.due)), t.yes.size(), t.members]
	r.append(menu.note("提案人    " + _person(a.convener), "decree", g.ISSUES[a.topic][1] + "。通过后三年" + g.POLICY[a.topic]))
	if g.eligible(h,a) and not a.votes.has(h.id):
		for yes in [true, false]:
			r.append(menu.task("支持议案" if yes else "反对议案", "quill", "投票后不能改票，可争取其他人同意你的立场", "", g.vote.bind(h,yes), true))
	for id in a.ids:
		var p: Person = w.people.get(id)
		if p == null:
			continue
		var stance := g.position(p, a)
		var role: String = g.SEES.get(g.seat(p), "枢机" if id in s.college else w.title_of(p))
		var label: String = p.name + "    " + stance.label
		var desc: String = role + "    " + stance.reason
		var why := g.lobby_problem(h, p)
		var row: Dictionary
		if a.votes.has(id) or id == w.player or not g.eligible(p,a) or not a.votes.has(h.id):
			row = menu.note(label, "banner", desc)
		else:
			var action := "赞成" if a.votes[h.id] else "反对"
			row = menu.task(label, "banner", desc + "    15 虔诚争取" + action, why, g.intervene.bind(h,p), true)
		row.person = p
		r.append(row)
	return r


func _records(detail: String) -> Array:
	var s := g.s
	var r := []
	win.summary = "大会记录    最近 %d 次    同一议案再获通过时延长效期" % s.minutes.size()
	for t in s.minutes:
		if str(int(t.date)) != detail:
			continue
		win.summary = "%s    赞成 %d    反对 %d    弃权 %d    离席 %d" % [g.ISSUES[t.topic][0],t.yes.size(),t.no.size(),t["pass"].size(),t.away.size()]
		r.append(_link("返回会录", "book", GameDate.text(int(t.date)) + "    提案人 " + _person(t.convener) + ("    已通过" if t.passed else "    未通过"), 4))
		var names := {"yes":"赞成","no":"反对","pass":"弃权","away":"离席"}
		for group in names:
			for id in t[group]:
				var line := "提案人" if id == t.convener else "表决时在席"
				if t.negotiated.has(id):
					line = "会前与" + _person(t.negotiated[id]) + "磋商"
				if group == "away":
					line = "提案人离席，不计入票数" if id == t.convener else "表决时已离席，不计入票数"
				var row := menu.note(_person(id), "quill", names[group] + "    " + line)
				if w.people.has(id):
					row.person = w.people[id]
				r.append(row)
		return r
	for issue in g.POLICY:
		if g.active(issue):
			r.append(menu.note("现行决议    " + g.ISSUES[issue][0],"decree", g.POLICY[issue] + "，有效至" + GameDate.text(int(s.decrees[issue]))))
	for t in s.minutes:
		r.append(_link(g.ISSUES[t.topic][0] + ("    已通过" if t.passed else "    未通过"), "quill",
			"%s    %s提案    %d / %d 赞成" % [GameDate.text(int(t.date)),_person(t.convener),t.yes.size(),t.members], 4, str(int(t.date))))
	if r.is_empty():
		r.append(_link("尚无表决记录", "book", "前往大会查看议题", 1))
	return r


func rows() -> Array:
	var detail: String = win.get("detail","")
	match int(win.tab):
		0:
			var key := detail.get_slice(":", 0)
			if g.s.sees.has(key):
				return _seat(key, detail.get_slice(":",1))
			return _accounts()
		1:
			return _meeting()
		4:
			return _records(detail)
	return []
