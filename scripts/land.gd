class_name Land
extends RefCounted
const Ailments := preload("res://scripts/ailments.gd")
const LocalLore := preload("res://scripts/local_lore.gd")
## 领地建设 (第 15 块第一版 v1.8, 用户 2026-12-26 说「按你推荐来」): 聚落大小、繁荣、掌控、地形、区和楼、建新聚落。
## 照三代 1.21 (官方百科 County / Barony / Districts / Buildings), 价钱和工期照三代, 每样给多少按我们的收入改小。
## 一块地开局一个聚落, 最多建到三个 (用户定的; 三代一块伯爵领有一到七个男爵领)。打仗会把地方打穷 (用户选的「按史料」)。
## 三级以上的区和楼要等「文化」那一块的发明。市场、货物、路是第二版。
## 每块地 (county 字典) 上记: terrain 地形 (不变)、prosper 繁荣、prosper_xp 攒到下一点、control 掌控、places 聚落、founding 正在建的新聚落、scar_until 被打过到哪天;
## out 是现算的结果 (出多少钱、多少兵……), 每月和变了的时候 refresh 重算, 不存档。

const MAX_PLACES := 3
const MAX_LEVEL := 5                 # 二级都能盖，三级起要当地文化学会对应发明 (Cultures.max_level)
const LEVEL_NAMES := ["", "一级", "二级", "三级", "四级", "五级"]
const LEVEL_SIZE := [0, 0, 2, 4, 6, 7]  # 区升到这一级, 聚落要多大 (LEVELS 的第几档)

# ---- 地形 (照三代: 沃野聚落 +40、繁荣 +20%……) ----
const TERRAIN := {
	"farmland": {"name": "沃野", "color": "c9b458", "gold": 0.93, "food": 170, "size": 40, "prosper": 1.2, "adv": 0, "speed": 1.0},
	"plains": {"name": "平原", "color": "9db565", "gold": 0.82, "food": 145, "size": 30, "prosper": 1.0, "adv": 0, "speed": 1.0},
	"hills": {"name": "丘陵", "color": "a8875a", "gold": 0.68, "food": 115, "size": 20, "prosper": 0.9, "adv": 3, "speed": 0.9},
	"forest": {"name": "森林", "color": "4f7a48", "gold": 0.68, "food": 115, "size": 10, "prosper": 1.0, "adv": 3, "speed": 0.9},
	"wetland": {"name": "湿地", "color": "5f8f8a", "gold": 0.62, "food": 115, "size": 20, "prosper": 0.75, "adv": 4, "speed": 0.85},
	"mountain": {"name": "高山", "color": "8a8f99", "gold": 0.52, "food": 85, "size": 10, "prosper": 0.75, "adv": 7, "speed": 0.75},
}
const LEVY := 184.0                  # 每块地能征的兵 (再看聚落、掌控、民心)

# ---- 聚落 (照三代: 每 100 一级) ----
const LEVELS := ["荒村", "小村", "村子", "镇子", "大镇", "城", "大城", "名城", "都会", "大都会", "天下名城"]
const NEED := [0.0, 50.0, 100.0, 150.0, 250.0, 350.0, 450.0, 600.0, 750.0, 900.0, 1100.0]   # 要多少粮食 (照三代)
const URBAN := [0.0, 0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1.0]                       # 每月多少钱 (照三代)
const MOOD := [0, 0, -2, -6, -9, -12, -15, -18, -21, -23, -25]                              # 民心 (照三代)
const ORDER := [0, 0, -3, -8, -12, -15, -20, -25, -35, -40, -50]                            # 掌控 (三代 -5 到 -85, 我们缩小)
const SIZE_BASE := 100.0             # 三代 150, 867 年的岛上小一些
const SIZE_COAST := 10.0
const SIZE_CAPITAL := 30.0           # 国王的都城
const SIZE_DRIFT := 0.25             # 每月往基准走多少 (三代 0.2)
const START_SIZE := {"farmland": 125.0, "plains": 115.0, "hills": 100.0, "forest": 95.0, "wetland": 100.0, "mountain": 80.0}

# ---- 繁荣 ----
const PROSPER_TAX := 0.005           # 每点税 +0.5% (三代 0.25%)
const PROSPER_SPREAD := 0.1          # 照三代: 跟最繁荣的邻居每差一点, 每月攒 0.1
const PROSPER_CAPITAL := 2.0
const STEWARD_BASE := 2.0            # 管家「兴旺一方」每月攒 2 + 管理 × 0.6 (三代慢得多)
const STEWARD_PER := 0.6
const STEWARD_CAP := 30.0            # 越繁荣越慢, 30 以上只剩八分之一 (照三代: 要发明才往上)
const START_PROSPER := {"farmland": 8.0, "plains": 6.0, "hills": 4.0, "forest": 4.0, "wetland": 3.0, "mountain": 2.0}

# ---- 掌控 ----
const CONTROL_BASE := 40.0           # 三代 35
const CONTROL_CAPITAL := 20.0        # 国王的都城; 封臣自己的头一块地 +10
const CONTROL_DRIFT := 0.2           # 每月 (三代 0.1)
const CONTROL_CONQUEST := 20.0       # 照三代: 打下来的地掉 20
const MARSHAL_BASE := 0.3            # 元帅「恢复掌控」每月多 0.3 + 军事 × 0.05
const MARSHAL_PER := 0.05

# ---- 打仗把地方打穷 (用户选的; 数字我们定的) ----
const SACK_PROSPER := 0.3            # 围下来: 繁荣掉三成 (最少 3)
const SACK_SIZE := 0.15              # 每个聚落小一成半
const SACK_CONTROL := 10.0
const SCAR_YEARS := 10               # 十年里聚落、繁荣长得慢一半

# ---- 价钱和工期 (照三代) ----
const DISTRICT_COST := [50.0, 100.0, 200.0, 300.0, 450.0]
const DISTRICT_DAYS := [180, 240, 365, 540, 730]
const BUILD_COST := [30.0, 60.0, 120.0, 240.0, 360.0]
const BUILD_DAYS := [180, 270, 365, 1095, 1460]
const FOUND_COST := 200.0
const FOUND_DAYS := 1825
const FUND_OPINION := 10             # 你出钱给封臣的地盖, 他好感 +10 (五年)

## 新聚落三种 (首府是开局就有的那个)。mods 写法跟区一样
const KINDS := {
	"seat": {"name": "首府", "icon": "crown", "desc": "", "mods": {"size": 30}},
	"burh": {"name": "堡寨", "icon": "tower", "desc": "城墙 +1 级, 守军 +100, 掌控 +10, 兵 +60", "mods": {"fort": 1, "garrison": 100, "control": 10, "levy": 60}},
	"town": {"name": "城镇", "icon": "hut", "desc": "每月 +0.2 金币, 聚落长得大", "mods": {"gold": 0.2, "size": 40, "prosper": 2.0}},
	"abbey": {"name": "修道院", "icon": "cross", "desc": "每月虔诚 +0.3, 民心 +5", "mods": {"piety": 0.3, "mood": 5}},
}

## 区: 每一级给多少。where 哪种聚落能盖; urban 要先有住宅
const DISTRICTS := {
	"village": {"name": "村庄", "icon": "wheat", "where": ["seat", "burh", "town", "abbey"], "desc": "直辖的税 +8%, 粮食 +30", "mods": {"tax": 0.08, "food": 30}, "builds": ["pasture", "field", "mill", "sickhouse"]},
	"manor": {"name": "庄园", "icon": "hut", "where": ["seat", "abbey"], "after": "village", "desc": "税 +6%, 每月 +0.05 金币, 聚落小一些", "mods": {"tax": 0.06, "gold": 0.05, "size": -10}, "builds": ["barn", "reeve", "bees"]},
	"church": {"name": "教堂", "icon": "cross", "where": ["seat", "abbey"], "desc": "每月虔诚 +0.15, 民心 +2", "mods": {"piety": 0.15, "mood": 2, "size": -5}, "builds": ["scriptorium", "bell", "relic", "alms"]},
	"walls": {"name": "城墙", "icon": "tower", "where": ["seat", "burh"], "desc": "城墙 +1 级, 守军 +75, 掌控 +10, 防守优势 +1", "mods": {"fort": 1, "garrison": 75, "control": 10, "adv": 1, "size": 10}, "builds": ["ditch", "gate", "tower"]},
	"border": {"name": "边境堡寨", "icon": "banner", "where": ["seat", "burh"], "edge": true, "desc": "兵 +40, 掌控 +5, 防守优势 +1", "mods": {"levy": 40, "control": 5, "adv": 1}, "builds": ["beacon", "palisade", "toll"]},
	"barracks": {"name": "兵营", "icon": "swords", "where": ["seat", "burh"], "desc": "兵 +30, 你的常备兵伤害 +2%", "mods": {"levy": 30, "damage": 0.02}, "builds": ["drill", "smith", "stable"]},
	"housing": {"name": "住宅", "icon": "hut", "where": ["seat", "burh", "town", "abbey"], "desc": "聚落能大 50, 长得快", "mods": {"size": 50, "grow": 0.4}, "builds": ["well", "street", "inn"]},
	"market": {"name": "市集", "icon": "coins", "where": ["seat", "burh", "town"], "urban": true, "desc": "每月 +0.2 金币, 繁荣涨得快", "mods": {"gold": 0.2, "prosper": 3.0, "size": 20}, "builds": ["cloth", "cattle", "weigh"]},
	"craft": {"name": "作坊", "icon": "anvil", "where": ["seat", "burh", "town", "abbey"], "urban": true, "desc": "每月 +0.2 金币", "mods": {"gold": 0.2, "size": 10}, "builds": ["kiln", "loom", "mint"]},
	"port": {"name": "港口", "icon": "ship", "where": ["seat", "town"], "urban": true, "coast": true, "desc": "每月 +0.15 金币, 粮食 +20, 聚落能大 40", "mods": {"gold": 0.15, "food": 20, "size": 40}, "builds": ["fish", "shipyard", "quay"]},
}

## 楼: 每一级给多少
static var BUILDS := {
	"sickhouse": {"name":"病舍","icon":"herbs","desc":"全郡抵御疫病 +8","mods":{"resist":8}},
	"alms": {"name":"施济堂","icon":"wheat","desc":"全郡抵御疫病 +4，民心 +2","mods":{"resist":4,"mood":2}},
	"pasture": {"name": "牧场", "desc": "每月 +0.05 金币, 粮食 +10", "mods": {"gold": 0.05, "food": 10}},
	"field": {"name": "麦田", "desc": "粮食 +35", "mods": {"food": 35}},
	"mill": {"name": "水磨坊", "desc": "税 +5%", "mods": {"tax": 0.05}},
	"barn": {"name": "粮仓", "desc": "粮食 +25, 兵补得快 5%", "mods": {"food": 25, "refill": 0.05}},
	"reeve": {"name": "管事的屋子", "desc": "掌控 +4, 税 +2%", "mods": {"control": 4, "tax": 0.02}},
	"bees": {"name": "蜂房和果园", "desc": "每月 +0.07 金币", "mods": {"gold": 0.07}},
	"scriptorium": {"name": "抄书房", "desc": "每月虔诚 +0.1, 威望 +0.03", "mods": {"piety": 0.1, "prestige": 0.03}},
	"bell": {"name": "钟楼", "desc": "民心 +3", "mods": {"mood": 3}},
	"relic": {"name": "圣物龛", "desc": "每月虔诚 +0.08, 民心 +1", "mods": {"piety": 0.08, "mood": 1}},
	"ditch": {"name": "壕沟", "desc": "敌人围城慢 10%", "mods": {"siege": 0.1}},
	"gate": {"name": "城门楼", "desc": "守军 +75", "mods": {"garrison": 75}},
	"tower": {"name": "望楼", "desc": "防守优势 +1", "mods": {"adv": 1}},
	"beacon": {"name": "烽火台", "desc": "兵 +40", "mods": {"levy": 40}},
	"palisade": {"name": "木栅栏", "desc": "守军 +50, 敌人围城慢 5%", "mods": {"garrison": 50, "siege": 0.05}},
	"toll": {"name": "关卡", "desc": "每月 +0.06 金币, 掌控 +2", "mods": {"gold": 0.06, "control": 2}},
	"drill": {"name": "练武场", "desc": "你的常备兵伤害 +2%", "mods": {"damage": 0.02}},
	"smith": {"name": "铁匠铺", "desc": "你的常备兵伤害 +1%, 每月 +0.03 金币", "mods": {"damage": 0.01, "gold": 0.03}},
	"stable": {"name": "马厩", "desc": "兵补得快 10%", "mods": {"refill": 0.1}},
	"well": {"name": "水井", "desc": "聚落能大 20", "mods": {"size": 20}},
	"street": {"name": "铺过的街", "desc": "聚落长得快, 繁荣涨得快", "mods": {"grow": 0.2, "prosper": 1.0}},
	"inn": {"name": "客栈", "desc": "每月 +0.06 金币", "mods": {"gold": 0.06}},
	"cloth": {"name": "布市", "desc": "每月 +0.08 金币", "mods": {"gold": 0.08}},
	"cattle": {"name": "牲口市", "desc": "每月 +0.06 金币, 粮食 +15", "mods": {"gold": 0.06, "food": 15}},
	"weigh": {"name": "秤房", "desc": "税 +4%", "mods": {"tax": 0.04}},
	"kiln": {"name": "陶窑", "desc": "每月 +0.07 金币", "mods": {"gold": 0.07}},
	"loom": {"name": "织坊", "desc": "每月 +0.08 金币", "mods": {"gold": 0.08}},
	"mint": {"name": "铸币所", "desc": "每月 +0.12 金币", "mods": {"gold": 0.12}},
	"fish": {"name": "渔棚", "desc": "粮食 +35", "mods": {"food": 35}},
	"shipyard": {"name": "船坞", "desc": "你的军队坐船快 5%", "mods": {"sail": 0.05}},
	"quay": {"name": "码头", "desc": "每月 +0.08 金币, 繁荣涨得快", "mods": {"gold": 0.08, "prosper": 1.0}},
}.merged(LocalLore.buildings())
## 信北欧旧神的地方换个叫法
const NORSE_NAMES := {"church": "神庙", "abbey": "祭祀地", "scriptorium": "祭司的屋子", "bell": "大火塘", "relic": "神像"}

# ---- 修堡寨 (照史料: 阿尔弗雷德 880 年以后修了三十多座) ----
const BURH_COST := 250.0             # 一次最多三座 (一座一座建要 600)
const BURH_COUNT := 3
const BURH_YEARS := 10
const BURH_YEAR := 878               # 电脑的国王这一年以后才想得到

static var flat := false             # 测试用: 每块地都是 1 金币 200 兵, 电脑不盖东西 (量前几块的数字时, 不让建设掺进来)

var w: World
var rng := RandomNumberGenerator.new()   # 自己的随机数, 不打乱别处的
var _jobs := {}                      # 每月算的时候先记下: "领地:活" -> 大臣的本事 (不用每块地都去翻议会)
var _counting := false
var _profiles := {}                  # 每郡只保留最新一套建筑，派生数据不进存档


func _init(p_world: World) -> void:
	w = p_world


# ---- 开局 ----

func setup(data: Dictionary) -> void:
	for c in w.counties:
		c.terrain = data.get("terrain", {}).get(c.id, "plains")
		c.prosper = float(data.get("prosper", {}).get(c.id, START_PROSPER[c.terrain]))
		var seat := _new_place("seat", c.name, float(data.get("size", {}).get(c.id, START_SIZE[c.terrain])))
		seat.districts.append(_new_district("village"))
		for id in data.get("districts", {}).get(c.id, []):
			seat.districts.append(_new_district(id.get_slice(":", 0)))
			seat.districts[-1].lv = maxi(1, int(id.get_slice(":", 1))) if id.contains(":") else 1
		c.places = [seat]
	for c in w.counties:
		refresh(c)
		c.control = control_base(c).total
	for c in w.counties:
		refresh(c)


static func _new_place(kind: String, name: String, size: float) -> Dictionary:
	return {"kind": kind, "name": name, "size": size, "districts": [], "work": {}}


static func _new_district(id: String) -> Dictionary:
	return {"id": id, "lv": 1, "builds": {}}


# ---- 查 ----

static func terrain(c: Dictionary) -> Dictionary:
	return TERRAIN[c.terrain]


static func level(place: Dictionary) -> int:
	return clampi(int(place.size / 100.0), 0, LEVELS.size() - 1)


## 能有几个区 (照三代): 0 级 1 个, 1–2 级 2 个, 3–4 级 3 个……
static func slots(place: Dictionary) -> int:
	return 1 + ceili(level(place) / 2.0)


## 一个区里能盖几座楼: 跟区的级数一样, 村庄多一座 (照三代)
static func rooms(d: Dictionary) -> int:
	return mini(DISTRICTS[d.id].builds.size(), int(d.lv) + (1 if d.id == "village" else 0))


static func called(id: String, c: Dictionary) -> String:
	if id in ["sickhouse","alms"]:
		return Ailments.building(c,id)
	var faith_id:=Rites.faith_of(c.rite)
	if faith_id not in ["christian","norse"] and id in ["church","abbey","scriptorium","bell","relic"]:
		var names:Dictionary={
			"islam":["清真寺","经学院","经书室","宣礼塔","净礼泉"],
			"sky":["祭场","圣山营地","传唱帐","会盟石","祭坛"],
			"buddhist":["佛寺","禅院","藏经阁","钟楼","舍利塔"],
			"hindu":["神庙","庙院","碑刻廊","门楼","神龛"],
			"shrines":["神社","社寺","经藏","鸟居","神宝库"],
			"mazda":["火祠","祭司院","经卷室","礼门","圣火坛"]}
		if names.has(faith_id):
			return names[faith_id][["church","abbey","scriptorium","bell","relic"].find(id)]
	if NORSE_NAMES.has(id) and Rites.faith_of(c.rite) == "norse":
		return NORSE_NAMES[id]
	if DISTRICTS.has(id):
		return DISTRICTS[id].name
	return BUILDS[id].name if BUILDS.has(id) else KINDS[id].name


static func has_district(place: Dictionary, id: String) -> bool:
	return place.districts.any(func(d: Dictionary) -> bool: return d.id == id)


## 一个聚落给的好处加总 (聚落变小了, 排在后面的区用不了)
static func place_mods(place: Dictionary) -> Dictionary:
	var m := {}
	_sum(m, KINDS[place.kind].mods, 1)
	for i in mini(place.districts.size(), slots(place)):
		var d: Dictionary = place.districts[i]
		_sum(m, DISTRICTS[d.id].mods, int(d.lv))
		for b in d.builds:
			_sum(m, BUILDS[b].mods, int(d.builds[b]))
	return m


static func _sum(m: Dictionary, add: Dictionary, times: int) -> void:
	for k in add:
		m[k] = float(m.get(k, 0.0)) + float(add[k]) * times


## 分区和建筑通常数年才变。按实际内容复核，也能发现读档、拆建和聚落降级。
## 对外只供只读访问。征服、领主属性和消费量仍按当月重新结算。
func profile(c: Dictionary) -> Dictionary:
	var previous: Dictionary = _profiles.get(c.id, {})
	if not previous.is_empty() and previous.levels.size() == c.places.size():
		var same := true
		for i in c.places.size():
			var p: Dictionary = c.places[i]
			if previous.levels[i] != level(p) or previous.kinds[i] != p.kind or previous.districts[i] != p.districts:
				same = false
				break
		if same:
			return previous
	var result := {"levels": [], "kinds": [], "districts": [], "mods": []}
	for p in c.places:
		result.levels.append(level(p))
		result.kinds.append(p.kind)
		result.districts.append(p.districts.duplicate(true))
		result.mods.append(place_mods(p))
	_profiles[c.id] = result
	return result


func _mods(c: Dictionary) -> Dictionary:
	var m := {}
	w.cultures.give_land(c, m)
	for mods in profile(c).mods:
		_sum(m, mods, 1)
	return m


## 粮食: [有多少, 要多少]
func food(c: Dictionary, m: Dictionary = {}) -> Array:
	if m.is_empty():
		m = _mods(c)
	var lord: Person = w.people.get(c.lord)
	var have := (float(terrain(c).food) + (20.0 if c.coastal else 0.0) + float(m.get("food", 0.0))) * (1.0 + (lord.mod("food") if lord != null else 0.0))
	return [have + float(c.trade.food), appetite(c)]  # 市场上买来的也算 (第二版)


## 这块地的人一共要吃多少粮食
func appetite(c: Dictionary) -> float:
	var need := 0.0
	for p in c.places:
		var i := level(p)
		var next: float = NEED[mini(i + 1, NEED.size() - 1)]
		need += lerpf(NEED[i], next, clampf(p.size / 100.0 - i, 0.0, 1.0))
	return need


## 缺多少粮食
func hungry(c: Dictionary) -> float:
	var f := food(c)
	return maxf(0.0, f[1] - f[0])


## 掌控对税和兵打几折: 50 以上不扣, 越低越狠 (照三代的样子)
static func control_rate(v: float) -> float:
	return 0.1 + 0.9 * clampf(v / 50.0, 0.0, 1.0)


## 民心对税和兵 (照三代的几档)
static func mood_rate(v: float) -> float:
	for x in [[-99.0, -0.2], [-74.0, -0.15], [-49.0, -0.1], [-24.0, -0.05], [25.0, 0.0], [50.0, 0.05], [75.0, 0.1], [100.0, 0.15]]:
		if v < x[0]:
			return x[1]
	return 0.2


## 重算这块地出多少钱、多少兵、城墙守军这些
func refresh(c: Dictionary) -> void:
	_refresh(c, _mods(c))


func _refresh(c: Dictionary, m: Dictionary) -> void:
	var parts := [["%s的收成" % terrain(c).name, float(terrain(c).gold)]]
	var urban := 0.0
	var big := 0
	for p in c.places:
		urban += URBAN[level(p)]
		big += level(p)
	if urban > 0.0:
		parts.append(["聚落", urban])
	if m.get("gold", 0.0) != 0.0:
		parts.append(["区和楼 (用料齐了 %d%%)" % int(c.trade.supplied * 100), float(m.gold) * lerpf(Trade.SUPPLIED[0], Trade.SUPPLIED[1], c.trade.supplied)])
	if int(c.trade.road) > 0:
		parts.append(["路", int(c.trade.road) * Trade.ROAD_GOLD])
	var base := 0.0
	for x in parts:
		base += float(x[1])
	var mood := mood_rate(c.mood)
	var pct: float = 1.0 + c.prosper * PROSPER_TAX + float(m.get("tax", 0.0)) + mood
	var lord: Person = w.people.get(c.lord)
	if lord != null:
		if not c.lodes.is_empty():
			pct += lord.mod("mine_tax")
		if c.terrain in ["farmland", "plains"]:
			pct += lord.mod("field_tax")
	var ctl := control_rate(c.control)
	var levy: float = (LEVY + 20.0 * big + float(m.get("levy", 0.0))) * (1.0 + mood + maxf(0.0, c.control - 50.0) * 0.005) * ctl
	c.out = {"gold": (base * pct + float(c.trade.sales) + float(c.trade.toll)) * ctl, "levy": int(levy), "base": base, "parts": parts, "pct": pct, "ctl": ctl, "tax": float(m.get("tax", 0.0)),
			"fort": int(m.get("fort", 0)), "garrison": float(m.get("garrison", 0.0)), "adv": int(m.get("adv", 0)), "siege": float(m.get("siege", 0.0)),
			"piety": float(m.get("piety", 0.0)), "prestige": float(m.get("prestige", 0.0)), "damage": float(m.get("damage", 0.0)), "refill": float(m.get("refill", 0.0)),
			"sail": float(m.get("sail", 0.0)), "mood": float(m.get("mood", 0.0)), "control": float(m.get("control", 0.0)), "prosper": float(m.get("prosper", 0.0))}
	if flat:
		c.out.merge({"gold": 1.0, "levy": 200, "fort": 0, "garrison": 0.0, "adv": 0, "siege": 0.0, "piety": 0.0, "prestige": 0.0, "damage": 0.0, "refill": 0.0, "sail": 0.0}, true)


## 他直辖的、算数的地: 没被占的, 出钱多的在前, 只算上限以内的
func active(p: Person, limit := -1) -> Array:
	var list := w.lands_of(p).filter(func(c: Dictionary) -> bool: return c.occupier == "")
	if limit < 0:
		limit = Feudal.domain_limit(p, w.today, w.rank_bonus(p))
	if list.size() <= limit:
		return list
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.out.gold > b.out.gold if a.out.gold != b.out.gold else a.index < b.index)
	return list.slice(0, maxi(0, limit))


## 他直辖的地加起来给的一样好处 (虔诚、威望、打仗、补兵、坐船)
func total(p: Person, k: String) -> float:
	var v := 0.0
	if p == null or w.warfare == null:
		return v
	for c in active(p):
		v += float(c.out.get(k, 0.0))
	return v


# ---- 每样往哪里走 ----

func _capital(c: Dictionary) -> bool:
	return w.realms.has(c.holder) and w.realms[c.holder].get("capital", "") == c.id


## 掌控的基准: {total, parts}
func control_base(c: Dictionary) -> Dictionary:
	var parts := [["平常", CONTROL_BASE]]
	if _capital(c):
		parts.append(["都城", CONTROL_CAPITAL])
	elif w.people.has(c.lord) and w.people[c.lord].realm == "":
		var ls := w.lands_of(w.people[c.lord])
		if not ls.is_empty() and ls[0].id == c.id:
			parts.append(["主人住在这里", CONTROL_CAPITAL / 2.0])
	if c.out.control != 0.0:
		parts.append(["区和楼", c.out.control])
	var big := 0
	for p in c.places:
		big += ORDER[level(p)]
	if big != 0:
		parts.append(["人多难管", big])
	var mood := 0.0
	for x in [[-99.0, -15.0], [-74.0, -10.0], [-49.0, -6.0], [-24.0, -3.0], [25.0, 0.0], [50.0, 2.0], [75.0, 4.0], [100.0, 8.0], [INF, 10.0]]:
		if c.mood < x[0]:
			mood = x[1]
			break
	if mood != 0.0:
		parts.append(["民心", mood])
	return _add_up(parts, 0.0, 100.0)


## 繁荣每月攒多少 (100 涨一点): {total, parts}
func prosper_gain(c: Dictionary) -> Dictionary:
	var parts := []
	var best := 0.0
	var who := ""
	for n in c.neighbors:
		if w.by_id[n].prosper > best:
			best = w.by_id[n].prosper
			who = w.by_id[n].name
	if best > c.prosper:
		parts.append(["邻近的%s" % who, (best - c.prosper) * PROSPER_SPREAD])
	if _capital(c):
		parts.append(["都城", PROSPER_CAPITAL * (1.0 + (w.people[c.lord].mod("capital_prosper") if w.people.has(c.lord) else 0.0))])
	if c.out.prosper != 0.0:
		parts.append(["区和楼", c.out.prosper])
	if int(c.trade.road) > 0:
		parts.append(["路", int(c.trade.road) * Trade.ROAD_PROSPER])
	if int(w.trade.tolls.get(c.duchy, 0)) > 0:
		parts.append(["市场税", -int(w.trade.tolls[c.duchy]) * Trade.TOLL_PROSPER])
	var help := _worker(c, "steward", "prosper")
	if help > 0:
		var slow := 1.0 - 0.875 * clampf(c.prosper / STEWARD_CAP, 0.0, 1.0)
		parts.append(["管家在兴旺这里", (STEWARD_BASE + STEWARD_PER * help) * slow])
	var out := _add_up(parts, -INF, INF)
	var k: float = terrain(c).prosper * w.frontier.prosperity(c.id)
	if w.today < int(c.scar_until):
		k *= 0.5
	if w.today < int(c.get("raid_until", 0)):
		k *= 0.9
	if c.occupier != "":
		k = 0.0
	if w.people.has(c.lord):
		k *= 1.0 + w.people[c.lord].mod("prosper_rate")  # 传承「家学」
	out.total *= k
	return out


## 大臣正在这块地干这件活: 他的本事 (0 = 没有)
func _worker(c: Dictionary, seat: String, task: String) -> int:
	if _counting:
		return int(_jobs.get(c.id + ":" + task, 0))
	for owner in [w.people.get(c.lord), w.ruler(c.holder) if w.realms.has(c.holder) else null]:
		if owner == null or w.council == null:
			continue
		var s: Dictionary = w.council.council_of(owner).get(seat, {})
		if s.get("task", "") == task and s.get("target", "") == c.id and w.people.has(s.get("who", "")):
			return maxi(1, w.council.task_skill(owner, task))
	return 0


## 一个聚落能长到多大: {total, parts}
func size_base(c: Dictionary, i: int) -> Dictionary:
	var gifts := {}
	w.cultures.give_land(c, gifts)
	return _size_base(c, i, gifts, place_mods(c.places[i]), hungry(c))


func _size_base(c: Dictionary, i: int, gifts: Dictionary, m: Dictionary, short: float) -> Dictionary:
	var parts := [["平常", SIZE_BASE], [terrain(c).name, float(terrain(c).size)]]
	if c.coastal:
		parts.append(["靠海", SIZE_COAST])
	if i == 0 and _capital(c):
		parts.append(["都城", SIZE_CAPITAL])
	if gifts.get("size", 0.0) != 0.0:
		parts.append(["本地文化与工艺", gifts.size])
	if m.get("size", 0.0) != 0.0:
		parts.append(["首府、区和楼" if i == 0 else "区和楼", m.size])
	if c.prosper >= 1.0:
		parts.append(["繁荣", floorf(c.prosper)])
	if short > 0.5:
		parts.append(["缺粮食", -roundf(short / c.places.size())])
	return _add_up(parts, 0.0, 1099.0)


static func _add_up(parts: Array, lo: float, hi: float) -> Dictionary:
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": clampf(total, lo, hi), "parts": parts}


# ---- 盖 ----

## 这个人能不能在这里盖 (空 = 能; 照三代: 主人, 或者他的国王出钱)
func order_problem(p: Person, c: Dictionary) -> String:
	if c.lord != p.id and not (p.realm != "" and c.holder == p.realm):
		return "这不是你的地"
	if c.occupier != "":
		return "这里被敌人占着"
	if p.prisoner_of != "":
		return "关在大牢里"
	return ""


func cost_of(p: Person, c: Dictionary, what: String, id: String, lv: int) -> float:
	var cut := p.mod("build_cut")
	if what == "found":
		return roundf(FOUND_COST * (1.0 - cut))
	if what == "district":
		if id in ["village", "manor"]:
			cut += p.mod("rural_cut")
		return roundf(DISTRICT_COST[lv - 1] * (1.0 - cut))
	return roundf(BUILD_COST[lv - 1] * (1.0 - cut))


func days_of(p: Person, c: Dictionary, what: String, lv: int) -> int:
	var d: int = FOUND_DAYS if what == "found" else (DISTRICT_DAYS[lv - 1] if what == "district" else BUILD_DAYS[lv - 1])
	var delay := 1.5 if w.today < int(c.get("raid_until", 0)) else 1.0
	return int(d * delay * (1.0 - p.mod("build_fast")) * (1.0 - minf(0.3, 0.01 * _worker(c, "steward", "prosper"))))


## 这个区盖在这里行不行 (空 = 行; 不看钱)
func district_problem(c: Dictionary, i: int, id: String) -> String:
	var p: Dictionary = c.places[i]
	var d: Dictionary = DISTRICTS[id]
	if has_district(p, id):
		return "已经有了"
	if not d.where.has(p.kind):
		return "%s里盖不了" % called(p.kind, c)
	if d.has("after") and not has_district(p, d.after):
		return "要先有%s" % DISTRICTS[d.after].name
	if d.get("urban", false) and not has_district(p, "housing"):
		return "要先有住宅"
	if d.get("coast", false) and not c.coastal:
		return "不靠海"
	if d.get("edge", false) and not c.neighbors.any(func(n: String) -> bool: return w.by_id[n].holder != c.holder):
		return "不在边境上"
	if p.districts.size() >= slots(p):
		return "聚落太小, 放不下了"
	return ""


func build_problem(c: Dictionary, i: int, d: Dictionary, id: String) -> String:
	if BUILDS.has(id) and BUILDS[id].has("line"):
		if d.id!=BUILDS[id].district:
			return "不适合这个区"
		if not w.cultures.knows(c.folk,id):
			return "当地须学会「%s」"%Cultures.INVENTIONS[id].name
	if id == "mint" and level(c.places[i]) < 3:
		return "要长到「镇子」"
	if not d.builds.has(id) and d.builds.size() >= rooms(d):
		return "这个区满了"
	return ""


## 这个聚落能盖的每一样: [{what: district / build, id, d: 第几个区 (-1 新的), lv, cost, days, why}]
func options(p: Person, c: Dictionary, i: int) -> Array:
	var place: Dictionary = c.places[i]
	var out := []
	for k in place.districts.size():
		var d: Dictionary = place.districts[k]
		var top := w.cultures.max_level(c, d.id)
		if int(d.lv) < MAX_LEVEL:
			var up := int(d.lv) + 1
			var why := "" if level(place) >= LEVEL_SIZE[up] else "要长到「%s」" % LEVELS[LEVEL_SIZE[up]]
			if up > top:
				why = "要%s学会「%s」" % [Cultures.culture_name(c.folk), Cultures.INVENTIONS[Cultures.unlocks(d.id, top + 1)].name]
			out.append(_option(p, c, i, "district", d.id, k, up, why))
		var choices:Array=DISTRICTS[d.id].builds.duplicate()
		for b in BUILDS:
			var info:Dictionary=BUILDS[b]
			if info.get("district","")==d.id and (w.cultures.local_match(c.folk,info) or w.cultures.knows(c.folk,b) or d.builds.has(b)):
				choices.append(b)
		for b in choices:
			var lv := int(d.builds.get(b, 0)) + 1
			if lv <= mini(MAX_LEVEL, maxi(2, int(d.lv))):
				out.append(_option(p, c, i, "build", b, k, lv, build_problem(c, i, d, b) if lv == 1 else ("" if int(d.lv) >= lv else "先把%s升到%s" % [called(d.id, c), LEVEL_NAMES[lv]])))
	for id in DISTRICTS:
		if not has_district(place, id):
			out.append(_option(p, c, i, "district", id, -1, 1, district_problem(c, i, id)))
	return out


func _option(p: Person, c: Dictionary, i: int, what: String, id: String, d: int, lv: int, why: String) -> Dictionary:
	var cost := cost_of(p, c, what, id, lv)
	if why == "":
		why = order_problem(p, c)
	if why == "" and not c.places[i].work.is_empty():
		why = "正在盖别的"
	if why == "" and p.gold < cost:
		why = "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(cost)]
	return {"what": what, "id": id, "d": d, "lv": lv, "cost": cost, "days": days_of(p, c, what, lv), "why": why}


func begin(p: Person, c: Dictionary, i: int, o: Dictionary, day: int) -> Dictionary:
	if o.why != "":
		return {"ok": false, "text": o.why}
	if o.what == "build" and o.id in ["sickhouse","alms"]:
		var available := options(p,c,i).any(func(x: Dictionary) -> bool:
			return x.id == o.id and x.d == o.d and x.lv == o.lv and x.cost == o.cost and x.why == "")
		if not available:
			return {"ok":false,"text":"请重新查看当地的建造条件"}
	if o.what=="build" and BUILDS[o.id].has("line"):
		if o.d<0 or o.d>=c.places[i].districts.size():
			return {"ok":false,"text":"没有这个区"}
		var blocked:=build_problem(c,i,c.places[i].districts[o.d],o.id)
		if blocked!="":
			return {"ok":false,"text":blocked}
	p.gold -= o.cost
	c.places[i].work = {"what": o.what, "id": o.id, "d": o.d, "lv": o.lv, "days": o.days, "done": day + o.days, "payer": p.id, "cost": o.cost}
	_thank(p, c, day)
	return {"ok": true, "text": "%s开始盖%s, 要 %d 天" % [c.places[i].name, called(o.id, c), o.days]}


## 国王出钱给封臣的地盖
func _thank(p: Person, c: Dictionary, day: int) -> void:
	if c.lord != p.id and w.people.has(c.lord):
		w.people[c.lord].remember(p.id, "出钱给我盖东西", FUND_OPINION, day + 5 * GameDate.YEAR_DAYS, true)


## 不盖了: 还没用的钱退回来
func cancel(c: Dictionary, i: int, day: int) -> Dictionary:
	var k: Dictionary = c.places[i].work if i >= 0 else c.founding
	if k.is_empty():
		return {"ok": false, "text": "没在盖"}
	var back := roundf(float(k.cost) * clampf(float(int(k.done) - day) / maxf(1.0, float(k.days)), 0.0, 1.0))
	if w.people.has(k.payer) and w.people[k.payer].alive:
		w.people[k.payer].gold += back
	if i >= 0:
		c.places[i].work = {}
	else:
		c.founding = {}
	return {"ok": true, "text": "不盖了, 退回 %d 金币" % int(back)}


## 拆掉一个区 (连里面的楼)
func pull_down(c: Dictionary, i: int, d: int) -> Dictionary:
	var place: Dictionary = c.places[i]
	if not place.work.is_empty():
		return {"ok": false, "text": "正在盖东西, 不能拆"}
	var id: String = place.districts[d].id
	if id == "village":
		return {"ok": false, "text": "村庄拆不了"}
	if id == "housing" and place.districts.any(func(x: Dictionary) -> bool: return DISTRICTS[x.id].get("urban", false)):
		return {"ok": false, "text": "先拆市集、作坊、港口"}
	place.districts.remove_at(d)
	refresh(c)
	return {"ok": true, "text": "拆掉了%s" % called(id, c)}


# ---- 建新聚落 ----

func found_problem(p: Person, c: Dictionary, kind: String, cost: float) -> String:
	var why := order_problem(p, c)
	if why != "":
		return why
	if c.places.size() >= MAX_PLACES:
		return "一块地最多 %d 个聚落" % MAX_PLACES
	if not c.founding.is_empty():
		return "正在建%s" % c.founding.name
	if c.places.any(func(x: Dictionary) -> bool: return x.kind == kind):
		return "这里有%s了" % called(kind, c)
	if p.gold < cost:
		return "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(cost)]
	return ""


func found(p: Person, c: Dictionary, kind: String, day: int, price := -1.0, days := 0) -> Dictionary:
	var cost := cost_of(p, c, "found", kind, 1) if price < 0.0 else price
	var why := found_problem(p, c, kind, cost)
	if why != "":
		return {"ok": false, "text": why}
	if days == 0:
		days = days_of(p, c, "found", 1)
	p.gold -= cost
	c.founding = {"kind": kind, "name": c.name + called(kind, c), "days": days, "done": day + days, "payer": p.id, "cost": cost}
	_thank(p, c, day)
	return {"ok": true, "text": "开始建%s, 要 %d 年" % [c.founding.name, roundi(days / 365.0)]}


func rename(c: Dictionary, i: int, name: String) -> void:
	if name != "" and i > 0 and i < c.places.size():
		c.places[i].name = name


# ---- 修堡寨 (决议) ----

## 能修的地: 你国家里还没有堡寨、放得下的, 边境上的在前
func burh_spots(p: Person) -> Array:
	if p.realm == "":
		return []
	var list := w.counties_of(p.realm).filter(func(c: Dictionary) -> bool:
		return c.occupier == "" and c.founding.is_empty() and c.places.size() < MAX_PLACES and not c.places.any(func(x: Dictionary) -> bool: return x.kind == "burh"))
	var edge := func(c: Dictionary) -> int: return 1 if c.neighbors.any(func(n: String) -> bool: return w.by_id[n].holder != c.holder) or c.coastal else 0
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ea: int = edge.call(a) * 2 + (1 if a.lord == p.id else 0)
		var eb: int = edge.call(b) * 2 + (1 if b.lord == p.id else 0)
		return ea > eb if ea != eb else a.index < b.index)
	return list.slice(0, BURH_COUNT)


func decisions(p: Person) -> Array:
	if p.realm == "" or p.culture != "anglo_saxon" or flat:
		return []
	var spots := burh_spots(p)
	var why := ""
	if int(p.decision_used.get("burh", -100000)) + BURH_YEARS * GameDate.YEAR_DAYS > w.today:
		why = "十年内修过了"
	elif spots.is_empty():
		why = "没有地方能修了"
	elif p.gold < BURH_COST:
		why = "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(BURH_COST)]
	return [{"id": "land:burh", "name": "修堡寨", "icon": "tower", "desc": "花 %d 金币, 三年里在%s各建一座堡寨" % [int(BURH_COST), "、".join(spots.map(func(c: Dictionary) -> String: return c.name))] if not spots.is_empty() else "在边境上建堡寨",
			"ok": why == "", "why": why, "harsh": true, "do": func(_ev: Array) -> Dictionary: return build_burhs(p, w.today)}]


func build_burhs(p: Person, day: int) -> Dictionary:
	var spots := burh_spots(p)
	if spots.is_empty() or p.gold < BURH_COST:
		return {"ok": false, "text": "修不了"}
	p.decision_used["burh"] = day
	p.gold -= BURH_COST
	for c in spots:
		found(p, c, "burh", day, 0.0, 3 * GameDate.YEAR_DAYS)
	return {"ok": true, "text": "开始修 %d 座堡寨: %s" % [spots.size(), "、".join(spots.map(func(c: Dictionary) -> String: return c.name))]}


# ---- 打仗 ----

## 被围下来: 繁荣、聚落、掌控都掉, 十年里长得慢
func sacked(c: Dictionary, day: int, sheltered := false) -> void:
	c.prosper = maxf(0.0, c.prosper - maxf(3.0, c.prosper * SACK_PROSPER))
	c.control = maxf(0.0, c.control - SACK_CONTROL)
	for p in c.places:
		p.size = maxf(10.0, p.size * (1.0 - SACK_SIZE * (0.5 if sheltered else 1.0)))
	c.scar_until = day + SCAR_YEARS * GameDate.YEAR_DAYS
	refresh(c)


## 归了别的国家
func conquered(c: Dictionary) -> void:
	c.control = maxf(0.0, c.control - CONTROL_CONQUEST)
	refresh(c)


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	_jobs = {}
	for key in w.council.councils:
		for x in [["steward", "prosper"], ["marshal", "order"]]:
			var s: Dictionary = w.council.councils[key].get(x[0], {})
			if s.get("task", "") == x[1] and s.get("target", "") != "" and w.people.has(s.get("who", "")):
				var k: String = s.target + ":" + x[1]
				_jobs[k] = maxi(int(_jobs.get(k, 0)), maxi(1, w.council.task_skill(w.council.owner_of(key), x[1])))
	_counting = true
	for c in w.counties:
		for i in c.places.size():
			_finish(c, i, day, events)
		if not c.founding.is_empty() and day >= int(c.founding.done):
			_founded(c, day, events)
		_grow(c)
	_counting = false
	if not flat:
		_ai(day, events)


func _finish(c: Dictionary, i: int, day: int, events: Array) -> void:
	var place: Dictionary = c.places[i]
	var k: Dictionary = place.work
	if k.is_empty() or day < int(k.done) or c.occupier != "":
		return
	place.work = {}
	if k.what == "district":
		if int(k.d) < 0:
			place.districts.append(_new_district(k.id))
		elif int(k.d) < place.districts.size():
			place.districts[int(k.d)].lv = int(k.lv)
	elif int(k.d) < place.districts.size():
		place.districts[int(k.d)].builds[k.id] = int(k.lv)
	refresh(c)
	events.append({"type": "built", "county": c.id, "place": i, "text": "%s的%s盖好了%s" % [place.name, called(k.id, c), " (%s)" % LEVEL_NAMES[int(k.lv)] if int(k.lv) > 1 else ""], "payer": k.payer, "day": day})


func _founded(c: Dictionary, day: int, events: Array) -> void:
	var k: Dictionary = c.founding
	c.founding = {}
	var p := _new_place(k.kind, k.name, 60.0)
	p.districts.append(_new_district("village" if k.kind != "town" else "housing"))
	c.places.append(p)
	refresh(c)
	events.append({"type": "founded", "county": c.id, "place": c.places.size() - 1, "text": "%s建好了" % k.name, "payer": k.payer, "day": day})


## 聚落、繁荣、掌控每月走一点
func _grow(c: Dictionary) -> void:
	var target: float = control_base(c).total
	var lord: Person = w.people.get(c.lord)
	var speed := CONTROL_DRIFT
	if c.control < target:
		speed += _order(c)
		speed += lord.mod("control") if lord != null else 0.0
	c.control = clampf(move_toward(c.control, target, speed), 0.0, 100.0)
	c.prosper_xp += prosper_gain(c).total
	while c.prosper_xp >= 100.0:
		c.prosper_xp -= 100.0
		c.prosper = minf(100.0, c.prosper + 1.0)
	var gifts := {}
	w.cultures.give_land(c, gifts)
	var data := profile(c)
	var mods := gifts.duplicate()
	for m in data.mods:
		_sum(mods, m, 1)
	if c.occupier == "":
		for i in c.places.size():
			var p: Dictionary = c.places[i]
			# 前一聚落长大或衰退会改变全郡口粮和可用分区。
			var supplies := food(c, mods)
			var short := maxf(0.0, supplies[1] - supplies[0])
			var to: float = _size_base(c, i, gifts, data.mods[i], short).total
			var step := SIZE_DRIFT
			if to > p.size:
				step *= 1.0 + float(data.mods[i].get("grow", 0.0)) + (lord.mod("grow") if lord != null else 0.0)
				if w.today < int(c.scar_until):
					step *= 0.5
			p.size = move_toward(p.size, to, step)
			if level(p) != data.levels[i]:
				mods = _mods(c)
	_refresh(c, mods)


## 元帅在这里恢复掌控: 每月多走多少 (只往上帮)
func _order(c: Dictionary) -> float:
	var sk := _worker(c, "marshal", "order")
	return MARSHAL_BASE + MARSHAL_PER * sk if sk > 0 else 0.0


# ---- 电脑 ----

const AI_WEIGHT := {"village": 5, "manor": 4, "church": 2, "walls": 3, "border": 2, "barracks": 2, "housing": 4, "market": 6, "craft": 5, "port": 5,
	"field": 3, "mill": 4, "bees": 3, "loom": 3, "kiln": 3, "mint": 4, "cloth": 3, "cattle": 3, "quay": 3, "inn": 3, "pasture": 3}

## 电脑有闲钱就盖 (平均半年想一次): 钱留一些打仗; 直辖的地里挑一样, 能赚钱的多挑, 缺粮就先弄粮食
func _ai(day: int, _events: Array) -> void:
	for p in w.living.values():
		if p.id == w.player or p.prisoner_of != "" or rng.randf() >= 1.0 / 6.0 or not w.is_landed(p):
			continue
		var spare: float = p.gold - (120.0 if p.realm != "" else 30.0)
		if spare < BUILD_COST[0] or w.warfare.is_at_war(p.id):
			continue
		if p.realm != "" and p.culture == "anglo_saxon" and GameDate.from_day(day)[0] >= BURH_YEAR and spare >= BURH_COST and rng.randf() < 0.2:
			var rows := decisions(p)
			if not rows.is_empty() and rows[0].ok:
				build_burhs(p, day)
				continue
		var list := active(p)
		if list.is_empty():
			continue
		var c: Dictionary = list[rng.randi_range(0, list.size() - 1)]
		if spare >= FOUND_COST and level(c.places[0]) >= 2 and rng.randf() < 0.1:
			var kind: String = ["burh", "town", "abbey"][rng.randi_range(0, 2)]
			if found(p, c, kind, day).ok:
				continue
		var i := rng.randi_range(0, c.places.size() - 1)
		if not c.places[i].work.is_empty():
			continue
		var pool := options(p, c, i).filter(func(o: Dictionary) -> bool: return o.why == "" and o.cost <= spare)
		if pool.is_empty():
			continue
		var hungry_now := hungry(c) > 0.0
		var sum := 0
		for o in pool:
			o.weight = int(AI_WEIGHT.get(o.id, 1)) + (20 if hungry_now and (DISTRICTS.get(o.id, BUILDS.get(o.id, {})).mods.get("food", 0) > 0) else 0)
			if o.id in ["sickhouse","alms"] and w.memory != null and (w.memory.affected(c.id) or w.memory.s.safe.get(c.id,0) > day):
				o.weight += 12
			sum += o.weight
		var r := rng.randi_range(1, sum)
		for o in pool:
			r -= o.weight
			if r <= 0:
				begin(p, c, i, o, day)
				break


# ---- 存档 ----

static func save_of(c: Dictionary) -> Dictionary:
	return {"prosper": c.prosper, "xp": c.prosper_xp, "control": c.control, "places": c.places, "founding": c.founding, "scar": c.scar_until, "raid_until": c.get("raid_until", 0), "trade": c.trade}


func load_into(c: Dictionary, d: Dictionary) -> void:
	c.prosper = float(d.prosper)
	c.prosper_xp = float(d.xp)
	c.control = float(d.control)
	c.places = d.places
	c.founding = d.founding
	c.scar_until = int(d.scar)
	c.raid_until = int(d.get("raid_until", 0))
	if d.has("trade"):
		c.trade = d.trade
	for p in c.places:
		p.size = float(p.size)
		for x in p.districts:
			x.lv = int(x.lv)
			for b in x.builds:
				x.builds[b] = int(x.builds[b])


func to_save() -> Dictionary:
	return {"seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
	for c in w.counties:
		refresh(c)
