class_name Factions
extends RefCounted
## 派系和造反 (第 11 块, 用户 2026-12-25 说「都按推荐」)。玩法照三代 (官方百科 Subjects 页的 Factions / Civil wars, County 页的 Popular Opinion),
## 威望按三代的四分之一; 百科没写的 (不满每月涨多少、谁想参加) 是我们定的。
## 封臣的派系三种: 争取少交 (三代是降王权, 我们换成合同)、独立、拥立。力量到八成, 不满就涨; 涨满了送最后通牒; 国王不答应就打内战 (打仗在 Warfare)。
## 农民: 国王直辖的地民心太低就聚起来闹, 答应就十年少交钱, 不答应就起义。

const KINDS := ["liberty", "independence", "claimant"]
const NAMES := {"liberty": "争取少交", "independence": "独立", "claimant": "拥立", "peasants": "农民"}
const WAR_CB := {"liberty": "f_liberty", "independence": "f_independence", "claimant": "f_claimant", "peasants": "peasants"}

const POWER_NEED := 0.8          # 力量到八成, 不满才涨 (照三代)
const DISCONTENT_BASE := 2.0     # 不满每月涨 (落) 多少: 2 + 离八成有多远 × 20, 最多 10 (我们定的)
const DISCONTENT_PER := 20.0
const DISCONTENT_MAX := 10.0
const PRESTIGE := {"liberty": 50.0, "independence": 40.0, "claimant": 0.0}   # 答应或者打输了, 国王丢的威望 (三代 200 / 150 的四分之一)
const YIELD_DREAD := 20.0        # 答应了, 恐惧 -20 (照三代)
const WIN_DREAD := 20.0          # 国王打赢了, 恐惧 +20
const OPINION_OUT := 80          # 好感到 80 就不参加 (照三代)
const FIRST_YEAR := 365          # 开局第一年电脑不拉派系
const TRUCE_YEARS := 5           # 闹过一次, 参加的人五年内不能再对他闹
const FORCE_YEARS := 10          # 用强把柄逼人参加, 十年不能退 (照三代)
const KING_HOOK_YEARS := 10      # 拥立成了, 参加的人攥着新国王一个弱把柄

const FRESH := 30.0              # 刚继位的国王, 封臣好感 -30, 六年里慢慢没了 (我们加的: 真实的造反多半在换国王的时候)
const FRESH_MONTHS := 72.0

# ---- 民心和农民 ----
const MOOD_BASE := 10.0          # 平常的民心
const MOOD_FAITH := -30.0        # 主人跟当地人信仰不同 (三代最多 -30)
const MOOD_CULTURE := -15.0      # 文化不同 (三代最多 -15)
const MOOD_DRIFT := 0.5          # 每月往基准走多少 (照三代)
const WAR_MONTHS := 6            # 进攻打了半年以后, 民心每月 -0.5, 打完慢慢回来 (照三代)
const WEARY_STEP := 0.5
const WEARY_MAX := 30.0
const MOOD_ANGRY := -20.0        # 民心到这么低, 农民才聚起来 (我们定的)
const PEASANT_YEARS := 5         # 开局五年以后才有 (照三代的平民派)
const PEASANT_RATE := 0.5        # 农民的不满涨得慢一半 (少一些)
const RELIEF_YEARS := 10         # 答应了: 十年里少交一半钱、民心 +50
const RELIEF_MOOD := 50.0
const CALM_MOOD := 20.0          # 国王打赢了: 十年民心 +20 (照三代)
const PEASANTS_PER_COUNTY := 300 # 一块地能聚起多少农民

const Accords := preload("res://scripts/accords.gd")
var accords: Accords
var w: World
var rng := RandomNumberGenerator.new()
var list: Array = []             # [{id, realm, kind, leader, members, claimant, discontent, forced, start, counties}]
var truces := {}                 # 人的 id -> 到哪天不能再闹
var next_id := 1
var off := false                 # 测试用: 关掉电脑自己拉派系


func _init(p_world: World) -> void:
	w = p_world
	accords = Accords.new(w)


# ---- 查 ----

func by_id(id: int) -> Dictionary:
	for f in list:
		if int(f.id) == id:
			return f
	return {}


## 针对这个国家的国王的派系
func against(realm_id: String) -> Array:
	return list.filter(func(f: Dictionary) -> bool: return f.realm == realm_id)


## 他参加的派系
func faction_of(pid: String) -> Dictionary:
	for f in list:
		if f.members.has(pid):
			return f
	return {}


func king_of(f: Dictionary) -> Person:
	return w.ruler(f.realm) if w.realms.has(f.realm) else null


## 这个人自己 (带他下面的人) 有多少兵
func troops(p: Person, memo := {}) -> float:
	var inc := w.income(p, memo)
	return float(inc.own_levy + inc.from_levy) + w.troops.worth(p)


## 力量 (照三代): 参加的人的兵 ÷ (国王自己的兵 + 没参加的封臣的兵)
func power(f: Dictionary, memo := {}) -> float:
	var k := king_of(f)
	if k == null:
		return 0.0
	if f.kind == "peasants":
		var rest := 0.0
		for c in w.lands_of(k):
			if not f.counties.has(c.id):
				rest += 1.0
		return float(f.counties.size()) / maxf(1.0, rest)  # 农民只数有几块地
	var mine := 0.0
	var theirs: float = w.income(k, memo).own_levy + float(w.realms[f.realm].get("special", 0)) + w.troops.worth(k)
	for v in w.vassals_of(k):
		if f.members.has(v.id):
			mine += troops(v, memo)
		else:
			theirs += troops(v, memo)
	return mine / maxf(1.0, theirs)


## 力量要到多少才敢闹 (国王的技能「铁腕」多两成)
func need(f: Dictionary) -> float:
	var k := king_of(f)
	return POWER_NEED + (k.mod("faction_need") if k != null and f.kind != "peasants" else 0.0)


## 不满每月变多少
func change(f: Dictionary, memo := {}) -> float:
	var gap := power(f, memo) - need(f)
	var v := minf(DISCONTENT_MAX, DISCONTENT_BASE + absf(gap) * DISCONTENT_PER)
	if f.kind == "peasants":
		v *= PEASANT_RATE
	elif gap >= 0.0 and king_of(f) != null and Church.holds(king_of(f), "legalism"):
		v *= 0.5  # 信条「法条」
	return v if gap >= 0.0 else -v


## 能不能对国王闹 (空 = 能)
func problem(v: Person, k: Person, f := {}) -> String:
	if not v.alive or v.realm != "" or w.liege_of(v) != k:
		return "不是%s的封臣" % k.name
	if not v.adult(w.today):
		return "还没成年"
	if v.prisoner_of != "":
		return "关在大牢里"
	if w.intrigue.held_by(v, k):
		return "%s攥着他的把柄" % k.name if v.id != w.player else "%s攥着你的把柄" % k.name
	if accords.bound_to(k,v):
		return "已有约在先，%s之后才能参加派系" % GameDate.text(int(accords.s.active[v.id].until))
	if int(truces.get(v.id, 0)) > w.today:
		return "刚闹过, 到 %d 年才能再闹" % GameDate.from_day(int(truces[v.id]))[0]
	if w.warfare.is_at_war(v.id):
		return "正在打仗"
	if v.id != w.player:
		if v.opinion_of(k).total >= OPINION_OUT:
			return "%s太喜欢%s了" % [v.name, k.name]
		if v.lovers.has(k.id) or v.spouse == k.id:
			return "他们是一家人" if v.spouse == k.id else "他们是情人"
	if v.fear_of(k) == 2 and (f.is_empty() or change(f) < 0.0):
		return "被%s吓坏了" % k.name
	return ""


## 这个国家里能拥立谁: 对王位有宣称的人 (他自己不是国王, 也不是别国的国王)
func claimants(realm_id: String) -> Array:
	var key := "realm:" + realm_id
	var k := w.ruler(realm_id)
	var result := []
	for q in w.living.values():
		if (q.claims.has(key) or q.weak_claims.has(key)) and _eligible(q, k):
			result.append(q)
	return result


func _eligible(q: Person, k: Person) -> bool:
	return q.alive and q != k and q.realm == "" and (not q.female or k.equal_rite()) and q.can_inherit() and q.adult(w.today) and w.home_realm(q) == k.realm


# ---- 参加、退出 ----

## 拉起一个派系 (已经有一样的就参加进去)
func create(v: Person, kind: String, claimant: String, day: int, events: Array) -> Dictionary:
	var k := w.liege_of(v)
	if k == null or k.realm == "":
		return {"ok": false, "text": "你不是国王的封臣"}
	var why := problem(v, k)
	if why != "":
		return {"ok": false, "text": why}
	if not faction_of(v.id).is_empty():
		return {"ok": false, "text": "已经在一个派系里了"}
	if kind == "claimant" and claimant == "":
		return {"ok": false, "text": "没有能拥立的人"}
	if kind == "liberty" and w.government(v) != "feudal":
		return {"ok": false, "text": "只有封建制能改合同"}
	if kind == "liberty" and v.contract == 0:
		return {"ok": false, "text": "合同已经是最少的了"}
	for f in against(k.realm):
		if f.kind == kind and f.claimant == claimant:
			return join(v, f, events)
	var made := {"id": next_id, "realm": k.realm, "kind": kind, "leader": v.id, "members": [v.id], "claimant": claimant,
			"discontent": 0.0, "forced": {}, "start": day, "counties": []}
	next_id += 1
	list.append(made)
	events.append({"type": "faction_new", "faction": made.id, "realm": made.realm, "kind": kind, "leader": v.id, "day": day})
	return {"ok": true, "text": "拉起了派系: " + label(made)}


func join(v: Person, f: Dictionary, events: Array) -> Dictionary:
	var k := king_of(f)
	var why := problem(v, k, f) if k != null else "国王不在了"
	if why == "" and f.kind == "peasants":
		why = "这是农民的事"
	if why == "" and f.kind == "liberty" and w.government(v) != "feudal":
		why = "只有封建制能改合同"
	if why == "" and f.kind == "liberty" and v.contract == 0:
		why = "合同已经是最少的了"
	if why != "":
		return {"ok": false, "text": why}
	if not faction_of(v.id).is_empty():
		return {"ok": false, "text": "已经在一个派系里了"}
	f.members.append(v.id)
	events.append({"type": "faction_join", "faction": f.id, "realm": f.realm, "person": v.id, "day": w.today})
	return {"ok": true, "text": "参加了派系: " + label(f)}


func leave(v: Person) -> Dictionary:
	var f := faction_of(v.id)
	if f.is_empty():
		return {"ok": false, "text": "不在派系里"}
	if int(f.forced.get(v.id, 0)) > w.today:
		return {"ok": false, "text": "被人攥着把柄逼进来的, 到 %d 年才能退" % GameDate.from_day(int(f.forced[v.id]))[0]}
	_drop(f, v.id)
	return {"ok": true, "text": "退出了派系"}


func _drop(f: Dictionary, pid: String) -> void:
	f.members.erase(pid)
	f.forced.erase(pid)
	if f.members.is_empty():
		list.erase(f)
	elif f.leader == pid:
		f.leader = _strongest(f)


func _strongest(f: Dictionary) -> String:
	var best: String = f.members[0]
	var best_v := -1.0
	for id in f.members:
		var v := troops(w.people[id])
		if v > best_v:
			best = id
			best_v = v
	return best


## 用强把柄逼一个封臣参加你的派系 (照三代: 十年不能退)
func force(m: Person, v: Person, day: int, events: Array) -> Dictionary:
	var f := faction_of(m.id)
	if f.is_empty():
		return {"ok": false, "text": "你不在派系里"}
	if not w.intrigue.hook_on(m, v).get("strong", false) or not w.intrigue.hook_ready(m, v, day):
		return {"ok": false, "text": "要有现在能用的强把柄"}
	var k := king_of(f)
	if k != null and accords.bound_to(k,v):
		return {"ok":false,"text":"他已承诺不参与派系"}
	if w.liege_of(v) != k or not v.adult(day) or v.prisoner_of != "":
		return {"ok": false, "text": "他参加不了"}
	var old := faction_of(v.id)
	if old == f:
		return {"ok": false, "text": "他已经在里面了"}
	if not old.is_empty():
		_drop(old, v.id)
	w.intrigue.use_hook(m, v, day)
	f.members.append(v.id)
	f.forced[v.id] = day + FORCE_YEARS * GameDate.YEAR_DAYS
	events.append({"type": "faction_join", "faction": f.id, "realm": f.realm, "person": v.id, "day": day})
	return {"ok": true, "text": "%s被你逼进了派系, 十年不能退" % v.name}


## 派系叫什么
func label(f: Dictionary) -> String:
	if f.kind == "claimant" and w.people.has(f.claimant):
		return "拥立%s" % w.people[f.claimant].name
	if f.kind == "peasants":
		return "%s的农民" % "、".join(f.counties.map(func(id: String) -> String: return w.by_id[id].name))
	return NAMES[f.kind]


## 要求国王做什么
func demand(f: Dictionary) -> String:
	match f.kind:
		"liberty":
			return "参加的 %d 个人合同都降一档" % f.members.size()
		"independence":
			return "%s各自独立" % "、".join(f.members.map(func(id: String) -> String: return w.people[id].name))
		"claimant":
			return "把王位让给%s" % w.people[f.claimant].name
	return "%s十年里少交一半钱" % "、".join(f.counties.map(func(id: String) -> String: return w.by_id[id].name))


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	accords.review(day,events)
	_moods(day)
	for f in list.duplicate():
		if list.has(f):
			_check(f, day, events)
	if not off and day - w.start_day >= FIRST_YEAR:
		_ai_vassals(day, events)
		_peasants(day, events)
	if not off:
		for f in list.duplicate():
			accords.think(f,day,events)
	# 同一轮里的派系共用兵力计算，最后通牒可能改变封地和战争状态。
	var memo := {}
	for f in list.duplicate():
		if not list.has(f):
			continue
		f.discontent = clampf(float(f.discontent) + change(f, memo), 0.0, 100.0)
		if f.discontent >= 100.0 and (f.leader == "" or f.leader != w.player):
			send(f, day, events)  # 玩家带头的自己决定什么时候送
			memo.clear()
	_ai_kings(day)
	for id in truces.keys():
		if int(truces[id]) <= day:
			truces.erase(id)


## 不够格的人退出, 没人了就散; 拥立的人不在了也散
func _check(f: Dictionary, day: int, _events: Array) -> void:
	var k := king_of(f)
	if k == null:
		list.erase(f)
		return
	if f.kind == "peasants":
		f.counties = f.counties.filter(func(id: String) -> bool: return w.by_id[id].lord == k.id and w.by_id[id].mood < 0.0 and w.by_id[id].occupier == "")
		if f.counties.is_empty() or not w.warfare.war_between(f.leader, k.id).is_empty():
			list.erase(f)
		return
	if f.kind == "claimant":
		var q: Person = w.people.get(f.claimant)
		var key: String = "realm:" + f.realm
		if q == null or not (q.claims.has(key) or q.weak_claims.has(key)) or not _eligible(q, k):
			list.erase(f)
			return
	for id in f.members.duplicate():
		var v: Person = w.people.get(id)
		var stuck: bool = int(f.forced.get(id, 0)) > day
		var out: bool = v == null or problem(v, k, f) != "" and not (stuck and v.alive and w.liege_of(v) == k and v.prisoner_of == "")
		if not out and not stuck and id != w.player:
			out = v.opinion_of(k).total >= 20 or (f.kind == "liberty" and (v.contract == 0 or w.government(v) != "feudal"))  # 国王讨好了他, 他就不闹了
		if out:
			_drop(f, id)


## 电脑的封臣想不想闹 (我们定的): 对国王好感是负的才想; 野心大的更想, 知足、怯懦的少想, 怕国王的少想
func want(v: Person, k: Person) -> float:
	var o: int = v.opinion_of(k).total
	if o >= 0:
		return 0.0
	var s := float(-o)
	for t in [["ambitious", 20.0], ["vengeful", 10.0], ["brave", 5.0], ["content", -20.0], ["craven", -25.0], ["patient", -5.0]]:
		if v.has_trait(t[0]):
			s += t[1]
	if v.fear_of(k) == 1:
		s -= 25.0
	s -= k.mod("calm_vassals")
	return maxf(0.0, s)


func _ai_vassals(day: int, events: Array) -> void:
	for rid in w.realm_order.duplicate():
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		var candidates: Variant = null
		for v in w.vassals_of(k):
			if v.id == w.player:
				continue
			var s := want(v, k)
			if s <= 0.0 or rng.randf() >= minf(0.25, s / 250.0) or problem(v, k) != "" or not faction_of(v.id).is_empty():
				continue
			if candidates == null:
				candidates = claimants(rid)
			var kind := _pick_kind(v, k, rid, candidates)
			if kind[0] != "":
				create(v, kind[0], kind[1], day, events)


## 挑哪一种: 有更喜欢的人能拥立就拥立; 文化不同、或者地不在国王那个王国里的想独立; 不然争取少交。已经有派系的多半跟着去
func _pick_kind(v: Person, k: Person, rid: String, candidates: Array) -> Array:
	var odds := []   # [[种类, 拥立谁], 分数]
	if v.contract > 0 and w.government(v) == "feudal":
		odds.append([["liberty", ""], 2.0 + v.contract])
	var ls := w.lands_of(v)
	var away: bool = not ls.is_empty() and w.kingdom_of(ls[0]).id != w.realm_kingdom(rid)
	odds.append([["independence", ""], (1.0 + (3.0 if v.culture != k.culture else 0.0) + (2.0 if away else 0.0)) * (0.3 if k.mod("loyal") != 0.0 else 1.0)])
	var opinion: int = v.opinion_of(k).total if not candidates.is_empty() else 0
	for q in candidates:
		var more: int = (100 if q == v else v.opinion_of(q).total) - opinion
		if more > 20:
			odds.append([["claimant", q.id], 1.0 + more / 40.0])
	for f in against(rid):
		for o in odds:
			if f.kind == o[0][0] and f.claimant == o[0][1]:
				o[1] += 3.0 * f.members.size()
	var total := 0.0
	for o in odds:
		total += o[1]
	var roll := rng.randf() * total
	for o in odds:
		roll -= o[1]
		if roll <= 0.0:
			return o[0]
	return ["", ""]


## 电脑的国王看到派系要闹事了, 给最不高兴的人送礼
func _ai_kings(day: int) -> void:
	for f in list:
		var k := king_of(f)
		if f.kind == "peasants" or k == null or k.id == w.player or float(f.discontent) < 40.0 or k.gold < Feudal.GIFT * 1.5 or rng.randf() >= 1.0 / 6.0:
			continue
		var worst: Person = null
		for id in f.members:
			var v: Person = w.people[id]
			if worst == null or v.opinion_of(k).total < worst.opinion_of(k).total:
				worst = v
		if worst != null:
			w.gift(k, worst, day)


## 国王没理由关人: 已经够强的派系马上送最后通牒 (照三代)
func on_unjust_arrest(k: Person, day: int, events: Array) -> void:
	if k.realm == "":
		return
	for f in against(k.realm).duplicate():
		if list.has(f) and f.kind != "peasants" and f.leader != w.player and power(f) >= need(f):
			send(f, day, events)


# ---- 最后通牒 ----

## 送最后通牒: 国王是玩家就弹窗问, 电脑自己决定
func send(f: Dictionary, day: int, events: Array) -> Dictionary:
	var k := king_of(f)
	if k == null:
		list.erase(f)
		return {"ok": false, "text": "国王不在了"}
	if k.id == w.player:
		if f.get("sent", false):
			refuse(f, day, events)  # 送过了, 过了一个月还没答应
			return {"ok": true, "text": ""}
		f.sent = true
		events.append({"type": "ultimatum", "faction": f.id, "realm": f.realm, "day": day})
		return {"ok": true, "text": "送去了最后通牒"}
	if rng.randf() < yield_chance(f):
		accept(f, day, events)
		return {"ok": true, "text": "%s答应了" % k.name}
	refuse(f, day, events)
	return {"ok": true, "text": "%s不答应, 打起来了" % k.name}


## 电脑的国王答应的机会 (我们定的): 看力量差多少、性格; 要王位的几乎不答应
func yield_chance(f: Dictionary) -> float:
	var k := king_of(f)
	var v: float = {"liberty": 0.5, "independence": 0.15, "claimant": 0.03, "peasants": 0.5}[f.kind] + (power(f) - 1.0) * 0.3
	for t in [["craven", 0.3], ["content", 0.1], ["compassionate", 0.1], ["brave", -0.15], ["arrogant", -0.2], ["stubborn", -0.2], ["wrathful", -0.15]]:
		if k.has_trait(t[0]):
			v += t[1]
	return clampf(v, 0.0, 0.95 if f.kind != "claimant" else 0.25)


func accept(f: Dictionary, day: int, events: Array) -> void:
	var k := king_of(f)
	list.erase(f)
	if k == null:
		return
	k.dread = maxf(0.0, k.dread - YIELD_DREAD)
	events.append({"type": "faction_end", "faction": f, "result": "yield", "king": k.id, "day": day})
	enforce(f, k, day, events)


func refuse(f: Dictionary, day: int, events: Array) -> void:
	var k := king_of(f)
	list.erase(f)
	if k == null:
		return
	if f.kind == "peasants":
		_uprising(f, k, day, events)
		return
	var members: Array = f.members.filter(func(id: String) -> bool: return w.people[id].alive and w.liege_of(w.people[id]) == k)
	if members.is_empty():
		return
	f.members = members
	if not members.has(f.leader):
		f.leader = _strongest(f)
	w.warfare.start_revolt(f, k, day, events)


## 照派系的要求办 (国王答应了, 或者打输了)
func enforce(f: Dictionary, k: Person, day: int, events: Array) -> void:
	k.prestige -= PRESTIGE.get(f.kind, 0.0)
	var until := day + TRUCE_YEARS * GameDate.YEAR_DAYS
	for id in f.members:
		truces[id] = until
	match f.kind:
		"liberty":
			for id in f.members:
				var v: Person = w.people[id]
				if v.alive and w.liege_of(v) == k:
					v.contract = maxi(0, v.contract - 1)
		"independence":
			for id in f.members:
				var v: Person = w.people[id]
				if v.alive and v.realm == "" and v.liege_realm == f.realm and w.is_landed(v):
					w.make_independent(v, day, events)
		"claimant":
			var q: Person = w.people.get(f.claimant)
			if q == null or not q.alive or not w.realms.has(f.realm) or w.ruler(f.realm) != k:
				return
			var leader: Person = w.people[f.leader]
			q.claims.erase("realm:" + f.realm)
			q.weak_claims.erase("realm:" + f.realm)
			w.crown_claimant(f.realm, q, leader, day, events)
			for id in f.members:
				var v: Person = w.people[id]
				if v != q and v.alive and not w.intrigue.hook_on(v, q).get("strong", false):
					v.hooks[q.id] = {"strong": false, "used": -100000, "secret": ["", "", 0], "until": day + KING_HOOK_YEARS * GameDate.YEAR_DAYS}
		"peasants":
			for id in f.counties:
				relieve(w.by_id[id], RELIEF_MOOD, true, day)


## 内战打完了 (Warfare 叫的)。国王赢: 都关起来, 收回他们的地不算暴政; 平局: 都算有罪
func war_over(f: Dictionary, k: Person, result: String, day: int, events: Array) -> void:
	var until := day + Feudal.CRIME_YEARS * GameDate.YEAR_DAYS
	if result == "attacker":
		enforce(f, k, day, events)
		return
	for id in f.members:
		truces[id] = day + TRUCE_YEARS * GameDate.YEAR_DAYS
		var v: Person = w.people[id]
		if not v.alive or result not in ["defender", "white"]:
			continue
		v.crimes["造反"] = until
		if result == "defender" and k.alive and v.realm == "":
			v.prisoner_of = k.id
			v.dungeon = false
			v.betrothed = ""
	if result == "defender":
		k.dread = minf(100.0, k.dread + WIN_DREAD * World.dread_rate(k))


# ---- 民心 ----

## 当地人的民心往哪里走: {total, parts}
func mood_base(c: Dictionary) -> Dictionary:
	var lord: Person = w.people[c.lord]
	var parts := [["平常", MOOD_BASE]]
	if Rites.apart(lord.own_rite(), c.rite):
		parts.append(["%s跟当地人信仰不同" % lord.name, MOOD_FAITH])
	if lord.culture != c.folk:
		var far := roundf(MOOD_CULTURE * w.cultures.mood_share(lord, c.folk))  # 接纳度高的、会说当地话的扣得少 (第 14 块)
		if far != 0.0:
			parts.append(["%s跟当地人文化不同" % lord.name, far])
	if w.cultures.ting_mood(lord) > 0.0:
		parts.append(["传统「庭会」", w.cultures.ting_mood(lord)])
	if Church.holds(lord, "pacifism"):
		parts.append(["信条「和平」", 10])
	if c.places.size() > 0:  # 第 15 块: 教堂、钟楼, 聚落大了难管, 缺粮食
		if float(c.out.get("mood", 0.0)) != 0.0:
			parts.append(["区和楼", float(c.out.mood)])
		var big := 0
		for p in c.places:
			big += Land.MOOD[Land.level(p)]
		if big != 0:
			parts.append(["聚落大, 人多", big])
		var short := w.land.hungry(c)
		if short > 0.5:
			parts.append(["缺粮食", -roundf(short * 0.1)])
	if lord.mod("mood") != 0.0:
		parts.append(["%s的技能、文化和传承" % lord.name, lord.mod("mood")])
	var tired: float = w.realms[c.holder].get("weary", 0.0) if w.realms.has(c.holder) else 0.0
	if tired >= 1.0:
		parts.append(["在外面打了太久的仗", -tired])
	if int(w.activities.roam.welcome.get(c.id, 0)) > w.today:
		parts.append(["沿途施惠", 20.0])
	if int(c.get("mood_until", 0)) > w.today:
		parts.append(["得了安抚", float(c.mood_bonus)])
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": clampf(total, -100.0, 100.0), "parts": parts}


func relieve(c: Dictionary, mood: float, less_tax: bool, day: int) -> void:
	c.mood_bonus = mood
	c.mood_until = day + RELIEF_YEARS * GameDate.YEAR_DAYS
	if less_tax:
		c.relief_until = c.mood_until
	c.mood = maxf(float(c.mood), 0.0)


func _moods(day: int) -> void:
	for rid in w.realms:
		var r: Dictionary = w.realms[rid]
		var long_war: bool = not Church.holds(w.people[r.ruler_id], "warmonger") and w.warfare.wars.any(func(war: Dictionary) -> bool: return war.attacker == r.ruler_id and int(war.months) > WAR_MONTHS)
		r.weary = clampf(float(r.get("weary", 0.0)) + (WEARY_STEP if long_war else -WEARY_STEP), 0.0, WEARY_MAX)
	for c in w.counties:
		c.mood = move_toward(float(c.mood), mood_base(c).total, MOOD_DRIFT)


## 国王直辖的地民心太低, 农民聚起来
func _peasants(day: int, events: Array) -> void:
	if day - w.start_day < PEASANT_YEARS * GameDate.YEAR_DAYS:
		return
	for rid in w.realm_order.duplicate():
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		var angry := w.lands_of(k).filter(func(c: Dictionary) -> bool: return float(c.mood) <= MOOD_ANGRY and c.occupier == "" and int(c.get("mood_until", 0)) <= day)
		if angry.is_empty():
			continue
		var ids: Array = angry.map(func(c: Dictionary) -> String: return c.id)
		var now := against(rid).filter(func(f: Dictionary) -> bool: return f.kind == "peasants")
		if not now.is_empty():
			for id in ids:
				if not now[0].counties.has(id):
					now[0].counties.append(id)
			continue
		if w.warfare.wars_of(k.id).any(func(war: Dictionary) -> bool: return war.cb == "peasants"):
			continue
		var f := {"id": next_id, "realm": rid, "kind": "peasants", "leader": "", "members": [], "claimant": "", "discontent": 0.0,
				"forced": {}, "start": day, "counties": ids}
		next_id += 1
		list.append(f)
		events.append({"type": "faction_new", "faction": f.id, "realm": rid, "kind": "peasants", "leader": "", "day": day})


## 国王不答应, 农民起义: 出来一个带头的人, 每块地聚起 300 人
func _uprising(f: Dictionary, k: Person, day: int, events: Array) -> void:
	var c: Dictionary = w.by_id[f.counties[0]]
	var head := w.make_noble(c.folk, false, rng.randi_range(25, 45), day, c.rite)
	head.rank = ""
	head.liege_realm = ""
	w._register(head)
	f.leader = head.id
	w.warfare.start_uprising(f, k, head, PEASANTS_PER_COUNTY * f.counties.size(), day, events)


## 起义打完了。农民赢: 信仰、文化跟国王不一样的地独立, 不然照他们的要求办; 国王赢: 带头的关起来, 那里十年民心 +20
func uprising_over(f: Dictionary, k: Person, head: Person, result: String, day: int, events: Array) -> void:
	match result:
		"attacker":
			var mine: Array = f.counties.filter(func(id: String) -> bool: return w.by_id[id].holder == f.realm)
			var foreign: Array = mine.filter(func(id: String) -> bool: return w.by_id[id].folk != k.culture or Rites.apart(k.own_rite(), w.by_id[id].rite))
			k.prestige -= PRESTIGE.independence
			if foreign.is_empty() or not head.alive:
				for id in mine:
					relieve(w.by_id[id], RELIEF_MOOD, true, day)
				return
			head.liege_realm = f.realm
			head.rank = "noble"
			for id in foreign:
				w.by_id[id].lord = head.id
				w.by_id[id].occupier = ""
				relieve(w.by_id[id], RELIEF_MOOD, false, day)
			w._feudal_dirty = true
			var left := w.counties_of(f.realm).filter(func(x: Dictionary) -> bool: return x.lord == k.id)
			if not left.is_empty():
				w.realms[f.realm].capital = left[0].id if w.by_id[w.realms[f.realm].capital].lord != k.id else w.realms[f.realm].capital
			w.make_independent(head, day, events)
		"defender":
			for id in f.counties:
				relieve(w.by_id[id], CALM_MOOD, false, day)
			k.dread = minf(100.0, k.dread + WIN_DREAD * World.dread_rate(k))
			if head.alive:
				head.prisoner_of = k.id
				head.crimes["造反"] = day + Feudal.CRIME_YEARS * GameDate.YEAR_DAYS
		_:
			for id in f.counties:
				relieve(w.by_id[id], CALM_MOOD, false, day)


# ---- 有人死了 ----

func on_death(p: Person, heir: Person) -> void:
	truces.erase(p.id)
	for f in list.duplicate():
		if not f.members.has(p.id):
			continue
		# 接他班的人对国王好感也是负的, 就接着闹
		var k := king_of(f)
		if heir != null and k != null and heir != k and heir.realm == "" and faction_of(heir.id).is_empty() and w.liege_of(heir) == k and heir.id != w.player \
				and heir.adult(w.today) and not accords.bound_to(k,heir) and heir.opinion_of(k).total < 0:
			f.members[f.members.find(p.id)] = heir.id
			if f.leader == p.id:
				f.leader = heir.id
		else:
			_drop(f, p.id)


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"accords": accords.s, "list": list, "truces": truces, "next_id": next_id, "seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	accords.restore(d.get("accords",{}))
	list = d.get("list", []).filter(func(f: Dictionary) -> bool:
		# 旧存档里还没起兵的减税派系，在不使用合同的政府下解散。
		return f.kind != "liberty" or not w.realms.has(f.realm) or w.realms[f.realm].government == "feudal")
	for f in list:
		f.id = int(f.id)
		f.start = int(f.start)
	truces = d.get("truces", {})
	next_id = int(d.get("next_id", 1))
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
