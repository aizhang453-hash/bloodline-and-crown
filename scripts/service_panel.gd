extends RefCounted
## 权力之路的进修、庄园与荐官共用各地事务的翻页、人物详情和确认按钮。
var menu: CampaignPanel
var w: World
var h: Person
var g: HouseService
var win: Dictionary


func _init(panel: CampaignPanel) -> void:
	menu=panel
	w=menu.w
	h=menu.h
	g=w.service
	win=menu.win


func estate() -> Array:
	var level:=int(g.s.houses.get(h.house,0))
	var wings: Array=g.s.wings.get(h.house,[])
	win.summary="%s的庄园 %d 级，已添建 %d 处，个人功绩 %d"%[w.house_name(h.house),level,wings.size(),g.s.merit.get(h.id,0)]
	var why:="已到顶级" if level>=3 else ("需要 20 金币" if h.gold<20 else ("家族不详" if h.house=="" else ""))
	var r:=[menu.task("扩建庄园","tower","20 金币，每级评议 +1，可添建一处，家族共同继承",why,g.estate.bind(h))]
	for kind in g.WINGS:
		var info:Array=g.WINGS[kind]
		if wings.has(kind):
			r.append(menu.note(info[0]+"已建成",info[3],info[2]))
		else:
			r.append(menu.task("添建"+info[0],info[3],"12 金币，"+info[2],g.wing_problem(h,kind),g.construct.bind(h,kind),true))
	r.append(menu.link("安排进修","book","子女学成后可参加评议","service",4))
	r.append(menu.link("荐官评议","quill","行政制下提名本家人，与其他人选竞争","service",5))
	return r


func _pupil(q: Person) -> Dictionary:
	var x:Dictionary=g.s.classes.get(q.id,{})
	var row:Dictionary
	if not x.is_empty():
		var at:String=w.by_id[x.at].name
		var line:=("前往"+at) if x.start<0 else ("在"+at+"就读，"+GameDate.text(int(x.start+x.span))+"后结业")
		row=menu.link(q.name+"研习"+x.subject,"book",line,"service",4,q.id)
	else:
		var why:=g.studies.availability(h,q)
		var age:=q.age(w.today)
		var note:="修过 %d 门，功绩 %d，选择求学地点"%[g.s.diplomas.get(q.id,{}).size(),g.s.merit.get(q.id,0)]
		if not why.is_empty():
			note=why+"，可查阅学业"
		row=menu.link(q.name+"    %d 岁"%age,"book",note,"service",4,q.id)
	row.person=q
	return row


func school() -> Array:
	var q:Person=w.living.get(win.detail)
	var list:=g.studies.family(h)
	for id in g.s.classes:
		var child:Person=w.living.get(id)
		if child!=null and g.s.classes[id].patron==h.id and not list.has(child):
			list.append(child)
	if q==null or not list.has(q):
		win.summary="本人或无地成年家人可进修，限三门，各修不同本领"
		var rows:=[]
		for pupil in list:
			rows.append(_pupil(pupil))
		rows.append(menu.note("在外求学","book","结业时本领 +1、功绩 +10。途中可能遇险，出境可能需要摄政"))
		rows.append(menu.link("经营庄园","tower","建藏书楼可缩短学期，牧马场能省路费","service",3))
		return rows
	win.summary=q.name+"的学业    结业时本领 +1，功绩 +10"
	var r:=[menu.link("另选家人","book","返回进修名单","service",4)]
	var grades: Dictionary=g.s.diplomas.get(q.id,{})
	for skill in grades:
		var mark:Dictionary=grades[skill]
		var line: String = w.by_id[mark.at].name+"，"+GameDate.text(int(mark.day))+"结业"
		if w.people.has(mark.master):
			line+="，老师是"+w.people[mark.master].name
		r.append(menu.note(mark.subject+"    "+Traits.skill_info(skill).name+" +1","quill",line))
	var x:Dictionary=g.s.classes.get(q.id,{})
	if not x.is_empty():
		r.append(_pupil(q))
		if w.people.has(x.master):
			var tutor:Person=w.people[x.master]
			var row:=menu.note("授业人"+tutor.name,"quill","若师生都健在，学成时彼此好感 +15，五年有效")
			row.person=tutor
			r.append(row)
		r.append(menu.task("中止进修","banner","即刻返程，不退学费，不增加本领或功绩","",g.studies.withdraw.bind(h,q),true))
		return r
	var why:=g.studies.availability(h,q)
	if why!="":
		r.append(menu.note("暂不能进修","book",why))
		return r
	for at in g.studies.destinations(h,q):
		var offer:=g.studies.offer(h,q,at)
		var label:String=w.by_id[at].name+"    "+offer.subject
		var travel: String="本地" if offer.days==0 else "单程约 %d 天"%offer.days
		var line: String="%s +1，%s，在读 %d 天，%d 金币"%[Traits.skill_info(offer.skill).name,travel,offer.span,offer.fee]
		var row:=menu.task(label,"book",line,offer.why,g.studies.enroll.bind(h,q,at,offer.subject),true)
		row.tip=label+"\n"+line+"\n"+Cultures.culture_name(offer.culture)+"传习"
		if w.people.has(offer.master):
			row.tip+="，授业人"+w.people[offer.master].name
		row.tip+="\n学期满后次月结业。战火波及学舍将中止，费用不退。"
		r.append(row)
	return r


func contest() -> Array:
	win.summary="行省官评议    比较管理、本家庄园、功绩与本地人脉"
	var king:=g.court(h)
	if king==null:
		return [menu.link("须在行政朝廷任官","decree","有领地的家主可在本国改行行政制后参与","service",2)]
	var parts:=String(win.detail).split("@",true,1)
	var at:String=parts[0] if w.by_id.has(parts[0]) else g.opening(h)
	if at=="" or w.by_id[at].holder!=king.realm or g.s.seats.has(at):
		return [menu.link("查看行省官署","throne","该郡已任官，或暂无空缺","service",2)]
	var q:Person=w.living.get(parts[1]) if parts.size()>1 else null
	var r:=[]
	var place:String=w.by_id[at].name
	if parts.size()==1 or (q==null and parts[1]!=""):
		win.summary="为"+place+"择官    同一家庭每年可荐举一次"
		if king==h:
			r.append(menu.link("公开择优","decree","按评议任用第一名，无须支付威望","service",5,at+"@"))
		var amount:=5 if g.has_wing(h,"guest") else 3
		for kin in g.eligible_kin(h):
			var row:=menu.link("推举"+kin.name,"quill","评议 %d，荐举再加 %d 分。先看排名，再决定是否花 15 威望"%[g.score(kin,at),amount],"service",5,at+"@"+kin.id)
			row.person=kin
			r.append(row)
		if r.is_empty():
			r.append(menu.note("本家暂无人选","book","须有未任官的成年家人，亲自参选须在本朝有封地"))
		r.append(menu.link("查看其他行省","throne","国主也可直接指定行省官","service",2))
		return r
	var list:=g.contest(h,at,q)
	r.append(menu.link("另选人选","quill","返回"+place+"的荐举名单","service",5,at))
	if list.is_empty():
		r.append(menu.note("无人可用","book","暂无合适人选或被荐者已不能赴任"))
		return r
	var winner:Person=w.living[list[0].who]
	var cost:="不花威望" if q==null else "耗 15 威望，落选仍扣除"
	win.summary="评议"+place+"行省官    同分按名册顺序"
	r.append(menu.task("议定由"+winner.name+"赴任","throne",cost+"。任期三年，官位不世袭",g.contest_problem(h,at,q),g.compete.bind(h,at,q,winner.id),true))
	for x in list:
		var person:Person=w.living[x.who]
		var text:=g.breakdown(person,at)
		if x.bonus>0:
			text+="，荐举"+str(x.bonus)
		var row:=menu.note(person.name+"    %d 分"%x.score,"book",text)
		row.person=person
		r.append(row)
	return r


func alumni() -> Array:
	var a:=w.orient
	win.summary="长安门下    门生与同年影响中原官署的任官评议"
	var r:=[menu.link("查看科举榜","quill","前三名结为同年。朝廷每届可收一人为门生，耗 15 威望","orient",1)]
	for q:Person in a.ranking():
		if not a.s.cohorts.has(q.id) or int(a.s.cohorts[q.id].date)+3*g.YEAR!=int(a.s.next.get("exam",0)):
			continue
		var cohort:Dictionary=a.s.cohorts[q.id]
		var peers:Array[String]=[]
		for id in cohort.peers:
			if w.people.has(id):
				peers.append(w.people[id].name)
		var line:="同年有"+"、".join(peers) if not peers.is_empty() else "本届独自登榜"
		var row:Dictionary
		if a.s.disciples.has(q.id):
			var master:Person=w.people.get(a.s.disciples[q.id].teacher)
			row=menu.note(q.name+"拜入"+master.name+"门下" if master!=null else q.name+"已有师承","book",line)
		else:
			row=menu.task("收"+q.name+"为门生","quill",line,a.pupil_problem(h,q),a.take_pupil.bind(h,q),true)
		row.person=q
		r.append(row)
	r.append(menu.link("本家荐官","throne","同年在任可加 1 分，授业者在位或本家门生在任再加 1 分","service",5))
	r.append(menu.note("家声","book","长辈在中原任官每年留 1 分，参与漕渠另留 1 分，后辈最多得 3 分"))
	for id in a.s.deeds.get(h.house,{}):
		if not w.people.has(id):
			continue
		var elder:Person=w.people[id]
		var row:=menu.note(elder.name+"留下 %d 分家声"%a.s.deeds[h.house][id],"decree","本家较年轻的人可受益，官职仍须重新评议")
		row.person=elder
		r.append(row)
	for id in a.s.disciples:
		var bond:Dictionary=a.s.disciples[id]
		if bond.house==h.house and w.people.has(id):
			var q:Person=w.people[id]
			var mark:=g.post(q)
			var line: String = "任职于"+w.by_id[mark].name if mark!="" else ("暂未任官" if q.alive else "已故")
			var row:=menu.note("本家门生"+q.name,"quill",GameDate.text(int(bond.date))+"拜师，"+line)
			row.person=q
			r.append(row)
	return r
