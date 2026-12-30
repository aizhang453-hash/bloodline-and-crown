class_name EasternAffairs
extends RefCounted
## 政争看实际持地和各家表态。战事仍由原来的宣战与议和系统处理。
const YEAR := GameDate.YEAR_DAYS
const Struggle:=preload("res://scripts/persian_struggle.gd")
var struggle:Struggle
const END := {"court":"复定总督","local":"诸侯自立","pact":"诸家盟约"}
const ACT := {"court":"奉诏纳贡","local":"自署官员","pact":"倡议互保","canal":"疏浚水渠","study":"邀请学者"}
var w: World
var s := {"year":867,"oaths":{"abbasid":"court","tahirid":"court","alavid":"local","saffarid":"local","samanid":"pact"},
	"next":{},"log":[],"progress":{"court":0,"local":0,"pact":0},"ending":"","envoys":[],"reports":{},
	"rivalry":{"phase":"unrest","meter":0,"since":0,"due":0,"announced":0,"month":-1,"notes":[],"gifts":{},
		"serial":0,"mail":{},"patents":{},"issued":{},"cool":{}}}


func _init(world: World) -> void:
	w=world
	struggle=Struggle.new(world)
	s.rivalry.since=GameDate.to_day(867,1,1)


func load_state(state: Dictionary) -> void:
	s.merge(state.duplicate(true),true)


func local_land() -> Array:
	return w.counties.filter(func(c: Dictionary)->bool:return c.get("group","")=="波斯")


func actors() -> Dictionary:
	var result:={}
	for c in local_land():
		result[c.holder]=result.get(c.holder,0)+1
	return result


func capital(p: Person) -> String:
	if p!=null and p.alive and w.is_landed(p):
		return w.activities.home(p)
	return ""


func controls(rid: String) -> bool:
	var id:=capital(w.ruler(rid)) if w.realms.has(rid) else ""
	return w.by_id.has(id) and w.by_id[id].get("group","")=="波斯"


func record(line: String) -> void:
	s.log.push_front([w.today,line])
	s.log.resize(mini(18,s.log.size()))


func reason(p: Person, key: String) -> String:
	if p==null or p.realm=="" or not controls(p.realm) or w.ruler(p.realm)!=p or not ACT.has(key):
		return "须在波斯一带独立执政"
	if not p.adult(w.today) or p.prisoner_of!="":
		return "须成年且自由"
	var due:=int(s.next.get(p.realm,0))
	if due>w.today:
		return GameDate.text(due)+"后再议"
	if END.has(key) and s.ending!="":
		return "大局已定"
	if key=="court" and not w.realms.has("abbasid"):
		return "哈里发已失国"
	if p.realm=="abbasid" and key=="local":
		return "本朝不能自立"
	if key in ["local","pact"] and struggle.office.pledged(p.realm):
		return "已约定纳贡，须先交还敕书"
	if key=="pact" and w.warfare.is_at_war(p.id):
		return "须先平息战事"
	var bill:=struggle.cost(key)
	if key in ["local","pact"] and p.prestige<bill:
		return "需要 %d 威望"%bill
	if key in ["canal","study","court"] and p.gold<bill:
		return "需要 %d 金币"%bill
	return ""


func act(p: Person,key: String) -> Dictionary:
	var why:=reason(p,key)
	if why!="":
		return Regencies.result(false,why)
	var c: Dictionary=w.by_id[capital(p)]
	if END.has(key):
		s.oaths[p.realm]=key
		struggle.favor(key,4)
	match key:
		"court":
			p.gold-=10
			p.prestige+=18
			var q:=w.ruler("abbasid")
			if q!=p:
				q.gold+=10
				q.remember(p.id,"奉诏纳贡",15,w.today+5*YEAR,true)
			else:
				p.piety+=10
		"local":
			p.prestige-=struggle.cost(key)
			for v: Person in w.vassals_of(p):
				v.remember(p.id,"本地任官",12,w.today+5*YEAR,true)
			c.control=minf(100,c.control+10)
		"pact":
			p.prestige-=struggle.cost(key)
			for rid in actors():
				if rid!=p.realm and s.oaths.get(rid)=="pact":
					w.ruler(rid).remember(p.id,"倡议互保",20,w.today+8*YEAR,true)
			p.add_stress(-10)
		"canal":
			p.gold-=struggle.cost(key)
			c.prosper=minf(100,c.prosper+6)
			c.control=minf(100,c.control+8)
			w.land.refresh(c)
		"study":
			p.gold-=struggle.cost(key)
			p.piety+=30
			p.base_skills.learning=int(p.base_skills.get("learning",0))+1
	s.next[p.realm]=w.today+3*YEAR
	record(w.realm_name(p.realm)+"    "+ACT[key])
	struggle.policy(p,key)
	return Regencies.result(true,ACT[key]+"，三年后再议")


func supports(rid: String,key: String) -> bool:
	if not struggle.native(rid) or s.oaths.get(rid,"")!=key or not END.has(key):
		return false
	if key=="pact":
		return not w.warfare.is_at_war(w.ruler(rid).id)
	return key!="court" or w.realms.has("abbasid")


func resolve(country: Dictionary) -> void:
	if s.ending!="":
		return
	var seats:={"court":0,"local":0,"pact":0}
	var count:={"court":0,"local":0,"pact":0}
	for rid in country:
		var key:String=s.oaths.get(rid,"")
		if not supports(rid,key):
			continue
		seats[key]+=country[rid]
		count[key]+=1
	var total:=local_land().size()
	for key in seats:
		var gain:=struggle.gain(key,seats[key],count[key],total)
		s.progress[key]=clampi(int(s.progress[key])+gain if gain>0 else int(s.progress[key])-3,0,120)
	if w.today<w.start_day+10*YEAR:
		return
	for key in END:
		if int(s.progress[key])<80 or int(seats[key])*2<=total or (key=="pact" and count[key]<3):
			continue
		s.ending=key
		s.rivalry.due=0
		record(END[key]+"    大局已定")
		for rid in country:
			if supports(rid,key):
				w.ruler(rid).prestige+=100
		return


func travel(p: Person,to: String) -> int:
	var home:=capital(p)
	if not w.by_id.has(home) or not w.by_id.has(to) or w.by_id[to].get("sheet",0)==w.by_id[home].get("sheet",0):
		return 0
	var days:=w.warfare.days_between(home,to)
	return ceili(days) if is_finite(days) else 0


func send(p: Person,to: String) -> Dictionary:
	var days:=travel(p,to)
	if days<1 or p.gold<10 or p.prisoner_of!="" or travelling(p):
		return Regencies.result(false,"现在不能派遣使者")
	p.gold-=10
	s.envoys.append({"who":p.id,"home":capital(p),"to":to,"arrive":w.today+days,"back":w.today+2*days,"met":false})
	return Regencies.result(true,"使者出发，预定"+GameDate.text(w.today+2*days)+"归来")


func travelling(p: Person) -> bool:
	return s.envoys.any(func(x:Dictionary)->bool:return x.who==p.id)


func daily(ev: Array) -> void:
	for x in s.envoys.duplicate():
		var p: Person=w.living.get(x.who)
		if p==null or not w.by_id.has(x.to):
			s.envoys.erase(x)
			continue
		var c: Dictionary=w.by_id[x.to]
		if not x.met and w.today>=x.arrive:
			x.met=true
			var q:=w.ruler(c.holder)
			q.remember(p.id,"长途来使",20,w.today+5*YEAR,true)
			w.cultures.bump(p.culture,q.culture,3)
			w.bonds.pair(p,q,"visit","使者抵达"+c.name,w.today)
		if w.today>=x.back:
			p.prestige+=25
			s.reports[p.id]=[w.today,c.name]
			s.envoys.erase(x)
			if w.player==p.id:
				ev.append({"type":"ward_news","person":p.id,"text":"出使"+c.name+"的使者归来，威望 +25"})


func monthly(ev: Array) -> void:
	if "persia" not in w.atlas.ids:
		return
	var date:=GameDate.from_day(w.today)
	var year:=int(date[0])
	var month:=year*12+int(date[1])
	if month!=int(s.rivalry.month):
		s.rivalry.month=month
		struggle.office.clear_expired()
		struggle.daily(ev)
		if date[1]==4 and struggle.ongoing():
			struggle.office.independent_action(ev,year)
	if s.ending!="":
		return
	if year<=int(s.year):
		return
	s.year=year
	var owners:=actors()
	struggle.yearly(owners)
	for rid in owners:
		var p:=w.ruler(rid)
		if p.id==w.player or not controls(rid) or struggle.office.pledged(rid):
			continue
		var side:String=s.oaths.get(rid,"")
		var aim:=side
		if rid=="abbasid":
			aim="court" if side=="" else side
		elif not struggle.native("abbasid") or w.warfare.hostile(p.id,w.ruler("abbasid").id):
			aim="local"
		elif side=="":
			aim="local" if p.has_trait("ambitious") or not struggle.stable() else "pact"
		elif side=="court" and p.has_trait("ambitious") and p.opinion_of(w.ruler("abbasid")).total < -35:
			aim="local"
		if side!=aim:
			act(p,aim)
	resolve(owners)
	if s.ending!="" and w.me()!=null:
		ev.append({"type":"ward_news","person":w.player,"text":"波斯局势    "+END[s.ending]})
