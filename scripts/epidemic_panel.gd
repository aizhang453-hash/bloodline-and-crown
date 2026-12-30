extends RefCounted
## 纪事入口与「亡者传奇」的疫年共用同一页和同一笔赈济。
const D := preload("res://scripts/ailments.gd")
var menu: CampaignPanel
var w: World
var h: Person
var m: Remembrance
var g: Remembrance.Health
var win: Dictionary
var roster: Dictionary
var field: Dictionary


func _init(panel: CampaignPanel) -> void:
	menu = panel
	w = menu.w
	h = menu.h
	m = w.memory
	g = m.health
	win = menu.win
	roster = m.locations.roster(h)
	field = m.locations.armies()


func _link(label: String, icon: String, desc: String, tab: int, detail := "") -> Dictionary:
	return menu.link(label,icon,desc,"health",tab,detail)


func _name(id: String) -> String:
	return w.by_id[id].name if w.by_id.has(id) else "途中"


func _jump(at: String) -> Dictionary:
	var c: Dictionary = w.by_id[at]
	var row := menu.note("在地图上查看" + c.name,"banner","查看当地领主、领地和邻郡")
	var ui := menu.ui
	row.do = func(_ev: Array) -> Dictionary:
		ui.close_window()
		ui.close_person()
		ui.map.focus(c.seat,1.4)
		ui.map.set_selected(c.index)
		ui.show_county(c.index)
		return Regencies.result(true,"")
	return row


func _place(at: String) -> Array:
	var s := m.s
	var c: Dictionary = w.by_id[at]
	var x: Dictionary = s.sick[at]
	var list := []
	var pressure := m.plagues.pressure(at)
	win.summary = "%s    %s    %s    疫势 %d%%    余 %d 天" % [c.name,D.label(x),pressure.phase,pressure.value,int(x.end)-w.today]
	if s.aid.has(at):
		list.append(menu.note("已开仓赈济","wheat","当地 30 日风险降低 12 个百分点，不再波及邻郡"))
	else:
		list.append(menu.task("赈济" + c.name,"wheat","花 7 金币，民心 +10，繁荣 +2。灾期最多再持续 45 天",m.aid_problem(h,at),m.relief.bind(h,at),true))
	if at == w.activities.home(h) and not x.get("local",false):
		list.append(_door())
	var danger := []
	for id in roster:
		if m.locations.place(w.living[id],field) == at:
			danger.append(_member(w.living[id]))
	if danger.is_empty():
		list.append(menu.note("本廷无人留在此地","hut","出行前可在行程页核对前方疫区"))
	else:
		list.append(_link("留在当地的家人和廷臣    %d 人" % danger.size(),"bust","可查每个人的风险和照护安排",1))
	list.append(_link("查看当地防疫    抵御 %d" % pressure.resist,"herbs","民心 %d    繁荣 %d    国库 %d 金币" % [c.mood,c.prosper,h.gold],5,at))
	list.append(_link("查阅" + D.name_of(x),"book",D.entry(D.name_of(x))[4],6,D.name_of(x)))
	list.append(_jump(at))
	list.append(_link("返回疫区","book","查看各地灾情和赈济情况",0))
	list.append_array(danger)
	return list


func _areas(detail: String) -> Array:
	if m.affected(detail):
		return _place(detail)
	var here := w.activities.home(h)
	var local := []
	var adjacent := []
	var other := []
	var people := {}
	var patients := 0
	for id in roster:
		var q: Person = w.living[id]
		var at := m.locations.place(q,field)
		people[at] = int(people.get(at,0))+1
		if not g.complaint(q).is_empty():
			patients += 1
	for at in m.s.sick:
		if not m.affected(at):
			continue
		var c: Dictionary = w.by_id[at]
		var x: Dictionary = m.s.sick[at]
		var label: String = c.name + "    " + D.label(x)
		if at == here:
			label += "    居所"
		var flag := "已赈济" if m.s.aid.has(at) else ("可能波及邻郡" if int(x.level)>0 else "限于当地")
		var near := g.nearby(h,at)
		if near != "":
			flag = "邻近" + _name(near)
		var row := _link(label,"wheat","疫势 %d%%    余 %d 天    本廷 %d 人    %s" % [m.plagues.pressure(at).value,int(x.end)-w.today,people.get(at,0),flag],0,at)
		if at == here:
			local.push_front(row)
		elif c.lord == h.id or (h.realm != "" and c.holder == h.realm) or people.has(at):
			local.append(row)
		elif near != "":
			adjacent.append(row)
		else:
			other.append(row)
	win.summary = "疫区 %d 处    涉及本廷或辖地 %d 处    患病 %d 人    国库 %d 金币" % [local.size()+adjacent.size()+other.size(),local.size(),patients,h.gold]
	var r := []
	r.append(_link("查看家人与廷臣","bust","进入疫区后每天都有风险，疫势和在当地停留的时间都很重要",1))
	if local.is_empty() and adjacent.is_empty():
		r.append(menu.note("本廷平安" if patients == 0 else "本廷所在地暂无疫情","hut","当前没有牵涉家人、廷臣和辖地的疫区"))
	r.append_array(local)
	r.append_array(adjacent)
	r.append_array(other)
	return r


func _status(q: Person) -> String:
	var c := g.complaint(q)
	if not c.is_empty():
		return "%s    健康 %+.1f    余 %d 天%s" % [c.text,c.health,maxi(0,int(c.until)-w.today),"    已诊治" if c.has("treated") else ""]
	var x := g.exposed(q)
	var at := m.locations.place(q,field)
	if not x.is_empty() and x.at == at:
		var risk := g.estimate(q,at,field)
		return "今日 %.2f%%    30 日约 %d%%%s" % [100.0*risk.daily,risk.chance,"    专护中" if x.has("doctor") else ""]
	if m.affected(at):
		return "本轮风险已过" if m.s.sick[at].get("tested",{}).has(q.id) else "身处疫区"
	return "健康%s" % q.health_text(w.today)


func _member(q: Person) -> Dictionary:
	var at := m.locations.place(q,field)
	var title: String = q.name + "    " + roster[q.id]
	var detail := _name(at) + "    " + _status(q)
	var row := _link(title,"bust",detail,1,q.id)
	row.person = q
	return row


func _members() -> Array:
	var reports := []
	var patients := []
	var rest := []
	for id in roster:
		var q: Person = w.living[id]
		var row := _member(q)
		if not g.complaint(q).is_empty():
			patients.append(row)
		elif not g.exposed(q).is_empty():
			reports.append(row)
		else:
			rest.append(row)
	win.summary = "家人与廷臣 %d 人    患病 %d 人    预警 %d 人    点姓名查看处置" % [roster.size(),patients.size(),reports.size()]
	return patients + reports + rest


func _care(q: Person) -> Dictionary:
	var x := g.exposed(q)
	if x.has("doctor") and w.living.has(x.doctor) and w.household.job_of(h,w.living[x.doctor]) == "physician":
		return menu.task("撤回医师","herbs","停止对" + q.name + "的专护，已付费用不退","",g.withdraw.bind(h,q),true)
	var desc := "3 金币，30 日风险降低 15 个百分点。若仍染病，立即诊治"
	var label := "安排医师专护"
	if not g.complaint(q).is_empty():
		desc = "3 金币，最多恢复 1 点健康，病期最多缩短 45 天"
		if int(g.complaint(q).get("grade",0))>0:
			desc = "3 金币，最多恢复 0.5 点健康，病期最多缩短 20 天"
		label = "请医师诊治"
	return menu.task(label,"herbs",desc,g.care_problem(h,q,field),g.care.bind(h,q),true)


func _detail(q: Person) -> Array:
	var at := m.locations.place(q,field)
	var x := g.exposed(q)
	var sick := g.complaint(q)
	win.summary = "%s    %s    %s    健康 %.1f    国库 %d 金币" % [q.name,roster[q.id],_name(at),q.health(w.today),h.gold]
	var r := []
	var info := menu.note(q.name + "    " + _status(q),"bust","查看人物健康和家庭关系")
	info.person = q
	if not sick.is_empty():
		info.desc = "预计%s病愈    当前每月死亡风险 %.2f%%" % [GameDate.text(int(sick.until)),q.monthly_death_chance(w.today)*100.0]
		info.tip = "按当前健康计算，病愈后只移除本次病情的影响。"
	elif not x.is_empty() and x.at == at:
		var parts := []
		for part in g.estimate(q,at,field).parts:
			parts.append("%s %+d" % part)
		info.desc = "    ".join(parts)
		info.tip = "按当前疫势估算未来 30 天，最低 1%%。每日风险 %.2f%%，离开后解除当地预警。" % (100.0*g.estimate(q,at,field).daily)
	r.append(info)
	if not x.is_empty() or not sick.is_empty():
		r.append(_care(q))
	if not sick.is_empty() and D.BOOK.has(sick.text):
		r.append(_link("查阅" + sick.text,"book",D.entry(sick.text)[4],6,sick.text))
	if m.affected(at):
		r.append(_link("查看" + _name(at) + "的疫情","wheat","核对剩余灾期、当地赈济与闭门暂避",0,at))
	r.append(_link("宫廷照护","herbs","查看在职医师、奶妈和闭门安排",2))
	r.append(_link("返回家人与廷臣","book","对照其他人的现状",1))
	return r


func _door() -> Dictionary:
	var x := g.shelter(h)
	if not x.is_empty():
		return menu.task("结束闭门暂避","hut","原定" + GameDate.text(int(x.until)) + "恢复往来，提前结束不退威望","",g.reopen.bind(h),true)
	return menu.task("闭门暂避","hut","花 15 威望，最长 90 天。在家 30 日风险降低 20 个百分点，暂停赴会出游",g.refuge_problem(h),g.retreat.bind(h),true)


func _staff() -> Array:
	var r := []
	var home := w.activities.home(h)
	win.summary = "%s    金币 %d    威望 %d    每名医师一次可专护一人" % [_name(home),h.gold,h.prestige]
	r.append(_door())
	for job in ["physician","nurse"]:
		var name := Household.title(h,job)
		var list := w.household.holders(h, job)
		var active := g.officer(h,job,home,field)
		var desc := "十岁以下的孩子由奶妈照看" if job == "nurse" else "任命医师后可安排专护或诊治"
		if not list.is_empty():
			name += "    " + list[0].name
			desc = "暂时无法当值"
			if active != null:
				desc = "在岗    " + Household.LEVELS[w.household.level(h,job)]
				if job == "physician":
					var patient := g.attending(active)
					if m.plagues.watch(home) == active:
						desc += "    主持全郡防疫"
					else:
						desc += "    正在专护" + patient.name if patient != null else "    可以安排专护"
				else:
					desc += "    照看十岁以下的孩子"
		else:
			name += "    待任命"
		if w.council.key_of(h) != "":
			r.append(menu.ui._go_row(name,"herbs" if job == "physician" else "cradle",desc,0,{"pos":job},"court_pick"))
		else:
			r.append(menu.note(name,"herbs","有自己的宫廷后可以任命"))
	r.append(_duty())
	r.append(_link("挑选需要照护的人","bust","优先列出患病和身处疫区的人",1))
	return r


func _travel() -> Array:
	var r := []
	win.summary = "出行前留意疫区    短暂停留也有风险，已患病的人仍需休养"
	for id in roster:
		var q: Person = w.living[id]
		var at := m.locations.place(q,field)
		var desc := ""
		if q.prisoner_of != "":
			desc = "被囚"
		elif field.has(id):
			desc = "随军"
		elif not q.journey.is_empty():
			desc = "返程" if q.journey.get("back",false) else "出行"
		elif q.hostage_of != "":
			desc = "寄居"
		elif not w.service.camp(q).get("job",{}).is_empty():
			desc = "执行委托"
		elif w.east.travelling(q):
			desc = "出使"
		else:
			continue
		var warning := m.locations.route_problem(q.journey.get("path",[]))
		if m.affected(at):
			warning = "现在身处疫区"
		var row := _link(q.name + "    " + desc, "banner", _name(at) + "    " + (warning if warning != "" else "暂未发现疫区"),1,id)
		row.person = q
		r.append(row)
	if r.is_empty():
		r.append(menu.note("暂无外出行程","banner","筹办活动时可在地点列表和出行计划上查看疫区提醒"))
	r.append(menu.ui._go_row("安排活动","banner","查看可办的活动和出行地点",0,{},"acts"))
	return r


func rows() -> Array:
	var detail: String = win.get("detail","")
	match int(win.tab):
		0: return _areas(detail)
		1: return _detail(w.living[detail]) if roster.has(detail) else _members()
		2: return _staff()
		3: return _travel()
		5: return _facilities(detail)
		6: return _catalog(detail)
	win.summary = "家中疫事    最近三十六条"
	var r := []
	for x in m.s.journal:
		var row := menu.note(GameDate.text(int(x.day)),"book",x.text)
		if roster.has(x.who):
			row = _link(row.name,"book",row.desc,1,x.who)
			row.person = w.living[x.who]
		r.append(row)
	if r.is_empty():
		r.append(menu.note("尚无记录","book","遇疫、专护、染病、病愈和赈济都会记在这里"))
	return r


func _duty() -> Dictionary:
	var at := w.activities.home(h)
	var service := m.plagues
	var doc := service.watch(at)
	if doc != null and m.s.watches[at].owner == h.id:
		return menu.task("召医师回廷","herbs","停止全郡防疫，可重新安排专护或诊治","",service.assign.bind(h,false),true)
	return menu.task("请医师主持防疫","herbs","从宫廷转去照看全郡，暂时不能专护和诊治",service.watch_problem(h),service.assign.bind(h,true),true)


func _build(c: Dictionary, option: Dictionary) -> Dictionary:
	var title := Land.called(option.id,c)
	var district := Land.called(c.places[0].districts[option.d].id,c)
	var name: String = ("建造" if option.lv == 1 else "扩建") + title + "    " + Land.LEVEL_NAMES[option.lv]
	var desc := "%s    %s    %d 金币    %d 天" % [district,Land.BUILDS[option.id].desc,option.cost,option.days]
	return menu.task(name,"herbs",desc,option.why,w.land.begin.bind(h,c,0,option,w.today),true)


func _facilities(detail: String) -> Array:
	var at := detail if w.by_id.has(detail) else w.activities.home(h)
	var service := m.plagues
	var rows := []
	if detail == "all" or not w.by_id.has(at):
		win.summary = "选择一郡查看地方疾患和现有设施"
		for c in w.counties:
			if service.controls(h,c):
				rows.append(_link(c.name,"hut","地方疾患    %s    抵御 %d" % [service.local(c)[0],service.protection(c).total],5,c.id))
		if rows.is_empty():
			rows.append(menu.note("没有可以动工的领地","hut","在疫区页仍可查看各地的设施"))
		return rows
	var c: Dictionary = w.by_id[at]
	var shield := service.protection(c)
	var illness := service.local(c)
	var season := "全年" if illness[2].is_empty() else "%d 至 %d 月" % [illness[2].front(),illness[2].back()]
	if not illness[2].is_empty() and illness[2].front() > illness[2].back():
		season = "%d 月至次年 %d 月" % [illness[2].front(),illness[2].back()]
	win.summary = "%s    抵御 %d（上限 50）    国库 %d 金币    完工后生效" % [c.name,shield.total,h.gold]
	rows.append(_link("地方疾患    " + illness[0],"book",illness[1] + "    " + season + "    只影响当地，不波及邻郡",6,illness[0]))
	var parts := []
	for part in shield.parts:
		parts.append("%s +%d" % part)
	rows.append(menu.note("全郡疫势上限降低 %d%%" % shield.total,"tower","    ".join(parts) if not parts.is_empty() else "可以在村庄或" + Land.called("church",c) + "增建照护设施"))
	if service.controls(h,c):
		var work: Dictionary = c.places[0].work
		if not work.is_empty():
			rows.append(menu.note("正在建造" + Land.called(work.id,c),"anvil","余 %d 天    完工后可安排下一项" % maxi(0,int(work.done)-w.today)))
		else:
			for option in w.land.options(h,c,0):
				if option.id in ["sickhouse","alms"]:
					rows.append(_build(c,option))
		if at == w.activities.home(h):
			rows.append(_duty())
		rows.append(menu.ui._go_row("查看聚落和建筑","hut","可在其他聚落增建，或扩建已满的区",0,{"county":at},"land"))
	if m.affected(at):
		rows.append(_link("查看当地疫情","herbs","查阅余下灾期、疫势和赈济情况",0,at))
	rows.append(_link("改看其他郡","banner","查看治下各地的设施",5,"all"))
	rows.append(_jump(at))
	return rows


func _catalog(detail: String) -> Array:
	var r := []
	if not D.BOOK.has(detail):
		win.summary = "疫病和地方疾患    点病名查看病期与年龄差别"
		for key in D.BOOK:
			var d := D.entry(key)
			var label := "地方疾患" if D.is_local(key) else "疫病"
			r.append(_link(key + "    " + label,"book","病期 %d 天    %s" % [d[1],d[4]],6,key))
		return r
	var d := D.entry(detail)
	win.summary = "%s    病期 %d 天    %s" % [detail,d[1],d[4]]
	var examples := [["十岁以下",8],["十岁至五十九岁",35],["六十岁起",66]]
	for pair in examples:
		var loss: float = D.malady(detail,pair[1],0).loss
		var remaining := 5.0-loss
		r.append(menu.note(pair[0] + "    健康损失 %.1f" % loss,"herbs","以健康 5 为例，降至 %.1f，每月死亡风险约 %.2f%%" % [remaining,Person.monthly_risk(remaining)*100.0]))
	var title := "只在当地出现" if D.is_local(detail) else "灾难性疫情"
	var text := "地方疾患不会向邻郡扩散" if D.is_local(detail) else ("上表已经计入黑死病的损失" if detail=="黑死病" else "灾难性疫情额外损失 0.5 健康")
	r.append(menu.note(title,"book",text))
	r.append(_link("返回病录","book","查看其他病名和病期",6))
	return r
