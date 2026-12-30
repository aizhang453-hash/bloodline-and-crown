extends RefCounted
## 各页保留任期编号和审批阶段。刷新时依当前人物重新检查权限。
const Japan:=preload("res://scripts/japan.gd")
const EFFECTS:={"work":"花 5 金币修渠，考绩加 3，地方支持加 3","hearing":"免去开支，外交达 7 时考绩加 2，否则加 1",
	"regular":"入库 6 金币，考绩加 3，民心减 2","light":"入库 2 金币，民心加 8，地方支持加 4",
	"guard":"花 5 金币，武功加 1，掌控加 10","villages":"地方支持加 3，民心与掌控各加 4",
	"check":"入库 4 金币，掌控加 4，考绩加 3","graft":"国司私得 9 金币，考绩减 4。查出后追缴罢官"}
var b:RefCounted
var w:World
var j:Japan
var p:Person
var k:Person
var a:Dictionary
var win:Dictionary


func _init(panel:RefCounted) -> void:
	b=panel
	w=b.w
	j=b.j
	p=b.p
	k=b.k
	a=b.a
	win=b.win


func pages() -> bool:
	var page:String=b.detail.get_slice(":",0)
	var id:String=b.detail.get_slice(":",1)
	match page:
		"local","rise","alliance","strife","call":
			preload("res://scripts/japan_local_panel.gd").new(b).show(page,id)
		"duty":duty(id)
		"fief":fief(id)
		"plot","manage":
			if b.chief and j.province(id):
				plot(id,page=="manage")
			else:
				b.nav("庄园已易主","book","查看本家的庄簿",2)
		"houses":families()
		"regents":regents()
		"tutors":tutors(id)
		"vow":
			if b.chief:
				vow(id)
		"posts":posts()
		_:return false
	if b.rows.is_empty():
		b.nav("回到朝廷","throne","查看当下的朝局",0)
	return true


func pending() -> void:
	for r in j.d.requests.values():
		if j.fiefs.judge(r)!=p:
			continue
		var land:String=w.by_id[r.at].name
		var who:Person=w.people[r.who]
		var label:=("同意割让" if r.stage=="lord" else "朝廷核准")+land
		var why:="" if j.able(p) else "须能亲自裁定"
		b.act(label,"quill",who.name+("另立分家" if r.mode=="branch" else "留在本家")+("，核准后收 8 金币" if r.stage=="lord" else "，原领主已同意交割"),why,j.fiefs.review,[p,r.at,r.id,r.stage,true])
		b.act("驳回"+land+"请封","book",GameDate.text(r.until)+"前答复，原领主保有土地",why,j.fiefs.review,[p,r.at,r.id,r.stage,false])


func cadets() -> void:
	for h in j.d.cadets:
		var r:Dictionary=j.d.cadets[h]
		if r.root!=p.house and h!=p.house:
			continue
		var q:=j.houses.head(h)
		if q!=null and r.get("follow","")==p.id and q.id==r.founder and w.is_landed(q):
			b.act("跟随"+q.name+"去"+w.by_id[r.at].name,"banner","确认后改玩分家，本家继续由"+p.name+"主持","",j.fiefs.follow,[p,h])
		else:
			b.note(w.house_name(h),"banner","出自"+w.house_name(r.root)+"，立家于"+w.by_id[r.at].name,q)


func posts() -> void:
	win.summary="任内考绩达 7 可升阶，低于 3 将停任一年"
	b.nav("举荐国司","quill","查看各地出缺的官位",1)
	for key in j.d.terms:
		var t:Dictionary=j.d.terms[key]
		if p in [k,j.premier()] or w.people[key].house==p.house:
			duty_link(t)
	for r in j.d.log:
		b.note(w.by_id[r.at].name+"    "+w.people[r.who].name+"    "+r.outcome,"quill",GameDate.text(r.day)+"    考绩 %d    入库 %d 金币"%[r.score,r.tax],w.people[r.who])


func duty_link(t:Dictionary) -> void:
	var when:=GameDate.text(t.arrive)+"到任" if w.today<t.arrive else (GameDate.text(t.next)+"再议" if t.next>w.today else "有公文待办")
	b.nav(w.by_id[t.at].name+"国司    "+w.people[t.who].name,"quill",when+"    考绩 %d    地方支持 %d"%[t.score,t.support],1,"duty:"+t.who)


func duty(id:String) -> void:
	var t:Dictionary=j.d.terms.get(id,{})
	var gov:=j.tenure
	if not gov.valid(t):
		b.nav("国司已离任","book","查看历任考课",1,"posts")
		return
	var q:Person=w.living[id]
	var place:String=w.by_id[t.at].name
	var stats:="考绩 %d    地方支持 %d    入库 %d 金币"%[t.score,t.support,t.tax]
	win.summary=place+"国司    "+q.name+"    "+stats
	var control:=gov.control(p,q)
	if w.today<t.arrive:
		b.note("前往"+place,"quill","从"+w.by_id[t.from].name+"出发，"+GameDate.text(t.arrive)+"到任",q)
	elif control:
		if t.next<=w.today:
			var n:=gov.scenario(t)
			b.note(gov.TITLES[n],"book",gov.SCENES[n])
			for key in gov.CHOICES[n]:
				b.act(gov.ACTS[key],"quill",EFFECTS[key],gov.reason(p,t,key),gov.decide,[p,id,t.id,t.cases,key])
		else:
			b.note("已办妥"+t.done,"book",GameDate.text(t.next)+"再议地方事务",q)
	if b.chief and p.house==q.house:
		b.nav(place+"庄簿","wheat","置庄、登记田界、委任庄官",2,"plot:"+t.at)
		if not w.is_landed(q):
			preload("res://scripts/japan_local_panel.gd").new(b).enter(t.at)
			var why:=j.fiefs.land_problem(t.at)
			b.nav("为"+q.name+"请封","banner",why if why!="" else "领主同意后须再请朝廷核准",1,"fief:"+id)
	if p in [k,j.premier()] and q!=p:
		var why:="本任已查过" if t.audited else ("须先办妥两件事务" if t.cases<2 else ("须有 4 金币" if p.gold<4 else ""))
		b.act("派人查账","quill","花 4 金币。贪墨者罢官，清白者考绩加 1",why,gov.audit,[p,id,t.id])
	b.note(j.kin.RANKS[j.kin.rank(q)]+"    "+q.name,"throne",GameDate.text(t.until)+"卸任    俸禄已收 %d 金币"%t.paid,q)
	b.nav("历任考课","book","考绩达 7 可升阶，贪墨停任三年",1,"posts")


func fief(id:String) -> void:
	var t:Dictionary=j.d.terms.get(id,{})
	if not j.tenure.valid(t) or not b.chief or p.house!=w.people[id].house:
		b.nav("查看本家","banner","查看家格与分家",1,"houses")
		return
	var q:Person=w.living[id]
	var land:String=w.by_id[t.at].name
	var f:=j.fiefs
	win.summary=land+"请封    家财 %d 金币    考绩 %d    地方支持 %d"%[int(p.gold),t.score,t.support]
	if w.is_landed(q):
		b.note(q.name+"已受封","banner","实地由家法决定继承，国司仍按期卸任",q)
	else:
		var r:Dictionary=j.d.requests.get(t.at,{})
		var owner:Person=w.people[w.by_id[t.at].lord]
		if not r.is_empty():
			b.note("等候领主答复" if r.stage=="lord" else "领主已同意，等候敕准","quill",GameDate.text(r.until)+"前须办妥，交割时支付 8 金币",owner)
		else:
			b.note("原领主    "+owner.name,"quill","先征得领主同意，再由朝廷核准。交割时支付 8 金币",owner)
			b.act("受封后留在本家","banner",q.name+"领有"+land+"，庄田和家主继承顺序照旧",f.problem(p,q,"keep"),f.apply,[p,id,"keep"])
			b.act("另立同宗分家","banner",q.name+"携子孙与当地庄田立家，退出本家继承",f.problem(p,q,"branch"),f.apply,[p,id,"branch"])
		preload("res://scripts/japan_local_panel.gd").new(b).enter(t.at)
		b.nav(land+"庄簿","wheat","须有登记庄田，地方支持越高，领主越愿意割让",2,"plot:"+t.at)
	b.nav("返回国府","quill",GameDate.text(t.until)+"卸任，过期不再议封",1,"duty:"+id)


func plot(at:String,managers:bool) -> void:
	var d:=j.domains
	var l:=d.plot(p.house,at)
	var c:Dictionary=w.by_id[at]
	var name:String=c.name
	var lvl:=int(a.manors.get(at,0))
	var n:=int(l.get("fields",0))
	var why:="" if j.secure(at) else "战事未平"
	win.summary=name+"    庄园 %d 级    田地 %d 处    家财 %d 金币"%[lvl,n,int(p.gold)]
	if managers and not l.is_empty():
		b.nav("回到"+name+"庄簿","wheat","庄官每年分得 1 金币，管理越好，收租越多",2,"plot:"+at)
		if l.manager!="":
			b.act("卸去庄官","quill","暂由家主自理",why,d.manage,[p,at,"manager",""])
		for q:Person in d.managers(p):
			b.act("委任"+q.name,"quill","管理 %d，净增年租 %d 金币"%[q.skill("stewardship",w.today),clampi(q.skill("stewardship",w.today)/5,0,3)],why,d.manage,[p,at,"manager",q.id])
		return
	if not l.is_empty() and l.case!="":
		if l.has("squat"):
			var lot:String=d.strips(at)[int(l.squat)]
			b.note("庄户的诉状","quill","庄户诉称庄兵圈走了"+lot+"，请求归还公田。")
			b.act("归还"+lot,"wheat","放弃占田，掌控加 8，民心加 10，家族影响加 2",why,d.manage,[p,at,"settle","waive"])
		else:
			b.note("庄户的诉状","quill","庄户联名告到国府，称去年加租后家中无粮可食。")
			b.act("退还多收的租","coins","花 5 金币，民心加 10，家族影响加 2","须有 5 金币" if p.gold<5 else why,d.manage,[p,at,"settle","waive"])
		b.act("驳回庄户","banner","掌控减 10，家族影响减 4，纷争加 6",why,d.manage,[p,at,"settle","keep"])
	for t in j.d.terms.values():
		if t.at==at and w.people[t.who].house==p.house:
			b.nav("返回"+name+"国府","quill","查看本任考绩，办理请封",1,"duty:"+t.who)
	if lvl<3 and at in j.houses.seats(p):
		var fee:=12+lvl*8
		b.act(("置办" if lvl==0 else "扩建")+name+"庄园","wheat","花 %d 金币，每级可登记一处田地"%fee,why if p.gold>=fee else "家财不足",j.houses.invest,[p,at])
	if lvl==0:
		if at not in j.houses.seats(p):
			b.note("暂不能置庄","wheat","本家须有领地，或等国司到任")
		return
	if not l.is_empty():
		preload("res://scripts/japan_local_panel.gd").new(b).enter(at)
		var clerk:String=w.people[l.manager].name if w.living.has(l.manager) else "家主自理"
		var contract:String={"light":"减租","normal":"常租","heavy":"加租"}[l.kind]
		b.nav("庄官    "+clerk,"quill",contract+"    "+(l.record if l.record!="" else "尚未结算年租"),2,"manage:"+at)
	for idx in d.strips(at).size():
		var title:String=d.strips(at)[idx]
		var family:=d.holder(at,idx)
		if family!="":
			b.note(title,"wheat",w.house_name(family)+"持有地契，年租增加 2 金币")
		elif n<lvl:
			b.act("登记"+title,"quill","丈量费 4 金币，年租增加 2 金币",why if p.gold>=4 else "须有 4 金币",d.register,[p,at,idx])
	if l.is_empty():
		if n<lvl and d.strips(at).size()==j.d.plots.get(at,{}).values().reduce(func(v,x):return v+x.fields,0):
			b.note("田界已定","wheat","此地已无空田，仍可收取原有庄租")
		return
	if l.case=="":
		for opt in [["light","减租养民","年租减 2，民心加 6，繁荣加 2"],["normal","恢复常租","按庄田和庄官能力收租"],["heavy","加收一季","年租加 4，民心减 8，庄户将上诉"]]:
			if opt[0]!=l.kind:
				b.act(opt[1],"coins",opt[2],why,d.manage,[p,at,"rent",opt[0]])
	if l.patron=="" and c.lord!=p.id and w.living.has(c.lord):
		b.act("请领主庇护","throne","每年分给"+w.people[c.lord].name+" 1 金币，三年内好感加 15",why,d.manage,[p,at,"patron",c.lord])
	elif w.living.has(l.patron):
		b.note("庇护人    "+w.people[l.patron].name,"throne","每年分得 1 金币",w.people[l.patron])
	if w.living.has(l.stipend):
		b.note("田禄    "+w.people[l.stipend].name,"banner","每年分得 2 金币",w.people[l.stipend])


func families() -> void:
	var u:=j.kin
	win.summary="家格随在任亲族、官阶与影响升降。久不出仕，影响逐年衰减"
	cadets()
	b.nav("下任辅政人选","throne","比较诸家的朝望、姻亲和天皇的支持",1,"regents")
	b.nav("为皇子女择师","book","教满两年，学生继位后会提携恩师一家",1,"tutors")
	var ids:Array=j.s.houses.keys()
	ids.sort_custom(func(x,y):return u.standing(x)>u.standing(y))
	if p.house in ids:
		ids.erase(p.house)
		ids.push_front(p.house)
	for h in ids:
		var head:=j.houses.head(h)
		if not j.local(head) or head==k:
			continue
		var label:String=w.house_name(h)+"    "+u.FAMILIES[u.standing(h)]
		var extra:=j.rule.kin(head)
		b.note(label,"throne","家主"+head.name+"    朝望 %d    影响 %d    "%[j.houses.record(head).court,u.influence(h)]+extra,head)
		for q:Person in w.house_members(h):
			if not j.local(q) or (u.rank(q)==0 and not j.s.office.has(q.id)):
				continue
			var cv:Dictionary=j.d.careers.get(q.id,{})
			var desc:String=cv.get("last","")
			if desc=="":
				desc=q.note if q.note!="" else "任官支持加 %d"%u.support(q)
			b.note(q.name+"    "+u.RANKS[u.rank(q)]+"    "+j.rank(q),"quill",desc,q)


func regents() -> void:
	var v:=j.premier()
	win.summary="家主须有朝望 4、威望 60。朝廷择人时，支持须达 58"
	if v!=null:
		b.note(j.rank(v)+"    "+v.name,"throne","待辅政出缺后重议，朝职不随家业交接",v)
	b.nav("皇子女授业","book","外戚支持加 16，天皇受教满两年时恩师一家另加 12",1,"tutors")
	var group:=j.rule.rivals()
	if group.is_empty():
		b.note("暂时无人可荐","quill","可通过国司考课或核定庄界积累朝望")
	for x in group:
		var q:Person=w.living[x.who]
		var relation:=j.rule.kin(q)
		var a1:Dictionary=j.d.wards.get(k.id,{})
		var taught:bool=a1.get("house","")==q.house and a1.get("years",0)>=2
		var line:String="支持 %d    朝望 %d    "%[x.score,j.houses.record(q).court]+j.kin.RANKS[j.kin.rank(q)]+"    "+relation+("    恩师之家" if taught else "")
		if v==null and p in [k,q]:
			var why:="已有待议奏请" if j.s.petitions.has(p.id) else ("尚须等候" if j.s.next.get(p.id,0)>w.today else "")
			b.act(("任命"+q.name+"辅政" if p==k else "请命辅政"),"throne",line,why,j.rule.request,[p,q.id,"civil",""])
		else:
			b.note(q.name+"    "+w.house_name(q.house),"quill",line,q)


func tutors(id:String) -> void:
	var u:=j.kin
	win.summary="年满六岁可入学。师长须有学识 8 或位列四位以上"
	b.nav("皇室与亲族","rings","查看联姻、母族与婚事",1,"kin")
	var children:=u.royal_children()
	if children.is_empty():
		b.note("宫中尚无幼子女","book","天皇有未成年子女时，可举荐师长")
	for c:Person in children:
		var ward:Dictionary=j.d.wards.get(c.id,{})
		if not ward.is_empty():
			b.note(c.name+"的师长    "+w.people[ward.teacher].name,"book","已授课 %d 年"%ward.years,c)
		elif c.age(w.today)<6:
			b.note(c.name,"book","年满六岁再议",c)
		elif id!=c.id:
			b.nav("为"+c.name+"择师","book","现年 %d 岁，沿用监护和教育规则"%c.age(w.today),1,"tutors:"+c.id)
		else:
			for h in j.s.houses:
				if p!=k and p.house!=h:
					continue
				for t:Person in w.house_members(h):
					if j.able(t) and t!=k and (t.skill("learning",w.today)>=8 or u.rank(t)>=3):
						b.act("请"+t.name+"入宫授业","quill","花 8 金币换任师长，学识 %d"%t.skill("learning",w.today),u.teaching(p,c,t),u.mentor,[p,c.id,t.id])


func vow(id:String) -> void:
	var q:Person=w.living.get(id)
	var u:=j.kin
	if q==null or q.id not in a.retainers:
		b.nav("家臣已离任","banner","回到本家武士名册",3)
		return
	var r:Dictionary=j.d.bonds.get(id,{})
	win.summary=q.name+"    忠诚 %d    主家易主时忠诚减 15，低于 35 则离去"%u.loyal(p,q)
	var partner:=w.partner_of(q)
	if partner!=null:
		b.note("配偶    "+partner.name,"rings",w.house_name(partner.house),partner)
	elif b.b.ui._can_arrange(q):
		var row:Dictionary=b.b.note("为"+q.name+"说亲","rings","按婚约与家族规则商议")
		row.do=b.marriage.bind(id)
		b.rows.append(row)
	b.act("赏赐家臣","coins","花 6 金币，忠诚加 20","今年已赏过" if r.get("next",0)>w.today else ("须有 6 金币" if p.gold<6 else ""),u.serve,[p,id,"reward",""])
	if w.living.has(r.get("promise","")):
		b.note("家职传给"+w.people[r.promise].name,"book","未成年时暂留家职",w.people[r.promise])
	else:
		for child:Person in w.legal_children(q):
			if child.alive and child.house==q.house:
				b.act("许诺由"+child.name+"接任","book","父母去世后可接任，忠诚加 8","",u.serve,[p,id,"promise",child.id])
	if r.get("village","")!="":
		b.note("田禄    "+w.by_id[r.village].name,"wheat","每年从租金中分得 2 金币，忠诚逐年提高")
	else:
		var found:=false
		for at in a.manors:
			var l:=j.domains.plot(p.house,at)
			if not l.is_empty() and l.stipend=="":
				found=true
				b.act("给付"+w.by_id[at].name+"田禄","wheat","每年分租 2 金币，忠诚加 15，地契留在本家","" if j.secure(at) else "战事未平",u.serve,[p,id,"pension",at])
		if not found:
			b.nav("置庄给禄","wheat","登记庄田后可分租给家臣",2)
	for c in w.lands_of(p):
		if j.province(c.id) and j.fiefs.land_problem(c.id)=="":
			var why:=w.grant_problem(p,q,w.today)
			if j.d.requests.has(c.id):
				why="正在议封"
			b.act("实授"+c.name,"banner","家臣成为领主，家职和田禄收回，子孙按当地家法继承",why if u.loyal(p,q)>=65 else "忠诚须达 65",u.reward_land,[p,id,c.id])
	b.nav("回到武家","banner","查看其余家臣",3)
