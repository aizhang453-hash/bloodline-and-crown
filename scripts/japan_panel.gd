extends RefCounted
const Japan:=preload("res://scripts/japan.gd")
const Book:=preload("res://scripts/chronicle.gd")
const Story:=preload("res://scripts/history_japan.gd")
const CourtsPanel:=preload("res://scripts/japan_courts_panel.gd")
const PalacePanel:=preload("res://scripts/japan_palace_panel.gd")
var b:RefCounted
var w:World
var j:Japan
var p:Person
var k:Person
var win:Dictionary
var detail:String
var s:Dictionary
var a:Dictionary
var rows:=[]
var home:=false
var chief:=false


func _init(panel:RefCounted) -> void:
	b=panel
	w=b.w
	j=w.orient.jp
	s=j.s
	k=j.throne()
	p=b.h
	win=b.win
	detail=win.get("detail","")
	home=j.local(p)
	chief=j.houses.eligible(p)
	if home and s.houses.has(p.house):
		a=s.houses[p.house]


func note(title:String,icon:String,line:String,q:Person=null) -> void:
	var row:Dictionary=b.note(title,icon,line)
	if q!=null:
		row.person=q
	rows.append(row)


func nav(title:String,icon:String,line:String,tab:int,item:="") -> void:
	rows.append(b.link(title,icon,line,"japan",tab,item))


func act(title:String,icon:String,line:String,why:String,cb:Callable,args:Array) -> void:
	rows.append(b.button(title,icon,line,why,j.order.bind(cb,args),true))


func pages() -> Array:
	if s.is_empty():
		note("平安京","book","本局没有载入东亚地区")
		return rows
	win.summary="朝权 %d    纷争 %d    %s"%[s.right,s.unrest,"尚未开府" if s.bakufu.is_empty() else w.by_id[s.bakufu.at].name+"幕府"]
	if win.tab==7:
		tales()
	elif win.tab==8:
		records()
	elif k==null:
		note("朝廷离京","book","平安京已失守，朝职和幕府暂时无法运作")
	elif home and detail.get_slice(":",0) in ["courts","assembly","oaths","envoys","remove_seat","terms"]:
		CourtsPanel.new(self).show(detail.get_slice(":",0),detail.get_slice(":",1))
	elif home and detail.get_slice(":",0) in ["retire","palace","hire","sponsor","board","officer","petition","hear"]:
		PalacePanel.new(self).show(detail.get_slice(":",0),detail.substr(detail.find(":")+1))
	elif home and preload("res://scripts/japan_office_panel.gd").new(self).pages():
		pass
	elif win.tab==0:
		court()
	elif not home:
		nav("平安京来信","book","当地家主可参与任官和开府。各地都能查阅史话",7)
		nav("诸家纪事","quill","查阅本局的朝廷任命和幕府兴亡",8)
	elif win.tab==6:
		govern()
	elif win.tab==1:
		office()
	elif not chief:
		nav("地方家主","banner","由成年臣属家主经营家业、结盟和统兵",0)
	elif win.tab==2:
		manor()
	elif win.tab==3:
		troops()
	elif win.tab==4:
		coalition()
	elif win.tab==5:
		found()
	return rows


func court() -> void:
	var r:=j.rule
	var v:=j.premier()
	var g:=j.general()
	if home:
		var ext:=preload("res://scripts/japan_office_panel.gd").new(self)
		preload("res://scripts/japan_local_panel.gd").new(self).notices()
		ext.pending()
		ext.cadets()
		PalacePanel.new(self).entry()
		CourtsPanel.new(self).entry()
		for t in j.d.terms.values():
			if w.people[t.who].house==p.house:
				ext.duty_link(t)
		for uid in s.petitions:
			var t:Dictionary=s.petitions[uid]
			if r.judge_for(t.kind)==p:
				var who:Person=w.people[t.who]
				var line:String=who.name+r.NAMES[t.kind]+("，任所"+w.by_id[t.at].name if j.province(t.at) else "")
				act("准奏    "+who.name,"quill",line,"",r.judge_request,[p,uid,t.id,true])
				act("驳回奏请","book",GameDate.text(t.end)+"前裁定，驳回后一年不能再请","",r.judge_request,[p,uid,t.id,false])
	note("天皇    "+k.name,"crown","国司任命由"+(r.judge_for("province").name if r.judge_for("province")!=k else "天皇本人")+"裁决，开府须获天皇敕命",k)
	if v!=null:
		note(j.rank(v)+"    "+v.name,"throne",w.house_name(v.house)+"    "+r.kin(v)+"    "+GameDate.text(s.since)+"起掌政",v)
	if g!=null:
		nav("征夷大将军    "+g.name,"banner",w.by_id[s.bakufu.at].name+"幕府    威信 %d"%s.bakufu.order,6)
	if not home:
		nav("日本史话","book","从平安初年的宫争到武家执政",7)
		return
	if s.petitions.has(p.id):
		var t:Dictionary=s.petitions[p.id]
		note("奏请待议","quill",w.people[t.who].name+r.NAMES[t.kind]+"，由"+r.judge_for(t.kind).name+"裁决")
	if v==null and p==k:
		nav("任命辅政","throne","比较各家支持，亲自选定辅政人选",1,"regents")
	if p==k:
		act("召集诸家","quill","每年一次，花 12 金币。朝权加 9，纷争减 4","今年已召集" if s.restoration.get("next",0)>w.today else ("须有 12 金币" if p.gold<12 else ""),r.restoration,[p,"summon"])
		if v!=null:
			act("罢去辅政" if j.insei.presides() else "收回任命权","throne","罢去"+v.name+("，国司仍由上皇裁定" if j.insei.presides() else "，天皇亲自裁定国司"),"朝权须达 55" if s.right<55 else "",r.restoration,[p,"dismiss"])
		if not s.bakufu.is_empty():
			act("收回兵权","banner","解散幕府，各家仍保有领地","朝权须达 65 且超过幕府威信" if s.right<65 or s.right<=s.bakufu.order else "",r.restoration,[p,"reclaim"])
	elif p==v:
		nav("举荐国司" if j.insei.presides() else "裁定国司","quill","举荐本家或其他公卿，三年任满",1)
		act("辞去辅政","throne","交还辅政之职，朝权加 12","",r.restoration,[p,"resign"])
	elif chief and p!=g:
		if v==null:
			ask(p,"civil","","请命辅政")
		act("奉诏拥立","crown","花 25 威望，朝权加 12。幕臣将退出幕府","已奉诏" if s.edicts.get(p.house,0)>w.today else ("须有 25 威望" if p.prestige<25 else ""),r.restoration,[p,"back"])
	nav("公卿诸家","throne","家格、个人官阶与皇子女教育",1,"houses")
	nav("皇室与亲族","rings","查阅姻亲，替家人安排婚事",1,"kin")
	if chief:
		nav("本家庄园","wheat","朝望 %d    武功 %d    庄园 %d 级"%[a.court,a.arms,j.houses.built(p)],2)


func ask(q:Person,kind:String,at:String,title:String) -> void:
	var r:=j.rule
	var why:=r.requirements(q,kind,at)
	if s.petitions.has(p.id):
		why="已有待议奏请"
	elif s.next.get(p.id,0)>w.today:
		why=GameDate.text(s.next[p.id])+"可再请"
	var text:="由"+r.judge_for(kind).name+"裁决"
	if r.judge_for(kind)==p:
		text="立即任命，三年后卸任"
	elif r.judge_for(kind).id!=w.player:
		text+="，支持 %d，须达 %d"%( [r.mandate(q,kind),r.threshold(kind)] )
	if not a.is_empty() and a.pledge!="" and kind=="province":
		text="兑现举荐承诺" if a.pledge==q.house else "若受任将失信，盟友退盟，威望减 35"
	act(title,"quill",text,why,r.request,[p,q.id,kind,at])


func marriage(_ev:Array,uid:String) -> Dictionary:
	var q:Person=w.living.get(uid)
	if q==null or not b.ui._can_arrange(q):
		return j.result(false,"亲事已有变化")
	b.ui.show_person(uid)
	b.ui._open_match()
	return j.result(true,"")


func office() -> void:
	if detail=="kin":
		win.summary="天皇母族或皇室姻亲，奏请出仕与辅政时支持加 16"
		nav("皇子女授业","book","为皇子女选师，经营师生情分",1,"tutors")
		for id in [k.mother,k.spouse]:
			if w.people.has(id):
				var who:Person=w.people[id]
				note(("生母    " if id==k.mother else "配偶    ")+who.name,"rings",w.house_name(who.house),who)
		for q:Person in w.house_members(p.house):
			if b.ui._can_arrange(q):
				var row:Dictionary=b.note("为"+q.name+"说亲","rings","由双方按现有婚姻规则商议")
				row.do=marriage.bind(q.id)
				rows.append(row)
		return
	var can:bool=j.rule.judge_for("province")==p
	win.summary="任期三年    "+("你掌管任命" if can else "任所给予俸禄和经营庄园的资格")
	if detail.begins_with("seat:"):
		var at:=detail.substr(5)
		if not j.province(at):
			return
		var why:=j.fiefs.land_problem(at)
		nav(w.by_id[at].name+"国司","quill",why if why!="" else "有可授实地，经营得当可向领主请封",1)
		var candidates:=[]
		for h in s.houses:
			if not can and h not in j.houses.allies(p.house):
				continue
			for q:Person in w.house_members(h):
				if j.rule.requirements(q,"province",at)=="":
					if q.house==p.house or a.get("pledge","")==q.house:
						candidates.push_front(q)
					else:
						candidates.append(q)
		for q:Person in candidates:
			ask(q,"province",at,("任命" if can else "举荐")+q.name+"    "+w.house_name(q.house))
		if candidates.is_empty():
			note("无人可荐","book","本家和盟家暂时没有可赴任的成年成员")
		return
	var ext:=preload("res://scripts/japan_office_panel.gd").new(self)
	ext.pending()
	ext.cadets()
	for t in j.d.terms.values():
		if w.people[t.who].house==p.house:
			ext.duty_link(t)
	nav("赴任与考课","quill","处理公文、查账、查看历任考绩",1,"posts")
	nav("公卿诸家","throne","查看官阶、家格和分家",1,"houses")
	nav("皇室与亲族","rings","安排本家婚事，查看天皇母族和配偶",1,"kin")
	if can or chief:
		for c in w.counties_of(k.realm):
			if j.secure(c.id) and not w.service.s.seats.has(c.id) and not j.d.holds.has(c.id):
				nav(c.name+"国司出缺","quill","当地领主"+w.people[c.lord].name+"继续管理领地",1,"seat:"+c.id)


func manor() -> void:
	var u:=j.houses
	win.summary="家财 %d    上年实收 %d    朝望 %d    武功 %d"%[int(p.gold),a.balance,a.court,a.arms]
	preload("res://scripts/japan_office_panel.gd").new(self).cadets()
	for at in j.d.locals.get(p.house,{}):
		preload("res://scripts/japan_local_panel.gd").new(self).enter(at)
	var letter:Dictionary=s.letters.get(p.house,{})
	if not letter.is_empty() and letter.stage!="done":
		var spot:String=w.by_id[letter.at].name
		var disabled:="" if j.secure(letter.at) else "等当地安定后再处理"
		if letter.stage=="petition":
			note(spot+"的两本租簿","book","新簿把河滩也算作水田，十户佃农捧着旧契等在门外。")
			act("承认旧契","quill","减租 6 金币，民心加 8，来年再看收成",disabled if disabled!="" else ("须有 6 金币" if p.gold<6 else ""),u.answer,[p,letter.stage,"remit"])
			act("照新簿收租","coins","多收 5 金币，民心减 8，庄户可能上诉",disabled,u.answer,[p,letter.stage,"collect"])
		elif letter.stage=="hearing":
			note(spot+"庄户上诉","book",w.people[letter.sign].name+"签发的租簿送到了国府，家主须作答复。")
			act("退还田租","quill","花 8 金币，民心加 10，朝望加 2",disabled if disabled!="" else ("须有 8 金币" if p.gold<8 else ""),u.answer,[p,letter.stage,"rectify"])
			act("维持原判","banner","掌控减 10，威望减 15，纷争加 8",disabled,u.answer,[p,letter.stage,"maintain"])
		else:
			note(spot+"的旧契","book",GameDate.text(letter.due)+"后再看"+("庄户收成" if letter.choice=="remit" else "国府答复"))
	if not a.job.is_empty():
		note("差事在身","quill",w.by_id[a.job.at].name+"，"+GameDate.text(a.job.due)+"后交差")
	elif a.last!="":
		note("上次差事","quill",a.last)
	if detail.begins_with("work:"):
		var at:=detail.substr(5)
		if at not in u.seats(p):
			nav("任所已变","book","重新选择驻地",2)
			return
		var why:="须等到"+GameDate.text(a.next) if a.next>w.today else ("" if j.secure(at) else "当地战事未平")
		nav(w.by_id[at].name,"book","每年可办一次差事，三个月后交差",2)
		act("核定庄界","quill","查明田契，提高民心与朝望",why,u.service,[p,at,"estate"])
		if w.is_landed(p):
			if p.gold<5:
				why="军粮须花 5 金币"
			act("整顿巡守","banner","军粮 5 金币，提高掌控和武功",why,u.service,[p,at,"guard"])
			act("奉命平乱","banner","军粮 5 金币，有功时获双倍武功","须掌控低于 80 或纷争至少 35" if s.unrest<35 and w.by_id[at].control>=80 else why,u.service,[p,at,"peace"])
		return
	for at in u.seats(p):
		var lv:=int(a.manors.get(at,0))
		var fee:=12+lv*8
		var why:="庄园已满三级" if lv>=3 else ("须有 %d 金币"%fee if p.gold<fee else ("" if j.secure(at) else "当地战事未平"))
		var name:String=w.by_id[at].name
		act(name+"庄园    %d 级"%lv,"wheat","扩建花 %d 金币，每级年租 3 金币"%fee if lv<3 else "年租 9 金币",why,u.invest,[p,at])
		if lv>0:
			nav(name+"庄簿","wheat","登记田地、委任庄官、分配庄租",2,"plot:"+at)
		nav("到"+name+"办差","quill","核定庄界或领兵巡守" if w.is_landed(p) else "核定庄界，积累朝望",2,"work:"+at)
	for at in a.manors:
		if at not in u.seats(p):
			nav(w.by_id[at].name+"旧庄","wheat","保留家产，查看庄簿与租金",2,"plot:"+at)
	if u.seats(p).is_empty():
		nav("求取任所","quill","有任所可开办庄园",1)


func troops() -> void:
	win.summary="实兵 %d    武功 %d    家臣 %d 人"%[j.rule.men(p),a.arms,a.retainers.size()]
	if not w.is_landed(p):
		nav("先在京中出仕","quill","领地家主才可组建军队",1)
		return
	nav("领兵巡守","banner","在本家庄园选择办差，亲自积累武功",2)
	for code in ["local_yamato_0","local_yamato_2"]:
		var name:String=Troops.TYPES[code].name
		var desc:="招募 %d 人，花 %d %s"%[Troops.TYPES[code].men,int(w.troops.cost(p,code)),w.troops.currency(p)]
		rows.append(b.task("招募"+name,"banner",desc,w.troops.recruit_problem(p,code),w.troops.recruit.bind(p,code),true))
	for id in a.retainers:
		var q:Person=w.people[id]
		nav("家臣    "+q.name,"banner","忠诚 %d    武力 %d    婚事、家职与田禄"%[j.kin.loyal(p,q),q.skill("prowess",w.today)],3,"vow:"+id)
	for id in a.get("waiting",{}):
		if w.living.has(id):
			note("留职    "+w.people[id].name,"book","成年后可接任家职",w.people[id])
	if a.retainers.size()<3:
		rows.append(b.task("招来武士","banner","花 %d 金币，请来两位武士"%Troops.INVITE_GOLD,w.troops.invite_problem(p),w.troops.invite.bind(p),true))
		for q:Person in j.houses.retainers(p):
			act("收为家臣    "+q.name,"banner","武力 %d，发家禄 8 金币"%q.skill("prowess",w.today),"须有 8 金币" if p.gold<8 else "",j.houses.marshal,[p,q.id])


func coalition() -> void:
	var u:=j.houses
	var lead:=u.leader(p.house)
	win.summary="家势 %d    支持 %d 家    威望 %d"%[u.clout(p),u.allies(p.house).size(),int(p.prestige)]
	if detail.begins_with("invite:"):
		var q:Person=w.living.get(detail.substr(7))
		nav("返回同盟","banner","花 20 威望，意愿达到 45 可结盟",4)
		if not u.eligible(q):
			return
		note(q.name,"banner","家势 %d    对你好感 %d"%[u.clout(q),q.opinion_of(p).total],q)
		act("相约互保","quill","意愿 %d，双方可接济彼此"%u.persuade(p,q,false),u.invitation(p,q,false),u.invite,[p,q.id,false])
		act("许诺下次举荐","quill","意愿 %d，改荐他人将失去盟友"%u.persuade(p,q,true),u.invitation(p,q,true),u.invite,[p,q.id,true])
		return
	if a.pledge!="":
		nav("有约在先","quill","下一次须举荐"+w.house_name(a.pledge)+"的人",1)
	if lead!="":
		note("盟主    "+w.house_name(lead),"banner","家势 %d    由各家继任者接续盟约"%u.clout(u.head(lead)),u.head(lead))
		for id in u.allies(p.house):
			var q:=u.head(id)
			if q!=null and p!=q:
				act("接济"+q.name,"coins","送 8 金币，盟友好感加 20，领地掌控加 6","本年已援助" if a.paid>w.today else ("家财不足" if p.gold<8 else ""),u.relieve,[p,q.id])
		if lead!=p.house:
			act("争夺盟主","banner","须花 60 威望，家势超过盟主至少 4 点","尚不足以争位" if p.prestige<60 or u.clout(p)<u.clout(u.head(lead))+4 else "",u.bloc_action,[p,lead,"lead"])
		act("退出同盟","banner","失去 20 威望，两年不能另投","",u.bloc_action,[p,lead,"leave"])
	if lead in ["",p.house] and u.allies(p.house).size()<6:
		var list:=[]
		for h in s.houses:
			var q:=u.head(h)
			if u.eligible(q) and p!=q and u.leader(h)=="":
				list.append(q)
		list.sort_custom(func(x,y):return u.persuade(p,x,false)>u.persuade(p,y,false))
		for q:Person in list:
			nav("结交"+q.name,"banner","%s    领地 %d    意愿 %d"%[w.house_name(q.house),w.lands_of(q).size(),u.persuade(p,q,false)],4,"invite:"+q.id)


func found() -> void:
	var r:=j.rule
	var m:=r.power(p)
	var vacant:bool=not s.bakufu.is_empty() and j.general()==null
	if j.general()!=null:
		nav("已有幕府","banner",w.by_id[s.bakufu.at].name+"幕府由"+j.general().name+"掌管",6)
		return
	if vacant:
		win.summary="将军出缺    "+GameDate.text(s.bakufu.due)+"前须有人接任"
		note("旧部争位","quill","原幕府成员须有实兵 30、武功 1 和威望 30")
	else:
		win.summary="尚未开府    诸家共推盟主，天皇裁定敕命"
		nav("诸家拥戴","banner","须为盟主    支持 %d / 3 家    安定领地 %d / 5"%[m.houses,m.lands.size()],4)
		nav("财力与战功","wheat","庄园 %d / 2 级    武功 %d / 3    威望 %d / 120"%[m.manors,m.arms,int(p.prestige)],2)
		nav("本家军队","banner","实兵 %d / 60    只计仍在队的常备兵"%m.men,3)
	for c in w.lands_of(p):
		if j.province(c.id):
			ask(p,"succeed" if vacant else "found",c.id,"在"+c.name+("接任将军" if vacant else "请命开府"))
	if not w.is_landed(p):
		note("没有领地","book","须在自己的领地设立本阵")


func govern() -> void:
	var g:=j.general()
	var x:Dictionary=s.bakufu
	if x.is_empty():
		nav("尚未开府","banner","查看当前支持和兵力",5)
		return
	if g==null:
		nav("将军出缺","banner",GameDate.text(x.due)+"前由旧部争取敕命",5)
		return
	win.summary="%s幕府    威信 %d    诸家 %d    失势 %d / 6 月"%[w.by_id[x.at].name,x.order,x.council.size(),x.weak]
	var issuer:=j.board.appoints()
	if p==issuer and detail.begins_with("post:"):
		var at:=detail.substr(5)
		if not j.province(at):
			return
		nav(w.by_id[at].name+"幕职","banner","任期三年，各花 15 威望，不改变领地归属",6)
		for h in x.council:
			var q:=j.houses.head(h)
			if q==null or q==p:
				continue
			for role in j.rule.POSTS:
				if j.rule.can_post(p,q,at,role):
					var line:="征召兵加 60，每年提高掌控" if role=="guard" else "年得 3 金币，另缴幕府 2 金币，民心减 3"
					act(q.name+"任"+j.rule.POSTS[role],"quill",line,"须有 15 威望" if p.prestige<15 else "",j.rule.post,[p,q.id,at,role])
		if rows.size()==1:
			note("暂无人选","book","每家只能各领一份守护和地头职务")
		return
	nav("幕府评定","quill","择任执权、裁断年贡与幕职，现由"+issuer.name+"任官",6,"board")
	note("将军    "+g.name,"throne","不足两家支持、本阵失守或威信低于 20，持续半年便散府",g)
	for t in x.posts.values():
		note(w.by_id[t.at].name+j.rule.POSTS[t.role],"quill",w.people[t.id].name+"    "+GameDate.text(t.due)+"卸任"+("    地头请" if t.has("contract") else ""),w.people[t.id])
	if p==g:
		act("交还兵权","quill","解散幕府，守护和地头一并卸任","",j.rule.restoration,[p,"return"])
	if p==issuer:
		for h in x.council:
			var q:=j.houses.head(h)
			if q!=null:
				for c in w.lands_of(q):
					if j.secure(c.id):
						nav(c.name+"任官","banner","在"+q.name+"的领地任命守护或地头",6,"post:"+c.id)
	else:
		nav("朝廷与幕府","quill","查看朝权和天皇的诏令",0)


func tales() -> void:
	win.summary="史书记载    局中依时势而定" if w.rules.timeline=="historical" else "本局关闭历史事件，仍可翻阅史料"
	for id in Story.IDS:
		if detail in Story.IDS and detail!=id:
			continue
		var item:Dictionary=Book.by_id[id]
		if detail==id:
			nav(item.title,"book","返回史话",7)
			note(Book.date_text(item),"quill",item.fact)
			if w.chronicle.reports.has(id):
				note("本局未发生","book",w.chronicle.reports[id])
			for e in w.chronicle.entries:
				if e.id==id:
					note(e.title,"book",e.choice if e.choice!="" else e.result)
			return
		var line:String=item.fact
		if w.chronicle.reports.has(id):
			line="本局未发生，"+w.chronicle.reports[id]
		nav(Book.date_text(item)+"    "+item.title,"book",line,7,id)


func records() -> void:
	win.summary="平安京与地方诸家    幕府兴亡 %d 次"%s.terms.size()
	for term in s.terms:
		note(w.by_id[term.at].name+"幕府","banner",GameDate.text(term.start)+"开府，"+GameDate.text(term.end)+"因"+term.why+"解散")
	for text in s.news:
		note(text.split("    ")[0],"book",text.get_slice("    ",1))
	if rows.is_empty():
		note("诸家纪事","book","朝职更替和地方消息会记在这里")
