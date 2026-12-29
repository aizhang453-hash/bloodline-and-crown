class_name Faith
extends RefCounted
## 宗教 (第 13 块的第一版, 用户 2026-12-26 说「都按推荐」): 教派、虔诚、美德罪过、改信、传教、逼人改信、受洗、离婚、纳妾。
## 玩法和数字照三代 (官方百科 Religion / Doctrines / Resources / Interactions / Council, 1.21); 百科没写的是我们定的。
## 每个人 (Person.rite)、每块地 (county.rite) 跟一个教派, 教派属于一个信仰。867 年英格兰是罗马教派, 爱尔兰、苏格兰、威尔士、康沃尔是海岛教派,
## 两个教派习惯不同, 不敌对; 维京人信北欧旧神。教义和信条的数据在 Rites; 立新教派、异端、逐出教会、圣地、个人信条在 Church。

# ---- 虔诚 ----
const START_KING := 100.0
const START_VASSAL := 25.0
const PER_LEARNING := 0.1        # 照三代: 学识每点每月 0.1
const PER_TRAIT := 1.0           # 照三代: 每个美德 +1, 每个罪过 -1
const PER_CHAPLAIN := 0.05       # 照三代: 宫廷牧师「宗教关系」每点学识
const TRAIT_OPINION := 10        # 照三代: 美德同教派的人 +10, 罪过同信仰的人 -10

# ---- 改信 ----
const CONVERT := 250.0           # 照三代: 最少 250
const CONVERT_FAR := 500.0       # 自己的地、配偶、国王都不信这个 (我们定的)
const ZEALOUS_STRESS := 50.0     # 虔信的人改信 (我们定的)
const DEMAND_OPINION := -10      # 照三代: 逼犯人改信, 他好感 -10
const DEMAND_CHANCE := 0.6

# ---- 传教 (照三代: 每月 0.5% + 每点学识 0.1%) ----
const MISSION_BASE := 0.5
const MISSION_PER := 0.1

# ---- 逼战败的国王受洗 (照 878 年阿尔弗雷德和古思伦; 数字我们定的) ----
const BAPTISM_PIETY := 100.0
const BAPTISM_OPINION := 20      # 认了义子, 两个人互相
const BAPTISM_YEARS := 10

# ---- 离婚 ----
const DIVORCE_COST := 100.0      # 照三代: 北欧旧神花 100 虔诚随时能离
const DIVORCE_OPINION := -40     # 我们定的
const DIVORCE_YEARS := 10

# ---- 妾 (照三代: 一个妻子, 最多三个妾, 没有同盟, 随时能放走) ----
const CONCUBINES := 3
const CONCUBINE_AGE := Person.ADULT
const CONCUBINE_WIFE := -15      # 照三代: 信一夫一妻的妻子不高兴
const LEAVE_OPINION := -20       # 放走 (我们定的)

var w: World
var rng := RandomNumberGenerator.new()   # 自己的随机数, 不打乱别处的


func _init(p_world: World) -> void:
	w = p_world


# ---- 好感里跟信仰有关的 ----

## p 照自己的信仰怎么看 other
static func opinion_parts(p: Person, other: Person) -> Array:
	var mine := p.own_rite()
	var theirs := other.own_rite()
	var parts := []
	if mine != theirs:
		var v := Rites.view(mine, theirs)
		if v != 0:
			parts.append(["信仰不同" if Rites.faith_of(mine) != Rites.faith_of(theirs) else "异端", v])
			return parts
	else:
		for t in Rites.virtues(mine):
			if other.traits.has(t):
				parts.append(["美德「%s」" % Traits.get_trait(t).name, TRAIT_OPINION])
	for t in Rites.sins(mine):
		if other.traits.has(t):
			parts.append(["罪过「%s」" % Traits.get_trait(t).name, -TRAIT_OPINION])
	if other.traits.has(Church.OUT):
		parts.append(["被逐出教会", Church.EXCOM_OPINION])
	return parts


# ---- 虔诚 ----

## 每月涨多少虔诚: {total, parts}
func piety_gain(p: Person) -> Dictionary:
	var sk := p.skill("learning", w.today)
	var parts := [["学识 %d" % sk, sk * PER_LEARNING]]
	for t in Church.virtues(p):
		if p.traits.has(t):
			parts.append(["美德「%s」" % Traits.get_trait(t).name, PER_TRAIT])
	for t in Church.sins(p):
		if p.traits.has(t):
			parts.append(["罪过「%s」" % Traits.get_trait(t).name, -PER_TRAIT])
	for id in w.church.sites_of(p):
		parts.append(["占着%s" % Church.PLACES[id].name, Church.SITE_PIETY])
	var help: int = w.council.task_skill(p, "relations")
	if help > 0:
		parts.append(["%s的宗教关系" % w.council.seat_name(p, "chaplain"), help * PER_CHAPLAIN])
	if p.mods.has("piety"):
		parts.append(["技能和文化", p.mod("piety")])
	var churches := w.land.total(p, "piety")
	if churches > 0.0:
		parts.append(["%s和%s" % ["教堂", "修道院"] if p.faith() == "christian" else "神庙", churches])
	var total := 0.0
	for x in parts:
		total += float(x[1])
	if total > 0.0:
		var more := p.mod("piety_rate")
		if more > 0.0:
			parts.append(["技能涨得快", total * more])
		var alms: int = w.household.level(p, "almoner") if w.household != null else 0
		if alms > 0:
			more += Household.ALMS * alms
			parts.append([Household.title(p, "almoner"), total * Household.ALMS * alms])
		if Church.holds(p, "asceticism"):
			more += 0.1
			parts.append(["信条「苦修」", total * 0.1])
		var lv := Church.peace_level(Church.peace(p).total)
		if lv[3] != 1.0:
			more += lv[3] - 1.0
			parts.append([lv[1], total * (lv[3] - 1.0)])
		total *= 1.0 + more
	return {"total": total, "parts": parts}


# ---- 改信 ----

## 改信要多少虔诚 (技能「不认死理」便宜四分之三)。-1 附近没有人信
func reach(p: Person, rite: String) -> float:
	var v := _near(p, rite)
	return v * (1.0 - p.mod("convert_cut")) if v > 0.0 else v


## 信这个教派的人离他近不近: 自己的地、配偶、国王 (便宜), 封臣、挨着的地 (贵)。-1 没有
func _near(p: Person, rite: String) -> float:
	var mine: Array = w.counties_of(p.realm) if p.realm != "" else w.lands_of(p)
	var l := w.liege_of(p)
	if Rites.CENTRES.has(rite):
		if not w.church.all_rites().has(rite):
			return -1.0
		if mine.any(func(c: Dictionary) -> bool: return Rites.CENTRES[rite].has(c.id)):
			return CONVERT
	if mine.any(func(c: Dictionary) -> bool: return c.rite == rite) or w.wives_of(p).any(func(s: Person) -> bool: return s.own_rite() == rite) \
			or (l != null and l.own_rite() == rite):
		return CONVERT
	if w.vassals_of(p).any(func(v: Person) -> bool: return v.own_rite() == rite):
		return CONVERT_FAR
	for c in mine:
		for n in c.neighbors:
			if w.by_id[n].rite == rite:
				return CONVERT_FAR
	return -1.0


## 能不能改信 (空 = 能)
func convert_problem(p: Person, rite: String) -> String:
	if p.own_rite() == rite:
		return "你就信这个"
	if not p.adult(w.today):
		return "还没成年"
	if p.prisoner_of != "":
		return "关在大牢里"
	var cost := reach(p, rite)
	if cost < 0.0:
		return "附近没有人信"
	if p.piety < cost:
		return "虔诚不够 (有 %d, 要 %d)" % [int(p.piety), int(cost)]
	return ""


func adopt(p: Person, rite: String, day: int, events: Array) -> Dictionary:
	var why := convert_problem(p, rite)
	if why != "":
		return {"ok": false, "text": why}
	p.piety -= reach(p, rite)
	var stress := p.has_trait("zealous")
	if stress:
		p.add_stress(ZEALOUS_STRESS)
	var with := change_rite(p, rite, day, events)
	return {"ok": true, "text": "%s改信了%s%s%s" % [p.name, Rites.rite_name(rite), ", %d 个封臣跟着改" % with if with > 0 else "", ", 压力 +%d" % int(p.stress_gain(ZEALOUS_STRESS)) if stress else ""]}


## 真的改: 没成年的孩子跟着, 喜欢他的封臣多半跟着, 信基督教就不能有妾。返回几个封臣跟着改了
func change_rite(p: Person, rite: String, day: int, events: Array, leader := "") -> int:
	var old := p.own_rite()
	p.rite = rite
	for kid in w.children_of(p):
		if kid.alive and not kid.adult(day) and kid.house == p.house and not w.is_landed(kid):
			kid.rite = rite
	if Rites.apart(old, rite):
		w.church.forget(p)  # 换了教会, 原来的教会管不着
	if p.tenet != "" and (Rites.core(rite, p.tenet) or Rites.TENETS[p.tenet].faith not in ["", p.faith()]):
		p.tenet = ""
	if Rites.rule(rite, "marriage") != "concubine":
		for id in p.concubines.duplicate():
			let_go(p, w.people[id], day)
	events.append({"type": "converted", "person": p.id, "rite": rite, "leader": leader, "day": day})  # leader: 跟着谁改的
	var n := 0
	if w.is_landed(p) or p.realm != "":
		for v in w.vassals_of(p):
			if v.id != w.player and v.own_rite() != rite and v.adult(day) and rng.randf() < follow_chance(v, p):
				n += 1 + change_rite(v, rite, day, events, leader if leader != "" else p.id)
	return n


## 封臣跟不跟着改 (我们定的): 三成 + 好感, 虔信的不肯, 愤世的无所谓
func follow_chance(v: Person, p: Person) -> float:
	return clampf(0.3 + v.opinion_of(p).total / 100.0 + (-0.4 if v.has_trait("zealous") else 0.0) + (0.3 if v.has_trait("cynical") else 0.0), 0.0, 0.95)


# ---- 传教 ----

## 信条让传教快多少 (照三代: 布道 +33%, 抱团 同文化 +50%、不同文化 -50%, 避世的地 -30%)
func mission_rate(owner: Person, c: Dictionary) -> float:
	var v := 1.0
	if Church.holds(owner, "mendicant"):
		v += 0.33
	if Church.holds(owner, "communal"):
		v += 0.5 if c.folk == owner.culture else -0.5
	if Rites.core(c.rite, "isolation"):
		v -= 0.3
	if owner.mod("mission_steady") != 0.0:
		v = maxf(1.0, v)
	return maxf(0.1, v + owner.mod("mission"))


# ---- 逼犯人改信 ----

func demand_chance(prisoner: Person) -> float:
	var c := DEMAND_CHANCE + (0.1 if prisoner.dungeon else 0.0)
	if prisoner.has_trait("zealous"):
		c -= 0.4
	if prisoner.has_trait("cynical"):
		c += 0.3
	return clampf(c, 0.05, 0.95)


## 他肯就改信、放出来; 不肯接着关
func demand(jailer: Person, prisoner: Person, day: int, events: Array) -> Dictionary:
	var why := w.punish_problem(jailer, prisoner, "convert")
	if why != "":
		return {"ok": false, "text": why}
	if rng.randf() >= demand_chance(prisoner):
		prisoner.decision_used["asked_convert"] = day
		return {"ok": false, "text": "%s不肯改信, 还关着 (过一年能再逼)" % prisoner.name}
	change_rite(prisoner, jailer.own_rite(), day, events)
	prisoner.prisoner_of = ""
	prisoner.dungeon = false
	prisoner.remember(jailer.id, "逼我改信", DEMAND_OPINION, day + 10 * GameDate.YEAR_DAYS)
	return {"ok": true, "text": "%s改信了%s, 放了出来" % [prisoner.name, Rites.rite_name(jailer.own_rite())]}


# ---- 逼战败的国王受洗 ----

## winner 打赢了 loser, 能不能逼他受洗
func can_baptize(winner: Person, loser: Person) -> bool:
	return winner != null and loser != null and winner.alive and loser.alive and winner.faith() == "christian" and loser.faith() != "christian" and loser.realm != ""


func baptize(winner: Person, loser: Person, day: int, events: Array) -> void:
	change_rite(loser, winner.own_rite(), day, events)
	winner.piety += BAPTISM_PIETY
	var until := day + BAPTISM_YEARS * GameDate.YEAR_DAYS
	loser.remember(winner.id, "认我当义子", BAPTISM_OPINION, until)
	winner.remember(loser.id, "是我的义子", BAPTISM_OPINION, until)


## 电脑打赢了想不想逼他受洗: 挨打的一方赢了只能要点钱, 有时改要他受洗。878 年阿尔弗雷德开了头, 以前的和约里没有这一条
func ai_wants_baptism(war: Dictionary, winner: Person, loser: Person) -> bool:
	if winner.id == w.player or war.defender != winner.id or not can_baptize(winner, loser):
		return false
	return rng.randf() < (0.5 if GameDate.from_day(w.today)[0] >= 878 else 0.1)


# ---- 离婚 ----

## 他的教派怎么管离婚: never / cause / free
static func divorce_rule(p: Person) -> String:
	return Rites.rule(p.own_rite(), "divorce")


static func irish(p: Person) -> bool:
	return p.culture == "gaelic" and p.homeland == "ireland" and p.faith() == "christian"


## 能不能离 (空 = 能)。爱尔兰古法准离; 北欧旧神花虔诚; 别的地方要配偶的「通奸」传出去了 (用户选的「按史料」)
func divorce_problem(p: Person, s: Person) -> String:
	if not w.wives_of(p).has(s):
		return "你们不是夫妻"
	if not p.adult(w.today):
		return "还没成年"
	if w.intrigue.hook_on(s, p).get("strong", false):
		return "%s攥着你的强把柄" % s.name
	if divorce_rule(p) == "never":
		return "你的教派不准离婚"
	if divorce_rule(p) == "free":
		return "" if p.piety >= DIVORCE_COST else "虔诚不够 (有 %d, 要 %d)" % [int(p.piety), int(DIVORCE_COST)]
	if irish(p) or s.has_trait("adulterer"):
		return ""
	return "教会不准, 除非%s「通奸」传出去了" % ("她" if s.female else "他")


func divorce_cost(p: Person) -> float:
	return DIVORCE_COST if divorce_rule(p) == "free" else 0.0


func divorce(p: Person, s: Person, day: int, events: Array) -> Dictionary:
	var why := divorce_problem(p, s)
	if why != "":
		return {"ok": false, "text": why}
	p.piety -= divorce_cost(p)
	var husband := s if p.female else p
	var wife := p if p.female else s
	if husband.secondary.has(wife.id):
		husband.secondary.erase(wife.id)
		husband.former_spouses.append(wife.id)
	else:
		husband.former_spouses.append(wife.id)
		husband.spouse = ""
		husband.spouse_ref = null
		w._promote_wife(husband)
	wife.former_spouses.append(husband.id)
	wife.spouse = ""
	wife.spouse_ref = null
	wife.matrilineal = false
	for x in [husband, wife]:
		x.avoid.erase((wife if x == husband else husband).id)
	s.remember(p.id, "跟我离了婚", DIVORCE_OPINION, day + DIVORCE_YEARS * GameDate.YEAR_DAYS)
	w.dynasties.bad(p, s, "%s跟%s离婚" % [p.name, s.name], false)
	var head := w.head_of(s)
	if head != s and head != p:
		head.remember(p.id, "离了我的家人", DIVORCE_OPINION / 2, day + DIVORCE_YEARS * GameDate.YEAR_DAYS)
	w._kin_dirty = true
	events.append({"type": "divorce", "person": p.id, "spouse": s.id, "day": day})
	return {"ok": true, "text": "%s跟%s离婚了" % [p.name, s.name]}


# ---- 妾 ----

## 这个男人能不能纳妾 (空 = 能): 教派准 (北欧旧神, 或者改成一妻三妾的)、有领地、不到三个
func can_keep(p: Person) -> String:
	if p.female or Rites.rule(p.own_rite(), "marriage") != "concubine":
		return "你的教派不准纳妾"
	if not w.is_landed(p) and p.realm == "":
		return "没有领地"
	if p.age(w.today) < CONCUBINE_AGE:
		return "还没满 %d 岁" % CONCUBINE_AGE
	if p.concubines.size() >= CONCUBINES:
		return "已经有 %d 个妾了" % CONCUBINES
	return ""


func concubine_problem(man: Person, woman: Person) -> String:
	var why := can_keep(man)
	if why != "":
		return why
	if not woman.female or woman.age(w.today) < CONCUBINE_AGE:
		return "要满 %d 岁的女人" % CONCUBINE_AGE
	for x in [man, woman]:
		if x.prisoner_of != "":
			return "%s关在大牢里" % x.name
		if x.clergy:
			return "%s是修士" % x.name
		if x.has_trait("eunuch") or x.has_trait("beardless_eunuch"):
			return "%s是阉人" % x.name
	if woman.married():
		return "%s结了婚" % woman.name
	if woman.betrothed != "":
		return "%s订了婚" % woman.name
	if w.master_of(woman) != null:
		return "%s已经是别人的妾" % woman.name
	if woman.realm != "" or w.is_landed(woman):
		return "%s有自己的领地" % woman.name
	if w.love.close_kin(man, woman):
		return "你们是近亲"
	return Marriage.kin_problem(w, man, woman)


## 她肯不肯: {total, parts}。total > 0 就答应 (数字我们定的)
func concubine_acceptance(man: Person, woman: Person) -> Dictionary:
	var parts := [["本来", 5]]
	var o: int = woman.opinion_of(man).total
	if o != 0:
		parts.append(["%s对他的好感 %+d" % [woman.name, o], o / 2])
	var head := w.head_of(woman)
	if head != woman and head != man:
		var ho: int = head.opinion_of(man).total
		if ho != 0:
			parts.append(["%s对他的好感 %+d" % [head.name, ho], ho / 2])
	var st := Marriage.status(w, woman)
	if st >= 2:
		parts.append(["国王家的人不当妾", -60])
	else:
		parts.append(["他身份高", 10 * (Marriage.status(w, man) - st)])
	if Rites.rule(woman.own_rite(), "marriage") != "concubine":
		parts.append(["她的教派不准", -30])
	if absi(man.age(w.today) - woman.age(w.today)) > 25:
		parts.append(["年纪差得太多", -20])
	var total := 0
	for x in parts:
		total += int(x[1])
	return {"total": total, "parts": parts, "hook": 0}


func take_concubine(man: Person, woman: Person, day: int, events: Array) -> Dictionary:
	var why := concubine_problem(man, woman)
	if why != "":
		return {"ok": false, "text": why}
	if concubine_acceptance(man, woman).total <= 0:
		return {"ok": false, "text": "%s不肯" % woman.name}
	if not w.people.has(woman.id):
		if woman.homeland == "":
			woman.homeland = man.homeland
		w._register(woman)
	man.concubines.append(woman.id)
	woman.concubine_of = man.id
	w.love.on_marry(man, woman)  # 本来是情人的话, 不再是偷情
	events.append({"type": "concubine", "man": man.id, "woman": woman.id, "day": day})
	return {"ok": true, "text": "%s当了%s的妾" % [woman.name, man.name]}


## 放她走 (男人改信了、或者他自己不要了)
func let_go(man: Person, woman: Person, day: int) -> Dictionary:
	man.concubines.erase(woman.id)
	woman.concubine_of = ""
	woman.remember(man.id, "把我赶走了", LEAVE_OPINION, day + 10 * GameDate.YEAR_DAYS)
	return {"ok": true, "text": "%s走了" % woman.name}


## 妾嫁人了: 不再是谁的妾
func free_woman(woman: Person) -> void:
	if w.people.has(woman.concubine_of):
		w.people[woman.concubine_of].concubines.erase(woman.id)
	woman.concubine_of = ""


func on_death(p: Person) -> void:
	for id in p.concubines:
		if w.people.has(id):
			w.people[id].concubine_of = ""
	p.concubines = []
	if p.concubine_of != "" and w.people.has(p.concubine_of):
		w.people[p.concubine_of].concubines.erase(p.id)


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	for p in w.living.values():
		if not p.alive or not (p.realm != "" or w.is_landed(p)):
			continue
		p.piety = maxf(0.0, p.piety + piety_gain(p).total)
		if p.id == w.player or not p.adult(day) or p.prisoner_of != "":
			continue
		_ai_convert(p, day, events)
		_ai_divorce(p, day, events)
		_ai_concubine(p, day, events)


## 电脑的维京人: 地里多半是基督徒, 住久了自己也改信 (史实: 古思伦 878 年, 约克的国王 890 年代)
func _ai_convert(p: Person, day: int, events: Array) -> void:
	if p.faith() != "norse" or p.piety < CONVERT:
		return
	var lands: Array = w.counties_of(p.realm) if p.realm != "" else w.lands_of(p)
	var count := {}
	var n := 0
	for c in lands:
		if Rites.faith_of(c.rite) == "christian":
			count[c.rite] = int(count.get(c.rite, 0)) + 1
			n += 1
	var want := ""
	for r in count:
		if want == "" or count[r] > count[want]:
			want = r
	var odds := 0.0
	if n * 2 >= lands.size() and want != "":
		odds = 1.0 / 96.0
	for s in w.wives_of(p):
		if s.faith() == "christian":
			odds += 1.0 / 192.0
			if want == "":
				want = s.own_rite()
	if p.has_trait("zealous"):
		odds *= 0.2
	if p.has_trait("cynical"):
		odds *= 2.0
	if want != "" and rng.randf() < odds and convert_problem(p, want) == "":
		adopt(p, want, day, events)


## 电脑离婚: 配偶偷情传出去了又不喜欢; 能随便离的地方, 妻子过了生孩子的年纪还没有儿子
func _ai_divorce(p: Person, day: int, events: Array) -> void:
	var s := p.living_spouse()
	if s == null or s.id == w.player:
		return
	var odds := 0.0
	if s.has_trait("adulterer") and p.opinion_of(s).total < 0:
		odds = 1.0 / 24.0
	elif not p.female and s.age(day) >= 42 and (irish(p) or p.piety >= CONVERT) and not _has_son(p):
		odds = 1.0 / 72.0
	if odds > 0.0 and rng.randf() < odds and divorce_problem(p, s) == "":
		divorce(p, s, day, events)


func _has_son(p: Person) -> bool:
	return w.children_of(p).any(func(c: Person) -> bool: return c.alive and not c.female and c.can_inherit())


## 电脑纳妾: 没有儿子的多半会, 有儿子的最多一个
func _ai_concubine(p: Person, day: int, events: Array) -> void:
	if p.age(day) > 60 or can_keep(p) != "":
		return
	var sons := _has_son(p)
	if sons and not p.concubines.is_empty():
		return
	if rng.randf() >= (1.0 / 240.0 if sons else 1.0 / 60.0):
		return
	var girl := w.make_noble(p.culture, true, rng.randi_range(CONCUBINE_AGE + 1, 30), day, p.own_rite())
	girl.rank = "noble" if rng.randf() < 0.5 else ""
	if concubine_acceptance(p, girl).total > 0:
		take_concubine(p, girl, day, events)


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
