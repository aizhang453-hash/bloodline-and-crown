extends RefCounted
## 庄园登记在家名下。职位记人，盟约记家，动员以实际仍在的兵为准。
const YEAR := GameDate.YEAR_DAYS
var w: World


func _init(world: World) -> void:
	w = world


func record(p: Person) -> Dictionary:
	var s := w.orient.jp.s
	return s.houses.get_or_add(p.house,{"head":p.id,"preferred":"","manors":{},"court":0,"arms":0,"retainers":[],
		"job":{},"next":0,"balance":0,"last":"","pledge":"","paid":0,"season":-1})


func head(id: String) -> Person:
	return w.living.get(w.orient.jp.s.houses.get(id,{}).get("head",""))


func next(old: Person, heir: Person) -> Person:
	var j := w.orient.jp
	var a := record(old)
	if heir!=null and heir.house==old.house and j.local(heir):
		return heir
	var best: Person
	var high := -1
	for q: Person in w.house_members(old.house):
		if q==old or q.clergy or not q.can_inherit() or q.hostage_of!="":
			continue
		if not j.local(q) and (w.is_landed(q) or q.court!="" or not w.legal_child(old,q)):
			continue
		var points := 5000*int(q.id==a.preferred)+2000*int(w.is_landed(q))+1000*int(w.legal_child(old,q))+200*int(q.adult(w.today))+q.age(w.today)
		if points>high:
			best=q
			high=points
	if best!=null and not w.is_landed(best):
		best.court = w.council.key_of(j.throne())
	return best


func eligible(p: Person) -> bool:
	var j := w.orient.jp
	return j.able(p) and p!=j.throne() and p.house!=j.throne().house and head(p.house)==p


func seats(p: Person) -> Array:
	var out := []
	var j := w.orient.jp
	for c in w.lands_of(p):
		if j.province(c.id):
			out.append(c.id)
	var post := w.service.post(p)
	if j.province(post) and post not in out and not j.d.terms.has(p.id):
		out.append(post)
	if head(p.house)==p:
		for at in j.d.locals.get(p.house,{}):
			if j.province(at) and at not in out:
				out.append(at)
		for uid in j.d.terms:
			var q:Person=w.living.get(uid)
			if q!=null and q.house==p.house:
				var station:=j.tenure.stationed(q)
				if station!="" and station not in out:
					out.append(station)
		for q:Person in w.house_members(p.house):
			if q!=p and w.is_landed(q):
				for c in w.lands_of(q):
					if j.province(c.id) and c.id not in out:
						out.append(c.id)
	if p==j.throne() or p.house==j.KIN or p==j.premier():
		if "heian" not in out:
			out.append("heian")
	return out


func built(p: Person) -> int:
	var a := record(p)
	var total := 0
	for at in a.manors:
		if w.orient.jp.secure(at):
			total+=int(a.manors[at])
	return total


func invest(p: Person, at: String, ev: Array) -> Dictionary:
	var j := w.orient.jp
	if not eligible(p) or at not in seats(p) or not j.secure(at):
		return j.result(false,"须在本家领地、任所或京邸经营")
	var a := record(p)
	var lv := int(a.manors.get(at,0))
	var cost := 12+lv*8
	if lv>=3 or p.gold<cost:
		return j.result(false,"庄园已满三级或家财不足")
	p.gold -= cost
	a.manors[at] = lv+1
	if lv==1:
		deed(p,at,ev)
	j.note(p.name+"在"+w.by_id[at].name+"扩建庄园",ev,p.house)
	return j.result(true,"每级庄园每年收租 3 金币，战乱时停收")


func marshal(p: Person, uid: String, ev: Array) -> Dictionary:
	var j := w.orient.jp
	var q: Person = w.living.get(uid)
	if not eligible(p) or not w.is_landed(p) or q==null or q==p or not q.adult(w.today) or q.prisoner_of!="" or q.hostage_of!="" or w.is_landed(q) or q.clergy:
		return j.result(false,"家臣须能在本家效力")
	var a := record(p)
	if p.gold<8 or q.id in a.retainers or a.retainers.size()>=3 or q not in retainers(p):
		return j.result(false,"家臣已有归属、满员或缺少 8 金币")
	p.gold-=8
	q.gold+=8
	a.retainers.append(q.id)
	j.kin.bind_man(p,q)
	q.court="p:"+p.id
	q.remember(p.id,"奉公受赏",25,w.today+5*YEAR)
	w.troops.dirty()
	j.note(q.name+"入仕"+w.house_name(p.house)+"，领受家禄",ev,p.house)
	return j.result(true,"已任家臣，可协助守备和办差")


func retainers(p: Person) -> Array:
	var out := []
	var key := w.council.key_of(p)
	var a := record(p)
	for q: Person in w.household.at_court(p)+w.house_members(p.house):
		if q==p or q in out or q.id in a.retainers or not q.adult(w.today) or q.clergy or q.hostage_of!="" or q.prisoner_of!="" or w.is_landed(q):
			continue
		if q.court in ["",key] and w.service.camp(q).is_empty() and w.service.post(q)=="" and not w.orient.jp.d.bonds.has(q.id):
			out.append(q)
	return out


func service(p: Person, at: String, kind: String, ev: Array) -> Dictionary:
	var j := w.orient.jp
	if not eligible(p) or at not in seats(p) or not j.secure(at) or kind not in ["estate","guard","peace"]:
		return j.result(false,"只能在安定的领地或任所办差")
	var a := record(p)
	if not a.job.is_empty() or int(a.next)>w.today:
		return j.result(false,"家中已有差事，或尚未到下次出仕之期")
	if kind!="estate" and (not w.is_landed(p) or p.gold<5):
		return j.result(false,"须有领地，另备 5 金币的军粮")
	if kind=="peace" and w.by_id[at].control>=80 and j.s.unrest<35:
		return j.result(false,"当地没有动乱")
	if kind!="estate":
		p.gold-=5
	a.next=w.today+YEAR
	a.job={"who":p.id,"at":at,"kind":kind,"due":w.today+90}
	j.note(p.name+"领命前往"+w.by_id[at].name+"办差",ev,p.house)
	return j.result(true,"三个月后复核任所与政绩")


func finish(a: Dictionary, ev: Array) -> void:
	var j := w.orient.jp
	var task: Dictionary = a.job
	if task.is_empty() or task.due>w.today:
		return
	a.job={}
	var p: Person = w.living.get(task.who)
	if p==null or not eligible(p) or not j.secure(task.at) or task.at not in seats(p):
		a.last = "主事人或当地局势有变，差事中止"
		j.note(a.last,ev,w.people[task.who].house)
		return
	var c: Dictionary=w.by_id[task.at]
	var admin: bool = task.kind=="estate"
	var skill: int = p.skill("stewardship" if admin else "martial",w.today)+a.retainers.size()*2
	var good: bool = skill>=7 or built(p)>=2 or w.service.post(p)==task.at
	var fee := 2 if not good else 6
	p.gold+=fee
	p.prestige+=15 if good else 6
	w.service.s.merit[p.id]=int(w.service.s.merit.get(p.id,0))+(10 if good else 4)
	if admin:
		a.court+=2 if good else 1
		c.mood=minf(100,c.mood+fee)
		c.prosper=minf(100,c.prosper+2)
		if p.id==w.player:
			j.change(1,-1)
	else:
		var pts := 2 if good and task.kind=="peace" else 1
		a.arms+=pts
		c.control=minf(100,c.control+fee*2)
		if p.id==w.player or task.kind=="peace":
			j.change(0,-3 if task.kind=="peace" else -1)
	w.land.refresh(c)
	a.last = c.name+("庄界已定" if admin else ("平息争端" if task.kind=="peace" else "巡守归来"))+"，得 %d 金币"%fee
	j.note(p.name+"在"+a.last,ev,p.house)


func leader(id: String) -> String:
	var s := w.orient.jp.s
	if s.blocs.has(id):
		return id
	for lead in s.blocs:
		if id in s.blocs[lead]:
			return lead
	return ""


func allies(id: String) -> Array:
	var lead := leader(id)
	return [id] if lead=="" else [lead]+w.orient.jp.s.blocs[lead]


func clout(p: Person) -> int:
	if p==null:
		return 0
	var a := record(p)
	return built(p)*2+w.lands_of(p).size()*2+int(a.arms)+int(a.court)+clampi(int(p.prestige/30),0,15)


func persuade(p: Person, q: Person, pledge: bool) -> int:
	return 30+clampi(int(q.opinion_of(p).total),-45,40)+clampi(clout(p)-clout(q),-15,20)+18*int(pledge)+10*int(w.partner_of(q)!=null and w.partner_of(q).house==p.house)


func invitation(p: Person, q: Person, pledge: bool) -> String:
	var s := w.orient.jp.s
	if not eligible(p) or not eligible(q) or p.house==q.house or q.id==w.player:
		return "双方须是可出面的不同家主"
	if leader(p.house) not in ["",p.house] or leader(q.house)!="" or allies(p.house).size()>=6:
		return "已有盟主或六家已满"
	if s.truce.get(q.house,0)>w.today or s.truce.get(p.house,0)>w.today or w.warfare.hostile(p.id,q.id):
		return "尚有旧盟纠纷或交战"
	if p.prestige<20:
		return "须有 20 威望"
	if pledge and record(p).pledge!="":
		return "已有举荐承诺"
	return "" if persuade(p,q,pledge)>=45 else "对方尚有顾虑"


func invite(p: Person, uid: String, pledge: bool, ev: Array) -> Dictionary:
	var j := w.orient.jp
	var q: Person=w.living.get(uid)
	var why:=invitation(p,q,pledge)
	if why!="":
		return j.result(false,why)
	p.prestige-=20
	j.s.blocs.get_or_add(p.house,[]).append(q.house)
	if pledge:
		record(p).pledge=q.house
	q.remember(p.id,"两家互保",15,w.today+4*YEAR)
	j.note(w.house_name(q.house)+"加入"+w.house_name(p.house)+"的同盟",ev,p.house)
	return j.result(true,"双方可互济驻地，盟约由家主接续")


func remove_member(id: String, lead: String) -> void:
	var b: Dictionary=w.orient.jp.s.blocs
	if not b.has(lead):
		return
	if lead==id:
		var rest: Array = b[lead].duplicate()
		b.erase(lead)
		if rest.size()>1:
			var new_id: String = rest.pop_front()
			b[new_id]=rest
	else:
		b[lead].erase(id)
		if b[lead].is_empty():
			b.erase(lead)
	for fam: Dictionary in w.orient.jp.s.houses.values():
		if fam.pledge==id or (fam.head!="" and w.living.has(fam.head) and w.people[fam.head].house==id):
			fam.pledge=""


func bloc_action(p: Person, lead: String, action: String, ev: Array) -> Dictionary:
	var j:=w.orient.jp
	if not eligible(p) or lead=="" or leader(p.house)!=lead:
		return j.result(false,"盟约已变")
	var q:=head(lead)
	if action=="leave":
		remove_member(p.house,lead)
		j.s.truce[p.house]=w.today+2*YEAR
		p.prestige-=20
		if q!=null and q!=p:
			q.remember(p.id,"背弃同盟",-40,w.today+5*YEAR)
		j.note(w.house_name(p.house)+"退出同盟，两年内不能另投",ev,p.house)
		return j.result(true,"已退出，两年内不能另投")
	if action!="lead" or q==null or q==p or p.prestige<60 or clout(p)<clout(q)+4:
		return j.result(false,"须花 60 威望，家势超过盟主至少 4 点")
	var rest:=allies(lead)
	rest.erase(p.house)
	j.s.blocs.erase(lead)
	j.s.blocs[p.house]=rest
	p.prestige-=60
	q.remember(p.id,"夺走盟主",-35,w.today+4*YEAR)
	j.note(p.name+"取代"+q.name+"主持同盟",ev)
	return j.result(true,"已取得盟主之位")


func settle_pledge(p: Person, q: Person, ev: Array) -> void:
	var j:=w.orient.jp
	var a:=record(p)
	var owed: String=a.pledge
	if owed=="":
		return
	a.pledge=""
	var v:=head(owed)
	if v==null:
		return
	if q.house==owed:
		v.remember(p.id,"守约荐官",30,w.today+6*YEAR)
		j.note(p.name+"依约举荐了"+q.name+"，盟友仍肯相助",ev,p.house)
	elif leader(owed)==p.house:
		v.remember(p.id,"失信背约",-50,w.today+8*YEAR)
		remove_member(owed,p.house)
		p.prestige-=35
		j.change(-3,6)
		j.note(p.name+"改荐"+q.name+"，"+v.name+"愤而退盟",ev)


func relieve(p: Person, uid: String, ev: Array) -> Dictionary:
	var j:=w.orient.jp
	var q: Person=w.living.get(uid)
	if not eligible(p) or not eligible(q) or q==p or q.house not in allies(p.house) or p.gold<8 or record(p).paid>w.today:
		return j.result(false,"须备 8 金币，每年限援助一家盟友")
	p.gold-=8
	q.gold+=8
	record(p).paid=w.today+YEAR
	q.remember(p.id,"解囊济急",20,w.today+3*YEAR)
	for c in w.lands_of(q):
		if j.province(c.id) and c.occupier=="":
			c.control=minf(100,c.control+6)
			w.land.refresh(c)
	j.note(p.name+"接济盟家，"+q.name+"得以整顿驻地",ev,p.house)
	return j.result(true,"盟友收到家财，驻地掌控提高")


func clean(ev: Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	for p: Person in w.vassals_of(j.throne()):
		if j.local(p) and not j.local(head(p.house)):
			record(p).head=p.id
	for h in s.houses.keys():
		var a: Dictionary=s.houses[h]
		var p:=head(h)
		if not j.local(p):
			if leader(h)!="":
				remove_member(h,leader(h))
			a.job={}
			continue
		for id in a.retainers.duplicate():
			var q: Person=w.living.get(id)
			if q==null or w.is_landed(q) or q.court!="p:"+p.id or q.prisoner_of!="" or q.clergy or q.hostage_of!="":
				a.retainers.erase(id)
				j.kin.release(h,id)
		finish(a,ev)


func year(ev: Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	var candidates: Array=[]
	for h in s.houses.keys():
		var p:=head(h)
		if not j.local(p):
			continue
		var a:=record(p)
		a.balance=j.domains.revenue(p,ev)
		p.gold+=a.balance
		if not eligible(p):
			continue
		candidates.append(p)
		if p.id==w.player:
			continue
		if h in s.blocs:
			for id in s.blocs[h].duplicate():
				var q:=head(id)
				if eligible(q) and q.id!=w.player and (q.opinion_of(p).total < -30 or w.warfare.hostile(q.id,p.id)):
					bloc_action(q,h,"leave",ev)
				elif eligible(q) and q.gold<4 and p.gold>=24:
					relieve(p,q.id,ev)
		var land:=seats(p)
		if land.is_empty():
			continue
		if built(p)<2 and p.gold>=22:
			invest(p,land[0],ev)
		if int(a.arms)>=3 and j.rule.men(p)<60 and p.gold>=35:
			w.troops.recruit(p,"local_yamato_0")
		var civil: bool=not w.is_landed(p) or (p.skill("stewardship",w.today)>p.skill("martial",w.today)+3 and j.s.unrest<35)
		service(p,land[0],"estate" if civil else ("peace" if s.unrest>=35 or w.by_id[land[0]].control<80 else "guard"),ev)
	# 已经互保的家族优先扩盟。各地逐年推举，留出独立家族和玩家交涉的时间。
	var free:=candidates.filter(func(x):return leader(x.house)=="").size()
	candidates.sort_custom(func(x,y):return clout(x)+25*int(s.blocs.has(x.house))>clout(y)+25*int(s.blocs.has(y.house)))
	var additions:=0
	for p: Person in candidates:
		if additions>=2 or free<=maxi(3,candidates.size()/3):
			break
		if p.id==w.player or p.prestige<65 or clout(p)<10 or allies(p.house).size()>=4 or leader(p.house) not in ["",p.house]:
			continue
		var existing:bool=s.blocs.has(p.house)
		if not existing and (s.blocs.size()>=maxi(1,candidates.size()/6) or additions>0):
			continue
		for q: Person in candidates:
			if invitation(p,q,false)=="":
				invite(p,q.id,false,ev)
				additions+=1
				free-=1 if existing else 2
				break
	if s.blocs.size()>1:
		j.change(-1,mini(4,s.blocs.size()-1))


# 同一庄园只出一回旧契纠纷。家主换人后，旧案与来年要兑付的承诺仍归本家。
func deed(p:Person,at:String,ev:Array) -> void:
	var j:=w.orient.jp
	if j.s.letters.has(p.house) or p.id!=w.player:
		return
	j.s.letters[p.house]={"at":at,"stage":"petition","owner":p.id,"due":0,"day":w.today}
	j.note(w.by_id[at].name+"庄户携旧契求见，请在庄园查阅",ev,p.house)


func answer(p:Person,stage:String,side:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	if not eligible(p):
		return j.result(false,"须由家主裁决")
	var letter:Dictionary=j.s.letters.get(p.house,{})
	if letter.get("stage","")!=stage or stage not in ["petition","hearing"] or not j.secure(letter.at):
		return j.result(false,"旧案已结或当地尚未安定")
	var a:=record(p)
	var c:Dictionary=w.by_id[letter.at]
	var line:=""
	if stage=="petition":
		if side=="remit" and p.gold>=6:
			p.gold-=6
			c.mood=minf(100,c.mood+8)
			j.change(1,-2)
			line="认下旧契，减免田租"
		elif side=="collect":
			p.gold+=5
			c.mood=maxf(0,c.mood-8)
			j.change(-1,4)
			line="照新簿收租，庄户请求复核"
		else:
			return j.result(false,"减免田租须有 6 金币")
		letter.choice=side
		letter.sign=p.id
		letter.due=w.today+YEAR
		letter.stage="harvest"
	elif side=="rectify" and p.gold>=8:
		p.gold-=8
		a.court+=2
		c.mood=minf(100,c.mood+10)
		j.change(3,-5)
		line="退还多收的田租，庄户撤去诉状"
		letter.stage="done"
	elif side=="maintain":
		j.change(-4,8)
		c.control=maxf(0,c.control-10)
		p.prestige-=15
		line="维持原判，庄户越级上诉"
		letter.stage="done"
	else:
		return j.result(false,"退租须有 8 金币")
	w.land.refresh(c)
	j.note(p.name+"在"+c.name+line,ev,p.house)
	return j.result(true,line)


func harvest(ev:Array) -> void:
	var j:=w.orient.jp
	for h in j.s.letters:
		var letter:Dictionary=j.s.letters[h]
		if letter.stage=="done":
			continue
		var p:=head(h)
		if not j.province(letter.at):
			letter.stage="done"
		elif letter.stage=="harvest" and w.today>=letter.due and j.local(p) and j.secure(letter.at):
			var c:Dictionary=w.by_id[letter.at]
			if letter.choice=="remit":
				letter.stage="done"
				c.prosper=minf(100,c.prosper+5)
				record(p).court+=1
				p.gold+=4
				w.land.refresh(c)
				j.note(c.name+"庄户修复水渠，交回 4 金币的余粮，本家朝望加 1",ev,h)
			else:
				letter.stage="hearing"
				j.note(c.name+"庄户将旧契递到国府，请家主到庄园回应",ev,h)
