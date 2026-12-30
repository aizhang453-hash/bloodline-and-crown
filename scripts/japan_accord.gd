extends RefCounted
## 皇统以起初受拥立者及其法定后嗣为限。空口许诺不改顺位。
const YEAR:=GameDate.YEAR_DAYS
const TERMS:={"turn":"约定下次传位","pension":"给付归京费"}
var w:World


func _init(world:World) -> void:
	w=world


func ordinary(k:Person) -> Array:
	var j:=w.orient.jp
	if k==null or k.realm!=j.REALM:
		return []
	return Succession.ordinary(w,k,Succession.realm_law(w,j.REALM),w.today,w.gender_law(j.REALM))


func kin(root:String,q:Person) -> bool:
	if q==null or root=="" or not w.people.has(root):
		return false
	var family:Person=w.people[root]
	if q.house!=family.house:
		return false
	var todo:=[family]
	var seen:={}
	while not todo.is_empty():
		var m:Person=todo.pop_back()
		if seen.has(m.id):
			continue
		if m==q:
			return true
		seen[m.id]=true
		for child:Person in w.legal_children(m):
			if child.house==family.house:
				todo.append(child)
	return false


func fit(q:Person,k:Person) -> bool:
	if q==null or k==null or q==k or not q.alive or q.house!=k.house or q.realm!="" or not q.can_inherit():
		return false
	if q.prisoner_of!="" or q.hostage_of!="" or not q.journey.is_empty() or w.east.travelling(q):
		return false
	if w.is_landed(q) or w.service.post(q)!="" or not w.service.camp(q).is_empty():
		return false
	return (q.court in ["","r:heian_court"] or w.orient.jp.local(q)) and w.orient.jp.insei.elder()!=q


func line(k:Person,root:String) -> Array:
	return ordinary(k).filter(func(q:Person):return fit(q,k) and kin(root,q))


# 调用方先按原性别法、继承法与过继关系筛选。只重排当朝皇位，不改别家的分法。
func arrange(k:Person,arr:Array) -> void:
	var a:=w.orient.jp.dual.state()
	if a.get("phase","")!="pact" or a.king!=k.id or a.named=="":
		return
	var q:Person=w.living.get(a.named)
	if q!=null and q in arr and fit(q,k) and kin(a.root,q):
		arr.erase(q)
		arr.push_front(q)


func proposal_problem(p:Person,term:String) -> String:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	if not d.divided() or not TERMS.has(term) or d.speaker(p)=="" or not j.secure("heian") or not d.based():
		return "须由两方主事人在驻地安定时出面"
	if not a.offer.is_empty() or a.next>w.today:
		return "已有使者在途，或须等到下次会谈"
	if term=="pension" and j.throne().gold<16:
		return "京都须备足 16 金币归京费"
	return ""


func propose(p:Person,id:int,term:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	if a.get("id",-1)!=id:
		return j.result(false,"两朝形势已变")
	var why:=proposal_problem(p,term)
	if why!="":
		return j.result(false,why)
	var side:=d.speaker(p)
	a.offer={"term":term,"side":side,"from":p.id,"start":w.today,"due":w.today+120,"king":a.king,"other":a.other}
	d.bump()
	j.note(p.name+"遣使求和，提议"+TERMS[term],ev)
	if w.me()!=null and d.speaker(w.me())==d.opposite(side):
		d.notice("使者提议"+TERMS[term]+"，四个月内可答复",ev)
	return j.result(true,"使者已带上和议条款")


func settle(p:Person,id:int,yes:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	var t:Dictionary=a.get("offer",{})
	if a.get("id",-1)!=id or not d.divided() or t.is_empty() or d.speaker(p)!=d.opposite(t.side) or w.today>=t.due:
		return j.result(false,"议和期限或答复人已变")
	if not yes:
		a.offer={}
		a.next=w.today+90
		d.bump()
		j.note(p.name+"拒绝和议，双方各守驻地",ev)
		return j.result(true,"三个月后可再谈")
	var k:=j.throne()
	var q:=d.rival()
	if k==null or q==null or k.id!=t.king or q.id!=t.other or not j.secure("heian") or not d.based() or not d.author(w.living.get(t.from),t.side):
		return j.result(false,"签约人或驻地已有变化")
	if t.term=="pension" and k.gold<16:
		return j.result(false,"京都已付不起归京费")
	if t.term=="turn" and line(k,a.root).is_empty():
		return j.result(false,"对方已无合资格皇嗣")
	var term:String=t.term
	if term=="pension":
		k.gold-=16
		q.gold+=16
	a.signed=w.today
	a.named=""
	a.trust=d.strength("hill")-d.strength("city")
	a.former=a.sides.duplicate(true)
	j.change(5,-25)
	d.finish("pact" if term=="turn" else "peace","两朝合一，"+q.name+"交还神器，"+("京都许诺下次传位，尚未立嗣" if term=="turn" else "领归京费 16 金币"),ev)
	if term=="turn" and k.id==w.player and p!=k:
		d.notice("已约定传位，须另行选定皇嗣。未立嗣前沿用原顺位",ev)
	return j.result(true,"已立约，须再定皇嗣" if term=="turn" else "和议已成，继承顺位不变")


func name_heir(p:Person,id:int,uid:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	if a.get("id",-1)!=id or a.get("phase","")!="pact" or p==null or p!=j.throne() or p.id!=a.king or not d.capable(p) or not j.secure("heian"):
		return j.result(false,"须由立约一朝在京都裁定")
	if uid=="":
		breach(p,"朝廷明令废约",ev)
		return j.result(true,"废约后，旧部可再次拥立")
	var q:Person=w.living.get(uid)
	if q==null or q not in line(p,a.root) or uid==a.named:
		return j.result(false,"须另选合资格的议和一支皇嗣")
	a.named=uid
	d.bump()
	j.note(p.name+"依约立"+q.name+"为皇嗣，待交接时再核资格",ev)
	return j.result(true,"已立"+q.name+"为皇嗣")


func breach(k:Person,why:String,ev:Array) -> void:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	a.named=""
	a.phase="broken"
	a.until=w.today+10*YEAR
	a.king=k.id
	k.prestige-=50
	j.change(-16,24)
	for h in a.former:
		var m:=j.houses.head(h)
		if m!=null and a.former[h].side=="hill":
			m.remember(k.id,"失信于行朝",-40,w.today+8*YEAR)
	a.last=why+"，旧部十年内可再拥立"
	d.bump()
	j.note(a.last,ev)
	if w.me()!=null and j.local(w.me()) and (w.me()==k or a.former.get(w.me().house,{}).get("side","")=="hill"):
		d.notice(a.last,ev)


func transfer(k:Person,ev:Array) -> void:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	if a.is_empty() or a.king==k.id:
		return
	a.king=k.id
	a.offer={}
	if kin(a.root,k):
		d.finish("kept" if a.phase=="pact" else "peace",k.name+"即位，两支归一"+("，传位之约兑现" if a.phase=="pact" else ""),ev)
		j.change(8,-12)
	elif a.phase=="pact":
		if line(k,a.root).is_empty():
			d.finish("ended","已无合资格的另一支皇嗣，传位之约终止",ev)
		else:
			breach(k,"新君即位，传位之约落空",ev)
	elif d.opened():
		a.next=w.today+60
		d.bump()
		j.note("京都换君，行朝另议去留，旧议撤回",ev)


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	var k:=j.throne()
	if a.phase=="pact":
		var choices:=line(k,a.root)
		if choices.is_empty():
			d.finish("ended","已无合资格的另一支皇嗣，传位之约终止",ev)
			return
		if a.named!="" and w.living.get(a.named) not in choices:
			a.named=""
			d.bump()
			j.note("原定皇嗣已失去资格，须重新议立",ev)
			if k.id==w.player:
				d.notice("请重新选择合资格皇嗣",ev)
		if a.named=="" and k.id!=w.player and w.today>=a.signed+90 and d.capable(k):
			var preferred:Person=choices[0]
			var resist:bool=k.has_trait("ambitious") and a.trust<0 and j.s.right>55 and k.opinion_of(preferred).total<20
			name_heir(k,a.id,"" if resist else preferred.id,ev)
		return
	if not d.divided():
		return
	if not a.offer.is_empty():
		var t:Dictionary=a.offer
		if w.today>=t.due or not d.author(w.living.get(t.from),t.side):
			a.offer={}
			a.next=w.today+90
			d.bump()
			j.note("使者未能缔约，三个月后再议",ev)
		elif w.today>=t.start+45:
			var side:=d.opposite(t.side)
			var agent:=d.voice(side)
			if agent!=null and agent.id!=w.player:
				var ahead:=d.strength(side)-d.strength(t.side)
				var limit:=10 if t.term=="turn" else (0 if side=="city" else -6)
				var accept:bool=ahead<=limit or j.s.unrest>=75 or (side=="hill" and a.fund<4)
				settle(agent,a.id,accept,ev)
		return
	if w.today<a.next or w.today<a.since+YEAR or j.history_today("rh_1392_heian"):
		return
	var who:="hill" if d.strength("hill")<d.strength("city") else "city"
	var u:=d.voice(who)
	if u!=null and u.id!=w.player:
		var term:="pension" if who=="city" and k.gold>=26 else "turn"
		propose(u,a.id,term,ev)
