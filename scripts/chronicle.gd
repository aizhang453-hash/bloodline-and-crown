extends RefCounted
## 定年事件。年表只读，存档只保存已经发生的条目和当局结果。
## 没有确切月日的记事在相应年、月的第一天结算，界面只显示资料所给的精度。
const END := 1454 * GameDate.YEAR_DAYS - 1
const FILE := "res://data/chronicle.json"
const QUIET := ["abbey", "school", "trade", "fort", "settlement", "opening"]
const HOSTS := {"cnut": 1700, "hardrada": 1500, "norman": 2100}
# 一条记事下几个地方各自受影响。繁荣、掌控、民心、领主威望。
const EFFECTS := {
	"opening": [0, 0, 0, 0], "settlement": [0, 0, 0, 0],
	"siege": [-2, -5, -4, 0], "march": [-1, -4, -3, 0], "landing": [-1, -6, -5, 0],
	"levy": [-1, 2, -5, 5], "revolt": [-2, -9, -15, -12], "tribute": [-1, -2, -7, -8],
	"succession": [0, -6, -4, -10], "crown": [0, 3, -2, 15],
	"charter": [1, 4, 2, 0], "council": [0, 2, 5, 5], "pact": [1, 0, 4, 6],
	"abbey": [1, 0, 2, 0], "school": [1, 0, 1, 4], "fort": [0, 5, -1, 0], "trade": [3, 0, 2, 0],
	"famine": [-5, -3, -12, 0], "plague": [-9, -5, -10, 0],
}
# 选择的代价由故事系统检查，具体数值在 respond 中执行。
const CHOICES := {
	"relief": ["开仓赈济", "派人维持秩序", "救济", "严守"],
	"arms": ["增援守军", "疏散村民", "增援", "疏散"],
	"crown": ["召开宣誓大会", "暂缓表态", "宣誓", "观望"],
	"law": ["请各地代表共议", "重申领主的权利", "共议", "集权"],
	"treaty": ["送礼缔结盟誓", "只允商队通行", "结盟", "通商"],
	"levy": ["由府库出钱", "向领地征集", "出资", "征集"],
	"revolt": ["让步减征", "集结亲兵", "减征", "镇压"],
}
static var data: Dictionary = {}
static var by_id := {}
static var timeline: Array = []
var entries: Array = []
var cursor := 0


func _init() -> void:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		var regional: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regional_history.json"))
		data.sources.merge(regional.sources)
		data.people.merge(regional.people)
		timeline = data.events + regional.events
		# 旧表同日事件依原顺序执行，再处理新增地区。
		for item in timeline:
			item.order = by_id.size()
			var d: Array = item.date
			item.at = GameDate.to_day(int(d[0]), int(d[1]) if d.size() > 1 else 1, int(d[2]) if d.size() > 2 else 1)
			by_id[item.id] = item
		timeline.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at if a.at != b.at else a.order < b.order)


static func date_text(item: Dictionary) -> String:
	var date: Array = item.date
	var text := "%d 年" % int(date[0])
	if date.size() > 1:
		text += " %d 月" % int(date[1])
	if date.size() > 2:
		text += " %d 日" % int(date[2])
	return ("约 " if item.get("approximate", false) else "") + text


func restore(saved: Array, day: int) -> void:
	entries = saved.filter(func(e: Dictionary) -> bool: return by_id.has(e.id))
	cursor = 0
	while cursor < timeline.size() and timeline[cursor].at <= day:
		cursor += 1


## 各地进度取决于当天实际掌权者。旧档、调试跳年和同日重复调用都不会补发过去的事。
func on_day(w: World, day: int, events: Array) -> void:
	if w.rules.timeline != "historical" and w.rules.wars != "on":
		return
	while cursor < timeline.size() and timeline[cursor].at <= day:
		var item: Dictionary = timeline[cursor]
		cursor += 1
		if item.at != day:
			continue
		if item.has("region") and item.region == "west" and w.atlas.revision == 0:
			continue
		if not item.places.all(func(id: String) -> bool: return w.by_id.has(id)):
			continue
		if w.rules.timeline == "historical":
			_fire(w, item, day, events)
		elif item.kind in ["landing", "march"]:
			# 单独开历史战争时，不开启其他史实、地方影响或剧情选择。
			var leader := _actor(w, item, w.by_id[item.places[0]], day) if item.kind == "landing" else null
			_conflict(w, item, leader, day, {}, events)


## 当事人只创建一次。已在 867 年开局或家谱中出现者优先沿用，去世者不再出场。
func _actor(w: World, item: Dictionary, local: Dictionary, day: int) -> Person:
	var id: String = item.get("person", "")
	if id == "steppe_temujin":
		return w.living.get(w.steppe.s.temujin)
	if id.begins_with("@"):
		return w.ruler(local.holder) if local.holder == id.substr(1) else null
	if w.people.has(id):
		return w.people[id] if w.people[id].alive else null
	if not data.people.has(id):
		return null
	var a: Dictionary = data.people[id]
	var age := int(item.date[0]) - int(a.born)
	if not w.cultures.all.has(a.culture):
		return null
	var rite: String = a.get("rite", "norse" if id == "hc_eric" else "roman")
	var p := w.make_noble(a.culture, a.get("female", false), age, day, rite)
	p.id = id
	p.name = a.name
	p.birth_day = GameDate.to_day(int(a.born), 1, 1)
	p.birth_estimated = true
	p.traits = a.traits.duplicate()
	p.education = {"skill": a.skill, "level": 3}
	p.base_skills[a.skill] = 10
	p.prestige = 100.0
	p.note = item.fact
	if item.has("region"):
		p.note += " 年龄、文化归属与信仰按游戏中的年代和地区近似设定。"
	p.homeland = w.kingdom_of(local).id
	w.houses[p.house].name = p.name + "家族"
	w._register(p)
	if item.kind != "landing" or w.rules.wars != "on":
		p.court = w.council.key_of(w.ruler(local.holder))
		p.guest_until = day + Household.GUEST_YEARS * GameDate.YEAR_DAYS
	return p


func _apply(w: World, c: Dictionary, gain: Array) -> void:
	c.prosper = clampf(c.prosper + gain[0], 0.0, 100.0)
	c.control = clampf(c.control + gain[1], 0.0, 100.0)
	c.mood = clampf(c.mood + gain[2], -100.0, 100.0)
	w.land.refresh(c)


func _fire(w: World, item: Dictionary, day: int, events: Array) -> void:
	var local: Dictionary = w.by_id[item.places[0]]
	var actor := _actor(w, item, local, day)
	var affected := {}
	var mine: Dictionary = {}
	var me := w.me()
	var rid := w.realm_of_person(me) if me != null and me.alive else ""
	var report_only: bool = item.kind in ["march", "landing"] and w.rules.wars != "on"
	var gain: Array = [0, 0, 0, 0] if report_only else EFFECTS[item.kind]
	for id in item.places:
		var c: Dictionary = w.by_id[id]
		if c.holder == rid and (mine.is_empty() or c.lord == w.player):
			mine = c
		if item.kind not in ["opening", "settlement"]:
			_apply(w, c, gain)
		if item.kind=="plague":
			w.memory.strike(id,2,true)
		if affected.has(c.lord):
			continue
		affected[c.lord] = true
		var lord: Person = w.people[c.lord]
		lord.prestige += gain[3]
		match item.kind:
			"abbey": lord.piety += 12.0
			"tribute": lord.gold -= minf(6.0, maxf(0.0, lord.gold))
			"plague", "famine":
				lord.conditions.append({"text":item.title, "health":-1.0 if item.kind == "plague" else -0.5, "until":day + 365})
	var record := {"id":item.id, "who":actor.id if actor != null else "", "realm":w.realm_name(local.holder),
			"result":_effect_text(item.kind, gain), "choice":"", "war":-1, "peace":""}
	if item.has("region") and item.kind in ["school","trade","abbey","fort"]:
		record.result += _workshop(w, local.folk, day, events)
	entries.append(record)
	if report_only:
		record.result = "边地传来军情，守军戒备"
	elif w.rules.wars == "on":
		_conflict(w, item, actor, day, record, events)
	if item.kind != "opening":
		events.append({"type":"chronicle", "day":day, "entry":record, "local":mine.get("id","")})


## 只有当地已可学的技艺能受益。优先资助选中的项目，其他情况先补早期缺项。
func _workshop(w: World, folk: String, day: int, events: Array) -> String:
	var cu := w.cultures
	if not cu.all.has(folk):
		return ""
	var x: Dictionary = cu.all[folk]
	var eligible := cu.learnable(folk).filter(func(i: String) -> bool: return Cultures.INVENTIONS[i].has("line"))
	if eligible.is_empty():
		return ""
	var inv: String = x.focus if x.focus in eligible else eligible[0]
	var name: String = Cultures.INVENTIONS[inv].name
	var latest := float(x.progress.get(inv, 0.0)) + 12.0
	if latest >= 100.0:
		cu._know(folk, inv, day, events)
		return "，%s学会%s" % [x.name, name]
	x.progress[inv] = latest
	return "，%s的%s进度 +12" % [x.name, name]


static func _effect_text(kind: String, gain: Array) -> String:
	var parts := []
	for i in 4:
		if gain[i] != 0:
			parts.append("%s%+d" % [["繁荣","掌控","民心","威望"][i], gain[i]])
	match kind:
		"opening": return "约克两军对峙"
		"settlement": return "新港口开放"
		"abbey": parts.append("虔诚+12")
		"plague", "famine": parts.append("健康受损一年")
		"tribute": parts.append("交银至多6")
	return "，".join(parts)


func _conflict(w: World, item: Dictionary, actor: Person, day: int, record: Dictionary, events: Array) -> void:
	var target: Dictionary = w.by_id[item.places[0]]
	var defender := w.ruler(target.holder)
	if item.kind == "landing" and actor != null and not w.is_landed(actor) and actor.prisoner_of == "":
		var host := {"realm":target.holder, "counties":[target.id], "leader":actor.id, "kind":"landing",
				"members":[], "label":item.title}
		record.war = w.warfare.next_id
		w.warfare.start_uprising(host, defender, actor, HOSTS[item.id], day, events)
		record.result = "%s率 %d 人争夺王位" % [actor.name, HOSTS[item.id]]
	elif item.kind == "march":
		var other: Dictionary = w.by_id[item.places[1]]
		var attacker := w.ruler(other.holder)
		if attacker == defender:
			record.result = "两地同属一国，地方领主争执，掌控下降"
			return
		if attacker.id == w.player:
			record.result = "边关告急，出兵由你定夺"
			return
		if w.frontier.partners(attacker.realm, defender.realm):
			record.result = "两国仍守划界和约"
			return
		if w.warfare.friendly(attacker.id, defender.id) or w.warfare.hostile(attacker.id, defender.id) or attacker.prisoner_of != "":
			record.result = "双方受战局牵制，边境动荡"
			return
		record.war = w.warfare.next_id
		w.warfare.declare(attacker, {"cb":"conquest", "target":target.id, "targets":[target.id],
				"claimant":"", "cost":0.0, "label":item.title, "defender":defender.id, "ok":true}, day, events, true)
		record.result = "%s向%s进军" % [w.realm_name(other.holder), target.name]


func conclude(war_id: int, result: String) -> void:
	for e in entries:
		if int(e.war) == war_id:
			e.peace = {"attacker":"进攻方获胜","defender":"守方获胜","white":"双方讲和","bought":"赎金换和"}.get(result, "战事终止")
			return

# 小事只写进编年史。大事在相关地区给玩家选择，史实放在书页里，正文只写当局处境。
const RESPONSES := {
	"救济":[12, 2, 0, 9, 0], "严守":[0, 0, 4, -2, 0],
	"增援":[10, 0, 7, 0, 3], "疏散":[0, 1, -2, 5, 0],
	"宣誓":[10, 0, 3, 1, 16], "观望":[0, 0, 0, 4, -3],
	"共议":[6, 1, 0, 6, 0], "集权":[0, 0, 4, -3, 3],
	"结盟":[8, 0, 1, 5, 12], "通商":[0, 2, 0, 0, 0],
	"出资":[8, 0, 0, 7, 5], "征集":[0, 0, 1, -4, 10],
	"减征":[10, 0, 0, 14, 0], "镇压":[0, 0, 6, -4, 4],
}


static func _group(kind: String) -> String:
	match kind:
		"plague", "famine": return "relief"
		"siege", "march", "landing": return "arms"
		"crown", "succession": return "crown"
		"charter", "council": return "law"
		"pact": return "treaty"
		"revolt": return "revolt"
	return "levy"


static func _tip(_ctx: Dictionary, key: String) -> String:
	var v: Array = RESPONSES[key]
	var text := _effect_text("", v.slice(1))
	if key == "增援":
		text += "，补充驻军至多 120 人"
	return ("花 %d 金币，" % v[0] if v[0] > 0 else "") + text


static func respond(ctx: Dictionary, key: String) -> String:
	if ctx.entry.choice != "":
		return ""
	var v: Array = RESPONSES[key]
	var m: Person = ctx.me
	if not m.alive or (v[0] > 0 and m.gold < v[0]):
		return ""
	var w: World = ctx.w
	var c: Dictionary = w.by_id[ctx.county]
	m.gold -= v[0]
	m.prestige += v[4]
	w.chronicle._apply(w, c, v.slice(1))
	if key == "增援":
		c.garrison = minf(w.warfare.max_garrison(c), c.garrison + 120.0)
	ctx.entry.choice = "%s在%s选择%s" % [m.name, c.name, key]
	return _tip(ctx, key)


static func story(w: World, e: Dictionary) -> Dictionary:
	var item: Dictionary = by_id[e.entry.id]
	var options := []
	var pair: Array = CHOICES[_group(item.kind)]
	for i in 2:
		var k: String = pair[2 + i]
		options.append({"label":pair[i], "gold":RESPONSES[k][0], "tip":_tip.bind(k), "do":respond.bind(k)})
	var face: String = e.entry.who
	if not w.living.has(face):
		face = w.by_id[e.local].lord
	var text := "%s，%s。\n%s\n%s。" % [date_text(item), w.by_id[e.local].name, item.scene, e.entry.result]
	return {"id":"chronicle_" + item.id, "title":item.title, "text":text, "history":item.fact, "face":face,
			"options":options, "ctx":{"w":w, "me":w.me(), "day":e.day, "entry":e.entry, "county":e.local, "events":[]}}
