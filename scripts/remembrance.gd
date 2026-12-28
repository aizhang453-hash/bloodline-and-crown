class_name Remembrance
extends RefCounted
## 家谱中的传说与纪念。疫年用棋盘事件表示，结算只看领地与民心。
var w: World
var s:={"tales":{},"books":{},"rites":{},"sick":{},"aid":{},"safe":{},"next":0,"stones":{}}
const YEAR:=GameDate.YEAR_DAYS

func _init(world: World) -> void:
	w=world
	s.next=w.start_day+YEAR*3+int(w.name_seed%220)


func result(ok: bool,msg: String) -> Dictionary:
	return Regencies.result(ok,msg)


func subjects(p: Person) -> Array:
	var list: Array=[p]
	for id in [p.father,p.mother]:
		if w.people.has(id):
			list.append(w.people[id])
	for q: Person in w.people.values():
		if q.house!="" and q.house==p.house and not q.alive and not list.has(q) and q.death_day>0 and q.death_day>=w.today-10*YEAR:
			list.append(q)
	return list


func compose(p: Person,q: Person) -> Dictionary:
	var home:=w.east.capital(p)
	if p.house=="" or home=="" or s.tales.has(p.house) or p.gold<12 or not subjects(p).has(q):
		return result(false,"须有家族、领地和 12 金币，同家只写一卷")
	if s.books.get(p.house,[]).any(func(x: Dictionary)->bool:return x.hero==q.id):
		return result(false,"这个人的故事已成书")
	p.gold-=12
	var line:String=q.past[0].text if not q.past.is_empty() else ("在"+w.by_id[home].name+"治下的岁月" if q==p else w.house_name(q.house)+"的旧事")
	s.tales[p.house]={"hero":q.id,"title":q.name+"传","story":line,"start":w.today,"heard":[home],"due":w.today+90,"scribe":false,"owner":p.id}
	return result(true,"从"+w.by_id[home].name+"开始传颂")


func commission(p: Person) -> Dictionary:
	var t:Dictionary=s.tales.get(p.house,{})
	if t.is_empty() or t.scribe or p.gold<10:
		return result(false,"本卷只需一位书记官")
	p.gold-=10
	t.scribe=true
	t.due=mini(t.due,w.today+35)
	return result(true,"已请书记官整理抄本")


func publish(p: Person) -> Dictionary:
	var t:Dictionary=s.tales.get(p.house,{})
	if t.is_empty() or t.heard.size()<3:
		return result(false,"传到三地后可成书")
	var grade:=mini(3,int(t.heard.size()/3))
	t.grade=grade
	t.finished=w.today
	if not s.books.has(p.house):
		s.books[p.house]=[]
	s.books[p.house].push_front(t)
	s.tales.erase(p.house)
	p.prestige+=grade*40
	var key:=w.dynasties.dyn_of(p.house)
	if w.dynasties.all.has(key):
		w.dynasties.all[key].renown+=grade*20
	w.bonds.note(p,w.people[t.hero],"book","传记成书    "+t.title,w.today)
	return result(true,"传记成书，威望 +%d，王朝名望 +%d"%[grade*40,grade*20])


func monument(p: Person) -> Dictionary:
	var home:=w.east.capital(p)
	var books:Array=s.books.get(p.house,[])
	if home=="" or s.stones.has(home) or p.gold<30 or not books.any(func(t:Dictionary)->bool:return t.grade>=2):
		return result(false,"需要二级传记与 30 金币")
	p.gold-=30
	s.stones[home]=p.house
	w.by_id[home].prosper=minf(100,w.by_id[home].prosper+8)
	w.land.refresh(w.by_id[home])
	return result(true,"家族碑廊建成，每年获得 5 威望")


func mourners(p: Person) -> Array:
	return w.people.values().filter(func(q:Person)->bool:
		return not q.alive and q.death_day>0 and q.death_day<=w.today and w.today-q.death_day<=2*YEAR and not s.rites.has(q.id) and ((q.house!="" and p.house==q.house) or p.id in [q.father,q.mother,q.spouse,q.best_friend] or q.id in [p.mother,p.father,p.spouse,p.best_friend]))


func funeral(p: Person,q: Person,public: bool) -> Dictionary:
	if not mourners(p).has(q) or (public and p.gold<15):
		return result(false,"已经安葬、时间已过或费用不足")
	if public:
		p.gold-=15
		p.piety+=30
		for v:Person in w.vassals_of(p):
			v.remember(p.id,"一同追思",10,w.today+3*YEAR,true)
	var text:="为"+q.name+("举行公开葬礼" if public else "举行家人告别礼")
	s.rites[q.id]=[w.today,p.id,text]
	w.bonds.note(p,q,"funeral",text,w.today)
	p.add_stress(-25 if public else -10)
	return result(true,text)


func strike(id: String,level:=2,already:=false) -> void:
	if not w.by_id.has(id) or s.sick.has(id) or s.safe.get(id,0)>w.today:
		return
	var c:Dictionary=w.by_id[id]
	s.sick[id]={"level":level,"end":w.today+180,"move":w.today+60}
	if not already:
		c.prosper=maxf(0,c.prosper-3)
		c.mood=maxf(-100,c.mood-6)
		w.land.refresh(c)


func relief(p: Person,id: String) -> Dictionary:
	if not w.by_id.has(id) or not s.sick.has(id) or s.aid.has(id) or p.gold<7:
		return result(false,"受灾郡只需救助一次，需要 7 金币")
	var c:Dictionary=w.by_id[id]
	if c.lord!=p.id and c.holder!=p.realm:
		return result(false,"不在治下")
	p.gold-=7
	c.mood=minf(100,c.mood+10)
	c.prosper=minf(100,c.prosper+2)
	s.aid[id]=true
	s.sick[id].end=mini(s.sick[id].end,w.today+45)
	w.land.refresh(c)
	return result(true,"已开仓救济，民心 +10")


func monthly(ev: Array) -> void:
	for t in s.tales.values():
		if w.today<t.due or t.heard.size()>=9:
			continue
		var heard:Array=t.heard
		var pool:=[]
		for id in heard:
			for n in w.by_id[id].neighbors:
				if not heard.has(n) and not pool.has(n):
					pool.append(n)
		if pool.is_empty():
			for id in heard:
				for edge in w.warfare._graph[id]:
					if not heard.has(edge[0]):
						pool.append(edge[0])
		if not pool.is_empty():
			heard.append(pool.front())
		t.due=w.today+(35 if t.scribe else 90)
	if w.today>=s.next:
		var c:Dictionary=w.counties[(w.name_seed+w.today)%w.counties.size()]
		strike(c.id)
		s.next=w.today+(8+(w.name_seed+w.today)%8)*YEAR
	for id in s.sick.keys():
		var status:Dictionary=s.sick[id]
		if w.today>=status.end:
			s.sick.erase(id)
			s.aid.erase(id)
			s.safe[id]=w.today+2*YEAR
		elif not s.aid.has(id) and status.level>0 and w.today>=status.move:
			for near in w.by_id[id].neighbors:
				if not s.sick.has(near) and s.safe.get(near,0)<=w.today:
					strike(near,int(status.level)-1)
					break
			status.level=0
	if GameDate.from_day(w.today)[1]==1:
		for id in s.stones:
			w.people[w.by_id[id].lord].prestige+=5
	if w.me()!=null:
		for id in s.sick:
			if not s.aid.has(id) and (w.by_id[id].lord==w.player or w.by_id[id].holder==w.me().realm) and not s.sick[id].has("reported"):
				ev.append({"type":"ward_news","person":w.player,"text":w.by_id[id].name+"闹疫，王朝纪事可赈济"})
				s.sick[id].reported=true
