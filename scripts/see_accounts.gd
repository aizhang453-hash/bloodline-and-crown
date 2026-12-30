extends RefCounted
## 账本跟着教座。旧档的合计教产只在分账时读取，以后仅为汇总。
const YEAR := GameDate.YEAR_DAYS
const LIMIT := 50
const DONATION := 5
const SHARE := 4
const SEATS := {"rome":"罗马", "canterbury":"坎特伯雷", "east":"东方教座"}
const PROJECTS := {
	"relief":["开设施济院", 8, "民心 +15，繁荣 +2，虔诚 +20，一年内抵御疫病 +6", "wheat"],
	"schools":["设立学舍", 10, "繁荣 +5，掌控 +5，虔诚 +10", "book"]
}
var w: World


func _init(world: World) -> void:
	w = world


func _total() -> void:
	var s := w.synod.s
	s.funds = 0
	for key in s.accounts:
		s.funds += int(s.accounts[key].balance)


func prepare() -> void:
	var s := w.synod.s
	if s.sees.is_empty():
		return
	if s.accounts.is_empty():
		var old := int(s.funds)
		var seats := SEATS.keys()
		for i in seats.size():
			var cash := old / seats.size() + (1 if i < old % seats.size() else 0)
			s.accounts[seats[i]] = {"balance":cash, "ledger":[[w.today, cash, cash, "期初教产"]]}
	if int(s.year) == 0:
		s.year = GameDate.from_day(w.today)[0]
	_total()


func balance(key: String) -> int:
	return int(w.synod.s.accounts.get(key, {}).get("balance", 0))


func _entry(key: String, change: int, note: String) -> void:
	var a: Dictionary = w.synod.s.accounts[key]
	a.balance = int(a.balance) + change
	a.ledger.push_front([w.today, change, a.balance, note])
	if a.ledger.size() > 30:
		a.ledger.pop_back()
	_total()


func income(key: String) -> int:
	var gain := 4
	if w.synod.active("primacy") and key == "rome":
		gain += 2
	if w.synod.active("union"):
		gain += 1
	return gain


func collect() -> void:
	for key in SEATS:
		var gain := mini(LIMIT - balance(key), income(key))
		if gain > 0:
			_entry(key, gain, "本年收入")


func price(p: Person, kind: String) -> int:
	var cost: int = PROJECTS[kind][1]
	if w.synod.active(kind):
		cost -= 2
	if w.synod.seat(p) == "":
		cost -= SHARE
	return cost


func party_problem(p: Person, key: String) -> String:
	if not SEATS.has(key) or not w.synod.s.accounts.has(key):
		return "须先联络教座"
	if p == null or not p.alive or not p.adult(w.today) or p.prisoner_of != "" or p.faith() != "christian":
		return "须由自由的成年基督徒主持"
	var seat := w.synod.seat(p)
	if seat != "" and seat != key:
		return "只能动用本教座的教产"
	if seat == "" and not w.is_landed(p):
		return "须有直辖领地"
	var bishop: Person = w.living.get(w.synod.s.sees.get(key,""))
	if bishop == null or bishop.prisoner_of != "" or bishop.faith() != "christian":
		return "教座暂时无法主事"
	return ""


func donate_problem(p: Person, key: String) -> String:
	var why := party_problem(p, key)
	if why != "":
		return why
	if p.gold < DONATION:
		return "需要 %d 金币" % DONATION
	if balance(key) + DONATION > LIMIT:
		return "教库最多容纳 %d 教产" % LIMIT
	return ""


func donate(p: Person, key: String) -> Dictionary:
	var why := donate_problem(p, key)
	if why != "":
		return Regencies.result(false, why)
	p.gold -= DONATION
	_entry(key, DONATION, p.name + "捐赠")
	var bishop: Person = w.people[w.synod.s.sees[key]]
	if bishop != p:
		bishop.remember(p.id, "捐赠教会", 10, w.today + 3 * YEAR, true)
	return Regencies.result(true, SEATS[key] + "收到 %d 教产" % DONATION)


func sites(p: Person) -> Array:
	var out := []
	if w.synod.seat(p) != "":
		for place in Church.PLACES.values():
			var id: String = place.county
			if place.faith != "christian" or not w.by_id.has(id) or id in out or w.today < int(place.get("year", 0)) * YEAR:
				continue
			if Rites.faith_of(w.by_id[id].rite) == "christian":
				out.append(id)
	else:
		for c in w.lands_of(p):
			if c.lord == p.id and Rites.faith_of(c.rite) == "christian":
				out.append(c.id)
	return out


func problem(p: Person, key: String, id: String, kind: String) -> String:
	var why := party_problem(p, key)
	if why != "":
		return why
	if kind not in PROJECTS or not w.by_id.has(id):
		return "查不到此地或这项事务"
	var c: Dictionary = w.by_id[id]
	if Rites.faith_of(c.rite) != "christian":
		return "此地信仰已变"
	if c.get("occupier","") != "" or w.warfare.sieges.has(id) or not w.realms.has(c.holder):
		return "此地无法动工"
	var s := w.synod.s
	if int(s.outreach.get(id,0)) > w.today:
		return GameDate.text(int(s.outreach[id])) + "可再办"
	if w.synod.seat(p) == "":
		if c.lord != p.id or not w.is_landed(p) or c.holder != w.realm_of_person(p):
			return "只能在直辖领地合办"
		if int(s.partners.get(p.id,0)) > w.today:
			return GameDate.text(int(s.partners[p.id])) + "可再合办"
		if p.gold < SHARE:
			return "合办需要 %d 金币" % SHARE
	if balance(key) < price(p, kind):
		return "本教座的教产不足"
	return ""


func build(p: Person, key: String, id: String, kind: String) -> Dictionary:
	var why := problem(p, key, id, kind)
	if why != "":
		return Regencies.result(false, why)
	var s := w.synod.s
	var c: Dictionary = w.by_id[id]
	var text: String = c.name + PROJECTS[kind][0]
	var bishop: Person = w.people[s.sees[key]]
	var cost := price(p, kind)
	if p != bishop:
		p.gold -= SHARE
		s.partners[p.id] = w.today + YEAR
		bishop.remember(p.id, "合办教区事务", 10, w.today + 3 * YEAR, true)
	_entry(key, -cost, text + ("    " + p.name + "合办" if p != bishop else ""))
	s.outreach[id] = w.today + YEAR
	if kind == "relief":
		w.memory.s.charity[id] = w.today + YEAR
		c.mood = minf(100, c.mood + 15)
		c.prosper = minf(100, c.prosper + 2)
		p.piety += 20
	else:
		c.prosper = minf(100, c.prosper + 5)
		c.control = minf(100, c.control + 5)
		p.piety += 10
	w.land.refresh(c)
	w.ruler(c.holder).remember(bishop.id, "教区济贫" if kind == "relief" else "修院讲学", 15, w.today + 3 * YEAR, true)
	return Regencies.result(true, text)
