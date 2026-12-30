extends RefCounted
## 个人学话仍归 Cultures。正式用语和改令日期跟着大厅走。
const FEE := 20
const TERM := 5 * GameDate.YEAR_DAYS
const POSTS := ["seneschal", "poet", "tutor", "almoner"]
var w: World


func _init(world: World) -> void:
	w = world


func fixed(p: Person) -> String:
	if p == null or p.realm == "" or w.hall.off or w.cultures.off:
		return ""
	return w.hall.halls.get(p.realm, {}).get("language", "")


func current(p: Person) -> String:
	var lang := fixed(p)
	return Cultures.language_of(p.culture) if lang == "" else lang


func fit(p: Person, pos: String, q: Person) -> int:
	if pos not in POSTS:
		return 0
	var lang := fixed(p)
	if lang == "" or not w.hall.independent(p):
		return 0
	return 10 if Cultures.speaks(q, lang) else -10


func lands(p: Person) -> Dictionary:
	var groups := {}
	for c in w.counties_of(p.realm):
		var lang := Cultures.language_of(c.folk)
		if Cultures.LANGUAGES.has(lang):
			groups.get_or_add(lang, []).append(c.name)
	return groups


func choices(p: Person) -> Array:
	var list := [current(p), Cultures.language_of(p.culture)]
	list.append_array(lands(p).keys())
	list.append_array(p.tongues)
	for q in w.cultures.exchange.court(p):
		list.append(Cultures.language_of(q.culture))
		list.append_array(q.tongues)
	for culture in w.cultures.exchange.routes(p):
		list.append(Cultures.language_of(culture))
	var out := []
	for lang in list:
		if Cultures.LANGUAGES.has(lang) and lang not in out:
			out.append(lang)
	return out


## 当值的双语大臣或宫廷官员才能传译。离职、出行、被俘后实时失效。
func interpreter(p: Person, lang: String) -> Person:
	if Cultures.speaks(p, lang):
		return p
	var officials := w.household._officials(p)
	for seat in Councils.SEATS:
		var q := w.council.member(p, seat)
		if q != null and q not in officials:
			officials.append(q)
	for q: Person in officials:
		if w.cultures.exchange._available(q) == "" and w.cultures.exchange._belongs(p, q) and Cultures.speaks(q, lang) and Cultures.speaks(q, Cultures.language_of(p.culture)) and w.hall.absent(q) == "":
			return q
	return null


func effect(p: Person, lang: String) -> Dictionary:
	var all_lands := w.counties_of(p.realm)
	var local := 0
	for c in all_lands:
		if Cultures.language_of(c.folk) == lang:
			local += 1
	var kin := 0
	for rid in w.realm_order:
		if rid != p.realm and w.realms.has(rid):
			var ruler := w.ruler(rid)
			if w.hall.independent(ruler) and current(ruler) == lang:
				kin += 1
	var mouth := interpreter(p, lang)
	var bonus := roundi(5.0 * local / maxi(1, all_lands.size())) + mini(3, kin)
	return {"count":local, "total":all_lands.size(), "kin":kin, "speaker":mouth,
		"direct":bonus, "bonus":-4 if mouth == null else bonus - (0 if mouth == p else 2)}


func bonus(p: Person) -> int:
	var lang := fixed(p)
	return 0 if lang == "" else int(effect(p, lang).bonus)


func problem(p: Person, lang: String) -> String:
	if not w.hall.independent(p) or w.hall.off or w.cultures.off:
		return "须由独立领主主持"
	if not Cultures.LANGUAGES.has(lang):
		return "没有这种语言"
	if fixed(p) == lang:
		return "现行通用语"
	var absent := w.hall.absent(p)
	if absent != "":
		return absent
	var end := int(w.hall.halls.get(p.realm, {}).get("language_day", 0)) + TERM
	if w.today < end:
		return GameDate.text(end) + "后可改"
	if p.prestige < FEE:
		return "需要 %d 威望" % FEE
	if interpreter(p, lang) == null:
		return "须亲自学会或任用双语译员"
	return ""


func decree(p: Person, lang: String) -> Dictionary:
	var why := problem(p, lang)
	if why != "":
		return GreatHall.fail(why)
	if lang not in choices(p):
		return GreatHall.fail("没有可用的传译人选")
	var state := w.hall.state(p)
	p.prestige -= FEE
	state.language = lang
	state.language_day = w.today
	w.household.refresh()
	return GreatHall.success("今后宫廷以%s议事" % Cultures.LANGUAGES[lang])


func study_problem(p: Person, q: Person, lang: String) -> String:
	if not w.hall.independent(p) or w.hall.off or w.cultures.off or w.hall.absent(p) != "":
		return "须由在廷的成年领主安排"
	var why := w.cultures.exchange._available(q)
	if why != "":
		return why
	if q != p and (w.is_landed(q) or not w.cultures.exchange._belongs(p, q)):
		return "只能安排本廷无地成员"
	if not q.learning.is_empty():
		return "已有课业"
	return w.cultures.tongue_problem(q, lang)


func study(p: Person, q: Person, lang: String) -> Dictionary:
	var why := study_problem(p, q, lang)
	if why != "":
		return GreatHall.fail(why)
	if lang not in choices(p) or q not in w.cultures.exchange.court(p):
		return GreatHall.fail("师生或往来路线有变")
	var r := w.cultures.study(q, lang)
	if r.ok:
		r.text = q.name + "开始学" + Cultures.LANGUAGES[lang]
	return r
