extends RefCounted


func _voice(p: Person, e: Dictionary) -> String:
	if e.speaker == null:
		return "尚缺译员"
	return "君主通晓" if e.speaker == p else e.speaker.name + "传译"


func _preview(e: Dictionary, in_force: bool) -> String:
	if e.speaker == null and not in_force:
		return "学会后气派目标 %+d" % e.direct
	return "气派目标 %+d" % e.bonus


func rows(ui: Hud, p: Person) -> Array:
	var w := ui.world
	var g := w.hall.speech
	var win := ui.window
	var cap := w.cultures.capital_of(p)
	var active := g.current(p)
	var selected: String = win.get("language", "")
	var langs := g.choices(p)
	var native: String = Cultures.LANGUAGES[Cultures.language_of(p.culture)]
	var local: String = Cultures.LANGUAGES.get(Cultures.language_of(cap.get("folk", "")), "不详")
	var status := "尚未颁令" if g.fixed(p) == "" else "气派目标 %+d" % g.bonus(p)
	var list := []
	win.summary = "君主母语 %s    宫廷 %s    首府 %s    %s" % [native, Cultures.LANGUAGES[active], local, status]
	if selected not in langs:
		win.detail = "选一种语言查看任官和学话安排。颁令花 %d 威望，五年内不得更改。" % g.FEE
		var groups := g.lands(p)
		for lang in langs:
			var e := g.effect(p, lang)
			var title: String = Cultures.LANGUAGES[lang]
			if lang == active:
				title += "    沿用母语" if g.fixed(p) == "" else "    现行通用语"
			var row := ui._go_row(title, "book" if lang != active else "quill",
				"境内 %d / %d 地    同语宫廷 %d    %s    %s" % [e.count, e.total, e.kin, _voice(p, e), _preview(e, g.fixed(p) == lang)], 4, {"language":lang})
			if groups.has(lang):
				row.tip = "、".join(groups[lang].slice(0, 12)) + ("等地" if groups[lang].size() > 12 else "")
			list.append(row)
		return list
	var name: String = Cultures.LANGUAGES[selected]
	var preview := g.effect(p, selected)
	win.detail = "%s    本地 %d / %d    同语宫廷 %d    %s    %s" % [name, preview.count, preview.total, preview.kin, _voice(p, preview), _preview(preview, g.fixed(p) == selected)]
	if win.get("train_language", false):
		list.append(ui._go_row("返回" + name, "book", "学成后保留原来的母语和已学语言", 4, {"language":selected}))
		for q: Person in w.cultures.exchange.court(p):
			if Cultures.speaks(q, selected) or (q != p and w.is_landed(q)):
				continue
			var why := g.study_problem(p, q, selected)
			var role := "君主" if q == p else "廷臣"
			var office := w.household.job_of(p, q)
			if office != "":
				role = Household.title(p, office)
			var progress := "约 %d 个月" % ceili(100.0 / w.cultures.tongue_rate(q))
			if not q.learning.is_empty():
				progress = "正在学%s    %d%%" % [Cultures.LANGUAGES[q.learning.lang], q.learning.done]
			var row := ui._choice(q.name + "学" + name, "quill",
				"%s    母语 %s    %s" % [role, Cultures.LANGUAGES[Cultures.language_of(q.culture)], progress], why,
				func(_ev: Array) -> Dictionary: return g.study(p, q, selected))
			row.person = q
			row.hint = not q.learning.is_empty()
			list.append(row)
		if list.size() == 1:
			list.append(ui._look_row("没有待学的人", "book", "在廷的君主和无地成年廷臣已通晓" + name))
		return list
	var why := g.problem(p, selected)
	var appointed := g.fixed(p) == selected
	if appointed:
		list.append(ui._look_row(name + "已定为通用语", "decree", GameDate.text(int(w.hall.state(p).language_day) + g.TERM) + "起可再改，换君主后沿用"))
	else:
		list.append(ui._choice("定" + name + "为通用语", "decree", "花 %d 威望，换君主后沿用。五年后可改" % g.FEE,
			why, func(_ev: Array) -> Dictionary: return g.decree(p, selected), true))
	list.append(ui._go_row("安排学" + name, "book", "君主可亲自学，也可选无地廷臣。不会中断已有课业", 4, {"language":selected, "train_language":true}))
	var offices := []
	for pos in g.POSTS:
		offices.append(Household.title(p, pos))
	list.append(ui._go_row("查看宫廷职位", "bust", "、".join(offices) + "通晓通用语时合适程度 +10，否则减 10", 3))
	list.append(ui._look_row("议事与传译", "quill", "本地用语最多加 5 气派，同语宫廷最多加 3。依赖译员减 2",
		"君主不懂通用语时，由在廷的双语大臣或宫廷官员传译。若无人传译，语言对气派目标的影响改为减 4。"))
	list.append(ui._go_row("返回各地用语", "book", "查看其他语言和领地分布", 4))
	return list
