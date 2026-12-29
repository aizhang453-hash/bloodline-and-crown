class_name Rites
extends RefCounted
## 教派、教义、信条的规矩和数据 (第 13 块; 第二版 v1.5 用户 2026-12-26 说「按推荐」)。照三代 (官方百科 Doctrines / Tenet, 1.21)。
## 每个教派属于一个大宗教 (基督教、北欧旧神), 有五条教义、三条主信条。国王可以立新教派 (Faith.found), 改得太多是异端, 改到头是新信仰。
## 立出来的教派存在 made 里 (静态的, 因为人和地只记教派的 id); 每个世界自己有哪些在 Faith.list。

const CENTRES := {"vaishnava":["west_lake","phnom_kulen"],"east_syriac":["merv","suyab"],"mazdayasna":["yazd","kerman"],"ismaili":["qazwin","tabas"],"hanafi":["talas","otrar","kulan","yasi"],"seon":["seorabeol","muju"],"vajra":["changan","heian","taihe"],"pure_land":["heian","naniwa","hangzhou"],"theravada":["harihara","sambor"],"chan":["shaozhou","hongzhou"],"zen_j":["heian","sagami","hakata"]}
const LOCAL_RITES := {"merv":"east_syriac","suyab":"east_syriac","yazd":"mazdayasna","kerman":"mazdayasna","seorabeol":"seon","muju":"seon","changan":"vajra","heian":"vajra","taihe":"vajra","shaozhou":"chan","hongzhou":"chan"}
const FAITHS := {
	"mazda":{"name":"琐罗亚斯德教","virtues":["honest","generous","just"],"sins":["deceitful","greedy","arbitrary"],"hostile":-15},
	"buddhist":{"name":"佛教","virtues":["just","generous","temperate"],"sins":["arbitrary","greedy","gluttonous"],"hostile":-15},"shrines":{"name":"神祇信仰","virtues":["just","generous","temperate"],"sins":["arbitrary","greedy","gluttonous"],"hostile":-15},"hindu":{"name":"印度教","virtues":["just","generous","temperate"],"sins":["arbitrary","greedy","gluttonous"],"hostile":-15},
	"sky":{"name":"长生天信仰","virtues":["brave","generous","just"],"sins":["craven","greedy","deceitful"],"hostile":-15},
	"islam":{"name":"伊斯兰教","virtues":["just","generous","temperate"],"sins":["arbitrary","greedy","gluttonous"],"hostile":-25},
	"christian": {"name": "基督教", "virtues": ["forgiving", "compassionate", "chaste"], "sins": ["sadistic", "vengeful", "lustful"], "hostile": -30},
	"norse": {"name": "北欧旧神", "virtues": ["brave", "vengeful", "wrathful"], "sins": ["craven", "forgiving", "deceitful"], "hostile": -20},
}
const BASE := {
	"vaishnava":{"name":"毗湿奴派","faith":"hindu","region":"orient","year":867,"color":"b79852","tenets":["communal","ancestors","legalism"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"east_syriac":{"name":"东方叙利亚礼","faith":"christian","region":"persia","year":867,"color":"748ba3","tenets":["communion","communal","asceticism"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"cause","bastard":"legit"}},
	"mazdayasna":{"name":"祆教","faith":"mazda","region":"persia","year":867,"color":"ae8655","tenets":["ancestors","legalism","communal"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"ismaili":{"name":"伊斯玛仪派","faith":"islam","region":"persia","year":909,"color":"467668","tenets":["mendicant","legalism","asceticism"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"never"}},
	"hanafi":{"name":"哈乃斐传统","faith":"islam","region":"steppe","year":960,"color":"6a9080","tenets":["legalism","mendicant","communal"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"never"}},
	"seon":{"name":"禅门","faith":"buddhist","region":"orient","year":867,"color":"8c8170","tenets":["asceticism","mendicant","communal"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"vajra":{"name":"密教传承","faith":"buddhist","region":"orient","year":867,"color":"915d56","tenets":["asceticism","legalism","ancestors"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"pure_land":{"name":"净土信仰","faith":"buddhist","region":"orient","year":1053,"color":"8e805a","tenets":["communal","mendicant","pacifism"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"theravada":{"name":"上座部佛教","faith":"buddhist","region":"orient","year":1250,"color":"c89d62","tenets":["asceticism","pacifism","mendicant"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"chan":{"name":"禅宗","faith":"buddhist","region":"orient","year":867,"color":"a78c61","tenets":["asceticism","communal","mendicant"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"zen_j":{"name":"禅院传统","faith":"buddhist","region":"orient","year":1191,"color":"898773","tenets":["asceticism","legalism","communal"],"doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"}},
	"mahayana":{"name":"汉地大乘","faith":"buddhist","region":"orient","color":"ac8350","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"},"tenets":["mendicant","asceticism","communal"]},"kami":{"name":"神佛习合","faith":"shrines","region":"orient","color":"994b49","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"},"tenets":["ancestors","communal","isolation"]},"shaiva":{"name":"湿婆派","faith":"hindu","region":"orient","color":"b07240","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"},"tenets":["asceticism","ancestors","legalism"]},
	"tengri":{"name":"敬天礼","faith":"sky","region":"steppe","color":"597f94","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"legit"},"tenets":["ancestors","communal","unrelenting"]},
	"sunni":{"name":"逊尼派","faith":"islam","color":"578672","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"never"},"tenets":["legalism","communal","mendicant"]},
	"zaydi":{"name":"栽德派","faith":"islam","color":"68899b","doctrines":{"kin":"cousin","gender":"male","marriage":"mono","divorce":"free","bastard":"never"},"tenets":["legalism","unrelenting","asceticism"]},
	"roman": {"name": "罗马教派", "faith": "christian", "color": "c9a24a",
		"doctrines": {"kin": "church", "gender": "male", "marriage": "mono", "divorce": "cause", "bastard": "legit"},
		"tenets": ["communion", "armed", "communal"]},
	"insular": {"name": "海岛教派", "faith": "christian", "color": "5c9a68",
		"doctrines": {"kin": "church", "gender": "male", "marriage": "mono", "divorce": "cause", "bastard": "legit"},
		"tenets": ["communal", "poverty", "isolation"]},
	"norse": {"name": "北欧旧神", "faith": "norse", "color": "7d8fb8",
		"doctrines": {"kin": "cousin", "gender": "male", "marriage": "concubine", "divorce": "free", "bastard": "legit"},
		"tenets": ["warmonger", "ancestors", "sacrifice"]},
}
const CULTURE_RITE := {"han":"mahayana","yamato":"kami","sillan":"mahayana","dali":"mahayana","khmer":"shaiva","bohai":"mahayana","oghuz":"tengri","qarluq":"tengri","kimek_folk":"tengri","yenisei":"tengri","shiwei_folk":"tengri","arabic":"sunni","persian":"sunni","tabari":"zaydi","anglo_saxon": "roman", "norse": "norse", "norse_gael": "norse"}   # 别的都是海岛教派

## 教义: options 从严到宽排; cost、div 是隔几档要多少虔诚、偏离多少 (照三代; 近亲第一档是九世纪教会的七代, 三代没有, 当它是「同族不行」)
const DOCTRINES := {
	"kin": {"name": "近亲结婚", "options": ["church", "close", "cousin", "uncle", "sibling"],
		"names": ["七代以内不行", "近亲不行", "堂表可以", "叔侄可以", "兄妹也行"], "cost": [0, 300, 600, 900, 1350], "div": [0, 2, 5, 7, 10]},
	"gender": {"name": "男女", "options": ["male", "equal"], "names": ["男人主导", "男女平等"], "cost": [0, 600], "div": [0, 20]},
	"marriage": {"name": "婚姻", "options": ["mono", "concubine"], "names": ["一夫一妻", "一妻三妾"], "cost": [0, 400], "div": [0, 20]},
	"divorce": {"name": "离婚", "options": ["never", "cause", "free"], "names": ["不准离", "要有理由", "随时能离"], "cost": [0, 200, 300], "div": [0, 5, 15]},
	"bastard": {"name": "私生子", "options": ["never", "legit", "none"], "names": ["不能继承", "要立为合法", "认了就能继承"], "cost": [0, 400, 600], "div": [0, 5, 10]},
}

## 信条: 主信条整个教派都有, 个人信条只管自己。virtue、sin 是多出来的美德和罪过; faith 空的哪种宗教都能选
const TENETS := {
	"communion": {"name": "圣餐", "faith": "christian", "virtue": "honest", "sin": "deceitful", "desc": "请教会逐出人便宜一半"},
	"armed": {"name": "武装朝圣", "faith": "christian", "virtue": "brave", "sin": "craven", "desc": "圣战便宜两成"},
	"communal": {"name": "抱团", "faith": "", "virtue": "trusting", "sin": "", "desc": "给同文化的地传教快一半, 不同文化的慢一半"},
	"poverty": {"name": "守贫", "faith": "christian", "virtue": "generous", "sin": "greedy", "desc": "朝圣便宜一半"},
	"isolation": {"name": "避世", "faith": "christian", "virtue": "shy", "sin": "gregarious", "desc": "地不容易改信别的, 慢三成"},
	"asceticism": {"name": "苦修", "faith": "", "virtue": "temperate", "sin": "gluttonous", "desc": "每月虔诚多一成"},
	"unrelenting": {"name": "坚信", "faith": "", "virtue": "zealous", "sin": "cynical", "desc": "直辖的地多出一成兵"},
	"pacifism": {"name": "和平", "faith": "", "virtue": "calm", "sin": "wrathful", "desc": "民心 +10, 不能打圣战和征服"},
	"mendicant": {"name": "布道", "faith": "", "virtue": "humble", "sin": "arrogant", "desc": "传教快三成"},
	"legalism": {"name": "法条", "faith": "", "virtue": "just", "sin": "arbitrary", "desc": "封臣闹派系, 不满涨得慢一半"},
	"warmonger": {"name": "好战", "faith": "norse", "virtue": "brave", "sin": "craven", "desc": "能征服, 打仗久了民心不掉"},
	"ancestors": {"name": "祖先崇拜", "faith": "", "virtue": "humble", "sin": "arrogant", "desc": "家里人好感 +5"},
	"sacrifice": {"name": "人祭", "faith": "norse", "virtue": "sadistic", "sin": "compassionate", "desc": "处死犯人得虔诚"},
}
const TENET_COST := 200          # 换一条主信条 (我们定的; 三代 500 起)
const TENET_DIV := 15            # 照三代: 主流教派没有的信条偏离 15%
const HERESY := 60               # 偏离到多少算异端 (三代看教义 55 到 95)
const NEW_FAITH := 100
const HERESY_OPINION := -20
const NEW_FAITH_OPINION := -30

static var made := {}            # 立出来的教派: id -> 跟 BASE 一样的, 再加 founder、parent、divergence、day
static var _marks := {}          # 美德、罪过算好存着


static func has(id: String) -> bool:
	return BASE.has(id) or made.has(id)


static func info(id: String) -> Dictionary:
	return BASE[id] if BASE.has(id) else made.get(id, BASE.insular)


static func register(id: String, data: Dictionary) -> void:
	made[id] = data
	_marks.erase(id)


static func default_rite(culture: String) -> String:
	return CULTURE_RITE.get(culture, "insular")


static func faith_of(id: String) -> String:
	return info(id).faith


static func rite_name(id: String) -> String:
	return info(id).name if has(id) else ""


static func color(id: String) -> Color:
	return Color(info(id).color)


static func icon(id: String) -> String:
	return {"norse":"hammer","christian":"cross"}.get(faith_of(id),"book")


static func rule(id: String, doctrine: String) -> String:
	return info(id).doctrines[doctrine]


static func core(id: String, tenet: String) -> bool:
	return info(id).tenets.has(tenet)


static func option_name(doctrine: String, value: String) -> String:
	var d: Dictionary = DOCTRINES[doctrine]
	return d.names[d.options.find(value)]


# ---- 美德、罪过 ----

static func _mark(id: String) -> Dictionary:
	if not _marks.has(id):
		var f: Dictionary = FAITHS[faith_of(id)]
		var good: Array = f.virtues.duplicate()
		var bad: Array = f.sins.duplicate()
		for t in info(id).tenets:
			var v: String = TENETS[t].virtue
			var s: String = TENETS[t].sin
			if v != "" and not good.has(v) and not bad.has(v):
				good.append(v)
			if s != "" and not bad.has(s) and not good.has(s):
				bad.append(s)
		_marks[id] = {"good": good, "bad": bad}
	return _marks[id]


static func virtues(id: String) -> Array:
	return _mark(id).good


static func sins(id: String) -> Array:
	return _mark(id).bad


static func trait_names(list: Array) -> String:
	return "、".join(list.map(func(t: String) -> String: return Traits.get_trait(t).name))


# ---- 两个教派怎么看对方 ----

## 0 平常, 1 异端, 2 新信仰
static func level(id: String) -> int:
	if BASE.has(id):
		return 0
	var d := int(info(id).get("divergence", 0))
	return 2 if d >= NEW_FAITH else (1 if d >= HERESY else 0)


## a 教派的人对 b 教派的人好感减多少 (0 = 不敌对)
static func view(a: String, b: String) -> int:
	if a == b:
		return 0
	var f := faith_of(a)
	if f != faith_of(b):
		return FAITHS[f].hostile
	return [0, HERESY_OPINION, NEW_FAITH_OPINION][maxi(level(a), level(b))]


## 敌对: 能打圣战、算信仰不同
static func apart(a: String, b: String) -> bool:
	return view(a, b) < 0


# ---- 新教派要多少虔诚、偏离多少 ----

static func price(parent: String, doctrines: Dictionary, tenets: Array) -> Dictionary:
	var cost := 0
	var div := int(info(parent).get("divergence", 0))
	for k in DOCTRINES:
		var o: Array = DOCTRINES[k].options
		var steps := absi(o.find(doctrines[k]) - o.find(rule(parent, k)))
		cost += int(DOCTRINES[k].cost[steps])
		div += int(DOCTRINES[k].div[steps])
	for t in tenets:
		if not core(parent, t):
			cost += TENET_COST
			div += TENET_DIV
	return {"cost": cost, "div": div}


## 这种宗教能选的信条
static func tenets_for(faith: String) -> Array:
	return TENETS.keys().filter(func(t: String) -> bool: return TENETS[t].faith in ["", faith])


# ---- 近亲结婚 ----

## 两条规矩里严的那条
static func stricter(a: String, b: String) -> String:
	var o: Array = DOCTRINES.kin.options
	return a if o.find(a) <= o.find(b) else b


## 照这条规矩, 这样的血亲能不能结婚 (pair 见 Marriage.nearest_common)。父母子女、祖孙哪一档都不行
static func kin_forbidden(kin: String, pair: Array) -> bool:
	if pair.is_empty():
		return false
	var near: int = mini(pair[0], pair[1])
	var far: int = maxi(pair[0], pair[1])
	if near == 0:
		return true
	match kin:
		"church":
			return far <= Marriage.CHURCH_DEGREES
		"close":
			return far <= 2 or (near == 1 and far <= 3)
		"cousin":
			return near == 1 and far <= 2
		"uncle":
			return near == 1 and far == 1
	return false


## 叔侄、兄妹: 准的教派也要两个人都成年
static func too_close(pair: Array) -> bool:
	return not pair.is_empty() and mini(pair[0], pair[1]) == 1 and maxi(pair[0], pair[1]) <= 2
