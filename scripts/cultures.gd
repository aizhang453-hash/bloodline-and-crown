class_name Cultures
extends RefCounted
const LocalLore := preload("res://scripts/local_lore.gd")
## 文化 (第 14 块 v1.10, 规矩 2026-12-26 列给用户, 照推荐的做; 阉割用户选「加了传统才能做」)。
## 照三代 1.21 (官方百科 Culture / Innovation / Traditions): 每种文化有精神、传统、祖源、语言; 发明按文化算, 不按国家;
## 文化首领挑一样专心学, 能花威望加传统; 两种文化有接纳度; 管家推广文化; 能改随都城的文化、合成新文化。
## 靠兵种和骑士的传统、发明先换成相近的好处; 威望的价钱是三代的四分之一。
## 好处分三种: mods 给这种文化的有领地的人 (跟技能加在一起, 见 Lifestyle.refresh), land 给老百姓是这种文化的地 (见 Land._mods), makes 让货出得多 (见 Trade.makes)。

const LANGUAGES := {"han":"汉语","yamato":"日语","sillan":"新罗语","dali":"南诏语","khmer":"高棉语","bohai":"渤海语","turkic":"突厥语","shiwei":"室韦语","farsi":"波斯语","arabic":"阿拉伯语","tabari":"塔巴里语","english": "英语", "norse": "诺斯话", "gaelic": "盖尔话", "brittonic": "不列颠话"}
const HERITAGES := {"han":"华夏","yamato":"大和","sillan":"新罗","dali":"洱海","khmer":"高棉","bohai":"渤海","turkic":"突厥","mongolic":"蒙古高原","iranian":"伊朗","arabic":"阿拉伯","west_germanic": "西日耳曼", "north_germanic": "北日耳曼", "goidelic": "盖尔", "brythonic": "不列颠"}

## 精神 (照三代七种; 数字按我们的缩小)
const ETHOS := {
	"bellicose": {"name": "尚武", "desc": "武力 +2, 直辖领地的兵 +5%", "mods": {"prowess": 2, "levy": 0.05}},
	"bureaucratic": {"name": "重文书", "desc": "每月经验多 10%, 地方繁荣涨得快", "mods": {"xp": 0.1}, "land": {"prosper": 1.0}},
	"ceremonious": {"name": "重礼仪", "desc": "威望涨得快 10%, 建立头衔便宜 15%", "mods": {"prestige_rate": 0.1, "title_cut": 0.15}},
	"communal": {"name": "重乡里", "desc": "近亲好感 +5, 盖东西快 10%", "mods": {"kin_liked": 5, "build_fast": 0.1}},
	"egalitarian": {"name": "宽容", "desc": "别的文化、别的教派的人好感 +5", "mods": {"culture_liked": 5, "faith_liked": 5}},
	"spiritual": {"name": "虔敬", "desc": "虔诚涨得快 10%, 掌控 +3", "mods": {"piety_rate": 0.1}, "land": {"control": 3}},
	"stoic": {"name": "坚忍", "desc": "压力涨得少 15%, 当地防守优势 +1", "mods": {"stress_gain": -0.15}, "land": {"adv": 1}},
}

## 传统。likes 合哪几种精神 (不合的贵一半); only 只有这几种祖源能有; coast / hill 只给靠海、丘陵高山的地
static var TRADITIONS := {
	"witan": {"name": "贤人会议", "icon": "council", "likes": ["bureaucratic", "stoic"], "only": ["west_germanic", "goidelic", "brythonic"],
		"desc": "议会里每个有实力的封臣, 威望涨得快 4%; 修士好感 +5", "mods": {"council_fame": 0.04, "clergy_liked": 5}},
	"ting": {"name": "庭会", "icon": "council", "likes": ["bellicose", "bureaucratic"], "only": ["north_germanic"],
		"desc": "主人勇敢、慷慨、勤快、诚实、仁慈, 每样民心 +3"},
	"hird": {"name": "亲兵队", "icon": "helmet", "likes": ["bellicose", "communal", "stoic"], "desc": "武力 +2, 骑士多一个, 能养亲兵", "mods": {"prowess": 2, "knights": 1}},
	"towns": {"name": "爱城镇", "icon": "hut", "likes": ["bureaucratic", "ceremonious", "egalitarian"], "desc": "盖区和楼快 15%, 每月威望 +0.1", "mods": {"build_fast": 0.15, "prestige": 0.1}},
	"poetry": {"name": "诗歌", "icon": "quill", "likes": ["ceremonious", "stoic", "communal", "bellicose"], "desc": "拉拢、交朋友、勾引成的机会 +5%, 威望涨得快 5%", "mods": {"personal": 5, "prestige_rate": 0.05}},
	"runes": {"name": "立符文石", "icon": "tower", "likes": ["bellicose", "bureaucratic"], "only": ["north_germanic"], "desc": "能花钱立符文石, 涨威望"},
	"settlers": {"name": "入乡随俗", "icon": "ship", "likes": ["bellicose"], "desc": "改随当地文化、合成新文化便宜 75%, 合成要的接纳度少一半"},
	"highland": {"name": "高地战士", "icon": "swords", "likes": ["bellicose", "stoic"], "desc": "在丘陵、高山打仗优势 +3"},
	"fishers": {"name": "靠海吃海", "icon": "g_fish", "likes": ["communal", "stoic", "bellicose"], "desc": "靠海的地粮食 +20", "coast": {"food": 20}},
	"hillfolk": {"name": "住山里", "icon": "hut", "likes": ["communal", "stoic", "bellicose"], "desc": "丘陵、高山的地粮食 +15, 防守优势 +1", "hill": {"food": 15, "adv": 1}},
	"kin": {"name": "重亲族", "icon": "house", "likes": ["bellicose", "bureaucratic", "stoic", "ceremonious"], "desc": "近亲好感 +10, 跟家里人拉拢、交朋友的机会 +30%", "mods": {"kin_liked": 10, "kin_scheme": 30}},
	"herding": {"name": "放牧", "icon": "g_cattle", "likes": ["communal", "ceremonious", "stoic"], "desc": "每块地粮食 +10; 羊毛、皮革多出 20%", "land": {"food": 10}, "makes": {"wool": 0.2, "leather": 0.2}},
	"abbeys": {"name": "修道院多", "icon": "cross", "likes": ["spiritual", "ceremonious"], "desc": "每月虔诚 +0.3, 学识 +1", "mods": {"piety": 0.3, "learning": 1}},
	"miners": {"name": "老矿工", "icon": "g_iron", "likes": ["communal", "stoic", "bureaucratic"], "desc": "盐、铁、铅、石头多出 30%", "makes": {"salt": 0.3, "iron": 0.3, "lead": 0.3, "stone": 0.3}},
	"tales": {"name": "讲故事", "icon": "book", "likes": ["ceremonious", "communal", "stoic"], "desc": "教孩子的时候, 你的本事当作多 2", "mods": {"teach": 2}},
	"holdfast": {"name": "守得住", "icon": "tower", "likes": ["stoic", "communal"], "desc": "在自己地上防守, 优势 +3", "mods": {"home_advantage": 3}},
	"seafaring": {"name": "航海", "icon": "ship", "likes": ["bellicose", "bureaucratic", "spiritual"], "desc": "坐船快 25%, 从船上下来打仗不吃亏", "mods": {"sail": 0.25, "landing": 1}},
	"merchants": {"name": "海商", "icon": "coins", "likes": ["bureaucratic", "egalitarian", "ceremonious", "bellicose"], "desc": "靠海的地卖货的钱 +20%"},
	"merit": {"name": "凭本事当兵", "icon": "p_dagger", "likes": ["bellicose", "egalitarian"], "desc": "打赢一仗的威望多一半", "mods": {"glory": 0.5}},
	"eunuchs": {"name": "宫廷宦官", "icon": "p_eunuch", "likes": ["communal", "ceremonious", "spiritual"], "desc": "能阉割犯人; 宫廷职位合适程度 +5", "mods": {"fit": 5}},
	"mercy": {"name": "刺瞎代死", "icon": "p_blind", "likes": ["ceremonious", "spiritual"], "desc": "能刺瞎犯人; 刺瞎有罪的犯人, 虔诚 +25"},
	"farmers": {"name": "务农", "icon": "wheat", "likes": ["communal", "spiritual", "bureaucratic"], "desc": "每块地粮食 +15", "land": {"food": 15}},
	"craftsmen": {"name": "巧手", "icon": "anvil", "likes": ["bureaucratic", "egalitarian", "communal"], "desc": "盖区和楼便宜 5%; 布、皮革多出 30%", "mods": {"build_cut": 0.05}, "makes": {"cloth": 0.3, "leather": 0.3}},
	"envoys": {"name": "会办外交", "icon": "decree", "likes": ["ceremonious", "egalitarian", "bureaucratic"], "desc": "别国国王好感 +10", "mods": {"rulers_liked": 10}},
	"healers": {"name": "懂草药", "icon": "herbs", "likes": ["spiritual", "communal", "stoic"], "desc": "伤好得快 25%, 健康 +0.1", "mods": {"heal": 0.25, "health": 0.1}},
	"open": {"name": "不分族类", "icon": "rings", "likes": ["egalitarian", "communal"], "desc": "别的文化的人好感 +10, 接纳度涨得快一半", "mods": {"culture_liked": 10}},
	"vendetta": {"name": "有仇必报", "icon": "torch", "likes": ["bellicose", "communal"], "desc": "平常的恐惧 +10, 暗杀、绑架成的机会 +5%", "mods": {"dread_base": 10, "hostile": 5}},
	"strongholds": {"name": "守堡", "icon": "tower", "likes": ["stoic", "bureaucratic", "ceremonious"], "desc": "直辖领地的守军 +20%", "mods": {"garrison": 0.2}},
}.merged(LocalLore.traditions())

const ERAS := [["部落时代", 476], ["中世纪早期", 843], ["中世纪盛期", 1050], ["中世纪晚期", 1200]]

## 发明。era 哪个时代; skill 首领靠哪样本事; unlock 哪几种区 (和里面的楼) 多一级: 早期到三级，盛期到四级，晚期到五级。year 为本作分期开放年份。
static var INVENTIONS := {
	"earthwork": {"era": 0, "name": "夯土围子", "skill": "stewardship", "desc": "守军 +15", "land": {"garrison": 15}},
	"muster": {"era": 0, "name": "点兵", "skill": "martial", "desc": "兵 +5", "land": {"levy": 5}},
	"pattern": {"era": 0, "name": "花纹钢剑", "skill": "martial", "desc": "兵的伤害 +1%", "mods": {"damage": 0.01}},
	"ledger": {"era": 0, "name": "记账", "skill": "stewardship", "desc": "繁荣涨得快", "land": {"prosper": 0.5}},
	"planning": {"era": 0, "name": "规划城镇", "skill": "stewardship", "desc": "聚落能大 10", "land": {"size": 10}},
	"assembly": {"era": 0, "name": "集会", "skill": "diplomacy", "desc": "掌控 +2", "land": {"control": 2}},
	"longship": {"era": 0, "name": "长船", "skill": "martial", "only": ["north_germanic"], "desc": "坐船快 25%，劫掠队能出海", "mods": {"sail": 0.25}},
	"mead": {"era": 0, "name": "酿蜜酒", "skill": "stewardship", "desc": "蜂蜜多出 20%", "makes": {"honey": 0.2}},
	"battlement": {"era": 1, "name": "城垛", "skill": "stewardship", "unlock": ["walls"], "desc": "守军 +25", "land": {"garrison": 25}},
	"household": {"era": 1, "name": "常备兵", "skill": "martial", "unlock": ["barracks"], "desc": "常备兵多一队, 兵补得快 10%", "mods": {"regs": 1, "refill": 0.1}},
	"mail": {"era": 1, "name": "锁子甲", "skill": "martial", "desc": "常备兵多耐打 5%", "mods": {"reg_tough": 0.05}},
	"horseshoe": {"era": 1, "name": "马掌", "skill": "martial", "desc": "行军快 10%", "mods": {"march": 0.1}},
	"mangonel": {"era": 1, "name": "投石机", "skill": "learning", "desc": "攻城快 10%, 能造投石机", "mods": {"siege": 0.1}},
	"stonefort": {"era": 1, "name": "石头堡", "skill": "stewardship", "unlock": ["border"], "desc": "兵 +10", "land": {"levy": 10}},
	"stars": {"era": 1, "name": "看星行船", "skill": "learning", "unlock": ["port"], "desc": "坐船快 15%", "mods": {"sail": 0.15}},
	"chronicle": {"era": 1, "name": "写编年史", "skill": "learning", "desc": "宣战便宜 10%", "mods": {"cb_cut": 0.1}},
	"coinage": {"era": 1, "name": "铸币", "skill": "stewardship", "unlock": ["market"], "desc": "卖货不再打七折, 繁荣涨得快", "land": {"prosper": 0.5}},
	"borough": {"era": 1, "name": "市镇自治", "skill": "stewardship", "unlock": ["housing"], "desc": "聚落能大 20", "land": {"size": 20}},
	"crafts": {"era": 1, "name": "行会规矩", "skill": "stewardship", "unlock": ["craft"], "desc": "布、皮革多出 10%", "makes": {"cloth": 0.1, "leather": 0.1}},
	"plough": {"era": 1, "name": "重犁", "skill": "stewardship", "unlock": ["village"], "desc": "粮食 +10", "land": {"food": 10}},
	"rotation": {"era": 1, "name": "轮作", "skill": "stewardship", "desc": "粮食 +15", "land": {"food": 15}},
	"manors": {"era": 1, "name": "庄园制", "skill": "stewardship", "unlock": ["manor"], "desc": "直辖领地的税 +3%", "mods": {"tax": 0.03}},
	"monks": {"era": 1, "name": "修道", "skill": "learning", "unlock": ["church"], "desc": "虔诚涨得快 5%", "mods": {"piety_rate": 0.05}},
	"prospect": {"era": 1, "name": "探矿", "skill": "learning", "desc": "盐、铁、铅、石头多出 20%", "makes": {"salt": 0.2, "iron": 0.2, "lead": 0.2, "stone": 0.2}},
	"royalty": {"era": 1, "name": "王权", "skill": "diplomacy", "desc": "封臣交的税 +5%", "mods": {"vassal_tax": 0.05}},
	"castle": {"era": 2, "name": "石头城堡", "skill": "stewardship", "unlock": ["walls", "border"], "desc": "守军 +50", "land": {"garrison": 50}},
	"knights": {"era": 2, "name": "骑士", "skill": "martial", "unlock": ["barracks"], "desc": "骑士厉害 20%, 能养重骑兵", "mods": {"knight_power": 0.2}},
	"windmill": {"era": 2, "name": "风车", "skill": "stewardship", "unlock": ["village"], "desc": "粮食 +15", "land": {"food": 15}},
	"cathedral": {"era": 2, "name": "大教堂", "skill": "learning", "unlock": ["church"], "desc": "虔诚涨得快 5%, 民心 +3", "mods": {"piety_rate": 0.05}, "land": {"mood": 3}},
	"fairs": {"era": 2, "name": "大集", "skill": "diplomacy", "unlock": ["market"], "desc": "繁荣涨得快", "land": {"prosper": 2.0}},
	"guilds": {"era": 2, "name": "行会", "skill": "stewardship", "unlock": ["craft"], "desc": "布、皮革多出 20%", "makes": {"cloth": 0.2, "leather": 0.2}},
	"charter": {"era": 2, "name": "城市特许状", "skill": "diplomacy", "unlock": ["housing"], "desc": "聚落能大 40", "land": {"size": 40}},
	"bailiff": {"era": 2, "name": "管事和账册", "skill": "stewardship", "unlock": ["manor"], "desc": "直辖领地的税 +5%", "mods": {"tax": 0.05}},
	"compass": {"era": 2, "name": "罗盘", "skill": "learning", "unlock": ["port"], "desc": "坐船快 20%", "mods": {"sail": 0.2}},
	"crossbow": {"era": 2, "name": "强弩", "skill": "martial", "desc": "可招弩手，克制重步兵和骑兵"},
	"rolls": {"era": 2, "name": "郡县簿册", "skill": "stewardship", "desc": "掌控 +3", "land": {"control": 3}},
	"trebuchet": {"era": 2, "name": "配重投石机", "skill": "learning", "desc": "可造配重投石机"},
	"primogeniture": {"era": 3, "name": "长子继承法", "skill": "diplomacy", "desc": "可通过决议让长支独继，不再分国"},
	"estates": {"era": 3, "name": "庄园租佃", "skill": "stewardship", "unlock": ["manor", "village"], "desc": "粮食 +25", "land": {"food": 25}},
	"cranes": {"era": 3, "name": "踏轮起重机", "skill": "stewardship", "unlock": ["housing"], "desc": "建设快 10%，聚落容量 +65", "land": {"size": 65}, "mods": {"build_fast": 0.1}},
	"officials": {"era": 3, "name": "王室文书署", "skill": "stewardship", "desc": "直辖领地上限 +1", "mods": {"domain": 1}},
	"schools": {"era": 3, "name": "大学与学堂", "skill": "learning", "unlock": ["church"], "desc": "学识 +1", "mods": {"learning": 1}},
	"curtain": {"era": 3, "year": 1250, "name": "多重城垣", "skill": "martial", "unlock": ["walls", "border"], "desc": "守军 +60", "land": {"garrison": 60}},
	"pilots": {"era": 3, "year": 1250, "name": "引航海图", "skill": "learning", "unlock": ["port"], "desc": "航行快 10%", "mods": {"sail": 0.1}},
	"notes": {"era": 3, "year": 1275, "name": "商人汇票", "skill": "stewardship", "unlock": ["market"], "desc": "繁荣增长 +1", "land": {"prosper": 1.0}},
	"contracts": {"era": 3, "year": 1300, "name": "军役契约", "skill": "martial", "unlock": ["barracks"], "desc": "常备兵可扩至五倍，多编一队", "mods": {"regs": 1}},
	"workshops": {"era": 3, "year": 1300, "name": "分工织造", "skill": "stewardship", "unlock": ["craft"], "desc": "布与皮革产出 +20%", "makes": {"cloth": 0.2, "leather": 0.2}},
	"deep_mines": {"era": 3, "year": 1325, "name": "深井采矿", "skill": "learning", "desc": "铁、铅产出 +25%", "makes": {"iron": 0.25, "lead": 0.25}},
	"bombards": {"era": 3, "year": 1370, "name": "火炮铸造", "skill": "learning", "desc": "可造攻城炮，专用于围城"},
	"plate": {"era": 3, "year": 1400, "name": "全身板甲", "skill": "martial", "desc": "常备兵韧性 +10%", "mods": {"reg_tough": 0.1}},
}.merged(LocalLore.inventions())

## 867 年各族的样子 (照三代 867 年, 挑我们有的; 诺斯-盖尔人三代 950 年才有, 史料里 9 世纪就有)。missing 还不会的老本事, known 早期的已经会了, half 学到一半的
const START := {
	"han":{"name":"汉人","region":"orient","color":"9c5941","ethos":"bureaucratic","heritage":"han","language":"han","traditions":["merit","towns","farmers"]},
	"yamato":{"name":"大和人","region":"orient","color":"886279","ethos":"ceremonious","heritage":"yamato","language":"yamato","traditions":["poetry","craftsmen","seafaring"]},
	"sillan":{"name":"新罗人","region":"orient","color":"447a79","ethos":"ceremonious","heritage":"sillan","language":"sillan","traditions":["merit","abbeys","towns"]},
	"dali":{"name":"南诏人","region":"orient","color":"63834f","ethos":"communal","heritage":"dali","language":"dali","traditions":["holdfast","hillfolk","tales"]},
	"khmer":{"name":"高棉人","region":"orient","color":"bc9250","ethos":"bureaucratic","heritage":"khmer","language":"khmer","traditions":["craftsmen","farmers","envoys"]},
	"bohai":{"name":"渤海人","region":"orient","color":"617794","ethos":"stoic","heritage":"bohai","language":"bohai","traditions":["envoys","seafaring","holdfast"]},
	"oghuz":{"name":"乌古斯人","region":"steppe","color":"95745b","ethos":"bellicose","heritage":"turkic","language":"turkic","traditions":["tales","envoys","hird"]},
	"qarluq":{"name":"葛逻禄人","region":"steppe","color":"758052","ethos":"communal","heritage":"turkic","language":"turkic","traditions":["craftsmen","towns","envoys"]},
	"kimek_folk":{"name":"基马克人","region":"steppe","color":"4e7775","ethos":"bellicose","heritage":"turkic","language":"turkic","traditions":["hird","tales","settlers"]},
	"yenisei":{"name":"黠戛斯人","region":"steppe","color":"806057","ethos":"bellicose","heritage":"turkic","language":"turkic","traditions":["holdfast","hird","tales"]},
	"shiwei_folk":{"name":"室韦人","region":"steppe","color":"647690","ethos":"bellicose","heritage":"mongolic","language":"shiwei","traditions":["settlers","tales","holdfast"]},
	"persian": {"name":"波斯人","region":"persia","color":"966747","ethos":"bureaucratic","heritage":"iranian","language":"farsi","traditions":["tales","craftsmen","farmers"]},
	"arabic": {"name":"阿拉伯人","region":"persia","color":"5e8072","ethos":"ceremonious","heritage":"arabic","language":"arabic","traditions":["envoys","tales","merit"]},
	"tabari": {"name":"塔巴里人","region":"persia","color":"60768b","ethos":"communal","heritage":"iranian","language":"tabari","traditions":["holdfast","farmers","healers"]},
	"anglo_saxon": {"name": "盎格鲁-撒克逊人", "color": "b5533c", "ethos": "bureaucratic", "heritage": "west_germanic", "language": "english", "traditions": ["witan", "towns", "hird"],
		"known": ["coinage", "monks"], "half": {"chronicle": 80.0, "manors": 50.0, "battlement": 30.0, "plough": 30.0}},
	"norse": {"name": "诺斯人", "color": "5b7fb5", "ethos": "bellicose", "heritage": "north_germanic", "language": "norse", "traditions": ["ting", "hird", "poetry", "runes", "settlers"],
		"missing": ["planning", "ledger"], "half": {"stars": 60.0, "mail": 50.0}},
	"norse_gael": {"name": "诺斯-盖尔人", "color": "4fa3a0", "ethos": "bellicose", "heritage": "north_germanic", "language": "gaelic", "traditions": ["ting", "seafaring", "merchants", "merit"],
		"missing": ["planning"], "half": {"stars": 60.0, "mail": 40.0}},
	"gaelic": {"name": "盖尔人", "color": "5c9a52", "ethos": "ceremonious", "heritage": "goidelic", "language": "gaelic", "traditions": ["poetry", "abbeys", "herding", "kin", "mercy"],
		"missing": ["planning"], "known": ["monks", "chronicle"]},
	"pictish": {"name": "皮克特人", "color": "8c6bb0", "ethos": "bellicose", "heritage": "brythonic", "language": "brittonic", "traditions": ["highland", "hillfolk", "poetry"],
		"missing": ["planning", "ledger"], "half": {"monks": 50.0}},
	"welsh": {"name": "威尔士人", "color": "c9a03c", "ethos": "stoic", "heritage": "brythonic", "language": "brittonic", "traditions": ["highland", "poetry"],
		"missing": ["planning"], "known": ["monks"], "half": {"chronicle": 40.0}},
	"cornish": {"name": "康沃尔人", "color": "d8c878", "ethos": "communal", "heritage": "brythonic", "language": "brittonic", "traditions": ["miners", "fishers", "tales"],
		"missing": ["planning", "ledger"], "half": {"monks": 50.0}},
	"cumbric": {"name": "坎布里亚人", "color": "b98050", "ethos": "stoic", "heritage": "brythonic", "language": "brittonic", "traditions": ["highland", "poetry", "holdfast"],
		"missing": ["planning"], "half": {"monks": 50.0}},
	"danelaw": {"name": "丹麦法区人", "color": "a06fa8", "ethos": "bellicose", "heritage": "north_germanic", "language": "english", "traditions": ["ting", "hird", "towns", "seafaring"], "later": true},
}
## 开局百姓是皮克特人的地 (国王是盖尔人; 斯昆是王廷, 算盖尔人)。皮克特话 9 世纪晚期起慢慢没了, 所以主人是盖尔人的每年有机会变
const PICTS := ["fife", "angus", "strathearn", "atholl", "mearns", "mar", "buchan", "elgin", "badenoch", "ross", "sutherland", "caithness"]
const FADE := {"pictish": "gaelic"}
const FADE_CHANCE := 0.03
## 能合成的文化 (照三代有名字的): 哪两族
const HYBRIDS := {"norse_gael": ["norse", "gaelic"], "danelaw": ["norse", "anglo_saxon"]}

# ---- 学发明 (百分比, 每月) ----
const LEARN_BASE := 0.30             # 我们定的: 专心学一样大约十几年
const LEARN_PROSPER := 0.015         # 平均繁荣每点
const FOCUS_BASE := 0.10             # 照三代: 专心 +10%, 首领本事每点再 +1%, 最多 45%
const FOCUS_MAX := 0.45
const SPREAD := 0.4                  # 照三代: 从别的文化传来 40%
const SPREAD_NEED := 5.0
const DRIFT := 0.06                  # 别的发明自己也慢慢长进
const ERA_NEED := 10                 # 照三代: 学会 10 样、到了年份进下一个时代

# ---- 传统 ----
const SLOTS := 5                     # 照三代: 部落时代 5 条, 每过一个时代多一条
const TRADITION_COST := 500.0        # 照三代四分之一
const TRADITION_ODD := 250.0         # 精神不合多花 (三代贵一倍, 我们多一半)
const TRADITION_WAIT := 25           # 三代 50 年, 我们缩短

# ---- 接纳度 ----
const START_ACCEPT := {"gaelic|pictish": 60.0, "gaelic|norse_gael": 45.0, "norse|norse_gael": 60.0, "cornish|welsh": 40.0, "cumbric|welsh": 40.0, "anglo_saxon|cornish": 25.0, "anglo_saxon|norse": 10.0, "gaelic|norse": 12.0}
const HOME_GAIN := 1.0                # 主人和百姓不是一族的地, 天天在一起, 每年多涨这么多 (我们定的)
const DISLIKE := 10                  # 文化不同最多少喜欢这么多 (接纳度 50 就没了)
const TONGUE_OPINION := 8            # 会说我们的话
const MOOD_TONGUE := 0.67            # 主人会说当地话, 文化不同的民心只扣三分之二

# ---- 推广、改文化、合成 ----
const PROMOTE_BASE := 0.25           # 照三代
const PROMOTE_PER := 0.05
const PROMOTE_MOOD := -15.0
const PROMOTE_ACCEPT := -3.0
const CONVERT_COST := 250.0          # 照三代四分之一
const HYBRID_COST := 250.0
const HYBRID_NEED := 40.0            # 照三代
const RUNE_GOLD := 50.0              # 立符文石 (我们定的)
const RUNE_PRESTIGE := 75.0
const RUNE_YEARS := 10

# ---- 学话 ----
const TONGUE_BASE := 2.0             # 每月进度, 再加学识 × 0.4, 攒到 100
const TONGUE_PER := 0.4

static var now: Cultures = null      # 现在玩的这个世界 (好感里要问接纳度; World.advance 跟着改)
static var off := false              # 测试用: 文化不给好处 (量前几块的数字时)

var w: World
var exchange: CulturalExchange
var rng := RandomNumberGenerator.new()   # 自己的随机数, 不打乱别处的
var all := {}                        # id -> {name, color, ethos, heritage, language, traditions, known: [], progress: {}, focus, spread: {inv, from}, adding: {id, done}, last: 上次加传统的日子, era}
var accept := {}                     # "甲|乙" -> 0 到 100
var _give := {}                      # id -> {mods, skills: [[本事, 说明, 加几]], land, coast, hill, makes} (现算的)
var _touch := {}                     # id -> {挨着的文化: 几处} (现算的)
var _lands := {}                     # id -> 几块地
var _candidates := {}               # 同一文化谱系与祖源的候选技艺不随月份变化
var _head_votes := {}               # 只在当月研究期间使用，领地或人物变化前即丢弃
var _rich := {}                      # id -> 平均繁荣 (每月算一次)


func _init(p_world: World) -> void:
	w = p_world
	exchange = CulturalExchange.new(w)


# ---- 开局 ----

func setup() -> void:
	for id in START:
		if not START[id].has("later") and (not START[id].has("region") or START[id].region in w.atlas.ids):
			all[id] = _fresh(id)
			if LocalLore.LINES.has(id):
				all[id].line=id
				all[id].traditions.append("custom_"+id)
				all[id].known.append(LocalLore.tech_id(id,0))
				if START[id].has("region"):
					var earlier:Dictionary={
						"han":["coinage","chronicle","mangonel"],"yamato":["coinage","monks"],"sillan":["monks","chronicle"],
						"bohai":["chronicle","battlement"],"khmer":["stonefort","monks"],"dali":["battlement","monks"],
						"persian":["coinage","stars","mail"],"arabic":["coinage","stars","chronicle"],"tabari":["mail","battlement"],
						"oghuz":["household"],"qarluq":["coinage"],"yenisei":["mail"],"kimek_folk":["horseshoe"],"shiwei_folk":["household"]}
					all[id].known.append_array(earlier[id])
	for c in w.counties:
		if PICTS.has(c.id):
			c.folk = "pictish"
	_count()
	for a in all:
		for b in all:
			if a < b:
				accept[key(a, b)] = maxf(base_accept(a, b), START_ACCEPT.get(key(a, b), 0.0))
	for id in all:
		_refresh(id)
		_pick_spread(id)
	now = self
	for id in all:
		_ai_focus(id)


static func _fresh(id: String) -> Dictionary:
	var s: Dictionary = START[id]
	var known := []
	for i in INVENTIONS:
		if INVENTIONS[i].era == 0 and not INVENTIONS[i].has("line") and not s.get("missing", []).has(i) and _allowed(INVENTIONS[i], s.heritage):
			known.append(i)
	known.append_array(s.get("known", []))
	return {"name": s.name, "color": s.color, "ethos": s.ethos, "heritage": s.heritage, "language": s.language, "traditions": s.traditions.duplicate(), "known": known,
			"progress": s.get("half", {}).duplicate(), "focus": "", "spread": {}, "adding": {}, "last": -100000, "era": 1}


static func key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])


static func _allowed(d: Dictionary, heritage: String) -> bool:
	return not d.has("only") or d.only.has(heritage)


# ---- 查 ----

static func culture_name(id: String) -> String:
	return now.all[id].name if now != null and now.all.has(id) else (START[id].name if START.has(id) else id)


static func language_of(id: String) -> String:
	return now.all[id].language if now != null and now.all.has(id) else (START[id].language if START.has(id) else "")


func knows(id: String, inv: String) -> bool:
	return all.has(id) and all[id].known.has(inv)


func has_tradition(id: String, t: String) -> bool:
	return all.has(id) and all[id].traditions.has(t)


func accepted(a: String, b: String) -> float:
	return 100.0 if a == b else float(accept.get(key(a, b), 0.0))


## 文化不同, 少喜欢多少
func dislike(a: String, b: String) -> int:
	return 0 if off else roundi(DISLIKE * maxf(0.0, 1.0 - accepted(a, b) / 50.0))


## 主人跟当地人文化不同, 民心扣多少 (接纳度越高扣得越少)
func mood_share(lord: Person, folk: String) -> float:
	if off:
		return 1.0
	return (1.0 - accepted(lord.culture, folk) / 100.0) * (MOOD_TONGUE if speaks(lord, language_of(folk)) else 1.0)


static func speaks(p: Person, lang: String) -> bool:
	return language_of(p.culture) == lang or p.tongues.has(lang)


## 这块地上一种区最多几级
func max_level(c: Dictionary, district: String) -> int:
	var lv := 2
	if off or not all.has(c.folk):
		return lv
	# 高阶发明不能代替本地尚未掌握的低阶工艺。
	while lv < Land.MAX_LEVEL and knows(c.folk, unlocks(district, lv + 1)):
		lv += 1
	return lv


## 差哪样发明才能再升一级 (空 = 没有了)
static var _unlocks := {}


static func unlocks(district: String, lv: int) -> String:
	if _unlocks.is_empty():
		for i in INVENTIONS:
			var info: Dictionary = INVENTIONS[i]
			for d in info.get("unlock", []):
				if not _unlocks.has(d):
					_unlocks[d] = {}
				if not _unlocks[d].has(info.era + 2):
					_unlocks[d][info.era + 2] = i
	return _unlocks.get(district, {}).get(lv, "")


func land_count(id: String) -> int:
	return int(_lands.get(id, 0))


## 文化首领 (照三代: 这种文化的地最多的成年人): 国王算全国的, 封臣算自己的
func _votes(only := "") -> Dictionary:
	var counts := {}
	for c in w.counties:
		if only != "" and c.folk != only:
			continue
		if not counts.has(c.folk):
			counts[c.folk] = {}
		var mine: Dictionary = counts[c.folk]
		mine[c.lord] = int(mine.get(c.lord, 0)) + 1
		if w.realms.has(c.holder):
			var k: String = w.realms[c.holder].ruler_id
			if k != c.lord:
				mine[k] = int(mine.get(k, 0)) + 1
	for rid in w.realm_order:
		if w.realms.has(rid):
			var ruler := w.ruler(rid)
			if only != "" and ruler.culture != only:
				continue
			if not counts.has(ruler.culture):
				counts[ruler.culture] = {}
			if not counts[ruler.culture].has(ruler.id):
				counts[ruler.culture][ruler.id] = 0
	return counts


func head_of(id: String) -> Person:
	var best: Person = null
	var most := -1.0
	var votes := _votes(id) if _head_votes.is_empty() else _head_votes
	var mine: Dictionary = votes.get(id, {})
	for pid in mine:
		var p: Person = w.people.get(pid)
		if p == null or not p.alive or p.culture != id or not p.adult(w.today):
			continue
		var v := float(mine[pid]) + (0.5 if p.realm != "" else 0.0)
		if v > most or (v == most and p.id < best.id):
			most = v
			best = p
	return best


# ---- 好处 ----

## 一种文化给的好处先加好 (变了的时候算)
func _refresh(id: String) -> void:
	var x: Dictionary = all[id]
	var g := {"mods": {}, "skills": [], "land": {}, "coast": {}, "hill": {}, "makes": {}}
	var list := [["精神「%s」" % ETHOS[x.ethos].name, ETHOS[x.ethos]]]
	for t in x.traditions:
		list.append(["传统「%s」" % TRADITIONS[t].name, TRADITIONS[t]])
	for i in x.known:
		list.append(["发明「%s」" % INVENTIONS[i].name, INVENTIONS[i]])
	for e in list:
		if e[1].has("mods"):
			for k in e[1].mods:  # 本事要写是哪来的, 别的加在一起
				if Traits.SKILLS.has(k):
					g.skills.append([k, e[0], int(e[1].mods[k])])
				else:
					g.mods[k] = float(g.mods.get(k, 0.0)) + float(e[1].mods[k])
		for k in ["land", "coast", "hill", "makes"]:
			if e[1].has(k):
				Land._sum(g[k], e[1][k], 1)
	_give[id] = g


## 给这个人的 (Lifestyle.refresh 用): 加进 m 和 sk
func give(p: Person, m: Dictionary, sk: Dictionary) -> void:
	if off or not _give.has(p.culture):
		return
	var g: Dictionary = _give[p.culture]
	for k in g.mods:
		m[k] = float(m.get(k, 0.0)) + g.mods[k]
	for x in g.skills:
		Lifestyle._skill(sk, x[0], x[1], x[2])


## 给这块地的
func give_land(c: Dictionary, m: Dictionary) -> void:
	if off or not _give.has(c.folk):
		return
	var g: Dictionary = _give[c.folk]
	Land._sum(m, g.land, 1)
	if c.coastal and not g.coast.is_empty():
		Land._sum(m, g.coast, 1)
	if c.terrain in ["hills", "mountain"] and not g.hill.is_empty():
		Land._sum(m, g.hill, 1)


## 货多出几成
func makes_more(c: Dictionary) -> Dictionary:
	return {} if off or not _give.has(c.folk) else _give[c.folk].makes


## 庭会: 主人的性格让民心高多少
func ting_mood(lord: Person) -> float:
	if off or not has_tradition(lord.culture, "ting"):
		return 0.0
	return 3.0 * ["brave", "generous", "diligent", "honest", "compassionate"].filter(func(t: String) -> bool: return lord.has_trait(t)).size()


# ---- 接纳度 ----

## 数一数每种文化几块地, 跟谁挨着
func _count() -> void:
	_lands = {}
	_touch = {}
	for c in w.counties:
		_lands[c.folk] = int(_lands.get(c.folk, 0)) + 1
		for n in c.neighbors:
			var o: String = w.by_id[n].folk
			if o != c.folk:
				if not _touch.has(c.folk):
					_touch[c.folk] = {}
				_touch[c.folk][o] = int(_touch[c.folk].get(o, 0)) + 1
	_wealth()


func touching(a: String, b: String) -> int:
	return int(_touch.get(a, {}).get(b, 0))


## 照三代: 同祖源 +20、同语言 +10、同精神又挨着 +10、多数信一样的教 +10
func base_accept(a: String, b: String, beliefs := {}) -> float:
	return _add(accept_parts(a, b, beliefs))


func accept_parts(a: String, b: String, beliefs := {}) -> Array:
	var x: Dictionary = all[a]
	var y: Dictionary = all[b]
	var parts := []
	if x.heritage == y.heritage:
		parts.append(["同一个祖源", 20])
	if x.language == y.language:
		parts.append(["说一样的话", 10])
	if x.ethos == y.ethos and touching(a, b) > 0:
		parts.append(["精神一样, 又挨着", 10])
	for id in [a, b]:
		if not beliefs.has(id):
			beliefs[id] = _faith(id)
	if beliefs[a] == beliefs[b]:
		parts.append(["多数人信一样的教", 10])
	return parts


static func _add(parts: Array) -> float:
	var v := 0.0
	for x in parts:
		v += float(x[1])
	return v


## 多数人信什么
func _faith(id: String) -> String:
	var n := {}
	for c in w.counties:
		if c.folk == id:
			var f := Rites.faith_of(c.rite)
			n[f] = int(n.get(f, 0)) + 1
	var best := ""
	for f in n:
		if best == "" or n[f] > n[best]:
			best = f
	return best if best != "" else Rites.faith_of(Rites.default_rite(id))


func bump(a: String, b: String, v: float) -> void:
	if a != b and all.has(a) and all.has(b):
		accept[key(a, b)] = clampf(accepted(a, b) + v, 0.0, 100.0)


## 每年一次 (照三代): 挨着、同在一国、封臣和国王不同文化就涨, 高过基准的慢慢退回去
func _yearly_accept() -> void:
	var beliefs := {}
	var share := {}   # 国家 -> {文化: 几块}
	for c in w.counties:
		if not share.has(c.holder):
			share[c.holder] = {}
		share[c.holder][c.folk] = int(share[c.holder].get(c.folk, 0)) + 1
	var serve := {}
	var home := {}    # 主人和百姓不是一族的地
	for c in w.counties:
		if w.people[c.lord].culture != c.folk:
			home[key(w.people[c.lord].culture, c.folk)] = true
	for p in w.living.values():
		if p.liege_realm != "" and w.realms.has(p.liege_realm) and w.is_landed(p) and w.ruler(p.liege_realm).culture != p.culture:
			serve[key(p.culture, w.ruler(p.liege_realm).culture)] = true
	for a in all:
		for b in all:
			if a >= b:
				continue
			var gain := minf(1.0, 0.05 * touching(a, b))
			for rid in share:
				var parts: Dictionary = share[rid]
				if parts.has(a) and parts.has(b):
					gain += 0.5 * (parts[a] / float(maxi(1, land_count(a)))) * (parts[b] / float(maxi(1, land_count(b))))
			if serve.has(key(a, b)):
				gain += 0.5
			if home.has(key(a, b)):
				gain += HOME_GAIN
			if has_tradition(a, "open") or has_tradition(b, "open"):
				gain *= 1.5
			var v := accepted(a, b)
			var base := base_accept(a, b, beliefs)
			gain *= 1.0 - v / 200.0
			if gain <= 0.0 and all[a].heritage != all[b].heritage:
				gain = -0.5
			if v > base:
				gain -= minf(1.0, (v - base) * 0.02)
			accept[key(a, b)] = clampf(maxf(v + gain, minf(v, base)), 0.0, 100.0)


# ---- 发明 ----

func prosperity(id: String) -> float:
	return float(_rich.get(id, 0.0))


func _wealth() -> void:
	_rich = {}
	for c in w.counties:
		_rich[c.folk] = float(_rich.get(c.folk, 0.0)) + c.prosper / maxf(1.0, land_count(c.folk))


## 能学的: 自己时代 (和以前的), 还不会的
func era_count(id: String) -> int:
	var x: Dictionary = all[id]
	return x.known.filter(func(i: String) -> bool: return INVENTIONS[i].era == int(x.era)).size()


func local_match(id:String,info:Dictionary) -> bool:
	return not info.has("line") or all[id].get("line",id)==info.line


func learnable(id: String) -> Array:
	var year: int = GameDate.from_day(w.today)[0]
	var x: Dictionary = all[id]
	var line: String = x.get("line",id)
	# 没有本地路线的分支文化共用通用候选表。保留原发明顺序以免打乱研究选择。
	var group: String = (line if LocalLore.LINES.has(line) else "") + "|" + x.heritage
	if not _candidates.has(group):
		var pool := []
		for i in INVENTIONS:
			if local_match(id,INVENTIONS[i]) and _allowed(INVENTIONS[i],x.heritage):
				pool.append(i)
		_candidates[group] = pool
	var result := []
	for i in _candidates[group]:
		var info: Dictionary = INVENTIONS[i]
		if info.era <= int(x.era) and year >= int(info.get("year",0)) and not x.known.has(i):
			result.append(i)
	return result


## 一样发明每月学多少 (%): {total, parts}
func learn_rate(id: String, inv: String, preview_focus := false) -> Dictionary:
	var x: Dictionary = all[id]
	var base := 0.0 if land_count(id) == 0 else LEARN_BASE + LEARN_PROSPER * prosperity(id)
	var parts := []
	if x.focus == inv or preview_focus:
		var h := head_of(id)
		var sk := h.skill(INVENTIONS[inv].skill, w.today) if h != null else 0
		parts.append(["专心学 (%s%s %d)" % [h.name + "的" if h != null else "", Traits.track_name(INVENTIONS[inv].skill), sk], base * (1.0 + minf(FOCUS_MAX, FOCUS_BASE + 0.01 * sk))])
		# 晚期的本土刊本和传习使新字表等仍能在游戏结束前完成。
		if INVENTIONS[inv].has("line") and int(INVENTIONS[inv].year) >= 1400 and base > 0:
			parts.append(["本地刊授", 0.5])
	if x.spread.get("inv", "") == inv:
		parts.append(["从%s传来" % all[x.spread.from].name, base * SPREAD * (1.0 + accepted(id, x.spread.from) / 100.0)])
	if parts.is_empty():
		parts.append(["慢慢摸索", base * DRIFT])
	return {"total": _add(parts), "parts": parts}


func focus_problem(p: Person, id: String, inv: String) -> String:
	if p.culture != id:
		return "你是%s" % culture_name(p.culture)
	if head_of(id) != p:
		return "要当文化首领 (%s的地最多的人)" % culture_name(id)
	if not INVENTIONS.has(inv):
		return "没有这项发明"
	if not local_match(id,INVENTIONS[inv]):
		return "这项技艺属于别的文化"
	if all[id].known.has(inv):
		return "已经会了"
	if int(INVENTIONS[inv].get("year", 0)) > GameDate.from_day(w.today)[0]:
		return "最早 %d 年可研究" % INVENTIONS[inv].year
	if not learnable(id).has(inv):
		return "还没到%s" % ERAS[INVENTIONS[inv].era][0]
	return ""


func set_focus(p: Person, id: String, inv: String) -> Dictionary:
	var why := focus_problem(p, id, inv)
	if why != "":
		return {"ok": false, "text": why}
	all[id].focus = inv
	return {"ok": true, "text": "%s专心学「%s」" % [culture_name(id), INVENTIONS[inv].name]}


func _ai_focus(id: String) -> void:
	_choose_focus(id, learnable(id))


func _choose_focus(id: String, list: Array) -> void:
	if list.is_empty():
		all[id].focus = ""
		return
	var best := ""
	var most := -1.0
	for i in list:  # 学了一半的先学完, 不然随便挑
		var v: float = float(all[id].progress.get(i, 0.0)) / 100.0 + rng.randf()
		if INVENTIONS[i].has("line"):
			v += 0.8
		if v > most:
			most = v
			best = i
	all[id].focus = best


## 从挨着的、接纳度最高的文化传来一样
func _pick_spread(id: String) -> void:
	var x: Dictionary = all[id]
	x.spread = {}
	var list := learnable(id)
	var others: Array = _touch.get(id, {}).keys().filter(func(o: String) -> bool: return all.has(o) and accepted(id, o) >= SPREAD_NEED)
	others.sort_custom(func(a: String, b: String) -> bool: return accepted(id, a) > accepted(id, b) if accepted(id, a) != accepted(id, b) else a < b)
	for o in others:
		for i in list:
			if all[o].known.has(i):
				x.spread = {"inv": i, "from": o}
				return


func _learn(id: String, day: int, events: Array) -> void:
	var x: Dictionary = all[id]
	if land_count(id) == 0:
		return
	var list := learnable(id)
	if x.focus == "" or x.known.has(x.focus):
		var h := head_of(id)
		if h == null or h.id != w.player:
			_choose_focus(id, list)
	var base := LEARN_BASE + LEARN_PROSPER * prosperity(id)
	for i in list:
		var v := base * DRIFT
		if x.focus == i or x.spread.get("inv", "") == i:
			v = learn_rate(id, i).total
		x.progress[i] = float(x.progress.get(i, 0.0)) + v
		if x.progress[i] >= 100.0:
			_know(id, i, day, events)
	if int(x.era) + 1 < ERAS.size() and GameDate.from_day(day)[0] >= ERAS[int(x.era) + 1][1] and era_count(id) >= ERA_NEED:
		x.era = int(x.era) + 1
		events.append({"type": "culture_news", "culture": id, "text": "%s进了%s" % [x.name, ERAS[x.era][0]], "day": day})


func _know(id: String, inv: String, day: int, events: Array) -> void:
	var x: Dictionary = all[id]
	x.known.append(inv)
	x.progress.erase(inv)
	if x.focus == inv:
		x.focus = ""
	_refresh(id)
	for o in all:
		_pick_spread(o)
	events.append({"type": "culture_news", "culture": id, "text": "%s学会了「%s」: %s" % [x.name, INVENTIONS[inv].name, effect_text(inv)], "day": day})


## 一样发明的好处, 连解锁的一起写
static func effect_text(inv: String) -> String:
	var d: Dictionary = INVENTIONS[inv]
	if not d.has("unlock"):
		return d.desc
	return "%s，%s可升%s" % [d.desc, "、".join(d.unlock.map(func(x: String) -> String: return Land.DISTRICTS[x].name)), Land.LEVEL_NAMES[int(d.era) + 2]]


# ---- 传统 ----

func slots(id: String) -> int:
	return SLOTS + int(all[id].era)


func tradition_cost(id: String, t: String) -> float:
	return TRADITION_COST + (0.0 if TRADITIONS[t].likes.has(all[id].ethos) else TRADITION_ODD)


## 地越多传开得越慢
func tradition_years(id: String) -> int:
	return clampi(ceili(land_count(id) / 5.0), 3, 10)


## 能不能加传统 (不看哪一条); 空 = 能
func add_problem(p: Person, id: String) -> String:
	var x: Dictionary = all[id]
	if p.culture != id:
		return "你是%s" % culture_name(p.culture)
	if head_of(id) != p:
		return "要当文化首领 (%s的地最多的人)" % culture_name(id)
	if not x.adding.is_empty():
		return "「%s」还在传开" % TRADITIONS[x.adding.id].name
	if x.traditions.size() >= slots(id):
		return "最多 %d 条" % slots(id)
	if w.today - int(x.last) < TRADITION_WAIT * GameDate.YEAR_DAYS:
		return "上一条才加, %s以后再加" % GameDate.text(int(x.last) + TRADITION_WAIT * GameDate.YEAR_DAYS)
	return ""


func tradition_problem(p: Person, id: String, t: String) -> String:
	if all[id].traditions.has(t):
		return "已经有了"
	if not _allowed(TRADITIONS[t], all[id].heritage):
		return "只有%s的后代有" % "、".join(TRADITIONS[t].only.map(func(h: String) -> String: return HERITAGES[h]))
	var why := add_problem(p, id)
	if why == "" and p.prestige < tradition_cost(id, t):
		why = "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(tradition_cost(id, t))]
	return why


func add_tradition(p: Person, id: String, t: String, day: int) -> Dictionary:
	var why := tradition_problem(p, id, t)
	if why != "":
		return {"ok": false, "text": why}
	p.prestige -= tradition_cost(id, t)
	all[id].adding = {"id": t, "done": day + tradition_years(id) * GameDate.YEAR_DAYS}
	return {"ok": true, "text": "「%s」传开了就算数, 要 %d 年" % [TRADITIONS[t].name, tradition_years(id)]}


## 照传统能不能刺瞎 (mercy)、阉割 (eunuchs)
func allows(p: Person, t: String) -> bool:
	return off or has_tradition(p.culture, t)


# ---- 推广文化 (管家) ----

func promote_rate(c: Dictionary, skill: int) -> float:
	return (PROMOTE_BASE + PROMOTE_PER * skill) * (1.0 - minf(0.9, c.prosper * 0.01)) * (1.0 - 0.05 * Land.level(c.places[0]))


func promoted(owner: Person, c: Dictionary) -> void:
	bump(owner.culture, c.folk, PROMOTE_ACCEPT)
	c.mood = maxf(-100.0, float(c.mood) + PROMOTE_MOOD)
	turn(c, owner.culture)


func turn(c: Dictionary, id: String) -> void:
	c.folk = id
	_count()
	w.land.refresh(c)


# ---- 自己改文化、合成新文化、立符文石 (决议) ----

func capital_of(p: Person) -> Dictionary:
	if p.realm != "" and w.realms.has(p.realm):
		return w.by_id.get(w.realms[p.realm].capital, {})
	var ls := w.lands_of(p)
	return ls[0] if not ls.is_empty() else {}


func _cut(p: Person) -> float:
	return 0.25 if has_tradition(p.culture, "settlers") else 1.0


func convert_cost(p: Person, id: String) -> float:
	var x: Dictionary = all[p.culture]
	var y: Dictionary = all[id]
	return roundf(CONVERT_COST * _cut(p) * (1.0 - (0.25 if x.heritage == y.heritage else 0.0) - (0.25 if x.language == y.language else 0.0)))


func convert_problem(p: Person, id: String) -> String:
	if p.decision_used.has("culture"):
		return "一辈子只能改一次"
	if w.warfare.is_at_war(p.id):
		return "正在打仗"
	if p.prestige < convert_cost(p, id):
		return "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(convert_cost(p, id))]
	return ""


func adopt(p: Person, id: String, day: int, events: Array) -> Dictionary:
	var why := convert_problem(p, id)
	if why != "":
		return {"ok": false, "text": why}
	p.prestige -= convert_cost(p, id)
	p.decision_used["culture"] = day
	bump(p.culture, id, 5.0)
	_become(p, id)
	events.append({"type": "map_changed", "day": day})
	return {"ok": true, "text": "%s现在是%s了" % [p.name, culture_name(id)]}


## 真的改: 没成年的孩子跟着; 原来的话还会说
func _become(p: Person, id: String) -> void:
	for q in [p] + w.children_of(p).filter(func(k: Person) -> bool: return k.alive and not k.adult(w.today) and k.house == p.house and not w.is_landed(k)):
		var old := language_of(q.culture)
		q.culture = id
		q.tongues.erase(language_of(id))
		if old != language_of(id) and not q.tongues.has(old):
			q.tongues.append(old)
	if w.lifestyle.learns(p):
		w.lifestyle.refresh(p)
	for c in w.lands_of(p):
		w.land.refresh(c)


## 他能合成哪几种: [{id, other, need, cost, why}]
## 定居者原本可在异乡直接走两条专门路线。其他组合须在境内同时有两种文化。
func hybrids_for(p: Person) -> Array:
	var out := []
	if off or p.realm == "" or not w.realms.has(p.realm) or not all.has(p.culture):
		return out
	var folk := {}
	for c in w.counties_of(p.realm):
		folk[c.folk] = true
	var source: Dictionary = all[p.culture]
	for other in folk:
		if source.heritage == all[other].heritage:
			continue
		var id := ""
		for named in HYBRIDS:
			if HYBRIDS[named].has(p.culture) and HYBRIDS[named].has(other):
				id = named
		if id == "" and not folk.has(p.culture):
			continue
		if id == "":
			id = "mix_%s_%s_%d" % [p.realm, other, w.today / GameDate.YEAR_DAYS]
		var need := HYBRID_NEED * (0.5 if has_tradition(p.culture, "settlers") else 1.0)
		var cost := roundf(HYBRID_COST * _cut(p))
		var why := _change_problem(p, cost)
		var since := maxi(int(source.get("born", 0)), int(all[other].get("born", 0)))
		if since + 50 * GameDate.YEAR_DAYS > w.today:
			why = "两支文化都要满五十年"
		elif accepted(p.culture, other) < need:
			why = "接纳度不够 (有 %d%%, 要 %d%%)" % [int(accepted(p.culture, other)), int(need)]
		var label := culture_name(id) if HYBRIDS.has(id) else _local_name(p, "人")
		out.append({"id": id, "other": other, "need": need, "cost": cost, "why": why, "name": label})
	return out


func _local_name(p: Person, suffix: String) -> String:
	var base: String = capital_of(p).name
	var label := base + suffix
	var n := 1
	var labels := all.values().map(func(x: Dictionary) -> String: return x.name)
	while labels.has(label):
		n += 1
		label = "%s%s%d" % [base, suffix, n]
	return label


func _change_problem(p: Person, cost: float) -> String:
	if off or p.realm == "" or not w.realms.has(p.realm) or w.ruler(p.realm) != p:
		return "须为独立领主"
	if not p.adult(w.today) or p.prisoner_of != "":
		return "须成年且未被囚禁"
	if w.warfare.is_at_war(p.id):
		return "正在打仗"
	if p.prestige < cost:
		return "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(cost)]
	return ""


## 预览和实行共用一份计算。新文化的研究进度取两边较高值，不复制在办的改革。
func blend(p: Person, o: Dictionary) -> Dictionary:
	if all.has(o.id):
		return all[o.id].duplicate(true)
	var x := _fresh(o.id) if HYBRIDS.has(o.id) else _branch(p, o.name)
	var y: Dictionary = all[o.other]
	x.era = maxi(int(all[p.culture].era), int(y.era))
	if not HYBRIDS.has(o.id):
		x.language = y.language
		var ts := []
		for i in maxi(y.traditions.size(), x.traditions.size()):
			for list in [x.traditions, y.traditions]:
				if i < list.size() and not ts.has(list[i]) and _allowed(TRADITIONS[list[i]], x.heritage) and ts.size() < SLOTS + x.era:
					ts.append(list[i])
		x.traditions = ts
	for parent in [all[p.culture], y]:
		for i in parent.known:
			if not x.known.has(i):
				x.known.append(i)
		for i in parent.progress:
			x.progress[i] = maxf(x.progress.get(i, 0.0), parent.progress[i])
	for i in x.known:
		x.progress.erase(i)
	return x


func _branch(p: Person, label: String) -> Dictionary:
	var x: Dictionary = all[p.culture].duplicate(true)
	x.name = label
	x.color = ["827765", "788478", "887074", "6b8189", "86805d", "736e86"][all.size() % 6]
	x.style = Portrait.style(p.culture)
	x.adding = {}
	x.spread = {}
	x.focus = ""
	x.last = -100000
	return x


func merge(p: Person, id: String, day: int, events: Array) -> Dictionary:
	var opts := hybrids_for(p).filter(func(o: Dictionary) -> bool: return o.id == id)
	if opts.is_empty() or opts[0].why != "":
		return {"ok": false, "text": opts[0].why if not opts.is_empty() else "领地已经改变"}
	var opt: Dictionary = opts[0]
	var ps := [p.culture, opt.other]
	if not all.has(id):
		all[id] = blend(p, opt)
		all[id].born = day
		all[id].parents = ps
		for o in all:
			if o != id:
				accept[key(id, o)] = 100.0 if ps.has(o) else maxf(accepted(ps[0], o), accepted(ps[1], o))
	for c in w.lands_of(p):
		if ps.has(c.folk):
			c.folk = id
	return _found(p, id, opt.cost, day, events)


func divergence_problem(p: Person) -> String:
	var why := _change_problem(p, TRADITION_COST)
	if why != "":
		return why
	if capital_of(p).get("folk", "") != p.culture:
		return "首府须与你同文化"
	if w.today < int(all[p.culture].get("born", 0)) + 100 * GameDate.YEAR_DAYS:
		return "本族须满一百年"
	return ""


func new_traditions(id: String) -> Array:
	var x: Dictionary = all[id]
	return TRADITIONS.keys().filter(func(t: String) -> bool: return not x.traditions.has(t) and _allowed(TRADITIONS[t], x.heritage))


func diverge(p: Person, ethos: String, t: String, day: int, events: Array) -> Dictionary:
	var why := divergence_problem(p)
	if why != "":
		return {"ok": false, "text": why}
	var parent := p.culture
	if not ETHOS.has(ethos) or ethos == all[parent].ethos or not new_traditions(parent).has(t):
		return {"ok": false, "text": "另选精神和传统"}
	var id := "local_%s_%d" % [p.realm, day]
	var x := _branch(p, _local_name(p, "本地人"))
	x.ethos = ethos
	x.born = day
	x.parents = [parent]
	if x.traditions.size() >= slots(parent):
		x.traditions.pop_back()
	x.traditions.append(t)
	all[id] = x
	for o in all:
		if o != id:
			accept[key(id, o)] = 100.0 if o == parent else accepted(parent, o)
	capital_of(p).folk = id
	for q in w.household.at_court(p):
		if q != p and q.culture == parent and not w.is_landed(q) and q.hostage_of == "" and q.guest_until == 0 and q.opinion_of(p).total >= 25:
			_become(q, id)
	return _found(p, id, TRADITION_COST, day, events)


func _found(p: Person, id: String, cost: float, day: int, events: Array) -> Dictionary:
	p.prestige -= cost
	_count()
	_refresh(id)
	_pick_spread(id)
	_become(p, id)
	w.land.refresh(capital_of(p))
	events.append({"type": "map_changed", "day": day})
	events.append({"type": "culture_news", "culture": id, "text": "%s带着人成了%s" % [p.name, culture_name(id)], "day": day})
	return {"ok": true, "text": "你现在是%s了" % culture_name(id)}


func decisions(p: Person) -> Array:
	var rows := []
	var day := w.today
	if off or not all.has(p.culture):
		return rows
	var cap := capital_of(p)
	if not cap.is_empty() and cap.folk != p.culture:
		var id: String = cap.folk
		var why := convert_problem(p, id)
		rows.append({"id": "culture:" + id, "name": "改随当地文化", "icon": "book", "desc": "变成%s, 没成年的孩子也改, 一辈子一次, 花 %d 威望" % [culture_name(id), int(convert_cost(p, id))],
				"ok": why == "", "why": why, "harsh": true, "do": func(ev: Array) -> Dictionary: return adopt(p, id, day, ev)})
	for o in hybrids_for(p):
		if not HYBRIDS.has(o.id):
			continue  # 新组合在文化页预览后再定
		var h: String = o.id
		rows.append({"id": "hybrid:" + h, "name": "成为%s" % culture_name(h), "icon": "rings", "desc": "你和你直辖的%s、%s合成一族, 花 %d 威望" % [culture_name(p.culture), culture_name(o.other), int(o.cost)],
				"ok": o.why == "", "why": o.why, "harsh": true, "do": func(ev: Array) -> Dictionary: return merge(p, h, day, ev)})
	if has_tradition(p.culture, "runes"):
		var why := ""
		if day - int(p.decision_used.get("runes", -100000)) < RUNE_YEARS * GameDate.YEAR_DAYS:
			why = "十年里立过了"
		elif p.gold < RUNE_GOLD:
			why = "钱不够 (有 %d, 要 %d)" % [int(p.gold), int(RUNE_GOLD)]
		rows.append({"id": "runes", "name": "立符文石", "icon": "tower", "desc": "花 %d 金币, 威望 +%d, 十年一次" % [int(RUNE_GOLD), int(RUNE_PRESTIGE)], "ok": why == "", "why": why, "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return raise_runes(p, day)})
	return rows


func raise_runes(p: Person, day: int) -> Dictionary:
	p.gold -= RUNE_GOLD
	p.prestige += RUNE_PRESTIGE
	p.decision_used["runes"] = day
	return {"ok": true, "text": "符文石立好了, 上面刻着你的名字"}


# ---- 学话 ----

func tongue_limit(p: Person) -> int:
	return 1 + p.skill("learning", w.today) / 8 + int(p.mod("extra_tongue"))


func tongue_problem(p: Person, lang: String) -> String:
	if speaks(p, lang):
		return "已经会了"
	if not p.adult(w.today):
		return "你还没成年"
	if p.learning.get("lang", "") == lang:
		return "正在学"
	if p.tongues.size() >= tongue_limit(p):
		return "学识只够学 %d 样" % tongue_limit(p)
	return ""


func tongue_rate(p: Person) -> float:
	var rate := TONGUE_BASE + TONGUE_PER * p.skill("learning", w.today)
	if p.mod("tongue_days") == 0:
		return rate
	return 100.0 / maxf(1.0, 100.0 / rate - p.mod("tongue_days") * 12.0 / GameDate.YEAR_DAYS)


func study(p: Person, lang: String) -> Dictionary:
	var why := tongue_problem(p, lang)
	if why != "":
		return {"ok": false, "text": why}
	p.learning = {"lang": lang, "done": 0.0}
	return {"ok": true, "text": "开始学%s, 大约要 %d 个月" % [LANGUAGES[lang], ceili(100.0 / tongue_rate(p))]}


func _study(p: Person, day: int, events: Array) -> void:
	p.learning.done = float(p.learning.done) + tongue_rate(p)
	if p.learning.done >= 100.0:
		var lang: String = p.learning.lang
		p.learning = {}
		p.tongues.append(lang)
		events.append({"type": "tongue", "person": p.id, "text": "%s学会了%s" % [p.name, LANGUAGES[lang]], "day": day})


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	now = self
	if off:
		return
	var january := int(GameDate.from_day(day)[1]) == 1
	if january:
		_fade(day)
		_count()
		_yearly_accept()
		for id in all:
			_pick_spread(id)
	else:
		_wealth()
	_head_votes = _votes()
	for id in all.keys():
		var x: Dictionary = all[id]
		if not x.adding.is_empty() and day >= int(x.adding.done):
			var t: String = x.adding.id
			x.traditions.append(t)
			x.adding = {}
			x.last = day
			_refresh(id)
			events.append({"type": "culture_news", "culture": id, "text": "%s有了新传统「%s」: %s" % [x.name, TRADITIONS[t].name, TRADITIONS[t].desc], "day": day})
		_learn(id, day, events)
	_head_votes.clear()
	if not exchange.jobs.is_empty():
		exchange.monthly(day,events)
	for p in w.living.values():
		if not p.learning.is_empty():
			_study(p, day, events)
	if january:
		_ai(day, events)


## 皮克特人慢慢变成盖尔人
func _fade(_day: int) -> void:
	for c in w.counties:
		if FADE.has(c.folk) and w.people[c.lord].culture == FADE[c.folk] and rng.randf() < FADE_CHANCE:
			c.folk = FADE[c.folk]
			w.land.refresh(c)


## 电脑每年看一次 (我们定的): 首领威望多的加传统; 都城是别的文化的合成、改文化; 管着说别的话的人就学话
func _ai(day: int, events: Array) -> void:
	for id in all.keys():
		var h := head_of(id)
		if h == null or h.id == w.player or add_problem(h, id) != "" or rng.randf() >= 0.15:
			continue
		var pool: Array = TRADITIONS.keys().filter(func(t: String) -> bool: return TRADITIONS[t].likes.has(all[id].ethos) and tradition_problem(h, id, t) == "" and h.prestige >= tradition_cost(id, t) + 150.0)
		if not pool.is_empty():
			add_tradition(h, id, pool[rng.randi_range(0, pool.size() - 1)], day)
	for p in w.living.values():
		if p.id == w.player or not p.adult(day) or p.prisoner_of != "" or not (p.realm != "" or w.is_landed(p)):
			continue
		var cap := capital_of(p)
		if cap.is_empty() or cap.folk == p.culture:
			if p.realm != "" and p.prestige >= 950 and land_count(p.culture) >= 6 and head_of(p.culture) != p and rng.randf() < 0.02 and divergence_problem(p) == "":
				var choices := new_traditions(p.culture)
				var traits := ETHOS.keys()
				traits.erase(all[p.culture].ethos)
				if not choices.is_empty():
					diverge(p, traits[rng.randi_range(0, traits.size() - 1)], choices[rng.randi_range(0, choices.size() - 1)], day, events)
					continue
			if has_tradition(p.culture, "runes") and p.gold > 150.0 and rng.randf() < 0.1:
				var rows := decisions(p).filter(func(r: Dictionary) -> bool: return r.id == "runes" and r.ok)
				if not rows.is_empty():
					raise_runes(p, day)
			continue
		if rng.randf() < 0.15:
			var hs := hybrids_for(p).filter(func(o: Dictionary) -> bool: return o.why == "")
			if not hs.is_empty():
				merge(p, hs[0].id, day, events)
				continue
		if rng.randf() < 0.02 and convert_problem(p, cap.folk) == "" and accepted(p.culture, cap.folk) >= 25.0:
			adopt(p, cap.folk, day, events)
		elif p.learning.is_empty() and rng.randf() < 0.2 and tongue_problem(p, language_of(cap.folk)) == "":
			study(p, language_of(cap.folk))


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"all": all, "accept": accept, "seed": str(rng.seed), "state": str(rng.state),
		"exchange":{"jobs":exchange.jobs,"records":exchange.records}}


func from_save(d: Dictionary) -> void:
	if d.has("all"):
		all = d.all
		accept = d.accept
		for id in all:
			if all[id].has("born"):
				all[id].born = int(all[id].born)
			all[id].era = int(all[id].era)
			all[id].last = int(all[id].last)
			if not all[id].adding.is_empty():
				all[id].adding.done = int(all[id].adding.done)
		rng.seed = int(d.seed)
		rng.state = int(d.state)
	exchange.restore(d.get("exchange",{}))
	_count()
	for id in all:
		_refresh(id)
	now = self
