extends RefCounted
## 营地沿用权力之路的同一套翻页、人物头像和确认框。
var u:CampaignPanel
var w:World
var h:Person
var a:Dictionary
var g:HouseService
var c:HouseService.Company
var b:HouseService.Patron
var detail:String


func _init(menu:CampaignPanel)->void:
	u=menu
	w=u.w
	h=u.h
	g=w.service
	c=g.company
	b=g.patron
	a=g.camp(h)
	detail=u.win.get("detail","")


func title()->String:
	return "%s    全营 %d 人    口粮 %d / %d    完成委托 %d 次"%[w.by_id[a.at].name,c.members(h).size()+1,c.stock(a),c.capacity(a),a.done]


func pages()->Array:
	if a.is_empty():
		if u.win.tab==8:
			return court()
		u.win.summary=w.title_of(h)+"    "+h.name
		return [u.note("流浪家族","banner","有营地时可分派同伴、筹粮和迁营"),u.link("延请文士","quill","以东家的身份聘人撰辞或讲读","service",8)]
	u.win.summary=title()
	match int(u.win.tab):
		6:return people()
		7:return supplies()
		8:return letters()
	if not a.job.is_empty():
		return progress()
	if int(u.win.tab)==1:
		return jobs()
	return camp()


func camp()->Array:
	var rows:=[]
	if a.last!="":
		rows.append(u.note("最近的差事","book",a.last))
	rows.append(u.link("寻找委托","banner","雇主包食宿，交差后在目的地扎营","service",1))
	rows.append(u.link("分派同伴","council","家人可以帮忙，也可雇当地人领路、管粮和掌书","service",6))
	rows.append(u.link("筹粮和迁营","wheat","查看路程和口粮，自选下一处落脚地","service",7))
	rows.append(u.link("拜访东家","quill","议定聘金，结识愿意接济的领主","service",8))
	rows.append(u.task("整修营地","tower","现有 %d 级。花 10 金币，普通委托多得 3 金币，增储 10 份粮"%a.level,"已到顶级" if a.level>=3 else ("需要 10 金币" if h.gold<10 else ""),g.improve.bind(h)))
	var why:String="先做一份委托" if a.done<1 else ("已在任上" if g.post(h)!="" else ("此处已有官员" if g.s.seats.has(a.at) else ("此处暂不任官" if g.no_appointment(a.at) else "")))
	rows.append(u.task("求任行省官","decree","任期三年，每年 3 金币，不世袭",why,g.service.bind(h)))
	var land:=g.available(h)
	var label:String="请求封地" if land.is_empty() else "请求获封"+land.name
	rows.append(u.button(label,"crown","三次委托及 25 金币，须当地领主和平且有余地","条件不足" if land.is_empty() else "",u._settle,true))
	return rows


func progress()->Array:
	var j:Dictionary=a.job
	var dest:String=w.by_id[j.to].name
	var label:String
	if j.kind==-1:
		label="返回旧营地" if j.get("back",false) else "全营迁往"+dest
	elif j.kind==-2:
		label=w.people[j.host].name+"聘你"+b.TERMS[j.task][0]
	else:
		label=g.JOBS[int(j.kind)][0]
	var status:String="在"+dest+"办事" if j.landed else GameDate.text(int(j.arrival))+"抵达"+dest
	if j.kind!=-1:
		status+="，"+GameDate.text(int(j.until))+"交差"
	var rows:=[u.note(label,"banner",status)]
	if j.kind==-2:
		rows.append(u.note("聘约","quill","聘金 %d 金币。约定用%s，交差时核对学识和语言"%[j.fee,Cultures.LANGUAGES.get(j.lang,"当地话")]))
		if j.get("return",0)>0:
			rows.append(u.note("归期","t_horse","已备返程口粮，交差后用 %d 天返回%s"%[j["return"],w.by_id[j.origin].name]))
	if j.get("back",false):
		rows.append(u.note("最近的差事","book",a.last))
	rows.append(u.link("查看同伴","council","途中不能更换分工","service",6))
	return rows


func nearby()->Array:
	var places:Array=w.by_id[a.at].neighbors.duplicate()
	for edge in w.warfare._graph[a.at]:
		if not places.has(edge[0]):
			places.append(edge[0])
	return places


func jobs()->Array:
	var rows:=[]
	var places:=nearby()
	for index in places.size():
		var dest:String=places[index]
		var kind:int=(index+int(a.done))%g.JOBS.size()
		var info:Array=g.JOBS[kind]
		var ticks:=w.warfare.days_between(a.at,dest)
		if not is_finite(ticks):
			continue
		var days:=c.days(h,ticks)+int(info[2])
		var extra:=c.bonus(h,kind)
		var pay:int=9+3*int(a.level)+h.skill(info[1],w.today)/2+extra
		var desc:String="%d 天，约 %d 金币和 15 威望，包食宿"%[days,pay]
		if extra>0:
			desc+="。含同伴加酬 %d 金币"%extra
		rows.append(u.task(info[0]+"    "+w.by_id[dest].name,"banner",desc,c.ready(h),g.depart.bind(h,dest,kind)))
	return rows


func relation(q:Person)->String:
	if h.living_spouse()==q or q in w.wives_of(h):
		return "配偶"
	if w.legal_child(h,q):
		return "女儿" if q.female else "儿子"
	return "同伴"


func people()->Array:
	var rows:=[]
	var roster:=c.members(h)
	var why:=c.ready(h)
	if detail in c.DUTIES:
		var info:Array=c.DUTIES[detail]
		u.win.summary=info[0]+"    "+info[2]
		rows.append(u.link("返回同伴","book","一人只能当一份差","service",6))
		var current:=c.officer(h,detail)
		if current!=null:
			rows.append(u.task("让"+current.name+"歇息","decree","留在营中，暂不当值",why,c.assign.bind(h,detail,null)))
		for q:Person in roster:
			if current==q:
				continue
			var desc:String="%s，%d 岁，%s %d"%[relation(q),q.age(w.today),Traits.skill_info(info[1]).name,q.skill(info[1],w.today)]
			var prior:String=a.get("roles",{}).find_key(q.id) if a.get("roles",{}).values().has(q.id) else ""
			if prior!="":
				desc+="。原任"+c.DUTIES[prior][0]
			var row:=u.task("交给"+q.name,"quill",desc,why if why!="" else c.fit(q),c.assign.bind(h,detail,q))
			row.person=q
			rows.append(row)
		rows.append(u.task("招募当地"+info[0],"coins","花 5 金币雇一名当地人。有空缺时直接上任",c.hire_problem(h),c.hire.bind(h,detail),true))
		return rows
	for role in c.DUTIES:
		var info:Array=c.DUTIES[role]
		var q:=c.officer(h,role)
		var name:String="待选" if q==null else q.name
		var desc:String=info[2]
		var former:Person=w.people.get(a.get("roles",{}).get(role,""))
		if q!=null:
			desc=Traits.skill_info(info[1]).name+" "+str(c.strength(h,role))+"，"+desc
		elif former!=null:
			if not former.alive:
				desc=former.name+"已于"+GameDate.text(former.death_day)+"去世，可另选一人"
			else:
				desc=former.name+"不在营中，暂时无法当值"
		var row:=u.link(info[0]+"    "+name,"banner",desc,"service",6,role)
		if q!=null:
			row.person=q
		rows.append(row)
	for q:Person in roster:
		var desc:String="%d 岁，军事 %d，管理 %d，学识 %d"%[q.age(w.today),q.skill("martial",w.today),q.skill("stewardship",w.today),q.skill("learning",w.today)]
		if not q.adult(w.today):
			desc="随家人同行，%d 岁，成年后可当值"%q.age(w.today)
		var row:=u.note(relation(q)+"    "+q.name,"book",desc)
		if c.leader(q)==h:
			row=u.task("辞退"+q.name,"banner",desc,why,c.dismiss.bind(h,q),true)
		row.person=q
		rows.append(row)
	return rows


func supplies()->Array:
	if not a.job.is_empty():
		return progress()
	var rows:=[]
	var places:=nearby()
	var k:=w.ruler(w.by_id[a.at].holder)
	for id in [k.id]+a.get("ties",{}).keys():
		var q:Person=w.living.get(id)
		if q==null or q.realm=="":
			continue
		var dest:String=w.realms[q.realm].capital
		if dest!=a.at and dest not in places:
			places.append(dest)
	if detail!="" and detail in places:
		rows.append(u.link("返回行程","book","比较其他路线","service",7))
		var trip:=c.route(h,a.at,detail)
		if not trip.is_empty():
			rows.append(u.note("沿途经过","ship" if trip.sea else "mountain","、".join(trip.via)))
			var desc:String="同行 %d 人，走 %d 天，取用 %d 份口粮"%[trip.family,trip.days,trip.food]
			if w.memory.affected(detail):
				rows.append(u.note("当地正有疫病","herbs","可先查看疫区，再决定是否出发"))
			rows.append(u.task("迁往"+w.by_id[detail].name,"banner",desc,c.march_problem(h,detail,trip),c.march.bind(h,a.at,detail),true))
		return rows
	var gap:=c.capacity(a)-c.stock(a)
	rows.append(u.task("就地采集","herbs","可得 %d 份口粮，每三十天一次"%mini(gap,c.yield_at(h)),c.food_problem(h,false),c.supply.bind(h,false)))
	rows.append(u.task("向集市买粮","wheat","花 2 金币，补充 %d 份口粮"%mini(gap,14),c.food_problem(h,true),c.supply.bind(h,true)))
	for at in places:
		var trip:=c.route(h,a.at,at)
		if trip.is_empty():
			continue
		var desc:String="%d 天，需 %d 份口粮"%[trip.days,trip.food]
		if trip.sea:
			desc+="，途中乘船"
		if w.memory.affected(at):
			desc+="，有疫病"
		rows.append(u.link("去"+w.by_id[at].name,"ship" if trip.sea else "mountain",desc,"service",7,at))
	return rows


func offer(k:Person,p:Person,at:String,origin:String,kind:String)->Dictionary:
	var terms:Array=b.TERMS[kind]
	var lang:String=Cultures.LANGUAGES.get(b.language(k,kind),"当地话")
	var why:=b.problem(k,p,at,origin,kind)
	var desc:String="%s，%d 天，聘金 %d 金币"%[lang,terms[1],terms[2]]
	var label:String=terms[0]
	if p==null:
		label="延请文士"+label
		desc+="。得"+("25 威望" if kind=="verse" else "200 学识经验")
	else:
		var trip:=c.route(h,origin,at,kind=="read")
		if not trip.is_empty() and trip.days>0:
			desc+="。另走 %d 天，需 %d 份粮"%[trip.days*(2 if kind=="read" else 1),trip.food]
		else:
			desc+="。须有 %d 学识"%terms[3]
	return u.task(label,"quill" if kind=="verse" else "book",desc,why,b.manual.bind(k,p,at,origin,kind),true)


func court()->Array:
	if h.realm=="":
		u.win.summary="延请文士"
		return [u.note("暂无聘约","book","君主可出资延请文士，冒险者可以赴聘")]
	var at:String=w.realms[h.realm].capital
	u.win.summary=w.by_id[at].name+"    朝廷延请    每年可签一次聘约"
	var rows:=[]
	var book:=b.record(h)
	if not book.is_empty():
		var row:=u.note("正在履约" if book.active else "上次聘约","decree",book.line)
		row.person=w.people[book.who]
		rows.append(row)
	rows.append(offer(h,null,at,at,"verse"))
	rows.append(offer(h,null,at,at,"read"))
	rows.append(u.note("聘金","coins","立约时备下，文士办完才收取。途中遭围或文士去世，聘金退回"))
	return rows


func letters()->Array:
	if not a.job.is_empty():
		return progress()
	var local:=w.ruler(w.by_id[a.at].holder)
	var k:=local
	if a.get("ties",{}).has(detail) and w.living.has(detail) and w.living[detail].realm!="":
		k=w.living[detail]
	var at:String=a.at if local==k else w.realms[k.realm].capital
	var rows:=[]
	var desc:String="合计学识 %d，掌书贡献 %d。每位东家一年可立约一次"%[b.learned(h),c.strength(h,"scribe")/2]
	var heading:=u.note(w.by_id[at].name+"    "+k.name,"crown",desc)
	heading.person=k
	rows.append(heading)
	if k!=local:
		rows.append(u.link("拜访当地东家","crown",local.name,"service",8))
	for kind in b.TERMS:
		rows.append(offer(k,h,at,a.at,kind))
	if not a.get("ties",{}).has(k.id):
		rows.append(u.note("结识东家","rings","交差后可在东家辖地请他接济一次。掌书懂当地话也能帮忙"))
	else:
		var tie:Dictionary=a.ties[k.id]
		rows.append(u.note("旧交","rings",GameDate.text(int(tie.day))+("献上颂辞" if tie.kind=="verse" else "讲读期满")))
		var n:=mini(14,c.capacity(a)-c.stock(a))
		rows.append(u.task("请求接济","wheat","东家出 2 金币，赠粮 %d 份。一年内好感降低 8"%n,b.aid_problem(h,k),b.request.bind(h,k),true))
	for id in a.get("ties",{}):
		if id==k.id or id==local.id:
			continue
		var q:Person=w.people.get(id)
		if q==null:
			continue
		var row:Dictionary
		if not q.alive or q.realm=="":
			row=u.note(q.name,"book","旧交已故或卸任，继任者另议")
		else:
			row=u.link("致信"+q.name,"quill","查看前往"+w.by_id[w.realms[q.realm].capital].name+"赴聘的条件","service",8,q.id)
		row.person=q
		rows.append(row)
	return rows
