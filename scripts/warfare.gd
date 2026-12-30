class_name Warfare
extends RefCounted
## 打仗的过程 (第 6 块): 宣战、军队 (征兵、行军、坐船)、打仗、围城、战争分数、谈和、停战、电脑怎么打。规矩和数字在 War。
## 一方是「人」: 国王带着他的国家; 造反的封臣带着他自己的地。军队、战争都是字典, 存档方便。
## 时间每过一天 daily 一次 (行军、打仗、围城、电脑带兵), 每个月 monthly 一次 (养兵、补兵、战争分数、电脑宣战谈和、史料里的仗)。

const Supply := preload("res://scripts/field_supplies.gd")

var w: World
var raids: Raids
var armies := {}          # 编号 -> {id, owner, commander, levy, special, full, loc, path, leg, leg_days, sea, gather, retreat, landed, battle}
var wars: Array = []      # [{id, cb, attacker, defender, attackers, defenders, target, targets, claimant, label, start, battle, tick, months}]
var battles := {}         # 编号 -> {id, war, loc, a, b, a_side, day, adv_a, adv_b, start_a, start_b, routed_a, routed_b, lost_a, lost_b}
var sieges := {}          # 领地 id -> {progress, days, starve, sick, by}
var truces := {}          # "国家|国家" -> 到哪天
var history_done: Array = []   # 史料里的仗哪几场已经到时候了 (下标)
var reinforce_done: Array = [] # 史料里的援兵哪几批已经来了 (下标)
var next_id := 1
var _graph := {}          # 领地 id -> [[去哪, 几天, 坐不坐船], ...]
var _rebels := {}         # 正在造反的封臣 (打独立战争的、参加内战的)
var _pools := {}          # 内战里带头的人 -> 参加的人 (兵合成一支, 他带着)
var _hops := {}  # 每条边的 [起点, 边] 共用一份，所有最短路只读它。
var _paths := {}  # 路网随各局的聚落和道路变化，不能跨存档共用
var _near_paths := {}  # 来宾等限时行程只查附近，完整路线算出后替换它


func _init(p_world: World) -> void:
	w = p_world
	raids = Raids.new(w)


# ---- 地图上怎么走 ----

## 挨着的地走路, 靠海的地之间 (一次不超过 War.SEA_MAX_KM) 可以坐船
func build_graph() -> void:
	_graph = {}
	var coastal := []
	for c in w.counties:
		var edges := []
		for n in c.neighbors:
			var speed: float = (float(Land.terrain(c).speed) + float(Land.terrain(w.by_id[n]).speed)) / 2.0  # 山里、林子里走得慢 (第 15 块)
			speed *= 1.0 + w.trade.road_speed(c, w.by_id[n])  # 路好走得快
			edges.append([n, maxf(1.0, _km(c, w.by_id[n]) / War.LAND_KM / speed), false])
		_graph[c.id] = edges
		if c.coastal and not c.has("routes"):
			coastal.append(c)
	for a in coastal:
		for b in coastal:
			if a == b or a.neighbors.has(b.id):
				continue
			var km := _km(a, b)
			if km <= War.SEA_MAX_KM:
				_graph[a.id].append([b.id, km * 1.2 / War.SEA_KM + War.EMBARK_DAYS, true])
	# 北大西洋在画面上压缩了，远洋航线用港口间的航程，不按屏幕距离抄近道。
	for c in w.counties:
		for to in c.get("routes", {}):
			if _graph.has(to):
				var days := float(c.routes[to]) / War.SEA_KM + War.EMBARK_DAYS
				_graph[c.id].append([to, days, true])
				_graph[to].append([c.id, days, true])
	for link in w.atlas.routes:
		var a: String = link[0]
		var b: String = link[1]
		if _graph.has(a) and _graph.has(b):
			_graph[a].append([b,float(link[2]),link[3]])
			_graph[b].append([a,float(link[2]),link[3]])
	_hops = {}
	for start in _graph:
		var list := []
		for e in _graph[start]:
			list.append([start, e])
		_hops[start] = list
	_paths = {}
	_near_paths = {}


## 路变好了, 路线重算
func rebuild_graph() -> void:
	build_graph()


func _km(a: Dictionary, b: Dictionary) -> float:
	if a.get("sheet",0)!=b.get("sheet",0):
		return INF
	return (a.seat as Vector2).distance_to(b.seat) * w.atlas.sheets[a.get("sheet",0)].km


## 从 from 出发到每块地最少几天: [天数, 上一步] (算过的存起来, 地图不会变)
func _dijkstra(from: String, land_only := false, limit := INF) -> Array:
	var key := "land:" + from if land_only else from
	if _paths.has(key):
		return _paths[key]
	if _near_paths.has(key) and _near_paths[key].limit == limit:
		return _near_paths[key].paths
	var dist := {from: 0.0}
	var prev := {}
	var open := [from]
	var costs := PackedFloat64Array([0.0])
	var order := {from:0}
	# 负距离升序，尾端最短。等长路线仍按首次发现顺序出队，保留旧版选路。
	while not open.is_empty():
		var cur: String = open.pop_back()
		costs.resize(open.size())
		var base: float = dist[cur]
		for hop in _hops[cur]:
			var e: Array = hop[1]
			if land_only and e[2]:
				continue
			var dest: String = e[0]
			var nd: float = base + e[1]
			if nd > limit:  # 每一段都是正数，绕行到限时之外不会再有更近的路
				continue
			var old: float = dist.get(dest, INF)
			if nd >= old:
				continue
			if old == INF:
				order[dest] = order.size()
			else:
				# 边权为正，能缩短的结点一定还在队列。
				var at := costs.bsearch(-old)
				while open[at] != dest:
					at += 1
				costs.remove_at(at)
				open.remove_at(at)
			dist[dest] = nd
			prev[dest] = hop
			var pos := costs.bsearch(-nd)
			if old != INF:
				while pos < open.size() and costs[pos] == -nd and order[open[pos]] > order[dest]:
					pos += 1
			costs.insert(pos, -nd)
			open.insert(pos, dest)
	var paths := [dist, prev]
	if limit == INF:
		_near_paths.erase(key)
		_paths[key] = paths
	else:
		_near_paths[key] = {"limit": limit, "paths": paths}
	return paths


## 从 from 到 to 的路: [[领地 id, 天数, 坐不坐船], ...] (不含起点); 走不到是空的
func route(from: String, to: String, land_only := false) -> Array:
	if from == to:
		return []
	var nearby: Array = _near_paths[from].paths if not land_only and _near_paths.has(from) else []
	var prev: Dictionary = nearby[1] if not nearby.is_empty() and nearby[1].has(to) else _dijkstra(from, land_only)[1]
	if not prev.has(to):
		return []
	var path := []
	var at := to
	while at != from:
		var p: Array = prev[at]
		path.push_front(p[1])
		at = p[0]
	return path


func days_between(from: String, to: String, limit := INF) -> float:
	if from == to:
		return 0.0
	if _near_paths.has(from):
		var near: Dictionary = _near_paths[from]
		if near.paths[0].has(to) or near.limit >= limit:
			var days: float = near.paths[0].get(to, INF)
			return days if days <= limit else INF
	var dist: Dictionary = _dijkstra(from, false, limit)[0]
	var days: float = dist.get(to, INF)
	return days if days <= limit else INF


# ---- 谁跟谁是一方 ----

## 这块地本来归谁 (不算被占领): 造反的封臣管自己 (和他下面封臣) 的地, 别的归国王
func party(c: Dictionary) -> String:
	if not _rebels.is_empty():
		var p: Person = w.people[c.lord]
		for i in 4:
			if p == null:
				break
			if _rebels.has(p.id):
				return p.id
			p = w.liege_of(p)
	return w.realms[c.holder].ruler_id


## 这块地现在归谁管 (被占领了就是占领的人)
func controller(c: Dictionary) -> String:
	return c.occupier if c.occupier != "" else party(c)


func war_between(a: String, b: String) -> Dictionary:
	if a == b:
		return {}
	for war in wars:
		if (war.attackers.has(a) and war.defenders.has(b)) or (war.defenders.has(a) and war.attackers.has(b)):
			return war
	return {}


func hostile(a: String, b: String) -> bool:
	return not war_between(a, b).is_empty()


## 在这场仗里是哪一方: 1 进攻方, -1 防守方, 0 不在
func side(war: Dictionary, pid: String) -> int:
	if war.attackers.has(pid):
		return 1
	if war.defenders.has(pid):
		return -1
	return 0


## 自己人: 同一个人, 或者在哪场仗里是同一方
func friendly(a: String, b: String) -> bool:
	if a == b:
		return true
	for war in wars:
		var s := side(war, a)
		if s != 0 and s == side(war, b):
			return true
	return false


func wars_of(pid: String) -> Array:
	return wars.filter(func(war: Dictionary) -> bool: return side(war, pid) != 0)


func is_at_war(pid: String) -> bool:
	for war in wars:
		if side(war, pid) != 0:
			return true
	return false


func war_by_id(id: int) -> Dictionary:
	for war in wars:
		if int(war.id) == id:
			return war
	return {}


func _rebuild_rebels() -> void:
	_rebels = {}
	_pools = {}
	for war in wars:
		if war.cb == "independence":
			_rebels[war.attacker] = true
		elif war.cb in War.REVOLTS:
			for id in war.attackers:
				_rebels[id] = true
			_pools[war.attacker] = war.attackers


func is_rebel(pid: String) -> bool:
	return _rebels.has(pid)


func _truce_key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


## 两个国家还在停战吗 (返回到哪天, 没有是 0)
func truce_until(ra: String, rb: String) -> int:
	return int(truces.get(_truce_key(ra, rb), 0))


func set_truce(ra: String, rb: String, until: int) -> void:
	truces[_truce_key(ra, rb)] = maxi(until, truce_until(ra, rb))


## 重点和技能 (第 12 块): 军队主人的, 带兵的人是别人就再加他的
func army_mod(a: Dictionary, k: String) -> float:
	var v := 0.0
	if w.people.has(a.owner):
		v += w.people[a.owner].mod(k)
	var who: String = a.get("commander", "")
	if who != "" and who != a.owner and w.people.has(who):
		v += w.people[who].mod(k)
	return v


func _best_mod(list: Array, k: String) -> float:
	var v := 0.0
	for a in list:
		v = maxf(v, army_mod(a, k))
	return v


# ---- 城墙和守军 ----

func fort(c: Dictionary) -> int:
	var lv: int = War.FORT_BASE + int(c.fort_bonus)
	if w.realms.has(c.holder) and w.realms[c.holder].get("capital", "") == c.id:
		lv += 1
	var lord: Person = w.people.get(c.get("lord", ""))
	if lord != null:
		lv += int(lord.mod("fort"))
	return lv + int(c.out.get("fort", 0))  # 城墙、堡寨 (第 15 块)


func max_garrison(c: Dictionary, by_realm: Dictionary = {}) -> float:
	var base := float(fort(c) * War.GARRISON_PER_FORT) + float(c.out.get("garrison", 0.0))
	var lord: Person = w.people.get(c.get("lord", ""))
	if lord != null:
		base *= 1.0 + lord.mod("garrison")
	if w.council != null and w.realms.has(c.holder) and w.realms[c.holder].has("ruler_id"):
		if not by_realm.has(c.holder):
			by_realm[c.holder] = 1.0 + Councils.ORGANIZE_GARRISON * w.council.task_skill(w.ruler(c.holder), "organize")
		base *= float(by_realm[c.holder])
	return base


## 围下来要多少进度 (守军不满的城快一些, 照三代)
func siege_needed(c: Dictionary) -> float:
	return (War.SIEGE_BASE + War.SIEGE_PER_FORT * fort(c)) * (1.0 + float(c.out.get("siege", 0.0))) * clampf(c.garrison / max_garrison(c), 0.25, 1.0)


# ---- 军队 ----

func soldiers(a: Dictionary) -> float:
	return a.levy + a.special + w.troops.men_with(a)


## 一支军队有多能打 (常备兵、骑士顶好几个农民兵): 电脑比强弱用
func might(a: Dictionary) -> float:
	var v: float = a.levy + a.special
	for id in w.troops.owners(a):
		v += w.troops.worth(w.people[id])
	return v


## 能带出去多少人 (给界面写的)
func headcount(p: Person) -> int:
	var field := armies_of(p.id)
	if not field.is_empty():
		var total := 0.0
		for a in field:
			total += soldiers(a)
		return int(total + 0.000001)
	var lv := levy_of(p)
	return int(lv.levy + lv.special + w.troops.men_with({"owner": p.id}))


func army_of(pid: String) -> Dictionary:
	for a in armies.values():
		if a.owner == pid:
			return a
	return {}


func armies_at(loc: String) -> Array:
	return armies.values().filter(func(a: Dictionary) -> bool: return a.loc == loc)


## 能征多少兵: full 满员的农民兵 (直辖 + 封臣交的), levy 现在补到几成的, special 不用养的兵 (维京大军)
func levy_of(p: Person) -> Dictionary:
	if _pools.has(p.id):
		# 内战带头的: 参加的人的兵都归他带
		var all := 0.0
		var now := 0.0
		for id in _pools[p.id]:
			var n: float = w.income(w.people[id]).levy
			all += n
			now += n * w.people[id].levy_ratio
		return {"full": all, "levy": now, "special": 0.0}
	var levy: float = w.income(p).levy  # 造反的封臣不交兵 (World.income 里算好了)
	var special := 0.0
	if p.realm != "" and w.realms.has(p.realm):
		special = float(w.realms[p.realm].get("special", 0))
	levy = maxf(0.0, levy)
	return {"full": levy, "levy": levy * p.levy_ratio, "special": special}


## 在哪集合: 都城 (封臣是他自己的第一块地), 那里有敌军就换一块自己的地
func rally_point(p: Person) -> String:
	var mine := w.lands_of(p).filter(func(c: Dictionary) -> bool: return c.occupier == "")
	for c in mine:
		if not _enemy_army_at(p.id, c.id):
			return c.id
	return ""


func _enemy_army_at(pid: String, loc: String) -> bool:
	for a in armies.values():
		if a.loc == loc and hostile(pid, a.owner):
			return true
	return false


func can_raise(p: Person) -> String:
	if not army_of(p.id).is_empty():
		return "军队已经征起来了"
	if not p.alive:
		return "人已经去世了"
	if p.prisoner_of != "":
		return "关在大牢里, 征不了兵"
	if p.realm == "" and not _rebels.has(p.id):
		return "你是封臣, 兵按合同交给了上面"
	if _rebels.has(p.id) and not _pools.has(p.id):
		for war in wars:
			if war.cb in War.REVOLTS and war.attackers.has(p.id):
				return "你的兵都在带头的%s那里" % w.people[war.attacker].name
	var lv := levy_of(p)
	if lv.levy + lv.special + w.troops.men_with({"owner": p.id}) < 50.0:
		return "现在没有兵可征 (刚打完仗的兵还在慢慢补)"
	if rally_point(p) == "":
		return "自己的地都被占了, 没地方集合"
	return ""


## 征兵: 在都城集合 (国家越大集合越久), 每月花钱养
func raise(p: Person, day: int) -> Dictionary:
	var why := can_raise(p)
	if why != "":
		return {"ok": false, "text": why}
	var lv := levy_of(p)
	var loc := rally_point(p)
	var size := w.counties_of(w.realm_of_person(p)).size()
	var a := {"id": next_id, "owner": p.id, "commander": "", "levy": lv.levy, "special": lv.special, "full": lv.full,
			"loc": loc, "path": [], "leg": 0.0, "leg_days": 0.0, "sea": false,
			"gather": War.GATHER_DAYS + mini(12, size / 3), "retreat": 0, "landed": -100, "battle": -1}
	if Supply.enabled(w):
		a.rations = Supply.RATIONS
	if _pools.has(p.id):
		a.pool = _pools[p.id].duplicate()  # 几个人的兵合成的
	next_id += 1
	armies[a.id] = a
	if p.realm != "" and w.realms.has(p.realm):
		w.realms[p.realm].special = 0  # 不用养的兵跟着军队走
	var cands := commander_candidates(p)
	if not cands.is_empty():
		a.commander = p.id if cands.has(p) and p.id == w.player else cands[0].id
	return {"ok": true, "text": "征了 %d 个兵, 在%s集合 (要 %d 天), 每月养兵 %.1f 金币" % [int(soldiers(a)), w.by_id[loc].name, int(a.gather), upkeep(a)]}


func upkeep(a: Dictionary) -> float:
	var k := 1.0 - Councils.ORGANIZE_UPKEEP * w.council.task_skill(w.people.get(a.owner), "organize")
	var p: Person = w.people.get(a.owner)
	var fear := p.mod("dread_upkeep") * p.dread if p != null else 0.0
	return (0.5 if a.has("raid") else 1.0) * a.levy / 1000.0 * War.UPKEEP_PER_1000 * maxf(0.5, k) * (1.0 - fear)


## 一名领主只征召一次。常备兵、骑士、雇佣兵和攻城器械归主力，分队从农民兵与特殊兵中抽调。
func armies_of(pid: String) -> Array:
	return armies.values().filter(func(a: Dictionary) -> bool: return a.owner == pid)


func active(a: Dictionary) -> bool:
	return a.has("id") and is_same(armies.get(a.id), a)


func formation_problem(a: Dictionary) -> String:
	if not active(a):
		return "这支军队已撤销"
	if int(a.battle) != -1 or int(a.retreat) > 0:
		return "正在交战或撤退"
	if int(a.gather) > 0:
		return "先等军队集结"
	if not a.path.is_empty():
		return "先停下行军"
	if a.has("raid") or a.has("pool") or is_rebel(a.owner):
		return "劫掠队和起义军须整队行动"
	return ""


func split_size(a: Dictionary, besiege: bool) -> int:
	var available := floori(a.levy + a.special)
	if besiege:
		# 以当前城墙和剩余进度估算，不预支攻城器械、逃兵或疫病带来的提速。
		var c: Dictionary = w.by_id[a.loc]
		var remaining := siege_needed(c) - float(sieges.get(a.loc, {}).get("progress", 0.0))
		var days := maxi(1, ceili(remaining / War.SIEGE_DAILY))
		var keep := pow(1.0 - War.ATTRITION_SIEGE, ceili(days / 28.0))
		var guards := float(c.garrison) / keep
		if Supply.enabled(w):
			var cap := int(Supply.district(w, c, w.today).cap)
			if not sieges.has(a.loc):
				cap = maxi(1, roundi(cap * 0.7))
			var stock := Supply.stock(a)
			var ordinary := maxi(0, days - floori(stock / 0.4))
			var with_food := guards / pow(1.0 - Supply.STARVATION, ordinary)
			# 单独留下的守军也超出当地供给时，以每天吃一份随军粮作保守估算。
			var shortage := maxi(0, days - floori(stock)) if floori(with_food) + 1 > cap else ordinary
			guards /= pow(1.0 - Supply.STARVATION, shortage)
		return floori(guards) + 1
	return mini(available, floori(soldiers(a) / 2.0))


func split_problem(a: Dictionary, besiege := false) -> String:
	var why := formation_problem(a)
	if why != "":
		return why
	if besiege and not hostile(a.owner, controller(w.by_id[a.loc])):
		return "只能在敌方控制的领地留兵围城"
	var number := split_size(a, besiege)
	var available := mini(floori(a.levy + a.special), floori(soldiers(a) - 1.0))
	if besiege and number > available:
		return "预计需留 %d 人，可分出 %d 人" % [number, maxi(0, available)]
	if number < 1 or soldiers(a) - number < 1.0:
		return "没有可分出的兵"
	return ""


func split(a: Dictionary, besiege := false) -> Dictionary:
	var why := split_problem(a, besiege)
	if why != "":
		return {"ok":false, "text":why}
	var number := split_size(a, besiege)
	var part := a.duplicate()
	var fraction := number / float(a.levy + a.special)
	part.id = next_id
	next_id += 1
	part.detached = true
	part.commander = ""
	part.path = []
	part.leg = 0.0
	part.leg_days = 0.0
	part.sea = false
	for key in ["full", "levy", "special"]:
		part[key] = float(a[key]) * fraction
		a[key] -= part[key]
	armies[part.id] = part
	var available := commander_candidates(w.people[a.owner], int(part.id))
	if not available.is_empty():
		part.commander = available[0].id
	return {"ok":true, "id":part.id, "text":("留下 %d 人围城" if besiege else "分出 %d 人，可单独行军") % number}


func merge_problem(a: Dictionary, other: Dictionary) -> String:
	if a == other or a.get("owner") != other.get("owner"):
		return "只能合并自己的两支军队"
	if a.get("loc") != other.get("loc"):
		return "两军尚未到达同一地"
	var why := formation_problem(a)
	return why if why != "" else formation_problem(other)


func merge(a: Dictionary, other: Dictionary) -> Dictionary:
	var why := merge_problem(a, other)
	if why != "":
		return {"ok":false, "text":why}
	# 保留主力的编号，或两支分队中先选中的一支。
	var keep := other if a.get("detached", false) and not other.get("detached", false) else a
	var away := other if is_same(keep, a) else a
	var total := soldiers(keep) + soldiers(away)
	if Supply.enabled(w):
		keep.rations = (Supply.stock(keep) * soldiers(keep) + Supply.stock(away) * soldiers(away)) / total
	for key in ["full", "levy", "special"]:
		keep[key] += away[key]
	keep.landed = maxi(int(keep.landed), int(away.landed))
	if keep.commander == "":
		keep.commander = away.commander
	armies.erase(away.id)
	return {"ok":true, "id":keep.id, "text":"两军会师，共 %d 人" % int(total)}


func can_disband(a: Dictionary) -> String:
	if not active(a):
		return "军队已解散"
	for unit in armies_of(a.owner):
		if int(unit.battle) != -1:
			return "有部队正在交战"
		if unit.has("raid") and (int(unit.raid.need) > 0 or int(unit.raid.loot) > 0 or not raids.home(w.people[unit.owner], w.by_id[unit.loc])):
			return "劫掠队要先回国"
		if _enemy_army_at(unit.owner, unit.loc):
			return "敌军在旁，无法解散"
	return ""


## 同批征召的军队一并回乡。归乡比例用所有分队的总人数算，避免用小分队覆盖全军战损。
func disband(a: Dictionary) -> Dictionary:
	var why := can_disband(a)
	if why != "":
		return {"ok":false, "text":why}
	var p: Person = w.people[a.owner]
	var total := 0.0
	var full := 0.0
	var levy := 0.0
	var special := 0.0
	for unit in armies_of(p.id):
		total += soldiers(unit)
		levy += unit.levy
		full += unit.full
		special += unit.special
		armies.erase(unit.id)
	if full > 0.0:
		for id in a.get("pool", [p.id]):
			w.people[id].levy_ratio = clampf(levy / full, 0.0, 1.0)
	if p.realm != "" and w.realms.has(p.realm):
		w.realms[p.realm].special = int(special + 0.000001)
	return {"ok": true, "text": "军队解散，%d 人回家" % int(total + 0.000001)}


## 分队覆灭不清空别处的常备军。战死的农民兵还应计入征召基数。
func _destroy(a: Dictionary) -> void:
	if not active(a):
		return
	armies.erase(a.id)
	w.troops.wipe(a)
	var rest := army_of(a.owner)
	if not rest.is_empty():
		rest.full += a.full
		rest.erase("detached")
		return
	for id in a.get("pool", [a.owner]):
		if w.people.has(id):
			w.people[id].levy_ratio = 0.0


## 能带兵的人: 他自己、家里的成年男人、封臣、住在他那里的人 (没在带别的兵的), 军事好的在前
func commander_candidates(p: Person, army_id := -1) -> Array:
	if army_id == -1:
		army_id = int(army_of(p.id).get("id", -1))
	var day := w.today
	var realm := w.realm_of_person(p)
	var busy := {}
	for a in armies.values():
		if a.id != army_id and a.commander != "":
			busy[a.commander] = true
	var list := []
	var add := func(q: Person) -> void:
		if q != null and not list.has(q) and not busy.has(q.id) and can_command(q, day, p):
			list.append(q)
	add.call(p)
	for q in w.house_members(p.house):
		if not w.is_landed(q) and (w.home_realm(q) == realm or w.relation(p, q) != ""):
			add.call(q)
	for v in w.vassals_of(p):
		add.call(v)
	for q in w.living.values():
		if q.liege_realm == realm and not w.is_landed(q) and q.house != p.house:
			add.call(q)
	list.sort_custom(func(x: Person, y: Person) -> bool: return x.skill("martial", day) > y.skill("martial", day))
	return list


## owner 的教派讲男女平等, 女人也能带兵; 在朝圣路上的人不能
func can_command(q: Person, day: int, owner: Person) -> bool:
	return q.alive and (not q.female or owner.equal_rite()) and q.adult(day) and q.prisoner_of == "" and q.journey.is_empty()


func set_commander(a: Dictionary, q: Person) -> Dictionary:
	if not active(a):
		return {"ok":false, "text":"这支军队已撤销"}
	if int(a.battle) != -1 or int(a.retreat) > 0:
		return {"ok":false, "text":"交战或撤退期间不能换将"}
	if not commander_candidates(w.people[a.owner], int(a.id)).has(q):
		return {"ok": false, "text": "%s带不了兵" % q.name}
	a.commander = q.id
	return {"ok": true, "text": "%s带兵 (军事 %d)" % [q.name, q.skill("martial", w.today)]}


## 每个海段在登船时按实际人数收费。航速加成只影响天数。
func embark_fee(a: Dictionary) -> float:
	return soldiers(a) / 100.0 * War.SHIP_GOLD


## 地图悬停和正式下令共用路线。只读，不改路径，不收船费。
func march_plan(a: Dictionary, to: String, via: Array = []) -> Dictionary:
	if not w.by_id.has(to):
		return {}
	var start: String = a.loc
	var path := []
	var leg := 0.0
	# 已起航或已走过一半的路段先走完。重选目标不会重复收费或倒退。
	if not a.path.is_empty() and a.leg > 0.0 and (a.sea or a.leg > a.leg_days / 2.0):
		path.append(a.path[0])
		start = a.path[0][0]
		leg = a.leg
	var land := 1.0 + army_mod(a, "march")
	var sea := 1.0 + army_mod(a, "sail") + w.land.total(w.people.get(a.owner), "sail")
	for stop in via + [to]:
		if not w.by_id.has(stop):
			return {}
		if start == stop:
			continue
		var edges := route(start, stop, a.has("raid") and not a.raid.sea)
		if edges.is_empty():
			return {}
		for e in edges:
			path.append([e[0], e[1] / (sea if e[2] else land), e[2]])
		start = stop
	if not path.is_empty() and not a.path.is_empty() and a.leg > 0.0 and a.path[0][0] == path[0][0]:
		path[0] = a.path[0]
		leg = a.leg
	return Supply.forecast(w, a, path, leg)


func order_move(a: Dictionary, to: String, via: Array = []) -> Dictionary:
	if not active(a):
		return {"ok":false, "text":"这支军队已撤销"}
	if not via.is_empty() and a.has("raid"):
		return {"ok":false, "text":"劫掠队只能直达目标"}
	if int(a.battle) != -1:
		return {"ok": false, "text": "正在打仗, 走不了"}
	if int(a.retreat) > 0:
		return {"ok": false, "text": "正在撤退, 管不住"}
	if a.has("raid"):
		if not w.by_id.has(to):
			return {"ok": false, "text": "那里还没有聚落"}
		var why := raids.target_problem(a, w.by_id[to])
		if why != "":
			return {"ok": false, "text": why}
	var plan := march_plan(a, to, via)
	if plan.is_empty():
		return {"ok": false, "text": "走不到那里"}
	if a.has("raid"):
		raids.set_goal(a, w.by_id[to])
	a.leg = plan.leg
	a.path = plan.path
	if a.path.is_empty():
		a.sea = false
		a.leg_days = 0.0
		return {"ok": true, "text": "停在这里"}
	a.leg_days = a.path[0][1]
	a.sea = a.path[0][2]
	var text := "去%s，要 %d 天%s" % [w.by_id[to].name, plan.days, "" if int(a.gather) <= 0 else "（集合后出发）"]
	if plan.ships > 0:
		text += "，坐 %d 次船，预计另付 %.2f 金币" % [plan.ships, plan.fare]
	return {"ok": true, "text": text}


## 军队在地图上的位置 (走在路上的在两块地中间)
func army_pos(a: Dictionary) -> Vector2:
	var here: Vector2 = w.by_id[a.loc].seat
	if a.path.is_empty() or a.leg_days <= 0.0:
		return here
	var there: Vector2 = w.by_id[a.path[0][0]].seat
	return here.lerp(there, clampf(a.leg / a.leg_days, 0.0, 1.0))


# ---- 每天 ----

func daily(day: int, events: Array) -> void:
	if armies.is_empty() and wars.is_empty():
		return
	for bid in battles.keys():
		if battles.has(bid):
			_battle_day(battles[bid], day, events)
	Supply.daily(w, day, events)
	for id in armies.keys():
		if armies.has(id):
			_move_day(armies[id], day, events)
			if armies.has(id) and armies[id].has("raid"):
				raids.arrive(armies[id], day, events)
	# 行军全部结束后按地点分组，交战仍按原有队伍顺序触发。
	var at := {}
	for a in armies.values():
		if not at.has(a.loc):
			at[a.loc] = []
		at[a.loc].append(a)
	for a in armies.values():
		if int(a.battle) == -1 and int(a.retreat) == 0 and (at[a.loc].size() > 1 or not battles.is_empty()):
			_check_battle(a, day, events, at[a.loc])
	for a in armies.values():
		if a.has("raid"):
			raids.progress(a, day, events)
	_siege_day(day, events)
	_ai_armies(day, events)


func _move_day(a: Dictionary, day: int, events: Array) -> void:
	if int(a.gather) > 0:
		a.gather = int(a.gather) - 1
		return
	if int(a.battle) != -1 or a.path.is_empty():
		if int(a.retreat) > 0 and a.path.is_empty():
			a.retreat = 0
		return
	if a.leg == 0.0 and a.sea:
		var p: Person = w.people[a.owner]
		p.gold -= embark_fee(a)
	a.leg += 1.5 if int(a.retreat) > 0 else 1.0
	if a.leg < a.leg_days:
		return
	var e: Array = a.path.pop_front()
	var from: String = a.loc
	a.loc = e[0]
	a.leg = 0.0
	if e[2]:
		a.landed = day
	if not a.path.is_empty():
		a.leg_days = a.path[0][1]
		a.sea = a.path[0][2]
	else:
		a.retreat = 0
	_attrition(a, from, events, day)


## 在敌人的地上往前走 (不挨着自己人的地): 掉 5% 的兵, 最少 100
func crossing_loss(a: Dictionary, source: Dictionary, here: Dictionary, men: float) -> float:
	if not (hostile(a.owner, controller(source)) and hostile(a.owner, controller(here))):
		return 0.0
	for n in here.neighbors:
		if friendly(a.owner, controller(w.by_id[n])):
			return 0.0
	return minf(men, maxf(100.0, men * War.ATTRITION_MOVE) * (1.0 - minf(0.75, army_mod(a, "supply"))))


func _attrition(a: Dictionary, from: String, events: Array, day: int) -> void:
	if int(a.retreat) > 0:
		return
	var loss := crossing_loss(a, w.by_id[from], w.by_id[a.loc], soldiers(a))
	if loss <= 0.0:
		return
	_lose(a, loss)
	if soldiers(a) < 1.0:
		events.append({"type": "army_lost", "owner": a.owner, "loc": a.loc, "day": day})
		_destroy(a)


## 军队少了 n 个兵 (每种兵按比例)
func _lose(a: Dictionary, n: float) -> void:
	var total := soldiers(a)
	if total <= 0.0:
		return
	var k := clampf(1.0 - n / total, 0.0, 1.0)
	for u in w.troops.units(a):
		u.src[u.key] = float(u.src[u.key]) * k


# ---- 打仗 ----

func _check_battle(a: Dictionary, day: int, events: Array, nearby: Array = []) -> void:
	if nearby.is_empty():
		nearby = armies_at(a.loc)
	for b in battles.values():
		if b.loc == a.loc:
			var war := war_by_id(int(b.war))
			if war.is_empty():
				return  # 拦截战只限当事双方
			var s := side(war, a.owner)
			if s != 0:
				var mine: Array = b.a if s == int(b.a_side) else b.b
				mine.append(a.id)
				a.battle = b.id
				a.path = []
			return
	var foe := {}
	for o in nearby:
		if int(o.retreat) == 0 and hostile(a.owner, o.owner):
			foe = o
			break
	if foe.is_empty():
		for o in nearby:
			if o == a or int(o.retreat) != 0 or int(o.battle) != -1:
				continue
			if raids.enemies(a, o):
				_begin_battle(-1, a.loc, [a.id], [o.id], 1, day)
				return
			if raids.enemies(o, a):
				_begin_battle(-1, a.loc, [o.id], [a.id], 1, day)
				return
		return
	var war := war_between(a.owner, foe.owner)
	var s_a := side(war, a.owner)
	var side_a := []
	var side_b := []
	for o in nearby:
		if int(o.retreat) > 0:
			continue
		var s := side(war, o.owner)
		if s == s_a:
			side_a.append(o.id)
		elif s == -s_a:
			side_b.append(o.id)
	_begin_battle(int(war.id), a.loc, side_a, side_b, s_a, day)


func _begin_battle(war_id: int, loc: String, side_a: Array, side_b: Array, s_a: int, day: int) -> void:
	var b := {"id": next_id, "war": war_id, "loc": loc, "a": side_a, "b": side_b, "a_side": s_a, "day": 0,
			"adv_a": 0, "adv_b": 0, "start_a": 0.0, "start_b": 0.0, "routed_a": 0.0, "routed_b": 0.0, "lost_a": 0.0, "lost_b": 0.0}
	next_id += 1
	for id in side_a + side_b:
		armies[id].battle = b.id
		armies[id].path = []
		armies[id].leg = 0.0
	b.start_a = _side_men(b.a)
	b.start_b = _side_men(b.b)
	battles[b.id] = b
	_roll(b, day)


func _side(ids: Array) -> Array:
	var list := []
	for id in ids:
		if armies.has(id):
			list.append(armies[id])
	return list


func _side_men(ids: Array) -> float:
	var n := 0.0
	for a in _side(ids):
		n += soldiers(a)
	return n


## 一方的优势: 带兵的人军事最好的那个 (国王亲自带 +5), 集合时 -10, 欠钱 -10, 刚从船上下来 -30, 再掷一个 1–10 的骰子
func _advantage(list: Array, day: int, moved_in: bool) -> int:
	return advantage_parts(list, day, moved_in).total + w.rng.randi_range(1, 10)


## 优势的每一项 (不算骰子): {total, parts: [[说明, 加减], ...]}
func advantage_parts(list: Array, day: int, moved_in: bool) -> Dictionary:
	var parts := []
	var best := 0
	var best_name := ""
	var gathering := false
	var debt := false
	var landed := false
	var hungry := 0.0
	var counted := 0.0
	for a in list:
		# 战前只比较统帅时还没有征兵记录。
		if a.has("levy") and Supply.enabled(w):
			var n := soldiers(a)
			counted += n
			if Supply.stock(a) <= 0.0:
				hungry += n
		if a.commander != "" and w.people.has(a.commander):
			var c: Person = w.people[a.commander]
			var v := c.skill("martial", day)
			if v > best:
				best = v
				best_name = "%s的军事" % c.name
			if c.id == a.owner and c.realm != "" and v + War.ADV_LIEGE > best:
				best = v + War.ADV_LIEGE
				best_name = "%s的军事, 国王亲自带兵 +%d" % [c.name, War.ADV_LIEGE]
		gathering = gathering or int(a.gather) > 0
		debt = debt or w.people[a.owner].gold < 0.0
		landed = landed or (moved_in and int(a.landed) >= day - 1)
	if best > 0:
		parts.append([best_name, best])
	if hungry > 0.0:
		parts.append(["缺少口粮", roundi(Supply.HUNGER_PENALTY * hungry / counted)])
	if gathering:
		parts.append(["还在集合", War.ADV_GATHERING])
	if debt:
		parts.append(["欠着钱", War.ADV_DEBT])
	if landed and _best_mod(list, "landing") == 0.0:
		parts.append(["刚从船上下来", War.ADV_SEA])
	var skill := 0.0  # 重点和技能: 带兵的人自己的「武艺」, 主人和带兵的人的技能
	var home := 0.0
	for a in list:
		var c: Person = w.people.get(a.get("commander", ""))
		skill = maxf(skill, (c.mod("advantage") if c != null else 0.0) + army_mod(a, "advantage_army"))
		if not moved_in and w.by_id.has(a.get("loc", "")) and w.by_id[a.loc].holder == w.realm_of_person(w.people[a.owner]):
			home = maxf(home, army_mod(a, "home_advantage"))
	if not moved_in and not list.is_empty() and w.by_id.has(list[0].get("loc", "")):
		var here: Dictionary = w.by_id[list[0].loc]  # 守的一边占地形、城墙的便宜 (第 15 块)
		if int(Land.terrain(here).adv) > 0:
			parts.append([Land.terrain(here).name, int(Land.terrain(here).adv)])
		if int(here.out.get("adv", 0)) > 0 and friendly(list[0].owner, controller(here)):
			parts.append(["城墙和堡寨", int(here.out.adv)])
	if not list.is_empty() and w.by_id.has(list[0].get("loc", "")) and w.by_id[list[0].loc].terrain in ["hills", "mountain"] and not Cultures.off:
		if list.any(func(a: Dictionary) -> bool: return w.cultures.has_tradition(w.people[a.owner].culture, "highland")):
			parts.append(["高地战士", 3])
	if skill > 0.0:
		parts.append(["技能、文化和传承", int(skill)])
	if home > 0.0:
		parts.append(["守土", int(home)])
	var total := 0
	for p in parts:
		total += int(p[1])
	return {"total": total, "parts": parts}


func _roll(b: Dictionary, day: int) -> void:
	b.adv_a = _advantage(_side(b.a), day, true)
	b.adv_b = _advantage(_side(b.b), day, false)


## 一边的常备兵伤害高多少: 元帅「训练将领」、兵营和练武场、技能和文化 (这边几个主人里最好的)
func _trained(side: Array) -> float:
	var best := 0
	var drill := 0.0  # 兵营、练武场 (第 15 块)
	for a in side:
		drill = maxf(drill, w.land.total(w.people.get(a.owner), "damage"))
		best = maxi(best, w.council.task_skill(w.people.get(a.owner), "train"))
	return 1.0 + Councils.TRAIN_DAMAGE * best + _best_mod(side, "reg_damage") + minf(0.3, drill)


## 一边的常备兵多耐打
func _tough(side: Array) -> float:
	var best := 0
	for a in side:
		best = maxi(best, w.council.task_skill(w.people.get(a.owner), "train"))
	return 1.0 + Councils.TRAIN_DAMAGE * best + _best_mod(side, "reg_tough")


## 一方垮了: 剩下不到开打时的两成
func _broken(men: float, start: float) -> bool:
	return men < 1.0 or men <= start * War.BREAK_AT


func _battle_day(b: Dictionary, day: int, events: Array) -> void:
	b.day = int(b.day) + 1
	var A := _side(b.a)
	var B := _side(b.b)
	if A.is_empty() or B.is_empty():
		_end_battle(b, not A.is_empty(), day, events)
		return
	if int(b.day) <= War.MANEUVER_DAYS:
		return
	if (int(b.day) - War.MANEUVER_DAYS) % War.ROLL_DAYS == 0:
		_roll(b, day)
	var sa := _side_men(b.a)
	var sb := _side_men(b.b)
	var width := 0.5 * (sa + sb)
	var adv: int = int(b.adv_a) - int(b.adv_b)
	var terrain: String = w.by_id[b.loc].terrain
	var ua := _units(A)
	var ub := _units(B)
	var dmg_a := _hit(A, ua, ub, B, sa, width, terrain) * (1.0 + War.ADV_BONUS * maxi(0, adv))
	var dmg_b := _hit(B, ub, ua, A, sb, width, terrain) * (1.0 + War.ADV_BONUS * maxi(0, -adv))
	var lose_b := w.troops.take(ub, dmg_a, terrain, _tough(B))
	var lose_a := w.troops.take(ua, dmg_b, terrain, _tough(A))
	b.lost_a += lose_a * War.KILLED_SHARE
	b.routed_a += lose_a * (1.0 - War.KILLED_SHARE)
	b.lost_b += lose_b * War.KILLED_SHARE
	b.routed_b += lose_b * (1.0 - War.KILLED_SHARE)
	var ba := _broken(_side_men(b.a), b.start_a)
	var bb := _broken(_side_men(b.b), b.start_b)
	if ba or bb:
		var a_won := not ba or (bb and _side_men(b.a) / maxf(1.0, b.start_a) > _side_men(b.b) / maxf(1.0, b.start_b))
		_end_battle(b, a_won, day, events)


func _units(side_list: Array) -> Array:
	var out := []
	for a in side_list:
		out.append_array(w.troops.units(a))
	return out


## 一边每天打出多少伤害: 一起上的人 (两边人数和的一半) + 骑士
func _hit(mine: Array, um: Array, uf: Array, foes: Array, men: float, width: float, terrain: String) -> float:
	var share := minf(1.0, width / maxf(1.0, men))
	var d := w.troops.damage(um, uf, terrain, _trained(mine), _best_mod(foes, "counter")) * share
	return (d + w.troops.knight_damage(mine)) * War.DAMAGE_SCALE * (1.0 + _best_mod(mine, "damage") + _known_ground(mine))


func _known_ground(side: Array) -> float:
	var bonus := 0.0
	for a in side:
		for id in [a.owner, a.get("commander", "")]:
			var p: Person = w.people.get(id)
			if p != null and p.visited.has(a.loc):
				bonus = maxf(bonus, p.mod("known_ground"))
	return bonus


## 打完了: 赢的那边逃散的兵回来; 输的那边逃散的兵被追着砍死三分之一 (头 12 天就垮了的全军覆没), 剩下的跟着撤退
func _end_battle(b: Dictionary, a_won: bool, day: int, events: Array) -> void:
	battles.erase(b.id)
	var war := war_by_id(int(b.war))
	var W := _side(b.a if a_won else b.b)
	var L := _side(b.b if a_won else b.a)
	var l_routed: float = b.routed_b if a_won else b.routed_a
	var wiped := int(b.day) - War.MANEUVER_DAYS <= War.EARLY_DAYS
	var uw := _units(W)
	var ul := _units(L)
	var caught := War.PURSUIT * (1.0 + _best_mod(W, "chase")) * (1.0 - _best_mod(L, "retreat")) + w.troops.chase_more(uw, ul, l_routed)
	var chased := l_routed if wiped else l_routed * clampf(caught, 0.05, 0.9)
	w.troops.rally(uw, 1.0)
	if wiped:
		for u in ul:  # 头 12 天就垮了: 一个不剩 (照三代)
			chased += float(u.src[u.key])
			u.src[u.key] = 0.0
	w.troops.rally(ul, 0.0 if wiped else 1.0 - chased / maxf(1.0, l_routed))
	var lost_w: float = b.lost_a if a_won else b.lost_b
	var lost_l: float = (b.lost_b if a_won else b.lost_a) + chased
	for a in W + L:
		a.battle = -1
	var winner := _owner_of(W)
	var loser := _owner_of(L)
	if w.living.has(winner) and w.living.has(loser) and w.by_id.has(b.loc):
		var where: String = w.by_id[b.loc].name
		w.bonds.note(w.people[winner], w.people[loser], "battle", "在%s获胜" % where, day)
		w.bonds.note(w.people[loser], w.people[winner], "battle", "在%s战败" % where, day)
	# 战争分数: 输的一方这仗死的兵, 占他们一共能征的兵的几成 (照三代: 打仗最多算 50 分)
	if not war.is_empty() and loser != "":
		var lside := side(war, loser)
		var pool := 0.0
		for pid in (war.attackers if lside == 1 else war.defenders):
			if w.people.has(pid):
				var lv := levy_of(w.people[pid])
				pool += lv.full + lv.special + w.troops.full_men(w.people[pid])
				for ar in armies_of(pid):
					pool += ar.special
		war.battle = float(war.battle) - lside * 100.0 * lost_l / maxf(pool, 1.0)
	var rewarded := {}
	for a in W:
		if w.people.has(a.owner) and not rewarded.has(a.owner):
			rewarded[a.owner] = true
			w.people[a.owner].prestige += War.BATTLE_PRESTIGE * (1.0 + w.people[a.owner].mod("glory"))
	var dead := []
	var captured := []
	var knights := {}  # 谁的骑士怎么样了
	for a in W + L:
		var r: Dictionary = w.troops.after_battle(a, L.has(a), wiped, winner, day, events)
		if not a.get("detached", false):
			knights[a.owner] = r
		dead.append_array(r.dead)
		captured.append_array(r.captured)
	for a in W + L:
		if a.commander == "" or not w.people.has(a.commander):
			continue
		var c: Person = w.people[a.commander]
		var lost: bool = L.has(a)
		var k := maxf(0.1, (30.0 - c.skill("prowess", day)) / 30.0) * maxf(0.2, 1.0 - Household.SAFE * w.household.level(c, "guard")) * (1.0 - c.mod("safe"))
		if lost and winner != "" and w.rng.randf() < War.CAPTURE * k * (0.5 if c.has_trait("craven") else (2.0 if c.has_trait("brave") else 1.0)):
			captured.append(c.id)
		elif w.rng.randf() < (War.DIE_LOSE if lost else War.DIE_WIN) * k:
			dead.append(c.id)
	if lost_w + lost_l >= Roaming.BATTLE_LOSS and not w.activities.roam.battles.has(b.loc):
		w.activities.roam.battles[b.loc] = day
	var ev := {"type": "battle", "war": int(b.war), "loc": b.loc, "winner": winner, "loser": loser, "lost_w": int(lost_w), "lost_l": int(lost_l),
			"wiped": wiped and not L.is_empty(), "dead": dead, "captured": captured, "knights": knights, "day": day,
			"winners": W.map(func(x: Dictionary) -> String: return x.owner), "losers": L.map(func(x: Dictionary) -> String: return x.owner),
			"winner_commanders": W.map(func(x: Dictionary) -> String: return x.commander)}
	if w.rules.timeline == "historical":
		w.chronicle.battle(w, ev)
	for a in L:
		var land_only: bool = a.has("raid") and not a.raid.sea
		if a.has("raid"):
			raids.defeated(a, winner, day, events)
		if soldiers(a) < 1.0:
			_destroy(a)
		else:
			_retreat(a, land_only)
			# 一郡小国的守军可能无处可退，让残兵回家，避免原地立刻再打一仗。
			if int(b.war) == -1 and a.path.is_empty() and not is_at_war(a.owner):
				disband(a)
	for a in W:
		a.path = []
		a.leg = 0.0
		if a.has("raid"):
			raids.trim_load(a, day, events)
	events.append(ev)
	for id in captured:
		var c: Person = w.people[id]
		c.prisoner_of = winner
		c.dungeon = false
		for a in armies.values():
			if a.commander == id:
				a.commander = ""
	for id in dead:
		if w.people[id].alive:
			w.kill(w.people[id], day, events, "在%s战死了" % w.by_id[b.loc].name)
	w.troops.dirty()


## 输了往回撤: 撤到最近的自己人的地 (那里没有敌军), 路上走得快一些、不会再被拦住打
func _retreat(a: Dictionary, land_only := false) -> void:
	var dist: Dictionary = _dijkstra(a.loc, land_only)[0]
	var best := ""
	var best_d := INF
	for c in w.counties:
		if c.id == a.loc or not friendly(a.owner, controller(c)) or _enemy_army_at(a.owner, c.id):
			continue
		var d: float = dist.get(c.id, INF)
		if d < best_d:
			best_d = d
			best = c.id
	a.path = route(a.loc, best, land_only) if best != "" else []
	a.leg = 0.0
	if not a.path.is_empty():
		a.leg_days = a.path[0][1]
		a.sea = a.path[0][2]
		a.retreat = 1
	else:
		a.retreat = 0


# ---- 围城 ----

func _siege_day(day: int, events: Array) -> void:
	var by_loc := {}
	for a in armies.values():
		if int(a.battle) != -1 or int(a.retreat) > 0 or int(a.gather) > 0 or not a.path.is_empty():
			continue
		if a.has("raid") or not hostile(a.owner, controller(w.by_id[a.loc])):
			continue
		if not by_loc.has(a.loc):
			by_loc[a.loc] = []
		by_loc[a.loc].append(a)
	for loc in sieges.keys():
		if not by_loc.has(loc):
			sieges.erase(loc)
	for loc in by_loc:
		var c: Dictionary = w.by_id[loc]
		var busy := false
		for b in battles.values():
			if b.loc == loc:
				busy = true
		if busy:
			continue
		var list: Array = by_loc[loc]
		var men := 0.0
		for a in list:
			men += soldiers(a)
		if men <= c.garrison:
			sieges.erase(loc)
			continue
		if not sieges.has(loc):
			sieges[loc] = {"progress": 0.0, "days": 0, "starve": 0, "sick": 0, "by": list[0].owner}
		var s: Dictionary = sieges[loc]
		s.days = int(s.days) + 1
		var rate := War.SIEGE_DAILY + War.SIEGE_PER_200 * floorf((men - c.garrison) / 200.0)
		for a in list:
			rate += w.troops.siege_bonus(a)  # 投石机 (第 17 块)
		rate *= 1.0 + 0.1 * int(s.sick) + 0.1 * int(s.starve) + _best_mod(list, "siege")
		if day<=int(s.get("league_aid",0)):
			rate *= 0.75
		s.progress += rate
		if int(s.days) % War.SIEGE_EVENT_DAYS == 0:
			# 照三代: 没动静 20、有人逃出城 20、断粮 15、闹病 15 (我们没有投石机, 打不破城墙)
			var r := w.rng.randi_range(1, 70)
			if r > 20 and r <= 40:
				s.progress += 5.0
			elif r > 40 and r <= 55:
				s.starve = mini(2, int(s.starve) + 1)
			elif r > 55:
				s.sick = mini(2, int(s.sick) + 1)
		if s.progress >= siege_needed(c):
			sieges.erase(loc)
			_occupy(c, _owner_of(list), day, events)


func _owner_of(list: Array) -> String:
	var best := ""
	var men := -1.0
	for a in list:
		if soldiers(a) > men:
			men = soldiers(a)
			best = a.owner
	return best


## 围下来了: 敌人的地被占领 (不出钱不出兵), 自己人的地收回来; 打下的是都城, 城里的人可能被抓
func _occupy(c: Dictionary, by: String, day: int, events: Array) -> void:
	var real := party(c)
	var was := controller(c)
	var liberated := friendly(by, real)
	c.occupier = "" if liberated else by
	if not liberated:
		var war := war_between(by, real)
		var sheltered_here := w.chronicle.sheltered(war, c.id, day, c.holder)
		var before: float = c.prosper
		w.land.sacked(c, day, sheltered_here)
		if w.rules.timeline == "historical":
			w.chronicle.siege(w, war, c, by, was, day, before - c.prosper, sheltered_here)
	c.garrison = max_garrison(c) * 0.25
	var ev := {"type": "siege", "county": c.id, "by": by, "from": was, "liberated": liberated, "captured": [], "day": day}
	if not liberated:
		for rid in w.realm_order:
			if w.realms[rid].get("capital", "") != c.id:
				continue
			var k := w.ruler(rid)
			var inside := [k]
			for f in w._close_family(k):
				if not w.is_landed(f) and f.prisoner_of == "":
					inside.append(f)
			for p in inside:
				if p.prisoner_of != "" or not army_of(p.id).is_empty() or _commanding(p.id):
					continue
				var chance := War.CAPTURE_IN_CAPITAL - minf(0.2, p.skill("intrigue", day) * 0.01) - minf(0.15, p.skill("prowess", day) * 0.005)
				if w.rng.randf() < chance:
					p.prisoner_of = by
					p.dungeon = false
					ev.captured.append(p.id)
	events.append(ev)


func _commanding(pid: String) -> bool:
	for a in armies.values():
		if a.commander == pid:
			return true
	return false


# ---- 战争分数 ----

## 战争分数 (进攻方看的, -100 到 100): {total, parts: [[说明, 分数], ...]}
func score(war: Dictionary) -> Dictionary:
	var parts := []
	var bs := clampf(war.battle, -War.BATTLE_CAP, War.BATTLE_CAP)
	if absf(bs) >= 0.5:
		parts.append(["打仗", bs])
	var count := {1: 0, -1: 0}
	var occ := {1: 0.0, -1: 0.0}
	var occ_n := {1: 0, -1: 0}
	for c in w.counties:
		var sp := side(war, party(c))
		if sp == 0:
			continue
		count[sp] += 1
		if c.occupier == "":
			continue
		var so := side(war, c.occupier)
		if so == -sp:
			occ[so] += 2.0 if war.targets.has(c.id) else 1.0
			occ_n[so] += 1
	for s in [1, -1]:
		if occ_n[s] > 0:
			var v: float = 100.0 * occ[s] / maxf(1.0, float(count[-s]) + war.targets.size())
			parts.append(["%s占了对方 %d 块地" % [side_label(war, s), occ_n[s]], v * s])
	for s in [1, -1]:
		var leader: String = war.defender if s == 1 else war.attacker
		if not w.people.has(leader):
			continue
		var lp: Person = w.people[leader]
		var cap := ""
		if lp.realm != "" and w.realms.has(lp.realm):
			cap = w.realms[lp.realm].get("capital", "")
		elif w.is_landed(lp) and not w.lands_of(lp).is_empty():
			cap = w.lands_of(lp)[0].id
		if cap != "" and w.by_id[cap].occupier != "" and side(war, w.by_id[cap].occupier) == s:
			parts.append(["占了%s的都城" % lp.name, War.CAPITAL_SCORE * s])
		if lp.prisoner_of != "" and side(war, lp.prisoner_of) == s:
			parts.append(["抓到了%s" % lp.name, War.LEADER_CAPTURED * s])
		if lp.realm != "" and w.realms.has(lp.realm):
			var h := w.heir(lp.realm, w.today)
			if h != null and h.prisoner_of != "" and side(war, h.prisoner_of) == s:
				parts.append(["抓到了%s的继承人%s" % [lp.name, h.name], War.HEIR_CAPTURED * s])
	if absf(war.tick) >= 0.5:
		parts.append(["占着要的地" if war.tick > 0 else "一直没占下要的地", war.tick])
	var total := 0.0
	for p in parts:
		total += p[1]
	return {"total": clampf(total, -100.0, 100.0), "parts": parts}


## 一方叫什么 (带头的国家的名字, 造反的封臣是他的名字)
func side_label(war: Dictionary, s: int) -> String:
	var pid: String = war.attacker if s == 1 else war.defender
	if not w.people.has(pid):
		return "进攻方" if s == 1 else "防守方"
	var p: Person = w.people[pid]
	return w.realm_name(p.realm) if p.realm != "" and w.realms.has(p.realm) else p.name


# ---- 宣战 ----

## 他手下能替他去要地的人 (他自己、家里没领地的男人、住在他那里的人): [人, 威望倍数]。
## 女人的宣称用不了 (我们只有男人能继承), 但会传给她的孩子
func claimants(p: Person) -> Array:
	var out := [[p, 1.0]]
	var realm := w.realm_of_person(p)
	for q in w.house_members(p.house):
		if q != p and (not q.female or p.equal_rite()) and _has_claims(q) and not w.is_landed(q) and (w.home_realm(q) == realm or w.relation(p, q) != ""):
			out.append([q, War.CLAIM_FAMILY])
	for q in w.living.values():
		if q.liege_realm == realm and (not q.female or p.equal_rite()) and _has_claims(q) and not w.is_landed(q) and q.house != p.house:
			out.append([q, War.CLAIM_OTHER])
	return out


func _has_claims(q: Person) -> bool:
	return not q.claims.is_empty() or not q.weak_claims.is_empty()


## 能对 def 宣战的理由: [{cb, target, targets, claimant, cost, label, ok, why}]
func cb_options(att: Person, def: Person, context: Dictionary = {}) -> Array:
	var out := []
	if att == def or not att.alive or not def.alive:
		return out
	var ar := att.realm
	var dr := def.realm
	if ar == "" and dr != "" and att.liege_realm == dr and w.is_landed(att) and (w.liege_of(att) == def or w.viceroy_duchy(att) != ""):
		out.append(_opt(att, def, "independence", "", [w.realms[dr].capital], "", War.COST_INDEPENDENCE, "不再听%s的" % def.name))
	if ar == "" or dr == "" or not w.realms.has(ar) or not w.realms.has(dr):
		return out
	var theirs := w.counties_of(dr)
	if theirs.is_empty():
		return out
	# 同一位君主在一次宣战评估中查看多国，边境、宣称和公国头衔只需找一次。
	if context.is_empty():
		context.mine = w.counties_of(ar)
		context.claims = claimants(att)
		context.titles = w.realm_duchies(ar)
		context.border = {}
		context.land = {}
		for c in context.mine:
			for edge in _graph[c.id]:
				context.border[edge[0]] = true
				if not edge[2]:
					context.land[edge[0]] = true
	var mine: Array = context.mine
	for pair in context.claims:
		var q: Person = pair[0]
		var mult: float = pair[1]
		for claim in q.claims + q.weak_claims:
			if claim == "realm:" + dr:
				out.append(_opt(att, def, "claim", claim, [w.realms[dr].capital], q.id, War.COST_CLAIM_REALM * mult,
						"%s要%s的王位" % ["你" if q == att else q.name, w.realm_name(dr)]))
			elif claim.begins_with("county:"):
				var cid: String = claim.substr(7)
				if w.by_id.has(cid) and w.by_id[cid].holder == dr:
					out.append(_opt(att, def, "claim", claim, [cid], q.id, War.COST_CLAIM_COUNTY * mult,
							"%s要%s" % ["你" if q == att else q.name, w.by_id[cid].name]))
	for t in context.titles:
		var cs := theirs.filter(func(c: Dictionary) -> bool: return c.duchy == t)
		if not cs.is_empty():
			out.append(_opt(att, def, "de_jure", "duchy:" + t, cs.map(func(c: Dictionary) -> String: return c.id), "",
					War.COST_DE_JURE * cs.size(), "要回%s公国里的%s" % [w.duchies[t].name, "、".join(cs.map(func(c: Dictionary) -> String: return c.name))]))
	var conquer := att.faith() == "norse" and Church.holds(att, "warmonger")
	if not Church.holds(att, "pacifism") and (conquer or Rites.apart(att.own_rite(), def.own_rite())):
		# 维京人坐船也能打; 基督徒只打挨着自己的地 (9 世纪英格兰、爱尔兰、威尔士几乎没有水军, 阿尔弗雷德 875 年才造船)
		var kind := "conquest" if conquer else "holy"
		var holy_rate := 0.8 if Church.holds(att, "armed") else 1.0
		var reachable: Dictionary = context.border if conquer else context.land
		var near := theirs.filter(func(c: Dictionary) -> bool: return reachable.has(c.id))
		var by_duchy := {}
		for c in near:
			var cost := War.COST_CONQUEST + War.COST_CONQUEST_PER_OWN * mine.size() if kind == "conquest" else War.COST_HOLY * holy_rate
			out.append(_opt(att, def, kind, c.id, [c.id], "", cost, "抢%s" % c.name))
			if not by_duchy.has(c.duchy):
				by_duchy[c.duchy] = true
		for d in by_duchy:
			var cs := theirs.filter(func(c: Dictionary) -> bool: return c.duchy == d)
			if cs.size() < 2:
				continue
			var cost := War.COST_CONQUEST_DUCHY + War.COST_CONQUEST_DUCHY_PER_OWN * mine.size() if kind == "conquest" else War.COST_HOLY_DUCHY * holy_rate
			out.append(_opt(att, def, kind, "duchy:" + d, cs.map(func(c: Dictionary) -> String: return c.id), "", cost,
					"抢他在%s公国的 %d 块地" % [w.duchies[d].name, cs.size()]))
	if att.mod("ducal") != 0.0 and not conquer and not Church.holds(att, "pacifism"):
		# 技能「理直气壮」: 不用理由打一整个公国
		var seen := {}
		for c in theirs:
			if seen.has(c.duchy) or not context.land.has(c.id):
				continue
			seen[c.duchy] = true
			var cs := theirs.filter(func(x: Dictionary) -> bool: return x.duchy == c.duchy)
			out.append(_opt(att, def, "conquest", "duchy:" + c.duchy, cs.map(func(x: Dictionary) -> String: return x.id), "",
					War.COST_CONQUEST_DUCHY + War.COST_CONQUEST_DUCHY_PER_OWN * mine.size(), "抢他在%s公国的 %d 块地" % [w.duchies[c.duchy].name, cs.size()]))
	if att.mod("vassalize") != 0.0 and theirs.size() <= War.VASSALIZE_MAX and theirs.size() * 2 <= mine.size() and not Rites.apart(att.own_rite(), def.own_rite()) \
			and theirs.any(func(c: Dictionary) -> bool: return context.land.has(c.id)):
		out.append(_opt(att, def, "vassalize", "realm:" + dr, [w.realms[dr].capital], "", War.COST_VASSALIZE + War.COST_VASSALIZE_PER * theirs.size(), "逼%s当你的封臣" % def.name))
	if att.mod("rescue") != 0.0:
		var kept := w.living.values().filter(func(q: Person) -> bool: return q.prisoner_of == def.id and q.house == att.house and q.house != "")
		if not kept.is_empty():
			out.append(_opt(att, def, "rescue", "", [w.realms[dr].capital], "", War.COST_RESCUE, "救出%s" % "、".join(kept.map(func(q: Person) -> String: return q.name))))
	return out


func _opt(att: Person, def: Person, cb: String, target: String, targets: Array, claimant: String, cost: float, label: String) -> Dictionary:
	cost *= w.frontier.cost_rate(att.realm, def.realm, targets, cb)
	cost *= 1.0 - att.mod("cb_cut")
	if cb != "holy" and w.dynasties.tie_level(att.house, def.house) == -3:
		cost *= 1.0 - Dynasties.TIE_WAR_CUT  # 死仇
	# 圣战花虔诚, 别的花威望
	var o := {"cb": cb, "target": target, "targets": targets, "claimant": claimant, "cost": 0.0 if cb == "holy" else roundf(cost), "piety": roundf(cost) if cb == "holy" else 0.0, "label": label,
			"defender": def.id, "ok": true, "why": "", "truce": false, "hostage": false}
	var rd := def.realm if def.realm != "" else def.liege_realm
	var ra := att.realm if att.realm != "" else att.liege_realm
	if truce_until(ra, rd) > w.today and cb != "independence":
		o.truce = true
		if att.mod("truce_free") == 0.0:
			o.cost += War.TRUCE_BREAK
	if w.household != null and w.household.hostage_between(att, def) != null and cb != "independence":
		o.hostage = true
		o.cost += War.HOSTAGE_BREAK
	var why := ""
	if not att.adult(w.today):
		why = "还不满 16 岁"
	elif att.prisoner_of != "":
		why = "关在大牢里"
	elif att.gold < 0.0:
		why = "欠着钱 (金钱是负的), 不能宣战"
	elif army_of(att.id).has("raid"):
		why = "先召回并解散劫掠队"
	elif hostile(att.id, def.id):
		why = "已经在跟他打了"
	elif w.intrigue != null and w.intrigue.held_by(att, def):
		why = "%s攥着你的把柄, 不能对他宣战" % def.name
	elif att.prestige < o.cost:
		why = "威望不够 (有 %d, 要 %d)" % [int(att.prestige), int(o.cost)]
	elif att.piety < o.piety:
		why = "虔诚不够 (有 %d, 要 %d)" % [int(att.piety), int(o.piety)]
	o.ok = why == ""
	o.why = why
	return o


## 宣战 (option 是 cb_options 里的一个)。forced: 史料里的仗, 不花威望、不管停战
func declare(att: Person, opt: Dictionary, day: int, events: Array, forced := false) -> Dictionary:
	var def: Person = w.people[opt.defender]
	if not forced and not opt.ok:
		return {"ok": false, "text": opt.why}
	w.frontier.declared(att, def, opt, day, events)
	w.cultures.bump(att.culture, def.culture, -0.5)
	if not forced:
		att.prestige -= opt.cost
		att.piety -= opt.piety
		if opt.truce:
			truces.erase(_truce_key(att.realm if att.realm != "" else att.liege_realm, def.realm if def.realm != "" else def.liege_realm))
			for rid in w.realm_order:
				var k := w.ruler(rid)
				if k != att:
					k.remember(att.id, "背弃停战", -20, day + 3 * GameDate.YEAR_DAYS)
	var war := {"id": next_id, "cb": opt.cb, "attacker": att.id, "defender": def.id, "attackers": [att.id], "defenders": [def.id],
			"target": opt.target, "targets": opt.targets.duplicate(), "claimant": opt.claimant, "label": opt.label,
			"start": day, "battle": 0.0, "tick": 0.0, "months": 0}
	next_id += 1
	wars.append(war)
	_rebuild_rebels()
	w.east.struggle.conflict(war,"start",att.realm,def.realm)
	def.remember(att.id, "向我宣战", -30, day + 10 * GameDate.YEAR_DAYS)
	w.dynasties.bad(att, def, "%s向%s宣战" % [att.name, def.name], false)
	events.append({"type": "war", "war": war.id, "attacker": att.id, "defender": def.id, "cb": opt.cb, "label": opt.label, "day": day})
	_call_allies(war, -1, day, events)
	_call_allies(war, 1, day, events)
	if not w.steppe.s.tribute.is_empty():
		w.steppe.pacts.protect_call(war,events)
	return {"ok": true, "text": "向%s宣战 (%s: %s)" % [def.name, War.cb_name(opt.cb), opt.label]}


## 一方的同盟 (国王) 来不来帮忙: 电脑看好感 (保卫战好说话); 玩家弹窗问
func _call_allies(war: Dictionary, s: int, day: int, events: Array) -> void:
	var leader: Person = w.people[war.attacker if s == 1 else war.defender]
	if leader.realm == "" or not w.realms.has(leader.realm):
		return
	var other: Person = w.people[war.defender if s == 1 else war.attacker]
	for rid in w.allies(leader.realm):
		if not w.realms.has(rid):
			continue
		var q := w.ruler(rid)
		if side(war, q.id) != 0 or q == other or (other.realm != "" and w.allies(rid).has(other.realm)):
			continue
		if q.id == w.player:
			events.append({"type": "ally_call", "war": war.id, "ally": q.id, "leader": leader.id, "side": s, "day": day})
		elif ally_accepts(q, leader, s):
			join(war, q, s)
	if leader.id == w.player:
		return  # 玩家自己在战争窗口里叫族人
	for x in w.dynasties.callable(leader, war):
		var q: Person = x[0]
		if x[1] > 0 or q == other:
			continue  # 电脑只叫不要钱的
		if q.id == w.player:
			events.append({"type": "ally_call", "war": war.id, "ally": q.id, "leader": leader.id, "side": s, "kin": true, "day": day})
		elif ally_accepts(q, leader, s):
			join(war, q, s)


func ally_accepts(q: Person, leader: Person, s: int) -> bool:
	if not q.alive or q.prisoner_of != "" or q.gold < 0.0:
		return false
	var o: int = q.opinion_of(leader).total
	return o >= (-20 if s == -1 else 20)


func join(war: Dictionary, q: Person, s: int) -> void:
	if side(war, q.id) != 0:
		return
	(war.attackers if s == 1 else war.defenders).append(q.id)
	w.frontier.check_allies(w.today, [])
	w.strain(q, "join_war")


## 玩家不去帮盟友: 盟友记着 (进攻 -20 五年, 防守 -40 十年)
func decline(war: Dictionary, q: Person, s: int, day: int) -> void:
	var leader: Person = w.people[war.attacker if s == 1 else war.defender]
	if s == 1:
		leader.remember(q.id, "不来帮我打仗", War.DECLINE_ATTACK, day + 5 * GameDate.YEAR_DAYS)
	else:
		leader.remember(q.id, "我挨打时不来帮忙", War.DECLINE_DEFEND, day + 10 * GameDate.YEAR_DAYS)
	w.dynasties.bad(q, leader, "%s不来帮%s打仗" % [q.name, leader.name])


## 玩家叫盟友来帮忙 (电脑自己决定)
func call_ally(war: Dictionary, me: Person, q: Person) -> Dictionary:
	var s := side(war, me.id)
	if side(war, q.id) != 0:
		return {"ok": false, "text": "%s已经在这场仗里了" % q.name}
	if ally_accepts(q, me, s):
		join(war, q, s)
		return {"ok": true, "text": "%s答应来帮忙" % q.name}
	return {"ok": false, "text": "%s不肯来 (他对你的好感 %+d, %s要 %+d 以上)" % [q.name, q.opinion_of(me).total, "进攻" if s == 1 else "防守", 20 if s == 1 else -20]}


# ---- 谈和 ----

## 替人争郡期间，他可能继承了别国的封地或王位。不能通过改效忠让他失去原有封地。
func _county_claim_conflicts(war: Dictionary, att: Person) -> bool:
	if war.cb != "claim" or not war.target.begins_with("county:") or war.claimant == war.attacker:
		return false
	var q: Person = w.living.get(war.claimant)
	return q == null or att == null or (w.is_landed(q) and w.realm_of_person(q) != w.realm_of_person(att))


## 结束一场仗。result: attacker 进攻方赢 / defender 防守方赢 / white 平局 / bought 花钱求和 / invalid 打不下去了
func end_war(war: Dictionary, result: String, day: int, events: Array, price := 0) -> void:
	if not wars.has(war):
		return
	var att: Person = w.people.get(war.attacker)
	# 谈和可能发生在下次月结之前。
	if result != "invalid" and _county_claim_conflicts(war, att):
		result = "invalid"
	w.chronicle.conclude(int(war.id), result)
	wars.erase(war)
	_rebuild_rebels()
	var def: Person = w.people.get(war.defender)
	var ra := w.realm_of_person(att) if att != null else ""
	var rd := w.realm_of_person(def) if def != null else ""
	w.east.struggle.conflict(war,result,ra,rd)
	var years := War.TRUCE_YEARS + w.frontier.settlement(war, ra, rd, result, day)
	var gained := []
	if war.has("f"):
		if def != null:
			_end_revolt(war, att, def, result, day, events)
	elif att != null and def != null:
		match "baptism" if war.get("baptize", false) and result in ["attacker", "defender"] else result:
			"baptism":  # 不要地也不要钱, 要他受洗
				var winner := att if result == "attacker" else def
				winner.prestige += War.WIN_PRESTIGE if winner == att else War.DEFEND_PRESTIGE
				w.faith.baptize(winner, def if winner == att else att, day, events)
			"attacker":
				gained = _apply_win(war, att, def, day, events)
			"defender":
				_apply_loss(war, att, def, day)
			"white":
				if att != null and war.cb in ["claim", "de_jure", "conquest", "holy", "vassalize"]:
					w.strain(att, "give_up")
				if war.cb == "conquest":
					att.prestige -= War.WHITE_CONQUEST
			"bought":
				def.gold -= price
				att.gold += price
	if att != null and def != null and result in ["attacker", "defender"] and not war.has("f") and war.cb != "independence":
		var winner := att if result == "attacker" else def
		if war.get("hostage", false) or (winner.id != w.player and w.household.rng.randf() < Household.HOSTAGE_AI):
			w.household.take_hostage(winner, def if winner == att else att, day, events)
	w.steppe.succession.war_end(war,result,ra,rd,events)
	var truce := 0
	if ra != "" and rd != "" and ra != rd and not war.has("f"):
		truce = roundi(years * (1.0 - maxf(att.mod("truce_short"), def.mod("truce_short"))))
		set_truce(ra, rd, day + truce * GameDate.YEAR_DAYS)
	if war.has("f") or war.cb == "independence":
		# 造反的人抓了国王 (或者来帮国王的人), 打完就放
		for id in war.defenders:
			var p: Person = w.people.get(id)
			if p != null and p.prisoner_of != "" and war.attackers.has(p.prisoner_of):
				p.prisoner_of = ""
				p.dungeon = false
	for c in w.counties:
		if c.occupier != "" and not hostile(c.occupier, party(c)):
			c.occupier = ""
	for b in battles.values():
		if int(b.war) == -1:
			continue
		var A := _side(b.a)
		var B := _side(b.b)
		if not A.is_empty() and not B.is_empty() and not hostile(A[0].owner, B[0].owner):
			battles.erase(b.id)
			for a in A + B:
				a.battle = -1
	events.append({"type": "war_end", "war": war.duplicate(true), "result": result, "price": price, "gained": gained, "truce": truce, "day": day})


## 派系的内战、农民起义打完了 (照要求办、关人、民心在 Factions)
func _end_revolt(war: Dictionary, att: Person, def: Person, result: String, day: int, events: Array) -> void:
	if result == "attacker" and att != null:
		att.prestige += War.WIN_PRESTIGE
	elif result == "defender":
		def.prestige += War.DEFEND_PRESTIGE
	if war.cb == "landing":
		if result == "attacker" and att != null and att.alive and att.realm == "" and def.realm == war.f.realm and w.realms.has(def.realm) and w.ruler(def.realm) == def:
			w.crown_claimant(def.realm, att, att, day, events)
		return
	if war.cb == "peasants":
		if att != null:
			w.factions.uprising_over(war.f, def, att, result, day, events)
		return
	var f: Dictionary = war.f
	var fighters: Array = war.attackers.duplicate()
	if result != "attacker":
		for id in f.members:
			if not fighters.has(id):
				fighters.append(id)  # 中途被抓的也算
	f.members = fighters
	f.leader = war.attacker if war.attacker != "" else (fighters[0] if not fighters.is_empty() else "")
	w.factions.war_over(f, def, result, day, events)


## 派系送的最后通牒国王不答应: 参加的人一起打国王, 兵合成一支由带头的带
func start_revolt(f: Dictionary, k: Person, day: int, events: Array) -> void:
	var war := {"id": next_id, "cb": Factions.WAR_CB[f.kind], "attacker": f.leader, "defender": k.id, "attackers": f.members.duplicate(),
			"defenders": [k.id], "target": "", "targets": [w.realms[f.realm].capital], "claimant": f.claimant, "label": w.factions.label(f),
			"start": day, "battle": 0.0, "tick": 0.0, "months": 0, "f": f}
	next_id += 1
	wars.append(war)
	_rebuild_rebels()
	for id in f.members:
		k.remember(id, "造我的反", -40, day + 10 * GameDate.YEAR_DAYS, true)
	w.east.struggle.conflict(war,"start","",k.realm)
	events.append({"type": "war", "war": war.id, "attacker": f.leader, "defender": k.id, "cb": war.cb, "label": war.label, "day": day})
	_call_allies(war, -1, day, events)


## 农民起义: 带头的人没有领地, 带着一支不花钱的农民军
func start_uprising(f: Dictionary, k: Person, head: Person, men: int, day: int, events: Array) -> void:
	var incoming: bool = f.kind == "landing"
	var war := {"id": next_id, "cb": ("landing" if incoming else "peasants"), "attacker": head.id, "defender": k.id, "attackers": [head.id], "defenders": [k.id],
			"target": "", "targets": f.counties.duplicate(), "claimant": "", "label": (f.label if incoming else w.factions.label(f)),
			"start": day, "battle": 0.0, "tick": 0.0, "months": 0, "f": f}
	next_id += 1
	wars.append(war)
	_rebuild_rebels()
	var a := {"id": next_id, "owner": head.id, "commander": head.id, "levy": 0.0, "special": float(men), "full": 0.0, "loc": f.counties[0],
			"path": [], "leg": 0.0, "leg_days": 0.0, "sea": false, "gather": War.GATHER_DAYS, "retreat": 0, "landed": -100, "battle": -1}
	next_id += 1
	armies[a.id] = a
	events.append({"type": "war", "war": war.id, "attacker": head.id, "defender": k.id, "cb": war.cb, "label": war.label, "day": day})


## 进攻方赢了: 照宣战理由办。返回拿到的领地
func _apply_win(war: Dictionary, att: Person, def: Person, day: int, events: Array) -> Array:
	att.prestige += War.WIN_PRESTIGE
	def.remember(att.id, "打赢了我", -20, day + 10 * GameDate.YEAR_DAYS)
	var got := []
	match war.cb:
		"claim":
			var q: Person = w.people.get(war.claimant, att)
			if not q.alive:
				q = att
			q.claims.erase(war.target)
			q.weak_claims.erase(war.target)
			if war.target.begins_with("realm:"):
				var rid: String = war.target.substr(6)
				if w.realms.has(rid) and w.ruler(rid) == def:
					w.crown_claimant(rid, q, att, day, events)
					got = w.counties_of(w.realm_of_person(q)).map(func(c: Dictionary) -> String: return c.id)
			else:
				var c: Dictionary = w.by_id[war.target.substr(7)]
				if c.holder == w.realm_of_person(def) and att.realm != "" and w.realms.has(att.realm):
					w.transfer_county(c, att.realm, q, day, events)
					got.append(c.id)
		"de_jure", "conquest", "holy":
			for cid in war.targets:
				var c: Dictionary = w.by_id[cid]
				if c.holder == def.realm and att.realm != "" and w.realms.has(att.realm):
					w.transfer_county(c, att.realm, att, day, events)
					got.append(cid)
			if war.target.begins_with("duchy:") and att.realm != "" and w.realms.has(att.realm):
				var d: String = war.target.substr(6)
				if w.counties_in_duchy(d).all(func(c: Dictionary) -> bool: return c.holder == att.realm):
					for rid in w.realm_order:
						if rid != att.realm:
							w.realms[rid].titles.erase(d)
							w.realms[rid].get("elections", {}).erase("duchy:" + d)
					if not w.realms[att.realm].titles.has(d):
						w.realms[att.realm].titles.append(d)
		"vassalize":
			if def.realm != "" and att.realm != "" and w.realms.has(def.realm) and w.realms.has(att.realm):
				got = w.counties_of(def.realm).map(func(c: Dictionary) -> String: return c.id)
				w.subjugate(def, att, day, events)
		"rescue":
			for q in w.living.values():
				if q.prisoner_of == def.id and q.house == att.house:
					q.prisoner_of = ""
					q.dungeon = false
					q.remember(att.id, "把我救了出来", 30, day + 20 * GameDate.YEAR_DAYS)
		"independence":
			w.make_independent(att, day, events)
			got = w.lands_of(att).map(func(c: Dictionary) -> String: return c.id)
		"punitive":
			var pay := War.loser_pays(w.income(def).gold)
			def.gold -= pay
			att.gold += pay
			def.prestige -= War.DEFEND_PRESTIGE
	return got


func _apply_loss(war: Dictionary, att: Person, def: Person, day: int) -> void:
	def.prestige += War.DEFEND_PRESTIGE
	match war.cb:
		"claim":
			var q: Person = w.people.get(war.claimant, att)
			q.claims.erase(war.target)
			q.weak_claims.erase(war.target)
		"independence":
			att.prisoner_of = def.id
			att.dungeon = false
			att.crimes["造反"] = day + Feudal.CRIME_YEARS * GameDate.YEAR_DAYS
		_:
			var pay := War.loser_pays(w.income(att).gold)
			att.gold -= pay
			def.gold += pay


## 谈和的价钱: 防守方花钱求和要多少
func price_of(war: Dictionary) -> int:
	var def: Person = w.people[war.defender]
	return int(War.peace_price(w.income(def).gold, score(war).total) * (1.0 - def.mod("truce_talk")))


## 电脑 (进攻方) 收不收钱走人: 维京人 (征服) 好说话; 快赢了的不收
func takes_money(war: Dictionary) -> bool:
	if war.has("f"):
		return false  # 造反的不收钱
	var s: float = score(war).total
	if s >= 90.0:
		return false
	return war.cb in ["conquest", "punitive"] or s < 50.0


## 电脑收不收平局: 自己没占上风就收 (打了三个月以后)
func takes_white(war: Dictionary, ai_side: int) -> bool:
	var s: float = score(war).total * ai_side
	var other: Person = w.people.get(war.attacker if ai_side == -1 else war.defender)
	return int(war.months) >= 3 and s <= (30.0 if other != null and other.mod("truce_talk") != 0.0 else 10.0)  # 技能「好说话」


# ---- 每个月 ----

## 开局: 867 年 1 月就在打的仗 (史料里的仗那一条开着才有)
func monthly_history_only(day: int) -> void:
	_history_wars(day, [])


func monthly(day: int, events: Array) -> void:
	for a in armies.values():
		var payers: Array = a.get("pool", [a.owner])
		for id in payers:
			w.people[id].gold -= upkeep(a) / payers.size()  # 内战: 参加的人一起出钱
		if sieges.has(a.loc):
			_lose(a, soldiers(a) * War.ATTRITION_SIEGE)
	for p in w.living.values():
		if p.levy_ratio < 1.0 and army_of(p.id).is_empty():
			p.levy_ratio = minf(1.0, p.levy_ratio + War.LEVY_REFILL * (1.0 + Councils.ORGANIZE_REFILL * w.council.task_skill(p, "organize") + p.mod("refill") + w.land.total(p, "refill")))
	var organizers := {}
	for c in w.counties:
		if not sieges.has(c.id):
			var cap := max_garrison(c, organizers)
			c.garrison = minf(cap, c.garrison + cap * War.GARRISON_REFILL)
	for war in wars.duplicate():
		if wars.has(war):
			_war_month(war, day, events)
	for k in truces.keys():
		if int(truces[k]) <= day:
			truces.erase(k)
	_history_wars(day, events)
	_history_reinforcements(day, events)
	_ai_declare(day, events)
	_ai_prisoners(day)
	raids.monthly(day)


## 内战每月先看: 参加的人还在不在、还是不是他的封臣; 农民军打没了就输了。返回还打不打
func _revolt_month(war: Dictionary, day: int, events: Array) -> bool:
	var def: Person = w.people.get(war.defender)
	if def == null or not def.alive or def.realm != war.f.realm:
		end_war(war, "invalid", day, events)
		return false
	if war.cb in ["peasants", "landing"]:
		if army_of(war.attacker).is_empty():
			end_war(war, "defender", day, events)
			return false
		return true
	if war.cb == "f_claimant":
		var q: Person = w.people.get(war.claimant)
		if q == null or not q.alive or q.realm != "":
			end_war(war, "invalid", day, events)
			return false
	var before: float = score(war).total
	for id in war.attackers.duplicate():
		var v: Person = w.people[id]
		if not v.alive or v.realm != "" or w.liege_of(v) != def or (v.prisoner_of != "" and id != war.attacker):
			war.attackers.erase(id)
	if war.attackers.is_empty():
		war.attacker = ""
		end_war(war, "white" if before > 0.0 else "defender", day, events)  # 照三代: 国王占上风算他赢, 不然平局
		return false
	if not war.attackers.has(war.attacker):
		war.attacker = war.attackers[0]
	_rebuild_rebels()
	return true


## 电脑守住了: 有时不要钱, 要进攻的维京国王受洗 (输的是玩家就先问)
func _defended(war: Dictionary, att: Person, def: Person, day: int, events: Array) -> void:
	if not war.has("f") and w.faith.ai_wants_baptism(war, def, att):
		if att.id == w.player:
			events.append({"type": "baptism_ask", "war": war.id, "winner": def.id, "day": day})
			return
		war.baptize = true
	end_war(war, "defender", day, events)


func _war_month(war: Dictionary, day: int, events: Array) -> void:
	war.months = int(war.months) + 1
	if war.has("f") and not _revolt_month(war, day, events):
		return
	var att: Person = w.people.get(war.attacker)
	var def: Person = w.people.get(war.defender)
	if att == null or def == null or not att.alive or not def.alive or att == def or (war.cb not in ["peasants", "landing"] and not w.is_landed(att)) or not w.is_landed(def):
		end_war(war, "invalid", day, events)
		return
	if _county_claim_conflicts(war, att):
		end_war(war, "invalid", day, events)
		return
	if war.cb == "independence" and w.liege_of(att) == null and att.realm != "":
		end_war(war, "invalid", day, events)
		return
	var held := 0
	for cid in war.targets:
		if side(war, controller(w.by_id[cid])) == 1:
			held += 1
	if held == war.targets.size() and held > 0:
		war.tick = minf(100.0, war.tick + War.TARGET_TICK)
	elif held == 0 and int(war.months) > War.TARGET_GRACE:
		war.tick = maxf(-100.0, war.tick - War.TARGET_TICK)
	var s: float = score(war).total
	var att_ai := att.id != w.player
	var def_ai := def.id != w.player
	if s >= 100.0 and att_ai:
		end_war(war, "attacker", day, events)
	elif s <= -100.0 and def_ai:
		_defended(war, att, def, day, events)
	elif att_ai and def_ai:
		var r := w.rng.randf()
		if int(war.months) >= 24 and absf(s) < 25.0 and r < 1.0 / 6.0:
			end_war(war, "white", day, events)
		elif int(war.months) >= 60 and absf(s) < 60.0:
			end_war(war, "white", day, events)
		elif s >= 40.0 and r < 0.15 and def.gold >= price_of(war) and takes_money(war):
			end_war(war, "bought", day, events, price_of(war))
		elif s <= -60.0 and r < 0.2:
			_defended(war, att, def, day, events)
		elif s >= 60.0 and r < 0.2 and army_of(def.id).is_empty():
			end_war(war, "attacker", day, events)
	elif def_ai:
		# 玩家进攻: 快输光的电脑认输; 打不过的电脑出钱求和 (半年问一次)
		if s >= 100.0 and w.rng.randf() < 0.25:
			end_war(war, "attacker", day, events)
		elif s >= 50.0 and int(war.months) % 6 == 0 and def.gold >= price_of(war):
			events.append({"type": "peace_offer", "war": war.id, "price": price_of(war), "day": day})
	elif att_ai:
		if s <= -100.0 and w.rng.randf() < 0.25:
			end_war(war, "defender", day, events)


## 史料里的仗: 到了那年那月, 两个国家都还在、电脑那一方去宣战 (玩家是进攻方就不管; 开局设置「历史上的仗」能关)
func _history_wars(day: int, events: Array) -> void:
	if w.rules.wars == "off" or (day != w.start_day and w.rules.wars == "opening"):
		return
	var d := GameDate.from_day(day)
	for i in w.history_wars.size():
		if history_done.has(i):
			continue
		var hw: Dictionary = w.history_wars[i]
		if int(d[0]) < int(hw.year) or (int(d[0]) == int(hw.year) and int(d[1]) < int(hw.month)):
			continue
		history_done.append(i)
		if not w.realms.has(hw.attacker) or not w.realms.has(hw.defender):
			continue
		var att := w.ruler(hw.attacker)
		var def := w.ruler(hw.defender)
		if day > w.start_day and (att.id == w.player or w.frontier.partners(att.realm, def.realm) or truce_until(att.realm,def.realm)>day):
			continue
		if hostile(att.id, def.id) or not att.alive or not def.alive:
			continue
		var targets := []
		var t: String = hw.target
		if t.begins_with("duchy:"):
			targets = w.counties_of(hw.defender).filter(func(c: Dictionary) -> bool: return c.duchy == t.substr(6)).map(func(c: Dictionary) -> String: return c.id)
		elif w.by_id[t].holder == hw.defender:
			targets = [t]
		if targets.is_empty():
			continue
		var label := ""
		match hw.cb:
			"de_jure":
				label = "要回%s" % w.by_id[targets[0]].name
			"punitive":
				label = "教训%s" % w.realm_name(hw.defender)
			_:
				label = "抢%s" % ("、".join(targets.map(func(id: String) -> String: return w.by_id[id].name)))
		declare(att, {"cb": hw.cb, "target": t, "targets": targets, "claimant": "", "cost": 0.0, "label": label,
				"defender": def.id, "ok": true, "why": "", "truce": false, "hostage": false}, day, events, true)


## 史料里维京人的援兵 (871 年夏季大军来到雷丁): 到了那年那月, 这个国家还在, 就多一批不用养的兵 (军队征着就直接加进军队)
func _history_reinforcements(day: int, events: Array) -> void:
	var d := GameDate.from_day(day)
	for i in w.history_reinforcements.size():
		if reinforce_done.has(i):
			continue
		var hr: Dictionary = w.history_reinforcements[i]
		if int(d[0]) < int(hr.year) or (int(d[0]) == int(hr.year) and int(d[1]) < int(hr.month)):
			continue
		reinforce_done.append(i)
		if not w.realms.has(hr.realm):
			continue
		var k := w.ruler(hr.realm)
		var n := float(hr.special)
		var a := army_of(k.id)
		if not a.is_empty():
			a.special += n
		else:
			w.realms[hr.realm].special = int(w.realms[hr.realm].get("special", 0)) + int(n)
		events.append({"type": "reinforce", "realm": hr.realm, "ruler": k.id, "men": int(n), "where": hr.get("where", ""), "day": day})


## 电脑宣战: 平均四年想一次 (维京人一年半一次), 找个自己打得过 (加上盟友; 基督徒要强一半, 维京人差不多就敢) 又有理由的;
## 封臣对国王很不满又兵多就造反
func _ai_declare(day: int, events: Array) -> void:
	# 同一轮多个君主会反复评估同一个对手及其盟友。宣战后兵力可能改变。
	var strengths := {}
	for rid in w.realm_order.duplicate():
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		if k.id == w.player or not k.alive or k.prisoner_of != "" or not k.adult(day) or k.gold < 0.0 or is_at_war(k.id) or army_of(k.id).has("raid"):
			continue
		var norse := k.faith() == "norse"
		var chance := 1.0 / (18.0 if norse else 48.0)
		if k.has_trait("ambitious"):
			chance *= 1.5
		if k.has_trait("content"):
			chance *= 0.5
		if k.has_trait("craven"):
			chance *= 0.6
		if w.rng.randf() >= chance:
			continue
		var mine := _assess(k, strengths)
		var friends := w.allies(rid)
		var context := {}
		var best := {}
		var best_v := 0.0
		for other in w.realm_order:
			if other == rid or not w.realms.has(other) or friends.has(other) or truce_until(rid, other) > day:
				continue
			var d := w.ruler(other)
			var theirs := _assess(d, strengths)
			for ally in w.allies(other):
				if w.realms.has(ally):
					theirs += _assess(w.ruler(ally), strengths) * 0.5
			var ratio := mine / maxf(1.0, theirs)
			if w.steppe.s.crises.has(other):
				ratio *= 1.25
			var tie := w.dynasties.tie_level(k.house, d.house)
			if ratio < (1.0 if norse else 1.5):
				continue
			for o in cb_options(k, d, context):
				if not o.ok or o.truce or o.cb == "independence":
					continue
				var v: float = ratio * (1.0 + o.targets.size() * 0.2) / (1.0 + (o.cost + o.piety) / 100.0) * (1.5 if tie <= -2 else (0.5 if tie >= 2 else 1.0))
				if v > best_v:
					best_v = v
					best = o
		if not best.is_empty():
			declare(k, best, day, events)
			strengths.clear()
	for rid in w.realm_order.duplicate():
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		for v in w.vassals_of(k):
			if v.id == w.player or is_at_war(v.id) or v.prisoner_of != "" or not v.adult(day) or w.rng.randf() >= 1.0 / 24.0:
				continue
			if v.opinion_of(k).total > -30 or not w.factions.faction_of(v.id).is_empty():
				continue
			var inc := w.income(v)
			if inc.own_levy + inc.from_levy < 0.5 * _assess(k, strengths):
				continue
			for o in cb_options(v, k):
				if o.cb == "independence" and o.ok:
					declare(v, o, day, events)
					strengths.clear()
					break


func _assess(p: Person, strengths: Dictionary) -> float:
	if not strengths.has(p.id):
		strengths[p.id] = strength(p)
	return strengths[p.id]


## 打得过打不过: 能征的兵 (补到几成的) + 不用养的兵 (军队征着就看军队)
func strength(p: Person) -> float:
	var field := armies_of(p.id)
	if not field.is_empty():
		var total := 0.0
		for a in field:
			total += might(a)
		return total
	var lv := levy_of(p)
	return lv.levy + lv.special + w.troops.worth(p)


## 电脑关着的别国的人 (打仗抓的): 不打了以后, 每月有机会要赎金放人 (拿不出就过一阵白放)
func _ai_prisoners(day: int) -> void:
	for p in w.living.values():
		if p.prisoner_of == "" or not w.people.has(p.prisoner_of):
			continue
		var jailer: Person = w.people[p.prisoner_of]
		var home := w.home_realm(p)
		if jailer.id == w.player or home == w.realm_of_person(jailer) or hostile(jailer.id, p.id):
			continue
		if w.realms.has(home) and hostile(jailer.id, w.ruler(home).id):
			continue
		var r := w.rng.randf()
		if r < 1.0 / 12.0:
			if w.ransom(jailer, p, day).ok:
				continue
		if r < 1.0 / 36.0:
			w.release(jailer, p, day)


# ---- 电脑带兵 ----

func _ai_armies(day: int, events: Array) -> void:
	for war in wars:
		if day % 7 != 0 and day - int(war.start) >= 2:
			continue
		for pid in war.attackers + war.defenders:
			if pid != w.player and w.people.has(pid) and army_of(pid).is_empty():
				var p: Person = w.people[pid]
				# 电脑等兵补回一半再征 (不然十几个人的小军队一出来就被吃掉)
				if can_raise(p) == "" and (p.levy_ratio >= 0.5 or levy_of(p).special > 0.0):
					raise(p, day)
	for id in armies.keys():
		if not armies.has(id):
			continue
		var a: Dictionary = armies[id]
		if a.owner != w.player and not a.has("raid") and not is_at_war(a.owner) and raids.threat(a.owner).is_empty() and can_disband(a) == "":
			disband(a)
	if day % 3 != 0:
		return
	for id in armies.keys():
		if not armies.has(id):
			continue
		var a: Dictionary = armies[id]
		if a.owner == w.player or int(a.battle) != -1 or int(a.retreat) > 0 or int(a.gather) > 0:
			continue
		if a.has("raid"):
			continue
		if not is_at_war(a.owner):
			var foe := raids.threat(a.owner)
			if not foe.is_empty() and foe.loc != a.loc and (a.path.is_empty() or a.path[-1][0] != foe.loc):
				order_move(a, foe.loc)
			continue
		_ai_order(a)


## 一支电脑军队: 打得过的敌军就去打; 打不过的敌军靠近了就退回都城; 不然去围城 (要的地、都城优先, 近的优先)
func _ai_order(a: Dictionary) -> void:
	var me := might(a)
	var dist: Dictionary = _dijkstra(a.loc)[0]
	var chase := {}
	var chase_d := INF
	var threat := false
	var opponents := {}
	var targets := {}
	for war in wars:
		var team := side(war, a.owner)
		if team == 1:
			for cid in war.targets:
				targets[cid] = true
		if team != 0:
			for pid in (war.defenders if team == 1 else war.attackers):
				opponents[pid] = true
	for o in armies.values():
		if not opponents.has(o.owner) or int(o.retreat) > 0:
			continue
		var d: float = dist.get(o.loc, INF)
		if d > 25.0:
			continue
		var them := might(o)
		if them > me * 1.3 and d <= 8.0:
			threat = true
		elif them <= me * 1.05 and d <= 25.0 and d < chase_d:
			chase = o
			chase_d = d
	var owner: Person = w.people[a.owner]
	if threat and chase.is_empty():
		var home := rally_point(owner)
		if home != "" and home != a.loc and (a.path.is_empty() or a.path[a.path.size() - 1][0] != home):
			order_move(a, home)
		return
	if not chase.is_empty():
		var to: String = chase.loc
		if to != a.loc and (a.path.is_empty() or a.path[a.path.size() - 1][0] != to):
			order_move(a, to)
		return
	if sieges.has(a.loc) and a.path.is_empty():
		return
	if not a.path.is_empty():
		return
	var best := ""
	var best_v := INF
	var men := soldiers(a)
	for c in w.counties:
		if c.garrison >= men:
			continue
		var ctl := controller(c)
		if not opponents.has(ctl):
			continue
		var d: float = dist.get(c.id, INF)
		if d == INF:
			continue
		var v := d + (0.0 if targets.has(c.id) else 15.0)
		var lp: Person = w.people[ctl]
		if lp.realm != "" and w.realms.has(lp.realm) and w.realms[lp.realm].get("capital", "") == c.id:
			v -= 10.0
		if v < best_v:
			best_v = v
			best = c.id
	if best != "" and best != a.loc:
		order_move(a, best)


# ---- 有人死了 ----

## 一个人死了 (World.kill 叫的): 他在仗里的位置、他的军队、他占的地都归继承人; 没有继承人这场仗就打不下去了
func on_death(p: Person, heir: Person, day: int, events: Array) -> void:
	w.troops.on_death(p, heir)
	for war in wars.duplicate():
		if not wars.has(war):
			continue
		for key in ["attacker", "defender"]:
			var list: Array = war.attackers if key == "attacker" else war.defenders
			var i: int = list.find(p.id)
			if i < 0:
				continue
			var takes := heir != null and side(war, heir.id) == 0
			if takes:
				list[i] = heir.id
			else:
				list.remove_at(i)
			if war[key] == p.id:
				war[key] = heir.id if takes else ""
		if war.cb in War.REVOLTS and war.attacker == "" and not war.attackers.is_empty():
			war.attacker = war.attackers[0]  # 带头的死了没人接, 换一个带头
		if war.claimant == p.id and (war.claimant != war.attacker or war.cb == "f_claimant"):
			war.claimant = ""
		if war.attacker == "" or war.defender == "" or war.attacker == war.defender or (war.cb == "claim" and war.claimant == "" and war.target != "") \
				or (war.cb == "f_claimant" and war.claimant == ""):
			end_war(war, "invalid", day, events)
	var inherits := heir != null and army_of(heir.id).is_empty()
	for id in armies.keys():
		var a: Dictionary = armies[id]
		if a.commander == p.id:
			a.commander = ""
		if a.owner == p.id:
			if inherits:
				a.owner = heir.id
			else:
				_destroy(a)
	for c in w.counties:
		if c.occupier == p.id:
			c.occupier = heir.id if heir != null else ""
	_rebuild_rebels()


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"armies": armies.values(), "wars": wars, "battles": battles.values(), "sieges": sieges, "truces": truces, "raided": raids.recent,
			"next_id": next_id, "history_done": history_done, "reinforce_done": reinforce_done}


func from_save(d: Dictionary) -> void:
	armies = {}
	raids.recent = d.get("raided", {})
	for loc in raids.recent:
		for rid in raids.recent[loc]:
			raids.recent[loc][rid] = int(raids.recent[loc][rid])
	for a in d.get("armies", []):
		if a.has("raid"):
			for key in ["days", "need", "loot"]:
				a.raid[key] = int(a.raid[key])
		a.id = int(a.id)
		a.gather = int(a.gather)
		a.retreat = int(a.retreat)
		a.landed = int(a.landed)
		a.battle = int(a.battle)
		armies[a.id] = a
	wars = d.get("wars", [])
	for war in wars:
		war.id = int(war.id)
		war.start = int(war.start)
		war.months = int(war.months)
	battles = {}
	for b in d.get("battles", []):
		b.id = int(b.id)
		b.war = int(b.war)
		b.day = int(b.day)
		b.a_side = int(b.a_side)
		b.adv_a = int(b.adv_a)
		b.adv_b = int(b.adv_b)
		b.a = b.a.map(func(x: Variant) -> int: return int(x))
		b.b = b.b.map(func(x: Variant) -> int: return int(x))
		battles[b.id] = b
	sieges = d.get("sieges", {})
	for k in sieges:
		sieges[k].days = int(sieges[k].days)
		sieges[k].starve = int(sieges[k].starve)
		sieges[k].sick = int(sieges[k].sick)
	truces = {}
	for k in d.get("truces", {}):
		truces[k] = int(d.truces[k])
	next_id = int(d.get("next_id", 1))
	history_done = d.get("history_done", []).map(func(x: Variant) -> int: return int(x))
	reinforce_done = d.get("reinforce_done", []).map(func(x: Variant) -> int: return int(x))
	_rebuild_rebels()
