class_name CampaignPanel
extends RefCounted
## 地区事务与家族纪事。表格统一使用人物页已有的焦点、分页和二次确认。
const Art := preload("res://scripts/atlas_art.gd")
const HouseArt := preload("res://scripts/house_art.gd")
const ServicePanel := preload("res://scripts/service_panel.gd")
const BOOKS := {
	"lore":["地方志",["风俗","技艺","信仰","兵种","建筑","人物","年表"],"查阅本地风俗和历代人物，研究技艺，招募兵士","book"],
	"east":["波斯风云",["局势","施政","使者","纪事"],"衡量各地归属，修渠治学，派遣长途使者","banner"],
	"memory":["亡者传奇",["传记","葬礼","疫年","藏书"],"委托写传、送别家人，赈济疫区","book"],
	"service":["权力之路",["营地","委托","行省","家业","进修","荐官"],"经营庄园、安排进修、参与荐官，或扎营求职","throne"],
	"tour":["漫游贵族",["见闻","远行","游记"],"登高望远，沿途访人问事，编写游记","book"],
	"steppe":["草原可汗",["牧帐","转场","会盟","汗庭"],"随季节转场，储草越冬，争取各部拥戴","banner"],
	"crown":["加冕",["大典","见证","誓约","赴礼"],"请封臣见证加冕，三年后检验誓言","crown"],
	"orient":["天下",["天命","科举","朝政","诸家","贡使","门生"],"察看中原天命、开科取士、经营庙城与诸家","quill"],
	"synod":["教会与宗教大会",["教座","大会","分歧","选举"],"管理教产、召开宗教大会、调解东西教会争端","cross"],
	"merchant":["商人共和国",["商号","商路","议会","账本"],"建分号，调运各地货物，以家族身份竞选执政官","coins"]
}
var ui: Hud
var w: World
var h: Person
var cache:={}
var win: Dictionary


func _init(hud: Hud) -> void:
	ui=hud
	w=hud.world


func open(book: String,tab:=0,detail:="") -> void:
	ui._open_window("campaign",tab,{"book":book,"detail":detail})


func _go(ev: Array, cb: Callable) -> Dictionary:
	var result: Dictionary=cb.call(ev)
	ui.refresh_campaign()
	return result


func button(label: String,icon: String,desc: String,why: String,do_it: Callable,confirm:=false) -> Dictionary:
	var row:=ui._choice(label,icon,desc,why,_go.bind(do_it),confirm)
	row.nav=true
	return row


func note(label: String,icon: String,desc: String) -> Dictionary:
	return ui._look_row(label,icon,desc)


func link(label: String,icon: String,desc: String,page: String,n:=0,person:="") -> Dictionary:
	return ui._go_row(label,icon,desc,n,{"book":page,"detail":person},"campaign")


func rows(p: Person) -> Array:
	h=p
	win=ui.window
	var key: String=win.get("book","")
	var list: Array = BOOKS.get(key,["王朝纪事",["各地事务"]])
	win.head=list[0]
	win.labels=list[1]
	var region: String = w.atlas.sheets[ui.map.sheet].id if key == "lore" else ""
	var painting := "%s_%s_%d" % [key,region,win.tab] if key == "lore" else key
	if key == "service" and int(win.tab) in [3,4,5]:
		var scene := HouseArt.setting(w,h,win)
		painting = "service_"+str(scene)
		if not cache.has(painting):
			cache[painting] = HouseArt.new().make(scene[0],scene[1],scene[2])
	elif not cache.has(painting):
		cache[painting]=Art.new().picture(key,region,int(win.tab))
	win.art=cache[painting]
	win.summary=""
	match key:
		"lore":return preload("res://scripts/regional_book.gd").new().rows(self)
		"east":return east()
		"memory":return memories()
		"service":return offices()
		"merchant":return company()
		"synod":return convocation()
		"orient":return under_heaven()
		"crown":return coronation()
		"steppe":return pastures()
		"tour":return tours()
	win.summary=w.title_of(h)+"    "+h.name
	var result:=[]
	for id in BOOKS:
		if id=="orient" and "orient" not in w.atlas.ids:
			continue
		if id=="steppe" and "steppe" not in w.atlas.ids:
			continue
		if id=="east" and "persia" not in w.atlas.ids:
			continue
		var info: Array=BOOKS[id]
		result.append(link(info[0],info[3],info[2],id))
	return result


func _recruit_local(_events: Array, code: String) -> Dictionary:
	return w.troops.recruit(h, code)


func _focus_local(_events: Array, id: String, code: String) -> Dictionary:
	return w.cultures.set_focus(h,id,code)


func _show_local(_events: Array,id: String) -> Dictionary:
	ui.close_window()
	ui.show_person(id)
	return {"ok":true,"text":""}


func _east(_events: Array,key: String,target: String) -> Dictionary:
	if key=="send":
		return w.east.send(h,target)
	return w.east.act(h,key)


func east() -> Array:
	var e:=w.east
	var s:=e.s
	var rows:=[]
	var actors:=e.actors()
	match int(win.tab):
		0:
			win.summary="萨迈拉与诸侯    "+e.END.get(s.ending,"诸家竞逐")
			var tag:=["朝廷","自立","互保"]
			var i:=0
			for key in e.END:
				var count:=0
				var lands:=0
				for rid in actors:
					if s.oaths.get(rid)==key and (key!="pact" or not w.warfare.is_at_war(w.ruler(rid).id)):
						count+=1
						lands+=actors[rid]
				rows.append(note(e.END[key]+"    "+str(int(s.progress[key]))+" / 80","crown","%s    %d 家支持，掌握 %d 郡"%[tag[i],count,lands]))
				i+=1
			rows.append(note("定局条件","book","十年后，声望达 80 且持地过半。盟约还需三家太平"))
			for rid in actors:
				var row:=note(w.realm_name(rid),"throne",w.ruler(rid).name+"    "+str(actors[rid])+" 郡    "+e.ACT.get(s.oaths.get(rid,""),"未表态"))
				row.person=w.ruler(rid)
				rows.append(row)
		1:
			win.summary="三年可议一次    "+e.ACT.get(s.oaths.get(h.realm,""),"尚未表态")
			var help:={"court":"10 金币，威望 +18，支持朝廷","local":"30 威望，首府掌控 +10，封臣好感 +12","pact":"20 威望，压力 -10，互保诸侯好感 +20",
				"canal":"20 金币，首府繁荣 +6，掌控 +8","study":"15 金币，学识 +1，虔诚 +30"}
			for key in e.ACT:
				rows.append(button(e.ACT[key],"quill" if key!="canal" else "wheat",help[key],e.reason(h,key),_east.bind(key,"")))
		2:
			win.summary="使者走长途驿路    抵达时好感 +20，返回时威望 +25"
			for x in s.envoys:
				if x.who==h.id:
					rows.append(note("出使"+w.by_id[x.to].name,"banner",("回程中    " if x.met else "去程中    ")+GameDate.text(int(x.back))+"回家"))
			if s.reports.has(h.id):
				var report: Array=s.reports[h.id]
				rows.append(note("最近的回报","quill",GameDate.text(int(report[0]))+"    出使"+report[1]+"归来"))
			for id in ["canterbury","samarra","zarang","nishapur","amol","samarkand"]:
				var d:=e.travel(h,id)
				if d>0:
					var why:String="已有使者在路上" if e.travelling(h) else ("需要 10 金币" if h.gold<10 else "")
					rows.append(button("出使"+w.by_id[id].name,"banner","10 金币    单程 %d 天    往返 %d 天"%[d,2*d],why,_east.bind("send",id)))
		3:
			win.summary="诸家表态与地方建设"
			for x in s.log:
				rows.append(note(GameDate.text(int(x[0])),"book",x[1]))
			if rows.is_empty():
				rows.append(note("萨迈拉的政令","quill","哈里发的使者来到东方，各家如何回应由你决定"))
	return rows


func task(label: String,icon: String,desc: String,why: String,callable: Callable,confirm:=false) -> Dictionary:
	return button(label,icon,desc,why,func(_ev:Array)->Dictionary:return callable.call(),confirm)


func _farewell(events: Array, dead: Person, public: bool) -> Dictionary:
	var r := w.memory.funeral(h,dead,public)
	if r.ok and w.memory.s.friends.get(dead.id,{}).get("stage","") == "waiting":
		events.append({"type":"funeral_friend","dead":dead.id})
	return r


func _visit(events: Array, dead: String) -> Dictionary:
	events.append({"type":"funeral_friend","dead":dead})
	return {"ok":true,"text":""}


func _pupil_rows(dead: String) -> Array:
	var m := w.memory
	var x: Dictionary = m.s.friends.get(dead, {})
	var rows := [link("回到葬礼","book","查看家族的送别记录","memory",1)]
	if x.get("owner","") != h.id or not w.people.has(dead) or not w.people.has(x.who):
		return rows
	var friend: Person = w.people[x.who]
	var name: String = w.people[dead].name
	win.summary = "故人的挚友    " + friend.name
	var who := note(friend.name, "book", "%s的挚友    学识 %d    学生 %d / %d" % [name,friend.skill("learning",w.today),w.wards_of(friend),World.MAX_WARDS])
	who.person = friend
	who.do = _show_local.bind(friend.id)
	rows.append(who)
	var past := m.account(dead)
	who.tip = past
	if x.stage in ["keep","waiting"] and friend.alive:
		rows.append_array(_students(dead,friend,x.stage == "waiting"))
	elif x.stage in ["keep","waiting"]:
		rows.append(note("故交已离世","candle","不能再递拜帖"))
	if x.reply != "" and x.stage != "keep":
		rows.append(note("回音","book",x.reply))
	var first := true
	for sentence in past.split("。",false):
		rows.append(note("结交缘由" if first else "往事","quill",sentence+"。"))
		first = false
	return rows


func _students(dead: String, friend: Person, waiting: bool) -> Array:
	var m := w.memory
	var rows := []
	var children := m.pupils(h)
	if children.has(h):
		children.erase(h)
		children.push_front(h)
	if children.is_empty():
		rows.append(note("眼下没有合适的学生","book","年满 6 岁、未满 16 岁的孩子可以拜师"))
	for child: Person in children:
		var why := m.lesson_problem(h,dead,child)
		var current: Person = w.living.get(child.guardian)
		var old := "尚未拜师" if current == null else "现任老师是" + current.name
		var desc := "%d 岁    %s" % [child.age(w.today),old]
		if child.focus != "":
			desc += "    %s %d" % [Traits.track_name(child.focus),friend.skill(child.focus,w.today)]
		var label := "亲自拜师" if child == h else "为%s递拜帖" % child.name
		var row := task(label,"book",desc,why,m.answer.bind(h,dead,"teach",child.id),true)
		row.person = child
		if why == "":
			row.tip = "对方愿意收徒后才更换老师。若婉拒，原有师生关系不变。"
		rows.append(row)
	if waiting:
		rows.append(task("先保持通信","quill","暂不拜师，以后还可以相邀","",m.answer.bind(h,dead,"keep")))
		rows.append(task("行礼告别","book","今后不再递拜帖，原有交情不变","",m.answer.bind(h,dead,"leave"),true))
	return rows


func _funerals() -> Array:
	var m := w.memory
	var detail: String = win.get("detail","")
	if detail != "":
		return _pupil_rows(detail)
	win.summary = "两年内可为故去的家人或挚友送别"
	var rows := []
	# 尚可答复的故交排在最前，已办过的葬礼不重复收取费用。
	var archive := []
	for id in m.s.rites:
		var rite: Array = m.s.rites[id]
		if rite[1] != h.id:
			continue
		var x: Dictionary = m.s.friends.get(id,{})
		if x.get("owner","") != h.id or not w.people.has(x.who):
			archive.push_front(note(GameDate.text(int(rite[0])),"book",rite[2]))
			continue
		var friend: Person = w.people[x.who]
		var title := "%s的故交%s" % [w.people[id].name,friend.name]
		var row := link(title,"quill",rite[2],"memory",1,id)
		row.person = friend
		row.tip = m.account(id)
		if friend.alive and x.stage == "waiting":
			row = button("听%s讲旧事" % friend.name, "quill", rite[2], "", _visit.bind(id))
			row.person = friend
			rows.append(row)
		elif friend.alive and x.stage == "keep":
			row.desc = "仍有书信往来，可递上拜帖"
			rows.append(row)
		else:
			row.desc = "故交也已离世" if x.stage in ["keep","waiting"] else x.reply
			archive.push_front(row)
	for q: Person in m.mourners(h):
		var x: Dictionary = m.s.friends.get(q.id, {})
		var desc := "家人告别，压力 -10，无需花费"
		if x.get("owner","") == h.id and w.living.has(x.who):
			desc += "    故交%s有信" % w.people[x.who].name
		rows.append(button("送别"+q.name,"quill",desc,"",_farewell.bind(q,false),true))
		rows.append(button("为"+q.name+"举行葬礼","crown","15 金币    压力 -25，虔诚 +30，封臣好感 +10","需要 15 金币" if h.gold<15 else "",_farewell.bind(q,true),true))
	rows.append_array(archive)
	if rows.is_empty():
		rows.append(note("家人安好","book","近期没有需要你主持的葬礼"))
	return rows


func memories() -> Array:
	var m:=w.memory
	var s:=m.s
	var t:Dictionary=s.tales.get(h.house,{})
	var rows:=[]
	var home:=w.east.capital(h)
	match int(win.tab):
		0:
			win.summary="家族传记    三地可成书，六地可立碑，九地最盛"
			if t.is_empty():
				for q:Person in m.subjects(h):
					var locked:bool=s.books.get(h.house,[]).any(func(v:Dictionary)->bool:return v.hero==q.id)
					var why:String="已有传记" if locked else ("需要 12 金币" if h.gold<12 else "")
					rows.append(task("为"+q.name+"写传","quill","12 金币    采写生平，交给各地传抄",why,m.compose.bind(h,q)))
			else:
				rows.append(note(t.title+"    已传到 %d 地"%t.heard.size(),"book",t.story))
				rows.append(task("延请书记官","quill","10 金币，缩短传抄所用的时间","已经到任" if t.scribe else ("需要 10 金币" if h.gold<10 else ""),m.commission.bind(h)))
				rows.append(task("编订成书","book","每级带来 40 威望和 20 王朝名望","还需传到三地" if t.heard.size()<3 else "",m.publish.bind(h),true))
				for id in t.heard:
					rows.append(note(w.by_id[id].name,"banner","当地已有抄本"))
		1:
			return _funerals()
		2:
			win.summary="疫区    %d 郡    未赈济的地方可能波及邻郡"%s.sick.size()
			for id in s.sick:
				var c:Dictionary=w.by_id[id]
				var why:String="已赈济" if s.aid.has(id) else ("不在治下" if c.lord!=h.id and c.holder!=h.realm else ("需要 7 金币" if h.gold<7 else ""))
				rows.append(task("赈济"+c.name,"wheat","7 金币    民心 +10，繁荣 +2，缩短灾期",why,m.relief.bind(h,id)))
			if rows.is_empty():
				rows.append(note("各地平安","wheat","若有郡县遭灾，可在这里开仓赈济"))
		3:
			win.summary="藏书    "+w.house_name(h.house)
			var library:Array=s.books.get(h.house,[])
			var why:String="已经建成" if s.stones.has(home) else ("需要二级传记" if not library.any(func(a:Dictionary)->bool:return a.grade>=2) else ("需要 30 金币" if h.gold<30 else ""))
			rows.append(task("修建家族碑廊","tower","30 金币    首府繁荣 +8，当地领主每年威望 +5",why,m.monument.bind(h)))
			for item in library:
				rows.append(note(item.title+"    第 %d 级"%int(item.grade),"book",GameDate.text(int(item.finished))+"    "+item.story))
	return rows


func _settle(ev:Array) -> Dictionary:
	var ans:=w.service.settle(h,ev)
	ui.sync_player()
	ui.map.refresh_colors()
	return ans


func offices() -> Array:
	var g:=w.service
	var s:=g.s
	var a:=g.camp(h)
	var rows:=[]
	var tab:int=win.tab
	var current:=g.post(h)
	if tab==4:
		return ServicePanel.new(self).school()
	if tab==5:
		return ServicePanel.new(self).contest()
	if tab<=1 and a.is_empty():
		win.summary=w.title_of(h)+"    "+h.name
		rows.append(link("委任行省官","throne","行政制下定期任官，俸禄与政绩每年结算","service",2))
		rows.append(link("家族庄园","tower","扩建庄园，增加家族成员的任官评议","service",3))
		rows.append(link("出门进修","book","本人和成年家人可赴各地求学，结交老师","service",4))
		rows.append(link("荐官评议","decree","举荐本家人，查看各家人选的评议名次","service",5))
		rows.append(note("冒险者","banner","开局选择一郡，在上方选「在这里当冒险者」"))
		return rows
	if tab<=1:
		win.summary="%s扎营    营地 %d 级    完成委托 %d 次"%[w.by_id[a.at].name,int(a.level),int(a.done)]
		var job:Dictionary=a.job
		if not job.is_empty():
			rows.append(note(g.JOBS[int(job.kind)][0]+"    "+w.by_id[job.to].name,"banner",("办事中" if job.landed else "赶路中")+"    "+GameDate.text(int(job.until))+"结算"))
			return rows
		if tab==0:
			if a.last!="":
				rows.append(note("最近的差事","book",a.last))
			rows.append(link("寻找委托","banner","按实际路线赶路，完成后在目的地安营","service",1))
			rows.append(task("整修营地","tower","10 金币    每份委托收入增加 3 金币","已到顶级" if a.level>=3 else ("需要 10 金币" if h.gold<10 else ""),g.improve.bind(h)))
			var why:String="先做一份委托" if a.done<1 else ("已在任上" if current!="" else ("此处已有官员" if s.seats.has(a.at) else ""))
			rows.append(task("求任行省官","decree","任期三年，每年 3 金币，不世袭",why,g.service.bind(h)))
			var c:=g.available(h)
			var title:String="请求封地" if c.is_empty() else "请求获封"+c.name
			rows.append(button(title,"crown","三次委托及 25 金币，须当地领主和平且有余地","条件不足" if c.is_empty() else "",_settle,true))
		else:
			var places: Array=w.by_id[a.at].neighbors.duplicate()
			for ed in w.warfare._graph[a.at]:
				if not places.has(ed[0]):
					places.append(ed[0])
			for index in places.size():
				var dest:String=places[index]
				var kind: int=(index+int(a.done))%g.JOBS.size()
				var details: Array=g.JOBS[kind]
				var days:=ceili(w.warfare.days_between(a.at,dest))+int(details[2])
				var payment:int=9+3*int(a.level)+h.skill(details[1],w.today)/2
				rows.append(task(details[0]+"    "+w.by_id[dest].name,"banner","预计 %d 天    约 %d 金币，威望 +15"%[days,payment],"",g.depart.bind(h,dest,kind)))
	elif tab==2:
		win.summary="行省官署    任期三年，到期重新委任"
		if current!="":
			rows.append(note("任职于"+w.by_id[current].name,"quill",GameDate.text(int(s.seats[current].until))+"卸任"))
		if h.realm=="":
			rows.append(note("地方任职","book","可以获领主任命，冒险者也能在扎营地求职"))
		elif w.government(h)!="administrative":
			var why:String="须先结束战事" if w.warfare.is_at_war(h.id) else ("需要 75 威望" if h.prestige<75 else ("须为封建或氏族制" if w.government(h) not in ["feudal","clan"] else ""))
			rows.append(task("改行行政制","decree","耗费 75 威望    交税 24%，交兵 18%，不改土地归属",why,g.reform.bind(h),true))
		elif win.detail!="" and w.by_id.has(win.detail) and not s.seats.has(win.detail):
			win.summary="为"+w.by_id[win.detail].name+"委任行省官"
			rows.append(link("公开评议","quill","择优录用，也可提名本家人。下方名单可直接委任","service",5,win.detail))
			var list:=g.candidates(h)
			list.sort_custom(func(a1:Person,b1:Person)->bool:return g.score(a1,win.detail)>g.score(b1,win.detail))
			for q:Person in list:
				var row:=task("委任"+q.name+"    %d 分"%g.score(q,win.detail),"decree",g.breakdown(q,win.detail),"",g.appoint.bind(h,win.detail,q))
				row.person=q
				rows.append(row)
			if list.is_empty():
				rows.append(note("无人可用","book","大臣、封臣、廷臣与成年子女都可赴任"))
		else:
			for c in w.counties_of(h.realm):
				if s.seats.has(c.id):
					var x: Dictionary=s.seats[c.id]
					rows.append(note(c.name+"    "+w.people[x.who].name,"throne",GameDate.text(int(x.until))+"卸任"))
				else:
					rows.append(link(c.name+"    空缺","decree","依管理和功绩择人，每年提升掌控和繁荣","service",2,c.id))
	else:
		return ServicePanel.new(self).estate()
	return rows


func _tour(ev: Array,at: String) -> Dictionary:
	return w.activities.host(h,"sights",at,0,[],[],w.today,ev)


func tours() -> Array:
	var g:=w.activities.roam
	var j:=g.journal(h)
	var a:=[]
	match int(win.tab):
		0:
			win.summary="旅途中首次到访一地，留下一篇见闻"
			for id in j.pages:
				var x:Dictionary=j.pages[id]
				if x.answer>=0:
					continue
				var t:Array=g.TALES[x.theme]
				a.append(note(w.by_id[id].name+"    "+t[0],"book",t[1]))
				a.append(button(t[2],"coins","4 金币，民心 +8，威望 +12，当地领主好感 +10","需要 4 金币" if h.gold<4 else "",g.respond.bind(h,id,0)))
				a.append(button(t[3],"quill","漫游经验 +60","",g.respond.bind(h,id,1)))
			if a.is_empty():
				a.append(link("挑一处名胜","banner","出游、巡查、履行营地委托，都能带回见闻","tour",1))
		1:
			var why:String=w.activities.problem(h,"sights")
			win.summary=why if why!="" else "轻装往返    沿途停留也会遇到故事"
			for id in g.destinations(h):
				var cost:=w.activities.cost(h,"sights",id,0,[])
				var days:=w.warfare.days_between(w.activities.home(h),id)
				a.append(button("%s    %d 金币"%[w.by_id[id].name,cost],g.icon_at(id),"单程 %d 天    "%days+g.describe(h,id),why if why!="" else ("金币不足" if h.gold<cost else ""),_tour.bind(id),true))
		2:
			var n:=g.unbound(h).size()
			win.summary="已成书 %d 卷    待编 %d 篇"%[j.volumes.size(),n]
			a.append(task("辑录成书","book","每篇威望 +12，成书后压力 -15","要处理三处新见闻" if n<3 else "",g.bind_book.bind(h)))
			for v in j.volumes:
				a.append(note(v.name,"book","%s成书，收录 %d 篇"%[GameDate.text(v.day),v.places.size()]))
			for id in j.pages:
				var x:Dictionary=j.pages[id]
				if x.answer>=0:
					var t:Array=g.TALES[x.theme]
					a.append(note(w.by_id[id].name+"    "+t[0],"quill",GameDate.text(x.date)+"    "+t[2+int(x.answer)]+("    第 %d 卷"%x.volume if x.volume else "")))
	return a


func _proclaim(events:Array) -> Dictionary:
	return w.steppe.proclaim(h,events)


func pastures() -> Array:
	var g:=w.steppe
	var lands:=g.herds()
	var a:=g.herd(h.realm,lands)
	var r:=[]
	var s:=g.s
	var season:int=g.season()
	if not a.is_empty():
		win.summary="%s季    %s    牧群 %d    草料 %d / 40    拥戴 %d / %d"%[g.SEASONS[season],w.by_id[a.at].name,a.stock,a.hay,g.votes(h.realm,lands),g.majority()]
	else:
		win.summary="草原诸部    "+("尚无共主" if s.winner=="" else "大会推举了"+s.name)
	if win.tab<=1 and a.is_empty():
		r.append(link("查看各部","banner","拥有草原牧地的游牧首领才能管理牧帐","steppe",2))
		return r
	match int(win.tab):
		0:
			r.append(link("迁往新牧地","mountain","每季一次，花 3 头牲畜。久驻一地，牧草会减少","steppe",1))
			r.append(task("储备草料","wheat","6 金币换 20 草料，入冬消耗 20，缺多少损失多少牲畜","需要 6 金币" if h.gold<6 else "",g.manage.bind(h,"hay")))
			r.append(task("出售牲畜","coins","20 头牲畜换 12 金币，须留下 15 头","需要 35 头牲畜" if a.stock<35 else "",g.manage.bind(h,"sell")))
			r.append(task("设会盟宴","banner","15 头牲畜换 30 威望，一年内可争取他部支持","需要 30 头牲畜" if a.stock<30 else "",g.manage.bind(h,"fair")))
			r.append(note("牧事安排","book","储草、出售、设宴，每季只能选一项。转场另计"))
		1:
			var next:int=(season+1)%4
			for id in lands[h.realm]:
				var c:Dictionary=w.by_id[id]
				r.append(task(c.name+("    驻地" if id==a.at else ""),"mountain",Land.TERRAIN[c.terrain].name+"    下个%s季可增 %d 头，连季放牧少 6 头"%[g.SEASONS[next],g.yield_at(id,next)],"在这里驻扎" if a.at==id else "",g.manage.bind(h,"move",id)))
		2:
			r.append(note("草原盟约","banner","赠 8 金币求取六年拥戴。和平时，盟部每年春天进献牲畜"))
			for id in lands:
				var b:=g.herd(id,lands)
				if b.is_empty():
					continue
				var to:=g.supporter(id)
				var detail:="牧地 %d    牧群 %d    "%[lands[id].size(),b.stock]+("拥戴"+w.realm_name(to) if to!="" else "自立")
				var row:=task(w.realm_name(id),"banner",detail,g.reason(h,id,lands),g.pledge.bind(h,id)) if not a.is_empty() and id!=h.realm else note(w.realm_name(id),"banner",detail)
				row.person=w.ruler(id)
				r.append(row)
		3:
			if s.winner=="":
				r.append(button("召开大会推举大汗","crown","和平时须有 %d 处牧地支持，250 威望、160 头牲畜"%g.majority(),"须管理牧帐" if a.is_empty() else "",_proclaim,true))
				r.append(note("合众为一","banner","大会只推举一次。共主威望 +300，盟部奉贡二十五年"))
			else:
				r.append(note(s.name+"受各部拥戴","crown",GameDate.text(int(s.day))+"    大会已定"))
			if s.temujin!="" and w.people.has(s.temujin):
				var row:=note("铁木真","banner","斡难河畔的青年    "+w.title_of(w.people[s.temujin]))
				row.person=w.people[s.temujin]
				r.append(row)
			elif w.rules.timeline=="historical":
				r.append(note("斡难河畔","book","1178 年，青年铁木真将登场。谁能统一草原由各部决定"))
			for item in s.news:
				r.append(note("草原纪事","book",item))
	return r


func coronation() -> Array:
	var g:=w.crowning
	var d:=g.ceremony(h)
	var r:=[]
	var names:={"prepare":"准备中","pledged":"誓约期内","kept":"恪守诺言","broken":"辜负众望","ended":"任期终结"}
	var invited:Array=g.s.invitations.get(h.id,[])
	win.summary="六十天筹备    已邀 %d / 6    每位统治者一次"%invited.size()
	if not d.is_empty():
		win.summary=names[d.state]+"    "+g.OATHS[d.kind][0]+"    "+GameDate.text(int(d.day))
	match int(win.tab):
		0:
			if h.realm=="":
				r.append(link("查看请帖","book","只有独立统治者可以举行大典。封臣可受邀赴礼","crown",3))
			elif not d.is_empty():
				r.append(link("查看誓约","crown",g.OATHS[d.kind][1],"crown",2))
				r.append(note(w.by_id[d.place].name,"banner","%s    %d 位见证人"%["盛典" if d.grand else "简仪",d.get("count",d.attend.size())]))
			else:
				r.append(link("邀请见证人","banner","先请宾客，再择誓言。每位到场者增加 5 威望","crown",1))
				var why:String="须成年、和平、在家" if not g.eligible(h) else ""
				for oath in g.OATHS:
					var o:Array=g.OATHS[oath]
					for big in [false,true]:
						var price:=35 if big else 12
						r.append(task(o[0]+("    盛典" if big else "    简仪"),"crown","%d 金币，威望 +%d    "%[price,80 if big else 35]+o[1],why if why!="" else ("金币不足" if h.gold<price else ""),g.start.bind(h,oath,big),true))
		1:
			for p:Person in g.guests(h):
				var posted:bool=invited.has(p.id)
				var row:=task(("收回请帖    " if posted else "邀请    ")+p.name,"banner",w.title_of(p)+"    好感 %d，好感低于 -20 可能缺席"%p.opinion_of(h).total,"典礼已经安排" if not d.is_empty() else "",g.invite.bind(h,p))
				row.person=p
				r.append(row)
			if r.is_empty():
				r.append(note("暂无人选","banner","可邀请成年封臣、家人、近邻和廷臣"))
		2:
			if d.get("state","")=="pledged":
				r.append(note("目前达成" if g.fulfilled(d) else "尚未达成","book",g.OATHS[d.kind][1]))
				r.append(task("开仓济民","wheat","15 金币，各郡民心 +10，典礼所在郡繁荣 +3","开过仓了" if d.help else "",g.contribute.bind(h)))
			r.append(note("三年之约","book","践诺得 80 威望，封臣好感 +20。失信扣 60 威望，好感 -20"))
			for o in g.OATHS.values():
				r.append(note(o[0],"quill",o[1]))
		3:
			for id in g.s.rites:
				var x:Dictionary=g.s.rites[id]
				if x.state!="prepare" or not x.attend.has(h.id) or g.s.guests.has(id+"|"+h.id):
					continue
				r.append(note(w.people[id].name+"的请帖","book",GameDate.text(int(x.day))+"    "+w.by_id[x.place].name))
				r.append(task("承诺出席","banner","和平、在家且未被囚时出席，威望 +10，相互好感 +15","",g.decide.bind(h,w.people[id],0)))
				r.append(task("谢绝邀请","quill","不参加典礼","",g.decide.bind(h,w.people[id],1)))
			for x in g.s.records:
				r.append(note("礼典记录","book",x))
			if r.is_empty():
				r.append(note("尚无请帖","book","封臣可以等候主君的请帖"))
	return r


func _claim(ev:Array) -> Dictionary:
	return w.orient.claim(h,ev)


func under_heaven() -> Array:
	var g:=w.orient
	var s:=g.s
	var rows:=[]
	var ch:=g.owns(h,"changan")
	var jp:=g.owns(h,"heian")
	var kh:=g.owns(h,"harihara")
	match int(win.tab):
		0:
			win.summary="%s    天命 %d / 100    %s"%[g.status(),s.authority,w.realm_name(s.mandate) if w.realms.has(s.mandate) else "待定"]
			var rid:String=w.by_id.changan.holder
			rows.append(note("长安    "+w.ruler(rid).name,"crown","长安之主持有中原 %d / %d 地。掌控、民心与战乱影响天命"%[g.central(rid).size(),g.central_count]))
			rows.append(note("岁首评议","book","天命耗尽、失长安或中原不足 %d 地，朝廷失去天命" % ceili(g.central_count / 2.0)))
			rows.append(button("在长安受命","banner","成年、和平，领长安及中原至少 %d 地，威望达 150" % (g.central_count / 2 + 1),"已有天子" if s.mandate!="" else "",_claim,true))
			for id in g.SEATS:
				if g.owns(h,id):
					rows.append(link("治理"+g.SEATS[id],"quill",g.PROJECTS[id][0]+"    "+g.PROJECTS[id][1],"orient",2))
			for item in s.news:
				rows.append(note("朝廷纪事","book",item))
		1:
			win.summary="长安贡院    重学识，兼看管理本领与历年功绩"
			var why:String="须是长安朝廷" if not ch else (GameDate.text(int(s.next.exam))+"再开科" if s.next.get("exam",0)>w.today else "")
			rows.append(task("开科取士","quill","10 金币，三年一次。前三名分别增加 30、20、10 功绩",why,g.examine.bind(h)))
			rows.append(link("择优任官","throne","功绩影响行省评议。赴任三年，任满卸职","service",2))
			rows.append(link("同年与门生","book","登榜者结为同年，朝廷可收一人为门生","orient",5))
			for p:Person in g.ranking():
				var row:=note(p.name+"    %d 分"%s.scores[p.id],"book","学识 %d    管理 %d    功绩 %d"%[p.skill("learning",w.today),p.skill("stewardship",w.today),w.service.s.merit.get(p.id,0)])
				row.person=p
				rows.append(row)
		2:
			win.summary="各地施政    同一治所每年可办一次，花费 12 金币"
			for at in g.SEATS:
				var why:String="须持有"+w.by_id[at].name if not g.owns(h,at) else (GameDate.text(int(s.next[at]))+"可再办" if s.next.get(at,0)>w.today else "")
				rows.append(task(g.SEATS[at]+"    "+g.PROJECTS[at][0],"quill",g.PROJECTS[at][1],why,g.build.bind(h,at)))
		3:
			win.summary="平安京    朝廷声望 %d / 100    任用辅政大臣"%s.court
			rows.append(note("诸家争衡","banner","任职三年，每年增加收入。同一家任职三次起，每年威望 -10"))
			if not s.regent.is_empty():
				rows.append(note(w.people[s.regent.id].name+"辅政","throne",GameDate.text(int(s.regent.end))+"卸任"))
			elif jp:
				for p:Person in w.service.candidates(h):
					var row:=task("起用"+p.name,"throne","%s    历任 %d 次，花 20 威望与 20 朝廷声望"%[w.house_name(p.house),s.favor.get(p.house,0)],"",g.sponsor.bind(h,p))
					row.person=p
					rows.append(row)
			else:
				rows.append(note("公卿议事","book","平安京的统治者可在此任命辅政大臣"))
		5:
			return ServicePanel.new(self).alumni()
		4:
			win.summary="吴哥庙城    影响 %d / 100    互市四年"%s.influence
			rows.append(link("蓄水兴农","wheat","兴建蓄水池提高庙城影响，双方太平时各获 5 金币一年","orient",2))
			for id in g.SEATS:
				if id=="harihara":
					continue
				var why:String="须掌管吴哥庙城" if not kh else ("已通贡" if s.ports.get(id,0)>w.today else "")
				rows.append(task("遣使至"+w.by_id[id].name,"banner","影响达 40 可派贡使，消耗 10。好感 +15，文化交流 +4",why,g.tributary.bind(h,id)))
	return rows


func convocation() -> Array:
	var g:=w.synod
	var s:=g.s
	var a:Dictionary=s.council
	var r:=[]
	var key:=g.seat(h)
	var christian:=h.faith()=="christian"
	match int(win.tab):
		0:
			win.summary=(g.SEES.get(key,"各地教座") as String)+"    教产 %d    每年收入 12"%int(s.funds)
			if s.sees.is_empty():
				r.append(note("教会开局","cross","新局可直接选主教或教皇。基督徒君主也可提请宗教大会"))
			for id in s.sees:
				var q:Person=w.people[s.sees[id]]
				var row:=note(g.SEES[id],"cross",q.name+"    "+Rites.rite_name(q.own_rite()))
				row.person=q
				r.append(row)
			if key!="":
				r.append(note("教座事务","book","罗马与东方教座在图外，旅途从坎特伯雷出发"))
				for id in Church.PLACES:
					var at:String=Church.PLACES[id].county
					if w.by_id.has(at) and Rites.faith_of(w.by_id[at].rite)=="christian":
						r.append(task("济助"+w.by_id[at].name,"wheat","8 教产，民心 +15，繁荣 +2，虔诚 +20","本年办过了" if s.outreach.get(at,0)>w.today else "",g.outreach.bind(h,at)))
		1:
			win.summary="各席过半赞成方可通过    每两年可召开一次"
			if a.is_empty():
				for id in g.ISSUES:
					var why:String="须为基督徒" if not christian else (GameDate.text(int(s.next))+"可召开" if s.next>w.today else ("教会仍共融" if id=="union" and s.schism=="" else ""))
					r.append(task(g.ISSUES[id][0],"cross","35 虔诚，九十天后表决    "+g.ISSUES[id][1],why,g.hold.bind(h,id),true))
			else:
				win.summary=g.ISSUES[a.topic][0]+"    "+GameDate.text(int(a.due))+"表决"
				if a.ids.has(h.id) and not a.votes.has(h.id):
					for yes in [true,false]:
						r.append(task("支持议案" if yes else "反对议案","quill","投票后无法改意","",g.vote.bind(h,yes)))
				for id in a.ids:
					if not w.living.has(id):
						continue
					var p:Person=w.living[id]
					var why:String="已经表决" if a.votes.has(id) else ("本人" if p==h else "")
					var row:=task(p.name+"    "+("支持" if g.willing(p,a) else "反对"),"banner",w.title_of(p)+"    花 15 虔诚争取支持",why,g.intervene.bind(h,p))
					row.person=p
					r.append(row)
		2:
			win.summary="东西分歧 %d / 100    "%int(s.tension)+("共融中" if s.schism=="" else "已分裂")
			r.append(note("东西教会","book","分歧达 85 会分裂，东方教座另立教派，地方可自行选择"))
			r.append(note("弥合分歧","cross","通过共融谈判可减 40 分歧。降至 30 或以下，教座和解"))
			for line in s.news:
				r.append(note("教会纪事","book",line))
		3:
			win.summary="教皇候选人    学识、外交和支持人数影响评议"
			if key!="":
				var student:Person=w.living.get(s.students.get(h.id,""))
				if student==null:
					r.append(task("培养本家门生","book","40 虔诚，举荐一名同族神职人员，有机会接任","虔诚不足" if h.piety<40 else "",g.mentor.bind(h)))
				else:
					r.append(note("本家门生    "+student.name,"book","继任仍看评议。若落选，继续扮演教座的新主人"))
			for id in s.college:
				if not w.living.has(id):
					continue
				var p:Person=w.living[id]
				var row:=task("支持"+p.name,"quill","评议 %d    花 25 虔诚，评议 +15"%g.score(p),"已经表态" if s.patron.has(h.id) else "",g.support.bind(h,p))
				row.person=p
				r.append(row)
			if r.is_empty():
				r.append(note("候选席位","book","教会开局或首次召开宗教大会后公布人选"))
	return r


func company() -> Array:
	var g:=w.merchants
	var f:=g.shop(h)
	var r:=[]
	if f.is_empty():
		win.summary="家族商号    每家可开一号"
		var why:String="同族已有商号" if g.s.companies.has(h.house) else ("神职人员不能开设商号" if h.clergy else ("需要 15 金币" if h.gold<15 else ""))
		r.append(task("开设商号","coins","15 金币，在落脚处经营商号。新局也可直接选择当商人",why,g.establish.bind(h),true))
		return r
	var d:Dictionary=g.s.cities[f.home]
	win.summary="%s    仓库 %d 级    在途 %d / %d    交割 %d 笔    净收 %+d"%[w.by_id[f.home].name,f.lv,f.active,f.lv,f.trade,f.net]
	match int(win.tab):
		0:
			r.append(link("挑选商路","coins","按每日预计净收排列，可比较每个市场的十二种货物","merchant",1))
			r.append(task("扩建仓库","tower","20 金币，增加一队与每队载货量。至多三级","已满级" if f.lv>=3 else ("金币不足" if h.gold<20 else ""),g.expand.bind(h,f.home)))
			r.append(link(d.name,"banner","执政    "+d.chief+"    "+GameDate.text(int(d.term))+"改选","merchant",2))
			for x in g.s.shipments:
				if x.house==h.house:
					r.append(note("运往"+w.by_id[x.at].name,Trade.GOODS[x.key].icon,GameDate.text(int(x.due))+"    "+Trade.GOODS[x.key].name+"    交割收 %d 金币"%x.sales))
			for at in f.posts:
				r.append(note(w.by_id[at].name+"分号","tower","到此少付 1 运费，额外收入 2 金币"))
		1:
			var at:String=win.detail
			if at=="":
				for x in g.offers(h):
					var label:String=w.by_id[x.at].name+"    "+Trade.GOODS[x.key].name
					r.append(link(label,Trade.GOODS[x.key].icon,"%d 天    成本 %d    净收 %+d 金币    查看全部货物"%[x.days,x.cost,x.profit],"merchant",1,x.at))
			else:
				win.summary=w.by_id[f.home].name+"    至    "+w.by_id[at].name+"    遇占领退还货款，损失运费"
				r.append(link("返回各地市场","book","报价按当地供需计算，签约后不随市价浮动","merchant",1))
				var why:String="已建成" if f.posts.has(at) else ("先完成一笔生意" if f.trade<1 else ("金币不足" if h.gold<12 else ""))
				r.append(task("设立分号","tower","12 金币，在此少付运费，多收 2 金币",why,g.expand.bind(h,at)))
				var options:=[]
				for key in Trade.GOODS:
					var x:=g.offer(h,at,key)
					if not x.is_empty():
						options.append(x)
				options.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.profit>b.profit)
				for x in options:
					var blocked:String="商队全在途中" if f.active>=f.lv else ("金币不足" if h.gold<x.cost else "")
					r.append(task("发运"+Trade.GOODS[x.key].name+"    净收 %+d"%x.profit,Trade.GOODS[x.key].icon,"%d 天    成本 %d（含运费 %d）    交割收 %d 金币"%[x.days,x.cost,x.freight,x.sales],blocked,g.ship.bind(h,at,x.key),true))
				if options.is_empty():
					r.append(note("商路暂停","banner","出发地或目的地遭占领"))
		2:
			var votes:=g.board(h)
			win.summary=d.name+"    公库 %d 金币    商誉 %d / 45"%[d.coffers,f.standing]
			r.append(note("执政    "+d.chief,"banner",GameDate.text(int(d.term))+"改选。每届三年，落选仍保留商号"))
			r.append(task("参选执政官","quill","5 金币，交割、分号、外交与仓库等级影响选票","已参选" if f.election else "",g.campaign.bind(h)))
			r.append(note("九席议会    预计票数","book","本家 %d    港商会 %d    行栈会 %d    单独领先当选"%votes))
			for id in g.WORKS:
				var why:String="须当选" if not f.office else ("已建成" if d.works.has(id) else ("公库不足" if d.coffers<15 else ""))
				r.append(task(g.WORKS[id][0],"tower","15 公库金币，"+g.WORKS[id][1],why,g.works.bind(h,id)))
		3:
			for line in f.log:
				r.append(note("商号记录","book",line))
			if r.is_empty():
				r.append(note("账本未开","quill","完成第一笔交割后，这里会记下净收"))
	return r
