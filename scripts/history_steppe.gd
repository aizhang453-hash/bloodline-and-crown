extends RefCounted
## 年表只询问本局的牧帐。人物出场、盟约和推举仍由 Pastures 办理。

const YOUTH := "rh_1178_deluun"
const TUUL := "rh_1203_tuul"
const ASSEMBLY := "rh_1206_deluun"
const MARCH := "rh_1211_kerulen"


static func evaluate(w: World, item: Dictionary, day: int, events: Array, state: Dictionary) -> Dictionary:
	match item.id:
		YOUTH:
			# 正常推进时月结已办过。直接跳到当天时也由同一入口把关。
			w.steppe.appear(events)
			var youth: Person = w.living.get(w.steppe.s.temujin)
			if youth == null:
				return _quiet("斡难河畔没有传来铁木真的消息")
			var text := "铁木真在斡难河畔崭露头角"
			if youth.realm != "":
				text += "，在%s立营" % w.by_id[w.realms[youth.realm].capital].name
			elif youth.court == "r:" + w.by_id.deluun.holder:
				text += "，暂居%s的宫廷" % w.ruler(w.by_id.deluun.holder).name
			return {"active":true, "who":youth.id, "title":"斡难河畔的青年", "result":text}
		TUUL:
			return _tuul(w, day, state)
		ASSEMBLY:
			return _assembly(w, day, state)
		MARCH:
			return _march(w)
	return _quiet("草原上没有新的消息")


static func _quiet(reason: String) -> Dictionary:
	return {"active":false, "result":reason}


static func _tuul(w: World, day: int, state: Dictionary) -> Dictionary:
	var c: Dictionary = w.by_id.tuul
	var to := w.steppe.supporter(c.holder)
	var line := ""
	if to != "":
		state.tuul = {"realm":c.holder, "to":to}
		line = "土拉河各营仍拥戴%s。" % w.ruler(to).name
	elif w.steppe.s.oaths.has(c.holder):
		line = "土拉河旧盟已失效或因战事中断。"
	var trace: Dictionary = w.chronicle.traces.get("tuul", {})
	var recent := not trace.is_empty() and int(trace.day) <= day and day - int(trace.day) <= GameDate.YEAR_DAYS
	var fighting := w.warfare.sieges.has("tuul") or w.warfare.battles.values().any(func(b: Dictionary) -> bool: return b.loc == "tuul")
	if c.occupier != "":
		return _quiet(line + "土拉河仍被占领，牧户暂时无法返乡")
	if not fighting and not recent:
		return _quiet(line + "近一年土拉河未遭战火，牧户照常越冬")
	var cause := "土拉河战事未息" if fighting else "土拉河战事刚过"
	return {"active":true, "title":"土拉河的冬营", "result":line + cause + "，牧户请求接济",
			"scene":"牧户赶着瘦弱的牲畜来到冬营，想从附近买一批干草。",
			"options":[{"key":"hay", "label":"出钱买草", "tip":"花 6 金币，土拉河民心 +6。本部牧群有余位时储草至多 20", "gold":6},
				{"key":"reserve", "label":"保留冬储", "tip":"不动府库和牧群", "gold":0}],
			"ai":"hay" if w.ruler(c.holder).gold >= 30 else "reserve"}


## winner 是当年受推举的人，lord 是当时的国家。换代后不能再让故人主持。
static func _incumbent(w: World) -> Person:
	var s := w.steppe.s
	if s.winner == "" or not w.realms.has(s.lord):
		return null
	var p := w.ruler(s.lord)
	return p if p.alive and p.realm == s.lord else null


static func _assembly(w: World, day: int, state: Dictionary) -> Dictionary:
	var g := w.steppe
	var s := g.s
	var youth: Person = w.people.get(s.temujin)
	var note := ""
	if youth != null and not youth.alive:
		note = "铁木真已故。"
	elif youth != null and youth.realm == "":
		note = "铁木真尚未独掌一部。"
	if s.winner != "":
		var current := _incumbent(w)
		if current == null:
			return _quiet(note + "昔日各部曾推举%s，旧汗国已散，未再开会" % s.name)
		if int(s.day) == day:
			return {"active":true, "who":current.id, "result":"今日各部已推举%s为大汗" % s.name}
		var line := "%s已获各部拥戴" % s.name if current.id == s.winner else "%s曾获拥戴，现由%s执掌汗国" % [s.name, current.name]
		return _quiet(note + line + "，不再另选大汗")
	var lands := g.herds()
	var best := 0
	var need := g.majority()
	for rid in lands:
		if w.realms[rid].government != "nomad" or g.supporter(rid) != "":
			continue
		var votes := g.votes(rid, lands)
		best = maxi(best, votes)
		if votes < need:
			continue
		# 牧地过半者至多一位。过期、参战的盟部均由 supporter 排除。
		var p := w.ruler(rid)
		var camp: Dictionary = s.camps.get(rid, {})
		var host := "%s获 %d 处牧地支持" % [p.name, votes]
		if not p.alive or not p.adult(day) or p.prisoner_of != "" or w.warfare.is_at_war(p.id):
			return _quiet(note + host + "，首领须成年、自由且未参战才能召集大会")
		if p.prestige < 250 or int(camp.get("stock", 0)) < 160:
			return _quiet(note + host + "，未备齐 250 威望和 160 头牲畜，大会未举行")
		if p.id != w.player and int(camp.get("fair", -1)) <= day:
			return _quiet(note + host + "，近一年未设会盟宴，诸部未聚")
		var at: String = camp.get("at", "")
		if not lands[rid].has(at):
			at = lands[rid][0]
		var present := []
		var absent := []
		for other in lands:
			if other == rid or w.realms[other].government != "nomad":
				continue
			if g.supporter(other) == rid:
				present.append(w.realm_name(other))
			else:
				absent.append(w.realm_name(other))
		var scene := "应邀的部族有%s。" % "、".join(present) if not present.is_empty() else "自家牧地已占多数。"
		if not absent.is_empty():
			scene += "%s尚未应邀。" % "、".join(absent)
		var old: Dictionary = state.get("tuul", {})
		if old.get("to", "") == rid and old.realm == w.by_id.tuul.holder and g.supporter(old.realm) == rid:
			scene += "土拉河各营重申了三年前的盟誓。"
		return {"active":true, "county":at, "who":p.id, "ruler_only":true, "title":"诸部议推大汗",
				"result":note + host + "，已有召集大会的资格", "scene":scene,
				"support":present, "absent":absent, "votes":votes,
				"options":[{"key":"summon", "label":"召开大会", "tip":"推举大汗，威望加 300，盟部缔结贡约", "gold":0},
					{"key":"wait", "label":"暂缓推举", "tip":"保留原有盟约，日后仍可自行召集", "gold":0}], "ai":"summon"}
	if youth != null and youth.alive and youth.realm != "":
		note = "铁木真尚未获各部拥戴。"
	return _quiet(note + "至多 %d 处牧地响应，未达所需的 %d 处。" % [best, need])


## 克鲁伦河通往幽州。查验汗国实际领兵的战线，旁观、守边或在西方交战都不征马。
static func _campaign(w: World) -> Dictionary:
	var khan := _incumbent(w)
	if khan == null or not w.by_id.has("youzhou") or khan.prisoner_of != "":
		return {}
	var south: Dictionary = w.by_id.youzhou
	var c: Dictionary = w.by_id.kerulen
	if c.occupier != "" or c.holder == south.holder or w.realms[c.holder].government != "nomad":
		return {}
	var local := w.ruler(c.holder)
	for war in w.warfare.wars:
		if war.attacker == khan.id and war.defender == w.ruler(south.holder).id and war.attackers.has(local.id) and war.targets.has("youzhou"):
			return war
	return {}


static func _march(w: World) -> Dictionary:
	var khan := _incumbent(w)
	if khan == null:
		return _quiet("草原没有在位的大汗，克鲁伦河各营未奉令征马")
	if not w.by_id.has("youzhou"):
		return _quiet("通往幽州的南路未开放，克鲁伦河未征军马")
	if w.by_id.kerulen.holder == w.by_id.youzhou.holder:
		return _quiet("克鲁伦河与幽州同属一国，未征军马")
	var war := _campaign(w)
	if war.is_empty():
		return _quiet("克鲁伦河各营未奉%s之命进攻幽州，未征军马" % khan.name)
	var king := w.ruler(w.by_id.kerulen.holder)
	return {"active":true, "who":king.id, "ruler_only":true, "war":war.id, "title":"克鲁伦河的军马",
			"scene":"牧人把军马牵到渡口，请求把还未长成的幼驹留在营中。",
			"result":"%s已向幽州出兵，克鲁伦河各营商议如何供马" % khan.name,
			"options":[{"key":"purchase", "label":"买成年军马", "tip":"花 8 金币，免征幼驹，民心 +5", "gold":8},
				{"key":"spare", "label":"沿用现有军马", "tip":"不再征马，牧群和府库不变", "gold":0}],
			"ai":"purchase" if king.gold >= 40 else "spare"}


static func choose(w: World, entry: Dictionary, key: String, p: Person, _day: int, events: Array, _state: Dictionary) -> String:
	if p == null or not p.alive or p.prisoner_of != "" or not w.by_id.has(entry.county):
		return ""
	var c: Dictionary = w.by_id[entry.county]
	if c.occupier != "" or (p.id != c.lord and p != w.ruler(c.holder)):
		return ""
	match entry.id:
		TUUL:
			if key == "reserve":
				return "保留冬储"
			if key == "hay" and p.gold >= 6:
				p.gold -= 6
				w.chronicle._apply(w, c, [0, 0, 6])
				var herd:=w.steppe.herd(c.holder,w.steppe.herds())
				if not herd.is_empty() and p.realm==c.holder:
					herd.hay=mini(40,int(herd.hay)+20)
				return "为牧户购草越冬"
		ASSEMBLY:
			if p.id != entry.who or p.realm != c.holder or w.steppe.s.winner != "":
				return ""
			if key == "wait":
				return "暂缓推举"
			if key == "summon" and w.steppe.proclaim(p, events).ok:
				entry.title = c.name + "大会"
				entry.result = "%s获各部拥戴，号称%s" % [p.name, w.realms[p.realm].title]
				return "在%s召开大会" % c.name
		MARCH:
			if p.realm != c.holder or int(_campaign(w).get("id", -1)) != int(entry.war):
				return ""
			if key == "spare":
				return "沿用现有军马，未向牧户加征"
			if key == "purchase" and p.gold >= 8:
				p.gold -= 8
				w.chronicle._apply(w, c, [0, 0, 5])
				return "购入成年军马，幼驹留在营中"
	return ""
