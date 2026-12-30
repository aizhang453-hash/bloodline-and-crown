extends RefCounted
## 所有承诺均显示成本与下一次表态时间，点击人物可查阅家族关系。
var b: RefCounted
var w: World
var p: Person
var g: Pastures
var a: Dictionary
var h: Dictionary
var win: Dictionary
var detail: String
var rows := []


func _init(panel: RefCounted) -> void:
	b = panel
	w = b.w
	p = b.h
	g = w.steppe
	win = b.win
	detail = win.get("detail","")


func note(title: String, icon: String, line: String, who: Person=null) -> void:
	var row: Dictionary = b.note(title,icon,line)
	if who!=null:
		row.person = who
	rows.append(row)


func nav(title: String, icon: String, line: String, tab: int, item:="") -> void:
	rows.append(b.link(title,icon,line,"steppe",tab,item))


func choice(title: String, icon: String, line: String, why: String, cb: Callable, args: Array) -> void:
	rows.append(b.button(title,icon,line,why,g.order.bind(cb,args),true))


func task(title: String, icon: String, line: String, why: String, cb: Callable) -> void:
	rows.append(b.task(title,icon,line,why,cb,true))


func pages(camp: Dictionary) -> Array:
	a = camp
	if a.is_empty():
		if g.s.refuge.has(p.id) and not w.service.camp(p).is_empty():
			refuge()
		elif g.s.tribute.has(p.realm) and win.tab==6:
			own_terms(g.s.tribute[p.realm])
		else:
			nav("查看各部","banner","独立的草原首领可召集部族议事",2)
		return rows
	h = g.council.state(p.realm)
	match int(win.tab):
		4: council()
		5: future()
		6: tribute()
		7: succession()
		8: chronicle()
	return rows


func council() -> void:
	var c := g.council
	var tier := int(h.tier)
	win.summary = "%s    牧群 %d    威望 %d    转场耗畜 %d"%[c.LEVELS[tier],a.stock,p.prestige,maxi(1,3-c.benefit(p,3))]
	if detail.begins_with("seat:"):
		var i := int(detail.get_slice(":",1))
		nav("返回议事","book",c.TASKS[i]+"    "+c.EFFECTS[i],4)
		for q: Person in c.pool(p):
			var why := "已有席位" if q.id in h.seats else ""
			if h.replace.get(str(i),0)>w.today:
				why = GameDate.text(int(h.replace[str(i)]))+"后再任"
			var line := "才干 %d    服从 %d    更换将得罪原任"%[q.skill(c.SKILLS[i],w.today),c.trust(p,q).score]
			task("任用"+q.name,"quill",line,why,c.appoint.bind(p,i,q.id))
		return
	for i in 4:
		var q := c.seat(p,i)
		var line: String = c.EFFECTS[i]
		if q!=null:
			line = "服从 %d    "%c.trust(p,q).score+line
		nav(c.TASKS[i]+"    "+(q.name if q!=null else "空席"),["banner","wheat","tower","mountain"][i],line,4,"seat:"+str(i))
	if tier<4:
		var n := tier+1
		task("提高支配力    "+c.LEVELS[n],"crown","需牧群 %d，花 %d 威望。牧群上限加 30，服从加 5"%[c.NEED[n],n*40],c.raise_reason(p),c.promote.bind(p))
	nav("查看身后拥戴","book","服从达到 42 才愿支持。各席如何看待继承人",5)


func future() -> void:
	var x := g.succession.forecast(p)
	if x.is_empty() or not w.living.has(x.heir):
		note("本部无人可接","crown","请在王朝分家页查看当地法律与其他头衔去向")
		return
	var c := g.council
	var heir: Person = w.people[x.heir]
	win.summary = "%s    %d 岁    预计%s    风险 %d"%[heir.name,heir.age(w.today),g.succession.OUTCOMES[x.kind],x.risk]
	if detail.begins_with("who:"):
		var uid := detail.trim_prefix("who:")
		if uid!="" and w.living.has(uid) and uid!=heir.id:
			for i in 4:
				if x.seats[i].id==uid:
					attitude(w.people[uid],heir,x.seats[i],c.TASKS[i])
					return
			for z in x.parts:
				if z.person==uid:
					attitude(w.people[uid],heir,z,w.realm_name(z.id))
					return
	note("本部继承人    "+heir.name,"crown","，".join(x.reasons).left(34),heir)
	var trained := int(h.trained.get(heir.id,0))
	var why := "已完成三次" if trained>=3 else ("威望不足" if p.prestige<30 else "")
	if h.tutor>w.today:
		why = GameDate.text(int(h.tutor))+"再安排"
	task("带继承人议事","book","花 30 威望，诸部对其服从加 8。每年一次，已办 %d 次"%trained,why,c.mentor.bind(p,heir.id))
	if x.rival!="":
		note("可能争位    "+w.people[x.rival].name,"swords","失序时有机会分走营地和牧群，另立汗廷",w.people[x.rival])
	for i in 4:
		var z: Dictionary = x.seats[i]
		if z.id=="":
			nav(c.TASKS[i]+"空席","quill","委任合适的人选，免得交接时无人主持",4,"seat:"+str(i))
		else:
			attitude(w.people[z.id],heir,z,c.TASKS[i])
	for z in x.parts:
		if not h.seats.has(z.person):
			attitude(w.people[z.person],heir,z,w.realm_name(z.id))
	note("交接当天","banner","低于 15 可立即离去。未满 42 可能停贡，缺席也会动摇汗位")
	note("重新表态","quill","接位后按新汗的兵力、支配力和人情往来重新计算支持")


func attitude(q: Person, heir: Person, z: Dictionary, label: String) -> void:
	var line := "对你 %d    对继承人 %d    "%[z.now,z.after]+("支持" if z.after>=42 else ("可能脱离" if z.after<15 else "观望"))
	if q==heir:
		note(label+"    "+q.name,"banner","本人接位后原职留空，须补人",q)
		return
	if detail!="who:"+q.id:
		nav(label+"    "+q.name,"banner",line,5,"who:"+q.id)
		return
	var t := g.council.trust(p,q,heir)
	note(label+"    "+q.name,"banner",line,q)
	note("对继承人的服从    %d"%t.score,"book","基础 33    好感 %+d    关系 %+d    实力 %+d    培养 %+d    困难 -%d"%[t.regard,t.ties,t.power,t.training,t.burden])
	var why := ""
	if g.s.crises.has(p.realm):
		why = "须等汗位落定"
	elif h.promise.get(q.id,{}).get("until",0)>w.today:
		why = "已宣誓"
	elif t.score<20 or q.id==w.player:
		why = "对方不肯"
	elif a.stock<35 or p.prestige<45:
		why = "牧群或威望不足"
	task("请他拥立"+heir.name,"quill","花 45 威望，赠 10 头牲畜。五年内对继承人服从加 30",why,g.council.pledge.bind(p,heir.id,q.id))
	nav("收起详情","book","生前的个人承诺只对约定的人有效",5)


func own_terms(t: Dictionary) -> void:
	if not w.realms.has(t.to):
		return
	note("向"+w.realm_name(t.to)+"纳贡","banner","每春 %d %s    %s"%[t.rate,g.pacts.unit(t),"暂停缴纳" if t.paused else "贡约有效"])
	choice("退出贡约","quill",GameDate.text(int(t.lock))+"后花 45 威望退出","停战未满" if w.today<t.lock else ("威望不足" if p.prestige<45 else ""),g.pacts.alter,[p,p.realm,"exit",int(t.since)])


func tribute() -> void:
	var list := g.pacts.followers(p.realm)
	win.summary = "本部贡约 %d 份    每春收取    援防由宗主决定"%list.size()
	if g.s.tribute.has(p.realm):
		own_terms(g.s.tribute[p.realm])
		return
	if detail=="invite":
		nav("返回贡约","book","使者行程不超过 %d 天，支配力越高可走得越远"%(65+25*int(h.tier)),6)
		var my: String = w.realms[p.realm].capital
		for rid in w.realm_order:
			if rid==p.realm or rid in list:
				continue
			var days := w.warfare.days_between(my,w.realms[rid].capital)
			if days<=65+25*int(h.tier):
				var why := g.pacts.available(p,rid,true)
				nav(w.realm_name(rid),"banner","%s    行程 %d 天    "%[w.ruler(rid).name,ceili(days)]+("愿意谈判" if why=="" else why),6,"terms:"+rid)
		return
	if detail.begins_with("terms:") and w.realms.has(detail.trim_prefix("terms:")):
		var id := detail.trim_prefix("terms:")
		var q := w.ruler(id)
		nav("返回贡约","book","贡约换代保留。停战五年后，贡部可以主动退出",6)
		note(w.realm_name(id),"banner","首领"+q.name+"    对你服从 %d"%g.council.trust(p,q).score,q)
		if not id in list:
			var u := "头牲畜" if w.realms[id].government=="nomad" else "金币"
			for defend in [true,false]:
				var line := "每春收 4 "+u+"，遇袭可向你求援" if defend else "每春收 6 "+u+"，不含保护承诺"
				task("承诺保护" if defend else "只议岁贡","quill","花 25 威望。"+line,g.pacts.available(p,id,defend),g.pacts.offer.bind(p,id,defend,q.id))
			return
		var t: Dictionary = g.s.tribute[id]
		note("每春 %d %s"%[t.rate,g.pacts.unit(t)],"coins","最近实收 %d    欠贡 %d 年    "%[t.paid,t.arrears]+("承诺保护" if t.protect else "未约定保护"))
		if t.paused:
			nav("前往争位","quill","该部暂时拒贡，正在观望新汗",7,"part:"+id)
		else:
			choice("减轻岁贡","wheat","以后每年少纳两份，至少留两份，五年内好感加 15","已是最低" if t.rate<=2 else "",g.pacts.alter,[p,id,"reduce",int(t.since)])
		choice("解除贡约","quill","停止收贡，现有停战照旧","",g.pacts.alter,[p,id,"exit",int(t.since)])
		return
	nav("遣使议约","quill","可向邻近部族和定居国家议约。保护换取较低的贡额",6,"invite")
	for id in list:
		var t: Dictionary = g.s.tribute[id]
		nav(w.realm_name(id),"banner","%s    每春 %d %s    停战至%s"%["观望" if t.paused else "奉贡",t.rate,g.pacts.unit(t),GameDate.text(int(t.lock))],6,"terms:"+id)
	note("贡约与领地","book","贡部保留自己的首领和牧地。停战期满，贡约仍有效")


func conflict(x: Dictionary, rid: String) -> void:
	var id: String = x.rival if rid==p.realm else rid
	if not w.realms.has(id):
		return
	var q := w.ruler(id)
	note("另立汗廷    "+q.name,"swords",w.realm_name(id)+"    兵力约 %d    赠礼不能解决争位"%w.warfare.strength(q),q)
	if x.war!=0:
		note("正在争汗","swords","从军队页调动部众。战败失去拥戴，已脱离的部族不会自动回归")
		return
	var opt := w.warfare._opt(p,q,"khan",rid,[w.realms[id].capital],"",15.0,"争夺诸部拥戴")
	var why: String = "尚在停战" if opt.truce else opt.why
	choice("起兵争汗","swords","花 %d 威望。获胜取得拥戴，失败保留本部"%int(opt.cost),why,g.succession.duel,[p,rid,int(x.opened)])


func succession() -> void:
	var law := g.succession
	var x: Dictionary = g.s.crises.get(p.realm,{})
	if x.is_empty():
		for rid in g.s.crises:
			if g.s.crises[rid].rival==p.realm:
				conflict(g.s.crises[rid],rid)
		if h.has("outcome"):
			var last: Dictionary = h.outcome
			note(law.OUTCOMES[int(last.kind)],"crown",GameDate.text(int(last.day))+"    交接当日脱离 %d 部"%last.left.size())
			if last.has("closed"):
				note("已获承认" if last.success else "失去拥戴","banner",GameDate.text(int(last.closed))+"    此前离去的部族仍然自立")
		nav("预看换汗","book","查看各席和属部对本家继承人的态度",5)
		nav("诸部纪事","quill","查看历次换汗、纳贡和离去的消息",8)
		return
	var when := int(x.opened)
	var backing := law.backing(p,x)
	win.summary = "%s    拥戴 %d 份，需 4 份    观望 %d 部    已议 %d 次"%[law.OUTCOMES[int(x.kind)],backing,x.pending.size(),x.round]
	if detail.begins_with("part:") and x.pending.has(detail.trim_prefix("part:")) and w.realms.has(detail.trim_prefix("part:")):
		bargain(x,detail.trim_prefix("part:"))
		return
	var agent := law.caretaker(p,x)
	note("始于"+GameDate.text(when),"crown","，".join(x.reasons).left(35))
	if agent!=null:
		note(("摄政" if not w.regency.current(p).is_empty() else "主持议事")+"    "+agent.name,"quill","各部表态时支持"+("加 5" if agent.opinion_of(p).total>=0 else "减 5"),agent)
	conflict(x,p.realm)
	for id in x.pending:
		if w.realms.has(id):
			var item: Dictionary = x.pending[id]
			nav(w.realm_name(id)+"正在观望","banner","当前 %d / 42    "%law.vote(p,x,id,false)+("可商议条件" if item.concession=="" else item.concession),7,"part:"+id)
	if x.war==0:
		var why := "尚未到会期" if x.next>w.today else ("威望不足" if p.prestige<25 else "")
		if not p.adult(w.today):
			why = "幼主由议事者代为召集"
		choice("提前召开大会","quill","花 25 威望，表态加 3。凡未满 42 的观望部族即刻离开",why,law.assemble,[p,when,true])
		note(GameDate.text(int(x.next))+"起可召集","book","若继续等，"+GameDate.text(int(x.next)+90)+"各部自行表态")
		choice("承认失势","banner","失去 50 威望，放弃共主之争，保留本部","",law.assemble,[p,when,false])
	if x.war==0:
		if x.rival!="":
			note("两庭并立","swords","对手未退，单凭拥戴无法胜出。第七次会盟仍僵持则汗廷瓦解")
		else:
			note("会期有限","quill","须满四份拥戴且无人观望。第六次会盟仍未达成便失势")
	note("谁在支持你","book","成年、威望满百、服从的议席和回归的部族各算一份")
	nav("重整议席","banner","补足空席能增加拥戴。另立汗廷的强敌须单独处理",4)


func bargain(x: Dictionary, id: String) -> void:
	var law := g.succession
	var item: Dictionary = x.pending[id]
	var q := w.ruler(id)
	var when := int(x.opened)
	nav("返回争位","quill","未表态期间暂停进贡。连续观望三次会自行退出",7)
	note(q.name,"banner","自行表态 %d    提前开会 %d    需要 42"%[law.vote(p,x,id,false),law.vote(p,x,id,true)],q)
	if item.concession=="":
		if g.s.tribute.get(id,{}).get("rate",0)>2:
			choice("减免岁贡","coins","每年降至两份，支持加 22。换代后仍按新约执行","",law.concede,[p,id,"relief","",when])
		if g.s.camps.has(id):
			var why := "对方不缺牲畜" if g.s.camps[id].stock>=85 else ("牧群不足" if a.stock<45 else "")
			choice("送牲畜越冬","wheat","交出 25 头，支持加 16。牧群强弱也会影响态度",why,law.concede,[p,id,"stock","",when])
		for place in law.spare(p):
			choice("割让"+w.by_id[place].name,"mountain","即刻成为对方领地，支持加 43。会盟失败也不归还","须成年" if not p.adult(w.today) else "",law.concede,[p,id,"pasture",place,when])
	else:
		note(item.concession,"book","承诺已经兑现，等大会表态，不能再叠加其他条件")
	choice("放该部离去","banner","不再纳贡，日后如需重建关系须重新谈判","",law.concede,[p,id,"free","",when])


func chronicle() -> void:
	if g.s.winner!="" and w.realms.has(g.s.lord):
		note("最初共主    "+g.s.name,"crown",GameDate.text(int(g.s.day))+"受拥戴，现由"+w.ruler(g.s.lord).name+"执掌本部")
	for former in g.s.founders:
		note(former.name+"的汗廷","crown",GameDate.text(int(former.day))+"至"+GameDate.text(int(former.end)))
	for line in g.s.news:
		note("草原纪事","book",line)
	if rows.is_empty():
		note("诸部未会","book","推举、贡约、换汗与灾情会记在这里")


func refuge() -> void:
	var herd: Dictionary = g.s.refuge[p.id]
	var camp := w.service.camp(p)
	win.summary = "流徙牧帐    牧群 %d    草料 %d    驻地%s"%[herd.stock,herd.hay,w.by_id[camp.at].name]
	note("携家迁徙","mountain","接委托前往别处。到达草原后可以向当地首领借牧")
	var line := "支付 6 金币，借牧一年，每季牧群加 4，最多养到 200 头"
	var why := "" if herd.get("until",0)<=w.today else "已借牧"
	if why!="":
		line = "留在"+w.by_id[herd.at].name+"可借牧至"+GameDate.text(int(herd.until))
	elif not camp.job.is_empty():
		why = "须回到营地"
	elif p.gold<6:
		why = "需要 6 金币"
	elif w.by_id[camp.at].get("group","")!="大草原":
		why = "须抵达草原"
	task("在此借牧","wheat",line,why,g.borrow.bind(p,camp.at))
	rows.append(b.link("经营营地","banner","接委托、求职或重新获封。亲族可接手剩余牧群","service"))
