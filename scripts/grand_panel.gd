class_name GrandPanel
extends RefCounted
## 盛会筹备页。未确认的计划只留在界面，点下举办按钮时重新核对费用、场地和人物。
const GrandArt := preload("res://scripts/grand_art.gd")
const TABS := ["大巡游", "比武大会", "盛大婚礼", "骑士荣誉"]
var ui: Hud
var g: GrandGatherings
var w: World
var h: Person
var plans := {}
var art := {}
var title := 0


func _init(hud: Hud) -> void:
	ui = hud
	w = hud.world
	g = w.grand


func _show(tab: int, view := "", page := 0) -> void:
	ui._open_window("grand", tab, {"view": view})
	if page > 0:
		ui._turn_page(page)


func _action(label: String, icon: String, info: String, why: String, task: Callable, harsh := false) -> Dictionary:
	var r := ui._choice(label, icon, info, why, task, harsh)
	r.nav = true
	return r


func _go(tab: int, view: String, label: String, icon: String, info: String) -> Dictionary:
	return ui._go_row(label, icon, info, tab, {"view": view}, "grand")


func _style(d: Dictionary, tab: int) -> Dictionary:
	var st: Array = Activities.STYLES[d.kind][d.style]
	var info := "主办威望 +%d" % st[3]
	if tab != 0:
		info += "    最多 %d 位来宾    好感 +%d" % [st[4], st[2]]
	return _action("排场    " + st[0], "banner", info, "", func(_ev: Array) -> Dictionary:
		d.style = (int(d.style) + 1) % 3
		_show(tab)
		return g.ok(""))


func _start(d: Dictionary, tab: int) -> Dictionary:
	var info := ["每站留五天，十年一次", "等候来宾至少三周，每场七天，十年一次", "新人到齐七天后举行典礼"][tab] as String
	var why := g.check(h, d)
	return _action(["启程","举办大会","发出请帖"][tab] + "    %d 金币" % g.price(h, d), "coins", info, why, func(ev: Array) -> Dictionary:
		var r := g.open(h, d, ev)
		if r.ok:
			plans.erase(d.kind)
		_show(tab)
		return r)


func _route(d: Dictionary) -> String:
	var names := []
	for id in d.route:
		var at := w.activities.home(w.people[id])
		names.append(w.by_id[at].name if w.by_id.has(at) else "失去领地")
	return "、".join(names) if not names.is_empty() else "按拜访顺序选择三至五位封臣"


func _tour(d: Dictionary, view: String) -> Array:
	var items := []
	var n: int = d.route.size()
	var days := g.stages(h, d.route)
	if view == "route":
		ui.window.summary = "已选 %d / 5 站    " % n + _route(d)
		items.append(_go(0, "", "返回筹备", "quill", "已选的封臣按点选顺序排列"))
		for id in g.stops(h):
			var q: Person = w.people[id]
			var i: int = d.route.find(id)
			var desc := w.by_id[w.activities.home(q)].name as String
			desc += "    好感 %+d    金币 %d" % [q.opinion_of(h).total, q.gold]
			if not w.factions.faction_of(id).is_empty():
				desc += "    已加入派系"
			var r := _action(("第 %d 站    " % (i+1) if i >= 0 else "") + q.name, "bust", desc,
				"最多五站" if i < 0 and n >= 5 else "", func(_ev: Array) -> Dictionary:
					if d.route.has(q.id):
						d.route.erase(q.id)
					else:
						d.route.append(q.id)
					_show(0, "route", ui.window.page)
					return g.ok(""))
			r.person = q
			items.append(r)
		return items
	ui.window.summary = "国库 %d 金币    已选 %d 站" % [h.gold, n] + ("    往返约 %d 天" % days if days > 0 else "")
	var aim: String = ["听取陈情，改善封臣好感", "增加恐惧，迫使封臣退出派系", "向各站封臣征收最多 25 金币"][d.mode]
	if w.government(h) == "tribal":
		aim += "    部落不能征税"
	items.append(_action("巡游目的    " + g.MODES[d.mode], "crown", aim, "", func(_ev: Array) -> Dictionary:
		d.mode = (int(d.mode) + 1) % (2 if w.government(h) == "tribal" else 3)
		_show(0)
		return g.ok("")))
	items.append(_go(0, "route", "选择路线", "decree", _route(d)))
	items.append(_style(d, 0))
	if n > 0:
		items.append(_action("重新选站", "quill", "清除这条路线", "", func(_ev: Array) -> Dictionary:
			d.route.clear()
			_show(0, "route")
			return g.ok("")))
	items.append(_start(d, 0))
	return items


func _site(d: Dictionary, tab: int, view: String) -> Array:
	var items := []
	if view == "sites":
		items.append(_go(tab, "", "返回筹备", "quill", "保留当前场地"))
		for loc in g.venues(h):
			var c: Dictionary = w.by_id[loc]
			var info := "直辖领地" if loc != w.activities.home(h) else "领主居所"
			if tab == 1 and c.terrain in ["mountain","wetland"]:
				info += "    不宜马上长枪"
			items.append(_action(c.name, "tower", info, "", func(_ev: Array) -> Dictionary:
				d.place = c.id
				_show(tab)
				return g.ok("")))
	else:
		items.append(_go(tab, "sites", "场地    " + (w.by_id[d.place].name if w.by_id.has(d.place) else "待定"), "tower", "可改在其他直辖领地举办"))
	return items


func _tourney(d: Dictionary, view: String) -> Array:
	var items := []
	if view == "games":
		ui.window.summary = "已选 %d 场    预计花费 %d 金币" % [d.games.size(), g.price(h, d)]
		items.append(_go(1, "", "返回筹备", "quill", "按所选顺序逐场比赛"))
		for game in g.GAMES:
			var i: int = d.games.find(game)
			var key: String = game
			var why := g.joust_problem(h,d.place) if key == "joust" and i == -1 else ""
			items.append(_action(("第 %d 场    " % (i+1) if i >= 0 else "") + g.GAMES[key], "t_bow" if key == "archery" else ("book" if key == "board" else "swords"),
				"%d 金币    %s" % [g.FEE[key], g.rules(key)], why, func(_ev: Array) -> Dictionary:
					if d.games.has(key):
						d.games.erase(key)
					else:
						d.games.append(key)
					_show(1, "games")
					return g.ok("")))
		return items
	if view == "entry":
		ui.window.summary = "由谁出场    " + _entry(d)
		for id in [h.id, ""] + w.troops.knights_of(h).map(func(q: Person) -> String: return q.id):
			var pid: String = id
			var q: Person = w.people.get(pid)
			var name := "亲自参赛" if q == h else ("在看台观赛" if q == null else "派" + q.name + "出场")
			var info := "只观赛，不竞争奖品" if q == null else "武力 %d    军事 %d    学识 %d    谋略 %d" % [q.skill("prowess",w.today),q.skill("martial",w.today),q.skill("learning",w.today),q.skill("intrigue",w.today)]
			var r := _action(name,"banner",info, "" if q == null or q == h else w.activities.free_problem(q),func(_ev: Array) -> Dictionary:
				d.entry = pid
				_show(1)
				return g.ok(""))
			if q != null:
				r.person = q
			items.append(r)
		return items
	ui.window.summary = "国库 %d 金币    项目 %d 场    奖品品质 %d" % [h.gold, d.games.size(), int(d.style)+1]
	items = _site(d,1,view)
	if view == "sites":
		return items
	var names := []
	for game in d.games:
		names.append(g.GAMES[game])
	items.append(_go(1,"games","选择项目","swords","、".join(names) if not names.is_empty() else "至少选一场"))
	items.append(_go(1,"entry","出场    " + _entry(d),"helmet","亲自上场、派遣骑士或在看台观赛"))
	items.append(_style(d,1))
	items.append(_start(d,1))
	return items


func _entry(d: Dictionary) -> String:
	if d.entry == h.id:
		return "亲自参赛"
	if d.entry == "":
		return "旁观"
	return w.people[d.entry].name if w.living.has(d.entry) else "请重选"


func _wedding(d: Dictionary, view: String) -> Array:
	var x: Dictionary = g.promises.get(h.id, {})
	if x.is_empty() or not g.valid_pair(x):
		ui.window.summary = "尚未承诺举办婚礼"
		return [ui._look_row("婚礼承诺", "rings", "在人物页说亲时选「盛大婚礼」，双方成年后在此筹办"),
			ui._look_row("履约期限", "book", "双方成年后三年内办妥，逾期改办普通婚事，威望 -40")]
	ui.window.summary = g.wed_names(x) + "    期限 " + GameDate.text(int(x.due))
	var items := _site(d,2,view)
	if view != "sites":
		items.append(_style(d,2))
		items.append(_start(d,2))
		items.append(_action("改办普通婚事","quill","威望 -40，保留原来约定的两人","",func(ev: Array) -> Dictionary:
			var result := g.simple(h,ev)
			_show(2)
			return result,true))
	return items


func _honours() -> Array:
	var items := []
	var x: Dictionary = g.honours.get(h.id, {})
	var active := not x.is_empty() and w.living.has(x.who)
	ui.window.summary = "威望 %d    首次授衔需 100 威望" % h.prestige
	if x.is_empty():
		items.append(_action("称号    " + g.TITLES[title], "banner", "更换称号，授予一位武力至少 8 的在任骑士", "", func(_ev: Array) -> Dictionary:
			title = (title+1) % g.TITLES.size()
			_show(3)
			return g.ok("")))
	else:
		var level := g.rank(x)
		ui.window.summary = "%s    %d 级    荣耀 %d" % [x.name, level, x.glory] + (" / %d" % g.LEVELS[level] if level < 6 else "    已满级")
		var next: String = w.living[x.next].name if w.living.has(x.next) else "按武力择优"
		var current := ui._look_row("在任    " + (w.living[x.who].name if active else "暂缺"),"helmet","接任人    " + next + "    战场损伤风险 -%d%%" % (level*5))
		if active:
			current.person = w.people[x.who]
		items.append(current)
	items.append(ui._look_row("积累荣耀","crown","随军获胜 +60，比武夺魁 +110，晋级为主君带来 25 威望"))
	var pool := g.candidates(h)
	for q: Person in pool:
		var name: String = g.TITLES[title] if x.is_empty() else x.name
		var label := "指定接任" if active else "授予称号"
		var why := "威望不足" if x.is_empty() and h.prestige < 100 else ""
		if x.get("next","") == q.id:
			label = "已指定"
			why = "已是接任人"
		var r := _action(label + "    " + q.name,"helmet","武力 %d    %s" % [q.skill("prowess",w.today),w.title_of(q)],why,func(_ev: Array) -> Dictionary:
			var result := g.grant(h,q,name)
			_show(3)
			return result, x.is_empty())
		r.person = q
		items.append(r)
	if pool.is_empty():
		items.append(ui._look_row("暂无合适人选","bust","需有武力至少 8 的在任骑士，出门在外时无法受衔"))
	return items


func _history() -> Array:
	ui.window.summary = "近期盛会    最多保留六次"
	var items := []
	var logbook: Array = g.records.get(h.id, [])
	for i in logbook.size():
		var entry: Dictionary = logbook[i]
		var header: String = GameDate.text(int(entry.day)) + "    " + entry.title
		var info: Array = entry.lines.duplicate()
		for match_row in entry.get("played",[]):
			info.append(g.GAMES[match_row.game] + "    " + "，".join(match_row.podium))
			info.append("奖品    " + GreatHall.WORKS[match_row.prize][0])
			for id in match_row.hurt:
				info.append(w.people[id].name + "受伤")
		var r := _go(ui.window.tab, "report_" + str(i), header, "book", entry.lines[0])
		r.tip = "\n".join(info)
		items.append(r)
	if items.is_empty():
		items.append(ui._look_row("尚无记录","book","盛会结束后在此查阅结果"))
	return items


func _report(idx: int) -> Array:
	var logbook: Array = g.records.get(h.id, [])
	if idx < 0 or idx >= logbook.size():
		return _history()
	var entry: Dictionary = logbook[idx]
	ui.window.summary = entry.title + "    " + GameDate.text(int(entry.day))
	var items := []
	for event in entry.get("played", []):
		var line: String = g.GAMES[event.game] + "    " + w.people[event.winner].name + "夺魁    " + GreatHall.WORKS[event.prize][0]
		var scores := []
		for i in event.podium.size():
			scores.append("%d. %s" % [i+1,event.podium[i]])
		var r := ui._look_row(line,"helmet","    ".join(scores))
		r.person = w.people[event.winner]
		items.append(r)
		for id in event.hurt:
			items.append(ui._look_row(w.people[id].name + "受伤","swords",g.GAMES[event.game]))
	for j in entry.lines.size():
		if j >= entry.get("played",[]).size():
			items.append(ui._look_row(entry.lines[j],"quill",""))
	items.append(_go(ui.window.tab,"history","返回盛会纪事","book","查看其他盛会"))
	return items


func _current(a: Dictionary) -> Array:
	ui.window.summary = ui._act_line(h, a)
	var items := []
	if a.kind == "progress":
		for i in a.plan.route.size():
			var v: Person = w.people[a.plan.route[i]]
			var text: String = a.lines[i] if i < a.cursor else ("本次拜访" if i == a.cursor else "尚未到访")
			var r := ui._look_row("第 %d 站    %s" % [i+1,v.name],"bust",text)
			r.person = v
			items.append(r)
	elif a.kind == "tourney":
		for i in a.plan.games.size():
			var key: String = a.plan.games[i]
			var desc: String = a.lines[i] if i < a.cursor else g.rules(key)
			items.append(ui._look_row("第 %d 场    %s" % [i+1,g.GAMES[key]],"swords",desc))
	else:
		for q in w.activities.here(a):
			var r := ui._look_row(q.name,"bust","已到场")
			r.person = q
			items.append(r)
	items.append(ui._go_row("行程与宾客","decree","查看到场人物或提前返程",0,{},"acts"))
	return items


func rows(p: Person) -> Array:
	if h != p:
		h = p
		plans.clear()
	var win := ui.window
	var tab: int = win.tab
	var view: String = win.get("view","")
	if not art.has(tab):
		art[tab] = GrandArt.new().paint(tab)
	win.art = art[tab]
	win.extra_label = "盛会纪事" if view == "" else "返回筹备"
	if view == "history":
		return _history()
	if view.begins_with("report_"):
		return _report(view.trim_prefix("report_").to_int())
	if tab == 3:
		return _honours()
	var kind: String = g.KINDS[tab]
	var a := w.activities.current(h)
	if a.get("kind") == kind:
		return _current(a)
	if not plans.has(kind):
		plans[kind] = g.plan(h,kind)
	var d: Dictionary = plans[kind]
	if tab == 0:
		return _tour(d,view)
	if tab == 1:
		return _tourney(d,view)
	return _wedding(d,view)
