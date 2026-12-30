extends RefCounted
## 王位交接后出现有理由的异议。争执改变承认、宣称和封臣态度，不会重新分家。
const TERM := 2*GameDate.YEAR_DAYS
const PAYMENT := 45
const STANDING := 60
const BLESSING := 55


static func court(w: World, p: Person) -> String:
	var line: String = w.cultures.all.get(p.culture,{}).get("line",p.culture)
	if w.government(p)=="clan":
		return "家族长老"
	if line in ["oghuz","qarluq","yenisei","kimek_folk","shiwei_folk"]:
		return "诸部首领"
	if line=="khmer":
		return "王族与祭司"
	if line in ["han","bohai","sillan","dali"]:
		return "宗亲与朝臣"
	if line=="yamato":
		return "朝中公卿"
	return "教会与封臣" if Rites.faith_of(p.own_rite())=="christian" else "地方贵族"


static func current(w: World, heir: Person) -> Dictionary:
	if heir==null or not heir.alive or heir.realm=="":
		return {}
	var d: Dictionary = w.lineage.get("challenges",{}).get(heir.id,{})
	if d.is_empty() or d.realm!=heir.realm or not w.living.has(d.rival) or w.ruler(heir.realm)!=heir:
		return {}
	var other: Person = w.living[d.rival]
	if other.realm!="" or not other.can_inherit():
		return {}
	return d


static func begin(w: World, dead: Person, heir: Person, rid: String, day: int, events: Array) -> void:
	if rid=="" or heir==null or heir.realm!=rid or dead.house=="" or w.lineage.get("challenges",{}).has(heir.id):
		return
	var collateral := not w.legal_child(dead,heir)
	var transfer := String(w.lineage.get("adoptions",{}).get(heir.id,{}).get("parent",""))==dead.id
	var disputed := heir.has_trait("disputed") or heir.has_trait("legitimized")
	if not (collateral or transfer or disputed or not heir.adult(day)):
		return
	var pool := w.legal_children(dead)
	for q in w.siblings_of(dead):
		if q.house==dead.house and q not in pool:
			pool.append(q)
	var rival: Person = null
	var best := -1
	for q: Person in pool:
		if q==heir or q.id==w.player or not q.alive or not q.adult(day) or q.realm!="" or not q.can_inherit() or q.prisoner_of!="":
			continue
		if q.female and w.gender_law(rid)=="male_only":
			continue
		if q.liege_realm!="" and q.liege_realm!=rid:
			continue
		var direct: bool = w.legal_child(dead,q)
		# 普通交接不会凭空树敌。被越过的直系或已有野心与矛盾的旁系才有理由发难。
		var angry: bool = q.has_trait("ambitious") or q.opinion_of(heir).total<0 or q.rivals.has(heir.id)
		if not (angry or (direct and (transfer or collateral or disputed))):
			continue
		var score := (25 if direct else 0)+(10 if angry else 0)+(6 if w.is_landed(q) else 0)+q.skill("diplomacy",day)
		if score>best:
			best=score
			rival=q
	if rival==null:
		return
	var reason := "幼主即位，长辈要求复议"
	if transfer:
		reason="过继文书受到质疑"
	elif disputed:
		reason="有人质疑继承人的出身"
	elif collateral:
		reason="王位传给旁支，引起异议"
	var record := {"rival":rival.id,"realm":rid,"dead":dead.id,"reason":reason,"start":day,"until":day+TERM}
	w.lineage.get_or_add("challenges",{})[heir.id]=record
	heir.fresh+=8.0
	rival.remember(heir.id,"质疑继位",-20,day+TERM,true)
	if dead.id==w.player or heir.id==w.player:
		events.append({"type":"line_notice","viewer":heir.id,"text":rival.name+"不服继位。可在王朝的继嗣页回应。"})


static func support(w: World, heir: Person) -> Dictionary:
	var d:=current(w,heir)
	if d.is_empty():
		return {}
	var rival: Person=w.people[d.rival]
	var side := 0
	var count := 0
	for v: Person in w.vassals_of(heir):
		if v==rival or not v.alive:
			continue
		count+=1
		if v.opinion_of(heir).total>=v.opinion_of(rival).total:
			side+=1
	var royal := w.dynasties.house_head(heir.house)
	var extra := 1 if royal!=null and royal!=rival and royal!=heir and royal.opinion_of(heir).total>=0 else 0
	var accepted: bool = side*2+extra>count or (side*2+extra==count and heir.skill("diplomacy",w.today)>=rival.skill("diplomacy",w.today))
	return {"yes":side,"all":count,"elder":extra,"accepted":accepted}


static func settle(w: World, heir: Person, how: String, day: int) -> Dictionary:
	var d:=current(w,heir)
	if d.is_empty() or how not in ["grant","hearing","deny","lapse","withdraw"]:
		return {"ok":false,"text":"这场争议已经结束"}
	if day>=int(d.until) and how!="lapse":
		return {"ok":false,"text":"已过答复期限"}
	if day<int(d.until) and how=="lapse":
		return {"ok":false,"text":"尚未到期"}
	var rival: Person = w.people[d.rival]
	var good:=false
	var label:=""
	var fee := BLESSING if Rites.faith_of(heir.own_rite())=="christian" else STANDING
	var religious := fee==BLESSING
	match how:
		"withdraw":
			if rival.id!=w.player:
				return {"ok":false,"text":"只能撤回自己的异议"}
			good=true
			label=rival.name+"撤回了继位异议"
		"grant":
			if heir.gold<PAYMENT or rival.id==w.player:
				return {"ok":false,"text":"不能达成这项和议"}
			heir.gold-=PAYMENT
			rival.gold+=PAYMENT
			good=true
			label=rival.name+"接受补偿，承认此次交接"
		"hearing":
			if (heir.piety if religious else heir.prestige)<fee:
				return {"ok":false,"text":"还付不起评议的代价"}
			if religious:
				heir.piety-=fee
			else:
				heir.prestige-=fee
			good=support(w,heir).accepted
			label=court(w,heir)+("见证了继承" if good else "未能说服反对者")
		"deny":
			heir.prestige+=15.0
			label="驳回了"+rival.name+"的异议"
		"lapse":
			label="久未答复，王位争议加深"
	var key:="realm:"+heir.realm
	# 只增减由这次争议带来的支持，不抹掉原本的宣称。
	if not good and not rival.claims.has(key) and not rival.weak_claims.has(key):
		rival.weak_claims.append(key)
	heir.fresh=maxf(0.0,heir.fresh+(-12.0 if good else 6.0))
	rival.memories=rival.memories.filter(func(m: Dictionary)->bool:return not (m.who==heir.id and m.text=="质疑继位"))
	rival.remember(heir.id,"继位和解" if good else "继位争议未平",20 if good else -35,day+5*GameDate.YEAR_DAYS,true)
	w.lineage.challenges.erase(heir.id)
	var result:=label+("，封臣渐安" if good else "，反对者保有王位宣称")
	w.lineage.get_or_add("rulings",{})[heir.id]=result
	return {"ok":true,"text":result,"accepted":good}


static func monthly(w: World, day: int, events: Array) -> void:
	var open: Dictionary=w.lineage.get("challenges",{})
	for id in open.keys():
		var h: Person=w.living.get(id)
		var d:=current(w,h)
		if d.is_empty():
			if h!=null and h.realm==open[id].realm:
				h.fresh=maxf(0.0,h.fresh-8.0)
			open.erase(id)
			continue
		var how:=""
		if day>=int(d.until):
			how="lapse"
		elif id!=w.player and d.rival!=w.player and day>=int(d.start)+90:
			var religious:=Rites.faith_of(h.own_rite())=="christian"
			if (h.piety>=BLESSING if religious else h.prestige>=STANDING) and support(w,h).accepted:
				how="hearing"
			elif h.gold>=PAYMENT+20 and not h.has_trait("greedy"):
				how="grant"
			else:
				how="deny"
		if how!="":
			var r:=settle(w,h,how,day)
			if id==w.player or d.rival==w.player:
				events.append({"type":"line_notice","viewer":w.player,"text":r.text})
	for id in w.lineage.get("rulings",{}).keys():
		if not w.living.has(id):
			w.lineage.rulings.erase(id)
