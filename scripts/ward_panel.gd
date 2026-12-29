class_name WardPanel
extends RefCounted
## 宫廷里孩子与摄政的日常。姓名单独成行，原有老师和职位页仍负责任命。
const TABS := ["成长","奶妈","人质","摄政"]
const Art := preload("res://scripts/ward_art.gd")
var ui: Hud
var w: World
var g: Wardship
var r: Regencies
var h: Person
var art := {}


func _init(hud: Hud) -> void:
	ui = hud
	w = hud.world
	g = w.wards
	r = w.regency


func _go(label: String,icon: String,desc: String,tab: int,view := "") -> Dictionary:
	return ui._go_row(label,icon,desc,tab,{"view":view},"wards")


func _row(title: String,icon: String,desc: String,why: String,callback: Callable,confirm := false) -> Dictionary:
	var row := ui._choice(title,icon,desc,why,callback,confirm)
	row.nav = true
	return row


func _face(q: Person, row: Dictionary) -> Dictionary:
	row.person = q
	return row


func _run(_ev: Array, action: Callable) -> Dictionary:
	var answer: Dictionary = action.call()
	ui.refresh_wards()
	return answer


func _event(ev: Array,p: Person,key: String) -> Dictionary:
	return g.request(h,p,key,ev)


func _episode(p: Person,key: String) -> Dictionary:
	var text := "根据孩子的选择，留下性格倾向与往事"
	if key=="counsel":
		text = "与摄政一起处理桥税纠纷，学习如何理政"
	elif key in g.CARE:
		text = "听奶妈讲述孩子最近的变化"
	elif key == "letter":
		text = "回信、结识玩伴或提前送孩子回家"
	return _row(g.STORIES[key][0],"quill",text,g.problem(h,p,key),_event.bind(p,key))


func _open_school(_ev: Array, p: Person) -> Dictionary:
	if not ui.world.is_player_court(p) or p.hostage_of != "" or p.adult(w.today):
		return r.result(false,"现在无法安排教育")
	ui.show_person(p.id)
	ui._open_teacher()
	return r.result(true,"")


func _history(_ev: Array,p: Person) -> Dictionary:
	ui.show_person(p.id)
	ui._open_window("bonds")
	return r.result(true,"")


func _line(p: Person) -> String:
	if p.age(w.today)<6:
		return "满 6 岁后拜师" + ("    奶妈照料中" if g.attends(h,p) and g.nurse(h)!=null else "")
	var q := g.teacher(p)
	var text := "请选老师" if q == null else "老师    "+q.name
	if p.focus != "":
		text += "    %s    学业 %.1f" % [Traits.track_name(p.focus),p.edu_points]
	return text


func _children(guests: bool) -> Array:
	var pool := w.household.hostages(h) if guests else g.children(h)
	var rows := []
	var win := ui.window
	win.summary = "寄居宫廷 %d 人    满 16 岁或取得领地后回家" % pool.size() if guests else "照料中的孩子 %d 人    6 岁拜师，16 岁成年" % pool.size()
	var tab := 2 if guests else 0
	for p: Person in pool:
		var label := "%s    %d 岁" % [p.name,p.age(w.today)]
		var desc := _line(p)
		if guests:
			var parent: Person = w.people.get(p.father)
			if parent != null:
				desc = parent.name+"家    "+desc
		rows.append(_face(p,_go(label,"book",desc,tab,p.id)))
	if pool.is_empty():
		if guests:
			rows.append(ui._look_row("尚无人质","tower","战后接来的孩子能在这里求学、结交同伴，也能提前回家"))
		else:
			rows.append(ui._look_row("暂无需要照料的孩子","cradle","年幼的领主、家中的孩子与自己教导的学生会出现在这里"))
	return rows


func _student(p: Person, tab: int) -> Array:
	var rows := []
	var age := p.age(w.today)
	ui.window.summary = "%s    %d 岁    %s" % [p.name,age,_line(p)]
	if tab == 2:
		rows.append(_episode(p,"letter"))
		if age >= 6:
			rows.append(_go("在宫廷求学","book","为寄居的孩子安排老师，每位老师最多带三人",2,"guest_"+p.id))
	elif age>=6 and w.is_player_court(p):
		rows.append(_row("安排教育","book","更换老师，选择学习方向","",_open_school.bind(p)))
		for id in w.memory.s.friends:
			var kept: Dictionary = w.memory.s.friends[id]
			if kept.owner == h.id and kept.stage == "keep" and w.living.has(kept.who):
				var friend: Person = w.people[kept.who]
				var row := ui._go_row("向%s递拜帖" % friend.name,"quill","查看故交的旧事，选择要拜师的孩子",1,{"book":"memory","detail":id},"campaign")
				rows.append(_face(friend,row))
	if age>=6:
		rows.append(_episode(p,g.episode(p)))
		var teacher := g.teacher(p)
		if teacher != null:
			rows.append(_face(teacher,_go("传授性格    "+teacher.name,"quill","请老师言传身教，孩子可以拒绝，每两年一次",tab,"traits_"+p.id)))
	elif tab!=2:
		rows.append(_go("奶妈照料","cradle","安排奶妈，见证幼年往事",1))
	if not p.taught.is_empty():
		var learned := p.taught.map(func(t: String) -> String: return Traits.get_trait(t).name)
		rows.append(ui._look_row("性格倾向","book","、".join(learned)+"    成年时可能保留"))
	rows.append(_face(p,_row("孩子的往事","quill","回顾一路上遇见的人和事","",_history.bind(p))))
	if tab==2:
		rows.append(_row("提前送回","banner","父母好感 +20，保留所学与交情","",_return_home.bind(p),true))
	return rows


func _return_home(ev: Array,p: Person) -> Dictionary:
	var res := w.household.send_home(h,p,w.today,ev,true)
	ui._open_window("wards",2)
	return res


func _tutors(p: Person) -> Array:
	ui.window.summary = p.name + "    选择在异乡授课的人"
	var rows := []
	for q: Person in g.guest_teachers(h,p):
		var desc := "学识 %d    学生 %d / 3" % [q.skill("learning",w.today),w.wards_of(q)]
		var why := "正在授课" if q.id == p.guardian else ""
		rows.append(_face(q,_row("拜师    "+q.name,"book",desc,why,_run.bind(g.teach_guest.bind(h,p,q)))))
	if rows.is_empty():
		rows.append(ui._look_row("没有空闲的老师","book","可在宫廷职位里另聘老师"))
	return rows


func _traits(p: Person) -> Array:
	var q := g.teacher(p)
	var rows := []
	if q == null:
		return _student(p,int(ui.window.tab))
	ui.window.summary = "%s教导%s    接受机会 %d%%" % [q.name,p.name,g.chance(p,q)]
	for t: String in q.personality():
		var desc := "接受后优先考虑这种性格，成年时可能保留"
		var info := Traits.get_trait(t)
		var row := _row("传授    "+info.name,"book",desc,g.influence_problem(h,p,t),_run.bind(g.influence.bind(h,p,t)))
		row.tip = info.get("desc",desc)
		rows.append(row)
	if rows.is_empty():
		rows.append(ui._look_row("尚无可传授的性格","book","这位老师仍然能教授学业"))
	return rows


func _care() -> Array:
	var q := g.nurse(h)
	var rows := []
	ui.window.summary = "奶妈照料不满 10 岁的孩子    月俸 0.1 金币"
	var manage := ui._go_row("聘请奶妈" if q==null else "在任    "+q.name,"cradle","前往宫廷职位安排人选",0,{"pos":"nurse"},"court_pick")
	if q != null:
		manage.person = q
		manage.desc = Household.effect("nurse",w.household.level(h,"nurse"))+"    管理职位"
	rows.append(manage)
	var pool := g.children(h)+w.household.hostages(h)
	for p: Person in pool:
		if not g.attends(h,p):
			continue
		var row := _episode(p,g.episode(p,true))
		row.name = p.name+"    "+row.name
		row.desc = "%d 岁    " % p.age(w.today) + row.desc
		if q==null:
			row.why = "尚无奶妈"
		rows.append(_face(p,row))
	if rows.size()==1:
		rows.append(ui._look_row("暂无幼儿","cradle","可以照料幼主、自家幼儿和寄居宫廷的孩子"))
	return rows

func _agent_change(ev: Array, choice: String, q: Person = null) -> Dictionary:
	var answer: Dictionary
	match choice:
		"pick": answer = r.appoint(h,q)
		"review": answer = r.review(h,ev)
		"talk": answer = r.negotiate(h,ev)
		"vote": answer = r.persuade(h,q,ev)
		_: return r.result(false,"已失效")
	if choice == "pick" or r.current(h).is_empty():
		ui._open_window("wards",3)
	else:
		ui.refresh_wards()
	return answer


func _regents() -> Array:
	var rows := []
	ui.window.summary = "指定代政人    幼主继位或自己出境时优先任用"
	for q: Person in r.candidates(h):
		var reason := "已指定" if r.designated.get(h.id,"") == q.id else ""
		var how := "有野心" if q.has_trait("ambitious") else "可代政"
		var desc := "%s    好感 %+d    管理 %d    外交 %d" % [how,q.opinion_of(h).total,q.skill("stewardship",w.today),q.skill("diplomacy",w.today)]
		rows.append(_face(q,_row("指定    "+q.name,"crown",desc,reason,_agent_change.bind("pick",q))))
	if rows.is_empty():
		rows.append(ui._look_row("暂无合适人选","council","可从近亲、大臣、封臣和廷臣中选人，空缺时由议会代管"))
	return rows


func _support() -> Array:
	var rows := []
	var x := r.current(h)
	var vote := r.backing(h)
	ui.window.summary = "议会支持 %d / %d 票    摄政不参与表决" % [vote.yes,vote.need]
	for q: Person in vote.members:
		var yes: bool = x.support.has(q.id)
		var cost := 10 if q.opinion_of(h).total>=0 else 20
		var text := "%s    好感 %+d" % [w.council.seat_name(h,w.council.seat_of(h,q)),q.opinion_of(h).total]
		if not yes:
			text += "    基础压力 +%d" % cost
		rows.append(_face(q,_row(("支持亲政    " if yes else "争取    ")+q.name,"decree",text,"已支持" if yes else "",_agent_change.bind("vote",q))))
	if rows.is_empty():
		rows.append(ui._look_row("无大臣可表决","council","先在议会任命大臣，也可直接与摄政谈判"))
	return rows


func _regency(view: String) -> Array:
	var win := ui.window
	var x := r.current(h)
	if x.is_empty():
		if view=="regents":
			return _regents()
		var chosen: Person = w.living.get(r.designated.get(h.id,""))
		win.summary = "亲政中    已指定"+chosen.name if chosen != null else "亲政中    尚未指定代政人"
		var act := _go("指定摄政" if chosen==null else "更换人选","crown","优先在未成年继承人接位或自己出境时启用",3,"regents")
		if chosen!=null:
			act.person = chosen
		return [act,ui._look_row("幼主继位","throne","16 岁通常交权，权势达到 70 才可能拖延，最迟 18 岁亲政"),
			ui._look_row("临时代政","banner","出境时受托处理日常事务，回到境内就交权")]
	var q: Person = w.living.get(x.agent)
	var rows := []
	var name := q.name if q!=null else "议会代管"
	win.summary = "临时代政    "+name if x.trip else "%s    %s    权势 %d / 100" % ["成年共治" if x.delayed else "幼主摄政",name,x.power]
	if x.trip:
		var about := ui._look_row("出境期间代政","banner","返境自动交权，临时代政不积累权势")
		return [_face(q,about) if q!=null else about]
	if x.delayed:
		if view=="votes":
			return _support()
		var vote := r.backing(h)
		rows.append(_row("谈判交权","quill","让出 25 威望，立即亲政","威望不足" if h.prestige<r.FEE else "",_agent_change.bind("talk"),true))
		rows.append(_go("争取议会支持","council","已获 %d 票，需要 %d 票，通过后立即亲政" % [vote.yes,vote.need],3,"votes"))
		rows.append(ui._look_row("等候归政","crown","每月转给摄政 1 威望，最迟 %s 亲政" % GameDate.text(h.birth_day+18*r.YEAR)))
	else:
		if q!=null:
			var risk := "有拖延风险" if r.reluctant(h,q,x) else "目前愿意交权"
			var info := "好感 %+d    %s    每年办事为你增加 5 威望" % [q.opinion_of(h).total,risk]
			rows.append(_face(q,ui._look_row("掌印    "+q.name,"throne",info)))
			rows.append(_episode(h,"counsel"))
			var reason := GameDate.text(int(x.review))+"后再查" if w.today<x.review else ""
			rows.append(_row("亲自查账","book","摄政权势 -15，基础压力 +10，每年一次",reason,_agent_change.bind("review")))
		rows.append(ui._look_row("交权日期","crown","16 岁生日 %s，权势低于 70 必定交权" % GameDate.text(h.birth_day+16*r.YEAR)))
		rows.append(ui._look_row("权势如何增长","decree","每年 +5，有野心或好感为负时 +9。18 岁一定亲政"))
	return rows


func rows(owner: Person) -> Array:
	h = owner
	var win := ui.window
	var tab: int = win.tab
	if not art.has(tab):
		art[tab] = Art.new().paint(tab)
	win.art = art[tab]
	var view: String = win.get("view","")
	var id := view.trim_prefix("traits_").trim_prefix("guest_")
	win.back = {"kind":"court","tab":0,"view":"","title":"返回宫廷"}
	if view != "":
		var back := id if view!=id else ""
		win.back = {"kind":"wards","tab":tab,"view":back,"title":"返回"+TABS[tab]}
	if tab == 3:
		return _regency(view)
	if tab == 1:
		return _care()
	var p: Person = w.living.get(id)
	if not g.cares_for(h,p) or (tab==2) != (p.hostage_of!=""):
		return _children(tab==2)
	if view.begins_with("traits_"):
		return _traits(p)
	if view.begins_with("guest_"):
		return _tutors(p)
	return _student(p,tab)
