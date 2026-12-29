class_name Church
extends RefCounted
## 立新教派、异端传开、逐出教会、圣地和朝圣、个人信条和心安 (第 13 块第二版 v1.5, 用户 2026-12-26 说「按推荐」)。教义和信条的数据在 Rites。
## 照三代 (官方百科 Religion / Attributes / Holy sites / Activity); 价钱按我们的虔诚改小的写了「我们定的」。
## 没人立新教派就没有异端 (用户选的「按史料」: 9 世纪的英格兰和爱尔兰没查到有异端); 电脑不立新教派。

# ---- 心安 (照三代 -100 到 100) ----
const PEACE_TRAIT := 15.0
const PEACE_LEVELS := [[-65.0, "绝望", 1.25, 0.9], [-30.0, "不安", 1.1, 0.95], [30.0, "平常", 1.0, 1.0], [65.0, "安心", 0.9, 1.05], [INF, "蒙恩", 0.75, 1.1]]   # 到多少、叫什么、压力涨几倍、虔诚涨几倍
const PEACE_DRIFT := 0.5         # 做过的事带来的, 每月淡掉半点
const TENET_YEARS := 3           # 照三代: 换了个人信条三年内不能再换
const TENET_STRESS := 20.0

# ---- 圣地 ----
const PLACES := {
	"canterbury": {"county": "canterbury", "name": "坎特伯雷", "faith": "christian"},
	"iona": {"county": "mull", "name": "艾奥纳", "faith": "christian"},
	"armagh": {"county": "airgialla", "name": "阿马", "faith": "christian"},
	"stdavids": {"county": "dyfed", "name": "圣戴维", "faith": "christian"},
	"rome": {"county": "", "name": "罗马", "faith": "christian"},
	"york": {"county": "york", "name": "约克", "faith": "norse"},
	"christian_lindisfarne":{"county":"lindisfarne","name":"林迪斯法恩修院","faith":"christian","year":867},
	"christian_clonmacnoise":{"county":"clonmacnoise","name":"克朗马克诺伊斯","faith":"christian","year":867},
	"christian_kells":{"county":"kells","name":"凯尔斯修院","faith":"christian","year":867},
	"christian_dunkeld":{"county":"dunkeld","name":"邓凯尔德","faith":"christian","year":867},
	"norse_iceland":{"county":"iceland","name":"法律岩","faith":"norse","year":930},
	"islam_kufa":{"county":"kufa","name":"库法大寺","faith":"islam","year":867},
	"islam_baghdad":{"county":"baghdad","name":"巴格达经学院","faith":"islam","year":1067},
	"islam_samarra":{"county":"samarra","name":"萨迈拉大寺","faith":"islam","year":867},
	"islam_tus":{"county":"tus","name":"图斯圣陵","faith":"islam","year":867},
	"islam_bukhara":{"county":"bukhara","name":"布哈拉学舍","faith":"islam","year":867},
	"mazda_yazd":{"county":"yazd","name":"亚兹德圣火","faith":"mazda","year":867},
	"mazda_kerman":{"county":"kerman","name":"克尔曼火祠","faith":"mazda","year":867},
	"christian_merv":{"county":"merv","name":"木鹿教团","faith":"christian","year":867},
	"christian_suyab":{"county":"suyab","name":"碎叶教堂","faith":"christian","year":867},
	"islam_yasi":{"county":"yasi","name":"亚萨维陵","faith":"islam","year":1397},
	"islam_talas":{"county":"talas","name":"怛罗斯礼拜寺","faith":"islam","year":960},
	"sky_orkhon":{"county":"orkhon","name":"鄂尔浑河谷","faith":"sky","year":867},
	"sky_khentii":{"county":"khentii","name":"肯特圣山","faith":"sky","year":867},
	"sky_yenisei":{"county":"yenisei","name":"叶尼塞河源","faith":"sky","year":867},
	"sky_syr_bend":{"county":"syr_bend","name":"锡尔河祭场","faith":"sky","year":867},
	"sky_ili":{"county":"ili","name":"伊犁河谷","faith":"sky","year":867},
	"buddhist_changan":{"county":"changan","name":"大慈恩寺","faith":"buddhist","year":867},
	"buddhist_luoyang":{"county":"luoyang","name":"龙门石窟","faith":"buddhist","year":867},
	"buddhist_shazhou":{"county":"shazhou","name":"莫高窟","faith":"buddhist","year":867},
	"buddhist_hangzhou":{"county":"hangzhou","name":"灵隐寺","faith":"buddhist","year":867},
	"buddhist_heian":{"county":"heian","name":"东寺","faith":"buddhist","year":867},
	"shrines_ise":{"county":"ise","name":"伊势神宫","faith":"shrines","year":867},
	"shrines_izumo":{"county":"izumo","name":"出云大社","faith":"shrines","year":867},
	"shrines_heian":{"county":"heian","name":"贺茂社","faith":"shrines","year":867},
	"buddhist_seorabeol":{"county":"seorabeol","name":"佛国寺","faith":"buddhist","year":867},
	"buddhist_sangju":{"county":"sangju","name":"山中禅院","faith":"buddhist","year":867},
	"buddhist_sanggyeong":{"county":"sanggyeong","name":"龙泉佛寺","faith":"buddhist","year":867},
	"buddhist_taihe":{"county":"taihe","name":"崇圣寺","faith":"buddhist","year":867},
	"hindu_west_lake":{"county":"west_lake","name":"吴哥窟","faith":"hindu","year":1150},
	"hindu_phnom_kulen":{"county":"phnom_kulen","name":"荔枝山神庙","faith":"hindu","year":867},
	"hindu_harihara":{"county":"harihara","name":"罗洛士神庙","faith":"hindu","year":879},
	"hindu_wat_phu":{"county":"wat_phu","name":"瓦普寺","faith":"hindu","year":1000},
	"buddhist_harihara":{"county":"harihara","name":"庙城佛寺","faith":"buddhist","year":1181},
	"buddhist_orkhon":{"county":"orkhon","name":"和林佛寺","faith":"buddhist","year":1254},
}
const SITE_PIETY := 1.0          # 占着圣地每月 (我们定的)
const TRIP_YEARS := 5            # 照三代: 一个圣地五年去一次
const TRIP := {"piety": 50.0, "stress": 15.0, "peace": 10.0, "death": 0.0}     # 走路、花钱在 Activities
const TRIP_ROME := {"piety": 300.0, "stress": 50.0, "peace": 25.0, "death": 0.05}   # 854 年波伊斯国王昆根死在罗马
const BLOT := {"piety": 50.0, "peace": 10.0}            # 照三代杀牲口的大祭
const SACRIFICE := [10.0, 25.0, 100.0]   # 人祭: 处死没领地的、有领地的、国王得多少虔诚

# ---- 逐出教会 ----
const EXCOM := 250.0             # 三代 500, 我们减半
const EXCOM_OPINION := -20
const EXCOM_PEACE := -30.0
const REPENT := 200.0            # 认错花的威望
const SAFE_YEARS := 10           # 照三代: 解除以后十年不会再被逐出
const OUT := "excommunicated"

# ---- 新教派自己传开 (我们定的) ----
const SPREAD_HOME := 0.06        # 每月: 立教的人的国家里挨着的一块地跟着信
const SPREAD_AWAY := 0.02

var w: World
var list: Array = []             # 这个世界里立出来的教派 (id)


func _init(p_world: World) -> void:
	w = p_world


func all_rites() -> Array:
	return Rites.BASE.keys().filter(func(id: String) -> bool: return GameDate.from_day(w.today)[0]>=int(Rites.BASE[id].get("year",0)) and (Rites.faith_of(id)!="islam" or "persia" in w.atlas.ids) and (not Rites.BASE[id].has("region") or Rites.BASE[id].region in w.atlas.ids)) + list


# ---- 信条、美德罪过 (教派的加上自己的) ----

static func holds(p: Person, tenet: String) -> bool:
	return p.tenet == tenet or Rites.core(p.own_rite(), tenet)


static func virtues(p: Person) -> Array:
	var good := Rites.virtues(p.own_rite())
	if p.tenet == "":
		return good
	var v: String = Rites.TENETS[p.tenet].virtue
	return good + [v] if v != "" and not good.has(v) and not Rites.sins(p.own_rite()).has(v) else good


static func sins(p: Person) -> Array:
	var bad := Rites.sins(p.own_rite())
	if p.tenet == "":
		return bad
	var s: String = Rites.TENETS[p.tenet].sin
	return bad + [s] if s != "" and not bad.has(s) and not Rites.virtues(p.own_rite()).has(s) else bad


## 心安: {total, parts}
static func peace(p: Person) -> Dictionary:
	var parts := []
	for t in virtues(p):
		if p.traits.has(t):
			parts.append(["美德「%s」" % Traits.get_trait(t).name, PEACE_TRAIT])
	for t in sins(p):
		if p.traits.has(t):
			parts.append(["罪过「%s」" % Traits.get_trait(t).name, -PEACE_TRAIT])
	if absf(p.peace) >= 0.5:
		parts.append(["做过的事", p.peace])
	if p.mod("serenity") != 0.0:
		parts.append(["心里亮堂", p.mod("serenity")])
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": clampf(total, -100.0, 100.0), "parts": parts}


static func peace_level(total: float) -> Array:
	for l in PEACE_LEVELS:
		if total < l[0] or (l[0] == -65.0 and total == -65.0):
			return l
	return PEACE_LEVELS[-1]


static func stress_factor(p: Person) -> float:
	return peace_level(peace(p).total)[2]


func tenet_problem(p: Person, tenet: String) -> String:
	if not p.adult(w.today):
		return "还没成年"
	if p.tenet == tenet:
		return "你就信这条"
	if Rites.core(p.own_rite(), tenet):
		return "你的教派里已经有了"
	if p.tenet != "" and int(p.decision_used.get("tenet", -100000)) + TENET_YEARS * GameDate.YEAR_DAYS > w.today:
		return "三年内换过了"
	return ""


func set_tenet(p: Person, tenet: String) -> Dictionary:
	var why := tenet_problem(p, tenet)
	if why != "":
		return {"ok": false, "text": why}
	var changed := p.tenet != ""
	p.tenet = tenet
	p.decision_used["tenet"] = w.today
	if changed:
		p.add_stress(TENET_STRESS)
	return {"ok": true, "text": "你的信条是「%s」%s" % [Rites.TENETS[tenet].name, ", 压力 +%d" % int(p.stress_gain(TENET_STRESS)) if changed else ""]}


# ---- 立新教派 ----

## 能不能立 (空 = 能; 还没看虔诚)
func found_problem(p: Person) -> String:
	if p.realm == "":
		return "只有独立的国王能立"
	if not p.adult(w.today):
		return "还没成年"
	if p.prisoner_of != "":
		return "关在大牢里"
	if w.warfare.is_at_war(p.id):
		return "正在打仗"
	if p.decision_used.has("rite"):
		return "一辈子只能立一次"
	if p.faith() == "norse" and w.by_id.york.holder != p.realm:
		return "要占着约克"
	return ""


## 立新教派要多少虔诚、差多少 (技能「先知」便宜四分之一)
static func bill_for(p: Person, doctrines: Dictionary, tenets: Array) -> Dictionary:
	var bill := Rites.price(p.own_rite(), doctrines, tenets)
	bill.cost = roundf(bill.cost * (1.0 - p.mod("rite_cut")))
	return bill


func found(p: Person, name: String, doctrines: Dictionary, tenets: Array, day: int, events: Array) -> Dictionary:
	var why := found_problem(p)
	if why != "":
		return {"ok": false, "text": why}
	var parent := p.own_rite()
	var bill := bill_for(p, doctrines, tenets)
	if int(bill.cost) == 0:
		return {"ok": false, "text": "至少改一条"}
	if p.piety < bill.cost:
		return {"ok": false, "text": "虔诚不够 (有 %d, 要 %d)" % [int(p.piety), int(bill.cost)]}
	p.piety -= bill.cost
	p.decision_used["rite"] = day
	var id := "rite_%d_%d" % [w.name_seed, list.size() + 1]
	Rites.register(id, {"name": name, "faith": Rites.faith_of(parent), "color": Color.from_hsv(fmod(0.88 + list.size() * 0.13, 1.0), 0.45, 0.72).to_html(false),
			"doctrines": doctrines.duplicate(), "tenets": tenets.duplicate(), "parent": parent, "founder": p.id, "divergence": int(bill.div), "day": day})
	list.append(id)
	var n := w.faith.change_rite(p, id, day, events)
	for q in w.wives_of(p) + w.children_of(p):
		if q.alive and not w.is_landed(q) and q.realm == "" and q.own_rite() == parent:
			q.rite = id
	var cap: String = w.realms[p.realm].get("capital", "")
	if w.by_id.has(cap):
		w.by_id[cap].rite = id
	events.append({"type": "rite_founded", "person": p.id, "rite": id, "day": day})
	return {"ok": true, "rite": id, "text": "%s立了%s%s" % [p.name, name, ", %d 个封臣跟着改" % n if n > 0 else ""]}


func rename(id: String, name: String) -> void:
	if Rites.made.has(id) and name != "":
		Rites.made[id].name = name


## 立出来的教派自己慢慢传开: 挨着它的、同一个大宗教的地
func _spread(day: int, events: Array) -> void:
	for id in list:
		var near := []
		for c in w.counties:
			if c.rite != id and Rites.faith_of(c.rite) == Rites.faith_of(id) and c.neighbors.any(func(n: String) -> bool: return w.by_id[n].rite == id):
				near.append(c)
		var founder: Person = w.people.get(Rites.info(id).founder)
		for home in [true, false]:
			if w.faith.rng.randf() >= (SPREAD_HOME if home else SPREAD_AWAY):
				continue
			var pool := near.filter(func(c: Dictionary) -> bool: return (w.ruler(c.holder).own_rite() == id or (founder != null and founder.realm == c.holder)) == home)
			if pool.is_empty():
				continue
			var c: Dictionary = pool[w.faith.rng.randi_range(0, pool.size() - 1)]
			if Rites.core(c.rite, "isolation") and w.faith.rng.randf() < 0.3:
				continue
			c.rite = id
			events.append({"type": "heresy", "rite": id, "county": c.id, "day": day})
			var lord: Person = w.people[c.lord]
			if lord.id != w.player and lord.own_rite() != id and lord.faith() == Rites.faith_of(id) and lord.adult(day) and not lord.has_trait("zealous") \
					and w.faith.rng.randf() < (0.5 if lord.has_trait("cynical") else 0.25):
				w.faith.change_rite(lord, id, day, events)


# ---- 逐出教会 ----

static func is_out(p: Person) -> bool:
	return p.traits.has(OUT)


func excom_cost(m: Person) -> float:
	return EXCOM * (0.5 if holds(m, "communion") else 1.0)


## 教会肯不肯: {total, parts}。total > 0 就肯 (数字我们定的)
func excom_score(m: Person, t: Person) -> Dictionary:
	var parts := [["教会不想管", -20]]
	for x in [["adulterer", 25], ["fornicator", 20]]:
		if t.has_trait(x[0]):
			parts.append(["他%s" % Traits.get_trait(x[0]).name, x[1]])
	if t.secrets.any(func(s: Dictionary) -> bool: return s.exposed and s.type in ["murder", "attempted_murder"]):
		parts.append(["大家知道他害过人", 40])
	for s in sins(t):
		if t.traits.has(s):
			parts.append(["他%s" % Traits.get_trait(s).name, 15])
	for v in virtues(t):
		if t.traits.has(v):
			parts.append(["他%s" % Traits.get_trait(v).name, -20])
	for v in virtues(m):
		if m.traits.has(v):
			parts.append(["你%s" % Traits.get_trait(v).name, 5])
	for s in sins(m):
		if m.traits.has(s):
			parts.append(["你%s" % Traits.get_trait(s).name, -10])
	if t.piety >= 200.0:
		parts.append(["他很虔诚", -15])
	var total := 0
	for x in parts:
		total += int(x[1])
	return {"total": total, "parts": parts}


func excom_problem(m: Person, t: Person) -> String:
	if m.faith() != "christian" or t.faith() != "christian" or Rites.apart(m.own_rite(), t.own_rite()):
		return "你们不是一个教会"
	if is_out(m):
		return "你自己被逐出了教会"
	if is_out(t):
		return "他已经被逐出了"
	if not t.adult(w.today):
		return "他还没成年"
	if int(t.decision_used.get("absolved", -100000)) + SAFE_YEARS * GameDate.YEAR_DAYS > w.today:
		return "他刚得到原谅, 十年内不会再被逐出"
	if m.piety < excom_cost(m):
		return "虔诚不够 (有 %d, 要 %d)" % [int(m.piety), int(excom_cost(m))]
	if excom_score(m, t).total <= 0:
		return "教会不肯"
	return ""


func excommunicate(m: Person, t: Person, day: int, events: Array) -> Dictionary:
	var why := excom_problem(m, t)
	if why != "":
		return {"ok": false, "text": why}
	m.piety -= excom_cost(m)
	t.traits.append(OUT)
	t.crimes["被逐出教会"] = day + 100 * GameDate.YEAR_DAYS
	t.peace = clampf(t.peace + EXCOM_PEACE, -100.0, 100.0)
	t.remember(m.id, "请教会逐出我", -30, day + 10 * GameDate.YEAR_DAYS)
	events.append({"type": "excommunicated", "person": t.id, "by": m.id, "day": day})
	return {"ok": true, "text": "%s被逐出了教会" % t.name}


## 解除 (认了错、朝圣回来)
func absolve(p: Person, day: int, events: Array) -> void:
	if not is_out(p):
		return
	forget(p)
	p.decision_used["absolved"] = day
	events.append({"type": "absolved", "person": p.id, "day": day})


## 改信了别的教会: 原来的教会管不着了
func forget(p: Person) -> void:
	p.traits.erase(OUT)
	p.crimes.erase("被逐出教会")


func repent(p: Person, day: int, events: Array) -> Dictionary:
	if not is_out(p):
		return {"ok": false, "text": "你没被逐出教会"}
	if p.prestige < REPENT:
		return {"ok": false, "text": "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(REPENT)]}
	p.prestige -= REPENT
	absolve(p, day, events)
	return {"ok": true, "text": "你认了错, 教会原谅了你"}


# ---- 圣地、朝圣、大祭 ----

## 他占着的圣地 (自己的地, 国王算整个国家)
func site_open(place:Dictionary) -> bool:
	return (place.county=="" or w.by_id.has(place.county)) and GameDate.from_day(w.today)[0]>=int(place.get("year",0))


func sites_of(p: Person) -> Array:
	var found := []
	var faith := p.faith()
	for id in PLACES:
		var pl: Dictionary = PLACES[id]
		if pl.faith != faith or pl.county == "" or not w.by_id.has(pl.county):
			continue
		var c: Dictionary = w.by_id[pl.county]
		if (c.lord == p.id or (p.realm != "" and c.holder == p.realm)) and site_open(pl):
			found.append(id)
	return found


static func trip(place: String) -> Dictionary:
	return TRIP_ROME if place == "rome" else TRIP


## 旧存档里在朝圣路上的人 (v1.12 以前: 到日子就回来)
func _come_back(p: Person, day: int, events: Array) -> void:
	var place: String = p.journey.to
	var t := trip(place)
	p.journey = {}
	var risk: float = t.death * (2.0 if p.age(day) >= 55 else 1.0)
	if risk > 0.0 and w.faith.rng.randf() < risk:
		w.kill(p, day, events, "死在去%s朝圣的路上" % PLACES[place].name)
		return
	p.piety += t.piety * (1.0 + p.mod("pilgrim"))
	p.add_stress(-t.stress)
	p.peace = clampf(p.peace + t.peace, -100.0, 100.0)
	absolve(p, day, events)
	events.append({"type": "pilgrim_back", "person": p.id, "to": place, "day": day})


## 决议窗口里跟宗教有关的几行
func decisions(p: Person) -> Array:
	var rows := []
	var day := w.today
	if is_out(p):
		var why := "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(REPENT)] if p.prestige < REPENT else ""
		rows.append({"id": "repent", "name": "向教会认错", "icon": "cross", "desc": "花 %d 威望, 不再是被逐出教会的人" % int(REPENT),
				"ok": why == "", "why": why, "harsh": true, "do": func(ev: Array) -> Dictionary: return repent(p, day, ev)})
	return rows


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	for p in w.living.values():
		if not p.alive:
			continue
		if p.peace != 0.0:
			p.peace = move_toward(p.peace, 0.0, PEACE_DRIFT)
		if p.journey.has("until") and day >= int(p.journey.until):
			_come_back(p, day, events)
		if not p.alive or p.id == w.player or not p.adult(day) or not (p.realm != "" or w.is_landed(p)) or p.prisoner_of != "":
			continue
		_ai(p, day, events)
	_spread(day, events)


## 电脑: 挑一条合自己性格的信条; 偶尔去朝圣、办大祭; 被逐出了就认错; 恨谁又有理由就请教会逐出他
func _ai(p: Person, day: int, events: Array) -> void:
	var rng := w.faith.rng
	if p.tenet == "" and rng.randf() < 1.0 / 24.0:
		var fit := Rites.tenets_for(p.faith()).filter(func(t: String) -> bool: return p.traits.has(Rites.TENETS[t].virtue) and tenet_problem(p, t) == "")
		if not fit.is_empty():
			p.tenet = fit[rng.randi_range(0, fit.size() - 1)]
	if p.faith() == "norse":
		return
	if is_out(p):
		if p.prestige >= REPENT and rng.randf() < 1.0 / 18.0:
			repent(p, day, events)
	var keen := 2.0 if p.has_trait("zealous") else (0.2 if p.has_trait("cynical") else 1.0)
	if p.gold >= 60.0 and rng.randf() < keen * (4.0 if is_out(p) else 1.0) / 180.0:
		var near := ["canterbury", "iona", "armagh", "stdavids"]
		var place: String = "rome" if p.realm != "" and p.gold >= 200.0 and rng.randf() < 0.3 else near[rng.randi_range(0, 3)]
		if w.activities.problem(p, "pilgrim", place) == "":
			w.activities.host(p, "pilgrim", place, 1 if p.gold >= 150.0 else 0, [], [], day, events)
	if p.realm != "" and p.piety >= excom_cost(p) + 50.0 and rng.randf() < 1.0 / 60.0:
		var near := {}  # 只管挨着的国家
		for c in w.counties_of(p.realm):
			for n in c.neighbors:
				near[w.by_id[n].holder] = true
		for rid in near:
			var t := w.ruler(rid)
			if t != p and p.opinion_of(t).total <= -30 and excom_problem(p, t) == "":
				excommunicate(p, t, day, events)
				break


# ---- 存档 ----

func to_save() -> Dictionary:
	var rs := {}
	for id in list:
		rs[id] = Rites.info(id)
	return {"list": list, "rites": rs}


func from_save(d: Dictionary) -> void:
	list = d.get("list", [])
	for id in list:
		var r: Dictionary = d.rites[id]
		r.divergence = int(r.divergence)
		r.day = int(r.day)
		Rites.register(id, r)
