extends RefCounted
## 每场敌对阴谋有自己的内应名单、线索和反间记录。机会与走漏仍由 Intrigue 结算。
## 只在改变角色或作出选择时写入，旧档的内应默认接应。
const ROLE := {"aid":"接应", "scout":"打探", "cover":"掩护"}
const DEAL := {"free":"自愿", "bribe":"收买", "hook":"被迫"}
const TURN_COST := 15
const FALSE_COST := 10
const REWARD := 12
const CHECK_COST := 8
const WATCH_STRESS := 12
const INTEL_MAX := 3
const GUARD_DAYS := 90
const RESPONSE_DAYS := 60
const ROLE_DAYS := 30
const INTEL_BONUS := 3
const GUARD_LOSS := 12
const FALSE_LOSS := 15

var w: World
var rng := RandomNumberGenerator.new()


func _init(world: World) -> void:
	w = world
	rng.seed = w.name_seed * 821 + 413


func active(s: Dictionary) -> bool:
	return not s.is_empty() and s.kind in Schemes.HOSTILE and is_same(w.intrigue.schemes.get(s.id),s) \
			and w.living.has(s.owner) and w.living.has(s.target) and w.people[s.owner].prisoner_of == ""


func enlisted(s: Dictionary, id: String) -> bool:
	return id in s.agents and w.living.has(id) and w.people[id].prisoner_of == ""


func member(s: Dictionary, id: String) -> Dictionary:
	return s.get("crew",{}).get(id,{})


func join(s: Dictionary, q: Person, deal: String) -> void:
	if not s.has("crew"):
		s.crew = {}
	s.crew[q.id] = {"role":"aid", "deal":deal}
	s.agents.append(q.id)


func leave(s: Dictionary, id: String, ban := false) -> void:
	s.agents.erase(id)
	s.get("crew",{}).erase(id)
	if ban:
		if not s.has("departed"):
			s.departed = []
		if not s.departed.has(id):
			s.departed.append(id)


func prune(s: Dictionary) -> void:
	# 有些旧事件会直接删名单，名单始终优先。
	for id in s.get("crew",{}).keys():
		if not s.agents.has(id):
			s.crew.erase(id)
	for id in s.agents.duplicate():
		if not enlisted(s,id) or id == s.owner or id == s.target:
			leave(s,id)


func role(s: Dictionary, id: String) -> String:
	return member(s,id).get("role","aid")


func assigned(s: Dictionary, job: String) -> Person:
	for id in s.agents:
		if role(s,id)==job and enlisted(s,id):
			return w.people[id]
	return null


func fluent(s: Dictionary, q: Person) -> bool:
	if w.cultures.off:
		return true
	var lang := Cultures.language_of(w.people[s.target].culture)
	return lang=="" or Cultures.speaks(q,lang)


func scout_days(s: Dictionary, q: Person) -> int:
	return (2 if fluent(s,q) else 1) + mini(4,q.skill("intrigue",w.today)/5)


func cover_points(s: Dictionary, q: Person) -> int:
	return (6 if fluent(s,q) else 3) + mini(10,(q.skill("intrigue",w.today)+q.skill("diplomacy",w.today))/3)


func value(s: Dictionary, q: Person, job: String) -> float:
	var raw := w.intrigue.agent_value(q,w.people[s.target])
	return raw * (0.5 if job=="scout" else (0.65 if job=="cover" else 1.0))


func timing(s: Dictionary, days: float, day: int) -> float:
	if not s.has("crew") and not s.has("response"):
		return days
	var scout := assigned(s,"scout")
	if scout != null:
		days = maxf(10.0,days-scout_days(s,scout))
	if day < int(s.get("watch",0)):
		days += 5.0
	if day < int(s.get("falsehood",0)):
		days += 6.0
	return days


func parts(s: Dictionary, day: int) -> Array:
	var result := []
	var leads := int(s.get("leads",0))
	if leads:
		result.append(["打探到 %d 条线索" % leads,leads*INTEL_BONUS])
	if day < int(s.get("watch",0)):
		result.append(["对方加强戒备",-GUARD_LOSS])
	if day < int(s.get("falsehood",0)):
		result.append(["消息真伪难辨",-FALSE_LOSS])
	return result


func chance_to_turn(s: Dictionary, q: Person) -> int:
	# 有利可图与受人胁迫的内应更容易动摇。好感和亲缘沿用招募时的口径。
	var rec := member(s,q.id)
	var weight := int({"bribe":12, "hook":18}.get(rec.get("deal","free"),0))
	var willingness := int(w.intrigue.agent_accept(s,q).total)
	var politics: int = w.people[s.target].skill("diplomacy",w.today) - w.people[s.owner].skill("intrigue",w.today)
	var pledge := 28 if rec.get("paid",false) else 0
	return clampi(35 + weight - clampi(willingness/2,-26,26) + clampi(politics,-12,12) + 4*int(s.breaches) - pledge,5,92)


func betrayal(s: Dictionary, q: Person) -> int:
	# 这里只算主动倒戈，未受策反时自愿者几乎不会离开。
	return clampi((chance_to_turn(s,q)-38)/7,0,7)


func false_chance(s: Dictionary) -> int:
	var diff: int = w.people[s.target].skill("intrigue",w.today)-w.people[s.owner].skill("intrigue",w.today)
	var cover := assigned(s,"cover")
	return clampi(64+diff*2+w.intrigue._disrupt(s)-(cover_points(s,cover) if cover!=null else 0),25,90)


func _tell(id: String, day: int, events: Array, text: String) -> void:
	if id==w.player:
		events.append({"type":"plot_notice","viewer":id,"day":day,"text":text})


func _try_check(s: Dictionary, day: int, events: Array) -> bool:
	if day>=int(s.get("checked",0)):
		return false
	s.checked = 0
	_tell(s.owner,day,events,"内应核过口信，识破了一次反间。")
	return true


func expose(s: Dictionary, day: int, events: Array) -> void:
	if s.revealed:
		return
	s.revealed = true
	var t: Person = w.people[s.target]
	t.remember(s.owner,"在密谋害我",-40,day+10*GameDate.YEAR_DAYS,true)
	# 刚被玩家察觉时，给玩家留一个月反应。只影响电脑动手的时点。
	if s.target==w.player:
		s.reprieve = day+30
	events.append({"type":"scheme_revealed","scheme":s.id,"owner":s.owner,"target":s.target,"kind":s.kind,"day":day})


func _defect(s: Dictionary, q: Person, day: int, events: Array) -> void:
	leave(s,q.id,true)
	s.advantages = maxi(0,int(s.advantages)-2)
	s.leads = 0
	expose(s,day,events)
	var t: Person = w.people[s.target]
	t.remember(q.id,"揭穿了害我的阴谋",15,day+5*GameDate.YEAR_DAYS,true)
	_tell(s.owner,day,events,"%s倒戈，损失两次机会，线索尽失。" % q.name)
	_tell(s.target,day,events,"%s投向了你，对方的线索断了。" % q.name)


## 轮到下一次机会。主动倒戈不计作走漏，保留开头的免走漏期。
func advance(s: Dictionary, day: int, events: Array) -> void:
	if not s.agents.is_empty():
		prune(s)
	var scout := assigned(s,"scout")
	if scout!=null and int(s.get("leads",0))<INTEL_MAX:
		s.leads = int(s.get("leads",0))+1
		if s.leads==1 or s.leads==INTEL_MAX:
			_tell(s.owner,day,events,"%s送来消息，已掌握 %d 条线索。" % [scout.name,s.leads])
	if not s.agents.is_empty():
		# 每次机会至多一人动摇，轮流考验。旧档未分工的老内应继续照旧接应。
		var slot: int = int(s.get("rounds",0))%s.agents.size()
		s.rounds = int(s.get("rounds",0))+1
		var q: Person = w.people[s.agents[slot]]
		if not member(s,q.id).is_empty():
			var risk := betrayal(s,q)
			if risk>0 and rng.randi_range(1,100)<=risk and not _try_check(s,day,events):
				_defect(s,q,day,events)
				return
	# 有内应就有被人察觉的风险。密探头子正在破坏阴谋时也能查出独自行事的主谋。
	if not s.revealed and (not s.agents.is_empty() or w.intrigue._disrupt(s)>0):
		var odds := clampi(1+(100-int(w.intrigue.secrecy(s)))/10+w.intrigue._disrupt(s)/3,1,18)
		if rng.randi_range(1,100)<=odds:
			expose(s,day,events)
			return
	if s.revealed:
		ai_defend(s,day,events)
	if s.owner != w.player:
		_ai_manage(s,day,events)


func problem(actor: Person, s: Dictionary, action: String, id: String, day: int) -> String:
	if actor==null or not active(s) or not actor.alive:
		return "阴谋已经结束"
	if actor.prisoner_of!="":
		return "身在狱中"
	if not actor.adult(day):
		return "要成年后才能安排"
	if actor.id==s.owner:
		if action=="check":
			if int(s.get("review",0))>day:
				return "还要等 %d 天" % (int(s.review)-day)
			if int(s.get("leads",0))==0 and actor.gold<CHECK_COST:
				return "需要一条线索或 %d 金币" % CHECK_COST
			return ""
		if not enlisted(s,id):
			return "已不在内应之列"
		var rec := member(s,id)
		if ROLE.has(action):
			if role(s,id)==action:
				return "已经如此安排"
			if action!="aid" and assigned(s,action)!=null:
				return "已有内应负责，先让其改任接应"
			if day<int(rec.get("until",0)):
				return "再过 %d 天可改派" % (int(rec.until)-day)
			return ""
		if action=="reward":
			if rec.get("paid",false):
				return "已经赏过了"
			return "需要 %d 金币" % REWARD if actor.gold<REWARD else ""
		if action=="release":
			return ""
	elif actor.id==s.target and s.revealed:
		if int(s.get("response",0))>day:
			return "再过 %d 天可以反间" % (int(s.response)-day)
		if action=="watch":
			return "已经加强戒备" if day<int(s.get("watch",0)) else ""
		if action=="false":
			if day<int(s.get("falsehood",0)):
				return "假消息仍然有效"
			return "需要 %d 金币" % FALSE_COST if actor.gold<FALSE_COST else ""
		if action=="turn":
			if not enlisted(s,id):
				return "这名内应已离开"
			return "需要 %d 金币" % TURN_COST if actor.gold<TURN_COST else ""
	return "不能这样安排"


func order(actor: Person, s: Dictionary, action: String, id: String, day: int, events: Array) -> Dictionary:
	var why := problem(actor,s,action,id,day)
	if why!="":
		return {"ok":false,"text":why}
	var result := ""
	if actor.id==s.target:
		result = _respond(s,actor,action,id,day,events)
	elif action=="check":
		if int(s.get("leads",0))>0:
			s.leads = int(s.leads)-1
		else:
			actor.gold -= CHECK_COST
		s.review = day+GUARD_DAYS
		if day<int(s.get("falsehood",0)):
			s.falsehood = 0
			result = "查明消息有假，阴谋进度恢复正常"
		else:
			s.checked = day+GUARD_DAYS
			result = "九十天内可识破一次假消息或倒戈"
	else:
		var q: Person = w.people[id]
		if not s.has("crew"):
			s.crew = {}
		if not s.crew.has(id):
			s.crew[id] = {"role":"aid","deal":"free"}
		var rec := member(s,id)
		if ROLE.has(action):
			rec.role = action
			rec.until = day+ROLE_DAYS
			result = "已派%s%s" % [q.name,ROLE[action]]
		elif action=="reward":
			actor.gold -= REWARD
			q.gold += REWARD
			rec.paid = true
			result = "%s收了赏金，更难被策反" % q.name
		elif action=="release":
			leave(s,id,true)
			result = "%s不再参与这场阴谋" % q.name
	return {"ok":true,"text":result}


func _respond(s: Dictionary, actor: Person, action: String, id: String, day: int, events: Array) -> String:
	s.response = day+RESPONSE_DAYS
	if action=="watch":
		s.watch = day+GUARD_DAYS
		actor.add_stress(WATCH_STRESS)
		_tell(s.owner,day,events,"%s加强了戒备，九十天内更难动手。" % actor.name)
		return "已加强戒备，九十天内对方每次机会多等五天"
	var cost := FALSE_COST if action=="false" else TURN_COST
	actor.gold -= cost
	var chance := false_chance(s) if action=="false" else chance_to_turn(s,w.people[id])
	if rng.randi_range(1,100)>chance or _try_check(s,day,events):
		return "反间没有奏效，已花费 %d 金币" % cost
	if action=="turn":
		var q: Person = w.people[id]
		q.gold += cost
		_defect(s,q,day,events)
		return "%s已倒戈，对方失去所有线索和两次机会" % q.name
	s.falsehood = day+GUARD_DAYS
	s.advantages = maxi(0,int(s.advantages)-1)
	_tell(s.owner,day,events,"有关%s的消息前后矛盾，损失一次机会。可在阴谋中核查。" % actor.name)
	return "对方信了假消息，损失一次机会"


## 主谋会留钱维持领地，优先拉自愿者。家仇、争位或受命才肯额外破费。
func recruit(s: Dictionary, day: int, motive: String) -> void:
	var p: Person = w.people[s.owner]
	var t: Person = w.people[s.target]
	if p.id==w.player:
		return
	s.motive = motive
	var options := w.intrigue.agent_candidates(s)
	var paid: Person
	for q: Person in options:
		if q.id==w.player:
			continue
		var acc := int(w.intrigue.agent_accept(s,q).total)
		if acc>0:
			join(s,q,"free")
			if s.agents.size()==2:
				break
		elif paid==null and acc+Schemes.BRIBE_ACCEPT>0:
			paid = q
	var committed := motive in ["inherit","history"] or p.rivals.has(t.id) or p.has_trait("vengeful")
	if paid!=null and s.agents.size()<2 and committed and p.gold>=Schemes.BRIBE+40 and not p.has_trait("greedy"):
		w.intrigue.invite(s,paid,day)
	if not s.agents.is_empty():
		var q: Person = w.people[s.agents.back()]
		if p.has_trait("paranoid") or w.intrigue.secrecy(s)<40 or (motive=="inherit" and p.has_trait("deceitful")):
			order(p,s,"cover",q.id,day,[])
		elif motive!="inherit" or s.agents.size()==2:
			order(p,s,"scout",q.id,day,[])


func _ai_manage(s: Dictionary, day: int, events: Array) -> void:
	var p: Person = w.people[s.owner]
	if day<int(s.get("falsehood",0)) or (s.revealed and p.has_trait("paranoid")):
		if int(s.get("leads",0))>0 or p.gold>=CHECK_COST+35:
			order(p,s,"check","",day,events)
	for id in s.agents:
		if id==w.player:
			continue
		var q: Person = w.people[id]
		if betrayal(s,q)>=4 and p.gold>=REWARD+35 and not p.has_trait("greedy"):
			order(p,s,"reward",id,day,events)


func ai_defend(s: Dictionary, day: int, events: Array) -> void:
	var t: Person = w.people[s.target]
	if t.id==w.player or not t.adult(day) or t.prisoner_of!="" or day<int(s.get("response",0)):
		return
	var spare := 40 if t.has_trait("greedy") else 20
	var target := ""
	var odds := 40 if t.has_trait("vengeful") else 50
	if t.gold>=TURN_COST+spare:
		for id in s.agents:
			if id==w.player or not enlisted(s,id):
				continue
			var score := chance_to_turn(s,w.people[id])
			if score>=odds:
				target = id
				odds = score
	var action := "watch"
	if target!="":
		action = "turn"
	elif t.gold>=FALSE_COST+spare and not t.has_trait("honest") and (t.has_trait("deceitful") or false_chance(s)>=65 or t.stress>75):
		action = "false"
	elif t.stress>85:
		return
	order(t,s,action,target,day,events)
