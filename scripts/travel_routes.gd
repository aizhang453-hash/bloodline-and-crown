## 普通活动的旅路。借用道路和航线，不写行军指令或寻路缓存。
extends RefCounted

const MAX_VIA := 3
const MODES := {"normal": "常路", "safe": "少遇险", "avoid": "避疫"}
const EXTRA_DAYS := 10
var w: World


func _init(world: World) -> void:
	w = world


func place(id: String) -> String:
	return "罗马" if id == "rome" else String(w.by_id.get(id, {}).get("name", "未知地点"))


func sick(id: String) -> bool:
	return w.memory.affected(id)


## 每过一郡都要从次日重新起算。整数边界也与逐日累加保持一致。
static func leg_days(distance: float, pace: float, progress := 0.0) -> int:
	var days := maxi(1, ceili((distance - progress) / pace))
	if is_equal_approx(progress + days * pace, distance) or is_equal_approx(progress + (days - 1) * pace, distance):
		var steps := 0
		while progress < distance:
			progress += pace
			steps += 1
		return maxi(1, steps)
	return days


static func duration(path: Array, pace: float, progress := 0.0) -> int:
	var total := 0
	for e in path:
		total += leg_days(e[1], pace, progress)
		progress = 0.0
	return total


func _risk(p: Person, kit: Array, e: Array) -> float:
	if not p.adult(w.today):
		return 0.0
	return clampf(w.activities.danger_with(p, e, kit) * Activities.RISK * 0.01, 0.0, 1.0)


## 先比疫区段数或累计遇险概率，等价时取耗时较短的路。
## 用负对数把沿途平安的概率连乘化为相加。常路尽量沿用原有选路。
func _segment(start: String, target: String, blocked: Array, mode: String, p: Person, kit: Array, rates: Dictionary) -> Array:
	if start == target:
		return []
	var wf := w.warfare
	if mode == "normal":
		var plain := wf.route(start, target)
		if not plain.any(func(e: Array) -> bool: return blocked.has(e[0])):
			return plain.duplicate(true)
	var costs := {start: 0.0}
	var prev := {}
	var open := [start]
	var queue := PackedFloat64Array([0.0])
	var pace := w.activities.speed(p, kit)
	while not open.is_empty():
		var at: String = open.pop_back()
		var weight: float = -queue[open.size()]
		queue.resize(open.size())
		if weight > costs[at]:
			continue
		if at == target:
			break
		for e in wf._graph[at]:
			var id: String = e[0]
			if blocked.has(id):
				continue
			var cost := weight + (float(e[1]) if mode == "normal" else float(leg_days(e[1], pace)))
			if mode == "avoid" and sick(id):
				cost += 1000000.0
			elif mode == "safe":
				var key := id + ("+" if e[2] else "")
				if not rates.has(key):
					rates[key] = -log(maxf(1e-12, 1.0 - _risk(p, kit, e))) * 1000000.0
				cost += float(rates[key])
			if cost >= costs.get(id, INF):
				continue
			costs[id] = cost
			prev[id] = [at, e]
			var pos := queue.bsearch(-cost)
			queue.insert(pos, -cost)
			open.insert(pos, id)
	if not prev.has(target):
		return []
	var path := []
	var tail := target
	while tail != start:
		path.push_front(prev[tail][1].duplicate())
		tail = prev[tail][0]
	return path


func _path(start: String, target: String, via: Array, mode: String, p: Person, kit: Array) -> Array:
	if start == target:
		return []
	var path := []
	var here := start
	var stops := via.duplicate()
	if start == "rome":
		here = Activities.ROME_GATE
		path.append([here, Activities.ROME_DAYS, true])
	if target == "rome":
		stops.append(Activities.ROME_GATE)
	else:
		stops.append(target)
	var rates := {}
	while not stops.is_empty():
		var next: String = stops.pop_front()
		if here == next:
			continue
		var part := _segment(here, next, stops, mode, p, kit, rates)
		if part.is_empty():
			return []
		path.append_array(part)
		here = next
	if target == "rome":
		path.append(["rome", Activities.ROME_DAYS, true])
	return path


func quote(p: Person, dest: String, kit: Array, choice: Dictionary, back := false, seen := []) -> Dictionary:
	var home := w.activities.home(p)
	var origin := dest if back else home
	var end := home if back else dest
	var q := _blank(origin, end)
	if not w.by_id.has(home) or (dest != "rome" and not w.by_id.has(dest)):
		return q
	var mode: String = choice.get("mode", "normal")
	var via: Array = choice.get("via", [])
	if not MODES.has(mode) or via.size() > MAX_VIA or (home == dest and not via.is_empty()):
		q.why = "请重新安排旅路"
		return q
	for id in via:
		if not w.by_id.has(id) or id in [origin, end] or via.count(id) > 1 or (dest == "rome" and id == Activities.ROME_GATE):
			q.why = "请更换途经地"
			return q
	var path := _path(origin, end, via, mode, p, kit)
	if path.is_empty() and origin != end:
		if not via.is_empty():
			q.why = "无法依次到达，请调换途经地"
		return q
	var pace := w.activities.speed(p, kit)
	_survey(q, p, path, kit, pace, seen)
	if not via.is_empty() or mode != "normal":
		q.extra = maxi(0, int(q.days) - duration(w.activities._path(origin, end), pace))
		q.fee = ceili(float(q.extra) / EXTRA_DAYS)
	return q


func _blank(origin: String, end: String) -> Dictionary:
	return {"ok": false, "why": "没有可走的路", "path": [], "legs": [], "days": 0, "fee": 0,
			"risk": 0.0, "outbreaks": [], "sights": [], "sea": 0, "origin": origin, "end": end, "extra": 0}


## 途中按人物脚下的剩余路径查看，不重新选路，也不再收费。
func remaining(p: Person) -> Dictionary:
	var j := p.journey
	if j.get("path", []).is_empty():
		return {}
	var q := _blank(j.at, j.path[-1][0])
	_survey(q, p, j.path, j.kit, w.activities._pace(p), [], j.leg)
	return q


func _survey(q: Dictionary, p: Person, path: Array, kit: Array, pace: float, seen: Array, progress := 0.0) -> void:
	var home := w.activities.home(p)
	var clear := 1.0
	for e in path:
		var id: String = e[0]
		var days := leg_days(e[1], pace, progress)
		progress = 0.0
		var chance := _risk(p, kit, e)
		clear *= 1.0 - chance
		q.days += days
		var fresh: bool = id != home and not q.sights.has(id) and not seen.has(id) and Roaming.unseen(p, id, w.activities.roam.sights(id)) != 0
		if fresh:
			q.sights.append(id)
		if sick(id):
			q.outbreaks.append(id)
		if e[2]:
			q.sea += 1
		q.legs.append({"id": id, "days": days, "arrival": q.days, "sea": e[2], "risk": chance * 100.0,
				"fresh": fresh, "sick": sick(id)})
	q.risk = (1.0 - clear) * 100.0
	q.path = path.duplicate(true)
	q.ok = true
	q.why = ""


func book(p: Person, dest: String, kit: Array, plan: Dictionary) -> Dictionary:
	var out := quote(p, dest, kit, plan.get("out", {}))
	var back := quote(p, dest, kit, plan.get("back", {}), true, out.sights)
	return {"out": out, "back": back, "fee": out.fee + back.fee, "ok": out.ok and back.ok,
			"why": out.why if not out.ok else back.why}


func warning(trip: Dictionary) -> String:
	if not trip.ok:
		return trip.why
	if sick(trip.out.end):
		return "目的地正在闹疫"
	if not trip.out.outbreaks.is_empty():
		return "途经疫区" + place(trip.out.outbreaks[0])
	if not trip.back.outbreaks.is_empty():
		return "回程途经疫区" + place(trip.back.outbreaks[0])
	return ""
