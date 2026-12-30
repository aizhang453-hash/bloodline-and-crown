extends RefCounted
## 年表只决定何时有人提议，办事仍走日本原有的拥立、让位、奏请和评定流程。


static func option(key:String,label:String,tip:String,gold:=0) -> Dictionary:
	return {"key":key,"label":label,"tip":tip,"gold":gold}


static func matter(p:Person,title:String,scene:String,options:Array,ai:String) -> Dictionary:
	return {"active":true,"japan":true,"jp_actor":p.id,"who":p.id,"title":title,
		"scene":scene,"options":options,"ai":ai,"direct":true}


static func initiative(w:World,item:Dictionary) -> Dictionary:
	var j:=w.orient.jp
	if j.throne()==null or not j.province(item.places[0]):
		return {}
	var e:Dictionary={}
	match item.id:
		"rh_1449_heian":
			var g:=j.general()
			if g!=null and g.age(w.today)<=25:
				for q: Person in j.board.members():
					if j.board.seat_problem(g,q)!="":
						continue
					e=matter(g,"新将军的近臣",item.scene,[
						option("wait","暂由将军亲断","保留现有安排。"),
						option("appoint","请"+q.name+"出任执权","花 15 威望，由执权与评定众议事，受命者可辞谢。")],"appoint")
					e.target=q.id
					e.command=g.id
					break
				if e.is_empty():
					return skip("幕府已有执权、盟家不足或无人能领受任命")
		"jp_yoshino":
			if not j.dual.divided():
				e=yoshino(w)
		"rh_1392_heian":
			e=negotiation(w)
		"rh_1086_heian":
			e=retirement(w)
		"rh_1192_sagami","rh_1338_heian":
			if j.s.bakufu.is_empty():
				e=petition(w,item.id=="rh_1192_sagami")
		"jp_iyo":
			e=guard(w)
		"rh_1333_sagami":
			e=restoration(w)
	if e.get("active",false):
		e.emperor=j.throne().id
		e.result="朝权 %d，诸家纷争 %d"%[j.s.right,j.s.unrest]
	return e


static func skip(why:String) -> Dictionary:
	return {"active":false,"result":why}


# 先找有意愿、能安置皇族的家主。大和优先，不替已经奉诏的家族破誓。
static func yoshino(w:World) -> Dictionary:
	var j:=w.orient.jp
	var d:=j.dual
	var a:=d.state()
	if d.opened():
		if not a.accepted or w.today>=a.due:
			return skip("檄文已发，仍须等待皇族答复或另议")
		var leader:=d.voice("hill")
		var ally:=envoy_target(w,leader)
		if ally==null:
			return skip("已有拥立之议，暂时无法再派使者")
		var note:=matter(leader,"向诸家求援","檄文已传到山下。"+ally.name+"还没表态，来使愿替行朝带一封亲笔信。",[
			option("wait","等候诸家回信","沿用原来的拥立期限"),
			option("invite","遣使拜访"+ally.name,"行朝支出 3 金币，对方自行决定立场")],"invite")
		note.court_id=a.id
		note.house=ally.house
		note.target=ally.id
		return note
	if a.get("phase","")=="pact":
		return skip("两朝已有传位之约")
	if not d.return_right() and j.s.unrest<40 and j.s.right>25:
		return skip("朝政尚稳，地方没有另立行朝的理由")
	var pool:=d.choices()
	if pool.is_empty():
		return skip("没有能与现任皇嗣分庭抗礼的成年皇族")
	var prince:Person=pool[0]
	var host:Person
	var at:=""
	var high:=-10000
	var willing:=false
	for h in j.s.houses:
		var u:=j.houses.head(h)
		if d.gate(u)!="":
			continue
		var seats:=d.seats(u)
		var loyalty:=int(u.opinion_of(j.throne()).total)
		var wants:bool=d.return_right() or u.has_trait("ambitious") or loyalty<=0 or int(u.opinion_of(prince).total)>=loyalty or (j.s.unrest>=50 and loyalty<30) or (j.s.right<=25 and loyalty<40)
		var score:=int(wants or u.id==w.player)*1000+int("yamato_p" in seats)*500+int(u.opinion_of(prince).total)-loyalty
		if score>high:
			high=score
			host=u
			at="yamato_p" if "yamato_p" in seats else seats[0]
			willing=wants
	if host==null:
		return skip("无人能备齐资财、威望和安定驻地，或尚有旧约在身")
	var place:String=w.by_id[at].name
	var scene:=prince.name+"一支不服京都的传位安排。随行的公卿带来一封密信，想借"+place+"安顿家眷。\n若以本家名义发檄文，须在半年内得到皇族应允，并有包括本家在内的两家支持。"
	var e:=matter(host,"山中的密信",scene,[
		option("wait","婉拒来使","不参与这次拥立"),
		option("raise","在"+place+"发檄文    12 金币，40 威望","拥立"+prince.name+"，可在两朝议事中派使争取支持",12)],"raise" if willing else "wait")
	e.court_id=a.get("id",0)
	e.target=prince.id
	e.seat=at
	return e


static func envoy_target(w:World,leader:Person) -> Person:
	var j:=w.orient.jp
	var d:=j.dual
	var best:Person
	var high:=-10000
	for h in j.s.houses:
		if d.problem(leader,"invite",h)!="":
			continue
		var u:=j.houses.head(h)
		var score:=d.disposition(u,"hill")-d.disposition(u,"city")
		if score>high:
			high=score
			best=u
	return best


# 已有使者、处在拒约后的等待期或没有合资格皇嗣时，不能借史事绕过限制。
static func negotiator(w:World) -> Person:
	var j:=w.orient.jp
	var d:=j.dual
	if not d.divided() or j.accord.line(j.throne(),d.state().root).is_empty():
		return null
	if j.accord.proposal_problem(w.me(),"turn")=="":
		return w.me()
	var weak:="hill" if d.strength("hill")<d.strength("city") else "city"
	for side in [weak,d.opposite(weak)]:
		var u:=d.voice(side)
		if j.accord.proposal_problem(u,"turn")=="":
			return u
	return null


static func negotiation(w:World) -> Dictionary:
	var j:=w.orient.jp
	var d:=j.dual
	var u:=negotiator(w)
	if u==null:
		return {}
	var choices:=[option("wait","暂缓和议","双方仍各守驻地")]
	if j.accord.proposal_problem(u,"pension")=="":
		choices.append(option("pension","提议给付归京费","签约后由京都付 16 金币，继承顺位不变"))
	choices.append(option("turn","提议下次传位","对方答应后仍须另行立嗣。失约会给旧部重举旗号的理由"))
	var scene:String="京都与驻在"+w.by_id[d.state().at].name+"的行朝都派来了使者。行朝愿谈交还神器，却担心归京后，这一支从此与皇位无缘。\n使者要带什么条件回去？对方有 120 天答复。"
	var e:=matter(u,"两朝的和议",scene,choices,"turn")
	e.court_id=d.state().id
	return e


static func retirement(w:World) -> Dictionary:
	var j:=w.orient.jp
	var k:=j.throne()
	if not j.d.retired.is_empty() or not j.able(k):
		return {}
	var child:=j.insei.heir(k)
	if child==null or not w.legal_child(k,child) or j.insei.reason(k,child.id)!="":
		return {}
	var ready:=k.gold>=24 and (not child.adult(w.today) or k.age(w.today)>=45 or k.stress_level()>=2 or k.has_trait("ambitious"))
	var player:=k.id==w.player
	var choices:=[option("keep","暂不让位","现有继承顺位不变")]
	if player:
		choices.append(option("elder","让位，继续扮演上皇","交出皇位，开设院厅须另筹经费和近臣"))
	choices.append(option("heir","让位，扮演新天皇" if player else "让位给"+child.name,"皇位按本局继承法交接，上皇可另设院厅"))
	var e:=matter(k,"御前的传位之议","公卿请你趁各家尚未另推人选，亲自把皇位交给"+child.name+"。退居之后，谁肯为上皇效力，院厅的钱又从何处来？",choices,"heir" if ready else "keep")
	e.target=child.id
	return e


static func petition(w:World,kamakura:bool) -> Dictionary:
	var j:=w.orient.jp
	var best:Person
	var seat:=""
	var high:=-10000
	for h in j.s.houses:
		var u:=j.houses.head(h)
		if not j.houses.eligible(u) or not w.is_landed(u) or j.s.petitions.has(u.id) or j.s.next.get(u.id,0)>w.today:
			continue
		for c in w.lands_of(u):
			if j.rule.requirements(u,"found",c.id)!="":
				continue
			var score:=j.rule.mandate(u,"found")
			if kamakura and c.id=="sagami":
				score+=15
			if not kamakura and j.dual.side_of(h)=="city":
				score+=15
			if score>high:
				high=score
				best=u
				seat=c.id
	if best==null:
		return {}
	var power:=j.rule.power(best)
	var scene:=("关东诸家催问，军功状送进京都，谁能领兵号令诸家？" if kamakura else "京都想借武家之力安定地方，盟友催你趁此机会请领将军之职。")
	scene+="\n麾下已有 %d 家、%d 处领地。向朝廷请命，便以%s为本阵。"%[power.houses,power.lands.size(),w.by_id[seat].name]
	var e:=matter(best,"请领将军之职",scene,[
		option("wait","暂不请命","保留盟约，日后仍能奏请"),
		option("found","向京都奏请开府","由天皇裁决，未获准前仍为地方盟主")],"found")
	e.seat=seat
	return e


static func guard(w:World) -> Dictionary:
	var j:=w.orient.jp
	if j.general()==null or j.board.chief()==null:
		return {}
	var best:Person
	for u:Person in j.board.members():
		if j.board.issue(u,"guard","iyo")=="":
			if best==null or w.by_id.iyo.lord==u.id or (w.by_id.iyo.lord!=best.id and u.prestige>best.prestige):
				best=u
	if best==null:
		return {}
	var e:=matter(best,"谁来守伊予","伊予守护出缺。两封许诺官职的信都没盖印，家臣催你把军功状送到评定众面前。",[
		option("wait","不争这次任命","保留威望，守护仍然出缺"),
		option("guard","向评定众请领守护    15 威望","本家回避，由其他家主评议")],"guard")
	e.board_id=j.board.book().id
	e.command=j.general().id
	return e


static func restoration(w:World) -> Dictionary:
	var j:=w.orient.jp
	var g:=j.general()
	if g==null or not j.able(j.throne()) or not j.secure("heian"):
		return {}
	var b:Dictionary=j.s.bakufu
	if (b.order>=40 and b.weak==0) or j.s.right<65 or j.s.right<=b.order:
		return {}
	var push:bool=j.s.unrest>=30 or b.order<25 or j.throne().opinion_of(g).total<0
	var e:=matter(j.throne(),"收回军符","幕府威信只剩 %d。地方诸家问朝廷，将军%s所授的守护、地头还算不算数？"%[b.order,g.name],[
		option("wait","暂留幕府","由将军继续维持地方秩序"),
		option("reclaim","收回兵权","解散幕府，撤去幕职。各家仍保有领地")],"reclaim" if push else "wait")
	e.command=g.id
	return e


static func resolve(w:World,e:Dictionary,key:String,p:Person,ev:Array) -> String:
	var j:=w.orient.jp
	var d:=j.dual
	if p.id!=e.jp_actor or w.rules.timeline!="historical":
		return ""
	if key in ["wait","keep"]:
		return e.options.filter(func(o):return o.key==key)[0].label
	if j.throne()==null or j.throne().id!=e.emperor:
		return "新君已立，旧议作罢"
	if e.has("command") and (j.general()==null or j.general().id!=e.command):
		return "将军已换，旧议作罢"
	var reply:Dictionary
	match key:
		"raise":
			reply=d.raise_flag(p,e.court_id,e.target,e.seat,ev)
			if reply.ok:
				var result:String="在"+w.by_id[e.seat].name+"发檄文，拟拥立"+d.rival().name
				var leader:=d.voice("hill")
				if p.id!=w.player and leader!=null and leader.id!=w.player:
					var m:=envoy_target(w,leader)
					if m!=null and d.act(leader,d.state().id,"invite",m.house,ev).ok:
						result+="，遣使争取"+m.name
				return result
		"invite":
			if j.houses.head(e.house)!=w.living.get(e.target):
				return "收信人已换，暂不派使"
			reply=d.act(p,e.court_id,"invite",e.house,ev)
		"turn","pension":
			if key=="turn" and (not d.divided() or j.accord.line(j.throne(),d.state().root).is_empty()):
				return "另一支已无合资格皇嗣，传位之议暂缓"
			reply=j.accord.propose(p,e.court_id,key,ev)
			if reply.ok:
				return "遣使提议"+j.accord.TERMS[key]+"，等候对方答复"
		"elder","heir":
			if not j.d.retired.is_empty() or not w.living.has(e.target) or not w.legal_child(p,w.living[e.target]):
				return "传位条件已变，暂缓交接"
			reply=j.insei.retire(p,e.target,key=="elder",ev)
			if reply.ok:
				return "让位给"+j.throne().name+"，退居为上皇"
		"found":
			reply=j.rule.request(p,p.id,"found",e.seat,ev)
			if reply.ok:
				return "以"+w.by_id[e.seat].name+"为本阵，奏请开府，等候天皇裁决"
		"guard":
			reply=j.board.open_case(p,e.board_id,"guard","iyo",ev)
			if reply.ok:
				return "请领伊予守护，等候评定众表决"
		"appoint":
			reply=j.board.appoint(p,e.target,ev)
		"reclaim":
			if not j.secure("heian") or (j.s.bakufu.order>=40 and j.s.bakufu.weak==0):
				return "局势已变，收兵之议暂缓"
			reply=j.rule.restoration(p,"reclaim",ev)
			if reply.ok:
				return "收回兵权，解散幕府"
		_:
			return ""
	return reply.text if reply.ok else "暂缓办理，"+reply.text
