class_name Dynasties
extends RefCounted
## 王朝、名望、声势、传承、家长和王朝长、自立门户、家族恩怨 (第 16 块 v1.11, 用户 2026-12-27 说「都按推荐」)。
## 照三代 (官方百科 Dynasty, 1.21): 一个王朝有一个或好几个家族 (World.houses 里的 dynasty 写着属于哪个王朝, 没写就是自己一个王朝);
## 每个活着的族人每月给王朝挣名望, 挣过多少定声势 (花掉不降), 花名望学传承, 全王朝都有好处。
## 名望的价钱照三代不缩小 (试跑过: 头一样大约十年, 第二样大约三十年); 要花威望的地方算三代的四分之一。

# ---- 名望 (照三代) ----
const GAIN_MEMBER := 0.02        # 没领地的族人每月
const GAIN_MEMBER_MAX := 2.0
const GAIN := {"county": 0.25, "duchy": 0.5, "kingdom": 1.0, "empire": 2.0}
const GAIN_MARRIAGE := 0.8       # 跟别家的统治者结婚, 得他头衔的八成

# ---- 声势 (照三代的十一级) ----
const LEVELS := [0, 300, 1000, 2000, 4000, 7000, 11000, 16000, 22000, 29000, 37000]
const LEVEL_NAMES := ["出身低微", "默默无闻", "有点名气", "小有名气", "名声不错", "远近闻名", "举足轻重", "大名鼎鼎", "声名显赫", "天下传扬", "万世流芳"]
const BIRTH_PRESTIGE := 25.0     # 每级: 孩子一出生的威望 (三代 100)
const MARRY_PRESTIGE := 25.0     # 每级: 跟这样的人家结亲的威望 (三代从第二级起每级 100)
const MATCH_PER_LEVEL := 5       # 说亲: 每比对方高一级 (我们定的, 最多 25)
const MATCH_MAX := 25

## 开局的声势 (我们定的: 几百年的老王族高一些); 名望都从 0 开始攒
const START_OLD := ["cerdicing", "ui_neill", "eoganacht_aine", "ui_briuin", "ui_dunlainge", "lodbrok", "dyfnwal"]
const START_FAME := {"old": 2000.0, "king": 1000.0, "lord": 300.0}
## 史料: 这三个王族都说自己是九人质尼尔的后代
const START_JOIN := {"cenel_neogain": "ui_neill", "clann_cholmain": "ui_neill", "brega": "ui_neill"}
const START_NAMES := {"ui_neill": "乌伊尼尔王朝"}
## 史料: 罗德里的儿子后来分成两家
const HISTORY_BRANCH := {"anarawd": "阿伯弗劳家族", "cadell": "迪内弗尔家族"}

# ---- 传承 (照三代): 第一样 250, 以后每样贵 500 ----
const COST := 250.0
const COST_MORE := 500.0
const STEPS := 5
const TRACKS := {
	"war": {"name": "武功", "icon": "swords", "skill": "martial", "perks": [
		["将门", "武力 +2, 骑士厉害 15%", {"prowess": 2, "knight_power": 0.15}],
		["说打就打", "宣战便宜 20%, 多追死 15% 的兵, 撤退少死 15%", {"cb_cut": 0.2, "chase": 0.15, "retreat": 0.15}],
		["沙场老手", "军事经验 +10%, 带兵时被抓、战死的机会少 25%", {"xp_martial": 0.1, "safe": 0.25}],
		["阵法", "常备兵克别人多克 15%, 打仗优势 +5", {"counter": 0.15, "advantage_army": 5}],
		["家兵", "常备兵多一队, 能养家族卫队", {"regs": 1, "house_guard": 1}]]},
	"law": {"name": "法度", "icon": "council", "skill": "stewardship", "perks": [
		["得人心", "民心 +5, 办活动便宜 30%", {"mood": 5, "act_cut": 0.3}],
		["名正言顺", "建立头衔便宜 20%, 掌控每月多涨 0.2", {"title_cut": 0.2, "control": 0.2}],
		["精打细算", "管理经验 +10%, 盖东西便宜 5%", {"xp_stewardship": 0.1, "build_cut": 0.05}],
		["共治", "有实力的封臣好感 +5; 议会里的他们多交 10% 的税和兵", {"power_liked": 5, "seat_tax": 0.1, "seat_levy": 0.1}],
		["根深蒂固", "直辖上限 +1, 在自己地上防守优势 +5", {"domain": 1, "home_advantage": 5}]]},
	"guile": {"name": "权谋", "icon": "intrigue", "skill": "intrigue", "perks": [
		["不好惹", "恐惧涨得多 20%, 平常的恐惧 +15", {"dread_gain": 0.2, "dread_base": 15}],
		["眼线多", "暗杀、绑架的机会 +10%, 内应更肯来 +10", {"hostile": 10, "agents": 10}],
		["守口如瓶", "密谋经验 +10%, 保密 +15", {"xp_intrigue": 0.1, "secrecy": 15}],
		["软硬兼施", "暴政每月多降 0.05; 怕你的封臣多交 10% 的税和兵, 吓坏的多交 20%", {"tyranny_decay": 0.05, "fear_tax": 0.1}],
		["命硬", "族里每个人有 77% 的机会躲过一次暗杀; 怕你的人更肯跟你结亲", {"luck": 0.77, "fear_yes": 1}]]},
	"blood": {"name": "血脉", "icon": "p_physique_good", "skill": "", "perks": [
		["好种子", "孩子有天生的好特点, 机会多 30%", {"good_blood": 0.3}],
		["一代更比一代强", "爸妈都有的好特点, 三成机会传得更好", {"better_blood": 0.3}],
		["洗掉坏根", "孩子有天生的坏特点, 机会少 30%", {"bad_blood": 0.3}],
		["家族相", "挑一样天生的特点, 族里的孩子 5% 有; 你的孩子 10%", {}],
		["长寿", "老得晚 5 年", {"long_life": 5}]]},
	"lore": {"name": "学问", "icon": "book", "skill": "learning", "perks": [
		["好客", "宫廷里的人好感 +10, 请客人留下便宜 30%", {"court_liked": 10, "guest_cut": 0.3}],
		["虔诚世家", "虔诚涨得快 10%, 同教派的人好感 +3", {"piety_rate": 0.1, "flock_all": 3}],
		["家学", "学识经验 +10%, 直辖领地的繁荣涨得快 20%", {"xp_learning": 0.1, "prosper_rate": 0.2}],
		["立教", "立新教派便宜 10%, 朝圣的虔诚 +30%", {"rite_cut": 0.1, "pilgrim": 0.3}],
		["会带人", "大臣干活的本事 +10%", {"task_all": 0.1}]]},
	"glory": {"name": "荣耀", "icon": "crown", "skill": "diplomacy", "perks": [
		["高门大户", "给家里人说亲, 对方更肯 +30", {"match": 30}],
		["显赫", "威望涨得快 10%, 骑士多一个, 雇佣兵便宜 10%", {"prestige_rate": 0.1, "knights": 1, "merc_cut": 0.1}],
		["会来往", "外交经验 +10%, 拉拢、交朋友、勾引快 20 天", {"xp_diplomacy": 0.1, "personal_days": 20}],
		["服众", "「刚继位」好得快 25%, 封臣不太想闹派系", {"fresh_short": 0.25, "calm_vassals": 20}],
		["人人敬重", "所有人好感 +10, 能同时拉拢两个人", {"liked": 10, "sway_twice": 1}]]},
	"kin": {"name": "亲族", "icon": "cradle", "skill": "", "perks": [
		["人丁兴旺", "生育 +10%, 异性好感 +5", {"fertility": 0.1, "charm": 5}],
		["家风", "孩子对你好感 +10, 族里的孩子老师当作多 3", {"kids_liked": 10, "bright": 3}],
		["和睦", "配偶好感 +10, 难产少 25%, 健康 +0.1", {"spouse_liked": 10, "easy_birth": 0.25, "health": 0.1}],
		["一家人", "近亲好感 +10, 同王朝的人 +5, 跟家里人拉拢、交朋友的机会 +30%", {"kin_liked": 10, "dyn_liked": 5, "kin_scheme": 30}],
		["老当益壮", "30 岁起每五年一样本事 +1, 武力不因为老下降", {"grow_old": 1}]]},
}
## 「家族相」能挑的
const LOOKS := ["beauty_good_1", "intellect_good_1", "physique_good_1", "giant", "dwarf"]
const LOOK_CHANCE := 0.05

# ---- 家长、王朝长 ----
const HEAD_LEAD := 1.1           # 照三代: 别的家长强过一成才换人
## 每月威望: [家长, 王朝长] 每个族人 (三代的四分之一)
const HEAD_PRESTIGE := {"none": [0.005, 0.0025], "land": [0.01, 0.005], "king": [0.02, 0.01]}
const HEAD_MAX := [1.25, 0.75]
const HOOK_YEARS := 100          # 自家新生的孩子欠家长的弱把柄, 用一次

## 王朝长花名望办的事 (照三代): 名望, 威望 (三代的四分之一), 分没领地、继承人、有领地三档
const DISINHERIT := [[75, 40], [150, 75], [225, 225]]
const DENOUNCE := [[50, 40], [100, 75], [125, 125]]
const RESTORE := 75
const FORGIVE := 25
const CLAIM := 150
const STOP_WAR := 75
const CALL := 75
const DISINHERIT_OPINION := -75
const DENOUNCE_OPINION := -50
const CLAIM_OPINION := -50
const CLAIM_YEARS := 20
const HARD_STRESS := 20.0
const OUT := "disinherited"
const BLAMED := "denounced"
const LONG := 100                # 「永远」的好感记多少年

# ---- 自立门户 ----
const BRANCH_PRESTIGE := 90.0    # 三代 350

# ---- 家族恩怨 (照三代: 满 100 走一级, 五十年没事往平淡走一级) ----
const TIES := {-3: "死仇", -2: "宿敌", -1: "不和", 0: "平淡", 1: "客气", 2: "友好", 3: "忠诚"}
const TIE_OPINION := 10          # 每级
const TIE_MATCH := 25
const TIE_SCHEME := 15.0
const TIE_WAR_CUT := 0.15        # 死仇宣战便宜
const TIE_QUIET := 50
const TIE_LOG := 6
## 一件事走多少 (照三代的 10 和 20, 都乘二: 我们的人少, 一辈子碰不上几件)
const TIE_BIG := 40.0
const TIE_SMALL := 20.0
## 开局的恩怨: 743 年科尔曼家的多姆纳尔杀了北乌伊尼尔的艾德·阿兰; 853 年伯格雷德娶了阿尔弗雷德的姐姐; 传说朗纳尔死在埃拉手里
const START_TIES := [["cenel_neogain", "clann_cholmain", -1, "743 年两家的国王打仗, 死了一个"], ["cerdicing", "burgred", 1, "853 年结了亲"], ["lodbrok", "aella", -3, "传说朗纳尔死在埃拉手里"]]

static var now: Dynasties = null  # Person 算好感时要问 (跟 Cultures.now 一样)
static var off := false           # 测试用: 不攒名望, 没有传承和恩怨

var w: World
var rng := RandomNumberGenerator.new()
var all := {}        # 王朝 id -> {fame 挣过多少, renown 手里多少, legacies {哪条: 学了几样}, look 家族相, head 王朝长}
var ties := {}       # "a|b" -> {lv, xp, day 上次出事, log [[哪天, 什么事, 走了多少]]}
var spared := {}     # 躲过一次暗杀的人
var _gift := {}      # 王朝 id -> {mods, skills} (加好的好处)
var _multi := {}     # 有好几个家族的王朝 -> [家族 id]
var _known := {}     # 有领地的家族 (恩怨只记这些)
var _tie_lv := {}    # 家族 -> {家族: 几级} (不是平淡的)
var _gain := {}      # 王朝 id -> 每月挣多少 (每月算)


func _init(p_world: World) -> void:
	w = p_world


# ---- 开局 ----

func setup() -> void:
	now = self
	for h in START_JOIN:
		if w.houses.has(h):
			w.houses[h].dynasty = START_JOIN[h]
	_index()
	_count()
	for d in _sorted(_gain):
		if off or not _landed_dynasty(d):
			continue
		var kings := members(d).any(func(p: Person) -> bool: return p.realm != "")
		_entry(d).fame = START_FAME["old" if START_OLD.has(d) else ("king" if kings else "lord")]
	if not off:
		for t in START_TIES:
			if w.houses.has(t[0]) and w.houses.has(t[1]):
				ties[_key(t[0], t[1])] = {"lv": t[2], "xp": 0.0, "day": w.today, "log": [[0, t[3], 0]]}
	_index_ties()
	_all_heads()


func _landed_dynasty(d: String) -> bool:
	return houses_of(d).any(func(h: String) -> bool: return _known.has(h))


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


func _entry(d: String) -> Dictionary:
	if not all.has(d):
		all[d] = {"fame": 0.0, "renown": 0.0, "legacies": {}, "look": "", "head": ""}
	return all[d]


func _index() -> void:
	_multi = {}
	for h in w.houses:
		var d: String = w.houses[h].get("dynasty", h)
		if d != h:
			if not _multi.has(d):
				_multi[d] = [d] if w.houses.has(d) else []
			_multi[d].append(h)


# ---- 查 ----

## 这个家族属于哪个王朝 (家族不详是空的)
func dyn_of(house: String) -> String:
	return w.houses[house].get("dynasty", house) if w.houses.has(house) else ""


func houses_of(d: String) -> Array:
	return _multi.get(d, [d])


func same(a: String, b: String) -> bool:
	return a != "" and b != "" and (a == b or dyn_of(a) == dyn_of(b))


func members(d: String) -> Array:
	if not _multi.has(d):
		return w.house_members(d)
	var out := []
	for h in houses_of(d):
		out.append_array(w.house_members(h))
	return out


func dyn_name(d: String) -> String:
	if START_NAMES.has(d):
		return START_NAMES[d]
	if not w.houses.has(d):
		return ""
	var n: String = w.houses[d].name
	for x in ["家族", "王族"]:
		n = n.trim_suffix(x)
	return n + "王朝"


func fame(d: String) -> float:
	return all[d].fame if all.has(d) else 0.0


func renown(d: String) -> float:
	return all[d].renown if all.has(d) else 0.0


static func level_at(v: float) -> int:
	var lv := 0
	for i in range(1, LEVELS.size()):
		if v < LEVELS[i]:
			break
		lv = i
	return lv


func level(d: String) -> int:
	return level_at(fame(d))


func learned(d: String, track: String) -> int:
	return int(all[d].legacies.get(track, 0)) if all.has(d) else 0


func total_learned(d: String) -> int:
	var n := 0
	if all.has(d):
		for t in all[d].legacies:
			n += int(all[d].legacies[t])
	return n


func next_cost(d: String) -> float:
	return COST + COST_MORE * total_learned(d)


# ---- 每月挣多少名望 ----

## 他的头衔值几档 (没有领地是空的)
func _tier(p: Person) -> String:
	if p.realm != "":
		return "empire" if w.rank_bonus(p) >= 2 else "kingdom"
	if not w.is_landed(p):
		return ""
	return "duchy" if w.viceroy_duchy(p) != "" else "county"


## 这个人的头衔给王朝多少 (上面的国王是同一个王朝的不算)
func title_gain(p: Person) -> float:
	return _title_gain(p, _tier(p))


func _title_gain(p: Person, t: String) -> float:
	if t == "":
		return 0.0
	if p.realm == "":
		var boss := w.liege_of(p)
		if boss != null and same(boss.house, p.house):
			return 0.0
	return GAIN[t]


## 跟别的王朝的统治者结婚给多少
func marriage_gain(p: Person) -> float:
	if p.former_spouses.is_empty() and p.secondary.is_empty():
		return _spouse_gain(p, w.people.get(p.spouse)) if p.spouse != "" else 0.0
	var v := 0.0
	for s in Marriage.all_spouses(w, p):
		v += _spouse_gain(p, s)
	return v


func _spouse_gain(p: Person, s: Person) -> float:
	if s == null or not s.alive or s.house == "" or same(s.house, p.house):
		return 0.0
	var t := _tier(s)
	return GAIN[t] * GAIN_MARRIAGE if t != "" else 0.0


## 每月算一遍: 每个王朝挣多少, 哪些家族有领地
func _count() -> void:
	_gain = {}
	_known = {}
	var plain := {}
	for p: Person in w.living.values():
		if not p.alive or p.house == "" or not w.houses.has(p.house):
			continue
		var d: String = w.houses[p.house].get("dynasty", p.house)
		var tier := _tier(p)
		var t := _title_gain(p, tier)
		if tier != "":
			_known[p.house] = true
		else:
			plain[d] = float(plain.get(d, 0.0)) + GAIN_MEMBER
		if p.spouse != "" or not p.secondary.is_empty():
			t += marriage_gain(p)
		# 有领地但不挣名望的同族封臣仍计入在世王朝，保留选家长、学习传承等资格。
		if t > 0.0 or (tier != "" and all.has(d)):
			_gain[d] = float(_gain.get(d, 0.0)) + t
	for d in plain:
		if _gain.has(d) or all.has(d):
			_gain[d] = float(_gain.get(d, 0.0)) + minf(GAIN_MEMBER_MAX, plain[d])


## 写给人看: {total, parts}
func gain_parts(d: String) -> Dictionary:
	var parts := []
	var n := 0
	var total := 0.0
	for p in members(d):
		var t := title_gain(p)
		if t > 0.0:
			parts.append(["%s %s" % [w.title_of(p), p.name], t])
		elif p.realm == "" and not w.is_landed(p):
			n += 1
		var m := marriage_gain(p)
		if m > 0.0:
			parts.append(["%s的婚事" % p.name, m])
	if n > 0:
		parts.append(["没领地的族人 %d 个" % n, minf(GAIN_MEMBER_MAX, n * GAIN_MEMBER)])
	for x in parts:
		total += x[1]
	return {"total": total, "parts": parts}


# ---- 家长、王朝长 ----

func house_head(h: String) -> Person:
	if not w.houses.has(h):
		return null
	var p: Person = w.people.get(w.houses[h].get("head", ""))
	return p if p != null and p.alive and p.house == h else null


func dynasty_head(d: String) -> Person:
	if not all.has(d):
		return null
	var p: Person = w.people.get(all[d].head)
	return p if p != null and p.alive and dyn_of(p.house) == d else null


func is_dynasty_head(p: Person) -> bool:
	return p != null and p.house != "" and dynasty_head(dyn_of(p.house)) == p


## 多强 (国王看兵力, 封臣看几块地; 没领地的只看辈分)
func _might(p: Person) -> float:
	if p.realm != "":
		return 1000.0 + (w.warfare.strength(p) if w.warfare != null else 0.0)
	return 10.0 * w.lands_of(p).size() if w.is_landed(p) else 0.0


## 没有指定的人接, 就挑: 有领地的、成年的、男的、年纪大的在前
func _pick_house_head(h: String) -> Person:
	var best: Person = null
	var score := -INF
	for p in w.house_members(h):
		if not p.alive or p.clergy:
			continue
		var v: float = _might(p) * 1000.0 + (500.0 if p.adult(w.today) else 0.0) + (300.0 if not p.female else 0.0) + p.age(w.today)
		if v > score or (v == score and p.id < best.id):
			score = v
			best = p
	return best


func _set_house_head(h: String, p: Person, day: int, events: Array) -> void:
	w.houses[h].head = p.id if p != null else ""
	if p == null:
		return
	p.traits.erase(OUT)  # 照三代: 当上了就不算剥夺继承权了
	p.traits.erase(BLAMED)
	if events != null and w.player != "" and w.people.has(w.player) and w.people[w.player].house == h:
		events.append({"type": "house_news", "text": "%s现在是%s的家长" % ["你" if p.id == w.player else p.name, w.house_name(h)], "day": day})


## 最强的家长当王朝长 (现在的那个没被强过一成就不换)
func _pick_dynasty_head(d: String, day: int, events: Array) -> void:
	var old := dynasty_head(d)
	var best: Person = null
	for h in houses_of(d):
		var p := house_head(h)
		if p != null and (best == null or _might(p) > _might(best)):
			best = p
	if best == null:
		return
	if best == old:
		# 兵力计算会确定当月的骑士名单。仍让在位国王排一次，避免重复计算全国兵力。
		if best.realm != "":
			_might(best)
		return
	if old != null and house_head(old.house) == old and _might(best) <= _might(old) * HEAD_LEAD:
		return
	_entry(d).head = best.id
	if old != best and houses_of(d).size() > 1 and w.player != "" and w.people.has(w.player) and dyn_of(w.people[w.player].house) == d:
		events.append({"type": "house_news", "text": "%s现在是%s的王朝长" % ["你" if best.id == w.player else best.name, dyn_name(d)], "day": day})


func _all_heads() -> void:
	for h in _sorted(_known):
		if house_head(h) == null:
			w.houses[h].head = _id(_pick_house_head(h))
	for d in _sorted(all):
		for h in houses_of(d):
			if w.houses.has(h) and house_head(h) == null:
				w.houses[h].head = _id(_pick_house_head(h))
		_pick_dynasty_head(d, w.today, [])


static func _id(p: Person) -> String:
	return p.id if p != null else ""


## 家长死了: 接他班的人接 (要是自家人), 不然挑一个
func on_death(p: Person, heir: Person, day: int, events: Array) -> void:
	if off or p.house == "" or not w.houses.has(p.house):
		return
	if w.houses[p.house].get("head", "") == p.id:
		_set_house_head(p.house, heir if heir != null and heir.house == p.house and heir.alive else _pick_house_head(p.house), day, events)
	var d := dyn_of(p.house)
	if all.has(d) and all[d].head == p.id:
		all[d].head = ""
		_pick_dynasty_head(d, day, events)
	spared.erase(p.id)


## 家长、王朝长每月多少威望: [[说明, 多少], ...]
func head_prestige(p: Person) -> Array:
	var out := []
	if off or p.house == "" or not w.houses.has(p.house):
		return out
	if w.houses[p.house].get("head", "") == p.id:
		out.append(["家长", minf(HEAD_MAX[0], _head_sum(w.house_members(p.house), p, 0))])
	var d := dyn_of(p.house)
	if all.has(d) and all[d].head == p.id:
		out.append(["王朝长", minf(HEAD_MAX[1], _head_sum(members(d), p, 1))])
	return out


func _head_sum(list: Array, me: Person, k: int) -> float:
	var v := 0.0
	for q in list:
		if q != me:
			v += HEAD_PRESTIGE["king" if q.realm != "" else ("land" if w.is_landed(q) else "none")][k]
	return v


# ---- 传承 ----

## 一个王朝学到的好处先加好
func _refresh(d: String) -> void:
	var g := {"mods": {}, "skills": []}
	for t in all[d].legacies:
		for i in int(all[d].legacies[t]):
			var perk: Array = TRACKS[t].perks[i]
			for k in perk[2]:
				if Traits.SKILLS.has(k):
					g.skills.append([k, "传承「%s」" % TRACKS[t].name, int(perk[2][k])])
				else:
					g.mods[k] = float(g.mods.get(k, 0.0)) + float(perk[2][k])
	_gift[d] = g


## 给这个人的 (Lifestyle.refresh 用)
func give(p: Person, m: Dictionary, sk: Dictionary) -> void:
	if off or p.house == "":
		return
	var g: Dictionary = _gift.get(dyn_of(p.house), {})
	if g.is_empty():
		return
	for k in g.mods:
		m[k] = float(m.get(k, 0.0)) + g.mods[k]
	for x in g.skills:
		Lifestyle._skill(sk, x[0], x[1], x[2])


func gifted(p: Person) -> bool:
	return not off and p.house != "" and _gift.has(dyn_of(p.house))


func learn_problem(p: Person, track: String) -> String:
	var d := dyn_of(p.house)
	if not is_dynasty_head(p):
		return "要王朝长来定"
	if learned(d, track) >= STEPS:
		return "学满了"
	if renown(d) < next_cost(d):
		return "名望不够 (有 %d, 要 %d)" % [int(renown(d)), int(next_cost(d))]
	return ""


## look: 「血脉」第四样要挑的特点
func learn(p: Person, track: String, look := "") -> Dictionary:
	var why := learn_problem(p, track)
	if why != "":
		return {"ok": false, "text": why}
	var d := dyn_of(p.house)
	if track == "blood" and learned(d, track) == 3:
		if not LOOKS.has(look):
			return {"ok": false, "text": "先挑一样特点", "pick": true}
		all[d].look = look
	all[d].renown -= next_cost(d)
	all[d].legacies[track] = learned(d, track) + 1
	_refresh(d)
	for q in members(d):
		w.lifestyle.refresh(q)
	var perk: Array = TRACKS[track].perks[learned(d, track) - 1]
	return {"ok": true, "text": "%s有了传承「%s」: %s" % [dyn_name(d), perk[0], perk[1] if perk[2].size() > 0 else "族里的孩子更容易「%s」" % Traits.get_trait(all[d].look).name]}


## 电脑: 先学完进度最多的那条 (照三代); 一条都没开始就照本事挑
func _ai_learn(d: String, day: int, events: Array) -> void:
	var p := dynasty_head(d)
	if p == null or p.id == w.player or renown(d) < next_cost(d):
		return
	var best := ""
	var most := 0
	for t in TRACKS:
		var n := learned(d, t)
		if n < STEPS and n > most:
			most = n
			best = t
	if best == "":
		var open := TRACKS.keys().filter(func(t: String) -> bool: return learned(d, t) < STEPS)
		if open.is_empty():
			return
		var skill: String = p.education.skill if not p.education.is_empty() else ""
		var fits := open.filter(func(t: String) -> bool: return TRACKS[t].skill == skill)
		best = fits[0] if not fits.is_empty() and rng.randf() < 0.6 else open[rng.randi_range(0, open.size() - 1)]
	var r := learn(p, best, LOOKS[rng.randi_range(0, 2)])
	if r.ok and w.player != "" and w.people.has(w.player) and dyn_of(w.people[w.player].house) == d:
		events.append({"type": "house_news", "text": r.text, "day": day})


# ---- 孩子 ----

## 孩子天生特点的机会 (血脉): 给 Traits.inherit_congenital
func blood_luck(p: Person) -> Dictionary:
	if off or p.house == "":
		return {}
	var d := dyn_of(p.house)
	var n := learned(d, "blood")
	if n == 0:
		return {}
	var mine := w.player != "" and (p.father == w.player or p.mother == w.player)
	return {"good": 1.3, "bad": 0.7 if n >= 3 else 1.0, "better": 0.3 if n >= 2 else 0.0,
			"look": all[d].look if n >= 4 else "", "look_chance": LOOK_CHANCE * (2.0 if mine else 1.0)}


func on_birth(p: Person) -> void:
	if off or p.house == "" or not w.houses.has(p.house):
		return
	p.prestige += BIRTH_PRESTIGE * level(dyn_of(p.house))
	if gifted(p):
		w.lifestyle.refresh(p)
	var h := house_head(p.house)
	if h != null and h != p:
		h.hooks[p.id] = {"strong": false, "used": -100000, "secret": ["", "", 0], "until": w.today + HOOK_YEARS * GameDate.YEAR_DAYS}


## 「老当益壮」: 30 岁起每五年
func _birthday(p: Person, day: int) -> void:
	var a := p.age(day)
	if a < 30 or a % 5 != 0 or p.age(day - 31) == a or p.mod("grow_old") == 0.0:
		return
	var s: String = Traits.SKILLS[rng.randi_range(0, Traits.SKILLS.size() - 1)]
	p.base_skills[s] = int(p.base_skills.get(s, 0)) + 1


# ---- 说亲 ----

## 声势差几级、两家有没有恩怨: [[说明, 多少], ...]
func match_parts(me: Person, them: Person) -> Array:
	var out := []
	if off or me == null or me.house == "" or them.house == "" or same(me.house, them.house):
		return out
	var gap := clampi((level(dyn_of(me.house)) - level(dyn_of(them.house))) * MATCH_PER_LEVEL, -MATCH_MAX, MATCH_MAX)
	if gap != 0:
		out.append(["你家的声势比他家%s" % ("高" if gap > 0 else "低"), gap])
	var lv := tie_level(me.house, them.house)
	if lv != 0:
		out.append(["两家%s" % TIES[lv], TIE_MATCH * signi(lv)])
	return out


## 跟有声势的人家结亲涨多少威望
func marry_prestige(house: String) -> float:
	return 0.0 if off else MARRY_PRESTIGE * maxi(0, level(dyn_of(house)) - 1)


# ---- 王朝长办的事 ----

## 没领地 0、哪国的继承人 1、有领地 2
func _rank(p: Person) -> int:
	if p.realm != "" or w.is_landed(p):
		return 2
	var rid := w.kin_realm(p)
	if rid != "" and w.realms.has(rid) and w.heir(rid, w.today) == p:
		return 1
	return 0


func cost_of(kind: String, p: Person) -> Array:
	match kind:
		"disinherit":
			return [0, 0] if p.has_trait("bastard") or p.has_trait("disputed") else DISINHERIT[_rank(p)]
		"denounce":
			return DENOUNCE[_rank(p)]
		"restore":
			return [RESTORE, 0]
		"forgive":
			return [FORGIVE, 0]
		"claim":
			return [CLAIM, 0]
		"stop":
			return [STOP_WAR, 0]
	return [CALL, 0]


static func _cost_text(c: Array) -> String:
	if c[0] == 0 and c[1] == 0:
		return "不要钱"
	return "花 %d 名望%s" % [c[0], ", %d 威望" % c[1] if c[1] > 0 else ""]


## 王朝长能不能对族人做这件事 (空 = 能)
func act_problem(m: Person, p: Person, kind: String) -> String:
	if not is_dynasty_head(m):
		return "要王朝长来办"
	if m == p or not same(m.house, p.house):
		return "他不是你王朝的人"
	if Rites.apart(m.own_rite(), p.own_rite()):
		return "跟你信的教不一样"
	match kind:
		"disinherit":
			if p.has_trait(OUT):
				return "已经剥夺了"
			if w.intrigue.held_by(m, p):
				return "%s攥着你的把柄" % p.name
			if w.home_realm(p) != w.realm_of_person(m) and not _descends(p, m):
				return "要在你的国家里, 或者是你的后代"
		"restore":
			if not p.has_trait(OUT):
				return "他没被剥夺"
		"denounce":
			if p.has_trait(BLAMED):
				return "已经谴责了"
			if w.intrigue.held_by(m, p):
				return "%s攥着你的把柄" % p.name
		"forgive":
			if not p.has_trait(BLAMED):
				return "他没被谴责"
		"claim":
			var t := claim_on(p)
			if t == "":
				return "他没有领地"
			if m.claims.has(t):
				return "你已经有宣称了"
			if p.realm != "" and p.realm == w.realm_of_person(m):
				return "他是你的国王" if m.realm == "" else "你自己的国家"
		"stop":
			if kin_wars(p).is_empty():
				return "他没有打族里的人"
			if w.warfare.hostile(m.id, p.id):
				return "你正在跟他打仗"
	var c := cost_of(kind, p)
	if renown(dyn_of(m.house)) < c[0]:
		return "名望不够 (有 %d, 要 %d)" % [int(renown(dyn_of(m.house))), c[0]]
	if m.prestige < c[1]:
		return "威望不够 (有 %d, 要 %d)" % [int(m.prestige), c[1]]
	return ""


func _descends(p: Person, m: Person) -> bool:
	return Marriage.ancestors(w, p).has(m.id)


## 能要哪个头衔: 国王的国家, 封臣的第一块地
func claim_on(p: Person) -> String:
	if p.realm != "":
		return "realm:" + p.realm
	var ls := w.lands_of(p)
	return "county:" + ls[0].id if not ls.is_empty() else ""


## 他带头打族里人的仗
func kin_wars(p: Person) -> Array:
	return w.warfare.wars_of(p.id).filter(func(x: Dictionary) -> bool:
		return x.attacker == p.id and w.people.has(x.defender) and same(w.people[x.defender].house, p.house) and not x.has("f"))


func act_desc(m: Person, p: Person, kind: String) -> String:
	var c := _cost_text(cost_of(kind, p))
	match kind:
		"disinherit":
			return "%s; 他不能再继承, 永远恨你%s" % [c, ", 你压力 +%d" % int(m.stress_gain(HARD_STRESS)) if _soft(m) else ""]
		"restore":
			return "%s; 他又能继承了" % c
		"denounce":
			return "%s; 他名声坏了, 同族的人关他不算暴政%s" % [c, ", 你压力 +%d" % int(m.stress_gain(HARD_STRESS)) if _soft(m) else ""]
		"forgive":
			return "%s; 不再谴责他" % c
		"claim":
			return "%s; 你对%s有宣称, 他好感 %d" % [c, w.realm_name(p.realm) if p.realm != "" else w.lands_of(p)[0].name if not w.lands_of(p).is_empty() else "", CLAIM_OPINION]
	return "%s; 他打族里人的仗都停下来" % c


static func _soft(m: Person) -> bool:
	return m.has_trait("compassionate") or m.has_trait("forgiving")


func act(m: Person, p: Person, kind: String, day: int, events: Array) -> Dictionary:
	var why := act_problem(m, p, kind)
	if why != "":
		return {"ok": false, "text": why}
	var c := cost_of(kind, p)
	all[dyn_of(m.house)].renown -= c[0]
	m.prestige -= c[1]
	var years := day + LONG * GameDate.YEAR_DAYS
	match kind:
		"disinherit":
			p.traits.append(OUT)
			p.remember(m.id, "剥夺了我的继承权", DISINHERIT_OPINION, years, true)
			if _soft(m):
				m.add_stress(HARD_STRESS)
			return {"ok": true, "text": "%s不能再继承了" % p.name}
		"restore":
			p.traits.erase(OUT)
			p.memories = p.memories.filter(func(x: Dictionary) -> bool: return x.text != "剥夺了我的继承权")
			return {"ok": true, "text": "%s又能继承了" % p.name}
		"denounce":
			p.traits.append(BLAMED)
			p.crimes["被族里谴责"] = day + Feudal.CRIME_YEARS * GameDate.YEAR_DAYS
			p.remember(m.id, "当众谴责我", DENOUNCE_OPINION, years, true)
			if _soft(m):
				m.add_stress(HARD_STRESS)
			return {"ok": true, "text": "当众谴责了%s" % p.name}
		"forgive":
			p.traits.erase(BLAMED)
			p.crimes.erase("被族里谴责")
			p.memories = p.memories.filter(func(x: Dictionary) -> bool: return x.text != "当众谴责我")
			return {"ok": true, "text": "原谅了%s" % p.name}
		"claim":
			m.claims.append(claim_on(p))
			p.remember(m.id, "要我的领地", CLAIM_OPINION, day + CLAIM_YEARS * GameDate.YEAR_DAYS, true)
			if m.has_trait("content") or m.has_trait("generous"):
				m.add_stress(HARD_STRESS)
			return {"ok": true, "text": "你对%s有了宣称" % (w.realm_name(p.realm) if p.realm != "" else w.lands_of(p)[0].name)}
	for x in kin_wars(p):
		w.warfare.end_war(x, "white", day, events)
	return {"ok": true, "text": "%s停手了" % p.name}


# ---- 叫族人参战 ----

## 能叫来打这场仗的族人 (国王): [[人, 要多少名望], ...]。家长叫自家人不要钱, 王朝长叫别家的 75
func callable(m: Person, war: Dictionary) -> Array:
	var out := []
	if off or m.house == "" or war.has("f"):
		return out
	var own := house_head(m.house) == m
	var top := is_dynasty_head(m)
	if not own and not top:
		return out
	for q in members(dyn_of(m.house)):
		if q == m or q.realm == "" or w.warfare.side(war, q.id) != 0 or Rites.apart(m.own_rite(), q.own_rite()):
			continue
		if m.realm != "" and w.realms.has(m.realm) and w.allies(m.realm).has(q.realm):
			continue  # 盟友另外叫
		if q.house == m.house and own:
			out.append([q, 0])
		elif top and q.house != m.house:
			out.append([q, CALL])
	return out


## 叫一个族人: 不肯来名望也花掉 (照三代)
func call_kin(m: Person, war: Dictionary, q: Person, cost: int) -> Dictionary:
	var d := dyn_of(m.house)
	if renown(d) < cost:
		return {"ok": false, "text": "名望不够 (有 %d, 要 %d)" % [int(renown(d)), cost]}
	if cost > 0:
		all[d].renown -= cost
	return w.warfare.call_ally(war, m, q)


# ---- 自立门户 ----

## 家族里还活着的长辈 (直系)
func _elder(p: Person) -> Person:
	for id in Marriage.ancestors(w, p):
		if id != p.id and w.people.has(id) and w.people[id].alive and w.people[id].house == p.house:
			return w.people[id]
	return null


func branch_problem(p: Person) -> String:
	if not World.Dispute.current(w,p).is_empty():
		return "请先处理继位争议"
	if off or p.house == "":
		return "没有家族"
	if not p.adult(w.today):
		return "还没成年"
	if house_head(p.house) == p:
		return "你就是家长"
	if p.realm == "" and not w.is_landed(p):
		return "要有领地"
	if p.has_trait("bastard"):
		return "私生子不能自立门户"
	if p.has_trait("devoted") or p.clergy:
		return "你是修士"
	if not w.legal_children(p).any(func(c: Person) -> bool: return c.alive):
		return "还没有孩子"
	var e := _elder(p)
	if e != null:
		return "长辈%s还在" % e.name
	if p.realm == "":
		var h := house_head(p.house)
		if h != null and h.realm != "" and w.realms.has(h.realm) and Succession.candidates(w, h.realm, h, w.today).slice(0, 3).has(p):
			return "你排在家长的前三个继承人里"
	return ""


## 新家族叫什么: 史料里有的照史料, 别的用都城 (或者第一块地) 的名字
func branch_name(p: Person) -> String:
	if HISTORY_BRANCH.has(p.id):
		return HISTORY_BRANCH[p.id]
	var c: Dictionary = {}
	if p.realm != "" and w.realms.has(p.realm):
		c = w.by_id.get(w.realms[p.realm].get("capital", ""), {})
	if c.is_empty() and not w.lands_of(p).is_empty():
		c = w.lands_of(p)[0]
	var n: String = (c.name if not c.is_empty() else p.name) + "家族"
	for h in w.houses:
		if w.houses[h].name == n:
			return p.name + "家族"
	return n


## 他和他的后代 (还在这个家族里、不是家长的) 成一个新家族
func branch(p: Person, day: int, events: Array) -> Dictionary:
	var why := branch_problem(p)
	if why != "":
		return {"ok": false, "text": why}
	return _found_branch(p,day,events,branch_name(p))


func _found_branch(p:Person,day:int,events:Array,name:String) -> Dictionary:
	var old := p.house
	var id := w._new_house(p, "从%s分出来的" % w.house_name(old))
	var h: Dictionary = w.houses[id]
	h.name = name
	h.dynasty = dyn_of(old)
	h.head = p.id
	if p.realm != "" and w.realms.has(p.realm):
		h.color = w.realms[p.realm].color
		h.design = w.realms[p.realm].index
		w.realms[p.realm].house = id
	_move(p, old, id)
	w._house_dirty = true
	w._kin_dirty = true
	_index()
	_known[id] = true
	p.prestige += BRANCH_PRESTIGE
	events.append({"type": "branch", "person": p.id, "house": id, "from": old, "day": day})
	return {"ok": true, "text": "%s自立门户: %s" % [p.name, name], "house": id}


func _move(p: Person, from: String, to: String) -> void:
	p.house = to
	for c in w.legal_children(p):
		if c.house == from:
			_move(c, from, to)


func decisions(p: Person) -> Array:
	if off or p.house == "" or house_head(p.house) == p or house_head(p.house) == null:
		return []
	var why := branch_problem(p)
	return [{"id": "branch", "name": "自立门户", "icon": "tree", "desc": "你和你的后代成一个新家族, 你当家长, 威望 +%d" % int(BRANCH_PRESTIGE), "ok": why == "", "why": why, "harsh": true,
			"do": func(ev: Array) -> Dictionary: return branch(p, w.today, ev)}]


# ---- 恩怨 ----

static func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func _index_ties() -> void:
	_tie_lv = {}
	for k in ties:
		var lv := int(ties[k].lv)
		if lv == 0:
			continue
		var h: PackedStringArray = k.split("|")
		for i in 2:
			if not _tie_lv.has(h[i]):
				_tie_lv[h[i]] = {}
			_tie_lv[h[i]][h[1 - i]] = lv


func tie_level(a: String, b: String) -> int:
	if off or not _tie_lv.has(a):
		return 0
	return _tie_lv[a].get(b, 0)


## a 对 b 做了一件事, 两家的关系走一点 (v > 0 变好)
func bump(a: Person, b: Person, v: float, what: String) -> void:
	if off or a == null or b == null or a.house == "" or b.house == "" or a.house == b.house:
		return
	if not _known.has(a.house) or not _known.has(b.house):
		return
	var k := _key(a.house, b.house)
	if not ties.has(k):
		ties[k] = {"lv": 0, "xp": 0.0, "day": w.today, "log": []}
	var t: Dictionary = ties[k]
	t.day = w.today
	t.log.append([w.today, what, int(v)])
	t.log = t.log.slice(-TIE_LOG)
	t.xp += v
	var lv := int(t.lv)
	while absf(t.xp) >= 100.0:
		var to := clampi(lv + signi(int(t.xp)), -3, 3)
		if to == lv:
			t.xp = 99.0 * signf(t.xp)
			break
		lv = to
		t.xp -= 100.0 * signf(t.xp)
	if lv != int(t.lv):
		t.lv = lv
		_index_ties()
		_news.append([a.house, b.house, lv])


var _news: Array = []   # 关系走了一级的: 每月报给玩家


## 两家人的事 (谁对谁, 走多少, 写在记录里的话)
func good(a: Person, b: Person, what: String, big := false) -> void:
	bump(a, b, TIE_BIG if big else TIE_SMALL, what)


func bad(a: Person, b: Person, what: String, big := true) -> void:
	bump(a, b, -(TIE_BIG if big else TIE_SMALL), what)


## 五十年没事, 往平淡走一级
func _cool(day: int) -> void:
	var changed := false
	for k in ties.keys():
		var t: Dictionary = ties[k]
		if day - int(t.day) < TIE_QUIET * GameDate.YEAR_DAYS:
			continue
		if int(t.lv) == 0:
			ties.erase(k)
			continue
		t.lv = int(t.lv) - signi(int(t.lv))
		t.xp = 0.0
		t.day = day
		changed = true
	if changed:
		_index_ties()


## 这个家族的恩怨: [[别家, 记录], ...], 恩怨深的在前
func ties_of(h: String) -> Array:
	var out := []
	for k in ties:
		var x: PackedStringArray = k.split("|")
		if x[0] == h or x[1] == h:
			var o := x[1] if x[0] == h else x[0]
			if w.houses.has(o) and not w.house_members(o).is_empty():
				out.append([o, ties[k]])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var va := absf(float(a[1].lv) * 100.0 + float(a[1].xp))
		var vb := absf(float(b[1].lv) * 100.0 + float(b[1].xp))
		return va > vb if va != vb else a[0] < b[0])
	return out


# ---- 每月 ----

func monthly(day: int, events: Array) -> void:
	now = self
	if off:
		return
	_count()
	for d in _gain:
		if not all.has(d) and not _landed_dynasty(d):
			continue
		var e := _entry(d)
		var before := level_at(e.fame)
		e.fame += _gain[d]
		e.renown += _gain[d]
		if level_at(e.fame) > before and w.player != "" and w.people.has(w.player) and dyn_of(w.people[w.player].house) == d:
			events.append({"type": "house_news", "text": "%s的声势升到了「%s」" % [dyn_name(d), LEVEL_NAMES[level_at(e.fame)]], "day": day})
	var year: bool = int(GameDate.from_day(day)[1]) == 1
	if year:
		for h in _sorted(_known):
			if house_head(h) == null:
				_set_house_head(h, _pick_house_head(h), day, events)
		_cool(day)
	# _gain 已包括所有仍有族人的已知王朝。绝嗣的王朝保留原始记录，无须再逐月选举。
	for d in _sorted(_gain):
		if not all.has(d):
			continue
		if year or dynasty_head(d) == null:
			_pick_dynasty_head(d, day, events)
		_ai_learn(d, day, events)
		if learned(d, "kin") >= STEPS:
			for p in members(d):
				_birthday(p, day)
	if not _gift.is_empty():
		for p: Person in w.living.values():
			if p.mods.is_empty() and gifted(p):
				w.lifestyle.refresh(p)  # 新进这个王朝的人
	if year:
		_ai_branch(day, events)
	if not _news.is_empty():
		var me := w.me()
		for x in _news:
			if me != null and (x[0] == me.house or x[1] == me.house):
				events.append({"type": "house_news", "text": "你家跟%s现在是「%s」" % [w.house_name(x[1] if x[0] == me.house else x[0]), TIES[x[2]]], "day": day})
		_news = []


## 电脑自立门户: 当国王的常见, 当封臣的少 (照三代 1.4 以后)
func _ai_branch(day: int, events: Array) -> void:
	for h in _sorted(_known):
		for p in w.house_members(h).duplicate():
			if p.id == w.player or (p.realm == "" and not w.is_landed(p)):
				continue
			if rng.randf() < (0.1 if p.realm != "" else 0.01) and branch_problem(p) == "":
				branch(p, day, events)


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"all": all, "ties": ties, "spared": spared, "seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	now = self
	all = {}
	ties = {}
	spared = {}
	_gift = {}
	_news = []
	_index()
	if not d.has("all"):  # 旧存档: 照开局补上
		setup()
		return
	for k in _sorted(d.all):
		var e: Dictionary = d.all[k]
		var lg := {}
		for t in TRACKS:
			if e.legacies.has(t):
				lg[t] = int(e.legacies[t])
		all[k] = {"fame": float(e.fame), "renown": float(e.renown), "legacies": lg, "look": e.look, "head": e.head}
		if not lg.is_empty():
			_refresh(k)
	for k in _sorted(d.ties):
		var t: Dictionary = d.ties[k]
		ties[k] = {"lv": int(t.lv), "xp": float(t.xp), "day": int(t.day), "log": t.log.map(func(x: Array) -> Array: return [int(x[0]), x[1], int(x[2])])}
	spared = d.get("spared", {})
	rng.seed = int(d.seed)
	rng.state = int(d.state)
	_count()
	_index_ties()
	for p in w.living.values():
		if gifted(p):
			w.lifestyle.refresh(p)
