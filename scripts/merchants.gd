class_name MerchantHouses
extends RefCounted
var w:World
## 商号归家族，商船与市议会各自记账。成交通知按交割日发一次。
const YEAR:=GameDate.YEAR_DAYS
const WORKS:={"pier":["疏通码头","每趟运费减 1 金币"],"hall":["市集会馆","当地繁荣 +5，民心 +10"],"granary":["公共粮仓","本市场各郡民心 +15"]}
const Exchange := preload("res://scripts/merchant_exchange.gd")
const Competition := preload("res://scripts/merchant_competition.gd")
const Civic := preload("res://scripts/civic_council.gd")
const Pacts := preload("res://scripts/trade_league.gd")
const Grants := preload("res://scripts/merchant_grants.gd")
var civic: Civic
var pacts: Pacts
var grants: Grants
var exchange: Exchange
var competition: Competition
var s:={"companies":{},"cities":{},"shipments":[],"rights":{},"plans":{},"leagues":{}}


func _init(world:World) -> void:
	w=world
	exchange = Exchange.new(w)
	competition = Competition.new(w)
	civic = Civic.new(w)
	pacts = Pacts.new(w)
	grants = Grants.new(w)


func shop(p:Person) -> Dictionary:
	if p==null:
		return {}
	var f:Dictionary=s.companies.get(p.house,{})
	return f if f.get("master","")==p.id else {}


func start(at:String) -> Person:
	if not w.by_id.has(at) or w.player!="":
		return null
	var c:Dictionary=w.by_id[at]
	var p:=w.make_noble(c.folk,false,26,w.today,c.rite)
	p.gold=40
	p.prestige=45
	p.homeland=w.kingdom_of(c).id
	w._register(p)
	w.dynasties._entry(w.dynasties.dyn_of(p.house))
	var q:=w.make_noble(p.culture,false,20,w.today,p.rite)
	w.houses.erase(q.house)
	q.house=p.house
	q.homeland=p.homeland
	q.note="与"+p.name+"同族，共同创办了商号。"
	w._register(q)
	open_firm(p,at)
	return p


func establish(p:Person) -> Dictionary:
	var at:=w.activities.home(p)
	if not p.alive or not p.adult(w.today) or p.prisoner_of!="" or p.clergy or s.companies.has(p.house) or p.gold<15 or not w.by_id.has(at):
		return Regencies.result(false,"须成年，有落脚点且备 15 金币，一家一号")
	p.gold-=15
	open_firm(p,at)
	return Regencies.result(true,"商号已开张")


func _base(master: String, at: String, robot := false) -> Dictionary:
	return {"master":master,"home":at,"trade":0,"net":0,"lv":1,"posts":{},"log":[],"standing":0,"election":false,
		"active":0,"office":false,"robot":robot,"route":{},"manager":master,"job":"bargain","expertise":{},
		"calls":{},"opened":w.today,"cooldown":0,"edge":0,"hampered":0}


func open_firm(p:Person,at:String) -> void:
	s.companies[p.house] = _base(p.id,at)
	if not s.cities.has(at):
		s.cities[at]={"name":w.by_id[at].name+"商人共和国","chief":"港商会","term":w.today+3*YEAR,"coffers":20, "votes":0,"round":0,"founder":"","year":w.today+YEAR,"works":{},"rivals":[]}
	var city:Dictionary=s.cities[at]
	if city.founder=="":
		city.founder=p.house
	civic.prepare(city)
	competition.populate(at)
	if city.chief=="港商会" and not city.rivals.is_empty():
		city.chief=exchange.title(city.rivals[0])
		city.speaker=city.rivals[0]


func restore(data: Dictionary) -> void:
	s.merge(data,true)
	for house in s.companies:
		var f: Dictionary = s.companies[house]
		f.merge(_base(f.master,f.home))
		f.active = 0
	for item in s.shipments:
		if s.companies.has(item.house):
			s.companies[item.house].active += 1
	for city in s.cities.values():
		if not city.has("rivals"):
			city.rivals = []  # 旧档在下月迎来新同行，读档本身不生成人物
		civic.prepare(city)


func title(p:Person) -> String:
	var f:=shop(p)
	if f.is_empty():
		return ""
	return "商人共和国执政官" if f.office else "商号东家"


func record(f:Dictionary,line:String,events:Array) -> void:
	f.log.push_front(GameDate.text(w.today)+"    "+line)
	f.log.resize(mini(f.log.size(),35))
	if w.player==f.master:
		events.append({"type":"ward_news","person":w.player,"text":line})


func price(c:Dictionary,key:String) -> float:
	return 100*float(Trade.GOODS[key].price)*float(w.trade.markets[c.duchy].goods[key].price)


func offer(p:Person,at:String,key:String) -> Dictionary:
	return exchange.quote(p,at,key)


func offers(p:Person) -> Array:
	return exchange.offers(p)


func prefer(p: Person, at: String, key: String) -> Dictionary:
	var f := shop(p)
	if f.is_empty() or not p.alive or p.prisoner_of != "":
		return Regencies.result(false,"无法安排商路")
	if key == "":
		f.route = {}
		return Regencies.result(true,"已取消常跑商路")
	var item := offer(p,at,key)
	if item.is_empty():
		return Regencies.result(false,"商路不通")
	f.route = {"at":at,"key":key}
	return Regencies.result(true,"已登记常跑商路。发运时才付钱")


func ship(p:Person,at:String,key:String,expected := {}) -> Dictionary:
	var f := shop(p)
	var item := offer(p,at,key)
	if item.is_empty() or not p.alive or p.prisoner_of!="" or f.active>=f.lv:
		return Regencies.result(false,"没有空闲商队或道路不通")
	if item.why != "":
		return Regencies.result(false,item.why)
	if exchange.busy(p.house,at):
		return Regencies.result(false,"已有一队在这处市场交货")
	if not expected.is_empty() and (item.lots != expected.lots or item.cost != expected.cost or item.sales != expected.sales or item.days != expected.days or item.manager != expected.manager or item.xp != expected.xp or item.get("allied",0)!=expected.get("allied",0)):
		return Regencies.result(false,"货量或报价有变，请重新确认")
	if item.lots <= 0 or p.gold < item.cost:
		return Regencies.result(false,"货款或余货不足")
	p.gold -= item.cost
	f.active += 1
	if f.route.is_empty():
		f.route = {"at":at,"key":key}
	var order := {}
	for k in ["from","at","key","cost","sales","freight","days","due","house","lots","xp","manager","allied"]:
		order[k] = item[k]
	order.loaded = true
	s.shipments.append(order)
	w.trade.cargo(w.by_id[item.from].duchy,key,"sent",item.lots)
	return Regencies.result(true,"发货至"+w.by_id[at].name+"，"+GameDate.text(int(item.due))+"交割")


func deliver(events:Array) -> void:
	for item in s.shipments.duplicate():
		if item.due>w.today:
			continue
		s.shipments.erase(item)
		var f: Dictionary = s.companies.get(item.house,{})
		var p: Person = w.living.get(f.get("master",""))
		var c: Dictionary = w.by_id[item.at]
		var capital: Dictionary = w.by_id[item.from]
		var ok: bool = c.occupier == "" and p != null
		# 旧版已发货订单只按原约收款，没有扣过实货，不凭空增加库存。
		if item.get("loaded",false):
			w.trade.cargo(c.duchy if ok else capital.duchy,item.key,"incoming" if ok else "returned",item.lots)
		if f.is_empty():
			continue
		f.active = maxi(0,int(f.active)-1)
		if p == null:
			continue
		var coins: int = item.sales if ok else item.cost-item.freight
		p.gold += coins
		# 兼并时在途货按应收款全价买入，原合同的退货价仍由原进货成本决定。
		var profit := coins-int(item.get("basis",item.cost))
		f.net += profit
		if ok:
			f.trade += 1
			if item.get("allied",0)>0:
				pacts.credit(f.home,item.at)
			f.standing = mini(45,int(f.standing)+3)
			f.expertise[item.key] = mini(Exchange.MASTERY,int(f.expertise.get(item.key,0))+int(item.get("xp",1)))
			for d in [capital.duchy,c.duchy]:
				if not f.calls.has(d):
					f.calls[d] = {}
				f.calls[d][item.key] = int(f.calls[d].get(item.key,0))+1
			c.prosper_xp += 1
			capital.prosper_xp += 1
			s.cities[f.home].coffers += 1
			w.cultures.bump(c.folk,capital.folk,0.5)
		var label := "交割" if ok else "遇战退货"
		record(f,"%s%s %d 份%s，净收 %+d 金币" % [c.name,Trade.GOODS[item.key].name,item.lots,label,profit],events)


func expand(p:Person,at:String) -> Dictionary:
	var f:=shop(p)
	if f.is_empty() or not w.by_id.has(at) or not p.alive or p.prisoner_of!="":
		return Regencies.result(false,"没有商号")
	if at==f.home:
		if f.lv>=3 or p.gold<20:
			return Regencies.result(false,"需 20 金币，最多三级")
		p.gold-=20
		f.lv+=1
		return Regencies.result(true,"仓库扩建，商队与载货量增加")
	if f.posts.has(at) or f.trade<1 or p.gold<12 or w.by_id[at].occupier!="" or not is_finite(w.warfare.days_between(f.home,at)):
		return Regencies.result(false,"完成一笔生意，带 12 金币到畅通的市场设分号")
	p.gold-=12
	f.posts[at]=w.today
	f.standing=mini(45,f.standing+5)
	w.ruler(w.by_id[at].holder).remember(p.id,"开办分号",10,w.today+3*YEAR,true)
	return Regencies.result(true,"设立分号，今后在这里少付运费，多收 2 金币")


func campaign(p:Person) -> Dictionary:
	var f:=shop(p)
	if f.is_empty() or not p.adult(w.today) or p.prisoner_of!="" or p.gold<5 or f.election or not p.alive:
		return Regencies.result(false,"须成年、自由且本届未参选，需 5 金币")
	p.gold-=5
	f.election=true
	return Regencies.result(true,"商号已在市议会登记参选")


func board(p:Person) -> Array:
	return civic.election(p).votes


func elect(p:Person,f:Dictionary,events:Array) -> void:
	civic.elect(p,f,events)


func works(p:Person,key:String) -> Dictionary:
	var f:=shop(p)
	if f.is_empty() or not f.office or not WORKS.has(key) or not p.alive or p.prisoner_of!="":
		return Regencies.result(false,"须当选执政官")
	var d:Dictionary=s.cities[f.home]
	var price := civic.works_price(d)
	if d.coffers<price or d.works.has(key):
		return Regencies.result(false,"已建成或公库不足 %d 金币"%price)
	d.coffers-=price
	d.works[key]=w.today
	var c:Dictionary=w.by_id[f.home]
	if key=="hall":
		c.prosper=minf(100,c.prosper+5)
		c.mood=minf(100,c.mood+10)
		w.land.refresh(c)
	elif key=="granary":
		for t in w.counties:
			if t.duchy==c.duchy:
				t.mood=minf(100,t.mood+15)
	return Regencies.result(true,WORKS[key][0]+"竣工")


func monthly(events:Array) -> void:
	if s.companies.is_empty():
		return
	competition.resolve(events)
	pacts.monthly(events)
	for f in s.companies.values():
		if f.robot:
			continue
		var p:Person=w.living.get(f.master)
		if p==null:
			continue
		var city:Dictionary=s.cities[f.home]
		if w.today>=city.year:
			civic.yearly(city,f.home)
		if w.today>=city.term:
			elect(p,f,events)
		else:
			civic.auto_debate(p,city,events)


func on_death(p:Person,heir:Person,events:Array) -> void:
	var f:=shop(p)
	if f.is_empty():
		return
	var city: Dictionary = s.cities[f.home]
	if city.speaker==p.house or f.office:
		city.speaker = ""
		city.chief = "市议会代管"
		city.term = mini(int(city.term),w.today+90)
		f.office = false
		record(f,"执政官去世，议会暂代，九十日内改选",events)
	if f.election:
		f.election = false
		city.pledges = {}
	if not f.get("petition",{}).is_empty():
		f.petition = {}
		record(f,"东家去世，尚未获准的请封书作废",events)
	# 封地依法收回时，领主不继承家族商号。
	var reverted := {}
	if not f.robot and p.id==w.player:
		for e in events:
			if e.type=="escheat" and e.dead==p.id and not e.get("abdicated",false):
				reverted = e
				break
	var q:=heir if reverted.is_empty() and heir!=null and heir.house==p.house and heir.alive else w.service.kin(p)
	if q==null or q.clergy:
		q=null
		for other:Person in w.house_members(p.house):
			if other.alive and not other.clergy:
				q=other
				break
	if q==null:
		competition.close(p.house)
		if p.id==w.player and heir==null and w.service.camp(p).is_empty():
			events.append({"type":"merchant_end","dead":p.id})
		return
	f.master=q.id
	if f.manager == p.id or not w.living.has(f.manager):
		f.manager = q.id
	record(f,q.name+"接掌商号，承接行艺、在途货物与专营权",events)
	if (heir==null or not reverted.is_empty()) and w.service.camp(p).is_empty():
		q.gold+=maxf(0,p.gold)
		if p.id==w.player:
			var line := q.name+"继承了商队、分号和未结清的生意。"
			if not reverted.is_empty():
				reverted.merchant_heir = q.id
				line = "封地由领主收回。"+line
			events.append({"type":"office_heir","dead":p.id,"person":q.id,"icon":"coins","title":"商号交接","text":line})
