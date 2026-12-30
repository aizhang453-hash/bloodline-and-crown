extends RefCounted
## 官阶属于本人，家格取决于几代人的政绩与当前在朝的亲属。
const YEAR:=GameDate.YEAR_DAYS
const RANKS:=["未叙位","六位","五位","四位","三位","二位","一位"]
const FAMILIES:=["地方之家","仕宦之家","公卿之家","权门"]
const ARI:="jp_ariwara"
const NAN:="jp_nanke"
const SAGA:="jp_saga_genji"
var w:World


func _init(world:World) -> void:
	w=world


func founders() -> void:
	var j:=w.orient.jp
	for row in [[ARI,"在原家","平城天皇后裔，行平曾任因幡国司。","566e70"],[NAN,"藤原南家","藤原氏南家，保则在地方任官。","836347"],[SAGA,"嵯峨源氏","嵯峨天皇赐姓的源氏支系。","675476"]]:
		var id:String=row[0]
		w.houses[id]={"id":id,"name":row[1],"desc":row[2],"color":Color(row[3]),"design":17}
		if id==NAN:
			w.houses[id].dynasty=j.KIN
		w.dynasties._entry(w.dynasties.dyn_of(id))
	w.dynasties._index()
	var royal:=j.throne().house
	j.historical("jp_abo","阿保亲王",792,false,"learning","平城天皇之子，行平、业平之父。","",royal,842)
	var elder:=j.historical("jp_yukihira","在原行平",818,false,"stewardship","阿保亲王之子。855 年赴任因幡，留下咏别之歌。","jp_abo",ARI)
	var brother:=j.historical("jp_narihira","在原业平",825,false,"diplomacy","在原行平之弟，平安前期的歌人。","jp_abo",ARI)
	j.historical("jp_saga","嵯峨天皇",786,false,"learning","曾在 809 年至 823 年间在位，源融之父。","",royal,842)
	var toru:=j.historical("jp_toru","源融",822,false,"diplomacy","嵯峨天皇之子，平安京的公卿。","jp_saga",SAGA)
	var y:=j.historical("jp_yasunori","藤原保则",825,false,"stewardship","藤原南家出身，866 年起在备中等地任官。","",NAN)
	for x in [[elder,3,3],[brother,2,1],[toru,4,4],[y,2,2],[j.premier(),6,5],[w.living[j.SON],4,3]]:
		var q:Person=x[0]
		var a:=j.houses.record(q)
		a.court=maxi(a.court,int(x[2]))
		career(q).rank=x[1]
		q.gold=maxf(q.gold,28)
		j.d.influence[q.house]=maxi(int(j.d.influence.get(q.house,0)),int(x[2])*3)
		w.houses[q.house].head=a.head
	if j.province("bitchu") and not w.service.s.seats.has("bitchu"):
		w.service._install(j.throne(),"bitchu",y)
		var post:Dictionary=w.service.s.seats.bitchu
		post.until=w.today+2*YEAR
		j.s.office[y.id]="bitchu"
		j.tenure.start(y,"bitchu",w.today-YEAR,true)
		j.houses.record(y).manors.bitchu=1
	w.ancestor_cache.clear()


func career(q:Person) -> Dictionary:
	return w.orient.jp.d.careers.get_or_add(q.id,{"rank":0,"good":0,"bad":0,"last":"","until":0,"patron":""})


func rank(q:Person) -> int:
	return int(w.orient.jp.d.careers.get(q.id,{}).get("rank",0))


func influence(h:String) -> int:
	return int(w.orient.jp.d.influence.get(h,0))


func change(h:String,n:int) -> void:
	var j:=w.orient.jp
	j.d.influence[h]=clampi(influence(h)+n,0,60)


func standing(h:String) -> int:
	var j:=w.orient.jp
	var score:=int(j.s.houses.get(h,{}).get("court",0))
	var high:=0
	for q:Person in w.house_members(h):
		if not j.local(q):
			continue
		high=maxi(high,rank(q))
		if j.s.office.has(q.id):
			score+=2
		if q==j.premier() or q==j.general():
			score+=4
	return clampi((score+high*2+influence(h)/4)/7,0,3)


func support(q:Person) -> int:
	var j:=w.orient.jp
	var pupil:Dictionary=j.d.wards.get(j.throne().id,{})
	return rank(q)+influence(q.house)/5+standing(q.house)*2+12*int(pupil.get("house","")==q.house and pupil.get("years",0)>=2)


func royal_children() -> Array:
	var j:=w.orient.jp
	var out:=[]
	for c:Person in w.legal_children(j.throne()):
		if c.alive and not c.adult(w.today) and c.prisoner_of=="" and c.hostage_of=="":
			out.append(c)
	return out


func teaching(p:Person,c:Person,t:Person) -> String:
	var j:=w.orient.jp
	if not j.able(p) or not j.able(t) or t==j.throne() or w.service.post(t)!="" or c not in royal_children() or c.age(w.today)<6:
		return "皇子女须年满六岁，师长须能在朝授课"
	if j.d.wards.has(c.id) or (c.guardian!=t.id and w.wards_of(t)>=World.MAX_WARDS):
		return "已有约定或师长带满学生"
	if t.skill("learning",w.today)<8 and rank(t)<3:
		return "须学识 8 或官阶四位以上"
	if p!=j.throne():
		if not j.houses.eligible(p) or p.house!=t.house or (j.rule.kin(p)=="" and standing(p.house)<2):
			return "须由皇室姻亲、母族或公卿之家举荐本家人"
		if j.throne().id==w.player or j.throne().opinion_of(p).total<0:
			return "天皇尚未同意"
	if p.gold<8:
		return "须备 8 金币置办书籍"
	return ""


func mentor(p:Person,child:String,uid:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var c:Person=w.living.get(child)
	var t:Person=w.living.get(uid)
	var why:=teaching(p,c,t)
	if why!="":
		return j.result(false,why)
	p.gold-=8
	c.guardian=t.id
	if c.focus=="":
		c.focus="learning"
	j.d.wards[child]={"teacher":uid,"house":t.house,"years":0,"next":w.today+YEAR}
	j.note(t.name+"入宫教导"+c.name,ev)
	return j.result(true,"沿用监护与教育规则，授课两年后留下师生情分")


func pupils(ev:Array) -> void:
	var j:=w.orient.jp
	for uid in j.d.wards.keys():
		var c:Person=w.living.get(uid)
		var a:Dictionary=j.d.wards[uid]
		var t:Person=w.living.get(a.teacher)
		if c==null:
			j.d.wards.erase(uid)
			continue
		if c.adult(w.today) or t==null or c.guardian!=a.teacher or c.hostage_of!="" or not j.able(t) or w.service.post(t)!="":
			if a.years<2:
				j.d.wards.erase(uid)
			continue
		if a.next<=w.today:
			a.next+=YEAR
			a.years+=1
			if a.years==2:
				c.remember(t.id,"宫中授业",25,w.today+20*YEAR)
				change(a.house,5)
				j.note(c.name+"与"+t.name+"结下师生之谊，若继位会优先考虑恩师一家",ev,a.house)


func bind_man(p:Person,q:Person) -> void:
	var j:=w.orient.jp
	j.d.bonds[q.id]={"house":p.house,"loyal":clampi(50+int(q.opinion_of(p).total)/2,25,90),"village":"","since":w.today,"promise":""}
	q.guest_until=0


func loyal(p:Person,q:Person) -> int:
	var a:Dictionary=w.orient.jp.d.bonds.get(q.id,{})
	return int(a.get("loyal",50)) if a.get("house",p.house)==p.house else 0


func serve(p:Person,uid:String,action:String,target:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	if not j.houses.eligible(p) or not w.is_landed(p) or q==null or uid not in j.houses.record(p).retainers or w.is_landed(q) or q.court!="p:"+p.id or q.prisoner_of!="" or q.hostage_of!="" or q.clergy:
		return j.result(false,"家臣已经离任")
	if not j.d.bonds.has(uid):
		bind_man(p,q)
	var r:Dictionary=j.d.bonds[uid]
	if action=="pension":
		var plot:=j.domains.plot(p.house,target)
		if not j.secure(target) or int(plot.get("fields",0))<1 or plot.get("stipend","")!="" or r.village!="":
			return j.result(false,"须有未分配田禄的安定庄田")
		plot.stipend=uid
		r.village=target
		r.loyal=mini(100,r.loyal+15)
		j.note(q.name+"从"+w.by_id[target].name+"领田禄，年得 2 金币",ev,p.house)
	elif action=="promise":
		var child:Person=w.living.get(target)
		if child==null or not w.legal_child(q,child) or child.house!=q.house or w.is_landed(child) or child.clergy or child.hostage_of!="" or child.prisoner_of!="" or child.court not in ["","p:"+p.id] or j.d.bonds.has(target) or w.living.has(r.promise):
			return j.result(false,"须选能承接家职的本家子女")
		r.promise=child.id
		r.loyal=mini(100,r.loyal+8)
		j.note("家主答应让"+child.name+"接替"+q.name+"的家职",ev,p.house)
	elif action=="reward" and p.gold>=6 and r.get("next",0)<=w.today:
		p.gold-=6
		q.gold+=6
		r.next=w.today+YEAR
		r.loyal=mini(100,r.loyal+20)
	else:
		return j.result(false,"每年可赏一次，须有 6 金币")
	return j.result(true,"家臣忠诚 %d"%r.loyal)


func inherit(old:Person,q:Person,ev:Array) -> void:
	var j:=w.orient.jp
	var a:=j.houses.record(old)
	for id in a.retainers.duplicate():
		var v:Person=w.living.get(id)
		if q==null or v==null or not w.is_landed(q) or v.court!="p:"+old.id:
			continue
		if not j.d.bonds.has(id):
			bind_man(old,v)
		var r:Dictionary=j.d.bonds[id]
		r.loyal=maxi(0,r.loyal-15)
		if r.loyal>=35:
			v.court="p:"+q.id
			j.note(v.name+"向新家主"+q.name+"宣誓效力",ev,q.house)
		else:
			v.court=""
			j.note(v.name+"没有再向新主效忠",ev,q.house)


func succession(dead:Person,ev:Array) -> void:
	var j:=w.orient.jp
	if not j.d.bonds.has(dead.id):
		return
	var r:Dictionary=j.d.bonds[dead.id]
	r.old=dead.id
	j.domains.free_stipend(r.house,r,dead.id)
	j.d.bonds.erase(dead.id)
	var p:=j.houses.head(r.house)
	if p==null:
		return
	var a:=j.houses.record(p)
	if dead.id not in a.retainers:
		return
	a.retainers.erase(dead.id)
	var c:Person=w.living.get(r.promise)
	if c==null or c.house!=dead.house or not w.legal_child(dead,c) or w.is_landed(c) or c.clergy or c.hostage_of!="" or c.prisoner_of!="" or c.court not in ["","p:"+p.id]:
		return
	if not c.adult(w.today):
		a.get_or_add("waiting",{})[c.id]=r
		j.note("暂为"+c.name+"留职，成年后再议奉公",ev,p.house)
		return
	resume(p,c,r,ev)


func resume(p:Person,c:Person,r:Dictionary,ev:Array) -> void:
	var j:=w.orient.jp
	var a:=j.houses.record(p)
	if j.d.bonds.has(c.id) or c.id in a.retainers or a.retainers.size()>=3 or w.is_landed(c) or c.clergy or c.hostage_of!="" or c.prisoner_of!="" or c.court not in ["","p:"+p.id] or c.id==w.player:
		return
	c.court="p:"+p.id
	a.retainers.append(c.id)
	bind_man(p,c)
	var plot:=j.domains.plot(p.house,r.village)
	if not plot.is_empty() and plot.stipend in ["",r.get("old","")]:
		plot.stipend=c.id
		j.d.bonds[c.id].village=r.village
	j.note(c.name+"接过家职，继续为"+w.house_name(p.house)+"效力",ev,p.house)


func year(ev:Array) -> void:
	var j:=w.orient.jp
	for h in j.s.houses:
		var p:=j.houses.head(h)
		if not j.local(p):
			continue
		var a:=j.houses.record(p)
		if not j.s.office.keys().any(func(key):return w.living.has(key) and w.living[key].house==h) and p!=j.premier() and p!=j.general():
			change(h,-2)
			if influence(h)==0 and int(a.court)>0:
				a.court-=1
		for uid in a.get("waiting",{}).keys():
			var c:Person=w.living.get(uid)
			if c==null or c.adult(w.today):
				if c!=null:
					resume(p,c,a.waiting[uid],ev)
				a.waiting.erase(uid)
		for uid in a.retainers.duplicate():
			var q:Person=w.living.get(uid)
			if q==null:
				continue
			if not j.d.bonds.has(uid):
				bind_man(p,q)
			var r:Dictionary=j.d.bonds[uid]
			r.loyal=clampi(r.loyal+(3 if r.village!="" else -3)+clampi(int(q.opinion_of(p).total)/10,-4,4),0,100)
			if r.loyal<20:
				a.retainers.erase(uid)
				q.court=""
				release(h,uid)
				j.note(q.name+"离开了主家，家职空缺",ev,h)


func release(h:String,uid:String) -> void:
	var j:=w.orient.jp
	var r:Dictionary=j.d.bonds.get(uid,{})
	if r.get("house","")==h:
		j.domains.free_stipend(h,r,uid)
		j.d.bonds.erase(uid)


func sworn(p:Person,q:Person) -> bool:
	var j:=w.orient.jp
	return p!=null and q!=null and p.alive and q.alive and j.houses.head(p.house)==p and j.d.bonds.get(q.id,{}).get("house","")==p.house and not w.is_landed(q) and q.court=="p:"+p.id and q.id in j.houses.record(p).retainers


func reward_land(p:Person,uid:String,at:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	if not j.houses.eligible(p) or not sworn(p,q) or not j.secure(at) or w.by_id[at].lord!=p.id or loyal(p,q)<65:
		return j.result(false,"须为忠诚达到 65 的本家家臣，且领地归家主直辖")
	var why:=j.fiefs.land_problem(at)
	if why!="" or j.d.requests.has(at):
		return j.result(false,why if why!="" else "这处已有请封")
	var grant:=w.grant_county(p,w.by_id[at],q,w.today,ev)
	if not grant.ok:
		return grant
	release(p.house,uid)
	j.houses.record(p).retainers.erase(uid)
	q.court=""
	j.houses.record(q)
	j.note(p.name+"将"+w.by_id[at].name+"授予"+q.name+"，家臣出仕为领主",ev)
	return j.result(true,"封地按当地家法继承，原家职和田禄收回")
