extends RefCounted
## 一笔订单只锁一次货款和买家。出发扣产地的货，到达才增加销地的供应。
const JOBS := {"bargain":"争取订单","train":"传授行艺","haul":"督运货物"}
const MASTERY := 20
var w: World


func _init(world: World) -> void:
	w = world


func steward(p: Person) -> Person:
	var f := w.merchants.shop(p)
	var a: Person = w.living.get(f.get("manager",""))
	return a if eligible(p,a) else p


func eligible(p: Person, a: Person) -> bool:
	return a != null and a.alive and a.house == p.house and a.adult(w.today) and not a.clergy and a.prisoner_of == "" and a.hostage_of == ""


func appoint(p: Person, id: String, job: String) -> Dictionary:
	var f := w.merchants.shop(p)
	var a: Person = w.living.get(id)
	if f.is_empty() or not JOBS.has(job) or not eligible(p,a) or p.prisoner_of != "":
		return Regencies.result(false,"须由自由的成年家人任职")
	f.manager = id
	f.job = job
	return Regencies.result(true,"%s负责%s，在途订单照旧" % [a.name,JOBS[job]])


func bonus(p: Person, job: String) -> int:
	var a := steward(p)
	if not eligible(p,a):
		return 0
	match job:
		"bargain":
			return 3 + int((a.skill("intrigue",w.today) + a.skill("diplomacy",w.today))/4.0)
		"train":
			return 1 + int(a.skill("learning",w.today)/12.0)
		"haul":
			return 1 + int(a.skill("stewardship",w.today)/14.0)
	return 0


func capacity(p: Person) -> int:
	var f := w.merchants.shop(p)
	return 2*int(f.lv) + (bonus(p,"haul") if f.job=="haul" else 0)


func strength(p: Person, at: String, key: String, days := -1) -> int:
	var f := w.merchants.shop(p)
	var weighted := 10 + p.skill("stewardship",w.today) + int(f.standing/5.0) + int(f.expertise.get(key,0))
	if f.posts.has(at):
		weighted += 10
	if f.job == "bargain":
		weighted += bonus(p,"bargain")
	if days<0:
		var path := w.warfare.days_between(f.home,at)
		days = maxi(7,ceili(path)) if is_finite(path) else 0
	weighted = maxi(1,weighted+int(w.merchants.civic.trade_effect(f.home,at,days).power))
	if int(f.get("hampered",0)) > w.today:
		weighted = maxi(1, weighted/2)
	if int(f.get("edge",0)) > w.today:
		weighted += 10
	return weighted


## 先按权重算整数份，余数较大的优先。不吃满本身份额的商号把余量让出来。
static func split(pool: int, bids: Array) -> Dictionary:
	var result := {}
	var active := []
	for b in bids:
		result[b.id] = 0
		if b.limit > 0 and b.score > 0:
			active.append(b)
	while pool > 0 and not active.is_empty():
		var weight := 0
		for b in active:
			weight += int(b.score)
		var remainder := []
		var before := pool
		for b in active:
			var raw: float = float(before) * b.score / weight
			var lots := mini(int(b.limit)-int(result[b.id]),floori(raw))
			pool -= lots
			result[b.id] += lots
			if result[b.id] < b.limit:
				remainder.append({"b":b, "frac":raw-floorf(raw)})
		remainder.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			return a.b.id < b.b.id if a.frac == b.frac else a.frac > b.frac)
		active = []
		for entry in remainder:
			if pool <= 0:
				break
			var b: Dictionary = entry.b
			result[b.id] += 1
			pool -= 1
			if result[b.id] < b.limit:
				active.append(b)
	return result


func reserved(d: String, key: String) -> int:
	var total := 0
	for item in w.merchants.s.shipments:
		if item.key == key and w.by_id[item.at].duchy == d:
			total += int(item.lots)
	return total


func busy(house: String, at: String) -> bool:
	for item in w.merchants.s.shipments:
		if item.house == house and w.by_id[item.at].duchy == w.by_id[at].duchy:
			return true
	return false


func title(house: String) -> String:
	return w.house_name(house).trim_suffix("家族") + "商号"


func _barred(house: String, d: String, key: String) -> String:
	var charter: Dictionary = w.merchants.s.rights.get(d,{}).get(key,{})
	if charter.is_empty() or charter.house == house:
		return ""
	return title(charter.house) + "专营"


func _cost(p: Person, at: String, key: String, days: int) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var dock: bool = g.s.cities[f.home].works.has("pier")
	var post: bool = f.posts.has(at)
	var effect := g.civic.trade_effect(f.home,at,days)
	var freight := maxi(1,1+int(days/45.0)-int(post)-int(dock)-int(effect.freight))
	var buy := g.price(w.by_id[f.home],key)
	var sell := g.price(w.by_id[at],key)
	var affordable := maxi(0,floori((p.gold-freight)/buy))
	var limit := mini(capacity(p)+int(effect.capacity),affordable)
	return {"effect":effect,"freight":freight,"buy":buy,"sell":sell,"limit":limit,"post":post}


func _entry(p: Person, at: String, key: String, limit: int, days: int) -> Dictionary:
	return {"id":p.house,"score":strength(p,at,key,days),"limit":limit}


## 只为已指定这条商路、付得起货款且有空闲商队的同行保留份额。
func _share(p: Person, at: String, key: String, stock: int, want: int, limit: int, length: int) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var origin: String = w.by_id[f.home].duchy
	var dest: String = w.by_id[at].duchy
	var own := _entry(p,at,key,mini(limit,mini(stock,want)),length)
	var sellers := [own]
	var buyers := [own]
	for house in g.s.companies:
		var other: Dictionary = g.s.companies[house]
		var route: Dictionary = other.route
		if house == p.house or route.get("key","") != key or other.active >= other.lv:
			continue
		var q: Person = w.living.get(other.master)
		if q == null or q.prisoner_of != "" or (other.robot and not q.adult(w.today)) or not w.by_id.has(route.at) or busy(house,route.at):
			continue
		var a: Dictionary = w.by_id[other.home]
		var b: Dictionary = w.by_id[route.at]
		if a.duchy != origin and b.duchy != dest:
			continue
		if a.occupier != "" or b.occupier != "" or _barred(house,a.duchy,key)!="" or _barred(house,b.duchy,key)!="":
			continue
		var days := w.warfare.days_between(a.id,b.id)
		if not is_finite(days):
			continue
		var can: int = _cost(q,b.id,key,maxi(7,ceili(days))).limit
		can = mini(can,w.trade.supply(a.duchy,key))
		can = mini(can,int(w.trade.orders(b.duchy,key).remaining)-reserved(b.duchy,key))
		if can <= 0:
			continue
		var bid := _entry(q,b.id,key,can,maxi(7,ceili(days)))
		if a.duchy == origin:
			sellers.append(bid)
		if b.duchy == dest:
			buyers.append(bid)
	var supply := split(stock,sellers)
	var orders := split(want,buyers)
	var at_origin: bool = int(supply[p.house]) < int(orders[p.house]) or (int(supply[p.house]) == int(orders[p.house]) and sellers.size() > buyers.size())
	return {"lots":mini(supply[p.house],orders[p.house]), "score":own.score, "side":"货源" if at_origin else "买家",
			"bids":sellers if at_origin else buyers, "split":supply if at_origin else orders}


func quote(p: Person, at: String, key: String, length := -1.0) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	if f.is_empty() or not w.by_id.has(at) or not Trade.GOODS.has(key):
		return {}
	var a: Dictionary = w.by_id[f.home]
	var b: Dictionary = w.by_id[at]
	if a.duchy == b.duchy or a.occupier != "" or b.occupier != "":
		return {}
	if length < 0:
		length = w.warfare.days_between(a.id,b.id)
	if not is_finite(length):
		return {}
	var days := maxi(7,ceili(length))
	var stock := w.trade.supply(a.duchy,key)
	var orders := w.trade.orders(b.duchy,key)
	var travelling := reserved(b.duchy,key)
	var want := maxi(0,int(orders.remaining)-travelling)
	var price := _cost(p,at,key,days)
	var why := _barred(p.house,a.duchy,key)
	if why == "":
		why = _barred(p.house,b.duchy,key)
	if why == "":
		if stock < 1:
			why = "产地余货不足"
		elif want < 1:
			why = "本月订单已满"
		elif price.limit < 1:
			why = "货款不足"
	var share := _share(p,at,key,stock,want,price.limit,days) if why == "" else {}
	var lots := int(share.get("lots",0))
	if why == "" and lots < 1:
		why = "同行已分完份额"
	var allied := g.pacts.earning(f.home,at)
	var training := 1 + int(price.effect.xp) + (bonus(p,"train") if f.job=="train" else 0)
	var experience := int(f.expertise.get(key,0))
	var cost := ceili(price.buy * lots) + int(price.freight) if lots > 0 else 0
	var sales := floori(price.sell * lots) + 2 + mini(4,int(f.trade/3.0)) + int(price.post)*2 + int(experience/4.0) + allied + int(price.effect.sales) if lots > 0 else 0
	return {"from":a.id,"at":at,"key":key,"days":days,"house":p.house,"due":w.today+days,"lots":lots,
		"cost":cost,"sales":sales,"profit":sales-cost,"freight":price.freight,"why":why,"stock":stock,
		"allied":allied,"orders":orders,"want":want,"reserved":travelling,"share":share,"xp":training,"manager":steward(p).id}


func offers(p: Person) -> Array:
	var f := w.merchants.shop(p)
	var rows := []
	if f.is_empty():
		return rows
	var available := []
	var origin: String = w.by_id[f.home].duchy
	for key in Trade.GOODS:
		if w.trade.supply(origin,key) > 0:
			available.append(key)
	for d in w.trade.hubs:
		var at: String = w.trade.hubs[d]
		if at == "" or d == origin or not w.by_id.has(at):
			continue
		var days := w.warfare.days_between(f.home,at)
		if not is_finite(days):
			continue
		var best := {}
		for key in available:
			var x := quote(p,at,key,days)
			if x.is_empty() or x.why != "":
				continue
			if best.is_empty() or x.profit > best.profit or (x.profit == best.profit and x.cost < best.cost):
				best = x
		if not best.is_empty():
			rows.append(best)
	rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.profit)/a.days > float(b.profit)/b.days)
	return rows
