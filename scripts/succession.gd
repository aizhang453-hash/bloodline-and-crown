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
	var children := w.legal_children(parent)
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


## 同家过继不能从生亲名下再以旁系身份补进候选名单。
static func _moved(w: World,ruler: Person,p: Person) -> bool:
	return ruler.id in [p.father,p.mother] and not w.legal_child(ruler,p)


## 国王与封臣都按继承法和性别法排序，预览与实际交接共用。
static func candidates_for(w: World, ruler: Person, law: String, day: int, gender := "male_only") -> Array:
	var result:=ordinary(w,ruler,law,day,gender)
	if ruler.realm=="heian_court" and w.orient!=null and w.orient.jp!=null:
		w.orient.jp.accord.arrange(ruler,result)
	return result


static func ordinary(w: World, ruler: Person, law: String, day: int, gender := "male_only") -> Array:
	var house: String = ruler.house
	var pool: Array = w.house_members(house).filter(func(p: Person) -> bool:
		return p.alive and p.id != ruler.id and house != "" and p.can_inherit() and not _moved(w,ruler,p))
	var men: Array = pool.filter(func(p: Person) -> bool: return not p.female)
	if gender == "equal" or (men.is_empty() and gender == "male_pref"):
		men = pool  # 男女平等; 或者男人优先, 一个能继承的男人都没有 (女人的排法跟男人一样)
	if men.is_empty() and house != "" and w.dynasties != null and not Dynasties.off:
		# 自己家族没人能继承了: 同一个王朝别的家族来接 (第 16 块)
		men = w.dynasties.members(w.dynasties.dyn_of(house)).filter(func(p: Person) -> bool:
			return p.alive and p.house != house and p.can_inherit() and not _moved(w,ruler,p) and (not p.female or gender == "equal"))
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
				var ra := _partition_rank(w,a, ruler)
				var rb := _partition_rank(w,b, ruler)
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


static func _partition_rank(w: World,p: Person, ruler: Person) -> int:
	if w.legal_child(ruler,p):
		return 0
	if ruler.father != "" and p.father == ruler.father:
		return 1
	return 2


static func heir(w: World, realm_id: String, day: int) -> Person:
	var c := candidates(w, realm_id, w.ruler(realm_id), day)
	return c[0] if not c.is_empty() else null


## 预览和交接共用同一份分配。只记录本次要改的归属，不创建人物，不消耗随机数。
const UNITY_TOGETHER := 70
const UNITY_DIVIDED := 30


static func local_laws(w: World) -> bool:
	return w.rules.get("local_laws", "off") == "on"


static func distribution(w: World, p: Person, day: int, show := false) -> Dictionary:
	var royal := p.realm != "" and w.realms.has(p.realm)
	var lands := w.lands_of(p)
	var rid := w.realm_of_person(p)
	if not lands.is_empty() and not w.realms.has(rid):
		rid = lands[0].holder
	var realm: Dictionary = w.realms.get(rid, {})
	var law := realm_law(w, rid) if royal else law_of(p.culture)
	var gender := w.gender_law(rid)
	var heirs := candidates_for(w, p, law, day, gender)
	if not royal:
		heirs = heirs.filter(func(h: Person) -> bool:
			return h.alive and h.realm == "" and h.prisoner_of == "" and (h.liege_realm == "" or h.liege_realm == rid or not w.is_landed(h)))
	var heir: Person = heirs[0] if not heirs.is_empty() else null
	var clan: bool = realm.get("government", "") == "clan"
	var use_unity: bool = local_laws(w) and clan and law == "partition"
	var unity := Feudal.unity(w, p) if clan and (show or use_unity) else -1
	var a := {"rid":rid, "royal":royal, "lands":lands, "law":law, "gender":gender, "heirs":heirs, "heir":heir,
		"vice":w.viceroy_duchy(p), "liege":w.liege_of(p), "unity":unity, "use_unity":use_unity,
		"owners":{}, "duchies":{}, "crowns":{}, "groups":{}, "elections":{}, "kept":"", "extra":""}
	if royal:
		_crown(w, p, a, day, show)
	else:
		_vassal(w, p, a)
	return a


static func _juniors(w: World,a: Dictionary, p: Person) -> Array:
	return a.heirs.filter(func(h: Person) -> bool:
		return h != a.heir and h.realm == "" and w.legal_child(p,h) and not a.groups.has(h.id))


## 氏族亲近时，主继承人保留原本会分出的最后一份。若没有可分的产业，团结不凭空添地。
static func _count(a: Dictionary, juniors: Array, shares: Array) -> int:
	var n := mini(shares.size(), juniors.size())
	if n > 0 and a.use_unity and a.unity >= UNITY_TOGETHER:
		n -= 1
		a.kept = shares[n]
	return n


## 离心时只多分一处直辖地。王位和首郡不动，分得这块地的子女仍是封臣。
static func _extra(w: World, p: Person, a: Dictionary, juniors: Array) -> void:
	if not a.use_unity or a.unity >= UNITY_DIVIDED or juniors.is_empty():
		return
	var kept := 0
	var give := ""
	var cap: String = w.realms[a.rid].get("capital", "")
	for c in a.lands:
		if c.holder != a.rid or a.owners[c.id] != a.heir:
			continue
		kept += 1
		if kept > 1 and c.id != cap:
			give = c.id
	if give == "":
		return
	for q: Person in juniors:
		if q.liege_realm != "" and q.liege_realm != a.rid and w.is_landed(q):
			continue
		# 不能把将随另一国离开的封臣再留在本国。
		if a.duchies.has(w.viceroy_duchy(q)) or w.lands_of(q).any(func(c: Dictionary) -> bool: return a.duchies.has(c.duchy)):
			continue
		a.extra = give
		a.owners[give] = q
		return


static func _vassal(w: World, p: Person, a: Dictionary) -> void:
	if a.heir == null:
		var to: Person = a.liege
		if to == null or not to.alive or to == p:
			to = w.ruler(a.rid) if w.realms.has(a.rid) else null
		for c in a.lands:
			a.owners[c.id] = to if c.holder == a.rid and to != null else (w.ruler(c.holder) if w.realms.has(c.holder) else null)
		return
	for c in a.lands:
		a.owners[c.id] = a.heir
	if a.law != "partition" or a.lands.size() < 2:
		return
	var juniors := _juniors(w,a, p)
	if not local_laws(w):
		juniors = juniors.filter(func(q: Person) -> bool: return q.father == p.id or w.lineage.get("adoptions",{}).get(q.id,{}).get("parent","")==p.id)
	var shares: Array = a.lands.slice(1).map(func(c: Dictionary) -> String: return c.id)
	var n := _count(a, juniors, shares)
	for i in n:
		a.owners[shares[i]] = juniors[i]
	_extra(w, p, a, juniors)


static func _give(a: Dictionary, q: Person, areas: Array, kingdom := "") -> void:
	if q == a.heir or q == null:
		return
	if not a.groups.has(q.id):
		a.groups[q.id] = {"person":q, "areas":[], "kingdoms":[]}
	var g: Dictionary = a.groups[q.id]
	for d in areas:
		a.duchies[d] = q
		g.areas.append(d)
	if kingdom != "":
		a.crowns[kingdom] = q
		g.kingdoms.append(kingdom)


static func _crown(w: World, p: Person, a: Dictionary, day: int, show: bool) -> void:
	var r: Dictionary = w.realms[a.rid]
	var heir: Person = a.heir
	var merging: bool = heir != null and heir.realm != "" and heir.realm != a.rid
	var titles: Array = r.titles.duplicate()
	if heir != null and heir.liege_realm == a.rid:
		# 当副王的人继位时，他原先的副王头衔先交还，再依继承法处理。
		var returned := w.viceroy_duchy(heir)
		if returned != "" and not titles.has(returned):
			titles.append(returned)
	var occupied := {}
	var held := {}
	var nlands := 0
	var votes: bool = local_laws(w) and (show or not r.get("elections", {}).is_empty())
	if (a.law == "partition" and titles.size() > 1) or votes:
		for c in w.counties_of(a.rid):
			if not held.has(c.duchy):
				held[c.duchy] = []
			held[c.duchy].append(c)
			nlands += 1
	if votes:
		_ballots(w, p, a, held, occupied, day, merging)
	var juniors := _juniors(w,a, p) if not merging and a.law == "partition" and heir != null else []
	if not juniors.is_empty():
		var shares := []
		for d in a.duchies:
			nlands -= held.get(d, []).size()
		for d in titles.slice(1):
			if occupied.has(d) or not held.has(d) or held[d].size() >= nlands or shares.has(d):
				continue
			shares.append(d)
			nlands -= held[d].size()
		var n := _count(a, juniors, shares)
		for i in n:
			_give(a, juniors[i], [shares[i]])
	for c in a.lands:
		a.owners[c.id] = a.duchies.get(c.duchy, heir)
	if a.use_unity and a.unity < UNITY_DIVIDED and not juniors.is_empty():
		_extra(w, p, a, _juniors(w,a, p))


## 哪些次要头衔能推举，取决于本国实际控制的当地领地。每处领地一票。
## 当地普遍保有议事传统，或在施行游牧政体的草原上，才可单独立法。
static func _tradition(w: World, r: Dictionary, c: Dictionary) -> String:
	if r.government == "nomad" and c.get("group", "") == "大草原":
		return "部族会盟"
	if w.cultures.has_tradition(c.folk, "witan"):
		return "贤人会议"
	if w.cultures.has_tradition(c.folk, "ting"):
		return "庭会"
	if w.cultures.all.get(c.folk, {}).get("heritage", "") == "goidelic":
		return "宗族推举"
	return ""


static func _strength(style: String, q: Person, day: int) -> int:
	match style:
		"贤人会议":
			return 2 * q.skill("stewardship", day) + q.skill("diplomacy", day)
		"庭会":
			return 2 * q.skill("martial", day) + q.skill("diplomacy", day)
		"部族会盟":
			return 2 * q.skill("martial", day) + q.skill("stewardship", day)
	return tanist_score(q, day)


static func _vote(w: World, p: Person, a: Dictionary, day: int, lands: Array, style: String) -> Dictionary:
	var strength := {}
	var votes := {}
	var pref := {}
	var eligible := []
	for q: Person in a.heirs:
		if not q.adult(day) or q.prisoner_of != "" or q.hostage_of != "" or q.realm != "":
			continue
		if q.liege_realm != "" and q.liege_realm != a.rid and w.is_landed(q):
			continue
		eligible.append(q)
		strength[q.id] = _strength(style, q, day)
		votes[q.id] = 0
	if eligible.is_empty():
		return {"winner":null, "detail":"尚无自由的成年候选人，暂随主位传承"}
	for c in lands:
		var elector: Person = w.living.get(c.lord)
		var pick: Person = null
		var best := -10000
		for q: Person in eligible:
			var score := int(strength[q.id]) + (3 if q.culture == c.folk else 0)
			if elector != null and elector != p:
				var key := [elector.id, q.id]
				if not pref.has(key):
					pref[key] = 10 if q == elector else roundi(int(elector.opinion_of(q).total) / 10.0)
				score += int(pref[key])
			if score > best:
				best = score
				pick = q
		votes[pick.id] += 1
	var winner: Person = eligible[0]
	for q: Person in eligible:
		# 票数相同，沿用本国继承顺序。
		if votes[q.id] > votes[winner.id]:
			winner = q
	var detail := "共 %d 票，%s得 %d 票" % [lands.size(),winner.name,votes[winner.id]]
	var opposition: Person = null
	for q: Person in eligible:
		if q != winner and votes[q.id] > 0 and (opposition == null or votes[q.id] > votes[opposition.id]):
			opposition = q
	if opposition != null:
		detail += "，%s得 %d 票" % [opposition.name,votes[opposition.id]]
	return {"winner":winner, "detail":detail}


static func _ballots(w: World, p: Person, a: Dictionary, held: Dictionary, occupied: Dictionary, day: int, merging: bool) -> void:
	var r: Dictionary = w.realms[a.rid]
	var laws: Dictionary = r.get("elections", {})
	var left := w.counties_of(a.rid).size()
	for kind: String in ["kingdom", "duchy"]:
		var titles: Array = r.get("kingdoms", []) if kind == "kingdom" else r.titles
		for id: String in titles.slice(1):
			var key := kind + ":" + id
			var on := laws.has(key)
			var areas := []
			var lands := []
			var conflict := false
			var styles := {}
			var style := ""
			for d in held:
				var matches: bool = d == id if kind == "duchy" else w.duchies[d].kingdom == id
				if not matches:
					continue
				areas.append(d)
				conflict = conflict or occupied.has(d) or (kind == "kingdom" and laws.has("duchy:" + d))
				for c in held[d]:
					lands.append(c)
					var tradition := _tradition(w, r, c)
					if tradition != "":
						styles[tradition] = int(styles.get(tradition, 0)) + 1
						if style == "" or styles[tradition] > styles[style]:
							style = tradition
			var blocked := ""
			if lands.is_empty():
				blocked = "当地已无本国领地"
			elif conflict:
				blocked = "当地已有其他头衔单独推举"
			elif not r.titles.is_empty() and areas.has(r.titles[0]):
				blocked = "须保留主头衔的领地"
			elif lands.any(func(c: Dictionary) -> bool: return c.id == r.capital) or lands.size() >= left:
				blocked = "须保留都城和主位领地"
			elif style == "" or int(styles[style]) * 2 <= lands.size():
				blocked = "当地没有过半领地沿用同一种推举传统"
			elif merging:
				blocked = "主继承人已有国家，两国将合并"
			if not on and blocked != "":
				continue
			var why := ""
			if not p.adult(day) or p.prisoner_of != "":
				why = "统治者须成年且自由"
			elif w.warfare.is_at_war(p.id):
				why = "和平时才能更改推举方式"
			var b := {"active":false, "on":on, "style":style if style != "" else "地方推举", "why":why, "detail":blocked}
			a.elections[key] = b
			if blocked != "":
				continue
			var vote := _vote(w, p, a, day, lands, style)
			b.detail = vote.detail
			if not on:
				continue
			b.active = vote.winner != null
			for d in areas:
				occupied[d] = true
			if vote.winner != null and vote.winner != a.heir:
				left -= lands.size()
				_give(a, vote.winner, areas, id if kind == "kingdom" else "")


static func set_election(w: World, p: Person, kind: String, id: String, on: bool) -> Dictionary:
	if not local_laws(w) or p == null or not p.alive or not w.realms.has(p.realm) or w.ruler(p.realm) != p:
		return {"ok":false, "text":"本局未开启地方继承规则，或并非本国统治者"}
	var key := kind + ":" + id
	var b: Dictionary = distribution(w, p, w.today, true).elections.get(key, {})
	if b.is_empty():
		return {"ok":false, "text":"只能为当地允许推举的次要头衔立法"}
	if b.why != "":
		return {"ok":false, "text":b.why}
	if b.on == on:
		return {"ok":false, "text":"推举方式未改变"}
	var r: Dictionary = w.realms[p.realm]
	if on:
		if not r.has("elections"):
			r.elections = {}
		r.elections[key] = true
	else:
		r.elections.erase(key)
	return {"ok":true, "text":w.title_name(kind, id) + ("采用" + b.style if on else "恢复本国继承法")}


static func _row(kind: String, id: String, name: String, q: Person, reason: String, election := {}) -> Dictionary:
	return {"kind":kind, "id":id, "name":name, "heir":q.id if q != null else "", "reason":reason, "election":election}


static func _law_note(w: World, p: Person, a: Dictionary) -> String:
	if a.heir == null:
		return "家族无人继位，由当地贵族另推新主" if a.royal else "没有合资格的族人，领地交还领主"
	if a.royal and a.heir.realm != "" and a.heir.realm != a.rid:
		return "继承人已在%s执政，两国将合并" % w.realm_name(a.heir.realm)
	if a.use_unity:
		if a.kept != "":
			return "团结达到 70，主继承人多留一份家业"
		if a.extra != "":
			return "团结低于 30，另一名子女多得一处封地"
		if a.unity >= UNITY_TOGETHER or a.unity < UNITY_DIVIDED:
			return "可分的领地或子女不足，本次分配不变"
		return "团结达到 70 可多留一份，低于 30 可多分一郡"
	if a.unity >= 0:
		return "现行规则下，氏族团结不改变家业分配"
	var k: String = w.realms[a.rid].get("government", "") if w.realms.has(a.rid) else ""
	if k == "administrative":
		return "只传祖产，行省官职另行任命"
	if k == "nomad":
		return "家业依继承法分配，推举大汗另看会盟"
	if k == "mandala":
		return "本家领地依继承法交接，贡使往来另计"
	if not a.elections.is_empty():
		return "次要头衔可依当地传统单独推举"
	return "%s沿用%s" % [Cultures.culture_name(w.realms[a.rid].culture if a.royal else p.culture), NAMES[a.law]]


static func _title_rows(w: World, a: Dictionary, rows: Array) -> void:
	var r: Dictionary = w.realms[a.rid]
	var primary: String = NAMES[a.law] if a.heir != null else "另推新主"
	if r.get("empire", false):
		rows.append(_row("empire", "", w.title_name("empire",""), a.heir, primary))
	elif r.get("kingdoms", []).is_empty() and r.titles.is_empty():
		rows.append(_row("kingdom", a.rid, r.title, a.heir, primary))
	for kind: String in ["kingdom", "duchy"]:
		var titles: Array = r.get("kingdoms", []) if kind == "kingdom" else r.titles
		for id: String in titles:
			var b: Dictionary = a.elections.get(kind + ":" + id, {})
			var q: Person = a.crowns.get(id, a.heir) if kind == "kingdom" else a.duchies.get(id, a.heir)
			var reason := primary
			if b.get("on", false) and b.get("active", false):
				reason = b.style + "推举" if b.style != "宗族推举" else b.style
			elif kind == "duchy" and a.crowns.has(w.duchies[id].kingdom) and q != a.heir:
				reason = "随当地王位传承"
			elif q != a.heir:
				reason = "平分给其他子女"
			elif kind == "duchy" and a.kept == id:
				reason = "氏族团结，留给主继承人"
			rows.append(_row(kind, id, w.title_name(kind, id), q, reason, b))


## 只返回可序列化的值，界面在局势变化后重新请求，避免缓存过期的人物引用。
static func preview(w: World, p: Person) -> Dictionary:
	var out := {"law":"", "heir":"", "gender":"", "unity":-1, "note":"没有可传承的头衔或领地", "candidates":[], "rows":[]}
	if p == null or not p.alive:
		return out
	if w.is_landed(p):
		var a := distribution(w, p, w.today, true)
		out.law = a.law
		out.gender = a.gender
		out.unity = a.unity
		out.candidates = a.heirs.map(func(q: Person) -> String: return q.id)
		out.heir = a.heir.id if a.heir != null else ""
		out.note = _law_note(w, p, a)
		if a.royal:
			_title_rows(w, a, out.rows)
		elif a.vice != "":
			var next: Person = a.heir if a.heir != null else w.ruler(a.rid)
			out.rows.append(_row("vice", a.vice, w.duchies[a.vice].name + "副王", next, "随主继承人" if a.heir != null else "收归君主"))
		for c in a.lands:
			var owner: Person = a.owners.get(c.id)
			var reason := "随主继承人"
			if a.heir == null:
				reason = "另推新主" if a.royal else "交还领主"
			elif a.extra == c.id:
				reason = "氏族离心，另封一郡"
			elif a.kept == (c.duchy if a.royal else c.id):
				reason = "氏族团结，留给主继承人"
			elif owner != a.heir:
				reason = "随%s传承" % w.duchies[c.duchy].name if a.royal else "子女平分"
			out.rows.append(_row("county", c.id, c.name, owner, reason))
	var post := w.service.post(p) if w.service != null else ""
	if post != "" and w.by_id.has(post):
		out.rows.append(_row("post", post, w.by_id[post].name + "行省官", null, "任期官职，另行任命"))
		if out.law == "":
			out.note = "家族保有庄园，任期官职不能传给子女"
	return out
