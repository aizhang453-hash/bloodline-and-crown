extends RefCounted
## 城市间的商约不改变领主的军事同盟。会籍跟随城市，集市迁移后仍认原来的商埠。
const YEAR := GameDate.YEAR_DAYS
const AID := 8
const THRESHOLD := 20
const LIMIT := 6
var w: World


func _init(world: World) -> void:
	w = world


func league(at: String) -> Dictionary:
	for l in w.merchants.s.leagues.values():
		if at in l.members:
			return l
	return {}


func port(l: Dictionary, at: String) -> String:
	if not l.is_empty() and w.by_id.has(at):
		var market: String = w.by_id[at].duchy
		for town in l.members:
			if w.by_id[town].duchy==market:
				return town
	return ""


func markets(p: Person) -> Array:
	var f := w.merchants.shop(p)
	var list := []
	for d in f.calls:
		if d!=w.by_id[f.home].duchy and w.trade.hubs.has(d):
			list.append(w.trade.hubs[d])
	return list


func contacts(f: Dictionary, at: String) -> int:
	var total := 0
	for amount in f.calls.get(w.by_id[at].duchy,{}).values():
		total += int(amount)
	return total


func terms(p: Person, at: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var c: Dictionary = w.by_id[at]
	var local: Dictionary = w.by_id[f.home]
	var visits := contacts(f,at)
	var same: bool = c.folk==local.folk
	var post := g.competition._hub_points(f,c.duchy)>0
	var need := 2 if same else 4
	var owner := w.trade.owner_of(c.duchy)
	if owner!=null and owner.opinion_of(p).total < -25:
		need += 2
	var score := visits+2*int(post)
	var why := ""
	if local.duchy==c.duchy or w.trade.hubs[c.duchy]!=at:
		why = "请选外地市场中心"
	elif visits<1:
		why = "须先在当地交货"
	elif not same and not post:
		why = "异文化市集须有分号"
	elif score<need:
		why = "往来还不够"
	elif c.occupier!="" or w.warfare.sieges.has(at) or not is_finite(w.warfare.days_between(f.home,at)):
		why = "城镇失守或道路不通"
	elif w.warfare.hostile(w.warfare.party(local),w.warfare.party(c)):
		why = "两地正在交战"
	return {"why":why,"same":same,"post":post,"visits":visits,"score":score,"need":need}


func threatened(l: Dictionary) -> bool:
	for at in l.get("members",[]):
		if w.warfare.sieges.has(at) or w.by_id[at].occupier!="":
			return true
	return false


func option(p: Person, kind: String, at: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	if f.is_empty() or not w.by_id.has(at):
		return {}
	var l := league(f.home)
	var title := ""
	var effect := ""
	var why := ""
	var price := 0
	var name: String = w.by_id[at].name
	var leader: bool = l.get("leader","")==f.home
	if kind=="invite":
		title = "与"+name+"结盟" if l.is_empty() else "邀请"+name+"入盟"
		var how := terms(p,at)
		effect = "往来 %d / %d    交割 %d 笔    %s"%[how.score,how.need,how.visits,"已有分号" if how.post else "尚无分号"]
		price = 8
		why = how.why
		if not l.is_empty() and not leader:
			why = "只有盟主能邀请"
		elif not l.is_empty() and l.members.size()>=LIMIT:
			why = "盟城已达六座"
		else:
			for other in g.s.leagues.values():
				if port(other,at)!="":
					why = "对方已入盟"
				if l.is_empty() and port(other,f.home)!="":
					why = "本市场已有同盟"
	elif l.is_empty() or not at in l.members:
		return {}
	elif kind=="leave" and at==f.home:
		title = "退出同盟"
		effect = "两城同盟因此解散，在途合同照常履行"
		if threatened(l):
			why = "盟城受围或失守"
	elif kind=="expel" and leader and at!=f.home:
		title = "请"+name+"退盟"
		effect = "凝聚力减 10，两城同盟将解散"
		if threatened(l):
			why = "盟城受围或失守"
	elif kind=="handover" and leader and at!=f.home:
		title = "让"+name+"主盟"
		effect = "交出邀请与除名权，保留贸易和互助"
	elif kind=="claim" and not leader and at==f.home:
		title = "争取主盟"
		effect = "本城贡献须居首，且至少三次盟内交割"
		price = 6
		if int(l.shares[f.home])<3 or l.shares[f.home]<l.shares.values().max():
			why = "盟内贡献不足"
	else:
		return {}
	return {"title":title,"effect":effect,"why":why,"price":price}


func enact(p: Person, x: Dictionary) -> void:
	var g := w.merchants
	var home: String = g.shop(p).home
	var l := league(home)
	var at: String = x.value
	match x.kind:
		"invite":
			if l.is_empty():
				l = {"seat":home,"leader":home,"members":[home],"unity":0,"formed":w.today,
					"shares":{home:0},"flow":0,"requests":{},"next_month":w.today+28,"last":0,"learn":0}
				g.s.leagues[home] = l
			else:
				l.unity = mini(100,int(l.unity)+5)
			l.members.append(at)
			l.shares[at] = 0
		"handover","claim":
			l.leader = at
		"leave","expel":
			l.members.erase(at)
			l.shares.erase(at)
			l.requests.erase(at)
			l.unity = maxi(0,int(l.unity)-10)
			if l.members.size()<2:
				g.s.leagues.erase(l.seat)
			else:
				if l.leader==at:
					l.leader = l.members[0]
				if l.seat==at:
					# 发起城退出三城以上同盟时，余下成员继续结盟，旧城可以另起炉灶。
					g.s.leagues.erase(l.seat)
					l.seat = l.leader
					l.requests = {}
					g.s.leagues[l.seat] = l


func active(l: Dictionary, at: String) -> bool:
	return w.by_id[at].occupier=="" and not w.warfare.sieges.has(at) and not w.warfare.hostile(w.warfare.party(w.by_id[l.seat]),w.warfare.party(w.by_id[at]))


func earning(at: String, target: String) -> int:
	var l := league(at)
	var dest := port(l,target)
	if dest=="" or dest==at or not active(l,at) or not active(l,dest):
		return 0
	return 1+int(l.unity>=20)+int(l.unity>=50)+int(l.unity>=80 and l.leader==at)


func credit(at: String, target: String) -> void:
	var l := league(at)
	var dest := port(l,target)
	if dest=="" or dest==at:
		return
	l.shares[at] += 1
	l.shares[dest] += 1
	l.flow += 1


func growth(l: Dictionary) -> int:
	var posts := 0
	var lost := 0
	var city: Dictionary = w.merchants.s.cities.get(l.seat,{})
	var f: Dictionary = w.merchants.s.companies.get(city.get("founder",""),{})
	for at in l.members:
		if not active(l,at):
			lost += 1
		elif not f.is_empty() and at!=l.seat and w.merchants.competition._hub_points(f,w.by_id[at].duchy)>0:
			posts += 1
	var gain: int = l.members.size()-2+mini(3,posts)+mini(6,int(l.flow)*2)-2*lost
	if l.flow==0:
		gain -= 2
	if l.unity>10+7*l.members.size() and gain>0:
		gain = ceili(gain*0.5)
	return gain


func monthly(events: Array) -> void:
	var g := w.merchants
	for l in g.s.leagues.values():
		if w.today<l.next_month:
			continue
		var old := int(l.unity)
		l.last = growth(l)
		l.unity = clampi(old+int(l.last),0,100)
		l.next_month = w.today+28
		l.flow = 0
		for level in [20,50,80]:
			if g.s.cities.has(l.seat) and (old<level)!=(l.unity<level):
				var change := "达到" if l.unity>=level else "跌破"
				g.civic.log_event(g.s.cities[l.seat],"同盟凝聚力"+change+str(level)+"，盟内待遇已变",events)


func lesson(p: Person, at: String, key: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	if f.is_empty() or not Trade.GOODS.has(key) or not p.alive or not p.adult(w.today) or p.prisoner_of!="":
		return Regencies.result(false,"东家无法出面")
	var l := league(f.home)
	if l.is_empty() or not at in l.members or at==f.home or l.unity<20 or not active(l,at) or not active(l,f.home):
		return Regencies.result(false,"须与通商盟城保持 20 凝聚力")
	if not f.calls.get(w.by_id[at].duchy,{}).has(key) or f.expertise.get(key,0)>=20:
		return Regencies.result(false,"须交割过且行艺未满")
	if l.learn>w.today or p.gold<4:
		return Regencies.result(false,"每年一次，需 4 金币")
	p.gold -= 4
	l.learn = w.today+YEAR
	f.expertise[key] = mini(20,int(f.expertise.get(key,0))+2)
	g.record(f,"在"+w.by_id[at].name+"切磋"+Trade.GOODS[key].name+"行艺",[])
	return Regencies.result(true,"已学成，行艺最多增加两点")


## 围城记录在撤围后会被移除。每场围城只发一次信，过期不自动拨款。
func daily(events: Array) -> void:
	var g := w.merchants
	for l in g.s.leagues.values():
		var d: Dictionary = g.s.cities.get(l.seat,{})
		var firm: Dictionary = g.s.companies.get(d.get("founder",""),{})
		for town in l.requests.keys():
			if not _matches(l,town) or l.requests[town].until<=w.today:
				l.requests.erase(town)
		if l.unity<THRESHOLD or not l.seat in l.members or firm.get("master","")!=w.player or w.player=="":
			continue
		for town in l.members:
			var siege: Dictionary = w.warfare.sieges.get(town,{})
			if town==l.seat or siege.is_empty() or siege.has("league_letter") or w.by_id[town].occupier!="":
				continue
			if siege.by==w.warfare.party(w.by_id[l.seat]) or w.warfare.hostile(w.warfare.party(w.by_id[l.seat]),w.warfare.party(w.by_id[town])):
				continue
			siege.league_letter = w.today
			l.requests[town] = {"at":town,"issued":w.today,"until":w.today+30,"enemy":siege.by}
			events.append({"type":"league_call","town":town,"home":l.seat,"issued":w.today,"house":d.founder})


func _matches(l: Dictionary, town: String) -> bool:
	var siege: Dictionary = w.warfare.sieges.get(town,{})
	var request: Dictionary = l.requests.get(town,{})
	return not request.is_empty() and siege.get("league_letter",-1)==request.issued and siege.by==request.enemy and w.by_id[town].occupier==""


func answer(p: Person, town: String, issued: int, accept: bool) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var l := league(f.get("home",""))
	if f.is_empty() or l.is_empty() or f.home!=l.seat or p.id!=w.player or f.robot or not _matches(l,town):
		return Regencies.result(false,"围城已经结束或盟约有变")
	var req: Dictionary = l.requests[town]
	if req.issued!=issued or w.today>=req.until or not p.alive:
		return Regencies.result(false,"求援信已过期")
	var d: Dictionary = g.s.cities[f.home]
	if accept and (d.coffers<AID or p.prisoner_of!="" or w.by_id[f.home].occupier!=""):
		return Regencies.result(false,"无法拨款，可在同盟页再处理")
	var line: String = "婉拒"+w.by_id[town].name+"的求援，凝聚力减 3"
	if accept:
		d.coffers -= AID
		var siege: Dictionary = w.warfare.sieges[town]
		siege.league_aid = w.today+30
		siege.starve = maxi(0,int(siege.starve)-1)
		l.unity = mini(100,int(l.unity)+5)
		line = "拨 8 公款援助"+w.by_id[town].name+"，凝聚力加 5"
	else:
		l.unity = maxi(0,int(l.unity)-3)
	l.requests.erase(town)
	g.civic.log_event(d,line,[])
	return Regencies.result(true,line)
