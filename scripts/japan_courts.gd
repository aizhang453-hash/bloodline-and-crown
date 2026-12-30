extends RefCounted
## 行朝依托实际领主维持。官署与支持按家计，皇位仍只有一个。
const YEAR:=GameDate.YEAR_DAYS
const SIDES:={"city":"京都","hill":"行朝","":"观望"}
const PHASE:={"call":"征求拥立","split":"两朝并立","pact":"传位之约","broken":"朝廷失信","peace":"两朝合一","kept":"践约传位","ended":"行朝散去"}
var w:World


func _init(world:World) -> void:
	w=world


func state() -> Dictionary:
	return w.orient.jp.s.get("courts",{})


func opened() -> bool:
	return state().get("phase","") in ["call","split"]


func divided() -> bool:
	return state().get("phase","")=="split"


func retained(p:Person) -> bool:
	var a:=state()
	if a.is_empty():
		return false
	if opened() and p.id==a.other:
		return true
	return a.phase in ["pact","broken"] and p.house==w.people[a.root].house and (p.id==a.named or p.id==a.other or w.orient.jp.accord.kin(a.root,p))


func rival() -> Person:
	return w.living.get(state().get("other",""))


func bump() -> void:
	var j:=w.orient.jp
	j.s.serial+=1
	state().id=j.s.serial


func notice(text:String,ev:Array) -> void:
	ev.append({"type":"jp_request","person":w.player,"title":"两朝来信","text":text,"tip":"在武家与朝廷的朝廷页查看两朝议事。"})


func opposite(side:String) -> String:
	return "city" if side=="hill" else "hill"


func capable(p:Person) -> bool:
	var j:=w.orient.jp
	return p!=null and (j.able(p) or (p==j.throne() and j.local(p) and not p.adult(w.today) and p.prisoner_of=="" and p.hostage_of==""))


func lord(p:Person) -> bool:
	return w.orient.jp.houses.eligible(p) and w.is_landed(p)


func safe(at:String) -> bool:
	var j:=w.orient.jp
	return at!="" and at!="heian" and j.secure(at) and not j.d.holds.has(at)


func side_of(h:String) -> String:
	return state().get("sides",{}).get(h,{}).get("side","") if opened() else ""


func barred(q:Person) -> bool:
	return (opened() and rival()==q) or (divided() and side_of(q.house)=="hill")


func blocks(at:String) -> bool:
	if not divided() or not w.by_id.has(at):
		return false
	var p:Person=w.living.get(w.by_id[at].lord)
	return p!=null and side_of(p.house)=="hill" and lord(p)


func seats(p:Person) -> Array:
	var out:=[]
	if lord(p):
		for c in w.lands_of(p):
			if safe(c.id):
				out.append(c.id)
	return out


func voice(side:String) -> Person:
	var j:=w.orient.jp
	var a:=state()
	if side=="city":
		return j.throne()
	var q:=rival()
	if q==null or q.id==w.player:
		return q
	var host:=j.houses.head(a.get("patron",""))
	if lord(host) and side_of(host.house)=="hill" and (host.id==w.player or not q.adult(w.today)):
		return host
	return q


func speaker(p:Person) -> String:
	if not opened() or p==null or not capable(p):
		return ""
	if p==w.orient.jp.throne():
		return "city"
	if p==voice("hill"):
		return "hill"
	return ""


func members(side:String) -> Array:
	var j:=w.orient.jp
	var out:=[]
	for h in state().get("sides",{}):
		var p:=j.houses.head(h)
		if side_of(h)==side and lord(p):
			out.append(p)
	return out


func weight(p:Person) -> int:
	var j:=w.orient.jp
	return 5+mini(12,j.houses.clout(p)/2)+mini(12,w.warfare.headcount(p)/45)+(6 if p==j.general() else 0)


func strength(side:String) -> int:
	var j:=w.orient.jp
	var a:=state()
	if not opened() or j.throne()==null or rival()==null:
		return 0
	var n:=0
	if side=="city":
		n=12+int(j.s.right)/2+mini(12,int(j.throne().gold/6))
		if not j.secure("heian"):
			n/=2
	else:
		n=mini(14,int(rival().prestige/12))+mini(10,int(a.fund)/3)+(6 if safe(a.at) else 0)
	for p:Person in members(side):
		n+=weight(p)
	return n


func return_right() -> bool:
	var a:=state()
	return a.get("phase","")=="broken" and w.today<a.until


func gate(p:Person) -> String:
	var j:=w.orient.jp
	var a:=state()
	if j.throne()==null or opened() or a.get("phase","")=="pact":
		return "两朝之事尚未了结"
	if not lord(p) or p.journey.size()>0 or w.east.travelling(p) or seats(p).is_empty():
		return "须由有安定领地的日本家主出面"
	if j.s.edicts.get(p.house,0)>w.today:
		return "本家仍有拥立天皇的誓约"
	if return_right():
		if a.former.get(p.house,{}).get("side","")!="hill":
			return "重举旗号须由原先支持行朝的家族发起"
	else:
		if a.get("until",0)>w.today:
			return "上次争端结束未满三年"
		if j.s.unrest<40 and j.s.right>25:
			return "须有纷争 40 或朝权不高于 25"
	if p.gold<12 or p.prestige<40:
		return "须备 12 金币和 40 威望"
	return ""


func choices() -> Array:
	var j:=w.orient.jp
	var k:=j.throne()
	if k==null:
		return []
	var pool:=j.accord.ordinary(k)
	var out:=[]
	var first:Person=pool[0] if not pool.is_empty() else null
	for q:Person in pool:
		if not q.adult(w.today) or not j.accord.fit(q,k) or j.insei.prior(q):
			continue
		if return_right():
			if not j.accord.kin(state().root,q):
				continue
		elif q==first or j.accord.kin(q.id,k) or j.accord.kin(q.id,first) or (first!=null and j.accord.kin(first.id,q)):
			continue
		if q.id!=w.player and q.opinion_of(k).total>40 and not q.has_trait("ambitious"):
			continue
		out.append(q)
	return out


func raise_flag(p:Person,id:int,uid:String,at:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	if state().get("id",0)!=id:
		return j.result(false,"朝局已变")
	var why:=gate(p)
	if why!="":
		return j.result(false,why)
	var q:Person=w.living.get(uid)
	if q not in choices() or at not in seats(p):
		return j.result(false,"皇族人选或驻地已变")
	var root:String=state().root if return_right() else uid
	p.gold-=12
	p.prestige-=40
	var a:={"phase":"call","root":root,"king":j.throne().id,"other":uid,"patron":p.house,"at":at,"fund":12,"since":w.today,
		"sides":{},"named":"","offer":{},"next":0,"accepted":uid!=w.player,"due":w.today+180,"grants":{},"gifts":{},"letters":{},
		"pay":w.today+YEAR,"review":w.today+45,"weak":0,"until":0,"last":"","envoy":{},"decree":0,"former":{}}
	j.s.courts=a
	a.sides[p.house]={"side":"hill","since":w.today,"until":w.today+YEAR}
	bump()
	if q.court=="":
		q.court="r:"+j.REALM
	j.note(p.name+"在"+w.by_id[at].name+"联络诸家，拟拥立"+q.name,ev)
	if j.local(w.me()) and (w.player==uid or w.me()==j.throne() or (lord(w.me()) and w.player!=p.id)):
		notice(p.name+"拟拥立"+q.name+"，须在半年内取得两家支持",ev)
	return j.result(true,"已发出檄文，等候皇族与诸家答复")


func change_side(p:Person,id:int,side:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var a:=state()
	if a.get("id",-1)!=id or not opened() or not lord(p) or not SIDES.has(side) or rival()==null or (a.phase=="call" and w.today>=a.due):
		return j.result(false,"当事人或朝局已变")
	var old:=side_of(p.house)
	var prev:Dictionary=a.sides.get(p.house,{})
	if side==old or prev.get("until",0)>w.today:
		return j.result(false,"本家已表态，须等一年方可改意")
	if side=="hill" and j.s.edicts.get(p.house,0)>w.today:
		return j.result(false,"本家仍在奉诏期间")
	if old!="":
		if p.prestige<15:
			return j.result(false,"改换立场须有 15 威望")
		p.prestige-=15
		var lost:=j.throne() if old=="city" else rival()
		lost.remember(p.id,"倒向他方",-30,w.today+5*YEAR)
		a.grants.erase(p.house)
		j.change(0,3)
	a.sides[p.house]={"side":side,"since":w.today,"until":w.today+YEAR}
	a.letters.erase(p.house)
	if side!="":
		var leader:=j.throne() if side=="city" else rival()
		leader.remember(p.id,"出面拥立",20,w.today+3*YEAR)
	bump()
	j.note(w.house_name(p.house)+("暂退观望" if side=="" else "支持"+SIDES[side]),ev)
	check_call(ev)
	return j.result(true,"已记下本家立场")


# 发出国书时代表哪一朝，依身份核验。换了扮演者仍可认出原使者。
func author(p:Person,side:String) -> bool:
	if p==null or not capable(p):
		return false
	if side=="city":
		return p==w.orient.jp.throne()
	return p==rival() or (p.house==state().get("patron","") and lord(p) and side_of(p.house)=="hill")


func check_call(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	if a.phase=="call" and a.accepted and w.today<a.due and members("hill").size()>=2 and based():
		a.phase="split"
		a.since=w.today
		a.pay=w.today+YEAR
		j.change(-10,12)
		bump()
		j.note(rival().name+"在"+w.by_id[a.at].name+"设行朝，与京都并立",ev)


func based() -> bool:
	var a:=state()
	if not opened() or not safe(a.at):
		return false
	var p:Person=w.living.get(w.by_id[a.at].lord)
	return lord(p) and side_of(p.house)=="hill"


func finish(phase:String,line:String,ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	var q:=rival()
	if q!=null and a.get("accepted",false):
		q.gold+=a.fund
	a.fund=0
	a.phase=phase
	a.last=line
	a.until=w.today+3*YEAR
	a.offer={}
	a.letters={}
	a.sides={}
	a.named=""
	a.grants={}
	bump()
	j.note(line,ev)


func problem(p:Person,key:String,ref:="") -> String:
	var j:=w.orient.jp
	var a:=state()
	if not opened() or p==null or rival()==null or j.throne()==null:
		return "两朝局势已变"
	var side:=speaker(p)
	var allegiance:=side_of(p.house)
	if key in ["accept","refuse"]:
		return "" if p==rival() and a.phase=="call" and not a.accepted and w.today<a.due else "已答复或已过期"
	if key=="aid":
		if not lord(p) or allegiance=="" or p.gold<6 or a.gifts.get(p.house,0)>w.today:
			return "须先表态并有 6 金币，每家每年一次"
		return ""
	if key=="move":
		var host:Person=w.living.get(w.by_id[ref].lord) if safe(ref) else null
		if side!="hill" or not a.accepted or not lord(host) or side_of(host.house)!="hill" or ref==a.at:
			return "须迁往支持行朝的安定领地"
		if a.fund<3:
			return "迁驻须动用 3 金币"
		return ""
	if key in ["invite","reward"]:
		var m:=j.houses.head(ref)
		if side=="" or not lord(m) or (side=="hill" and not a.accepted):
			return "须由主事人联络地方家主"
		if key=="invite":
			if side_of(ref)!="" or a.letters.has(ref) or a.sides.get(ref,{}).get("until",0)>w.today or w.today<a.envoy.get(side,0):
				return "须选尚未表态的家主，两次派使相隔 60 天"
			if side=="hill" and j.s.edicts.get(ref,0)>w.today:
				return "此家已经奉诏"
		elif not divided() or side_of(ref)!=side or a.grants.has(ref) or w.today<a.sides[ref].since+90:
			return "拥立满九十天后可获一次酬功"
		var cost:=3 if key=="invite" else 6
		if (j.throne().gold if side=="city" else a.fund)<cost:
			return "银钱不足"
		return ""
	if key=="withdraw":
		return "" if side=="hill" and a.accepted else "须由行朝主事人出面"
	if key=="decree":
		if side!="city" or not divided() or a.decree!=0 or w.today<a.since+180:
			return "须两朝并立满半年，每局争端只可下一次诏"
		if p.prestige<40 or p.gold<12 or strength("city")<strength("hill")+15:
			return "须有 40 威望、12 金币，京都领先至少 15"
		return ""
	return "无此议案"


func act(p:Person,id:int,key:String,ref:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var a:=state()
	if a.get("id",-1)!=id:
		return j.result(false,"朝局已有变化")
	var why:=problem(p,key,ref)
	if why!="":
		return j.result(false,why)
	var side:=speaker(p)
	var msg:=""
	match key:
		"accept":
			a.accepted=true
			msg=p.name+"应允诸家之请"
		"refuse","withdraw":
			finish("ended",p.name+("谢绝拥立" if key=="refuse" else "解散行朝，诸家各归其地"),ev)
			j.change(4,-8)
			return j.result(true,"争端告一段落")
		"aid":
			p.gold-=6
			if side_of(p.house)=="city":
				j.throne().gold+=6
			else:
				a.fund+=6
			a.gifts[p.house]=w.today+YEAR
			j.kin.change(p.house,2)
			msg=p.name+"出资 6 金币接济"+SIDES[side_of(p.house)]
		"move":
			a.fund-=3
			a.at=ref
			if members("hill").size()>=2:
				a.weak=0
			msg="行朝迁往"+w.by_id[ref].name
		"invite","reward":
			var m:=j.houses.head(ref)
			var cost:=3 if key=="invite" else 6
			if side=="city":
				j.throne().gold-=cost
			else:
				a.fund-=cost
			if key=="invite":
				a.letters[ref]={"side":side,"to":m.id,"due":w.today+90,"day":w.today}
				a.envoy[side]=w.today+60
				msg=SIDES[side]+"遣使争取"+m.name+"支持"
				if m.id==w.player:
					notice(msg+"，你可自行表态或继续观望",ev)
			else:
				a.grants[ref]=side
				m.gold+=6
				m.prestige+=15
				j.kin.change(ref,4)
				var u:=j.throne() if side=="city" else rival()
				m.remember(u.id,"拥立受赏",25,w.today+3*YEAR)
				msg=SIDES[side]+"发给"+m.name+"感状和 6 金币"
		"decree":
			p.gold-=12
			p.prestige-=40
			a.decree=w.today+180
			msg="京都下诏招抚，半年后若仍领先 15，行朝将散"
			if w.me()!=null and side_of(w.me().house)=="hill":
				notice(msg,ev)
	bump()
	j.note(msg,ev)
	check_call(ev)
	return j.result(true,msg)


func disposition(p:Person,side:String) -> int:
	var j:=w.orient.jp
	var u:=j.throne() if side=="city" else rival()
	var n:=int(p.opinion_of(u).total)/3
	if side=="city":
		n+=int(j.s.right)/5+(10 if p==j.premier() else 0)
	else:
		n+=int(j.s.unrest)/6+(6 if p.has_trait("ambitious") else 0)
	for h in j.houses.allies(p.house):
		if side_of(h)==side:
			n+=8
	if j.general()!=null and side_of(j.general().house)==side:
		n+=4
	return n


func persuade(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	for h in a.letters.keys():
		var letter:Dictionary=a.letters[h]
		var p:=j.houses.head(h)
		if not lord(p) or p.id!=letter.to or w.today>=letter.due:
			a.letters.erase(h)
		elif w.today>=letter.day+30 and p.id!=w.player:
			a.letters.erase(h)
			if disposition(p,letter.side)+12>=disposition(p,opposite(letter.side)):
				change_side(p,a.id,letter.side,ev)
			else:
				j.note(p.name+"谢绝了"+SIDES[letter.side]+"的使者",ev,h)
	if w.today<a.review:
		return
	a.review=w.today+90
	# 每季至多一家自行表态。盟友各有立场，玩家不会被盟主代为表态。
	var best:Person
	var side:=""
	var high:=7
	for h in j.s.houses:
		var p:=j.houses.head(h)
		if not lord(p) or p.id==w.player or a.letters.has(h) or a.sides.get(h,{}).get("until",0)>w.today:
			continue
		var margin:=disposition(p,"hill")-disposition(p,"city")
		var to:="hill" if margin>0 else "city"
		if to==side_of(h) or (to=="hill" and j.s.edicts.get(h,0)>w.today):
			continue
		var score:=absi(margin)-(22 if side_of(h)!="" else 0)
		if score>high:
			best=p
			side=to
			high=score
	if best!=null:
		change_side(best,a.id,side,ev)
	for which in ["hill","city"]:
		var agent:=voice(which)
		if agent==null or agent.id==w.player:
			continue
		if members(which).size()<2 and a.envoy.get(which,0)<=w.today:
			for h in j.s.houses:
				if problem(agent,"invite",h)=="":
					act(agent,a.id,"invite",h,ev)
					break
		elif (a.fund if which=="hill" else j.throne().gold)>=20:
			for m:Person in members(which):
				if problem(agent,"reward",m.house)=="":
					act(agent,a.id,"reward",m.house,ev)
					break
	if a.fund<6:
		for p:Person in members("hill"):
			if p.id!=w.player and p.gold>=14 and problem(p,"aid")=="":
				act(p,a.id,"aid","",ev)
				break


func maintain(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	if not based():
		var lead:=voice("hill")
		if lead!=null and lead.id!=w.player and a.fund>=3:
			for p:Person in members("hill"):
				var sites:=seats(p)
				if not sites.is_empty() and act(lead,a.id,"move",sites[0],ev).ok:
					break
	var need:=not based() or members("hill").size()<2
	if need and a.weak==0:
		a.weak=w.today+180
		j.note("行朝失去驻地或拥立不足两家，半年内须设法挽回",ev)
	elif need and w.today>=a.weak:
		finish("ended","行朝失去立足之地，诸家离散",ev)
		return
	elif not need:
		a.weak=0
	var k:=j.throne()
	if k.id!=w.player and k.has_trait("ambitious") and a.decree==0 and a.offer.is_empty() and w.today>=a.since+YEAR and problem(k,"decree")=="":
		act(k,a.id,"decree","",ev)
	if a.decree>0 and w.today>=a.decree:
		if strength("city")>=strength("hill")+15:
			j.change(6,-8)
			finish("ended","京都招抚得势，行朝散去",ev)
			return
		a.decree=-1
		j.change(-8,6)
		j.note("行朝争得声援，京都招抚无功而返",ev)
	if w.today>=a.pay:
		if a.fund<4:
			finish("ended","行朝发不出俸禄，随臣散去",ev)
			return
		a.fund-=4
		a.pay=w.today+YEAR
		j.change(-1,3)
		j.note("行朝拨付 4 金币，库中尚有 %d 金币"%a.fund,ev)


func refresh_line(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	if not opened() or j.throne()==null:
		return
	var k:=j.throne()
	var q:=rival()
	if q!=null and j.accord.fit(q,k) and q in j.accord.ordinary(k):
		return
	var choices:=j.accord.line(k,a.root)
	if choices.is_empty() or a.phase=="call":
		finish("ended","行朝无合适的皇族可再拥立",ev)
		return
	var m:Person=choices[0]
	a.other=m.id
	a.offer={}
	if m.court=="":
		m.court="r:"+j.REALM
	bump()
	j.note("行朝改奉"+m.name+"，原有和议须重谈",ev)


func succession(p:Person,ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	if a.get("phase","") not in ["call","split","pact","broken"]:
		return
	var k:=j.throne()
	if k==null:
		finish("ended","京都失守，两朝旧议终止",ev)
		return
	if k.id!=a.king:
		j.accord.transfer(k,ev)
	if opened() and p.id==a.other:
		refresh_line(ev)
		if p.id==w.player and not ev.any(func(e):return e.get("dead","")==p.id and e.type in ["succession","office_heir","vassal_succession","camp_heir"]):
			if opened():
				ev.append({"type":"office_heir","dead":p.id,"person":a.other,"icon":"crown","title":"行朝传位","text":rival().name+"接过行朝。"})
			elif k.house==p.house:
				ev.append({"type":"office_heir","dead":p.id,"person":k.id,"icon":"crown","title":"回归京都","text":"行朝无嗣，改随本家天皇"+k.name+"。"})
			else:
				ev.append({"type":"jp_end","dead":p.id,"text":"行朝无嗣，京都也没有本家天皇可以接手。"})


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=state()
	if a.get("phase","") not in ["call","split","pact","broken"]:
		return
	var k:=j.throne()
	if k==null:
		finish("ended","京都失守，两朝旧议终止",ev)
		return
	if a.king!=k.id:
		j.accord.transfer(k,ev)
	if a.phase=="broken" and w.today>=a.until:
		finish("ended","旧约已过十年，诸家散去",ev)
	elif a.phase=="pact":
		j.accord.monthly(ev)
	elif opened():
		refresh_line(ev)
		if not opened():
			return
		if a.phase=="call" and w.today>=a.due:
			finish("ended","半年内未能成议，檄文作废",ev)
			return
		persuade(ev)
		if divided():
			maintain(ev)
			if divided():
				j.accord.monthly(ev)


func year(ev:Array) -> void:
	var j:=w.orient.jp
	if opened() or state().get("phase","")=="pact" or (not return_right() and (j.s.unrest<55 or j.s.right>50)):
		return
	var pool:=choices()
	if pool.is_empty():
		return
	for h in j.s.houses:
		var p:=j.houses.head(h)
		if not lord(p) or p.id==w.player or gate(p)!="" or (not return_right() and not p.has_trait("ambitious") and p.opinion_of(j.throne()).total>=0):
			continue
		raise_flag(p,state().get("id",0),pool[0].id,seats(p)[0],ev)
		break
