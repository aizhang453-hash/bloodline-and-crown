class_name ActivityEvents
extends RefCounted
## 活动里和路上出的事 (第 18 块 v1.13), 只给玩家弹。写法跟 StoryEvents 一样: options 里 label、tip、do、stress (合不合性格)、gold、show。
## 三代也有这些事, 百科没列内容, 这些是我们自己写的。kinds 哪种活动里出; host 只有主人碰到 (true) 或者只有客人碰到 (false)。

static var _defs: Array = []


static func defs() -> Array:
	if _defs.is_empty():
		_defs = [_toast(), _seats(), _short_meat(), _verse(), _whisper(), _brawl(), _say_words(),
			_stumble(), _hounds(), _lost(), _poacher(),
			_relic(), _leper(), _monks(),
			_race(), _two_kings(), _judge(),
			_blood(), _old_song(), _mill_pond(), _boats()]
	return _defs


static func _way(label: String, tip: String, f: Callable, more := {}) -> Dictionary:
	var o := {"label": label, "tip": func(_c: Dictionary) -> String: return tip, "do": f}
	o.merge(more)
	return o


static func _p(c: Dictionary) -> Person:
	return c.w.people[c.who]


static func _like(c: Dictionary, text: String, v: int, years := 5) -> void:
	_p(c).remember(c.me.id, text, v, c.day + years * GameDate.YEAR_DAYS, true)


static func _event(id: String, kinds: Array, title: String, text: Variant, options: Array, more := {}) -> Dictionary:
	var e := {"id": "act_" + id, "cat": "活动", "kinds": kinds, "title": title, "text": text if text is Callable else func(_c: Dictionary) -> String: return text, "options": options, "face": "who"}
	e.merge(more, true)
	return e


## 挑一件: 要有别人在场的事, who 是在场的一个人
static func pick(w: World, me: Person, a: Dictionary, day: int, rng: RandomNumberGenerator) -> Dictionary:
	var others: Array = w.activities.here(a).filter(func(q: Person) -> bool: return q != me)
	var pool := []
	for d in defs():
		if not a.kind in d.kinds or a.lines.has(d.id) or (d.has("host") and d.host != (a.host == me.id)) or (not d.get("alone", false) and others.is_empty()):
			continue
		pool.append(d)
	if pool.is_empty():
		return {}
	var def: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	a.lines.append(def.id)  # 一次活动里不重样
	var c := {"w": w, "me": me, "day": day, "events": [], "act": a, "who": others[rng.randi_range(0, others.size() - 1)].id if not others.is_empty() else ""}
	return w.story.build(def, c)


# ---- 宴会 ----

static func _toast() -> Dictionary:
	return _event("toast", ["feast", "blot"], "有人敬酒", func(c: Dictionary) -> String:
		return "%s端着牛角杯站起来, 全屋子的人都看着你。杯子很大, 是空的那种大, 不过已经倒满了。" % _p(c).name, [
		_way("一口喝干", "他好感 +10; 两成会喝倒, 威望 -10", func(c: Dictionary) -> String:
			_like(c, "陪我喝酒", 10)
			if c.w.rng.randf() < 0.2:
				c.me.prestige -= 10.0
				return "你喝干了, 坐下的时候没找到椅子。"
			return "你喝干了, 把杯子倒过来给大家看。满屋子敲桌子。", {"stress": {"temperate": 20, "gluttonous": -10, "gregarious": -5}}),
		_way("抿一口", "什么都不变", func(_c: Dictionary) -> String:
			return "他也只抿了一口。你们俩都松了口气。"),
		_way("让他先喝三杯", "威望 +8; 他好感 -5", func(c: Dictionary) -> String:
			c.me.prestige += 8.0
			_like(c, "灌我酒", -5)
			return "他喝到第三杯, 开始讲他小时候养的那只鹅。", {"stress": {"compassionate": 10}})])


static func _seats() -> Dictionary:
	return _event("seats", ["feast", "blot", "fair"], "谁坐你右手边", func(c: Dictionary) -> String:
		return "%s坐到了你右手边的位子上。那个位子本来留给别人, 别人正站在旁边看着。" % _p(c).name, [
		_way("就让他坐", "他好感 +10, 威望 -5", func(c: Dictionary) -> String:
			c.me.prestige -= 5.0
			_like(c, "让我坐右手边", 10)
			return "他坐得很稳, 吃得也很多。"),
		_way("请他换个位子", "威望 +8; 他好感 -10", func(c: Dictionary) -> String:
			c.me.prestige += 8.0
			_like(c, "当众叫我换位子", -10)
			return "他端着自己的盘子走了, 一路没说话。", {"stress": {"shy": 15, "gregarious": 5}}),
		_way("你自己换一个", "压力 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			return "你坐到了末尾。这边离炉子近, 菜也热。", {"stress": {"arrogant": 20, "humble": -10}})], {"host": true})


static func _short_meat() -> Dictionary:
	return _event("meat", ["feast"], "肉不够了", "厨子满头是汗跑过来, 小声说: 肉只够再上一轮, 可是没有一个人像要走的样子。", [
		_way("去买, 多少钱都买", "金钱 -10, 威望 +10", func(c: Dictionary) -> String:
			c.me.gold -= 10.0
			c.me.prestige += 10.0
			return "半夜里赶来两头牛。邻村的人第二天才知道牛没了, 也知道了价钱。", {"gold": 10, "stress": {"greedy": 15, "generous": -10}}),
		_way("上豆子, 说是这里的规矩", "威望 -8", func(c: Dictionary) -> String:
			c.me.prestige -= 8.0
			return "大家很有礼貌地吃完了豆子, 然后都说困了。", {"stress": {"honest": 10}}),
		_way("说今天该守斋", "虔诚 +10; 一半人不高兴", func(c: Dictionary) -> String:
			c.me.piety += 10.0
			for q in c.w.activities.here(c.act):
				if q != c.me and c.w.rng.randf() < 0.5:
					q.remember(c.me.id, "请客不给吃饱", -5, c.day + 3 * GameDate.YEAR_DAYS, true)
			return "修士们连连点头。别的人看着修士。", {"stress": {"honest": 15, "gluttonous": 10}, "show": func(c: Dictionary) -> bool: return c.me.faith() == "christian"})], {"host": true, "alone": true, "face": ""})


static func _verse() -> Dictionary:
	return _event("verse", ["feast", "fair", "blot"], "诗人唱到了你", "诗人唱了一首新的, 里面有个打遍四海的英雄。唱到第三段你才听出来, 说的是你。", [
		_way("摘下戒指扔给他", "金钱 -8, 威望 +15", func(c: Dictionary) -> String:
			c.me.gold -= 8.0
			c.me.prestige += 15.0
			return "他接住了, 马上又加了两段。", {"gold": 8, "stress": {"greedy": 10, "arrogant": -10}}),
		_way("叫他改一改, 没那么多敌人", "学识经验 +100", func(c: Dictionary) -> String:
			c.w.lifestyle.add_xp(c.me, "learning", 100.0, c.day, c.events)
			return "他把一千个敌人改成了九百个。", {"stress": {"humble": -10, "honest": -5}}),
		_way("听完, 不说话", "威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5.0
			return "大家觉得你很有英雄的样子。")], {"alone": true, "face": ""})


static func _whisper() -> Dictionary:
	return _event("whisper", ["feast", "blot", "fair"], "柱子后面", func(c: Dictionary) -> String:
		return "%s跟一个人在柱子后面说话, 声音压得很低。你走过去, 他们就不说了。" % _p(c).name, [
		_way("绕到另一边听", "看密谋, 可能知道他的一个秘密; 不然他好感 -8", func(c: Dictionary) -> String:
			var q := _p(c)
			if c.w.rng.randf() * 100.0 < 35.0 + 2.5 * c.me.skill("intrigue", c.day):
				for s in q.secrets:
					if not s.exposed and not s.known.has(c.me.id):
						s.known.append(c.me.id)
						return "你听清楚了: %s。" % c.w.intrigue.secret_text(q, s)
				c.w.lifestyle.add_xp(c.me, "intrigue", 80.0, c.day, c.events)
				return "你听了半天, 他们在说谁家的羊丢了。"
			_like(c, "偷听我说话", -8)
			return "柱子比你想的细。", {"stress": {"honest": 15}}),
		_way("过去跟他们聊天", "他好感 +5", func(c: Dictionary) -> String:
			_like(c, "找我聊天", 5)
			return "你们聊了聊天气。天气很好, 所以很快就聊完了。", {"stress": {"shy": 10, "gregarious": -10}}),
		_way("记在心里, 走开", "什么都不变", func(_c: Dictionary) -> String:
			return "你一晚上都在想那根柱子。", {"stress": {"paranoid": 15}})])


static func _brawl() -> Dictionary:
	return _event("brawl", ["feast", "fair", "blot"], "打起来了", func(c: Dictionary) -> String:
		return "%s跟人打起来了。起因是一根骨头, 或者是一句话, 两边说的不一样。" % _p(c).name, [
		_way("上去把他们拉开", "看武力: 成了威望 +12, 不成挨一拳", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 35.0 + 3.0 * c.me.skill("prowess", c.day):
				c.me.prestige += 12.0
				return "你一手拎一个。屋里安静得能听见狗在啃那根骨头。"
			StoryEvents._cond(c.me, "拉架时挨了一拳", -0.2, 4, c.day)
			return "你眼前一黑, 醒来的时候他们已经和好了, 正一起给你扇风。", {"stress": {"craven": 20, "brave": -10}}),
		_way("让他们打完", "压力 -5; 他好感 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			_like(c, "看我挨打不管", -5)
			return "有人开始押钱。", {"stress": {"compassionate": 15, "sadistic": -10}}),
		_way("都赶出去", "他好感 -12, 威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5.0
			_like(c, "把我赶出门", -12)
			return "他们在院子里接着打, 只是听不见了。", {"stress": {"forgiving": 10, "wrathful": -5}})], {"host": true})


static func _say_words() -> Dictionary:
	return _event("words", ["feast", "fair", "blot"], "请你说几句", func(c: Dictionary) -> String:
		return "主人敲敲杯子, 说%s有话要讲。你没有话要讲。%s看着你, 笑得很客气。" % [c.me.name, c.w.people[c.act.host].name], [
		_way("站起来说一段", "看外交: 成了威望 +15、主人好感 +10; 不成威望 -10", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 35.0 + 3.0 * c.me.skill("diplomacy", c.day):
				c.me.prestige += 15.0
				c.w.people[c.act.host].remember(c.me.id, "话说得漂亮", 10, c.day + 5 * GameDate.YEAR_DAYS, true)
				return "你从天气说到祖先, 又从祖先说回菜。大家都说你讲得好, 尤其是短。"
			c.me.prestige -= 10.0
			return "你说到一半忘了主人的名字。", {"stress": {"shy": 25, "gregarious": -10}}),
		_way("指指嗓子, 摆摆手", "什么都不变", func(_c: Dictionary) -> String:
			return "有人给你端来一碗热蜂蜜。你只好喝了。", {"stress": {"honest": 10}})], {"host": false})


# ---- 打猎 ----

## 头一回: 追什么
static func quarry(w: World, me: Person, a: Dictionary, day: int) -> Dictionary:
	var opts := []
	for x in [["boar", "追野猪"], ["deer", "追那头鹿"], ["wolf", "追狼"], ["hare", "打点兔子和野鸡"]]:
		var id: String = x[0]
		var g: Array = Activities.GAME[id]
		opts.append(_way(x[1], "打着的机会 %d%%, 威望 +%d%s" % [int(w.activities.catch_chance(me, a, id)), g[1], ", 可能受伤" if float(g[3]) > 0.05 else ""], func(c: Dictionary) -> String:
			c.act.game = id
			return {"boar": "泥地上的蹄印又深又新。猎犬不肯走在前面。", "deer": "它停在坡上看了你一眼, 然后就不见了。真正的打猎现在才开始。",
					"wolf": "它一直跟你们隔着一片林子, 像是它在追你们。", "hare": "不丢人。晚饭总得有人管。"}[id],
			{"stress": {"boar": {"craven": 20, "brave": -10}, "wolf": {"craven": 15}, "hare": {"arrogant": 10, "ambitious": 5}, "deer": {}}[id]}))
	var def := _event("quarry", ["hunt"], "林子里有动静", "天刚亮, 猎官蹲在地上看了很久, 说: 往东是鹿, 往西是野猪, 北边昨晚有狼叫。" if w.household.level(me, "hunter") > 0 else
			"天刚亮, 露水很重。前面的树丛动了一下, 不知道是什么。", opts, {"alone": true, "face": ""})
	return w.story.build(def, {"w": w, "me": me, "day": day, "events": [], "act": a, "who": ""})


static func _stumble() -> Dictionary:
	return _event("stumble", ["hunt"], "马失前蹄", "下坡的时候, 马踩进了一个兔子洞。那只兔子大概没有恶意。", [
		_way("抓紧缰绳", "看武力: 成了威望 +8, 不成会受伤", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 45.0 + 3.0 * c.me.skill("prowess", c.day):
				c.me.prestige += 8.0
				return "马站住了, 你也还在马上。大家都说你骑得好, 其实是马好。"
			c.w.wound(c.me, c.day, c.events, "打猎时从马上摔下来, 没救回来")
			return "你从马头上面飞了过去。落地的地方有一块石头。", {"stress": {"craven": 15}}),
		_way("跳下来", "威望 -5", func(c: Dictionary) -> String:
			c.me.prestige -= 5.0
			return "你滚了两圈, 站起来拍拍土, 说是故意的。")], {"alone": true, "face": ""})


static func _hounds() -> Dictionary:
	return _event("hounds", ["hunt"], "猎犬少了一只", "天快黑了, 点数的时候少了一只。它最老, 也最会找路, 所以更奇怪。", [
		_way("举着火把去找", "压力 -8; 三成着凉", func(c: Dictionary) -> String:
			c.me.add_stress(-8.0)
			if c.w.rng.randf() < 0.3:
				StoryEvents._cond(c.me, "夜里着了凉", -0.2, 4, c.day)
				return "半夜找到了。它在一户人家的炉子边睡觉, 你在外面打喷嚏。"
			return "它守着一头没人发现的鹿, 一步也没离开。", {"stress": {"compassionate": -10, "lazy": 10}}),
		_way("它自己会回来", "什么都不变", func(_c: Dictionary) -> String:
			return "第二天早上, 它在门口等你们, 一脸不高兴。", {"stress": {"compassionate": 10}})], {"alone": true, "face": ""})


static func _lost() -> Dictionary:
	return _event("lost", ["hunt"], "迷路了", func(c: Dictionary) -> String:
		return "雾上来了。号角声一会儿在左边, 一会儿在右边。你身边只剩下%s。" % _p(c).name, [
		_way("找个树洞, 一起过夜", "他好感 +15", func(c: Dictionary) -> String:
			_like(c, "一起在林子里过夜", 15, 10)
			return "你们分了半块干酪, 聊到天亮。有些话在屋里是不会说的。", {"stress": {"shy": 10, "gregarious": -10}}),
		_way("听你的, 往前走", "看军事: 成了威望 +8; 不成他好感 -5", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 40.0 + 3.0 * c.me.skill("martial", c.day):
				c.me.prestige += 8.0
				return "走了一个时辰, 正好走到营地的饭锅前面。"
			_like(c, "带我走进沼泽", -5)
			return "走了一个时辰, 正好走到出发的那棵树前面。", {"stress": {"stubborn": -5}})])


static func _poacher() -> Dictionary:
	return _event("poacher", ["hunt"], "偷猎的人", "猎犬从灌木里赶出来一个人, 怀里抱着两只兔子。他说家里有五个孩子, 又说是六个。", [
		_way("放他走, 兔子也给他", "虔诚 +8, 压力 -5", func(c: Dictionary) -> String:
			c.me.piety += 8.0
			c.me.add_stress(-5.0)
			return "他鞠了三个躬。走远了以后, 你听见他吹起了口哨。", {"stress": {"compassionate": -15, "callous": 10, "greedy": 5}}),
		_way("罚他给猎犬煮一个月的饭", "威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5.0
			return "一个月后猎犬都胖了, 他不肯走。", {"stress": {"just": -5}}),
		_way("照规矩打一顿", "恐惧 +8", func(c: Dictionary) -> String:
			c.me.dread = minf(100.0, c.me.dread + 8.0)
			return "从那以后, 这片林子里兔子多了很多。", {"stress": {"compassionate": 20, "sadistic": -10}})], {"host": true, "alone": true, "face": ""})


# ---- 朝圣 ----

static func _relic() -> Dictionary:
	return _event("relic", ["pilgrim"], "圣人的一根手指", "守门的修士打开一个小盒子。他说这是圣人的手指。你上次在别处看到的那根, 也是这个圣人的右手食指。", [
		_way("请一小块回去", "金钱 -15, 虔诚 +30", func(c: Dictionary) -> String:
			c.me.gold -= 15.0
			c.me.piety += 30.0
			return "他用亚麻布包了三层, 嘱咐你别打开看。", {"gold": 15, "stress": {"greedy": 10, "cynical": 15, "zealous": -10}}),
		_way("跪下来祷告", "虔诚 +10, 压力 -8", func(c: Dictionary) -> String:
			c.me.piety += 10.0
			c.me.add_stress(-8.0)
			return "地很凉, 你跪了很久, 心里倒是静下来了。", {"stress": {"zealous": -10}}),
		_way("问他圣人有几根食指", "学识经验 +150, 虔诚 -10", func(c: Dictionary) -> String:
			c.me.piety -= 10.0
			c.w.lifestyle.add_xp(c.me, "learning", 150.0, c.day, c.events)
			return "他想了想说: 圣人跟我们不一样。", {"stress": {"cynical": -15, "zealous": 20}})], {"alone": true, "face": ""})


static func _leper() -> Dictionary:
	return _event("leper", ["pilgrim"], "门口的病人", "圣堂门口坐着一排病人, 离人群远远的。一个孩子朝你伸出手, 手上裹着布。", [
		_way("蹲下来给他洗脚", "虔诚 +25; 一成半生病", func(c: Dictionary) -> String:
			c.me.piety += 25.0
			if c.w.rng.randf() < 0.15:
				StoryEvents._cond(c.me, "染了病", -0.5, 8, c.day)
				return "你洗得很仔细。过了几天, 你自己也发起烧来。"
			return "他一直在笑, 因为怕痒。", {"stress": {"compassionate": -20, "arrogant": 20, "humble": -10}}),
		_way("给他们钱", "金钱 -8, 虔诚 +12", func(c: Dictionary) -> String:
			c.me.gold -= 8.0
			c.me.piety += 12.0
			return "钱在一排手里传了过去, 一枚也没少。", {"gold": 8, "stress": {"generous": -10, "greedy": 10}}),
		_way("绕着走", "虔诚 -5", func(c: Dictionary) -> String:
			c.me.piety -= 5.0
			return "你走得很快, 可是那只手你一路都记得。", {"stress": {"compassionate": 20, "callous": -5}})], {"alone": true, "face": ""})


static func _monks() -> Dictionary:
	return _event("monks", ["pilgrim"], "修士的晚饭", "院长请你一起吃晚饭: 黑面包, 一碗菜汤, 不许说话。一个年轻修士在念书, 念的是很长的一章。", [
		_way("安静地吃完", "虔诚 +8, 心安 +8", func(c: Dictionary) -> String:
			c.me.piety += 8.0
			c.me.peace = clampf(c.me.peace + 8.0, -100.0, 100.0)
			return "你很久没有吃过这么安静的一顿饭了。", {"stress": {"temperate": -10, "gluttonous": 15, "patient": -5, "impatient": 10}}),
		_way("比划着问有没有肉", "压力 -5, 虔诚 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			c.me.piety -= 5.0
			return "院长比划着说没有。你们比划了很久, 最后有了一块咸鱼。")], {"alone": true, "face": ""})


# ---- 大会 ----

static func _race() -> Dictionary:
	return _event("race", ["fair"], "赛马", func(c: Dictionary) -> String:
		return "草地上摆开了赛道。%s牵着一匹灰马过来, 问你敢不敢比一场。" % _p(c).name, [
		_way("自己骑上去", "看武力: 赢了威望 +20; 输了他好感 +10", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 30.0 + 3.0 * c.me.skill("prowess", c.day):
				c.me.prestige += 20.0
				return "你赢了半个马头。灰马很有风度, 它的主人差一点。"
			_like(c, "赛马赢了我", 10)
			return "你输了整整两匹马的长度。他高兴得请所有人喝酒, 也包括你。", {"stress": {"brave": -10, "craven": 15}}),
		_way("押 10 金币", "一半机会赢 10 金币", func(c: Dictionary) -> String:
			if c.w.rng.randf() < 0.5:
				c.me.gold += 10.0
				return "你押的那匹马本来在最后, 前面的都停下来吃草了。"
			c.me.gold -= 10.0
			return "你押的那匹马停下来吃草了。", {"gold": 10, "stress": {"temperate": 10, "greedy": -5}}),
		_way("坐在坡上看", "压力 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			return "太阳很好。你睡着了, 醒来问谁赢了, 没人记得。", {"stress": {"lazy": -10}})])


static func _two_kings() -> Dictionary:
	return _event("kings", ["fair"], "吵起来了", func(c: Dictionary) -> String:
		return "%s说他的祖先比旁边那位的老三代。旁边那位请来了一个会背家谱的老人。老人已经背了一个上午。" % _p(c).name, [
		_way("替他们评一评", "看学识: 成了威望 +15、他好感 +10; 不成他好感 -10", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 35.0 + 3.0 * c.me.skill("learning", c.day):
				c.me.prestige += 15.0
				_like(c, "替我说了公道话", 10)
				return "你从家谱里找出他们有同一个曾曾祖母。两个人看着对方, 说不出话来。"
			_like(c, "说我的祖先年轻", -10)
			return "你算错了一代。现在三个人都在生气, 老人又从头背了起来。", {"stress": {"just": -10}}),
		_way("叫诗人唱点别的", "他好感 +3", func(c: Dictionary) -> String:
			_like(c, "给我台阶下", 3)
			return "诗人唱了一首关于牛的。关于牛, 大家的看法比较一致。")])


static func _judge() -> Dictionary:
	return _event("judge", ["fair"], "念法律", "按老规矩, 大会上要把法律从头念一遍。念到丢了的蜂群归谁, 底下有人喊: 去年你不是这么判的。", [
		_way("请他上来说清楚", "威望 +10, 管理经验 +100", func(c: Dictionary) -> String:
			c.me.prestige += 10.0
			c.w.lifestyle.add_xp(c.me, "stewardship", 100.0, c.day, c.events)
			return "他说得有道理。蜂群还给了他, 你被蜇了一下。", {"stress": {"just": -15, "arrogant": 15}}),
		_way("接着往下念", "恐惧 +5", func(c: Dictionary) -> String:
			c.me.dread = minf(100.0, c.me.dread + 5.0)
			return "念到偷羊那一条的时候, 声音特别响。", {"stress": {"just": 15}})], {"host": true, "alone": true, "face": ""})


# ---- 大祭 ----

static func _blood() -> Dictionary:
	return _event("blood", ["blot"], "血和细枝", "祭司把细枝蘸了血, 从柱子洒到墙上, 又从墙上洒到人身上。轮到你的时候, 他停了一下, 等你说第一句。", [
		_way("为打胜仗干一杯", "武力好的人好感 +5; 虔诚 +8", func(c: Dictionary) -> String:
			c.me.piety += 8.0
			for q in c.w.activities.here(c.act):
				if q != c.me and q.skill("prowess", c.day) >= 8:
					q.remember(c.me.id, "为打胜仗干杯", 5, c.day + 5 * GameDate.YEAR_DAYS, true)
			return "杯子撞得太响, 有一只裂了。大家说这是好兆头。", {"stress": {"brave": -5, "craven": 5}}),
		_way("为好收成干一杯", "民心 +5 (三年)", func(c: Dictionary) -> String:
			for x in c.w.lands_of(c.me):
				x.mood_bonus = maxf(float(x.mood_bonus), 5.0)
				x.mood_until = maxi(int(x.mood_until), c.day + 3 * GameDate.YEAR_DAYS)
			return "外面的人也听见了, 跟着喊了三声。", {"stress": {"generous": -5}}),
		_way("为死去的人干一杯", "虔诚 +5, 压力 -10", func(c: Dictionary) -> String:
			c.me.piety += 5.0
			c.me.add_stress(-10.0)
			return "没有人说话。火烧得很高, 像是有人在里面走过去。")], {"host": true, "alone": true, "face": ""})


static func _old_song() -> Dictionary:
	return _event("song", ["blot", "feast"], "老人开了口", func(c: Dictionary) -> String:
		return "夜深了, 角落里一个老人唱起一首很老的歌。只有%s跟着哼了两句。" % _p(c).name, [
		_way("问他这歌是哪里来的", "他好感 +8", func(c: Dictionary) -> String:
			_like(c, "听我讲老歌", 8)
			return "他说是他祖母唱的。他祖母说, 是海那边来的。", {"stress": {"gregarious": -5}}),
		_way("闭上眼睛听", "压力 -10", func(c: Dictionary) -> String:
			c.me.add_stress(-10.0)
			return "你听不懂词, 可是知道它在说什么。", {"stress": {"impatient": 5, "patient": -5}})])


# ---- 路上 ----

## 走过一块地: trouble 是危险的事, 不然是平常的事
static func on_road(w: World, me: Person, e: Array, trouble: bool, day: int, rng: RandomNumberGenerator) -> Dictionary:
	var c: Dictionary = w.by_id.get(e[0], {})
	var pool := []
	if trouble:
		pool = [_robbers()]
		if e[2]:
			pool = [_storm()]
		elif not c.is_empty() and c.terrain in ["mountain", "hills"]:
			pool.append(_fog())
		elif not c.is_empty() and c.terrain in ["wetland", "plains", "farmland"]:
			pool.append(_flood())
	elif e[2]:
		return {}
	else:
		pool = [_pedlar(), _well(), _known(), _fork()]
	var def: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return w.story.build(def, {"w": w, "me": me, "day": day, "events": [], "act": {}, "who": "", "where": c.get("name", "海上")})


static func _road(id: String, title: String, text: Variant, options: Array) -> Dictionary:
	return _event("road_" + id, [], title, text, options, {"face": ""})


static func _robbers() -> Dictionary:
	return _road("robbers", "路上的强盗", func(c: Dictionary) -> String:
		return "快到%s的时候, 一棵树横在路上。树后面站起来七八个人, 都很有礼貌, 都拿着斧子。" % c.where, [
		_way("给钱", "金钱 -10", func(c: Dictionary) -> String:
			c.me.gold -= 10.0
			return "他们把树搬开了, 还祝你一路平安。", {"stress": {"greedy": 15, "arrogant": 10, "brave": 10}}),
		_way("拔剑", "看武力: 成了威望 +15, 不成受伤、丢 5 金币", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 35.0 + 3.0 * c.me.skill("prowess", c.day) + (20.0 if c.me.journey.get("kit", []).has("guards") else 0.0):
				c.me.prestige += 15.0
				return "他们跑得很快, 有一个把斧子忘在了树上。"
			c.me.gold -= 5.0
			c.w.wound(c.me, c.day, c.events, "死在强盗手里")
			return "你打倒了两个, 可是他们有八个。", {"stress": {"craven": 25, "brave": -10}}),
		_way("掉头绕路", "多走 6 天", func(c: Dictionary) -> String:
			_delay(c.me, 6.0)
			return "绕了一大圈。远远地, 你听见他们在骂那棵树太重。")])


static func _storm() -> Dictionary:
	return _road("storm", "起风了", "船家抬头看了看云, 没说话, 把所有东西都绑了起来, 最后把自己也绑了起来。", [
		_way("帮着往外舀水", "看武力: 成了威望 +8, 不成受伤", func(c: Dictionary) -> String:
			if c.w.rng.randf() * 100.0 < 50.0 + 3.0 * c.me.skill("prowess", c.day):
				c.me.prestige += 8.0
				return "舀到天亮, 风停了。船家头一回正眼看你。"
			c.w.wound(c.me, c.day, c.events, "死在海上")
			return "一个浪过来, 你撞在桅杆上。", {"stress": {"lazy": 10}}),
		_way("把重东西都扔下去", "金钱 -8", func(c: Dictionary) -> String:
			c.me.gold -= 8.0
			return "箱子沉下去的时候, 你想起来里面还有你最好的靴子。", {"stress": {"greedy": 15}}),
		_way("跪下来祷告", "虔诚 +8; 四成受伤", func(c: Dictionary) -> String:
			c.me.piety += 8.0
			if c.w.rng.randf() < 0.4:
				c.w.wound(c.me, c.day, c.events, "死在海上")
				return "有人听见了, 不过听得不太清楚。"
			return "风真的小了。船家说这叫运气, 你没跟他争。", {"stress": {"zealous": -10, "cynical": 10}})])


static func _fog() -> Dictionary:
	return _road("fog", "山上起雾", func(c: Dictionary) -> String:
		return "%s的山路本来就窄, 现在连马耳朵都看不见了。左边有石头滚下去, 很久才听见响。" % c.where, [
		_way("停下来等", "多走 4 天", func(c: Dictionary) -> String:
			_delay(c.me, 4.0)
			return "等了四天。雾散了以后才发现, 前面二十步就是一户人家。", {"stress": {"impatient": 15, "patient": -10}}),
		_way("牵着马慢慢走", "三成受伤", func(c: Dictionary) -> String:
			if c.w.rng.randf() < 0.3:
				c.w.wound(c.me, c.day, c.events, "从山上摔了下去")
				return "你踩空了。好在下面还有一层。"
			return "你数着步子走, 数到四千就不数了。然后路平了。", {"stress": {"craven": 15}})])


static func _flood() -> Dictionary:
	return _road("flood", "桥没了", func(c: Dictionary) -> String:
		return "%s下了几天雨, 河涨了, 桥只剩下两根柱子。对岸有个人朝你挥手, 看不出是叫你过来还是别过来。" % c.where, [
		_way("找地方蹚过去", "四分之一受伤", func(c: Dictionary) -> String:
			if c.w.rng.randf() < 0.25:
				c.w.wound(c.me, c.day, c.events, "淹死在河里")
				return "水比看起来深, 也比看起来急。"
			return "水到胸口。对岸那个人说: 我是叫你别过来。", {"stress": {"craven": 15, "brave": -5}}),
		_way("绕到上游", "多走 5 天", func(c: Dictionary) -> String:
			_delay(c.me, 5.0)
			return "上游的桥还在。收过桥钱的人说, 今年生意特别好。"),
		_way("叫村里人搭座浮桥", "金钱 -6; 这里民心 +5 (三年)", func(c: Dictionary) -> String:
			c.me.gold -= 6.0
			for x in c.w.counties:
				if x.name == c.where:
					x.mood_bonus = maxf(float(x.mood_bonus), 5.0)
					x.mood_until = maxi(int(x.mood_until), c.day + 3 * GameDate.YEAR_DAYS)
			return "两天就搭好了。你走过去以后, 后面排起了长队。", {"gold": 6, "stress": {"generous": -10}})])


static func _pedlar() -> Dictionary:
	return _road("pedlar", "同路的货郎", "一个货郎跟你走了半天的路, 什么都卖, 也什么都知道, 就是不知道自己在哪。", [
		_way("听他讲外面的事", "外交经验 +100", func(c: Dictionary) -> String:
			c.w.lifestyle.add_xp(c.me, "diplomacy", 100.0, c.day, c.events)
			return "他讲了三个国家的事, 有两个你确定是编的。", {"stress": {"gregarious": -10, "shy": 5}}),
		_way("买点小东西", "金钱 -3, 压力 -8", func(c: Dictionary) -> String:
			c.me.gold -= 3.0
			c.me.add_stress(-8.0)
			return "一把骨梳, 少了两个齿。他说这样才不会扯头发。", {"gold": 3})])


static func _well() -> Dictionary:
	return _road("well", "路边的井", func(c: Dictionary) -> String:
		return "%s的路边有一口井, 井沿磨得发亮。村里人说喝了能治百病, 自己却在喝麦酒。" % c.where, [
		_way("喝一口", "压力 -5; 一成拉肚子", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			if c.w.rng.randf() < 0.1:
				StoryEvents._cond(c.me, "喝坏了肚子", -0.2, 2, c.day)
				return "水很甜。后来你明白他们为什么喝麦酒了。"
			return "水很凉, 有一点石头的味道。"),
		_way("在井边歇一会儿", "多走 1 天, 压力 -8", func(c: Dictionary) -> String:
			_delay(c.me, 1.0)
			c.me.add_stress(-8.0)
			return "树影慢慢挪过来, 又慢慢挪过去。", {"stress": {"impatient": 5, "lazy": -5}})])


static func _known() -> Dictionary:
	return _road("known", "认出你的人", func(c: Dictionary) -> String:
		return "在%s, 一个老妇人盯着你看了很久, 说: 你跟你祖父长得一模一样。她给你祖父洗过衣服。" % c.where, [
		_way("问问祖父是什么样的人", "威望 +8", func(c: Dictionary) -> String:
			c.me.prestige += 8.0
			return "她想了想, 说: 费袜子。", {"stress": {"humble": -5}}),
		_way("给她几个钱", "金钱 -2, 虔诚 +5", func(c: Dictionary) -> String:
			c.me.gold -= 2.0
			c.me.piety += 5.0
			return "她收下了, 说你祖父也是这样, 总是给多。", {"gold": 2, "stress": {"generous": -5, "greedy": 5}}),
		_way("说她认错人了", "什么都不变", func(_c: Dictionary) -> String:
			return "她笑了笑: 他也这么说。", {"stress": {"honest": 10, "paranoid": -5}})])


static func _fork() -> Dictionary:
	return _road("fork", "岔路口", "路分成两条。路边坐着一个小男孩, 说两条都能到, 一条近, 一条好走, 他忘了哪条是哪条。", [
		_way("走左边", "一半机会快 2 天, 一半机会慢 2 天", func(c: Dictionary) -> String:
			if c.w.rng.randf() < 0.5:
				_delay(c.me, -2.0)
				return "近的是左边。"
			_delay(c.me, 2.0)
			return "好走的是左边。好走, 而且很长。"),
		_way("带上他一起走", "民心 +3 (两年), 压力 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5.0)
			for x in c.w.lands_of(c.me):
				x.mood_bonus = maxf(float(x.mood_bonus), 3.0)
				x.mood_until = maxi(int(x.mood_until), c.day + 2 * GameDate.YEAR_DAYS)
			return "他一路上说个不停。到了他家你才知道, 他就是想搭个马。", {"stress": {"compassionate": -5, "impatient": 5}})])


## 路上耽误几天 (负的是快几天)
static func _delay(p: Person, days: float) -> void:
	if not p.journey.is_empty() and p.journey.has("leg"):
		p.journey.leg = float(p.journey.leg) - days


static func _mill_pond() -> Dictionary:
	return _event("mill_pond", ["inspect"], "磨坊的水闸", "磨坊主把水闸关得紧紧的。下游的人带来了两只空水桶, 一声不响地摆在你脚边。", [
		_way("叫两边轮流用水", "威望 +5", func(c: Dictionary) -> String:
			c.me.prestige += 5
			return "太阳照到磨坊门口时开闸, 影子过了井台再关。两边都点了头。"),
		_way("出钱另挖一道沟", "金钱 -5, 漫游经验 +100", func(c: Dictionary) -> String:
			c.me.gold -= 5
			c.w.lifestyle.add_xp(c.me, "wander", 100, c.day, c.events)
			return "水流进新沟的那天, 两只木桶都装满了。", {"gold": 5})], {"alone": true, "host": true, "face": ""})


static func _boats() -> Dictionary:
	return _event("boats", ["peers"], "树皮小船", func(c: Dictionary) -> String:
		return "%s的小船卡在石缝里。你的小船已经顺着溪流, 快到桥下了。" % _p(c).name, [
		_way("捡根树枝帮忙", "对方好感 +10", func(c: Dictionary) -> String:
			_like(c, "帮我捞船", 10)
			return "你把船拨了出来。两只小船一前一后钻过了桥洞。"),
		_way("跑到桥上去等", "压力 -5", func(c: Dictionary) -> String:
			c.me.add_stress(-5)
			return "小船在桥下转了三个圈, 才又露出小小的叶帆。")])
