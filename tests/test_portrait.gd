extends TestCase
## 动画走界面时间，不推进日期，不给存档增加字段。
const Motion := preload("res://scripts/portrait_motion.gd")
const View := preload("res://scripts/portrait_view.gd")
const DAY := 30 * 365

var p: Person


func before_each() -> void:
	p = Person.new()
	p.id = "test"
	p.culture = "anglo_saxon"
	p.rank = "king"
	var rng := RandomNumberGenerator.new()
	rng.seed = 301
	p.dna = Portrait.random_dna(rng, p.culture)


func test_character_and_timing() -> void:
	var quiet := Motion.new(p, DAY)
	p.traits = ["wrathful", "impatient", "paranoid"]
	var angry := Motion.new(p, DAY)
	var glance := 46 - angry.phase
	eq(angry.sample(glance).face.z, -1, "生气时皱眉")
	check(angry.sample(80 - angry.phase).face.x != 0, "多疑时有短促的回望")
	check(angry.sample(31 - angry.phase).turn == 0 and angry.sample(31 - angry.phase).face.x != 0, "先动眼睛")
	check(angry.sample(glance).turn == angry.sample(glance).face.x, "再转头")
	p.traits = ["calm", "patient"]
	var calm := Motion.new(p, DAY)
	check(calm.pace < quiet.pace and quiet.pace < angry.pace, "冷静时呼吸慢，急躁时更快")
	eq(calm.sample(140 - calm.phase).face.x, 0)
	p.traits = ["arrogant", "gregarious"]
	var proud := Motion.new(p, DAY)
	check(proud.sample(glance).head.y < quiet.sample(glance).head.y, "抬着头")
	check(proud.sample(glance).face.z > quiet.sample(glance).face.z, "挑眉")
	eq(proud.sample(70 - proud.phase).face.w, 2, "外向时会笑")
	for m in [quiet, angry, calm, proud]:
		for f in range(0, Motion.LOOP, 13):
			eq(m.sample(f), m.sample(f + Motion.LOOP), "跨循环无跳帧")


func test_health_stress_and_recovery() -> void:
	p.traits = ["charming"]
	var neutral := Motion.new(p, DAY)
	var t := 70 - neutral.phase
	p.stress = 220
	var anxious := Motion.new(p, DAY)
	eq(anxious.sample(t).face.w, 0, "压力高时不笑")
	check(anxious.pace > neutral.pace, "压力加快呼吸")
	p.stress = 0
	p.conditions.append({"text":"咳嗽", "health":-1, "until":DAY + 5})
	var ill := Motion.new(p, DAY)
	check(ill.sample(t).head.y > neutral.sample(t).head.y, "低头")
	eq(ill.sample(20 - ill.phase).face.y, 2, "疲惫的人闭眼更久")
	eq(neutral.sample(20 - ill.phase).face.y, 0)
	p.conditions.clear()
	eq(Motion.new(p, DAY + 5).sample(t), neutral.sample(t), "痊愈")
	p.traits.append("severely_injured")
	var hurt := Motion.new(p, DAY)
	eq(hurt.sample(150 - hurt.phase).face.y, 1, "重伤者眼皮下垂")
	p.traits.erase("severely_injured")
	p.prisoner_of = "other"
	p.dungeon = true
	var jailed := Motion.new(p, DAY)
	check(jailed.tired > 0 and jailed.sample(t).face.w == 0)
	p.prisoner_of = ""
	p.dungeon = false
	eq(Motion.new(p, DAY).sample(t), neutral.sample(t), "释放后恢复")


func test_blind_dead_and_identity() -> void:
	var other := Person.from_save(p.to_save())
	other.id = "other"
	check(Motion.new(p, DAY).phase != Motion.new(other, DAY).phase, "同样的长相也能错开动作")
	p.traits = ["blind", "paranoid"]
	var blind := Motion.new(p, DAY)
	for tick in Motion.LOOP:
		eq(blind.sample(tick).face.x, 0, "失明时瞳孔不跟随目标")
	p.alive = false
	p.death_day = DAY
	var dead := Motion.new(p, DAY)
	for tick in Motion.LOOP:
		eq(dead.sample(tick), dead.sample(0), "逝者静止")
	var view := View.new()
	view.size = Vector2(Portrait.W, Portrait.H)
	view.show_person(p, DAY)
	check(not view.is_processing(), "停止处理待机动画")
	check(view.frame.get_data() == Portrait.make(p.looks(DAY)).get_data(), "逝者和静态肖像相同")
	view.free()


func test_view_updates_and_pixel_boundaries() -> void:
	var view := View.new()
	view.size = Vector2(240, 280)
	var before := p.to_save().duplicate(true)
	view.show_person(p, DAY)
	var tex := view.texture
	var painter := view.painter
	for tick in Motion.LOOP:
		view.advance(tick)
		check(view.frame.get_pixel(0, 0).a == 0.0, "无背景色溢出")
		check(view.frame.get_pixel(120, 279).a == 1.0, "肩膀抬起时衣摆不断开")
		check(view.frame.get_pixel(120, 190).a == 1.0, "颈部与下巴相连")
	eq(p.to_save(), before, "动画不写回人物")
	p.stress = 240
	view.show_person(p, DAY)
	eq(view.motion.stress, 2, "同一天也能更新")
	eq(view.texture, tex, "复用纹理")
	eq(view.painter, painter, "只换表情")
	p.rank = "noble"
	view.show_person(p, DAY)
	check(view.painter != painter and view.painter.rank == p.rank, "换头衔时重画衣饰")
	p.alive = false
	p.death_day = DAY
	view.show_person(p, DAY)
	check(not view.is_processing(), "去世后不再播放")
	view.free()


func test_ages_and_cultures() -> void:
	var view := View.new()
	view.size = Vector2(120, 140)
	for culture in ["anglo_saxon", "welsh", "norse", "norse_gael", "gaelic"]:
		p.culture = culture
		for female in [true, false]:
			p.female = female
			for age in [0, 12, 30, 75]:
				var day: int = age * 365
				view.show_person(p, day)
				var tick := 49 - view.motion.phase
				view.advance(tick)
				eq(view.frame.get_size(), Vector2i(120, 140))
				check(view.frame.get_pixel(60, 60).a == 1.0 and view.frame.get_pixel(60, 139).a == 1.0)
				var glance := view.frame.get_data()
				view.advance(145 - view.motion.phase)
				view.advance(tick)
				check(view.frame.get_data() == glance, "五官、头巾和胡须随转向恢复")
				check(view.painter._front.size() <= 3, "每位人物最多三种转向")
	view.free()
