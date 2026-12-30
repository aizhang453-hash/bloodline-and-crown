extends RefCounted
## 英格兰的两路索位者。北军和南军各有自己的战争编号。
const STRENGTH := {"hardrada": 1500, "norman": 2100}


static func evaluate(w: World, item: Dictionary, day: int, events: Array, _state: Dictionary) -> Dictionary:
	if item.id == "hastings":
		return _autumn(w)
	var c: Dictionary = w.by_id[item.places[0]]
	var actor: Person = w.chronicle._actor(w, item, c, day)
	var k := w.ruler(c.holder)
	if actor == null or not actor.alive or actor.prisoner_of != "":
		return {"active":false, "result":"索位者未能到场，%s仍由%s治理。" % [c.name, k.name]}
	if item.id == "vacancy":
		if w.is_landed(actor) or actor == k:
			return {"active":false, "result":"当地已有在位君主，未收到新的请愿。"}
		return {"active":true, "who":actor.id, "title":"议事厅外的请愿者", "ruler_only":true,
			"scene":"%s来到%s，请求在诸位领主面前陈述自己的继承主张。" % [actor.name, c.name],
			"result":"%s仍然在位，王位归属未变。" % k.name,
			"options":[{"key":"hear", "label":"准他陈情", "tip":"索位者获得一项弱宣称，对你的好感上升 10。", "gold":0},
				{"key":"house", "label":"只留他做客", "tip":"他暂住宫廷，不授予宣称。", "gold":0}],
			"ai":"hear" if w.heir(c.holder,day)==null or k.opinion_of(actor).total>=20 else "house"}
	if c.occupier != "":
		return {"active":false, "result":"%s已被占领，守军未能接防。" % c.name}
	var army := _invasion(w, actor, c, k, item, day, events)
	var coast := "北方" if item.id == "hardrada" else "南岸"
	if army.is_empty():
		var why := "没有入侵，沿岸照常生产。"
		if actor.id == w.player:
			why = "是否进军由你决定。"
		elif w.rules.wars == "on":
			why = "索位者没有出兵，沿岸未交战。"
		return {"active":false, "who":actor.id, "result":"%s传来有关%s的消息。%s" % [c.name, actor.name, why]}
	return {"active":true, "who":actor.id, "title":coast + "的守备", "war":int(army.id),
		"scene":"斥候在%s发现了%s的军队。沿岸的几户人家已经开始收拾粮食。" % [c.name, actor.name],
		"result":"%s正在争夺%s的统治权。" % [actor.name, w.realm_name(c.holder)],
		"options":[{"key":"reinforce","label":"增援守军","tip":"花 10 金币，补充至多 120 名驻军，提高 7 点掌控。","gold":10},
			{"key":"evacuate","label":"疏散村民","tip":"掌控降低 2 点。敌军在这场战争中攻破此地时，聚落规模损失减半。","gold":0}],
		"ai":"reinforce" if c.garrison < w.warfare.max_garrison(c) * 0.8 else "evacuate"}


static func _invasion(w: World, actor: Person, c: Dictionary, k: Person, item: Dictionary, day: int, events: Array) -> Dictionary:
	# 自主发起的战争也可以接上这段故事，但必须真有军队来到当地。
	for war in w.warfare.wars:
		if war.defender != k.id or (war.attacker != actor.id and war.claimant != actor.id):
			continue
		for army in w.warfare.armies.values():
			if army.owner == war.attacker and army.loc == c.id and not army.has("raid"):
				return war
	if w.rules.wars != "on" or actor.id == w.player or w.is_landed(actor) or w.warfare.is_at_war(actor.id) or k == actor:
		return {}
	var host := {"realm":c.holder, "counties":[c.id], "leader":actor.id, "kind":"landing", "members":[], "label":item.title}
	var war_id := w.warfare.next_id
	w.warfare.start_uprising(host, k, actor, STRENGTH[item.id], day, events)
	return w.warfare.war_by_id(war_id)


static func _autumn(w: World) -> Dictionary:
	var south: Dictionary = {}
	var north: Dictionary = {}
	for e in w.chronicle.entries:
		if int(e.war) < 0:
			continue
		if e.id == "norman":
			south = e
		elif e.id == "hardrada":
			north = e
	if south.is_empty():
		return {"active":false,"result":"南岸未发生诺曼入侵，未征调人马。" + ("北方军情另记。" if not north.is_empty() else "")}
	var s: String = south.get("battle", "")
	var target: String = south.get("field", "lewes")
	var war := w.warfare.war_by_id(int(south.war))
	if s == "":
		s = "南军尚未交锋。" if not war.is_empty() else "南军未留下会战记录。"
		if not war.is_empty():
			var a := w.warfare.army_of(war.attacker)
			if not a.is_empty() and w.by_id.has(a.loc):
				target = a.loc
				s = "南军抵达%s，尚未交锋。" % w.by_id[target].name
	var extra := ""
	if not north.is_empty():
		extra = "北方已停战。" if not north.peace.is_empty() else "北方战事仍在继续。"
	return {"active":true,"title":"南岸战报","result":s + extra,"county":target,"who":south.who,
		"war":int(south.war),"peace":south.peace}


static func choose(w: World, entry: Dictionary, key: String, p: Person, day: int, _events: Array, _state: Dictionary) -> String:
	var c: Dictionary = w.by_id[entry.county]
	if entry.id == "vacancy":
		var guest: Person = w.living.get(entry.who)
		if guest == null or guest.prisoner_of != "" or w.is_landed(guest):
			return ""
		if key == "hear":
			var claim: String = "realm:" + c.holder
			if not guest.claims.has(claim) and not guest.weak_claims.has(claim):
				guest.weak_claims.append(claim)
			guest.remember(p.id, "准我陈情", 10, day + 5 * GameDate.YEAR_DAYS)
			return "准许%s陈述继承主张。" % guest.name
		return "留%s在宫中做客。" % guest.name
	var war := w.warfare.war_by_id(int(entry.war))
	if war.is_empty() or war.defender != w.ruler(c.holder).id or c.occupier != "":
		return ""
	if key == "reinforce":
		if p.gold < 10.0:
			return ""
		p.gold -= 10.0
		var old: float = c.garrison
		c.garrison = maxf(old, minf(w.warfare.max_garrison(c), old + 120.0))
		w.chronicle._apply(w, c, [0, 7, 0])
		return "花 10 金币增援%s，补充了 %d 名驻军。" % [c.name, int(c.garrison - old)]
	if key == "evacuate":
		w.chronicle._apply(w, c, [0, -2, 0])
		entry.shelter = true
		return "疏散了%s的村民，掌控降低 2 点。" % c.name
	return ""
