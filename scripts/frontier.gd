class_name Frontier
extends RefCounted
## 英格兰之争。固定的是开局的郡，随战事变化的是参与国、局势与条约。
const YEAR := GameDate.YEAR_DAYS
const LIMIT := 144
const TERMS := 25 * YEAR
const PHASES := {"open": "群雄竞逐", "war": "烽烟四起", "trade": "通商修好", "rest": "休兵整顿"}
const ENDINGS := {"united": "一统英格兰", "border": "两国守界", "league": "诸国共治"}
const NEXT := {"open": ["war", "trade"], "war": ["rest"], "trade": ["rest"], "rest": ["open"]}
const EFFECTS := {
	"open": "开战与劫掠助长兵争，议和与新同盟促进通商",
	"war": "争夺本地的宣战威望减两成，停战少两年，繁荣增长减一成",
	"trade": "争夺本地的宣战威望加两成，停战多两年，繁荣增长加一成",
	"rest": "争夺本地的停战多一年，繁荣增长加半成",
}
const POLICIES := {
	"watch": ["增派守备", "tower", "花 30 威望，驻军补足四分之一，助长兵争"],
	"fair": ["开设边市", "coins", "花 25 金币，繁荣进度加 8，促进通商"],
}
var w: World
var region := {}
var start := 0
var phase := "open"
var points := {"war": 0, "trade": 0, "rest": 0, "open": 0}
var pending := ""
var due := 0
var treaty := {}
var ending := ""
var ended := 0
var peace := 0
var pledges := []
var cooldown := {}
var ties := {}
var journal := []


func _init(world: World) -> void:
	w = world
	# 在读档恢复法理变更之前取一次。丹麦法区成立后，约克仍属本局势。
	for c in w.title_counties("kingdom", "england"):
		region[c.id] = true


func setup(day: int) -> void:
	ties = _alliances(counts())
	if w.rules.timeline == "historical":
		_begin(day)


func _begin(day: int) -> void:
	if start == 0:
		start = day
		peace = day
		_record(day, "群雄竞逐", "各国争夺英格兰的城镇、渡口与田地。")


func counts() -> Dictionary:
	var n := {}
	for id in region:
		var rid: String = w.by_id[id].holder
		if w.realms.has(rid):
			n[rid] = int(n.get(rid, 0)) + 1
	return n


func local(rid: String) -> bool:
	return w.realms.has(rid) and region.has(w.realms[rid].get("capital", ""))


func status(rid: String) -> String:
	if local(rid):
		return "本地诸侯"
	return "外来领主" if counts().has(rid) else "局外人"


func _record(day: int, title: String, detail: String) -> void:
	journal.push_front({"day": day, "title": title, "detail": detail})
	if journal.size() > 60:
		journal.pop_back()


func _announce(day: int, title: String, detail: String, ev: Array) -> void:
	_record(day, title, detail)
	ev.append({"type": "frontier", "day": day, "text": title, "detail": detail})


func heading() -> String:
	if ending != "":
		return ENDINGS[ending]
	if start == 0:
		return "尚未起争"
	if not treaty.is_empty():
		return "守约至 %d 年" % (int(treaty.until) / YEAR)
	return PHASES[phase]


func _active() -> bool:
	return start != 0 and ending == ""


## 只认两国争夺本地的战争，内战、独立和争夺海外领地不受影响。
func regional(ra: String, rd: String, targets: Array, cb: String) -> bool:
	if ra == "" or rd == "" or ra == rd or cb == "independence" or ending != "":
		return false
	return targets.any(func(id: String) -> bool: return region.has(id))


func cost_rate(ra: String, rd: String, targets: Array, cb: String) -> float:
	if phase not in ["war", "trade"] or cb == "holy" or not regional(ra, rd, targets, cb):
		return 1.0
	return 0.8 if phase == "war" else 1.2


func prosperity(id: String) -> float:
	if not _active() or not region.has(id):
		return 1.0
	match phase:
		"war": return 0.9
		"trade": return 1.1
		"rest": return 1.05
	return 1.0


func _score(day: int, hostile: bool, amount: int, title := "") -> void:
	if not _active() or pending != "":
		return
	var dest := "war" if hostile else "trade"
	if phase != "open":
		# 烽烟时，议和催人休兵。通商时，冲突打断好景。休整后，争斗再起。
		if (phase == "war" and hostile) or (phase != "war" and not hostile):
			return
		dest = NEXT[phase][0]
	points[dest] += amount
	if title != "":
		_record(day, title, "%s  +%d" % [PHASES[dest], amount])
	if points[dest] >= LIMIT:
		points[dest] = LIMIT
		pending = dest
		var d := GameDate.from_day(day)
		var m := int(d[1]) - 1 + 3
		due = GameDate.to_day(int(d[0]) + m / 12, m % 12 + 1, mini(d[2], GameDate.MONTH_DAYS[m % 12]))
		_record(day, "风向已定", "%s进入%s" % [GameDate.text(due), PHASES[dest]])


func _clash(ra: String, day: int) -> void:
	_begin(day)
	peace = day
	pledges.erase(ra)


func declared(att: Person, def: Person, opt: Dictionary, day: int, ev: Array) -> void:
	if ending != "":
		return
	if partners(att.realm, def.realm):
		_break(day, "缔约两国兵戎相见", ev)
	if regional(att.realm, def.realm, opt.targets, opt.cb):
		_clash(att.realm, day)
		_score(day, true, 32 if opt.get("truce", false) else 16, "%s向%s宣战" % [att.name, def.name])


func raid(rid: String, id: String, day: int) -> void:
	if region.has(id) and ending == "":
		_clash(rid, day)
		_score(day, true, 8, "%s遭劫掠" % w.by_id[id].name)


## 在移交领地以前调用，战败的一方可能随之消失。
func settlement(war: Dictionary, ra: String, rd: String, result: String, day: int) -> int:
	if not _active() or war.has("f") or not regional(ra, rd, war.targets, war.cb) or result == "invalid":
		return 0
	peace = day
	var fight := result in ["attacker", "defender"]
	_score(day, fight, 10 if fight else 18, "战事分出胜负" if fight else "两军议和撤兵")
	return {"open": 0, "war": -2, "trade": 2, "rest": 1}[phase]


func _alliances(n: Dictionary) -> Dictionary:
	var found := {}
	for rid in n:
		for other in w.allies(rid):
			if n.has(other):
				found[w.warfare._truce_key(rid, other)] = rid
	return found


func _fighting() -> bool:
	for war in w.warfare.wars:
		if not war.has("f") and war.cb != "independence" and war.targets.any(func(id: String) -> bool: return region.has(id)):
			return true
	return false


func check_allies(day: int, ev: Array) -> void:
	if treaty.is_empty():
		return
	if w.realms.has(treaty.a) and w.realms.has(treaty.b) and w.warfare.hostile(w.ruler(treaty.a).id, w.ruler(treaty.b).id):
		_break(day, "缔约双方在战场上成了敌人", ev)


func partners(a: String, b: String) -> bool:
	return not treaty.is_empty() and ((a == treaty.a and b == treaty.b) or (a == treaty.b and b == treaty.a))


func sign(a: String, b: String, day: int, ev: Array) -> void:
	if ending != "" or not treaty.is_empty():
		return
	_begin(day)
	treaty = {"a": a, "b": b, "until": day + TERMS}
	pledges.clear()
	_score(day, false, 40)
	_announce(day, "丹麦法区划界", "%s与%s立约，守至%s。" % [w.realm_name(a), w.realm_name(b), GameDate.text(day + TERMS)], ev)


func _break(day: int, reason: String, ev: Array) -> void:
	var key := w.warfare._truce_key(treaty.a, treaty.b)
	if int(w.warfare.truces.get(key, 0)) == int(treaty.until):
		w.warfare.truces.erase(key)
	treaty = {}
	peace = day
	_announce(day, "划界和约失效", reason, ev)


## 每日先结算到期的条约，避免月初清理停战、同日宣战或跨月快进吞掉结局。
func daily(day: int, ev: Array) -> void:
	if not _active():
		return
	if not treaty.is_empty():
		var a: String = treaty.a
		var b: String = treaty.b
		if not w.realms.has(a) or not w.realms.has(b):
			_break(day, "缔约一方已失国", ev)
		elif w.warfare.hostile(w.ruler(a).id, w.ruler(b).id):
			_break(day, "缔约双方在战场上成了敌人", ev)
		elif w.warfare.truce_until(a, b) < int(treaty.until):
			_break(day, "两国未能守满二十五年", ev)
		elif day >= int(treaty.until):
			_finish("border", [a, b], day, ev)
			return
	if pending != "" and day >= due:
		phase = pending
		pending = ""
		due = 0
		for k in points:
			points[k] = 0
		_announce(day, PHASES[phase], EFFECTS[phase], ev)


func monthly(day: int, ev: Array) -> void:
	if ending != "":
		return
	var n := counts()
	var current := _alliances(n)
	for key in current:
		if not ties.has(key):
			_score(day, false, 12, "%s缔结新同盟" % w.realm_name(current[key]))
	ties = current
	if not _active():
		return
	var fighting := _fighting()
	if fighting:
		peace = day
	for rid in pledges.duplicate():
		if not n.has(rid) or not local(rid):
			pledges.erase(rid)
	if pending == "":
		if phase == "open":
			_score(day, fighting, 2 if fighting else 1)
		else:
			_score(day, phase != "war", 1)
	if day % YEAR != 0 or not treaty.is_empty():
		return
	for rid in n:
		var p := w.ruler(rid)
		if p == null or p.id == w.player or not local(rid):
			continue
		if n[rid] * 5 >= region.size() * 4 and problem(p, "united") == "":
			act(p, "united", ev)
			return
		if phase in ["trade", "rest"] and n[rid] * 2 < region.size() and not pledges.has(rid) and problem(p, "pledge") == "":
			act(p, "pledge", ev)
			if ending != "":
				return


func pledged_land(n: Dictionary) -> int:
	var total := 0
	for rid in pledges:
		if local(rid):
			total += int(n.get(rid, 0))
	return total


func problem(p: Person, key: String) -> String:
	if not _active():
		return "当前没有争端"
	if not w.hall.independent(p) or not local(p.realm):
		return "须是首府在当地的独立领主"
	if p.prisoner_of != "" or not p.adult(w.today):
		return "须成年且未被囚禁"
	if key in POLICIES:
		if pending != "":
			return "等新阶段到来"
		if w.today < int(cooldown.get(p.realm, 0)):
			return "%s后可再办" % GameDate.text(cooldown[p.realm])
		var c: Dictionary = w.by_id[w.realms[p.realm].capital]
		if c.occupier != "" or w.warfare.sieges.has(c.id):
			return "首府被占领或遭围困"
		if key == "watch":
			if phase == "war":
				return "战火正盛，无法再动员"
			if p.prestige < 30:
				return "需要 30 威望"
		else:
			if phase in ["rest", "trade"]:
				return "竞逐或战乱时才能开设边市"
			if p.gold < 25:
				return "需要 25 金币"
		return ""
	if not treaty.is_empty():
		return "两国还在守约"
	if w.today < start + 10 * YEAR:
		return "争端须延续十年"
	if w.warfare.is_at_war(p.id):
		return "须先停战"
	var n := counts()
	if key == "united":
		if int(n.get(p.realm, 0)) * 5 < region.size() * 4 or w.by_id.york.holder != p.realm:
			return "须控制约克和全境八成郡县"
		return ""
	if key != "pledge":
		return "没有这项举措"
	if pledges.has(p.realm):
		return "本国已署名"
	if phase not in ["trade", "rest"]:
		return "通商修好或休兵整顿时可署名"
	if _fighting() or w.today < peace + 5 * YEAR:
		return "当地须连续太平五年"
	for rid in n:
		if n[rid] * 2 > region.size():
			return "已有一国占据过半土地"
	return ""


func act(p: Person, key: String, ev: Array) -> Dictionary:
	var why := problem(p, key)
	if why != "":
		return {"ok": false, "text": why}
	var day := w.today
	var msg := ""
	match key:
		"united":
			_finish("united", [p.realm], day, ev)
			msg = ENDINGS.united
		"pledge":
			pledges.append(p.realm)
			_record(day, "共治盟书", "%s已署名" % w.realm_name(p.realm))
			msg = "已在盟书上署名"
			var n := counts()
			pledges = pledges.filter(func(rid: String) -> bool: return n.has(rid) and local(rid))
			if pledges.size() >= 3 and pledged_land(n) * 2 > region.size():
				_finish("league", pledges.duplicate(), day, ev)
				msg = ENDINGS.league
		"watch", "fair":
			var c: Dictionary = w.by_id[w.realms[p.realm].capital]
			if key == "watch":
				p.prestige -= 30
				var cap := w.warfare.max_garrison(c)
				c.garrison = minf(cap, c.garrison + cap * 0.25)
			else:
				p.gold -= 25
				c.prosper_xp += 8.0
			if c.prosper_xp >= 100.0:
				c.prosper_xp -= 100.0
				c.prosper = minf(100.0, c.prosper + 1.0)
				w.land.refresh(c)
			cooldown[p.realm] = day + 5 * YEAR
			msg = c.name + POLICIES[key][0]
			_score(day, key == "watch", 24, msg)
	return {"ok": true, "text": msg}


func _finish(key: String, realms: Array, day: int, ev: Array) -> void:
	if ending != "":
		return
	ending = key
	ended = day
	pending = ""
	due = 0
	treaty = {}
	var reward := 250 if key == "united" else 100
	var names := []
	for i in realms.size():
		var rid: String = realms[i]
		w.ruler(rid).prestige += reward
		names.append(w.realm_name(rid))
		if key == "league":
			for j in i:
				w.warfare.set_truce(rid, realms[j], day + 10 * YEAR)
	var text := "%s获 %d 威望" % ["、".join(names), reward]
	if key == "league":
		text = "%d 国缔约，各获 100 威望，彼此停战十年" % names.size()
	_announce(day, ENDINGS[key], text, ev)


func to_save() -> Dictionary:
	return {"start": start, "phase": phase, "points": points, "pending": pending, "due": due,
		"treaty": treaty, "ending": ending, "ended": ended, "peace": peace, "pledges": pledges,
		"cooldown": cooldown, "ties": ties, "journal": journal}


func from_save(d: Dictionary) -> void:
	if d.is_empty():
		# 旧档不补发过去的效果。已有丹麦法区时，沿用尚未到期的长约。
		start = 0
		journal.clear()
		setup(w.today)
		var a := w.title_holder("kingdom", "danelaw")
		var b := w.title_holder("kingdom", "england")
		if a != "" and b != "" and a != b:
			var until := w.warfare.truce_until(a, b)
			# 普通战后停战至多五年。短余期还须找到与到期日吻合的划界记忆。
			var remembered := false
			for p in [w.ruler(a), w.ruler(b)]:
				for mem in p.memories:
					if mem.text == "跟我划界讲和" and int(mem.until) == until:
						remembered = true
			if until > w.today and until <= w.today + TERMS and (remembered or until > w.today + War.TRUCE_YEARS * YEAR):
				_begin(w.today)
				treaty = {"a": a, "b": b, "until": until}
				_record(w.today, "沿用划界和约", "约期至%s" % GameDate.text(until))
		return
	start = int(d.start)
	phase = d.phase
	for k in points:
		points[k] = int(d.points[k])
	pending = d.pending
	due = int(d.due)
	treaty = d.treaty.duplicate()
	if not treaty.is_empty():
		treaty.until = int(treaty.until)
	ending = d.ending
	ended = int(d.ended)
	peace = int(d.peace)
	pledges = d.pledges.duplicate()
	for k in d.cooldown:
		cooldown[k] = int(d.cooldown[k])
	ties = d.ties.duplicate()
	journal = d.journal.duplicate(true)
	for entry in journal:
		entry.day = int(entry.day)
