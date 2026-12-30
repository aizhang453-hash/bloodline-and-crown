extends RefCounted
## 商号中的市议会、贸易同盟与请封。所有数字都取自同一座城的实际账目。
var m: RefCounted
var g: MerchantHouses
var w: World
var p: Person
var win: Dictionary
var f: Dictionary
var d: Dictionary
var detail: String
var c: MerchantHouses.Civic
var league: MerchantHouses.Pacts


func _init(panel: RefCounted) -> void:
	m = panel
	g = m.g
	w = m.w
	p = m.p
	win = m.win
	f = m.f
	d = m.city
	detail = m.detail
	c = g.civic
	league = g.pacts


func show_page() -> void:
	match int(win.tab):
		2: council()
		7: trade_league()
		8: grants()


func council() -> void:
	win.summary = "%s    公库 %d 金币    %s    通过需 %d 票"%[w.by_id[f.home].name,d.coffers,c.STYLE[d.style][0],d.need]
	match detail:
		"poll":
			canvass()
		"bill":
			debate()
		"law","style","act":
			policies()
		"works":
			building()
		"records":
			history()
		_:
			var votes := g.board(p)
			m.compare_houses(votes)
			m.nav("九席选情","banner","%s执政    %s改选    本家预计 %d 票"%[d.chief,GameDate.text(int(d.term)),votes[0]],2,"poll")
			m.act("参选执政官","quill","自付 5 金币，得票单独领先当选。落选保留商号与封地","本届已参选" if f.election else ("金币不足" if p.gold<5 else ""),g.campaign.bind(p))
			if d.debate.is_empty():
				var line := "任期 %d 年，%d 票通过。未执政也能发起表决"%[d.years,d.need]
				if d.next_bill>w.today:
					line = GameDate.text(int(d.next_bill))+"再开议。可预览议案"
				m.nav("议会提案","book",line,2,"bill")
			else:
				var tally := c.ballot(p,d.debate)
				m.nav("参与表决","book","%s    赞成 %d / %d    %s截止"%[d.debate.title,tally.yes,tally.need,GameDate.text(int(d.debate.due))],2,"bill")
			m.nav("公共工程","tower","执政官可用公库修建码头、会馆与粮仓",2,"works")
			m.nav("市政纪要","quill","查阅历届选举和议案结果，查看正在生效的政令",2,"records")
			m.nav("贸易同盟","ship","与往来密切的市集结盟，受围时可拨公款援防",7)


func canvass() -> void:
	var poll := c.election(p)
	m.compare_houses(poll.votes)
	win.summary = "本届第 %d 轮    本家预计 %d 票    已争取 %d / 3 席"%[int(d.round)+1,poll.votes[0],d.pledges.size()]
	m.nav("返回议会","book","街坊看商誉，工坊看仓库，商旅看分号。承诺只限本届",2)
	if not f.election:
		m.act("参选执政官","quill","自付 5 金币，登记后可争取三席","金币不足" if p.gold<5 else "",g.campaign.bind(p))
	for i in poll.rows.size():
		var x: Dictionary = poll.rows[i]
		var name: String = "缺席" if x.seat<0 else ("本家" if x.seat==0 else g.exchange.title(poll.houses[x.seat]))
		var reason := ""
		if not f.election:
			reason = "尚未参选"
		elif x.held:
			reason = "已获承诺"
		elif x.seat==0:
			reason = "支持本家"
		elif d.pledges.size()>=3:
			reason = "本届名额已满"
		elif p.gold<4:
			reason = "金币不足"
		var msg := "倾向%s    捐 4 金币入公库可争取此票"%name
		if x.seat==0:
			msg = "本届承诺支持本家" if x.held else "看好本家，仍会随各家经营改变"
		m.act(x.name,"quill",msg,reason,c.canvass.bind(p,i,int(d.round)),true)


func debate() -> void:
	var x: Dictionary = d.debate
	if x.is_empty():
		m.nav("返回议会","book","个人出 2 金币提案，表决 90 天，通过才动用公库",2)
		m.nav("施政方向","banner","现行"+c.STYLE[d.style][0]+"    "+c.STYLE[d.style][1],2,"style")
		m.nav("修订章程","quill","任期 %d 年    九席中至少 %d 票赞成"%[d.years,d.need],2,"law")
		m.nav("城市政令","tower","开仓赈济、市集防疫或举办大集",2,"act")
		m.nav("结盟与退盟","ship","盟约也须经本城九席表决",7)
		return
	var tally := c.ballot(p,x)
	win.summary = "%s    %s截止    公库 %d 金币"%[x.title,GameDate.text(int(x.due)),d.coffers]
	m.chart("九席表决",[["赞成",tally.yes],["反对",9-int(tally.yes)],["通过所需",tally.need]],"票",9)
	m.nav("返回议会","book","通过花费 %d 公款    %s"%[x.price,x.effect],2)
	for i in tally.rows.size():
		var row: Dictionary = tally.rows[i]
		var display: String = row.name if i!=0 else "本家席位"
		var position := "赞成" if row.yes else "反对"
		var change := "改投反对" if row.yes else "改投赞成"
		var desc := "点击"+change if i==0 else str(row.why)
		if i!=0 and not row.pledged:
			desc += "    影响 %d / %d    付 3 金币可%s"%[row.score,row.need,change]
		var why := "承诺已定" if row.pledged else ("金币不足" if i!=0 and p.gold<3 else "")
		m.act(display+"    "+position,"quill",desc,why,c.persuade.bind(p,i,int(x.opened),not row.yes),i!=0)


func bill_button(kind: String, key: String, tab := 2) -> void:
	var x := c.option(p,kind,key)
	if x.is_empty():
		return
	var label: String = "提议"+x.title
	var why := c.problem(p,x)
	var desc := "%s%s"%["公款 %d    "%x.price if x.price>0 else "",x.effect]
	m.act(label,"quill" if tab==2 else "ship",desc,why,c.propose.bind(p,kind,key),true)


func policies() -> void:
	m.nav("返回全部议案","book","自付 2 金币发起表决，90 天后按当时票数决定",2,"bill")
	if detail=="law":
		for kind in c.LAWS:
			for key in c.LAWS[kind]:
				bill_button(kind,key)
	elif detail=="style":
		for key in c.STYLE:
			bill_button(detail,key)
	else:
		for key in c.ACTIONS:
			bill_button(detail,key)


func building() -> void:
	m.nav("返回议会","book","公共工程长期保留，换届后仍然有效",2)
	for key in g.WORKS:
		var price := c.works_price(d)
		var why := "已建成" if d.works.has(key) else ("须当选执政官" if not f.office else ("公库不足" if d.coffers<price else ""))
		m.act(g.WORKS[key][0],"tower","公库支出 %d 金币    "%price+g.WORKS[key][1],why,g.works.bind(p,key),true)


func history() -> void:
	m.nav("返回议会","book","本城公库每年进账 5 金币，商号每笔交割再添 1 金币",2)
	m.note(c.STYLE[d.style][0],"banner",c.STYLE[d.style][1])
	if d.end>w.today:
		m.note(c.ACTIONS[d.edict],"book",GameDate.text(int(d.end))+"届满")
	if not d.poll.is_empty():
		var entries := []
		for i in d.poll.houses.size():
			entries.append("%s %d"%[g.exchange.title(d.poll.houses[i]),d.poll.votes[i]])
		m.note("上届票数","banner","    ".join(entries))
	for x in d.annals:
		m.note(GameDate.text(int(x.day)),"quill",x.line)

func trade_league() -> void:
	var l := league.league(f.home)
	win.summary = "%s    城市公库 %d 金币    同盟条款由议会表决"%[w.by_id[f.home].name,d.coffers]
	if not l.is_empty():
		win.summary = "%s主盟    %d 城    公库 %d 金币    凝聚力 %d / 100"%[w.by_id[l.leader].name,l.members.size(),d.coffers,l.unity]
		m.chart("盟城凝聚力",[["当前",l.unity],["互助所需",20],["贸易优待",50]],"点",100)
	if detail=="invite":
		m.nav("返回同盟","ship","交割一笔计 1，分号计 2。异文化须有分号并达到 4",7)
		for at in league.markets(p):
			if league.port(l,at)=="":
				bill_button("invite",at,7)
		if m.r.size()==1:
			m.nav("寻找商路","coins","先与盟外的市集做一笔生意，再回来邀请",1)
		return
	if not d.debate.is_empty():
		m.nav("跟进议案","quill",d.debate.title+"    "+GameDate.text(int(d.debate.due))+"表决",2,"bill")
	if l.is_empty():
		m.nav("邀请盟城","ship","从有过交割的市集挑选。自付 2 金币，缔约花 8 公款",7,"invite")
		m.nav("挑选商路","coins","同文化市集先交割两笔。异文化须有当地分号",1)
		m.note("同盟待遇","book","盟内每趟多收 1 金币，凝聚力达 20 可互授行艺、援防")
		m.note("守城求援","tower","由你决定拨 8 公款或婉拒，商人不会替领主参战")
		return
	if detail=="manage":
		m.nav("返回同盟","ship","每次提案自付 2 金币，交由九席表决",7)
		if f.home==l.leader:
			for town in l.members:
				if town!=f.home:
					bill_button("handover",town,7)
					bill_button("expel",town,7)
		else:
			bill_button("claim",f.home,7)
		bill_button("leave",f.home,7)
		return
	if detail.begins_with("port:") and detail.trim_prefix("port:") in l.members:
		var town := detail.trim_prefix("port:")
		var dest: String = w.trade.hubs[w.by_id[town].duchy]
		m.nav("返回同盟","ship","与"+w.by_id[town].name+"互授行艺，每年一次",7)
		m.nav("前往"+w.by_id[dest].name,"coins","查看该市场的可发货物和成交条件",1,dest)
		for key in f.calls.get(w.by_id[town].duchy,{}):
			var reason := ""
			if l.unity<20:
				reason = "需 20 凝聚力"
			elif l.learn>w.today:
				reason = GameDate.text(int(l.learn))+"再学"
			elif not league.active(l,town) or not league.active(l,f.home):
				reason = "通商暂停"
			elif p.gold<4 or f.expertise.get(key,0)>=20:
				reason = "钱不足或行艺已满"
			m.act("切磋"+Trade.GOODS[key].name,Trade.GOODS[key].icon,"自付 4 金币    行艺 %d / 20    最多加 2 点"%f.expertise.get(key,0),reason,league.lesson.bind(p,town,key),true)
		return
	for town in l.requests:
		var req: Dictionary = l.requests[town]
		m.act("援助"+w.by_id[town].name,"tower","拨 8 公款，围攻减缓 30 天。"+GameDate.text(int(req.until))+"截止","公库不足" if d.coffers<8 else "",league.answer.bind(p,town,int(req.issued),true),true)
		m.act("婉拒求援","book","凝聚力减 3，不会加入战争","",league.answer.bind(p,town,int(req.issued),false),true)
	m.note("本月往来","coins","交割 %d 笔    预计凝聚力 %+d    分号与贸易可维系盟约"%[l.flow,league.growth(l)])
	if f.home==l.leader:
		m.nav("邀请盟城","ship","每城需 8 公款，最多六城。加入后凝聚力加 5",7,"invite")
	for at in l.members:
		if at==f.home:
			continue
		var gain := league.earning(f.home,at)
		var state := "暂停通商" if gain==0 else "每趟多收 %d 金币"%gain
		m.nav(w.by_id[at].name,"tower","%s    %s    查看商路与行艺"%["盟主" if at==l.leader else "盟城",state],7,"port:"+at)
	m.nav("盟约事务","quill","本家所在城市贡献 %d 笔    让位、争取主盟或退盟"%l.shares[f.home],7,"manage")
	m.note("互助条款","book","凝聚力达 20 可应援，50 再加收益，80 另奖盟主")


func grants() -> void:
	var local := g.grants
	var lands := w.lands_of(p)
	win.summary = "%s    商誉 %d    已交割 %d 笔    直辖 %d 地"%[g.exchange.title(p.house),f.standing,f.trade,lands.size()]
	if w.is_landed(p):
		var liege := w.liege_of(p)
		if liege!=null:
			var officer: Dictionary = m.note("效忠"+liege.name,"banner",w.title_of(p)+"    "+Feudal.obligations(w,p))
			officer.person = liege
		m.note("家业与公职","book","封地依当地法律传承。落选交还公职，家族商号照常经营")
		for county in lands:
			m.act(county.name,"tower","查看这块领地的建筑、人口和赋税","",m.b.ui._merchant_estate.bind(county.id))
		m.act("管理领地","banner","查看直辖、税兵义务与市场","",m.b.ui._merchant_estate.bind(""))
		return
	if not f.get("petition",{}).is_empty():
		var letter: Dictionary = f.petition
		m.note("请封书已送达","quill","请封"+w.by_id[letter.at].name+"    "+GameDate.text(int(letter.due))+"答复")
		m.note("等待复核","book","若领主易人、领地被围或分号失去联系，请封会中止")
		return
	if w.by_id.has(detail):
		var x := local.offer(p,detail)
		if not x.is_empty():
			var lord: Person = w.people[x.lord]
			m.chart("请封支持",[["当地功绩",x.merit],["总计",maxi(0,x.score)],["所需",30]],"点",30)
			m.nav("返回可请封地","book","只可请求直属领主自己掌管的非都城领地",8)
			var who: Dictionary = m.note(lord.name,"banner","领主态度 %+d    功绩 %d    合计 %d / 30"%[x.regard,x.merit,x.score])
			who.person = lord
			var town: String = w.by_id[x.post].name if x.post!="" else "暂无"
			m.note("当地功绩","coins","分号在%s    交割 %d 笔    赈济过或交割满六笔"%[town,x.visits])
			var why := "已经赈济" if x.gift else ("须先交割一笔" if x.visits<1 else ("金币不足" if p.gold<8 else ""))
			m.act("赈济"+w.by_id[detail].name,"wheat","自付 8 金币，当地功绩加 12，民心加 8，掌控加 5",why,local.serve.bind(p,detail,x.lord),true)
			var issue: String = x.why
			if f.get("next_request",0)>w.today:
				issue = "尚不能再次请封"
			m.act("请封"+w.by_id[detail].name,"quill","三十日后答复。受封须纳税出兵，封地按当地法律传承",issue,local.request.bind(p,detail,x.lord),true)
			return
	m.nav("经营分号","coins","在外地设分号，完成三笔交割并赈济，或交割六笔",1)
	for at in local.holdings(p):
		var x := local.offer(p,at)
		var state: String = "可请封" if x.why=="" else x.why
		m.nav(w.by_id[at].name,"tower","%s    支持 %d / 30    %s"%[w.people[x.lord].name,x.score,state],8,at)
	if m.r.size()==1:
		m.note("尚无合适封地","book","分号附近须有同属一国、国君直辖且并非都城的领地")
