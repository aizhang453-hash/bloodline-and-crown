class_name Lifestyle
extends RefCounted
## 生活方式 (第 12 块的主要部分 v1.7, 用户 2026-12-26 说「按你推荐的来」): 六个方向, 每个方向三个重点、三棵技能树 (「建筑师」v1.8 跟领地建设一起补上)。
## 照三代 (官方百科 Lifestyle / Ruler lifestyle, 1.21)。每月 25 点经验, 1000 点学一项, 上面的学了才能学下面的, 九项学满得一个特点;
## 重点五年能换一次; 一辈子能洗掉重学一次, 压力 +100。要靠兵种、骑士、文化、名声等级的技能, 换成我们现在有的好处 (写「换的」)。
## 有领地的大人才学 (玩家不管有没有都学); 开局和当上领主时按年纪补: 18 岁一项, 以后每三岁一项 (三代给自建人物就是这么算的)。
## 好处加总记在 Person.mods (一样好处 -> 数), 本事记在 Person.life_skills (存档里没有, 每月和变了的时候 refresh 重算); 别处用 p.mod("名字") 问。

const XP := 25.0                 # 每月 (照三代)
const NEED := 1000.0             # 一项
const EDU_XP := 0.1              # 照三代: 教育对路, 每档多 10%
const SMART_XP := 0.1            # 聪明一档多 10%, 笨一档少 10%
const CHANGE_YEARS := 5          # 照三代: 重点五年能换一次
const RESET_STRESS := 100.0      # 照三代
const ABDUCT_AGE := 18           # 绑架目标另算
const FIRST_AGE := 18            # 照三代的自建人物: 18 岁一项, 每三岁多一项, 最多 20 项
const PER_AGE := 3
const MOST := 20
const FAME_STEP := 200.0         # 「威望每满 200」(换的: 三代看名声等级)
const FAME_MAX := 3

const PATHS := ["diplomacy", "martial", "stewardship", "intrigue", "learning", "wander"]

## 重点
const WAYS := {
	"family": {"path": "diplomacy", "name": "家庭", "icon": "house", "desc": "外交 +2, 生育 +20%", "mods": {"diplomacy": 2, "fertility": 0.2}},
	"foreign": {"path": "diplomacy", "name": "外事", "icon": "decree", "desc": "外交 +1, 别人对你好感 +5", "mods": {"diplomacy": 1, "liked": 5}},
	"dignity": {"path": "diplomacy", "name": "体面", "icon": "crown", "desc": "外交 +1, 每月威望 +0.5", "mods": {"diplomacy": 1, "prestige": 0.5}},
	"authority": {"path": "martial", "name": "权威", "icon": "torch", "desc": "军事 +1, 恐惧涨得多 20%, 民心 +5", "mods": {"martial": 1, "dread_gain": 0.2, "mood": 5}},
	"chivalry": {"path": "martial", "name": "武艺", "icon": "helmet", "desc": "武力 +3, 带兵优势 +3", "mods": {"prowess": 3, "advantage": 3}},
	"strategy": {"path": "martial", "name": "谋略", "icon": "swords", "desc": "军事 +3", "mods": {"martial": 3}},
	"domain": {"path": "stewardship", "name": "领地", "icon": "tower", "desc": "民心 +5, 直辖领地的税 +5%", "mods": {"mood": 5, "tax": 0.05}},
	"duty": {"path": "stewardship", "name": "职责", "icon": "council", "desc": "管理 +1, 封臣不太想闹派系", "mods": {"stewardship": 1, "calm_vassals": 20}},
	"wealth": {"path": "stewardship", "name": "财富", "icon": "coins", "desc": "直辖领地的税 +10%", "mods": {"tax": 0.1}},
	"threat": {"path": "intrigue", "name": "恐吓", "icon": "torch", "desc": "密谋 +2, 平常的恐惧 +30, 掉得慢 25%", "mods": {"intrigue": 2, "dread_base": 30, "dread_slow": 0.25}},
	"cunning": {"path": "intrigue", "name": "诡计", "icon": "p_dagger", "desc": "密谋 +3, 保密 +15, 内应更肯来 +10", "mods": {"intrigue": 3, "secrecy": 15, "agents": 10}},
	"temptation": {"path": "intrigue", "name": "诱惑", "icon": "rose", "desc": "生育 +20%, 异性好感 +10, 勾引快 20 天", "mods": {"fertility": 0.2, "charm": 10, "seduce_days": 20}},
	"medicine": {"path": "learning", "name": "医药", "icon": "herbs", "desc": "学识 +1, 健康 +0.25", "mods": {"learning": 1, "health": 0.25}},
	"scholarship": {"path": "learning", "name": "学问", "icon": "book", "desc": "学识 +3", "mods": {"learning": 3}},
	"theology": {"path": "learning", "name": "神学", "icon": "cross", "desc": "每月虔诚 +1, 虔诚涨得快 5%", "mods": {"piety": 1.0, "piety_rate": 0.05}},
	"destination": {"path": "wander", "name": "目的地", "icon": "banner", "desc": "军事、管理 +1, 名胜给 50 威望", "mods": {"martial": 1, "stewardship": 1, "sight_fame": 50}},
	"journey": {"path": "wander", "name": "旅程", "icon": "ship", "desc": "外交 +2, 每处名胜压力 -2", "mods": {"diplomacy": 2, "sight_calm": 2}},
	"domestic": {"path": "wander", "name": "国内事务", "icon": "tower", "desc": "管理 +2, 巡查多 5 点掌控", "mods": {"stewardship": 2, "inspect_order": 5}},
}

## 树的样子 (每棵一样): 第几项要先学哪几项, 画在第几排的什么位置
const NEEDS := [[], [0], [0], [1], [1, 2], [2], [3, 4], [4, 5], [6, 7]]
const SPOTS := [[0, 1.0], [1, 0.5], [1, 1.5], [2, 0.0], [2, 1.0], [2, 2.0], [3, 0.5], [3, 1.5], [4, 1.0]]

## 技能树: 每棵九项 [名字, 说明, 好处]; 第九项是特点 (本事和健康写在 traits.json 的 lifestyle 里)
const TREES := {
	"diplomat": {"path": "diplomacy", "name": "外交家", "perks": [
		["会送礼", "送礼便宜 25%, 好感多 25%", {"gift_cut": 0.25, "gift_more": 0.25}],
		["会说话", "首相办外交的本事 +25%", {"task_foreign": 0.25}],
		["理直气壮", "能打仗抢一整个公国, 建立头衔便宜 20%", {"ducal": 1, "title_cut": 0.2}],
		["灵活停战", "停战短 25%, 毁约不丢威望", {"truce_short": 0.25, "truce_free": 1}],
		["单独结盟", "不结婚也能结一个盟, 能花钱买停战, 别国国王好感 +5", {"pact": 1, "rulers_liked": 5}],
		["逼人称臣", "能打仗逼挨着的小国当你的封臣", {"vassalize": 1}],
		["朋友多", "每个盟国外交 +1, 最多 5", {"ally_skill": 1}],
		["编得像", "编造宣称快 75%", {"fabricate": 0.75}],
		["外交家", "别国国王好感 +10, 拉拢、交朋友、勾引快 20 天", {"rulers_liked": 10, "personal_days": 20}]]},
	"august": {"path": "diplomacy", "name": "威严", "perks": [
		["一团和气", "拉拢快 20 天", {"sway_days": 20}],
		["不怒自威", "每点恐惧, 威望涨得快 0.4%", {"dread_fame": 0.004}],
		["会用人", "大臣好感 +10; 议会里每个有实力的封臣, 威望涨得快 4%", {"council_liked": 10, "council_fame": 0.04}],
		["好卫兵", "护卫、勇士、养马官合适程度 +15", {"guard_fit": 15}],
		["真正的王", "每月威望 +0.5", {"prestige": 0.5}],
		["青史留名", "威望每满 200, 压力降得快 10%, 最多 30%", {"fame_calm": 0.1}],
		["战功", "打赢一仗的威望翻倍", {"glory": 1.0}],
		["众望所归", "威望每满 200, 外交 +1, 最多 3", {"fame_diplomacy": 1}],
		["威严", "每月威望 +1", {"prestige": 1.0}]]},
	"patriarch": {"path": "diplomacy", "name": "一家之主", "perks": [
		["交朋友", "能跟人交朋友", {"befriend": 1}],
		["家和", "近亲好感 +10", {"kin_liked": 10}],
		["有人分担", "每个朋友, 压力涨得少 5%, 最多 25%", {"friend_calm": 0.05}],
		["家教", "你的孩子满 16 岁时, 学的那样本事 +1 到 +3", {"kids_skill": 1}],
		["会聊天", "交朋友快 20 天", {"friend_days": 20}],
		["血浓于水", "家里人被关了能去打仗救; 跟家里人拉拢、交朋友的机会 +25%", {"rescue": 1, "kin_scheme": 25}],
		["朋友出主意", "每个朋友让你一样本事 +2, 最多 5 个", {"friend_skill": 2}],
		["根基", "每个孩子让你一样本事 +1, 最多 5 个", {"kid_skill": 1}],
		["一家之主", "直辖上限 +1, 生育 +20%, 压力降得快 20%, 近亲好感 +10", {"domain": 1, "fertility": 0.2, "stress_loss": 0.2, "kin_liked": 10}]]},
	"strategist": {"path": "martial", "name": "谋略家", "perks": [
		["出师有名", "宣战便宜一半", {"cb_cut": 0.5}],
		["打法", "常备兵伤害 +10%, 能多雇一支雇佣兵", {"reg_damage": 0.1, "mercs": 1}],
		["行军", "行军快 15%", {"march": 0.15}],
		["造器械", "坐船快 30%, 攻城快 15%", {"sail": 0.3, "siege": 0.15}],
		["包抄", "常备兵克别人多克 25%", {"counter": 0.25}],
		["就地取粮", "在敌人地上往里走, 掉的兵少一半", {"supply": 0.5}],
		["撤得走", "打输了, 被追死的兵少 20%", {"retreat": 0.2}],
		["挖墙脚", "攻城快 30%", {"siege": 0.3}],
		["谋略家", "打赢了多追死 25% 的兵, 从船上下来打仗不吃亏", {"chase": 0.25, "landing": 1}]]},
	"overseer": {"path": "martial", "name": "镇守", "perks": [
		["立规矩", "平常的恐惧 +15", {"dread_base": 15}],
		["守土", "在自己地上防守, 优势 +3", {"home_advantage": 3}],
		["整军", "元帅整顿军队的本事 +20%", {"task_organize": 0.2}],
		["高墙", "直辖领地的城墙 +1 级", {"fort": 1}],
		["铁腕", "恐惧涨得多 20%, 派系的力量要多两成才敢闹", {"dread_gain": 0.2, "faction_need": 0.2}],
		["边地", "直辖领地的税 +5%", {"tax": 0.05}],
		["兵源", "兵补得快一倍", {"refill": 1.0}],
		["说了算", "直辖上限 +1", {"domain": 1}],
		["镇守", "民心 +5", {"mood": 5}]]},
	"gallant": {"path": "martial", "name": "勇武", "perks": [
		["身先士卒", "武力 +4, 带兵时被抓、战死的机会少一半", {"prowess": 4, "safe": 0.5}],
		["讨人喜欢", "勾引成的机会 +15%", {"seduce": 15}],
		["好勇斗狠", "骑士厉害 50%", {"knight_power": 0.5}],
		["好人家", "给家里人说亲, 对方更肯 +50", {"match": 50}],
		["不退", "打仗优势 +3", {"advantage_army": 3}],
		["亲兵", "骑士多 2 个, 多 10% 的机会挡住暗杀", {"knights": 2, "block": 0.1}],
		["恩爱", "配偶好感 +50, 骑士厉害 25%", {"spouse_liked": 50, "knight_power": 0.25}],
		["好说话", "对方更肯讲和, 花钱求和便宜 20%", {"truce_talk": 0.2}],
		["勇武", "威望涨得快 20%", {"prestige_rate": 0.2}]]},
	"avaricious": {"path": "stewardship", "name": "敛财", "perks": [
		["把柄换钱", "能拿把柄跟人要钱", {"hook_gold": 1}],
		["贡金", "封臣交的税 +10%", {"vassal_tax": 0.1}],
		["发战争财", "打仗时收入 +10%", {"war_gold": 0.1}],
		["这是我的", "能勒索封臣", {"extort": 1}],
		["记细账", "管家收税的本事 +25%", {"task_taxes": 0.25}],
		["兵不敢多要", "平常的恐惧 +15; 每点恐惧, 养兵少花 0.3%", {"dread_base": 15, "dread_upkeep": 0.003}],
		["越急越会赚", "每档压力收入 +10%", {"stress_gold": 0.1}],
		["什么都能卖", "直辖领地的税 +5%, 能卖小头衔", {"tax": 0.05, "sell": 1}],
		["敛财", "直辖领地的税 +15%", {"tax": 0.15}]]},
	"architect": {"path": "stewardship", "name": "建筑师", "perks": [
		["开荒", "盖村庄、庄园便宜 25%, 直辖领地的税 +5%", {"rural_cut": 0.25, "tax": 0.05}],
		["好木匠", "盖区和楼便宜 15%", {"build_cut": 0.15}],
		["会算账", "管家收税的本事 +25%", {"task_taxes": 0.25}],
		["赶工", "盖东西快 20%", {"build_fast": 0.2}],
		["加固", "城墙 +1 级, 守军 +20%, 能花钱买停战", {"fort": 1, "garrison": 0.2, "buy_truce": 1}],
		["都城气派", "都城的繁荣自己涨得快三倍", {"capital_prosper": 2.0}],
		["满仓", "直辖领地的粮食 +20%, 聚落长得快 50%", {"food": 0.2, "grow": 0.5}],
		["分心有术", "直辖上限 +1, 民心 +5", {"domain": 1, "mood": 5}],
		["建筑师", "盖区和楼便宜 10%", {"build_cut": 0.1}]]},
	"administrator": {"path": "stewardship", "name": "当家", "perks": [
		["量才用人", "宫廷里的人好感 +10, 职位合适程度 +10", {"court_liked": 10, "fit": 10}],
		["忠心", "首相办内政的本事 +25%, 总管不要工资", {"task_domestic": 0.25, "seneschal_free": 1}],
		["多征兵", "直辖领地的兵 +10%, 封臣交的兵 +20%", {"levy": 0.1, "vassal_levy": 0.2}],
		["好相处", "封臣好感 +5", {"vassal_liked": 5}],
		["宽厚", "暴政每月多降 0.15", {"tyranny_decay": 0.15}],
		["有赏", "大臣好感 +10, 宫廷的工资减半", {"council_liked": 10, "wage_cut": 0.5}],
		["守规矩", "封臣很少闹独立", {"loyal": 1}],
		["与有荣焉", "议会里有实力的封臣多交 10% 的税、15% 的兵", {"seat_tax": 0.1, "seat_levy": 0.15}],
		["当家", "封臣好感 +5", {"vassal_liked": 5}]]},
	"schemer": {"path": "intrigue", "name": "谋士", "perks": [
		["造把柄", "能给人造一个弱把柄", {"make_hook": 1}],
		["打听", "密探头子打探秘密的本事 +25%", {"task_secrets": 0.25}],
		["暗影", "头 10 个月不会走漏, 密探头子破坏阴谋的本事 +50%", {"grace": 4, "task_disrupt": 0.5}],
		["快手", "暗杀攒一次机会快 5 天", {"murder_days": 5}],
		["绑架", "能绑架人", {"abduct": 1}],
		["防着", "别人害你, 成的机会 -25%", {"guarded": 25}],
		["办得利落", "暗杀、绑架成的机会 +15%", {"hostile": 15}],
		["两手准备", "能同时暗杀 (绑架) 两个人", {"twice": 1}],
		["谋士", "保密 +15, 拉拢、交朋友、勾引快 20 天", {"secrecy": 15, "personal_days": 20}]]},
	"seducer": {"path": "intrigue", "name": "风流", "perks": [
		["多子", "生育 +30%", {"fertility": 0.3}],
		["会来事", "勾引快 20 天", {"seduce_days": 20}],
		["放得开", "对方结了婚, 机会也不减", {"seduce_married": 1}],
		["近水楼台", "勾引你国家里的人, 机会 +20%", {"seduce_home": 20}],
		["不看身份", "对方身份比你高, 机会也不减", {"seduce_rank": 1}],
		["全身而退", "勾引没成也没有坏处", {"seduce_safe": 1}],
		["替你挡刀", "你被暗杀时, 一半机会是情人替你死", {"martyr": 0.5}],
		["老手", "勾引成的机会 +20%", {"seduce": 20}],
		["风流", "生育 +20%, 异性好感 +20", {"fertility": 0.2, "charm": 20}]]},
	"torturer": {"path": "intrigue", "name": "酷吏", "perks": [
		["看透人", "用刑以后一半机会密谋或武力 +1, 各最多 5", {"dark": 1}],
		["吓人", "恐惧涨得多 30%", {"dread_gain": 0.3}],
		["心安理得", "处置犯人涨的压力少一半", {"cruel_calm": 0.5}],
		["越乱越狠", "每档压力军事、密谋 +4, 武力 +6", {"chaos": 1}],
		["恶名", "每点暴政, 恐惧涨得多 0.5%", {"malice": 0.005}],
		["怕才肯交", "直辖上限 +1; 怕你的封臣多交 15% 的税和兵, 吓坏的多交 30%", {"domain": 1, "fear_tax": 0.15}],
		["忘不掉", "恐惧不会掉", {"dread_keep": 1}],
		["抓得住", "关大牢抓到的机会 +30%", {"arrest": 0.3}],
		["酷吏", "直辖领地的兵 +10%, 恐惧涨得多 50%", {"levy": 0.1, "dread_gain": 0.5}]]},
	"body": {"path": "learning", "name": "养生", "perks": [
		["懂医术", "伤好得快 50%, 医生合适程度 +20", {"heal": 0.5, "physician_fit": 20}],
		["想得开", "压力涨得少 20%", {"stress_gain": -0.2}],
		["清心寡欲", "能守贞", {"celibacy": 1}],
		["勤洗手", "你和家里人健康 +0.1", {"house_care": 0.1}],
		["撑得住", "压力太大崩溃, 要多隔三年", {"break_years": 3}],
		["知天命", "寿数到了, 提前一年知道", {"foretold": 1}],
		["铁打的", "健康 +0.25", {"health": 0.25}],
		["身体好", "健康 +0.25", {"health": 0.25}],
		["养生", "生育 +20%, 压力涨得少 20%", {"fertility": 0.2, "stress_gain": -0.2}]]},
	"scholar": {"path": "learning", "name": "学者", "perks": [
		["会教人", "教孩子的时候, 你的本事当作多 3", {"teach": 3}],
		["见识广", "别的文化的人好感 +10", {"culture_liked": 10}],
		["会种地", "民心 +5, 直辖领地的税 +5%", {"mood": 5, "tax": 0.05}],
		["不认死理", "别的教派的人好感 +15, 改信便宜 75%", {"faith_liked": 15, "convert_cut": 0.75}],
		["爱琢磨", "每月经验多 10%", {"xp": 0.1}],
		["同道", "威望每满 200, 学识 +1, 最多 3", {"fame_learning": 1}],
		["引经据典", "能求教会认下一块地的宣称", {"beseech": 1}],
		["边干边学", "每样本事加上管这一样的大臣的一成", {"council_skill": 0.1}],
		["学者", "拉拢、交朋友、勾引、造把柄成的机会 +10%", {"personal": 10}]]},
	"theologian": {"path": "learning", "name": "神学", "perks": [
		["敬神", "修士好感 +5, 每月虔诚 +0.5", {"clergy_liked": 5, "piety": 0.5}],
		["传教士", "传教快 25%", {"mission": 0.25}],
		["教规", "宫廷牧师办宗教关系的本事 +20%", {"task_relations": 0.2}],
		["圣像", "传教不会因为当地人跟你不一样变慢", {"mission_steady": 1}],
		["政教一家", "宫廷牧师好感 +25", {"chaplain_liked": 25}],
		["先知", "立新教派便宜 25%", {"rite_cut": 0.25}],
		["心里亮堂", "心安 +15", {"serenity": 15}],
		["护教", "同教派的封臣好感 +10, 虔诚涨得快 10%", {"flock_liked": 10, "piety_rate": 0.1}],
		["神学", "直辖上限 +1, 虔诚涨得快 10%", {"domain": 1, "piety_rate": 0.1}]]},
	"inspector": {"path": "wander", "name": "巡查官", "perks": [
		["熟悉地形", "在走过的地方作战, 兵的伤害 +10%", {"known_ground": 0.1}],
		["查账", "巡查花费减半, 有矿的直辖领地税 +10%", {"inspect_cut": 0.5, "mine_tax": 0.1}],
		["问农事", "直辖沃野和平原的税 +5%, 巡查能带孩子", {"field_tax": 0.05, "ward_trip": 1}],
		["修水渠", "直辖领地繁荣涨得快 10%", {"prosper_rate": 0.1}],
		["旅行日志", "每处新名胜多得 50 漫游经验", {"journal": 50}],
		["当庭断案", "怕你的封臣多交 20% 的税, 巡查多 10 点民心", {"judge": 0.2, "inspect_mood": 10}],
		["耳目", "同国阴谋保密 +10, 出门快 10%", {"local_secret": 10, "travel": 0.1}],
		["量地", "直辖上限 +1", {"domain": 1}],
		["巡查官", "巡查多 1 点繁荣", {"inspect_prosper": 1}]]},
	"traveler": {"path": "wander", "name": "旅人", "perks": [
		["识途", "路上危险 -10, 出门带人便宜 25%", {"road_safe": 10, "kit_cut": 0.25}],
		["讲故事", "每处新名胜多得 50 外交经验", {"tales_xp": 50}],
		["入乡随俗", "不同文化、不同教派的人好感各 +5", {"culture_liked": 5, "faith_liked": 5}],
		["教骑术", "孩子成年时武力 +2", {"kids_prowess": 2}],
		["沿途施惠", "走过的地民心 +20, 两年", {"road_mood": 20}],
		["同路人", "一起参加活动的人好感 +10, 三年", {"companion": 10}],
		["善谈", "外交 +2", {"diplomacy": 2}],
		["心旷神怡", "在外时压力多降 50%", {"road_calm": 0.5}],
		["旅人", "出门快 15%", {"travel": 0.15}]]},
	"voyager": {"path": "wander", "name": "远行者", "perks": [
		["安家", "封臣不太想闹派系, 民心 +5", {"calm_vassals": 10, "mood": 5}],
		["结识佣兵", "多雇一支雇佣兵, 雇佣便宜 15%", {"mercs": 1, "merc_cut": 0.15}],
		["访古", "学话快 250 天, 古战场多给 100 军事经验", {"tongue_days": 250, "battle_xp": 100}],
		["通译", "多学一门话", {"extra_tongue": 1}],
		["开眼界", "每处新名胜威望 +10, 压力 -5", {"sight_fame": 10, "sight_calm": 5}],
		["带回手艺", "每处新名胜给家乡 25 点繁荣进度", {"carry_home": 25}],
		["广结善缘", "别人对你好感 +5", {"liked": 5}],
		["精打细算", "出门带人便宜 20%", {"kit_cut": 0.2}],
		["远行者", "出门快 10%, 路上危险 -5", {"travel": 0.1, "road_safe": 5}]]},
}

## 史料: 阿塞尔写阿尔弗雷德打仗、生病的时候还在学, 开局就让他学
const HISTORY := {"alfred": "scholarship"}
const KID_ORDER := ["diplomacy", "martial", "stewardship", "intrigue", "learning"]

# ---- 朋友 ----
const FRIEND_OPINION := 60
const FRIEND_DAYS := 90.0        # 90 天 - 外交每点 2 天, 最少 30 天 (我们定的, 跟拉拢一样)
const FRIEND_FAIL := -10
const FRIEND_GRIEF := 20.0
const FRIENDS_COUNT := 5

# ---- 造把柄 (照三代: 诚实、公正 +40 压力, 仁慈 +20) ----
const HOOK_DAYS := 120.0
const HOOK_STRESS := {"honest": 40.0, "just": 40.0, "compassionate": 20.0}
const HOOK_FAIL := -15

# ---- 单独结盟、买停战 (照三代, 数字我们定的) ----
const PACT_NEED := 0
const TRUCE_GOLD := 30.0

# ---- 弄钱、守贞、求宣称 ----
const EXTORT_YEARS := 5
const EXTORT_MONTHS := 6.0       # 勒索封臣: 每个封臣半年的收入
const EXTORT_TYRANNY := 15.0
const EXTORT_OPINION := -15
const SELL_YEARS := 5
const SELL_GOLD := 40.0
const SELL_PRESTIGE := 40.0
const BESEECH_PIETY := 150.0
const BESEECH_YEARS := 10
const HOOK_GOLD := {true: 60.0, false: 25.0}
const CELIBATE_PIETY := 0.5
const FORETOLD_DAYS := 365

static var off := false          # 测试用: 新开的世界不给技能, 每月也不涨 (量前几块的数字时, 不让技能掺进来)

var w: World
var rng := RandomNumberGenerator.new()   # 自己的随机数, 不打乱别处的
var pacts: Array = []            # 单独结的盟: [{a, b}] 两个国王的 id


func _init(p_world: World) -> void:
	w = p_world


# ---- 技能树 ----

static func perk_id(tree: String, i: int) -> String:
	return "%s%d" % [tree, i]


static func perk_tree(id: String) -> String:
	return id.left(id.length() - 1)


static func perk_index(id: String) -> int:
	return int(id.right(1))


static func perk(id: String) -> Array:
	return TREES[perk_tree(id)].perks[perk_index(id)]


## 写给人看的好处 (第九项带上特点加的本事)
static func perk_text(id: String) -> String:
	var bits := [perk(id)[1]]
	if perk_index(id) == NEEDS.size() - 1:
		var info := Traits.get_trait("life_" + perk_tree(id))
		for s in info.get("skills", {}):
			bits.append("%s %+d" % [Traits.skill_info(s).name, int(info.skills[s])])
		if info.has("health"):
			bits.append("健康 %+.1f" % float(info.health))
	return ", ".join(bits)


static func trees_of(path: String) -> Array:
	return TREES.keys().filter(func(t: String) -> bool: return TREES[t].path == path)


static func ways_of(path: String) -> Array:
	return WAYS.keys().filter(func(x: String) -> bool: return WAYS[x].path == path)


static func path_name(path: String) -> String:
	return "漫游" if path == "wander" else Traits.skill_info(path).name


static func path_of(p: Person) -> String:
	return WAYS[p.way].path if WAYS.has(p.way) else ""


static func learned(p: Person, tree: String) -> int:
	return p.perks.filter(func(id: String) -> bool: return perk_tree(id) == tree).size()


## 「威望每满 200」算几份
static func fame(p: Person) -> int:
	return clampi(int(p.prestige / FAME_STEP), 0, FAME_MAX)


## 还有几点能用在这个方向上 (any: 按年纪补的, 哪个方向都能用)
static func points(p: Person, path: String) -> int:
	return int(p.points.get(path, 0)) + int(p.points.get("any", 0))


static func total_points(p: Person) -> int:
	var n := 0
	for k in p.points:
		n += int(p.points[k])
	return n


# ---- 谁在学 ----

func learns(p: Person) -> bool:
	return p.alive and p.adult(w.today) and (p.id == w.player or w.is_landed(p) or HISTORY.has(p.id))


## 这个岁数该有几项
static func by_age(age: int) -> int:
	return 0 if age < FIRST_AGE else mini(MOST, 1 + (age - FIRST_AGE) / PER_AGE)


## 每月涨多少经验: {total, parts}
func xp_gain(p: Person) -> Dictionary:
	var parts := [["每月", XP]]
	var path := path_of(p)
	if not p.education.is_empty() and p.education.skill == path and int(p.education.level) > 0:
		parts.append([Traits.education_name(p.education), XP * EDU_XP * int(p.education.level)])
	for t in p.congenital():
		if t.begins_with("intellect_"):
			var lv := int(t.right(1)) * (1 if t.contains("good") else -1)
			parts.append([Traits.get_trait(t).name, XP * SMART_XP * lv])
	if p.mod("xp") != 0.0:
		parts.append(["爱琢磨", XP * p.mod("xp")])
	if p.mod("xp_" + path) != 0.0:
		parts.append(["传承", XP * p.mod("xp_" + path)])
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": total, "parts": parts}


# ---- 重点 ----

func way_problem(p: Person, way: String) -> String:
	if not p.adult(w.today):
		return "还没成年"
	if p.way == way:
		return "你就在学这个"
	if p.way != "" and p.way_day + CHANGE_YEARS * GameDate.YEAR_DAYS > w.today:
		return "到 %d 年才能换" % GameDate.from_day(p.way_day + CHANGE_YEARS * GameDate.YEAR_DAYS)[0]
	return ""


func set_way(p: Person, way: String, day: int) -> Dictionary:
	var why := way_problem(p, way)
	if why != "":
		return {"ok": false, "text": why}
	p.way = way
	p.way_day = day
	refresh(p)
	return {"ok": true, "text": "重点是「%s」: %s" % [WAYS[way].name, WAYS[way].desc]}


# ---- 学一项 ----

func perk_problem(p: Person, id: String) -> String:
	if p.perks.has(id):
		return "学过了"
	for n in NEEDS[perk_index(id)]:
		if not p.perks.has(perk_id(perk_tree(id), n)):
			return "要先学「%s」" % TREES[perk_tree(id)].perks[n][0]
	if points(p, TREES[perk_tree(id)].path) < 1:
		return "还没攒够经验"
	return ""


func learn(p: Person, id: String) -> Dictionary:
	var why := perk_problem(p, id)
	if why != "":
		return {"ok": false, "text": why}
	var path: String = TREES[perk_tree(id)].path
	var from := path if int(p.points.get(path, 0)) > 0 else "any"
	p.points[from] = int(p.points[from]) - 1
	_add_perk(p, id)
	refresh(p)
	return {"ok": true, "text": "学会了「%s」: %s" % [perk(id)[0], perk_text(id)]}


func _add_perk(p: Person, id: String) -> void:
	p.perks.append(id)
	if perk_index(id) == NEEDS.size() - 1 and not p.traits.has("life_" + perk_tree(id)):
		p.traits.append("life_" + perk_tree(id))


func reset_problem(p: Person) -> String:
	if p.perks_reset:
		return "一辈子只能重来一次"
	if p.perks.is_empty():
		return "还没学过"
	return ""


## 洗掉重学: 学过的都退成点数
func reset(p: Person) -> Dictionary:
	var why := reset_problem(p)
	if why != "":
		return {"ok": false, "text": why}
	p.perks_reset = true
	var n := p.perks.size()
	for id in p.perks:
		var path: String = TREES[perk_tree(id)].path
		p.points[path] = int(p.points.get(path, 0)) + 1
		p.traits.erase("life_" + perk_tree(id))
	p.perks = []
	refresh(p)
	p.add_stress(RESET_STRESS)
	return {"ok": true, "text": "%d 项都洗掉了, 压力 +%d" % [n, int(p.stress_gain(RESET_STRESS))]}


# ---- 好处加总 ----

func refresh(p: Person) -> void:
	var m := {}
	var sk := {}
	if WAYS.has(p.way):
		_sum(WAYS[p.way].mods, "重点「%s」" % WAYS[p.way].name, m, sk)
	for id in p.perks:
		_sum(perk(id)[2], perk(id)[0], m, sk)
	if learns(p):
		w.cultures.give(p, m, sk)  # 文化的精神、传统、发明 (第 14 块)
	w.dynasties.give(p, m, sk)  # 王朝的传承 (第 16 块)
	p.mods = m
	if m.has("fame_diplomacy") and fame(p) > 0:
		_skill(sk, "diplomacy", "众望所归", fame(p))
	if m.has("fame_learning") and fame(p) > 0:
		_skill(sk, "learning", "同道", fame(p))
	if m.has("ally_skill") and p.realm != "" and w.realms.has(p.realm):
		_skill(sk, "diplomacy", "盟国", mini(5, w.allies(p.realm).size()))
	if m.has("friend_skill"):
		for q in friends_of(p).slice(0, FRIENDS_COUNT):
			_skill(sk, _best_skill(q), "朋友%s" % q.name, int(m.friend_skill))
	if m.has("kid_skill"):
		var kids := w.children_of(p).filter(func(c: Person) -> bool: return c.alive)
		for i in mini(KID_ORDER.size(), kids.size()):
			_skill(sk, KID_ORDER[i], "孩子%s" % kids[i].name, 1)
	if m.has("council_skill") and w.council != null:
		for seat in Councils.SEATS:
			var q := w.council.member(p, seat)
			if q != null:
				var s: String = Councils.SEAT_INFO[seat].skill
				_skill(sk, s, "跟%s学" % w.council.seat_name(p, seat), int(q.skill(s, w.today) * float(m.council_skill)))
	if p.celibate:
		m.piety = float(m.get("piety", 0.0)) + CELIBATE_PIETY
	p.life_skills = sk


static func _sum(mods: Dictionary, label: String, m: Dictionary, sk: Dictionary) -> void:
	for k in mods:
		if Traits.SKILLS.has(k):
			_skill(sk, k, label, int(mods[k]))
		else:
			m[k] = float(m.get(k, 0.0)) + float(mods[k])


static func _skill(sk: Dictionary, skill: String, label: String, v: int) -> void:
	if v == 0:
		return
	if not sk.has(skill):
		sk[skill] = []
	sk[skill].append([label, v])


## 这个人最好的一样本事 (不看技能带来的, 免得两个朋友互相加)
static func _best_skill(q: Person) -> String:
	var best: String = Traits.SKILLS[0]
	for s in Traits.SKILLS:
		if int(q.base_skills.get(s, 0)) > int(q.base_skills.get(best, 0)):
			best = s
	return best


# ---- 开始学 ----

## 开局: 有领地的大人 (和史料里爱学的人) 按年纪学好
func setup() -> void:
	if off:
		return
	for p in w.living.values():
		if learns(p):
			begin(p)


## 第一次开始学: 按年纪补。电脑的人自己学好, 玩家拿到点数自己挑
func begin(p: Person) -> void:
	if p.life_begun:
		return
	p.life_begun = true
	var n := by_age(p.age(w.today))
	if n > 0:
		p.points["any"] = int(p.points.get("any", 0)) + n
	if p.id != w.player:
		if p.way == "":
			p.way = pick_way(p)
			p.way_day = w.today
		_ai_learn(p)
	refresh(p)


## 玩家选了这个人: 开局替他学好的退成点数, 重点也能重新挑
func hand_over(p: Person) -> void:
	if off or w.today != w.start_day or not p.life_begun:
		return
	p.points = {"any": p.perks.size()}
	for id in p.perks:
		p.traits.erase("life_" + perk_tree(id))
	p.perks = []
	p.way = ""
	refresh(p)


## 电脑挑重点: 照教育, 看性格
func pick_way(p: Person) -> String:
	if HISTORY.has(p.id):
		return HISTORY[p.id]
	var path: String = p.education.skill if not p.education.is_empty() and PATHS.has(p.education.skill) else PATHS[absi(hash(p.id + str(w.name_seed))) % PATHS.size()]
	# 受教育的五种方向以外, 也有爱远游的领主。
	if absi(hash("wander" + p.id + str(w.name_seed))) % 10 == 0:
		path = "wander"
	var list := ways_of(path)
	for t in [["zealous", "theology"], ["ambitious", "dignity"], ["gregarious", "family"], ["brave", "chivalry"], ["wrathful", "authority"], ["greedy", "wealth"],
			["just", "duty"], ["sadistic", "threat"], ["deceitful", "cunning"], ["lustful", "temptation"], ["temperate", "medicine"]]:
		if p.has_trait(t[0]) and list.has(t[1]):
			return t[1]
	return list[absi(hash(p.id + str(w.name_seed) + "way")) % list.size()]


## 电脑学技能: 先学完一棵再学下一棵 (照三代)
func _ai_learn(p: Person) -> void:
	while total_points(p) > 0:
		var pick := _ai_pick(p, path_of(p))
		if pick == "":
			for path in PATHS:
				if int(p.points.get(path, 0)) > 0:
					pick = _ai_pick(p, path)
					if pick != "":
						break
		if pick == "":
			return
		learn(p, pick)


func _ai_pick(p: Person, path: String) -> String:
	var trees := trees_of(path)
	var start := absi(hash(p.id + str(w.name_seed) + "tree"))
	var best := ""
	var most := -1
	for i in trees.size():
		var t: String = trees[(start + i) % trees.size()]
		var n := learned(p, t)
		if n < NEEDS.size() and n > most:
			best = t
			most = n
	if best == "" or points(p, path) < 1:
		return ""
	for i in NEEDS.size():
		var id := perk_id(best, i)
		if perk_problem(p, id) == "":
			return id
	return ""


# ---- 朋友 ----

func friends_of(p: Person) -> Array:
	return p.friends.filter(func(id: String) -> bool: return w.people.has(id) and w.people[id].alive).map(func(id: String) -> Person: return w.people[id])


func befriend(a: Person, b: Person, why := "来往渐密") -> void:
	w.bonds.make_friends(a, b, why)


## 能不能交朋友、造把柄、绑架 (空 = 能; 别的条件在 Intrigue.start_problem)
func scheme_problem(p: Person, t: Person, kind: String) -> String:
	match kind:
		"friend":
			if p.mod("befriend") == 0.0:
				return "要先学「交朋友」"
			if p.friends.has(t.id):
				return "已经是朋友了"
			if p.rivals.has(t.id):
				return "须先化解旧怨"
			if not t.adult(w.today):
				return "他还没成年"
			if p.scheme_blocked.has("friend:" + t.id):
				return "试过没成, 不能再试了"
		"hook":
			if p.mod("make_hook") == 0.0:
				return "要先学「造把柄」"
			if not t.adult(w.today):
				return "他还没成年"
			if not w.intrigue.hook_on(p, t).is_empty():
				return "已经攥着他的把柄了"
			if p.scheme_blocked.has("hook:" + t.id):
				return "试过没成, 他防着你"
		"abduct":
			if p.mod("abduct") == 0.0:
				return "要先学「绑架」"
			if t.age(w.today) < ABDUCT_AGE:
				return "他还没满 %d 岁" % ABDUCT_AGE
			if t.prisoner_of != "":
				return "他关在大牢里"
			if w.warfare.hostile(p.id, t.id):
				return "正在跟他打仗, 他防得严"
			if p.friends.has(t.id) or w.wives_of(p).has(t):
				return "他是你的%s" % ("朋友" if p.friends.has(t.id) else "配偶")
			if p.realm != "" and t.hostage_of == p.realm:
				return "人质不能害"
	return ""


func scheme_days(p: Person, kind: String) -> float:
	if kind == "friend":
		return maxf(20.0, maxf(Schemes.SWAY_MIN, FRIEND_DAYS - 2.0 * p.skill("diplomacy", w.today)) - p.mod("friend_days") - p.mod("personal_days"))
	return maxf(30.0, HOOK_DAYS - 2.0 * p.skill("intrigue", w.today))


## 成的机会: {total, parts}
func scheme_chance(p: Person, t: Person, kind: String) -> Dictionary:
	var sk := "diplomacy" if kind == "friend" else "intrigue"
	var v := p.skill(sk, w.today)
	var parts := [["本来", 40.0 if kind == "friend" else 30.0], ["你的%s %d" % [Traits.skill_info(sk).name, v], v * 2.0]]
	if kind == "friend":
		var o: int = t.opinion_of(p).total
		if o != 0:
			parts.append(["他对你的好感 %+d" % o, o / 2.0])
	else:
		var ti := t.skill("intrigue", w.today)
		if ti > 0:
			parts.append(["%s的密谋 %d" % [t.name, ti], -float(ti)])
	parts.append_array(personal_parts(p, t))
	var total := 0.0
	for x in parts:
		total += float(x[1])
	return {"total": clampf(total, 5.0, 95.0), "parts": parts}


## 拉拢、交朋友、勾引、造把柄都有的加成
func personal_parts(p: Person, t: Person) -> Array:
	var parts := []
	if p.mod("personal") != 0.0:
		parts.append(["学者", p.mod("personal")])
	if p.mod("kin_scheme") != 0.0 and is_kin(p, t):
		parts.append(["血浓于水", p.mod("kin_scheme")])
	if w.dynasties.tie_level(p.house, t.house) >= 2:
		parts.append(["两家交好", Dynasties.TIE_SCHEME])
	return parts


static func is_kin(a: Person, b: Person) -> bool:
	return b.id in [a.father, a.mother, a.spouse] or a.id in [b.father, b.mother] or a.secondary.has(b.id) or b.secondary.has(a.id) \
			or (a.father != "" and a.father == b.father) or (a.mother != "" and a.mother == b.mother)


## 交朋友、造把柄见分晓
func finish(p: Person, t: Person, kind: String, day: int, events: Array) -> void:
	var ok: bool = rng.randf() * 100.0 < float(scheme_chance(p, t, kind).total)
	if kind == "friend" and p.rivals.has(t.id):
		ok = false
	if ok and kind == "friend":
		befriend(p, t, "经常通信，终于交心")
	elif ok:
		p.hooks[t.id] = {"strong": false, "used": -100000, "secret": ["", "", 0], "until": day + Love.WEAK_HOOK_YEARS * GameDate.YEAR_DAYS}
	else:
		p.scheme_blocked.append("%s:%s" % [kind, t.id])
		t.remember(p.id, "跟我套近乎" if kind == "friend" else "想抓我的把柄", FRIEND_FAIL if kind == "friend" else HOOK_FAIL, day + 5 * GameDate.YEAR_DAYS, true)
	events.append({"type": "life_scheme", "kind": kind, "owner": p.id, "target": t.id, "ok": ok, "day": day})


func on_death(p: Person) -> void:
	for q in friends_of(p):
		q.friends.erase(p.id)
		q.add_stress(FRIEND_GRIEF)
	p.friends = []
	pacts = pacts.filter(func(x: Dictionary) -> bool: return x.a != p.id and x.b != p.id)


# ---- 单独结盟、买停战 ----

func pact_problem(p: Person, t: Person) -> String:
	if p.realm == "" or t.realm == "":
		return "要两个国王"
	if w.allies(p.realm).has(t.realm):
		return "已经是同盟了"
	if pacts.any(func(x: Dictionary) -> bool: return x.a == p.id):
		return "已经单独结了一个盟"
	if w.warfare.hostile(p.id, t.id):
		return "正在跟他打仗"
	if p.prisoner_of != "" or t.prisoner_of != "":
		return "有人关在大牢里"
	return ""


## 他肯不肯结盟: {total, parts}, 大于 0 就肯
func pact_accept(p: Person, t: Person) -> Dictionary:
	var parts := [["没有亲戚关系", -25]]
	var o: int = t.opinion_of(p).total
	if o != 0:
		parts.append(["他对你的好感 %+d" % o, o])
	if Rites.apart(p.own_rite(), t.own_rite()):
		parts.append(["信仰不同", -20])
	var ratio: float = w.warfare.strength(p) / maxf(1.0, w.warfare.strength(t))
	if ratio >= 1.5:
		parts.append(["你比他强", 15])
	elif ratio < 0.5:
		parts.append(["你比他弱得多", -15])
	var total := 0
	for x in parts:
		total += int(x[1])
	return {"total": total, "parts": parts}


func make_pact(p: Person, t: Person, day: int, events: Array) -> Dictionary:
	var why := pact_problem(p, t)
	if why != "":
		return {"ok": false, "text": why}
	if pact_accept(p, t).total <= PACT_NEED:
		return {"ok": false, "text": "%s不肯" % t.name}
	return seal(p, t, day, events)


## 说定了, 结盟
func seal(p: Person, t: Person, day: int, events: Array) -> Dictionary:
	pacts.append({"a": p.id, "b": t.id})
	refresh(p)
	events.append({"type": "pact", "a": p.id, "b": t.id, "day": day})
	return {"ok": true, "text": "跟%s结了盟" % w.realm_name(t.realm)}


## 单独结的盟里, 这个国家的盟国
func pact_allies(realm_id: String) -> Array:
	var out := []
	var id: String = w.realms[realm_id].get("ruler_id", "") if w.realms.has(realm_id) else ""
	for x in pacts:
		if x.a != id and x.b != id:
			continue
		var other: Person = w.people.get(x.b if x.a == id else x.a)
		if other != null and other.alive and other.realm != "" and other.realm != realm_id and not out.has(other.realm):
			out.append(other.realm)
	return out


func truce_price(p: Person, t: Person) -> int:
	return int((TRUCE_GOLD + w.income(p).gold * 3.0) * (1.0 - p.mod("truce_talk")) * clampf(w.warfare.strength(t) / maxf(1.0, w.warfare.strength(p)), 0.5, 2.0))


func truce_problem(p: Person, t: Person) -> String:
	if p.realm == "" or t.realm == "":
		return "要两个国王"
	if w.warfare.hostile(p.id, t.id):
		return "正在跟他打仗"
	if w.warfare.truce_until(p.realm, t.realm) > w.today:
		return "到 %d 年都停战" % GameDate.from_day(w.warfare.truce_until(p.realm, t.realm))[0]
	if t.opinion_of(p).total < -50:
		return "他太恨你了, 不肯"
	if p.gold < truce_price(p, t):
		return "钱不够 (有 %d, 要 %d)" % [int(p.gold), truce_price(p, t)]
	return ""


func buy_truce(p: Person, t: Person, day: int) -> Dictionary:
	var why := truce_problem(p, t)
	if why != "":
		return {"ok": false, "text": why}
	var cost := truce_price(p, t)
	p.gold -= cost
	t.gold += cost
	w.warfare.set_truce(p.realm, t.realm, day + War.TRUCE_YEARS * GameDate.YEAR_DAYS)
	return {"ok": true, "text": "花 %d 金币, 跟%s停战 %d 年" % [cost, w.realm_name(t.realm), War.TRUCE_YEARS]}


# ---- 弄钱 ----

func hook_gold(p: Person, t: Person) -> int:
	return int(minf(HOOK_GOLD[bool(w.intrigue.hook_on(p, t).get("strong", false))], maxf(0.0, t.gold)))


func cash_hook(p: Person, t: Person, day: int) -> Dictionary:
	var n := hook_gold(p, t)
	if n < 5:
		return {"ok": false, "text": "他没钱"}
	if not w.intrigue.use_hook(p, t, day):
		return {"ok": false, "text": "把柄现在不能用"}
	t.gold -= n
	p.gold += n
	return {"ok": true, "text": "%s给了你 %d 金币" % [t.name, n]}


func _ready_again(p: Person, key: String, years: int) -> bool:
	return int(p.decision_used.get(key, -100000)) + years * GameDate.YEAR_DAYS <= w.today


func extort_gold(p: Person) -> int:
	var n := 0.0
	for v in w.vassals_of(p):
		n += minf(maxf(0.0, v.gold), maxf(0.0, w.income(v).gold) * EXTORT_MONTHS)
	return int(n)


## 左下角「决议」里的几行 (照 Church.decisions 的样子)
func decisions(p: Person) -> Array:
	var rows := []
	if p.mod("extort") != 0.0 and not w.vassals_of(p).is_empty():
		var n := extort_gold(p)
		var why := "" if _ready_again(p, "extort", EXTORT_YEARS) else "五年内做过了"
		if why == "" and n < 5:
			why = "封臣们没钱"
		rows.append({"id": "life:extort", "name": "勒索封臣", "icon": "coins", "desc": "得 %d 金币, 暴政 +%d, 封臣好感 %d, 五年一次" % [n, int(EXTORT_TYRANNY), EXTORT_OPINION],
				"ok": why == "", "why": why, "harsh": true, "do": func(_ev: Array) -> Dictionary: return extort(p)})
	if p.mod("sell") != 0.0:
		var why := "" if _ready_again(p, "sell", SELL_YEARS) else "五年内做过了"
		if why == "" and p.prestige < SELL_PRESTIGE:
			why = "威望不够 (有 %d, 要 %d)" % [int(p.prestige), int(SELL_PRESTIGE)]
		rows.append({"id": "life:sell", "name": "卖小头衔", "icon": "coins", "desc": "得 %d 金币, 花 %d 威望, 五年一次" % [int(SELL_GOLD), int(SELL_PRESTIGE)],
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return sell(p)})
	if p.mod("beseech") != 0.0 and w.is_landed(p):
		var to: String = w.council.best_target(p, "fabricate")
		var why := "" if _ready_again(p, "beseech", BESEECH_YEARS) else "十年内做过了"
		if why == "" and to == "":
			why = "挨着你的地都有宣称了"
		if why == "" and p.piety < BESEECH_PIETY:
			why = "虔诚不够 (有 %d, 要 %d)" % [int(p.piety), int(BESEECH_PIETY)]
		rows.append({"id": "life:beseech", "name": "求教会认下宣称" if p.faith() == "christian" else "求神谕认下宣称", "icon": "quill",
				"desc": "花 %d 虔诚, 得到%s的宣称, 十年一次" % [int(BESEECH_PIETY), w.by_id[to].name if to != "" else "一块地"],
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return beseech(p, to)})
	if p.mod("celibacy") != 0.0 or p.celibate:
		rows.append({"id": "life:celibacy", "name": "不守贞了" if p.celibate else "守贞", "icon": "candle",
				"desc": "又能生孩子" if p.celibate else "不再生孩子, 每月虔诚 +%.1f, 压力涨得少 10%%" % CELIBATE_PIETY,
				"ok": true, "why": "", "harsh": not p.celibate, "do": func(_ev: Array) -> Dictionary: return toggle_celibacy(p)})
	return rows


func extort(p: Person) -> Dictionary:
	var n := 0.0
	for v in w.vassals_of(p):
		var pay := minf(maxf(0.0, v.gold), maxf(0.0, w.income(v).gold) * EXTORT_MONTHS)
		v.gold -= pay
		n += pay
		v.remember(p.id, "勒索过我", EXTORT_OPINION, w.today + 10 * GameDate.YEAR_DAYS, true)
	p.gold += n
	p.tyranny += EXTORT_TYRANNY
	p.decision_used["extort"] = w.today
	return {"ok": true, "text": "从封臣那里要来 %d 金币, 暴政 +%d" % [int(n), int(EXTORT_TYRANNY)]}


func sell(p: Person) -> Dictionary:
	p.gold += SELL_GOLD
	p.prestige -= SELL_PRESTIGE
	p.decision_used["sell"] = w.today
	return {"ok": true, "text": "卖了几个小头衔, 得 %d 金币, 丢 %d 威望" % [int(SELL_GOLD), int(SELL_PRESTIGE)]}


func beseech(p: Person, county: String) -> Dictionary:
	if county == "" or p.piety < BESEECH_PIETY:
		return {"ok": false, "text": "做不了"}
	p.piety -= BESEECH_PIETY
	p.claims.append("county:" + county)
	p.decision_used["beseech"] = w.today
	return {"ok": true, "text": "你有了%s的宣称, 可以拿来宣战了" % w.by_id[county].name}


func toggle_celibacy(p: Person) -> Dictionary:
	p.celibate = not p.celibate
	refresh(p)
	return {"ok": true, "text": "你守贞了" if p.celibate else "你不守贞了"}


# ---- 每个月 ----

func monthly(day: int, events: Array) -> void:
	if off:
		return
	for p in w.living.values():
		if not p.alive:
			continue
		if not learns(p):
			if not p.perks.is_empty() or p.way != "" or not p.friends.is_empty():
				refresh(p)
			continue
		begin(p)
		if p.way == "" and p.id != w.player:
			p.way = pick_way(p)
			p.way_day = day
		if p.way != "":
			_study(p, day, events)
		refresh(p)
		if p.id != w.player:
			_ai(p, day, events)


## 涨经验, 攒够了得一点
func _study(p: Person, day: int, events: Array) -> void:
	var path := path_of(p)
	add_xp(p, path, xp_gain(p).total, day, events)
	if p.id != w.player:
		_ai_learn(p)


func add_xp(p: Person, path: String, n: float, day: int, events: Array) -> void:
	if not PATHS.has(path):
		return  # 还没挑重点, 没地方攒
	p.xp[path] = float(p.xp.get(path, 0.0)) + n
	while float(p.xp[path]) >= NEED:
		p.xp[path] = float(p.xp[path]) - NEED
		p.points[path] = int(p.points.get(path, 0)) + 1
		if p.id == w.player:
			events.append({"type": "perk_point", "person": p.id, "path": path, "day": day})


## 电脑用新本事 (我们定的): 会交朋友的偶尔跟封臣、家里人交朋友; 会造把柄的对不听话的封臣造一个; 会单独结盟的国王找一个喜欢他的
func _ai(p: Person, day: int, events: Array) -> void:
	if p.prisoner_of != "" or p.mods.is_empty():
		return
	if p.mods.has("befriend") and rng.randf() < 1.0 / 48.0 and w.intrigue.scheme_of(p.id, "friend").is_empty():
		var pool: Array = (w.vassals_of(p) + w._close_family(p)).filter(func(q: Person) -> bool: return w.intrigue.start_problem(p, q, "friend") == "" and scheme_chance(p, q, "friend").total >= 50.0)
		if not pool.is_empty():
			w.intrigue.start(p, pool[rng.randi_range(0, pool.size() - 1)], "friend", day, events)
	if p.mods.has("make_hook") and rng.randf() < 1.0 / 60.0 and w.intrigue.scheme_of(p.id, "hook").is_empty() and not (p.has_trait("honest") or p.has_trait("just")):
		var pool: Array = w.vassals_of(p).filter(func(q: Person) -> bool: return q.opinion_of(p).total < 0 and w.intrigue.start_problem(p, q, "hook") == "")
		if not pool.is_empty():
			w.intrigue.start(p, pool[rng.randi_range(0, pool.size() - 1)], "hook", day, events)
	if p.mods.has("pact") and p.realm != "" and rng.randf() < 1.0 / 24.0:
		for rid in w.realm_order:
			if rid == p.realm or not w.realms.has(rid):
				continue
			var t := w.ruler(rid)
			if pact_problem(p, t) != "":
				continue
			if t.id == w.player:
				if p.opinion_of(t).total >= 20 and _ready_again(p, "pact_ask", 5):
					p.decision_used["pact_ask"] = day
					events.append({"type": "pact_ask", "owner": p.id, "target": t.id, "day": day})
					break
			elif pact_accept(p, t).total > PACT_NEED:
				make_pact(p, t, day, events)
				break
	if p.mods.has("extort") and p.gold < 0.0 and _ready_again(p, "extort", EXTORT_YEARS) and extort_gold(p) >= 10:
		extort(p)


# ---- 存档 ----

func to_save() -> Dictionary:
	return {"pacts": pacts, "seed": str(rng.seed), "state": str(rng.state)}


func from_save(d: Dictionary) -> void:
	pacts = d.get("pacts", [])
	if d.has("seed"):
		rng.seed = int(d.seed)
		rng.state = int(d.state)
	for p in w.living.values():
		if p.way != "" or not p.perks.is_empty() or p.celibate:
			refresh(p)
