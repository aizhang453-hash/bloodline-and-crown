extends RefCounted
## 年表原文只读。存档分开记录本局见闻、没有发生的原因、各地战报与待答事项。
## 没有确切月日的记事在相应年、月的第一天结算，界面只显示资料所给的精度。
const END := 1454 * GameDate.YEAR_DAYS - 1
const FILE := "res://data/chronicle.json"
const QUIET := ["abbey", "school", "trade", "fort", "settlement", "opening"]
const Actions := preload("res://scripts/history_actions.gd")
const Routes := preload("res://scripts/history_routes.gd")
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
# 史料在 timeline，未发生的原因单独存放。只有发生的事才计入编年史。
const STORIES := {
	"camp":preload("res://scripts/history_camp.gd"),
	"surname":preload("res://scripts/history_surname.gd"),
	"persia": preload("res://scripts/history_persia.gd"),
	"mandala": preload("res://scripts/history_mandala.gd"),
	"japan": preload("res://scripts/history_japan.gd"),
	"england": preload("res://scripts/history_england.gd"),
	"orient": preload("res://scripts/history_orient.gd"),
	"steppe": preload("res://scripts/history_steppe.gd"),
	"silk": preload("res://scripts/history_silk.gd"),
}
const EPISODES := {
	"rh_868_zarang":"camp","rh_885_chichester":"camp",
	"rh_870_yunzhou":"surname",
	"rh_879_zarang":"persia", "rh_885_baghdad":"persia", "rh_885_bukhara":"persia", "rh_888_zarang":"persia", "rh_892_bukhara":"persia",
	"rh_1296_west_lake":"mandala", "rh_1371_mekong_t":"mandala", "rh_1383_guangzhou":"mandala", "rh_1414_harihara":"mandala",
	"jp_gate":"japan", "jp_wave":"japan", "jp_ako":"japan", "jp_east":"japan",
	"jp_hogen":"japan", "jp_yoshino":"japan", "jp_iyo":"japan", "rh_1086_heian":"japan", "rh_1167_heian":"japan", "rh_1185_nagato":"japan",
	"rh_1192_sagami":"japan", "rh_1221_sagami":"japan", "rh_1232_sagami":"japan", "rh_1333_sagami":"japan",
	"rh_1338_heian":"japan", "rh_1392_heian":"japan", "rh_1449_heian":"japan",
	"vacancy":"england", "hardrada":"england", "norman":"england", "hastings":"england",
	"rh_875_changan":"orient", "rh_881_changan":"orient", "rh_1177_west_lake":"orient", "rh_1181_west_lake":"orient",
	"rh_1178_deluun":"steppe", "rh_1203_tuul":"steppe", "rh_1206_deluun":"steppe", "rh_1211_kerulen":"steppe",
	"rh_1219_shash":"silk", "rh_1219_otrar":"silk", "rh_1220_bukhara":"silk", "rh_1221_herat":"silk",
}
var reports := {}
var traces := {}
var threads := {}
var _fronts := {}
var _pending: Array = []


func history_save() -> Dictionary:
	return {"reports":reports, "traces":traces, "threads":threads}


func _index_record(e: Dictionary) -> void:
	if (e.id in ["hardrada","norman"] or e.get("route","") in ["defend","garrison","levy","refuge"]) and int(e.war) >= 0 and e.peace == "":
		if not _fronts.has(int(e.war)):
			_fronts[int(e.war)]=[]
		_fronts[int(e.war)].append(e)


func _eligible(w: World, e: Dictionary, p: Person) -> bool:
	if p == null or not p.alive or not w.by_id.has(e.county):
		return false
	if e.has("decision_by"):
		return p.id == e.decision_by and w.rules.timeline == "historical"
	if e.get("japan",false):
		return e.get("jp_actor", p.id) == p.id and w.orient.jp.local(p) and w.orient.jp.province(e.county)
	var c: Dictionary = w.by_id[e.county]
	return w.realms.has(c.holder) and (w.ruler(c.holder) == p or (not e.get("ruler_only", false) and c.lord == p.id))


func _dispatch(w: World, e: Dictionary, day: int, events: Array) -> void:
	var local := ""
	if not e.get("options", []).is_empty() and e.choice == "":
		if _eligible(w, e, w.me()):
			local = e.county
			e.pending = true
		else:
			# 拥立、让位、奏请等由当事人决定。旁观者不替当地家主或天皇作答。
			var k: Person = w.ruler(w.by_id[e.county].holder)
			if e.has("decision_by") or e.has("jp_actor"):
				k = w.living.get(e.get("decision_by", e.get("jp_actor","")))
			var ctx := {"entry":e, "w":w, "county":e.county, "day":day, "me":k, "events":events}
			var preferred: String = e.get("ai", "")
			if preferred != "":
				respond(ctx, preferred)
			if e.choice == "":
				for o in e.options:
					if o.key != preferred and not respond(ctx, o.key).is_empty():
						break
			e.erase("pending")
	events.append({"type":"chronicle", "entry":e, "local":local, "day":day})


func _episode(w: World, item: Dictionary, day: int, events: Array) -> void:
	var group: String = EPISODES[item.id]
	if not threads.has(group):
		threads[group] = {}
	var e: Dictionary = STORIES[group].evaluate(w, item, day, events, threads[group])
	var c: Dictionary = w.by_id[e.get("county", item.places[0])]
	e.merge({"id":item.id, "who":"", "county":c.id, "realm":w.realm_name(c.holder), "choice":"", "war":-1, "peace":"",
		"day":day, "title":item.title, "scene":"", "options":[]})
	if not e.active:
		reports[item.id] = e.result
		return
	entries.append(e)
	_index_record(e)
	_dispatch(w, e, day, events)


func _decide(ctx: Dictionary, key: String) -> String:
	var e: Dictionary = ctx.entry
	var p: Person = ctx.me
	var w: World = ctx.w
	if not _eligible(w, e, p) or (e.get("pending", false) and w.me() != p):
		return ""
	for opt in e.options:
		if opt.key != key or (float(opt.get("gold",0)) > 0.0 and p.gold < float(opt.gold)):
			continue
		var result: String
		if e.has("route"):
			result = Actions.choose(w,e,key,p,ctx.events)
		else:
			var group: String = EPISODES[e.id]
			result = STORIES[group].choose(w,e,key,p,ctx.day,ctx.events,threads[group])
		if result != "":
			e.choice = result if e.has("route") or result.begins_with(p.name) else p.name + "决定" + result
			e.erase("pending")
		return result
	return ""


static func _describe(_ctx: Dictionary, tip: String) -> String:
	return tip


static func _episode_story(w: World, e: Dictionary) -> Dictionary:
	var r: Dictionary = e.entry
	var options := []
	for o in r.options:
		options.append({"label":o.label, "gold":int(o.get("gold",0)), "tip":_describe.bind(o.tip), "do":respond.bind(o.key)})
	var face: String = r.who if w.living.has(r.who) else w.by_id[r.county].lord
	if r.has("decision_by") and w.living.has(r.decision_by) and r.get("route","")!="defend":
		face = r.decision_by
	var item: Dictionary = by_id[r.id]
	var lines := [date_text(item) + "，" + w.by_id[r.county].name + "。"]
	var status: String = r.result
	if not status.ends_with("。") and not status.ends_with("？"):
		status += "。"
	lines.append(status)
	if r.scene != "":
		lines.append(r.scene)
	return {"id":"chronicle_" + item.id, "title":r.title, "text":"\n".join(lines), "history":item.fact, "face":face,
		"options":options, "ctx":{"w":w, "me":w.me(), "day":e.day, "entry":r, "county":r.county, "events":[]}}


## 仅在打完仗或攻下城时留下一笔，不做每日全图扫描。
func battle(w: World, ev: Dictionary) -> void:
	traces[ev.loc] = {"kind":"battle", "day":ev.day, "winner":ev.winner, "loser":ev.loser}
	if not w.people.has(ev.winner):
		return
	for r in _fronts.get(int(ev.war), []):
		r.field = ev.loc
		r.battle = "%s在%s获胜，双方损失 %d 人。" % [w.people[ev.winner].name, w.by_id[ev.loc].name, ev.lost_w + ev.lost_l]


func sheltered(war: Dictionary, county: String, day := 0, realm := "") -> bool:
	for r in _fronts.get(int(war.get("id",-1)), []):
		if r.get("shelter",false) and r.county == county:
			return true
	var watch: Dictionary=threads.get("watch",{}).get(county,{})
	return day>0 and watch.get("owner","")==realm and int(watch.get("until",0))>day


func siege(w: World, war: Dictionary, c: Dictionary, by: String, previous: String, day: int, lost: float, sheltered_here: bool) -> void:
	traces[c.id] = {"kind":"siege", "day":day, "winner":by, "loser":previous}
	for r in _fronts.get(int(war.get("id",-1)), []):
		var note := "疏散使聚落损失减半。" if sheltered_here else ""
		r.siege = "%s攻下%s，繁荣下降 %.1f。%s" % [w.people[by].name, c.name, lost, note]


func _init() -> void:
	if data.is_empty():
		data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		var regional: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regional_history.json"))
		var japan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/japan_history.json"))
		regional.events.append_array(japan.events)
		regional.sources.merge(japan.sources)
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


func restore(saved: Array, day: int, history := {}) -> void:
	entries = saved.filter(func(e: Dictionary) -> bool: return by_id.has(e.id))
	reports = history.get("reports", {})
	traces = history.get("traces", {})
	threads = history.get("threads", {})
	_fronts.clear()
	_pending.clear()
	for e in entries:
		_index_record(e)
		if e.get("pending", false) and e.choice == "":
			_pending.append(e)
	cursor = 0
	while cursor < timeline.size() and timeline[cursor].at <= day:
		cursor += 1


## 只在读档时重建待答事项。沿用出题时的条目，不重算影响，也不替玩家补选。
func resume_pending(w: World, events: Array) -> void:
	if _pending.is_empty() or w.rules.timeline != "historical":
		return
	var p := w.me()
	for r in _pending:
		if not r.get("pending",false) or r.choice != "":
			continue
		var valid := p != null and p.alive and w.by_id.has(r.county)
		if valid:
			if r.has("active"):
				valid = _eligible(w, r, p)
			else:
				valid = w.by_id[r.county].holder == w.realm_of_person(p)
		if not valid:
			r.erase("pending")
			continue
		events.append({"type":"chronicle", "entry":r, "local":r.county, "day":int(r.day)})
	_pending.clear()


## 各地进度取决于当天实际掌权者。旧档、调试跳年和同日重复调用都不会补发过去的事。
func on_day(w: World, day: int, events: Array) -> void:
	if w.rules.timeline != "historical" and w.rules.wars != "on":
		return
	if w.rules.timeline == "historical" and threads.has("orders"):
		Actions.tick(w,day,events)
	if not _pending.is_empty():
		resume_pending(w, events)
	while cursor < timeline.size() and timeline[cursor].at <= day:
		var item: Dictionary = timeline[cursor]
		cursor += 1
		if item.at != day:
			continue
		if String(item.id).begins_with("black_death") and w.rules.black_death != "timeline":
			continue
		if item.has("region") and item.region == "west" and w.atlas.revision == 0:
			continue
		if not item.places.all(func(id: String) -> bool: return w.by_id.has(id)):
			continue
		if w.rules.timeline == "historical":
			if EPISODES.has(item.id):
				_episode(w, item, day, events)
			else:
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
	var route: String = Routes.BY_ID[item.id]
	if route not in ["founding", "epidemic"]:
		var e := {"id":item.id, "who":actor.id if actor != null else "", "realm":w.realm_name(local.holder),
			"county":local.id, "day":day, "title":item.title, "scene":item.scene, "result":"", "choice":"",
			"active":true, "options":[], "route":route, "war":-1, "peace":""}
		if route == "defend" and w.rules.wars == "on":
			_conflict(w,item,actor,day,e,events)
		if item.id=="sheep":
			# 宣读牧场旧例先缓和争端，是否修改契约仍要另议。
			_apply(w,local,[0,0,2,0])
		if item.kind == "famine":
			for place in item.places:
				_apply(w,w.by_id[place],EFFECTS.famine)
		if item.has("region") and local.occupier=="" and item.kind in ["school","trade","abbey","fort"]:
			e.study = _workshop(w, local.folk, day, events, e.route)
		Actions.prepare(w,item,e)
		if e.get("study","") != "":
			e.result += e.study
		entries.append(e)
		_index_record(e)
		_dispatch(w,e,day,events)
		return
	var affected := {}
	var mine: Dictionary = {}
	var me := w.me()
	var rid := w.realm_of_person(me) if me != null and me.alive else ""
	var gain: Array = EFFECTS[item.kind]
	var relief := []
	for id in item.places:
		var c: Dictionary = w.by_id[id]
		if c.holder == rid and (mine.is_empty() or c.lord == w.player):
			mine = c
		if item.kind not in ["opening", "settlement"]:
			_apply(w, c, gain)
		if item.kind=="plague":
			var name := "黑死病" if String(item.id).begins_with("black_death") else "大疫"
			w.memory.strike(id,3 if name == "黑死病" else 2,true,name,true,day)
			var k := w.ruler(c.holder)
			if c.holder != rid and k.id != w.player and w.memory.relief(k,c.id).ok:
				relief.append(k.name+"在"+c.name+"开仓赈济")
		if affected.has(c.lord):
			continue
		affected[c.lord] = true
		var lord: Person = w.people[c.lord]
		lord.prestige += gain[3]

	var record := {"id":item.id, "who":actor.id if actor != null else "", "realm":w.realm_name(local.holder),
			"result":_effect_text(item.kind, gain), "choice":"", "war":-1, "peace":""}
	if not relief.is_empty():
		record.choice = "，".join(relief)
		if not mine.is_empty():
			record.result += "，" + record.choice
			record.choice = ""
	entries.append(record)
	if item.kind != "opening":
		if not mine.is_empty() and item.kind not in QUIET:
			record.pending = true
			record.day = day
			record.county = mine.id
		events.append({"type":"chronicle", "day":day, "entry":record, "local":mine.get("id","")})


## 查本地传授的内容与这次事件是否相符。只给本来就快完成的旧课题保留收尾机会。
func _workshop(w: World, folk: String, day: int, events: Array, route := "") -> String:
	var cu := w.cultures
	if not cu.all.has(folk):
		return ""
	var x: Dictionary = cu.all[folk]
	var eligible := cu.learnable(folk).filter(func(i: String) -> bool: return Cultures.INVENTIONS[i].has("line"))
	if eligible.is_empty():
		return ""
	var inv:=Actions.Works.subject(eligible,route,x.focus)
	if inv=="" and route in ["press","academy","books","science","language"]:
		for tech in eligible:
			if float(x.progress.get(tech,0.0))>=88.0:
				inv=tech
				break
	if inv=="":
		return ""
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
		"plague": parts.append("疫区内的人可能染病")
		"famine": parts.append("健康受损一年")
		"tribute": parts.append("交银至多6")
	return "，".join(parts)


func _conflict(w: World, item: Dictionary, actor: Person, day: int, record: Dictionary, events: Array) -> void:
	var target: Dictionary = w.by_id[item.places[0]]
	var defender := w.ruler(target.holder)
	if item.kind == "landing" and actor != null and actor.id != w.player and not w.is_landed(actor) and actor.prisoner_of == "" and not w.warfare.is_at_war(actor.id):
		var host := {"realm":target.holder, "counties":[target.id], "leader":actor.id, "kind":"landing",
				"members":[], "label":item.title}
		record.war = w.warfare.next_id
		w.warfare.start_uprising(host, defender, actor, HOSTS[item.id], day, events)
		record.result = "%s率 %d 人争夺王位" % [actor.name, HOSTS[item.id]]
	elif item.kind == "march":
		var other: Dictionary = w.by_id[item.places[1]]
		var attacker := w.ruler(other.holder)
		if attacker == defender:
			record.result = "两地同属一国，没有交战"
			return
		if attacker.id == w.player:
			record.result = "边关告急，出兵由你定夺"
			return
		if w.frontier.partners(attacker.realm, defender.realm) or w.warfare.truce_until(attacker.realm,defender.realm)>day:
			record.result = "两国仍在停战期内"
			return
		if w.warfare.friendly(attacker.id, defender.id) or w.warfare.hostile(attacker.id, defender.id) or attacker.prisoner_of != "":
			record.result = "双方受战局牵制，边境动荡"
			return
		record.war = w.warfare.next_id
		w.warfare.declare(attacker, {"cb":"conquest", "target":target.id, "targets":[target.id],
				"claimant":"", "cost":0.0, "label":item.title, "defender":defender.id, "ok":true}, day, events, true)
		record.result = "%s向%s进军" % [w.realm_name(other.holder), target.name]


func conclude(war_id: int, result: String) -> void:
	_fronts.erase(war_id)
	for e in entries:
		if int(e.war) == war_id:
			e.peace = {"attacker":"进攻方获胜","defender":"守方获胜","white":"双方讲和","bought":"赎金换和"}.get(result, "战事终止")
			e.erase("pending")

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
	if ctx.entry.has("active"):
		return ctx.w.chronicle._decide(ctx, key)
	if key == "疫年赈济":
		var game: World = ctx.w
		if game.me() != ctx.me or not ctx.me.alive:
			return ""
		var at: String = ctx.county
		var wave: Dictionary = game.memory.s.sick.get(at,{})
		if int(wave.get("since",0)) > int(ctx.day) or not game.memory.affected(at):
			return "当时的疫情已过"
		var paid: bool = game.memory.s.aid.has(at)
		if not paid:
			var aid := game.memory.relief(ctx.me, at)
			if not aid.ok:
				return aid.text
		ctx.entry.erase("pending")
		ctx.entry.choice = "%s在%s开仓赈济" % [ctx.me.name,game.by_id[at].name]
		return "当地已收到赈济" if paid else "花 7 金币开仓赈济，民心 +10，繁荣 +2"
	var v: Array = RESPONSES[key]
	var m: Person = ctx.me
	if not m.alive or (v[0] > 0 and m.gold < v[0]):
		return ""
	var w: World = ctx.w
	var c: Dictionary = w.by_id[ctx.county]
	if c.holder != w.realm_of_person(m) or w.me() != m:
		return ""
	ctx.entry.erase("pending")
	m.gold -= v[0]
	m.prestige += v[4]
	w.chronicle._apply(w, c, v.slice(1))
	if key == "增援":
		c.garrison = minf(w.warfare.max_garrison(c), c.garrison + 120.0)
	ctx.entry.choice = "%s在%s选择%s" % [m.name, c.name, key]
	return _tip(ctx, key)


static func story(w: World, e: Dictionary) -> Dictionary:
	if e.entry.has("active"):
		return _episode_story(w, e)
	var item: Dictionary = by_id[e.entry.id]
	var options := []
	var pair: Array = CHOICES[_group(item.kind)]
	for i in 2:
		var k: String = pair[2 + i]
		if i == 0 and item.kind == "plague":
			var paid: bool = w.memory.s.aid.has(e.local)
			var why := w.memory.aid_problem(w.me(), e.local)
			if (why == "" or why == "需要 7 金币" or paid) and int(w.memory.s.sick.get(e.local,{}).get("since",0)) <= int(e.day):
				options.append({"label":"赈济已拨付" if paid else "开仓赈济", "gold":0 if paid else 7,
					"tip":func(_ctx: Dictionary) -> String: return "不再扣款" if paid else "花 7 金币，民心 +10，繁荣 +2，灾期缩至最多 45 天",
					"do":respond.bind("疫年赈济")})
			continue
		options.append({"label":pair[i], "gold":RESPONSES[k][0], "tip":_tip.bind(k), "do":respond.bind(k)})
	var face: String = e.entry.who
	if not w.living.has(face):
		face = w.by_id[e.local].lord
	var text := "%s，%s。\n%s\n%s。" % [date_text(item), w.by_id[e.local].name, item.scene, e.entry.result]
	return {"id":"chronicle_" + item.id, "title":item.title, "text":text, "history":item.fact, "face":face,
			"options":options, "ctx":{"w":w, "me":w.me(), "day":e.day, "entry":e.entry, "county":e.local, "events":[]}}
