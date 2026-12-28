class_name HouseService
extends RefCounted
## 家族庄园、委任官和冒险者的营地。官职有任期，只有真正获封的郡才能世袭。
const YEAR:=GameDate.YEAR_DAYS
const JOBS:=[["替商队带路","martial",20],["核对庄园账目","stewardship",25],["替两村调解","diplomacy",30]]
var w: World
var s:={"camps":{},"seats":{},"houses":{},"merit":{},"retired":{}}

func _init(world: World) -> void:
	w=world


func camp(p: Person) -> Dictionary:
	return s.camps.get(p.id,{}) if p!=null else {}


func begin(p: Person,at: String) -> Dictionary:
	if p==null or not p.alive or w.is_landed(p) or not w.by_id.has(at) or not camp(p).is_empty():
		return Regencies.result(false,"不能在此扎营")
	p.liege_realm=""
	p.court=""
	s.camps[p.id]={"at":at,"done":0,"level":1,"job":{},"last":""}
	w.dynasties._entry(w.dynasties.dyn_of(p.house))
	return Regencies.result(true,"在"+w.by_id[at].name+"扎营")


func create(at: String) -> Person:
	if not w.by_id.has(at) or w.player!="":
		return null
	var c:Dictionary=w.by_id[at]
	var p:=w.make_noble(c.folk,false,22,w.today,c.rite)
	p.gold=12
	p.prestige=30
	p.homeland=w.kingdom_of(c).id
	w._register(p)
	begin(p,at)
	return p


func post(p: Person) -> String:
	for id in s.seats:
		if s.seats[id].who==p.id:
			return id
	return ""


func reform(p: Person) -> Dictionary:
	if p.realm=="" or not p.alive or p.prestige<75 or not p.adult(w.today) or w.warfare.is_at_war(p.id) or w.government(p) not in ["feudal","clan"]:
		return Regencies.result(false,"须封建或氏族领主成年、和平且有 75 威望")
	w.realms[p.realm].government="administrative"
	p.prestige-=75
	return Regencies.result(true,"建立行省官署")


func candidates(p: Person) -> Array:
	var result:=[]
	for q:Person in w.regency.council(p)+w.vassals_of(p)+w.household.at_court(p)+w.children_of(p):
		if q!=p and q.alive and q.adult(w.today) and q.prisoner_of=="" and q.hostage_of=="" and post(q)=="" and q.realm=="" and not result.has(q):
			result.append(q)
	result.sort_custom(func(a:Person,b:Person)->bool:return ability(a)>ability(b))
	return result


func ability(p: Person) -> int:
	return p.skill("stewardship",w.today)+int(s.merit.get(p.id,0))/10+int(s.houses.get(p.house,0))


func appoint(p: Person,id: String,q: Person) -> Dictionary:
	if p.realm=="" or w.government(p)!="administrative" or not w.by_id.has(id) or w.by_id[id].holder!=p.realm or s.seats.has(id) or not candidates(p).has(q):
		return Regencies.result(false,"该郡或人选已不可用")
	s.seats[id]={"who":q.id,"realm":p.realm,"until":w.today+3*YEAR,"next":w.today+YEAR}
	q.remember(p.id,"委以行省职务",15,w.today+3*YEAR,true)
	return Regencies.result(true,q.name+"赴任三年")


func estate(p: Person) -> Dictionary:
	var lv:=int(s.houses.get(p.house,0))
	if p.house=="" or lv>=3 or p.gold<20 or not p.alive:
		return Regencies.result(false,"扩建需要 20 金币，最多三级")
	p.gold-=20
	s.houses[p.house]=lv+1
	return Regencies.result(true,"庄园扩建，家族任官评议 +1")


func improve(p: Person) -> Dictionary:
	var a:=camp(p)
	if a.is_empty() or p.gold<10 or a.level>=3 or not a.job.is_empty():
		return Regencies.result(false,"营地不可整修")
	a.level+=1
	p.gold-=10
	return Regencies.result(true,"整修营地，今后每份委托多得 3 金币")


func depart(p: Person,to: String,which: int) -> Dictionary:
	var a:=camp(p)
	if a.is_empty() or not p.alive or not p.adult(w.today) or p.hostage_of!="" or not p.journey.is_empty() or not w.activities.current(p).is_empty() or not a.job.is_empty() or p.prisoner_of!="" or not w.by_id.has(to) or which<0 or which>=JOBS.size() or a.at==to:
		return Regencies.result(false,"此时不能出发")
	var ticks:=w.warfare.days_between(a.at,to)
	if not is_finite(ticks):
		return Regencies.result(false,"道路不通")
	var job:Array=JOBS[which]
	a.job={"to":to,"kind":which,"arrival":w.today+ceili(ticks),"until":w.today+ceili(ticks)+job[2],"landed":false}
	return Regencies.result(true,"已接受委托")


func service(p: Person) -> Dictionary:
	var a:=camp(p)
	if a.is_empty() or not a.job.is_empty() or a.done<1 or s.seats.has(a.at) or post(p)!="" or p.prisoner_of!="" or not p.adult(w.today):
		return Regencies.result(false,"先完成委托，再到有空缺的地方求职")
	s.seats[a.at]={"who":p.id,"realm":w.by_id[a.at].holder,"until":w.today+3*YEAR,"next":w.today+YEAR}
	return Regencies.result(true,"受命管理本郡，三年后卸任")


func available(p: Person) -> Dictionary:
	var a:=camp(p)
	if a.is_empty() or not a.job.is_empty() or a.done<3 or p.gold<25 or not p.adult(w.today):
		return {}
	var c:Dictionary=w.by_id[a.at]
	var k:=w.ruler(c.holder)
	if k.id==w.player or not w.grant_problem(k,p,w.today).is_empty() or w.warfare.is_at_war(k.id):
		return {}
	for land in w.lands_of(k):
		if land.id!=w.realms[k.realm].capital and land.occupier=="":
			return land
	return {}


func settle(p: Person,events: Array) -> Dictionary:
	var c:=available(p)
	if c.is_empty():
		return Regencies.result(false,"须到有余地的和平领主处求封")
	var king:=w.ruler(c.holder)
	var out:=w.grant_county(king,c,p,w.today,events)
	if out.ok:
		p.gold-=25
		king.gold+=25
		s.seats.erase(post(p))
		s.camps.erase(p.id)
	return out


func daily(events: Array) -> void:
	for id in s.camps.keys():
		var p: Person=w.living.get(id)
		if p==null or w.is_landed(p):
			s.camps.erase(id)
			continue
		var a:Dictionary=s.camps[id]
		var j:Dictionary=a.job
		if j.is_empty() or w.today<j.arrival:
			continue
		if not j.landed:
			j.landed=true
			w.activities.roam.visit(p,j.to,w.today,events)
			a.at=j.to
		if w.today>=j.until:
			var task:Array=JOBS[int(j.kind)]
			var fee:int=9+3*int(a.level)+p.skill(task[1],w.today)/2
			p.gold+=fee
			p.prestige+=15
			a.done+=1
			a.job={}
			a.last=w.by_id[a.at].name+"    "+task[0]+"    获得 %d 金币"%fee
			s.merit[p.id]=int(s.merit.get(p.id,0))+10
			if p.id==w.player:
				events.append({"type":"ward_news","person":p.id,"text":a.last})


func monthly() -> void:
	for id in s.seats.keys():
		var x:Dictionary=s.seats[id]
		var q: Person=w.living.get(x.who)
		var c:Dictionary=w.by_id[id]
		if q==null or q.prisoner_of!="" or c.holder!=x.realm or q.realm!="" or (w.is_landed(q) and w.realm_of_person(q)!=x.realm):
			s.seats.erase(id)
			continue
		if w.today>=x.next:
			x.next+=YEAR
			var bonus:=clampi(ability(q)/3,1,6)
			c.control=minf(100,c.control+bonus)
			c.prosper=minf(100,c.prosper+1)
			w.land.refresh(c)
			q.gold+=3
			w.ruler(x.realm).gold+=bonus
			s.merit[q.id]=int(s.merit.get(q.id,0))+5
		if w.today>=x.until:
			s.seats.erase(id)


func kin(p:Person) -> Person:
	if p==null:
		return null
	if p.alive and not w.is_landed(p):
		return p
	var best:Person
	var score:=-1
	if p.house!="":
		for q:Person in w.living.values():
			if q.house!=p.house or w.is_landed(q) or q.prisoner_of!="" or q.hostage_of!="" or not camp(q).is_empty():
				continue
			var value:=(400 if p.id in [q.father,q.mother] else 0)+(200 if q.adult(w.today) else 0)+q.age(w.today)
			if value>score:
				best=q
				score=value
	return best


func road(p:Person,place:String) -> String:
	if w.by_id.has(place):
		return place
	var at:=w.activities.home(p)
	if w.by_id.has(at):
		return at
	for c in w.counties:
		if w.kingdom_of(c).id==p.homeland or c.folk==p.culture:
			return c.id
	return w.counties[0].id


func lose_camp(p:Person,events:Array) -> void:
	var old:=camp(p)
	if old.is_empty():
		return
	s.camps.erase(p.id)
	s.seats.erase(post(p))
	if w.player!=p.id:
		return
	var q:=kin(p)
	if q!=null and begin(q,old.at).ok:
		camp(q).level=old.level
		camp(q).done=old.done
		q.gold+=maxf(p.gold,0)
		events.append({"type":"camp_heir","person":q.id,"dead":p.id})
	else:
		events.append({"type":"camp_heir","person":"","dead":p.id})
