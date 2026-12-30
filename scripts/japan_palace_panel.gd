extends RefCounted
## 朝廷、执权与家臣看到同一份议案，各自只能处置属于自己的部分。
const Japan:=preload("res://scripts/japan.gd")
var b:RefCounted
var w:World
var j:Japan
var p:Person
var k:Person
var win:Dictionary
var g:Person
var x:Dictionary


func _init(panel:RefCounted) -> void:
	b=panel
	w=b.w
	j=b.j
	p=b.p
	k=b.k
	g=j.general()
	x=j.s.bakufu
	win=b.win


func entry() -> void:
	var i:=j.insei
	var a:=i.house()
	if p==k:
		b.nav("让位与院政","crown","查看法定继承人、让位去向和院厅授权",0,"palace")
	elif i.prior(p) or not a.is_empty():
		var hint:="筹备开院，招揽近臣"
		if not a.is_empty():
			hint="院方实力 %d    朝廷 %d    "%[i.power(),i.resistance()]+("上皇掌任命" if i.presides() else "朝中掌任命")
			if a.invites.has(p.id):
				hint="上皇请你出任"+i.ROLES[a.invites[p.id].role]+"，请答复"
		b.nav("上皇与院厅","throne",hint,0,"palace")
	if x.get("offer",{}).get("who","")==p.id or (not j.board.book().get("cases",{}).is_empty() and j.board.member(p)):
		b.nav("幕府有事相商","banner","查看执权与未决议案",6,"board")


func show(page:String,id:String) -> void:
	match page:
		"retire":retire()
		"palace":palace()
		"hire":hire(id)
		"sponsor":sponsors()
		"board":board()
		"officer":officers()
		"petition":lawsuits()
		"hear":hearing(id)


func retire() -> void:
	var i:=j.insei
	if p!=k:
		b.nav("上皇与院厅","throne","查看当前朝廷",0,"palace")
		return
	var q:=i.heir(k)
	var uid:="" if q==null else q.id
	var why:=i.reason(k,uid)
	win.summary="让位须有 100 威望    现有 %d 威望    家财 %d 金币"%[int(k.prestige),int(k.gold)]
	b.nav("返回朝廷","crown","皇位和领地按本局继承法交接",0)
	if q==null:
		b.note("皇位继承人未定","book","须有能接位的本家法定继承人")
		return
	b.note("继承人    "+q.name,"crown",w.house_name(q.house)+"    %d 岁"%q.age(w.today)+("    幼主沿用摄政规则" if not q.adult(w.today) else "    已成年"),q)
	b.act("让位后继续扮演上皇","throne","退居别院。去世后接回本家在位天皇",why,i.retire,[p,uid,true])
	b.act("让位后扮演新天皇","crown","由"+q.name+"接位，上皇自理院务",why,i.retire,[p,uid,false])
	var line:="开院 12 金币，另须聘礼与年俸。让位后不再收取直辖领地税粮。"
	if not i.house().is_empty():
		line="已有上皇主持院厅，须等旧院散去才可另开。"
	b.note("交接之后","coins",line)


func act(key:String,title:String,desc:String,icon:="quill",ref:="") -> void:
	var i:=j.insei
	b.act(title,icon,desc,i.trouble(p,key,ref),i.decide,[p,i.house().id,key,ref])


func palace() -> void:
	var i:=j.insei
	var a:=i.house()
	var u:=i.elder()
	if p==k:
		b.nav("商议让位","crown","先查看继承人，再决定日后扮演谁",0,"retire")
	if a.is_empty() or u==null:
		win.summary="平安京    尚未开院    家财 %d 金币"%int(p.gold)
		if i.prior(p):
			b.act("开设院厅","throne","花 12 金币置办院厅，每年开销至少 2 金币",i.opening(p),i.establish,[p])
			if p.gold<i.OPEN+8 and not j.d.retired[p.id].has("patron"):
				b.nav("请诸家出资","coins","开院前可求助一次，筹集 24 金币",0,"sponsor")
		for uid in j.d.retired:
			var h:Person=w.living.get(uid)
			if h!=null:
				b.note("上皇    "+h.name,"quill",GameDate.text(j.d.retired[uid].since)+"让位，尚未主持院厅",h)
		b.nav("回到朝廷","book","国司任命由"+j.rule.judge_for("province").name+"裁定",0)
		return
	win.summary="院方 %d    朝廷 %d    "%[i.power(),i.resistance()]+("上皇掌国司任命" if i.presides() else "国司由朝中裁定")
	b.note("上皇    "+u.name,"throne","家财 %d    年费 %d    院料 %d    近臣 %d / 3"%[int(u.gold),i.fee(),6 if a.stipend else 0,a.staff.size()],u)
	if a.invites.has(p.id):
		var invite:Dictionary=a.invites[p.id]
		act("join","应邀出任"+i.ROLES[invite.role],"聘礼 4 金币，"+GameDate.text(invite.due)+"前答复","quill")
		act("decline","辞谢院职","保留现有职务和领地")
	if not a.ask.is_empty():
		b.note("院宣已至","quill","上皇请掌国司任命，"+GameDate.text(a.ask.due)+"前答复")
		if p==k:
			act("permit","准上皇裁定国司","任命权交给院厅，半年后可凭实力收回")
			act("deny","驳回院宣","强势的上皇仍可在半年内夺权")
	if p==u:
		if i.presides():
			b.nav("裁定国司","quill","查看空缺，安排公卿出仕",1)
		elif a.get("defied",0)>w.today:
			act("insist","强行接掌任官权","花 10 金币，院方须领先 8，纷争加 14","banner")
		elif a.ask.is_empty():
			act("press","发院宣请掌任官","花 4 金币，须有院司且院方实力达 25")
		b.nav("延请院司","quill","近臣掌文书，每人年俸 2 金币",0,"hire:scribe")
		b.nav("招揽北面武士","banner","请一位有地武家保卫别院，年俸 4 金币",0,"hire:guard")
		b.note("院中开销","coins",a.ledger+"    "+GameDate.text(a.pay)+"再结算")
	elif p==k:
		if a.seal:
			act("recall","收回院厅授权","半年后可凭实力收权，国司仍按期卸任","throne")
		if a.stipend:
			act("cut","停拨院料","来年停付，损害与上皇的关系","coins")
		else:
			act("fund","拨给院料","即付 6 金币，此后按年给付","coins")
	elif j.houses.eligible(p):
		act("gift","资助院厅","付 6 金币，增进与上皇的交情，一年一次","coins")
		if a.staff.has(p.id):
			act("leave","辞去院职","不再为上皇效力")
	for uid in a.staff:
		var q:Person=w.living.get(uid)
		if q==null:
			continue
		var line:String=i.ROLES[a.staff[uid]]+"    "+q.name
		var hint:=w.house_name(q.house)+"    院方实力加 %d"%i.weight(q,a.staff[uid])
		if p==u:
			act("release","辞退"+line,hint,"quill",q.id)
		else:
			b.note(line,"quill",hint,q)
	if p==u:
		act("close","散去院厅","交还任命权，停付院俸，一年后可重开","throne")
	b.nav("回到朝廷","book","查看诸家奏请与亲政诏令",0)


func sponsors() -> void:
	b.nav("返回别院","throne","每位上皇只能求助一次",0,"palace")
	for h in j.s.houses:
		var q:=j.houses.head(h)
		if j.insei.patron_problem(p,q)=="":
			b.act("请"+q.name+"出资","coins","出资 24 金币，出资家族影响加 6，上皇好感加 30","",j.insei.sponsor,[p,q.id])
	if b.rows.size()==1:
		b.note("暂时无人应允","book","须有愿意出资且持有 30 金币的臣属家主")


func hire(role:String) -> void:
	var i:=j.insei
	b.nav("回到院厅","throne","每人聘礼 4 金币，有其他职务时可能无法入院",0,"palace")
	if p!=i.elder() or not i.ROLES.has(role):
		return
	var choices:=[]
	for h in j.s.houses:
		var q:=j.houses.head(h)
		if i.member(q,role) and not i.house().staff.has(q.id):
			choices.append({"q":q,"score":i.will(q),"power":i.weight(q,role)})
	choices.sort_custom(func(l,r):return (l.score>=0 and r.score<0) or ((l.score>=0)==(r.score>=0) and l.power>r.power))
	for row in choices:
		var q:Person=row.q
		act(role,"延请"+q.name+"任"+i.ROLES[role],w.house_name(q.house)+"    意愿 %+d    助力 %d"%[row.score,row.power],"quill" if role=="scribe" else "banner",q.id)


func board() -> void:
	var u:=j.board
	var a:=u.book()
	if g==null:
		b.nav("将军出缺","banner","现有执权与评定均已撤下",6)
		return
	win.summary="幕府威信 %d    在盟 %d 家    "%[x.order,u.members().size()]+("已有式目" if x.get("code",false) else "尚无式目")
	if x.get("offer",{}).get("who","")==p.id:
		b.act("应命出任执权","quill","主持诸家评定，积累声望后可掌管任官","",u.reply,[p,x.offer.id,true])
		b.act("辞谢执权","book","将军须等半年方可再议","",u.reply,[p,x.offer.id,false])
	if a.is_empty() or u.chief()==null:
		if g==p:
			b.nav("择任执权","quill","花 15 威望，召集至少三家合议",6,"officer")
		b.note("将军    "+g.name,"throne","执权出缺，守护和地头由将军任命",g)
		b.nav("回到幕政","banner","查看幕职和诸家",6)
		return
	var m:=u.chief()
	b.note("执权    "+m.name,"throne","权势 %d    达 60 可掌任官    现由%s任命"%[a.grip,u.appoints().name],m)
	for r in a.cases.values():
		var n:=u.tally(r)
		var status:="等待裁决" if w.today>=r.due else ("可表态" if p.id in r.voters and not r.votes.has(p.id) else "评定中")
		b.nav(u.subject(r),"quill",status+"    赞成 %d    反对 %d    未投 %d"%[n[0],n[1],n[2]],6,"hear:"+r.key)
	if u.member(p):
		b.nav("提请评定","book","可请领守护、追索年贡或罢免执权",6,"petition")
	if p==g:
		if not x.get("code",false):
			b.act("颁行式目","book","花 8 金币，威信加 8，主持人不得推翻合议","须有 8 金币" if p.gold<8 else "",u.policy,[p,a.id,"code"])
		if not a.get("trusted",false) and a.grip<u.GRIP:
			b.act("委任执权掌职","quill","交出幕职任命权，威信加 6，此后罢免须经合议","",u.policy,[p,a.id,"delegate"])
		b.act("撤换执权","throne","花 20 威望，幕府威信减 8","须经评定" if u.delegated() else ("须有 20 威望" if p.prestige<20 else ""),u.policy,[p,a.id,"fire"])
	if p==m:
		b.act("辞去执权","book","任官交还将军，未决案件撤下","",u.policy,[p,a.id,"resign"])
	b.nav("回到幕政","banner","任命守护和地头，查阅幕职期限",6)
	b.note("上次评定","book",a.last)


func officers() -> void:
	var u:=j.board
	b.nav("回到评定","quill","执权主持合议，在任期间可受托掌职",6,"board")
	for q:Person in u.members():
		if q!=g:
			b.act("请"+q.name+"任执权","banner",w.house_name(q.house)+"    家势 %d    管理 %d"%[j.houses.clout(q),q.skill("stewardship",w.today)],u.seat_problem(p,q),u.appoint,[p,q.id])


func lawsuits() -> void:
	var u:=j.board
	var a:=u.book()
	b.nav("回到评定","quill","当事人回避，九十天内表态。同票维持原状",6,"board")
	if not u.member(p) or a.is_empty() or u.chief()==null:
		return
	for t in x.posts.values():
		if t.role=="steward" and t.id!=p.id and w.by_id[t.at].lord==p.id:
			var title:String="追索"+w.by_id[t.at].name+"年贡"
			b.act(title,"coins","改行地头请，本任年收 2 金币，地头留 1 金币",u.issue(p,"rent",t.at),u.open_case,[p,a.id,"rent",t.at])
	if p!=u.chief():
		b.act("提议罢免"+u.chief().name,"quill","花 15 威望，由其余诸家决定，双方均须回避",u.issue(p,"remove",""),u.open_case,[p,a.id,"remove",""])
	if p!=g:
		for m:Person in u.members():
			for c in w.lands_of(m):
				if j.province(c.id) and not x.posts.has("guard:"+c.id):
					b.act("请领"+c.name+"守护","banner","花 15 威望，获准后任职三年，征召兵加 60",u.issue(p,"guard",c.id),u.open_case,[p,a.id,"guard",c.id])


func hearing(key:String) -> void:
	var u:=j.board
	var r:Dictionary=u.book().get("cases",{}).get(key,{})
	b.nav("返回幕府评定","quill","查看其他议案和上次裁决",6,"board")
	if r.is_empty() or not u.valid(r):
		b.note("本案已结或撤下","book",u.book().get("last","请查阅诸家纪事"))
		return
	var n:=u.tally(r)
	var passed:=u.majority(r)
	win.summary="赞成 %d    反对 %d    未表态 %d    "%[n[0],n[1],n[2]]+("倾向采纳" if passed else "维持原状")
	var hints:={"guard":"获准后出任守护三年，领地仍归原主","rent":"本任地头每年交给领主 2 金币，自己留下 1 金币","remove":"通过后撤去执权，任命权交回将军"}
	b.note(u.subject(r),"book",hints[r.kind],w.people[r.from])
	if w.today<r.due:
		if p.id in r.voters and not r.votes.has(p.id):
			for yes in [true,false]:
				b.act("赞成提议" if yes else "反对提议","quill",GameDate.text(r.due)+"截止，表态后不能更改","",u.vote,[p,r.key,r.id,yes])
		else:
			b.note("评定期限","quill",GameDate.text(r.due)+"截止，"+("本人已经表态" if r.votes.has(p.id) else "当事人和非评定众不能表态"))
	elif u.chair(r)==p and w.today<r.end:
		b.act("依评定裁决","quill",("准许提议" if passed else "维持原状")+"，幕府威信可加 3","",u.seal,[p,r.key,r.id,false])
		b.act("推翻合议","banner",("驳回" if passed else "强行准许")+"，花 25 威望，威信减 12，执权权势减 18","受式目约束" if x.get("code",false) else ("须有 25 威望" if p.prestige<25 else ""),u.seal,[p,r.key,r.id,true])
		b.note("裁决期限","book",GameDate.text(r.end)+"前裁定，逾期按合议执行")
	for uid in r.voters:
		var q:Person=w.living.get(uid)
		if u.member(q):
			var stance:="尚未表态" if not r.votes.has(uid) else ("赞成" if r.votes[uid] else "反对")
			b.note(q.name+"    "+stance,"quill",w.house_name(q.house)+("    主持裁决" if u.chair(r)==q else ""),q)
