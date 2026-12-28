class_name Regencies
extends RefCounted
## 幼主共治与出境代政。年龄看实际生日，交权不等到下个月。
const YEAR := GameDate.YEAR_DAYS
const LIMIT := 70
const FEE := 25
var w: World
var active := {}       # 领主 -> 在任摄政、权势、下次复核日、议会支持
var designated := {}   # 领主 -> 预先指定的代理人


func _init(world: World) -> void:
	w = world


func to_save() -> Dictionary:
	return {"active":active, "designated":designated}


func from_save(data: Dictionary) -> void:
	active = data.get("active",{}).duplicate(true)
	designated = data.get("designated",{}).duplicate()
	for x in active.values():
		for key in ["start","next","power","review"]:
			x[key] = int(x[key])
	if data.is_empty():
		setup()
	daily([])


func setup() -> void:
	for q in w.living.values():
		if not q.adult(w.today) and w.is_landed(q):
			check(q, [])


static func result(ok: bool, msg: String) -> Dictionary:
	return {"ok":ok,"text":msg}


func current(h: Person) -> Dictionary:
	return active.get(h.id,{}) if h != null else {}


func _notify(h: Person, text: String, ev: Array) -> void:
	if h.id == w.player:
		ev.append({"type":"ward_news","person":h.id,"text":text,"day":w.today})


func council(h: Person, exclude := "") -> Array:
	var pool := []
	for seat in Councils.SEATS:
		var q: Person = w.council.member(h,seat)
		if q != null and q.id != exclude and q != h and q.alive and q.adult(w.today) and q.prisoner_of == "" and not pool.has(q):
			pool.append(q)
	return pool


func eligible(h: Person, q: Person) -> bool:
	if q == null or not q.alive or q == h or not q.adult(w.today) or q.prisoner_of != "" or q.hostage_of != "" or not q.journey.is_empty():
		return false
	if active.has(q.id) or (q.realm != "" and q.realm != h.realm):
		return false
	for id in active:
		if id != h.id and active[id].agent == q.id:
			return false
	return true


func candidates(h: Person) -> Array:
	var pool := []
	var kin := [h.mother,h.father,h.spouse,h.guardian]
	for id in kin:
		var person: Person = w.living.get(id)
		if eligible(h,person) and not pool.has(person):
			pool.append(person)
	for q: Person in council(h) + w.vassals_of(h) + w.siblings_of(h) + w.children_of(h) + w.household.at_court(h):
		if eligible(h,q) and not pool.has(q):
			pool.append(q)
	return pool


func appoint(h: Person, q: Person) -> Dictionary:
	if not h.alive or not w.is_landed(h) or not h.adult(w.today) or active.has(h.id) or not candidates(h).has(q):
		return result(false,"现在不能指定这位摄政")
	designated[h.id] = q.id
	return result(true,"已指定%s代政" % q.name)


func _pick(h: Person, preferred: String) -> String:
	var q: Person = w.living.get(preferred)
	if eligible(h,q) and (not w.is_landed(q) or w.realm_of_person(q) == w.realm_of_person(h)):
		return q.id
	var pool := candidates(h)
	return pool[0].id if not pool.is_empty() else ""


func _abroad(h: Person) -> bool:
	var at: String = h.journey.get("at","")
	if at == "":
		return false
	return not w.by_id.has(at) or w.by_id[at].holder != w.realm_of_person(h)


func _start(h: Person, temporary: bool, ev: Array, preferred := "") -> void:
	var who := _pick(h, preferred if preferred != "" else designated.get(h.id,""))
	active[h.id] = {"agent":who,"trip":temporary,"power":0 if temporary or who == "" else 25,
		"start":w.today,"next":w.today+YEAR,"review":0,"delayed":false,"support":[]}
	var q: Person = w.living.get(who)
	var line := "议会暂时代管政务"
	if q != null:
		line = q.name + ("在出境期间代政" if temporary else "出任摄政")
		w.bonds.pair(h,q,"regency",line,w.today)
	_notify(h,line,ev)


func _end(h: Person, ev: Array, reason: String) -> void:
	var x := current(h)
	var q: Person = w.living.get(x.agent)
	active.erase(h.id)
	if q != null:
		w.bonds.pair(h,q,"regency",reason,w.today)
	_notify(h,reason,ev)


func check(h: Person, ev: Array, preferred := "") -> void:
	if not h.alive or not w.is_landed(h):
		active.erase(h.id)
		designated.erase(h.id)
		return
	var age := h.age(w.today)
	var x := current(h)
	if not x.is_empty() and x.trip and (not _abroad(h) or age < 16):
		_end(h,ev,"出境代政结束")
		x = {}
	if x.is_empty():
		if age < 16 or _abroad(h):
			_start(h,age >= 16,ev,preferred)
		return
	var q: Person = w.living.get(x.agent)
	# 先检查年龄与任职资格。代理人变动不会重算满 18 岁的日期。
	if not x.trip and age >= 16:
		if age >= 18 or not eligible(h,q) or x.power < LIMIT:
			_end(h,ev,"已收回印玺，开始亲政")
			return
		if not x.delayed:
			if not reluctant(h,q,x):
				_end(h,ev,"摄政如约交权，开始亲政")
				return
			x.delayed = true
			w.bonds.pair(h,q,"regency","成年后摄政仍掌印玺",w.today)
			_notify(h,"摄政暂不交权，可在议会谈判或争取支持。最迟 18 岁亲政",ev)
		return
	var lost: bool = x.agent != "" and not eligible(h,q)
	if lost:
		x.agent = ""
		x.support = []
		x.power = 0
		x.review = 0
		x.next = w.today + YEAR
		_notify(h,"原摄政已无法理政",ev)
	if x.agent == "" and (lost or GameDate.from_day(w.today)[2] == 1):
		x.agent = _pick(h,"")
		if x.agent != "":
			q = w.living[x.agent]
			x.power = 0 if x.trip else 25
			w.bonds.pair(h,q,"regency",q.name+"接任摄政",w.today)
			_notify(h,q.name+"接任摄政",ev)
	if not x.trip and q != null and w.today >= x.next:
		x.next = w.today + YEAR
		var gain := 9 if q.has_trait("ambitious") or q.opinion_of(h).total < 0 else 5
		x.power = mini(100,int(x.power)+gain)
		h.prestige += 5
		_notify(h,"摄政办妥一年政务，威望 +5，摄政权势 %d" % x.power,ev)


func reluctant(h: Person, agent: Person, x: Dictionary) -> bool:
	return agent != null and x.power >= LIMIT and (agent.has_trait("ambitious") or agent.opinion_of(h).total < 0 or x.power >= 90)


func daily(ev: Array) -> void:
	for id in active.keys():
		if w.living.has(id):
			check(w.people[id],ev)
		else:
			active.erase(id)
	for id in w.activities.roads:
		var p: Person = w.living.get(id)
		if p != null and not active.has(id) and w.is_landed(p) and _abroad(p):
			check(p,ev)


func on_death(p: Person, heir: Person, ev: Array) -> void:
	var preferred: String = designated.get(p.id,"")
	designated.erase(p.id)
	active.erase(p.id)
	for id in designated.keys():
		if designated[id] == p.id:
			designated.erase(id)
	for id in active.keys():
		if active[id].agent == p.id and w.living.has(id):
			check(w.people[id],ev)
	if heir != null and heir.alive and not heir.adult(w.today):
		check(heir,ev,preferred)


func monthly(ev: Array) -> void:
	for id in active.keys():
		var x: Dictionary = active[id]
		if not x.delayed or not w.living.has(id) or not w.living.has(x.agent):
			continue
		var h: Person = w.living[id]
		if h.age(w.today) >= 18:
			continue
		if id != w.player and h.prestige >= FEE:
			negotiate(h,ev)
			continue
		if h.prestige >= 1:
			h.prestige -= 1
			w.living[x.agent].prestige += 1


func review(h: Person, ev: Array) -> Dictionary:
	check(h,ev)
	var x := current(h)
	if x.is_empty() or x.trip or x.delayed or x.agent == "" or w.today < int(x.review):
		return result(false,"现在无法查账")
	x.review = w.today+YEAR
	x.power = maxi(0,int(x.power)-15)
	h.add_stress(10)
	w.bonds.pair(h,w.people[x.agent],"regency","与摄政核对账目",w.today)
	return result(true,"摄政权势降至 %d，压力 +10" % x.power)


func negotiate(h: Person, ev: Array) -> Dictionary:
	check(h,ev)
	var x := current(h)
	if not x.get("delayed",false) or h.prestige < FEE:
		return result(false,"尚不能议定交权")
	h.prestige -= FEE
	var q: Person = w.living[x.agent]
	q.prestige += FEE
	q.remember(h.id,"体面交权",15,w.today+5*YEAR,true)
	_end(h,ev,"谈妥交权，开始亲政")
	return result(true,"赠予前摄政 25 威望，收回印玺")


func backing(h: Person) -> Dictionary:
	var x := current(h)
	var pool := council(h,x.get("agent",""))
	var yes := 0
	for q: Person in pool:
		if x.get("support",[]).has(q.id):
			yes += 1
	return {"members":pool, "need":pool.size()/2+1, "yes":yes}


func persuade(h: Person, q: Person, ev: Array) -> Dictionary:
	check(h,ev)
	var x := current(h)
	var votes := backing(h)
	if not x.get("delayed",false) or not votes.members.has(q) or x.support.has(q.id):
		return result(false,"不能争取这张票")
	x.support.append(q.id)
	h.add_stress(10 if q.opinion_of(h).total >= 0 else 20)
	w.bonds.pair(h,q,"regency","在议会支持亲政",w.today)
	if int(votes.yes)+1 >= votes.need:
		_end(h,ev,"议会过半支持，开始亲政")
		return result(true,"议会支持你收回了印玺")
	return result(true,"%s同意支持你" % q.name)
