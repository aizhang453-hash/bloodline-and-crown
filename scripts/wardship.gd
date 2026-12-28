class_name Wardship
extends RefCounted
## 童年故事、教导与寄居。待答事件只存人物编号，读档时重建选项。
const YEAR := GameDate.YEAR_DAYS
const CARE := ["word","nest","winter"]
const SCHOOL := ["verse","purse","ford","seal"]
const STORIES := {
	"word":["名字的第一个音","奶妈说，%s一听见门外的脚步，就会学着叫家人的名字。她想把孩子刚学会的几个音写在蜡板上。",
		["和奶妈一起教孩子认人","留下最初的蜡板","请家里人轮流说个故事"]],
	"nest":["檐下的鸟巢","风把巢吹落在回廊里。%s把两只雏鸟捧来，奶妈正找一个合适的篮子。",
		["轮流守着小鸟","找木匠把巢托回檐下","让奶妈带孩子去看亲鸟"]],
	"winter":["斗篷里的冬天","大雪封了路，奶妈发现%s把自己的斗篷留给了一个没有厚衣的孩子。回程的风还很冷。",
		["一起走回去取另一件","把斗篷分给两个孩子披","请奶妈教他们缝一件新的"]],
	"verse":["卷首的飞鸟","%s被诗册卷首一只蓝色的鸟吸引住了。老师说，谁先记住诗里的长途归乡，谁就能保管这本书。",
		["每天在灯下背诵一节","先听完别人的吟诵","邀同伴一同练习"]],
	"purse":["少了一枚银币","%s点过粮仓的账目，发现少了一枚银币。管事的学徒承认算错了，却怕挨骂。",
		["当面说明账上的差错","把每一行都核对清楚","陪学徒去见管事"]],
	"ford":["河上的绳索","渡船搁了浅。%s和几个孩子站在岸边，听见两岸的人都说该让自己的车先过。",
		["站出来请众人安静","按抵达先后排好车队","先帮带孩子的旅人"]],
	"seal":["第一次听审","%s坐在长桌末席。两个村子都说林中的旧路属于自己。所有人都想听听这个年轻人的意见。",
		["请两村各派一位见证人","亲自去林中核对界石","让赶集的村民一道通行"]],
	"counsel":["印玺旁的空位","摄政把税册推到%s面前。一个村子交了两遍过桥钱，村民在门外等着。印玺就在桌上，摄政想知道，你打算怎么处理？",
		["让摄政示范如何核账","亲自问明事情的经过","请两边一起商定新规矩"]],
	"letter":["远方的家书","寄居宫廷的%s把一封家书折了又折。信上问起功课，也问这里有没有能一起说话的人。",
		["让孩子给家里回信","邀同龄人陪伴","给孩子带上行李，提前送回"]]
}
const LESSONS := {
	"verse":["diligent","patient","generous"],"purse":["honest","diligent","compassionate"],
	"ford":["brave","just","compassionate"],"seal":["just","diligent","generous"],
	"word":["patient","diligent","generous"],"nest":["patient","diligent","compassionate"],
	"winter":["brave","generous","patient"]
}
var w: World
var pending := []
var rng := RandomNumberGenerator.new()
var serial := 0


func _init(world: World) -> void:
	w = world
	rng.seed = w.name_seed * 251 + 31


func to_save() -> Dictionary:
	return {"pending":pending,"serial":serial,"rng":str(rng.state)}


func from_save(data: Dictionary) -> void:
	serial = int(data.get("serial",0))
	if data.has("rng"):
		rng.state = int(data.rng)
	pending = data.get("pending",[]).duplicate(true)
	for x in pending:
		x.id = int(x.id)
	prune()


func _guest(h: Person, p: Person) -> bool:
	return h.realm != "" and p.hostage_of == h.realm


func cares_for(h: Person, p: Person) -> bool:
	if h == null or not h.alive or p == null or not p.alive or p.adult(w.today):
		return false
	if p.hostage_of != "":
		return _guest(h,p)
	return p == h or p.guardian == h.id or (h.id == w.player and w.is_player_court(p)) or (not w.is_landed(p) and h.id in [p.father,p.mother])


func children(h: Person) -> Array:
	var pool := []
	for p in w.living.values():
		if cares_for(h,p) and not _guest(h,p):
			pool.append(p)
	pool.sort_custom(func(a: Person,b: Person) -> bool: return a.birth_day < b.birth_day)
	return pool


func nurse(h: Person) -> Person:
	if w.household.off:
		return null
	for q: Person in w.household.holders(h,"nurse"):
		if q.alive and q.prisoner_of == "" and q.journey.is_empty():
			return q
	return null


func attends(h: Person, p: Person) -> bool:
	if not cares_for(h,p) or p.age(w.today) >= 10:
		return false
	return p == h or _guest(h,p) or (not w.is_landed(p) and h.id in [p.father,p.mother])


func episode(p: Person, care := false) -> String:
	var age := p.age(w.today)
	if care:
		return "word" if age < 3 else ("nest" if age < 6 else ("winter" if age < 10 else ""))
	if age < 6 or age >= 16:
		return ""
	return "verse" if age < 10 else ("purse" if age < 13 else ("ford" if age < 15 else "seal"))


func _done(p: Person, key: String) -> bool:
	return p.decision_used.has("lesson_"+key)


func teacher(p: Person) -> Person:
	if w.living.has(p.guardian):
		return w.living[p.guardian]
	return w.household.tutor_for(p)


func problem(h: Person,p: Person,key: String) -> String:
	if not cares_for(h,p) or p.prisoner_of != "" or not STORIES.has(key):
		return "现在无法照料"
	if _done(p,key):
		return "已记入往事"
	if key == "counsel":
		var x := w.regency.current(h)
		if p != h or p.age(w.today)<6 or x.get("trip",true) or not w.living.has(x.get("agent","")):
			return "满 6 岁后可向摄政请教"
		return ""
	if key in CARE:
		if not attends(h,p) or key != episode(p,true) or nurse(h) == null:
			return "须有在任奶妈照料"
	elif key == "letter":
		if not _guest(h,p):
			return "已离开宫廷"
	elif key != episode(p) or teacher(p) == null:
		return "先为孩子请老师"
	return ""


func request(h: Person, p: Person, key: String, ev: Array) -> Dictionary:
	var why := problem(h,p,key)
	if why != "" or w.player != h.id:
		return Regencies.result(false,why)
	for old in pending:
		if old.child == p.id:
			return Regencies.result(false,"先处理这名孩子的来信")
	serial += 1
	var adult: Person = nurse(h) if key in CARE else (h if key == "letter" else teacher(p))
	if key=="counsel":
		adult = w.living[w.regency.current(h).agent]
	var item := {"id":serial, "child":p.id, "owner":h.id, "guide":adult.id, "kind":key}
	pending.append(item)
	ev.append({"type":"ward_choice","item":item,"day":w.today})
	return Regencies.result(true,"")


func valid(x: Dictionary) -> bool:
	if x.owner != w.player or not w.living.has(x.owner) or not w.living.has(x.guide) or not w.living.has(x.child):
		return false
	var h := w.me()
	var p: Person = w.living[x.child]
	if problem(h,p,x.kind) != "":
		return false
	if x.kind=="counsel":
		return w.regency.current(h).agent==x.guide
	return x.kind == "letter" or w.people[x.guide] == (nurse(h) if x.kind in CARE else teacher(p))


func prune() -> void:
	pending = pending.filter(func(x: Dictionary) -> bool: return valid(x))


func _tip(_ctx: Dictionary, s: String) -> String:
	return s


func _peer(h: Person, p: Person) -> Person:
	for q: Person in children(h) + w.household.hostages(h):
		if q != p and q.alive and not q.adult(w.today) and q.age(w.today) >= 3 and absi(q.age(w.today)-p.age(w.today)) <= 4 and q.bond(p.id) == "" and q.prisoner_of == "":
			return q
	return null


func story(x: Dictionary) -> Dictionary:
	if not pending.has(x) or not valid(x):
		return {}
	var h := w.me()
	var p: Person = w.living[x.child]
	var key: String = x.kind
	var tale: Array = STORIES[key]
	var opts := []
	var peer: Person = _peer(h,p) if key == "letter" else null
	for i in 3:
		var tip: String
		if key == "counsel":
			tip = ["管理 +1，摄政权势 +10","摄政权势 -10，基础压力 +10","外交 +1，摄政好感 +10"][i]
		elif key == "letter":
			tip = ["孩子的父母对你增加 15 好感", "与%s成为朋友" % peer.name if peer != null else "陪孩子散心，压力 -15，好感 +20", "提前送回，父母对你增加 20 好感"][i]
		else:
			var tendency: String = Traits.get_trait(LESSONS[key][i]).name
			var bonus: String = ["与照料者好感 +20","学业 +0.5","压力 -10，照料者好感 +10"][i]
			if key in CARE and i == 1:
				bonus = "与照料者好感 +10，主君威望 +5"
			tip = "成年时可能养成「%s」，%s" % [tendency,bonus]
		opts.append({"label":tale[2][i],"tip":_tip.bind(tip),"do":_answer.bind(i)})
	var face: String = x.guide if h == p else p.id
	var name := "你" if h == p else p.name
	return {"id":"ward_"+key,"face":face,"title":tale[0],"text":tale[1] % name,"options":opts,"history":"",
		"ctx":{"w":w,"me":h,"day":w.today,"ward":x.id,"events":[],"peer":peer.id if peer != null else ""}}


func _answer(ctx: Dictionary, choice: int) -> String:
	var ix := pending.find_custom(func(item: Dictionary) -> bool: return item.id == ctx.ward)
	if ix < 0:
		return "已经处理过了"
	var x: Dictionary = pending.pop_at(ix)
	if not valid(x):
		return "情形已经改变"
	var h := w.me()
	var p: Person = w.living[x.child]
	var guide: Person = w.living[x.guide]
	var key: String = x.kind
	p.decision_used["lesson_"+key] = w.today
	if key == "counsel":
		var reg := w.regency.current(h)
		if choice == 0:
			h.base_skills.stewardship = int(h.base_skills.get("stewardship",0))+1
			reg.power = mini(100,int(reg.power)+10)
		elif choice == 1:
			h.add_stress(10)
			reg.power = maxi(0,int(reg.power)-10)
		else:
			h.base_skills.diplomacy = int(h.base_skills.get("diplomacy",0))+1
			guide.remember(h.id,"一同定下新规矩",10,w.today+5*YEAR,true)
	elif key == "letter":
		if choice == 0:
			for id in [p.mother,p.father]:
				if w.living.has(id):
					w.people[id].remember(h.id,"捎回家书",15,w.today+5*YEAR,true)
		elif choice == 1:
			var peer: Person = w.living.get(ctx.peer)
			if peer == null or not cares_for(h,peer) or not w.bonds.make_friends(p,peer,"儿时相伴"):
				p.add_stress(-15)
				p.remember(h.id,"在异乡相伴",20,w.today+5*YEAR,true)
			else:
				w.bonds.pair(p,peer,"lesson","在异乡的宫廷成为玩伴",w.today)
		else:
			w.household.send_home(h,p,w.today,ctx.events,true)
	else:
		_learn(p,guide,key,choice,w.today)
		if choice == 1 and key in CARE:
			h.prestige += 5
	var line: String = STORIES[key][0]+"    "+STORIES[key][2][choice]
	w.bonds.pair(p,guide,"lesson",line,w.today)
	if guide != h and p != h:
		w.bonds.note(h,p,"lesson",line,w.today)
	return line


func _learn(p: Person,guide: Person,key: String,i: int,day: int) -> void:
	var trait_id: String = LESSONS[key][i]
	p.taught.erase(trait_id)
	p.taught.push_front(trait_id)
	if i == 1 and key in SCHOOL:
		p.edu_points += 0.5
	else:
		p.remember(guide.id,"幼时照拂",20 if i == 0 else 10,day+5*YEAR,true)
	if i == 2:
		p.add_stress(-10)

# 主动传授一项老师自己的性格。学生会自己决定，答应后在成年时优先考虑。
func influence_problem(h: Person,p: Person,t: String) -> String:
	if not cares_for(h,p) or p.age(w.today) < 6 or p.prisoner_of != "":
		return "不在求学期间"
	var q := teacher(p)
	if q == null or q.prisoner_of != "" or not q.personality().has(t):
		return "老师不能传授"
	if p.taught.has(t):
		return "已经学过"
	var due := int(p.decision_used.get("influence",-2*YEAR))+2*YEAR
	if w.today < due:
		return GameDate.text(due)+"后可再教"
	return ""


func chance(p: Person,q: Person) -> int:
	return clampi(45 + q.skill("learning",w.today) + int(p.opinion_of(q).total / 4.0),20,95)


func influence(h: Person,p: Person,t: String) -> Dictionary:
	var why := influence_problem(h,p,t)
	if why != "":
		return Regencies.result(false,why)
	var q := teacher(p)
	p.decision_used.influence = w.today
	var accepted := rng.randi_range(1,100) <= chance(p,q)
	var label: String = Traits.get_trait(t).name
	if accepted:
		p.taught.push_front(t)
	else:
		p.remember(q.id,"不愿照老师说的做",-5,w.today+2*YEAR,true)
	var line := p.name + ("愿意学习" if accepted else "没有接受") + "「" + label + "」"
	w.bonds.pair(q,p,"lesson",line,w.today)
	return Regencies.result(true,line)


func guest_teachers(h: Person,p: Person) -> Array:
	if not cares_for(h,p) or not _guest(h,p) or p.age(w.today) < 6:
		return []
	var pool := []
	for q: Person in [h]+w.household.holders(h,"tutor")+w.regency.council(h):
		if q.alive and q.adult(w.today) and q.prisoner_of == "" and q.hostage_of == "" and not pool.has(q) and (q.id == p.guardian or w.wards_of(q) < World.MAX_WARDS):
			pool.append(q)
	return pool


func teach_guest(h: Person,p: Person,q: Person) -> Dictionary:
	if not guest_teachers(h,p).has(q) or p.guardian == q.id:
		return Regencies.result(false,"现在不能拜师")
	p.guardian = q.id
	w.bonds.pair(p,q,"lesson","在异乡拜师求学",w.today)
	return Regencies.result(true,q.name+"开始教导"+p.name)


func arrived(p: Person,h: Person) -> void:
	p.guardian = ""
	if h.id != w.player:
		var pool := guest_teachers(h,p)
		if not pool.is_empty():
			teach_guest(h,p,pool.front())


func returning(p: Person,h: Person) -> void:
	var q: Person = w.living.get(p.guardian)
	if q != null:
		w.bonds.pair(p,q,"lesson","辞别异乡的老师",w.today)
	p.guardian = ""
	pending = pending.filter(func(x: Dictionary) -> bool: return x.child != p.id)
	w.bonds.pair(p,h,"lesson","离开寄居的宫廷，启程返家",w.today)


## 电脑的孩子也会在课堂上做选择。给玩家和他亲自教导的学生留出决定权。
func school_year(p: Person, age: int, day: int) -> void:
	if age not in [8,11,14,15] or (w.me() != null and cares_for(w.me(),p)):
		return
	var guide: Person = w.living.get(p.guardian)
	var key: String = SCHOOL[[8,11,14,15].find(age)]
	if guide == null or _done(p,key) or p.prisoner_of != "":
		return
	var pick := rng.randi_range(0,2)
	for i in 3:
		if guide.has_trait(LESSONS[key][i]):
			pick = i
			break
	p.decision_used["lesson_"+key] = day
	_learn(p,guide,key,pick,day)
	w.bonds.pair(p,guide,"lesson",STORIES[key][0]+"    "+STORIES[key][2][pick],day)


func monthly(ev: Array) -> void:
	prune()
	var h := w.me()
	if h == null or not h.alive or not pending.is_empty():
		return
	# 每月最多一件，生日月才来信。玩家随时可以从名单亲自过问。
	for p: Person in w.household.hostages(h):
		if not p.adult(w.today) and not _done(p,"letter") and request(h,p,"letter",ev).ok:
			return
	var caretaker := nurse(h)
	for p: Person in children(h):
		var age := p.age(w.today)
		if (w.today-p.birth_day)%YEAR >= 31:
			continue
		if caretaker != null and age in [1,4,7] and request(h,p,episode(p,true),ev).ok:
			return
		if age in [8,11,14,15] and request(h,p,episode(p),ev).ok:
			return
