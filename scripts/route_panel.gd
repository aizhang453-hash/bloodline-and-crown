extends RefCounted
## 普通活动共用的去程和回程规划。草稿留在窗口里，保存时才写回活动。

const Routes := preload("res://scripts/travel_routes.gd")
const FRAME := Rect2(1030, 78, 748, 900)
const OPEN := Rect2(1514, 124, 188, 46)
const PER_PAGE := 5
const MODES := ["normal", "safe", "avoid"]
const TIPS := ["按原来的道路和航线行走", "尽量减少途中遇险的机会，可能多走几天", "尽量少经过眼下的疫区。途经地和终点仍会到访"]
const DIRECTIONS := ["out", "back"]


static func open(h: Hud) -> void:
	h.close_person()
	h.close_county()
	h._open_window("act_route")


static func setup(h: Hud) -> void:
	var win := h.window
	if win.get("tracking", false):
		win.side = "out"
		win.edit = {"out":{"via":[]}}
		win.suggest = false
		win.rows = []
		track(h, true)
		return
	win.edit = h.act_draft.get("route", {}).duplicate(true)
	for key in DIRECTIONS:
		if not win.edit.has(key):
			win.edit[key] = {"via": [], "mode": "normal"}
	win.side = "out"
	win.suggest = false
	win.rows = []
	refresh(h, true, false)


static func can_follow(p: Person) -> bool:
	return p.journey.has("act") and not p.journey.get("path", []).is_empty()


static func follow(h: Hud, _events: Array) -> Dictionary:
	if h.me().journey.get("path", []).is_empty():
		h._open_window("acts")
	else:
		h.close_person()
		h.close_county()
		h._open_window("act_route", 0, {"tracking":true})
	return {"ok": true, "text": ""}


static func track(h: Hud, first := false) -> void:
	var win := h.window
	var q := h.world.activities.routes.remaining(h.me())
	if q.is_empty():
		h._open_window("acts")
		return
	var previous: String = win.get("trip", {}).get("out", {}).get("origin", "")
	win.trip = {"out": q}
	h.map.travel_preview = {"route": q, "via": [], "tracking": true}
	if first or previous != q.origin:
		var id: String = Activities.ROME_GATE if q.origin == "rome" else q.origin
		var sheet: int = h.world.by_id[id].get("sheet", 0)
		if h.map.sheet != sheet:
			h.map.switch_sheet(sheet)
		h.map.frame_trip()
	h.map.overlay.queue_redraw()
	_rows(h)
	if not first:
		_redraw(h)


static func refresh(h: Hud, fit := false, update := true) -> void:
	var win := h.window
	var ac := h.world.activities
	var r := ac.routes
	var p := h.me()
	var d := h.act_draft
	var at := h._act_at()
	var trip := r.book(p, at, d.kit, win.edit)
	win.trip = trip
	win.total = ac.cost(p, d.kind, d.place, d.style, d.kit) + int(trip.fee)
	var choice: Dictionary = win.edit[win.side]
	var q: Dictionary = trip[win.side]
	win.options = {}
	for mode in MODES:
		if mode == choice.mode:
			win.options[mode] = q
		else:
			win.options[mode] = r.quote(p, at, d.kit, {"mode": mode, "via": choice.via}, win.side == "back", trip.out.sights if win.side == "back" else [])
	h.map.travel_preview = {"route": q, "via": choice.via}
	if fit:
		if not update:
			var origin: String = Activities.ROME_GATE if q.origin == "rome" else q.origin
			var sheet: int = h.world.by_id.get(origin, {}).get("sheet", 0)
			if h.map.sheet != sheet:
				h.map.switch_sheet(sheet)
		h.map.frame_trip()
	h.map.overlay.queue_redraw()
	_rows(h)
	if update:
		_redraw(h)


static func _rows(h: Hud) -> void:
	var win := h.window
	var q: Dictionary = win.trip[win.side]
	win.rows = _sights(h, q) if win.suggest else q.legs
	win.page = clampi(win.page, 0, h._win_pages() - 1)


## 只列当前分区尚未看过、沿原路也看不到的名胜，按离旅路的地图距离排序。
static func _sights(h: Hud, q: Dictionary) -> Array:
	var ac := h.world.activities
	var win := h.window
	var via: Array = win.edit[win.side].via
	var near := []
	for id in [q.origin] + q.path.map(func(e: Array) -> String: return e[0]):
		if h.world.by_id.has(id) and h.world.by_id[id].get("sheet", 0) == h.map.sheet:
			near.append(h.world.by_id[id].seat)
	var list := []
	for c in h.world.counties:
		if c.get("sheet", 0) != h.map.sheet or c.occupier != "" or c.id in [q.origin, q.end] or via.has(c.id):
			continue
		if win.trip.out.sights.has(c.id) or win.trip.back.sights.has(c.id):
			continue
		if "rome" in [q.origin, q.end] and c.id == Activities.ROME_GATE:
			continue
		if Roaming.unseen(h.me(), c.id, ac.roam.sights(c.id)) == 0:
			continue
		var d := INF
		for pos in near:
			d = minf(d, c.seat.distance_squared_to(pos))
		list.append({"id": c.id, "sick": ac.routes.sick(c.id), "distance": d})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	return list


static func _redraw(h: Hud) -> void:
	h._make_window_spots()
	h.redraw()


static func select_side(h: Hud, side: String) -> void:
	h.window.side = side
	h.window.page = 0
	h.window.suggest = false
	refresh(h, true)


static func select_mode(h: Hud, mode: String) -> void:
	var win := h.window
	win.edit[win.side].mode = mode
	win.page = 0
	refresh(h, true)


static func _list(h: Hud, suggest: bool) -> void:
	h.window.suggest = suggest
	h.window.page = 0
	_rows(h)
	_redraw(h)


static func toggle(h: Hud, id: String) -> void:
	var win := h.window
	if win.get("tracking", false):
		h.map.frame_trip(id)
		return
	var q: Dictionary = win.trip[win.side]
	var via: Array = win.edit[win.side].via
	if id == q.origin or id == q.end:
		h.toast("这里已经是起点或终点")
		return
	if "rome" in [q.origin, q.end] and id == Activities.ROME_GATE:
		h.toast("往返罗马必经此地")
		return
	if via.has(id):
		via.erase(id)
	elif via.size() >= Routes.MAX_VIA:
		h.toast("最多三处途经地，点选已选地点可移除")
		return
	elif h.world.by_id.has(id):
		via.append(id)
	else:
		return
	win.suggest = false
	win.page = 0
	refresh(h, true)


static func undo(h: Hud) -> void:
	var via: Array = h.window.edit[h.window.side].via
	if not via.is_empty():
		toggle(h, via.back())


static func earlier(h: Hud, i: int) -> void:
	var via: Array = h.window.edit[h.window.side].via
	if i > 0 and i < via.size():
		via.insert(i-1, via.pop_at(i))
		h.window.page = 0
		refresh(h, true)


static func reset(h: Hud) -> void:
	h.window.edit[h.window.side] = {"via": [], "mode": "normal"}
	select_side(h, h.window.side)


static func turn_sheet(h: Hud) -> void:
	h.map.switch_sheet((h.map.sheet + 1) % h.world.atlas.sheets.size())
	h.map.frame_trip()
	h.window.page = 0
	_rows(h)
	_redraw(h)


static func finish(h: Hud, save: bool) -> void:
	if h.window.get("tracking", false):
		h._open_window("acts")
		return
	if save:
		if not h.window.trip.ok:
			h.toast(h.window.trip.why)
			return
		h.act_draft.route = h.window.edit.duplicate(true)
	h._open_window("act_plan")


static func hint(h: Hud, id: String) -> String:
	var q: Dictionary = h.window.trip[h.window.side]
	if h.window.get("tracking", false):
		return "点击定位此地"
	if id == q.origin:
		return "旅程起点"
	if id == q.end:
		return "旅程终点"
	if h.window.edit[h.window.side].via.has(id):
		return "点击移除途经地"
	return "点击设为途经地"


static func _box(x: float, y: float, width: float, height := 40.0) -> Rect2:
	return Rect2(FRAME.position + Vector2(24+x,y), Vector2(width,height))


static func card(i: int) -> Rect2:
	return _box(236*i, 115, 227, 120)


static func row_rect(i: int) -> Rect2:
	return _box(0, 426 + (i % PER_PAGE)*60, 700, 56)


static func _at(h: Hud, rect: Rect2, msg: String, cb: Callable) -> void:
	h._spot(rect, msg, cb, h._window_spots)


static func spots(h: Hud) -> void:
	var win := h.window
	var via: Array = win.edit[win.side].via
	var ac := h.world.activities
	if win.get("tracking", false):
		_at(h, _box(554, 18, 146), "回到活动", finish.bind(h, false))
		_at(h, _box(413, 66, 180, 36), "切换地图", turn_sheet.bind(h))
		_at(h, _box(601, 66, 99, 36), "查看本区剩余路段", h.map.frame_trip)
		_at(h, _box(460, 813, 240, 60), "回到活动", finish.bind(h, false))
		_list_spots(h)
		return
	for i in 2:
		_at(h, _box(318 + 102*i, 18, 94), "", select_side.bind(h, DIRECTIONS[i]))
		_at(h, _box(124*i, 368, 116, 42), "查看本区尚未列入行程的名胜" if i else "点击路段可定位", _list.bind(h, i == 1))
	_at(h, _box(554, 18, 146), "放弃这次调整，按 Esc 也可以返回", finish.bind(h, false))
	_at(h, _box(413, 66, 180, 36), "切换地图，保留旅路", turn_sheet.bind(h))
	_at(h, _box(601, 66, 99, 36), "查看本区全部路段", h.map.frame_trip)
	for i in 3:
		_at(h, card(i), TIPS[i] + "\n遇险只算途中意外，染病另计。绕行每十天加一金币，不足十天按十天算。", select_mode.bind(h, MODES[i]))
	_at(h, _box(592, 249, 108, 36), "清空本程途经地并恢复常路", reset.bind(h))
	for i in via.size():
		var id: String = via[i]
		_at(h, _box(i*236, 297, 167, 48), "点击移除" + ac.routes.place(id), toggle.bind(h, id))
		if i > 0:
			_at(h, _box(i*236 + 171, 297, 56, 48), "提前一站", earlier.bind(h, i))
	_at(h, _box(460, 813, 240, 60), "先保存路线，回到筹备页再付钱", finish.bind(h, true))
	_list_spots(h)


static func _list_spots(h: Hud) -> void:
	var win := h.window
	var ac := h.world.activities
	if h._win_pages() > 1:
		_at(h, _box(497, 369, 59), "上一页", h._turn_page.bind(-1))
		_at(h, _box(642, 369, 58), "下一页", h._turn_page.bind(1))
	var first := int(win.page) * PER_PAGE
	for i in range(first, mini(first + PER_PAGE, win.rows.size())):
		var row: Dictionary = win.rows[i]
		var tip := ac.routes.place(row.id)
		var sight := ac.roam.describe(h.me(), row.id)
		if sight != "":
			tip += "\n" + sight
		if row.sick:
			tip += "\n" + Remembrance.Health.D.label(h.world.memory.s.sick[row.id])
		if not win.suggest:
			tip += "\n本段还需 %d 天，预计 %d 天后抵达" % [row.days,row.arrival] if win.get("tracking", false) else "\n本段 %d 天，预计第 %d 天抵达" % [row.days,row.arrival]
		_at(h, row_rect(i), tip + ("\n加入途经地" if win.suggest else "\n在地图定位"), toggle.bind(h, row.id) if win.suggest else h.map.frame_trip.bind(row.id))


static func _button(c: Control, rect: Rect2, label: String, main := false, size := 18) -> void:
	Look.plate(c, rect, c.hot(rect), main)
	Look.text_center(c, rect, label, size, Look.TEXT if main or c.hot(rect) else Look.TEXT_DIM, "sans")


static func _text(c: Control, x: int, y: int, s: String, size: int, width: int, color := Look.TEXT_DIM, right := false) -> void:
	Look.text(c, FRAME.position + Vector2(x+24, y), s, size, color, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT, width, "sans")


static func _compare(c: Control, win: Dictionary, i: int) -> void:
	var box := card(i)
	var mode: String = MODES[i]
	var q: Dictionary = win.options[mode]
	var active: bool = win.edit[win.side].mode == mode
	Look.plate(c, box, c.hot(box), active)
	var x := 236*i
	_text(c, x+15, 146, Routes.MODES[mode], 21, 85, Look.GOLD if active else Look.TEXT)
	if not q.ok:
		_text(c, x+15, 191, "此路不通", 18, 182, Look.RED)
		return
	_text(c, x+100, 146, "%d 天" % q.days, 21, 112, Look.TEXT, true)
	_text(c, x+15, 183, "遇险 %.1f%%" % q.risk, 17, 110)
	_text(c, x+127, 183, "+%d 金币" % q.fee if q.fee else "原价", 17, 85, Look.GOLD, true)
	_text(c, x+15, 214, "疫区 %d 段" % q.outbreaks.size() if not q.outbreaks.is_empty() else "未见疫情", 17, 108, Look.RED if not q.outbreaks.is_empty() else Look.GREEN)
	_text(c, x+125, 214, "新见闻 %d" % q.sights.size(), 16, 87, Look.TEXT_DIM, true)
	if active:
		c.draw_rect(Rect2(box.position, Vector2(box.size.x, 3)), Look.GOLD)


static func _leg(c: Control, h: Hud, i: int) -> void:
	var win := h.window
	var row: Dictionary = win.rows[i]
	var ac := h.world.activities
	var box := row_rect(i)
	var y := 426 + (i % PER_PAGE)*60
	var id: String = row.id
	var county: Dictionary = h.world.by_id.get(id, {})
	c.draw_rect(box, Color("39433e") if c.hot(box) else (Color("3c2926") if row.sick else Color("22282a")))
	if county.is_empty():
		Icons.draw(c, "cross", box.position + Vector2(42,28), 30, Look.GOLD)
	else:
		c.draw_texture_rect(MapView.Art.texture(MapView.Art.map_key(h.world, county)), Rect2(box.position + Vector2(5,5), Vector2(75,46)), false)
	_text(c, 96, y+35, ac.routes.place(id), 20, 156, Look.TEXT)
	if win.suggest:
		var note := ac.roam.describe(h.me(), id).split(", ")[0]
		_text(c, 264, y+34, note, 17, 239, Look.GOLD)
		_text(c, 505, y+34, "有疫情" if row.sick else "", 16, 74, Look.RED)
		_text(c, 579, y+34, "加为途经地", 17, 104, Look.GOLD, true)
		return
	var way := "水路" if row.sea else String(Land.terrain(county).name)
	_text(c, 257, y+34, "%s %d 天" % [way, row.days], 17, 120, Color("a2cddd") if row.sea else Look.TEXT_DIM)
	_text(c, 380, y+34, "遇险 %.1f%%" % row.risk, 16, 114)
	var via: Array = win.edit[win.side].via
	var note := ""
	if row.sick:
		note = Remembrance.Health.D.label(h.world.memory.s.sick[id])
	elif row.fresh:
		note = "初访" + ac.roam.describe(h.me(), id).get_slice(" ", 0).trim_suffix(",")
	elif via.has(id):
		note = "第 %d 处途经地" % (via.find(id) + 1)
	elif id == win.trip[win.side].end:
		note = "抵达终点"
	else:
		note = "%d 天后到达" % row.arrival if win.get("tracking", false) else "第 %d 天到达" % row.arrival
	_text(c, 493, y+34, note, 17, 190, Look.RED if row.sick else (Look.GOLD if row.fresh or via.has(id) else Look.TEXT_DIM), true)


static func draw(c: Control, h: Hud) -> void:
	var win := h.window
	var trip: Dictionary = win.trip
	var q: Dictionary = trip[win.side]
	var via: Array = win.edit[win.side].via
	var ac := h.world.activities
	var r := ac.routes
	Look.panel(c, FRAME, Color("14191b"))
	Icons.draw(c, "banner", FRAME.position + Vector2(42, 38), 32, Look.GOLD)
	if win.get("tracking", false):
		_draw_track(c, h, q)
		return
	Look.text(c, FRAME.position + Vector2(89, 50), "筹划旅路", 31, Look.TEXT)
	for i in 2:
		_button(c, _box(318 + 102*i, 18, 94), ["去程", "回程"][i], win.side == DIRECTIONS[i], 20)
	_button(c, _box(554, 18, 146), "放弃调整")
	_text(c, 2, 92, "从%s到%s" % [r.place(q.origin), r.place(q.end)], 21, 400, Look.GOLD)
	_button(c, _box(413, 66, 180, 36), h.world.atlas.sheets[h.map.sheet].name, false, 16)
	_button(c, _box(601, 66, 99, 36), "看全程", false, 16)
	for i in 3:
		_compare(c, win, i)
	_text(c, 0, 276, "途经地", 22, 104, Look.GOLD)
	_text(c, 105, 275, "点地图增减，右键撤回最后一处", 17, 426)
	_button(c, _box(592, 249, 108, 36), "恢复常路", false, 16)
	for i in 3:
		var x := 236*i
		if via.size() <= i:
			var box := _box(x, 297, 227, 48)
			c.draw_rect(box, Color("494439"), false, 1.0)
			Look.text_center(c, box, "第%s处" % ["一", "二", "三"][i], 17, Color("988f7e"), "sans")
		else:
			_button(c, _box(x, 297, 167, 48), "%d  %s" % [i+1, r.place(via[i])], true)
			if i:
				_button(c, _box(x+171, 297, 56, 48), "前移", false, 16)
			else:
				_text(c, x+175, 328, "首站", 16, 51)
	_button(c, _box(0, 368, 116, 42), "路段详情", not win.suggest)
	_button(c, _box(124, 368, 116, 42), "寻访名胜", win.suggest)
	_draw_list(c, h, q)
	if win.rows.is_empty():
		Look.text_center(c, _box(0, 482, 700, 94), "本区暂无新名胜" if win.suggest else q.why, 20, Look.TEXT_DIM)
	c.draw_line(FRAME.position + Vector2(24,735), FRAME.position + Vector2(724,735), Look.GOLD_DIM)
	var warning := r.warning(trip)
	if not q.outbreaks.is_empty():
		warning = "本程途经疫区" + r.place(q.outbreaks[0]) if not q.outbreaks.has(q.end) else "终点" + r.place(q.end) + "正在闹疫"
	elif win.side == "out" and r.sick(q.origin):
		warning = "出发地正在闹疫" + ("，回程也有疫情" if not trip.back.outbreaks.is_empty() else "")
	_text(c, 0, 767, warning if warning != "" else "沿路未见疫情，途中疫情仍可能变化", 18, 446, Look.RED if warning != "" else Look.GREEN)
	_text(c, 450, 767, "遇险概率不含染病", 16, 248, Look.TEXT_DIM, true)
	_text(c, 0, 796, "去程和回程分别计费，每多走十天加收一金币，不足十天按十天算", 16, 700)
	_text(c, 0, 835, "去程 %d 天，回程 %d 天" % [trip.out.days, trip.back.days], 21, 423, Look.TEXT)
	_text(c, 0, 865, "共 %d 金币，含绕行费 %d 金币" % [win.total, trip.fee], 18, 430, Look.GOLD if h.me().gold >= win.total else Look.RED)
	_button(c, _box(460, 813, 240, 60), "采用旅路", trip.ok, 23)

static func _draw_list(c: Control, h: Hud, q: Dictionary) -> void:
	var win := h.window
	var summary := "%d 处可选" % win.rows.size() if win.suggest else "陆路 %d 段，水路 %d 段" % [q.legs.size()-q.sea, q.sea]
	_text(c, 260, 396, summary, 17, 226)
	if h._win_pages() > 1:
		_button(c, _box(497, 369, 59), "上页", false, 16)
		Look.text_center(c, _box(556, 369, 86), "%d / %d" % [win.page+1, h._win_pages()], 17, Look.TEXT_DIM, "sans")
		_button(c, _box(642, 369, 58), "下页", false, 16)
	var first := int(win.page) * PER_PAGE
	for i in range(first, mini(first+PER_PAGE, win.rows.size())):
		_leg(c, h, i)


static func _draw_track(c: Control, h: Hud, q: Dictionary) -> void:
	var r := h.world.activities.routes
	var j := h.me().journey
	Look.text(c, FRAME.position + Vector2(89, 50), "归途" if j.get("back", false) else "在旅途中", 31, Look.TEXT)
	_button(c, _box(554, 18, 146), "返回活动")
	_text(c, 2, 92, "从%s前往%s" % [r.place(q.origin),r.place(q.end)], 21, 400, Look.GOLD)
	_button(c, _box(413, 66, 180, 36), h.world.atlas.sheets[h.map.sheet].name, false, 16)
	_button(c, _box(601, 66, 99, 36), "看全程", false, 16)
	var next: Dictionary = q.legs[0]
	var place: Dictionary = h.world.by_id.get(next.id,{})
	var box := _box(0, 126, 700, 149)
	c.draw_rect(box, Color("252c2c"))
	if place.is_empty():
		Icons.draw(c, "ship", box.position+Vector2(111,75), 64, Look.GOLD)
	else:
		c.draw_texture_rect(MapView.Art.texture(MapView.Art.map_key(h.world, place)), _box(13,141,194,119),false)
	_text(c, 231, 169, "下一站  " + r.place(next.id), 26, 442, Look.TEXT)
	_text(c, 231, 207, "预计 %d 天后抵达，%s" % [next.days, "正在乘船" if next.sea else "正在走陆路"], 19, 450)
	var line := h.world.activities.roam.describe(h.me(),next.id) if next.fresh else "本段遇险 %.1f%%" % next.risk
	if next.sick:
		line = "当地正有疫情，" + Remembrance.Health.D.label(h.world.memory.s.sick[next.id])
	_text(c, 231, 246, line, 18, 442, Look.RED if next.sick else Look.GOLD)
	_text(c, 0, 322, "还需 %d 天" % q.days, 24, 215, Look.TEXT)
	_text(c, 226, 322, "途中遇险 %.1f%%" % q.risk, 20, 230)
	_text(c, 470, 322, "还有 %d 处新见闻" % q.sights.size(), 19, 228, Look.GOLD, true)
	_text(c, 0, 397, "剩余路段", 22, 223, Look.GOLD)
	_draw_list(c,h,q)
	c.draw_line(FRAME.position + Vector2(24,735), FRAME.position + Vector2(724,735), Look.GOLD_DIM)
	var risk: bool = not q.outbreaks.is_empty()
	var warning := "前方疫区有" + "、".join(q.outbreaks.slice(0,3).map(r.place)) if risk else "前方暂未发现疫情"
	if r.sick(q.origin):
		warning = "当前所在的%s正有疫情" % r.place(q.origin)
		risk = true
	_text(c, 0, 776, warning, 19, 690, Look.RED if risk else Look.GREEN)
	_text(c, 0, 842, "点击路段可在地图上定位", 17, 440)
	_button(c, _box(460, 813, 240, 60), "返回活动", true, 23)
