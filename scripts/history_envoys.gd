extends RefCounted
const O := preload("res://scripts/history_options.gd")
const KINDS := ["annuity","truce","aid","ransom","cargo","voyage"]
const YEAR := GameDate.YEAR_DAYS
# 表中顺序为发起方与答复方。官船只到现有地图的港口。
const PARTIES := {
	"rh_1005_youzhou":["bianzhou","youzhou"], "rh_1141_talas":["samarkand","talas"],
	"rh_1304_ili":["ili","orkhon"], "perth":["man","scone"], "aberconwy":["arfon","chester"],
	"henry_ireland":["deise","dublin"], "maldon":["colchester","york"], "sweyn":["lincoln","york"]
}
const ROUTES := {
	"rh_1405_shengzhou":["quanzhou","basak","mekong_t"],
	"rh_894_heian":["hakata","mingzhou"], "rh_922_emba":["emba","jand"],
	"rh_1115_shanchan":["shanchan","guizhou_t"],
	"rh_1404_hakata":["hakata","mingzhou"],
	"twin_crown":["faroe","iceland","greenland"]
}


static func prepare(w: World, item: Dictionary, e: Dictionary, k: Person) -> Person:
	if e.route in ["voyage","cargo"]:
		shipping(w,e,k)
		return k
	if item.id in ["rh_1449_gobi","james_return"]:
		return captive(w,e,k)
	var pair: Array = PARTIES.get(item.id,item.places)
	if pair.size()<2 or not w.by_id.has(pair[0]) or not w.by_id.has(pair[1]):
		e.result = "使团找不到另一方的领地"
		return null
	var a: Dictionary = w.by_id[pair[0]]
	var b: Dictionary = w.by_id[pair[1]]
	if a.holder == b.holder:
		e.result = a.name+"和"+b.name+"同属一国，无须另立盟约"
		return null
	var p := w.ruler(a.holder)
	var q := w.ruler(b.holder)
	e.sender = p.id
	e.peer = q.id
	e.a = a.id
	e.b = b.id
	e.ra = a.holder
	e.rb = b.holder
	e.due_coin = 6 if e.route=="annuity" else (12 if e.route=="ransom" else 0)
	var war := w.warfare.war_between(p.id,q.id)
	e.talk_war = int(war.get("id",-1))
	if e.route == "aid":
		var defense := w.warfare.wars_of(p.id).filter(func(x: Dictionary) -> bool:
			return x.defender==p.id and w.warfare.side(x,q.id)==0 and not x.has("f"))
		if defense.is_empty() or not war.is_empty():
			e.result = "本地没有可向"+q.name+"求援的防御战"
			return null
		e.talk_war = defense[0].id
		e.terms = "由"+q.name+"拨给守方 12 金币作军需，不代其参战"
	elif e.route=="ransom" and item.id in ["maldon","sweyn"] and (war.is_empty() or war.attacker!=q.id):
		e.result = "北方船队没有来攻，城中无须交赎金"
		return null
	else:
		e.terms = "两方停战五年"
		if e.due_coin>0:
			e.terms += "，"+p.name+"向"+q.name+("每年交 6 金币，签约时首付，共五期" if e.route=="annuity" else "一次交 12 金币")
	var why := blocked(w,e,p,q)
	if why!="":
		e.result = why
		return null
	e.result = "%s拟派人面见%s。%s" % [p.name,q.name,e.terms]
	O.add(e,"send","派出使者","使者按两地路程前往。双方同意后才履约。",e.due_coin)
	if not willing(w,e,p,q):
		e.ai = "wait"
	return p


static func captive(w: World, e: Dictionary, k: Person) -> Person:
	# 不按年份囚禁国王。只有确在囚的两方当事人可谈赎回。
	var x: Person = k if e.id=="james_return" else (w.ruler(w.by_id.youzhou.holder) if w.by_id.has("youzhou") else null)
	if x == null or x.prisoner_of=="" or not w.living.has(x.prisoner_of) or (e.id=="rh_1449_gobi" and x.prisoner_of!=k.id):
		e.result = "本局没有相应的在押君主，未开赎金之议"
		return null
	var jailer: Person = w.living[x.prisoner_of]
	var cost := Feudal.ransom(w,x)
	var payer := x if x.gold>=cost else w.head_of(x)
	if payer==null or payer==jailer or payer.gold<cost:
		e.result = "俘虏一家筹不出赎金"
		return null
	e.captive=x.id
	e.sender=jailer.id
	e.peer=payer.id
	e.due_coin=cost
	e.terms="由%s付 %d 金币赎回%s" % [payer.name,cost,x.name]
	e.result=e.terms
	O.add(e,"send","派人议赎","家中须同意支付，收足赎金才放人。")
	return jailer


static func blocked(w: World, e: Dictionary, p: Person, q: Person) -> String:
	if p==null or q==null or not p.alive or not q.alive or p.prisoner_of!="":
		return "当事人已无法主持交涉"
	if e.has("captive"):
		var x: Person=w.living.get(e.captive)
		if x==null or x.prisoner_of!=p.id or Feudal.ransom(w,x)!=int(e.due_coin) or (x if x.gold>=e.due_coin else w.head_of(x))!=q:
			return "俘虏、赎价或付款人有变"
		return "" if q.gold>=e.due_coin else "赎金不足"
	if q.prisoner_of!="" or p.realm!=e.ra or q.realm!=e.rb or w.by_id[e.a].holder!=e.ra or w.by_id[e.b].holder!=e.rb:
		return "两地易主或使者无法面见原主"
	if e.route=="aid":
		var defense := w.warfare.war_by_id(e.talk_war)
		if defense.is_empty() or defense.defender!=p.id or w.warfare.side(defense,q.id)!=0 or w.warfare.hostile(p.id,q.id):
			return "求援时的战局已经改变"
		return "" if q.gold>=12 else "对方拿不出援助所需的 12 金币"
	var war := w.warfare.war_between(p.id,q.id)
	if int(war.get("id",-1))!=int(e.talk_war):
		return "战局已变，须重新议定条件"
	if not war.is_empty() and (war.has("f") or war.cb in ["independence","landing","peasants"] or war.attacker not in [p.id,q.id] or war.defender not in [p.id,q.id]):
		return "双方无权单独替这场战争议和"
	if e.due_coin>0 and p.gold<e.due_coin:
		return "府库不足以支付首期款项"
	return ""


static func willing(w: World, e: Dictionary, p: Person, q: Person) -> bool:
	if e.has("captive"):
		return true
	if e.route=="aid":
		return p.opinion_of(q).total>=-35
	var war := w.warfare.war_between(p.id,q.id)
	if not war.is_empty():
		return w.warfare.takes_white(war,w.warfare.side(war,p.id))
	return p.opinion_of(q).total >= -45 and (p!=w.living.get(e.sender) or e.due_coin==0 or p.gold>=e.due_coin*2)


static func resolve(w: World, e: Dictionary, o: Dictionary, p: Person, ev: Array) -> String:
	if o.key=="ship":
		return depart(w,e,o,p)
	var a: Person = w.living.get(e.sender)
	var b: Person = w.living.get(e.peer)
	var why := blocked(w,e,a,b)
	if why!="":
		return why
	if o.key=="send" and a==p:
		var days := 30.0 if e.has("captive") else w.warfare.days_between(e.a,e.b)
		if not is_finite(days):
			return "使者无法抵达对方领地"
		O.queue(w,e,"envoy",maxi(7,ceili(days)),{})
		return "使者已出发，等待"+b.name+"答复"
	if o.key!="accept" or not e.get("answer",false) or b!=p:
		return ""
	if e.has("captive"):
		return w.ransom(a,w.living[e.captive],w.today).text
	if e.route=="aid":
		b.gold-=12
		a.gold+=12
		return "将 12 金币交给"+a.name+"支应守军"
	if e.talk_war>=0:
		w.warfare.end_war(w.warfare.war_by_id(e.talk_war),"white",w.today,ev)
	w.warfare.set_truce(a.realm,b.realm,w.today+5*YEAR)
	a.gold-=e.due_coin
	b.gold+=e.due_coin
	if e.route=="annuity":
		e.paid=1
		O.queue(w,e,"annual",YEAR,{})
		return "达成五年和约，第一期 6 金币已经交割"
	return "双方达成五年和约"+("，交割 12 金币" if e.due_coin>0 else "")


static func arrive(w: World, e: Dictionary, order: Dictionary, ev: Array) -> void:
	if order.kind=="cargo":
		deliver(w,e,order,ev)
		return
	var a: Person=w.living.get(e.sender)
	var b: Person=w.living.get(e.peer)
	if order.kind=="annual":
		if a==null or b==null or a.realm!=e.ra or b.realm!=e.rb or w.by_id[e.a].holder!=e.ra or w.by_id[e.b].holder!=e.rb or w.warfare.hostile(a.id,b.id) or w.warfare.truce_until(e.ra,e.rb)<=w.today or a.gold<e.due_coin:
			O.news(w,e,ev,"岁币已交 %d 期，因易主、战事或欠款中止" % e.paid)
			return
		a.gold-=e.due_coin
		b.gold+=e.due_coin
		e.paid+=1
		if e.paid<5:
			O.queue(w,e,"annual",YEAR,{})
		O.news(w,e,ev,"岁币已交 %d 期，合计 %d 金币" % [e.paid,e.paid*e.due_coin])
		return
	var why:=blocked(w,e,a,b)
	if why!="":
		O.news(w,e,ev,why)
		return
	e.answer=true
	e.result=a.name+"派来的使者已抵达。"+e.terms
	e.choice=""
	e.options=[]
	e.erase("ai")
	O.add(e,"accept","接受条件",e.terms, int(e.due_coin) if e.has("captive") else (12 if e.route=="aid" else 0))
	if not willing(w,e,b,a):
		e.ai="wait"
	O.offer(e,b)
	w.chronicle._dispatch(w,e,w.today,ev)
	if not e.get("pending",false):
		O.news(w,e,ev,e.choice)


static func stock(w: World, source: Dictionary, route: Array) -> Dictionary:
	var best := {}
	for key in ["cloth","honey","leather","wool","grain","wood","fish","stone","iron","cattle"]:
		var n:=w.trade.supply(source.duchy,key)
		if n<route.size():
			continue
		var ok:=true
		for id in route:
			var d: String=w.by_id[id].duchy
			if d==source.duchy or w.trade.orders(d,key).remaining<=w.merchants.exchange.reserved(d,key):
				ok=false
		if ok:
			best={"goods":key,"lots":route.size()}
			break
	return best


static func passage(w: World, k: Person, port: String, target: String) -> int:
	if not w.by_id.has(port) or not w.by_id.has(target):
		return 0
	var a: Dictionary=w.by_id[port]
	var b: Dictionary=w.by_id[target]
	if a.occupier!="" or b.occupier!="" or w.warfare.hostile(k.id,w.ruler(b.holder).id):
		return 0
	var distance:=w.warfare.days_between(port,target)
	return maxi(7,ceili(distance)) if is_finite(distance) else 0


static func shipping(w: World, e: Dictionary, k: Person) -> void:
	var route: Array=ROUTES[e.id].duplicate()
	var port: String=route.pop_front()
	if not w.by_id.has(port) or w.by_id[port].holder!=k.realm:
		e.result="出发地已不在本方治下，无法征调船货"
		return
	var from: Dictionary=w.by_id[port]
	var at:=port
	var stops: Array=[]
	var names: Array=[]
	for id in route:
		if passage(w,k,at,id)<=0:
			break
		stops.append(id)
		names.append(w.by_id[id].name)
		at=id
	if stops.is_empty():
		e.result="路线受阻，商旅无法启程"
		return
	var goods:=stock(w,from,stops)
	if goods.is_empty():
		e.result=from.name+"没有能供应沿途各市的余货"
		return
	e.port=port
	e.stops=stops
	e.goods=goods.goods
	var bill:=18 if e.route=="voyage" else 6
	e.result="从%s启程，沿途停靠%s，装载 %d 份%s" % [from.name,"、".join(names),goods.lots,Trade.GOODS[e.goods].name]
	O.add(e,"ship","派船队出海" if e.route=="voyage" else "资助商旅","花 %d 金币。逐地交货，遇战带回余货，运费不退。" % bill,bill)


static func depart(w: World, e: Dictionary, o: Dictionary, p: Person) -> String:
	var c: Dictionary=w.by_id[e.port]
	var days:=passage(w,p,e.port,e.stops[0])
	var n: int=e.stops.size()
	if days==0 or c.holder!=p.realm or w.trade.supply(c.duchy,e.goods)<n:
		return "出发地失守、道路不通或货物不足"
	for at in e.stops:
		var d: String=w.by_id[at].duchy
		if w.trade.orders(d,e.goods).remaining<=w.merchants.exchange.reserved(d,e.goods):
			return "目的地的订单已满"
	p.gold-=o.gold
	w.trade.cargo(c.duchy,e.goods,"sent",n)
	e.delivered=[]
	O.queue(w,e,"cargo",days,{"step":0})
	return "已从%s发运，首站%s" % [c.name,w.by_id[e.stops[0]].name]


static func deliver(w: World, e: Dictionary, order: Dictionary, ev: Array) -> void:
	var i:=int(order.step)
	var p: Person=w.living.get(e.king)
	var port: Dictionary=w.by_id[e.port]
	var from: String=e.port if i==0 else e.stops[i-1]
	var at: String=e.stops[i]
	var days:=0 if p==null or p.realm!=e.owner or port.holder!=e.owner else passage(w,p,from,at)
	if days==0:
		var left: int=e.stops.size()-i
		w.trade.cargo(port.duchy,e.goods,"returned",left)
		O.news(w,e,ev,"行程中断，交付 %d 份，原市收回 %d 份%s" % [i,left,Trade.GOODS[e.goods].name])
		return
	var c: Dictionary=w.by_id[at]
	w.trade.cargo(c.duchy,e.goods,"incoming",1)
	w.cultures.bump(c.folk,port.folk,0.5)
	c.prosper_xp+=1
	port.prosper_xp+=1
	e.delivered.append(c.name)
	i+=1
	if i<e.stops.size():
		var next:=passage(w,p,at,e.stops[i])
		O.queue(w,e,"cargo",maxi(1,next),{"step":i})
		O.news(w,e,ev,"已在"+c.name+"交货，下一站"+w.by_id[e.stops[i]].name)
	else:
		O.news(w,e,ev,"已在%s交割，共送达 %d 份%s" % ["、".join(e.delivered),i,Trade.GOODS[e.goods].name])
