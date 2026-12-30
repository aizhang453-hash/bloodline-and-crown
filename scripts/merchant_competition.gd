extends RefCounted
## 每座开业城市有自己的同行，人物照常老去、过世。商号的长期权利记在家族名下。
const YEAR := GameDate.YEAR_DAYS
const ACTIONS := {"divert":["截走订单",60,5],"learn":["打探行艺",90,6],"combine":["争取合伙人",120,10]}
var w: World


func _init(world: World) -> void:
	w = world


func populate(at: String) -> void:
	var g := w.merchants
	var d: Dictionary = g.s.cities[at]
	var c: Dictionary = w.by_id[at]
	if int(d.get("admit",0)) > w.today:
		return
	while d.rivals.size() < 2:
		var n: int = d.rivals.size()
		var p := w.make_noble(c.folk,false,42+n*3,w.today,c.rite)
		p.homeland = w.kingdom_of(c).id
		p.gold = 44 + n*6
		p.prestige = 35
		p.note = c.name+"的商人，经营家族商号。"
		for house in g.s.companies:
			if w.house_name(house) == w.house_name(p.house):
				w.houses[p.house].name = p.name + ("商行家族" if n==0 else "行栈家族")
		w._register(p)
		w.dynasties._entry(w.dynasties.dyn_of(p.house))
		var child := w.make_noble(c.folk,n==1,20+n,w.today,c.rite)
		w.houses.erase(child.house)
		child.house = p.house
		child.father = p.id
		if child.name==p.name:
			var names := RandomNumberGenerator.new()
			names.seed = w.name_seed + w.today + n
			for attempt in 8:
				child.name = w.random_name(names,c.folk,child.female)
				if child.name!=p.name:
					break
		child.homeland = p.homeland
		child.note = "跟随父亲在"+c.name+"学做买卖。"
		w._register(child)
		var f := g._base(p.id,at,true)
		f.manager = child.id
		f.job = "train" if n==0 else "bargain"
		g.s.companies[p.house] = f
		d.rivals.append(p.house)
		_choose(p,f)


func _choose(p: Person, f: Dictionary) -> void:
	# 初次选择兼顾路程与收益。已有盈利商路时不为小幅价差反复换路。
	var g := w.merchants
	var offers := g.offers(p)
	f.route = {}
	for x in offers:
		if x.profit > 0 and not g.exchange.busy(p.house,x.at):
			f.route = {"at":x.at,"key":x.key}
			return


func rivals(p: Person) -> Array:
	var g := w.merchants
	var f := g.shop(p)
	if f.is_empty():
		return []
	var list := []
	for house in g.s.cities[f.home].rivals:
		if house != p.house and g.s.companies.has(house):
			list.append(house)
	return list


func close(house: String) -> void:
	var g := w.merchants
	var f: Dictionary = g.s.companies.get(house,{})
	if f.is_empty():
		return
	var city: Dictionary = g.s.cities[f.home]
	g.civic.vacate(city,house)
	city.rivals.erase(house)
	city.admit = w.today + YEAR
	if city.founder == house:
		city.founder = ""
	g.s.companies.erase(house)
	for market in g.s.rights.values():
		for key in market.keys():
			if market[key].house == house:
				market.erase(key)
	g.s.plans.erase(house)
	for buyer in g.s.plans.keys():
		if g.s.plans[buyer].target == house:
			g.s.plans.erase(buyer)


func _ai(p: Person, f: Dictionary, events: Array) -> void:
	var g := w.merchants
	if not p.adult(w.today) or p.prisoner_of != "" or f.active >= f.lv:
		return
	var route: Dictionary = f.route
	var x: Dictionary = {} if route.is_empty() else g.offer(p,route.at,route.key)
	if x.is_empty() or x.why != "" or x.profit <= 0 or g.exchange.busy(p.house,route.at):
		_choose(p,f)
		route = f.route
	if route.is_empty():
		return
	if f.trade >= 3 and not f.posts.has(route.at) and p.gold >= 46:
		g.expand(p,route.at)
	elif int(f.trade) >= int(f.lv)*6 and f.lv<3 and p.gold>=62:
		g.expand(p,f.home)
	if f.trade>=8 and p.gold>=65 and w.today - int(f.opened) > YEAR and not f.get("applied",false):
		var d: String = w.by_id[route.at].duchy
		var owner := w.trade.owner_of(d)
		if owner != null and owner.id != w.player and right(p,d,route.key).why == "":
			f.applied = charter(p,d,route.key).ok
			if f.applied:
				_news(f.home,g.exchange.title(p.house)+"获得了"+w.trade.hub(d).name+"的"+Trade.GOODS[route.key].name+"专营权",events)
	g.ship(p,route.at,route.key)


func _news(home: String, line: String, events: Array) -> void:
	var g := w.merchants
	var f := g.shop(w.me())
	if not f.is_empty() and f.home == home:
		g.record(f,line,events)


func open_month(events: Array) -> void:
	var g := w.merchants
	if not w.trade.freight.is_empty():
		w.trade.clear_freight()
	for at in g.s.cities:
		if g.s.cities[at].founder != "":
			populate(at)
	for house in g.s.companies.keys():
		var f: Dictionary = g.s.companies[house]
		if not f.robot or f.master == w.player:
			continue
		var p: Person = w.living.get(f.master)
		if p != null:
			_ai(p, f, events)


func _hub_points(f: Dictionary, d: String) -> int:
	for at in f.posts:
		if w.by_id[at].duchy == d:
			return 12
	return 0


## 许可只覆盖一处市场的一种货。普通专营不能先于本地居民或境内调拨提货。
func right(p: Person, d: String, key: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var old: Dictionary = g.s.rights.get(d,{}).get(key,{})
	var owner := w.trade.owner_of(d)
	var own: bool = old.get("house","")==p.house
	var petition: bool = not old.is_empty() and not own
	var score := 0
	var cost := 0 if own else (10 if petition else 12)
	var goal := 44 if petition else 38
	var why := ""
	if f.is_empty() or not p.alive or p.prisoner_of!="" or not p.adult(w.today) or owner == null:
		why = "须由自由的成年东家出面"
	else:
		var opinion := clampi(int(owner.opinion_of(p).total/3.0),-15,15) if owner!=p else 30
		score = 16 + p.skill("diplomacy",w.today) + int(f.standing) + 4*int(f.expertise.get(key,0)) + _hub_points(f,d) + opinion
		if not own:
			if w.trade.hub(d).occupier!="":
				why = "市场遭占领"
			elif petition and w.today < int(old.since)+2*YEAR and owner != p:
				why = GameDate.text(int(old.since)+2*YEAR)+"起可申诉"
			elif not petition and int(f.calls.get(d,{}).get(key,0))<1:
				why = "须在此交割过这种货"
			elif score < goal:
				why = "支持不足"
			elif p.gold < cost:
				why = "金币不足"
	return {"why":why,"cost":cost,"score":score,"goal":goal,"own":own,"petition":petition,
		"house":old.get("house",""),"name":"放弃专营" if own else ("申请解禁" if petition else "申请专营")}


func charter(p: Person, d: String, key: String, expected := "*") -> Dictionary:
	var g := w.merchants
	if not w.trade.markets.has(d) or not Trade.GOODS.has(key):
		return Regencies.result(false,"市场或商品已变")
	var deal := right(p,d,key)
	if expected != "*" and expected != deal.house:
		return Regencies.result(false,"专营权已变，请重新核对")
	if deal.why != "":
		return Regencies.result(false,deal.why)
	var owner := w.trade.owner_of(d)
	p.gold -= int(deal.cost)
	if not g.s.rights.has(d):
		g.s.rights[d] = {}
	var result := ""
	if deal.own or deal.petition:
		g.s.rights[d].erase(key)
		result = "恢复自由交易"
	else:
		g.s.rights[d][key] = {"house":p.house,"since":w.today,"granted":owner.id}
		result = "由本家专营"
	var line: String = w.trade.hub(d).name+"的"+Trade.GOODS[key].name+result
	g.record(g.shop(p),line,[])
	return Regencies.result(true,line)


func rescind(p: Person, d: String, key: String, house: String) -> Dictionary:
	var g := w.merchants
	if not w.trade.markets.has(d) or w.trade.owner_of(d)!=p or not p.alive or p.prisoner_of!="" or p.prestige < 30:
		return Regencies.result(false,"市场主人须有 30 威望")
	if g.s.rights.get(d,{}).get(key,{}).get("house","")!=house:
		return Regencies.result(false,"专营权已变")
	p.prestige -= 30
	g.s.rights[d].erase(key)
	var f: Dictionary = g.s.companies[house]
	var q: Person = w.living.get(f.master)
	if q != null and q != p:
		q.remember(p.id,"撤销专营",-20,w.today+3*YEAR,true)
	g.record(f,w.trade.hub(d).name+"的"+Trade.GOODS[key].name+"专营权被收回",[])
	return Regencies.result(true,"已收回专营权")

func rival(p: Person, house: String) -> Person:
	var g := w.merchants
	var f := g.shop(p)
	var t: Dictionary = g.s.companies.get(house,{})
	if f.is_empty() or t.is_empty() or t.home != f.home or house == p.house:
		return null
	if not f.robot and not house in rivals(p):
		return null
	return w.living.get(t.master)


func _guard(p: Person) -> int:
	var g := w.merchants
	return 8 + p.skill("intrigue",w.today) + int(g.exchange.steward(p).skill("stewardship",w.today)/2.0) + (18 if g.shop(p).get("watch",0)>w.today else 0)


func plan_quote(p: Person, house: String, kind: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var q := rival(p,house)
	if q==null or not ACTIONS.has(kind):
		return {}
	var t := g.shop(q)
	var key := ""
	var gap := 0
	if kind=="learn":
		for k in t.expertise:
			var diff := int(t.expertise[k])-int(f.expertise.get(k,0))
			if diff>gap:
				key = k
				gap = diff
	var fee: int = ACTIONS[kind][2]
	var power := 11 + int(f.standing/4.0) + p.skill("diplomacy" if kind=="combine" else "intrigue",w.today) + int(g.exchange.steward(p).skill("intrigue",w.today)/2.0)
	var why := ""
	if not p.alive or not p.adult(w.today) or p.prisoner_of!="":
		why = "须由自由的成年东家出面"
	elif g.s.plans.has(p.house):
		why = "已有谋划在进行"
	elif f.cooldown > w.today:
		why = GameDate.text(int(f.cooldown))+"后再行动"
	elif kind=="learn" and key=="":
		why = "对方没有领先的行艺"
	elif p.gold < fee:
		why = "金币不足"
	return {"why":why,"key":key,"fee":fee,"power":power,"guard":_guard(q),"target":house,"kind":kind,"due":w.today+int(ACTIONS[kind][1])}


func plot(p: Person, house: String, kind: String) -> Dictionary:
	var g := w.merchants
	var x := plan_quote(p,house,kind)
	if x.is_empty() or x.why!="":
		return Regencies.result(false,x.get("why","同行已离开"))
	p.gold -= int(x.fee)
	g.s.plans[p.house] = x
	g.record(g.shop(p),"向"+g.exchange.title(house)+"发起谋划，"+ACTIONS[kind][0],[])
	return Regencies.result(true,"已安排人手，"+GameDate.text(x.due)+"后月初见分晓")


func watch(p: Person) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	if f.is_empty() or p.gold<3 or f.get("watch",0)>w.today or not p.alive or p.prisoner_of!="":
		return Regencies.result(false,"须有 3 金币且尚未设防")
	f.watch = w.today + 120
	p.gold -= 3
	return Regencies.result(true,"已派人查账，120 天内防备增加 18")


func resolve(events: Array) -> void:
	var g := w.merchants
	for house in g.s.plans.keys():
		var x: Dictionary = g.s.plans[house]
		if w.today<x.due:
			continue
		g.s.plans.erase(house)
		var f: Dictionary = g.s.companies.get(house,{})
		var p: Person = w.living.get(f.get("master",""))
		if p==null:
			continue
		var q := rival(p,x.target)
		if q==null:
			g.record(f,"同行已离开，谋划终止",events)
			continue
		f.cooldown = w.today+90
		var t := g.shop(q)
		var success: bool = x.power>=_guard(q)
		var result := "未能得手"
		if success:
			match x.kind:
				"divert":
					f.edge = w.today+YEAR
					t.hampered = w.today+YEAR
					result = "得手，一年内本家争单加 10，对手减半"
				"learn":
					var old := int(f.expertise.get(x.key,0))
					var gain := clampi(int(t.expertise.get(x.key,0))-old,0,4)
					f.expertise[x.key] = old+gain
					result = "学到%s行艺 %d 点"%[Trade.GOODS[x.key].name,gain]
				"combine":
					f.partner = q.house
					f.until = w.today+YEAR
					result = "谈妥，一年内商号作价打七五折"
		var action: String = ACTIONS[x.kind][0]
		g.record(f,"对"+g.exchange.title(q.house)+action+result,events)
		g.record(t,g.exchange.title(house)+"前来"+action+("，已得手" if success else "，被识破"),events)
		if x.kind=="combine":
			continue
		q.remember(p.id,"扰乱生意",-12,w.today+2*YEAR,true)
		if t.robot and not f.robot and plot(q,house,"divert").ok:
			g.record(f,"同行正打算截走订单，可在同行页派人查账",events)


func merge_quote(p: Person, house: String) -> Dictionary:
	var g := w.merchants
	var q := rival(p,house)
	if q==null:
		return {}
	var f := g.shop(p)
	var t := g.shop(q)
	var licenses := 0
	for market in g.s.rights.values():
		for permit in market.values():
			if permit.house == house:
				licenses += 1
	var discounted: bool = f.get("partner","")==house and f.get("until",0)>w.today
	var receivables := 0
	for item in g.s.shipments:
		if item.house==house:
			receivables += int(item.sales)
	var cost: int = 20+int(t.lv)*12+10*t.posts.size()+12*licenses+mini(32,int(t.trade))
	if discounted:
		cost = ceili(cost*0.75)
	# 在途货款另按原约的全价转让，避免廉价收购吃掉已装船的收益。
	cost += receivables
	var why := ""
	if f.robot or not t.robot or not p.alive or not p.adult(w.today) or not q.adult(w.today) or p.prisoner_of!="" or q.prisoner_of!="":
		why = "双方东家须成年且自由"
	elif f.trade<3:
		why = "须先完成三笔买卖"
	elif not discounted and int(f.standing)+p.skill("diplomacy",w.today) < 18+int(t.standing/2.0):
		why = "需商誉或争取合伙人"
	elif p.gold < cost:
		why = "金币不足"
	return {"why":why,"cost":cost,"discounted":discounted,"rights":licenses,"receivables":receivables,"master":q.id}


func merge(p: Person, house: String, expected := {}) -> Dictionary:
	var g := w.merchants
	var x := merge_quote(p,house)
	if x.is_empty() or x.why!="":
		return Regencies.result(false,x.get("why","对手已离开"))
	if not expected.is_empty() and (expected.cost!=x.cost or expected.master!=x.master):
		return Regencies.result(false,"条件已变，请重新商谈")
	var q: Person = w.living[x.master]
	var f := g.shop(p)
	var t := g.shop(q)
	p.gold -= int(x.cost)
	q.gold += int(x.cost)
	f.lv = maxi(f.lv,t.lv)
	f.posts.merge(t.posts)
	for key in t.expertise:
		f.expertise[key] = maxi(t.expertise[key],f.expertise.get(key,0))
	for d in t.calls:
		if not f.calls.has(d):
			f.calls[d] = {}
		for key in t.calls[d]:
			f.calls[d][key] = int(f.calls[d].get(key,0))+int(t.calls[d][key])
	for item in g.s.shipments:
		if item.house == house:
			item.house = p.house
			item.basis = item.sales
			f.active += 1
	for market in g.s.rights.values():
		for permit in market.values():
			if permit.house == house:
				permit.house = p.house
	close(house)
	var line := "付 %d 金币兼并%s"%[x.cost,g.exchange.title(house)]
	if int(x.rights)>0:
		line += "，获 %d 份专营"%x.rights
	if int(t.active)>0:
		line += "，接手 %d 队货物"%t.active
	g.record(f,line,[])
	return Regencies.result(true,line)
