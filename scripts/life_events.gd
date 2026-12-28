class_name LifeEvents
extends RefCounted
## 生活方式带来的随机事件 (第 12 块 v1.7): 学哪个方向就出哪个方向的, 做了多半涨经验。写法跟 StoryEvents 一样, 多一个 path (哪个方向)。
## 三代每个重点也有自己的事件, 百科没列全, 这些是我们自己写的。

const MONTHLY := 1.0 / 30.0     # 平均两年半一件

static var _defs: Array = []


static func defs() -> Array:
	if _defs.is_empty():
		_defs = [_envoy(), _feud(), _table(), _drill(), _veteran(), _beans(), _granary(), _mill(), _false_coin(),
			_curtain(), _letter(), _merchant(), _old_book(), _stars(), _herbs(), _ford(), _landmark(), _tide()]
	return _defs


static func _xp(c: Dictionary, n: float) -> void:
	var me: Person = c.me
	c.w.lifestyle.add_xp(me, Lifestyle.path_of(me), n, c.day, c.events)


static func _alone(c: Dictionary) -> bool:
	return c.w.is_landed(c.me)


## 一个办法: 说明写死的, 结果用 f 算
static func _way(label: String, tip: String, f: Callable, more := {}) -> Dictionary:
	var o := {"label": label, "tip": func(_c: Dictionary) -> String: return tip, "do": f}
	o.merge(more)
	return o


static func _event(id: String, path: String, title: String, text: String, options: Array, when := Callable()) -> Dictionary:
	return {"id": "life_" + id, "cat": "本事", "path": path, "weight": 10, "cooldown": 8, "title": title,
			"when": when if when.is_valid() else _alone, "text": func(_c: Dictionary) -> String: return text, "options": options}


# ---- 外交 ----

static func _envoy() -> Dictionary:
	return _event("envoy", "diplomacy", "远方来的使者", "一个使者从海那边来, 走了二十天, 鞋都磨穿了。他说他的主人想知道, 你是个什么样的人。", [
		_way("摆一桌好的, 陪他喝到半夜", "金钱 -15; 经验 +200, 威望 +10", func(c: Dictionary) -> String:
			c.me.gold -= 15.0
			c.me.prestige += 10.0
			_xp(c, 200.0)
			return "使者走的时候, 把你说的每一句话都记在了心里。", {"gold": 15, "stress": {"shy": 15, "gregarious": -10}}),
		_way("让首相去陪, 你在旁边听", "经验 +80", func(c: Dictionary) -> String:
			_xp(c, 80.0)
			return "你听了一晚上, 学会了什么话不能直说。"),
		_way("不见", "威望 -5", func(c: Dictionary) -> String:
			c.me.prestige -= 5.0
			return "使者第二天一早就走了。", {"stress": {"shy": -5}})])


static func _feud() -> Dictionary:
	return _event("feud", "diplomacy", "两家人来评理", "两家人为了一头牛打了三年。今天他们都站在你面前, 每家都带着十几个证人, 吵得谁也听不清谁。", [
		_way("一个一个听完", "经验 +200", func(c: Dictionary) -> String:
			_xp(c, 200.0)
			return "你听了四天。最后两家人一起把牛杀了, 请你吃了一顿。", {"stress": {"impatient": 15, "patient": -5}}),
		_way("牛归你, 都回去吧", "金钱 +5; 经验 +60", func(c: Dictionary) -> String:
			c.me.gold += 5.0
			_xp(c, 60.0)
			return "两家人头一回想到一块去了: 都骂你。", {"stress": {"just": 10}})])


static func _table() -> Dictionary:
	return _event("table", "diplomacy", "饭桌上", "收完庄稼, 各地的人都来你这里吃饭。一屋子人, 有的你叫不出名字。", [
		_way("挨个走过去, 问问他们家里", "经验 +150; 封臣好感 +5 (五年)", func(c: Dictionary) -> String:
			for v in c.w.vassals_of(c.me):
				StoryEvents._mem(v, c.me, "记得我家里的事", 5, 5, c.day)
			_xp(c, 150.0)
			return "你记住了三十个孩子的名字, 第二天忘了一半。", {"stress": {"shy": 15, "arrogant": 10}}),
		_way("坐在上面, 等他们来敬酒", "经验 +60, 威望 +10", func(c: Dictionary) -> String:
			c.me.prestige += 10.0
			_xp(c, 60.0)
			return "敬酒的人排到了门外。", {"stress": {"humble": 10}})])


# ---- 军事 ----

static func _drill() -> Dictionary:
	return _event("drill", "martial", "冬天练兵", "地冻硬了, 没有农活。年轻人在院子里拿木棍比划, 打得乱七八糟。", [
		_way("脱了斗篷, 自己下场教", "经验 +200; 一成会受伤", func(c: Dictionary) -> String:
			_xp(c, 200.0)
			if c.w.rng.randf() < 0.1:
				StoryEvents._cond(c.me, "练兵时扭了腰", -0.3, 6, c.day)
				return "你教得很好, 就是腰扭了。"
			return "到开春, 他们已经能站成一排不散了。", {"stress": {"lazy": 10}}),
		_way("叫元帅去教", "经验 +80", func(c: Dictionary) -> String:
			_xp(c, 80.0)
			return "元帅嗓门很大, 你在屋里都听得见。"),
		_way("让他们回家烤火", "封臣好感 +3 (三年)", func(c: Dictionary) -> String:
			for v in c.w.vassals_of(c.me):
				StoryEvents._mem(v, c.me, "体谅人", 3, 3, c.day)
			return "院子里安静了。", {"stress": {"compassionate": -5}})])


static func _veteran() -> Dictionary:
	return _event("veteran", "martial", "老兵的故事", "火堆边坐着一个少了两根手指的老兵。他说他年轻时打过七仗, 输了四仗, 输的那几仗学到的更多。", [
		_way("听他讲一晚上", "经验 +150", func(c: Dictionary) -> String:
			_xp(c, 150.0)
			return "你记住了一句: 逃跑的人, 都是从后排开始跑的。"),
		_way("给他一间屋子, 让他慢慢讲", "金钱 -15; 经验 +250", func(c: Dictionary) -> String:
			c.me.gold -= 15.0
			_xp(c, 250.0)
			return "他住到了夏天, 把七仗讲了三遍, 每遍都不一样。", {"gold": 15, "stress": {"greedy": 10}}),
		_way("早点睡", "什么都不变", func(_c: Dictionary) -> String:
			return "老兵接着讲, 讲给狗听。")])


static func _beans() -> Dictionary:
	return _event("beans", "martial", "拿豆子摆阵", "下雨天出不了门。你拿豆子当兵, 拿面包当山, 在桌上摆来摆去。", [
		_way("琢磨到半夜", "经验 +200, 压力 +10", func(c: Dictionary) -> String:
			c.me.add_stress(10.0)
			_xp(c, 200.0)
			return "你想通了一件事: 不要背着河打仗。"),
		_way("叫孩子们来一起玩", "经验 +100; 孩子好感 +10 (十年)", func(c: Dictionary) -> String:
			for k in StoryEvents._kids(c.w, c.me, 4, 15, c.day):
				StoryEvents._mem(k, c.me, "陪我玩", 10, 10, c.day)
			_xp(c, 100.0)
			return "孩子们赢了, 因为他们把你的豆子吃了。", {"show": func(c: Dictionary) -> bool: return not StoryEvents._kids(c.w, c.me, 4, 15, c.day).is_empty(), "stress": {"compassionate": -5}}),
		_way("把豆子收起来", "什么都不变", func(_c: Dictionary) -> String:
			return "晚饭吃豆子。")])


# ---- 管理 ----

static func _granary() -> Dictionary:
	return _event("granary", "stewardship", "数粮仓", "账上写着三百袋, 你走进去一看, 好像没有那么多。", [
		_way("一袋一袋数", "经验 +200, 金钱 +10", func(c: Dictionary) -> String:
			c.me.gold += 10.0
			_xp(c, 200.0)
			return "少了四十袋。看仓库的人都说是老鼠, 你说那老鼠要赔钱。", {"stress": {"lazy": 10, "diligent": -5}}),
		_way("叫管家去数", "经验 +80", func(c: Dictionary) -> String:
			_xp(c, 80.0)
			return "管家数了两天, 回来说: 三百袋, 一袋不少。你没说什么。"),
		_way("算了", "什么都不变", func(_c: Dictionary) -> String:
			return "你把门关上了。", {"stress": {"trusting": -5, "paranoid": 10}})])


static func _mill() -> Dictionary:
	return _event("mill", "stewardship", "河边的磨坊", "河边的水磨坏了, 村里人又得用手磨面。木匠说能修, 还能修得比以前大。", [
		_way("出钱修个大的", "金钱 -25; 三年里每月金钱 +0.6; 经验 +120", func(c: Dictionary) -> String:
			c.me.gold -= 25.0
			StoryEvents._boon(c.me, "水磨", 0.6, 36, c.day)
			_xp(c, 120.0)
			return "新水磨转起来, 半个村子都来看。", {"gold": 25, "stress": {"greedy": 5, "generous": -5}}),
		_way("让村里自己修", "经验 +60", func(c: Dictionary) -> String:
			_xp(c, 60.0)
			return "他们修了一年, 修好了一半。")])


static func _false_coin() -> Dictionary:
	return _event("false_coin", "stewardship", "假钱", "收税的人倒出一袋银币, 有几枚一咬就弯。有人在你的地上铸假钱。", [
		_way("查到底", "经验 +200, 威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5.0
			_xp(c, 200.0)
			return "查到一个铁匠。他说他只是想看看能不能做出来。", {"stress": {"just": -10}}),
		_way("把假的收上来重新铸", "金钱 -20; 经验 +150, 威望 +15", func(c: Dictionary) -> String:
			c.me.gold -= 20.0
			c.me.prestige += 15.0
			_xp(c, 150.0)
			return "新钱上铸了你的名字, 做生意的人都肯收。", {"gold": 20}),
		_way("装作没看见, 花出去", "金钱 +10", func(c: Dictionary) -> String:
			c.me.gold += 10.0
			return "别人也没看见。", {"stress": {"honest": 15, "just": 15, "deceitful": -5}})])


# ---- 密谋 ----

static func _curtain() -> Dictionary:
	return _event("curtain", "intrigue", "帘子后面", "你走到门口, 听见里面有人提到你的名字, 声音压得很低。门边正好挂着一道厚帘子。", [
		_way("躲到帘子后面听", "经验 +200; 三成会被发现, 威望 -10", func(c: Dictionary) -> String:
			_xp(c, 200.0)
			if c.w.rng.randf() < 0.3:
				c.me.prestige -= 10.0
				return "你打了个喷嚏。"
			return "他们在商量给你过生日。不过你听出来了, 谁说话算数, 谁只会点头。", {"stress": {"honest": 10, "paranoid": -5}}),
		_way("咳嗽一声, 走进去", "经验 +40", func(c: Dictionary) -> String:
			_xp(c, 40.0)
			return "屋里一下子没人说话了。", {"stress": {"honest": -5}})])


static func _letter() -> Dictionary:
	return _event("letter", "intrigue", "没封好的信", "送信的人在你这里过夜。他包里露出一封信, 蜡封裂了一条缝。", [
		_way("拆开看, 再封好", "经验 +200", func(c: Dictionary) -> String:
			_xp(c, 200.0)
			return "信里在骂你, 骂得很有学问。你把蜡重新烤软, 谁也看不出来。", {"stress": {"honest": 15, "just": 10}}),
		_way("告诉他信没封好", "威望 +5, 经验 +40", func(c: Dictionary) -> String:
			c.me.prestige += 5.0
			_xp(c, 40.0)
			return "送信的人吓出一身汗, 谢了你三遍。", {"stress": {"honest": -5}})])


static func _merchant() -> Dictionary:
	return _event("merchant", "intrigue", "会看人的商人", "一个卖布的商人说, 他不看布, 只看买布的人的手: 手一缩, 就是想要, 又嫌贵。", [
		_way("请他教你", "金钱 -10; 经验 +220", func(c: Dictionary) -> String:
			c.me.gold -= 10.0
			_xp(c, 220.0)
			return "你跟着他站了三天柜台, 再看你那些大臣, 个个都在缩手。", {"gold": 10, "stress": {"arrogant": 10}}),
		_way("让他看看你", "经验 +80", func(c: Dictionary) -> String:
			_xp(c, 80.0)
			return "他看了半天, 说你不缺布。"),
		_way("买块布, 打发他走", "金钱 -3", func(c: Dictionary) -> String:
			c.me.gold -= 3.0
			return "买贵了。", {"gold": 3})])


# ---- 学识 ----

static func _old_book() -> Dictionary:
	return _event("old_book", "learning", "箱子底的书", "收拾旧箱子, 翻出一本书, 边上叫老鼠咬了, 字还看得清。写的是很久以前的国王。", [
		_way("找人念给你听", "经验 +200", func(c: Dictionary) -> String:
			_xp(c, 200.0)
			return "念到一半你叫他停下: 那个国王犯的错, 你上个月刚犯过。", {"stress": {"impatient": 10}}),
		_way("请人抄一本新的", "金钱 -15; 经验 +150, 威望 +10", func(c: Dictionary) -> String:
			c.me.gold -= 15.0
			c.me.prestige += 10.0
			_xp(c, 150.0)
			return "抄了一年, 旧书也没舍得扔。", {"gold": 15, "stress": {"greedy": 10}}),
		_way("垫桌脚", "什么都不变", func(_c: Dictionary) -> String:
			return "桌子不晃了。", {"stress": {"diligent": 10}})])


static func _stars() -> Dictionary:
	return _event("stars", "learning", "看星星", "夜里很晴。身边的老人指着天上说, 种地、出海、过节, 都要看那几颗星。", [
		_way("学怎么算日子", "经验 +200, 压力 +5", func(c: Dictionary) -> String:
			c.me.add_stress(5.0)
			_xp(c, 200.0)
			return "你算了一个冬天, 算出来的日子跟教士说的只差一天。你们都说是对方错了。"),
		_way("就看看", "压力 -15, 经验 +40", func(c: Dictionary) -> String:
			c.me.add_stress(-15.0)
			_xp(c, 40.0)
			return "你看了很久, 什么也没想。", {"stress": {"calm": -5}})])


static func _herbs() -> Dictionary:
	return _event("herbs", "learning", "墙角的药草", "厨房后面有块空地, 长满了草。会看病的人说, 里头一半能治病, 一半能要命, 长得还差不多。", [
		_way("自己种一块药草地", "金钱 -10; 经验 +150; 两年里健康 +0.3", func(c: Dictionary) -> String:
			c.me.gold -= 10.0
			StoryEvents._cond(c.me, "常喝自己种的药草", 0.3, 24, c.day)
			_xp(c, 150.0)
			return "你认得了十二种草, 有两种不敢碰。", {"gold": 10, "stress": {"lazy": 10}}),
		_way("让会看病的人去弄", "经验 +60", func(c: Dictionary) -> String:
			_xp(c, 60.0)
			return "厨房里从此总有一股怪味。"),
		_way("锄了种菜", "金钱 +3", func(c: Dictionary) -> String:
			c.me.gold += 3.0
			return "卷心菜长得很好。")])


# ---- 漫游 ----

static func _ford() -> Dictionary:
	return _event("ford", "wander", "河底的石头", "一队驮马停在渡口。赶羊人说, 水底那排白石头是条老路。渡船上的人却说, 昨夜涨了水。", [
		_way("请赶羊人带路, 先拿长杆探底", "金钱 -5, 经验 +150", func(c: Dictionary) -> String:
			c.me.gold -= 5
			_xp(c, 150)
			return "杆尖顺着石头一路敲到了对岸。原来浅滩拐了两道弯。", {"gold": 5}),
		_way("等水退了再看", "经验 +60", func(c: Dictionary) -> String:
			_xp(c, 60)
			return "傍晚水落, 一排石头露了出来。")])


static func _landmark() -> Dictionary:
	return _event("landmark", "wander", "树上的旧记号", "林子里有棵倒下的老橡树。邻村说树是地界, 可谁也说不清树根原来长在哪一边。", [
		_way("沿着旧土堤走一趟", "经验 +180, 压力 +5", func(c: Dictionary) -> String:
			c.me.add_stress(5)
			_xp(c, 180)
			return "靴子灌满了泥, 你也找到了第二棵刻着同样记号的树。"),
		_way("请两村的老人各说一回", "经验 +80, 威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5
			_xp(c, 80)
			return "他们记不清地界, 却都记得当年是一起种下的树。")])


static func _tide() -> Dictionary:
	return _event("tide", "wander", "潮水的时辰", "一个船夫在木板上刻了两行缺口。他说第一行记月亮, 第二行记哪天能把满载的船驶进河口。", [
		_way("拿蜡板抄下来", "经验 +120", func(c: Dictionary) -> String:
			_xp(c, 120)
			return "船夫用指甲划掉一个缺口。遇上东风, 还得再等一会。"),
		_way("坐下来等潮水", "经验 +50, 压力 -10", func(c: Dictionary) -> String:
			c.me.add_stress(-10)
			_xp(c, 50)
			return "泥滩一点点消失, 船底终于离开了沙。")])
