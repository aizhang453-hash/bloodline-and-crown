extends RefCounted
## 派系与加冕共用条款。提议只携带人、地、席位的编号，签字时按原件逐项核验。
## 交地和婚姻当即生效，减税与留任三年的承诺每月复核。没有单独写入人物的永久标记。
const YEAR := GameDate.YEAR_DAYS
const TERM := 3 * YEAR
const GIFT := 15
const SEATS := ["marshal","steward","chancellor","spymaster"]
const NAMES := {"land":"赐地","tax":"减税","marry":"联姻","seat":"许诺官职","gift":"赠礼","support":"公开支持"}
const ICONS := {"land":"tower","tax":"coins","marry":"rings","seat":"council","gift":"coins","support":"banner"}
var w: World
var s := {"active":{}, "pending":{}, "cool":{}, "records":[]}


func _init(world: World) -> void:
	w = world


func restore(data: Dictionary) -> void:
	s.merge(data,true)


func bound_to(k: Person,v: Person) -> bool:
	var d: Dictionary = s.active.get(v.id,{})
	return k!=null and d.get("king","")==k.id and int(d.get("until",0)) > w.today


func _note(k: Person,v: Person,text: String,events: Array) -> void:
	if w.player != k.id and w.player != v.id:
		return
	var msg := "%s与%s，%s" % [k.name,v.name,text]
	s.records.push_front({"king":k.id,"vassal":v.id,"text":GameDate.text(w.today)+"  "+msg})
	s.records.resize(mini(24,s.records.size()))
	events.append({"type":"ward_news","person":w.player,"text":msg})


func _bad(text: String) -> Dictionary:
	return {"ok":false,"text":text}


func _same_side(k: Person,v: Person) -> bool:
	return w.is_landed(v) and w.liege_of(v)==k


func common(k: Person,v: Person) -> String:
	if k==null or v==null or k==v or not k.alive or not v.alive or k.realm=="" or not w.realms.has(k.realm) or w.ruler(k.realm)!=k:
		return "当事人的身份已变"
	if k.prisoner_of!="" or v.prisoner_of!="" or not k.adult(w.today) or not v.adult(w.today):
		return "双方须成年且人身自由"
	if not _same_side(k,v):
		return "须是直属封臣"
	if w.warfare.is_rebel(v.id):
		return "已经起兵，无法私下议和"
	var f := w.factions.faction_of(v.id)
	if not f.is_empty():
		if w.factions.king_of(f)!=k or f.get("sent",false):
			return "最后通牒已发出或主君已变"
		if int(f.forced.get(v.id,0))>w.today:
			return "被强把柄所迫，现在无法退出"
	if bound_to(k,v):
		return "已有约在先，不能重复索取条件"
	if int(s.cool.get(v.id,0))>w.today:
		return "暂不再议，须等到%s" % GameDate.text(int(s.cool[v.id]))
	return ""


func _land_reason(k: Person,v: Person,c: Dictionary) -> String:
	if c.is_empty() or c.lord!=k.id or c.holder!=k.realm or c.id==w.realms[k.realm].capital:
		return "只能授予直辖的非首府领地"
	if c.occupier!="" or w.warfare.sieges.has(c.id):
		return "该郡正被占领或围攻"
	var deputy: String = w.realms[k.realm].get("viceroys",{}).get(c.duchy,"")
	if deputy!="" and deputy!=v.id:
		return "此处已有副王管辖"
	return w.grant_problem(k,v,w.today)


func _family(p: Person) -> Array:
	# 只用本人及成年的未婚子女，领主不能替别家有领地的人或玩家的亲属做主。
	var result := []
	for a: Person in [p]+w.legal_children(p):
		if not a.alive or not a.adult(w.today) or not a.journey.is_empty() or a.married() or a.betrothed!="" or a.prisoner_of!="" or a.hostage_of!="" or a.clergy:
			continue
		if a!=p and (w.is_landed(a) or a.house!=p.house or p.house==""):
			continue
		if w.is_player_court(a) and p.id!=w.player:
			continue
		if a!=p and a.court!="" and a.court!=w.council.key_of(p):
			continue
		result.append(a)
	return result


func _match_reason(k: Person,v: Person,a: Person,b: Person,matri: bool) -> String:
	if a==null or b==null or not _family(k).has(a) or not _family(v).has(b):
		return "双方本人或成年子女须未婚且无婚约"
	if a.house==b.house and a.house!="":
		return "同一家族不能用来结盟"
	var why := Marriage.problem(w,a,b,w.today)
	if why!="":
		return why
	if a.female and (a==k or w.heir(k.realm,w.today)==a) and not matri:
		return "这桩婚事须约定子女随母"
	if b.female and b==v and not matri:
		return "女领主要求子女随母"
	if v.id!=w.player:
		var score := Marriage.acceptance(w,k,a,b,w.today,matri)
		if int(score.total)-int(score.hook)<=0:
			return "对方不愿接受这桩婚事"
	return ""


func _seat_reason(k: Person,v: Person,t: Dictionary) -> String:
	if not SEATS.has(t.get("seat","")) or w.council.key_of(k)=="" or w.council.off:
		return "没有可许诺的议席"
	if w.council.seat_of(k,v)!="":
		return "已在议会任职"
	var old := w.council.member(k,t.seat)
	if (old.id if old!=null else "")!=t.get("old",""):
		return "这项官职已经换人"
	if old!=null and old.id==w.player and k.id!=w.player:
		return "不能用玩家的官职交换"
	if old!=null and bound_to(k,old) and s.active[old.id].term.kind=="seat":
		return "已保证现任大臣留任"
	return w.council.problem(k,t.seat,v)


func problem(k: Person,v: Person,t: Dictionary) -> String:
	var why := common(k,v)
	if why!="":
		return why
	match t.get("kind",""):
		"tax":
			if w.government(k)!="feudal":
				return "这里不使用封建合同"
			if v.contract<1:
				return "已按最低档缴纳"
			if int(t.get("level",-1))!=v.contract-1:
				return "合同已变，请重新议定"
		"land":
			return _land_reason(k,v,w.by_id.get(t.get("county",""),{}))
		"seat":
			return _seat_reason(k,v,t)
		"marry":
			return _match_reason(k,v,w.people.get(t.get("a","")),w.people.get(t.get("b","")),t.get("matri",false))
		"gift":
			if k.gold<GIFT:
				return "还需备足 %d 金币" % GIFT
		_:
			return "没有这项条款"
	return ""


func describe(t: Dictionary) -> String:
	match t.kind:
		"tax":
			var lv := int(t.level)
			return "改为交税 %d%%、出兵 %d%%" % [roundi(Feudal.TAX_SHARE[lv]*100),roundi(Feudal.LEVY_SHARE[lv]*100)]
		"land":
			return "授予%s" % w.by_id[t.county].name
		"seat":
			var old: Person = w.people.get(t.old)
			var office: String = Councils.SEAT_INFO[t.seat].name
			return "任%s三年" % office if old==null else "接替%s任%s三年" % [old.name,office]
		"marry":
			return "%s与%s成婚，子女随%s" % [w.people[t.a].name,w.people[t.b].name,"母" if t.matri else "父"]
		"gift":
			return "主君支付 %d 金币" % GIFT
	return "公开支持加冕"


func options(k: Person,v: Person,kind: String) -> Array:
	if common(k,v)!="":
		return []
	var result := []
	match kind:
		"tax":
			if w.government(k)=="feudal" and v.contract>0:
				result.append({"kind":"tax","level":v.contract-1})
		"land":
			for c: Dictionary in w.lands_of(k):
				if _land_reason(k,v,c)=="":
					result.append({"kind":"land","county":c.id})
		"seat":
			for seat in SEATS:
				var old := w.council.member(k,seat)
				var t := {"kind":"seat","seat":seat,"old":old.id if old!=null else ""}
				if _seat_reason(k,v,t)=="":
					result.append(t)
		"marry":
			var theirs := _family(v)
			for a: Person in _family(k):
				for b: Person in theirs:
					if a.female==b.female:
						continue
					for matri in [false,true]:
						if _match_reason(k,v,a,b,matri)=="":
							result.append({"kind":"marry","a":a.id,"b":b.id,"matri":matri})
		"gift":
			if k.gold>=GIFT:
				result.append({"kind":"gift"})
	return result


func no_option(k: Person,v: Person,kind: String) -> String:
	match kind:
		"land": return "没有可授予的直辖郡，首府和陷落的领地不能授予"
		"seat": return "已任职或不符合议会任命条件"
		"marry": return "本人及成年子女中暂无双方愿意的合法婚配"
		"tax": return problem(k,v,{"kind":"tax","level":v.contract-1})
	return "需备足 %d 金币" % GIFT


## 主君主动拉拢时，明示封臣的最低条件。受邀者自己提出的要求只需主君同意。
func willing(v: Person,k: Person,f: Dictionary,t: Dictionary) -> String:
	var dislike := maxi(0,-int(v.opinion_of(k).total))
	var need := dislike/2 + int(f.discontent)/5
	if f.leader==v.id:
		need+=6
	if v.has_trait("ambitious"):
		need+=8
	if f.claimant==v.id:
		need+=12
	var appeal: int = {"land":90,"seat":54,"tax":42,"marry":65,"gift":24}.get(t.kind,0)
	if f.kind=="liberty" and t.kind=="tax":
		appeal+=18
	if appeal < need:
		return "对方不肯退让，条件分值 %d，需要 %d" % [appeal,need]
	return ""


func _record(k: Person,v: Person,t: Dictionary,where: String) -> void:
	var f := w.factions.faction_of(v.id)
	if not f.is_empty():
		w.factions._drop(f,v.id)
	s.pending.erase(v.id)
	s.active[v.id]={"king":k.id,"vassal":v.id,"term":t.duplicate(true),"start":w.today,"until":w.today+TERM,"source":where}


func support(k: Person,v: Person) -> bool:
	if bound_to(k,v):
		return true
	if common(k,v)!="":
		return false
	_record(k,v,{"kind":"support"},"crown")
	return true


## 由派系页面和加冕礼分别核验发起者与时限，只有在实际交易已完成后才算退出派系。
func _seal(k: Person,v: Person,t: Dictionary,where: String,events: Array) -> Dictionary:
	var why := problem(k,v,t)
	if why!="":
		return _bad(why)
	var r := {"ok":true}
	match t.kind:
		"tax": r=w.set_contract(k,v,int(t.level),w.today)
		"land": r=w.grant_county(k,w.by_id[t.county],v,w.today,events)
		"seat": r=w.council.appoint(k,t.seat,v,w.today)
		"marry": w.marry(w.people[t.a],w.people[t.b],w.today,events,"",t.matri)
		"gift":
			k.gold-=GIFT
			v.gold+=GIFT
	if not r.ok:
		return r
	_record(k,v,t,where)
	v.remember(k.id,"达成约定",10,w.today+TERM,true)
	var msg := "%s，三年内不参与派系" % describe(t)
	_note(k,v,msg,events)
	return {"ok":true,"text":msg}


func faction_problem(k: Person,v: Person,id: int) -> String:
	var f := w.factions.by_id(id)
	if f.is_empty() or f.kind=="peasants" or w.factions.king_of(f)!=k or v==null or not f.members.has(v.id):
		return "派系或成员已变"
	return common(k,v)


func settle(k: Person,v: Person,id: int,t: Dictionary,events: Array) -> Dictionary:
	var why := faction_problem(k,v,id)
	if why=="":
		why=problem(k,v,t)
	if why=="" and (v.id==w.player or t.kind=="gift"):
		why="请等对方自己答复"
	if why=="":
		why=willing(v,k,w.factions.by_id(id),t)
	if why!="":
		return _bad(why)
	return _seal(k,v,t,"faction",events)


func answer(v: Person,proposal: Dictionary,yes: bool,events: Array) -> Dictionary:
	if v.id!=w.player or proposal.is_empty() or s.pending.get(v.id,{})!=proposal:
		return _bad("提议已撤回")
	if not yes:
		s.pending.erase(v.id)
		s.cool[v.id]=w.today+180
		return {"ok":true,"text":"已拒绝提议"}
	var k: Person = w.people.get(proposal.king)
	var why := faction_problem(k,v,int(proposal.faction))
	if int(proposal.until)<=w.today or why!="":
		s.pending.erase(v.id)
		return _bad(why if why!="" else "提议已过期")
	return _seal(k,v,proposal.term,"faction",events)


func broken(k: Person,v: Person,d: Dictionary) -> bool:
	var t: Dictionary = d.term
	match t.kind:
		"land": return w.by_id.has(t.county) and w.by_id[t.county].holder==k.realm and w.by_id[t.county].lord!=v.id
		"tax": return w.government(k)=="feudal" and v.contract>int(t.level)
		"seat": return v.prisoner_of=="" and w.council.member(k,t.seat)!=v
		"marry":
			var a: Person = w.living.get(t.a)
			var b: Person = w.living.get(t.b)
			return a!=null and b!=null and a.living_spouse()!=b
	return false


func review(day: int,events: Array) -> void:
	for id in s.cool.keys():
		if int(s.cool[id])<=day or not w.living.has(id):
			s.cool.erase(id)
	for id in s.pending.keys():
		var offer: Dictionary = s.pending[id]
		if int(offer.until)<=day or id!=w.player or faction_problem(w.living.get(offer.king),w.living.get(id),int(offer.faction))!="":
			s.pending.erase(id)
	for id in s.active.keys():
		var d: Dictionary = s.active[id]
		var k: Person = w.living.get(d.king)
		var v: Person = w.living.get(id)
		if k==null or v==null or k.realm=="" or not w.realms.has(k.realm) or w.ruler(k.realm)!=k:
			s.active.erase(id)
			continue
		if day>=int(d.until):
			s.active.erase(id)
			_note(k,v,"三年约期已满",events)
		elif broken(k,v,d):
			s.active.erase(id)
			s.cool[id]=day+YEAR
			v.remember(k.id,"毁弃约定",-40,day+5*YEAR,true)
			k.prestige-=40
			_note(k,v,"主君违约，威望减 40，封臣可再参加派系",events)
		elif not _same_side(k,v):
			s.active.erase(id)


## 电脑保留首府与必要的直辖地，不献出玩家家属，不轻易撤换比候选人强得多的大臣。
func affordable(k: Person,v: Person,t: Dictionary,pressure: int) -> bool:
	if problem(k,v,t)!="":
		return false
	match t.kind:
		"land": return pressure>=70 and w.lands_of(k).size()>maxi(2,Feudal.domain_limit(k,w.today,w.rank_bonus(k)))
		"seat":
			var old := w.council.member(k,t.seat)
			return old==null or w.council.work_skill(k,v,t.seat)+pressure/20>=w.council.work_skill(k,old,t.seat)
		"tax": return v.contract>1 or pressure>=42
		"marry": return pressure>=55 and t.a!=k.id and t.b!=v.id
		"gift": return pressure>=25 and k.gold>=3*GIFT
	return false


func think(f: Dictionary,day: int,events: Array) -> void:
	var k := w.factions.king_of(f)
	if k==null or k.id==w.player or f.kind=="peasants" or f.get("sent",false) or float(f.discontent)<40 or float(f.discontent)>=100:
		return
	if int(f.get("talk_after",0))>day:
		return
	f.talk_after=day+180
	var pressure := int(f.discontent)
	var picks: Array = f.members.map(func(id: String)->Person:return w.people[id])
	picks.sort_custom(func(a: Person,b: Person)->bool:return w.factions.troops(a)>w.factions.troops(b))
	for v: Person in picks:
		if faction_problem(k,v,int(f.id))!="" or s.pending.has(v.id):
			continue
		var kinds := ["tax","seat","marry","land"] if f.kind=="liberty" else ["seat","marry","tax","land"]
		for kind in kinds:
			for t: Dictionary in options(k,v,kind):
				if not affordable(k,v,t,pressure):
					continue
				if v.id==w.player:
					s.pending[v.id]={"king":k.id,"faction":f.id,"term":t,"until":day+90}
					_note(k,v,"主君提出%s，可到派系页答复" % describe(t),events)
					return
				if willing(v,k,f,t)=="" and settle(k,v,int(f.id),t,events).ok:
					return


# 派系页沿用已有的翻页、人物入口与重要操作二次确认。
func talk(ui: Hud,_m: Person,v: Person,f: Dictionary,row: Dictionary) -> Dictionary:
	return ui._go_row("与%s谈判" % v.name,"quill",row.desc,0,{"faction":f.id,"envoy":v.id},"faction")


func panel(ui: Hud,k: Person,f: Dictionary) -> Array:
	var v: Person = w.people.get(ui.window.get("envoy",""))
	var id := int(f.id)
	var rows := [ui._go_row("返回派系","banner","查看其他成员",0,{"faction":id},"faction")]
	if v==null:
		return rows
	rows.append(ui._faction_person(v,"签约即退出派系，三年内不得再参加"))
	var why := faction_problem(k,v,id)
	if why!="":
		rows.append(ui._look_row("暂时不能谈判","quill",why))
		return rows
	for kind: String in ["tax","land","marry","seat"]:
		var terms := options(k,v,kind)
		if terms.is_empty():
			rows.append(ui._look_row(NAMES[kind],ICONS[kind],no_option(k,v,kind)))
		for t: Dictionary in terms:
			var reason := willing(v,k,f,t)
			var row := ui._choice(NAMES[kind],ICONS[kind],describe(t),reason,
					func(ev: Array)->Dictionary:return settle(k,v,id,t,ev),true)
			row.tip=describe(t)+"。即刻履约，三年内每月核查。违约失去 40 威望和 40 好感"
			rows.append(row)
	return rows


func ledger(ui: Hud,m: Person) -> Array:
	var rows := []
	var pending: Dictionary = s.pending.get(m.id,{})
	if not pending.is_empty() and int(pending.until)>w.today:
		var k: Person = w.people.get(pending.king)
		var why := faction_problem(k,m,int(pending.faction))
		if why=="":
			why=problem(k,m,pending.term)
		rows.append(ui._choice("接受主君的条件","quill",describe(pending.term)+"，退出派系三年",why,
				func(ev: Array)->Dictionary:return answer(m,pending,true,ev),true))
		rows.append(ui._choice("拒绝提议","banner","答复期限 "+GameDate.text(int(pending.until)),"",
				func(ev: Array)->Dictionary:return answer(m,pending,false,ev)))
	for d: Dictionary in s.active.values():
		if m.id not in [d.king,d.vassal] or not w.people.has(d.vassal) or not w.people.has(d.king):
			continue
		var other: Person = w.people[d.vassal if m.id==d.king else d.king]
		var row := ui._look_row("与%s的约定" % other.name,"quill",describe(d.term)+"，至"+GameDate.text(int(d.until)))
		row.tip="约期内封臣不得参加派系。收回封地、加重合同、撤职或解除婚姻视为违约，主君失去 40 威望和 40 好感"
		rows.append(row)
	var shown:=0
	for d: Dictionary in s.records:
		if m.id in [d.king,d.vassal] and shown<5:
			shown+=1
			rows.append(ui._look_row("谈判记录","book",d.text))
	return rows
