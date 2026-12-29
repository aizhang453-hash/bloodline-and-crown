extends RefCounted
## 军队页沿用原有列表和将领页。每次动作只作用于该行绑定的编号，选中另一支部队后重建列表。
const Supply := preload("res://scripts/field_supplies.gd")


static func current(hud: Hud, m: Person) -> Dictionary:
	var wf := hud.world.warfare
	var picked: Dictionary = wf.armies.get(hud.map.selected_army, {})
	return picked if picked.get("owner") == m.id else wf.army_of(m.id)


static func label(a: Dictionary) -> String:
	return ("分队" if a.get("detached", false) else "主力") + " %d" % int(a.id)


static func food(w: World, a: Dictionary) -> String:
	if not Supply.enabled(w):
		return "本局沿用原有行军损耗"
	var place := Supply.condition(w, a)
	var stock := "%.1f 天粮" % Supply.stock(a) if Supply.stock(a) > 0 else "已断粮"
	var access := "海上" if place.cap == 0 else "%s可供 %d 人" % [place.name, place.cap]
	return "%s，%s，每日%+.2f 天" % [stock, access, place.rate]


static func rows(hud: Hud, a: Dictionary) -> Array:
	var result := []
	var w := hud.world
	var wf := w.warfare
	var aid := int(a.id)
	var tip := "选中后，按住 Shift 右键设途经地，右键下令。Esc 取消选择。"
	if Supply.enabled(w):
		tip += "\n同地部队共用补给。友军控制且供应充足时补粮。\n断粮后每日损失约千分之三的兵，交战时优势降低。"
	result.append({"name":"查看行军路线", "icon":"wheat", "desc":food(w, a), "tip":tip, "nav":true, "harsh":false,
			"ok":int(a.battle) < 0 and int(a.retreat) <= 0, "why":"交战或撤退中", "do":func(_ev: Array) -> Dictionary:
				hud.close_window()
				hud._select_army(aid)
				return {"ok":true, "text":"悬停看路程，Shift 加右键设途经地，右键下令"}})
	for other in wf.armies_of(a.owner):
		if other.id == aid:
			continue
		var oid := int(other.id)
		result.append({"name":"切换至%s" % label(other), "icon":"banner",
				"desc":"%d 人，%s" % [int(wf.soldiers(other)), hud._army_status(other)],
				"tip":food(w, other), "ok":true, "why":"", "harsh":false, "do":func(_ev: Array) -> Dictionary:
					hud.map.selected_army = oid
					hud.map.overlay.queue_redraw()
					return {"ok":true, "text":""}})
		if other.loc == a.loc:
			var why := wf.merge_problem(a, other)
			result.append({"name":"与%s会师" % label(other), "icon":"swords",
					"desc":"在%s合为一军，共 %d 人" % [w.by_id[a.loc].name, int(wf.soldiers(a) + wf.soldiers(other))],
					"ok":why == "", "why":why, "harsh":false, "do":func(_ev: Array) -> Dictionary:
						var outcome := wf.merge(a, other)
						if outcome.ok:
							hud.map.selected_army = int(outcome.id)
							hud.map.overlay.queue_redraw()
						return outcome})
	for siege in [false,true]:
		if siege and not wf.hostile(a.owner, wf.controller(w.by_id[a.loc])):
			continue
		var why := wf.split_problem(a, siege)
		var size := wf.split_size(a, siege)
		var text := "调出 %d 人，主力保留骑士、常备兵与雇佣兵" % size
		if siege:
			text = "当地守军 %d 人，留下 %d 人，原军可另行出发" % [int(w.by_id[a.loc].garrison), size]
		result.append({"name":"留兵围城" if siege else "分出一队", "icon":"swords", "desc":text if why == "" else why,
				"tip":"以农民兵和特殊兵分队，各带自己的口粮。可在驻地会师。" if not siege else "预留围城和断粮损耗，按当前守军与剩余进度估计。攻城器械随主力。",
				"ok":why == "", "why":why, "harsh":false, "do":func(_ev: Array) -> Dictionary:
					var outcome := wf.split(a, siege)
					if outcome.ok:
						hud.map.selected_army = aid if siege else int(outcome.id)
						hud.map.overlay.queue_redraw()
					return outcome})
	return result


static func forecast(w: World, a: Dictionary, plan: Dictionary, via: Array) -> Array:
	var lines := []
	if not via.is_empty():
		lines.append("途经 %d 地，首站%s" % [via.size(), w.by_id[via[0]].name])
	if Supply.enabled(w):
		lines.append("粮草 %.1f 天，预计抵达剩 %.1f 天" % [Supply.stock(a), plan.stock])
		if plan.famine != "":
			lines.append("往%s途中可能断粮" % w.by_id[plan.famine].name)
		if plan.pinch != "":
			lines.append("%s补给不足，需分走 %d 人" % [w.by_id[plan.pinch].name, plan.excess])
	var destination: Dictionary = w.by_id[plan.path.back()[0]] if not plan.path.is_empty() else w.by_id[a.loc]
	if Supply.enabled(w):
		lines.append("%s当地可供 %d 人" % [destination.name, Supply.district(w, destination, w.today + int(a.gather) + int(plan.days)).cap])
	lines.append("预计行军损耗 %d 人，不计战斗" % roundi(plan.loss))
	lines.append("Shift 加右键设途经地")
	return lines


static func order(view: MapView, a: Dictionary, to: String) -> Dictionary:
	var wf := view.world.warfare
	var via := view.march_stops
	if view.add_stop and not a.has("raid"):
		if int(a.battle) != -1 or int(a.retreat) > 0:
			return {"ok":false, "text":"交战或撤退中"}
		if not via.is_empty() and via.back() == to:
			via.pop_back()
			return {"ok":true, "text":"移除了最后一站"}
		if via.size() >= 8:
			return {"ok":false, "text":"最多可设 8 个途经地"}
		var plan := wf.march_plan(a, to, via)
		if plan.is_empty() or plan.path.is_empty():
			return {"ok":false, "text":"请选能到达的另一地"}
		via.append(to)
		return {"ok":true, "text":"第 %d 站为%s，右键选终点出发，重复操作可撤回" % [via.size(), view.world.by_id[to].name]}
	var result := wf.order_move(a, to, via)
	if result.ok:
		via.clear()
	return result
