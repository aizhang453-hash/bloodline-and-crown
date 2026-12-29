class_name Feudal
extends RefCounted
## 封臣的规矩 (第 5 块, 用户 2026-10-10 选的「折中」: 玩法照三代, 叫法和几处规矩照史实)。数字是我们定的, 试玩再调。
##   叫法看封臣在哪个国家: 英格兰「郡长」(国王任命, 撤换不算暴政)、爱尔兰「小国王」(交贡品出兵, 收回暴政翻倍)、
##   维京人「雅尔」、威尔士 / 康沃尔 / 斯特拉斯克莱德 / 阿尔巴先叫「领主」(867 年怎么叫查不到)。规矩都相当于三代的伯爵, 世袭。
##   国王多出来的公国头衔可以封给家里人当「副王」(史实: 威塞克斯王子当过肯特国王), 相当于三代的公爵。

const CONTRACTS := ["少交", "照常", "多交"]
const TAX_SHARE := [0.10, 0.20, 0.30]
const LEVY_SHARE := [0.15, 0.25, 0.35]
# 亲自管的领地上限 (照三代现在的算法, 用户 2026-10-10 选的): 基础 + 头衔等级 + 教育。
# 基础值官方百科没写数字, 用论坛上常见的 1; 我们 867 年的国王地盘相当于三代的公爵, 副王是公爵, 封臣是伯爵, 都是 +2;
# 教育三代五档 (第 1 档 -1、第 3 档 +1、第 4 档 +2、第 5 档 +3), 我们四档对应成 差 -1、一般 0、好 +1、出色 +2
const BASE_DOMAIN := 1
const RANK_DOMAIN := 2
const EDU_DOMAIN := [-1, 0, 1, 2]
const TYRANNY := 20.0             # 没理由收回、没理由关人、让封臣多交
const TYRANNY_EXECUTE := 10.0     # 处死
const TYRANNY_DECAY := 0.25       # 每月降多少 (三代也是 0.25)
const GIFT := 25.0                # 送一次礼多少金币
const CRIME_YEARS := 10           # 「抗命」这类罪记几年


## 封臣的叫法 (看他的国家)
static func kind(w: World, realm_id: String) -> String:
	if not w.realms.has(realm_id):
		return "领主"
	var culture: String = w.realms[realm_id].culture
	if culture == "anglo_saxon":
		return "郡长"
	if culture == "gaelic" and w.realm_kingdom(realm_id) == "ireland":
		return "小国王"
	if Marriage.NORSE.has(culture):
		return "雅尔"
	return "领主"


static func kind_desc(k: String) -> String:
	match k:
		"郡长":
			return "郡长: 国王任命的地方长官, 带当地的兵、跟主教一起审案。郡长的位子父子相传, 但国王撤换郡长不算暴政"
		"小国王":
			return "小国王: 向上面的国王交贡品、出兵, 自己的地上面的国王管不着。收回他的地暴政翻倍"
		"雅尔":
			return "雅尔: 北欧国王派去管一块地方的人"
		"副王":
			return "副王: 国王把一个公国封给家里人管, 那里的领地和封臣都归他"
	return "领主: 管一块领地的贵族"


## 亲自管的领地上限 (rank_bonus: 大国王 +1、皇帝 +2, 照三代国王比公爵多 1、皇帝多 2; 第 8 块)
static func domain_limit(p: Person, _day: int, rank_bonus := 0) -> int:
	var edu := 0
	if not p.education.is_empty() and int(p.education.level) > 0:
		edu = EDU_DOMAIN[int(p.education.level) - 1]
	return BASE_DOMAIN + RANK_DOMAIN + edu + rank_bonus + int(p.mod("domain"))


## 收回这个人的领地算不算暴政、算多少 (有理由的不算)
static func revoke_tyranny(w: World, target: Person, day: int) -> float:
	if target.prisoner_of != "" or has_crime(target, day):
		return 0.0
	var k := kind(w, target.liege_realm)
	if k == "郡长":
		return 0.0
	return TYRANNY * (2.0 if k == "小国王" else 1.0)


## 有没有正当理由 (犯过罪还没过期)
static func has_crime(p: Person, day: int) -> bool:
	for c in p.crimes:
		if int(p.crimes[c]) > day:
			return true
	return false


static func crime_text(p: Person, day: int) -> String:
	var list := []
	for c in p.crimes:
		if int(p.crimes[c]) > day:
			list.append("%s (到 %d 年)" % [c, GameDate.from_day(int(p.crimes[c]))[0]])
	return "、".join(list)


## 抓人能不能抓到: 一半 + 你和他密谋本事的差 (每点 3%), 他怕你 +25%、吓坏了 +50% (照三代的「恐惧」); 最少 10%, 最多 95%
static func arrest_chance(jailer: Person, target: Person, day: int) -> float:
	var fear: float = [0.0, 0.25, 0.5][target.fear_of(jailer)]
	return clampf(0.5 + (jailer.skill("intrigue", day) - target.skill("intrigue", day)) * 0.03 + fear + jailer.mod("arrest"), 0.1, 0.95)


## 关着的人每个月逃跑的机会 (软禁比地牢容易跑; 密谋好的容易跑)
static func escape_chance(p: Person, day: int) -> float:
	var base := 0.005 if p.dungeon else 0.01
	return clampf(base * (1.0 + p.skill("intrigue", day) / 10.0), 0.002, 0.05)


## 赎金: 30 金币 + 他半年的收入
static func ransom(w: World, p: Person) -> int:
	return 30 + int(w.income(p).gold * 6.0)


## 政府跟着国家走。家族换人、统治者改文化都不重新分配。
const GOVERNMENTS := {"mandala":"曼荼罗制","nomad":"游牧制","feudal": "封建制", "tribal": "部落制", "clan": "氏族制","administrative":"行政制"}
const REFORM_COST := 150
const REFORM_CONTROL := 60


static func initial_government(culture: String) -> String:
	if culture in ["han","sillan","bohai"]:
		return "administrative"
	if culture in ["yamato","dali"]:
		return "clan"
	if culture=="khmer":
		return "mandala"
	if culture in ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]:
		return "nomad"
	if culture in ["arabic","persian","tabari"]:
		return "clan"
	return "tribal" if culture in ["gaelic", "norse", "norse_gael"] else "feudal"


## 同族成年人的平均好感。没有别的成年族人时保持中立。
static func unity(w: World, k: Person) -> int:
	var total := 0
	var n := 0
	for q: Person in w.house_members(k.house):
		if q != k and q.adult(w.today):
			total += int(q.opinion_of(k).total)
			n += 1
	return clampi(50 + roundi(0.5 * total / maxi(1, n)), 0, 100)


## 氏族由正在征税的管家兼任税官，换人或改派任务立即生效。
static func collector(w: World, k: Person) -> Person:
	if w.council == null or w.council.off:
		return null
	var q := w.council.member(k, "steward")
	if q == null or not q.alive or q.prisoner_of != "":
		return null
	return q if w.council.council_of(k).steward.get("task", "") == "taxes" else null


## 先是交税比例，再是交兵比例。
static func rates(w: World, p: Person, memo := {}) -> Array:
	var kind_id := w.government(p)
	if kind_id=="mandala":
		return [0.15,0.12]
	if kind_id=="administrative":
		return [0.24,0.18]
	if kind_id == "feudal":
		return [TAX_SHARE[p.contract], LEVY_SHARE[p.contract]]
	var chief := w.ruler(w.realm_of_person(p))
	if kind_id in ["tribal","nomad"]:
		var level := 0 if chief.prestige < 50 else (1 if chief.prestige < 200 else 2)
		return [[0.10, 0.15], [0.20, 0.25], [0.30, 0.40]][level]
	# 同一次收支核算中，同一氏族首领的税官和家族团结只算一次。
	# 用人物对象作键，和收入表内的字符串编号区分开。
	if memo.has(chief):
		return memo[chief]
	var taxer := collector(w, chief)
	var tax := 0 if taxer == null else 5 + mini(15, taxer.skill("stewardship", w.today))
	var bond := unity(w, chief)
	var result := [(5 + roundi(bond * 0.10) + tax) / 100.0, (10 + roundi(bond * 0.30)) / 100.0]
	memo[chief] = result
	return result


static func basis(w: World, p: Person) -> String:
	match w.government(p):
		"administrative":
			return "行省定额"
		"tribal","nomad":
			return "首领威望"
		"mandala":
			return "庙城与贡使"
		"clan":
			return "家族团结和税官"
	return "合同「%s」" % CONTRACTS[p.contract]


static func obligations(w: World, p: Person) -> String:
	return basis(w, p) + ", " + rate_text(w, p)


static func rate_text(w: World, p: Person) -> String:
	var rate := rates(w, p)
	return "交税 %d%%、交兵 %d%%" % [roundi(rate[0] * 100), roundi(rate[1] * 100)]


static func reform_problem(w: World, p: Person, to: String) -> String:
	if p.realm == "" or w.government(p) != "tribal" or to not in ["clan", "feudal"]:
		return "只有独立的部落首领能改制"
	if not p.alive or not p.adult(w.today) or p.prisoner_of != "":
		return "首领要成年且没被关押"
	if w.warfare.is_at_war(p.id):
		return "打完仗才能改制"
	var cap: Dictionary = w.by_id.get(w.realms[p.realm].capital, {})
	if cap.is_empty() or cap.holder != p.realm or cap.occupier != "" or cap.control < REFORM_CONTROL:
		return "都城掌控要达到 %d" % REFORM_CONTROL
	if p.prestige < REFORM_COST:
		return "要有 %d 威望" % REFORM_COST
	return ""


static func reform(w: World, p: Person, to: String) -> Dictionary:
	var why := reform_problem(w, p, to)
	if why != "":
		return {"ok": false, "text": why}
	p.prestige -= REFORM_COST
	w.realms[p.realm].government = to
	return {"ok": true, "text": "改为%s，常备兵改用金币供养" % GOVERNMENTS[to]}


## 每年只评估一次，先核算改制后由国库承担的常备兵费用，不动玩家自己的制度。
static func annual(w: World, day: int, events: Array) -> void:
	if GameDate.from_day(day)[0] < 1050 or Cultures.off:
		return
	for rid in w.realm_order:
		var p := w.ruler(rid)
		if p.id == w.player or not w.cultures.all.has(p.culture) or not w.warfare.army_of(p.id).is_empty():
			continue
		if w.government(p) == "tribal":
			if int(w.cultures.all[p.culture].era) < 2 or p.gold < 50.0 or reform_problem(w, p, "feudal") != "":
				continue
			var upkeep := w.troops.pay(p)
			var inc := w.income(p)
			if inc.gold - inc.boons < upkeep or p.gold < 50.0 + 12.0 * upkeep:
				continue
			if reform(w, p, "feudal").ok:
				events.append({"type": "realm_law", "realm": rid, "text": w.realm_name(rid) + "的部落首领改行封建制", "day": day})
		elif w.cultures.knows(p.culture, "primogeniture") and Succession.realm_law(w, rid) == "partition" and w.realms[rid].titles.size() > 1 and Succession.enact(w, p).ok:
			events.append({"type": "realm_law", "realm": rid, "text": w.realm_name(rid) + "采用长子继承法", "day": day})
