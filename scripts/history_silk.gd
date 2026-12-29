extends RefCounted
## 两地的通商约定记在当事人名下。城池是否遇袭只认该城的战报和现状。
const YEAR := GameDate.YEAR_DAYS
const TALKS := "rh_1219_shash"
const GATES := ["shash", "otrar"]


static func _battle(w: World, id: String) -> bool:
	for b in w.warfare.battles.values():
		if b.loc == id:
			return true
	return false


## 地图上的跨区通道并非公国间的调货线。旧图经怛罗斯，细图还可经白水城。
static func _pass(w: World, a: Dictionary, b: Dictionary) -> String:
	var left := w.warfare.party(a)
	var right := w.warfare.party(b)
	if w.warfare.hostile(left, right):
		return "两地领主正在交战，商使暂缓出发"
	for c in [a, b]:
		if c.occupier != "" or w.warfare.sieges.has(c.id) or _battle(w, c.id):
			return "%s正在交战或被占，商使无法通行" % c.name
		if w.warfare.party(c) != w.ruler(c.holder).id:
			return "%s的守军已不听从朝廷调遣" % c.name
		if w.ruler(c.holder).prisoner_of != "":
			return "%s的君主被俘，未能议定通行" % c.name
	for road in w.atlas.routes:
		if road[3]:
			continue
		var via: String = ""
		if road[0] == a.id and road[1] in b.neighbors:
			via = road[1]
		elif road[1] == b.id and road[0] in a.neighbors:
			via = road[0]
		if via == "" or not w.by_id.has(via):
			continue
		var mid: Dictionary = w.by_id[via]
		var guard := w.warfare.party(mid)
		if mid.occupier == "" and not w.warfare.sieges.has(via) and not _battle(w, via) and not w.warfare.hostile(guard, left) and not w.warfare.hostile(guard, right):
			return ""
	return "赭时至讹答剌的驿道不通"


static func _talks(w: World, day: int) -> Dictionary:
	if not w.by_id.has("otrar"):
		return {"active":false, "result":"本局没有通向讹答剌的驿道"}
	var a: Dictionary = w.by_id.shash
	var b: Dictionary = w.by_id.otrar
	if a.holder == b.holder:
		return {"active":false, "result":"赭时和讹答剌同属一国，无须另议过境"}
	var why := _pass(w, a, b)
	if why != "":
		return {"active":false, "result":why}
	var cargo := ""
	for order in w.merchants.s.shipments:
		if order.from in GATES and order.at in GATES and order.from != order.at:
			cargo = "%s商队正在途中" % Trade.GOODS[order.key].name
			break
	if cargo == "":
		for c in [a, b]:
			var goods: Dictionary = w.trade.markets[c.duchy].goods
			if not goods.values().any(func(g: Dictionary) -> bool: return g.make > 0.0):
				return {"active":false, "result":"%s所在的市集尚无货可议" % c.name}
		cargo = "两地市集都有货物，尚无直达商队在途"
	var home: Dictionary = b if w.player == w.ruler(b.holder).id else a
	var peer := w.ruler(a.holder if home.id == b.id else b.holder)
	var host := w.ruler(home.holder)
	if peer.rivals.has(host.id) or host.rivals.has(peer.id):
		return {"active":false, "result":"两位君主积怨未解，未能议定通行"}
	if w.warfare.truce_until(a.holder, b.holder) > day:
		cargo += "，双方仍在停战期"
	return {"active":true, "title":"锡尔河商使", "county":home.id, "who":peer.id, "host":host.id, "ruler_only":true,
			"result":cargo, "scene":"赭时与讹答剌之间的驿道可以通行。是否互派商使，共同照应沿途的商户？",
			"options":[{"key":"pass", "label":"互派商使", "tip":"花 4 金币，双方好感五年内各加 8。约定有效时，战后修缮可少花 4 金币。", "gold":4},
					{"key":"wait", "label":"维持现状", "tip":"暂不议约，往来的商队照常经营。", "gold":0}],
			"ai":"pass" if host.gold >= 12 and host.opinion_of(peer).total >= -20 else "wait"}


static func _partners(w: World, state: Dictionary, c: Dictionary) -> bool:
	if not state.has("partners") or not w.by_id.has("otrar") or not w.by_id.has("shash"):
		return false
	var a: Dictionary = w.by_id.shash
	var b: Dictionary = w.by_id.otrar
	if c.holder not in [a.holder, b.holder] or a.holder == b.holder:
		return false
	return state.partners == [w.ruler(a.holder).id, w.ruler(b.holder).id] and _pass(w, a, b) == ""


## 不从国家是否参战推断哪座城遭劫。战后只追溯上一年，旧档尚无战报时也能核对劫掠日期。
static func _news(w: World, c: Dictionary, day: int) -> String:
	if c.occupier != "":
		return c.name + "仍被占领"
	if w.warfare.sieges.has(c.id):
		return "%s已被围 %d 天" % [c.name, int(w.warfare.sieges[c.id].days)]
	if _battle(w, c.id):
		return c.name + "城外交战正酣"
	var trace: Dictionary = w.chronicle.traces.get(c.id, {})
	var at := int(trace.get("day", -1))
	if day - YEAR <= at and at <= day:
		var winner: Person = w.people.get(trace.get("winner", ""))
		var news: String = c.name + ("围城已结束" if trace.kind == "siege" else "战斗已结束")
		return news + ("，%s获胜" % winner.name if winner != null else "")
	var sack := int(c.scar_until) - Land.SCAR_YEARS * YEAR
	return c.name + "曾遭劫掠" if day - YEAR <= sack and sack <= day else ""


static func _action(w: World, c: Dictionary, day: int, state: Dictionary) -> Dictionary:
	if c.occupier != "" or _battle(w, c.id):
		return {}
	if w.warfare.sieges.has(c.id):
		if c.garrison >= w.warfare.max_garrison(c):
			return {}
		return {"key":"defend", "label":"补充守军", "tip":"花 6 金币，补充至多 80 名守军。", "gold":6}
	if int(c.scar_until) > day:
		var cost := 4 if _partners(w, state, c) else 8
		var tip := "商使协助，" if cost == 4 else ""
		return {"key":"repair", "label":"召集工匠修缮", "tip":tip + "花 %d 金币，劫掠后的恢复期缩短一年。" % cost, "gold":cost}
	return {}


static func evaluate(w: World, item: Dictionary, day: int, _events: Array, state: Dictionary) -> Dictionary:
	if item.id == TALKS:
		return _talks(w, day)
	var reports := []
	var target: Dictionary = {}
	var priority := -1
	for id in item.places:
		var c: Dictionary = w.by_id[id]
		var news := _news(w, c, day)
		if news == "":
			reports.append(c.name + "近一年未见战报")
			continue
		reports.append(news)
		var rank := 2 if w.player in [c.lord, w.ruler(c.holder).id] else 0
		if not _action(w, c, day, state).is_empty():
			rank += 1
		if rank > priority:
			target = c
			priority = rank
	var result := "。".join(reports)
	if state.has("last_city"):
		result = "%s先前有战报。%s" % [state.last_city, result]
	if target.is_empty():
		return {"active":false, "result":result}
	state.last_city = target.name
	var out := {"active":true, "result":result, "county":target.id, "title":target.name + "战报"}
	var action := _action(w, target, day, state)
	if not action.is_empty():
		out.scene = target.name + ("的守军尚有缺额。" if action.key == "defend" else "的工坊和街市还在恢复。")
		out.options = [action, {"key":"wait", "label":"暂缓调拨", "tip":"不额外动用府库。", "gold":0}]
		out.ai = action.key if w.ruler(target.holder).gold >= action.gold + 8 else "wait"
	return out


static func choose(w: World, entry: Dictionary, key: String, p: Person, day: int, _events: Array, state: Dictionary) -> String:
	var c: Dictionary = w.by_id[entry.county]
	if not p.alive or p.id not in [c.lord, w.ruler(c.holder).id]:
		return ""
	if key == "wait":
		return "暂不议约" if entry.id == TALKS else "暂缓调拨"
	if p.prisoner_of != "":
		return ""
	if entry.id == TALKS:
		if key != "pass" or p.id != entry.host or p.gold < 4 or state.has("partners"):
			return ""
		var now := _talks(w, day)
		if not now.active or now.who != entry.who or now.host != p.id:
			return ""
		var peer: Person = w.people[entry.who]
		p.gold -= 4
		peer.remember(p.id, "互派商使", 8, day + 5 * YEAR)
		p.remember(peer.id, "互派商使", 8, day + 5 * YEAR)
		state.partners = [w.ruler(w.by_id.shash.holder).id, w.ruler(w.by_id.otrar.holder).id]
		return "与%s互派商使，花费 4 金币" % peer.name
	var action := _action(w, c, day, state)
	if action.is_empty() or key != action.key or p.gold < action.gold or _news(w, c, day) == "":
		return ""
	if not entry.options.any(func(o: Dictionary) -> bool: return o.key == key and o.gold == action.gold):
		return ""
	p.gold -= action.gold
	if key == "defend":
		c.garrison = minf(w.warfare.max_garrison(c), c.garrison + 80.0)
		return "为%s补充守军，花费 6 金币" % c.name
	c.scar_until = maxi(day, int(c.scar_until) - YEAR)
	w.land.refresh(c)
	return "为%s修缮街市，花费 %d 金币" % [c.name, action.gold]
