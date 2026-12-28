extends RefCounted
## 动作只读人物数据。用界面时间和人物自己的错峰量，换窗口不重播，也不消耗世界的随机数。
## 一个节拍 50 毫秒。位移用放大两倍后的像素数，五官仍按原画每格一像素画。
const FPS := 20
const LOOP := 12 * FPS

var phase := 0
var side := 1
var alive := true
var blind := false
var pace := 0         # 呼吸和动作频率
var watch := 0        # 留意四周
var bearing := 0      # 抬头或垂头
var warmth := 0       # 嘴角放松
var stern := 0        # 皱眉
var curious := 0      # 挑眉
var tired := 0        # 倦意
var stress := 0


func _init(p: Person, day: int) -> void:
	var seed_value := p.id.hash() ^ int(p.dna.get("seed", 1))
	phase = posmod(seed_value, LOOP)
	side = -1 if (seed_value & 256) else 1
	alive = p.alive
	if not alive:
		return
	blind = p.has_trait("blind")
	stress = p.stress_level()
	var age := p.age(day)
	for t in p.traits:
		match t:
			"wrathful":
				stern += 2
				pace += 1
			"arrogant", "bossy":
				bearing += 2
				curious += 1
			"brave", "ambitious", "zealous":
				bearing += 1
			"calm", "patient", "temperate", "pensive":
				pace -= 1
				watch -= 1
			"shy", "craven":
				bearing -= 1
				watch += 1
			"humble", "chaste":
				bearing -= 1
			"paranoid", "greedy", "deceitful":
				watch += 2
				stern += 1
			"gregarious", "charming":
				warmth += 2
				curious += 1
			"compassionate", "trusting", "generous", "content", "forgiving", "gluttonous", "lustful":
				warmth += 1
			"callous", "vengeful", "sadistic", "arbitrary", "stubborn":
				stern += 1
			"impatient", "rowdy", "fickle":
				pace += 1
				watch += 1
			"eccentric", "curious", "cynical":
				curious += 2
				watch += 1
			"diligent", "honest", "just":
				watch -= 1
			"lazy":
				pace -= 1
				bearing -= 1
			"melancholic", "wounded":
				tired = maxi(tired, 1)
			"severely_injured", "brutally_mauled":
				tired = 2
	for c in p.conditions:
		if float(c.health) < 0.0 and int(c.get("until", day + 1)) > day:
			tired = maxi(tired, 1)
	if p.health(day) < 2.5:
		tired = 2
	if p.prisoner_of != "":
		bearing -= 1
		stern += 1
		if p.dungeon:
			tired = maxi(tired, 1)
	if age < 12:
		curious += 1
		pace += 1
	elif age >= 60:
		pace -= 1
		bearing -= 1
	pace = clampi(pace + mini(stress, 2) - tired, -1, 2)
	watch = clampi(watch + stress - tired, -1, 2)
	bearing = clampi(bearing - tired * 2, -3, 2)
	stern = clampi(stern + stress, 0, 2)
	if tired > 0 or stern > 0 or p.prisoner_of != "":
		warmth = 0


static func _gesture(t: float, start: float, peak: float, end: float, rest: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(end, rest, t))


func _blink(f: int) -> int:
	# 眼皮先半合再闭上，睁开时也过渡一格。疲惫时多停一会儿。
	var length := 4 + 2 * tired
	for start in [16, 94, 163, 102 if watch > 0 else -20, 212 if pace > 0 else -20]:
		var dt: int = f - start
		if dt >= 0 and dt < length:
			return 1 if dt == 0 or dt == length - 1 else 2
	return 0


## face 四个分量分别是眼神、眼皮、眉形、嘴角。眼睛先看过去，过几拍头才跟上。
func sample(tick: int) -> Dictionary:
	if not alive:
		return {"head":Vector2i.ZERO, "body":Vector2i.ZERO, "turn":0, "face":Vector4i.ZERO}
	var f := posmod(tick + phase, LOOP)
	var u := TAU * f / LOOP
	var breath := (3 + pace) * u + 0.38 * sin(u) + phase * 0.13
	var inhale := 0.5 + 0.5 * sin(breath - 0.22 * cos(breath))
	var follow := 0.5 + 0.5 * sin(breath - 0.46 - 0.20 * cos(breath - 0.46))
	var gaze := int(f >= 30 and f < 62)
	var yaw := _gesture(f, 32, 44, 60, 76)
	if watch >= 0:
		gaze -= int(f >= 126 and f < 158)
		yaw -= _gesture(f, 128, 140, 156, 172)
	if watch > 0:
		gaze += int(f >= 192 and f < 211)
		yaw += 0.65 * _gesture(f, 194, 202, 210, 222)
	if watch == 2:
		gaze -= int(f >= 78 and f < 89)
	if blind:
		gaze = 0
		yaw *= 0.25
	yaw *= side * (1.0 - 0.20 * tired)
	var nod := _gesture(f, 92, 99, 101, 112) - 0.28 * _gesture(f, 106, 113, 116, 124)
	var strength := 1.0 - 0.23 * tired + 0.10 * pace
	var drift := (1.28 * sin(2.0 * u + 0.36 * sin(u)) + 0.70 * sin(u + 0.82)) * strength * side
	var body := Vector2i(roundi(drift * 0.52 + yaw * 0.9), -roundi((3.8 - 0.65 * tired) * inhale))
	var head := Vector2i(roundi(drift + yaw * 3.5), roundi(-2.4 * follow + nod * 3.8 * strength - bearing * 1.6))
	var lift := _gesture(f, 34, 43, 52, 67) + _gesture(f, 133, 143, 148, 161) * 0.55
	var brow := roundi(lift * (1.0 + mini(2, curious) * 0.65))
	if stern > 0:
		brow = -1 if stern == 2 or absf(yaw) > 0.4 or nod > 0.2 else 0
	if tired > 0:
		brow = mini(0, brow)
	var smile := 0
	if stern == 0 and tired == 0:
		smile = roundi(_gesture(f, 53, 65, 81, 93) * (2 if warmth > 0 else 1))
		if warmth > 0:
			smile = maxi(smile, 1 + roundi(_gesture(f, 142, 154, 184, 198) * mini(1, warmth - 1)))
	var eyelid := _blink(f)
	if tired > 0 and (nod > 0.35 or (tired == 2 and f >= 145 and f < 176)):
		eyelid = maxi(1, eyelid)
	return {"head":head, "body":body, "turn":roundi(yaw), "face":Vector4i(gaze * side, eyelid, brow, smile)}
