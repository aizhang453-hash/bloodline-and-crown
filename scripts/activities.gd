class_name Activities
extends RefCounted
## 活动 (第 18 块 v1.13, 用户 2026-12-27 说「按推荐」): 宴会、打猎、朝圣、大祭、塔尔蒂大会, 客人和主人都要真的上路。
## 照三代 (官方百科 Activity / Travel, 1.21): 五年一次宴会、两年一次打猎、每个圣地五年一次朝圣; 一个客人都没来就取消、压力 +20;
## 办的时候每 7 天可能出一件事; 底价是三代部落的 10 / 20 / 30 / 40; 带着心思去 (散心、交朋友、勾引、暗杀); 走路跟军队一样快。
## 我们定的: 排场的钱、降多少压力 (百科没写)、路上的危险、打仗时不能办。出境代政见 regencies.gd。塔尔蒂大会是照史料加的 (乌伊尼尔的王七月在布雷加办)。

static var off := false          # 测试开关: 电脑不办活动

## years 几年一次; days 办几天; host / guest 降多少压力; likes 合性格的乘多少
const KINDS := {
	"progress": {"name": "大巡游", "icon": "crown", "years": 10, "days": 5, "host": 10.0, "guest": 0.0, "thanks": "", "likes": {}},
	"tourney": {"name": "比武大会", "icon": "helmet", "years": 10, "days": 7, "host": 10.0, "guest": 0.0, "thanks": "", "likes": {}},
	"wedding": {"name": "盛大婚礼", "icon": "rings", "years": 0, "days": 7, "host": 10.0, "guest": 0.0, "thanks": "", "likes": {}},
	"feast": {"name": "宴会", "icon": "chalice", "years": 5, "days": 14, "host": 40.0, "guest": 20.0, "thanks": "请我赴宴",
		"likes": {"gregarious": 1.5, "gluttonous": 1.5, "drunkard": 1.25, "comfort_eater": 1.25, "generous": 1.25, "greedy": 0.7, "temperate": 0.8, "shy": 0.3, "reclusive": 0.3}},
	"hunt": {"name": "打猎", "icon": "t_bow", "years": 2, "days": 10, "host": 30.0, "guest": 15.0, "thanks": "一起打过猎",
		"likes": {"brave": 1.5, "diligent": 1.5, "athletic": 1.25, "craven": 0.6, "compassionate": 0.7, "lazy": 0.0}},
	"pilgrim": {"name": "朝圣", "icon": "cross", "years": 5, "days": 7, "host": 20.0, "guest": 10.0, "thanks": "",
		"likes": {"zealous": 1.5, "humble": 1.25, "cynical": 0.3}},
	"blot": {"name": "大祭", "icon": "hammer", "years": 5, "days": 9, "host": 25.0, "guest": 15.0, "thanks": "请我去大祭",
		"likes": {"zealous": 1.5, "gregarious": 1.25, "cynical": 0.3}},
	"fair": {"name": "塔尔蒂大会", "icon": "banner", "years": 1, "days": 14, "host": 20.0, "guest": 10.0, "thanks": "请我去大会",
		"likes": {"gregarious": 1.5, "shy": 0.3}},
	"inspect": {"name": "巡查", "icon": "decree", "years": 2, "days": 10, "host": 8.0, "guest": 5.0, "thanks": "教我巡查", "likes": {"diligent": 1.5}},
	"sights": {"name": "看名胜", "icon": "mountain", "years": 0, "days": 3, "host": 5.0, "guest": 0.0, "thanks": "", "likes": {}},
	"peers": {"name": "见小伙伴", "icon": "tree", "years": 3, "days": 5, "host": 12.0, "guest": 8.0, "thanks": "", "likes": {}},
}
const BASE := [10, 20, 30, 40]   # 底价: 小国王和封臣、公国、王国、帝国 (照三代部落的价)
## 排场三档: [名字, 多花多少, 客人好感, 威望, 最多几个客人]
const STYLES := {
	"progress": [["随从", 0, 0, 25, 0], ["仪仗", 20, 0, 50, 0], ["王家车队", 40, 0, 80, 0]],
	"tourney": [["乡间赛场", 10, 5, 25, 6], ["领主看台", 30, 10, 45, 10], ["锦旗高台", 60, 15, 75, 16]],
	"wedding": [["家族典礼", 25, 10, 45, 6], ["盛装典礼", 50, 20, 70, 12], ["华盖庆典", 90, 30, 110, 18]],
	"feast": [["家常便饭", 0, 10, 10, 5], ["像样的席面", 15, 15, 20, 9], ["大摆宴席", 40, 20, 40, 14]],
	"hunt": [["带几个人", 0, 5, 8, 3], ["带上猎犬和鹰", 10, 8, 15, 6], ["围着林子赶", 25, 12, 25, 10]],
	"pilgrim": [["走着去", 0, 0, 0, 0], ["骑马去", 10, 0, 8, 0], ["带着大队人马", 25, 0, 25, 0]],
	"blot": [["杀猪", 0, 10, 5, 6], ["杀牛", 15, 15, 10, 10], ["杀好马", 35, 20, 20, 14]],
	"fair": [["照老规矩", 0, 10, 20, 12], ["请诗人, 赛马", 15, 15, 30, 16], ["大办", 35, 20, 45, 20]],
	"inspect": [["走访农户", 0, 5, 5, 1], ["召集乡老", 10, 10, 10, 1], ["召集全郡", 25, 15, 20, 1]],
	"sights": [["独自上路", 0, 0, 0, 0], ["带个书记", 10, 0, 10, 0], ["带上诗人", 20, 0, 25, 0]],
	"peers": [["一起玩", 0, 10, 0, 4], ["搭小木堡", 5, 15, 0, 6], ["办场赛跑", 10, 20, 0, 8]],
}
const WALK_PIETY := [1.25, 1.0, 0.9]   # 朝圣: 走着去虔诚多
const ALONE_STRESS := 20.0       # 一个客人都没来 (照三代)
const WAIT := 50                 # 最多等客人多少天
const FAR := 45.0                # 路上超过这么多天的不来
const HAPPEN_DAYS := 7           # 照三代: 每 7 天看一次出不出事
const HAPPEN := 0.6

## 意图 (照三代)
const INTENTS := {"relax": "散心", "friend": "交朋友", "seduce": "勾引", "murder": "找机会下手"}
const RELAX := 1.25              # 散心的压力多降一些

## 出门 (照三代挑了四样, 价钱乘头衔: 1 / 2 / 3)
const KIT := {
	"guards": {"name": "护卫", "gold": 5, "speed": 0.1, "safe": 12.0, "desc": "快一成, 路上安全得多"},
	"guide": {"name": "向导", "gold": 2, "speed": 0.0, "safe": 0.0, "desc": "山里、林子里、湿地安全得多"},
	"captain": {"name": "老船长", "gold": 3, "speed": 0.0, "safe": 0.0, "desc": "坐船安全得多"},
	"haste": {"name": "赶路", "gold": 0, "speed": 0.2, "safe": -5.0, "desc": "快两成, 容易出事"},
}
const KIT_MAX := 2
const DANGER := {"farmland": 0.0, "plains": 2.0, "hills": 6.0, "forest": 8.0, "wetland": 10.0, "mountain": 14.0}
const SEA_DANGER := 12.0
const RISK := 0.35               # 危险每一点, 走过一块地出事的机会 (百分之几)
const NICE := 0.12               # 玩家走过一块地, 碰到平常事的机会
const ROME_GATE := "canterbury"  # 从这里过海去罗马
const ROME_DAYS := 130.0
const FAIR_AT := "brega"         # 塔尔蒂在布雷加
const FAIR_MISS := 10.0          # 一年没办: 威望

## 猎物: [名字, 威望, 难多少, 受伤的机会]
const GAME := {"hare": ["野兔和野鸡", 3, 0.0, 0.0], "deer": ["一头大鹿", 12, 15.0, 0.02], "boar": ["一头野猪", 22, 25.0, 0.12], "wolf": ["一只狼", 16, 20.0, 0.07]}

## 做得多了有名声: 几次到第几档
const FEATS := {"walk": "walker", "hunt": "hunter", "feast": "reveler", "pilgrim": "pilgrim"}
const FEAT_STEPS := [2, 5, 9]

const TravelRoutes := preload("res://scripts/travel_routes.gd")
var routes: TravelRoutes
var roam: Roaming
var w: World
var rng := RandomNumberGenerator.new()
var list: Array = []             # 正在办的活动
var roads := {}                  # 在路上的人的 id
var next_id := 1
var fair_year := 0               # 塔尔蒂大会上回哪年办成的


func _init(p_world: World) -> void:
	w = p_world
	roam = Roaming.new(w)
	routes = TravelRoutes.new(w)


# ---- 看一看 ----

func by_id(id: int) -> Dictionary:
	for a in list:
		if int(a.id) == id:
			return a
	return {}


## 他现在在哪个活动里 (办的、去的), 没有是空的
func current(p: Person) -> Dictionary:
	for a in list:
		if a.host == p.id or not _guest(a, p.id).is_empty():
			return a
	return {}


static func _guest(a: Dictionary, id: String) -> Dictionary:
	for g in a.guests:
		if g.id == id:
			return g
	return {}


func members(a: Dictionary) -> Array:
	return ([a.host] + a.guests.map(func(g: Dictionary) -> String: return g.id)).filter(func(id: String) -> bool: return w.people.has(id) and w.people[id].alive)


## 已经到了的人
func here(a: Dictionary) -> Array:
	var out := [w.people[a.host]] if a.host_here else []
	for g in a.guests:
		if g.here and w.people.has(g.id) and w.people[g.id].alive:
			out.append(w.people[g.id])
	return out


func place_name(a: Dictionary) -> String:
	return Church.PLACES[a.site].name if a.site != "" else w.by_id[a.place].name


## 他家在哪块地
func home(p: Person) -> String:
	if w.merchants!=null and p.realm=="" and not w.merchants.shop(p).is_empty() and not w.is_landed(p) and w.service.camp(p).is_empty():
		return w.merchants.shop(p).home
	if w.synod!=null and w.synod.seat(p)!="":
		return "canterbury"
	if w.service!=null and w.service.s.camps.has(p.id):
		return w.service.camp(p).at
	if p.realm != "" and w.realms.has(p.realm):
		return w.realms[p.realm].get("capital", "")
	var lands := w.lands_of(p)
	if not lands.is_empty():
		return lands[0].id
	var rid := p.court.substr(2) if p.court.begins_with("r:") else w.home_realm(p)
	return w.realms[rid].get("capital", "") if w.realms.has(rid) else ""


func rank_of(p: Person) -> int:
	return 0 if p.realm == "" else (3 if w.rank_bonus(p) == 2 else w.troops.rank_of(p))


# ---- 办活动 ----

## 能办的几种 (别族、别教的不列)
func kinds(p: Person) -> Array:
	if not p.adult(w.today):
		return ["peers"] if Roaming.peer(p, w.today) else []
	return KINDS.keys().filter(func(k: String) -> bool:
		if k in GrandGatherings.KINDS:
			return false  # 三种大型活动有各自的筹备页
		match k:
			"peers":
				return false
			"blot":
				return p.faith() == "norse"
			"pilgrim":
				return p.faith() == "christian"
			"fair":
				return fair_host() == p
		return true)


## 谁能办塔尔蒂大会: 乌伊尼尔最强的王 (王朝长)
func fair_host() -> Person:
	if w.dynasties == null or not w.dynasties.all.has("ui_neill"):
		return null
	var p := w.dynasties.dynasty_head("ui_neill")
	return p if p != null and p.realm != "" else null


## 身体、手头的事行不行 (去别人那里也看这个): 空 = 行
func free_problem(p: Person, kind := "") -> String:
	if not p.alive:
		return "已经去世了"
	if w.memory != null and w.memory.health.protected_at_home(p):
		return "正在闭门暂避，可在疫病页提前结束"
	if kind == "peers":
		if not Roaming.peer(p, w.today):
			return "要满 4 岁, 还没满 14 岁"
	elif not p.adult(w.today):
		return "还没成年"
	if p.prisoner_of != "":
		return "关在大牢里"
	if p.hostage_of != "":
		return "是人质"
	if p.has_trait("severely_injured") or p.has_trait("brutally_mauled"):
		return "伤太重了"
	if w.service!=null and not w.service.camp(p).get("job",{}).is_empty():
		return "正在履行委托"
	if not p.journey.is_empty():
		return "在路上"
	var attending := current(p)
	if not attending.is_empty():
		return "正在「%s」" % KINDS[attending.kind].name
	if w.warfare.is_at_war(p.id):
		return "正在打仗"
	for a in w.warfare.armies.values():
		if a.commander == p.id:
			return "在带兵"
	return ""


func problem(p: Person, kind: String, site := "") -> String:
	if kind in GrandGatherings.KINDS:
		return w.grand.available(p, kind)
	if kind == "peers":
		if home(p) == "":
			return "没有落脚的地方"
	elif not w.is_landed(p) and not (kind=="sights" and w.service!=null and not w.service.camp(p).is_empty()):
		return "没有领地"
	var why := free_problem(p, kind)
	if why != "":
		return why
	if kind=="pilgrim" and site!="" and not places(p,kind).has(site):
		return "这处圣地暂时不能朝访"
	var key := "trip:" + site if kind == "pilgrim" else kind
	var years: int = KINDS[kind].years
	if (kind != "pilgrim" or site != "") and int(p.decision_used.get(key, -100000)) + years * GameDate.YEAR_DAYS - (60 if kind == "fair" else 0) > w.today:
		return "%s年内办过了" % ["", "一", "两", "三", "四", "五"][years] if kind != "pilgrim" else "五年内去过了"
	match kind:
		"hunt":
			if p.has_trait("blind"):
				return "看不见"
		"fair":
			if fair_host() != p:
				return "只有乌伊尼尔最强的王能办"
			if not int(GameDate.from_day(w.today)[1]) in [5, 6, 7]:
				return "大会在七月, 五月到七月能发请帖"
			if not w.by_id.has(FAIR_AT) or w.ruler(w.by_id[FAIR_AT].holder).culture != "gaelic":
				return "布雷加在外人手里"
	return ""


## 能在哪办, 好的在前: [领地 id 或者圣地 id]
func places(p: Person, kind: String) -> Array:
	match kind:
		"inspect":
			return roam.inspect_places(p)
		"sights":
			return roam.destinations(p)
		"peers":
			var at := home(p)
			return [at] if at != "" else []
		"pilgrim":
			return Church.PLACES.keys().filter(func(id: String) -> bool: return Church.PLACES[id].faith == p.faith() and w.church.site_open(Church.PLACES[id]))
		"fair":
			return [FAIR_AT]
		"hunt":
			var rid := w.realm_of_person(p)
			var near := home(p)
			var out: Array = w.counties_of(rid).filter(func(c: Dictionary) -> bool: return c.occupier == "")
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return hunting(a) - w.warfare.days_between(near, a.id) > hunting(b) - w.warfare.days_between(near, b.id))
			return out.slice(0, 8).map(func(c: Dictionary) -> String: return c.id)
	var cap := home(p)
	var mine := w.lands_of(p).filter(func(c: Dictionary) -> bool: return c.occupier == "").map(func(c: Dictionary) -> String: return c.id)
	mine.sort_custom(func(a: String, b: String) -> bool: return a == cap and b != cap)
	return mine


## 这块地好不好打猎
static func hunting(c: Dictionary) -> float:
	return {"forest": 18.0, "hills": 12.0, "mountain": 10.0, "wetland": 8.0, "plains": 4.0, "farmland": 0.0}[c.terrain]


func cost(p: Person, kind: String, place: String, style: int, kit := []) -> int:
	var g: float = BASE[rank_of(p)] + STYLES[kind][style][1]
	if kind == "pilgrim":
		g += 60.0 if place == "rome" else 0.0
		if Church.holds(p, "poverty"):
			g *= 0.5
	if kind == "fair":
		g *= 0.75
	if kind == "peers":
		g = STYLES[kind][style][1]
	elif kind == "inspect":
		g *= 1.0 - p.mod("inspect_cut")
	g *= 1.0 - minf(0.5, p.mod("act_cut"))
	for k in kit:
		g += kit_price(p, k)
	return roundi(g)


func kit_price(p: Person, k: String) -> int:
	return roundi(KIT[k].gold * (1 + mini(2, rank_of(p))) * (1.0 - p.mod("kit_cut")))


func has_guests(p: Person, kind: String) -> bool:
	return kind not in ["sights", "pilgrim"] and (kind != "inspect" or p.mod("ward_trip") > 0)


static func social(kind: String) -> bool:
	return kind in ["hunt", "feast", "blot", "fair", "peers"]


## 能请谁: 封臣、家里人、朋友、盟友、近处处得来的国王; 大会请盖尔人的王, 大祭请信旧神的
func invitees(p: Person, kind: String) -> Array:
	var out := []
	var add := func(q: Person) -> void:
		if q != null and q != p and q.alive and q.adult(w.today) and not out.has(q) and home(q) != "" and q.prisoner_of == "" and q.hostage_of == "":
			out.append(q)
	if not has_guests(p, kind):
		return out
	if kind == "peers" or kind == "inspect":
		var base := home(p)
		var pool := w.children_of(p) if kind == "inspect" else w.living.values()
		for q in pool:
			if q == p or not q.alive or q.prisoner_of != "" or q.hostage_of != "" or not Roaming.peer(q, w.today):
				continue
			var at := home(q)
			if at != "" and w.warfare.days_between(base, at, FAR) <= FAR:
				out.append(q)
		return out
	if kind == "fair":
		for rid in w.realm_order:
			if w.realms.has(rid) and w.ruler(rid).culture == "gaelic":
				add.call(w.ruler(rid))
		return out
	for v in w.vassals_of(p):
		add.call(v)
	add.call(w.liege_of(p))
	for id in p.friends + p.lovers:
		add.call(w.people.get(id))
	for q in w.house_members(p.house):
		add.call(q)
	if p.living_spouse() != null:
		add.call(p.living_spouse())
	if p.realm != "":
		for rid in w.allies(p.realm):
			if w.realms.has(rid):
				add.call(w.ruler(rid))
		var near := {}
		for c in w.counties_of(p.realm):
			for n in c.neighbors:
				near[w.by_id[n].holder] = true
		for rid in near:
			if rid != p.realm and w.realms.has(rid):
				add.call(w.ruler(rid))
	if kind == "blot":
		out = out.filter(func(q: Person) -> bool: return q.faith() == "norse")
	if kind == "hunt":
		out = out.filter(func(q: Person) -> bool: return not q.clergy and not q.has_trait("blind"))
	return out


func guest_problem(p: Person, q: Person, kind: String) -> String:
	if not has_guests(p, kind) or p == q:
		return "不请客"
	if kind == "inspect" and q.father != p.id and q.mother != p.id:
		return "只能带自己的孩子"
	return free_problem(q, "peers" if kind == "inspect" else kind)


## 肯不肯来: {total, parts}; 0 以上肯
func willing(p: Person, q: Person, kind: String, place: String, limit := INF) -> Dictionary:
	if kind == "inspect":
		return {"total": 100, "parts": [["跟着父母", 100]], "why": guest_problem(p, q, kind), "days": w.warfare.days_between(home(q), place)}
	var parts := [["对你的好感", int(q.opinion_of(p).total)], ["本来", 5]]
	if w.liege_of(q) == p:
		parts.append(["是你的封臣", 15])
	if q.house == p.house or w.wives_of(p).has(q):
		parts.append(["一家人", 15])
	if p.friends.has(q.id):
		parts.append(["朋友", 30])
	if kind == "fair":
		parts.append(["老规矩", 20])
	for t in {"gregarious": 10, "shy": -15, "reclusive": -20, "paranoid": -10, "lazy": -5}:
		if q.has_trait(t):
			parts.append([Traits.get_trait(t).name, {"gregarious": 10, "shy": -15, "reclusive": -20, "paranoid": -10, "lazy": -5}[t]])
	var days := w.warfare.days_between(home(q), place, limit) if w.by_id.has(place) else INF
	if days < INF:
		parts.append(["路上 %d 天" % ceili(days), -roundi(days * 0.6)])
	var total := 0
	for x in parts:
		total += int(x[1])
	var why := guest_problem(p, q, kind)
	if why == "" and days > FAR:
		why = "太远了"
	return {"total": total, "parts": parts, "why": why, "days": days}


## 默认请谁: 肯来的里面有领地的在前, 再按肯不肯
func pick_guests(p: Person, kind: String, place: String, style: int) -> Array:
	var ok := []
	for q in invitees(p, kind):
		if guest_problem(p, q, kind) != "":
			continue
		# 超过时限就不在默认名单里。手选宾客时仍显示实际天数。
		var result := willing(p, q, kind, place, FAR)
		if result.why == "" and result.total >= 0:
			ok.append([q.id, result.total + (100 if w.is_landed(q) else 0)])
	ok.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else a[0] < b[0])
	return ok.slice(0, int(STYLES[kind][style][4])).map(func(x: Array) -> String: return x[0])


## 办一个: site 是圣地 (朝圣), 不然 place 是领地
func host(p: Person, kind: String, place: String, style: int, kit: Array, guests: Array, day: int, events: Array, plan := {}, expected := {}) -> Dictionary:
	if kind in GrandGatherings.KINDS:
		return GrandGatherings.fail("请从盛会中筹备")
	var site := place if kind == "pilgrim" else ""
	var why := problem(p, kind, site)
	if why != "":
		return {"ok": false, "text": why}
	if kind == "sights" and not roam.can_visit(p, place):
		return {"ok": false, "text": "不能去那里"}
	if kind in ["inspect", "peers"] and not places(p, kind).has(place):
		return {"ok": false, "text": "不能去那里"}
	if kind == "peers" and not guests.any(func(id: String) -> bool:
			return w.people.has(id) and guest_problem(p, w.people[id], kind) == "" and willing(p, w.people[id], kind, place).days <= FAR):
		return {"ok": false, "text": "没有能来的小伙伴"}
	var at: String = place if site == "" else (Church.PLACES[site].county if Church.PLACES[site].county != "" else site)
	var origin := home(p)
	var gold := cost(p, kind, place, style, kit)
	var trip := {}
	if not plan.is_empty() or not expected.is_empty():
		trip = routes.book(p, at, kit, plan)
		if not trip.ok:
			return {"ok": false, "text": trip.why}
		gold += int(trip.fee)
		if not expected.is_empty() and (expected.total != gold or expected.trip != trip):
			return {"ok": false, "text": "旅况有变，请重新确认"}
	elif at != "rome" and origin != at and w.warfare.route(origin, at).is_empty():
		return {"ok": false, "text": "走不到那里"}
	if p.gold < gold:
		return {"ok": false, "text": "钱不够 (有 %d, 要 %d)" % [int(p.gold), gold]}
	p.gold -= gold
	p.decision_used["trip:" + site if site != "" else kind] = day
	var a := {"id": next_id, "kind": kind, "host": p.id, "place": at, "site": site, "style": style, "start": day, "phase": "coming", "begin": 0, "end": 0, "next": 0,
			"host_here": false, "guests": [], "intent": "relax", "target": "", "game": "", "lines": []}
	next_id += 1
	list.append(a)
	_set_out(p, a, kit, trip)
	var asked := 0
	for id in guests:
		var q: Person = w.people.get(id)
		if a.guests.size() >= int(STYLES[kind][style][4]):
			break
		if q == null or guest_problem(p, q, kind) != "" or (kind == "peers" and willing(p, q, kind, at).why != ""):
			continue
		asked += 1
		if q.id == w.player:
			events.append({"type": "act_ask", "act": a.id, "day": day})
			a.guests.append({"id": q.id, "here": false, "asked": true, "intent": "relax", "target": ""})
		elif willing(p, q, kind, at).total + rng.randi_range(-10, 10) >= 0:
			join(q, a, trip if kind == "inspect" and home(q) == origin else {})
	if kind in ["feast", "blot", "fair"]:
		w.strain(p, "party")
	events.append({"type": "act_new", "act": a.id, "host": p.id, "kind": kind, "site": site, "asked": asked, "coming": a.guests.size(), "day": day})
	if kind == "pilgrim":
		events.append({"type": "pilgrim", "person": p.id, "to": site, "day": day})
	var text := "你上路去%s朝圣, 大约 %d 天" % [place_name(a), remaining(p)] if kind == "pilgrim" else "请帖发出去了: %d 个人里有 %d 个肯来" % [asked, a.guests.size()]
	if kind in ["inspect", "sights"]:
		text = "去%s%s" % [place_name(a), KINDS[kind].name]
	return {"ok": true, "text": text, "act": a.id}


## 单程要走几天
func trip_days(p: Person, at: String, kit := []) -> float:
	if at == "rome":
		return (w.warfare.days_between(home(p), ROME_GATE) + ROME_DAYS) / speed(p, kit)
	return w.warfare.days_between(home(p), at) / speed(p, kit)


## 去参加 (电脑肯了, 或者玩家点了去)
func join(q: Person, a: Dictionary, escort := {}) -> void:
	if a.kind in ["peers", "inspect"] and (not Roaming.peer(q, w.today) or not q.alive or q.prisoner_of != "" or q.hostage_of != "" or not q.journey.is_empty()):
		return
	var g := _guest(a, q.id)
	if g.is_empty():
		g = {"id": q.id, "here": false, "asked": false, "intent": "relax", "target": ""}
		a.guests.append(g)
	g.asked = false
	_ai_intent(q, g, a)
	_set_out(q, a, [], escort)
	if not escort.is_empty():
		q.journey.escort = a.host
		q.journey.escort_kit = w.people[a.host].journey.kit.duplicate()


func decline(q: Person, a: Dictionary, day: int) -> void:
	a.guests.erase(_guest(a, q.id))
	var h: Person = w.people[a.host]
	h.remember(q.id, "请了不来", -5, day + 3 * GameDate.YEAR_DAYS, true)


func set_intent(p: Person, a: Dictionary, intent: String, target := "") -> Dictionary:
	var why := intent_problem(p, a, intent, target)
	if why != "":
		return {"ok": false, "text": why}
	var g: Dictionary = a if a.host == p.id else _guest(a, p.id)
	g.intent = intent
	g.target = target
	return {"ok": true, "text": "心思: " + INTENTS[intent] + (" (%s)" % w.people[target].name if target != "" else "")}


func intent_problem(p: Person, a: Dictionary, intent: String, target: String) -> String:
	if intent == "relax":
		return ""
	if not social(a.kind) or (a.kind == "peers" and intent != "friend"):
		return "不能这样做"
	if target == "" or not w.people.has(target) or not members(a).has(target) or target == p.id:
		return "要挑一个一起去的人"
	var t: Person = w.people[target]
	match intent:
		"friend":
			if p.friends.has(target):
				return "已经是朋友了"
			if p.rivals.has(target):
				return "须先化解旧怨"
			if p.house == t.house and w.relation(p, t) != "":
				return "本来就是一家人"
		"seduce":
			return w.love.problem(p, t)
		"murder":
			if p.realm != "" and t.hostage_of == p.realm:
				return "人质不能害"
			if (t.father == p.id or t.mother == p.id) and not p.has_trait("sadistic"):
				return "不能对自己的孩子下手"
	return ""


## 电脑带着什么心思去: 正在害谁就找机会下手, 不然有时想交个朋友
func _ai_intent(q: Person, g: Dictionary, a: Dictionary) -> void:
	if q.id == w.player or not social(a.kind) or a.kind == "peers":
		return
	var s := w.intrigue.scheme_of(q.id, "murder")
	if not s.is_empty() and s.owner == q.id and members(a).has(s.target):
		g.intent = "murder"
		g.target = s.target
		return
	if rng.randf() < 0.12:
		var liked := members(a).filter(func(id: String) -> bool: return id != q.id and w.people[id].house != q.house and not q.friends.has(id) and q.opinion_of(w.people[id]).total >= 20)
		if not liked.is_empty():
			g.intent = "friend"
			g.target = liked[rng.randi_range(0, liked.size() - 1)]


# ---- 走路 ----

func speed(p: Person, kit := []) -> float:
	var v := 1.0 + p.mod("travel") + (0.1 if p.has_trait("walker_3") else (0.05 if p.has_trait("walker_2") else 0.0))
	for t in p.traits:
		if String(t).begins_with("pilgrim_"):
			v += 0.05
	for k in kit:
		v += float(KIT[k].speed)
	return v


func _path(from: String, to: String) -> Array:
	if from == to:
		return []
	if to == "rome":
		return _path(from, ROME_GATE) + [["rome", ROME_DAYS, true]]
	if from == "rome":
		return [[ROME_GATE, ROME_DAYS, true]] + _path(ROME_GATE, to)
	return w.warfare.route(from, to).map(func(e: Array) -> Array: return [e[0], float(e[1]), e[2]])


func _set_out(p: Person, a: Dictionary, kit: Array, trip := {}) -> void:
	var from: String = a.origin if a.kind == "study" else home(p)
	if from == "" and a.kind == "wedding":
		from = home(w.people[a.host])
	p.journey = {"act": a.id, "away": from != a.place, "to": a.site if a.site != "" else a.place, "path": _path(from, a.place) if trip.is_empty() else trip.out.path.duplicate(true), "leg": 0.0, "at": from, "back": false, "kit": kit.duplicate(), "kind": a.kind}
	if not trip.is_empty() and not trip.back.path.is_empty():
		p.journey.home_path = trip.back.path.duplicate(true)
	if a.kind == "study":
		p.journey.origin = from
	roads[p.id] = true
	w.troops.dirty()
	if p.journey.path.is_empty():
		_arrive(p, a)


func _arrive(p: Person, a: Dictionary) -> void:
	if a.host == p.id:
		a.host_here = true
	else:
		var g := _guest(a, p.id)
		if not g.is_empty():
			g.here = true


## 往家走 (就在家里的话马上到)
func go_home(p: Person, finished := false) -> void:
	if p.journey.is_empty():
		return
	var j := p.journey
	var to := home(p)
	if to == "" and j.kind == "study":
		to = j.origin
	var from: String = j.at
	# 正常散场才按计划返程。中途折返或家已搬迁，从当前位置重新找路。
	var planned: Array = j.get("home_path", [])
	if finished and not planned.is_empty() and to == planned[-1][0]:
		j.path = planned
	else:
		j.path = _path(from, to) if to != "" else []
		j.erase("escort")
		j.erase("escort_kit")
	j.erase("home_path")
	j.leg = 0.0
	j.back = true
	j.act = -1
	if j.path.is_empty():
		_home(p)


func _home(p: Person) -> void:
	p.journey = {}
	roads.erase(p.id)
	w.troops.dirty()


## 自己先走 (主人走了活动就散了)
func leave(p: Person, day: int, events: Array) -> Dictionary:
	var a := current(p)
	if a.is_empty():
		return {"ok": false, "text": "没在活动里"}
	if a.host == p.id:
		cancel(a, "主人走了", day, events)
		return {"ok": true, "text": "%s散了" % KINDS[a.kind].name}
	a.guests.erase(_guest(a, p.id))
	go_home(p)
	w.people[a.host].remember(p.id, "没散席就走了", -5, day + 3 * GameDate.YEAR_DAYS, true)
	return {"ok": true, "text": "你先回家了"}


func cancel(a: Dictionary, why: String, day: int, events: Array) -> void:
	list.erase(a)
	for id in members(a):
		if w.people[id].journey.get("act", -1) == a.id:
			go_home(w.people[id])
	events.append({"type": "act_cancel", "kind": a.kind, "host": a.host, "who": members(a), "why": why, "day": day})


## 这一段路多危险
func danger(p: Person, e: Array) -> float:
	return danger_with(p, e, p.journey.get("kit", []))


func danger_with(p: Person, e: Array, kit: Array) -> float:
	var d := 0.0
	var c: Dictionary = w.by_id.get(e[0], {})
	if e[2]:
		d = SEA_DANGER * (0.25 if kit.has("captain") else 1.0)
	if not c.is_empty():
		var rough := float(DANGER[c.terrain])
		d += rough * (0.25 if kit.has("guide") and rough >= 6.0 else 1.0)
		d += 8.0 if c.control < 40.0 else 0.0
		d += 6.0 if c.mood < 0.0 else 0.0
		var lord: Person = w.people.get(c.lord)
		if lord != null and lord != p and lord.opinion_of(p).total <= -30:
			d += 8.0
		d -= 2.0 * int(c.trade.road)
	for k in kit:
		d -= float(KIT[k].safe)
	for t in p.traits:
		if String(t).begins_with("pilgrim_"):
			d -= 4.0
	return maxf(0.0, d - p.mod("road_safe"))


func _pace(p: Person) -> float:
	if not p.journey.has("escort"):
		return speed(p, p.journey.kit)
	var leader: Person = w.people.get(p.journey.escort)
	if leader != null and leader.alive and leader.journey.get("act") == p.journey.act:
		return speed(leader, leader.journey.kit)
	# 家长先在同一天到家时，其旅程已清空。
	if leader != null and leader.alive and p.journey.back and leader.journey.is_empty():
		return speed(leader, p.journey.get("escort_kit", []))
	return speed(p, p.journey.kit)


func remaining(p: Person) -> int:
	return TravelRoutes.duration(p.journey.path, _pace(p), p.journey.leg)


func _walk(p: Person, day: int, events: Array) -> void:
	var j := p.journey
	if j.path.is_empty():
		return
	j.leg = float(j.leg) + _pace(p)
	if j.leg < float(j.path[0][1]):
		return
	var e: Array = j.path.pop_front()
	j.at = e[0]
	j.leg = 0.0
	var trouble := rng.randf() * 100.0 < danger(p, e) * RISK
	var escorted: bool = not p.adult(day) or j.kind == "peers"
	if not escorted and p.id == w.player:
		if trouble or rng.randf() < NICE:
			var s := ActivityEvents.on_road(w, p, e, trouble, day, rng)
			if not s.is_empty():
				events.append({"type": "story", "story": s, "day": day})
	elif trouble and not escorted:
		_mishap(p, day, events)
		if not p.alive or p.journey.is_empty():
			return
	if not escorted:
		roam.visit(p, e[0], day, events)
	if not j.path.is_empty():
		return
	if j.back:
		_home(p)
		if p.id == w.player:
			events.append({"type": "act_home", "day": day})
		return
	if j.kind == "study":
		w.service.studies.arrive(p,day)
		return
	var a := by_id(int(j.act))
	if a.is_empty():
		go_home(p)
	else:
		_arrive(p, a)


## 电脑的人路上出事: 多半是丢点钱, 有时受伤 (伤上加伤会死)
func _mishap(p: Person, day: int, events: Array) -> void:
	var r := rng.randf()
	if r < 0.75:
		p.gold = maxf(minf(p.gold, 0.0), p.gold - 5.0)
	elif r < 0.99:
		w.wound(p, day, events, "死在路上")
	else:
		w.kill(p, day, events, "死在路上")


# ---- 每天 ----

func daily(day: int, events: Array) -> void:
	if roads.is_empty() and list.is_empty():
		return
	for id in roads.keys():
		var p: Person = w.people.get(id)
		if p == null or not p.alive or not p.journey.has("act"):
			roads.erase(id)
		elif p.prisoner_of != "":
			var a := by_id(int(p.journey.act))
			p.journey = {}
			roads.erase(id)
			if not a.is_empty() and a.host == p.id:
				cancel(a, "主人被抓了", day, events)
			elif not a.is_empty():
				a.guests.erase(_guest(a, p.id))
		else:
			_walk(p, day, events)
	for a in list.duplicate():
		if list.has(a):
			_step(a, day, events)


func _step(a: Dictionary, day: int, events: Array) -> void:
	var h: Person = w.people[a.host]
	if a.kind == "inspect" and (w.by_id[a.place].occupier != "" or (w.by_id[a.place].lord != h.id and w.by_id[a.place].holder != h.realm)):
		cancel(a, "这块地已不归你管", day, events)
		return
	if a.kind == "peers":
		if not Roaming.peer(h, day):
			cancel(a, "主人长大了", day, events)
			return
		for g in a.guests.duplicate():
			var kid: Person = w.people[g.id]
			if not Roaming.peer(kid, day):
				a.guests.erase(g)
				go_home(kid)
		if a.guests.is_empty():
			cancel(a, "小伙伴都没来", day, events)
			return
	if day % 5 == 0:
		if w.warfare.is_at_war(h.id):
			cancel(a, "打仗了", day, events)
			return
		for g in a.guests.duplicate():
			var q: Person = w.people.get(g.id)
			if q == null or not q.alive or w.warfare.is_at_war(q.id):
				a.guests.erase(g)
				if q != null and q.alive:
					go_home(q)
	if a.kind in GrandGatherings.KINDS:
		w.grand.step(a, day, events)
		return
	if a.phase == "coming":
		if not a.host_here:
			return
		var waiting: Array = a.guests.filter(func(g: Dictionary) -> bool: return not g.here)
		if not waiting.is_empty() and day < int(a.start) + WAIT:
			return
		for g in waiting:  # 等不及了, 没到的回去吧
			a.guests.erase(g)
			go_home(w.people[g.id])
		if a.guests.is_empty() and a.kind in ["feast", "blot", "fair", "peers"]:
			h.add_stress(ALONE_STRESS)
			cancel(a, "一个客人都没来", day, events)
			return
		a.phase = "on"
		a.begin = day
		a.end = day + int(KINDS[a.kind].days)
		a.next = day + 3
		if members(a).has(w.player):
			events.append({"type": "act_begin", "act": a.id, "day": day})
		return
	if day >= int(a.end):
		_finish(a, day, events)
	elif day >= int(a.next):
		a.next = int(a.next) + HAPPEN_DAYS
		_happening(a, day, events)


## 出不出事: 玩家在的话弹事件; 打猎头一回先碰见猎物
func _happening(a: Dictionary, day: int, events: Array) -> void:
	var m: Person = w.me()
	var inside: bool = m != null and here(a).has(m)
	if a.kind == "hunt" and a.game == "":
		if inside and a.host == m.id:
			events.append({"type": "story", "story": ActivityEvents.quarry(w, m, a, day), "day": day})
			return
		var h: Person = w.people[a.host]
		a.game = "boar" if h.has_trait("brave") or h.skill("prowess", day) >= 12 else ("hare" if h.has_trait("craven") else ["deer", "deer", "boar", "hare", "wolf"][rng.randi_range(0, 4)])
	if inside and rng.randf() < HAPPEN:
		var s := ActivityEvents.pick(w, m, a, day, rng)
		if not s.is_empty():
			events.append({"type": "story", "story": s, "day": day})


# ---- 散场 ----

## 压力真的降多少 (合性格的多)
static func calm(p: Person, kind: String, is_host: bool, intent := "relax") -> float:
	var v: float = KINDS[kind].host if is_host else KINDS[kind].guest
	for t in KINDS[kind].likes:
		if p.has_trait(t):
			v *= float(KINDS[kind].likes[t])
	return v * (RELAX if intent == "relax" and kind not in ["inspect", "sights"] else 1.0)


func _finish(a: Dictionary, day: int, events: Array) -> void:
	list.erase(a)
	var h: Person = w.people[a.host]
	var st: Array = STYLES[a.kind][a.style]
	var all := here(a)
	var lines := []
	var fame: float = st[3] + 2.0 * (all.size() - 1)
	match a.kind:
		"inspect":
			roam.inspect(h, a, day, events, lines)
		"peers":
			roam.meet(all, int(a.style), day, lines)
		"sights":
			w.lifestyle.add_xp(h, "wander", 50, day, events)
			lines.append("漫游经验 +50")
		"hunt":
			fame += _hunt(a, all, day, events, lines)
		"pilgrim":
			_prayed(h, a, day, events, lines)
		"blot":
			var piety: float = Church.BLOT.piety * [1.0, 1.25, 1.5][a.style]
			h.piety += piety
			h.peace = clampf(h.peace + Church.BLOT.peace, -100.0, 100.0)
			lines.append("虔诚 +%d" % int(piety))
		"fair":
			fair_year = int(GameDate.from_day(day)[0])
			var kings := all.filter(func(q: Person) -> bool: return q.realm != "" and q != h)
			fame += 5.0 * kings.size()
			for q in kings:
				if w.warfare.truce_until(h.realm, q.realm) < day + GameDate.YEAR_DAYS:
					w.warfare.set_truce(h.realm, q.realm, day + GameDate.YEAR_DAYS)
			lines.append("来了 %d 个国王, 一年里跟你不打仗" % kings.size())
		"feast":
			_overheard(all, day, lines)
	if h.alive:
		h.prestige += fame
		var down := calm(h, a.kind, true, a.intent)
		h.add_stress(-down)
		down = -h.stress_gain(-down)
		_feat(h, a.kind, lines)
		lines.push_front("威望 +%d, 压力 -%d" % [int(fame), int(down)])
	for g in a.guests:
		var q: Person = w.people.get(g.id)
		if q == null or not q.alive or not g.here:
			continue
		if h.alive and KINDS[a.kind].thanks != "":
			q.remember(h.id, KINDS[a.kind].thanks, int(st[2]), day + 5 * GameDate.YEAR_DAYS, true)
			if w.dynasties.house_head(h.house) == h and w.dynasties.house_head(q.house) == q:
				w.dynasties.good(h, q, "请%s来%s" % [q.name, KINDS[a.kind].name])
		q.add_stress(-calm(q, a.kind, false, g.intent))
		_feat(q, a.kind, lines if q.id == w.player else [])
	for p in all:
		if not p.alive:
			continue
		if p.journey.get("away", false) and p.adult(day):
			_feat(p, "walk", lines if p.id == w.player else [])
		if p.mod("companion") > 0:
			for q in all:
				if q != p and q.alive:
					q.remember(p.id, "一路相伴", int(p.mod("companion")), day + 3 * GameDate.YEAR_DAYS, true)
	if h.alive and a.intent != "relax":
		_intent(h, a, a, day, events, lines)
	for g in a.guests.duplicate():
		var q: Person = w.people.get(g.id)
		if q != null and q.alive and g.here and g.intent != "relax":
			_intent(q, g, a, day, events, lines)
	for id in members(a):
		if w.people[id].journey.get("act", -1) == a.id:
			go_home(w.people[id], true)
	if a.host == w.player or not _guest(a, w.player).is_empty():
		events.append({"type": "act_end", "kind": a.kind, "host": a.host, "place": place_name(a), "lines": lines, "day": day})


## 打猎: 打不打得着看武力、猎官、地方; 野猪和狼会伤人
func _hunt(a: Dictionary, all: Array, day: int, events: Array, lines: Array) -> float:
	var h: Person = w.people[a.host]
	if a.game == "":
		a.game = "deer"
	var g: Array = GAME[a.game]
	var fame := 0.0
	if rng.randf() * 100.0 < catch_chance(h, a, a.game):
		fame = float(g[1])
		lines.append("打到了" + g[0])
	else:
		lines.append("没打着" + String(g[0]).trim_prefix("一头").trim_prefix("一只"))
	var risk: float = float(g[3]) * maxf(0.3, (24.0 - h.skill("prowess", day)) / 16.0) * (1.0 - 0.1 * w.household.level(h, "hunter"))
	if rng.randf() < risk:
		var dead := w.wound(h, day, events, "打猎时受了伤, 没救回来")
		lines.append("%s%s" % ["你" if h.id == w.player else h.name, "伤得太重, 没救回来" if dead else "受了伤"])
	for q in all:
		if q != h and rng.randf() < float(g[3]) * 0.15:
			w.wound(q, day, events, "打猎时受了伤, 没救回来")
			lines.append("%s受了伤" % ("你" if q.id == w.player else q.name))
	return fame


func catch_chance(h: Person, a: Dictionary, game: String) -> float:
	var v := 45.0 + 2.0 * h.skill("prowess", w.today) + 5.0 * w.household.level(h, "hunter") + 6.0 * int(a.style) - float(GAME[game][2])
	if w.by_id.has(a.place):
		v += hunting(w.by_id[a.place])
	for t in h.traits:
		if String(t).begins_with("hunter_"):
			v += 5.0 * int(String(t).right(1))
	return clampf(v, 5.0, 95.0)


## 朝圣: 越远虔诚越多 (照三代); 去罗马的路上可能死 (路上已经算了, 年纪大的再看一次)
func _prayed(p: Person, a: Dictionary, day: int, events: Array, lines: Array) -> void:
	var t := Church.trip(a.site)
	if rng.randf() < float(t.death) * (2.0 if p.age(day) >= 55 else 1.0):
		w.kill(p, day, events, "死在去%s朝圣的路上" % place_name(a))
		return
	var piety: float = t.piety * WALK_PIETY[a.style] * (1.0 + p.mod("pilgrim"))
	p.piety += piety
	p.peace = clampf(p.peace + t.peace, -100.0, 100.0)
	if a.site == "rome":
		p.add_stress(-30.0)
	w.church.absolve(p, day, events)
	lines.append("虔诚 +%d" % int(piety))


## 宴会上听到别人的秘密 (主人和密谋高的人)
func _overheard(all: Array, day: int, lines: Array) -> void:
	for p in all:
		if rng.randf() * 100.0 >= 4.0 + p.skill("intrigue", day):
			continue
		for q in all:
			if q == p:
				continue
			for s in q.secrets:
				if not s.exposed and not s.known.has(p.id):
					s.known.append(p.id)
					if p.id == w.player:
						lines.append("你听说了一个秘密: " + w.intrigue.secret_text(q, s))
					return


func _feat(p: Person, kind: String, lines: Array) -> void:
	if not FEATS.has(kind):
		return
	p.feats[kind] = int(p.feats.get(kind, 0)) + 1
	var lv := FEAT_STEPS.find(int(p.feats[kind])) + 1
	if lv == 0:
		return
	for i in 3:
		p.traits.erase("%s_%d" % [FEATS[kind], i + 1])
	p.traits.append("%s_%d" % [FEATS[kind], lv])
	if p.id == w.player:
		lines.append("你成了「%s」" % Traits.get_trait("%s_%d" % [FEATS[kind], lv]).name)


## 带去的心思成没成
func _intent(p: Person, g: Dictionary, a: Dictionary, day: int, events: Array, lines: Array) -> void:
	var t: Person = w.people.get(g.target)
	if t == null or not t.alive or not here(a).has(t) or intent_problem(p, a, g.intent, g.target) != "":
		return
	var mine: bool = p.id == w.player
	match g.intent:
		"friend":
			if rng.randf() * 100.0 < friend_chance(p, t):
				w.lifestyle.befriend(p, t, "儿时相伴" if a.kind == "peers" else "在%s时结识" % KINDS[a.kind].name)
				if mine or t.id == w.player:
					lines.append("你和%s成了朋友" % (t.name if mine else p.name))
			elif mine:
				lines.append("%s跟你客客气气, 没成朋友" % t.name)
		"seduce":
			w.love.finish(p, t, day, events)
		"murder":
			var s := w.intrigue.scheme_on(p.id, "murder", t.id)
			if s.is_empty():
				if not w.living.has(p.id) or p.prisoner_of != "":
					return
				p.add_stress(Intrigue.start_stress(p, "murder"))
				# 活动中临时起意也登记一次，结算后由 execute 移除，沿用对过期命令的检查。
				s = {"id": w.intrigue.next_id, "kind": "murder", "owner": p.id, "target": t.id, "start": day, "agents": [], "progress": 0.0, "advantages": Schemes.READY, "breaches": 0, "revealed": false}
				w.intrigue.next_id += 1
				w.intrigue.schemes[s.id] = s
			else:
				s.advantages = maxi(Schemes.READY, int(s.advantages) + 1)
			var r := w.intrigue.execute(s, day, events)
			if mine:
				lines.append(r.text)


## 找机会下手成的机会
func murder_chance(p: Person, t: Person) -> float:
	return w.intrigue.success({"id": -1, "kind": "murder", "owner": p.id, "target": t.id, "start": w.today, "agents": [], "progress": 0.0, "advantages": Schemes.READY, "breaches": 0, "revealed": false}).total


func friend_chance(p: Person, t: Person) -> float:
	return clampf(25.0 + 2.0 * p.skill("diplomacy", w.today) + t.opinion_of(p).total / 3.0, 5.0, 90.0)


# ---- 有人死了 ----

func on_death(p: Person, day: int, events: Array) -> void:
	roads.erase(p.id)
	p.journey = {}
	for a in list.duplicate():
		if a.host == p.id:
			cancel(a, "主人去世了", day, events)
		else:
			a.guests.erase(_guest(a, p.id))


# ---- 每个月: 电脑办活动 ----

func monthly(day: int, events: Array) -> void:
	if off:
		return
	var d := GameDate.from_day(day)
	var top := fair_host() if int(d[1]) in [1, 6] else null
	if top != null and int(d[1]) == 1:
		if fair_year == 0:
			fair_year = int(d[0]) - 1  # 开局那年不算
		elif fair_year < int(d[0]) - 1:
			top.prestige -= FAIR_MISS
			if top.id == w.player:
				events.append({"type": "fair_missed", "day": day})
	for rid in w.realm_order.duplicate():
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		_ai(k, day, events, 1.0)
		for v in w.vassals_of(k):
			_ai(v, day, events, 0.35)
	if top != null and top.id != w.player and int(d[1]) == 6 and problem(top, "fair") == "" and rng.randf() < 0.75 and top.gold >= cost(top, "fair", FAIR_AT, 0) + 10:
		host(top, "fair", FAIR_AT, 0, [], pick_guests(top, "fair", FAIR_AT, 0), day, events)


## 压力大、爱热闹、爱打猎的多办
func _ai(p: Person, day: int, events: Array, k: float) -> void:
	if p.id == w.player:
		return
	if Roaming.peer(p, day):
		if rng.randf() < k / 24.0:
			_ai_host(p, "peers", day, events)
		return
	if p.gold < BASE[rank_of(p)] + 30:
		return
	if rng.randf() < k / (36.0 if Lifestyle.path_of(p) == "wander" else 120.0):
		_ai_host(p, "sights" if Lifestyle.path_of(p) == "wander" and rng.randf() < 0.5 else "inspect", day, events)
		return
	var want := k * (2.5 if p.stress >= 60.0 else 1.0)
	if rng.randf() < want / 60.0 * (2.0 if p.has_trait("gregarious") else (0.3 if p.has_trait("shy") or p.has_trait("greedy") else 1.0)):
		_ai_host(p, "feast", day, events)
	elif rng.randf() < want / 40.0 * (2.0 if p.has_trait("brave") else (0.0 if p.has_trait("lazy") else (0.4 if p.has_trait("craven") else 1.0))):
		_ai_host(p, "hunt", day, events)
	elif p.faith() == "norse" and rng.randf() < k / 48.0:
		_ai_host(p, "blot", day, events)


func _ai_host(p: Person, kind: String, day: int, events: Array) -> void:
	if problem(p, kind) != "":
		return
	var ps := places(p, kind)
	if ps.is_empty():
		return
	var at: String = ps[0]
	var style := 2 if p.gold > 200.0 and p.has_trait("generous") else (1 if p.gold > 110.0 else 0)
	var guests := pick_guests(p, kind, at, style)
	if guests.is_empty() and kind not in ["hunt", "inspect", "sights"]:
		return
	host(p, kind, at, style, [], guests, day, events)


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"roads": roads.keys(), "journals": roam.journals, "battles": roam.battles, "welcome": roam.welcome, "list": list, "next_id": next_id, "fair_year": fair_year, "seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	roam.journals = d.get("journals", {})
	roam.battles = d.get("battles", {})
	roam.welcome = d.get("welcome", {})
	list = d.get("list", [])
	for a in list:
		for k in ["id", "style", "start", "begin", "end", "next"]:
			a[k] = int(a[k])
	next_id = int(d.get("next_id", 1))
	fair_year = int(d.get("fair_year", 0))
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
	# 同一天过路的人按出发顺序依次掷骰。若按出生顺序重建，遇险的人就会变。
	roads = {}
	for id in d.get("roads", []):
		if w.living.has(id) and w.living[id].journey.has("act"):
			roads[id] = true
	# 旧档没有出发顺序，沿用旧版按人物登记先后补回的做法。
	for p in w.living.values():
		if p.journey.has("act"):
			p.journey.act = int(p.journey.act)
			roads[p.id] = true
