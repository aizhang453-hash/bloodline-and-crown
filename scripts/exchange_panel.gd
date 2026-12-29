extends RefCounted
## 文化页里的译书与工匠。谈妥资助前不收钱，换人时沿用原来的期限。
const Art := preload("res://scripts/exchange_art.gd")
const TAB := 5
var ui: Hud
var w: World
var e: CulturalExchange
var h: Person
var win: Dictionary
var art := {}


func _link(label: String, icon: String, line: String, args := {}) -> Dictionary:
	args.culture = h.culture
	return ui._go_row(label,icon,line,TAB,args,"culture")


func _back() -> Dictionary:
	return _link("返回学艺","book","查看各地技艺和委托记录")


func _road(r: Dictionary) -> String:
	return "%s    %s到%s" % [r.kind,w.by_id[r.a].name,w.by_id[r.b].name]


func _row(label: String, icon: String, line: String, why: String, action: Callable, confirm := true) -> Dictionary:
	return ui._choice(label,icon,line,why,func(_ev: Array) -> Dictionary: return action.call(),confirm)


func rows(hud: Hud, p: Person) -> Array:
	ui = hud
	w = ui.world
	e = w.cultures.exchange
	h = p
	win = ui.window
	var x := e.job(h)
	var craft: bool = win.get("mode",x.get("mode","")) == "craft"
	if not art.has(craft):
		art[craft] = Art.new().make(craft)
	win.art = art[craft]
	win.summary = "请教外地技艺    文化首领的研究照常推进"
	if win.culture != h.culture:
		return [_link("返回本族","book","只能为自己的文化安排学艺")]
	if win.has("archive"):
		win.summary = "近六次委托"
		var archive := [_back()]
		for entry in e.records.get(h.id,[]):
			archive.append(ui._look_row(entry.date+"    "+entry.title,"book" if entry.mode=="book" else "anvil",entry.text))
		return archive
	var other: String = win.get("source","")
	if other != "":
		var road: Dictionary = e.routes(h).get(other,{})
		if road.is_empty():
			win.summary = "道路不通，暂时不能前往"
			return [_back()]
		var inv: String = win.get("inv","")
		if inv == "":
			return _inventions(other,road)
		if not e.offers(h,other).has(inv):
			win.summary = "这项技艺已不能继续请教"
			return [_back()]
		if win.has("train"):
			return _train(other,inv)
		var who: String = win.get("who","")
		if who == "":
			return _people(other,inv)
		if not w.living.has(who) or e.envoy_problem(h,w.living[who],other) != "":
			win.summary = "人选已经不合适，请重新选择"
			return [_back(),_link("另选一人","quill",_road(road),{"source":other,"inv":inv})]
		return _method(other,inv,w.living[who])
	if win.has("replace") and not x.is_empty():
		win.summary = "继续学%s    进度和已付费用保留" % Cultures.INVENTIONS[x.inv].name
		return _sources(x.inv) + [_back()]
	var result := _active(x) if not x.is_empty() else _sources("")
	if e.records.has(h.id):
		result.append(_link("委托记录","book",e.records[h.id][0].title,{"archive":true}))
	return result


func _sources(inv: String) -> Array:
	var why := e._patron(h)
	if why != "":
		return [ui._look_row("暂时无法安排","book",why)]
	var ready := []
	var later := []
	var paths := e.routes(h)
	var pool := e.court(h)
	for id in paths:
		var choices := e.offers(h,id)
		if choices.is_empty() or (inv != "" and not choices.has(inv)):
			continue
		var lang: String = Cultures.LANGUAGES[w.cultures.all[id].language]
		var can := not e.envoys(h,id,pool).is_empty()
		var label := "向%s请教" % w.cultures.all[id].name
		var detail := _road(paths[id])+"    "+(lang if can else "需学"+lang)
		if inv == "":
			detail += "    "+Cultures.INVENTIONS[choices[0]].name
			if choices.size()>1:
				detail += "等 %d 项" % choices.size()
		var row := _link(label,"ship" if paths[id].kind=="海路" else "book",detail,{"source":id,"inv":inv})
		if can:
			ready.append(row)
		else:
			later.append(row)
	if ready.is_empty() and later.is_empty():
		return [ui._look_row("暂时没有合适的来源","book","需有邻地或商路相通，对方已掌握本族当前能学的技艺")]
	return ready+later


func _inventions(other: String, road: Dictionary) -> Array:
	win.summary = "%s    %s" % [w.cultures.all[other].name,_road(road)]
	var rows := []
	for inv in e.offers(h,other):
		var percent := float(w.cultures.all[h.culture].progress.get(inv,0))
		var name := "%s    已研究 %.1f%%" % [Cultures.INVENTIONS[inv].name,percent]
		rows.append(_link(name,ui._invention_icon(inv),Cultures.effect_text(inv),{"source":other,"inv":inv}))
	return rows + [_back()]


func _people(other: String, inv: String) -> Array:
	var lang: String = w.cultures.all[other].language
	var name: String = Cultures.LANGUAGES[lang]
	var x := e.job(h)
	var rows := []
	win.summary = "%s    选会%s的人经办" % [Cultures.INVENTIONS[inv].name,name]
	for q: Person in e.envoys(h,other):
		var label: String = q.name + ("（亲自经办）" if q == h else "")
		var line := "学识 %d    管理 %d" % [q.skill("learning",w.today),q.skill("stewardship",w.today)]
		var row: Dictionary
		if x.is_empty():
			row = _link(label,"quill",line,{"source":other,"inv":inv,"who":q.id})
		else:
			row = _row("交给"+q.name,"quill",line+"    余下 %d 个月，无需再付费" % (CulturalExchange.METHODS[x.mode].months-x.months),"",e.change.bind(h,other,q.id))
		row.person = q
		rows.append(row)
	if rows.is_empty():
		rows.append(ui._look_row("暂时没有合适的人选","book","需要会双方语言的成年领主、近臣或家人"))
	if not Cultures.speaks(h,lang):
		var why := w.cultures.tongue_problem(h,lang)
		var line := "约 %d 个月学成，再来选择经办人" % ceili(100.0 / w.cultures.tongue_rate(h))
		if not h.learning.is_empty() and why == "":
			line = "会放弃正在学的" + Cultures.LANGUAGES[h.learning.lang]
		if h.learning.get("lang","") == lang:
			why = "已学 %.1f%%，学成再来" % h.learning.done
		rows.append(_row("亲自学"+name,"quill",line,why,w.cultures.study.bind(h,lang),not h.learning.is_empty()))
	if lang != w.cultures.all[h.culture].language:
		rows.append(_link("培养译者","book","让近臣或家人学话，学成后可接手委托",{"source":other,"inv":inv,"train":true}))
	if x.is_empty():
		rows.append(_link("重选技艺","book",w.cultures.all[other].name,{"source":other}))
	return rows + [_back()]


func _train(other: String, inv: String) -> Array:
	win.summary = "培养译者    学会后再来指派"
	var rows := [_link("返回人选","quill",Cultures.INVENTIONS[inv].name,{"source":other,"inv":inv})]
	for q: Person in e.court(h):
		var lang := e.trainee_language(h,q,other)
		if lang == "":
			continue
		var line := "学识 %d    约 %d 个月学成" % [q.skill("learning",w.today),ceili(100.0 / w.cultures.tongue_rate(q))]
		var why := w.cultures.tongue_problem(q,lang)
		if not q.learning.is_empty():
			why = "正在学%s，进度 %.1f%%" % [Cultures.LANGUAGES[q.learning.lang],q.learning.done]
		var row := _row("让%s学%s" % [q.name,Cultures.LANGUAGES[lang]],"quill",line,why,e.train.bind(h,q,other))
		row.person = q
		rows.append(row)
	if rows.size() == 1:
		rows.append(ui._look_row("暂时没有人选","book","人选须在宫廷常住、已成年，并会其中一种语言"))
	return rows


func _method(other: String, inv: String, q: Person) -> Array:
	var rows := []
	var plan: String = win.get("mode","")
	win.summary = "由%s经办    %s    %s" % [q.name,w.cultures.all[other].name,Cultures.INVENTIONS[inv].name]
	if plan == "":
		for mode in CulturalExchange.METHODS:
			var info: Dictionary = CulturalExchange.METHODS[mode]
			var line := "%s %d    %d 个月    每月另加 %.2f%%" % [Traits.track_name(info.skill),q.skill(info.skill,w.today),info.months,e.monthly_gain(q,mode)]
			rows.append(_link(info.name,"book" if mode=="book" else "anvil",line,{"source":other,"inv":inv,"who":q.id,"mode":mode}))
		rows.append(_link("另选一人","quill","比较不同人选的学识和管理",{"source":other,"inv":inv}))
	else:
		var info: Dictionary = CulturalExchange.METHODS[plan]
		var title := "%s    %d 个月    每月另加 %.2f%%" % [info.name,info.months,e.monthly_gain(q,plan)]
		rows.append(ui._look_row(title,"book" if plan=="book" else "anvil","费用只付一次，途中换人不重收。掌握技艺后提前结束。"))
		var holy := w.council.member(h,"chaplain")
		var seat := w.council.seat_name(h,"chaplain")
		var who := seat+holy.name if holy != null else seat
		rows.append(_row("付 %d 金币" % info.gold,"coins","现有 %d 金币" % h.gold,e.cost_problem(h,plan,false),e.start.bind(h,other,inv,q.id,plan,false)))
		rows.append(_row("请%s相助    %d 虔诚" % [who,info.piety],"candle","现有 %d 虔诚，无需金币" % h.piety,e.cost_problem(h,plan,true),e.start.bind(h,other,inv,q.id,plan,true)))
		rows.append(_link("更换学法","quill","重新选择译书或延请工匠",{"source":other,"inv":inv,"who":q.id}))
	return rows + [_back()]


func _active(x: Dictionary) -> Array:
	var info: Dictionary = CulturalExchange.METHODS[x.mode]
	var name: String = Cultures.INVENTIONS[x.inv].name
	var q: Person = w.people[x.who]
	var progress := float(w.cultures.all[x.culture].progress.get(x.inv,0))
	win.summary = "%s    %s    %d / %d 个月    研究进度 %.1f%%" % [name,info.name,x.months,info.months,progress]
	var road: Dictionary = e.routes(h).get(x.source,{})
	var why := e._study_problem(h,x.source,x.inv,x.who,road)
	var title := "由%s经办    每月另加 %.2f%%" % [q.name,e.monthly_gain(q,x.mode)]
	if why != "":
		title = "暂停    "+why
	elif x.paused != "":
		title = "下月复工    "+q.name
	var line := "%s    %s" % [w.cultures.all[x.source].name,_road(x.road if road.is_empty() else road)]
	var details := ui._look_row(title,"book",line)
	details.person = q
	var rows := [details]
	var cost := "%d 金币" % info.gold
	if x.aid:
		cost = "%d 虔诚，由%s相助" % [info.piety,w.people[x.patron].name]
	rows.append(ui._look_row("已为本族增加 %.2f%% 进度" % x.gain,"quill","已付 "+cost+"    "+GameDate.text(int(x.start))+"开始"))
	rows.append(_link("换人或改道","ship","选择另一处来源或改派他人，不另收费用",{"replace":true}))
	rows.append(_row("撤回委托","book","保留研究进度，不退费用","",e.cancel.bind(h)))
	return rows
