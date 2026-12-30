extends RefCounted
## 波斯的局势与各家立场分开计算。局势只影响本地施政，不替参战者媾和。
const Diplomas:=preload("res://scripts/persian_diplomas.gd")
const YEAR:=GameDate.YEAR_DAYS
const LIMIT:=12
const DELAY:=90
const NAMES:={"unrest":"动荡","stable":"安定"}
const SIDES:={"court":"朝廷","local":"自立","pact":"互保"}
var w:World
var office:Diplomas


func _init(world:World) -> void:
	w=world
	office=Diplomas.new(world)


func state() -> Dictionary:
	return w.east.s.rivalry


func ongoing() -> bool:
	return "persia" in w.atlas.ids and w.east.s.ending==""


func native(rid:String) -> bool:
	if not w.realms.has(rid):
		return false
	var at:String=w.realms[rid].get("capital","")
	return w.by_id.has(at) and w.by_id[at].get("group","")=="波斯" and w.by_id[at].holder==rid


func stable() -> bool:
	return state().phase=="stable"


func next_phase() -> String:
	return "unrest" if stable() else "stable"


func cost(key:String) -> int:
	var normal:int={"canal":20,"study":15,"local":30,"pact":20,"court":10}.get(key,0)
	if ongoing():
		if stable() and key in ["canal","study","pact"]:
			return normal-5
		if not stable() and key=="local":
			return normal-10
	return normal


func favor(key:String,points:int) -> void:
	if ongoing() and w.east.END.has(key):
		w.east.s.progress[key]=clampi(int(w.east.s.progress[key])+points,0,120)


func note(line:String) -> void:
	state().notes.push_front([w.today,line])
	state().notes.resize(mini(16,state().notes.size()))
	w.east.record(line)


## 正数促成安定，负数加剧动荡。预告期间仍计算反向行动。
func shift(calm:int,why:String) -> void:
	if not ongoing() or calm==0:
		return
	var s:=state()
	var before:=int(s.meter)
	s.meter=clampi(before+(-calm if stable() else calm),0,LIMIT)
	var moved:int=s.meter-before
	if moved==0:
		return
	var line:=why+"，转向%s %+d"%[NAMES[next_phase()],moved]
	if s.meter==LIMIT and s.due==0:
		s.due=w.today+DELAY
		line+="，九十日后再定"
	elif s.meter<LIMIT and s.due>0:
		s.due=0
		line+="，原定转期取消"
	note(line)


func player_here() -> bool:
	return w.me()!=null and native(w.realm_of_person(w.me()))


func daily(ev:Array) -> void:
	var s:=state()
	if not s.patents.is_empty():
		office.settle(ev)
	if not s.mail.is_empty():
		office.deliver(ev)
	if not ongoing() or s.due==0:
		return
	if s.meter<LIMIT:
		s.due=0
		return
	if s.announced!=s.due:
		s.announced=s.due
		if player_here():
			ev.append({"type":"ward_news","person":w.player,"text":"波斯或于 "+GameDate.text(s.due)+" 转向"+NAMES[next_phase()]})
	if w.today<int(s.due):
		return
	s.phase=next_phase()
	s.since=w.today
	s.meter=0
	s.due=0
	var line: String="波斯转入"+NAMES[s.phase]+("，治水、延师与互保花费降低" if stable() else "，地方自署官员所需威望降低")
	note(line)
	ev.append({"type":"persian_phase","person":w.player if player_here() else "","text":line})


func policy(p:Person,key:String) -> void:
	if not ongoing():
		return
	var change:int={"local":-4,"court":4,"pact":3,"canal":2,"study":1}[key]
	shift(change,w.realm_name(p.realm)+w.east.ACT[key])


func yearly(country:Dictionary) -> void:
	if not ongoing():
		return
	for id in state().gifts.keys():
		if int(state().gifts[id])<=w.today:
			state().gifts.erase(id)
	var affected:=0
	var at_war:=0
	for rid in country:
		if not native(rid):
			continue
		affected+=1
		if w.warfare.is_at_war(w.ruler(rid).id):
			at_war+=1
	if affected<2:
		return
	if at_war==0:
		shift(1,"岁首诸家无战事")
	elif at_war>=2:
		shift(-1,"岁首多家仍在交战")


## 扩图后郡数增加。进度按实际持地比例及支持家数积累。
func gain(key:String,seats:int,count:int,total:int) -> int:
	if count==0 or total==0:
		return 0
	var bonus:=0
	if (stable() and key in ["court","pact"]) or (not stable() and key=="local"):
		bonus=2
	return count+int(3.0*seats/total)+bonus


func gift(a:Person,b:Person) -> void:
	if not ongoing() or a==b or not native(a.realm) or not native(b.realm):
		return
	var first:String=w.east.s.oaths.get(a.realm,"")
	var second:String=w.east.s.oaths.get(b.realm,"")
	if first=="" or second=="" or first==second:
		return
	var pair:=office.pair(a.realm,b.realm)
	if int(state().gifts.get(pair,0))>w.today:
		return
	state().gifts[pair]=w.today+3*YEAR
	favor("pact",2)
	note(a.name+"向异议的"+b.name+"赠礼，互保声势 +2")
	shift(1,"两家以礼释嫌")


func conflict(war:Dictionary,result:String,ra:String,rd:String) -> void:
	if result=="invalid" or not native(rd):
		return
	if not war.has("f") and result=="start":
		office.rupture(ra,rd)
	if not ongoing():
		return
	if war.has("f"):
		if war.cb in ["landing","peasants"]:
			return
		if result=="start":
			shift(-4,w.realm_name(rd)+"陷入内战")
		elif result=="attacker":
			shift(-3,w.realm_name(rd)+"向派系让步")
			favor("pact",3)
		elif result=="defender":
			shift(3,w.realm_name(rd)+"平定叛乱")
		return
	var at:=String(war.get("target","")).trim_prefix("county:")
	if ra==rd or not native(ra) or not w.by_id.has(at) or w.by_id[at].get("group","")!="波斯":
		return
	if result=="start":
		shift(-3,w.realm_name(ra)+"进攻"+w.by_id[at].name)
	elif result=="white":
		if w.east.s.oaths.get(ra,"")!=w.east.s.oaths.get(rd,""):
			favor("pact",5)
			note("异议两家白和，互保声势 +5")
		shift(3,"双方议和罢兵")
	elif result in ["attacker","defender"]:
		var winner:=ra if result=="attacker" else rd
		favor(w.east.s.oaths.get(winner,""),3)
		shift(3,w.realm_name(winner)+"赢得战事")


func caliph_died(p:Person) -> void:
	if p.realm!="abbasid" or not ongoing() or not native(p.realm):
		return
	shift(-5,"哈里发去世")
	favor("pact",3)
