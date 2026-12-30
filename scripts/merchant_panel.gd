extends RefCounted
## 七页共用同一份即时商号账。确认发货时交回报价，实际执行前再校验。
var b: CampaignPanel
var w: World
var p: Person
var win: Dictionary
var g: MerchantHouses
var f: Dictionary
var city: Dictionary
var r := []
var detail: String


func _init(book: CampaignPanel) -> void:
	b = book
	w = b.w
	p = b.h
	win = b.win
	g = w.merchants
	f = g.shop(p)
	detail = win.get("detail","")


func nav(title: String, icon: String, desc: String, tab: int, choice := "") -> Dictionary:
	var row := b.link(title,icon,desc,"merchant",tab,choice)
	r.append(row)
	return row


func note(title: String, icon: String, desc: String) -> Dictionary:
	var row := b.note(title,icon,desc)
	r.append(row)
	return row


func act(title: String, icon: String, desc: String, why: String, cb: Callable, confirm := false) -> Dictionary:
	var row := b.task(title,icon,desc,why,cb,confirm)
	r.append(row)
	return row


func rows() -> Array:
	if f.is_empty():
		win.summary = "家族商号    每家可开一号"
		var why := "同族已有商号" if g.s.companies.has(p.house) else ("神职人员不能开设商号" if p.clergy else ("需要 15 金币" if p.gold<15 else ""))
		act("开设商号","coins","15 金币，在落脚处经营商号。新局也可直接当商人",why,g.establish.bind(p),true)
		return r
	city = g.s.cities[f.home]
	win.summary = "%s    仓库 %d 级    在途 %d / %d    交割 %d 笔    净收 %+d"%[w.by_id[f.home].name,f.lv,f.active,f.lv,f.trade,f.net]
	match int(win.tab):
		0: desk()
		1: routes()
		2: council()
		3: ledger()
		4: staff()
		5: rivals()
		6: license_rows()
	return r


func desk() -> void:
	stock()
	nav("挑选商路","coins","按每日净收排列，到各地比价，查看余货和争单的同行",1)
	if not f.route.is_empty():
		var at: String = f.route.at
		var key: String = f.route.key
		nav("常跑"+w.by_id[at].name,Trade.GOODS[key].icon,Trade.GOODS[key].name+"    交货后继续争份额，发运由你决定",1,"cargo:"+at+":"+key)
	act("扩建仓库","tower","20 金币，增加一队，每队多装两份货。至多三级","已满级" if f.lv>=3 else ("金币不足" if p.gold<20 else ""),g.expand.bind(p,f.home))
	nav("商路管事","quill","%s负责%s，每队能装 %d 份货"%[g.exchange.steward(p).name,g.Exchange.JOBS[f.job],g.exchange.capacity(p)],4)
	nav("同城商号","banner","%d 家同行，查看东家、家业和谋划"%city.rivals.size(),5)
	nav("专营许可","book","凭交割记录向市场主人申请，家人接手仍有效",6)
	nav(city.name,"banner",city.chief+"执政，"+GameDate.text(int(city.term))+"改选",2)
	for at in f.posts:
		note(w.by_id[at].name+"分号","tower","争单加 10，运费少 1，回款多 2。每 5 商誉再加 1 实力")


func ledger() -> void:
	var cost := 0
	var income := 0
	for x in g.s.shipments:
		if x.house==p.house:
			var paid := int(x.get("basis",x.cost))
			cost += paid
			income += int(x.sales)
			var label := "接手价" if x.has("basis") else "已付"
			note("运往"+w.by_id[x.at].name,Trade.GOODS[x.key].icon,"%s交割    %s %d 份    %s %d    应收 %d"%[GameDate.text(int(x.due)),Trade.GOODS[x.key].name,x.lots,label,paid,x.sales])
	if cost>0:
		chart("在途货款",[["已经支出",cost],["交割应收",income]],"金")
	for line: String in f.log:
		var fields := line.split("    ",true,1)
		note(fields[0] if fields.size()>1 else "商号记录","book",fields[-1])
	if r.is_empty():
		note("账本未开","quill","发运后可在这里查看在途商队和实际收支")


func council() -> void:
	var votes := g.board(p)
	compare_houses(votes)
	win.summary = city.name+"    公库 %d 金币    商誉 %d / 45"%[city.coffers,f.standing]
	note("执政    "+city.chief,"banner",GameDate.text(int(city.term))+"改选。每届三年，落选仍保留商号")
	act("参选执政官","quill","5 金币，交割、分号、外交与仓库等级影响选票","已参选" if f.election else "",g.campaign.bind(p))
	var line := "本家 %d"%votes[0]
	for i in city.rivals.size():
		line += "    %s %d"%[g.exchange.title(city.rivals[i]),votes[i+1]]
	note("九席预计票数","book",line)
	for id in g.WORKS:
		var why := "须当选" if not f.office else ("已建成" if city.works.has(id) else ("公库不足" if city.coffers<15 else ""))
		act(g.WORKS[id][0],"tower","15 公库金币，"+g.WORKS[id][1],why,g.works.bind(p,id))


func routes() -> void:
	var part := detail.split(":")
	if part[0]=="cargo" and part.size()==3 and w.by_id.has(part[1]) and Trade.GOODS.has(part[2]):
		cargo(part[1],part[2])
		return
	var inspect := part[0]=="bid" and part.size()==2
	var at: String = part[1] if inspect else detail
	stock()
	if not w.by_id.has(at):
		var shown := {}
		win.summary = "从"+w.by_id[f.home].name+"出发    各地最佳报价    按每日净收排列"
		for x in g.offers(p):
			shown[x.at] = true
			var label: String = w.by_id[x.at].name+"    "+Trade.GOODS[x.key].name
			nav(label,Trade.GOODS[x.key].icon,"%d 天    %d 份    成本 %d    净收 %+d 金币"%[x.days,x.lots,x.cost,x.profit],1,x.at)
		for target in w.trade.hubs.values():
			if target!="" and not shown.has(target) and w.by_id[target].duchy!=w.by_id[f.home].duchy and is_finite(w.warfare.days_between(f.home,target)):
				nav(w.by_id[target].name,"book","暂时没有可发的货，查看行情与专营",1,target)
		return
	var d: String = w.by_id[at].duchy
	win.summary = w.by_id[f.home].name+"至"+w.by_id[at].name+"    遇占领退还货款，损失运费"
	if inspect:
		nav("返回发运","ship","选一种货查看分配，或改为常跑这条路",1,at)
	else:
		nav("返回各地市场","book","按供需报价，签约后不随市价浮动",1)
		nav("查看份额","coins","看货源和订单怎样分配，也可指定常跑商路",1,"bid:"+at)
		var why := "已建成" if f.posts.has(at) else ("先完成一笔生意" if f.trade<1 else ("金币不足" if p.gold<12 else ""))
		act("设立分号","tower","12 金币，争单加 10，商誉加 5，运费少 1，回款多 2",why,g.expand.bind(p,at))
	var options := []
	for key in Trade.GOODS:
		var x := g.offer(p,at,key)
		if not x.is_empty():
			options.append(x)
	options.sort_custom(func(a: Dictionary,c: Dictionary) -> bool:
		return a.why=="" if (a.why=="")!=(c.why=="") else a.profit>c.profit)
	if not options.is_empty():
		var best: Dictionary = options[0]
		chart(Trade.GOODS[best.key].name+"供需",[["产地余货",best.stock],["销地尚需",best.want],["本家可运",best.lots]],"份")
	for x in options:
		if inspect:
			nav(Trade.GOODS[x.key].name,Trade.GOODS[x.key].icon,"余货 %d    尚需 %d    本家 %d    %s"%[x.stock,x.want,x.lots,x.why],1,"cargo:"+at+":"+x.key)
		else:
			dispatch(x)
	if options.is_empty():
		note("商路暂停","banner","出发地或目的地遭占领")
	nav("当地专营","quill","查看市场主人发给各家的许可",6,d)


func dispatch(x: Dictionary) -> void:
	var why: String = x.why
	if why=="":
		why = "商队全在途中" if f.active>=f.lv else ("已有商队前往" if g.exchange.busy(p.house,x.at) else "")
	var label: String = "发运"+Trade.GOODS[x.key].name
	var line := "产地余货 %d    销地尚需 %d 份"%[x.stock,x.want]
	if x.lots>0:
		label += "    净收 %+d"%x.profit
		line = "%d 份    %d 天    支 %d 含运费 %d    收 %d 金币"%[x.lots,x.days,x.cost,x.freight,x.sales]
	act(label,Trade.GOODS[x.key].icon,line,why,g.ship.bind(p,x.at,x.key,x),true)


func cargo(at: String, key: String) -> void:
	var x := g.offer(p,at,key)
	var good: Dictionary = Trade.GOODS[key]
	win.summary = "%s至%s    %s    行艺 %d / 20"%[w.by_id[f.home].name,w.by_id[at].name,good.name,f.expertise.get(key,0)]
	nav("返回选货","book","比较这条商路上的十二种货物",1,"bid:"+at)
	if x.is_empty():
		note("商路暂停","banner","两地恢复通行后可重新报价")
		return
	dispatch(x)
	var same: bool = f.route.get("at","")==at and f.route.get("key","")==key
	act("取消常跑" if same else "设为常跑","quill","空队持续争份额，交货后仍有效。发运由你决定","",g.prefer.bind(p,at,"" if same else key))
	note("本月供需",good.icon,"余货 %d    缺口 %d    零售 %d    已到 %d    在途 %d"%[x.stock,x.orders.local,x.orders.retail,x.orders.arrived,x.reserved])
	if not x.share.is_empty():
		var series := []
		for bid in x.share.bids:
			var title: String = "本家" if bid.id==p.house else g.exchange.title(bid.id)
			series.append([title.trim_suffix("商号"),x.share.split[bid.id]])
			note(title,"coins","争%s    实力 %d    上限 %d    分得 %d 份"%[x.share.side,bid.score,bid.limit,x.share.split[bid.id]])
		chart(good.name+("货源分配" if x.share.side=="货源" else "订单分配"),series,"份")
	for d in [w.by_id[f.home].duchy,w.by_id[at].duchy]:
		nav(w.trade.hub(d).name+"专营","quill","查看"+good.name+"的专营或申请解禁",6,d+":"+key)

func staff() -> void:
	var a := g.exchange.steward(p)
	var skills := []
	for key in f.expertise:
		skills.append([Trade.GOODS[key].name,f.expertise[key]])
	if skills.is_empty():
		chart("现任管事",[["外交",a.skill("diplomacy",w.today)],["管理",a.skill("stewardship",w.today)],["学识",a.skill("learning",w.today)]],"点",20)
	else:
		skills.sort_custom(func(x,y)->bool:return x[1]>y[1])
		chart("家传行艺",skills,"点",20)
	win.summary = "%s负责%s    每队载货 %d 份    商誉 %d / 45"%[a.name,g.Exchange.JOBS[f.job],g.exchange.capacity(p),f.standing]
	if detail=="family":
		nav("返回管事","quill","只可指派自由成年的家人。更换管事不影响在途货物",4)
		for q: Person in w.house_members(p.house):
			if not g.exchange.eligible(p,q):
				continue
			var line := "外交 %d    谋略 %d    管理 %d    学识 %d"%[q.skill("diplomacy",w.today),q.skill("intrigue",w.today),q.skill("stewardship",w.today),q.skill("learning",w.today)]
			var row := act("委任"+q.name,"quill",line,"现任管事" if q==a else "",g.exchange.appoint.bind(p,q.id,f.job))
			row.person = q
		return
	var who := nav("更换管事","quill",a.name+"    从成年家人中挑选管事",4,"family")
	who.person = a
	for job in g.Exchange.JOBS:
		var line: String = {"bargain":"外交和谋略使争单实力增加 %d","train":"靠学识，交割时额外增长 %d 点行艺","haul":"靠管理，每队多装 %d 份货物"}[job]
		act(g.Exchange.JOBS[job],"book",line%g.exchange.bonus(p,job),"现行差事" if f.job==job else "",g.exchange.appoint.bind(p,a.id,job))
	if f.expertise.is_empty():
		note("家传行艺","coins","交割后积累该货物的行艺。每四点多收 1 金币")
	for key in f.expertise:
		var xp := int(f.expertise[key])
		note(Trade.GOODS[key].name+"行艺",Trade.GOODS[key].icon,"%d / 20    争单加 %d    每趟多收 %d 金币    由家人继承"%[xp,xp,int(xp/4.0)])


func rivals() -> void:
	var c := g.competition
	win.summary = "%s同行    本家商誉 %d / 45    防备 %d"%[w.by_id[f.home].name,f.standing,c._guard(p)]
	compare_houses()
	var q := c.rival(p,detail)
	if q==null:
		for house in c.rivals(p):
			var other := c.rival(p,house)
			if other==null:
				continue
			var t := g.shop(other)
			var row := nav(g.exchange.title(house),"coins","%s    仓库 %d 级    分号 %d    交割 %d 笔"%[other.name,t.lv,t.posts.size(),t.trade],5,house)
			row.person = other
		if city.rivals.size()<2:
			note("商席出缺","banner","新商号最早在"+GameDate.text(int(city.get("admit",w.today)))+"入市")
		for buyer in g.s.plans:
			var plan: Dictionary = g.s.plans[buyer]
			if buyer==p.house or plan.target==p.house:
				var target := g.exchange.title(buyer) if buyer!=p.house else "本家"
				note(c.ACTIONS[plan.kind][0],"quill","%s出手    实力 %d    %s后月初结算"%[target,plan.power,GameDate.text(plan.due)])
		act("派人查账","book","3 金币，120 天内防备加 18，防范截单","已设防" if f.get("watch",0)>w.today else ("金币不足" if p.gold<3 else ""),c.watch.bind(p))
		if f.edge>w.today:
			note("抢得先机","coins",GameDate.text(int(f.edge))+"前，争单实力加 10")
		if f.hampered>w.today:
			note("订单受损","coins",GameDate.text(int(f.hampered))+"前，争单实力减半")
		return
	var t := g.shop(q)
	chart("谋划与防备",[["对方防备",c._guard(q)],["截单与打探",c.plan_quote(p,detail,"divert").power],["争取合伙人",c.plan_quote(p,detail,"combine").power]],"点")
	win.summary = "%s    在途 %d 队    商誉 %d    防备 %d"%[g.exchange.title(detail),t.active,t.standing,c._guard(q)]
	nav("返回同行","book","实力达到结算时的防备即可得手，扰乱生意可能招来反击",5)
	var heir := "暂无家人"
	for relative: Person in w.house_members(detail):
		if relative!=q and relative.alive and not relative.clergy:
			heir = "家人"+relative.name
			break
	var portrait := note("东家"+q.name,"coins","%d 金币    仓库 %d 级    分号 %d    %s"%[q.gold,t.lv,t.posts.size(),heir])
	portrait.person = q
	if not t.route.is_empty():
		nav("常跑"+w.by_id[t.route.at].name,Trade.GOODS[t.route.key].icon,"%s行艺 %d    看本家能争到几份"%[Trade.GOODS[t.route.key].name,t.expertise.get(t.route.key,0)],1,"cargo:"+t.route.at+":"+t.route.key)
	for kind in c.ACTIONS:
		var x := c.plan_quote(p,detail,kind)
		var effect: String = {"divert":"一年内本家加 10，对手减半","learn":("学"+Trade.GOODS[x.key].name+"最多四点" if x.key!="" else "学对方拿手的行艺"),"combine":"商号作价打七五折"}[kind]
		act(c.ACTIONS[kind][0],"quill","%d 金币    %d 天    实力 %d    %s"%[x.fee,c.ACTIONS[kind][1],x.power,effect],x.why,c.plot.bind(p,detail,kind),true)
	var deal := c.merge_quote(p,detail)
	var title := "兼并商号" if not deal.discounted else "折价兼并"
	var offer := "付 %d 金币，接手分号和行艺"%deal.cost
	if deal.rights>0:
		offer += "及 %d 份专营"%deal.rights
	if deal.receivables>0:
		offer += "，含应收款 %d"%deal.receivables
	act(title,"coins",offer,deal.why,c.merge.bind(p,detail,deal),true)


func license_rows() -> void:
	var parts := detail.split(":")
	var d := parts[0]
	var c := g.competition
	if not w.trade.markets.has(d):
		win.summary = "专营只限一地一货    本地用货和境内调拨优先"
		var markets := {w.by_id[f.home].duchy:true}
		for market in f.calls:
			markets[market] = true
		for market in g.s.rights:
			if not g.s.rights[market].is_empty():
				markets[market] = true
		for market in markets:
			var count := 0
			var permits: Dictionary = g.s.rights.get(market,{})
			for permit in permits.values():
				if permit.house==p.house:
					count += 1
			nav(w.trade.hub(market).name+"市场","coins","交割过 %d 种货    本家专营 %d    同行专营 %d"%[f.calls.get(market,{}).size(),count,permits.size()-count],6,market)
		return
	var owner := w.trade.owner_of(d)
	win.summary = "%s市场    市主%s    商誉 %d"%[w.trade.hub(d).name,owner.name if owner!=null else "空缺",f.standing]
	nav("返回各地许可","book","交割、分号、行艺和市主的好感影响申请",6)
	var keys := Trade.GOODS.keys()
	if parts.size()>1 and Trade.GOODS.has(parts[1]):
		keys = [parts[1]]
	else:
		keys.sort_custom(func(x,y) -> bool:return priority(d,x)>priority(d,y))
	var tally := {"本家专营":0,"同行专营":0,"自由交易":0}
	for commodity in Trade.GOODS:
		var holder: String = g.s.rights.get(d,{}).get(commodity,{}).get("house","")
		tally["自由交易" if holder=="" else ("本家专营" if holder==p.house else "同行专营")] += 1
	chart("十二种货物",[["本家专营",tally["本家专营"]],["同行专营",tally["同行专营"]],["自由交易",tally["自由交易"]]],"种",12)
	for key in keys:
		var x := c.right(p,d,key)
		var good: Dictionary = Trade.GOODS[key]
		var line := "本家独享这项买卖，放弃后同行可重新入市" if x.own else ("%d 金币    支持 %d / %d    %s"%[x.cost,x.score,x.goal,"无人专营" if x.house=="" else g.exchange.title(x.house)+"专营"])
		act(good.name+"    "+x.name,good.icon,line,x.why,c.charter.bind(p,d,key,x.house),true)
		if owner==p and x.petition:
			act("收回"+good.name+"专营","quill","耗费 30 威望，对方好感减 20","威望不足" if p.prestige<30 else "",c.rescind.bind(p,d,key,x.house),true)


func priority(d: String, key: String) -> int:
	return 2 if g.s.rights.get(d,{}).has(key) else (1 if f.calls.get(d,{}).has(key) else 0)

## 每页最多三列账目。数值在打开窗口或市场变化时取得，绘制时不重报价格。
func chart(title: String, series: Array, unit: String, scale := 0) -> void:
	var top := maxi(1,scale)
	for item in series:
		top = maxi(top,int(item[1]))
	if not series.is_empty():
		win.cargo_chart = {"title":title,"series":series.slice(0,3),"max":top,"unit":unit}


func stock() -> void:
	var supply := []
	for key in Trade.GOODS:
		var qty := w.trade.supply(w.by_id[f.home].duchy,key)
		if qty>0:
			supply.append([Trade.GOODS[key].name,qty])
	supply.sort_custom(func(a,bid)->bool:return a[1]>bid[1])
	chart("本月可运余货",supply,"份")


func compare_houses(votes := []) -> void:
	var lines := [["本家",f.standing if votes.is_empty() else votes[0]]]
	for i in city.rivals.size():
		var house: String = city.rivals[i]
		var name := g.exchange.title(house).trim_suffix("商号")
		lines.append([name,g.s.companies[house].standing if votes.is_empty() else votes[i+1]])
	chart("同城商誉" if votes.is_empty() else "九席议会预计票数",lines,"点" if votes.is_empty() else "票",45 if votes.is_empty() else 9)


static func draw_chart(canvas: CanvasItem, data: Dictionary) -> void:
	var box := Rect2(941,230,426,156)
	canvas.draw_rect(box,Color("132222ef"))
	canvas.draw_rect(box,Look.GOLD_DIM,false,2)
	canvas.draw_rect(Rect2(955,272,398,1),Color("756d58"))
	Look.text(canvas,Vector2(958,260),data.title,22,Look.GOLD,HORIZONTAL_ALIGNMENT_LEFT,386)
	var shades := [Color("ddbc7b"),Color("8fbcb0"),Color("be8871")]
	for i in data.series.size():
		var item: Array = data.series[i]
		var y: int = 302 + i*33
		var size := roundi(176.0*clampf(float(item[1])/data.max,0,1))
		Look.text(canvas,Vector2(958,y),str(item[0]).left(7),18,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,134,"sans")
		canvas.draw_rect(Rect2(1096,y-14,176,11),Color("364346"))
		if size>0:
			canvas.draw_rect(Rect2(1096,y-14,size,11),shades[i])
			canvas.draw_rect(Rect2(1096,y-14,size,2),shades[i].lightened(0.24))
		Look.text(canvas,Vector2(1275,y),"%d %s"%[item[1],data.unit],18,Look.TEXT,HORIZONTAL_ALIGNMENT_RIGHT,75,"sans")
