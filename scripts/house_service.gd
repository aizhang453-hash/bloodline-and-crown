class_name HouseService
extends RefCounted
## 家族庄园、委任官和冒险者的营地。官职有任期，只有真正获封的郡才能世袭。
const YEAR:=GameDate.YEAR_DAYS
const JOBS:=[["替商队带路","martial",20],["核对庄园账目","stewardship",25],["替两村调解","diplomacy",30]]
const Company:=preload("res://scripts/camp_company.gd")
const Patron:=preload("res://scripts/camp_patron.gd")
var company:Company
var patron:Patron
const Studies := preload("res://scripts/service_studies.gd")
var w: World
var studies: Studies
var s:={"books":{},"camps":{},"seats":{},"houses":{},"merit":{},"retired":{},"wings":{},
		"classes":{},"diplomas":{},"petitions":{}}

func _init(world: World) -> void:
	w=world
	studies=Studies.new(world)
	company=Company.new(world)
	patron=Patron.new(world)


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


const WINGS:={
	"library":["藏书楼","learning","进修少用 30 天，学识达 10 时评议 +1","book"],
	"stud":["牧马场","martial","异地进修最多省 4 金币，军事达 10 时评议 +1","banner"],
	"guest":["迎宾馆","diplomacy","本家荐举多 2 分，外交达 10 时评议 +1","throne"]
}


func has_wing(p: Person,kind: String) -> bool:
	return s.wings.get(p.house,[]).has(kind)


func wing_problem(h: Person,kind: String) -> String:
	if h==null or not WINGS.has(kind) or not h.alive or h.house=="" or h.prisoner_of!="":
		return "须由本家主持"
	if has_wing(h,kind):
		return "已经建成"
	if s.wings.get(h.house,[]).size()>=int(s.houses.get(h.house,0)):
		return "每级庄园可添建一处，请先扩建"
	return "需要 12 金币" if h.gold<12 else ""


func construct(h: Person,kind: String) -> Dictionary:
	var why:=wing_problem(h,kind)
	if why!="":
		return Regencies.result(false,why)
	h.gold-=12
	s.wings.get_or_add(h.house,[]).append(kind)
	return Regencies.result(true,"本家建成"+WINGS[kind][0])


func estate_score(p: Person) -> int:
	var score:=int(s.houses.get(p.house,0))
	for wing in s.wings.get(p.house,[]):
		if p.skill(WINGS[wing][1],w.today)>=10:
			score+=1
	return score


func disputed(at:String) -> bool:
	return w.orient!=null and w.orient.jp.d.get("holds",{}).has(at)


func no_appointment(at:String) -> bool:
	return disputed(at) or (w.orient!=null and w.orient.jp.dual.blocks(at))


func _eligible(lord: Person,q: Person) -> bool:
	if q==null or q==lord or not q.alive or not q.adult(w.today) or q.realm!="" or q.prisoner_of!="" or q.hostage_of!="":
		return false
	if lord.realm=="heian_court" and (w.orient.jp.defiance.in_charge(q) or w.orient.jp.dual.barred(q)):
		return false
	if post(q)!="" or not q.journey.is_empty() or w.east.travelling(q):
		return false
	if w.is_landed(q):
		return w.realm_of_person(q)==lord.realm
	return q.court=="" or q.court==w.council.key_of(lord)


func court(h: Person) -> Person:
	var rid:=w.realm_of_person(h)
	if rid=="" or not w.realms.has(rid) or w.government(h)!="administrative":
		return null
	return w.ruler(rid)


## 给出分项，让庄园、功绩和当地官署的取舍都可以预先看到。
func assessment(q: Person,at: String) -> Dictionary:
	var result:={"管理":q.skill("stewardship",w.today),"功绩":int(s.merit.get(q.id,0))/10,"家业":estate_score(q)}
	if w.orient.bureau(at):
		result.merge(w.orient.support(q))
	return result


func score(q: Person,at: String) -> int:
	return int(assessment(q,at).values().reduce(func(a:int,b:int)->int:return a+b,0))


func breakdown(q: Person,at: String) -> String:
	var marks:=assessment(q,at)
	var parts: Array[String]=[]
	for label in marks:
		if int(marks[label])>0 or label=="管理":
			parts.append(label+str(int(marks[label])))
	return "，".join(parts)


func opening(h: Person) -> String:
	var king:=court(h)
	if king==null:
		return ""
	for c in w.counties_of(king.realm):
		if not s.seats.has(c.id) and not no_appointment(c.id) and c.occupier=="" and not w.warfare.sieges.has(c.id):
			return c.id
	return ""


func eligible_kin(h: Person) -> Array:
	var king:=court(h)
	if king==null:
		return []
	var result:=[]
	for q:Person in studies.family(h):
		if _eligible(king,q) and h.house!="" and h.house==q.house:
			result.append(q)
	return result


## 行政制下，国主可公开择优。地方家主能自荐或推举自己的成年亲属。
func contest(h: Person,at: String,nominee: Person=null) -> Array:
	var king:=court(h)
	if king==null or not w.by_id.has(at) or w.by_id[at].holder!=king.realm or s.seats.has(at) or no_appointment(at):
		return []
	var list:=candidates(king)
	if nominee!=null:
		if not eligible_kin(h).has(nominee):
			return []
		if not list.has(nominee):
			list.append(nominee)
	var result:=[]
	for q:Person in list:
		var bonus:=(5 if has_wing(h,"guest") else 3) if q==nominee else 0
		result.append({"who":q.id,"score":score(q,at)+bonus,"bonus":bonus})
	result.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		return a.score>b.score if a.score!=b.score else a.who<b.who)
	return result


func contest_problem(h: Person,at: String,nominee: Person=null) -> String:
	var king:=court(h)
	if king==null or not h.alive or not h.adult(w.today) or h.prisoner_of!="" or king.prisoner_of!="":
		return "须成年并能参与行政朝廷评议"
	if not w.by_id.has(at) or w.by_id[at].holder!=king.realm or s.seats.has(at) or no_appointment(at) or w.by_id[at].occupier!="" or w.warfare.sieges.has(at):
		return "该地已无空缺或战乱未平"
	if nominee==null:
		return "" if h==king else "请选择本家人选"
	if not eligible_kin(h).has(nominee):
		return "本家人选不能赴任"
	if s.petitions.get(h.house,0)>w.today:
		return GameDate.text(int(s.petitions[h.house]))+"后可再举荐"
	return "须有 15 威望" if h.prestige<15 else ""


func compete(h: Person,at: String,nominee: Person,winner: String) -> Dictionary:
	var why:=contest_problem(h,at,nominee)
	if why!="":
		return Regencies.result(false,why)
	var list:=contest(h,at,nominee)
	if list.is_empty() or list[0].who!=winner:
		return Regencies.result(false,"候选名次有变，请重新评议")
	if nominee!=null:
		h.prestige-=15
		s.petitions[h.house]=w.today+YEAR
	var q:Person=w.living[winner]
	var outcome:=_install(court(h),at,q)
	if nominee!=null and nominee!=q:
		outcome.text=nominee.name+"落选，"+outcome.text
	return outcome


func candidates(p: Person) -> Array:
	var result:=[]
	for q:Person in w.regency.council(p)+w.vassals_of(p)+w.household.at_court(p)+w.legal_children(p):
		if _eligible(p,q) and not result.has(q):
			result.append(q)
	result.sort_custom(func(a:Person,b:Person)->bool:return ability(a)>ability(b))
	return result


func ability(p: Person) -> int:
	return p.skill("stewardship",w.today)+int(s.merit.get(p.id,0))/10+estate_score(p)


func appoint(p: Person,id: String,q: Person) -> Dictionary:
	if p.realm=="" or w.government(p)!="administrative" or not w.by_id.has(id) or w.by_id[id].holder!=p.realm or s.seats.has(id) or not candidates(p).has(q):
		return Regencies.result(false,"该郡或人选已不可用")
	return _install(p,id,q)


func _install(p:Person,id:String,q:Person) -> Dictionary:
	if p.realm=="heian_court" and (w.orient.jp.dual.blocks(id) or w.orient.jp.dual.barred(q)):
		return Regencies.result(false,"行朝与京都尚未议和，暂不能派任")
	if disputed(id) or (p.realm=="heian_court" and w.orient.jp.defiance.in_charge(q)):
		return Regencies.result(false,"国府正在争夺，暂不能派任")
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
	var arrival:=w.today+company.days(p,ticks)
	a.job={"to":to,"kind":which,"arrival":arrival,"until":arrival+job[2],"landed":false}
	return Regencies.result(true,"已接受委托")


func service(p: Person) -> Dictionary:
	var a:=camp(p)
	if a.is_empty() or not a.job.is_empty() or a.done<1 or s.seats.has(a.at) or no_appointment(a.at) or post(p)!="" or p.prisoner_of!="" or not p.adult(w.today):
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
		if land.id!=w.realms[k.realm].capital and land.occupier=="" and not disputed(land.id):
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
		company.settle(p,camp(p))
		s.camps.erase(p.id)
	return out


func daily(events: Array) -> void:
	for id in s.camps.keys():
		var p: Person=w.living.get(id)
		var a:Dictionary=s.camps[id]
		if p==null or w.is_landed(p):
			patron.cancel(a,p,events)
			if p!=null:
				company.settle(p,a)
			s.camps.erase(id)
			continue
		var j:Dictionary=a.job
		if j.is_empty():
			continue
		if j.kind==-2:
			patron.day(a,p,events)
			continue
		if w.today<j.arrival:
			continue
		if not j.landed:
			j.landed=true
			w.activities.roam.visit(p,j.to,w.today,events)
			a.at=j.to
		if j.kind==-1:
			a.job={}
			if not j.get("back",false):
				a.last="全营抵达"+w.by_id[a.at].name
			if j.get("guest",false):
				s.camps.erase(id)
			if p.id==w.player:
				events.append({"type":"ward_news","person":p.id,"text":"全营抵达"+w.by_id[a.at].name})
			continue
		if w.today>=j.until:
			var task:Array=JOBS[int(j.kind)]
			var fee:int=9+3*int(a.level)+p.skill(task[1],w.today)/2+company.bonus(p,int(j.kind))
			p.gold+=fee
			p.prestige+=15
			a.done+=1
			a.job={}
			a.last=w.by_id[a.at].name+"    "+task[0]+"    获得 %d 金币"%fee
			s.merit[p.id]=int(s.merit.get(p.id,0))+10
			if p.id==w.player:
				events.append({"type":"ward_news","person":p.id,"text":a.last})


func monthly(events: Array = []) -> void:
	if not s.classes.is_empty():
		studies.monthly(events)
	for id in s.seats.keys():
		var x:Dictionary=s.seats[id]
		var q: Person=w.living.get(x.who)
		var c:Dictionary=w.by_id[id]
		if q==null or q.prisoner_of!="" or c.holder!=x.realm or q.realm!="" or (w.is_landed(q) and w.realm_of_person(q)!=x.realm):
			s.seats.erase(id)
			continue
		if x.realm=="heian_court" and w.orient.jp.d.get("terms",{}).get(q.id,{}).get("at","")==id:
			continue
		if w.today>=x.next:
			x.next+=YEAR
			var bonus:=clampi(score(q,id)/3,1,6)
			c.control=minf(100,c.control+bonus)
			c.prosper=minf(100,c.prosper+1)
			w.land.refresh(c)
			q.gold+=3
			w.ruler(x.realm).gold+=bonus
			s.merit[q.id]=int(s.merit.get(q.id,0))+5
			if w.orient.bureau(id) and c.occupier=="":
				w.orient.record(q)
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
			if Succession._moved(w,p,q):
				continue
			var value:=(400 if w.legal_child(p,q) else 0)+(200 if q.adult(w.today) else 0)+q.age(w.today)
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
	s.seats.erase(post(p))
	s.classes.erase(p.id)
	var old:=camp(p)
	if old.is_empty():
		return
	patron.cancel(old,p,events)
	s.camps.erase(p.id)
	if w.player!=p.id:
		return
	var q:=kin(p)
	if q!=null and begin(q,old.at).ok:
		camp(q).level=old.level
		camp(q).done=old.done
		for key in ["stores","crew","roles","forage"]:
			if old.has(key):
				camp(q)[key]=old[key]
		if w.steppe.s.refuge.has(p.id):
			w.steppe.s.refuge[q.id] = w.steppe.s.refuge[p.id]
			w.steppe.s.refuge.erase(p.id)
		q.gold+=maxf(p.gold,0)
		events.append({"type":"camp_heir","person":q.id,"dead":p.id})
	else:
		events.append({"type":"camp_heir","person":"","dead":p.id})
