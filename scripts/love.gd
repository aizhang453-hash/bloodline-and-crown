class_name Love
extends RefCounted
## 勾引、情人、私生子、避孕 (第 12 块里先做的一部分, 用户 2026-12-25 定的)。
## 玩法和数字照三代 (官方百科 Schemes / Character / Traits / Hooks / Interactions / Doctrines); 百科没写的 (成功率、怀孕机会) 是我们定的。
## 勾引是一种个人阴谋 (过程在 Intrigue), 成了变情人。情人记在两个人的 Person.lovers 里, 偷情是两个人各自的一个秘密 (Person.secrets, 类型 lover)。
## 有丈夫的女人跟情人生的, 大家以为是丈夫的 (father 写丈夫, real_father 写情人), 母亲多一个秘密 (类型 child)。
## 没结婚的女人生的是私生子: 父亲认了才写进 father。能不能继承按史料 (用户选的): 爱尔兰、威尔士、北欧人父亲认了就能, 别的地方要立为合法。

const AGE := 18                  # 勾引、情人: 两个人都要满 18 岁 (固定的)

# ---- 勾引 ----
const DAYS := 90.0               # 90 天 - 你的密谋每点 2 天, 最少 30 天 (我们定的, 跟拉拢一样)
const DAYS_PER_SKILL := 2.0
const DAYS_MIN := 30.0
const DAYS_LUSTFUL := -10.0      # 照三代
const DAYS_CHASTE := 40.0
const BASE := 20.0               # 成功率 (我们定的): 20 + 密谋 ×2 + 对方好感的一半 (长相算在好感里), 再看下面这些
const PER_SKILL := 2.0
const LUSTFUL := 20.0
const CHASTE := -30.0
const MARRIED := -10.0           # 对方结了婚; 喜欢配偶的再减好感的一半
const HIGHER := -10.0            # 对方身份比你高
const FAIL_OPINION := -10        # 没成 (照三代): 40% 好感 -10, 20% 坏名声, 20% 两样都有, 20% 没事
const FAIL_YEARS := 5

# ---- 情人 (照三代) ----
const OPINION := 60
const FERTILITY := 1.25
const FIRST_CONCEPTION := 0.3    # 刚成的时候怀上的机会 (三代写「很高」没写数字, 我们定的), 再乘两个人的系数
const DEATH_STRESS := 10.0
const BREAK_OPINION := -30
const BREAK_YEARS := 10
const BREAK_STRESS := 20.0       # 好色、仁慈的人甩了情人
const AVOID := 0.1               # 避孕: 怀上的机会降到十分之一 (三代没有, 用户要的)

# ---- 秘密 ----
const PRESTIGE := {"crime": 50.0, "shame": 25.0}   # 传出去丢的威望 (我们定的)
const SPOUSE_OPINION := -40      # 配偶知道了 (我们定的)
const SPOUSE_YEARS := 10
const WEAK_HOOK_YEARS := 10      # 丢人的秘密换弱把柄, 十年 (照三代)

# ---- 私生子 ----
const LEGIT_COST := 150.0        # 立为合法 (照三代)
const LEGIT_STRESS := 20.0       # 傲慢的人

var w: World
var rng := RandomNumberGenerator.new()   # 自己的随机数, 不打乱别处的


func _init(p_world: World) -> void:
	w = p_world


# ---- 能不能勾引 ----

## 空 = 能
func problem(p: Person, t: Person) -> String:
	if p.age(w.today) < AGE or t.age(w.today) < AGE:
		return "两个人都要满 %d 岁" % AGE
	if p.female == t.female:
		return "要一男一女"
	for x in [p, t]:
		if x.prisoner_of != "":
			return "%s关在大牢里" % x.name
		if x.clergy:
			return "%s是修士" % x.name
		if x.has_trait("eunuch") or x.has_trait("beardless_eunuch"):
			return "%s是阉人" % x.name
	if w.wives_of(p).has(t):
		return "你们是夫妻"
	if p.concubines.has(t.id) or p.concubine_of == t.id:
		return "你们已经在一起过"
	if p.lovers.has(t.id):
		return "已经是情人了"
	if close_kin(p, t):
		return "你们是近亲"
	for x in [p, t]:
		if x.celibate:
			return "%s守贞" % x.name
	if p.scheme_blocked.has("seduce:" + t.id):
		return "勾引过没成, 不能再勾引了"
	return ""


## 近亲: 直系、兄弟姐妹、叔侄这一辈 (算上没公开的亲生父亲)
func close_kin(a: Person, b: Person) -> bool:
	if Marriage.kin_forbidden("norse", Marriage.nearest_common(w, a, b)):
		return true
	return secret_kin(a, b)


## 没公开的血缘: 亲生父女、同一个亲生父亲
static func secret_kin(a: Person, b: Person) -> bool:
	if a.real_father == "" and b.real_father == "":
		return false
	if a.real_father == b.id or b.real_father == a.id:
		return true
	var fa := a.real_father if a.real_father != "" else a.father
	var fb := b.real_father if b.real_father != "" else b.father
	return fa != "" and fa == fb


## 要多少天
func days(p: Person) -> float:
	var v := maxf(DAYS_MIN, DAYS - DAYS_PER_SKILL * p.skill("intrigue", w.today))
	if p.has_trait("lustful"):
		v += DAYS_LUSTFUL
	if p.has_trait("chaste"):
		v += DAYS_CHASTE
	return maxf(15.0, v - p.mod("seduce_days") - p.mod("personal_days"))


## 成的机会 → {total, parts}
func chance(p: Person, t: Person) -> Dictionary:
	var sk := p.skill("intrigue", w.today)
	var parts := [["本来", BASE], ["你的密谋 %d" % sk, sk * PER_SKILL]]
	var op: int = t.opinion_of(p).total
	if op != 0:
		parts.append(["%s对你的好感 %+d" % [t.name, op], op / 2.0])
	if t.has_trait("lustful"):
		parts.append(["%s好色" % t.name, LUSTFUL])
	if t.has_trait("chaste"):
		parts.append(["%s贞洁" % t.name, CHASTE])
	var s := t.living_spouse()
	if s != null and p.mod("seduce_married") == 0.0:
		parts.append(["%s结了婚" % t.name, MARRIED])
		var love := int(t.opinion_of(s).total)
		if love > 0:
			parts.append(["喜欢%s" % s.name, -love / 2.0])
	if w.intrigue._rank(t) > w.intrigue._rank(p) and p.mod("seduce_rank") == 0.0:
		parts.append(["%s身份比你高" % t.name, HIGHER])
	if p.mod("seduce") != 0.0:
		parts.append(["技能", p.mod("seduce")])
	if p.mod("seduce_home") != 0.0 and w.home_realm(t) != "" and w.home_realm(t) == w.realm_of_person(p):
		parts.append(["近水楼台", p.mod("seduce_home")])
	parts.append_array(w.lifestyle.personal_parts(p, t))
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": clampf(total, 5.0, 95.0), "parts": parts}


# ---- 勾引的结果 ----

## 时间到了: 勾引玩家的话弹窗问 (界面回答后调 begin 或者 refuse), 别的掷一次
func finish(p: Person, t: Person, day: int, events: Array) -> void:
	if problem(p, t) != "":
		return
	if t.id == w.player:
		events.append({"type": "seduce_ask", "owner": p.id, "target": t.id, "day": day})
		return
	if rng.randf() * 100.0 < chance(p, t).total:
		begin(p, t, day, events)
		events.append({"type": "seduce", "owner": p.id, "target": t.id, "ok": true, "text": "", "day": day})
		return
	p.scheme_blocked.append("seduce:" + t.id)
	var roll := rng.randf() if p.mod("seduce_safe") == 0.0 else 0.99  # 技能「全身而退」
	var angry := roll < 0.4 or (roll >= 0.6 and roll < 0.8)
	var shamed := roll >= 0.4 and roll < 0.8
	var bits := []
	if angry:
		t.remember(p.id, "勾引过我", FAIL_OPINION, day + FAIL_YEARS * GameDate.YEAR_DAYS, true)
		bits.append("%s好感 %d" % [t.name, FAIL_OPINION])
	if shamed:
		bits.append("传出了坏名声「%s」" % Traits.get_trait(shame(p)).name)
	events.append({"type": "seduce", "owner": p.id, "target": t.id, "ok": false, "text": "、".join(bits), "day": day})


## 玩家回绝了
func refuse(p: Person, t: Person) -> void:
	p.scheme_blocked.append("seduce:" + t.id)


## 两个人成了情人
func begin(a: Person, b: Person, day: int, _events: Array) -> void:
	if a.lovers.has(b.id):
		return
	a.lovers.append(b.id)
	b.lovers.append(a.id)
	for pair in [[a, b], [b, a]]:
		if _affair(pair[0], pair[1]).is_empty():
			w.intrigue._add_secret(pair[0], "lover", pair[1], day, [])
	var woman := a if a.female else b
	if woman.pregnant.is_empty():
		_roll(woman, b if woman == a else a, FIRST_CONCEPTION, day)


## 分手 (照三代): 本来喜欢你的人好感 -30, 好色、仁慈的人自己压力 +20
func break_up(p: Person, t: Person, day: int) -> Dictionary:
	if not p.lovers.has(t.id):
		return {"ok": false, "text": "你们不是情人"}
	var liked: bool = t.opinion_of(p).total - OPINION > 0
	p.lovers.erase(t.id)
	t.lovers.erase(p.id)
	var text := "你跟%s分手了" % t.name
	if liked:
		t.remember(p.id, "甩了我", BREAK_OPINION, day + BREAK_YEARS * GameDate.YEAR_DAYS, true)
		text += ", %s好感 %d" % ["她" if t.female else "他", BREAK_OPINION]
	if p.has_trait("lustful") or p.has_trait("compassionate"):
		p.add_stress(BREAK_STRESS)
		text += ", 你压力 +%d" % int(p.stress_gain(BREAK_STRESS))
	return {"ok": true, "text": text}


## 出家了: 跟情人都断了 (谁也不怪谁)
func part_all(p: Person) -> void:
	for id in p.lovers:
		if w.people.has(id):
			w.people[id].lovers.erase(p.id)
	p.lovers = []


## 情人结婚了: 不再是偷情, 没传出去的秘密也没了 (照三代)
func on_marry(a: Person, b: Person) -> void:
	for pair in [[a, b], [b, a]]:
		var x: Person = pair[0]
		var other: String = pair[1].id
		x.lovers.erase(other)
		x.secrets = x.secrets.filter(func(s: Dictionary) -> bool: return s.type != "lover" or s.target != other or s.exposed)


func on_death(p: Person) -> void:
	for id in p.lovers:
		if w.people.has(id) and w.people[id].alive:
			w.people[id].lovers.erase(p.id)
			w.people[id].add_stress(DEATH_STRESS)
	p.lovers = []


# ---- 避孕 ----

func avoiding(a: Person, b: Person) -> bool:
	return a.avoid.has(b.id) or b.avoid.has(a.id)


func toggle_avoid(p: Person, t: Person) -> Dictionary:
	if p.avoid.has(t.id):
		p.avoid.erase(t.id)
		return {"ok": true, "text": "跟%s不避孕了" % t.name}
	p.avoid.append(t.id)
	return {"ok": true, "text": "跟%s避孕, 怀孕的机会降到十分之一" % t.name}


func avoid_factor(a: Person, b: Person) -> float:
	return AVOID if avoiding(a, b) else 1.0


# ---- 怀孕、生孩子 ----

## 跟情人怀上 (World 每个月先算丈夫, 没怀上再算情人)
func conceive(woman: Person, day: int) -> void:
	for id in woman.lovers:
		var m: Person = w.people.get(id)
		if m != null and m.alive and m.prisoner_of == "" and woman.prisoner_of == "" and _roll(woman, m, World.CONCEPTION * FERTILITY, day):
			return


func _roll(woman: Person, man: Person, base: float, day: int) -> bool:
	if day - woman.last_birth < World.AFTER_BIRTH_DAYS:
		return false
	if rng.randf() >= base * woman.fertility(day) * man.fertility(day) * avoid_factor(woman, man):
		return false
	var h := w.partner_of(woman)
	woman.pregnant = {"father": man.id, "due": day + World.PREGNANCY_DAYS + rng.randi_range(-10, 10), "lover": true, "husband": h.id if h != null else ""}
	return true


## 情人的孩子生下来: 有丈夫的算丈夫的 (秘密), 没有丈夫的是私生子
func child_born(mother: Person, blood: Person, husband: Person, day: int, events: Array) -> Person:
	if husband != null:
		var kid := w._new_child(husband, mother, day, -1, blood)
		w.intrigue._add_secret(mother, "child", kid, day, [])
		if w.player != "" and (blood.id == w.player or mother.id == w.player):
			events.append({"type": "secret_child", "child": kid.id, "mother": mother.id, "father": blood.id, "day": day})
		return kid
	var baby := w._new_child(null, mother, day, -1, blood)
	baby.traits.append("bastard")
	baby.acknowledged = w.is_landed(mother)  # 女统治者自己的孩子, 不用谁来认
	if blood.alive and not baby.acknowledged:
		if blood.id == w.player:
			# 双胞胎只问一次
			if not events.is_empty() and events[-1].type == "child_ask" and events[-1].mother == mother.id and int(events[-1].day) == day:
				events[-1].children.append(baby.id)
			else:
				events.append({"type": "child_ask", "children": [baby.id], "father": blood.id, "mother": mother.id, "day": day})
		elif rng.randf() < _claim_chance(blood):
			acknowledge(blood, baby, day)
	return baby


## 电脑认不认 (我们定的): 私生子能继承的地方多半认, 别的地方看结没结婚、性格
func _claim_chance(p: Person) -> float:
	var v := 0.9 if custom(p.culture, p.homeland) else (0.4 if p.married() else 0.7)
	for t in [["honest", 0.3], ["compassionate", 0.3], ["just", 0.2], ["callous", -0.2], ["arrogant", -0.2]]:
		if p.has_trait(t[0]):
			v += t[1]
	return clampf(v, 0.05, 1.0)


## 父亲认了: 孩子算他家族的人, 照他的规矩看能不能继承; 他的配偶知道了
func acknowledge(father: Person, child: Person, day: int) -> Dictionary:
	if child.real_father != father.id or child.father != "":
		return {"ok": false, "text": "这不是能认的孩子"}
	child.father = father.id
	child.real_father = ""
	child.acknowledged = true
	child.culture = father.culture
	child.homeland = father.homeland
	child.rite = father.own_rite()
	if father.house != "":
		child.house = father.house
	if father.rank != "":
		child.rank = "noble"
	w.ancestor_cache = {}
	w._link_child(father.id, child.id)
	w._house_dirty = true
	w._kin_dirty = true
	var text := "%s认了%s" % [father.name, child.name]
	for s in w.wives_of(father):
		s.remember(father.id, "跟别人生了孩子", SPOUSE_OPINION, day + SPOUSE_YEARS * GameDate.YEAR_DAYS, true)
		text += ", %s好感 %d" % [s.name, SPOUSE_OPINION]
	return {"ok": true, "text": text}


# ---- 私生子能不能继承 ----

## 当地的习惯: 父亲认了就能继承 (用户选的「按史料」): 爱尔兰古法认了的孩子都有份, 威尔士法父亲认了的一样分,
## 挪威 13 世纪以前国王的儿子都能继承。查不到的地方照三代
static func custom(culture: String, homeland: String) -> bool:
	if Marriage.NORSE.has(culture):
		return true
	return (culture == "gaelic" and homeland == "ireland") or (culture == "welsh" and homeland == "wales")


static func can_inherit(p: Person) -> bool:
	if not p.has_trait("bastard"):
		return true
	var rule := Rites.rule(p.own_rite(), "bastard")
	return p.acknowledged and rule != "never" and (rule == "none" or custom(p.culture, p.homeland))


## 能不能把他立为合法 (空 = 能; 照三代: 他的父母, 或者他家族里当国王的)
func legit_problem(p: Person, child: Person) -> String:
	if not child.has_trait("bastard"):
		return "他不是私生子"
	if Rites.rule(p.own_rite(), "bastard") == "never":
		return "你的教派不准"
	if child.house == "" or child.house != p.house:
		return "他不是你家族的人"
	if child.father != p.id and child.mother != p.id and p.realm == "" and w.dynasties.house_head(p.house) != p:
		return "要他的父母、家长或者家族里的国王来定"
	if p.prestige < LEGIT_COST:
		return "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(LEGIT_COST)]
	return ""


func legitimize(p: Person, child: Person) -> Dictionary:
	var why := legit_problem(p, child)
	if why != "":
		return {"ok": false, "text": why}
	p.prestige -= LEGIT_COST
	child.traits.erase("bastard")
	child.traits.append("legitimized")
	var text := "%s立为合法了, 能继承" % child.name
	if p.has_trait("arrogant"):
		p.add_stress(LEGIT_STRESS)
		text += ", 你压力 +%d" % int(p.stress_gain(LEGIT_STRESS))
	return {"ok": true, "text": text}


# ---- 秘密 ----

## 这种事在他的信仰里多严重 (照三代): "crime" 犯罪、"shame" 丢人。基督徒男人偷情是丢人, 女人是犯罪; 北欧旧神男女都是犯罪
static func severity(p: Person, type: String) -> String:
	if type != "lover":
		return "shame"
	return "crime" if p.female or p.faith() == "norse" else "shame"


## p 跟 t 的偷情秘密 (没传出去的)
func _affair(p: Person, t: Person) -> Dictionary:
	for s in p.secrets:
		if s.type == "lover" and s.target == t.id and not s.exposed:
			return s
	return {}


## 坏名声: 结了婚的「通奸」, 没结婚的「私通」。返回特点的 id
func shame(p: Person) -> String:
	var t := "adulterer" if p.married() else "fornicator"
	if not p.has_trait(t):
		p.traits.append(t)
	return t


## 这个秘密里的另一个人 (情人、亲生父亲、孩子自己): 不会拿它揭发、勒索
func involved(p: Person, sec: Dictionary) -> bool:
	if sec.type == "lover":
		return sec.target == p.id
	if sec.type == "child":
		var kid: Person = w.people.get(sec.target)
		return kid != null and (kid == p or kid.real_father == p.id)
	return false


## 偷情传出去: 两个人都得坏名声、丢威望, 算犯罪的能关; 配偶记恨。返回说了什么
func expose_affair(owner: Person, sec: Dictionary, day: int) -> String:
	var other: Person = w.people.get(sec.target)
	var bits := []
	for p in [owner, other]:
		if p == null or not p.alive:
			continue
		var level := severity(p, "lover")
		p.prestige -= PRESTIGE[level]
		var t: String = shame(p)
		var name: String = Traits.get_trait(t).name
		if level == "crime":
			p.crimes[name] = day + Feudal.CRIME_YEARS * GameDate.YEAR_DAYS
		bits.append("%s得了「%s」, 丢 %d 威望" % [p.name, name, int(PRESTIGE[level])])
		_hurt_spouses(p, day)
		var mate: Person = p.living_spouse()
		if mate != null:
			w.dynasties.bad(p, mate, "%s背着%s偷情" % [p.name, mate.name])
	if other != null:
		var twin := _affair(other, owner)
		if not twin.is_empty():
			twin.exposed = true
			w.intrigue._drop_hooks_of(other, twin)
	return "; ".join(bits)


## 孩子不是丈夫的, 传出去: 孩子「来历有争议」, 丈夫记恨 (照三代: 孩子还算丈夫家的, 还能继承)
func expose_child(owner: Person, sec: Dictionary, day: int) -> String:
	owner.prestige -= PRESTIGE.shame
	var kid: Person = w.people.get(sec.target)
	if kid == null:
		return ""
	if kid.alive and not kid.has_trait("disputed"):
		kid.traits.append("disputed")
	_hurt_spouses(owner, day)
	return "%s「来历有争议」, %s丢 %d 威望" % [kid.name, owner.name, int(PRESTIGE.shame)]


func _hurt_spouses(p: Person, day: int) -> void:
	for s in w.wives_of(p):
		s.remember(p.id, "背着我偷情", SPOUSE_OPINION, day + SPOUSE_YEARS * GameDate.YEAR_DAYS, true)


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	var folk: Array = w.living.values()
	for p in folk:
		if not p.alive:
			continue
		if not p.hooks.is_empty():
			for id in p.hooks.keys():
				if p.hooks[id].has("until") and int(p.hooks[id].until) <= day:
					p.hooks.erase(id)
		if not p.lovers.is_empty():
			_found_out(p, day, events)
			_ai_break(p, day, events)
		_ai_seduce(p, folk, day, events)
	_ai_legitimize()


## 配偶发现偷情 (我们定的: 每月 1% 左右, 看配偶和他谁的密谋高)
func _found_out(p: Person, day: int, events: Array) -> void:
	var s := p.living_spouse()
	if s == null:
		return
	for id in p.lovers:
		var sec := _affair(p, w.people[id])
		if sec.is_empty() or sec.known.has(s.id):
			continue
		var odds := clampf(0.01 + 0.001 * (s.skill("intrigue", day) - p.skill("intrigue", day)), 0.003, 0.04)
		if rng.randf() < odds:
			sec.known.append(s.id)
			s.remember(p.id, "背着我偷情", SPOUSE_OPINION, day + SPOUSE_YEARS * GameDate.YEAR_DAYS, true)
			events.append({"type": "affair_found", "owner": p.id, "lover": id, "spouse": s.id, "day": day})


## 电脑甩情人: 不喜欢了, 或者日子久了
func _ai_break(p: Person, day: int, events: Array) -> void:
	if p.id == w.player:
		return
	for id in p.lovers.duplicate():
		if rng.randf() >= 1.0 / 96.0:
			continue
		var t: Person = w.people[id]
		if t.id == w.player and p.opinion_of(t).total >= 0:
			continue
		break_up(p, t, day)
		if t.id == w.player:
			events.append({"type": "dumped", "owner": p.id, "target": t.id, "day": day})


## 电脑勾引人 (我们定的): 好色的贵族十来年一次, 没结婚的、不喜欢配偶的偶尔; 只找同一个国家或者同一片地方 (都在英格兰……) 的人
func _ai_seduce(p: Person, folk: Array, day: int, events: Array) -> void:
	if p.id == w.player or p.rank == "" or not p.lovers.is_empty():
		return
	if rng.randf() >= (1.0 / 120.0 if p.has_trait("lustful") else 1.0 / 900.0):
		return
	if p.has_trait("chaste") or p.clergy or p.prisoner_of != "" or p.age(day) < AGE or p.age(day) > 55 or not w.intrigue.scheme_of(p.id, "seduce").is_empty():
		return
	var s := p.living_spouse()
	if s != null and not p.has_trait("lustful") and p.opinion_of(s).total > 0:
		return
	var home := w.home_realm(p)
	if home == "" and p.homeland == "":
		return
	var best: Person = null
	var best_odds := 15.0
	var near := folk.filter(func(q: Person) -> bool: return q.alive and q.female != p.female and q.rank != "" and q.age(day) >= AGE and q.age(day) <= 45 \
			and ((p.homeland != "" and q.homeland == p.homeland) or (home != "" and w.home_realm(q) == home)))
	for i in mini(8, near.size()):
		var q: Person = near[rng.randi_range(0, near.size() - 1)]
		if problem(p, q) != "":
			continue
		var odds: float = chance(p, q).total
		if odds > best_odds:
			best = q
			best_odds = odds
	if best != null:
		w.intrigue.start(p, best, "seduce", day, events)


## 电脑国王没有能继承的儿子, 把认了的私生子立为合法
func _ai_legitimize() -> void:
	for rid in w.realm_order:
		if not w.realms.has(rid):
			continue
		var k := w.ruler(rid)
		if k.id == w.player or k.prestige < LEGIT_COST:
			continue
		var sons := w.children_of(k).filter(func(c: Person) -> bool: return c.alive and not c.female)
		if sons.is_empty() or sons.any(func(c: Person) -> bool: return c.can_inherit()):
			continue
		for c in sons:
			if legit_problem(k, c) == "" and rng.randf() < 1.0 / 24.0:
				legitimize(k, c)
				break


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
