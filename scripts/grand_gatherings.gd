class_name GrandGatherings
extends RefCounted
## 大巡游、比武大会和盛大婚礼。行程由 Activities 逐日推进，存档只含人物、地点和选择。
const YEAR := GameDate.YEAR_DAYS
const KINDS := ["progress", "tourney", "wedding"]
const MODES := ["笼络", "威慑", "征税"]
const GAMES := {"archery": "射箭", "foot": "步战", "board": "棋局", "joust": "马上长枪"}
const FEE := {"archery": 10, "foot": 15, "board": 10, "joust": 25}
const TITLES := ["白鹿骑士", "守桥骑士", "灰鹰骑士"]
const LEVELS := [100, 300, 600, 1000, 1500, 2100]
var w: World
var ac: Activities
var rng := RandomNumberGenerator.new()
var promises := {}    # 主办人 -> 订约的二人
var honours := {}     # 主君 -> 荣誉称号，换君时随领地交接
var records := {}     # 主办或参与的最近几场盛会


func _init(world: World) -> void:
	w = world
	ac = w.activities
	rng.seed = w.name_seed * 233 + 29


func to_save() -> Dictionary:
	return {"promises": promises, "honours": honours, "records": records, "rng": str(rng.state)}


func from_save(data: Dictionary) -> void:
	promises = data.get("promises", {})
	honours = data.get("honours", {})
	records = data.get("records", {})
	if data.has("rng"):
		rng.state = int(data.rng)
	for rows in records.values():
		for row in rows:
			row.day = int(row.day)
	for x in promises.values():
		x.due = int(x.due)
	for x in honours.values():
		x.glory = int(x.glory)
	for a in ac.list:
		if a.kind in KINDS:
			a.cursor = int(a.cursor)
			a.turn = int(a.turn)
			a.limit = int(a.limit)


static func fail(why: String) -> Dictionary:
	return {"ok": false, "text": why}


static func ok(text: String) -> Dictionary:
	return {"ok": true, "text": text}


func _record(id: String, title: String, lines: Array) -> void:
	if not records.has(id):
		records[id] = []
	records[id].push_front({"day": w.today, "title": title, "lines": lines.duplicate()})
	if records[id].size() > 6:
		records[id].pop_back()


func _tell(id: String, line: String, ev: Array) -> void:
	if id == w.player:
		ev.append({"type": "grand_news", "day": w.today, "text": line})


# ---- 许诺婚礼。普通婚约仍按原来的规则成亲 ----
func pledge(h: Person, p: Person, q: Person) -> void:
	var ready := maxi(w.today, maxi(p.birth_day, q.birth_day) + 16 * YEAR)
	promises[h.id] = {"one": p.id, "two": q.id, "due": ready + 3 * YEAR}
	w.bonds.pair(p, q, "promise", "约定举行盛大婚礼", w.today)


func valid_pair(x: Dictionary) -> bool:
	return w.living.has(x.one) and w.living.has(x.two) and w.people[x.one].betrothed == x.two and w.people[x.two].betrothed == x.one


func reserved(p: Person, q: Person) -> bool:
	for x in promises.values():
		if x.one in [p.id, q.id] and x.two in [p.id, q.id] and valid_pair(x):
			return true
	return false


func wed_names(x: Dictionary) -> String:
	return w.people[x.one].name + "和" + w.people[x.two].name


func simple(h: Person, ev: Array) -> Dictionary:
	if not promises.has(h.id) or ac.current(h).get("kind") == "wedding":
		return fail("眼下不能改办")
	var x: Dictionary = promises[h.id]
	if not valid_pair(x):
		return fail("原婚约已经失效")
	var p: Person = w.people[x.one]
	var q: Person = w.people[x.two]
	promises.erase(h.id)
	h.prestige -= 40
	w.bonds.pair(p, q, "promise", "婚礼改为从简", w.today)
	for person: Person in [p, q]:
		if person != h:
			person.remember(h.id, "婚礼失约", -15, w.today + 5 * YEAR, true)
	if Marriage.problem(w, p, q, w.today) == "":
		w.marry(p, q, w.today, ev, "", p.matrilineal if p.female else q.matrilineal)
		return ok("婚礼从简，两人已成婚")
	return ok("已改为普通婚约")


func check_promises(ev: Array) -> void:
	for id in promises.keys():
		var x: Dictionary = promises[id]
		if not valid_pair(x) or not w.living.has(id):
			promises.erase(id)
			continue
		if int(x.due) <= w.today and ac.current(w.people[id]).get("kind") != "wedding":
			simple(w.people[id], ev)
			_tell(id, "婚礼逾期，改办普通婚事，威望 -40", ev)


# ---- 骑士称号 ----
func rank(x: Dictionary) -> int:
	var n := 1
	while n < LEVELS.size() and int(x.glory) >= LEVELS[n]:
		n += 1
	return n


func bearer(q: Person) -> String:
	for id in honours:
		if honours[id].who == q.id:
			return id
	return ""


func candidates(h: Person) -> Array:
	return w.troops.knights_of(h).filter(func(q: Person) -> bool:
		return q.skill("prowess", w.today) >= 8 and bearer(q) == "" and ac.free_problem(q) == "")


func grant(h: Person, q: Person, title: String) -> Dictionary:
	if not h.alive or not h.adult(w.today) or not w.is_landed(h) or title not in TITLES:
		return fail("无法授予称号")
	if not candidates(h).has(q):
		return fail("须是在任且武力至少 8 的骑士")
	var x: Dictionary = honours.get(h.id, {})
	if x.is_empty():
		if h.prestige < 100:
			return fail("需要 100 威望")
		h.prestige -= 100
		x = {"name": title, "who": q.id, "glory": 100, "next": ""}
		honours[h.id] = x
	elif x.who == "":
		x.who = q.id
		x.next = ""
	else:
		x.next = q.id
		return ok("%s将接任%s" % [q.name, x.name])
	_welcome(h, q, x)
	return ok("%s获授%s" % [q.name, x.name])


func _welcome(h: Person, q: Person, x: Dictionary) -> void:
	q.remember(h.id, "授予骑士荣誉", 15, w.today + 30 * YEAR, true)
	w.bonds.pair(h, q, "accolade", q.name + "获授" + x.name, w.today)


func glory(q: Person, value: int) -> void:
	if honours.is_empty():
		return
	var id := bearer(q)
	if id == "" or not w.living.has(id):
		return
	var x: Dictionary = honours[id]
	var old := rank(x)
	x.glory = int(x.glory) + value
	if rank(x) > old:
		w.people[id].prestige += 25
		w.bonds.pair(w.people[id], q, "accolade", "%s升至 %d 级" % [x.name, rank(x)], w.today)


func _succeed(h: Person, x: Dictionary, ev: Array) -> void:
	var pool := candidates(h)
	var q: Person = w.living.get(x.next)
	if not pool.has(q):
		q = pool.front() if not pool.is_empty() else null
	x.next = ""
	if q != null:
		x.who = q.id
		_welcome(h, q, x)
		_tell(h.id, q.name + "接任" + x.name, ev)
	else:
		_tell(h.id, x.name + "之位暂时空缺", ev)


func on_death(p: Person, heir: Person, ev: Array) -> void:
	for id in promises.keys():
		var x: Dictionary = promises[id]
		if p.id in [x.one, x.two] or id == p.id:
			promises.erase(id)
			if p.id not in [x.one, x.two] and heir != null and not promises.has(heir.id):
				promises[heir.id] = x
				_tell(heir.id, "接手了筹办婚礼的承诺", ev)
			else:
				_tell(id, "婚约已终止，不再筹办婚礼", ev)
	if honours.has(p.id):
		var x: Dictionary = honours[p.id]
		honours.erase(p.id)
		if heir != null and not honours.has(heir.id):
			honours[heir.id] = x
			if x.who == heir.id:
				x.who = ""
				_succeed(heir, x, ev)
	for id in honours.keys():
		var x: Dictionary = honours[id]
		if x.next == p.id:
			x.next = ""
		if x.who == p.id and w.living.has(id):
			x.who = ""
			x.glory = maxi(100, roundi(int(x.glory) * 0.85))
			_succeed(w.people[id], x, ev)

# ---- 选择行程与审查资格 ----
func stops(h: Person) -> Array:
	var out := []
	for q in w.vassals_of(h):
		var loc := ac.home(q)
		if q.alive and q.adult(w.today) and q.prisoner_of == "" and w.by_id.has(loc) and w.by_id[loc].occupier == "":
			out.append(q.id)
	return out


func stages(h: Person, ids: Array) -> int:
	var loc := ac.home(h)
	var total := 0
	for id in ids + [h.id]:
		if not w.living.has(id):
			return -1
		var to := ac.home(w.people[id])
		if to == "" or (loc != to and ac._path(loc, to).is_empty()):
			return -1
		for leg in ac._path(loc, to):
			total += ceili(float(leg[1]) / ac.speed(h))
		loc = to
	return total + 5 * ids.size()


func joust_problem(h: Person, place: String) -> String:
	if not w.cultures.knows(h.culture, "horseshoe") or not w.cultures.knows(h.culture, "knights"):
		return "文化须掌握马掌和骑士"
	if not w.by_id.has(place) or w.by_id[place].terrain in ["mountain", "wetland"]:
		return "山地和湿地无法设置跑道"
	return ""


func venues(h: Person) -> Array:
	return w.lands_of(h).filter(func(c: Dictionary) -> bool: return c.occupier == "").map(func(c: Dictionary) -> String: return c.id)


func plan(h: Person, kind: String) -> Dictionary:
	var at := ac.home(h)
	var pool := venues(h)
	if not pool.has(at) and not pool.is_empty():
		at = pool.front()
	return {"kind": kind, "place": at, "mode": 0, "route": [], "games": ["archery"], "entry": h.id, "style": 0}


func price(h: Person, d: Dictionary) -> int:
	var cost := ac.cost(h, d.kind, d.place, int(d.style))
	match d.kind:
		"progress":
			cost += 5 * d.route.size()
		"tourney":
			for key in d.games:
				cost += int(FEE.get(key, 0))
	return cost


func available(h: Person, kind: String) -> String:
	if kind not in KINDS or not w.is_landed(h):
		return "需要领地"
	var why := ac.free_problem(h)
	if why != "":
		return why
	if kind != "wedding":
		var until := int(h.decision_used.get(kind, -10 * YEAR)) + 10 * YEAR
		if w.today < until:
			return "%s后可再办" % GameDate.text(until)
	if kind == "progress":
		if ac.rank_of(h) < 1 or h.realm == "":
			return "须是公爵或更高爵位的独立领主"
		if stops(h).size() < 3:
			return "须有三位可拜访的成年封臣"
	elif kind == "wedding":
		var x: Dictionary = promises.get(h.id, {})
		if x.is_empty() or not valid_pair(x):
			return "先在说亲时勾选盛大婚礼"
		var p: Person = w.people[x.one]
		var q: Person = w.people[x.two]
		why = Marriage.problem(w, p, q, w.today)
		if why != "":
			return why
		for who: Person in [p, q]:
			if who != h and ac.free_problem(who) != "":
				return who.name + "现在无法赴会"
	return ""


func check(h: Person, d: Dictionary) -> String:
	var why := available(h, d.kind)
	if why != "":
		return why
	if int(d.style) < 0 or int(d.style) > 2:
		return "排场不合适"
	if d.kind == "progress":
		if d.route.size() < 3 or d.route.size() > 5:
			return "选三至五位封臣"
		if d.mode < 0 or d.mode >= MODES.size() or (d.mode == 2 and w.government(h) == "tribal"):
			return "部落不能征税巡游"
		var choices := stops(h)
		for id in d.route:
			if not choices.has(id) or d.route.count(id) != 1:
				return "要拜访不同的在任封臣"
		if stages(h, d.route) < 0:
			return "路线不通"
	else:
		if not venues(h).has(d.place) or not _can_travel(h, d.place):
			return "请选择可前往的直辖领地"
		if d.kind == "tourney":
			if d.games.is_empty():
				return "至少选一个项目"
			for game in d.games:
				if not GAMES.has(game) or d.games.count(game) != 1:
					return "比赛项目重复或无效"
				if game == "joust" and joust_problem(h, d.place) != "":
					return joust_problem(h, d.place)
			if d.entry != "" and d.entry != h.id:
				var q: Person = w.living.get(d.entry)
				if q == null or not w.troops.is_knight(h, q) or ac.free_problem(q) != "" or not _can_travel(q, d.place):
					return "这位骑士无法到场"
		else:
			var x: Dictionary = promises[h.id]
			for id in [x.one, x.two]:
				if ac.home(w.people[id]) != "" and not _can_travel(w.people[id], d.place):
					return "新人无法到达婚礼地点"
	if h.gold < price(h, d):
		return "金币不足，还差 %d" % ceili(price(h, d) - h.gold)
	return ""


func _can_travel(q: Person, place: String) -> bool:
	var from := ac.home(q)
	return from != "" and (from == place or not ac._path(from, place).is_empty())


func _guests(h: Person, d: Dictionary) -> Array:
	var out := []
	if d.kind == "progress":
		return out
	if d.kind == "wedding":
		var x: Dictionary = promises[h.id]
		for id in [x.one, x.two]:
			if id != h.id:
				out.append(id)
	elif d.entry != "" and d.entry != h.id:
		out.append(d.entry)
	var limit: int = Activities.STYLES[d.kind][d.style][4]
	var knights := w.troops.knights_of(h)
	for q: Person in knights + ac.invitees(h, d.kind) + w.household.at_court(h):
		if out.size() >= limit:
			break
		if q == h or q.id == w.player or out.has(q.id) or ac.free_problem(q) != "" or not _can_travel(q, d.place):
			continue
		var wish := ac.willing(h, q, d.kind, d.place)
		if wish.why == "" and (wish.total >= 0 or knights.has(q)):
			out.append(q.id)
	return out


func open(h: Person, draft: Dictionary, ev: Array) -> Dictionary:
	var d := draft.duplicate(true)
	var why := check(h, d)
	if why != "":
		return fail(why)
	var guest_ids := _guests(h, d)
	if d.kind == "tourney" and guest_ids.size() + int(d.entry == h.id) < 2:
		return fail("参赛者不足两人")
	var cost := price(h, d)
	var day := w.today
	var at: String = ac.home(w.people[d.route[0]]) if d.kind == "progress" else d.place
	var a := {"id": ac.next_id, "host": h.id, "kind": d.kind, "plan": d, "place": at, "site": "", "style": d.style,
		"start": day, "begin": 0, "end": 0, "next": 0, "phase": "coming", "host_here": false,
		"intent": "relax", "target": "", "guests": [], "lines": [], "cursor": 0, "turn": 0,
		"limit": day + Activities.WAIT, "prompt": "", "visitor": "", "viewer": false, "played": []}
	ac.next_id += 1
	h.gold -= cost
	h.decision_used[d.kind] = day
	ac.list.append(a)
	ac._set_out(h, a, [])
	for id in guest_ids:
		var q: Person = w.people[id]
		if ac.home(q) != "":
			a.limit = maxi(a.limit, day + ceili(ac.trip_days(q, at)) + 20)
		ac.join(q, a)
	ev.append({"type": "act_new", "act": a.id, "host": h.id, "kind": d.kind, "site": "", "asked": guest_ids.size(), "coming": guest_ids.size(), "day": day})
	var result := ok("%s已安排，花费 %d 金币" % [Activities.KINDS[d.kind].name, cost])
	result.act = a.id
	return result


func can_visit(q: Person, a: Dictionary) -> bool:
	return a.get("kind") == "tourney" and a.phase == "coming" and a.host != q.id and a.visitor == "" and ac.free_problem(q) == "" and _can_travel(q, a.place) and ac.trip_days(q, a.place) <= 35 and not w.warfare.hostile(q.id, a.host)


func visit(q: Person, id: int, watch: bool) -> Dictionary:
	var a := ac.by_id(id)
	if not can_visit(q, a):
		return fail("已经赶不上了")
	a.visitor = q.id
	a.viewer = watch
	a.limit = maxi(a.limit, w.today + ceili(ac.trip_days(q, a.place)) + 15)
	ac.join(q, a)
	return ok("出发前往" + ac.place_name(a))

# ---- 逐日推进。轮到玩家时把问题本身存在活动里，读档后重建选项 ----
func _present(a: Dictionary, id: String) -> bool:
	return id == a.host and a.host_here or Activities._guest(a, id).get("here", false)


func _stop_ok(a: Dictionary) -> bool:
	var v: Person = w.living.get(a.plan.route[a.cursor])
	return v != null and v.prisoner_of == "" and w.liege_of(v) == w.people[a.host] and ac.home(v) == a.place and w.by_id[a.place].occupier == ""


func _pair_arrived(a: Dictionary, x: Dictionary) -> bool:
	return valid_pair(x) and _present(a, x.one) and _present(a, x.two) and Marriage.problem(w, w.people[x.one], w.people[x.two], w.today) == ""


func step(a: Dictionary, day: int, ev: Array) -> void:
	var h: Person = w.people[a.host]
	if not w.is_landed(h) or w.warfare.is_at_war(h.id) or h.prisoner_of != "":
		ac.cancel(a, "主人无法继续主持", day, ev)
		return
	if a.kind == "progress":
		if not _stop_ok(a):
			ac.cancel(a, "下一站已经易主或无法接待", day, ev)
			return
	elif not venues(h).has(a.place):
		ac.cancel(a, "会场已失守", day, ev)
		return
	var pair: Dictionary = promises.get(h.id, {})
	if a.kind == "wedding" and (pair.is_empty() or not valid_pair(pair)):
		ac.cancel(a, "婚约已经解除", day, ev)
		return
	if a.phase == "coming":
		if not a.host_here:
			return
		var late: Array = a.guests.filter(func(g: Dictionary) -> bool: return not g.here)
		if day < int(a.limit) and (not late.is_empty() or (a.kind == "tourney" and day < int(a.start) + 21)):
			return
		for g in late:
			a.guests.erase(g)
			ac.go_home(w.people[g.id])
		a.phase = "on"
		a.begin = day
		a.next = day + (5 if a.kind == "progress" else 7)
		a.end = day + (a.plan.games.size() * 7 if a.kind == "tourney" else (5 if a.kind == "progress" else 7))
		if ac.members(a).has(w.player):
			_tell(w.player, ac.place_name(a) + "的" + Activities.KINDS[a.kind].name + "开始了", ev)
	if a.kind == "wedding" and not _pair_arrived(a, pair):
		ac.cancel(a, "新人未能到齐或已无法成婚", day, ev)
		return
	if a.prompt != "" and a.prompt != w.player:
		a.prompt = ""
	if day < int(a.next) or a.prompt != "":
		return
	var pid: String = a.visitor if a.visitor == w.player and a.visitor != "" and _present(a, a.visitor) else h.id
	if pid == w.player and (a.kind != "tourney" or _entrant(a, pid) != ""):
		a.prompt = pid
		a.turn += 1
		ev.append({"type": "grand_choice", "id": a.id, "day": day})
		return
	_resolve(a, 0, ev)


func _entrant(a: Dictionary, pid: String) -> String:
	var who: String = a.plan.entry if pid == a.host else ("" if a.viewer else pid)
	if who == "" or not _present(a, who) or not w.living.has(who):
		return ""
	var q: Person = w.people[who]
	return "" if q.has_trait("severely_injured") or q.has_trait("brutally_mauled") else who


func _tip(_ctx: Dictionary, text: String) -> String:
	return text


func _option(label: String, tip: String, n: int, gold := 0) -> Dictionary:
	return {"label": label, "tip": _tip.bind(tip), "do": _reply.bind(n), "gold": gold}


func story(a: Dictionary) -> Dictionary:
	if a.is_empty() or w.player == "" or a.get("prompt", "") != w.player or not w.living.has(w.player):
		return {}
	var h: Person = w.people[a.host]
	var title := ""
	var text := ""
	var face := ""
	var choices := []
	match a.kind:
		"progress":
			face = a.plan.route[a.cursor]
			var q: Person = w.people[face]
			title = "第 %d 站    %s" % [int(a.cursor) + 1, ac.place_name(a)]
			var scenes := [
				"%s在门前迎接你的随从。乡民已备齐面包和熏鱼，管事却说，接待王室要动用村里过冬的粮食。",
				"%s把你请到渡口。载着行李的马车已经排到了山坡上，摆渡人捏着帽子，等着有人答应支付船钱。",
				"大雨冲坏了驿舍的屋顶。%s愿意腾出自己的厅堂，随行的工匠却说，只要有木料，他们今天就能修好。",
				"%s设下长桌款待宾客。附近村庄的长者也来了，想请你当面裁断一桩拖了三年的土地纠纷。",
				"天色将晚，%s带来一批换乘的马。马厩已经住满，管事来请示该如何安顿余下的随从。"]
			text = scenes[a.cursor] % q.name
			var action: String = ["与主人同席，听他陈情", "召集扈从，要求重宣效忠", "查阅账册，收取贡金"][a.plan.mode]
			var info: String = ["封臣好感 +20，威望 +15", "恐惧 +8，封臣好感 -10，有机会使他退出派系", "从封臣处收取至多 25 金币，好感 -15"][a.plan.mode]
			choices = [_option(action, info, 0), _option("分担接待开销（5 金币）", "交给封臣 5 金币，好感 +25，当地民心提高", 1, 5),
				_option("让随从先行，轻装赶路", "不收取钱粮，压力 -10", 2)]
		"tourney":
			face = _entrant(a, w.player)
			var game: String = a.plan.games[a.cursor]
			title = "第 %d 场    %s" % [int(a.cursor) + 1, GAMES[game]]
			var label: String = {"archery": "风吹动了远处的旗边，弓手们都在等一个好时机。", "foot": "木盾已经分发完毕，对手正试探着向前迈步。", "board": "对手把一枚棋子送到阵前。是诱饵，还是疏忽？", "joust": "马蹄刨着沙地，侍从把长枪递到了栏边。"}[game]
			var who: String = w.people[face].name if face != "" else "骑士"
			text = "%s\n\n%s%s。%s" % [label, who, "代表你上场" if face != w.player else "准备上场", rules(game)]
			var moves: Array = {"archery": ["看准旗边，等风平息", "抢在风向改变前放箭", "瞄向靶心下沿，稳住呼吸"],
				"board": ["按原有布局推进", "弃子争先，直取中路", "护住后排，等对方露出破绽"],
				"foot": ["举盾试探，寻找空隙", "绕开木盾，抢攻侧面", "守住盾墙，不追击"],
				"joust": ["稳住长枪，直取盾面", "催马加速，瞄准盔饰", "护好身体，留力收枪"]}[game]
			var risky := game in ["foot","joust"]
			choices = [_option(moves[0], "按本领正常发挥，临场得分 0 至 12", 0),
				_option(moves[1], "临场得分 -8 至 22" + ("，受伤几率加倍" if risky else ""), 1),
				_option(moves[2], "临场得分 2 至 7" + ("，不会受伤" if risky else ""), 2)]
		"wedding":
			var x: Dictionary = promises[h.id]
			face = x.two if x.one == h.id else x.one
			title = "两家的誓言"
			text = "%s在%s并肩而立。两家人都已落座，礼官请你决定如何见证这场婚礼。" % [wed_names(x), ac.place_name(a)]
			choices = [_option("请两家的长辈见证誓言", "成婚，主办人额外获得 30 威望", 0),
				_option("送给新人一份家礼（20 金币）", "成婚，双方各得 10 金币，彼此好感增加", 1, 20),
				_option("把前排让给远道而来的宾客", "成婚，来宾对主办人的好感再加 15", 2)]
	return {"id": "grand_" + a.kind, "title": title, "text": text, "face": face, "history": "", "options": choices,
		"ctx": {"w": w, "me": w.people[w.player], "day": w.today, "activity": a.id, "turn": a.turn, "events": []}}


func _reply(ctx: Dictionary, n: int) -> String:
	var a := ac.by_id(int(ctx.activity))
	if a.is_empty() or a.prompt == "" or a.prompt != w.player or ctx.me.id != w.player or a.turn != ctx.turn:
		return "事情已经过去了"
	var cost := 5 if a.kind == "progress" else (20 if a.kind == "wedding" else 0)
	if n == 1 and cost > 0 and ctx.me.gold < cost:
		return "金币不足"
	a.prompt = ""
	return _resolve(a, n, ctx.events)


func _resolve(a: Dictionary, choice: int, ev: Array) -> String:
	match a.kind:
		"progress": return _visit_stop(a, choice, ev)
		"tourney": return _contest(a, choice, ev)
		"wedding": return _wedding(a, choice, ev)
	return ""


func _visit_stop(a: Dictionary, choice: int, ev: Array) -> String:
	var h: Person = w.people[a.host]
	if not _stop_ok(a):
		ac.cancel(a, "当地已无法接待", w.today, ev)
		return "巡游提前结束"
	var q: Person = w.people[a.plan.route[a.cursor]]
	var line := ""
	var opinion := 0
	if choice == 1:
		h.gold -= 5
		q.gold += 5
		opinion = 25
		var county: Dictionary = w.by_id[a.place]
		county.mood = minf(100, county.mood + 5)
		line = "分担开销，民心 +5"
	elif choice == 2:
		h.add_stress(-10)
		line = "轻装赶路，压力 -10"
	else:
		match int(a.plan.mode):
			0:
				opinion = 20
				h.prestige += 15
				line = "同席陈情，威望 +15"
			1:
				opinion = -10
				h.dread = minf(100, h.dread + 8)
				line = "重宣效忠，恐惧 +8"
				if not w.factions.faction_of(q.id).is_empty() and h.dread + h.skill("martial", w.today) >= q.skill("martial", w.today) and w.factions.leave(q).ok:
					line += "，退出派系"
			2:
				var due := mini(25, maxi(0, int(q.gold)))
				h.gold += due
				q.gold -= due
				opinion = -15
				line = "收取 %d 金币" % due
	if opinion != 0:
		q.remember(h.id, "巡游接待", opinion, w.today + 5 * YEAR, true)
	w.bonds.pair(h, q, "progress", "巡游" + ac.place_name(a) + "，" + line, w.today)
	a.lines.append(ac.place_name(a) + "    " + line)
	a.cursor += 1
	if a.cursor >= a.plan.route.size():
		_finish(a, ev)
		return line
	var v: Person = w.living.get(a.plan.route[a.cursor])
	var next := ac.home(v) if v != null else ""
	var j := h.journey
	if next == "" or (j.at != next and ac._path(j.at, next).is_empty()):
		ac.cancel(a, "下一站已无法到达", w.today, ev)
		return line
	a.place = next
	a.phase = "coming"
	a.host_here = false
	j.to = next
	j.path = ac._path(j.at, next)
	j.leg = 0.0
	j.away = true
	if j.path.is_empty():
		ac._arrive(h, a)
	return line

# ---- 赛程与赛果 ----
static func rules(game: String) -> String:
	return {"archery": "看武力与军事，没有受伤风险。", "foot": "主要看武力，可能受伤。", "board": "看学识与谋略，没有受伤风险。", "joust": "看武力与军事，受伤风险最高。"}[game]


func ability(p: Person, game: String) -> int:
	var power := p.skill("prowess", w.today)
	var war := p.skill("martial", w.today)
	match game:
		"board": return p.skill("learning", w.today) + p.skill("intrigue", w.today)
		"foot": return 2 * power
		"joust": return power + war + mini(6, int(p.feats.get("won_joust", 0)))
	return power + war


func _contest(a: Dictionary, choice: int, ev: Array) -> String:
	var h: Person = w.people[a.host]
	var game: String = a.plan.games[a.cursor]
	var standings := []
	var injuries := []
	var entrant := _entrant(a, w.player) if w.player != "" and ac.members(a).has(w.player) else ""
	for q: Person in ac.here(a):
		if (q == h and a.plan.entry != h.id) or (q.id == a.visitor and a.viewer):
			continue
		if q.has_trait("severely_injured") or q.has_trait("brutally_mauled") or q.prisoner_of != "":
			continue
		var tactic := choice if q.id == entrant else (1 if q.has_trait("brave") else 0)
		var roll := rng.randi_range([0, -8, 2][tactic], [12, 22, 7][tactic])
		standings.append({"id": q.id, "score": ability(q, game) + roll, "tie": rng.randf()})
		if game in ["foot", "joust"] and tactic != 2 and rng.randf() < (0.06 if game == "foot" else 0.12) * (2 if tactic == 1 else 1):
			injuries.append(q)
	if standings.size() < 2:
		ac.cancel(a, "到场的比武者不足两人", w.today, ev)
		return "比武提前结束"
	standings.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.score > y.score if x.score != y.score else x.tie > y.tie)
	var winner: Person = w.people[standings[0].id]
	var line: String = GAMES[game] + "    " + winner.name + "夺魁"
	var score := []
	for i in standings.size():
		var q: Person = w.people[standings[i].id]
		glory(q, 110 if i == 0 else 25)
		if i < 3:
			q.prestige += [50, 25, 10][i]
			w.bonds.note(q, h if q != h else w.people[standings[1].id], "tourney", "%s第 %d 名" % [GAMES[game], i + 1], w.today)
			score.append("%s %d" % [q.name, standings[i].score])
		if q.id == entrant:
			line += "    己方第 %d 名" % (i + 1)
	winner.feats["won_" + game] = int(winner.feats.get("won_" + game, 0)) + 1
	var prize := "arm" if game in ["foot", "joust"] else "pin"
	var owner := h if winner.id == a.plan.entry else winner
	if owner != winner:
		h.prestige += 25
		w.bonds.pair(h, winner, "champion", "代表主君赢得" + GAMES[game], w.today)
	w.hall.tournament_prize(owner, winner, prize, int(a.style) + 1)
	if not injuries.is_empty():
		line += "    %d 人受伤" % injuries.size()
	a.lines.append(line)
	a.played.append({"game": game, "podium": score, "winner": winner.id, "prize": prize, "hurt": injuries.map(func(p: Person) -> String: return p.id)})
	for q: Person in injuries:
		w.wound(q, w.today, ev, "比武负伤")
	if not ac.list.has(a):
		return line
	a.cursor += 1
	if a.cursor >= a.plan.games.size():
		_finish(a, ev)
	else:
		a.next = w.today + 7
		if a.host != w.player and a.visitor != w.player:
			return line
		if entrant == "":
			_tell(w.player, line, ev)
	return line


func _wedding(a: Dictionary, choice: int, ev: Array) -> String:
	var h: Person = w.people[a.host]
	var x: Dictionary = promises.get(h.id, {})
	if x.is_empty() or not _pair_arrived(a, x):
		ac.cancel(a, "新人已无法成婚", w.today, ev)
		return "未能举行婚礼"
	var p: Person = w.people[x.one]
	var q: Person = w.people[x.two]
	promises.erase(h.id)
	w.marry(p, q, w.today, ev, "盛大婚礼", p.matrilineal if p.female else q.matrilineal)
	if choice == 0:
		h.prestige += 30
	elif choice == 1:
		h.gold -= 20
		p.gold += 10
		q.gold += 10
	for who: Person in [p, q]:
		who.remember(q.id if who == p else p.id, "盛大婚礼", 30 if choice == 1 else 15, w.today + 10 * YEAR, true)
		who.prestige += 20
	w.bonds.pair(p, q, "celebration", "在" + ac.place_name(a) + "举行盛大婚礼", w.today)
	a.lines.append(wed_names(x) + "喜结连理")
	a.lines.append(["长辈见证，额外威望 +30", "两位新人各收到 10 金币", "远客列席，好感额外 +15"][choice])
	a.bonus = 15 if choice == 2 else 0
	_finish(a, ev)
	return "婚礼圆满举行"


func _finish(a: Dictionary, ev: Array) -> void:
	ac.list.erase(a)
	var h: Person = w.people[a.host]
	var style: Array = Activities.STYLES[a.kind][a.style]
	h.prestige += int(style[3])
	h.add_stress(-10)
	var title: String = Activities.KINDS[a.kind].name
	a.lines.append("主办威望 +%d，压力 -10" % style[3])
	for q: Person in ac.here(a):
		if q != h:
			q.remember(h.id, title, int(style[2]) + int(a.get("bonus", 0)), w.today + 5 * YEAR, true)
			if a.kind == "wedding":
				glory(q, 35)
	for id in ac.members(a):
		if w.people[id].journey.get("act") == a.id:
			ac.go_home(w.people[id])
	_record(h.id, title, a.lines)
	if a.kind == "tourney":
		records[h.id][0].played = a.played.duplicate(true)
		if a.visitor != "" and _present(a, a.visitor):
			_record(a.visitor, title, a.lines)
			records[a.visitor][0].played = a.played.duplicate(true)
	if ac.members(a).has(w.player):
		ev.append({"type": "act_end", "host": h.id, "kind": a.kind, "place": ac.place_name(a), "lines": a.lines, "day": w.today})


## 富裕的独立领主轮流筹办。游戏内只通报可以参加的比武，不替玩家报名。
func monthly(day: int, ev: Array) -> void:
	if Activities.off:
		return
	var date := GameDate.from_day(day)
	var month := int(date[0]) * 12 + int(date[1])
	for rid in w.realm_order:
		if not w.realms.has(rid) or posmod(rid.hash() + month, 144) != 0:
			continue
		var h := w.ruler(rid)
		if h.id == w.player or h.gold < 125 or ac.free_problem(h) != "":
			continue
		var tour := posmod(month / 144 + rid.hash(), 2) == 0 and available(h, "progress") == ""
		var d := plan(h, "progress" if tour else "tourney")
		if tour:
			d.route = stops(h).slice(0, 3)
			if d.route.has(w.player):
				continue
			d.mode = 0 if w.government(h) == "tribal" else rng.randi_range(0, 2)
		else:
			d.games = ["archery", "board"]
			if joust_problem(h, d.place) == "":
				d.games.append("joust")
		var result := open(h, d, ev)
		if result.ok and not tour and w.living.has(w.player) and can_visit(w.people[w.player], ac.by_id(result.act)):
			_tell(w.player, "%s将办比武大会，可在活动中报名" % h.name, ev)
