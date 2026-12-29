class_name Bonds
extends RefCounted
## 人物公开往事。每一段交情有单独的起因，普通好感消退后仍可追溯。
const YEAR := GameDate.YEAR_DAYS
const LIMIT := 24
const INTERVAL := 2 * YEAR
const COMPENSATION := 15
const EFFICIENCY := {"朋友": 20, "挚友": 30, "仇敌": -20, "死敌": -30}
const OPINION := {"朋友": 60, "挚友": 120, "仇敌": -60, "死敌": -120}
const TITLES := {"bridge": "断桥边的来信", "return": "归还的银扣", "gift": "旧日的馈赠", "freed": "开锁的那一天",
	"friend": "并肩的誓言", "child": "儿时的木船", "best": "写到一半的信", "rival": "门前的两面盾",
	"spouse": "披肩上的纹样", "home": "老屋前的树", "boundary": "田埂上的界石",
	"ledger": "账册上的空白", "guest": "空着的客房", "verse": "听不懂的歌谣",
	"nemesis": "折断的箭", "inherit": "先人的旧怨", "grief": "空下来的座位", "battle": "两军散去之后"}
var w: World
var vows := []         # 未成年继承人已经选择追究，成年后再兑现
var letters := []      # 只留尚未回答的事。保存事实，不保存对象和回调。


func _init(world: World) -> void:
	w = world


func note(a: Person, b: Person, kind: String, text: String, day: int) -> void:
	if a == null or b == null or a == b:
		return
	a.past.push_front({"day": day, "who": b.id, "kind": kind, "text": text})
	if a.past.size() > LIMIT:
		a.past.pop_back()


func pair(a: Person, b: Person, kind: String, text: String, day: int) -> void:
	note(a, b, kind, text, day)
	note(b, a, kind, text, day)


func _origin(a: Person, b: Person, kind: String, why: String, day: int) -> void:
	var old: Dictionary = a.origins.get(b.id, {})
	var origin := {"day": day, "text": why}
	if not old.is_empty() and kind in ["nemesis", "best", "truce"]:
		origin.first = old.get("first", old.text)
		origin.first_day = old.get("first_day", old.day)
	a.origins[b.id] = origin
	b.origins[a.id] = origin.duplicate()
	pair(a, b, kind, why + "，结为" + a.bond(b.id), day)


## 即使生平已翻过 24 件往事，仍保留最初结交或结仇的缘由。反目和彻底和解会开启新的一段。
func cause_of(a: Person, id: String) -> String:
	var origin: Dictionary = a.origins.get(id, {})
	if origin.is_empty():
		if id != "" and w.memory != null:
			for dead in [a.id, id]:
				var kept: Dictionary = w.memory.s.friends.get(dead, {})
				if not kept.is_empty() and kept.who == (id if dead == a.id else a.id):
					return kept.cause
		return ""
	if origin.has("first") and origin.first != origin.text:
		return "%s。后来，%s" % [origin.first, origin.text]
	return origin.text


func make_friends(a: Person, b: Person, why: String) -> bool:
	if a == b or not a.alive or not b.alive or a.bond(b.id) != "" or b.bond(a.id) != "":
		return false
	a.friends.append(b.id)
	b.friends.append(a.id)
	_origin(a, b, "friend", why, w.today)
	w.dynasties.good(a, b, "%s和%s交了朋友" % [a.name, b.name])
	w.lifestyle.refresh(a)
	w.lifestyle.refresh(b)
	return true


func can_deepen(a: Person, b: Person) -> bool:
	if not a.alive or not b.alive or not a.adult(w.today) or not b.adult(w.today):
		return false
	match a.bond(b.id):
		"朋友": return a.best_friend == "" and b.best_friend == "" and b.friends.has(a.id)
		"仇敌": return a.nemesis == "" and b.nemesis == "" and b.rivals.has(a.id)
	return false


func deepen(a: Person, b: Person, why: String) -> bool:
	if not can_deepen(a, b):
		return false
	if a.friends.has(b.id):
		a.best_friend = b.id
		b.best_friend = a.id
		_origin(a, b, "best", why, w.today)
		w.dynasties.good(a, b, "%s和%s结为挚友" % [a.name, b.name])
	else:
		a.nemesis = b.id
		b.nemesis = a.id
		_origin(a, b, "nemesis", why, w.today)
		w.dynasties.bad(a, b, "%s和%s结为死敌" % [a.name, b.name], false)
	return true


func _part(a: Person, b: Person) -> void:
	a.origins.erase(b.id)
	a.friends.erase(b.id)
	a.rivals.erase(b.id)
	if a.best_friend == b.id:
		a.best_friend = ""
	if a.nemesis == b.id:
		a.nemesis = ""


## 冤狱和收地本身已记两家恩怨，不再重复记账。第二次伤害才可能成为死敌。
func offend(a: Person, b: Person, why: String, day: int) -> void:
	if a == b or not a.alive or not b.alive:
		return
	if not a.adult(day) or not b.adult(day):
		pair(a, b, "hurt", why, day)
		return
	if a.rivals.has(b.id):
		if not deepen(a, b, why):
			pair(a, b, "hurt", why, day)
		return
	var former := a.friends.has(b.id)
	_part(a, b)
	_part(b, a)
	a.rivals.append(b.id)
	b.rivals.append(a.id)
	_origin(a, b, "rival", ("反目成仇，" if former else "") + why, day)
	if former:
		w.lifestyle.refresh(a)
		w.lifestyle.refresh(b)


func _annual_ai(a: Person, year: int) -> void:
	# 看已经在来往的人。用固定的轮次，不借用婚育、战争和人物事件的随机数。
	if not a.alive or not a.adult(w.today) or a.prisoner_of != "" or a.id == w.player or waiting(a):
		return
	var mark := absi(a.id.hash() + year)
	if mark % 4 != 0:
		return
	for id in a.friends + a.rivals:
		if id == w.player or not w.living.has(id):
			continue
		var q: Person = w.people[id]
		if waiting(q) or w.today - int(a.origins.get(id, {}).get("day", w.start_day)) < INTERVAL:
			continue
		if a.friends.has(id) and can_deepen(a, q) and q.opinion_of(a).total >= 60:
			deepen(a, q, "多年相助，在证人面前盟誓")
			return
		if a.rivals.has(id) and can_deepen(a, q) and (a.has_trait("vengeful") or q.has_trait("vengeful")):
			deepen(a, q, "多次拒绝调停")
			return
	var peers := w.vassals_of(a)
	if peers.is_empty():
		return
	var b: Person = peers[(mark / 4) % peers.size()]
	if not b.alive or b.id == w.player or not b.adult(w.today) or b.prisoner_of != "" or waiting(b) or a.bond(b.id) != "":
		return
	var opinion: int = b.opinion_of(a).total
	if opinion <= -30:
		offend(a, b, "争执席次，互不相让", w.today)
		w.dynasties.bad(a, b, "席间交恶", false)
	elif opinion >= 40:
		make_friends(a, b, "一同调解领地纠纷")


func on_death(p: Person, heir: Person, was_head: bool, day: int, events: Array) -> void:
	var foe: Person = w.living.get(p.nemesis)
	var cause := cause_of(p, p.nemesis)
	# 先记下故交。清理挚友关系后，不再能从好感或最近的往事还原他们如何结识。
	var old_friend: Person = w.living.get(p.best_friend)
	if old_friend != null and old_friend.best_friend != p.id:
		old_friend = null
	var old_story := cause_of(p, p.best_friend) if old_friend != null else ""
	var origin: Dictionary = p.origins.get(p.best_friend, {})
	letters = letters.filter(func(x: Dictionary) -> bool: return x.owner != p.id and x.who != p.id)
	# 普通朋友的哀伤与好友技能仍由原来的生活方式系统处理。
	for id in p.friends:
		var friend: Person = w.living.get(id)
		if friend == null:
			continue
		note(friend, p, "grief", friend.bond(p.id) + "去世", day)
		if friend.best_friend == p.id:
			friend.add_stress(10)
			friend.best_friend = ""
		friend.origins.erase(p.id)
	for id in p.rivals:
		var rival: Person = w.living.get(id)
		if rival == null:
			continue
		note(rival, p, "relief", rival.bond(p.id) + "去世", day)
		rival.add_stress(-35)
		_part(rival, p)
	p.rivals.clear()
	p.best_friend = ""
	p.nemesis = ""
	p.origins.clear()
	# 继位事件才有真正的继承人。绝嗣时推选的新王、回收封地的领主均不算。
	var next: Person = null
	if heir != null and events.any(func(e: Dictionary) -> bool:
			return e.type in ["succession", "vassal_succession"] and e.dead == p.id and e.heir == heir.id):
		next = heir
		note(next, p, "inheritance", "继承领地", day)
	elif was_head and p.id != w.player:
		next = w.dynasties.house_head(p.house)
	if old_friend != null and w.memory != null:
		var successor := next
		if successor == null and was_head:
			successor = w.dynasties.house_head(p.house)
		var since := int(origin.get("first_day", -1 if origin.has("first") else origin.get("day", -1)))
		w.memory.keep_friend(p, successor, old_friend, old_story, since)
	if foe == null or next == null or not next.alive or next == foe:
		return
	if p.id == w.player or next.id == w.player:
		_queue(next, foe, "inherit", day, events, cause, p.id)
	elif next.has_trait("vengeful") and not next.friends.has(foe.id) and foe.id != w.player:
		offend(next, foe, "接下%s的旧怨" % p.name, day)
	else:
		note(next, foe, "leave", "放下%s的旧怨" % p.name, day)


func waiting(p: Person) -> bool:
	return letters.any(func(x: Dictionary) -> bool: return x.owner == p.id)


func restore(data: Array) -> void:
	letters.clear()
	for entry in data:
		if _valid(entry):
			var row: Dictionary = entry.duplicate()
			row.day = int(row.day)
			letters.append(row)


func _queue(a: Person, b: Person, kind: String, day: int, ev: Array, cause := "", dead := "") -> void:
	var letter := {"owner": a.id, "who": b.id, "kind": kind, "day": day, "dead": dead, "cause": cause}
	letters.append(letter)
	ev.append({"type": "bond_letter", "person": a.id, "day": day, "letter": letter})


func problem(a: Person, b: Person) -> String:
	if a == null or b == null or a == b or not a.alive or not b.alive or a.id != w.player:
		return "无法通信"
	if not a.adult(w.today) or not b.adult(w.today):
		return "双方须成年"
	if a.prisoner_of != "" or b.prisoner_of != "":
		return "双方须自由"
	if waiting(a):
		return "尚有书信待复"
	if w.warfare.hostile(a.id, b.id):
		return "两军交战中"
	var until := int(a.decision_used.get("correspond", -INTERVAL)) + INTERVAL
	if until > w.today:
		return "%s再写信" % GameDate.text(until)
	return ""


func topic(a: Person, b: Person) -> String:
	match a.bond(b.id):
		"挚友": return "best"
		"死敌": return "nemesis"
		"朋友": return "child" if a.origins.get(b.id, {}).get("text") == "儿时相伴" else "friend"
		"仇敌": return "rival"
	for item in a.past:
		if item.who == b.id and not item.get("seen", false):
			if item.kind in ["freed", "gift", "battle"]:
				return item.kind
			if item.kind == "bridge" and w.today >= int(item.day) + YEAR:
				return "return"
	if b.id == a.spouse or a.secondary.has(b.id) or b.secondary.has(a.id):
		return "spouse"
	if b.id in [a.father, a.mother] or a.id in [b.father, b.mother] or w.siblings_of(a).has(b):
		return "home"
	for seat in Councils.SEATS:
		if w.council.member(a, seat) == b:
			return "ledger"
	if a.realm != "" and b.liege_realm == a.realm:
		return "boundary"
	if b.court != "" and b.court == w.council.key_of(a):
		return "guest"
	if a.culture != b.culture and b.realm != "":
		return "verse"
	return "bridge"


func write_to(a: Person, b: Person, ev: Array) -> Dictionary:
	var why := problem(a, b)
	if why != "":
		return {"ok": false, "text": why}
	var kind := topic(a, b)
	a.decision_used.correspond = w.today
	for item in a.past:
		if item.who == b.id and (item.kind == kind or (kind == "return" and item.kind == "bridge")):
			item.seen = true
	_queue(a, b, kind, w.today, ev, cause_of(a, b.id))
	return {"ok": true, "text": ""}


func monthly(day: int, events: Array) -> void:
	for pledge in vows.duplicate():
		var a: Person = w.living.get(pledge.owner)
		var b: Person = w.living.get(pledge.who)
		if a == null or b == null or a.rivals.has(b.id):
			vows.erase(pledge)
		elif a.adult(day) and b.adult(day):
			offend(a, b, pledge.cause, day)
			w.dynasties.bad(a, b, pledge.cause, false)
			vows.erase(pledge)
	if day % YEAR == 0:
		for rid in w.realm_order:
			if w.realms.has(rid):
				_annual_ai(w.ruler(rid), day / YEAR)
	var p: Person = w.living.get(w.player)
	if p == null or not p.adult(day) or p.prisoner_of != "" or waiting(p):
		return
	if day < int(p.decision_used.get("reminisce", -INTERVAL)) + INTERVAL:
		return
	for item in p.past:
		if item.get("seen", false) or item.kind not in ["bridge", "gift", "freed", "friend", "rival", "grief", "battle"]:
			continue
		var age := day - int(item.day)
		if age < YEAR or age > 12 * YEAR:
			continue
		var q: Person = w.people.get(item.who)
		if q == null:
			continue
		if item.kind == "grief" and not q.alive:
			item.seen = true
			p.decision_used.reminisce = day
			_queue(p, q, "grief", day, events, item.text)
			return
		if not q.alive or not q.adult(day) or q.prisoner_of != "" or w.warfare.hostile(p.id, q.id):
			continue
		var kind := topic(p, q)
		if not (kind == item.kind or (item.kind == "friend" and kind == "child") or (item.kind == "bridge" and kind == "return")):
			continue
		item.seen = true
		p.decision_used.reminisce = day
		_queue(p, q, kind, day, events, item.text)
		return

## 账簿里记录的是双方真正经历过的事。书信决定以后的关系。
func _peace_problem(a: Person, b: Person) -> String:
	if w.warfare.hostile(a.id, b.id):
		return "两军仍在交战"
	if b.has_trait("vengeful") and b.opinion_of(a).total < -60:
		return "对方仍在记恨"
	if b.opinion_of(a).total < -85 and not b.has_trait("forgiving"):
		return "对方积怨太深"
	return ""


func _settle(a: Person, b: Person, day: int, personal := false) -> String:
	if personal:
		a.add_stress(15)
	var refusal := _peace_problem(a, b)
	if refusal != "":
		pair(a, b, "failed", "调停无果", day)
		return refusal + ("，未能达成和解" if personal else "，和礼原样奉还")
	if not personal:
		a.gold -= COMPENSATION
		b.gold += COMPENSATION
	var text := "两家收下和书"
	vows = vows.filter(func(v: Dictionary) -> bool: return not (v.owner in [a.id, b.id] and v.who in [a.id, b.id]))
	if a.nemesis == b.id:
		a.nemesis = ""
		b.nemesis = ""
		_origin(a, b, "truce", "达成和解，积怨未消", day)
		text = "死敌退为仇敌"
	else:
		if a.rivals.has(b.id):
			_part(a, b)
			_part(b, a)
			text = "化解了旧怨"
		pair(a, b, "peace", text, day)
	b.remember(a.id, "亲自调停" if personal else "送来和礼", 20, day + 5 * YEAR, true)
	w.dynasties.good(a, b, "%s和%s和解" % [a.name, b.name], true)
	return text


func _valid(x: Dictionary) -> bool:
	if not w.living.has(x.owner) or not w.people.has(x.who):
		return false
	if x.kind == "grief":
		return not w.people[x.who].alive
	return w.living.has(x.who) and TITLES.has(x.kind) and (x.kind != "inherit" or w.people.has(x.dead))


func _tip(_ctx: Dictionary, text: String) -> String:
	return text


func _option(key: String, label: String, tip: String, gold := 0) -> Dictionary:
	return {"label": label, "gold": gold, "tip": _tip.bind(tip), "do": _reply.bind(key)}


func _peace_option(a: Person, b: Person, inherited := false) -> Dictionary:
	var why := _peace_problem(a, b)
	var effect := "死敌退为仇敌" if a.nemesis == b.id else ("解除仇敌关系" if a.rivals.has(b.id) else "两家关系改善")
	if inherited and a.gold < COMPENSATION:
		var result := why + "，调停会失败" if why != "" else effect + "，对方好感五年内 +20"
		return _option("mediate", "亲自调停，尝试和解（压力 +15）", "无论成败都增加 15 压力。" + result)
	var tip := "交付 15 金币，%s，对方好感五年内 +20" % effect
	if why != "":
		tip = why + "，此时会退回和礼"
	return _option("peace", "送去和礼，尝试和解（15 金币）", tip, COMPENSATION)


func story(x: Dictionary) -> Dictionary:
	if not letters.has(x) or not _valid(x) or x.owner != w.player:
		return {}
	var a: Person = w.people[x.owner]
	var b: Person = w.people[x.who]
	var opts := []
	var text := ""
	var wait := _option("leave", "此事就此作罢", "维持原来的交情")
	var swear := _option("oath", "在众人面前立誓相助", "结为挚友，彼此好感变为 +120。各人只能有一位挚友")
	var fight := _option("offend", "当众嘲笑这封信", "结为仇敌，彼此好感 -60，两家关系恶化")
	var join := _option("join", "请来同席，结一段交情", "成为朋友，彼此好感 +60")
	var ease := _option("ease", "一起说说从前的事", "双方各减 12 压力")
	match x.kind:
		"spouse":
			text = "%s把一块织样夹在信里。披肩只差最后一道花边，织工想知道，两家的纹样该从哪里接在一起。" % b.name
			opts = [wait, _option("join", "亲手画出交织的花枝", "与配偶成为朋友，彼此好感 +60"), _option("thank", "把决定留给对方", "对方好感五年内 +10")]
		"home":
			text = "%s捎来一枝新芽。老屋前那棵树被雷劈开了，树心里还藏着一把刻了名字的小木剑。你认得那笔迹。" % b.name
			opts = [wait, _option("join", "一起回去，种下一棵新树", "与亲人成为朋友，彼此好感 +60"), _option("thank", "把木剑擦亮，托人送回", "对方好感五年内 +10")]
		"boundary":
			text = "%s送来两份互相矛盾的地契。春耕将近，两家人都说田埂上的界石被人挪过，谁也不肯先下犁。" % b.name
			opts = [wait, _option("inspect", "亲自走一趟，与对方一起丈量", "压力 +10，成为朋友，彼此好感 +60"), fight]
		"ledger":
			text = "%s呈来的账册里留着一行空白。抄写员弄丢了一张收据，天黑前若查不清楚，恐怕就得走人了。" % b.name
			opts = [wait, _option("inspect", "留下来，一起把账核清", "压力 +10，成为朋友，彼此好感 +60"), fight]
		"guest":
			text = "大雨让旅人挤满了门廊。%s在纸条上画了个小小的房间，愿意把自己的住处腾给他们。" % b.name
			opts = [wait, _option("inspect", "一起安顿来客", "压力 +10，成为朋友，彼此好感 +60"), _option("thank", "在众人面前道谢", "对方好感五年内 +10")]
		"verse":
			text = "%s托使者带来一首故乡的歌谣。使者能唱出调子，却说不清最后一句究竟是在送别，还是在挽留。" % b.name
			opts = [wait, _option("inspect", "逐字学唱，回信请教其中的意思", "压力 +10，成为朋友，彼此好感 +60"), fight]
		"bridge":
			text = "%s托人送来一截断绳。\n春汛冲断了木桥，两岸的工匠都等着领工钱。信纸背面列着一户户的名字。" % b.name
			var aid := _option("repair", "出钱把桥修好（10 金币）", "花 10 金币，对方好感五年内 +20，日后可能重逢", 10)
			if a.gold < 10:
				aid = _option("labor", "亲自召集工匠（压力 +10）", "压力 +10，对方好感五年内 +20，日后可能重逢")
			opts = [wait, aid, fight]
		"return":
			text = "%s送还了一枚刻着你家纹章的银扣。\n「你替我们修桥那天，它落进了泥里。如今过桥的人，还在念你的好。」" % b.name
			opts = [wait, join, _option("share", "把银扣送给守桥人", "威望 +20")]
		"gift":
			text = "翻开旧匣，一段旧绦还系着%s的赠礼。来使提起那一日，问你可愿再叙旧情。" % b.name
			opts = [wait, _option("return_gift", "托来使回一份礼", "赠出 10 金币，结为朋友", 10), _option("thank", "亲笔写一封谢信", "对方好感五年内 +10")]
		"freed":
			text = "封蜡上是%s的印记。\n当初正是这枚印，让你走出了牢门。现在，昔日的看守来替主人传话。" % b.name
			opts = [wait, join, fight]
		"friend", "child":
			if x.kind == "child":
				text = "一只小木船从包裹里滑了出来。%s还记得儿时你们在溪边追着它跑的日子。" % b.name
			else:
				text = "%s送来一封信，提起你们结交的那一天。\n「若有一日，众人都不再听我说话，你还愿为我作证吗？」" % b.name
			opts = [wait, ease]
			if can_deepen(a, b):
				opts.insert(1, swear)
		"best":
			text = "%s写了半页纸，又把最末一行涂掉了。信使低声说，老友家中正为过冬的粮食犯愁。" % b.name
			opts = [wait, _option("help", "给老友送去粮钱", "交给挚友 12 金币，双方各减 15 压力", 12), ease]
		"rival", "nemesis":
			text = "%s把一面盾挂在门前，正对你的旗帜。\n调停人问，要把两面盾并排挂起，还是各自收回？" % b.name
			if x.kind == "nemesis":
				text = "两截断箭摆在案头。%s托人带话，若肯先放下兵器，两家或许还有坐下说话的一天。" % b.name
			opts = [wait, _peace_option(a, b)]
			if can_deepen(a, b):
				opts.append(_option("oath", "立誓与此人不共戴天", "结为死敌，彼此好感变为 -120。身后由继承人决定是否追究"))
		"inherit":
			var dead: Person = w.people[x.dead]
			text = "整理%s的遗物时，你看到一封写给死敌%s的信。封泥已经干透，信却一直没有寄出。" % [dead.name, b.name]
			if x.cause != "":
				text += "\n\n信尾记着两人的旧事。\n" + x.cause
			var why := "结为仇敌，两家关系恶化，不会宣战"
			if a.friends.has(b.id):
				why = "断绝友谊，" + why
			elif a.rivals.has(b.id):
				why = "承认旧怨，保留现有敌对关系，不会宣战"
			if not a.adult(w.today) or not b.adult(w.today):
				why = "先记下旧怨，双方成年后结为仇敌，不会宣战"
			opts = [_option("leave", "放下旧怨，不再追究", "压力 -10，保留自己原有的交情"),
				_option("pursue", "接下这段旧怨", why), _peace_option(a, b, true)]
		"grief":
			text = "故友%s常坐的那把椅子还在。有人来问，是否把椅背上的纹章也一并收走。" % b.name
			opts = [_option("remember", "把纹章留在原处", "压力 -15，记下故友的名字"), _option("share", "把纹章送还故友的家人", "威望 +20")]
		"battle":
			text = "上次交锋留下的旗布已褪了色。%s遣人前来，想交换当日遗落的盾与旗。" % b.name
			opts = [wait, _option("thank", "把旗帜仔细叠好，交还使者", "对方好感五年内 +10"), fight]
	if x.kind in ["friend", "rival", "best", "nemesis"] and x.cause != "":
		text += "\n\n旧事  " + x.cause
	return {"id": "bonds_" + x.kind, "title": TITLES[x.kind], "text": text, "face": b.id, "history": "",
		"options": opts, "ctx": {"w": w, "me": a, "day": w.today, "letter": x, "events": []}}


func _reply(ctx: Dictionary, key: String) -> String:
	var x: Dictionary = ctx.letter
	if not letters.has(x) or not _valid(x) or x.owner != w.player:
		return "事情已经过去了"
	var a: Person = w.people[x.owner]
	var b: Person = w.people[x.who]
	var day := w.today
	var cost := int({"repair": 10, "return_gift": 10, "help": 12, "peace": COMPENSATION}.get(key, 0))
	if cost > 0 and a.gold < cost:
		return "金币不够"
	letters.erase(x)
	if x.kind not in ["inherit", "grief"] and (b.prisoner_of != "" or a.prisoner_of != "" or w.warfare.hostile(a.id, b.id)):
		return "如今已不便通信"
	var reason: String = TITLES[x.kind]
	match key:
		"pursue":
			var cause: String = "接下%s的旧怨" % w.people[x.dead].name
			if not a.rivals.has(b.id) and a.adult(day) and b.adult(day):
				offend(a, b, cause, day)
				w.dynasties.bad(a, b, cause, false)
			else:
				pair(a, b, "pursue", cause, day)
				if not a.adult(day) or not b.adult(day):
					vows.append({"owner": a.id, "who": b.id, "cause": cause})
					a.remember(b.id, "先人的旧怨", -20, day + 10 * YEAR, true)
			return cause
		"peace", "mediate":
			return _settle(a, b, day, key == "mediate")
		"oath":
			var oath := "立誓不共戴天" if x.kind == "rival" else "立誓彼此相助"
			if not deepen(a, b, oath):
				return "交情已变，未能立誓"
			return "与%s结为%s" % [b.name, a.bond(b.id)]
		"offend":
			if a.bond(b.id) != "":
				return "交情已变"
			offend(a, b, "当众嘲笑来信", day)
			w.dynasties.bad(a, b, "当众羞辱%s" % b.name, false)
			return "与%s结为仇敌" % b.name
		"repair", "labor":
			if key == "labor":
				a.add_stress(10)
			else:
				a.gold -= cost
			var act := "亲自召集工匠修复断桥" if key == "labor" else "出钱修复断桥"
			b.remember(a.id, act, 20, day + 5 * YEAR, true)
			note(a, b, "bridge", act, day)
			note(b, a, "helped", "得到修桥的援助", day)
			return "渡桥重新通行"
		"join", "return_gift", "inspect":
			if not make_friends(a, b, reason):
				return "交情已变，未能结交"
			if key == "inspect":
				a.add_stress(10)
			a.gold -= cost
			b.gold += cost
			return "与%s结为朋友" % b.name
		"thank":
			b.remember(a.id, "以礼相待", 10, day + 5 * YEAR, true)
			pair(a, b, "regard", "以礼相待", day)
			return "%s领了这份好意" % b.name
		"ease", "help":
			if not a.friends.has(b.id) or (key == "help" and a.best_friend != b.id):
				return "交情已变"
			a.gold -= cost
			b.gold += cost
			for person in [a, b]:
				person.add_stress(-15 if key == "help" else -12)
			pair(a, b, "comfort", "送粮解困" if key == "help" else "促膝叙旧", day)
			return "双方都宽心了些"
		"share":
			a.prestige += 20
			note(a, b, "share", "送还故友的纹章" if x.kind == "grief" else "奖赏守桥人", day)
			return "威望 +20"
		"remember":
			a.add_stress(-15)
			note(a, b, "remember", "留下故友的纹章", day)
			return "压力 -15"
	if x.kind == "inherit":
		a.add_stress(-10)
		note(a, b, "leave", "放下%s的旧怨" % w.people[x.dead].name, day)
		return "没有接下先人的旧怨"
	note(a, b, "leave", reason + "，未作答复", day)
	return "将信收起"
