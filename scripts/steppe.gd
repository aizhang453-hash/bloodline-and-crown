class_name Pastures
extends RefCounted
const Council := preload("res://scripts/steppe_council.gd")
const Tribute := preload("res://scripts/steppe_tribute.gd")
const SuccessionCrisis := preload("res://scripts/steppe_succession.gd")
var council: Council
var pacts: Tribute
var succession: SuccessionCrisis
var w:World
var pasture_count:=0
## 春夏秋冬轮牧。牧群与部众跟着部族，拥戴随归属和盟约变化。
const YEAR:=GameDate.YEAR_DAYS
const SEASONS:=["冬","春","夏","秋"]
var s:={"camps":{},"oaths":{},"halls":{},"tribute":{},"crises":{},"founders":[],"refuge":{},"weather":{},"winner":"","lord":"","name":"","day":0,"temujin":"","last":-1,"news":[]}


func _init(world:World) -> void:
	w=world
	council=Council.new(w)
	pacts=Tribute.new(w)
	succession=SuccessionCrisis.new(w)
	for c in w.counties:
		if c.get("group","")=="大草原":
			pasture_count+=1


func prepare() -> void:
	if "steppe" not in w.atlas.ids:
		return
	# 各部从开局就有牧群和议席，第一次打开书页不会决定初始人选。
	var lands := herds()
	for rid in lands:
		herd(rid,lands)
	if s.lord!="" and not w.realms.has(s.lord):
		dissolve(s.lord,[])


func majority() -> int:
	return pasture_count/2+1


func _old_units(n:int) -> int:
	return maxi(1,roundi(26.0*n/maxi(pasture_count,1)))


func season() -> int:
	return int(GameDate.from_day(w.today)[1])%12/3


func herds() -> Dictionary:
	var lands:={}
	for c in w.counties:
		if c.get("group","")=="大草原" and c.occupier=="" and w.realms.has(c.holder):
			if not lands.has(c.holder):
				lands[c.holder]=[]
			lands[c.holder].append(c.id)
	return lands


func herd(rid:String,lands:Dictionary) -> Dictionary:
	if not lands.has(rid) or w.realms[rid].government!="nomad":
		return {}
	if not s.camps.has(rid):
		s.camps[rid]={"at":lands[rid][0],"stock":60+_old_units(lands[rid].size())*6,"hay":0,"spent":-1,"moved":-1,"old":"","fair":-1}
	var a:Dictionary=s.camps[rid]
	if not s.halls.has(rid):
		council.fill(w.ruler(rid))
	a.peak = maxi(int(a.get("peak",0)),lands[rid].size())
	if not lands[rid].has(a.at):
		a.at=lands[rid][0]
	return a


func yield_at(at:String,when:=-1) -> int:
	if when<0:
		when=season()
	var ground:String=w.by_id[at].terrain
	var season_bonus:bool=ground in [["forest","hills"],["plains","farmland"],["mountain","hills"],["plains","wetland"]][when]
	return [0,4,6,3][when]+(9 if season_bonus else 0)


func manage(p:Person,kind:String,at:="") -> Dictionary:
	var lands:=herds()
	var a:=herd(p.realm,lands)
	if a.is_empty() or not p.alive or p.prisoner_of!="" or w.ruler(p.realm)!=p:
		return Regencies.result(false,"须为草原部族首领")
	var now:=w._month_index(w.today+31 if GameDate.from_day(w.today)[1]==12 else w.today)
	var tick:=int(now/12)*4+season()
	if kind=="move":
		var cost := maxi(1,3-council.benefit(p,3))
		if a.moved==tick or a.stock<cost or a.at==at or not lands[p.realm].has(at):
			return Regencies.result(false,"每季可转场一次，须有牲畜和空闲牧地")
		a.at=at
		a.stock-=cost
		a.moved=tick
		return Regencies.result(true,"转场至"+w.by_id[at].name)
	if a.spent==tick:
		return Regencies.result(false,"本季已经办过了")
	if kind=="hay" and p.gold>=6 and a.hay<40:
		p.gold-=6
		a.hay=mini(40,a.hay+20)
	elif kind=="sell" and a.stock>=35:
		a.stock-=20
		p.gold+=12
	elif kind=="fair" and a.stock>=30:
		a.stock-=15
		p.prestige+=30
		a.fair=w.today+YEAR
	else:
		return Regencies.result(false,"牧群或金币不足，或草料已满")
	a.spent=tick
	return Regencies.result(true,"本季牧事已办")


func supporter(rid:String) -> String:
	var oath:Dictionary=s.oaths.get(rid,{})
	if s.tribute.has(rid):
		var t: Dictionary = s.tribute[rid]
		if not t.paused and w.realms.has(t.to) and w.realms.has(rid) and not w.warfare.is_at_war(w.ruler(rid).id) and not w.warfare.is_at_war(w.ruler(t.to).id):
			return t.to
		return ""
	if oath.is_empty() or oath.get("paused",false) or oath.until<=w.today or not w.realms.has(oath.to) or not w.realms.has(rid):
		return ""
	if w.warfare.is_at_war(w.ruler(rid).id) or w.warfare.is_at_war(w.ruler(oath.to).id):
		return ""
	return oath.to


func reason(p:Person,id:String,lands:Dictionary) -> String:
	var a:=herd(p.realm,lands)
	var b:=herd(id,lands)
	if p.realm==id or a.is_empty() or b.is_empty() or not p.alive or p.prisoner_of!="" or w.ruler(id).id==w.player or not p.adult(w.today):
		return "不可议盟"
	if s.winner!="" or s.tribute.has(id) or s.tribute.has(p.realm) or s.crises.has(p.realm) or s.crises.has(id) or s.oaths.get(id,{}).get("until",0)>w.today or s.oaths.get(p.realm,{}).get("until",0)>w.today:
		return "已有人受拥戴，或已有盟约"
	if w.warfare.is_at_war(p.id) or w.warfare.is_at_war(w.ruler(id).id):
		return "须两地太平"
	if a.fair<=w.today:
		return "先设会盟宴"
	if a.stock<60 or p.gold<8:
		return "需 60 头牲畜与 8 金币"
	if a.stock+int(p.prestige)/4+int(w.ruler(id).opinion_of(p).total)<b.stock+15:
		return "对方尚不信服，积攒牲畜、威望或好感"
	return ""


func pledge(p:Person,id:String) -> Dictionary:
	var why:=reason(p,id,herds())
	if why!="":
		return Regencies.result(false,why)
	p.gold-=8
	w.ruler(id).gold+=8
	s.oaths[id]={"to":p.realm,"until":w.today+6*YEAR}
	return Regencies.result(true,"缔结六年盟约")


func votes(rid:String,lands:Dictionary) -> int:
	var n:=0
	for id in lands:
		if id==rid or supporter(id)==rid:
			n+=lands[id].size()
	return n


func proclaim(p:Person,events:Array) -> Dictionary:
	var lands:=herds()
	var a:=herd(p.realm,lands)
	if s.winner!="" or s.crises.has(p.realm) or s.tribute.has(p.realm) or a.is_empty() or not p.adult(w.today) or not p.alive or p.prisoner_of!="" or supporter(p.realm)!="" or w.warfare.is_at_war(p.id):
		return Regencies.result(false,"需要独立的成年部族首领且没有战事")
	if votes(p.realm,lands)<majority() or p.prestige<250 or a.stock<160:
		return Regencies.result(false,"需 %d 处牧地、250 威望、160 头牲畜"%majority())
	crown(p)
	p.prestige+=300
	for rid in s.oaths.keys():
		if supporter(rid)==p.realm:
			pacts.bind_tribute(rid,p.realm,true)
		elif s.oaths[rid].until<=w.today:
			s.oaths.erase(rid)
	report(p.name+"在大会上获各部拥戴，号称"+w.realms[p.realm].title,events)
	return Regencies.result(true,"各部共奉一位大汗")


func report(line:String,events:Array) -> void:
	s.news.push_front(GameDate.text(w.today)+"    "+line)
	s.news.resize(mini(s.news.size(),30))
	events.append({"type":"ward_news","person":w.player,"text":line})


func appear(events:Array) -> void:
	if s.temujin!="" or w.rules.timeline!="historical" or GameDate.from_day(w.today)[0]!=1178 or not w.by_id.has("deluun"):
		return
	var p:=w.make_noble("shiwei_folk",false,16,w.today,"tengri")
	p.name="铁木真"
	p.birth_day=GameDate.to_day(1162,1,1)
	p.note="来自斡难河流域。是否能获各部拥戴，要看他的作为。"
	p.base_skills.martial=15
	p.base_skills.diplomacy=12
	p.prestige=125
	p.gold=30
	w.houses[p.house].name="孛儿只斤家族"
	w._register(p)
	w.dynasties._entry(w.dynasties.dyn_of(p.house))
	s.temujin=p.id
	var rid:String=w.by_id.deluun.holder
	var k:=w.ruler(rid)
	if s.winner=="" and k.id!=w.player and (w.me()==null or w.realm_of_person(w.me())!=rid) and w.government(k)=="nomad" and not w.warfare.is_at_war(k.id):
		for c in w.lands_of(k):
			if c.get("group","")=="大草原" and c.occupier=="" and c.id!=w.realms[rid].capital and w.grant_county(k,c,p,w.today,events).ok:
				var new_id:=w.make_independent(p,w.today,events)
				if new_id!="":
					w.realms[new_id].title="蒙古部首领"
					herd(new_id,herds()).stock=132
				break
	if not w.is_landed(p):
		p.court="r:"+rid
	report("铁木真在斡难河畔崭露头角",events)


func monthly(events:Array) -> void:
	if "steppe" not in w.atlas.ids:
		return
	appear(events)
	succession.monthly(events)
	var month:=int(GameDate.from_day(w.today)[1])
	if month%3!=0 or w._month_index(w.today)==s.last:
		return
	s.last=w._month_index(w.today)
	var lands:=herds()
	weather(lands,events)
	wander()
	if season()==1:
		pacts.collect(events)
	for id in lands:
		var a:=herd(id,lands)
		if a.is_empty():
			continue
		var king:=w.ruler(id)
		var ai:=king.id!=w.player
		var hall := council.state(id)
		if ai and ("" in hall.seats or season()==1):
			council.fill(king)
		if ai and king.prestige>350+40*int(hall.tier) and council.raise_reason(king)=="":
			council.promote(king)
		if ai and season()==1 and king.prestige>=300 and king.adult(w.today) and not s.crises.has(id):
			var heir := w.heir(id,w.today)
			if heir!=null and int(hall.trained.get(heir.id,0))<3:
				council.mentor(king,heir.id)
			if s.lord==id and pacts.followers(id).size()<2:
				for target in lands:
					if target!=id and council.active(w.ruler(target)) and pacts.available(king,target,true)=="":
						pacts.offer(king,target,true,w.ruler(target).id)
						break
		if ai and not lands[id].has(a.old):
			a.old=""
		if ai:
			var best:String=a.at
			for place in lands[id]:
				if yield_at(place)>yield_at(best) or (best==a.old and place!=a.old and yield_at(best)<=yield_at(place)+4):
					best=place
			if best!=a.at:
				manage(king,"move",best)
		var growth:int=yield_at(a.at)-(6 if a.at==a.old else 0)+council.benefit(king,1)
		if season()==0:
			winter(id,a,events)
		var guard := council.benefit(king,2)
		var place: Dictionary = w.by_id[a.at]
		if guard>0:
			place.control = minf(100,place.control+guard)
		if hall.disaster>w.today:
			growth -= 12-guard*2
		if season()==0:
			var use:=mini(20,a.hay)
			a.hay-=use
			growth-=20-use
		a.old=a.at
		a.stock=clampi(a.stock+growth,8,160+30*int(hall.tier)+20*_old_units(lands[id].size()))
		var to:=supporter(id)
		if to!="" and not s.tribute.has(id) and lands.has(to) and season()==1:
			var other:=herd(to,lands)
			if not other.is_empty() and a.stock>30:
				other.stock+=5
				a.stock-=5
		if not ai:
			continue
		if season()==3 and a.hay<20:
			manage(king,"hay")
		elif a.stock>=100 and king.prestige<300:
			manage(king,"fair")
		elif a.stock>180 and king.gold<20:
			manage(king,"sell")
		if s.winner!="" or to!="" or a.stock<150 or not king.adult(w.today):
			continue
		if a.fair<w.today:
			manage(king,"fair")
		for other in lands:
			if reason(king,other,lands)=="":
				pledge(king,other)
				break
		proclaim(king,events)


func crown(p: Person) -> void:
	s.winner=p.id
	s.lord=p.realm
	s.day=w.today
	s.name=p.name
	var r: Dictionary = w.realms[p.realm]
	if not r.has("steppe_name"):
		r.steppe_name = r.title
	r.title = "成吉思汗" if p.id==s.temujin else "草原大可汗"


func dissolve(rid: String, ev: Array) -> void:
	if s.lord!=rid or rid=="":
		return
	s.founders.push_front({"id":s.winner,"name":s.name,"day":s.day,"end":w.today})
	if w.realms.has(rid):
		var r: Dictionary = w.realms[rid]
		r.title = r.get("steppe_name",w.by_id[r.capital].name+"部首领")
	s.winner = ""
	s.lord = ""
	s.day = 0
	s.name = ""
	news(rid,"旧汗廷解散，各部可重新推举共主",ev)


func news(rid: String, line: String, ev: Array, other:="") -> void:
	s.news.push_front(GameDate.text(w.today)+"    "+line)
	s.news.resize(mini(s.news.size(),30))
	var p := w.me()
	if p!=null and w.realm_of_person(p) in [rid,other] and w.realm_of_person(p)!="":
		ev.append({"type":"ward_news","person":p.id,"text":line})


func weather(lands: Dictionary, ev: Array) -> void:
	var y := int(GameDate.from_day(w.today)[0])
	if season()!=3 or s.weather.get("year",0)==y:
		return
	s.weather = {"year":y,"at":""}
	var rng := RandomNumberGenerator.new()
	rng.seed = w.name_seed + y*7907
	if rng.randf()>0.30:
		return
	var targets := lands.keys().filter(func(rid):return w.realms[rid].government=="nomad")
	if targets.is_empty():
		return
	var rid: String = targets[rng.randi_range(0,targets.size()-1)]
	var a := herd(rid,lands)
	s.weather.at = a.at
	s.weather.start = w.today+80
	news(rid,w.by_id[a.at].name+"入冬可能有白灾，转场可避开",ev)


func winter(rid: String, a: Dictionary, ev: Array) -> void:
	if s.weather.get("at","")==a.at and w.today>=s.weather.start and w.today<s.weather.start+50:
		council.state(rid).disaster = w.today+170
		news(rid,w.by_id[a.at].name+"遭遇白灾，牲畜折损，诸部不安",ev)


func gone(rid: String) -> void:
	if not s.camps.has(rid) and not s.tribute.has(rid) and not s.halls.has(rid):
		return
	var r: Dictionary = w.realms[rid]
	if r.government=="nomad" and s.camps.has(rid) and r.ruler_id==w.player and not w.is_landed(w.people[r.ruler_id]):
		var a: Dictionary = s.camps[rid]
		s.refuge[r.ruler_id] = {"stock":int(a.stock),"hay":int(a.hay),"at":a.at}
	dissolve(rid,[])
	for other in s.crises:
		var x: Dictionary = s.crises[other]
		x.pending.erase(rid)
		if x.rival==rid:
			x.rival = ""
			x.kind = 1
	for id in s.tribute.keys():
		if id==rid or s.tribute[id].to==rid:
			s.tribute.erase(id)
	for id in s.oaths.keys():
		if id==rid or s.oaths[id].to==rid:
			s.oaths.erase(id)
	s.halls.erase(rid)
	s.camps.erase(rid)
	s.crises.erase(rid)


func order(ev: Array, cb: Callable, args: Array) -> Dictionary:
	return cb.callv(args+[ev])


func borrow(p: Person, at: String) -> Dictionary:
	var a: Dictionary = s.refuge.get(p.id,{})
	var camp := w.service.camp(p)
	if a.is_empty() or not p.alive or p.gold<6 or p.prisoner_of!="" or camp.get("at","")!=at or not camp.job.is_empty() or a.get("until",0)>w.today:
		return Regencies.result(false,"须在营地停留并备好 6 金币")
	var c: Dictionary = w.by_id[at]
	var k := w.ruler(c.holder)
	if c.get("group","")!="大草原" or c.occupier!="" or w.warfare.sieges.has(at) or k.opinion_of(p).total< -20:
		return Regencies.result(false,"须在安定的草原，且当地首领愿意接纳")
	p.gold -= 6
	k.gold += 6
	a.until = w.today+YEAR
	a.at = at
	a.owner = k.id
	return Regencies.result(true,"已取得一年放牧权")


func wander() -> void:
	for uid in s.refuge.keys():
		var p: Person = w.living.get(uid)
		var a: Dictionary = s.refuge[uid]
		if p==null:
			s.refuge.erase(uid)
			continue
		if w.is_landed(p):
			if p.realm!="" and w.realms[p.realm].government=="nomad":
				var camp := herd(p.realm,herds())
				if not camp.is_empty():
					camp.stock = a.stock
					camp.hay = a.hay
			else:
				p.gold += int(a.stock/20.0)*12
			s.refuge.erase(uid)
			continue
		if w.service.camp(p).is_empty():
			continue
		var place: Dictionary = w.by_id[a.at]
		if a.get("until",0)>w.today and w.service.camp(p).at==a.at and a.owner==w.ruler(place.holder).id and place.occupier=="":
			a.stock = maxi(int(a.stock),mini(200,int(a.stock)+4))
		elif season()==0:
			a.stock = maxi(0,int(a.stock)-maxi(0,12-int(a.hay)))
			a.hay = maxi(0,int(a.hay)-12)
