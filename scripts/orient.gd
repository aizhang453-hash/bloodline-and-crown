class_name EasternCourts
extends RefCounted
var w:World
var central_count := 0
## 地区制度锚定各地朝廷，改朝、分裂后重新核对实际领有者。
const YEAR:=GameDate.YEAR_DAYS
const SEATS:={"changan":"中原","heian":"日本","seorabeol":"新罗","taihe":"南诏","harihara":"真腊","sanggyeong":"渤海"}
const PROJECTS:={
	"changan":["疏浚漕渠","三地繁荣 +3，天命 +6",["yangzhou","bianzhou","changan"]],
	"heian":["主持歌会","廷臣好感 +10，朝廷声望 +12",["heian"]],
	"seorabeol":["整修海港","金海与金城繁荣 +3，取得 25 威望",["silla_port","seorabeol"]],
	"taihe":["守护山道","洱海、滇池各郡掌控 +10",["taihe","shanchan","yongchang","yinsheng"]],
	"harihara":["营建蓄水池","洞里萨周边繁荣 +3，庙城影响 +12",["harihara","west_lake","sambor"]],
	"sanggyeong":["开设驿站","四府掌控 +10，取得 25 威望",["sanggyeong","seogyeong","donggyeong","namgyeong"]]}
var s:={"mandate":"tang","authority":62,"annual":-1,"scores":{},"next":{},"works":{},"favor":{},"regent":{},"influence":30,"court":40,"ports":{},"news":[]}


func _init(world:World) -> void:
	w=world
	for c in w.counties:
		if w.kingdom_of(c).id in ["guannei","hebei","jiangnan","lingnan"]:
			central_count+=1


func owns(p:Person,at:String) -> bool:
	return p!=null and p.alive and p.realm!="" and w.by_id.has(at) and w.by_id[at].holder==p.realm


func central(rid:String) -> Array:
	return w.counties_of(rid).filter(func(c:Dictionary)->bool:return w.kingdom_of(c).id in ["guannei","hebei","jiangnan","lingnan"])


func status() -> String:
	if s.mandate=="":
		return "诸镇竞逐"
	return "朝局安定" if s.authority>=70 else ("藩镇坐大" if s.authority<40 else "朝野相持")


func news(line:String,events:Array) -> void:
	s.news.push_front(GameDate.text(w.today)+"    "+line)
	s.news.resize(mini(s.news.size(),24))
	events.append({"type":"ward_news","person":w.player,"text":line})


func claim(p:Person,events:Array) -> Dictionary:
	if s.mandate!="" or not owns(p,"changan") or central(p.realm).size()*2<=central_count or p.prestige<150 or not p.adult(w.today) or w.warfare.is_at_war(p.id):
		return Regencies.result(false,"须天命无主、统领长安与中原过半地区、成年、和平且有 150 威望")
	s.mandate=p.realm
	s.authority=55
	w.realms[p.realm].government="administrative"
	w.realms[p.realm].title=w.house_name(p.house).trim_suffix("家族")+"朝皇帝"
	news(p.name+"在长安受命，重建朝廷",events)
	return Regencies.result(true,"新朝受命")


func examine(p:Person) -> Dictionary:
	if not owns(p,"changan") or w.government(p)!="administrative" or w.today<s.next.get("exam",0) or p.gold<10 or p.prisoner_of!="":
		return Regencies.result(false,"长安朝廷每三年可开科一次，需 10 金币")
	var list:=w.service.candidates(p)
	if list.is_empty():
		return Regencies.result(false,"暂无应试者")
	p.gold-=10
	s.next.exam=w.today+3*YEAR
	s.scores.clear()
	for q:Person in list:
		s.scores[q.id]=q.skill("learning",w.today)*2+q.skill("stewardship",w.today)+int(w.service.s.merit.get(q.id,0))/5
	var top:=ranking()
	for i in mini(3,top.size()):
		var q:Person=top[i]
		w.service.s.merit[q.id]=int(w.service.s.merit.get(q.id,0))+30-10*i
		q.remember(p.id,"开科取士",15,w.today+3*YEAR,true)
	return Regencies.result(true,"榜首    "+top[0].name+"，可赴行省任职")


func ranking() -> Array:
	var list:=[]
	for id in s.scores:
		if w.living.has(id):
			list.append(w.living[id])
	list.sort_custom(func(a:Person,b:Person)->bool:return s.scores[a.id]>s.scores[b.id])
	return list


func build(p:Person,id:String) -> Dictionary:
	if not PROJECTS.has(id) or not owns(p,id) or w.today<s.next.get(id,0) or p.gold<12 or p.prisoner_of!="" or w.by_id[id].occupier!="":
		return Regencies.result(false,"须持有当地治所、备 12 金币，每年一次")
	p.gold-=12
	s.next[id]=w.today+YEAR
	s.works[id]=int(s.works.get(id,0))+1
	for at in PROJECTS[id][2]:
		if owns(p,at):
			var c:Dictionary=w.by_id[at]
			if id in ["taihe","sanggyeong"]:
				c.control=minf(100,c.control+10)
			elif id!="heian":
				c.prosper=minf(100,c.prosper+3)
			w.land.refresh(c)
	match id:
		"changan":
			if p.realm==s.mandate:
				s.authority=mini(100,s.authority+6)
		"heian":
			s.court=mini(100,s.court+12)
			for q:Person in w.service.candidates(p):
				q.remember(p.id,"平安京歌会",10,w.today+YEAR,true)
		"harihara":
			s.influence=mini(100,s.influence+12)
		"sanggyeong","seorabeol":
			p.prestige+=25
	return Regencies.result(true,PROJECTS[id][0]+"已办妥")


func sponsor(p:Person,q:Person) -> Dictionary:
	if not owns(p,"heian") or not w.service.candidates(p).has(q) or p.prestige<20 or s.court<20 or not s.regent.is_empty() or p.prisoner_of!="":
		return Regencies.result(false,"平安京朝廷任命辅政大臣须有 20 威望和 20 朝廷声望，任期三年")
	p.prestige-=20
	s.court-=20
	s.favor[q.house]=int(s.favor.get(q.house,0))+1
	s.regent={"id":q.id,"seat":p.realm,"end":w.today+3*YEAR}
	q.remember(p.id,"奉命辅政",25,w.today+3*YEAR,true)
	return Regencies.result(true,q.name+"出任辅政大臣")


func tributary(p:Person,id:String) -> Dictionary:
	if not owns(p,"harihara") or s.influence<40 or s.ports.get(id,0)>w.today or not SEATS.has(id) or owns(p,id) or not w.by_id.has(id):
		return Regencies.result(false,"庙城影响达 40 后，才可向邻国派贡使")
	var q:=w.ruler(w.by_id[id].holder)
	if w.warfare.is_at_war(q.id) or w.warfare.is_at_war(p.id) or q.opinion_of(p).total < -20:
		return Regencies.result(false,"两国须和平且对方好感至少为 -20")
	s.ports[id]=w.today+4*YEAR
	s.influence-=10
	q.remember(p.id,"交换贡物",15,w.today+4*YEAR,true)
	w.cultures.bump(p.culture,q.culture,4)
	return Regencies.result(true,"互市四年，双方每年各得 5 金币")


func monthly(events:Array) -> void:
	if "orient" not in w.atlas.ids:
		return
	var a:Dictionary=s.regent
	if not a.is_empty() and (not w.living.has(a.id) or w.by_id.heian.holder!=a.seat or w.today>=a.end):
		s.regent={}
	var year:=int(GameDate.from_day(w.today)[0])
	if s.annual==year or GameDate.from_day(w.today)[1]!=1:
		return
	s.annual=year
	var court:=w.ruler(w.by_id.heian.holder)
	if not s.regent.is_empty():
		var q:Person=w.people[s.regent.id]
		var count:int=s.favor.get(q.house,1)
		var gold:=maxi(1,w.service.ability(q)/2)
		court.gold+=gold
		q.gold+=2
		s.court=clampi(s.court+5-count*2,0,100)
		if count>=3:
			court.prestige-=10
	var temple:=w.ruler(w.by_id.harihara.holder)
	for id in s.ports.keys():
		if s.ports[id]<w.today or owns(temple,id):
			s.ports.erase(id)
			continue
		var q:=w.ruler(w.by_id[id].holder)
		if not w.warfare.is_at_war(temple.id) and not w.warfare.is_at_war(q.id):
			q.gold+=5
			temple.gold+=5
	for id in SEATS:
		var p:=w.ruler(w.by_id[id].holder)
		if p.id!=w.player and p.gold>55 and (year+SEATS.keys().find(id))%3==0:
			build(p,id)
			if id=="changan":
				examine(p)
			if id=="heian" and not w.service.candidates(p).is_empty():
				sponsor(p,w.service.candidates(p)[0])
	if s.mandate=="":
		var lord:=w.ruler(w.by_id.changan.holder)
		if lord.id!=w.player:
			claim(lord,events)
		return
	var lands:=central(s.mandate) if w.realms.has(s.mandate) else []
	var score:int=0
	for c in lands:
		score+=1 if c.control>=60 and c.occupier=="" and c.mood>=0 else -1
	# 旧图中原有 24 地。按比例折回旧图的得失幅度。
	var loss:=roundi(24.0*(central_count-lands.size())/central_count)
	s.authority=clampi(s.authority+clampi(score*6/central_count,-6,4)-loss,0,100)
	if w.by_id.changan.holder!=s.mandate or lands.size()*2<central_count or s.authority==0:
		if w.realms.has(s.mandate):
			w.realms[s.mandate].title="旧朝之主"
		s.mandate=""
		s.authority=0
		news("朝廷失去天命，各镇可以推举新朝",events)
	elif s.authority<40:
		for q:Person in w.vassals_of(w.ruler(s.mandate)):
			q.remember(w.ruler(s.mandate).id,"藩镇不服",-15,w.today+YEAR,true)
