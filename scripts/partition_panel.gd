extends RefCounted
## 王朝窗口的分家页。户主财产、地方选举与身后扮演的人分开显示。
const TAB := 4
const VIEWS := ["家业去向", "地方制度", "偏爱的子孙"]
const GENDER := {"equal":"男女平等", "male_only":"仅男性", "male_pref":"男性优先"}
const KINDS := {"empire":"帝国","kingdom":"王国","duchy":"公国","vice":"副王","county":"直辖郡","post":"官职"}


static func view_rect(index: int) -> Rect2:
	return Rect2(Hud.WINDOW.position + Vector2(21+index*263,154),Vector2(251,34))


static func open(ui: Hud, index: int) -> void:
	if ui.me() != null:
		ui._open_window("dynasty",TAB,{"house":ui.me().house,"view":index})


static func refresh(ui: Hud) -> void:
	var win := ui.window
	if win.get("kind") != "dynasty" or int(win.tab) != TAB or ui.me() == null or not ui.popup.is_empty():
		return
	var page: int = win.page
	open(ui,int(win.get("view",0)))
	if page > 0 and not ui.window.is_empty():
		ui.window.page = mini(page,ui._win_pages()-1)
		ui._make_window_spots()


static func header(canvas, ui: Hud, win: Dictionary) -> void:
	for i in VIEWS.size():
		var r := view_rect(i)
		var active := int(win.get("view",0)) == i
		Look.tab(canvas,r,active,canvas.hot(r))
		Look.text_center(canvas,r,VIEWS[i],17,Look.GOLD if active else Look.TEXT_DIM,"sans")
	Look.text(canvas,Hud.WINDOW.position+Vector2(24,215),win.summary,17,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,772,"sans")


static func rows(ui: Hud, p: Person) -> Array:
	var w := ui.world
	var win := ui.window
	var view: int = win.get("view",0)
	if not w.is_landed(p):
		win.summary = "家业按身份交接"
		var post := w.service.post(p)
		if w.by_id.has(post):
			return [ui._look_row(w.by_id[post].name+"行省官","book","任期结束另行任命，庄园由本家保留")]
		if not w.service.camp(p).is_empty():
			return [ui._look_row("家族营地","banner","失去领地后按营地规则交接，行省官职按任期更换")]
		if w.synod.seat(p) != "":
			return [ui._look_row("教座继任","book","新任教职者由教会评议产生，可在教会中培养本家门生")]
		return [ui._look_row("家族商号","coins","商号由本家接手，市议会另行选举")]
	if view == 2:
		return _favourites(ui,p)
	var info := Succession.preview(w,p)
	var summary := PackedStringArray([p.culture_name(),Feudal.GOVERNMENTS.get(w.government(p),"当地习俗"),Succession.NAMES.get(info.law,"本地继承法")])
	if GENDER.has(info.gender):
		summary.append(GENDER[info.gender])
	if int(info.unity) >= 0:
		summary.append("氏族团结 %d" % int(info.unity))
	win.summary = "    ".join(summary)
	if view == 1:
		return _laws(ui,p,info)
	var list := []
	var heir: Person = w.people.get(info.heir)
	var name := "尚无合适人选" if heir == null else heir.name
	var first := ui._look_row("预计由%s接手" % name if heir != null else name,"crown",info.note,info.note)
	_link(ui,first,heir)
	list.append(first)
	for line: Dictionary in info.rows:
		var q: Person = w.people.get(line.heir)
		var assignment: String = ("另行任命" if line.kind == "post" else "待定") if q == null else q.name
		var title: String = "%s    %s" % [line.name,assignment]
		var desc: String = line.reason
		if line.kind == "county" and w.by_id.has(line.id):
			var land: Dictionary = w.by_id[line.id]
			var culture: String = Person.CULTURE_NAMES.get(land.folk,Cultures.culture_name(land.folk))
			if culture != "":
				desc = culture+"    "+desc
		var row := ui._look_row(title,"book" if line.kind == "post" else "house",desc,KINDS.get(line.kind,"领地")+"    "+title+"\n"+desc)
		row.title_id = line.id
		_link(ui,row,q)
		list.append(row)
	return list


static func _link(ui: Hud, row: Dictionary, q: Person) -> void:
	if q != null:
		row.person = q
		row["do"] = func(_ev: Array) -> Dictionary:
			ui.show_person(q.id)
			return {}


static func _laws(ui: Hud, p: Person, info: Dictionary) -> Array:
	var w := ui.world
	var list := [ui._look_row("按当下局势推算","book",info.note,info.note)]
	var active: bool = w.rules.get("local_laws","off") == "on"
	if not active:
		list.append(ui._look_row("本局沿用旧制","tree","次要头衔随原法分配，氏族团结不改变分家"))
	if active and int(info.unity) >= 0:
		list.append(ui._look_row("氏族团结 %d" % int(info.unity),"tree","成年族人对家主的好感会影响团结和分家"))
	var count := 0
	for line: Dictionary in info.rows:
		var law: Dictionary = line.get("election",{})
		if not active or law.is_empty():
			continue
		count += 1
		var change: bool = not law.on
		var kind: String = line.kind
		var id: String = line.id
		var label: String = ("采用"+law.style if change else "撤销"+law.style)+"    "+line.name
		var desc: String = law.detail
		var row := ui._look_row(label,"crown",desc,desc+"\n"+line.reason)
		row.ok = law.why == ""
		row.why = law.why
		row.harsh = true
		row.title_id = id
		row["do"] = func(_ev: Array) -> Dictionary:
			var outcome := Succession.set_election(w,p,kind,id,change)
			refresh(ui)
			return outcome
		list.append(row)
	if active and count == 0:
		list.append(ui._look_row("暂无可单独推举的头衔","crown","须有采用推举传统的次要头衔，主位仍按本国继承法传承"))
	for id: String in info.candidates:
		var q: Person = w.living.get(id)
		if q == null:
			continue
		var rel := w.relation(p,q)
		var row := ui._look_row(q.name+"    "+str(q.age(w.today))+" 岁","tree","%s    %s    对你好感 %+.0f" % [w.house_name(q.house),rel if rel != "" else "族人",q.opinion_of(p).total])
		_link(ui,row,q)
		list.append(row)
	return list


static func _favourites(ui: Hud, p: Person) -> Array:
	var w := ui.world
	var selected := HeirPaths.favourite(w,p)
	ui.window.summary = "偏爱的子孙会排在改玩名单前面，头衔和财产仍按继承法分配"
	var list := []
	for q: Person in HeirPaths.relatives(w,p):
		var chosen := selected == q.id
		var label := ("取消偏爱    " if chosen else "偏爱    ")+q.name
		var why := HeirPaths.problem(w,q)
		var route := why if why != "" else HeirPaths.path_title(w,q)
		var row := ui._look_row(label,"tree","%s    %d 岁    %s" % [w.relation(p,q),q.age(w.today),route],"继位后按当时的年龄、身份和处境决定能否改玩")
		row.person = q
		var pick := "" if chosen else q.id
		row["do"] = func(_ev: Array) -> Dictionary:
			var outcome := HeirPaths.prefer(w,p,pick)
			refresh(ui)
			return outcome
		list.append(row)
	if list.is_empty():
		list.append(ui._look_row("尚无可选的子孙","tree","同王朝的子女和孙辈都可以列入偏爱人选"))
	return list
