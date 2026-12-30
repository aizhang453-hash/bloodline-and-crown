class_name Household
extends RefCounted
## 宫廷 (第 10 块 v1.6, 用户 2026-12-26 说「都按推荐」): 十个职位、来做客的人、人质。
## 照三代 (官方百科 Court, 1.21), 只挑了这几个地方当时真有的官: 威尔士王宫法律里的卫队长、总管、诗人、医生、养马官,
## 爱尔兰国王身边的医生、诗人、护卫、勇士、总管, 盎格鲁-撒克逊的司膳和斟酒官, 北欧的亲兵和诗人。工资、数字按我们的收入改小的是我们定的。
## 国王和玩家 (当封臣时) 有宫廷, 跟议会用一样的 key (Councils.key_of)。上朝、宫廷排场、宝物是第 21 块。

const POSITIONS := {
	"physician": {"name": "医生", "skill": "learning", "icon": "herbs", "pay": 0.3, "max": 1, "good": {"compassionate": 15, "diligent": 10}, "bad": {"lazy": 15}},
	"guard": {"name": "护卫", "skill": "prowess", "icon": "helmet", "pay": 0.2, "max": 2, "good": {"brave": 20, "paranoid": 10}, "bad": {"craven": 15}},
	"seneschal": {"name": "总管", "skill": "stewardship", "icon": "throne", "pay": 0.4, "max": 1, "good": {"diligent": 15, "honest": 10}, "bad": {"lazy": 15, "deceitful": 10}},
	"cupbearer": {"name": "斟酒官", "skill": "diplomacy", "icon": "chalice", "pay": 0.2, "max": 1, "good": {"gregarious": 15, "honest": 10}, "bad": {"shy": 15}},
	"poet": {"name": "诗人", "skill": "diplomacy", "icon": "quill", "pay": 0.2, "max": 1, "good": {"gregarious": 15, "eccentric": 10}, "bad": {"shy": 10}},
	"tutor": {"name": "老师", "skill": "learning", "icon": "book", "pay": 0.3, "max": 1, "good": {"patient": 15, "diligent": 10}, "bad": {"impatient": 15}},
	"almoner": {"name": "施赈官", "skill": "learning", "icon": "coins", "pay": 0.2, "max": 1, "good": {"compassionate": 15, "generous": 15}, "bad": {"greedy": 20}},
	"horse": {"name": "养马官", "skill": "martial", "icon": "banner", "pay": 0.3, "max": 1, "good": {"diligent": 10, "patient": 10}, "bad": {"lazy": 15}},
	"champion": {"name": "勇士", "skill": "prowess", "icon": "swords", "pay": 0.3, "max": 1, "good": {"brave": 20}, "bad": {"craven": 20}},
	"hunter": {"name": "猎官", "skill": "prowess", "icon": "t_bow", "pay": 0.2, "max": 1, "good": {"patient": 15, "diligent": 10}, "bad": {"lazy": 20, "compassionate": 5}},
	"nurse": {"name": "奶妈", "skill": "health", "icon": "cradle", "pay": 0.1, "max": 1, "good": {"compassionate": 15, "patient": 10}, "bad": {"callous": 15, "sadistic": 30}},
}
## 照当地的叫法 (没写的用上面的)
const LOCAL := {
	"anglo_saxon": {"seneschal": "司膳"},
	"norse": {"guard": "亲兵", "poet": "吟唱诗人"},
	"norse_gael": {"guard": "亲兵", "poet": "吟唱诗人"},
	"danelaw": {"guard": "亲兵", "poet": "吟唱诗人"},
	"welsh": {"guard": "卫队长", "poet": "家族诗人"},
}
const MEN_ONLY := ["guard", "champion", "horse", "hunter"]     # 男人主导的教派里只有男人能当
const LEVELS := ["", "很差", "差", "一般", "好", "出色"]
const PER_SKILL := 4.0           # 合适程度: 本事每点 4 分 (最多 60), 性格加减, 封臣 -20 (照三代); 20 分一档
const SKILL_MAX := 60.0
const VASSAL := -20

# ---- 好处 (每一档; 照三代从最差到最好的范围, 有的按我们的数字改小) ----
const HEAL := 0.1                # 医生: 伤好得快 10% 到 50%
const HEALTH := 0.05             # 医生: 你和家里人健康 +0.05 到 0.25
const BLOCK_GUARD := 0.05        # 一个护卫: 5% 到 25% 挡住暗杀 (两个最多一半)
const SAFE := 0.08               # 一个护卫: 带兵打输时不容易被抓、战死
const BLOCK_CUP := 0.03          # 斟酒官: 3% 到 15% 挡住下毒
const SWAY_DAYS := 3             # 斟酒官: 拉拢快 3 到 15 天
const COURT_OPINION := 2         # 总管: 宫廷里的人好感 +2 到 10
const HELP := 2                  # 总管: 别的职位合适程度 +2 到 10
const CALM := 0.1                # 诗人: 每月压力 -0.1 到 0.5
const FAME := 0.05               # 诗人: 每月威望 +0.05 到 0.25
const ALMS := 0.04               # 施赈官: 虔诚涨得快 4% 到 20%
const HORSE := 0.03              # 养马官: 骑士厉害 3% 到 15%, 干得好 (四档以上) 骑士多一个
const CHAMPION := 0.06           # 勇士: 每月威望 +0.06 到 0.3
const AWE := 2.0                 # 勇士: 平常的恐惧 +2 到 10
const NURSE := 0.1               # 奶妈: 10 岁以下的孩子健康 +0.1 到 0.5

const FIRE_PRESTIGE := 25.0      # 撤人 (三代 200)
const FIRE_OPINION := -20
const HIRE := [10.0, 30.0]       # 请一个平常的、一个好的
const LEAVE := 0.02              # 照三代: 住在宫廷又没事干的人每月 2% 走

# ---- 客人 (照三代: 住三年, 以后每月 5% 走) ----
const GUEST_YEARS := 3
const GUEST_LEAVE := 0.05
const GUEST_CHANCE := 1.0 / 15.0
const GUEST_MAX := 4
const GUEST_KEEP := 25.0         # 请他留下
const GUEST_KINDS := {"poet": "流浪诗人", "physician": "走方医生", "guard": "找活干的武士", "tutor": "游学的教士"}

# ---- 人质 (照三代, 威望按四分之一左右; 人质不能杀, 满 16 岁回家) ----
const HOSTAGE_PRESTIGE := 0.3
const HOSTAGE_BREAK := 100.0     # 自家孩子在他那里, 还对他宣战
const HOSTAGE_AI := 0.25

var w: World
var rng := RandomNumberGenerator.new()
var courts := {}                 # key -> {职位: [人的 id]}
var _levels := {}                # key -> {职位: 几档 (护卫是两个人加起来)}, 每月和换人时重算
var off := false                 # 测试用


func _init(p_world: World) -> void:
	w = p_world


# ---- 查 ----

static func title(p: Person, pos: String) -> String:
	return LOCAL.get(p.culture if p != null else "", {}).get(pos, POSITIONS[pos].name)


func holders(owner: Person, pos: String) -> Array:
	var out := []
	var key := w.council.key_of(owner)
	if courts.has(key) and courts[key].has(pos):
		for id in courts[key][pos]:
			if w.people.has(id):
				out.append(w.people[id])
	return out


func job_of(owner: Person, q: Person) -> String:
	if courts.is_empty():
		return ""
	var c: Dictionary = courts.get(w.council.key_of(owner), {})
	for pos in c:
		if c[pos].has(q.id):
			return pos
	return ""


## 几档 (0 = 没人)
func level(owner: Person, pos: String) -> int:
	if owner == null or off:
		return 0
	return int(_levels.get(w.council.key_of(owner), {}).get(pos, 0))


## 合适程度: {total, parts}
func fit(owner: Person, pos: String, q: Person) -> Dictionary:
	var d: Dictionary = POSITIONS[pos]
	var parts := []
	if pos == "nurse":
		parts.append(["健康 %.1f" % q.health(w.today), int(clampf(q.health(w.today) * 10.0, 0.0, SKILL_MAX))])
	else:
		var sk := q.skill(d.skill, w.today)
		parts.append(["%s %d" % [Traits.skill_info(d.skill).name, sk], int(minf(SKILL_MAX, sk * PER_SKILL))])
	for t in d.good:
		if q.has_trait(t):
			parts.append([Traits.get_trait(t).name, int(d.good[t])])
	for t in d.bad:
		if q.has_trait(t):
			parts.append([Traits.get_trait(t).name, -int(d.bad[t])])
	var speech := w.hall.speech.fit(owner, pos, q) if w.hall != null else 0
	if speech != 0:
		var lang: String = Cultures.LANGUAGES[w.hall.speech.current(owner)]
		parts.append([("通晓" if speech > 0 else "尚不会") + lang, speech])
	if w.is_landed(q):
		parts.append(["是封臣, 没空常来", VASSAL])
	if pos != "seneschal" and level(owner, "seneschal") > 0:
		parts.append([title(owner, "seneschal") + "管得好", HELP * level(owner, "seneschal")])
	for x in [["fit", "量才用人", true], ["guard_fit", "好卫兵", pos in ["guard", "champion", "horse"]], ["physician_fit", "懂医术", pos == "physician"]]:
		if x[2] and owner != null and owner.mod(x[0]) != 0.0:
			parts.append([x[1], int(owner.mod(x[0]))])
	var total := 0
	for x in parts:
		total += int(x[1])
	return {"total": clampi(total, 0, 100), "parts": parts}


static func rank(points: int) -> int:
	return clampi(points / 20 + 1, 1, 5)


func pay(owner: Person) -> float:
	var c: Dictionary = courts.get(w.council.key_of(owner), {})
	var total := 0.0
	for pos in c:
		if pos != "seneschal" or owner.mod("seneschal_free") == 0.0:
			total += float(POSITIONS[pos].pay) * c[pos].size()
	return total * (1.0 - owner.mod("wage_cut"))


## 一档档写给人看的好处
static func effect(pos: String, lv: int) -> String:
	match pos:
		"physician":
			return "伤好得快 %d%%, 你和家里人健康 +%.2f" % [int(HEAL * lv * 100), HEALTH * lv]
		"guard":
			return "%d%% 的机会挡住暗杀, 带兵时安全些" % int(BLOCK_GUARD * lv * 100)
		"seneschal":
			return "宫廷里的人对你好感 +%d, 别的职位合适程度 +%d" % [COURT_OPINION * lv, HELP * lv]
		"cupbearer":
			return "拉拢快 %d 天, %d%% 的机会挡住下毒" % [SWAY_DAYS * lv, int(BLOCK_CUP * lv * 100)]
		"poet":
			return "每月压力 -%.1f, 威望 +%.2f" % [CALM * lv, FAME * lv]
		"tutor":
			return "教家里没有老师的孩子"
		"almoner":
			return "虔诚涨得快 %d%%" % int(ALMS * lv * 100)
		"horse":
			return "骑士厉害 %d%%%s" % [roundi(HORSE * lv * 100), ", 多一个" if lv >= 4 else ""]
		"hunter":
			return "打着的机会 +%d%%, 打猎受伤的机会少 %d%%" % [5 * lv, 10 * lv]
		"champion":
			return "每月威望 +%.2f, 平常的恐惧 +%d" % [CHAMPION * lv, int(AWE * lv)]
		"nurse":
			return "10 岁以下的孩子健康 +%.1f" % (NURSE * lv)
	return ""


# ---- 谁能当 ----

func problem(owner: Person, pos: String, q: Person) -> String:
	if q == owner:
		return "不能是你自己"
	if not q.alive:
		return "已经去世了"
	if q.prisoner_of != "":
		return "关在大牢里"
	if q.hostage_of != "":
		return "是人质"
	if q.realm != "":
		return "是别国的国王"
	if not q.adult(w.today) or (pos == "nurse" and q.age(w.today) < 18):
		return "年纪太小"
	if pos == "nurse":
		if not q.female or q.age(w.today) > 50:
			return "要 18 到 50 岁的女人"
		if w.is_landed(q):
			return "有自己的领地"
	elif q.female and pos in MEN_ONLY and not owner.equal_rite():
		return "你的教派里女人不能当"
	if w.wives_of(owner).has(q):
		return "是你的配偶"
	if q.has_trait("blind") and pos in ["guard", "champion", "horse", "physician", "hunter"]:
		return "看不见"
	if not w.council.at_court(owner, q):
		return "不是你宫廷里的人"
	if w.council.seat_of(owner, q) != "":
		return "已经是你的%s了" % w.council.seat_name(owner, w.council.seat_of(owner, q))
	var job := job_of(owner, q)
	if job != "" and job != pos:
		return "已经是你的%s了" % title(owner, job)
	return ""


func candidates(owner: Person, pos: String) -> Array:
	var key: String = w.council.key_of(owner)
	var pool: Array = (w.house_members(owner.house) if owner.house != "" else []) + w.vassals_of(owner)
	for q in w.living.values():
		if q.court != "" and q.court == key:
			pool.append(q)
	var out := []
	var scores := {}
	for q in pool:
		if not scores.has(q) and problem(owner, pos, q) == "" and job_of(owner, q) == "":
			out.append(q)
			scores[q] = fit(owner, pos, q).total
	out.sort_custom(func(a: Person, b: Person) -> bool: return scores[a] > scores[b])
	return out


## 能请来的外人 (还没放进世界): better 是好的那个
func stranger(owner: Person, pos: String, better: bool, r: RandomNumberGenerator) -> Person:
	var female: bool = pos == "nurse"
	var q := w.make_noble(owner.culture, female, r.randi_range(22, 45), w.today, owner.own_rite())
	q.rank = ""
	q.homeland = owner.homeland
	if pos != "nurse":
		var sk: String = POSITIONS[pos].skill
		q.base_skills[sk] = r.randi_range(9, 13) if better else r.randi_range(4, 8)
		q.education = {"skill": sk if sk != "prowess" else "martial", "level": r.randi_range(2, 3) if better else 1}
	for t in POSITIONS[pos].bad:
		q.traits.erase(t)
	return q


# ---- 任命、撤掉 ----

func appoint(owner: Person, pos: String, q: Person, day: int, cost := 0.0) -> Dictionary:
	var result := _appoint(owner, pos, q, cost)
	if result.ok:
		refresh()
	return result


func _appoint(owner: Person, pos: String, q: Person, cost: float) -> Dictionary:
	var key: String = w.council.key_of(owner)
	if key == "":
		return {"ok": false, "text": "没有领地, 没有宫廷"}
	if holders(owner, pos).size() >= int(POSITIONS[pos].max):
		return {"ok": false, "text": "%s满了, 先撤一个" % title(owner, pos)}
	if cost > 0.0 and owner.gold < cost:
		return {"ok": false, "text": "钱不够 (有 %d, 要 %d)" % [int(owner.gold), int(cost)]}
	if not w.people.has(q.id):
		q.court = key
	var why := problem(owner, pos, q)
	if why != "":
		return {"ok": false, "text": why}
	if not w.people.has(q.id):
		w._register(q)
	owner.gold -= cost
	q.guest_until = 0  # 客人有了职位就留下了
	if not courts.has(key):
		courts[key] = {}
	if not courts[key].has(pos):
		courts[key][pos] = []
	courts[key][pos].append(q.id)
	return {"ok": true, "text": "%s当了你的%s" % [q.name, title(owner, pos)]}


func dismiss(owner: Person, pos: String, q: Person, day: int) -> Dictionary:
	if owner.prestige < FIRE_PRESTIGE:
		return {"ok": false, "text": "威望不够 (有 %d, 要 %d)" % [int(owner.prestige), int(FIRE_PRESTIGE)]}
	owner.prestige -= FIRE_PRESTIGE
	q.remember(owner.id, "把我从宫廷里撤了", FIRE_OPINION, day + 10 * GameDate.YEAR_DAYS)
	_vacate(q.id)
	refresh()
	return {"ok": true, "text": "撤掉了%s" % q.name}


func _vacate(id: String) -> void:
	for key in courts:
		for pos in courts[key]:
			courts[key][pos].erase(id)


## 重算各个职位几档、宫廷里的人的好感
func refresh() -> void:
	_refresh_levels()
	w.council.refresh_opinions()


func _refresh_levels() -> void:
	_levels = {}
	for key in courts:
		var owner: Person = w.council.owner_of(key)
		if owner == null:
			continue
		var c: Dictionary = courts[key]
		_levels[key] = {}
		for pos in ["seneschal"] + c.keys():  # 总管先算, 别人的要看他
			if _levels[key].has(pos):
				continue
			var sum := 0
			for q in holders(owner, pos):
				sum += rank(fit(owner, pos, q).total)
			_levels[key][pos] = sum


## 宫廷里的人 (职位上的、住在这里的): 总管让他们喜欢你。Councils.refresh_opinions 最后调
func court_opinions() -> void:
	var residents := {}
	var indexed := false
	for key in courts:
		var owner: Person = w.council.owner_of(key)
		if owner == null:
			continue
		var like := COURT_OPINION * level(owner, "seneschal")
		var more := int(owner.mod("court_liked"))
		if like == 0 and more == 0:
			continue
		if not indexed:
			for p: Person in w.living.values():
				if p.court != "":
					if not residents.has(p.court):
						residents[p.court] = []
					residents[p.court].append(p)
			indexed = true
		var list := _officials(owner)
		for p in residents.get(w.council.key_of(owner), []):
			if not list.has(p):
				list.append(p)
		for q in list:
			if not q.council_opinion.has(owner.id):
				q.council_opinion[owner.id] = []
			if like > 0:
				q.council_opinion[owner.id].append(["宫廷里过得好", like])
			if more > 0:
				q.council_opinion[owner.id].append(["量才用人", more])


## 住在这里的人: 职位上的、请来的、客人、人质
func at_court(owner: Person) -> Array:
	var key: String = w.council.key_of(owner)
	var out := _officials(owner)
	if key != "":
		for q: Person in w.living.values():
			if q.court == key and not out.has(q):
				out.append(q)
	return out


func _officials(owner: Person) -> Array:
	var out := []
	for pos in courts.get(w.council.key_of(owner), {}):
		for q in holders(owner, pos):
			if not out.has(q):
				out.append(q)
	return out


# ---- 好处用在哪 ----

## 护卫、斟酒官挡住暗杀的机会
func block_chance(t: Person) -> float:
	var owner: Person = w.council.protector(t)
	if owner == null or owner != t:
		return 0.0
	return 1.0 - (1.0 - minf(0.5, BLOCK_GUARD * level(t, "guard"))) * (1.0 - BLOCK_CUP * level(t, "cupbearer")) * (1.0 - t.mod("block"))


## 这个孩子归谁的宫廷老师教 (没有就是 null)
func tutor_for(child: Person) -> Person:
	var owner: Person = w.me() if w.is_player_court(child) else null
	if child.hostage_of != "" and w.realms.has(child.hostage_of):
		owner = w.ruler(child.hostage_of)
	if owner == null:
		var rid := w.kin_realm(child)
		owner = w.ruler(rid) if rid != "" and w.realms.has(rid) else null
	if owner == null or off:
		return null
	var list := holders(owner, "tutor")
	return list[0] if not list.is_empty() else null


## 医生、奶妈、勇士的好处记到人身上 (Person.care、awe, 不存档, 每月重算)
func _look_after() -> void:
	_care_for(_hostage_groups())


func _care_for(hosted: Dictionary) -> void:
	var living := w.living.values()
	for p in living:
		p.care = 0.0
		p.awe = 0.0
	for p in living:
		if p.mods.has("house_care"):  # 技能「勤洗手」
			for q in [p] + w.wives_of(p) + w.children_of(p):
				if q.alive:
					q.care = maxf(q.care, p.mod("house_care"))
	if off:
		return
	for key in courts:
		var owner: Person = w.council.owner_of(key)
		if owner == null:
			continue
		owner.awe = AWE * level(owner, "champion")
		var doc := HEALTH * level(owner, "physician")
		var nurse := NURSE * level(owner, "nurse")
		if doc == 0.0 and nurse == 0.0:
			continue
		for q in [owner] + w.wives_of(owner) + w.children_of(owner):
			if q.alive and q.hostage_of == "" and (q == owner or not w.is_landed(q)):
				q.care += doc + (nurse if q.age(w.today) < 10 else 0.0)
		if hosted.has(owner.realm):
			for guest in hosted[owner.realm]:
				guest.care += doc + (nurse if guest.age(w.today) < 10 else 0.0)


# ---- 客人 ----

func guests(owner: Person) -> Array:
	return at_court(owner).filter(func(q: Person) -> bool: return q.guest_until > 0)


## 来一个客人: 丢了王位、有宣称的人, 或者流浪的诗人、医生、武士、教士
func _arrive(owner: Person, day: int, events: Array) -> void:
	var key: String = w.council.key_of(owner)
	var q: Person = null
	var what := ""
	if rng.randf() < 0.4:
		var exiles: Array = w.living.values().filter(func(x: Person) -> bool:
			return x.adult(day) and x.realm == "" and not w.is_landed(x) and x.court == "" and x.prisoner_of == "" and x.hostage_of == "" and not x.clergy \
					and x.id != w.player and w.liege_of(x) == null and w.kin_realm(x) == "" and x.claims.any(func(c: String) -> bool: return c.begins_with("realm:")))
		if not exiles.is_empty():
			q = exiles[rng.randi_range(0, exiles.size() - 1)]
			what = "丢了王位的人"
	if q == null:
		var pos: String = GUEST_KINDS.keys()[rng.randi_range(0, GUEST_KINDS.size() - 1)]
		q = stranger(owner, pos, rng.randf() < 0.6, rng)
		w._register(q)
		what = GUEST_KINDS[pos]
	q.court = key
	q.guest_until = day + GUEST_YEARS * GameDate.YEAR_DAYS
	events.append({"type": "guest", "person": q.id, "what": what, "day": day})


static func keep_cost(owner: Person) -> float:
	return roundf(GUEST_KEEP * (1.0 - owner.mod("guest_cut")))


func keep_problem(owner: Person, q: Person) -> String:
	if q.guest_until == 0 or q.court != w.council.key_of(owner):
		return "他不是你的客人"
	if owner.gold < keep_cost(owner):
		return "钱不够 (有 %d, 要 %d)" % [int(owner.gold), int(keep_cost(owner))]
	if q.opinion_of(owner).total < 0:
		return "他不喜欢你, 不肯留"
	return ""


func keep(owner: Person, q: Person) -> Dictionary:
	var why := keep_problem(owner, q)
	if why != "":
		return {"ok": false, "text": why}
	owner.gold -= keep_cost(owner)
	w.strain(owner, "keep_guest")
	q.guest_until = 0
	if not q.claims.is_empty():
		q.liege_realm = w.realm_of_person(owner)  # 有宣称的人留在你国家里, 能替他宣战
	return {"ok": true, "text": "%s留在了你的宫廷" % q.name}


func _go_away(q: Person) -> void:
	var was: String = q.court
	q.court = ""
	q.guest_until = 0
	_vacate(q.id)
	var away: Array = w.realm_order.filter(func(r: String) -> bool: return w.realms.has(r) and "r:" + r != was)
	if q.claims.is_empty() and not away.is_empty():
		q.court = "r:" + away[rng.randi_range(0, away.size() - 1)]


# ---- 人质 ----

## 能要谁当人质: 他没领地、不满 16 岁的孩子 (先要能继承的、大的)
func hostage_pick(loser: Person) -> Person:
	var kids: Array = w.children_of(loser).filter(func(c: Person) -> bool:
		return c.alive and c.age(w.today) >= 3 and not c.adult(w.today) and c.realm == "" and not w.is_landed(c) and c.hostage_of == "" and c.prisoner_of == "" and c.id != w.player)
	kids.sort_custom(func(a: Person, b: Person) -> bool:
		if a.can_inherit() != b.can_inherit():
			return a.can_inherit()
		return a.female < b.female if a.female != b.female else a.birth_day < b.birth_day)
	return kids[0] if not kids.is_empty() else null


func take_hostage(winner: Person, loser: Person, day: int, events: Array) -> void:
	var kid := hostage_pick(loser)
	if kid == null or winner.realm == "" or loser.realm == "" or winner.realm == loser.realm:
		return
	kid.hostage_of = winner.realm
	kid.court = "r:" + winner.realm
	w.wards.arrived(kid,winner)
	w.dynasties.good(loser, winner, "%s去当人质" % kid.name, true)
	events.append({"type": "hostage", "person": kid.id, "from": loser.id, "to": winner.id, "day": day})


## att 家的孩子在 def 的国家当人质吗
func hostage_between(att: Person, def: Person) -> Person:
	if def.realm == "":
		return null
	for c in w.children_of(att) + w.siblings_of(att):
		if c.alive and c.hostage_of == def.realm:
			return c
	return null


func hostages(owner: Person) -> Array:
	if owner.realm == "":
		return []
	return w.living.values().filter(func(q: Person) -> bool: return q.hostage_of == owner.realm)


## 满龄返乡后，在本月内按接收国归组，供威望和医护共用。读档时重新构建。
func _hostage_groups() -> Dictionary:
	var hosted := {}
	for q: Person in w.living.values():
		if q.hostage_of != "":
			if not hosted.has(q.hostage_of):
				hosted[q.hostage_of] = []
			hosted[q.hostage_of].append(q)
	return hosted


func send_home(owner: Person, q: Person, day: int, events: Array, kind := false) -> Dictionary:
	if q.hostage_of == "" or (owner != q and owner.realm != q.hostage_of):
		return {"ok":false,"text":"这名孩子已不在这里"}
	w.wards.returning(q,owner)
	q.hostage_of = ""
	q.court = ""
	if kind:
		for id in [q.father, q.mother]:
			if w.people.has(id) and w.people[id].alive:
				w.people[id].remember(owner.id, "把我的孩子送了回来", 20, day + 10 * GameDate.YEAR_DAYS)
	events.append({"type": "hostage_home", "person": q.id, "from": owner.id, "day": day})
	return {"ok": true, "text": "%s回家了" % q.name}


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	_check_hostages(day, events)
	if off:
		_look_after()
		return
	for key in courts.keys():
		var owner: Person = w.council.owner_of(key)
		if owner == null or not owner.alive or w.council.key_of(owner) != key:
			courts.erase(key)
			continue
		var c: Dictionary = courts[key]
		for pos in c:
			for id in c[pos].duplicate():
				var q: Person = w.people.get(id)
				if q == null or problem(owner, pos, q) != "":
					c[pos].erase(id)
					if owner.id == w.player and q != null:
						events.append({"type": "court_left", "person": q.id, "job": title(owner, pos), "why": problem(owner, pos, q), "day": day})
				elif owner.gold < 0.0 and rng.randf() < GUEST_LEAVE:
					c[pos].erase(id)  # 发不出工资
					if owner.id == w.player:
						events.append({"type": "court_left", "person": q.id, "job": title(owner, pos), "why": "没发工资", "day": day})
	# 电脑只任命医生、护卫、诗人。选人只读总管的等级，首次任命后同步即可。
	# 全部选完再结算各职位和议会好感，避免每聘用一人就遍历世界。
	var filled := false
	for rid in w.realm_order:
		if w.realms.has(rid) and w.ruler(rid).id != w.player:
			if _ai_fill(w.ruler(rid)) and not filled:
				_refresh_levels()
				filled = true
	refresh()
	for key in courts:
		var owner: Person = w.council.owner_of(key)
		if owner == null:
			continue
		owner.prestige += FAME * level(owner, "poet") + CHAMPION * level(owner, "champion")
		owner.add_stress(-CALM * level(owner, "poet"))
	var hosted := _hostage_groups()
	for rid in hosted:
		if w.realms.has(rid):
			w.ruler(rid).prestige += HOSTAGE_PRESTIGE * hosted[rid].size()
	_people_come_and_go(day, events)
	_care_for(hosted)


func _people_come_and_go(day: int, events: Array) -> void:
	var m: Person = w.me()
	for q in w.living.values():
		if q.court == "" or q.hostage_of != "" or not q.adult(day):
			continue
		if w.orient!=null and w.orient.jp.retained(q):
			continue
		if q.guest_until > 0:
			var host := w.council.owner_of(q.court)
			var favor := w.hall.favor(host) if host != null else 0
			if day >= q.guest_until and not w.hall.busy(q) and rng.randf() < GUEST_LEAVE * (1.0 - 0.07 * favor):
				var mine: bool = m != null and q.court == w.council.key_of(m)
				_go_away(q)
				if mine:
					events.append({"type": "guest_left", "person": q.id, "day": day})
		elif not q.clergy and q.claims.is_empty() and not w.hall.busy(q) and rng.randf() < LEAVE:
			var owner: Person = w.council.owner_of(q.court)
			if owner == null or (w.council.seat_of(owner, q) == "" and job_of(owner, q) == "" and not w.troops.is_knight(owner, q)):
				_go_away(q)
	if m != null and w.council.key_of(m) != "" and rng.randf() < GUEST_CHANCE and guests(m).size() < GUEST_MAX:
		_arrive(m, day, events)


## 人质满 16 岁、当了国王、关他的国家没了, 就回家
func _check_hostages(day: int, events: Array) -> void:
	for q in w.living.values():
		if q.hostage_of == "":
			continue
		if q.adult(day) or q.realm != "" or w.is_landed(q) or not w.realms.has(q.hostage_of):
			send_home(w.ruler(q.hostage_of) if w.realms.has(q.hostage_of) else q, q, day, events)


## 电脑的国王: 有闲钱就请医生、护卫、诗人 (先用宫廷里的人)
func _ai_fill(k: Person) -> bool:
	if k.gold < 60.0 or rng.randf() >= 1.0 / 12.0:
		return false
	for pos in ["physician", "guard", "poet"]:
		if not holders(k, pos).is_empty():
			continue
		var list := candidates(k, pos).filter(func(q: Person) -> bool: return not w.is_landed(q) and rank(fit(k, pos, q).total) >= 3)
		if not list.is_empty():
			return _appoint(k, pos, list[0], 0.0).ok
		return _appoint(k, pos, stranger(k, pos, false, rng), HIRE[0]).ok
	return false


func on_death(p: Person) -> void:
	_vacate(p.id)
	p.court = ""


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"courts": courts, "seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	courts = d.get("courts", {})
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
	refresh()
	_look_after()
