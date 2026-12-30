class_name Trade
extends RefCounted
## 市场、货物、调货和路 (第 15 块第二版 v1.9, 用户 2026-12-26 说「都按推荐」)。
## 公国市场、境内调拨与道路参考三代。供需直接改变价格、商队逐日交割为本作设计。
## 十二种货物。货物先满足地方与境内调拨，再由商号争取剩下的货源与订单。
## 不铸钱的地方卖货的钱打七折 (用户选的「按史料」): 867 年只有英格兰的王国铸钱; 爱尔兰约 997 年、威尔士约 946 年、苏格兰 1136 年以后才有。
## 每月 compute 算一遍: 每块地出什么、用什么、卖了多少, 记在 county.trade 里 (要存档: 收入要用); 市场的数记在 markets 里 (现算的)。

const GOODS := {
	"grain": {"name": "谷物", "price": 0.040, "icon": "wheat", "food": true},
	"cattle": {"name": "牛", "price": 0.042, "icon": "g_cattle", "food": true},
	"fish": {"name": "鱼", "price": 0.040, "icon": "g_fish", "food": true},
	"salt": {"name": "盐", "price": 0.080, "icon": "g_salt"},
	"honey": {"name": "蜂蜜", "price": 0.045, "icon": "g_honey"},
	"wool": {"name": "羊毛", "price": 0.035, "icon": "g_wool"},
	"cloth": {"name": "布", "price": 0.100, "icon": "g_cloth"},
	"leather": {"name": "皮革", "price": 0.068, "icon": "g_leather"},
	"wood": {"name": "木头", "price": 0.030, "icon": "g_wood"},
	"stone": {"name": "石头", "price": 0.028, "icon": "g_stone"},
	"iron": {"name": "铁", "price": 0.075, "icon": "g_iron"},
	"lead": {"name": "铅", "price": 0.070, "icon": "g_lead"},
}
const FOOD := ["grain", "cattle", "fish"]     # 一份 = 10 点粮食
const FOOD_UNIT := 10.0

## 地形出什么 (每月几份)。吃的那部分照 Land.TERRAIN 的粮食分: 谷物占几成, 剩下是牛 (湿地还有鱼)
const FOOD_SHARE := {"farmland": [0.7, 0.3, 0.0], "plains": [0.55, 0.45, 0.0], "hills": [0.4, 0.6, 0.0], "forest": [0.55, 0.45, 0.0], "wetland": [0.35, 0.35, 0.3], "mountain": [0.3, 0.7, 0.0]}
const TERRAIN := {
	"farmland": {"wool": 2.0, "leather": 1.0, "wood": 1.0},
	"plains": {"wool": 4.0, "leather": 1.5, "wood": 1.0},
	"hills": {"wool": 6.0, "stone": 3.0, "iron": 0.6, "wood": 1.0},
	"forest": {"wood": 9.0, "honey": 3.0, "leather": 2.0, "iron": 0.6},
	"wetland": {"salt": 0.6, "leather": 2.0, "wool": 2.0},
	"mountain": {"stone": 6.0, "wool": 5.0, "wood": 2.0, "iron": 0.6},
}
## 区和楼出什么、用什么 (每级)。food 那几样照 Land 的粮食算, 这里只写是哪一种
const FOOD_KIND := {"village": "grain", "field": "grain", "barn": "grain", "pasture": "cattle", "cattle": "cattle", "port": "fish", "fish": "fish",
	"local_norse_3":"fish", "local_norse_gael_1":"fish", "local_bohai_3":"fish",
	"local_gaelic_1":"cattle", "local_cumbric_1":"cattle", "local_oghuz_1":"cattle", "local_shiwei_folk_1":"cattle",
	"local_anglo_saxon_1":"grain", "local_pictish_1":"grain", "local_tabari_1":"grain", "local_yenisei_1":"grain",
	"local_han_1":"grain", "local_dali_3":"grain", "local_khmer_1":"grain"}
const MAKES := {"pasture": {"wool": 2.0, "leather": 0.5}, "manor": {"leather": 1.0, "honey": 0.5}, "bees": {"honey": 4.0}, "loom": {"cloth": 3.0}}
const USES := {"loom": {"wool": 4.0}, "smith": {"iron": 1.0, "wood": 1.0}, "kiln": {"wood": 2.0}, "mint": {"lead": 0.5}, "walls": {"stone": 1.5}, "church": {"lead": 0.5, "honey": 0.5},
	"barracks": {"leather": 1.0, "iron": 0.5}, "housing": {"wood": 1.0}, "port": {"wood": 0.5}, "shipyard": {"wood": 2.0}, "inn": {"honey": 1.0}, "market": {"salt": 0.3}, "mill": {"stone": 0.5}, "border": {"wood": 1.0}}
const PER_LEVEL := {"salt": 0.4, "cloth": 0.4, "leather": 0.4, "wood": 0.8, "honey": 0.3}   # 聚落每级每月用多少

const SCALE := 0.42                  # 卖货的钱再乘这么多 (调平衡用: 平均每块地还是 1 金币左右)
const CHEAP := 0.6                   # 价钱最低、最高是平常的几成 (按本作供需计价)
const DEAR := 1.8
const MARKET_PROSPER := 0.005        # 照三代: 市场平均繁荣每点, 卖价 +0.5%
const SUPPLIED := [0.8, 1.2]         # 区和楼的钱: 用料一点没有 ×0.8, 齐了 ×1.2
const NO_COIN := 0.7                 # 不铸钱的地方 (用户选的)
const COIN_YEAR := {"england": 0, "wales": 946, "ireland": 997, "scotland": 1136}
const TOLL_MAX := 5                  # 市场税 0 到 5% (照三代)
const TOLL_START := 2
const TOLL_PROSPER := 0.3            # 每 1%, 市场里的地每月繁荣少攒这么多 (我们定的)

# ---- 路 (照三代) ----
const ROAD_MAX := 5
const ROAD_MONTHS := [24, 60, 240, 480, 720]   # 升到下一级要走几个月的货
const ROAD_BUSY := 15.0              # 一个月走这么多份, 算两个月
const ROAD_SPEED := [0.0, 0.1, 0.1, 0.15, 0.2, 0.25]
const ROAD_GOLD := 0.02              # 每级: 商业税 (三代 0.1, 按我们的收入改小)
const ROAD_PROSPER := 0.5
## 开局的路: 罗马大道 (华特林、福斯、厄明) 二级, 爱尔兰通塔拉的五条大道一级
const START_ROADS := {"essex|kent": 2, "essex|mercia": 2, "hwicce|wessex": 2, "hwicce|mercia": 2, "lindsey|mercia": 2, "deira|lindsey": 2,
	"ailech|mide": 1, "ailech|ulaid": 1, "connacht|mide": 1, "leinster|mide": 1, "leinster|osraige": 1, "munster|osraige": 1}

var w: World
var hubs := {}                       # 公国 -> 市场设在哪块地
var tolls := {}                      # 公国 -> 市场税 (%)
var links: Array = []                # 调货: [{realm, a, b, moved}]
var roads := {}                      # "甲|乙" -> {lv, months}
var markets := {}                    # 公国 -> {goods: {货: {make, use, price}}, prosper, value, owner} (现算的)
var freight := {}  # 当月已提货、交货和退货。跨月仍在途的货单独记在商号。
var _adj := {}                       # 公国 -> 挨着的公国
var _output := {}                    # 每郡一条，楼宇或生产修正变化时替换
var _routes := {}                    # 只保留上一月仍有货运的公国对
var _lands := {}                     # 公国 -> 里面的地 (不会变)


func _init(p_world: World) -> void:
	w = p_world


# ---- 开局 ----

func setup(data: Dictionary) -> void:
	for d in w.duchies:
		_adj[d] = []
		_lands[d] = []
	for c in w.counties:
		_lands[c.duchy].append(c)
		c.lodes = data.get("lodes", {}).get(c.id, {})
		for n in c.neighbors:
			var o: String = w.by_id[n].duchy
			if o != c.duchy and not _adj[c.duchy].has(o):
				_adj[c.duchy].append(o)
	for d in w.duchies:
		_adj[d].sort()
		tolls[d] = TOLL_START
		hubs[d] = _biggest(d)
	for k in START_ROADS:
		roads[k] = {"lv": START_ROADS[k], "months": 0.0}
	compute()


## 离岸市场能走海路调货，不能在海上修陆路。
func add_island(c: Dictionary) -> void:
	_adj[c.duchy] = []
	_lands[c.duchy] = [c]
	tolls[c.duchy] = TOLL_START
	hubs[c.duchy] = c.id


static func key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])


func _biggest(d: String) -> String:
	var best: Dictionary = {}
	for c in _lands[d]:
		if best.is_empty() or _size(c) > _size(best):
			best = c
	return best.get("id", "")


static func _size(c: Dictionary) -> float:
	var v := 0.0
	for p in c.places:
		v = maxf(v, p.size)
	return v


# ---- 查 ----

func hub(d: String) -> Dictionary:
	return w.by_id[hubs[d]]


## 市场的主人
func owner_of(d: String) -> Person:
	return w.people.get(hub(d).lord)


func road(a: String, b: String) -> int:
	return int(roads.get(key(a, b), {}).get("lv", 0))


## 一块地上最好的路几级 (路连着整个公国)
func road_at(c: Dictionary) -> int:
	var v := 0
	for o in _adj.get(c.duchy, []):
		v = maxi(v, road(c.duchy, o))
	return v


## 从一块地走到挨着的一块地, 路让行军快多少
func road_speed(a: Dictionary, b: Dictionary) -> float:
	return ROAD_SPEED[road(a.duchy, b.duchy) if a.duchy != b.duchy else road_at(a)]


## 这里铸不铸钱: 到了年份、当地文化学会了铸币, 或者市场里有铸币所
func has_coin(c: Dictionary) -> bool:
	if w.cultures.knows(c.folk, "coinage"):
		return true
	if GameDate.from_day(w.today)[0] >= int(COIN_YEAR.get(w.kingdom_of(c).id, 0)):
		return true
	return _lands[c.duchy].any(func(x: Dictionary) -> bool:
		return x.places.any(func(p: Dictionary) -> bool: return p.districts.any(func(d: Dictionary) -> bool: return d.builds.has("mint"))))


## 一块地每月出什么: {货: 几份} (吃的也算在里面, 还没减自己吃的)
func makes(c: Dictionary) -> Dictionary:
	var out := {}
	var lord: Person = w.people.get(c.lord)
	var more := 1.0 + (lord.mod("food") if lord != null else 0.0)
	var share: Array = FOOD_SHARE[c.terrain]
	for i in 3:
		_add(out, FOOD[i], float(Land.terrain(c).food) / FOOD_UNIT * share[i] * more)
	if c.coastal:
		_add(out, "fish", 20.0 / FOOD_UNIT * more)
	for g in TERRAIN[c.terrain]:
		_add(out, g, TERRAIN[c.terrain][g])
	for g in c.get("lodes", {}):
		_add(out, g, float(c.lodes[g]))
	for x in _parts(c):
		var id: String = x[0]
		var f: float = float((Land.DISTRICTS[id] if Land.DISTRICTS.has(id) else Land.BUILDS[id]).mods.get("food", 0.0))
		if f > 0.0:
			_add(out, FOOD_KIND.get(id, "grain"), f / FOOD_UNIT * x[1] * more)
		for g in MAKES.get(id, {}):
			_add(out, g, float(MAKES[id][g]) * x[1])
	var extra := w.cultures.makes_more(c)  # 放牧、老矿工、探矿 (第 14 块)
	for g in extra:
		if out.has(g):
			out[g] *= 1.0 + float(extra[g])
	return out


## 一块地每月用什么 (不算吃的)
func uses(c: Dictionary) -> Dictionary:
	var out := {}
	for p in c.places:
		var lv := Land.level(p)
		if lv > 0:
			for g in PER_LEVEL:
				_add(out, g, float(PER_LEVEL[g]) * lv)
	for x in _parts(c):
		for g in USES.get(x[0], {}):
			_add(out, g, float(USES[x[0]][g]) * x[1])
	return out


## 用得上的区和楼: [[id, 几级], ...]
static func _parts(c: Dictionary) -> Array:
	var out := []
	for p in c.places:
		for i in mini(p.districts.size(), Land.slots(p)):
			var d: Dictionary = p.districts[i]
			out.append([d.id, int(d.lv)])
			for b in d.builds:
				out.append([b, int(d.builds[b])])
	return out


static func _add(m: Dictionary, k: String, v: float) -> void:
	if v > 0.0:
		m[k] = float(m.get(k, 0.0)) + v


## 价钱是平常的几成: 用得比出得多就贵
static func rate(make: float, use: float) -> float:
	if make <= 0.01:
		return DEAR if use > 0.01 else 1.0
	return clampf(CHEAP + 0.6 * use / make, CHEAP, DEAR)


static func rate_name(v: float) -> String:
	return "便宜" if v < 0.85 else ("贵" if v > 1.3 else "平常")


## 区和楼的说明后面加一句: 出什么、用什么
static func goods_text(id: String) -> String:
	var bits := []
	var out := []
	for g in MAKES.get(id, {}):
		out.append(GOODS[g].name)
	if not out.is_empty():
		bits.append("出" + "、".join(out))
	if USES.has(id):
		bits.append("用" + "、".join(USES[id].keys().map(func(g: String) -> String: return GOODS[g].name)))
	return ", ".join(bits)


# ---- 每月算一遍 ----

## 楼宇、聚落等级及生产修正未变时，复用原始产需。饥饱、占领、调运和价格仍逐月结算。
func _production(c: Dictionary) -> Dictionary:
	var profile := w.land.profile(c)
	var lord: Person = w.people.get(c.lord)
	var food := lord.mod("food") if lord != null else 0.0
	var extra := w.cultures.makes_more(c)
	var old: Dictionary = _output.get(c.id, {})
	if not old.is_empty() and is_same(old.profile, profile) and old.terrain == c.terrain and old.coastal == c.coastal \
			and old.food == food and old.lodes == c.lodes and old.extra == extra:
		return old
	var result := {"profile":profile, "terrain":c.terrain, "coastal":c.coastal, "food":food,
		"lodes":c.lodes.duplicate(), "extra":extra.duplicate(), "made":makes(c), "need":uses(c)}
	_output[c.id] = result
	return result


# 当月领地明细，与市场一起重建，不写入存档。
var sell := {}
var short := {}
var need := {}


func compute() -> void:
	markets = {}
	sell = {}
	short = {}
	need = {}
	for d in w.duchies:
		var m := {"goods": {}, "prosper": 0.0, "value": 0.0, "short": 0.0}
		for g in GOODS:
			m.goods[g] = {"make": 0.0, "use": 0.0, "price": 1.0}
		var n := 0
		for c in _lands[d]:
			m.prosper += c.prosper
			n += 1
			sell[c.id] = {}
			short[c.id] = 0.0
			need[c.id] = {}
			if c.occupier != "":
				continue  # 被敌人占着, 货进不了市场
			var production := _production(c)
			var out: Dictionary = production.made
			var own := 0.0
			for g in FOOD:
				own += float(out.get(g, 0.0))
			var eat: float = w.land.appetite(c) / FOOD_UNIT
			var spare := maxf(0.0, own - eat)
			short[c.id] = maxf(0.0, eat - own)
			m.short += short[c.id]
			for g in out:
				var v: float = float(out[g]) * (spare / own if GOODS[g].has("food") and own > 0.0 else 1.0)
				if v > 0.0:
					sell[c.id][g] = v
					m.goods[g].make += v
			need[c.id] = production.need
			for g in production.need:
				m.goods[g].use += production.need[g]
		m.prosper /= maxi(1, n)
		m.coin = has_coin(_lands[d][0])
		m.road = road_at(_lands[d][0])
		markets[d] = m
	_move_goods()
	# 保存调货后的供求。商号收发时只重算相关市场，重开面板不重复结算。
	for d in markets:
		for item in markets[d].goods.values():
			item.base_make = item.make
			item.base_use = item.use
		_settle(d)


func _settle(d: String, refresh := false) -> void:
	var m: Dictionary = markets[d]
	var ledger: Dictionary = freight.get(d,{})
	m.value = 0.0
	for key in m.goods:
		var item: Dictionary = m.goods[key]
		item.use = item.base_use
		item.make = item.base_make
		if ledger.has(key):
			var flow: Dictionary = ledger[key]
			item.make = maxf(0.0, item.make - flow.sent) + flow.incoming + flow.returned
	var food := 0.0
	for g in FOOD:
		food += m.goods[g].make
	var fill := clampf(food / m.short, 0.0, 1.0) if m.short > 0.0 else 1.0
	for g in FOOD:
		if food > 0.0:
			m.goods[g].use += m.short * m.goods[g].make / food
	m.fill = fill
	for g in GOODS:
		var item: Dictionary = m.goods[g]
		item.price = rate(item.make, item.use)
		m.value += (item.make + item.use) * GOODS[g].price * item.price * SCALE
	for c in _lands[d]:
		var t := {"sales": 0.0, "toll": 0.0, "food": short[c.id] * FOOD_UNIT * m.fill, "supplied": 1.0, "road": m.road}
		var coin := 1.0 if m.coin else NO_COIN
		if c.coastal and w.cultures.has_tradition(c.folk, "merchants"):
			coin *= 1.2  # 传统「海商」
		var offered: Dictionary = sell[c.id]
		var goods: Dictionary = m.goods
		for g in offered:
			t.sales += float(offered[g]) * GOODS[g].price * goods[g].price
		t.sales *= SCALE * (1.0 + m.prosper * MARKET_PROSPER) * coin * (1.0 - (int(tolls[c.duchy]) * 0.01 if hub(c.duchy).lord != c.lord else 0.0))
		var want := 0.0
		var got := 0.0
		var required: Dictionary = need[c.id]
		for g in required:
			var worth: float = float(required[g]) * GOODS[g].price
			var item: Dictionary = goods[g]
			want += worth
			got += worth * clampf(item.make / maxf(0.01, item.use), 0.0, 1.0)
		if want > 0.0:
			t.supplied = got / want
		c.trade = t
	if hub(d).occupier == "":
		hub(d).trade.toll = m.value * int(tolls[d]) * 0.01
	if refresh:
		for c in _lands[d]:
			w.land.refresh(c)


func clear_freight() -> void:
	var affected := freight.keys()
	freight.clear()
	for d in affected:
		_settle(d,true)


## 连起来的市场: 这边多的补那边缺的 (照三代); 顺路走, 路就有人用
func _move_goods() -> void:
	for l in links:
		l.moved = 0.0
		for pair in [[l.a, l.b], [l.b, l.a]]:
			var from: Dictionary = markets[pair[0]]
			var to: Dictionary = markets[pair[1]]
			var food := 0.0
			var hungry: float = to.short
			for g in FOOD:
				food += maxf(0.0, from.goods[g].make - from.goods[g].use)
				hungry -= to.goods[g].make
			var bring := clampf(food - from.short, 0.0, maxf(0.0, hungry))
			for g in GOODS:
				var extra: float = maxf(0.0, from.goods[g].make - from.goods[g].use)
				var n := 0.0
				if GOODS[g].has("food"):
					n = bring * extra / food if food > 0.0 else 0.0
				else:
					n = minf(extra, maxf(0.0, to.goods[g].use - to.goods[g].make))
				if n > 0.01:
					from.goods[g].use += n
					to.goods[g].make += n
					l.moved += n


## 从本月可用量中提货。退货放回原地，到货在目的地分配。
func cargo(d: String, key: String, field: String, qty: int) -> void:
	if not freight.has(d):
		freight[d] = {}
	if not freight[d].has(key):
		freight[d][key] = {"sent":0,"incoming":0,"returned":0}
	freight[d][key][field] += qty
	_settle(d,true)


func supply(d: String, key: String) -> int:
	var item: Dictionary = markets[d].goods[key]
	# 到货留给本地买主，原地退回的部分可再次发运。
	var incoming := int(freight.get(d,{}).get(key,{}).get("incoming",0))
	return maxi(0, floori(item.make - item.use - incoming + 0.00001))


func orders(d: String, key: String) -> Dictionary:
	var item: Dictionary = markets[d].goods[key]
	var flow: Dictionary = freight.get(d,{}).get(key,{})
	var incoming := int(flow.get("incoming",0))
	# 除建筑原料缺口外，市集按规模收购少量异地货。送来一份只冲抵一次。
	var local := maxi(0, ceili(item.use - item.make - int(flow.get("sent",0)) + incoming - 0.00001))
	var retail := clampi(2 + int(_lands[d].size()/3),2,5)
	return {"local":local, "retail":retail, "arrived":incoming, "remaining":maxi(0,local+retail-incoming)}


# ---- 调货 ----

func max_links(p: Person) -> int:
	return 1 + w.rank_bonus(p) if p.realm != "" else 0


func links_of(p: Person) -> Array:
	return links.filter(func(l: Dictionary) -> bool: return p.realm != "" and l.realm == p.realm)


## 他国家里有市场的公国 (市场那块地在他国家里)
func markets_of(p: Person) -> Array:
	var realm := w.realm_of_person(p)
	return w.duchies.keys().filter(func(d: String) -> bool: return hubs[d] != "" and hub(d).holder == realm)


func link_problem(p: Person, a: String, b: String) -> String:
	if p.realm == "":
		return "只有独立的国王能连"
	if a == b:
		return "同一个市场"
	for d in [a, b]:
		if hub(d).holder != p.realm:
			return "%s的市场不在你国家里" % w.duchies[d].name
	if links.any(func(l: Dictionary) -> bool: return l.realm == p.realm and key(l.a, l.b) == key(a, b)):
		return "已经连着了"
	if links_of(p).size() >= max_links(p):
		return "最多连 %d 条" % max_links(p)
	return ""


func link(p: Person, a: String, b: String) -> Dictionary:
	var why := link_problem(p, a, b)
	if why != "":
		return {"ok": false, "text": why}
	links.append({"realm": p.realm, "a": a, "b": b, "moved": 0.0})
	recount()
	return {"ok": true, "text": "%s和%s的市场连起来了, 每月调 %d 份货" % [w.duchies[a].name, w.duchies[b].name, int(links[-1].moved)]}


func cut(l: Dictionary) -> Dictionary:
	links.erase(l)
	recount()
	return {"ok": true, "text": "不调货了"}


func toll_problem(p: Person, d: String) -> String:
	return "" if hub(d).lord == p.id else "市场不是你的"


func set_toll(p: Person, d: String, v: int) -> Dictionary:
	var why := toll_problem(p, d)
	if why != "":
		return {"ok": false, "text": why}
	tolls[d] = clampi(v, 0, TOLL_MAX)
	recount()
	return {"ok": true, "text": "市场税 %d%%" % tolls[d]}


## 重算一遍, 每块地出的钱跟着变
func recount() -> void:
	compute()
	for c in w.counties:
		w.land.refresh(c)


## 从一个公国到另一个走哪几段路 (没有陆路就是空的)
func path(a: String, b: String) -> Array:
	var from := {a: ""}
	var open := [a]
	while not open.is_empty():
		var d: String = open.pop_front()
		if d == b:
			var out := []
			while from[d] != "":
				out.push_front(key(d, from[d]))
				d = from[d]
			return out
		for o in _adj[d]:
			if not from.has(o):
				from[o] = d
				open.append(o)
	return []


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	if Land.flat:
		return
	for l in links.duplicate():
		if not w.realms.has(l.realm) or hub(l.a).holder != l.realm or hub(l.b).holder != l.realm or links_of(w.ruler(l.realm)).find(l) >= max_links(w.ruler(l.realm)):
			links.erase(l)
			if w.realms.has(l.realm) and w.ruler(l.realm).id == w.player:
				events.append({"type": "link_lost", "a": l.a, "b": l.b, "day": day})
	for d in (w.duchies if int(GameDate.from_day(day)[1]) == 1 else {}):  # 每年一月看: 有聚落明显长得更大, 市场就搬过去
		var best := _biggest(d)
		if best != hubs[d] and _size(w.by_id[best]) > _size(hub(d)) + 50.0:
			hubs[d] = best
	_ai()
	compute()
	_wear(day, events)


## 有货走的路, 走够了月数升一级
func _wear(day: int, events: Array) -> void:
	var better := false
	var routes := {}
	for l in links:
		if l.moved <= 0.0:
			continue
		# 同长的路径从两端找可能不同，键保留方向。
		var route: String = l.a + "|" + l.b
		routes[route] = _routes[route] if _routes.has(route) else path(l.a, l.b)
		for k in routes[route]:
			if not roads.has(k):
				roads[k] = {"lv": 0, "months": 0.0}
			var r: Dictionary = roads[k]
			if int(r.lv) >= ROAD_MAX:
				continue
			r.months += 2.0 if l.moved >= ROAD_BUSY else 1.0
			if r.months >= ROAD_MONTHS[int(r.lv)]:
				r.lv = int(r.lv) + 1
				r.months = 0.0
				better = true
				var ds: PackedStringArray = k.split("|")
				events.append({"type": "road", "realm": l.realm, "text": "%s到%s的路修好了 (%d 级)" % [w.duchies[ds[0]].name, w.duchies[ds[1]].name, r.lv], "day": day})
	_routes = routes
	if better:
		w.warfare.rebuild_graph()


## 电脑的国王: 每年看一次, 连调得最多的两个市场
func _ai() -> void:
	if int(GameDate.from_day(w.today)[1]) != 1:
		return
	for rid in w.realm_order:
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		if k.id == w.player or links_of(k).size() >= max_links(k):
			continue
		var mine := markets_of(k)
		var best := []
		var most := 0.5
		for i in mine.size():
			for j in range(i + 1, mine.size()):
				if link_problem(k, mine[i], mine[j]) != "":
					continue
				var n := _would_move(mine[i], mine[j])
				if n > most:
					most = n
					best = [mine[i], mine[j]]
		if not best.is_empty():
			links.append({"realm": rid, "a": best[0], "b": best[1], "moved": 0.0})


## 要是连起来, 大约能调几份
func _would_move(a: String, b: String) -> float:
	var n := 0.0
	for pair in [[a, b], [b, a]]:
		for g in GOODS:
			var f: Dictionary = markets[pair[0]].goods[g]
			var t: Dictionary = markets[pair[1]].goods[g]
			n += minf(maxf(0.0, f.make - f.use), maxf(0.0, t.use - t.make))
	return n


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"hubs": hubs, "tolls": tolls, "links": links, "roads": roads, "freight":freight}


func from_save(d: Dictionary) -> void:
	if not d.has("hubs"):
		# 读旧档时可能已经增加了离岸聚落，要把这些市场也算进去。
		compute()
		return
	freight = d.get("freight", {})
	hubs = d.hubs
	links = d.links
	for k in d.tolls:
		tolls[k] = int(d.tolls[k])
	roads = {}
	for k in d.roads:
		roads[k] = {"lv": int(d.roads[k].lv), "months": float(d.roads[k].months)}
	# 市场的数重算一遍给窗口看; 每块地上个月的结果用存着的
	var keep := w.counties.map(func(c: Dictionary) -> Dictionary: return c.trade)
	var moved := links.map(func(l: Dictionary) -> float: return float(l.moved))
	compute()
	for i in w.counties.size():
		w.counties[i].trade = keep[i]
	for i in links.size():
		links[i].moved = moved[i]
	w.warfare.rebuild_graph()
