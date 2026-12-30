class_name Person
extends RefCounted
## 一个人: 名字、性别、生日、文化、长相基因, 还有性格特点、本事、健康、压力, 对别人的好感;
## 家人 (父母、配偶; 孩子和兄弟姐妹从父母推出来, 见 World)、家族、活着没有、威望。
## 第 4 块: 订婚、怀孕、小时候的性格、学什么、老师 (监护人)。
## 第 5 块: 封臣 (给哪个国家当封臣、合同)、金钱、暴政、关大牢、记仇记恩 (memories)。
## 本事、健康、好感都是现算的, 每样都能列出「哪一项加了多少」(鼠标指着时给人看)。

const ADULT := 16
const STRESS_PER_LEVEL := 100.0
const MAX_STRESS := 400.0     # 照三代: 0–400, 100 一档, 第 3 档是 300 以上 (第 8 块从 300 改成 400)
const COPING_DECAY := 0.2     # 每个排解压力的毛病让压力降得快 20% (照三代)
const STRESS_DECAY := 5.0   # 每年自己降多少 (冷静的人降两倍); 第 18 块从 15 改成 5 (用户 2026-12-27 同意), 压力主要靠活动降
const CULTURE_NAMES := {
	"anglo_saxon": "盎格鲁-撒克逊人", "norse": "诺斯人", "norse_gael": "诺斯-盖尔人", "gaelic": "盖尔人",
	"welsh": "威尔士人", "cornish": "康沃尔人", "cumbric": "坎布里亚人", "pictish": "皮克特人", "danelaw": "丹麦法区人",
}
const HEALTH_BANDS := [[1.0, "很差"], [2.5, "差"], [4.0, "一般"], [5.5, "好"], [INF, "很好"]]
const SPOUSE_SHARE := 5       # 国王的配偶: 本事的五分之一加给国王
# 小孩身子弱 (第 4 块: 用户定的大约五个孩子里一个长不到 16 岁; 史实大约三分之一)。开局设置「孩子夭折」能换 (Rules.CHILD_HEALTH)
static var now := 0           # 今天 (World.today 跟着改; 好感里看年纪要用)
static var child_health := [-1.5, -0.8, 0.0, 0.0]  # 不满 1 岁, 1 到 4 岁, 5 到 9 岁, 10 到 15 岁
const DUNGEON_HEALTH := -1.5  # 关在地牢里 (照三代: 地牢伤身体)

var id: String
var name: String
var female := false
var birth_day: int            # 生日 (GameDate 的第几天)
var birth_estimated := false  # 生年史料没记, 是估计的
var culture: String
var dna: Dictionary           # 长相基因 (Portrait.random_dna)
var rank := ""                # "king" 国王、"noble" 贵族、"" 平民
var realm := ""               # 统治哪个国家 (不是统治者就是空的)
var note := ""                # 史料说明 (给人看的)
var traits: Array = []        # 性格和天生的特点 (traits.json 里的 id)
var education := {}           # {skill, level}: 学的哪一样、第几档 (1 差 2 一般 3 好 4 出色)
var base_skills := {}         # 本事的底子
var stress := 0.0
var father := ""              # 父亲的 id (不知道就是空的)
var mother := ""
var spouse := ""              # 配偶的 id (对方死了也还记着, 再结婚时挪到 former_spouses)
var former_spouses: Array = [] # 以前的配偶 (死了的)
var secondary: Array = []     # 次妻 (爱尔兰古法: 男人在正妻 spouse 之外还能再娶, 见 Marriage.max_wives)
var homeland := ""            # 出身哪个王国 (england / scotland / wales / ireland), 爱尔兰古法要看
var betrothed := ""           # 订了婚的人 (都满 16 岁就成亲)
var pregnant := {}            # 怀孕了: {father: 孩子父亲的 id, due: 哪天生}; 空 = 没怀孕
var last_birth := -100000     # 上次生孩子是哪天 (生完几个月不会马上又怀上)
var focus := ""               # 6 岁开始学什么 (外交、军事、管理、密谋、学识里的一样)
var guardian := ""            # 老师 (三代叫「监护人」) 的 id
var edu_points := 0.0         # 学了几年攒下的分数, 16 岁时定教育的档次
var edu_years := 0            # 学了几年
var taught: Array = []        # 老师传给他的性格 (16 岁时一半机会留下)
var spouse_ref: WeakRef       # 配偶 (World 结婚时接上; 国王的本事有配偶帮忙)
var liege_realm := ""         # 封臣: 给哪个国家当封臣 (国王自己是空的; 领地在 World.counties 的 lord 里)
var contract := 1             # 封臣的合同: 0 少交、1 照常、2 多交 (见 Feudal)
var gold := 0.0               # 金钱
var tyranny := 0.0            # 暴政 (做了不正当的事, 封臣都不高兴; 每月慢慢降)
var prisoner_of := ""         # 关在谁的大牢里 (空 = 没关)
var dungeon := false          # 关在地牢里 (不然是软禁)
var crimes := {}              # 犯过的罪: {"抗命": 到哪天为止} (有罪的人关起来、收回领地都不算暴政)
var memories: Array = []      # 记着别人对他做过的事: [{who, text, value, until}] (好感里加减; 过期了 World 每月删掉)
var house := ""               # 家族 id (空 = 家族不详)
var alive := true
var death_day := -1           # 哪天死的
var prestige := 0.0           # 威望
var claims: Array = []        # 宣称 (第 6 块): "realm:国家" 王位、"county:领地"; 父母去世时没接上班的子女有 (照三代)
var weak_claims: Array = []   # 从父母那里传下来的宣称 (照三代的「没有主张的宣称」: 能用来宣战, 不会再往下传)
var levy_ratio := 1.0         # 兵补到了几成 (打完仗解散后每月补一成)
var secrets: Array = []       # 秘密 (第 7 块): [{type: murder 杀过人 / attempted_murder 谋杀未遂, target, day, known: [谁知道], exposed}]
var hooks := {}               # 把柄 (第 7 块): 攥着谁的 -> {strong, used: 上次用是哪天, secret: [靠哪个秘密]}
var scheme_blocked: Array = []  # 不能再搞的阴谋 ("sway:人的 id": 拉拢过没成)
var break_level := 0          # 压力崩溃到了第几档 (第 8 块: 第一次过 100 / 200 / 300 时崩溃, 五年最多一次)
var last_break := -100000     # 上次崩溃是哪天
var conditions: Array = []    # 一阵子的身体状况 (第 8 块: 落马受伤、咳嗽……): [{text, health, until}]
var decision_used := {}       # 决议上次用是哪天 (有冷却的: 解压的决议三年一次)
var boons: Array = []         # 一阵子每月多收 (少收) 的钱 (第 8 块: 集市、金匠、强盗……): [{text, gold, until}]
var court := ""               # 请来住在谁的宫廷 (第 9 块: 当大臣请来的本地人; 议会的 key)
var clergy := false           # 修士 (第 9 块: 基督徒的宫廷牧师请来的修士, 不结婚)
var council_opinion := {}     # 议会带来的好感 (不存档, World 每月重算): 对谁 -> [[说明, 加减], ...]
var matrilineal := false      # 这门婚事是随母婚 (女的这边记: 孩子算她的家族; 照三代)
var lovers: Array = []        # 情人的 id (两边都记; 第 12 块, 见 Love)
var avoid: Array = []         # 跟谁避孕
var real_father := ""         # 亲生父亲, 跟大家以为的不一样、或者没认的时候才写 (大家以为的写在 father)
var acknowledged := false     # 私生子: 父亲认了
var rite := ""                # 教派 (第 13 块, 见 Faith; World 放进世界时按文化补上)
var piety := 0.0              # 虔诚
var hostage_of := ""          # 在哪个国家当人质 (第 10 块, 见 Household)
var guest_until := 0          # 来做客, 住到哪天 (0 = 不是客人)
var care := 0.0               # 宫廷的医生、奶妈照顾: 健康加多少 (不存档, 每月重算)
var awe := 0.0                # 宫廷的勇士: 平常的恐惧加多少 (不存档)
var tenet := ""               # 个人信条 (第 13 块第二版, 见 Church; 数据在 Rites.TENETS)
var peace := 0.0              # 心安里做过的事那一份 (朝圣、被逐出教会……), 每月淡掉
var journey := {}             # 出门在外 (第 18 块, 见 Activities): {act 哪个活动, to, path, leg, at, back, kit, kind}; 旧存档是 {to, until}
var visited := {}             # 到过的地及见过的名胜, 见 Roaming
var feats := {}               # 办过、去过几次: {hunt, feast, pilgrim}
var concubines: Array = []    # 妾的 id (信北欧旧神的男人)
var concubine_of := ""        # 她是谁的妾
var fresh := 0.0              # 刚继位: 封臣好感减多少, 每月慢慢没了 (第 11 块, 见 Factions.FRESH)
var way := ""                 # 生活方式的重点 (第 12 块, 见 Lifestyle.WAYS)
var way_day := -100000        # 哪天选的 (五年能换一次)
var xp := {}                  # 每个方向攒了多少经验
var points := {}              # 每个方向还有几点没用 ("any" 哪个方向都能用)
var perks: Array = []         # 学会的技能 ("树的 id + 第几项")
var perks_reset := false      # 洗掉重学过了
var life_begun := false       # 按年纪补过技能了
var friends: Array = []       # 朋友的 id (两边都记)
var rivals: Array = []
var best_friend := ""
var nemesis := ""
var origins := {}             # 交情的由来，不随往事翻页或好感到期而消失
var past := []                # 本人公开经历。与会过期的好感修正 memories 分开
var celibate := false         # 守贞
var doom := 0                 # 寿数到了的那天 (技能「知天命」提前一年知道; 0 = 不知道)
var dark := {}                # 用刑学来的本事: {intrigue / prowess: 加过几次}
var tongues: Array = []      # 学会的别国的话 (第 14 块; 自己的话不写)
var learning := {}           # 正在学的话 {lang, done}
var mods := {}                # 重点和技能的好处加总 (不存档, Lifestyle.refresh 重算)
var life_skills := {}         # 重点和技能加的本事: 本事 -> [[说明, 加多少]] (不存档)
var dread := 0.0              # 恐惧 (照三代 0–100): 酷刑、刺瞎、阉割、处死会涨, 每月往「本来的恐惧」走 0.5


## 在某一天几岁 (过了生日才算长一岁; 死了的人停在死的那年)
func age(day: int) -> int:
	if not alive:
		day = mini(day, death_day)
	return floori((day - birth_day) / float(GameDate.YEAR_DAYS))


func adult(day: int) -> bool:
	return (day if alive else mini(day, death_day)) - birth_day >= ADULT * GameDate.YEAR_DAYS


func own_rite() -> String:
	return rite if rite != "" else Rites.default_rite(culture)


## 信仰: "christian" 基督教、"norse" 北欧旧神
func faith() -> String:
	return Rites.faith_of(own_rite())


## 重点和技能给的一样好处加了多少 (没有就是 0; 名字见 Lifestyle)
func mod(k: String) -> float:
	return mods.get(k, 0.0)


## 他的教派讲不讲男女平等
func equal_rite() -> bool:
	return Rites.rule(own_rite(), "gender") == "equal"


## 逝者的服饰和相貌一样，停留在生前。
func dress_period(day: int) -> int:
	var when := day if alive else mini(day, death_day)
	if when >= 1350 * GameDate.YEAR_DAYS:
		return 2
	return 1 if when >= 1200 * GameDate.YEAR_DAYS else 0


## 局部衣冠变迁以自然年为准，逝者的衣装保留在离世的那一年。
func portrait_year(day: int) -> int:
	return (day if alive else mini(day, death_day)) / GameDate.YEAR_DAYS


## 画头像要的东西
func looks(day: int) -> Dictionary:
	return {"female": female, "age": age(day), "garb": dress_period(day), "year":portrait_year(day), "culture": culture, "rank": rank, "dna": dna,
			"beardless": has_trait("beardless_eunuch"), "blind": has_trait("blind")}


func culture_name() -> String:
	return CULTURE_NAMES.get(culture, Cultures.culture_name(culture))


func has_trait(t: String) -> bool:
	return traits.has(t)


func personality() -> Array:
	return _of_kind("personality")


func congenital() -> Array:
	return _of_kind("congenital")


## 排解压力的毛病 (第 8 块)
func coping() -> Array:
	return _of_kind("coping")


const STATUS_TRAITS := ["adulterer", "fornicator", "bastard", "legitimized", "concubine_child", "excommunicated", "disputed", "disinherited", "denounced"]  # traits.json 里 status 那一类


## 名声和出身 (私生子、通奸……)
func status() -> Array:
	return _of_kind("status")


## 学满一棵技能树得的特点 (第 12 块)
func mastered() -> Array:
	return _of_kind("lifestyle")


## 身体上的 (受伤、瞎了、被阉)
func physical() -> Array:
	return _of_kind("physical")


## 能不能继承、有宣称 (阉人、修士不能, 照三代; 私生子看当地习惯, 见 Love.can_inherit)
func can_inherit() -> bool:
	return not clergy and not traits.has("disinherited") and not has_trait("eunuch") and not has_trait("beardless_eunuch") and Love.can_inherit(self)


## 本来的恐惧 (照三代: 残忍 +35、易怒 +20、仁慈 -15), 恐惧每月往这里走
func natural_dread() -> float:
	var v := 0.0
	if has_trait("sadistic"):
		v += 35.0
	if has_trait("wrathful"):
		v += 20.0
	if has_trait("compassionate"):
		v -= 15.0
	return clampf(v + awe + mod("dread_base"), 0.0, 100.0)


## 胆量 (三代藏起来的 boldness; 数字我们定的): 恐惧比胆量高 20 就「怕你」, 高 45 就「吓坏了」
func boldness() -> float:
	var v := 0.0
	for t in [["arrogant", 10.0], ["ambitious", 10.0], ["wrathful", 10.0], ["vengeful", 5.0], ["shy", -10.0], ["humble", -5.0], ["paranoid", -5.0], ["trusting", -5.0]]:
		if has_trait(t[0]):
			v += t[1]
	return v


## 怕不怕 ruler: 0 不怕、1 怕他、2 吓坏了 (照三代: 勇敢的永远不怕, 怯懦的永远吓坏了)
func fear_of(ruler: Person) -> int:
	if ruler == null or ruler == self or has_trait("brave"):
		return 0
	if has_trait("craven"):
		return 2
	var d := ruler.dread - boldness()
	return 2 if d >= 45.0 else (1 if d >= 20.0 else 0)


func _of_kind(kind: String) -> Array:
	var list := []
	var matching := Traits.by_kind(kind)
	for t in traits:
		if matching.has(t):
			list.append(t)
	return list


## 小时候的性格 (3 岁到 16 岁才有), 没有就是空的
func childhood() -> String:
	var matching := Traits.by_kind("childhood")
	for t in traits:
		if matching.has(t):
			return t
	return ""


## 配偶 (活着的才算), 没有就是 null
func living_spouse() -> Person:
	if spouse == "" or spouse_ref == null:
		return null
	var s: Person = spouse_ref.get_ref()
	return s if s != null and s.alive and s.id == spouse else null


func married() -> bool:
	return living_spouse() != null


func stress_level() -> int:
	return clampi(floori(stress / STRESS_PER_LEVEL), 0, 3)


func add_stress(amount: float) -> void:
	stress = clampf(stress + stress_gain(amount), 0.0, MAX_STRESS)


## 压力真的会变多少: 涨的时候看心安 (见 Church.PEACE_LEVELS), 在外时「心旷神怡」多降
func stress_gain(amount: float) -> float:
	if amount <= 0.0:
		return amount * (1.0 + mod("road_calm") if journey.has("act") and journey.get("away", false) else 1.0)
	var k := 1.0 + mod("stress_gain") - minf(0.25, mod("friend_calm") * friends.size()) - (0.1 if celibate else 0.0)
	return amount * Church.stress_factor(self) * maxf(0.2, k)


# ---- 存档 ----

## 存档要存的东西 (spouse_ref 读档以后 World 重新接上)
const SAVE_FIELDS := ["id", "name", "female", "birth_day", "birth_estimated", "culture", "dna", "rank", "realm", "note",
	"traits", "education", "base_skills", "stress", "father", "mother", "spouse", "former_spouses", "secondary", "homeland",
	"betrothed", "pregnant", "last_birth", "focus", "guardian", "edu_points", "edu_years", "taught", "house", "alive",
	"death_day", "prestige", "liege_realm", "contract", "gold", "tyranny", "prisoner_of", "dungeon", "crimes", "memories",
	"claims", "weak_claims", "levy_ratio", "secrets", "hooks", "scheme_blocked", "break_level", "last_break", "conditions", "decision_used", "boons", "court", "clergy", "dread", "matrilineal",
	"lovers", "avoid", "real_father", "acknowledged", "fresh", "rite", "piety", "concubines", "concubine_of", "tenet", "peace", "journey", "visited", "feats", "hostage_of", "guest_until",
	"way", "way_day", "xp", "points", "perks", "perks_reset", "life_begun", "friends", "rivals", "best_friend", "nemesis", "origins", "past", "celibate", "doom", "dark", "tongues", "learning"]


# 旧版和新版都用新人物的初值补缺项。保留身份和生死字段，空关系表等默认值不重复写入。
# 若将来更改字段初值，记得给旧档补上这里省略的旧值。
static var _save_defaults := {}


func to_save() -> Dictionary:
	if _save_defaults.is_empty():
		var blank := Person.new()
		for f in SAVE_FIELDS:
			_save_defaults[f] = blank.get(f)
	var d := {"id": id, "name": name, "female": female, "birth_day": birth_day, "culture": culture, "alive": alive}
	for f in SAVE_FIELDS:
		var value: Variant = get(f)
		if value != _save_defaults[f]:
			d[f] = value
	return d


## 读档: JSON 里的数字都是小数, 照原来的类型转回去
static func from_save(d: Dictionary) -> Person:
	var p := Person.new()
	for f in SAVE_FIELDS:
		if not d.has(f):
			continue
		var v: Variant = d[f]
		match typeof(p.get(f)):
			TYPE_INT:
				v = int(v)
			TYPE_FLOAT:
				v = float(v)
			TYPE_BOOL:
				v = bool(v)
			TYPE_STRING:
				v = str(v)
		p.set(f, v)
	for item in p.past + p.origins.values():
		item.day = int(item.day)
		if item.has("first_day"):
			item.first_day = int(item.first_day)
	return p


func bond(id_of_other: String) -> String:
	if id_of_other == "":
		return ""
	if best_friend == id_of_other:
		return "挚友"
	if nemesis == id_of_other:
		return "死敌"
	if friends.has(id_of_other):
		return "朋友"
	return "仇敌" if rivals.has(id_of_other) else ""


## 过了几天: 压力慢慢降 (冷静的人两倍; 每个排解压力的毛病快 20%)
func pass_days(days: int) -> void:
	if stress == 0.0 and days >= 0:
		return
	var decay := STRESS_DECAY * stress_decay()
	add_stress(-decay * days / float(GameDate.YEAR_DAYS))


## 压力降得多快 (1 = 平常)
func stress_decay() -> float:
	return (2.0 if has_trait("calm") else 1.0) * (1.0 + COPING_DECAY * coping().size() + mod("stress_loss") + mod("fame_calm") * Lifestyle.fame(self))


# ---- 本事 ----

## 一项本事的每一部分: [[说明, 加减], ...]。国王的配偶帮忙: 加配偶这项本事的五分之一 (武力不算)
## labels = false 时不拼说明文字 (只要总数的时候用, 快一些)
func skill_parts(skill: String, day: int, with_spouse := true, labels := true) -> Array:
	var parts := []
	_skill_value(skill, day, with_spouse, parts, labels, true)
	return parts


func skill(skill_id: String, day: int, with_spouse := true) -> int:
	return _skill_value(skill_id, day, with_spouse, [], false, false)


## 本事的数值和明细共用计算。议会、军队、求婚等只需要数值，跳过逐项分配。
func _skill_value(key: String, day: int, with_spouse: bool, parts: Array, labels: bool, detail: bool) -> int:
	var a := age(day)
	var total := int(base_skills.get(key, 0))
	if a < ADULT:
		total = floori(total * clampf(a / float(ADULT), 0.25, 1.0))
	if detail:
		parts.append(["底子", total])
	if not education.is_empty() and education.skill == key and int(education.level) > 0:
		var bonus := Traits.education_bonus(int(education.level))
		total += bonus
		if detail and bonus != 0:
			parts.append([Traits.education_name(education) if labels else "", bonus])
	for t in traits:
		var info := Traits.get_trait(t)
		if not info.has("skills"):
			continue
		var sk: Dictionary = info.skills
		var v := int(sk.get(key, 0)) + int(sk.get("all", 0))
		total += v
		if detail and v != 0:
			parts.append([info.name, v])
	if life_skills.has(key):
		for part in life_skills[key]:
			total += int(part[1])
			if detail and part[1] != 0:
				parts.append(part)
	var penalty := 0
	if key == "prowess" and a > 40 and not mods.has("grow_old"):
		penalty = (a - 40) / 5
	elif key != "prowess" and a > 65:
		penalty = (a - 65) / 5
	total -= penalty
	if detail and penalty != 0:
		parts.append([("年纪 (%d 岁)" % a) if labels else "", -penalty])
	var level := stress_level()
	if level > 0:
		total -= level
		if detail:
			parts.append([("压力 %d 档" % level) if labels else "", -level])
		if mods.has("chaos") and key in ["martial", "intrigue", "prowess"]:
			var chaos := level * (6 if key == "prowess" else 4)
			total += chaos
			if detail:
				parts.append(["越乱越狠", chaos])
	if with_spouse and realm != "" and key != "prowess":
		var partner := living_spouse()
		if partner != null:
			var help := partner.skill(key, day, false) / SPOUSE_SHARE
			total += help
			if detail and help != 0:
				parts.append([("%s%s帮忙" % ["妻子" if partner.female else "丈夫", partner.name]) if labels else "", help])
	return maxi(0, total)


# ---- 健康 ----

func health_parts(day: int, labels := true) -> Array:
	var parts := [["普通人", 5.0]]
	_health(day, parts, labels)
	return parts


## 每月检查所有在世人物。只求总数时不构造界面用的逐项说明。
func _health(day: int, parts: Array, labels: bool) -> float:
	var detail := not parts.is_empty()
	var total := 5.0
	var a := age(day)
	if a < 1:
		total += float(child_health[0])
		if detail:
			parts.append(["婴儿", float(child_health[0])])
	elif a < ADULT:
		var band := 1 if a < 5 else (2 if a < 10 else 3)
		total += float(child_health[band])
		if detail and float(child_health[band]) != 0.0:
			parts.append([("小孩 (%d 岁)" % a) if labels else "", float(child_health[band])])
	var threshold := 40 + int(mod("long_life"))
	if a > threshold:
		var age_loss := -pow(a - threshold, 2) / 400.0
		total += age_loss
		if detail:
			parts.append([("年纪 (%d 岁)" % a) if labels else "", age_loss])
	var effects := Traits.health_traits()
	for t in traits:
		if effects.has(t):
			var info: Dictionary = effects[t]
			total += float(info.health)
			if detail:
				parts.append([info.name, float(info.health)])
	var level := stress_level()
	if level >= 2:
		var loss := -1.0 if level == 2 else -2.0
		total += loss
		if detail:
			parts.append([("压力 %d 档" % level) if labels else "", loss])
	for c in conditions:
		total += float(c.health)
		if detail:
			parts.append([c.text if labels else "", float(c.health)])
	if mods.has("health"):
		total += mod("health")
		if detail:
			parts.append(["技能、文化和传承", mod("health")])
	if care > 0.0:
		total += care
		if detail:
			parts.append(["有人照顾", care])
	if prisoner_of != "" and dungeon:
		total += DUNGEON_HEALTH
		if detail:
			parts.append(["关在地牢里", DUNGEON_HEALTH])
	return total


func health(day: int) -> float:
	return _health(day, [], false)


func health_text(day: int) -> String:
	var h := health(day)
	for b in HEALTH_BANDS:
		if h < b[0]:
			return b[1]
	return "很好"


# ---- 死 ----

## 健康 3 以上维持原有概率。越接近病危，月风险越快升高，最低健康按 0 计。
static func monthly_risk(value: float) -> float:
	var base := clampf(0.012 * exp(0.65 * (5.0 - maxf(value,0.0))), 0.003, 0.6)
	var monthly := 1.0 - pow(1.0 - base, 1.0 / 12.0)
	if value >= 3.0:
		return monthly
	return lerpf(monthly,0.25,pow(clampf(1.0-value/3.0,0.0,1.0),4.0))


func monthly_death_chance(day: int) -> float:
	return monthly_risk(health(day))


## 年值只用于说明和人口测试，实战每月只判断一次。
func yearly_death_chance(day: int) -> float:
	return 1.0 - pow(1.0 - monthly_death_chance(day),12.0)


# ---- 好感 ----

## 我对 other 的好感: {total, parts: [[说明, 加减], ...]}
func opinion_of(other: Person) -> Dictionary:
	var parts := []
	if (other.id == spouse or secondary.has(other.id)) and alive and other.alive:
		parts.append(["夫妻", 20])
	elif other.id == betrothed:
		parts.append(["订了婚", 10])
	elif other.id == concubine_of or concubines.has(other.id):
		parts.append(["妾" if concubines.has(other.id) else "跟着他过", 20])
	if lovers.has(other.id):
		parts.append(["情人", Love.OPINION])
	if friends.has(other.id):
		parts.append(["挚友", 120] if best_friend == other.id else ["朋友", Lifestyle.FRIEND_OPINION])
	elif rivals.has(other.id):
		parts.append(["死敌", -120] if nemesis == other.id else ["仇敌", -60])
	if not other.mods.is_empty():
		_charmed(other, parts)
	if other.id == spouse and not other.concubines.is_empty() and Rites.rule(own_rite(), "marriage") != "concubine":
		parts.append(["他纳了妾", Faith.CONCUBINE_WIFE])
	parts.append_array(Faith.opinion_parts(self, other))
	if house != "" and house == other.house and Church.holds(self, "ancestors"):
		parts.append(["信条「祖先崇拜」", 5])
	for t in personality():
		var info := Traits.get_trait(t)
		if other.has_trait(t):
			parts.append(["都是「%s」的人" % info.name, 10])
		else:
			for o in other.personality():
				if Traits.opposite(t, o):
					parts.append(["我「%s」, 他「%s」" % [info.name, Traits.get_trait(o).name], -10])
	for t in other.congenital() + other._of_kind("stress") + other.physical():
		var info := Traits.get_trait(t)
		if info.has("opinion"):
			parts.append(["他%s" % info.name, int(info.opinion)])
	for t in STATUS_TRAITS:
		if other.traits.has(t):
			var about := Traits.get_trait(t)
			var v := int(about.get("opinion", 0)) + (int(about.get("house_opinion", 0)) if house != "" and house == other.house else 0)
			if v != 0:
				parts.append([about.about, v])
	if culture == other.culture:
		parts.append(["都是%s" % culture_name(), 10])
	elif Cultures.now != null:
		var gap := Cultures.now.dislike(culture, other.culture)
		if gap > 0:
			parts.append(["文化不同", -gap])
		if other.tongues.has(Cultures.language_of(culture)):
			parts.append(["会说我们的话", Cultures.TONGUE_OPINION])
	# 第 5 块: 我是他的封臣 (他是我的国王): 暴政、合同
	if liege_realm != "" and other.realm == liege_realm:
		if other.fresh >= 1.0:
			parts.append(["刚继位", -int(other.fresh)])
		if other.tyranny >= 1.0:
			parts.append(["暴政 %d" % int(other.tyranny), -int(other.tyranny / 2.0)])
		if contract != 1:
			parts.append(["合同: %s" % Feudal.CONTRACTS[contract], 10 if contract == 0 else -15])
	if other.id == prisoner_of:
		parts.append(["把我关在%s" % ("地牢里" if dungeon else "大牢里"), -40 if dungeon else -25])
	if house != "" and house != other.house and Dynasties.now != null:  # 第 16 块: 两家的恩怨
		var tie := Dynasties.now.tie_level(house, other.house)
		if tie != 0:
			parts.append(["两家%s" % Dynasties.TIES[tie], tie * Dynasties.TIE_OPINION])
	for m in memories:
		if m.who == other.id:
			parts.append([m.text, int(m.value)])
	for x in council_opinion.get(other.id, []):
		parts.append(x)
	var total := 0
	for p in parts:
		total += int(p[1])
	return {"total": clampi(total, -100, 100), "parts": parts}


## 他的重点和技能让我多喜欢他一些
func _charmed(other: Person, parts: Array) -> void:
	if other.mods.has("liked"):
		parts.append(["外事办得好", int(other.mods.liked)])
	if other.mods.has("charm") and other.female != female and age(now) >= Love.AGE and other.age(now) >= Love.AGE:
		parts.append(["会讨异性喜欢", int(other.mods.charm)])
	if other.mods.has("spouse_liked") and (other.id == spouse or other.secondary.has(id)):
		parts.append(["恩爱", int(other.mods.spouse_liked)])
	if other.mods.has("kin_liked") and Lifestyle.is_kin(self, other):
		parts.append(["家和", int(other.mods.kin_liked)])
	if other.mods.has("kids_liked") and (other.id == father or other.id == mother):
		parts.append(["家风好", int(other.mods.kids_liked)])
	if other.mods.has("dyn_liked") and Dynasties.now != null and Dynasties.now.same(house, other.house):
		parts.append(["一家人", int(other.mods.dyn_liked)])
	if other.mods.has("flock_all") and own_rite() == other.own_rite():
		parts.append(["虔诚世家", int(other.mods.flock_all)])
	if other.mods.has("rulers_liked") and realm != "" and other.realm != "" and realm != other.realm:
		parts.append(["会办外交", int(other.mods.rulers_liked)])
	if other.mods.has("culture_liked") and culture != other.culture:
		parts.append(["见识广", int(other.mods.culture_liked)])
	if other.mods.has("faith_liked") and own_rite() != other.own_rite():
		parts.append(["不认死理", int(other.mods.faith_liked)])
	if other.mods.has("clergy_liked") and clergy:
		parts.append(["敬神", int(other.mods.clergy_liked)])
	if liege_realm != "" and other.realm == liege_realm:
		if other.mods.has("vassal_liked"):
			parts.append(["好相处", int(other.mods.vassal_liked)])
		if other.mods.has("flock_liked") and own_rite() == other.own_rite():
			parts.append(["护教", int(other.mods.flock_liked)])


# ---- 生孩子 (第 4 块) ----

## 女人能不能怀上的系数 (0 = 不能): 16 岁起, 20 多岁最容易, 35 岁以后越来越难, 45 岁以后不能
func fertility(day: int) -> float:
	if celibate:
		return 0.0
	var a := age(day)
	var f := 0.0
	if female:
		if a < ADULT or a >= 45:
			return 0.0
		f = 0.8 if a < 20 else (1.0 if a < 30 else (0.85 if a < 35 else (0.55 if a < 40 else 0.2)))
	else:
		if a < ADULT:
			return 0.0
		f = 1.0 if a < 50 else (0.75 if a < 60 else (0.5 if a < 70 else 0.25))
	if has_trait("lustful"):
		f *= 1.25
	if has_trait("chaste"):
		f *= 0.75
	if has_trait("inbred"):
		f *= 0.7
	f *= 1.0 + mod("fertility")
	for t in physical():
		f *= float(Traits.get_trait(t).get("fertility", 1.0))
	if health(day) < 2.5:
		f *= 0.7
	return f


## 生孩子时母亲死的机会 (健康 5 大约 2%, 越差越危险)
func childbirth_death_chance(day: int) -> float:
	return clampf(0.02 * exp(0.4 * (5.0 - health(day))), 0.005, 0.15) * (1.0 - mod("easy_birth"))


## 记住别人对他做的事 (好感里加减): years 年以后忘了; same 一样的事只记最新的一条 (比如送礼)
func remember(who: String, text: String, value: int, until: int, same := false) -> void:
	if same:
		memories = memories.filter(func(m: Dictionary) -> bool: return not (m.who == who and m.text == text))
	memories.append({"who": who, "text": text, "value": value, "until": until})
