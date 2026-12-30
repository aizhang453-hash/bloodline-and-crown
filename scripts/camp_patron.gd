extends RefCounted
## 朝廷聘约。签约时暂存聘金，办完才给受聘人。出发地、东家、约定语言和行期都写入存档。
const TERMS:={"verse":["撰写颂辞",30,8,6],"read":["入廷讲读",180,16,10]}
const YEAR:=GameDate.YEAR_DAYS
var w:World


func _init(world:World)->void:
	w=world


func record(k:Person)->Dictionary:
	return w.service.s.books.get(k.id,{}) if k!=null else {}


func language(k:Person,kind:String)->String:
	return Cultures.language_of(k.culture) if kind=="verse" else w.hall.speech.current(k)


func learned(p:Person)->int:
	return p.skill("learning",w.today)+w.service.company.strength(p,"scribe")/2


func qualified(p:Person,lang:String,kind:String)->String:
	var q:=w.service.company.officer(p,"scribe")
	if not Cultures.speaks(p,lang) and (q==null or not Cultures.speaks(q,lang)):
		return "须由本人或掌书通晓"+Cultures.LANGUAGES.get(lang,"当地话")
	if learned(p)<TERMS[kind][3]:
		return "学识须达 %d，掌书可帮忙"%TERMS[kind][3]
	return ""


func host_problem(k:Person,at:String)->String:
	if k==null or not k.alive or k.realm=="" or not w.by_id.has(at) or w.by_id[at].holder!=k.realm or w.ruler(k.realm)!=k:
		return "东家已不掌管此地"
	if not k.adult(w.today) or k.prisoner_of!="" or k.hostage_of!="":
		return "东家须成年且自由"
	if w.by_id[at].occupier!="" or w.warfare.sieges.has(at):
		return "当地遭围或被占"
	return ""


func problem(k:Person,p:Person,at:String,origin:String,kind:String)->String:
	if kind not in TERMS or not w.by_id.has(origin):
		return "聘约有误"
	var why:=host_problem(k,at)
	if why!="":
		return why
	if w.by_id[origin].occupier!="" or w.warfare.sieges.has(origin):
		return "来客所处的地方遭围或被占"
	var old:=record(k)
	if old.get("active",false):
		return "东家已有聘约"
	if old.get("next",0)>w.today:
		return GameDate.text(int(old.next))+"后可再议"
	if k.gold<TERMS[kind][2]:
		return "东家须备 %d 金币"%TERMS[kind][2]
	if p!=null:
		var g:=w.service.company
		why=g.ready(p)
		if why!="":
			return why
		if w.service.camp(p).at!=origin:
			return "营地已经迁走"
		why=qualified(p,language(k,kind),kind)
		if why!="":
			return why
		if (k.id!=w.player and k.opinion_of(p).total < -35) or (p.id!=w.player and p.opinion_of(k).total < -35):
			return "彼此不信任，未能谈妥"
	var trip:=w.service.company.route(p,origin,at,kind=="read")
	if trip.is_empty():
		return "道路不通"
	if int(trip.food)>w.service.company.stock(w.service.camp(p)):
		return "须备 %d 份口粮"%trip.food
	return ""


func commission(k:Person,p:Person,at:String,origin:String,kind:String,story:="")->Dictionary:
	var why:=problem(k,p,at,origin,kind)
	if why!="":
		return Regencies.result(false,why)
	var terms:Array=TERMS[kind]
	var lang:=language(k,kind)
	var guest:=p==null
	if guest:
		# 先确认有钱、有路且已经应允，才登记受聘的行脚文士。
		var c:Dictionary=w.by_id[origin]
		p=w.make_noble(c.folk,w.rng.randi_range(0,1)==1,w.rng.randi_range(26,49),w.today,c.rite)
		p.homeland=w.kingdom_of(c).id
		p.base_skills.learning=18
		p.education={"skill":"learning","level":3}
		if not Cultures.speaks(p,lang):
			p.tongues.append(lang)
		w._register(p)
		w.service.begin(p,origin)
	var a:=w.service.camp(p)
	var trip:=w.service.company.route(p,origin,at,kind=="read")
	var arrival:int=w.today+int(trip.days)
	var due:int=arrival+int(terms[1])
	k.gold-=int(terms[2])
	a.stores=w.service.company.stock(a)-int(trip.food)
	a.job={"kind":-2,"task":kind,"host":k.id,"origin":origin,"to":at,"lang":lang,"fee":int(terms[2]),
		"arrival":arrival,"until":due,"landed":origin==at,"return":int(trip.days) if kind=="read" else 0,
		"story":story,"guest":guest}
	var line:String=p.name+"应聘到"+w.by_id[at].name+terms[0]+"，"+GameDate.text(due)+"交差"
	w.service.s.books[k.id]={"who":p.id,"active":true,"line":line,"kind":kind,"next":w.today+YEAR}
	return Regencies.result(true,line)


func manual(k:Person,p:Person,at:String,origin:String,kind:String)->Dictionary:
	if w.me()==null or w.me() not in [k,p] or (p!=null and w.me()!=p):
		return Regencies.result(false,"经办人已变")
	if p==null:
		if k.realm=="" or w.realms[k.realm].capital!=at or origin!=at:
			return Regencies.result(false,"须在本廷延请")
	elif k==null or (at!=origin and (not w.service.camp(p).get("ties",{}).has(k.id) or k.realm=="" or w.realms[k.realm].capital!=at)):
		return Regencies.result(false,"须有往来的东家引荐")
	return commission(k,p,at,origin,kind)


func _end(a:Dictionary,p:Person,why:String,events:Array)->void:
	var j:Dictionary=a.job
	var k:Person=w.people.get(j.host)
	var book:=record(k)
	var name:String=p.name if p!=null else "受聘人"
	var label:String=TERMS[j.task][0]
	var success:=why=="" and p!=null
	var line:String
	if success:
		p.gold+=int(j.fee)
		p.prestige+=15
		a.done+=1
		w.service.s.merit[p.id]=int(w.service.s.merit.get(p.id,0))+10
		var benefit:="东家获得 25 威望"
		if j.task=="verse":
			k.prestige+=25
		else:
			w.lifestyle.add_xp(k,"learning",200,w.today,events)
			benefit="东家获得 200 学识经验"
		var scribe:=w.service.company.officer(p,"scribe")
		if scribe!=null:
			w.lifestyle.add_xp(scribe,"learning",75,w.today,events)
			scribe.remember(p.id,"一同赴聘",10,w.today+2*YEAR,true)
		k.remember(p.id,"如约交差",15,w.today+3*YEAR,true)
		p.remember(k.id,"厚待宾客",10,w.today+3*YEAR,true)
		a.get_or_add("ties",{})[k.id]={"day":w.today,"kind":j.task,"help":true}
		line=name+("献上颂辞" if j.task=="verse" else "讲读期满")+"，收取 %d 金币。"%int(j.fee)+benefit
	else:
		if k!=null and k.alive:
			k.gold+=int(j.fee)
		line=label+"中止，"+why+("。聘金已退" if k!=null and k.alive else "")
	book.active=false
	book.line=line
	if j.story!="":
		for e in w.chronicle.entries:
			if e.id==j.story:
				e.choice+="。"+line
				break
	a.job={}
	a.last=line
	if k==w.me() or (p!=null and p==w.me()):
		events.append({"type":"ward_news","person":w.player,"text":line})
	if p==null or not p.alive or w.is_landed(p):
		return
	if j.landed and j.get("return",0)>0 and p.prisoner_of=="" and p.hostage_of=="":
		var day:=w.today+int(j["return"])
		a.job={"kind":-1,"to":j.origin,"arrival":day,"until":day,"landed":false,"back":true,"guest":j.guest}
	elif j.guest:
		if success:
			p.court=w.council.key_of(k)
			p.guest_until=w.today+90
		w.service.s.camps.erase(p.id)


func cancel(a:Dictionary,p:Person,events:Array)->void:
	if int(a.get("job",{}).get("kind",0))==-2:
		_end(a,p,"受聘人已离营",events)


func day(a:Dictionary,p:Person,events:Array)->void:
	var j:Dictionary=a.job
	var k:Person=w.living.get(j.host)
	var why:=host_problem(k,j.to)
	if why=="" and (p.prisoner_of!="" or p.hostage_of!="" or not p.journey.is_empty()):
		why="受聘人无法继续当差"
	if why!="":
		_end(a,p,why,events)
		return
	if w.today<j.arrival:
		return
	if not j.landed:
		j.landed=true
		a.at=j.to
		w.activities.roam.visit(p,j.to,w.today,events)
	if w.today>=j.until:
		_end(a,p,qualified(p,j.lang,j.task),events)


func aid_problem(p:Person,k:Person)->String:
	var g:=w.service.company
	var why:=g.ready(p)
	if why!="":
		return why
	var a:=w.service.camp(p)
	why=host_problem(k,a.at)
	if why!="":
		return "须在这位东家的辖地"
	if not a.get("ties",{}).get(k.id,{}).get("help",false):
		return "办完下次聘约再来"
	if k.gold<2 or k.opinion_of(p).total<0:
		return "东家无力或不愿接济"
	if g.stock(a)>=g.capacity(a):
		return "粮袋已满"
	return ""


func request(p:Person,k:Person)->Dictionary:
	var why:=aid_problem(p,k)
	if why!="":
		return Regencies.result(false,why)
	var a:=w.service.camp(p)
	var n:=mini(14,w.service.company.capacity(a)-w.service.company.stock(a))
	k.gold-=2
	a.stores=w.service.company.stock(a)+n
	a.ties[k.id].help=false
	k.remember(p.id,"托我接济",-8,w.today+YEAR,true)
	return Regencies.result(true,k.name+"资助了 %d 份口粮"%n)
