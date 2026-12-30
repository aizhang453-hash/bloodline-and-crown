extends RefCounted
## 长安的政令随朝廷传下去。湖区的战损随地点，换了领主也能接手修复。
const YEAR := GameDate.YEAR_DAYS
const WATERWAY := ["west_lake", "sambor"]


static func evaluate(w: World, item: Dictionary, day: int, _events: Array, state: Dictionary) -> Dictionary:
	match item.id:
		"rh_875_changan":
			return _petition(w, item, day, state)
		"rh_881_changan":
			return _court(w, state)
		"rh_1177_west_lake":
			return _boats(w, day, state)
		"rh_1181_west_lake":
			return _works(w, item, day, state)
	return _report("此地没有相关记事")


static func _report(reason: String) -> Dictionary:
	return {"active":false, "result":reason}


static func _option(key: String, label: String, tip: String, gold := 0) -> Dictionary:
	return {"key":key, "label":label, "tip":("花 %d 金币，" % gold if gold > 0 else "") + tip, "gold":gold}


static func _held(w: World, c: Dictionary) -> bool:
	return w.realms.has(c.holder) and c.occupier == "" and w.warfare.controller(c) == w.ruler(c.holder).id


static func _fighting(w: World, c: Dictionary) -> String:
	if w.warfare.sieges.has(c.id):
		return "守军正遭围攻"
	for b in w.warfare.battles.values():
		if b.loc == c.id:
			return "境内正在交战"
	for a in w.warfare.armies.values():
		if a.loc == c.id and a.has("raid") and a.raid.goal == c.id and int(a.raid.need) > 0:
			return "劫掠者正在搜掠"
	return ""


static func _safe(w: World, c: Dictionary) -> bool:
	return _held(w, c) and _fighting(w, c) == ""


static func _guest(w: World, item: Dictionary, c: Dictionary, day: int) -> String:
	var guest := w.chronicle._actor(w, item, c, day)
	return guest.id if guest != null else ""


static func _petition(w: World, item: Dictionary, day: int, state: Dictionary) -> Dictionary:
	var c: Dictionary = w.by_id.changan
	if not _safe(w, c) or w.orient.s.mandate != c.holder or w.realms[c.holder].capital != c.id:
		return _report("长安已不能受理盐户的呈状")
	var ruler := w.ruler(c.holder)
	if ruler.prisoner_of != "":
		return _report("朝廷之主被俘，呈状未递入宫中")
	state.salt = {"realm":c.holder, "policy":"", "day":day}
	var unrest: bool = c.mood < 0 or c.control < 60 or w.orient.s.authority < 40
	return {"active":true, "title":"盐户联名上书", "ruler_only":true, "who":_guest(w, item, c, day),
			"result":"关中人心不稳，盐户聚在城门外" if unrest else "盐户托人递来减税的联名状",
			"scene":"押运粮车的脚夫也在状上按了手印。京兆府请朝廷决定，先减免杂税，还是先查沿路关卡。",
			"options":[_option("remit", "减免沿途杂税", "长安民心 +10。直管市场可减一个百分点的市税，日后入蜀能省下筹粮费", 10),
					_option("inspect", "派人巡查关卡", "长安掌控 +4，不调动军队")],
			"ai":"remit" if unrest and ruler.gold >= 10 else "inspect"}


## 失守只指实际占领，或在这段时间破城后易主。尚在围城、和平割让都不等于出逃。
static func _court_status(w: World, salt: Dictionary) -> String:
	var rid: String = salt.realm
	var c: Dictionary = w.by_id.changan
	if not w.realms.has(rid) or w.ruler(rid).prisoner_of != "":
		return "原朝廷已散或君主被俘，车驾不能启程"
	if c.holder == rid:
		if w.realms[rid].capital != c.id:
			return "朝廷早已另择治所"
		if _held(w, c):
			if _fighting(w, c) != "":
				return "长安仍在守城，车驾尚未离京"
			return "court"
		if c.occupier == "":
			return "长安由地方势力掌控，未见破城的战报"
	elif int(c.scar_until) - Land.SCAR_YEARS * YEAR < int(salt.day):
		return "长安已经易主，未见破城的战报"
	if not w.ruler(rid).journey.is_empty():
		return "长安失守，君主已在外地，车驾无法从京中启程"
	var shu: Dictionary = w.by_id.chengdu
	if shu.holder != rid or not _safe(w, shu):
		return "长安失守，成都无法接应，车驾去向未定"
	return "refuge"


static func _court(w: World, state: Dictionary) -> Dictionary:
	if not state.has("salt"):
		return _report("本朝没有收到早年的盐户呈状")
	var salt: Dictionary = state.salt
	var status := _court_status(w, salt)
	var helped: bool = salt.policy == "remit"
	var prior := "早年减征的盐户送来了粮册。" if helped else ("巡查关卡的官员送来了驿路图。" if salt.policy == "inspect" else "当年盐户的呈状仍未批复。")
	if status == "court":
		return {"active":true, "title":"长安议政", "result":prior + "长安仍由朝廷掌管，百官在京议政。"}
	if status != "refuge":
		return _report(status)
	var cost := 4 if helped else 8
	return {"active":true, "county":"chengdu", "ruler_only":true, "title":"蜀道上的车驾", "result":"长安失守，成都仍能接应朝廷",
			"scene":prior + "成都府腾出了官署。要在蜀中暂设行在，还是由各道就地理事？",
			"options":[_option("refuge", "入蜀，在成都暂设行在", "成都掌控 +6，民心 +3。保留原有都城", cost),
					_option("stay", "留在关中，各道就地理事", "不动用府库，不迁都")],
			"ai":"refuge" if w.ruler(w.by_id.chengdu.holder).gold>=cost else "stay"}


## 既有的创伤和劫掠期限都写入存档。只据真实受创日期判断，民心低或繁荣差不算受袭。
static func _damaged(c: Dictionary, since: int, day: int, walls := false) -> bool:
	var scar := int(c.scar_until)
	var sack := scar - Land.SCAR_YEARS * YEAR
	if scar > day and sack >= since and sack <= day:
		return true
	var until := int(c.get("raid_until", 0))
	var raid := until - Raids.YEARS * YEAR
	return not walls and until > day and raid >= since and raid <= day


static func _threat(w: World, c: Dictionary, since: int, day: int) -> String:
	if c.occupier != "":
		return "守军已经失守"
	var fighting := _fighting(w, c)
	if fighting != "":
		return fighting
	if _damaged(c, since, day):
		return "岸边仍留有战损"
	var trace: Dictionary = w.chronicle.traces.get(c.id, {})
	if not trace.is_empty() and int(trace.day) >= since and int(trace.day) <= day:
		return "不久前有过交战"
	return ""


static func _boats(w: World, day: int, state: Dictionary) -> Dictionary:
	# 即使年初风平浪静，此后四年也可能真正发生袭击。这里仅记观察起点。
	state.lake = {"since":day, "boats":""}
	var reports := []
	var site := ""
	for id in WATERWAY:
		var c: Dictionary = w.by_id[id]
		var what := _threat(w, c, day - YEAR, day)
		if what.is_empty():
			continue
		reports.append(c.name + what)
		if site == "" and _held(w, c):
			site = id
	if reports.is_empty():
		return _report("西湖岸与三坡都未接到遇袭的消息")
	var result := "，".join(reports)
	if site == "":
		return {"active":true, "result":result}
	return {"active":true, "county":site, "result":result,
			"scene":"渡口的船户来报，沿岸的粮船和工匠用的小舟还系在一处。要不要拨款把船具转移到内港？",
			"options":[_option("boats", "安置船户，转移船具", "当地民心 +6。此地日后若需疏浚水道，少花 4 金币", 5),
					_option("watch", "交给渡口轮班守望", "不另拨款")],
			"ai":"boats" if w.ruler(w.by_id[site].holder).gold >= 12 else "watch"}


static func _works(w: World, item: Dictionary, day: int, state: Dictionary) -> Dictionary:
	if not state.has("lake"):
		return _report("没有早年的湖区记录，未征发工役")
	var lake: Dictionary = state.lake
	var blocked := false
	for id in WATERWAY:
		if not w.by_id.has(id):
			continue
		var c: Dictionary = w.by_id[id]
		if not _damaged(c, int(lake.since) - YEAR, day):
			continue
		if not _safe(w, c) or w.ruler(c.holder).prisoner_of != "":
			blocked = true
			continue
		var walls: bool = id == "west_lake" and _damaged(c, int(lake.since) - YEAR, day, true)
		var saved: bool = lake.boats == id
		var options := []
		if walls:
			options.append(_option("walls", "修补旧城城墙", "当地掌控 +8，补充驻军至多 100 人", 12))
		options.append(_option("canal", "整治受损水道", "当地繁荣 +3，民心 +5", 4 if saved else 8))
		options.append(_option("defer", "暂缓工役", "不征钱粮，任其逐步恢复"))
		var ruler := w.ruler(c.holder)
		var ai := "defer"
		if walls and c.control < 70 and ruler.gold >= 24:
			ai = "walls"
		elif ruler.gold >= 16:
			ai = "canal"
		return {"active":true, "title":"湖区的修复工程", "county":id, "who":_guest(w, item, c, day),
				"result":c.name + ("旧城破损，水道也需清理" if walls else "的水道尚有战损"),
				"scene":("当年安置的船户把船具送回渡口，愿意出力。" if saved else "") + "工匠带来了清单，请当地领主决定是否开工。",
				"options":options, "ai":ai}
	return _report("受损的地方还不能开工" if blocked else "湖区没有待修的战损，未征发工役")


static func choose(w: World, entry: Dictionary, key: String, p: Person, day: int, _events: Array, state: Dictionary) -> String:
	if p == null or not p.alive or p.prisoner_of != "" or not w.by_id.has(entry.county):
		return ""
	var c: Dictionary = w.by_id[entry.county]
	if not _held(w, c) or (p.id != c.lord and p.realm != c.holder):
		return ""
	if entry.id in ["rh_875_changan", "rh_881_changan"] and p != w.ruler(c.holder):
		return ""
	var cost := -1
	for opt in entry.options:
		if opt.key == key:
			cost = int(opt.gold)
			break
	if cost < 0 or (cost > 0 and p.gold < cost):
		return ""
	var text := ""
	match entry.id:
		"rh_875_changan":
			if c.holder != state.salt.realm or w.orient.s.mandate != c.holder or _court_status(w, state.salt) != "court":
				return ""
			state.salt.policy = key
			if key == "remit":
				w.chronicle._apply(w, c, [0, 0, 10])
				text = "减免盐户杂税，商户答应协助筹粮"
				if w.trade.hubs.get(c.duchy,"")!="" and w.trade.toll_problem(p,c.duchy)=="" and w.trade.tolls[c.duchy]>0:
					text+="，"+w.trade.set_toll(p,c.duchy,int(w.trade.tolls[c.duchy])-1).text
			else:
				w.chronicle._apply(w, c, [0, 4, 0])
				text = "派人巡查长安沿途关卡"
		"rh_881_changan":
			if _court_status(w, state.salt) != "refuge":
				return ""
			if key == "refuge":
				w.chronicle._apply(w, c, [0, 6, 3])
				text = "入蜀，在成都暂设行在，都城未改"
			else:
				text = "留在关中，命各道就地理事"
		"rh_1177_west_lake":
			if _threat(w, c, int(state.lake.since) - YEAR, day) == "":
				return ""
			if key == "boats":
				state.lake.boats = c.id
				w.chronicle._apply(w, c, [0, 0, 6])
				text = "安置船户，转移船具"
			else:
				text = "交给渡口轮班守望"
		"rh_1181_west_lake":
			if not _safe(w, c) or not _damaged(c, int(state.lake.since) - YEAR, day, key == "walls"):
				return ""
			if key == "walls":
				var cap := w.warfare.max_garrison(c)
				c.garrison += clampf(cap - c.garrison, 0, 100)
				w.chronicle._apply(w, c, [0, 8, 0])
				text = "修补旧城城墙"
			elif key == "canal":
				w.chronicle._apply(w, c, [3, 0, 5])
				text = "整治受损水道"
			else:
				text = "暂缓工役"
		_:
			return ""
	p.gold -= cost
	return "%s%s。" % [text, "，花费 %d 金币" % cost if cost > 0 else ""]
