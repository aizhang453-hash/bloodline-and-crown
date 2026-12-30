extends RefCounted
## 乡里的实际控制另记在 holds。只有追认后才改领地名册，争议期间原领主仍有索还权。
const YEAR:=GameDate.YEAR_DAYS
const PATHS:={"refuse":"拒交国府","chaos":"趁乱据守","private":"凭庄兵把持国府"}
const COST:=12
const TRIBUTE:=10
var w:World


func _init(world:World) -> void:
	w=world


func get_hold(at:String) -> Dictionary:
	return w.orient.jp.d.get("holds",{}).get(at,{})


func grounds(r:Dictionary) -> Dictionary:
	return w.orient.jp.roots.base(r.house,r.at)


func in_charge(q:Person) -> bool:
	for r in w.orient.jp.d.get("holds",{}).values():
		if grounds(r).get("who","")==q.id:
			return true
	return false


func active(r:Dictionary) -> bool:
	var j:=w.orient.jp
	if r.is_empty() or j.throne()==null or not j.province(r.at) or w.by_id[r.at].lord!=r.owner:
		return false
	var v:=grounds(r)
	var q:Person=w.living.get(v.get("who",""))
	var owner:Person=w.living.get(r.owner)
	return j.local(q) and q.house==r.house and j.local(j.houses.head(r.house)) and owner!=null and owner.house!=r.house and q.prisoner_of=="" and q.hostage_of=="" and not q.clergy and not j.domains.plot(r.house,r.at).is_empty()


func contested(at:String) -> bool:
	return active(get_hold(at)) and w.orient.jp.secure(at)


# 与原领主同一次月结，只有当月实际产税的领地才转账。
func divert(c:Dictionary,amount:float) -> void:
	var r:=get_hold(c.id)
	var p:=w.orient.jp.houses.head(r.house)
	p.gold+=amount
	r.taken+=amount


func crisis(at:String) -> bool:
	var j:=w.orient.jp
	return j.s.unrest>=45 or j.s.right<=25 or w.by_id[at].control<55 or w.warfare.is_at_war(j.throne().id)


func reason(p:Person,v:Dictionary,path:String) -> String:
	var j:=w.orient.jp
	if v.is_empty() or not PATHS.has(path):
		return "须先在当地安家"
	var q:Person=w.living.get(v.who)
	var at:String=v.at
	var why:=j.roots.available(p,q,at)
	if why!="":
		return why
	if at in ["heian",w.realms[j.REALM].capital,j.s.bakufu.get("at","")]:
		return "此处是京城或幕府驻地"
	if not j.local(w.living.get(w.by_id[at].lord)) or j.d.holds.has(at) or j.d.requests.has(at):
		return "原领主已变，或此地正在议封、争夺"
	if v.shun>w.today:
		return GameDate.text(v.shun)+"后才能再起"
	var t:Dictionary=j.d.terms.get(q.id,{})
	if not t.is_empty() and t.has("refusal"):
		return "已决定任满拒交，仍可撤回"
	if v.guards<1:
		return "须招募庄兵"
	var force:=j.roots.strength(v)
	if path=="refuse":
		if t.get("at","")!=at or not j.tenure.valid(t) or t.until<=w.today:
			return "须由在任国司决定"
		if t.until-w.today>180:
			return GameDate.text(t.until-180)+"起可准备拒交"
		if force<24:
			return "须有地方实力 24"
	elif path=="chaos":
		if not crisis(at):
			return "须逢战乱、朝权低迷、地方失控或朝廷纷争"
		if force<22:
			return "须有地方实力 22"
	else:
		if j.domains.plot(p.house,at).get("fields",0)<2 and j.roots.kin(v)==null:
			return "须有两块登记庄田或本地姻亲"
		if force<38:
			return "须有地方实力 38"
	return ""


func start(p:Person,at:String,id:int,path:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var v:=j.roots.base(p.house,at)
	if v.get("id",-1)!=id:
		return j.result(false,"地方人选已变")
	var t:Dictionary=j.d.terms.get(v.who,{})
	if path=="withdraw":
		if not j.houses.eligible(p) or not t.has("refusal") or t.refusal.base!=id or t.until<=w.today:
			return j.result(false,"已不能撤回")
		t.erase("refusal")
		return j.result(true,"任满将照常交印")
	var why:=reason(p,v,path)
	if why!="":
		return j.result(false,why)
	if path=="refuse":
		t.refusal={"base":id,"owner":w.by_id[at].lord,"head":p.id}
		j.note(w.people[v.who].name+"准备任满后扣住"+w.by_id[at].name+"国府的税簿",ev,p.house)
		return j.result(true,"尚未扣留税粮。任满前可撤回")
	take(v,path,ev)
	return j.result(true,"当地税兵已被截留，朝廷尚未承认")


func leaving(t:Dictionary,kind:String,ev:Array) -> bool:
	var j:=w.orient.jp
	var q:Person=w.people[t.who]
	var v:=j.roots.base(q.house,t.at)
	if v.get("who","")!=t.who:
		return false
	v.support=t.support
	if not t.has("refusal") or kind!="term":
		return false
	var f:Dictionary=t.refusal
	var p:=j.houses.head(q.house)
	if f.base!=v.id or p==null or f.head!=p.id or f.owner!=w.by_id[t.at].lord or not j.secure(t.at) or j.d.holds.has(t.at) or j.d.requests.has(t.at) or t.at in [j.s.bakufu.get("at",""),w.realms[j.REALM].capital] or j.roots.available(p,q,t.at)!="" or v.guards==0 or j.roots.strength(v)<24:
		j.note(q.name+"失去拒交国府的条件，照常卸任",ev,q.house)
		return false
	take(v,"refuse",ev)
	return true


func tell(r:Dictionary,line:String,ev:Array,ask:=false) -> void:
	var j:=w.orient.jp
	var msg:String=w.by_id[r.at].name+"国府传报，"+line
	j.note(msg,ev,r.house)
	var me:=w.me()
	if me!=null and j.local(me) and me.id in [r.owner,r.emperor,r.get("ally","")] and me.house!=r.house:
		ev.append({"type":"jp_request" if ask else "ward_news","person":me.id,"text":msg})


func phase(r:Dictionary,stage:String,days:int) -> void:
	var j:=w.orient.jp
	j.d.serial+=1
	r.id=j.d.serial
	r.stage=stage
	r.due=w.today+days


func take(v:Dictionary,path:String,ev:Array) -> void:
	var j:=w.orient.jp
	var c:Dictionary=w.by_id[v.at]
	var q:Person=w.living[v.who]
	var r:={"at":v.at,"house":v.house,"head":j.houses.head(v.house).id,"owner":c.lord,"emperor":j.throne().id,"path":path,"since":w.today,
		"won":0,"taken":0.0,"ask_after":w.today+90,"ally":"","joined":false,"mode":"","rally":0,"last":""}
	j.d.holds[v.at]=r
	phase(r,"hold",65)
	var seat:Dictionary=w.service.s.seats.get(v.at,{})
	if not seat.is_empty() and seat.realm==j.REALM:
		var t:Dictionary=j.d.terms.get(seat.who,{})
		if t.get("at","")==v.at:
			j.tenure.end(t,"rebel" if t.who==q.id else "ousted",ev)
		else:
			w.service.s.seats.erase(v.at)
	v.last=PATHS[path]
	c.control=maxf(0,c.control-12)
	w.land.refresh(c)
	j.change(-5,10)
	j.kin.change(q.house,-5)
	j.kin.career(q).until=maxi(int(j.kin.career(q).until),w.today+YEAR)
	w.people[c.lord].remember(q.id,"把持国府",-55,w.today+8*YEAR)
	j.throne().remember(q.id,"抗命",-25,w.today+4*YEAR)
	tell(r,q.name+PATHS[path]+"，截收税粮。原领主仍可索还",ev,true)


func reserve(q:Person) -> int:
	if q==null or not q.alive or q.prisoner_of!="" or not w.is_landed(q):
		return 0
	var men:=w.warfare.headcount(q)
	if w.warfare.is_at_war(q.id) or not w.warfare.armies_of(q.id).is_empty():
		men/=3
	return men


func lord_force(r:Dictionary) -> int:
	var q:Person=w.living.get(r.owner)
	if q==null or q.id==r.emperor or q.id==w.player and not r.joined:
		return 0
	return mini(20,reserve(q)/12)


func levy(r:Dictionary) -> int:
	var j:=w.orient.jp
	var k:=j.throne()
	var limit:=maxi(0,int(j.s.right)/3-int(j.s.unrest)/6+8)
	return mini(limit,reserve(k)/48)


func ally_force(r:Dictionary) -> int:
	var q:Person=w.living.get(r.ally)
	var j:=w.orient.jp
	if not j.able(q) or q.house==r.house or q.id in [r.emperor,r.owner] or not w.is_landed(q) or w.warfare.is_at_war(q.id) or q.house in j.houses.allies(r.house):
		return 0
	return mini(24,reserve(q)/10+q.skill("martial",w.today)/2)


func reinforcements(r:Dictionary) -> int:
	return 0 if r.stage=="call" else ally_force(r)


func local_guard(r:Dictionary) -> int:
	var c:Dictionary=w.by_id[r.at]
	if not contested(r.at) or c not in w.land.active(w.living[r.owner]):
		return 0
	return mini(10,int((int(c.out.levy)-int(c.out.levy*0.4))/12))


func force(r:Dictionary) -> int:
	var palace:=0 if r.get("local",false) else levy(r)
	return int(w.by_id[r.at].garrison/12)+lord_force(r)+palace+reinforcements(r)


func resistance(r:Dictionary) -> int:
	var v:=grounds(r)
	if v.is_empty():
		return 0
	return w.orient.jp.roots.strength(v)+local_guard(r)+int(r.rally)


func captains(r:Dictionary) -> Array:
	var j:=w.orient.jp
	var options:=[]
	for q:Person in w.vassals_of(j.throne()):
		if q.id in [r.owner,r.emperor] or q.house==r.house or not j.able(q) or reserve(q)<20:
			continue
		var v:=grounds(r)
		var opinion:=int(q.opinion_of(j.throne()).total)-int(q.opinion_of(w.living[v.who]).total)
		if w.warfare.is_at_war(q.id) or q.house in j.houses.allies(r.house):
			continue
		var lands:=w.lands_of(q)
		var km:=int(w.by_id[lands[0].id].seat.distance_to(w.by_id[r.at].seat))
		var willing:=opinion+q.skill("martial",w.today)-km/80
		options.append({"id":q.id,"will":willing,"power":mini(24,reserve(q)/10+q.skill("martial",w.today)/2)})
	options.sort_custom(func(x,y):return x.will+x.power>y.will+y.power)
	return options


func stand_down(r:Dictionary,why:String,ev:Array,penalty:=false) -> void:
	var j:=w.orient.jp
	j.d.holds.erase(r.at)
	var v:=grounds(r)
	if not v.is_empty():
		v.shun=w.today+(3*YEAR if penalty else YEAR)
		v.last=why
		if penalty:
			v.guards=0
			v.ties=maxi(0,v.ties-2)
			var q:Person=w.living.get(v.who)
			if q!=null:
				q.prestige-=35
				j.kin.career(q).until=maxi(int(j.kin.career(q).until),w.today+3*YEAR)
	j.change(3,-4)
	tell(r,why,ev)


func legit(r:Dictionary,mode:String) -> String:
	var j:=w.orient.jp
	var why:=j.fiefs.land_problem(r.at)
	if why!="":
		return why
	var q:Person=w.living.get(grounds(r).who)
	var p:=j.houses.head(r.house)
	if mode not in ["keep","branch"] or not j.houses.eligible(p) or not j.able(q) or w.is_landed(q) or not q.can_inherit():
		return "受封者须成年、无地，且有继承资格"
	if w.service.post(q)!="" or not q.journey.is_empty() or w.east.travelling(q):
		return "受封者正在外地任职或旅行"
	if mode=="branch" and (p==q or w.legal_child(q,p) or j.domains.plot(p.house,r.at).stipend!=""):
		return "分家须由晚辈或旁支开立，庄田不能已有田禄"
	return w.grant_problem(w.living[r.owner],q,w.today)


func consent(r:Dictionary) -> int:
	var j:=w.orient.jp
	var k:=j.throne()
	var q:Person=w.living[grounds(r).who]
	var owner:Person=w.living[r.owner]
	var pressure:=clampi((resistance(r)-force(r))/3,-14,14)+mini(24,int(r.won)*12)
	var grudge:=clampi((int(k.opinion_of(q).total)-int(k.opinion_of(owner).total))/6,-10,10)
	var price:=int(j.s.right)/4+(8 if k==owner else 0)
	if j.domains.plot(r.house,r.at).case!="":
		price+=8
	return pressure+grudge+int(j.s.unrest)/6+(8 if k.gold<COST else 0)-price


func problem(p:Person,r:Dictionary,key:String) -> String:
	var j:=w.orient.jp
	if not active(r) or j.throne().id!=r.emperor or not j.able(p) or not j.secure(r.at):
		return "当事人已变，或须先等外敌退去"
	if key in ["keep","branch","yield","rally"]:
		if p!=j.houses.head(r.house):
			return "须由据守一方的家主决定"
		if key=="yield":
			return ""
		if key=="rally":
			if r.stage!="march" or r.rally>0:
				return "每次追讨只能动员一次"
			return "须备 6 金币" if p.gold<6 else ""
		if r.stage!="hold":
			return "先解决眼前的追讨或请命"
		if w.today<r.ask_after:
			return GameDate.text(r.ask_after)+"后方可请求追认"
		if p.gold<TRIBUTE:
			return "获准时须补缴 10 金币"
		return legit(r,key)
	if key in ["accept","refuse"]:
		return "" if r.stage=="call" and r.ally==p.id and p.id==w.player and r.due>w.today and (key=="refuse" or ally_force(r)>0) else "征召已过期"
	if key=="retake":
		if p.id!=r.owner or p.id==r.emperor or r.stage not in ["hold","plea"]:
			return "须由原领主趁朝廷未发兵时自行索还"
		if reserve(p)<20:
			return "可用兵力不足"
		return "须备 8 金币" if p.gold<8 else ""
	if p!=j.throne():
		return "须由天皇裁定"
	if key=="recognize" or key=="reject":
		if r.stage!="plea" or w.today>=r.due:
			return "没有待裁的追认奏请"
		if key=="reject":
			return ""
		if j.houses.head(r.house).gold<TRIBUTE:
			return "对方已无力补缴欠税"
		return legit(r,r.mode)
	if r.stage not in ["plea","hold"] or key not in ["dispatch","summon","delay"]:
		return "追讨已开始"
	if key=="delay":
		return "" if r.stage=="hold" and r.due<=w.today else "尚未到复议之日"
	if p.gold<COST or levy(r)<1:
		return "须有 12 金币和可调兵力"
	return ""


func advance(r:Dictionary,local:bool,ev:Array) -> void:
	r.local=local
	r.rally=0
	phase(r,"march",75)
	var by:String=w.people[r.owner if local else r.emperor].name
	if r.ally!="":
		by+="借"+w.people[r.ally].name+"之兵"
	r.last=by+"发兵，"+GameDate.text(r.due)+"交锋"
	tell(r,r.last,ev)
	if w.orient.jp.houses.head(r.house)==w.me():
		ev.append({"type":"jp_march","person":w.player,"at":r.at,"id":r.id,"text":r.last})


func act(p:Person,at:String,id:int,key:String,ref:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var r:=get_hold(at)
	if r.get("id",-1)!=id:
		return j.result(false,"局势已变，请重新查看")
	var why:=problem(p,r,key)
	if why!="":
		return j.result(false,why)
	var v:=grounds(r)
	var q:Person=w.living[v.who]
	var owner:Person=w.living[r.owner]
	var h:=j.houses.head(r.house)
	match key:
		"keep","branch":
			r.mode=key
			r.petitioner=h.id==w.player
			phase(r,"plea",120)
			tell(r,h.name+"愿补缴欠税，请朝廷追认"+q.name+"的领地",ev,true)
			return j.result(true,"等待朝廷追认，获准才补缴欠税")
		"recognize":
			# 复核后只调用一次原有授地流程。原领主仍保留被夺地的怨恨。
			j.d.holds.erase(at)
			var res:=w.grant_county(owner,w.by_id[at],q,w.today,ev,p)
			if not res.ok:
				j.d.holds[at]=r
				return res
			h.gold-=TRIBUTE
			p.gold+=TRIBUTE
			q.court=""
			j.fiefs.install_house(h,q,at,r.mode,r.get("petitioner",false),ev)
			j.d.seals[at]={"day":w.today,"who":q.id,"house":q.house,"owner":r.owner,"emperor":r.emperor,"term":0,"after":true}
			j.change(-5,-4)
			if owner!=p:
				owner.remember(p.id,"追认侵地",-35,w.today+6*YEAR)
			tell(r,p.name+"收取欠税，承认"+q.name+"的领地，子孙可依家法继承",ev)
			return j.result(true,"已追认，官职不随土地交接")
		"reject":
			r.ask_after=w.today+YEAR
			r.last="朝廷驳回奏请，仍由"+q.name+"据守"
			phase(r,"hold",60)
			tell(r,r.last,ev)
		"delay":
			phase(r,"hold",120)
			r.last="朝廷暂缓追讨，原领主仍在索还"
			tell(r,r.last,ev)
		"yield":
			stand_down(r,q.name+"交出税簿，保留庄田",ev)
			return j.result(true,"已交还国府，庄田归本家")
		"rally":
			p.gold-=6
			r.rally=10
			tell(r,q.name+"出粮召集乡兵，守势加强",ev)
			return j.result(true,"本次防守实力加 10")
		"retake":
			p.gold-=8
			r.joined=true
			advance(r,true,ev)
		"dispatch","summon":
			if key=="summon":
				var pick:=captains(r).filter(func(entry):return entry.id==ref)
				if pick.is_empty():
					return j.result(false,"此人已无法领兵")
				r.ally=ref
				if ref==w.player:
					phase(r,"call",90)
					tell(r,p.name+"请"+w.me().name+"协助追讨，胜后可获升阶",ev,true)
					return j.result(true,"正在等候地方援军答复")
				if pick[0].will<0:
					r.ally=""
					r.last=w.people[ref].name+"拒绝出兵，朝廷只得另作打算"
					phase(r,"hold",45)
					tell(r,r.last,ev)
					return j.result(true,r.last)
			p.gold-=COST
			advance(r,false,ev)
		"accept","refuse":
			if key=="refuse" or j.throne().gold<COST or levy(r)<1:
				r.ally=""
				phase(r,"hold",60)
				r.last="征召未成，追讨暂缓"
				tell(r,r.last,ev)
			else:
				j.throne().gold-=COST
				advance(r,false,ev)
	return j.result(true,r.last)


func fight(r:Dictionary,ev:Array) -> void:
	var j:=w.orient.jp
	var v:=grounds(r)
	var c:Dictionary=w.by_id[r.at]
	var k:=j.throne()
	var owner:Person=w.living[r.owner]
	var ally:Person=w.living.get(r.ally)
	var aid:=ally_force(r)
	var attack:=force(r)
	var defense:=resistance(r)
	var line:="追讨方 %d，守方 %d，"%[attack,defense]
	if not r.local and levy(r)>0:
		k.levy_ratio=maxf(0,k.levy_ratio-0.06)
	if lord_force(r)>0:
		owner.levy_ratio=maxf(0,owner.levy_ratio-0.15)
	if aid>0:
		ally.levy_ratio=maxf(0,ally.levy_ratio-0.16)
	c.garrison=maxf(0,c.garrison-12)
	c.prosper=maxf(0,c.prosper-4)
	c.control=maxf(0,c.control-4)
	w.land.refresh(c)
	if attack>=defense:
		if aid>0:
			ally.prestige+=25
			var career:=j.kin.career(ally)
			career.rank=mini(6,career.rank+1)
			k.remember(ally.id,"协助平乱",25,w.today+5*YEAR)
			line+=ally.name+"因功升阶，"
		stand_down(r,line+"国府被收回，庄兵溃散",ev,true)
		return
	v.guards=maxi(0,v.guards-1)
	r.won+=1
	r.rally=0
	r.joined=false
	r.ally=""
	r.local=false
	r.last=line+"追讨军败退"
	phase(r,"hold",180)
	r.ask_after=w.today
	j.change(-6,8)
	tell(r,r.last,ev)


func succession(dead:Person,ev:Array) -> void:
	var j:=w.orient.jp
	for h in j.d.locals.keys():
		for v in j.d.locals[h].values():
			var r:=get_hold(v.at)
			var disputed:bool=r.get("house","")==h
			if disputed and r.owner==dead.id:
				r.owner=w.by_id[v.at].lord
				r.joined=false
				phase(r,r.stage,45)
			if disputed and r.emperor==dead.id:
				r.emperor=j.throne().id
				if r.stage!="march":
					r.ally=""
					phase(r,"hold",65)
			if not disputed and v.who!=dead.id:
				continue
			if v.who!=dead.id and r.get("head","")!=dead.id:
				continue
			var heir:=j.houses.head(h)
			if v.who==dead.id:
				var pick:Person
				for u:Person in w.legal_children(dead):
					if u.alive and u.house==h and u.can_inherit() and not u.clergy and u.hostage_of=="" and u.prisoner_of=="" and u.court in ["","r:"+j.REALM,"p:"+dead.id] and w.service.post(u)=="" and not w.is_landed(u) and j.roots.station(u)=="":
						if pick==null or u.age(w.today)>pick.age(w.today):
							pick=u
				if heir!=null and (pick==null or w.legal_child(dead,heir)):
					pick=heir
				if pick==null or not j.local(pick) or j.roots.station(pick)!="" or w.service.post(pick)!="":
					if disputed:
						stand_down(r,"家中无人能坐镇，原领主恢复征收",ev)
					j.d.locals[h].erase(v.at)
					continue
				v.who=pick.id
				if pick.court=="" and not w.is_landed(pick):
					pick.court="r:"+j.REALM
			j.d.serial+=1
			v.id=j.d.serial
			if not disputed:
				continue
			r.head=heir.id if heir!=null else ""
			var q:Person=w.living.get(v.who)
			v.guards=maxi(0,v.guards-1)
			r.rally=0
			# 家私和旧交随家门存续，能否守住国府取决于新一代到场的实力。
			var need:=maxi(22,int(w.by_id[v.at].garrison/12)+lord_force(r)+levy(r)/2)
			if heir==null or not active(r) or resistance(r)<need:
				stand_down(r,"新主兵力不足，只保住了庄田和旧交",ev)
				continue
			if r.stage!="march":
				r.ally=""
				phase(r,"hold",45)
			else:
				phase(r,"march",maxi(1,int(r.due)-w.today))
			tell(r,q.name+"稳住庄兵，仍须面对朝廷追讨",ev,true)


func seeks_power(q:Person,at:String) -> bool:
	var j:=w.orient.jp
	var h:=j.houses.head(q.house)
	if h==null or h==j.premier() or (w.me()!=null and w.me().house==q.house):
		return false
	var bold:=q.has_trait("ambitious") or q.has_trait("greedy")
	var spurned:bool=j.d.next.get(q.id,0)>w.today
	return (bold and (spurned or crisis(at) or j.s.right<=55 or j.fiefs.land_problem(at)!="")) or (crisis(at) and j.s.right<=35)


func initiative(ev:Array) -> void:
	var j:=w.orient.jp
	for t in j.d.terms.values():
		var q:Person=w.living.get(t.who)
		if q==null or w.is_landed(q) or t.cases<2 or t.until<=w.today or not j.secure(t.at) or j.d.requests.has(t.at):
			continue
		var p:=j.houses.head(q.house)
		if not j.houses.eligible(p) or (w.me()!=null and w.me().house==q.house) or p==j.premier():
			continue
		if not seeks_power(q,t.at):
			continue
		if not j.domains.own(p,t.at) and p.gold>=22:
			j.houses.invest(p,t.at,ev)
		if j.domains.plot(p.house,t.at).is_empty() and p.gold>=10:
			for idx in j.domains.strips(t.at).size():
				if j.domains.holder(t.at,idx)=="":
					j.domains.register(p,t.at,idx,ev)
					break
		if j.roots.base(p.house,t.at).is_empty():
			j.roots.settle(p,t.at,q.id,ev)
	for h in j.d.locals.keys():
		var p:=j.houses.head(h)
		if not j.houses.eligible(p) or (w.me()!=null and w.me().house==h):
			continue
		for v in j.d.locals[h].values():
			var q:Person=w.living.get(v.who)
			if q==null or j.d.holds.has(v.at) or not j.secure(v.at):
				continue
			if v.next<=w.today and v.guards<2 and p.gold>=8:
				j.roots.work(p,v.at,v.id,"guard","",ev)
			elif v.ties<4 and v.next<=w.today and p.gold>=8:
				j.roots.work(p,v.at,v.id,"aid","",ev)
			if w.today-v.since>150 and j.roots.kin(v)==null and Marriage.free_to_marry(w,q) and q.betrothed=="":
				var options:=j.roots.matches(v)
				if options.is_empty() and p.gold>8 and not j.d.gentry.has(v.at):
					j.roots.work(p,v.at,v.id,"visit","",ev)
				for person:Person in options:
					if not w.is_player_court(person) and j.roots.willing(p,q,person)>0:
						j.roots.work(p,v.at,v.id,"marry",person.id,ev)
						break
			if not seeks_power(q,v.at):
				continue
			if j.roots.strength(v)<28 or (not crisis(v.at) and j.s.right>55 and v.ties<4):
				continue
			for path in ["chaos","refuse","private"]:
				if reason(p,v,path)=="":
					start(p,v.at,v.id,path,ev)
					break


func daily(ev:Array) -> void:
	# 到达当日交锋。围城或外敌占据国府时，待当地恢复再结算。
	for r in w.orient.jp.d.holds.values():
		if r.stage=="march" and w.today>=r.due and contested(r.at) and w.orient.jp.throne().id==r.emperor:
			fight(r,ev)


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var k:=j.throne()
	for r in j.d.holds.values():
		if not active(r):
			stand_down(r,"任所或领主已变，原有争端结束",ev)
			continue
		if r.emperor!=k.id:
			r.emperor=k.id
			r.ally=""
			phase(r,"hold",65)
		if not j.secure(r.at):
			continue
		var h:=j.houses.head(r.house)
		var ai:bool=w.me()==null or w.me().house!=h.house
		if r.stage=="march":
			if w.today>=r.due:
				fight(r,ev)
			elif ai and r.rally==0 and force(r)>resistance(r) and h.gold>=6:
				act(h,r.at,r.id,"rally","",ev)
			continue
		if r.stage=="call":
			if r.due<=w.today or ally_force(r)==0:
				r.ally=""
				phase(r,"hold",35)
			continue
		if r.stage=="plea":
			if r.due<=w.today:
				r.ask_after=w.today+180
				phase(r,"hold",45)
				tell(r,"追认未获答复，原有争议仍在",ev)
			elif k.id!=w.player and w.today>=r.due-85 and j.able(k):
				var yes:=problem(k,r,"recognize")=="" and consent(r)>0
				act(k,r.at,r.id,"recognize" if yes else "reject","",ev)
			continue
		if ai and problem(h,r,"keep")=="":
			act(h,r.at,r.id,"keep","",ev)
			continue
		if w.today<r.due:
			continue
		var owner:Person=w.living[r.owner]
		if owner.id!=w.player and problem(owner,r,"retake")=="" and lord_force(r)+int(w.by_id[r.at].garrison/12)>resistance(r):
			act(owner,r.at,r.id,"retake","",ev)
			continue
		if k.id==w.player or not j.able(k):
			continue
		if problem(k,r,"dispatch")!="":
			act(k,r.at,r.id,"delay","",ev)
			continue
		if force(r)<resistance(r)+5:
			var picks:=captains(r)
			if not picks.is_empty() and picks[0].will>=0 and r.get("asked","")!=picks[0].id:
				r.asked=picks[0].id
				act(k,r.at,r.id,"summon",r.asked,ev)
				continue
		if force(r)*2>=resistance(r) or r.won==0:
			act(k,r.at,r.id,"dispatch","",ev)
		else:
			act(k,r.at,r.id,"delay","",ev)
	if k!=null:
		j.roots.upkeep(ev)
		initiative(ev)
