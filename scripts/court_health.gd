extends RefCounted
## 入郡时预警，随后逐日判断。生死仍由 World 每月结算。
const D := preload("res://scripts/ailments.gd")
const FEE := 3
const SHELTER := 15
const TAG := "outbreak"
var w: World


func _init(world: World) -> void:
	w = world


func busy() -> bool:
	var s := w.memory.s
	return not s.sick.is_empty() or not s.exposed.is_empty() or not s.patients.is_empty() or not s.shelter.is_empty()


func record(text: String, who := "", at := "") -> void:
	var log: Array = w.memory.s.journal
	log.push_front({"day":w.today, "text":text, "who":who, "at":at})
	if log.size() > 36:
		log.pop_back()


func illness(q: Person) -> Dictionary:
	if q != null and q.alive:
		for c in q.conditions:
			if c.get("kind","") == TAG and int(c.until) > w.today:
				return c
	return {}


## 旧档中的普通疾病只有文字和期限。落马受伤和饥荒不按疫病诊治。
func complaint(q: Person) -> Dictionary:
	var current := illness(q)
	if not current.is_empty() or q == null or not q.alive:
		return current
	for c in q.conditions:
		if int(c.until) > w.today and (c.get("kind","") == "illness" or c.text in ["大病了一场","咳嗽","咳嗽拖成了重病"]):
			return c
	return {}


## 领地之外只提示相邻且尚未平息的疫情。与每月扩散共用领地的邻接表。
func nearby(h: Person, source: String) -> String:
	var s := w.memory.s
	if not w.memory.affected(source) or s.aid.has(source) or int(s.sick[source].level) <= 0:
		return ""
	for id in w.by_id[source].neighbors:
		if s.sick.has(id) or (s.safe.get(id,0)>w.today and not s.recent_local.get(id,false)):
			continue
		var c: Dictionary = w.by_id[id]
		if c.lord == h.id or (h.realm != "" and c.holder == h.realm):
			return id
	return ""


func alert(h: Person) -> Dictionary:
	if h == null or not h.alive or not busy():
		return {}
	var s := w.memory.s
	var patients := 0
	var warned := 0
	var local := 0
	var adjacent := 0
	for x in s.patients.values():
		if x.viewer == h.id:
			patients += 1
	for x in s.exposed.values():
		if x.viewer == h.id:
			warned += 1
	for id in s.sick:
		var c: Dictionary = w.by_id[id]
		if c.lord == h.id or (h.realm != "" and c.holder == h.realm):
			local += 1
		elif nearby(h,id) != "":
			adjacent += 1
	if patients + warned + local + adjacent == 0:
		return {}
	return {"count":maxi(patients + warned,local+adjacent),"tab":1 if patients+warned > 0 else 0,
		"tip":"辖地疫区 %d 处，邻近 %d 处，家中预警 %d 人，患病 %d 人。查看照护与赈济" % [local,adjacent,warned,patients]}


func exposed(q: Person) -> Dictionary:
	if q == null or not q.alive:
		return {}
	var x: Dictionary = w.memory.s.exposed.get(q.id,{})
	if x.is_empty() or not w.memory.affected(x.at) or int(w.memory.s.sick[x.at].get("since",-1)) != int(x.wave):
		return {}
	return x


func _key(h: Person) -> String:
	return "r:" + h.realm if h.realm != "" else "p:" + h.id


func shelter(h: Person) -> Dictionary:
	if h == null or not h.alive:
		return {}
	var x: Dictionary = w.memory.s.shelter.get(_key(h),{})
	if x.is_empty() or int(x.until) <= w.today or not w.memory.affected(x.at) or w.memory.s.sick[x.at].get("local",false) or w.activities.home(h) != x.at:
		return {}
	return x


func refuge_problem(h: Person) -> String:
	if h == null or not h.alive or h.hostage_of != "" or h.prisoner_of != "":
		return "暂时不能主持家事"
	if not shelter(h).is_empty():
		return "正在暂避"
	var at := w.activities.home(h)
	if not w.memory.affected(at):
		return "居所不在疫区"
	if w.memory.s.sick[at].get("local",false):
		return "地方疾患无需闭门，可赈济或安排照护"
	if not h.journey.is_empty() or w.east.travelling(h) or not w.activities.current(h).is_empty() or w.warfare._commanding(h.id) or not w.service.camp(h).get("job",{}).is_empty():
		return "回到居所后才能闭门"
	if h.prestige < SHELTER:
		return "需要 %d 威望" % SHELTER
	return ""


func retreat(h: Person) -> Dictionary:
	var why := refuge_problem(h)
	if why != "":
		return Regencies.result(false,why)
	var at := w.activities.home(h)
	var until := mini(w.today+90, int(w.memory.s.sick[at].end))
	h.prestige -= SHELTER
	w.memory.s.shelter[_key(h)] = {"at":at, "until":until}
	var line: String = "在" + w.by_id[at].name + "闭门暂避至" + GameDate.text(until)
	if h == w.me():
		record(line,h.id,at)
	return Regencies.result(true,line)


func reopen(h: Person) -> Dictionary:
	if shelter(h).is_empty():
		return Regencies.result(false,"当前没有闭门暂避")
	w.memory.s.shelter.erase(_key(h))
	if h == w.me():
		record("结束闭门暂避",h.id,w.activities.home(h))
	return Regencies.result(true,"已恢复往来")


func _local(q: Person, h: Person, at: String, field: Dictionary) -> bool:
	if q == null or h == null or not q.alive or not h.alive or q.prisoner_of != "" or not q.journey.is_empty() or field.has(q.id):
		return false
	return w.memory.locations.keeper(q) == h and w.activities.home(h) == at and w.memory.locations.place(q, field) == at


func protected_at_home(q: Person) -> bool:
	if w.memory.s.shelter.is_empty() or q == null or not q.alive:
		return false
	var h := w.memory.locations.keeper(q)
	var x := shelter(h)
	return not x.is_empty() and _local(q,h,x.at,w.memory.locations.armies())


func officer(h: Person, job: String, at: String, field: Dictionary) -> Person:
	if h == null or not h.alive or w.household.off or w.activities.home(h) != at:
		return null
	for doc in w.household.holders(h, job):
		if doc.alive and doc.prisoner_of == "" and doc.hostage_of == "" and doc.journey.is_empty() and not field.has(doc.id) and not w.east.travelling(doc) and complaint(doc).is_empty() and w.memory.locations.place(doc,field) == at:
			return doc
	return null


func _assigned(x: Dictionary, doc: Person) -> bool:
	return doc != null and x.get("doctor","") == doc.id


func attending(doc: Person) -> Person:
	if doc == null:
		return null
	for id in w.memory.s.exposed:
		if _assigned(w.memory.s.exposed[id], doc) and w.living.has(id):
			return w.living[id]
	return null


## 统一把收益展示成当前疫势下的 30 日等效风险，逐日按当天条件重算。
func estimate(q: Person, at: String, field: Dictionary) -> Dictionary:
	var m := w.memory
	if not m.affected(at) or q == null or not q.alive:
		return {"chance":0,"parts":[]}
	var intensity: int = m.plagues.pressure(at).value
	var base := 4 + roundi(0.72*intensity)
	var parts := [["当地疫势",base]]
	var h := m.locations.keeper(q)
	if m.s.aid.has(at):
		parts.append(["已开仓", -12])
	if _local(q,h,at,field):
		if not shelter(h).is_empty() and not m.s.sick[at].get("local",false):
			parts.append(["闭门暂避",-20])
		var doc := officer(h,"physician",at,field)
		if doc != null and doc != q and m.plagues.watch(at) != doc:
			parts.append(["宫廷医师", -2 * w.household.level(h,"physician")])
			if _assigned(exposed(q),doc):
				parts.append(["专人照护",-15])
		if q.age(w.today) < 10 and officer(h,"nurse",at,field) != null:
			parts.append(["奶妈照看",-w.household.level(h,"nurse")])
	var total := 0
	for part in parts:
		total += int(part[1])
	var chance := clampi(total,1,95)
	return {"chance":chance,"parts":parts,"daily":day_chance(chance)}


static func day_chance(points: int) -> float:
	return 1.0 - pow(1.0 - clampf(points*0.01,0.0,0.99),1.0/30.0)


func care_problem(h: Person, q: Person, field: Dictionary) -> String:
	if h == null or not h.alive or h.prisoner_of != "" or q == null or not q.alive:
		return "无法安排照护"
	var sick := complaint(q)
	var x := exposed(q)
	if sick.is_empty() and x.is_empty():
		return "目前没有需要照护的病情或预警"
	var at := w.activities.home(h)
	if not _local(q,h,at,field):
		return "此人不在本廷"
	if not sick.is_empty() and sick.has("treated"):
		return "这次患病已诊治"
	if sick.is_empty() and x.at != at:
		return "预警已失效"
	var doc := officer(h,"physician",at,field)
	if doc == null:
		return "需要一位在廷的健康医师"
	if doc == q:
		return "医师不能给自己专诊"
	if w.memory.plagues.watch(at) == doc:
		return "请先让主持防疫的医师回廷"
	var current := attending(doc)
	if current != null:
		return "正在照护" + current.name
	if h.gold < FEE:
		return "需要 %d 金币" % FEE
	return ""


func care(h: Person, q: Person) -> Dictionary:
	var field := w.memory.locations.armies()
	var why := care_problem(h, q, field)
	if why != "":
		return Regencies.result(false,why)
	var doc := officer(h,"physician",w.activities.home(h),field)
	h.gold -= FEE
	var sick := complaint(q)
	var line := doc.name + "开始专护" + q.name
	if sick.is_empty():
		var watch := exposed(q)
		watch.doctor = doc.id
	else:
		_treat(sick,doc.id)
		if sick.get("kind","") != TAG:
			sick.kind = "illness"
			w.memory.s.patients[q.id] = {"viewer":h.id, "at":w.activities.home(h), "name":sick.text, "ordinary":true}
		line = doc.name + "已为" + q.name + "诊治"
	if h == w.me():
		record(line,q.id,w.activities.home(h))
	return Regencies.result(true,line)


func _treat(sick: Dictionary, doctor: String) -> void:
	sick.treated = doctor
	var grave := int(sick.get("grade",0)) >= 1
	sick.health = minf(-0.5,float(sick.health)+(0.5 if grave else 1.0))
	sick.until = maxi(w.today+1,int(sick.until)-(20 if grave else 45))


func withdraw(h: Person, q: Person) -> Dictionary:
	var x := exposed(q)
	if x.is_empty() or not x.has("doctor") or not w.living.has(x.doctor) or w.household.job_of(h,w.living[x.doctor]) != "physician":
		return Regencies.result(false,"医师已经离任或照护已结束")
	x.erase("doctor")
	if h == w.me():
		record("撤回对" + q.name + "的专护",q.id,x.at)
	return Regencies.result(true,"已撤回医师")


## 每人在每个郡每天至多一次。无关人物的走动、读档和翻页不影响结果。
func roll(id: String, at: String, wave: int, day: int) -> float:
	return posmod(hash([w.name_seed,day,id,at,wave]),1000000) / 1000000.0


func _notice(line: String, who: String, at: String, ev: Array, announce := true) -> void:
	record(line,who,at)
	if announce:
		ev.append({"type":"ward_news","person":w.player,"text":line})


func _onset(q: Person, x: Dictionary, special: String, ev: Array) -> void:
	var wave: Dictionary = w.memory.s.sick[x.at]
	var name := D.name_of(wave)
	var tier := D.grade(wave)
	var info := D.malady(name,q.age(w.today),tier)
	var c := {"kind":TAG, "at":x.at, "text":name, "grade":tier,"local":wave.get("local",false),
		"health":-float(info.loss), "until":w.today+int(info.days)}
	if special != "":
		_treat(c,special)
	q.conditions.append(c)
	w.memory.s.patients[q.id] = {"viewer":x.get("viewer",""),"at":x.at,"name":name}
	if x.get("viewer","") == w.player and w.player != "":
		var line: String = q.name + "在" + w.by_id[x.at].name + "染上" + name
		line += "，医师已诊治" if special != "" else "，可查看病情"
		_notice(line,q.id,x.at,ev)


func _recover(ev: Array) -> void:
	var patients: Dictionary = w.memory.s.patients
	for id in patients.keys():
		var x: Dictionary = patients[id]
		var q: Person = w.living.get(id)
		if q != null:
			q.conditions = q.conditions.filter(func(c: Dictionary) -> bool: return c.get("kind","") not in [TAG,"illness"] or int(c.until) > w.today)
			if not complaint(q).is_empty():
				continue
			if x.viewer == w.player and w.player != "":
				_notice(q.name + "病愈，健康恢复",id,x.at,ev)
		patients.erase(id)


func on_death(q: Person) -> void:
	var s := w.memory.s
	s.exposed.erase(q.id)
	if s.patients.has(q.id) and s.patients[q.id].viewer == w.player and w.player != "":
		record(q.name + "在病中离世",q.id,s.patients[q.id].at)
	s.patients.erase(q.id)
	s.shelter.erase("p:" + q.id)
	for x in s.exposed.values():
		if x.get("doctor","") == q.id:
			x.erase("doctor")


func _clear(ev: Array) -> void:
	var s := w.memory.s
	for at in s.sick.keys():
		if w.memory.affected(at):
			continue
		if w.by_id.has(at):
			var owner: Dictionary = w.by_id[at]
			if w.me() != null and (owner.lord == w.player or owner.holder == w.me().realm):
				_notice(owner.name + "的疫情已经平息","",at,ev,false)
			s.safe[at] = w.today + 2 * GameDate.YEAR_DAYS
			s.recent_local[at] = s.sick[at].get("local",false)
		for x in s.exposed.values():
			if x.at == at and x.has("doctor") and x.viewer == w.player and w.player != "":
				record("当地疫情平息，医师结束专护","",at)
		s.sick.erase(at)
		s.aid.erase(at)
	for key in s.shelter.keys():
		var h := w.council.owner_of(key)
		if shelter(h).is_empty():
			var at: String = s.shelter[key].at
			s.shelter.erase(key)
			if h != null and h == w.me():
				_notice("闭门暂避结束，已恢复往来",h.id,at,ev)


func _begin(q: Person, at: String, wave: Dictionary, roster: Dictionary, warns: Array) -> void:
	var x := {"at":at,"wave":int(wave.since),"since":w.today,"last":w.today,"viewer":""}
	w.memory.s.exposed[q.id] = x
	if roster.has(q.id):
		x.viewer = w.player
		var label: String = roster[q.id] + " " + q.name
		var line: String = label + "在" + w.by_id[at].name + "遇到" + D.name_of(wave)
		record(line,q.id,at)
		warns.append([label,q.id,at])


func _follow(q: Person, field: Dictionary, ev: Array, due: Array) -> void:
	var s := w.memory.s
	var x: Dictionary = s.exposed[q.id]
	var at: String = x.at
	if exposed(q).is_empty() or not illness(q).is_empty():
		s.exposed.erase(q.id)
		return
	var moved := w.memory.locations.place(q,field) != at
	if x.has("doctor"):
		var h := w.memory.locations.keeper(q)
		var doc := officer(h,"physician",at,field)
		if not _local(q,h,at,field) or not _assigned(x,doc):
			x.erase("doctor")
			if w.player != "" and x.viewer == w.player:
				_notice(q.name + "的专护已中断",q.id,at,ev)
	# 旧版尚在预警期的存档从下一日开始，不追算之前的天数。
	if not x.has("last"):
		x.erase("due")
		x.last = w.today
	if int(x.last)<w.today:
		x.last = w.today
		var chance: float = estimate(q,at,field).daily
		if roll(q.id,at,int(x.wave),w.today) < chance:
			due.append([q,x])
			return
	if moved:
		s.exposed.erase(q.id)
		if x.viewer == w.player and w.player != "":
			record(q.name + "离开" + w.by_id[at].name + "，当地预警解除",q.id,at)


func daily(ev: Array) -> void:
	var m := w.memory
	var s := m.s
	# 即日接手新家主、迁居或迎回人质时，提醒仍指向现在的家人。
	var roster := m.locations.roster(w.me())
	for group: Dictionary in [s.exposed,s.patients]:
		for id in group:
			group[id].viewer = w.player if roster.has(id) else ""
	_recover(ev)
	_clear(ev)
	if s.sick.is_empty():
		s.exposed.clear()
		s.moving.clear()
		return
	var field := m.locations.armies()
	var scan: bool = GameDate.from_day(w.today)[2] == 1
	for wave in s.sick.values():
		if not wave.has("tested"):
			wave.tested = {}
			wave.get_or_add("since", w.today)
			scan = true
	# 同一天的所有人都按点算前的在岗医师计算。
	var due := []
	for id in s.exposed.keys():
		var q: Person = w.living.get(id)
		if q == null:
			s.exposed.erase(id)
		else:
			_follow(q,field,ev,due)
	for pair in due:
		var q: Person = pair[0]
		var x: Dictionary = pair[1]
		s.sick[x.at].tested[q.id] = true
		s.exposed.erase(q.id)
		_onset(q,x,x.get("doctor",""),ev)
	# 新疫区与月初清点各地居民。行程、军队和营地逐日跟踪。
	var check: Array = []
	if scan:
		check = w.living.values()
	else:
		var ids: Dictionary = w.activities.roads.duplicate()
		ids.merge(field)
		ids.merge(s.get("moving",{}))
		ids.merge(w.service.s.camps)
		ids.merge(roster)
		for id in ids:
			if w.living.has(id):
				check.append(w.living[id])
	s.moving = w.activities.roads.duplicate()
	s.moving.merge(field)
	var warns := []
	for q: Person in check:
		if s.exposed.has(q.id) or (s.patients.has(q.id) and not illness(q).is_empty()):
			continue
		var at := m.locations.place(q,field)
		if not s.sick.has(at) or s.sick[at].tested.has(q.id):
			continue
		_begin(q,at,s.sick[at],roster,warns)
	if not warns.is_empty():
		var first: Array = warns.front()
		for item in warns:
			if roster[item[1]] == "继承人":
				first = item
				break
		var where: String = w.by_id[first[2]].name
		var who: String = first[0] + ("等 %d 人" % warns.size() if warns.size() > 1 else "")
		if warns.any(func(item: Array) -> bool: return item[2] != first[2]):
			where += "等地"
		ev.append({"type":"ward_news","person":w.player,"text":"%s传来病讯，%s需留意，短暂停留也有风险" % [where,who]})
