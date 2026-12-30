extends RefCounted
## 合议以本届将军、执权和实际在盟的家主为限。评定不交割任何头衔。
const YEAR:=GameDate.YEAR_DAYS
const TYPES:={"guard":"请领守护","rent":"追索年贡","remove":"罢免执权"}
const GRIP:=60
var w:World


func _init(world:World) -> void:
	w=world


func book() -> Dictionary:
	return w.orient.jp.s.get("bakufu",{}).get("board",{})


func chief() -> Person:
	return w.living.get(book().get("chief",""))


func member(p:Person) -> bool:
	var j:=w.orient.jp
	var b:Dictionary=j.s.get("bakufu",{})
	var g:=j.general()
	return g!=null and j.houses.eligible(p) and w.is_landed(p) and p.house in b.council and p.house in j.houses.allies(g.house) and j.s.edicts.get(p.house,0)<=w.today


func members() -> Array:
	var j:=w.orient.jp
	var out:=[]
	for h in j.s.bakufu.get("council",[]):
		var p:=j.houses.head(h)
		if member(p):
			out.append(p)
	return out


func delegated() -> bool:
	return book().get("grip",0)>=GRIP and member(chief()) and members().size()>=3


func appoints() -> Person:
	return chief() if delegated() else w.orient.jp.general()


func disband(why:String,ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	if b.is_empty():
		return
	b.erase("offer")
	if not book().is_empty():
		b.erase("board")
		b.again=w.today+90
		j.note(why+"，未决案件撤下，地方幕职照旧",ev)


func notice(p:Person,text:String,ev:Array) -> void:
	if p!=null and p.id==w.player:
		ev.append({"type":"jp_request","person":p.id,"title":"幕府来信","text":text,"tip":"打开武家与朝廷，在幕政中查看评定。"})


func seat_problem(g:Person,q:Person) -> String:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	if g==null or g!=j.general() or not member(g) or not book().is_empty() or not j.secure(b.at):
		return "须由将军在本阵主持，执权之位须空缺"
	if b.get("again",0)>w.today or b.has("offer"):
		return "须等前议结束或冷却期满"
	if not member(q) or q==g or members().size()<3:
		return "须有三家在盟，由另一家出任执权"
	if g.prestige<15:
		return "须有 15 威望"
	if q.id!=w.player and q.opinion_of(g).total< -25:
		return "这位家主不愿为将军效力"
	return ""


func appoint(g:Person,uid:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	var why:=seat_problem(g,q)
	if why!="":
		return j.result(false,why)
	if uid==w.player:
		j.s.serial+=1
		j.s.bakufu.offer={"id":j.s.serial,"who":uid,"g":g.id,"end":w.today+90}
		notice(q,g.name+"请你出任执权，三个月内可在幕政答复",ev)
		return j.result(true,"已送出任命，等待本人答复")
	return install(g,q,ev)


func reply(q:Person,id:int,yes:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var r:Dictionary=b.get("offer",{})
	if r.get("id",-1)!=id or q==null or q.id!=r.who or r.g!=b.who or w.today>=r.end:
		return j.result(false,"任命已过期")
	b.erase("offer")
	if not yes:
		b.again=w.today+180
		j.note(q.name+"拒绝出任执权",ev)
		return j.result(true,"已辞谢")
	var why:=seat_problem(j.general(),q)
	if why!="":
		return j.result(false,why)
	return install(j.general(),q,ev)


func install(g:Person,q:Person,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	j.s.serial+=1
	j.s.bakufu.board={"id":j.s.serial,"chief":q.id,"since":w.today,"grip":35,"cases":{},"next":{},"last":"诸家开始合议","review":w.today+180}
	g.prestige-=15
	q.remember(g.id,"受命执权",22,w.today+4*YEAR)
	j.note(g.name+"请"+q.name+"出任执权，召集诸家评定",ev)
	return j.result(true,"执权主持评定，幕职仍须将军任命")


func policy(p:Person,id:int,key:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var a:=book()
	if a.get("id",-1)!=id or not member(p) or not member(chief()):
		return j.result(false,"幕府人选已变")
	if key=="resign" and p==chief():
		disband(p.name+"辞去执权",ev)
		return j.result(true,"幕政交还将军")
	if p!=j.general():
		return j.result(false,"须由将军下令")
	match key:
		"fire":
			if delegated() or p.prestige<20:
				return j.result(false,"须有 20 威望，执权掌职后须经评定")
			p.prestige-=20
			b.order=maxi(0,b.order-8)
			chief().remember(p.id,"被免执权",-40,w.today+4*YEAR)
			disband(p.name+"罢免执权",ev)
			return j.result(true,"已罢免，幕府威信减 8")
		"code":
			if b.get("code",false) or p.gold<8:
				return j.result(false,"已有式目，或不足 8 金币")
			p.gold-=8
			b.code=true
			b.order=mini(100,b.order+8)
			j.note(p.name+"颁行式目，评定结果不得由一人推翻",ev)
			return j.result(true,"式目施行，幕府威信加 8")
		"delegate":
			if a.grip>=GRIP or a.get("trusted",false):
				return j.result(false,"已经委任过了")
			a.trusted=true
			a.grip=GRIP
			b.order=mini(100,b.order+6)
			j.note(p.name+"委任执权掌理守护和地头的人选",ev)
			return j.result(true,"执权获得任官权，罢免须经合议")
	return j.result(false,"所议事项已有变化")


func steward(at:String) -> Dictionary:
	return w.orient.jp.s.bakufu.get("posts",{}).get("steward:"+at,{})


func issue(p:Person,kind:String,at:String) -> String:
	var j:=w.orient.jp
	var a:=book()
	if not member(p) or not member(chief()) or members().size()<3 or not TYPES.has(kind):
		return "须有三家在盟并已有执权"
	var key:=kind+":"+at
	if a.cases.has(key) or a.next.get(key,0)>w.today:
		return "本案在审，或尚未满一年"
	if kind=="remove":
		if at!="" or p==chief() or p.prestige<15:
			return "须由执权以外的家主花 15 威望提议"
		return ""
	if not j.secure(at) or j.d.holds.has(at):
		return "须先平定当地争端"
	var lord:Person=w.living.get(w.by_id[at].lord)
	if not member(lord):
		return "地方领主已离盟"
	if kind=="guard":
		if p==j.general() or p.prestige<15 or not j.rule.post_open(p,at,"guard"):
			return "须有守护空缺、15 威望，申请人不能已有守护职"
	else:
		var t:=steward(at)
		if t.is_empty() or t.id==p.id or p!=lord or not member(w.living.get(t.id)) or t.get("contract","")!="" or t.due<=w.today+150:
			return "须由当地领主控告外来的地头，任期须足够审理"
	return ""


func open_case(p:Person,id:int,kind:String,at:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var a:=book()
	if a.get("id",-1)!=id:
		return j.result(false,"执权已经更换")
	var why:=issue(p,kind,at)
	if why!="":
		return j.result(false,why)
	var other:String=chief().id if kind=="remove" else (steward(at).id if kind=="rent" else "")
	var voters:=[]
	for voter:Person in members():
		if voter.id not in [p.id,other]:
			voters.append(voter.id)
	if voters.is_empty():
		return j.result(false,"没有可回避双方的评定众")
	if kind in ["guard","remove"]:
		p.prestige-=15
	j.s.serial+=1
	var key:=kind+":"+at
	var r:={"key":key,"id":j.s.serial,"kind":kind,"at":at,"from":p.id,"versus":other,"owner":w.by_id[at].lord if at!="" else "",
		"voters":voters,"votes":{},"start":w.today,"due":w.today+90,"end":w.today+150}
	if kind=="rent":
		r.term=steward(at).due
	a.cases[key]=r
	var line:=p.name+"提请评定"+subject(r)
	j.note(line,ev)
	if w.player in voters:
		notice(w.me(),line+"，请在九十天内表态",ev)
	return j.result(true,"已列入评定，当事人回避")


func subject(r:Dictionary) -> String:
	if r.kind=="remove":
		return "罢免"+w.people[r.versus].name+"的执权之职"
	var place:String=w.by_id[r.at].name
	if r.kind=="rent":
		return place+"地头"+w.people[r.versus].name+"的年贡"
	return w.people[r.from].name+"请领"+place+"守护"


func valid(r:Dictionary) -> bool:
	var j:=w.orient.jp
	var q:Person=w.living.get(r.from)
	if not member(q) or not member(chief()) or members().size()<3:
		return false
	if r.kind=="remove":
		return chief().id==r.versus
	if not j.secure(r.at) or j.d.holds.has(r.at) or w.by_id[r.at].lord!=r.owner or not member(w.living.get(r.owner)):
		return false
	if r.kind=="guard":
		return j.rule.post_open(q,r.at,"guard")
	var t:=steward(r.at)
	return t.get("id","")==r.versus and t.due==r.term and t.due>w.today and member(w.living.get(r.versus)) and t.get("contract","")==""


func chair(r:Dictionary) -> Person:
	if r.kind=="remove":
		return null
	var g:=w.orient.jp.general()
	for q:Person in [chief(),g]:
		if member(q) and q.id in r.voters:
			return q
	return null


func tally(r:Dictionary) -> Array:
	var count:=[0,0,0]
	for uid in r.voters:
		if member(w.living.get(uid)):
			count[0 if r.votes.get(uid,false) else (1 if r.votes.has(uid) else 2)]+=1
	return count


func majority(r:Dictionary) -> bool:
	var n:=tally(r)
	return n[0]>n[1]


func preference(q:Person,r:Dictionary) -> int:
	var j:=w.orient.jp
	var applicant:Person=w.people[r.from]
	var score:=int(q.opinion_of(applicant).total)/3
	if r.versus!="":
		score-=int(q.opinion_of(w.people[r.versus]).total)/3
	match r.kind:
		"rent":
			score+=clampi((65-int(w.by_id[r.at].mood))/5,-8,8)
			if j.s.bakufu.get("code",false):
				score+=4
		"guard":
			score+=int(j.houses.record(applicant).arms)*3+applicant.skill("martial",w.today)/2-6
			if q.id==r.owner:
				score-=12
		"remove":
			score+=(50-int(j.s.bakufu.order))/2+(8 if q==j.general() and delegated() else -6)
	if w.partner_of(q)!=null and w.partner_of(q).house==applicant.house:
		score+=12
	return score


func vote(q:Person,key:String,id:int,yes:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var r:Dictionary=book().get("cases",{}).get(key,{})
	if r.get("id",-1)!=id or not member(q) or not valid(r) or q.id not in r.voters or r.votes.has(q.id) or w.today>=r.due:
		return j.result(false,"须在期限内由未表态的评定众裁议")
	r.votes[q.id]=yes
	if q.id==w.player:
		j.note(q.name+("赞成" if yes else "反对")+subject(r),ev,q.house)
	return j.result(true,"已记下意见")


func seal(q:Person,key:String,id:int,reverse:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var r:Dictionary=book().get("cases",{}).get(key,{})
	if r.get("id",-1)!=id or q==null or not valid(r) or q!=chair(r) or w.today<r.due or w.today>=r.end:
		return j.result(false,"须由主持人在评定后两个月内裁决")
	if reverse and (j.s.bakufu.get("code",false) or q.prestige<25):
		return j.result(false,"推翻合议须有 25 威望，颁行式目后不可推翻")
	finish(r,reverse,ev)
	return j.result(true,"裁决已公布")


func finish(r:Dictionary,reverse:bool,ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var a:=book()
	var judge:=chair(r)
	var passed:=majority(r)!=reverse
	var n:=tally(r)
	a.cases.erase(r.key)
	a.next[r.key]=w.today+YEAR
	var q:Person=w.living[r.from]
	var msg:=subject(r)+"，赞成 %d，反对 %d，"%[n[0],n[1]]
	if reverse:
		judge.prestige-=25
		b.order=maxi(0,b.order-12)
		a.grip=maxi(0,a.grip-18)
		j.change(0,8)
		msg+=judge.name+"力排众议，"
		for id in r.votes:
			if member(w.living.get(id)) and r.votes[id]!=passed:
				w.people[id].remember(judge.id,"强改评定",-30,w.today+4*YEAR)
	elif n[0]+n[1]>0:
		b.order=mini(100,b.order+3)
		if judge==chief():
			a.grip=mini(100,a.grip+14)
	if not passed:
		msg+="不予采纳"
		if judge!=null:
			q.remember(judge.id,"诉请落空",-12,w.today+YEAR)
	elif r.kind=="rent":
		var t:=steward(r.at)
		t.contract=q.id
		w.living[t.id].remember(q.id,"年贡相争",-20,w.today+3*YEAR)
		msg+="本任改行地头请，领主年收 2 金币"
	elif r.kind=="guard":
		j.rule.give_post(chief(),q,r.at,"guard",ev)
		msg+="准任三年"
	else:
		chief().remember(q.id,"被逐出评定",-45,w.today+5*YEAR)
		b.order=maxi(0,b.order-10)
		a.cases.clear()
		disband(msg+"执权去职",ev)
		return
	a.last=msg
	j.note(msg,ev)


func clean(ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var a:=book()
	if b.has("offer"):
		var r:Dictionary=b.offer
		if r.end<=w.today or not member(w.living.get(r.who)) or r.g!=b.who:
			b.erase("offer")
			b.again=w.today+180
	if a.is_empty():
		return
	if not member(chief()):
		disband("执权离任",ev)
		return
	for r in a.cases.values():
		if not valid(r):
			a.cases.erase(r.key)
			j.note(subject(r)+"因当事人或地方情形改变而撤下",ev)
			continue
		if w.today>=r.due:
			var judge:=chair(r)
			if judge!=null and judge.id==w.player and w.today<r.end:
				if not r.has("notified"):
					r.notified=true
					notice(judge,subject(r)+"已有结果，可在两个月内裁定",ev)
				continue
			var reverse:bool=judge!=null and judge.id!=w.player and not b.get("code",false) and judge.prestige>=35 and b.order>40 and abs(preference(judge,r))>=22 and (preference(judge,r)>0)!=majority(r)
			finish(r,reverse,ev)
			if book().is_empty():
				return
		elif w.today>=r.start+20:
			for uid in r.voters:
				var q:Person=w.living.get(uid)
				if uid!=w.player and member(q) and not r.votes.has(uid):
					vote(q,r.key,r.id,preference(q,r)>=0,ev)


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var g:=j.general()
	if g==null or b.is_empty():
		return
	clean(ev)
	var a:=book()
	if a.is_empty():
		if g.id==w.player or b.has("offer") or w.today<b.get("again",b.start+180) or b.council.size()<3:
			return
		var best:Person
		var high:=-100
		for q:Person in members():
			if seat_problem(g,q)!="":
				continue
			var score:=j.houses.clout(q)+q.skill("stewardship",w.today)+int(g.opinion_of(q).total)/3
			if score>high:
				best=q
				high=score
		if best!=null:
			appoint(g,best.id,ev)
		return
	if w.today<a.review or not a.cases.is_empty():
		return
	a.review=w.today+180
	for t in b.posts.values():
		if t.role!="steward":
			continue
		var lord:Person=w.living.get(w.by_id[t.at].lord)
		if lord!=null and lord.id!=w.player and issue(lord,"rent",t.at)=="" and (lord.gold<25 or w.by_id[t.at].mood<60 or lord.opinion_of(w.people[t.id]).total<5):
			open_case(lord,a.id,"rent",t.at,ev)
			return
	for q:Person in members():
		if q.id==w.player:
			continue
		if issue(q,"remove","")=="" and (q.opinion_of(chief()).total< -30 or (delegated() and q==g and b.order<35)):
			open_case(q,a.id,"remove","",ev)
			return
		for c in w.lands_of(q):
			if c.id=="iyo" and j.history_today("jp_iyo"):
				continue
			if issue(q,"guard",c.id)=="" and q.prestige>=25 and (c.control<75 or q.has_trait("ambitious")):
				open_case(q,a.id,"guard",c.id,ev)
				return
