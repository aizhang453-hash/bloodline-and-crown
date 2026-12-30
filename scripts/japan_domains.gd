extends RefCounted
## 原有庄园的三级基础租额保留。同一领地的登记田界由各家共用，田禄只从实收租中支取。
var w:World


func _init(world:World) -> void:
	w=world


func plot(h:String,at:String) -> Dictionary:
	return w.orient.jp.d.plots.get(at,{}).get(h,{})


func strips(at:String) -> Array:
	if at in ["heian","naniwa","hakata"]:
		return ["坊外菜地","寺前水田","驿旁仓地"]
	if at in ["sagami","izu","nagato","awa_k","bizen","inaba"]:
		return ["滨田","浦边盐地","山麓旱田"]
	if at in ["mutsu","dewa","echigo","shinano"]:
		return ["谷中水田","山场","牧地"]
	return ["堤内水田","河滩新田","丘陵旱田"]


func holder(at:String,idx:int) -> String:
	var plots:Dictionary=w.orient.jp.d.plots.get(at,{})
	for h in plots:
		if plots[h].lots.any(func(value):return int(value)==idx):
			return h
	return ""


func own(p:Person,at:String) -> bool:
	var j:=w.orient.jp
	return j.houses.eligible(p) and j.secure(at) and j.houses.record(p).manors.get(at,0)>0


func register(p:Person,at:String,idx:int,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	if not own(p,at) or idx<0 or idx>=strips(at).size() or holder(at,idx)!="":
		return j.result(false,"须有庄园和空闲田地，当地不能有战事")
	var old:=plot(p.house,at)
	if p.gold<4 or int(old.get("fields",0))>=j.houses.record(p).manors[at]:
		return j.result(false,"丈量须有 4 金币，每级庄园可登记一处")
	var group:Dictionary=j.d.plots.get_or_add(at,{})
	var l:Dictionary=group.get_or_add(p.house,{"lots":[],"fields":0,"manager":"","kind":"normal","stipend":"","patron":"","case":"","paid":-1,"record":""})
	p.gold-=4
	l.lots.append(idx)
	l.fields=l.lots.size()
	j.note(p.name+"在"+w.by_id[at].name+"登记"+strips(at)[idx],ev,p.house)
	return j.result(true,"地契已存入家中，每年多收 2 金币。官职到期仍保留这块田")


func managers(p:Person) -> Array:
	var j:=w.orient.jp
	var out:=[]
	var bound:Array=j.houses.record(p).retainers
	for uid in bound+w.house_members(p.house).map(func(q):return q.id):
		var q:Person=w.living.get(uid)
		if q==null or q==p or q in out or w.is_landed(q) or not q.adult(w.today) or q.clergy or q.prisoner_of!="" or q.hostage_of!="" or w.service.post(q)!="":
			continue
		if uid in bound or q.court in ["","r:heian_court",w.council.key_of(p)]:
			out.append(q)
	return out


func manage(p:Person,at:String,action:String,ref:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var l:=plot(p.house,at)
	if not own(p,at) or l.is_empty():
		return j.result(false,"须先登记庄田")
	match action:
		"manager":
			var q:Person=w.living.get(ref)
			if not ref.is_empty() and q not in managers(p):
				return j.result(false,"庄官须留在本家，不能兼任国司")
			for county in j.d.plots.values():
				for row in county.values():
					if ref!="" and row.manager==ref:
						return j.result(false,"已在别处担任庄官")
			l.manager=ref
		"rent":
			if ref not in ["light","normal","heavy"] or l.case!="":
				return j.result(false,"须先处置庄户的诉状")
			l.kind=ref
		"patron":
			var lord:Person=w.living.get(w.by_id[at].lord)
			if lord==null or lord.id!=ref or lord==p or l.patron!="":
				return j.result(false,"须向现任领主请求庇护")
			l.patron=lord.id
			lord.remember(p.id,"庄园分润",15,w.today+3*GameDate.YEAR_DAYS)
		"settle":
			if l.case=="" or ref not in ["waive","keep"]:
				return j.result(false,"诉状已结")
			var c:Dictionary=w.by_id[at]
			var enclosed:=l.has("squat")
			if ref=="waive":
				if enclosed:
					l.lots=l.lots.filter(func(idx):return int(idx)!=int(l.squat))
					l.fields=l.lots.size()
					j.houses.record(p).manors[at]-=1
					c.control=minf(100,c.control+8)
				else:
					if p.gold<5:
						return j.result(false,"返还租金须有 5 金币")
					p.gold-=5
				c.mood=minf(100,c.mood+10)
				j.kin.change(p.house,2)
			else:
				c.control=maxf(0,c.control-10)
				j.kin.change(p.house,-4)
				j.change(-2,6)
			w.land.refresh(c)
			l.case=""
			l.kind="normal"
			l.erase("squat")
			var outcome:="退回加租，庄户撤诉" if ref=="waive" else "拒退加租，庄户告到国府"
			if enclosed:
				outcome="归还公田，庄户撤诉" if ref=="waive" else "扣住公田，庄户四处申诉"
			j.note(p.name+outcome,ev,p.house)
		_:
			return j.result(false,"没有这项庄务")
	return j.result(true,"已记入庄簿")


func free_stipend(h:String,r:Dictionary,uid:String) -> void:
	var l:=plot(h,r.village)
	if l.get("stipend","")==uid:
		l.stipend=""


func revenue(p:Person,ev:Array) -> int:
	var j:=w.orient.jp
	var h:=p.house
	var a:=j.houses.record(p)
	var total:=0
	var year:=int(w.today/GameDate.YEAR_DAYS)
	if j.d.ledger.get(h,-1)==year:
		return 0
	j.d.ledger[h]=year
	for at in a.manors:
		var l:=plot(h,at)
		if not j.secure(at):
			if not l.is_empty():
				l.record="战乱停收"
			continue
		var rent:=int(a.manors[at])*3
		if l.is_empty():
			total+=rent
			continue
		if l.paid==year:
			continue
		l.paid=year
		var c:Dictionary=w.by_id[at]
		var steward:Person=w.living.get(l.manager)
		var clerk:=0
		if steward!=null and steward in managers(p):
			rent+=1+clampi(steward.skill("stewardship",w.today)/5,0,3)
			steward.gold+=1
			clerk=1
		else:
			l.manager=""
		var aid:=0
		if l.patron!="" and l.patron==c.lord and w.living.has(l.patron):
			aid=1
			w.people[l.patron].gold+=aid
		else:
			l.patron=""
		var wages:=0
		if l.stipend!="" and l.stipend in a.retainers and w.living.has(l.stipend):
			wages=2
			w.people[l.stipend].gold+=wages
		else:
			l.stipend=""
		rent+=int(l.fields)*2
		if l.kind=="light":
			rent-=2
			c.mood=minf(100,c.mood+6)
			c.prosper=minf(100,c.prosper+2)
		elif l.kind=="heavy":
			rent+=4
			c.mood=maxf(-100,c.mood-8)
			if l.case=="":
				l.case=p.id
				l.kind="normal"
				j.note(c.name+"庄户递交了加租诉状，等待家主裁决",ev,h)
		w.land.refresh(c)
		var net:=rent-aid-clerk-wages
		l.record="总租 %d    庄官 %d    庇护 %d    田禄 %d    入账 %d"%[rent,clerk,aid,wages,net]
		total+=net
	return total


func split(p:Person,q:Person,at:String) -> void:
	var j:=w.orient.jp
	var old:=j.houses.record(p)
	var fresh:=j.houses.record(q)
	fresh.manors[at]=old.manors.get(at,0)
	old.manors.erase(at)
	var l:=plot(p.house,at)
	if not l.is_empty():
		j.d.plots[at].erase(p.house)
		j.d.plots[at][q.house]=l
		l.manager=""
		l.patron=""
	# 随田的旧契、已付账目随分支转移。保留其他任所和京中的家产。
	var letter:Dictionary=j.s.letters.get(p.house,{})
	if letter.get("at","")==at:
		j.s.letters[q.house]=letter
		j.s.letters.erase(p.house)
	fresh.court=1
	fresh.arms=1 if j.kin.career(q).good>0 else 0
	j.d.cadets[q.house]={"root":p.house,"founder":q.id,"at":at,"day":w.today}
