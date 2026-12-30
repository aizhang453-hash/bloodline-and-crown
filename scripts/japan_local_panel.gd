extends RefCounted
## 同一场争端，主家、原领主、受召者与朝廷各自决策。
const Japan:=preload("res://scripts/japan.gd")
const STAGES:={"hold":"地方据守","march":"追讨军在途","plea":"等待追认","call":"征召援军"}
var b:RefCounted
var w:World
var j:Japan
var p:Person
var k:Person
var win:Dictionary


func _init(panel:RefCounted) -> void:
	b=panel
	w=b.w
	j=b.j
	p=b.p
	k=b.k
	win=b.win


func notices() -> void:
	for r in j.d.holds.values():
		if j.defiance.active(r) and (r.house==p.house or p.id in [r.owner,r.ally,k.id] or p==j.premier()):
			var name:String=w.by_id[r.at].name
			var actor:Person=w.people[j.defiance.grounds(r).who]
			b.nav(name+"国府之争","banner",actor.name+"据守    "+STAGES[r.stage]+"    原领主"+w.people[r.owner].name,0,"strife:"+r.at)


func enter(at:String) -> void:
	if j.d.holds.has(at):
		b.nav(w.by_id[at].name+"国府之争","banner","查看追讨、援兵与追认",0,"strife:"+at)
	elif b.chief and w.people[w.by_id[at].lord].house!=p.house:
		var v:=j.roots.base(p.house,at)
		var hint:="留居任所，联姻、募兵或抗命" if v.is_empty() else "地方实力 %d    庄兵 %d 队"%[j.roots.strength(v),v.guards]
		b.nav("扎根"+w.by_id[at].name,"banner",hint,2,"local:"+at)


func show(page:String,at:String) -> void:
	if not j.province(at):
		b.nav("此地已易主","book","回到朝廷",0)
		return
	var r:=j.defiance.get_hold(at)
	if page in ["strife","call"] or (page=="rise" and not r.is_empty()):
		if not j.defiance.active(r):
			b.nav("国府之争已结束","book","查阅当地消息",8)
			return
		contest(r,page=="call")
		return
	if not b.chief:
		b.nav("回到朝廷","throne","家主可以安排地方事务",0)
		return
	var u:=j.roots
	var v:=u.base(p.house,at)
	var q:=u.candidate(p,at)
	var name:String=w.by_id[at].name
	if v.is_empty():
		win.summary=name+"    本家现有 %d 金币"%int(p.gold)
		if q!=null:
			b.act("让"+q.name+"留居"+name,"wheat","置宅花 3 金币，卸任后仍能经营庄田",u.settle_problem(p,q,at),u.settle,[p,at,q.id])
		b.nav("查看"+name+"庄簿","quill","置庄并登记一处田地即可安家",2,"plot:"+at)
		b.note("庄田与国府","book","庄田由家族收租。要控制国府，可请封，也可依靠乡里和庄兵。")
		return
	if q==null:
		b.nav("主事人已变","book","回到本家庄园",2)
		return
	win.summary=name+"    "+q.name+"    地方实力 %d    乡里 %d 户    庄兵 %d 队"%[u.strength(v),v.ties,v.guards]
	if page=="alliance":
		alliance(v,q)
		return
	if page=="rise":
		seize(v,q)
		return
	if not r.is_empty():
		b.nav("国府之争","banner",STAGES[r.stage],0,"strife:"+at)
	else:
		b.nav("掌控国府","banner","任满拒交、趁乱据守或凭庄兵夺权",2,"rise:"+at)
	var spouse:=u.kin(v)
	b.nav("与当地豪族结亲","rings",("姻亲"+spouse.name+"支援本家，地方实力加 12" if spouse!=null else "拜访当地人家，按婚姻规则议亲"),2,"alliance:"+at)
	b.act("招募庄兵","banner","每队 6 金币，实力加 12，每年饷银 2 金币",u.allowed(p,v,"guard"),u.work,[p,at,v.id,"guard",""])
	b.act("出粮赈济乡里","wheat","花 4 金币，争取两户支持，民心加 4",u.allowed(p,v,"aid"),u.work,[p,at,v.id,"aid",""])
	b.act("围占公田","quill","花 3 金币强占空田，扩庄一级，庄户将上诉",u.allowed(p,v,"encroach"),u.work,[p,at,v.id,"encroach",""])
	b.nav(name+"庄簿","wheat","照价置田、委任庄官或处理诉状",2,"plot:"+at)
	b.note("当地消息","book",v.last+"    任内支持 %d    家财 %d 金币"%[u.support(v),int(p.gold)],q)


func alliance(v:Dictionary,q:Person) -> void:
	var u:=j.roots
	b.nav("返回庄园宅邸","wheat","已结亲者每年可多得一户支持",2,"local:"+v.at)
	var partner:=u.kin(v)
	if partner!=null:
		b.note("姻亲    "+partner.name,"rings",w.house_name(partner.house)+"愿助守。子女按原有家法继承。",partner)
		return
	var parent:=u.local_parent(v)
	if parent!=null:
		b.note("乡亲相助","banner",parent.name+"的族人仍愿相助，地方实力加 6。成婚后取较强一方。",parent)
	var candidates:=u.matches(v)
	for c:Person in candidates:
		var score:=u.willing(p,q,c)
		var why:=u.allowed(p,v,"marry")
		if not w.is_player_court(q):
			why="此人自行主婚"
		elif score<=0:
			why="对方不肯答应"
		b.act("与"+c.name+"成婚","rings",w.house_name(c.house)+"    %d 岁    意愿 %+d    子女归本家"%[c.age(w.today),score],why,u.work,[p,v.at,v.id,"marry",c.id])
	if not Marriage.free_to_marry(w,q):
		b.note("已有婚配","rings","庄中主事人已有配偶",q)
	elif not w.living.has(j.d.gentry.get(v.at,"")):
		b.act("请媒人走访乡里","rings","花 3 金币，引见一位当地豪族成员",u.allowed(p,v,"visit"),u.work,[p,v.at,v.id,"visit",""])
	elif candidates.is_empty():
		b.note("暂无人选","rings","本地尚无愿意议亲的合适人选")


func seize(v:Dictionary,q:Person) -> void:
	var a:=j.defiance
	var t:Dictionary=j.d.terms.get(q.id,{})
	var name:String=w.by_id[v.at].name
	var val:="朝权 %d    纷争 %d    当地掌控 %d"%[j.s.right,j.s.unrest,int(w.by_id[v.at].control)]
	b.note("原领主    "+w.people[w.by_id[v.at].lord].name,"throne",val)
	var opts:=[["refuse","任满前半年可定夺，交接时须有实力 24"],["chaos","须有实力 22，朝廷衰弱、战乱或当地失控"],["private","须有实力 38，另有两块庄田或当地姻亲"]]
	if t.has("refusal"):
		b.act("撤回拒交决定","quill",GameDate.text(t.until)+"照常交印，保留庄田","",a.start,[p,v.at,v.id,"withdraw"])
	else:
		for opt in opts:
			var why:=a.reason(p,v,opt[0])
			var desc:String=opt[1]
			if why=="":
				match opt[0]:
					"refuse": desc=GameDate.text(t.until)+"交印时扣下税簿，此前可撤回"
					"chaos": desc="趁局势不稳立即夺权，截留六成税兵，朝廷可追讨"
					"private": desc="凭庄田与人脉立即夺权，原领主仍可索还"
			b.act(a.PATHS[opt[0]],"banner",desc,why,a.start,[p,v.at,v.id,opt[0]])
		if t.get("at","")==v.at:
			b.nav("循例请封","quill","征求领主同意，再请朝廷核准",1,"fief:"+q.id)
	b.nav("返回"+name+"宅邸","wheat","募兵、联姻或招徕乡民",2,"local:"+v.at)


func choose(r:Dictionary,key:String,label:String,desc:String,icon:="quill",ref:="") -> void:
	var a:=j.defiance
	b.act(label,icon,desc,a.problem(p,r,key),a.act,[p,r.at,r.id,key,ref])


func contest(r:Dictionary,selection:bool) -> void:
	var a:=j.defiance
	var v:=a.grounds(r)
	var q:Person=w.living[v.who]
	var name:String=w.by_id[r.at].name
	var estimate:="预计追讨 %d    据守 %d"%[a.force(r),a.resistance(r)]
	win.summary=name+"    "+STAGES[r.stage]+"    "+estimate
	if selection and p==k:
		b.nav("返回"+name+"国府","banner","援军会衡量与双方的交情、兵力和路程",0,"strife:"+r.at)
		for u in a.captains(r):
			var man:Person=w.living[u.id]
			choose(r,"summon","请"+man.name+"领兵","意愿 %+d    助力 %d    成行花 12 金币"%[u.will,u.power],"banner",u.id)
		return
	var state:String=r.last if r.last!="" else w.people[r.owner].name+"仍持有名义上的领地"
	if r.stage=="plea":
		state=("另立分家" if r.mode=="branch" else "留在本家")+"，获准补税 10 金币，"+GameDate.text(r.due)+"前裁定"
	elif r.stage=="call":
		state="等候"+w.people[r.ally].name+"答复，"+GameDate.text(r.due)+"到期"
	if not j.secure(r.at):
		state="外敌来袭，暂停征收和交锋"
	b.note(q.name+"据守    已截收 %.1f 金币"%r.taken,"banner",state,q)
	if p==k:
		if r.stage=="plea":
			choose(r,"recognize","追认"+q.name+"领有"+name,"收 10 金币，朝权减 5。原领主可能怨恨","throne")
			choose(r,"reject","驳回追认","保留追讨权，无法立刻夺回税粮")
		if r.stage in ["plea","hold"]:
			choose(r,"dispatch","发兵追讨","花 12 金币，75 天后交锋，双方将有损耗","banner")
			b.nav("借地方豪族之兵","banner","另请一位领主领兵。获胜后能因功升阶",0,"call:"+r.at)
			if r.stage=="hold":
				choose(r,"delay","暂缓追讨","四个月后复议，地方仍在截收税粮")
	elif p.id==r.owner and r.stage in ["hold","plea"]:
		choose(r,"retake","自行收回国府","花 8 金币，只靠本家可用兵力和当地守军","banner")
	elif r.stage=="call" and p.id==r.ally:
		choose(r,"accept","奉命领兵","胜利后官阶提升，出兵会有损耗","banner")
		choose(r,"refuse","拒绝征召","不为朝廷调兵")
	if p==j.houses.head(r.house):
		if r.stage=="hold":
			var hint:="留在本家，获准后补缴 10 金币"
			if k.id!=w.player:
				hint+="    朝廷意愿 %+d"%a.consent(r)
			choose(r,"keep","求朝廷追认",hint)
			choose(r,"branch","追认并另立分家","获准时迁出当地庄田，子孙随分家")
		if r.stage=="march":
			choose(r,"rally","出粮动员乡兵","花 6 金币，本次据守加 10","banner")
		choose(r,"yield","交还税簿","放弃控制，保留庄田和旧交")
		b.nav("回到"+name+"宅邸","wheat","查看庄兵和乡里支持",2,"local:"+r.at)
	b.note("追讨方实力","book","国府守军 %d    朝廷 %d    原领主 %d    援军 %d"%[int(w.by_id[r.at].garrison/12),0 if r.get("local",false) else a.levy(r),a.lord_force(r),a.reinforcements(r)])
	b.note("据守方实力","banner","庄园与乡里 %d    当地征兵 %d    临时动员 %d"%[j.roots.strength(v),a.local_guard(r),r.rally])
	b.note("若主事人去世","book","庄田和人脉留下。庄兵可能离去，新主无力守住时原领主复掌国府。")
