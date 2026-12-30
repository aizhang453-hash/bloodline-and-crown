extends RefCounted
## 营中分工和行装归营地所有。普通委托包食宿，自行迁营和赴聘才从行装中取粮。
const DUTIES:={"guide":["领路人","martial","缩短赶路天数，商队多付酬金"],"steward":["司粮","stewardship","少耗口粮，筹粮和核账更有成效"],"scribe":["掌书","learning","帮忙调解、撰辞和讲读，也可传译"]}
const CRAFTS:=["guide","steward","scribe"]
const INIT:=24
const HIRE:=5
var w:World


func _init(world:World)->void:
	w=world


func result(ok:bool,msg:String)->Dictionary:
	return Regencies.result(ok,msg)


func ready(p:Person)->String:
	var a:=w.service.camp(p)
	if a.is_empty() or not p.alive or w.is_landed(p):
		return "须有自己的营地"
	if not a.job.is_empty():
		return "须先办完手上的差事"
	if p.prisoner_of!="" or p.hostage_of!="" or not p.adult(w.today):
		return "须由自由的成年家主经办"
	if w.memory.health.protected_at_home(p):
		return "须先结束闭门暂避"
	if not p.journey.is_empty() or not w.activities.current(p).is_empty() or w.east.travelling(p) or w.warfare._commanding(p.id):
		return "家主尚未回营"
	return ""


func members(p:Person)->Array:
	var a:=w.service.camp(p)
	var out:=[]
	if a.is_empty():
		return out
	for q:Person in w.wives_of(p)+w.legal_children(p):
		if q.alive and q!=p and not w.is_landed(q) and q.court=="" and q.hostage_of=="" and q.prisoner_of=="" and w.service.camp(q).is_empty() and w.service.post(q)=="" and w.memory.locations.keeper(q)==p and not out.has(q):
			out.append(q)
	for id in a.get("crew",[]):
		var q:Person=w.living.get(id)
		if q!=null and q!=p and q.court=="" and not w.is_landed(q) and w.service.camp(q).is_empty() and not out.has(q):
			out.append(q)
	return out


func leader(q:Person)->Person:
	if q==null or q.court!="" or w.service.s.camps.is_empty() or not w.service.camp(q).is_empty() or w.is_landed(q):
		return null
	for id in w.service.s.camps:
		if q.id in w.service.s.camps[id].get("crew",[]):
			return w.living.get(id)
	return null


func fit(q:Person)->String:
	if q==null or not q.alive:
		return "同伴已离开"
	if not q.adult(w.today):
		return "成年后可当值"
	if q.prisoner_of!="" or q.hostage_of!="" or w.service.post(q)!="" or w.warfare._commanding(q.id) or w.east.travelling(q) or not q.journey.is_empty() or not w.activities.current(q).is_empty():
		return "此人不在营中"
	return ""


func officer(p:Person,role:String)->Person:
	var q:Person=w.living.get(w.service.camp(p).get("roles",{}).get(role,""))
	return q if fit(q)=="" and q in members(p) else null


func strength(p:Person,role:String)->int:
	var q:=officer(p,role)
	return 0 if q==null else clampi(q.skill(DUTIES[role][1],w.today),1,30)


func assign(p:Person,role:String,q:Person)->Dictionary:
	var why:=ready(p)
	if why!="":
		return result(false,why)
	if not DUTIES.has(role) or (q!=null and (fit(q)!="" or q not in members(p))):
		return result(false,"只能交给同营的成年同伴")
	var roles:Dictionary=w.service.camp(p).get_or_add("roles",{})
	if q==null:
		roles.erase(role)
		return result(true,DUTIES[role][0]+"暂缺")
	for key in roles.keys():
		if roles[key]==q.id:
			roles.erase(key)
	roles[role]=q.id
	return result(true,q.name+"担任"+DUTIES[role][0])


func hire_problem(p:Person)->String:
	var why:=ready(p)
	if why!="":
		return why
	var a:=w.service.camp(p)
	if a.get("crew",[]).filter(func(id):return w.living.has(id) and leader(w.living[id])==p).size()>=3:
		return "最多另雇三人"
	if p.gold<HIRE:
		return "招募需要 5 金币"
	if w.by_id[a.at].occupier!="" or w.warfare.sieges.has(a.at):
		return "战事未平，招不到人"
	return ""


func hire(p:Person,role:String)->Dictionary:
	var why:=hire_problem(p)
	if why!="" or role not in DUTIES:
		return result(false,why if why!="" else "差事不明")
	var a:=w.service.camp(p)
	var c:Dictionary=w.by_id[a.at]
	var q:=w.make_noble(c.folk,w.rng.randi_range(0,1)==1,w.rng.randi_range(19,44),w.today,c.rite)
	q.homeland=w.kingdom_of(c).id
	q.education={"skill":DUTIES[role][1],"level":2}
	q.base_skills[DUTIES[role][1]]=10
	q.gold=HIRE
	p.gold-=HIRE
	w._register(q)
	a.crew=a.get("crew",[]).filter(func(id):return w.living.has(id))
	a.crew.append(q.id)
	if officer(p,role)==null:
		assign(p,role,q)
	return result(true,c.name+"的"+q.name+"加入营地")


func dismiss(p:Person,q:Person)->Dictionary:
	if ready(p)!="" or q==null or leader(q)!=p:
		return result(false,"此时不能辞退")
	var a:=w.service.camp(p)
	a.crew.erase(q.id)
	for key in a.get("roles",{}).keys():
		if a.roles[key]==q.id:
			a.roles.erase(key)
	return result(true,q.name+"离开了营地")


func settle(p:Person,a:Dictionary)->void:
	var key:=w.council.key_of(p)
	if key=="":
		return
	for id in a.get("crew",[]):
		var q:Person=w.living.get(id)
		if q!=null and not w.is_landed(q) and q.court=="" and q.prisoner_of=="" and q.hostage_of=="" and w.service.camp(q).is_empty():
			q.court=key


func stock(a:Dictionary)->int:
	return int(a.get("stores",INIT))


func capacity(a:Dictionary)->int:
	return 30+10*int(a.get("level",1))


func yield_at(p:Person)->int:
	var a:=w.service.camp(p)
	var c:Dictionary=w.by_id[a.at]
	var terrain:=str(c.terrain)
	var n:=7 if terrain in ["plains","farmland","floodplains"] else (3 if terrain in ["desert","mountains","steppe"] else 5)
	return n+strength(p,"steward")/3


func food_problem(p:Person,buy:bool)->String:
	var why:=ready(p)
	if why!="":
		return why
	var a:=w.service.camp(p)
	if stock(a)>=capacity(a):
		return "粮袋已满"
	if w.warfare.sieges.has(a.at) or w.by_id[a.at].occupier!="":
		return "战乱中无法补给"
	if buy:
		return "须有 2 金币" if p.gold<2 else ""
	if w.today<int(a.get("forage",0)):
		return GameDate.text(int(a.forage))+"后可再采集"
	return ""


func supply(p:Person,buy:bool)->Dictionary:
	var why:=food_problem(p,buy)
	if why!="":
		return result(false,why)
	var a:=w.service.camp(p)
	var n:=mini(capacity(a)-stock(a),14 if buy else yield_at(p))
	if buy:
		p.gold-=2
	else:
		a.forage=w.today+30
	a.stores=stock(a)+n
	return result(true,"补充 %d 份口粮，现存 %d 份"%[n,a.stores])


func days(p:Person,ticks:float)->int:
	if ticks==0:
		return 0
	var raw:=ceili(ticks)
	var guide:=strength(p,"guide")
	var cut:=maxi(1,floori(raw*minf(0.35,0.05+guide*0.015))) if guide>0 else 0
	return maxi(1,raw-cut)


func bonus(p:Person,kind:int)->int:
	var skill:=strength(p,CRAFTS[kind])
	return 0 if skill==0 else 1+skill/5


func route(p:Person,from:String,to:String,back:=false)->Dictionary:
	if not w.by_id.has(from) or not w.by_id.has(to):
		return {}
	var path:=w.warfare.route(from,to)
	if path.is_empty() and from!=to:
		return {}
	var family:=1+members(p).size() if p!=null else 1
	var food:=0.0
	var ticks:=0.0
	var sea:=false
	var via:=[]
	for leg in path:
		var c:Dictionary=w.by_id[leg[0]]
		via.append(c.name)
		sea=sea or leg[2]
		var harsh:bool=c.terrain in ["desert","mountains","steppe"]
		ticks+=float(leg[1])
		food+=float(leg[1])*(1.5 if leg[2] else (1.3 if harsh else 1.0))
	var n:=ceili(ticks) if p==null else days(p,ticks)
	var less:=0 if p==null else strength(p,"steward")
	var used:=ceili(food*(1.0+0.15*(family-1))*(1.0-minf(0.4,less*0.025))/3.0)
	if back:
		used*=2
	return {"days":n,"food":used,"via":via,"sea":sea,"family":family}


func march_problem(p:Person,to:String,trip:Dictionary)->String:
	var why:=ready(p)
	if why!="":
		return why
	var a:=w.service.camp(p)
	if a.at==to or trip.is_empty():
		return "无路可走"
	if w.by_id[to].occupier!="" or w.warfare.sieges.has(to):
		return "目的地正有战事"
	if stock(a)<trip.food:
		return "先补充口粮"
	return ""


func march(p:Person,from:String,to:String)->Dictionary:
	var a:=w.service.camp(p)
	if a.get("at","")!=from:
		return result(false,"营地已经迁走")
	var trip:=route(p,from,to)
	var why:=march_problem(p,to,trip)
	if why!="":
		return result(false,why)
	a.stores=stock(a)-int(trip.food)
	a.job={"to":to,"kind":-1,"arrival":w.today+trip.days,"until":w.today+trip.days,"landed":false}
	return result(true,"前往"+w.by_id[to].name+"，取用 %d 份口粮"%trip.food)
