extends TextureRect
## 用在人物、领主、玩家和事件头像上。一个控件只保留当前人的图层，复用同一张纹理。
const Motion := preload("res://scripts/portrait_motion.gd")
var person: Person
var motion: Motion
var painter: Portrait.Painter
var frame: Image
var _looks := {}
var _scale := 1
var _colors: Array[Image] = []
var _inks: Array[Image] = []
var _last := {}
var _tick := -1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_person(p: Person, day: int, armed := false) -> void:
	var look := p.looks(day)
	look.armed = armed
	var zoom := 2 if size.x >= Portrait.W * 2 else 1
	if person != p or _looks != look or zoom != _scale:
		person = p
		_looks = look
		_scale = zoom
		painter = Portrait.Painter.new()
		painter.prepare(look)
		frame = Image.create(Portrait.W * zoom, Portrait.H * zoom, false, Image.FORMAT_RGBA8)
		_colors.resize(3)
		_inks.resize(3)
		_layer(0, painter.back)
		_layer(1, painter.torso)
		_last = {}
		texture = null
	motion = Motion.new(p, day)
	set_process(p.alive)
	advance(_now())


func _now() -> int:
	return Time.get_ticks_msec() * Motion.FPS / 1000


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or motion == null:
		return
	var tick := _now()
	if tick != _tick:
		advance(tick)


func _layer(index: int, image: Image) -> void:
	_colors[index] = image
	_inks[index] = Portrait.outline(image)
	if _scale == 2:
		for layer in [_colors[index], _inks[index]]:
			layer.resize(frame.get_width(), frame.get_height(), Image.INTERPOLATE_NEAREST)


func _place(image: Image, at: Vector2i, cloth := false) -> void:
	var bounds := Rect2i(Vector2i.ZERO, frame.get_size())
	frame.blit_rect_mask(image, image, bounds, at)
	if cloth and at.y < 0:
		# 肩膀吸气抬起时，衣服仍然垂到画框的最下沿。
		var bottom := Rect2i(0, bounds.end.y - 1, bounds.end.x, 1)
		for y in range(bounds.end.y + at.y, bounds.end.y):
			frame.blit_rect_mask(image, image, bottom, Vector2i(at.x, y))


func advance(tick: int) -> void:
	_tick = tick
	var pose := motion.sample(tick)
	if pose == _last:
		return
	if _last.is_empty() or _last.turn != pose.turn or _last.face != pose.face:
		_layer(2, painter.expression(pose.turn, pose.face))
	_last = pose
	var head: Vector2i = pose.head
	var body: Vector2i = pose.body
	if _scale == 1:
		head = Vector2i((Vector2(head) * 0.5).round())
		body = Vector2i((Vector2(body) * 0.5).round())
	frame.fill(Color.TRANSPARENT)
	for layers in [_inks, _colors]:
		_place(layers[0], head)
		_place(layers[1], body, true)
		_place(layers[2], head)
	if texture == null:
		texture = ImageTexture.create_from_image(frame)
	else:
		(texture as ImageTexture).update(frame)
