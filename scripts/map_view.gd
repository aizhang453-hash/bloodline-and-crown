class_name MapView
extends Node2D
## 地图: 领地图按国家 (或公国、王国、帝国、家族) 上色, 能拖、能缩放、点一下选中一块领地。
## 第 5 块 (学三代): 同一个国家里不同主人的地之间画细线, 每个主人的地上画他的纹章 (国王加小王冠);
## 选中一个人 (人物窗口、领地窗口) 时, 他直辖的地亮起来, 他的封臣照常, 别的地方暗下去。
## 第 6 块: 被占领的地画斜条纹 (占领一方的颜色); 地图上画军队 (小旗子, 写着人数)、打仗 (交叉的剑)、围城 (塔和进度);
## 点自己的军队选中它, 再右键点一块地让它走过去。
## 地图上的坐标就是领地图的像素坐标 (一个像素 0.5 公里)。

signal county_clicked(index: int)   # 0 = 点在海上
signal county_hovered(index: int)
signal county_right_clicked(index: int)   # 右键点 (选中了军队时: 走过去)
signal army_clicked(id: int)

enum Mode { REALM, DUCHY, KINGDOM, EMPIRE, HOUSE, FAITH, TERRAIN, CULTURE }
const MODE_NAMES := ["国家", "公国", "王国", "帝国", "家族", "宗教", "地形", "文化"]
const Art := preload("res://scripts/settlement_art.gd")
const DETAIL_ZOOM := 1.15
const TERRAIN_ZOOM := 1.35
const SHIELD_ZOOM := 1.0      # 放大到这么大才画纹章 (再远只看国家, 跟三代的「纸地图」一样)
const SHIELD_PX := 30.0        # 纹章在屏幕上多大
const KINGDOM_COLORS := {"atlantic": "527d8a", "england": "a8433a", "scotland": "3d6299", "wales": "418a4b", "ireland": "c4a24c",
		"danelaw": "5a5f6b", "k_isles": "2f7f86", "k_cumbria": "7a5d9c"}   # 后三个是特别决议建立的王国 (第 8 块)
const EMPIRE_COLOR := Color("7b5a8f")
const ZOOM_MIN := 0.29
const ZOOM_MAX := 6.0
const KEY_PAN_SPEED := 900.0  # 每秒多少屏幕像素
const CLICK_SLOP := 6.0       # 按下去动了这么多像素以内算「点」, 再多就算「拖」
const SEA_PAD := 3000.0       # 领地图外面再铺这么宽的海 (缩到最小也看不到边)
const ARMY_PX := Vector2(58, 24)  # 军队的小牌子在屏幕上多大 (上面再插一面小旗)

var world: World
var pmap: ProvinceMap
var sheet := 0
var mode := Mode.REALM
var hovered := 0
var selected := 0
var focus_person := ""         # 选中的人 (他的地亮起来); 空 = 没选
var _sea_bends := {}
var travel_preview := {}  # 只有旅行筹备界面接管地图点选
var plan_county := ""  # 筹备活动时圈出目的地, 保留玩家原先的选中状态
var march_stops := []        # 尚未下达的途经地只属于本次选择
var add_stop := false
var selected_army := -1:
	set(value):
		if value != selected_army:
			march_stops.clear()
		selected_army = value
var hovered_army := -1
var camera := Camera2D.new()
var overlay := MapOverlay.new()

var _sprite := Sprite2D.new()
var _material := ShaderMaterial.new()
var _lookup := Image.create(1, 2, false, Image.FORMAT_RGBA8)
var _lookup_tex: ImageTexture
var _dragging := false
var _drag_moved := 0.0
var _time := 0.0
var _lord_codes := {}           # 主人的 id -> 编号 (第 2 行用)


func _init(p_world: World, p_pmap: ProvinceMap) -> void:
	world = p_world
	pmap = p_pmap


func _ready() -> void:
	_material.shader = load("res://shaders/map.gdshader")
	_sprite.texture = pmap.texture
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(-SEA_PAD, -SEA_PAD, world.map_size.x + 2 * SEA_PAD, world.map_size.y + 2 * SEA_PAD)
	_sprite.position = Vector2(-SEA_PAD, -SEA_PAD)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.material = _material
	add_child(_sprite)
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.view = self
	add_child(overlay)
	add_child(camera)
	camera.make_current()
	_lookup = Image.create(world.counties.size() + world.islands.size() + 1, 4, false, Image.FORMAT_RGBA8)
	_lookup_tex = ImageTexture.create_from_image(_lookup)
	_material.set_shader_parameter("lookup", _lookup_tex)
	_material.set_shader_parameter("provinces", pmap.texture)
	refresh_colors()
	switch_sheet(0)


func switch_sheet(index: int) -> void:
	if index < 0 or index>=world.atlas.sheets.size():
		return
	sheet = index
	_sea_bends.clear()
	clear_hover()
	set_selected(0)
	pmap.page(world.atlas,index)
	_sprite.texture = pmap.texture
	_sprite.region_rect = Rect2(-SEA_PAD,-SEA_PAD,pmap.size().x+2*SEA_PAD,pmap.size().y+2*SEA_PAD)
	_sprite.position = pmap.origin - Vector2.ONE*SEA_PAD
	_material.set_shader_parameter("provinces",pmap.texture)
	_material.set_shader_parameter("first_id",pmap.after)
	_material.set_shader_parameter("id_shift",pmap.shift)
	show_all()


## 安排旅行时，右侧留给行程单。跨图只取当前分区的地标。
func frame_trip(stop := "") -> void:
	if travel_preview.is_empty():
		return
	var route: Dictionary = travel_preview.route
	var points: Array = [route.origin] + route.path.map(func(e: Array) -> String: return e[0])
	if stop == "rome":
		stop = Activities.ROME_GATE
	if stop != "" and world.by_id.has(stop):
		var page: int = world.by_id[stop].get("sheet", 0)
		if sheet != page:
			switch_sheet(page)
		points = [stop]
	var bounds := Rect2()
	var found := false
	for id in points:
		var c: Dictionary = world.by_id.get(id, {})
		if c.is_empty() or c.get("sheet", 0) != sheet:
			continue
		bounds = bounds.expand(c.seat) if found else Rect2(c.seat, Vector2.ZERO)
		found = true
	if not found:
		bounds = Rect2(pmap.origin, Vector2(pmap.size()))
	var z := clampf(minf(755.0 / maxf(1.0, bounds.size.x), 630.0 / maxf(1.0, bounds.size.y)), ZOOM_MIN, 2.15)
	camera.position = bounds.get_center() + Vector2(414, 46) / z
	set_zoom(z)


func show_all() -> void:
	camera.position = pmap.origin + Vector2(pmap.size()) / 2.0
	var fit := get_viewport_rect().size / Vector2(pmap.size())
	set_zoom(minf(fit.x * 0.90,fit.y * 0.97))


func focus(p: Vector2, zoom := -1.0) -> void:
	var turn := world.atlas.at(p)
	if turn!=sheet:
		switch_sheet(turn)
	camera.position = p
	if zoom > 0:
		set_zoom(zoom)
	_clamp_camera()


func set_zoom(z: float) -> void:
	z = clampf(z, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)
	_clamp_camera()
	overlay.queue_redraw()


func zoom() -> float:
	return camera.zoom.x


func set_mode(m: int) -> void:
	mode = m
	refresh_colors()


func set_selected(index: int) -> void:
	selected = index
	_material.set_shader_parameter("selected", index)
	overlay.queue_redraw()


## 选中一个人: 他直辖的地亮起来, 他下面的封臣照常, 别的暗下去 (空 = 不选)
func set_focus_person(id: String) -> void:
	if id == focus_person:
		return
	focus_person = id
	refresh_colors()


## 这块地在选中的人下面吗 (主人是他, 或者主人一层层往上是他)
func _under(c: Dictionary, p: Person) -> int:
	var lord: Person = world.people[c.lord]
	if lord == p:
		return 2
	var up := world.liege_of(lord)
	for i in 4:
		if up == null:
			return 0
		if up == p:
			return 1
		up = world.liege_of(up)
	return 0


## 家族的颜色: 统治家族跟国家一样; 别的家族按名字算一个固定的颜色 (同一个家族每次一样)
func house_color(house: String) -> Color:
	if world.houses.has(house) and world.houses[house].color != Color(0.4, 0.4, 0.42):
		return world.houses[house].color
	return Color.from_hsv(fmod(float(hash(house) % 997) / 997.0 + 0.13, 1.0), 0.5, 0.72)


## 按现在的地图模式重新上色。领地换了主人以后也要调一次。
func refresh_colors() -> void:
	for entry in world.islands:
		_lookup.set_pixel(entry.county.index, 0, Color("8b9994"))
	for c in world.counties:
		var col: Color
		var group: int
		match mode:
			Mode.REALM:
				var r: Dictionary = world.realm_of(c)
				col = r.color
				group = r.index
			Mode.DUCHY:
				group = world.duchies.keys().find(c.duchy) + 1
				col = Color.from_hsv(fmod(group * 0.618034, 1.0), 0.42, 0.78)
			Mode.KINGDOM:
				var k: String = world.duchy_of(c).kingdom
				group = world.kingdoms.keys().find(k) + 1
				col = Color(KINGDOM_COLORS.get(k,world.kingdoms[k].get("color","887360")))
			Mode.HOUSE:
				var r2: Dictionary = world.realm_of(c)
				col = house_color(world.people[c.lord].house)
				group = r2.index
			Mode.FAITH:
				group = world.church.all_rites().find(c.rite) + 1
				col = Rites.color(c.rite)
			Mode.CULTURE:
				group = world.cultures.all.keys().find(c.folk) + 1
				col = Color(world.cultures.all[c.folk].color)
			Mode.TERRAIN:
				group = Land.TERRAIN.keys().find(c.terrain) + 1
				col = Color(Land.terrain(c).color)
			_:
				group = 2 if c.has("routes") else 1
				col = Color(KINGDOM_COLORS.atlantic) if c.has("routes") else EMPIRE_COLOR
				if c.has("sheet"):
					group = 2+int(c.sheet)
					col = Color("83745b")
		# 同一个国家里不同主人之间画细线 (国家、家族模式才分)
		var lord_code := group
		if mode in [Mode.REALM, Mode.HOUSE]:
			lord_code = _lord_codes.get(c.lord, 0)
			if lord_code == 0:
				lord_code = _lord_codes.size() + 1
				_lord_codes[c.lord] = lord_code
		# 选中了一个人: 他直辖的亮, 他的封臣照常, 同一个国家别的暗一些, 别的国家更暗
		if focus_person != "" and world.people.has(focus_person) and mode in [Mode.REALM, Mode.HOUSE]:
			var fp: Person = world.people[focus_person]
			match _under(c, fp):
				2:
					col = col.lightened(0.28)
				1:
					pass
				_:
					col = col.darkened(0.35 if c.holder == world.realm_of_person(fp) else 0.55)
		_lookup.set_pixel(c.index, 0, col)
		_lookup.set_pixel(c.index, 1, Color8(group >> 8, group & 255, 0))
		_lookup.set_pixel(c.index, 2, Color8(lord_code >> 8, lord_code & 255, 0))
		_lookup.set_pixel(c.index, 3, occupier_color(c) if c.occupier != "" else Color(0, 0, 0, 0))
	_lookup_tex.update(_lookup)
	overlay.queue_redraw()


## 占领者的颜色 (他国家的颜色; 造反的封臣用家族的颜色)
func occupier_color(c: Dictionary) -> Color:
	var p: Person = world.people.get(c.occupier)
	if p == null:
		return Color(0.2, 0.2, 0.2)
	if p.realm != "" and world.realms.has(p.realm):
		return (world.realms[p.realm].color as Color).darkened(0.15)
	return house_color(p.house).darkened(0.15)


## 军队的小牌子在屏幕上的位置 (屏幕坐标)
## 出门的人在哪 (在两块地中间)
## 用地图上的海面给港口连线找弧度。这里只画示意线，不改变航程。
func sea_position(a: Vector2, b: Vector2, t: float) -> Vector2:
	var key := Rect2(a, b-a)
	if not _sea_bends.has(key):
		var bend := Vector2.ZERO
		var best := INF
		for amount in [0.0, 0.17, -0.17, 0.34, -0.34, 0.52, -0.52]:
			var offset: Vector2 = (b-a).orthogonal() * amount
			var score := absf(amount) * 2.0
			for i in range(1, 16):
				var f := i / 16.0
				if pmap.index_at(a.lerp(b, f) + offset * (4*f*(1-f))) != 0:
					score += 1.0
			if score < best:
				best = score
				bend = offset
			if score == 0:
				break
		_sea_bends[key] = bend
	return a.lerp(b, t) + _sea_bends[key] * (4*t*(1-t))


func traveller_pos(p: Person) -> Vector2:
	var j := p.journey
	var here: String = j.at if world.by_id.has(j.at) else Activities.ROME_GATE
	var from: Vector2 = world.by_id[here].seat
	if j.path.is_empty() or not world.by_id.has(j.path[0][0]) or not world.by_id.has(j.at):
		return from
	if world.by_id[here].get("sheet", 0) != world.by_id[j.path[0][0]].get("sheet", 0):
		return from
	var t := clampf(float(j.leg) / maxf(1.0, float(j.path[0][1])), 0.0, 1.0)
	var to: Vector2 = world.by_id[j.path[0][0]].seat
	return sea_position(from, to, t) if j.path[0][2] and world.by_id[here].get("sheet", 0) == sheet else from.lerp(to,t)


func army_rect(a: Dictionary) -> Rect2:
	var here := world.warfare.army_pos(a)
	var c := map_to_screen(here)
	# 同一地点的主力和分队各有自己的牌子，绘制和点击使用同一个矩形。
	var rank := 0
	var size := 1
	for unit in world.warfare.armies.values():
		if unit.id != a.id and unit.owner == a.owner and world.warfare.army_pos(unit).is_equal_approx(here):
			size += 1
			if int(unit.id) < int(a.id):
				rank += 1
	if size > 1:
		var columns := mini(4, size)
		c += Vector2((rank % columns - (columns - 1) * 0.5) * (ARMY_PX.x + 10.0), (rank / columns) * 56)
	return Rect2(c - Vector2(ARMY_PX.x / 2.0, ARMY_PX.y / 2.0 - 18.0), ARMY_PX)


## 屏幕上这一点是哪支军队 (自己的优先), 没有是 -1
func army_at(screen_pos: Vector2) -> int:
	var found := -1
	for a in world.warfare.armies.values():
		if army_rect(a).grow(4).has_point(screen_pos):
			if a.owner == world.player:
				return a.id
			found = a.id
	return found


## 屏幕上一点 (1920×1080 的画面坐标) 在地图上是哪里
func screen_to_map(p: Vector2) -> Vector2:
	return camera.position + (p - get_viewport_rect().size / 2.0) / zoom()


func map_to_screen(p: Vector2) -> Vector2:
	return (p - camera.position) * zoom() + get_viewport_rect().size / 2.0


func _process(delta: float) -> void:
	_time += delta
	_material.set_shader_parameter("time_s", _time)
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1
	if pan != Vector2.ZERO:
		camera.position += pan.normalized() * KEY_PAN_SPEED * delta / zoom()
		_clamp_camera()
		_update_hover(get_viewport().get_mouse_position())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
			_zoom_at(mb.position, zoom() * factor)
			get_viewport().set_input_as_handled()
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if mb.pressed:
				_dragging = true
				_drag_moved = 0.0
			else:
				_dragging = false
				if mb.button_index == MOUSE_BUTTON_LEFT and _drag_moved < CLICK_SLOP:
					var aid := army_at(mb.position) if travel_preview.is_empty() else -1
					if aid >= 0:
						army_clicked.emit(aid)
					else:
						county_clicked.emit(_active_county(mb.position))
				elif mb.button_index == MOUSE_BUTTON_RIGHT and _drag_moved < CLICK_SLOP:
					add_stop = mb.shift_pressed
					county_right_clicked.emit(_active_county(mb.position))
					add_stop = false
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			_drag_moved += mm.relative.length()
			if _drag_moved >= CLICK_SLOP:
				camera.position -= mm.relative / zoom()
				_clamp_camera()
		_update_hover(mm.position)
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		_zoom_at(mg.position, zoom() * mg.factor)
	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		camera.position += pg.delta * 12.0 / zoom()
		_clamp_camera()


func _zoom_at(screen_pos: Vector2, z: float) -> void:
	var before := screen_to_map(screen_pos)
	set_zoom(z)
	camera.position = before - (screen_pos - get_viewport_rect().size / 2.0) / zoom()
	_clamp_camera()


func _active_county(screen_pos: Vector2) -> int:
	var i := pmap.index_at(screen_to_map(screen_pos))
	return i if i <= world.counties.size() else 0


func _update_hover(screen_pos: Vector2) -> void:
	var ha := army_at(screen_pos) if travel_preview.is_empty() else -1
	if ha != hovered_army:
		hovered_army = ha
		overlay.queue_redraw()
	var i := _active_county(screen_pos)
	if i != hovered:
		hovered = i
		_material.set_shader_parameter("hovered", i)
		county_hovered.emit(i)


func clear_hover() -> void:
	if hovered != 0:
		hovered = 0
		_material.set_shader_parameter("hovered", 0)
		county_hovered.emit(0)


func _clamp_camera() -> void:
	var half := get_viewport_rect().size / 2.0 / zoom()
	var size := Vector2(pmap.size())
	var p := camera.position-pmap.origin
	for axis in 2:
		if axis == 0 and (not travel_preview.is_empty() or plan_county != ""):
			p.x = clampf(p.x, half.x * 0.24, size.x + half.x * 0.65)
			continue
		if half[axis] * 2.0 >= size[axis]:
			p[axis] = size[axis] / 2.0
		else:
			p[axis] = clampf(p[axis], half[axis] - 80.0, size[axis] - half[axis] + 80.0)
	camera.position = p+pmap.origin
	overlay.queue_redraw()


## 地图上面一层: 海岸线、都城的点、国家和领地的名字
class MapOverlay:
	extends Node2D

	var view: MapView

	func _draw() -> void:
		var z := view.zoom()
		var w := view.world
		for river in w.atlas.sheets[view.sheet].rivers:
			if (z < 0.56 and river.rank >= 8) or (z < 1.1 and river.rank > 8):
				continue
			var line: PackedVector2Array = river.points
			var size_px := clampf((10.0-river.rank)*0.19 + minf(z,1.6)*0.4,0.8,2.1)
			draw_polyline(line,Color("364f53be"),(size_px+1.1)/z,true)
			draw_polyline(line,Color("86a7a8"),size_px/z,true)
		for ring in w.coastline if view.sheet==0 else []:
			draw_polyline(ring, Color("b7cfb739"), 5.5 / z, false)
			draw_polyline(ring, Color("2f2921dc"), 1.45 / z, true)
		if view.mode == MapView.Mode.TERRAIN:  # 路画在地形地图上: 越好越粗 (第 15 块第二版)
			for k in w.trade.roads:
				var lv := int(w.trade.roads[k].lv)
				if lv > 0:
					var ds: PackedStringArray = k.split("|")
					var a: Vector2 = w.trade.hub(ds[0]).seat
					var b: Vector2 = w.trade.hub(ds[1]).seat
					draw_line(a, b, Color(0.2, 0.13, 0.08, 0.85), (2.5 + lv * 1.2) / z, true)
					draw_line(a, b, Color(0.93, 0.85, 0.66, 0.95), (1.0 + lv * 0.8) / z, true)
		var names := []
		# 在地图坐标下排字，平移相机时标签保持稳定。先为图标、军队和皇冠留位。
		var occupied: Array[Rect2] = []
		for army in w.warfare.armies.values():
			occupied.append(Rect2(w.warfare.army_pos(army) - Vector2(34, 24) / z, Vector2(68, 48) / z))
		for siege in w.warfare.sieges:
			occupied.append(Rect2(w.by_id[siege].seat - Vector2(71, 10) / z, Vector2(42, 43) / z))
		for battle in w.warfare.battles.values():
			occupied.append(Rect2(w.by_id[battle.loc].seat - Vector2(18, 64) / z, Vector2(36, 36) / z))
		if z >= MapView.TERRAIN_ZOOM:
			_terrain(z)
		for entry in w.islands:
			names.append([entry.county.center, entry.name])
		if z >= 1.0:
			var detail := z >= MapView.DETAIL_ZOOM
			var bounds := Rect2(view.screen_to_map(Vector2.ZERO), get_viewport_rect().size / z).grow(130)
			var visible_towns := []
			for c in w.counties:
				if c.get("sheet",0)!=view.sheet or not bounds.has_point(c.seat):
					continue
				if c.index==view.selected:
					visible_towns.push_front(c)
				else:
					visible_towns.append(c)
			for c in visible_towns:
				var label: Vector2 = c.seat + Vector2(0, 15 / z)
				var tile := _settlement_rect(c.seat, z)
				var fits := detail and not _blocked(tile,occupied)
				if fits and c.index!=view.selected:
					for other in visible_towns:
						if other.index!=c.index and tile.grow(3/z).has_point(other.seat):
							fits=false
							break
				if fits:
					occupied.append(tile)
					label.y = tile.end.y + 14 / z
					draw_texture_rect(MapView.Art.texture(MapView.Art.map_key(w,c)), tile, false)
				else:
					occupied.append(Rect2(c.seat - Vector2.ONE * (3 / z), Vector2.ONE * (6 / z)))
					draw_circle(c.seat, 2.6 / z, Color(0.12, 0.1, 0.07, 0.9))
				names.append([label, c.name])
		if not w.memory.s.sick.is_empty():
			_outbreaks(z, occupied)
		if z >= MapView.SHIELD_ZOOM and view.mode in [MapView.Mode.REALM, MapView.Mode.HOUSE]:
			for sh in shields():
				var crest := _shield(sh,z,occupied)
				if crest.has_area():
					occupied.append(crest)
		if view.plan_county != "" and w.by_id.has(view.plan_county):
			var target: Vector2 = w.by_id[view.plan_county].seat
			var d := 0.55 * _settlement_rect(target, z).size.x
			for corner in 4:
				var a := (corner + 0.3) * PI * 0.5
				draw_arc(target, d, a, a + 0.63, 9, Color("2c2520"), 4.0 / z)
				draw_arc(target, d, a, a + 0.63, 9, Color("d0bc8f"), 2.0 / z)
		# 用屏幕像素写字。拉近时只写郡, 拉远时只写国家。
		for item in names:
			_label(item[0], item[1], 16, z, false, occupied)
		if z < 1.0:
			for g in _groups():
				var size := clampf(sqrt(g.area) * 0.11, 18.0, 150.0)
				size = minf(size, g.width * 0.85 / maxf(1.0, g.text.length()))
				if size * z >= 11.0:
					_label(g.pos, g.text, clampi(roundi(size * z), 15, 44), z, true, occupied)
		_war_marks(z)
		if not view.travel_preview.is_empty():
			_trip_marks(z)

	## 金色为陆路，蓝色为水路。跨图在两头各画驿站，不能用屏幕直线代替航线。
	func _trip_marks(z: float) -> void:
		var w := view.world
		var q: Dictionary = view.travel_preview.route
		var via: Array = view.travel_preview.via
		var points: Array = [q.origin] + q.path.map(func(e: Array) -> String: return e[0])
		var pins := {}
		var k := 1.0 / z
		for i in points.size():
			var id: String = points[i]
			var c: Dictionary = w.by_id.get(id, {})
			if c.is_empty() or c.get("sheet", 0) != view.sheet:
				continue
			var at: Vector2 = c.seat
			var mark := ""
			if i > 0:
				var prev: Dictionary = w.by_id.get(points[i-1], {})
				var leg: Dictionary = q.legs[i-1]
				if prev.get("sheet", 0) == view.sheet and not prev.is_empty():
					var a: Vector2 = prev.seat
					if i == 1 and view.travel_preview.get("tracking", false) and w.me() != null and not w.me().journey.is_empty():
						a = view.traveller_pos(w.me())
					var ink := Color("99d8f4") if leg.sea else Color("ffe39c")
					if leg.sea:
						var t := 0.0
						if i == 1 and view.travel_preview.get("tracking", false):
							t = float(w.me().journey.get("leg", 0)) / float(q.path[0][1])
						_sailing(prev.seat, at, t, ink, k, true)
					else:
						draw_line(a, at, Color("211d1cda"), 7 * k, true)
						draw_line(a, at, ink, 3 * k, true)
					if not leg.sea and at.distance_to(a) > 54 * k:
						var d := a.direction_to(at)
						var m := a.lerp(at, 0.55)
						for side in [-1, 1]:
							draw_line(m, m - d.rotated(0.60 * side) * 10 * k, ink, 3 * k, true)
				else:
					mark = "驿"
			if i + 1 < points.size() and (not w.by_id.has(points[i+1]) or w.by_id[points[i+1]].get("sheet", 0) != view.sheet):
				mark = "驿"
			if via.has(id):
				mark = str(via.find(id) + 1)
			if id == q.origin or id == q.end:
				mark = "起" if id == q.origin else "终"
			if id == q.origin and view.travel_preview.get("tracking", false):
				continue
			if not pins.has(id) or mark != "":
				pins[id] = mark
		var font := Look.font("sans")
		for id in pins:
			var at: Vector2 = w.by_id[id].seat
			var mark: String = pins[id]
			var risk := w.activities.routes.sick(id)
			var edge := Color("ff997c") if risk else Color("ffe1a0")
			var fill := Color("872f27") if risk else (Color("295349") if via.has(id) else Color("382e25"))
			draw_set_transform(at, 0.0, Vector2.ONE * k)
			var radius := 14 if mark != "" else (7 if risk or q.sights.has(id) else 5)
			draw_circle(Vector2.ZERO, radius + 2, Color("201912"))
			draw_circle(Vector2.ZERO, radius, fill)
			draw_circle(Vector2.ZERO, radius, edge, false, 2, true)
			if mark != "":
				draw_string(font, Vector2(-12, 6), mark, HORIZONTAL_ALIGNMENT_CENTER, 24, 17, Look.TEXT)
			elif q.sights.has(id):
				draw_circle(Vector2.ZERO, 3, Color("ffe1a0"))
			draw_set_transform(Vector2.ZERO)

	## 底纹随地图移动, 固定格点加小偏移, 不动世界随机数。图块四角都在同一块地上才画。
	func _terrain(z: float) -> void:
		var top := view.screen_to_map(Vector2.ZERO)
		var bottom := view.screen_to_map(get_viewport_rect().size)
		var alpha := 0.6 if view.mode == MapView.Mode.TERRAIN else 0.28
		var size := Vector2(21, 13)
		for y in range(floori(top.y / 43) - 1, ceili(bottom.y / 43) + 1):
			for x in range(floori(top.x / 54) - 1, ceili(bottom.x / 54) + 1):
				var n := absi(hash(Vector2i(x, y)))
				var p := Vector2(x * 54 + n % 27, y * 43 + (n / 27) % 23)
				var idx := view.pmap.index_at(p)
				if idx <= 0 or idx > view.world.counties.size():
					continue
				var c := view.world.county_at(idx)
				if c.is_empty() or p.distance_to(c.seat) < 33.0:
					continue
				if view.pmap.index_at(p + size) != idx or view.pmap.index_at(p + Vector2(size.x, 0)) != idx or view.pmap.index_at(p + Vector2(0, size.y)) != idx:
					continue
				var tex := MapView.Art.texture("land_" + String(c.terrain))
				draw_texture_rect(tex, Rect2(p, size), false, Color(1, 1, 1, alpha))

	func _blocked(r:Rect2,others:Array[Rect2]) -> bool:
		for other in others:
			if r.intersects(other):
				return true
		return false

	func _settlement_rect(seat: Vector2, z: float) -> Rect2:
		var scale_px := clampf(z * 0.35, 0.8, 1.25) if view.world.atlas.revision>0 else clampf(z * 0.55,1.0,2.0)
		var size := Vector2(MapView.Art.SIZE) * scale_px / z
		return Rect2(seat - size * Vector2(0.5, 0.62), size)

	## 打仗的东西: 围城 (塔和进度条)、打仗 (交叉的剑)、军队 (小旗子和人数; 选中的军队画出要走的路)
	func _war_marks(z: float) -> void:
		var w := view.world
		var wf := w.warfare
		var k := 1.0 / z
		for loc in wf.sieges:
			var c: Dictionary = w.by_id[loc]
			var s: Dictionary = wf.sieges[loc]
			var p: Vector2 = c.seat + Vector2(-50, 8) * k  # 军队牌子的左边
			draw_circle(p, 16 * k, Color(0.1, 0.1, 0.1, 0.8))
			Icons.draw(self, "tower", p, 24 * k, Color("e0d0a0"))
			var bar := Rect2(p + Vector2(-20, 18) * k, Vector2(40, 6) * k)
			draw_rect(bar, Color(0.1, 0.1, 0.1, 0.9))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(s.progress / wf.siege_needed(c), 0.0, 1.0), bar.size.y)), Color("d9b44a"))
		for b in wf.battles.values():
			var c: Dictionary = w.by_id[b.loc]
			draw_circle(c.seat - Vector2(0, 46) * k, 17 * k, Color(0.5, 0.1, 0.08, 0.9))
			Icons.draw(self, "swords", c.seat - Vector2(0, 46) * k, 26 * k, Color("f0e0c0"))
		var sel: Dictionary = wf.armies.get(view.selected_army, {})
		if sel.has("raid"):
			var rid: String = w.people[sel.owner].realm
			for loc in wf.raids.recent:
				if wf.raids.until(rid, loc) > w.today and w.by_id.has(loc):
					var at: Vector2 = w.by_id[loc].seat + Vector2(17, -22) * k
					draw_circle(at, 10 * k, Color("302c27"))
					Icons.draw(self, "torch", at, 16 * k, Color("ac9880"))
		if not sel.is_empty() and not sel.path.is_empty():
			var pts := PackedVector2Array([wf.army_pos(sel)])
			for e in sel.path:
				pts.append(w.by_id[e[0]].seat)
			for i in pts.size() - 1:
				_dashed(pts[i], pts[i + 1], Color("c0b18b"), 3.0 * k, 10.0 * k)
			draw_circle(pts[pts.size() - 1], 6 * k, Color("c0b18b"))
		if not sel.is_empty() and not view.march_stops.is_empty():
			var point := wf.army_pos(sel)
			for stop in view.march_stops:
				var target: Vector2 = w.by_id[stop].seat
				if w.atlas.at(point) == w.atlas.at(target):
					_dashed(point, target, Color("829a90"), 2.0 * k, 9.0 * k)
				draw_circle(target, 8 * k, Color("b5c5ac"), false, 3 * k)
				point = target
		for a in wf.armies.values():
			_army(a, z)
		_travellers(z)

	## 出门的人 (第 18 块): 你自己, 和跟你去同一个活动的人; 办活动的地方画一个小图标
	func _travellers(z: float) -> void:
		var w := view.world
		var m := w.me()
		if m == null:
			return
		var k := 1.0 / z
		var a := w.activities.current(m)
		var who := [m]
		if not a.is_empty():
			if w.by_id.has(a.place):
				var spot: Vector2 = w.by_id[a.place].seat
				draw_circle(spot, 19 * k, Color(0.08, 0.08, 0.09, 0.92))
				draw_arc(spot, 19 * k, 0, TAU, 28, Icons.GOLD, 2.0 * k, true)
				Icons.draw(self, Activities.KINDS[a.kind].icon, spot, 26 * k, Icons.GOLD)
			for id in w.activities.members(a):
				if id != m.id:
					who.append(w.people[id])
		for p in who:
			if p.journey.is_empty() or not p.journey.has("act") or p.journey.path.is_empty():
				continue
			var at := view.traveller_pos(p)
			if p == m and view.travel_preview.is_empty():
				var last := at
				var here: String = p.journey.at
				for e in p.journey.path:
					if not w.by_id.has(e[0]):
						break
					if w.by_id.has(here) and w.by_id[here].get("sheet", 0) == view.sheet and w.by_id[e[0]].get("sheet", 0) == view.sheet:
						if e[2]:
							var portion := float(p.journey.leg) / float(e[1]) if e == p.journey.path[0] and here == p.journey.at else 0.0
							_sailing(w.by_id[here].seat, w.by_id[e[0]].seat, portion, Color("bcdeed"), k, false)
						else:
							_dashed(last, w.by_id[e[0]].seat, Color(0.95, 0.9, 0.75, 0.9), 2.5 * k, 8.0 * k)
					here = e[0]
					last = w.by_id[e[0]].seat
			var r := (15.0 if p == m else 11.0) * k
			draw_circle(at, r, Color(0.08, 0.08, 0.09, 0.95))
			draw_circle(at, r * 0.82, view.house_color(p.house) if p.house != "" else Color("6a6e78"))
			Icons.draw(self, "bust", at, r * 1.25, Icons.PARCHMENT)
			draw_arc(at, r, 0, TAU, 24, Icons.GOLD if p == m else Color(0.6, 0.55, 0.45), 2.0 * k, true)

	func _sailing(a: Vector2, b: Vector2, start: float, ink: Color, k: float, planning: bool) -> void:
		var n := maxi(4, ceili(a.distance_to(b) * (1.0 - start) / (9.0 * k)))
		var shape := PackedVector2Array()
		for i in range(n+1):
			shape.append(view.sea_position(a, b, lerpf(start, 1.0, float(i)/n)))
		if planning:
			draw_polyline(shape, Color("1b2833e6"), 6*k, true)
		for i in range(0,n,2):
			draw_line(shape[i],shape[i+1],ink,3*k,true)
		if planning and n > 15:
			var middle: Vector2 = shape[n/2]
			draw_circle(middle,14*k,Color("162d39"))
			draw_circle(middle,14*k,ink,false,1.3*k,true)
			Icons.draw(self,"ship",middle,20*k,ink)

	func _dashed(a: Vector2, b: Vector2, col: Color, width: float, dash: float) -> void:
		var d := a.distance_to(b)
		var n := maxi(1, int(d / dash))
		for i in range(0, n, 2):
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, minf(1.0, float(i + 1) / n)), col, width)

	## 一支军队: 一面小旗 (国家的颜色) 插在写着人数的牌子上; 自己的金边, 跟你打仗的红边, 选中的亮
	func _army(a: Dictionary, z: float) -> void:
		var w := view.world
		var wf := w.warfare
		var k := 1.0 / z
		var owner: Person = w.people[a.owner]
		var r := view.army_rect(a)
		var size := r.size * k
		var rect := Rect2(view.screen_to_map(r.position), size)
		var col: Color = w.realms[owner.realm].color if owner.realm != "" and w.realms.has(owner.realm) else view.house_color(owner.house)
		var edge := Color(0.1, 0.08, 0.06)
		if a.owner == w.player:
			edge = Icons.GOLD
		elif w.player != "" and (wf.hostile(a.owner, w.player) or (a.has("raid") and a.raid.foes.has(w.people[w.player].realm))):
			edge = Color("ab7460")
		var lit: bool = view.selected_army == a.id or view.hovered_army == a.id
		if a.has("raid"):
			var mark := rect.position + Vector2(-14, 12) * k
			draw_circle(mark, 12.0 * k, Color("292620"))
			Icons.draw(self, "ship" if a.sea and not a.path.is_empty() else "torch", mark, 19.0 * k, Color("cbb79b"))
			if int(a.raid.need) > 0:
				var bar := Rect2(rect.position + Vector2(0, 25) * k, Vector2(58, 5) * k)
				draw_rect(bar, Color("292620"))
				bar.size.x *= float(a.raid.days) / float(a.raid.need)
				draw_rect(bar, Color("c6ac83"))
		# 旗杆和旗子
		var pole := rect.position + Vector2(size.x * 0.18, 0)
		draw_line(pole, pole - Vector2(0, 28 * k), Color(0.12, 0.09, 0.06), 3.0 * k)
		var flag := PackedVector2Array([pole - Vector2(0, 28 * k), pole + Vector2(20 * k, -22 * k), pole - Vector2(0, 15 * k)])
		draw_colored_polygon(flag, col)
		flag.append(flag[0])
		draw_polyline(flag, Color(0.95, 0.9, 0.75), 1.5 * k)
		draw_rect(rect, Color(0.08, 0.08, 0.09, 0.92))
		draw_rect(Rect2(rect.position, Vector2(6 * k, size.y)), col)
		draw_rect(rect, edge.lightened(0.3) if lit else edge, false, (3.0 if lit else 2.0) * k)
		var font := Look.font("sans")
		var t := str(int(wf.soldiers(a)))
		var fs := maxi(1, int(15 * k))
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, rect.position + Vector2(size.x / 2.0 - tw / 2.0 + 3 * k, size.y * 0.72), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.92, 0.85))
		if int(a.retreat) > 0 or int(a.gather) > 0:
			draw_rect(rect, Color(0.05, 0.05, 0.05, 0.35))
		if a.owner == w.player and Warfare.Supply.enabled(w):
			var amount := Warfare.Supply.stock(a)
			var bar := Rect2(rect.position + Vector2(0, 27 * k), Vector2(ARMY_PX.x * k, 4 * k))
			draw_rect(bar, Color("302c27"))
			bar.size.x *= amount / Warfare.Supply.RATIONS
			draw_rect(bar, Color("ab7460") if amount < 15.0 else Color("a7ae84"))

	## 每个有领地的人一个纹章, 放在他直辖的地中间: [{person, pos, king}]
	func shields() -> Array:
		var w := view.world
		var by_lord := {}
		for c in w.counties:
			if c.get("sheet",0)!=view.sheet:
				continue
			if not by_lord.has(c.lord):
				by_lord[c.lord] = {"sum": Vector2.ZERO, "area": 0.0, "seats":[]}
			by_lord[c.lord].seats.append(c.seat)
			var px := float(c.area_km2)
			by_lord[c.lord].sum += c.center * px
			by_lord[c.lord].area += px
		var out := []
		for id in by_lord:
			var p: Person = w.people[id]
			var mid: Vector2 = by_lord[id].sum / by_lord[id].area
			var nearest: Vector2 = by_lord[id].seats[0]
			for seat in by_lord[id].seats:
				if mid.distance_squared_to(seat) < mid.distance_squared_to(nearest):
					nearest = seat
			out.append({"person": p, "pos": mid, "king": p.realm != "", "seat":nearest})
		return out

	## 一个纹章 (屏幕上大小不变): 国王画国家的纹章, 上面一顶小王冠; 封臣画家族的纹章
	func _shield(sh: Dictionary, z: float, occupied:Array[Rect2]) -> Rect2:
		var w := view.world
		var s := MapView.SHIELD_PX / z
		var p: Person = sh.person
		# 纹章放在离领地重心最近的实际聚落旁, 避免遮住任意一郡的名字。
		var nearest: Vector2 = sh.seat
		var center := nearest - Vector2(0, s * 0.7)
		if z >= MapView.DETAIL_ZOOM:
			s *= 0.83
			var tile := _settlement_rect(nearest, z)
			center = Vector2(tile.position.x - s * 0.41, nearest.y - 3.0 / z)
		var r := Rect2(center - Vector2(s * 0.42, s * 0.5), Vector2(s * 0.84, s))
		if not sh.king and _blocked(r,occupied):
			return Rect2()
		var dim := view.focus_person != "" and view.focus_person != p.id and (w.liege_of(p) == null or w.liege_of(p).id != view.focus_person)
		if sh.king and w.realms.has(p.realm):
			Icons.realm_arms(self, r, w.realms[p.realm])
			Icons.draw(self, "crown", center - Vector2(0, s * 0.72), s * 0.62, Icons.GOLD)
		elif w.houses.has(p.house):
			var hs: Dictionary = w.houses[p.house]
			var col := view.house_color(p.house)
			Icons.arms(self, r, int(hs.design) % Icons.DESIGNS, col, Icons.charge_color(col, int(hs.design)))
		if dim:
			draw_rect(r.grow(s * 0.05), Color(0.05, 0.05, 0.06, 0.45))
		return r.grow_side(SIDE_TOP, s * 0.54 if sh.king else 0.0).grow(s * 0.05)

	## 用屏幕尺寸画疫区标记，和地名、驻军共用避让区域。
	func _outbreaks(z: float, occupied: Array[Rect2]) -> void:
		var w := view.world
		var f := Look.font("sans")
		for id in w.memory.s.sick:
			if not w.memory.affected(id):
				continue
			var c: Dictionary = w.by_id[id]
			if int(c.get("sheet", 0)) != view.sheet:
				continue
			var aided: bool = w.memory.s.aid.has(id)
			var x: Dictionary = w.memory.s.sick[id]
			var tier := Remembrance.Health.D.grade(x)
			var mark: String = "疾" if x.get("local",false) else ["轻","疫","灾"][tier]
			var rim := Color("edca83") if aided else Color("ffb19a")
			var ink := Color("625130") if aided else Color(["7b592e","923523","581629"][tier])
			var at: Vector2 = c.seat
			var small := z < 0.56
			draw_circle(at, 9.0 / z if small else 6.0 / z, ink)
			draw_circle(at, 8.0 / z if small else 6.0 / z, rim, false, 1.5 / z, true)
			if small:
				continue
			for shift: Vector2 in [Vector2(20,-16),Vector2(-20,-16),Vector2(0,-39),Vector2(24,17),Vector2(-24,17)]:
				var anchor: Vector2 = at + shift / z
				var rect := Rect2(anchor - Vector2(14,14) / z, Vector2(28,28) / z)
				if _blocked(rect,occupied):
					continue
				occupied.append(rect)
				draw_line(at,anchor,rim,1.5/z,true)
				draw_set_transform(anchor,0.0,Vector2.ONE / z)
				draw_circle(Vector2.ZERO,13,Color("2a1f1b"))
				draw_circle(Vector2.ZERO,11,ink)
				draw_circle(Vector2.ZERO,11,rim,false,1.2,true)
				draw_string(f,Vector2(-8,6),"赈" if aided else mark,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("fff2de"))
				draw_set_transform(Vector2.ZERO)
				break


	func _label(pos: Vector2, s: String, size: int, z: float, realm: bool, occupied: Array[Rect2]) -> void:
		var f := Look.font("serif" if realm else "sans")
		var width := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var box_size := Vector2(width + 6, size + 6) / z
		var placed := false
		for offset in [Vector2.ZERO, Vector2(0, 0.52), Vector2(-0.31, 0.2), Vector2(0.31, 0.2), Vector2(0, 1.0), Vector2(0,-2.6),Vector2(-1,0),Vector2(1,0)]:
			var rect := Rect2(pos + (offset - Vector2(0.5, 0.5)) * box_size, box_size)
			var overlaps := false
			for other in occupied:
				if rect.intersects(other):
					overlaps = true
					break
			if not overlaps:
				pos = rect.get_center()
				occupied.append(rect)
				placed = true
				break
		if not placed:
			return
		var p := Vector2(-width / 2, (f.get_ascent(size) - f.get_descent(size)) / 2).round()
		draw_set_transform(pos, 0.0, Vector2.ONE / z)
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4 if realm else 3, Color("201e19e3"))
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("efe3c9") if realm else Color("e3d9c0"))
		draw_set_transform(Vector2.ZERO)

	## 按地图模式把领地分组 (国家 / 公国 / 王国 / 帝国), 每组的名字写在中间
	func _groups() -> Array:
		var w := view.world
		if view.mode == MapView.Mode.TERRAIN:
			return []  # 地形东一块西一块, 不写字, 鼠标指着看
		var groups := {}
		var rites := {}  # 每个王国里各个教派 (文化) 有几块地
		var what := "folk" if view.mode == MapView.Mode.CULTURE else "rite"
		if view.mode in [MapView.Mode.FAITH, MapView.Mode.CULTURE]:
			for c in w.counties:
				var k: String = w.duchy_of(c).kingdom
				rites[k + c[what]] = int(rites.get(k + c[what], 0)) + 1
				rites[k] = int(rites.get(k, 0)) + 1
		for c in w.counties:
			if c.get("sheet",0)!=view.sheet:
				continue
			var key: String
			var text: String
			match view.mode:
				MapView.Mode.REALM:
					key = c.holder
					text = w.realm_name(c.holder)
				MapView.Mode.DUCHY:
					key = c.duchy
					text = w.duchy_of(c).name
				MapView.Mode.KINGDOM:
					key = w.duchy_of(c).kingdom
					text = w.kingdom_of(c).name
				MapView.Mode.HOUSE:
					var lord: Person = w.people[c.lord]
					key = lord.house
					text = w.house_name(lord.house)
				MapView.Mode.FAITH, MapView.Mode.CULTURE:
					# 一个王国写一次; 在这个王国里占少数的, 一个公国写一次 (不然名字落到别人的地上)
					var k: String = w.duchy_of(c).kingdom
					key = c[what] + ":" + (k if rites[k + c[what]] * 2 > rites[k] else c.duchy)
					text = Rites.rite_name(c.rite) if what == "rite" else Cultures.culture_name(c.folk)
				_:
					key = "atlantic" if c.has("routes") else "empire"
					text = w.kingdoms.atlantic.name if c.has("routes") else c.get("group",w.empire.name)
			if not groups.has(key):
				groups[key] = {"text": text, "area": 0.0, "sum": Vector2.ZERO, "spots": [], "min": Vector2(INF, INF), "max": -Vector2(INF, INF)}
			var g: Dictionary = groups[key]
			var px := float(c.area_km2) / (w.km_per_px * w.km_per_px)
			g.area += px
			g.sum += c.center * px
			g.spots.append(c.center)
			g.min = g.min.min(Vector2(c.rect.position))
			g.max = g.max.max(Vector2(c.rect.end))
		var out := []
		for g in groups.values():
			var pos: Vector2 = g.sum / g.area
			if view.mode in [MapView.Mode.FAITH, MapView.Mode.CULTURE]:  # 教派的地东一块西一块, 名字写在离正中最近的自己的地上
				var best: Vector2 = g.spots[0]
				for s in g.spots:
					if s.distance_squared_to(pos) < best.distance_squared_to(pos):
						best = s
				pos = best
			out.append({"text": g.text, "area": g.area, "pos": pos, "width": (g.max - g.min).x})
		return out
