class_name MerchantHouses
extends RefCounted
var w:World
## 商号归家族，商船与市议会各自记账。成交通知按交割日发一次。
const YEAR:=GameDate.YEAR_DAYS
const WORKS:={"pier":["疏通码头","每趟运费减 1 金币"],"hall":["市集会馆","当地繁荣 +5，民心 +10"],"granary":["公共粮仓","本市场各郡民心 +15"]}
var s:={"companies":{},"cities":{},"shipments":[]}


func _init(world:World) -> void:
	w=world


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


func open_firm(p:Person,at:String) -> void:
	s.companies[p.house]={"master":p.id,"home":at,"trade":0,"net":0,"lv":1,"posts":{},"log":[],"standing":0,"election":false, "active":0,"office":false}
	if not s.cities.has(at):
		s.cities[at]={"name":w.by_id[at].name+"商人共和国","chief":"港商会","term":w.today+3*YEAR,"coffers":20, "votes":0,"round":0,"founder":"","year":w.today+YEAR,"works":{}}
	var city:Dictionary=s.cities[at]
	if city.founder=="":
		city.founder=p.house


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
	var f:=shop(p)
	if f.is_empty() or not w.by_id.has(at) or not Trade.GOODS.has(key):
		return {}
	var a:Dictionary=w.by_id[f.home]
	var b:Dictionary=w.by_id[at]
	if a.duchy==b.duchy or b.occupier!="" or a.occupier!="":
		return {}
	var length:=w.warfare.days_between(a.id,b.id)
	if not is_finite(length):
		return {}
	var city:Dictionary=s.cities[f.home]
	var units:int=f.lv
	var days:=maxi(7,ceili(length))
	var freight:=maxi(1,1+days/45-(1 if f.posts.has(at) else 0)-(1 if city.works.has("pier") else 0))
	var cost:=maxi(1,ceili(price(a,key)*units))+freight
	var sales:=maxi(1,floori(price(b,key)*units))+2+mini(4,int(f.trade)/3)+(2 if f.posts.has(at) else 0)
	return {"from":a.id,"at":at,"key":key,"cost":cost,"sales":sales,"profit":sales-cost,"freight":freight,"days":days,"due":w.today+days,"house":p.house,"lots":units}


func offers(p:Person) -> Array:
	var f:=shop(p)
	var rows:=[]
	if f.is_empty():
		return rows
	for d in w.trade.hubs:
		var at:String=w.trade.hubs[d]
		if at=="" or not w.by_id.has(at):
			continue
		var best:Dictionary={}
		for key in Trade.GOODS:
			var item:=offer(p,at,key)
			if not item.is_empty() and (best.is_empty() or item.profit>best.profit or (item.profit==best.profit and item.cost<best.cost)):
				best=item
		if not best.is_empty():
			rows.append(best)
	rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.profit)/a.days>float(b.profit)/b.days)
	return rows


func ship(p:Person,at:String,key:String) -> Dictionary:
	var f:=shop(p)
	var item:=offer(p,at,key)
	if item.is_empty() or not p.alive or p.prisoner_of!="" or f.active>=f.lv or p.gold<item.cost:
		return Regencies.result(false,"没有空闲商队、道路不通或货款不足")
	if s.shipments.any(func(x:Dictionary)->bool:return p.house==x.house and x.at==at):
		return Regencies.result(false,"已有一队在这条路上")
	p.gold-=item.cost
	f.active+=1
	s.shipments.append(item)
	return Regencies.result(true,"发货至"+w.by_id[at].name+"，"+GameDate.text(int(item.due))+"交割")


func deliver(events:Array) -> void:
	for item in s.shipments.duplicate():
		if item.due>w.today:
			continue
		s.shipments.erase(item)
		var f:Dictionary=s.companies.get(item.house,{})
		if f.is_empty():
			continue
		f.active=maxi(0,f.active-1)
		var p:Person=w.living.get(f.master)
		if p==null:
			continue
		var c:Dictionary=w.by_id[item.at]
		var ok:bool=c.occupier==""
		var coins:int=item.sales if ok else item.cost-item.freight
		p.gold+=coins
		f.net+=coins-item.cost
		if ok:
			f.trade+=1
			f.standing=mini(45,f.standing+3)
			c.prosper_xp+=1
			var capital:Dictionary=w.by_id[f.home]
			capital.prosper_xp+=1
			s.cities[f.home].coffers+=1
			w.cultures.bump(c.folk,capital.folk,0.5)
		record(f,c.name+"    "+Trade.GOODS[item.key].name+("交割" if ok else "遇战退货")+"    净收 %+d 金币"%(coins-item.cost),events)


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
	var f:=shop(p)
	var n:int=s.cities[f.home].round
	var own:int=mini(65,int(f.standing)+p.skill("diplomacy",w.today)+int(f.lv)*3)
	var a:int=22+((7*n+int(w.name_seed))%13)
	var b:int=18+(n*5%17)
	var votes:=[0,0,0]
	for i in 9:
		var scores:=[own+(6 if i in [0,3,6] else 0) if f.election else -1,a+(7 if i%3==1 else 0),b+(12 if i%3==2 else 0)]
		votes[scores.find(scores.max())]+=1
	return votes


func elect(p:Person,f:Dictionary,events:Array) -> void:
	var d:Dictionary=s.cities[f.home]
	var votes:=board(p)
	d.round+=1
	d.term=w.today+3*YEAR
	d.votes=votes[0]
	f.office=votes[0]>votes[1] and votes[0]>votes[2] and p.prisoner_of==""
	d.chief=w.house_name(p.house) if f.office else ("港商会" if votes[1]>=votes[2] else "行栈会")
	f.election=false
	f.standing=maxi(0,f.standing-9)
	record(f,"市议会    %s当选，商号得 %d 票"%[d.chief,votes[0]],events)


func works(p:Person,key:String) -> Dictionary:
	var f:=shop(p)
	if f.is_empty() or not f.office or not WORKS.has(key) or not p.alive or p.prisoner_of!="":
		return Regencies.result(false,"须当选执政官")
	var d:Dictionary=s.cities[f.home]
	if d.coffers<15 or d.works.has(key):
		return Regencies.result(false,"已建成或公库不足 15 金币")
	d.coffers-=15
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
	for f in s.companies.values():
		var p:Person=w.living.get(f.master)
		if p==null:
			continue
		var city:Dictionary=s.cities[f.home]
		if w.today>=city.year:
			city.year=w.today+YEAR
			city.coffers+=5
		if w.today>=city.term:
			elect(p,f,events)


func on_death(p:Person,heir:Person,events:Array) -> void:
	var f:=shop(p)
	if f.is_empty():
		return
	var q:=heir if heir!=null and heir.house==p.house and heir.alive else w.service.kin(p)
	if q==null or q.clergy:
		q=null
		for other:Person in w.house_members(p.house):
			if other.alive and not other.clergy:
				q=other
				break
	if q==null:
		s.companies.erase(p.house)
		if p.id==w.player and heir==null and w.service.camp(p).is_empty():
			events.append({"type":"merchant_end","dead":p.id})
		return
	f.master=q.id
	if heir==null and w.service.camp(p).is_empty():
		q.gold+=maxf(0,p.gold)
		if p.id==w.player:
			events.append({"type":"office_heir","dead":p.id,"person":q.id,"icon":"coins","title":"商号交接","text":q.name+"继承了商队、分号和未结清的生意。"})
