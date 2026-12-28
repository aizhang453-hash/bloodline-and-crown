class_name Succession
extends RefCounted
## 继承: 国王死了谁接 (第 3 块, 用户 2026-10-10 同意的规矩)。按文化分三种继承法, 只有男人能继承:
##   长者继承 (盎格鲁-撒克逊): 家族里年纪最大的男人, 常常是哥哥死了弟弟接
##   平分继承 (威尔士、康沃尔、坎布里亚、诺斯): 长子拿主要的王国, 手里别的王国分给下面的儿子, 各自当国王
##   推举继承 (盖尔人, 也叫塔尼斯特里): 家族里的男人推举一个, 一般是成年、本事好的, 不一定是儿子

const NAMES := {"primogeniture": "长子继承", "seniority": "长者继承", "partition": "平分继承", "tanistry": "推举继承"}
const DESCS := {
	"primogeniture": "长支优先独继王位，长子先逝则由其后代代位，仍遵守本国性别法",
	"seniority": "家族里年纪最大的男人继承 (哥哥死了常常是弟弟接, 不是年幼的儿子)",
	"partition": "儿子们分家: 长子拿主要的王国, 手里别的王国分给下面的儿子, 各自当国王",
	"tanistry": "家族里的男人推举继承人, 一般选成年、本事好的, 不一定是儿子",
}


const PRIMOGENITURE_COST := 150


## 只改该国的王位继承。没有单独立法的旧存档沿用本地习惯。
static func realm_law(w: World, rid: String) -> String:
	var r: Dictionary = w.realms[rid]
	return "primogeniture" if r.get("primogeniture", false) else law_of(r.culture)


static func law_problem(w: World, p: Person) -> String:
	if p.realm == "" or not w.realms.has(p.realm) or w.ruler(p.realm) != p:
		return "须为独立统治者"
	if realm_law(w, p.realm) == "primogeniture":
		return "已经实行长子继承"
	if not p.alive or not p.adult(w.today) or p.prisoner_of != "":
		return "统治者须成年且自由"
	if not w.cultures.knows(p.culture, "primogeniture"):
		return "先研究长子继承法"
	if w.government(p) == "tribal":
		return "部落须先改制"
	if w.warfare.is_at_war(p.id):
		return "须在和平时期立法"
	if p.prestige < PRIMOGENITURE_COST:
		return "还缺 %d 威望" % ceili(PRIMOGENITURE_COST - p.prestige)
	return ""


static func enact(w: World, p: Person) -> Dictionary:
	var why := law_problem(w, p)
	if why != "":
		return {"ok": false, "text": why}
	w.realms[p.realm].primogeniture = true
	p.prestige -= PRIMOGENITURE_COST
	return {"ok": true, "text": "已确立长子继承，王国不再分割"}


## 长支在前。已故长子的合资格子女排在次子之前。沿用本国性别法与家族资格。
static func _branch(w: World, parent: Person, eligible: Dictionary, ordered: Array, visited: Dictionary, male_only: bool) -> void:
	var children := w.children_of(parent)
	children.sort_custom(func(a: Person, b: Person) -> bool:
		return a.birth_day < b.birth_day if a.birth_day != b.birth_day else a.id < b.id)
	for child in children:
		if visited.has(child.id) or child.house != parent.house or (child.female and male_only):
			continue
		visited[child.id] = true
		if eligible.has(child.id):
			ordered.append(child)
		if eligible.has(child.id) or (not child.alive and child.can_inherit()):
			_branch(w, child, eligible, ordered, visited, male_only)


static func law_of(culture: String) -> String:
	match culture:
		"anglo_saxon":
			return "seniority"
		"gaelic":
			return "tanistry"
		_:
			return "partition"


## 能继承的人, 排好先后 (第一个就是继承人)。ruler 是现在的国王 (或者刚死的国王), 他自己不算
static func candidates(w: World, realm_id: String, ruler: Person, day: int) -> Array:
	return candidates_for(w, ruler, realm_law(w, realm_id), day, w.gender_law(realm_id))


## 照 law 这种继承法, 谁来接 holder 的东西 (国王的国家, 或者封臣的领地; 第 5 块)
## gender: 性别法 (照三代): male_only 只有男人 (开局都是, 照史实); male_pref 男人优先 (家里没有能继承的男人, 女人也能继承); equal 男女平等
static func candidates_for(w: World, ruler: Person, law: String, day: int, gender := "male_only") -> Array:
	var house: String = ruler.house
	var pool: Array = w.house_members(house).filter(func(p: Person) -> bool:
		return p.alive and p.id != ruler.id and house != "" and p.can_inherit())
	var men: Array = pool.filter(func(p: Person) -> bool: return not p.female)
	if gender == "equal" or (men.is_empty() and gender == "male_pref"):
		men = pool  # 男女平等; 或者男人优先, 一个能继承的男人都没有 (女人的排法跟男人一样)
	if men.is_empty() and house != "" and w.dynasties != null and not Dynasties.off:
		# 自己家族没人能继承了: 同一个王朝别的家族来接 (第 16 块)
		men = w.dynasties.members(w.dynasties.dyn_of(house)).filter(func(p: Person) -> bool:
			return p.alive and p.house != house and p.can_inherit() and (not p.female or gender == "equal"))
	match law:
		"seniority":
			men.sort_custom(func(a: Person, b: Person) -> bool: return a.birth_day < b.birth_day)
		"tanistry":
			var scores := {}
			for m in men:
				scores[m.id] = tanist_score(m, day)
			men.sort_custom(func(a: Person, b: Person) -> bool:
				var sa: int = scores[a.id]
				var sb: int = scores[b.id]
				return sa > sb if sa != sb else a.birth_day < b.birth_day)
		_:
			# 平分: 先儿子 (大的在前), 再兄弟, 再家族里别的男人 (都是年纪大的在前)
			men.sort_custom(func(a: Person, b: Person) -> bool:
				var ra := _partition_rank(a, ruler)
				var rb := _partition_rank(b, ruler)
				return ra < rb if ra != rb else a.birth_day < b.birth_day)
	if law == "primogeniture":
		var eligible := {}
		for candidate in men:
			eligible[candidate.id] = true
		var ordered := []
		var only_men := gender == "male_only" or (gender == "male_pref" and not men.any(func(q: Person) -> bool: return q.female))
		_branch(w, ruler, eligible, ordered, {}, only_men)
		# 没有直系继承人时保留原来的旁支候选顺序。
		for candidate in men:
			if not ordered.has(candidate):
				ordered.append(candidate)
		return ordered
	return men


## 推举时的分数: 成年人优先, 再看本事和年纪
static func tanist_score(p: Person, day: int) -> int:
	var score := 0 if p.adult(day) else -1000
	for s in ["martial", "diplomacy", "stewardship"]:
		score += p.skill(s, day)
	return score + mini(p.age(day), 50) / 5


static func _partition_rank(p: Person, ruler: Person) -> int:
	if p.father == ruler.id or p.mother == ruler.id:
		return 0
	if ruler.father != "" and p.father == ruler.father:
		return 1
	return 2


static func heir(w: World, realm_id: String, day: int) -> Person:
	var c := candidates(w, realm_id, w.ruler(realm_id), day)
	return c[0] if not c.is_empty() else null
