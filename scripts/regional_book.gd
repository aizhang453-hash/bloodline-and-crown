extends RefCounted
## 只跟随当前图页。翻阅往后年代不会创建人物，也不会结算记事。
const Local := preload("res://scripts/local_lore.gd")
const Book := preload("res://scripts/chronicle.gd")
var panel: CampaignPanel
var w: World
var me: Person
var sheet: Dictionary
var tab: int
var year: int
var detail: String
var result := []
var folk := {}
var rites := {}
var rulers := {}


func rows(owner: CampaignPanel) -> Array:
	panel = owner
	w = owner.w
	me = owner.h
	tab = int(owner.win.tab)
	detail = owner.win.get("detail", "")
	year = GameDate.from_day(w.today)[0]
	var index := int(owner.ui.map.sheet)
	sheet = w.atlas.sheets[index]
	owner.win.head = sheet.label + "地方志"
	for c in w.counties:
		if int(c.get("sheet", 0)) == index:
			folk[c.folk] = int(folk.get(c.folk, 0)) + 1
			rites[c.rite] = int(rites.get(c.rite, 0)) + 1
			rulers[c.holder] = true
	var hint: String = ["点一种文化，查看当地技艺","文化首领可选定研究方向","教派与圣地随年代开放","点选本族兵种招募","在当地相应的区内兴建","点头像查看生平","记载本局见闻和历代大事"][tab]
	owner.win.summary = "%s    %d 年    %s" % [sheet.name, year, hint]
	match tab:
		2: _faith()
		5: _people()
		6: _history()
		_:
			var ids := folk.keys()
			ids.sort_custom(func(a: String,b: String) -> bool:
				if a == b: return false
				if a == me.culture or b == me.culture: return a == me.culture
				return folk[a] > folk[b] if folk[a] != folk[b] else a < b)
			if detail in folk:
				ids = [detail]
			for id in ids:
				_culture(id)
			if detail in folk:
				result.append(panel.link("查看本区所有文化","book","返回技艺一览","lore",tab))
	if result.is_empty():
		result.append(panel.note("暂无记录","book","切换地图可查看其他地区"))
	return result


func _culture(id: String) -> void:
	var x: Dictionary = w.cultures.all[id]
	var line: String = x.get("line",id)
	var title: String = x.name
	if tab == 0:
		var list := []
		for t in x.traditions:
			list.append(Cultures.TRADITIONS[t].name)
		var active := w.cultures.has_tradition(id, "custom_" + line)
		var desc: String = str(folk[id]) + " 郡    " + Cultures.LANGUAGES[x.language] + "    " + Cultures.ERAS[int(x.era)][0]
		var row := panel.link(title + ("    " + Local.LINES[line].title if active else ""), "quill",desc,"lore",1,id)
		row.tip = desc + "\n" + "、".join(list)
		if active:
			var info: Dictionary = Cultures.TRADITIONS["custom_" + line]
			row.icon = info.icon
			row.desc += "    " + info.desc
			row.tip += "\n" + info.desc
		result.append(row)
		return
	if not Local.LINES.has(line):
		result.append(panel.note(title,"book","沿用已有的技艺与传统，可到文化页面查阅"))
		return
	for phase in 4:
		var code := Local.tech_id(line, phase)
		var idea: Dictionary = Cultures.INVENTIONS[code]
		var learned := w.cultures.knows(id,code)
		var state: String = "已掌握" if learned else "须学会" + idea.name
		if tab == 1:
			_idea(id,code,idea,x,learned)
		elif tab == 3 and phase % 2 == 0:
			var unit: Dictionary = Troops.TYPES[code]
			var desc := "%s    %d 人    伤害 %d    坚韧 %d    擅长%s" % [title,unit.men,unit.dmg,unit.tough,Land.TERRAIN[unit.good[0]].name]
			if id == me.culture and learned:
				var cost := "%d %s" % [w.troops.cost(me,code), w.troops.currency(me)]
				result.append(panel.button("招募" + unit.name + "    " + cost,unit.icon,desc,w.troops.recruit_problem(me,code),panel._recruit_local.bind(code),true))
			else:
				result.append(panel.note(unit.name + "    " + state,unit.icon,desc))
		elif tab == 4 and phase % 2 == 1:
			var b: Dictionary = Land.BUILDS[code]
			var district: Dictionary = Land.DISTRICTS[b.district]
			result.append(panel.note(b.name + "    " + state,district.icon,"%s    %s    %s" % [title,district.name,b.desc]))



func _idea(id: String, code: String, info: Dictionary, x: Dictionary, known: bool) -> void:
	var state := "已掌握"
	var why := ""
	if not known:
		why = w.cultures.focus_problem(me,id,code)
		if year < info.year:
			state = "%d 年开放" % info.year
		elif int(x.era) < info.era:
			state = "待进入" + Cultures.ERAS[info.era][0]
		else:
			state = "%s  %d%%" % ["专心研究" if x.focus == code else "已有进展",x.progress.get(code,0)]
	var name := "%s    %s    %s" % [x.name, info.name, state]
	var row := panel.note(name, "book",info.desc)
	if not known and why == "" and x.focus != code:
		row = panel.button(name,"quill",info.desc + "    点选专心研究","",panel._focus_local.bind(id,code))
	row.tip = "%s\n%s，最早 %d 年" % [info.desc,Cultures.ERAS[info.era][0],info.year]
	if not known:
		if year >= info.year and x.era >= info.era:
			row.tip += "\n每月进展 %.2f%%，专心后 %.2f%%" % [w.cultures.learn_rate(id,code).total,w.cultures.learn_rate(id,code,true).total]
		if why != "":
			row.tip += "\n" + why
	result.append(row)


func _on_map(id: String) -> bool:
	return w.by_id.has(id) and int(w.by_id[id].get("sheet",0)) == panel.ui.map.sheet


func _faith() -> void:
	var shown := rites.keys()
	for id in Rites.CENTRES:
		if id not in shown and Rites.CENTRES[id].any(_on_map):
			shown.append(id)
	for id in shown:
		var info := Rites.info(id)
		var centres := []
		for place in Rites.CENTRES.get(id,[]):
			if _on_map(place):
				centres.append(w.by_id[place].name)
		var state := "%d 郡" % rites.get(id,0)
		if year < int(info.get("year",0)):
			state = "%d 年开放" % info.year
		var tenets := []
		for t in info.tenets:
			tenets.append(Rites.TENETS[t].name)
		var row := panel.note(info.name + "    " + state,"book",Rites.FAITHS[info.faith].name + "    " + "、".join(tenets))
		row.tip = row.desc
		if not centres.is_empty():
			row.tip += "\n传习地    " + "、".join(centres)
		result.append(row)
	for place in Church.PLACES.values():
		if not _on_map(place.county):
			continue
		var state := "可以朝圣" if w.church.site_open(place) else "%d 年开放" % place.year
		result.append(panel.note(place.name + "    " + state,"tower",w.by_id[place.county].name + "    " + Rites.FAITHS[place.faith].name + "信徒的圣地"))


func _people() -> void:
	var seen := {}
	var entries := w.chronicle.entries
	for i in range(entries.size()-1,-1,-1):
		var e: Dictionary = entries[i]
		var item: Dictionary = Book.by_id[e.id]
		if not w.people.has(e.who) or seen.has(e.who) or item.get("region","west") != sheet.id:
			continue
		seen[e.who] = true
		_person(w.people[e.who],Book.date_text(item) + "    " + item.title,item.fact)
	for rid in rulers:
		var p := w.ruler(rid)
		if p != null and not seen.has(p.id):
			_person(p,w.realm_name(rid) + "    " + w.title_of(p),p.note)


func _person(p: Person, label: String, tip: String) -> void:
	var row := panel.note(p.name + ("    已故" if not p.alive else ""),"book",label)
	row.person = p
	row.tip = label + "\n" + tip
	row.do = panel._show_local.bind(p.id)
	result.append(row)



func _detail_lines(label: String, icon: String, text: String) -> void:
	var remaining := text
	var heading := label
	while remaining != "":
		var count := mini(33, remaining.length())
		if remaining.length() > count:
			# 优先在句尾分行，避免下一行只剩两三个字。
			var clause := remaining.left(count)
			var at := clause.rfind("。")
			if at < 8:
				at = clause.rfind("，")
			if at >= 8:
				count = at + 1
		result.append(panel.note(heading, icon, remaining.left(count)))
		remaining = remaining.substr(count)
		heading = "续"


func _history() -> void:
	var actual := {}
	for e in w.chronicle.entries:
		actual[e.id] = e
	if detail.begins_with("record/"):
		var pair := detail.split("/")
		var item: Dictionary = Book.by_id[pair[2]]
		var labels := []
		for id in item.places:
			if w.by_id.has(id):
				labels.append(w.by_id[id].name)
		panel.win.summary = Book.date_text(item) + "    " + item.title
		result.append(panel.link("回到年表","book","    ".join(labels),"lore",6,pair[1]))
		var offset := 0
		while offset < item.fact.length():
			result.append(panel.note("历史记载" if offset == 0 else "续","quill",item.fact.substr(offset,35)))
			offset += 35
		if actual.has(item.id):
			var e: Dictionary = actual[item.id]
			_detail_lines("本局    " + e.realm, "banner", e.result)
			if e.choice != "":
				_detail_lines("当时的决定", "throne", e.choice)
			if e.get("followup","") != "":
				_detail_lines("后续","quill",e.followup)
			for key in ["battle", "siege", "peace"]:
				if e.get(key, "") != "":
					_detail_lines({"battle":"战报", "siege":"围城", "peace":"战事结局"}[key], "banner", e[key])
			if w.people.has(e.who):
				_person(w.people[e.who],e.get("title",item.title),e.result)
		elif w.chronicle.reports.has(item.id):
			_detail_lines("本局未发生", "book", w.chronicle.reports[item.id])
		result.append(panel.note("出处","book",Book.data.sources[item.ref].get_slice("/",2)))
		return
	var archive := detail == "all"
	if archive:
		result.append(panel.link("返回本局记事","book","正在查阅历史，后来的事件与人物只供预览","lore",6))
	else:
		result.append(panel.link("查阅历代大事    867 至 1453 年","book","按年代倒序排列，点一条可对照本局结果","lore",6,"all"))
	for i in range(Book.timeline.size()-1,-1,-1):
		var item: Dictionary = Book.timeline[i]
		if item.get("region","west") != sheet.id or (not archive and not actual.has(item.id)):
			continue
		var desc: String = item.fact
		if not archive:
			var record: Dictionary = actual[item.id]
			desc = record.realm + "    " + record.result
		elif w.chronicle.reports.has(item.id):
			desc = "本局未发生    " + w.chronicle.reports[item.id]
		var short := desc if desc.length() <= 34 else desc.left(33) + "…"
		var heading: String = item.title if archive else actual[item.id].get("title", item.title)
		var row := panel.link(Book.date_text(item) + "    " + heading,"quill",short,"lore",6,"record/" + detail + "/" + item.id)
		row.tip = item.fact if archive else desc
		result.append(row)
	if result.size() == 1:
		var text := "尚无本区记事，其他地图可单独查阅"
		if w.rules.timeline != "historical":
			text = "已关闭历史事件，仍可查阅历代大事"
		result.append(panel.note("本局记事","quill",text))
