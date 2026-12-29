class_name Troops
extends RefCounted
const LocalLore := preload("res://scripts/local_lore.gd")
## 军队细节 (第 17 块 v1.12, 用户 2026-12-27 说「按史料」, 别的按推荐): 常备兵和谁克谁、骑士、雇佣兵。
## 照三代 (官方百科 Army / Knight / Hired forces, 1.21): 伤害、韧性、追击、掩护、价钱、养兵的钱都是原文的数字, 价钱不缩小。
## 我们定的: 好地形坏地形加减多少 (百科没写数字)、骑士比三代少两个、雇佣兵的价钱和人数、只有诺斯人和诺斯-盖尔人的船队 (按史料)。
## 打仗的过程 (对砍、追逃兵、围城) 在 Warfare, 这里管有哪些兵、每个兵多能打。

static var off := false          # 测试开关: 没有常备兵、骑士和雇佣兵

## cat 哪一类 (谁克谁按类算); gold 招一队多少钱; idle 平时每月、raised 打仗每月; men 一队几个人; beats 克哪一类 (几倍); good / bad 好坏地形
static var TYPES := {
	"light": {"name": "轻步兵", "cat": "light", "icon": "t_light", "gold": 15.0, "idle": 0.20, "raised": 0.50, "men": 100, "dmg": 10.0, "tough": 16.0, "chase": 10.0, "screen": 16.0,
		"beats": {"heavy": 1.0}, "good": ["forest"], "bad": []},
	"bow": {"name": "弓箭手", "cat": "bow", "icon": "t_bow", "gold": 20.0, "idle": 0.30, "raised": 0.75, "men": 100, "dmg": 25.0, "tough": 10.0, "chase": 0.0, "screen": 0.0,
		"beats": {"light": 1.0}, "good": ["forest", "hills"], "bad": []},
	"spear": {"name": "长矛兵", "cat": "spear", "icon": "t_spear", "gold": 25.0, "idle": 0.45, "raised": 1.12, "men": 100, "dmg": 22.0, "tough": 24.0, "chase": 0.0, "screen": 0.0,
		"beats": {"horse": 1.0}, "good": ["hills", "mountain"], "bad": []},
	"heavy": {"name": "重步兵", "cat": "heavy", "icon": "t_heavy", "gold": 30.0, "idle": 0.60, "raised": 1.50, "men": 100, "dmg": 32.0, "tough": 22.0, "chase": 0.0, "screen": 0.0,
		"beats": {"spear": 1.0}, "good": [], "bad": []},
	"horse": {"name": "轻骑兵", "cat": "horse", "icon": "t_horse", "gold": 30.0, "idle": 0.55, "raised": 1.37, "men": 100, "dmg": 22.0, "tough": 15.0, "chase": 30.0, "screen": 30.0,
		"beats": {"bow": 1.0}, "good": ["farmland", "plains"], "bad": ["hills", "mountain", "wetland"]},
	"huscarl": {"name": "亲兵", "cat": "heavy", "icon": "t_guard", "gold": 38.0, "idle": 0.76, "raised": 1.92, "men": 100, "dmg": 40.0, "tough": 26.0, "chase": 0.0, "screen": 24.0,
		"beats": {"spear": 1.0, "bow": 1.0}, "good": ["forest"], "bad": []},
	"teulu": {"name": "家兵", "cat": "horse", "icon": "t_horse", "gold": 36.0, "idle": 0.66, "raised": 1.65, "men": 100, "dmg": 25.0, "tough": 25.0, "chase": 35.0, "screen": 30.0,
		"beats": {"bow": 1.0}, "good": ["farmland", "plains", "hills", "forest"], "bad": []},
	"house_guard": {"name": "家族卫队", "cat": "heavy", "icon": "t_guard", "gold": 50.0, "idle": 0.0, "raised": 1.00, "men": 100, "dmg": 40.0, "tough": 32.0, "chase": 0.0, "screen": 24.0,
		"beats": {"spear": 2.0, "bow": 2.0}, "good": [], "bad": []},
	"lancer": {"name": "重骑兵", "cat": "horse", "icon": "t_horse", "gold": 65.0, "idle": 1.05, "raised": 2.62, "men": 50, "dmg": 100.0, "tough": 35.0, "chase": 20.0, "screen": 0.0,
		"beats": {"bow": 1.0}, "good": ["farmland", "plains"], "bad": ["hills", "mountain", "wetland"]},
	"crossbow": {"name": "弩手", "cat": "bow", "icon": "t_crossbow", "gold": 38.0, "idle": 0.54, "raised": 1.35, "men": 100, "dmg": 39.0, "tough": 14.0, "chase": 0.0, "screen": 0.0,
		"beats": {"heavy": 1.0, "horse": 0.5}, "good": ["hills"], "bad": ["forest"]},
	"trebuchet": {"name": "配重投石机", "cat": "", "icon": "t_engine", "gold": 40.0, "idle": 0.30, "raised": 0.75, "men": 10, "dmg": 0.0, "tough": 0.0, "chase": 0.0, "screen": 0.0,
		"beats": {}, "good": [], "bad": [], "siege": 0.6},
	"bombards": {"name": "攻城炮", "cat": "", "icon": "t_bombard", "gold": 80.0, "idle": 0.64, "raised": 1.60, "men": 10, "dmg": 0.0, "tough": 0.0, "chase": 0.0, "screen": 0.0,
		"beats": {}, "good": [], "bad": [], "siege": 1.2},
	"engine": {"name": "投石机", "cat": "", "icon": "t_engine", "gold": 22.0, "idle": 0.16, "raised": 0.41, "men": 10, "dmg": 0.0, "tough": 0.0, "chase": 0.0, "screen": 0.0,
		"beats": {}, "good": [], "bad": [], "siege": 0.3},
}.merged(LocalLore.units())
const LEVY := {"name": "农民兵", "cat": "", "icon": "helmet", "dmg": 10.0, "tough": 10.0, "chase": 0.0, "screen": 0.0, "beats": {}, "good": [], "bad": []}
const CATS := {"light": "轻步兵", "bow": "弓箭手", "spear": "长矛兵", "heavy": "重步兵", "horse": "骑兵"}
const COUNTER := 0.45            # 一比一时被克的少多少伤害 (照三代)
const COUNTER_MAX := 0.9
const GOOD_DMG := 0.3            # 好地形: 伤害 +30%, 韧性 +15%; 坏地形反过来 (我们定的)
const GOOD_TOUGH := 0.15

const SLOTS := 2                 # 几队: 2, 有公国头衔 3, 有王国头衔 4 (照三代的伯爵、公爵、国王)
const SIZE := 3                  # 每队最多扩到几倍
const REFILL := 0.1              # 每月补一成 (补的时候按打仗的价付)
const OVER := 0.2                # 超过上限, 每多一队养兵贵两成

const KNIGHTS := 3               # 骑士几个: 3, 有公国头衔 4, 有王国头衔 5, 军事每 10 点多一个 (三代 5 / 6 / 7)
const KNIGHT_DMG := 50.0         # 武力每点的伤害 (照三代: 武力 10 的一个顶 50 个农民兵)
const KNIGHT_MIN := 4            # 武力不到 4 的不自动上场
const KNIGHT_CAPTURE := 0.1      # 打输了被抓、战死、受伤 (照三代; 全军覆没翻倍, 武力高的少)
const KNIGHT_DIE := 0.05
const KNIGHT_HURT := 0.1
const KNIGHT_WIN_DIE := 0.01
const KNIGHT_WIN_HURT := 0.04
const INVITE_GOLD := 30.0        # 决议「招武士」: 来两个武士, 五年一次 (我们定的)
const INVITE_YEARS := 5
const START_MEN := 2             # 开局每个国王至少有几个能当骑士的

const CHASE_DMG := 0.17          # 追逃兵: 追击每点 0.17、掩护每点挡 0.33, 追三天 (照三代)
const SCREEN_BLOCK := 0.33
const CHASE_DAYS := 3.0

## 雇佣兵 (按史料只有诺斯人和诺斯-盖尔人的船队; 三年一签、一次付清、续约同价照三代; 人数、价钱是我们定的)
const BANDS := {
	"dublin": {"name": "都柏林船队", "culture": "norse", "home": "dublin", "men": 300, "regs": ["huscarl", "spear"], "knights": 3, "price": 100},
	"orkney": {"name": "奥克尼船队", "culture": "norse", "home": "orkney", "men": 200, "regs": ["huscarl"], "knights": 2, "price": 65},
	"isles": {"name": "群岛船队", "culture": "norse_gael", "home": "skye", "men": 250, "regs": ["light", "bow"], "knights": 2, "price": 65},
	"man": {"name": "马恩船队", "culture": "norse_gael", "home": "man", "men": 150, "regs": ["light"], "knights": 2, "price": 40},
	"york": {"name": "约克船队", "culture": "norse", "home": "york", "men": 400, "regs": ["huscarl", "heavy", "horse"], "knights": 4, "price": 160},
}
const BAND_YEARS := 3
const BAND_REFILL := 0.3         # 补兵快三倍 (照三代)
const AI_SHARE := 0.35           # 电脑平时养兵最多花收入的几成
const BAND_KNIGHT := 11          # 船队里的骑士武力多少

var w: World
var rng := RandomNumberGenerator.new()
var regs := {}                   # 人的 id -> [{type, size, men, fled, free}] 他的常备兵 (free 不用养、不补的: 维京大军的亲兵)
var orders := {}                 # 人的 id -> {yes: [], no: []} 点名要上场的、不许上场的
var bands := {}                  # 船队 -> {men, fled, regs, by 谁雇的, until 到哪天, asked 问过续约没有}
var _men := {}                   # 国家 -> [能上场的人] (每月重算)
var _list := {}                  # 人的 id -> [骑士] (每月重算, 换了人就重算)


func _init(p_world: World) -> void:
	w = p_world


static func info(type: String) -> Dictionary:
	return TYPES.get(type, LEVY)


# ---- 开局 ----

func setup(only := "") -> void:
	if only == "":
		for id in BANDS:
			bands[id] = _fresh_band(id)
	var realms: Array = w.realm_order if only == "" else [only]
	for rid in realms:
		var k := w.ruler(rid)
		var n := w.counties_of(rid).size()
		if k.id == "" or off:
			continue
		if rid == "great_army":
			regs[k.id] = [{"type": "huscarl", "size": 2, "men": 200.0, "fled": 0.0, "free": true}]
			w.realms[rid].special = maxi(0, int(w.realms[rid].get("special", 0)) - 200)  # 2000 人里有 200 个亲兵
			continue
		for i in (3 if n >= 10 else (2 if n >= 4 else 1)):
			var t := pick_type(k, _room(k))
			if t != "":
				_add(k, t)
	index()
	for rid in realms:
		if off:
			break
		var k := w.ruler(rid)
		for i in START_MEN - candidates(k).size():
			_newcomer(k, rng.randf() < 0.5)
	index()


func _fresh_band(id: String) -> Dictionary:
	var b: Dictionary = BANDS[id]
	return {"men": float(b.men), "fled": 0.0, "by": "", "until": 0, "asked": false,
			"regs": b.regs.map(func(t: String) -> Dictionary: return {"type": t, "size": 1, "men": float(TYPES[t].men), "fled": 0.0})}


# ---- 常备兵 ----

## 0 没有头衔的小国王和封臣, 1 有公国头衔, 2 有王国头衔
func rank_of(p: Person) -> int:
	if p.realm != "" and w.realms.has(p.realm):
		if w.rank_bonus(p) > 0:
			return 2
		return 1 if not w.realms[p.realm].get("titles", []).is_empty() else 0
	return 1 if w.viceroy_duchy(p) != "" else 0


func slots(p: Person) -> int:
	return SLOTS + rank_of(p) + int(p.mod("regs"))


func of(p: Person) -> Array:
	return regs.get(p.id, []) if p != null else []


## 占名额的有几队 (不用养的不算)
func used(p: Person) -> int:
	return of(p).filter(func(r: Dictionary) -> bool: return not r.get("free", false)).size()


static func full(r: Dictionary) -> float:
	return float(int(TYPES[r.type].men) * int(r.size))


## 这种兵他能不能养 (文化、发明、传承): 空 = 能
func need(p: Person, type: String) -> String:
	if not TYPES.has(type):
		return "没有这种兵"
	if TYPES[type].has("line"):
		return "" if w.cultures.knows(p.culture,type) else "先学会「%s」"%Cultures.INVENTIONS[type].name
	match type:
		"huscarl":
			return "" if w.cultures.has_tradition(p.culture, "hird") else "你的文化没有「%s」这条传统" % Cultures.TRADITIONS.hird.name
		"teulu":
			return "" if p.culture in ["welsh", "cumbric"] else "只有威尔士人和坎布里亚人有"
		"house_guard":
			if p.mod("house_guard") == 0.0:
				return "要先学会传承「家兵」"
			return "只能有一队" if of(p).any(func(r: Dictionary) -> bool: return r.type == "house_guard") else ""
		"lancer":
			return "" if w.cultures.knows(p.culture, "knights") else "你的文化还不会「%s」" % Cultures.INVENTIONS.knights.name
		"crossbow", "trebuchet", "bombards":
			return "" if w.cultures.knows(p.culture, type) else "先学会「%s」" % Cultures.INVENTIONS[type].name
		"engine":
			return "" if w.cultures.knows(p.culture, "mangonel") else "你的文化还不会「%s」" % Cultures.INVENTIONS.mangonel.name
	return ""


## 窗口里列哪几种 (别族才有的不列)
func shown(p: Person) -> Array:
	return TYPES.keys().filter(func(t: String) -> bool:
		return need(p, t) == "" or (TYPES[t].has("line") and w.cultures.local_match(p.culture,TYPES[t])) or t in ["lancer", "engine"] or (t in ["crossbow", "trebuchet", "bombards"] and int(w.cultures.all[p.culture].era) >= Cultures.INVENTIONS[t].era))


func currency(p: Person) -> String:
	return "威望" if w.government(p) == "tribal" else "金币"


func funds(p: Person) -> float:
	return p.prestige if w.government(p) == "tribal" else p.gold


func _spend(p: Person, type: String) -> void:
	if w.government(p) == "tribal":
		p.prestige -= cost(p, type)
	else:
		p.gold -= cost(p, type)


func cost(p: Person, type: String) -> float:
	return roundf(TYPES[type].gold * (1.0 - minf(0.5, p.mod("reg_cut"))))


## 新来的兵现在能不能到军队里: 空 = 能 (军队没征, 或者停在自己人的地上又没在打仗)
func join_problem(p: Person) -> String:
	var a := army_with(p)
	if a.is_empty():
		return ""
	if int(a.battle) != -1:
		return "军队正在打仗"
	if int(a.retreat) > 0 or not w.warfare.friendly(a.owner, w.warfare.controller(w.by_id[a.loc])):
		return "军队要先回到自己人的地上"
	return ""


func recruit_problem(p: Person, type: String) -> String:
	if not w.is_landed(p):
		return "没有领地"
	var why := need(p, type)
	if why != "":
		return why
	if used(p) >= slots(p):
		return "满了 (最多 %d 队)" % slots(p)
	if funds(p) < cost(p, type):
		return "%s不够 (有 %d, 要 %d)" % [currency(p), int(funds(p)), int(cost(p, type))]
	return join_problem(p)


func recruit(p: Person, type: String) -> Dictionary:
	var why := recruit_problem(p, type)
	if why != "":
		return {"ok": false, "text": why}
	_spend(p, type)
	_add(p, type)
	return {"ok": true, "text": "招了一队%s (%d 人)" % [TYPES[type].name, int(TYPES[type].men)]}


func _add(p: Person, type: String) -> void:
	if not regs.has(p.id):
		regs[p.id] = []
	regs[p.id].append({"type": type, "size": 1, "men": float(TYPES[type].men), "fled": 0.0})


func size_limit(p: Person) -> int:
	return SIZE + (2 if w.cultures.knows(p.culture, "contracts") else 0)


func grow_problem(p: Person, r: Dictionary) -> String:
	if r.get("free", false):
		return "这队扩不了"
	if int(r.size) >= size_limit(p):
		return "最多 %d 人" % int(full(r))
	if funds(p) < cost(p, r.type):
		return "%s不够 (有 %d, 要 %d)" % [currency(p), int(funds(p)), int(cost(p, r.type))]
	return join_problem(p)


## 一队扩大一倍的人 (跟新招一样的价, 照三代)
func grow(p: Person, r: Dictionary) -> Dictionary:
	var why := grow_problem(p, r)
	if why != "":
		return {"ok": false, "text": why}
	_spend(p, r.type)
	r.size = int(r.size) + 1
	r.men = float(r.men) + float(TYPES[r.type].men)
	return {"ok": true, "text": "%s扩到 %d 人" % [TYPES[r.type].name, int(full(r))]}


func dismiss(p: Person, r: Dictionary) -> Dictionary:
	var a := army_with(p)
	if not a.is_empty() and int(a.battle) != -1:
		return {"ok": false, "text": "军队正在打仗"}
	regs[p.id].erase(r)
	return {"ok": true, "text": "解散了一队%s" % TYPES[r.type].name}


## 他的兵在哪支军队里 (内战里跟着带头的人), 没有是空的
func army_with(p: Person) -> Dictionary:
	if w.warfare == null or w.warfare.armies.is_empty():
		return {}
	for a in w.warfare.armies.values():
		if a.owner == p.id or a.get("pool", []).has(p.id):
			return a
	return {}


## 常备兵每月花多少钱: 平时便宜, 征着和正在补人的时候贵
func pay(p: Person) -> float:
	if of(p).is_empty():
		return 0.0
	var a := army_with(p)
	return _pay(p, not a.is_empty()) * (0.5 if a.has("raid") else 1.0)


## 征起来以后每月多少
func pay_out(p: Person) -> float:
	return _pay(p, true)


func _pay(p: Person, out: bool) -> float:
	var list := of(p)
	var total := 0.0
	for r in list:
		if r.get("free", false):
			continue
		var t: Dictionary = TYPES[r.type]
		total += int(r.size) * float(t.raised if out or float(r.men) < full(r) - 0.5 else t.idle)
	return total * (1.0 + OVER * maxi(0, used(p) - slots(p))) * (1.0 - minf(0.8, p.mod("reg_upkeep") + p.mod("dread_upkeep") * p.dread))


# ---- 骑士 ----

func knight_slots(p: Person) -> int:
	var horse: int = w.household.level(p, "horse") if w.household != null else 0
	return KNIGHTS + rank_of(p) + p.skill("martial", w.today) / 10 + int(p.mod("knights")) + (1 if horse >= 4 else 0)


## 每月看一遍谁能上场 (按国家分好, 武力高的在前: 只排这一次, 后面就不用再排)
func index() -> void:
	_men = {}
	_list = {}
	for q in w.living.values():
		if not _able(q):
			continue
		var rid := w.home_realm(q)
		if rid == "" and q.court.begins_with("r:"):
			rid = q.court.substr(2)
		if rid == "":
			continue
		if not _men.has(rid):
			_men[rid] = []
		_men[rid].append([q.skill("prowess", w.today), q])
	for rid in _men:
		_men[rid].sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1].id < b[1].id)
		_men[rid] = _men[rid].map(func(x: Array) -> Person: return x[1])


func dirty() -> void:
	_list = {}


## 身体、年纪这些行不行 (跟谁打不看)
func _able(q: Person) -> bool:
	return q.alive and q.realm == "" and q.prisoner_of == "" and q.hostage_of == "" and q.guest_until == 0 and not q.clergy and q.journey.is_empty() \
			and q.adult(w.today) and not q.has_trait("blind") and not q.has_trait("severely_injured") and not q.has_trait("brutally_mauled")


## 能当他骑士的人, 武力高的在前: 家里的、住在他那里的, 国王还有封臣和国内没领地的人
func candidates(p: Person) -> Array:
	var rid := w.realm_of_person(p)
	var key: String = w.council.key_of(p) if w.council != null else ""
	var out := []
	for q in _men.get(rid, []):
		if q == p or q.id == w.player or not _able(q):
			continue
		if q.female and not p.equal_rite():
			continue
		if w.warfare != null and (w.warfare.is_rebel(q.id) or (w.warfare.is_rebel(p.id) and w.is_landed(q))):
			continue
		if p.realm == "" and (w.is_landed(q) or (q.house != p.house and (key == "" or q.court != key))):
			continue
		if p.realm != "" and q.court != "" and q.court != key:
			continue
		out.append(q)
	return out


## 他现在的骑士: 点了名的先上, 再按武力; 继承人和玩家自己不自动上
func knights_of(p: Person) -> Array:
	if off:
		return []
	if _list.has(p.id):
		return _list[p.id].filter(func(q: Person) -> bool: return _able(q))
	var o: Dictionary = orders.get(p.id, {"yes": [], "no": []})
	var next: Person = w.heir(p.realm, w.today) if p.realm != "" else null
	var first := []
	var rest := []
	for q in candidates(p):
		if o.no.has(q.id):
			continue
		if o.yes.has(q.id):
			first.append(q)
		elif q != next and q.skill("prowess", w.today) >= KNIGHT_MIN:
			rest.append(q)
	_list[p.id] = (first + rest).slice(0, knight_slots(p))
	return _list[p.id]


func is_knight(owner: Person, q: Person) -> bool:
	return owner != null and knights_of(owner).has(q)


## 点名: yes 一定上, no 不许上, 空的 = 看武力
func order(p: Person, q: Person, what: String) -> Dictionary:
	if not orders.has(p.id):
		orders[p.id] = {"yes": [], "no": []}
	orders[p.id].yes.erase(q.id)
	orders[p.id].no.erase(q.id)
	if what != "":
		orders[p.id][what].append(q.id)
	dirty()
	return {"ok": true, "text": {"yes": "%s上场", "no": "%s不上场", "": "%s上不上场看武力"}[what] % q.name}


func ordered(p: Person, q: Person) -> String:
	var o: Dictionary = orders.get(p.id, {"yes": [], "no": []})
	return "yes" if o.yes.has(q.id) else ("no" if o.no.has(q.id) else "")


## 一支军队里的骑士 (带兵的人不算, 他另外算优势)
func knights_in(a: Dictionary) -> Array:
	var busy := {}
	for x in w.warfare.armies.values():
		busy[x.get("commander", "")] = true
	var out := []
	for id in owners(a):
		for q in knights_of(w.people[id]):
			if not busy.has(q.id) and not out.has(q):
				out.append(q)
	return out


## 骑士厉害几成: 元帅训练、养马官、技能、文化、传承
func knight_power(p: Person) -> float:
	return 1.0 + Councils.TRAIN_DAMAGE * w.council.task_skill(p, "train") + Household.HORSE * w.household.level(p, "horse") + p.mod("knight_power")


func _newcomer(p: Person, better: bool) -> Person:
	var q := w.household.stranger(p, "guard", better, rng)
	q.court = "r:" + p.realm if p.realm != "" else w.council.key_of(p)
	w._register(q)
	return q


func invite_problem(p: Person) -> String:
	if w.council.key_of(p) == "":
		return "没有宫廷"
	if int(p.decision_used.get("invite", -100000)) + INVITE_YEARS * GameDate.YEAR_DAYS > w.today:
		return "五年内招过了"
	if p.gold < INVITE_GOLD:
		return "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(INVITE_GOLD)]
	return ""


## 决议「招武士」: 来两个武力好的人住进宫廷
func invite(p: Person) -> Dictionary:
	var why := invite_problem(p)
	if why != "":
		return {"ok": false, "text": why}
	p.gold -= INVITE_GOLD
	p.decision_used["invite"] = w.today
	var names := []
	for i in 2:
		var q := _newcomer(p, true)
		names.append("%s (武力 %d)" % [q.name, q.skill("prowess", w.today)])
	index()
	return {"ok": true, "text": "来了两个武士: " + "、".join(names)}


func decisions(p: Person) -> Array:
	if off or w.council.key_of(p) == "":
		return []
	var why := invite_problem(p)
	return [{"id": "invite", "name": "招武士", "icon": "helmet", "desc": "来两个武力好的人, 花 %d 金币, 五年一次" % int(INVITE_GOLD),
			"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return invite(p)}]


# ---- 雇佣兵 ----

func band_name(id: String) -> String:
	return BANDS[id].name


func band_limit(p: Person) -> int:
	return 1 + p.skill("martial", w.today) / 10 + (1 if rank_of(p) >= 2 else 0) + int(p.mod("mercs"))


func hired(p: Person) -> Array:
	return bands.keys().filter(func(id: String) -> bool: return bands[id].by == p.id)


func price(p: Person, id: String) -> float:
	return roundf(BANDS[id].price * (1.0 - minf(0.5, p.mod("merc_cut"))))


## 一支船队现在几个人 (农民兵一样的 + 常备兵)
func band_men(id: String) -> int:
	var n: float = bands[id].men
	for r in bands[id].regs:
		n += float(r.men)
	return int(n)


func hire_problem(p: Person, id: String) -> String:
	var b: Dictionary = bands[id]
	if b.by == p.id:
		return "已经雇了"
	if b.by != "":
		return "%s雇着" % (w.people[b.by].name if w.people.has(b.by) else "别人")
	if p.realm == "" and not w.warfare.is_rebel(p.id):
		return "只有国王和造反的人能雇"
	if hired(p).size() >= band_limit(p):
		return "满了 (最多雇 %d 支)" % band_limit(p)
	if p.gold < price(p, id):
		return "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(price(p, id))]
	return join_problem(p)


func hire(p: Person, id: String) -> Dictionary:
	var why := hire_problem(p, id)
	if why != "":
		return {"ok": false, "text": why}
	p.gold -= price(p, id)
	bands[id].by = p.id
	bands[id].until = w.today + BAND_YEARS * GameDate.YEAR_DAYS
	bands[id].asked = false
	return {"ok": true, "text": "雇了%s (%d 人), 干三年" % [band_name(id), band_men(id)]}


func extend_problem(p: Person, id: String) -> String:
	if bands[id].by != p.id:
		return "没雇他们"
	if p.gold < price(p, id):
		return "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(price(p, id))]
	return ""


func extend(p: Person, id: String) -> Dictionary:
	var why := extend_problem(p, id)
	if why != "":
		return {"ok": false, "text": why}
	p.gold -= price(p, id)
	bands[id].until = int(bands[id].until) + BAND_YEARS * GameDate.YEAR_DAYS
	bands[id].asked = false
	return {"ok": true, "text": "%s再干三年" % band_name(id)}


func let_go(id: String) -> void:
	bands[id].by = ""
	bands[id].until = 0
	bands[id].asked = false


# ---- 打仗时每一种兵 ----

## 这支军队是谁的兵合成的 (内战里有好几个人)
func owners(a: Dictionary) -> Array:
	if a.get("detached", false):
		return []
	return a.get("pool", [a.owner]).filter(func(id: String) -> bool: return w.people.has(id))


## 一支军队里的每一堆兵: [{src 存在哪, key 人数的名字, type}] (投石机不打仗, 不在里面)
func units(a: Dictionary) -> Array:
	var out := []
	if float(a.get("levy", 0.0)) > 0.0 or float(a.get("fled_levy", 0.0)) > 0.0:
		out.append({"src": a, "key": "levy", "type": "levy"})
	if float(a.get("special", 0.0)) > 0.0 or float(a.get("fled_special", 0.0)) > 0.0:
		out.append({"src": a, "key": "special", "type": "levy"})
	if off or a.get("detached", false):
		return out
	for id in a.get("pool", [a.owner]):
		for r in regs.get(id, []):
			if not TYPES[r.type].has("siege"):
				out.append({"src": r, "key": "men", "type": r.type})
	for id in bands:
		if bands[id].by != "" and (bands[id].by == a.owner or a.get("pool", []).has(bands[id].by)):
			out.append({"src": bands[id], "key": "men", "type": "levy"})
			for r in bands[id].regs:
				out.append({"src": r, "key": "men", "type": r.type})
	return out


## 常备兵和雇佣兵一共几个人 (不算农民兵)
func men_with(a: Dictionary) -> float:
	if off or a.get("detached", false):
		return 0.0
	var n := 0.0
	for id in a.get("pool", [a.owner]):
		for r in regs.get(id, []):
			if not TYPES[r.type].has("siege"):
				n += float(r.men)
	for b in bands.values():
		if b.by != "" and (b.by == a.owner or a.get("pool", []).has(b.by)):
			n += float(b.men)
			for r in b.regs:
				n += float(r.men)
	return n


static func _ground(type: String, terrain: String) -> int:
	var t := info(type)
	return 1 if t.good.has(terrain) else (-1 if t.bad.has(terrain) else 0)


## 每一类被克了几成: {类: 0 到 0.9}
func countered(mine: Array, foes: Array, foe_bonus := 0.0) -> Dictionary:
	var own := {}
	var hit := {}
	for u in mine:
		var c: String = info(u.type).cat
		if c != "":
			own[c] = own.get(c, 0.0) + float(u.src[u.key])
	for u in foes:
		var beats: Dictionary = info(u.type).beats
		for c in beats:
			hit[c] = hit.get(c, 0.0) + float(u.src[u.key]) * float(beats[c])
	var out := {}
	for c in own:
		if own[c] > 0.0 and hit.get(c, 0.0) > 0.0:
			out[c] = minf(COUNTER_MAX, COUNTER * hit[c] / own[c] * (1.0 + foe_bonus))
	return out


## 一边每天打出多少伤害 (没算优势和一起上的人数); reg 常备兵厉害几倍
func damage(mine: Array, foes: Array, terrain: String, reg := 1.0, foe_counter := 0.0) -> float:
	var weak := countered(mine, foes, foe_counter)
	var total := 0.0
	for u in mine:
		var t := info(u.type)
		var d: float = float(u.src[u.key]) * float(t.dmg)
		if t.cat != "":
			d *= reg * (1.0 + GOOD_DMG * _ground(u.type, terrain)) * (1.0 - float(weak.get(t.cat, 0.0)))
		total += d
	return total


## 骑士每天打出多少伤害 (船队的骑士按人数算)
func knight_damage(side: Array) -> float:
	if off:
		return 0.0
	var total := 0.0
	for a in side:
		var best := 1.0
		for id in owners(a):
			best = maxf(best, knight_power(w.people[id]))
		for q in knights_in(a):
			total += q.skill("prowess", w.today) * KNIGHT_DMG * best
		for id in bands:
			if bands[id].by != "" and owners(a).has(bands[id].by):
				total += int(BANDS[id].knights) * BAND_KNIGHT * KNIGHT_DMG * band_men(id) / _band_full(id)
	return total


func _band_full(id: String) -> float:
	var n := float(BANDS[id].men)
	for t in BANDS[id].regs:
		n += float(TYPES[t].men)
	return n


## 挨了这么多伤害: 按人数分给每一堆兵, 韧性高的死得少。返回少了几个人
func take(list: Array, dmg: float, terrain: String, reg := 1.0) -> float:
	var total := 0.0
	for u in list:
		total += float(u.src[u.key])
	if total <= 0.0:
		return 0.0
	var lost := 0.0
	for u in list:
		var men: float = u.src[u.key]
		if men <= 0.0:
			continue
		var t := info(u.type)
		var tough: float = t.tough
		if t.cat != "":
			tough *= reg * (1.0 + GOOD_TOUGH * _ground(u.type, terrain))
		var n := minf(men, dmg * men / total / tough)
		u.src[u.key] = men - n
		var f: String = "fled" if u.key == "men" else "fled_" + u.key
		u.src[f] = float(u.src.get(f, 0.0)) + n * (1.0 - War.KILLED_SHARE)
		lost += n
	return lost


## 打完了, 逃散的回来几成 (keep)
func rally(list: Array, keep: float) -> void:
	for u in list:
		var f: String = "fled" if u.key == "men" else "fled_" + u.key
		u.src[u.key] = float(u.src[u.key]) + float(u.src.get(f, 0.0)) * keep
		u.src[f] = 0.0


## 逃兵被多追死几成 (骑兵追得狠, 有掩护的跑得掉): 可以是负的
func chase_more(winners: Array, losers: Array, routed: float) -> float:
	var hit := 0.0
	var block := 0.0
	for u in winners:
		hit += float(u.src[u.key]) * float(info(u.type).chase)
	for u in losers:
		var f: String = "fled" if u.key == "men" else "fled_" + u.key
		block += (float(u.src[u.key]) + float(u.src.get(f, 0.0))) * float(info(u.type).screen)
	return (hit * CHASE_DMG - block * SCREEN_BLOCK) * CHASE_DAYS / War.TOUGHNESS / maxf(1.0, routed)


## 投石机: 围城每天多几点
func siege_bonus(a: Dictionary) -> float:
	if off or a.get("detached", false):
		return 0.0
	var v := 0.0
	for id in a.get("pool", [a.owner]):
		for r in regs.get(id, []):
			if TYPES[r.type].has("siege"):
				v += float(TYPES[r.type].siege) * float(r.men) / float(TYPES[r.type].men)
	return v


## 常备兵、骑士、雇佣兵顶多少个农民兵 (电脑比谁强用)
func worth(p: Person) -> float:
	if off or p == null:
		return 0.0
	var v := 0.0
	for r in of(p):
		v += _reg_worth(r)
	for q in knights_of(p):
		v += q.skill("prowess", w.today) * KNIGHT_DMG / 10.0 * 0.5
	for id in hired(p):
		v += band_worth(id)
	return v


func _reg_worth(r: Dictionary) -> float:
	var t: Dictionary = TYPES[r.type]
	return float(r.men) * sqrt(float(t.dmg) * float(t.tough)) / 10.0


func band_worth(id: String) -> float:
	var v: float = bands[id].men
	for r in bands[id].regs:
		v += _reg_worth(r)
	return v + int(BANDS[id].knights) * BAND_KNIGHT * KNIGHT_DMG / 10.0 * 0.5


## 满员的时候一共几个人 (战争分数算死了几成)
func full_men(p: Person) -> float:
	var n := 0.0
	for r in of(p):
		if not TYPES[r.type].has("siege"):
			n += full(r)
	for id in hired(p):
		n += _band_full(id)
	return n


## 军队里都有什么兵, 给界面看: [[名字, 人数], ...]
func summary(a: Dictionary) -> Array:
	var out := {}
	for u in units(a):
		var n: String = info(u.type).name if u.type != "levy" else ("雇来的人" if bands.values().has(u.src) else ("农民兵" if u.key == "levy" else "不用养的兵"))
		out[n] = out.get(n, 0.0) + float(u.src[u.key])
	var rows := []
	for n in out:
		if out[n] >= 1.0:
			rows.append([n, int(out[n])])
	return rows


# ---- 打完仗, 骑士怎么样了 ----

## 返回 {dead, captured, hurt} (人的 id); 被抓、战死的由 Warfare 一起处理
func after_battle(a: Dictionary, lost: bool, wiped: bool, winner: String, day: int, events: Array) -> Dictionary:
	var out := {"dead": [], "captured": [], "hurt": []}
	if off:
		return out
	for q in knights_in(a):
		var patron := w.grand.bearer(q) if not w.grand.honours.is_empty() else ""
		if not lost and patron != "":
			w.grand.glory(q, 60)
		var k: float = maxf(0.1, (30.0 - q.skill("prowess", day)) / 30.0) * (1.0 - q.mod("safe")) * (2.0 if lost and wiped else 1.0)
		if patron != "":
			k *= 1.0 - 0.05 * w.grand.rank(w.grand.honours[patron])
		var r := rng.randf()
		if lost and winner != "" and r < KNIGHT_CAPTURE * k:
			out.captured.append(q.id)
			continue
		r = rng.randf()
		if r < (KNIGHT_DIE if lost else KNIGHT_WIN_DIE) * k:
			out.dead.append(q.id)
		elif r < ((KNIGHT_DIE + KNIGHT_HURT) if lost else (KNIGHT_WIN_DIE + KNIGHT_WIN_HURT)) * k:
			w.wound(q, day, events, "打仗受了重伤")
			out.hurt.append(q.id)
	return out


## 军队没了: 常备兵都死光了, 队伍还在, 以后慢慢补
func wipe(a: Dictionary) -> void:
	if a.get("detached", false):
		return
	for id in a.get("pool", [a.owner]):
		for r in regs.get(id, []):
			r.men = 0.0
			r.fled = 0.0
	for b in bands.values():
		if b.by != "" and (b.by == a.owner or a.get("pool", []).has(b.by)):
			b.men = 0.0
			b.fled = 0.0
			for r in b.regs:
				r.men = 0.0
				r.fled = 0.0


# ---- 有人死了 ----

## 常备兵传给接班的 (他自己有的加起来, 超过上限的散了, 照三代); 雇的船队接着给接班的干
func on_death(p: Person, heir: Person) -> void:
	orders.erase(p.id)
	dirty()
	var mine: Array = regs.get(p.id, [])
	regs.erase(p.id)
	var ok := heir != null and (p.realm != "" or heir.realm != "" or heir.house == p.house) and not (p.realm == "" and heir.house != p.house)
	if ok and not mine.is_empty():
		if not regs.has(heir.id):
			regs[heir.id] = []
		for r in mine:
			if r.get("free", false) or used(heir) < slots(heir):
				regs[heir.id].append(r)
	for id in bands:
		if bands[id].by == p.id:
			if ok:
				bands[id].by = heir.id
			else:
				let_go(id)


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	if off:
		return
	index()
	for pid in regs.keys():
		var p: Person = w.people.get(pid)
		if p == null or not p.alive or (not w.is_landed(p) and not w.warfare.is_rebel(pid)) or regs[pid].is_empty():
			if p == null or not p.alive or army_with(p).is_empty():
				regs.erase(pid)
			continue
		if army_with(p).is_empty():
			for r in regs[pid]:
				r.fled = 0.0
		if funds(p) < 0.0 or join_problem(p) != "":
			continue  # 欠着钱、在敌人地上补不了
		for r in regs[pid]:
			if not r.get("free", false):
				r.men = minf(full(r), float(r.men) + full(r) * REFILL)
	for id in bands:
		_band_month(id, day, events)
	for rid in w.realm_order.duplicate():
		if w.realms.has(rid):
			_ai(w.ruler(rid), day)
			for v in w.vassals_of(w.ruler(rid)):
				_ai(v, day)


func _band_month(id: String, day: int, events: Array) -> void:
	var b: Dictionary = bands[id]
	var p: Person = w.people.get(b.by) if b.by != "" else null
	if b.by != "" and (p == null or not p.alive or (p.realm == "" and not w.warfare.is_rebel(p.id))):
		let_go(id)
		p = null
	if p == null or join_problem(p) == "":
		b.men = minf(float(BANDS[id].men), float(b.men) + BANDS[id].men * BAND_REFILL)
		for r in b.regs:
			r.men = minf(full(r), float(r.men) + full(r) * BAND_REFILL)
	if p == null:
		return
	if p.id == w.player:
		if not b.asked and day >= int(b.until) - GameDate.YEAR_DAYS / 12:
			b.asked = true
			events.append({"type": "band_ask", "band": id, "day": day})
	elif day >= int(b.until) - GameDate.YEAR_DAYS / 12 and w.warfare.is_at_war(p.id) and extend_problem(p, id) == "":
		extend(p, id)
	if day >= int(b.until) and (army_with(p).is_empty() or int(army_with(p).battle) == -1):
		let_go(id)
		if p.id == w.player:
			events.append({"type": "band_left", "band": id, "day": day})


# ---- 电脑 ----

## 挑一种兵: 合自己地形的、本族的多挑; 已经有的少挑
func pick_type(p: Person, room := 100.0) -> String:
	var land := {}
	for c in w.lands_of(p):
		land[c.terrain] = land.get(c.terrain, 0) + 1
	var main := ""
	for t in land:
		if main == "" or land[t] > land[main]:
			main = t
	var weights := {}
	var sum := 0.0
	for t in TYPES:
		if need(p, t) != "" or float(TYPES[t].idle) > room:
			continue
		var v: float = {"light": 2.0, "bow": 3.0, "spear": 3.0, "heavy": 4.0, "horse": 2.0, "huscarl": 5.0, "teulu": 5.0, "house_guard": 20.0, "lancer": 4.0, "engine": 0.0, "crossbow": 4.0, "trebuchet": 0.0, "bombards": 0.0}.get(t,5.0)
		var has := of(p).filter(func(r: Dictionary) -> bool: return r.type == t).size()
		if TYPES[t].has("siege") and used(p) >= 2 and p.realm != "":
			if not of(p).any(func(r: Dictionary) -> bool: return TYPES[r.type].has("siege")):
				v = 4.0 * float(TYPES[t].siege) / 0.3
		v *= [1.0, 1.6, 0.3][_ground(t, main)] / (1.0 + 2.0 * has)
		weights[t] = v
		sum += v
	var x := rng.randf() * sum
	for t in weights:
		x -= weights[t]
		if x < 0.0:
			return t
	return ""


## 电脑平时养兵还能多花多少钱 (最多收入的三成半)
func _room(p: Person) -> float:
	var idle := 0.0
	for r in of(p):
		if not r.get("free", false):
			idle += int(r.size) * float(TYPES[r.type].idle)
	if w.government(p) == "tribal":
		return (w.prestige_gain(p).total + pay(p)) * AI_SHARE - idle
	return (w.income(p).gold + pay(p)) * AI_SHARE - idle


## 电脑: 有闲钱就招兵、扩兵、招武士; 打仗打不过又有钱就雇船队; 欠钱太久就解散一队
func _ai(p: Person, _day: int) -> void:
	if p.id == w.player or not p.alive or p.prisoner_of != "":
		return
	if funds(p) < -20.0 and used(p) > 0 and rng.randf() < 0.25:
		var paid := of(p).filter(func(r: Dictionary) -> bool: return not r.get("free", false))
		dismiss(p, paid[paid.size() - 1])
		return
	if p.realm != "" and w.warfare.is_at_war(p.id):
		_ai_hire(p)
	if rng.randf() >= (0.25 if p.realm != "" else 0.04):
		return
	var spare := 40.0 if p.realm != "" else 30.0
	if maxf(p.gold, funds(p)) < spare + 15.0:
		return
	if p.realm != "" and candidates(p).size() < knight_slots(p) and p.gold >= spare + INVITE_GOLD and invite_problem(p) == "" and rng.randf() < 0.3:
		invite(p)
		return
	if funds(p) < spare + 15.0:
		return
	var room := _room(p)
	if used(p) < slots(p):
		var t := pick_type(p, room)
		if t != "" and funds(p) >= cost(p, t) + spare:
			recruit(p, t)
		return
	for r in of(p):
		if grow_problem(p, r) == "" and funds(p) >= cost(p, r.type) + spare * 2.0 and room >= float(TYPES[r.type].idle):
			grow(p, r)
			return


func _ai_hire(p: Person) -> void:
	var foe := 0.0
	var mine: float = w.warfare.strength(p)
	for war in w.warfare.wars_of(p.id):
		var s: int = w.warfare.side(war, p.id)
		var sum := 0.0
		for id in (war.defenders if s == 1 else war.attackers):
			if w.people.has(id):
				sum += w.warfare.strength(w.people[id])
		foe = maxf(foe, sum)
	if foe < mine * 0.9:
		return
	var best := ""
	for id in bands:
		if hire_problem(p, id) == "" and (best == "" or band_worth(id) > band_worth(best)):
			best = id
	if best != "":
		hire(p, best)


# ---- 存档 ----

func to_save() -> Dictionary:
	# 每月排的名单也要存: 读档时重排的话, 这个月里长大的、受伤的人会让名单不一样, 接着走就跟没存过的不同了
	var ids := func(d: Dictionary) -> Dictionary:
		var out := {}
		for x in d:
			out[x] = d[x].map(func(q: Person) -> String: return q.id)
		return out
	return {"regs": regs, "orders": orders, "bands": bands, "seed": str(rng.seed), "state": str(rng.state), "men": ids.call(_men), "list": ids.call(_list)}


func from_save(d: Dictionary) -> void:
	if d.is_empty():  # 旧存档: 国王照开局的办法配兵, 不加新人
		index()
		return
	regs = d.regs
	for id in regs:
		for r in regs[id]:
			r.size = int(r.size)
	orders = d.get("orders", {})
	for id in d.get("bands", {}):
		if BANDS.has(id):
			bands[id] = d.bands[id]
			bands[id].until = int(bands[id].until)
			for r in bands[id].regs:
				r.size = int(r.size)
	rng.seed = int(d.seed)
	rng.state = int(d.state)
	if not d.has("men"):
		index()
		return
	_men = _people(d.men)
	_list = _people(d.list)


func _people(d: Dictionary) -> Dictionary:
	var out := {}
	for x in d:
		out[x] = d[x].filter(func(id: String) -> bool: return w.people.has(id)).map(func(id: String) -> Person: return w.people[id])
	return out
