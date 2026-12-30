extends TestCase
## 整个游戏的操作: 不开窗口, 把鼠标键盘的事件交给游戏, 看点了有没有反应。
## 画得对不对要看截图 (screenshots.gd), 这里只管操作。

var main: Node
var world: World
var map: MapView
var hud: Hud


func before_each() -> void:
	SaveGame.dir = OS.get_temp_dir().path_join("bloodline_test_saves_%d" % OS.get_process_id())  # 不碰真的存档
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	world = main.world
	map = main.map
	hud = main.hud


func after_each() -> void:
	main.free()
	for file in DirAccess.get_files_at(SaveGame.dir) if DirAccess.dir_exists_absolute(SaveGame.dir) else []:
		DirAccess.remove_absolute(SaveGame.dir.path_join(file))


func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	main._unhandled_key_input(ev)


## 在地图上点一下 (屏幕坐标)
func click_map(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = p
		ev.button_index = button
		ev.pressed = pressed
		map._unhandled_input(ev)


## 点界面上的一个能点的地方 (按位置找; 跟 Godot 一样, 后加的在上面, 先接到点击)
func click_hud(p: Vector2) -> bool:
	var all: Array = hud._spots + hud._alert_spots + hud._war_spots + hud._county_spots + hud._person_spots + hud._window_spots + hud._popup_spots
	all.reverse()
	for s in all:
		if not s.visible or not Rect2(s.position, s.size).has_point(p):
			continue
		if s.on_click.is_valid():
			var ev := InputEventMouseButton.new()
			ev.position = p - s.position
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			s._gui_input(ev)
			return true
		return false  # 上面这一块挡住了, 点不到下面的
	return false


func test_start_state() -> void:
	eq(hud.player, "", "开局还没选国王")
	check(main.clock.paused, "开局是暂停的")
	eq(main.clock.text(), "867 年 1 月 1 日")
	eq(map.mode, MapView.Mode.REALM)


func test_click_county_on_map() -> void:
	var york: Dictionary = world.by_id.york
	map.focus(york.seat, 1.0)
	click_map(map.map_to_screen(york.seat))
	eq(hud.county, york.index, "点约克, 左边开约克的窗口")
	eq(map.selected, york.index)
	click_map(map.map_to_screen(Vector2(20, 20)))
	eq(hud.county, 0, "点海上, 窗口关上")
	eq(map.selected, 0)


func test_drag_is_not_a_click() -> void:
	map.focus(world.by_id.york.seat, 2.0)  # 整张图的宽度放得进画面时横着拖不动, 先放大
	var before := map.camera.position
	var p := map.map_to_screen(world.by_id.york.seat)
	var down := InputEventMouseButton.new()
	down.position = p
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	map._unhandled_input(down)
	var move := InputEventMouseMotion.new()
	move.position = p + Vector2(200, 0)
	move.relative = Vector2(200, 0)
	map._unhandled_input(move)
	var up := down.duplicate()
	up.pressed = false
	up.position = move.position
	map._unhandled_input(up)
	eq(hud.county, 0, "拖地图不算点")
	check(map.camera.position.x < before.x, "往右拖, 地图往右走 (看的地方往左挪)")


func test_wheel_zooms_around_mouse() -> void:
	map.focus(Vector2(900, 1500), 1.0)
	var p := Vector2(1300, 700)
	var spot := map.screen_to_map(p)
	var ev := InputEventMouseButton.new()
	ev.position = p
	ev.button_index = MOUSE_BUTTON_WHEEL_UP
	ev.pressed = true
	map._unhandled_input(ev)
	check(map.zoom() > 1.0, "滚轮往上放大")
	check(map.screen_to_map(p).distance_to(spot) < 1.0, "鼠标指着的地方不动")
	for i in 60:
		map._unhandled_input(ev)
	eq(map.zoom(), MapView.ZOOM_MAX, "放大有上限")


func test_cannot_start_time_before_choosing() -> void:
	key(KEY_SPACE)
	check(main.clock.paused, "没选国王, 空格不让时间走")
	has_text(hud._toast, "先")


func test_choose_ruler_and_play() -> void:
	var c: Dictionary = world.by_id.cashel
	main._on_county_clicked(c.index)
	check(click_hud(Vector2(280, 988)), "点「玩这个人」")
	eq(hud.player, "munster", "选了芒斯特")
	has_text(hud._toast, "肯·法拉德")
	key(KEY_SPACE)
	check(not main.clock.paused, "空格让时间走")
	key(KEY_5)
	eq(main.clock.speed, 5)
	main._process(1.0)
	eq(main.clock.text(), "867 年 1 月 31 日", "五档一秒 30 天")
	key(KEY_MINUS)
	eq(main.clock.speed, 4)
	key(KEY_SPACE)
	main._process(1.0)
	eq(main.clock.text(), "867 年 1 月 31 日", "暂停了不走")


func test_faces_in_hud() -> void:
	check(not hud._player_face.visible, "没选国王时左下角没有头像")
	main.play_as("gwynedd")
	check(hud._player_face.visible, "选了国王, 左下角有头像")
	eq(hud._player_face.person, world.ruler("gwynedd"))
	var tex := hud._player_face.texture
	eq(tex.get_size(), Hud.PORTRAIT.size)
	var start := world.rng.state
	hud._player_face.advance(0)
	var before := hud._player_face.frame.get_data()
	hud._player_face.advance(36)
	hud._player_face.advance(16 - hud._player_face.motion.phase + 1)
	var closed := hud._player_face.frame.get_data()
	hud._player_face.advance(12 - hud._player_face.motion.phase)
	check(closed != hud._player_face.frame.get_data(), "暂停日期时仍然会眨眼")
	hud._player_face.advance(240)
	check(before == hud._player_face.frame.get_data(), "待机循环接回原姿势")
	eq(hud._player_face.texture, tex, "不必每帧换纹理")
	eq(world.rng.state, start, "动画不消耗游戏随机数")
	main._on_county_clicked(world.by_id.york.index)
	check(hud._county_face.visible, "领地窗口里有主人的头像")
	eq(hud._county_face.texture.get_size(), Hud.PANEL_FACE.size)
	check(not hud._player_face.visible, "左边窗口开着时盖住左下角的头像")
	eq(hud._county_face.person, world.ruler("great_army"))
	key(KEY_ESCAPE)
	check(hud._player_face.visible and not hud._county_face.visible, "关了窗口, 左下角的头像回来")


func test_play_button_only_before_choosing() -> void:
	main.play_as("wessex")
	main._on_county_clicked(world.by_id.cashel.index)
	click_hud(Vector2(280, 988))
	eq(hud.player, "wessex", "选好以后不能再换人")


func test_escape_closes_panel() -> void:
	main._on_county_clicked(world.by_id.dublin.index)
	key(KEY_ESCAPE)
	eq(hud.county, 0)
	key(KEY_F1)
	check(hud.show_help, "F1 打开说明")
	key(KEY_ESCAPE)
	check(not hud.show_help, "Esc 先关说明")


func test_map_mode_buttons() -> void:
	check(click_hud(Hud.MODE_SMALL[0]), "点「公」")
	eq(map.mode, MapView.Mode.DUCHY)
	click_hud(Hud.MODE_SMALL[1])
	eq(map.mode, MapView.Mode.KINGDOM)
	click_hud(Hud.MODE_SMALL[2])
	eq(map.mode, MapView.Mode.EMPIRE)
	click_hud(Hud.MODE_BIG)
	eq(map.mode, MapView.Mode.REALM)


func test_right_menu_opens_and_closes_every_section() -> void:
	main.play_as("wessex")
	eq(Hud.RIGHT_MENU_Y.size(), 12)
	for i in Hud.RIGHT_MENU_Y.size():
		var at := Hud.section_rect(i).get_center()
		check(click_hud(at), "右边按钮 %d" % i)
		eq(hud.window.get("kind", ""), Hud.SECTIONS[i])
		check(click_hud(at))
		check(hud.window.is_empty(), "再点一次关上")
	click_hud(Hud.MODE_SMALL[3])
	eq(map.mode, MapView.Mode.TERRAIN)


func test_research_shortcuts_era_and_wheel() -> void:
	main.play_as("wessex")
	key(KEY_F10)
	eq(hud.window.get("kind", ""), "culture")
	check(click_hud(hud._win_tab_rect(1, Hud.CULTURE_TABS.size()).get_center()))
	eq(hud.window.tab, 1)
	key(KEY_PAGEDOWN)
	eq(hud.window.page, 1)
	check(click_hud(hud._era_rect(4).get_center()))
	eq(hud.window.era_filter, 3)
	eq(hud.window.page, 0)
	eq(hud.window.rows.size(), 14)
	check(hud.window.rows.any(func(r: Dictionary) -> bool: return r.name == "乡射校阅"))
	for r in hud.window.rows:
		eq(r.state, "locked")
		check(r.nav, "未开放的发明只显示说明")
	var old: String = world.cultures.all[hud.me().culture].focus
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(world.cultures.all[hud.me().culture].focus, old, "867 年不能抢先选晚期发明")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	hud._window_spots[0]._gui_input(wheel)
	eq(hud.window.page, 1)
	key(KEY_PAGEUP)
	eq(hud.window.page, 0)
	check(click_hud(hud._era_rect(0).get_center()))
	eq(hud.window.era_filter, -1)
	key(KEY_F10)
	check(hud.window.is_empty())


func test_army_summary_links() -> void:
	main.new_game({"wars": "off"}, 7)
	hud = main.hud
	main.play_as("wessex")
	for tab in [1, 2, 3]:
		hud._open_army_window()
		check(click_hud(hud._win_row_rect(tab).get_center()))
		eq(hud.window.tab, tab)


func test_all_map_layers_have_clickable_names() -> void:
	for i in Hud.LAYERS.size():
		check(click_hud(Hud.layer_rect(i).get_center() + Vector2(0, 14)))
		eq(map.mode, Hud.LAYERS[i])
	main.play_as("wessex")
	for count in range(1, Hud.ALERT_LABELS.size() + 1):
		var right := Hud.SIDE_PANEL.end.x
		for i in count:
			var r := hud._alert_rect(i, count)
			check(r.position.x >= right and r.end.x < Hud.TOP_BAR.position.x)
			right = r.end.x


func test_short_lists_and_paging_fit_their_windows() -> void:
	main.play_as("wessex")
	hud._open_army_window()
	check(hud._window_frame().size.y < Hud.WINDOW.size.y)
	eq(hud._window_spots[0].size, hud._window_frame().size)
	hud._open_culture_window(1)
	hud._show_era(3)
	var frame := hud._window_frame()
	eq(hud._win_rows(), 7)
	eq(hud._win_pages(), 2)
	check(click_hud(frame.end - Vector2(100, 40)))
	eq(hud.window.page, 1)
	eq(hud._window_frame(), frame)
	check(hud._win_row_rect(5).end.y < frame.end.y - 62)
	check(click_hud(Vector2(frame.position.x + 100, frame.end.y - 40)))
	eq(hud.window.page, 0)


func test_speed_boxes() -> void:
	click_hud(Vector2(Hud.SPEED_BOXES_X + 3 * 33 + 10, 1060))
	eq(main.clock.speed, 4, "点第四个格子换四档")


func test_title_shield_focuses_realm() -> void:
	main.play_as("alba")
	map.show_all()
	click_hud(Vector2(30, 1040))
	var scone: Vector2 = world.by_id.scone.seat
	check(map.camera.position.distance_to(scone) < 500, "点盾牌, 地图移到阿尔巴")
	check(map.zoom() > 0.5, "放大一些")


func test_every_county_clickable() -> void:
	map.set_zoom(2.0)
	for c in world.counties:
		map.focus(c.seat)
		click_map(map.map_to_screen(c.seat))
		eq(hud.county, c.index, c.name + " 点得到")


func test_character_window() -> void:
	main.play_as("wessex")
	check(click_hud(Hud.PORTRAIT.get_center()), "点左下角的头像")
	eq(hud.person_id, world.realms.wessex.ruler_id, "打开自己国王的人物窗口")
	check(hud._person_face.visible and not hud._player_face.visible)
	check(not hud._person_spots.is_empty(), "人物窗口里有能指的地方")
	key(KEY_ESCAPE)
	eq(hud.person_id, "", "Esc 关上")
	main._on_county_clicked(world.by_id.york.index)
	check(click_hud(Hud.PANEL_FACE.get_center()), "点领地窗口里主人的头像")
	eq(hud.person_id, world.realms.great_army.ruler_id, "打开伊瓦尔的人物窗口")
	eq(hud.county, 0, "领地窗口让给人物窗口")
	var tips := hud._person_spots.map(func(x: Control) -> String: return x.tooltip_text)
	check(tips.any(func(t: String) -> bool: return t.begins_with("他对你的好感")), "看别人时有好感说明")
	check(tips.any(func(t: String) -> bool: return t.begins_with("健康")), "有健康说明")
	check(click_hud(person_button("国家")), "点「国家」(看看整个维京大军)")
	check(map.camera.position.distance_to(world.by_id.york.seat) < 300)
	main._on_county_clicked(world.by_id.dublin.index)
	eq(hud.person_id, "", "点地图换成领地窗口")
	eq(hud.county, world.by_id.dublin.index)


func test_every_ruler_window_opens() -> void:
	main.play_as("alba")
	for id in world.realm_order:
		hud.show_person(world.realms[id].ruler_id)
		var traits := hud._person_badges(world.ruler(id))
		check(traits.size() >= 4, "%s 至少 3 个性格 + 教育" % world.ruler(id).name)
	hud.close_person()
	eq(hud._person_spots.size(), 0, "关了以后能指的地方清掉")


func test_player_ruler_dies() -> void:
	main.play_as("wessex")
	main.clock.paused = false
	var events := []
	world.kill(world.ruler("wessex"), main.clock.day, events)
	main.handle_events(events)
	check(not hud._popup_faces[0].motion.alive, "去世的人静止")
	eq(hud._popup_faces[1].person, world.ruler("wessex"), "继承人的头像会动")
	eq(hud.popup.get("kind", ""), "succession", "跳出国王去世的窗口")
	check(main.clock.paused, "游戏暂停")
	eq(hud.player, "wessex", "还是玩威塞克斯")
	eq(world.ruler("wessex").name, "阿尔弗雷德", "现在是阿尔弗雷德")
	key(KEY_SPACE)
	check(hud.popup.is_empty(), "空格关上窗口")
	check(main.clock.paused, "关窗口不会顺手让时间走")
	eq(hud._player_face.person, world.ruler("wessex"), "左下角换成阿尔弗雷德的头像")


func test_game_over_when_house_dies_out() -> void:
	main.play_as("east_anglia")
	for c in world.children_of(world.ruler("east_anglia")):  # 开局生成的儿子先死
		world.kill(c, main.clock.day, [])
	var events := []
	world.kill(world.ruler("east_anglia"), main.clock.day, events)
	main.handle_events(events)
	eq(hud.popup.get("kind", ""), "game_over", "埃德蒙没有儿子了, 游戏结束")
	check(click_hud(Hud.POPUP_BUTTON.get_center()), "点「换一个国王接着玩」")
	eq(hud.player, "", "可以重新选国王")
	main._on_county_clicked(world.by_id.norwich.index)
	check(click_hud(Vector2(280, 988)), "点「玩这个人」")
	eq(hud.player, "east_anglia", "接着玩东盎格利亚的新国王")


func test_other_kings_death_is_a_message() -> void:
	main.play_as("wessex")
	var events := []
	world.kill(world.ruler("mercia"), main.clock.day, events)
	main.handle_events(events)
	check(hud.popup.is_empty(), "别国的事不跳窗口")
	eq(hud._notes.size(), 1)
	has_text(hud._notes[0][0], "伯格雷德")


func test_partition_redraws_map() -> void:
	main.play_as("gwynedd")
	var events := []
	world.kill(world.ruler("gwynedd"), main.clock.day, events)
	main.handle_events(events)
	var powys: String = world.people["gwriad"].realm
	var c: Dictionary = world.by_id.mathrafal
	eq(c.holder, powys)
	var shown := map._lookup.get_pixel(c.index, 0)
	var want: Color = world.realms[powys].color
	check(absf(shown.r - want.r) + absf(shown.g - want.g) + absf(shown.b - want.b) < 0.02, "地图上波伊斯换了颜色")
	eq(hud.player, "gwynedd", "玩家拿主要的王国")


func test_family_row_and_heir_in_window() -> void:
	main.play_as("gwynedd")
	hud.show_person("ruler_gwynedd")
	eq(hud._family.size(), Hud.FAMILY_MAX, "家人超过 8 个只显示 8 个")
	eq(hud._family[0], "merfyn_frych", "第一个是父亲")
	check(click_hud(Hud.CHAR_HEIR.get_center()), "点继承人")
	eq(hud.person_id, "anarawd", "打开继承人安纳拉乌德")
	check(click_hud(hud._family_rect(0).get_center()), "点家人的头像")
	eq(hud.person_id, "ruler_gwynedd", "安纳拉乌德的第一个家人是父亲罗德里")


# ---- 第 4 块: 说亲、教育、生孩子起名 ----

## 人物窗口下面那一排按钮里, 叫 label 的那个的中间
func person_button(label: String) -> Vector2:
	var p: Person = world.people[hud.person_id]
	var buttons := hud._person_buttons(p)
	for i in buttons.size():
		if String(buttons[i][0]).contains(label):
			return hud._button_rect(i, buttons.size()).get_center()
	return Vector2(-1, -1)


func test_arrange_marriage_from_person_panel() -> void:
	main.play_as("wessex")
	hud.show_person("alfred")
	var at := person_button("说亲")
	check(at.x > 0, "阿尔弗雷德没结婚, 有说亲按钮")
	check(click_hud(at))
	eq(hud.window.get("kind", ""), "match", "开了说亲窗口")
	var rows: Array = hud.window.rows
	check(rows.size() > 3, "有不少能说的人")
	eq(rows[0].person.id, "ealhswith", "史料里的配偶排在最前面")
	for r in rows:
		check(Marriage.problem(world, world.people["alfred"], r.person, main.clock.day, true) == "", "名单里都是能结的")
	# 点第一行: 埃尔斯维斯
	check(click_hud(hud._win_row_rect(0).get_center()))
	if rows[0].acc.total > 0:
		# 埃尔斯维斯开局 15 岁: 先订婚, 都满 16 岁再成亲
		eq(world.people["alfred"].betrothed, "ealhswith", "点了就订婚")
		check(hud.window.is_empty(), "订完婚窗口关上")
		eq(person_button("说亲"), Vector2(-1, -1), "订了婚就没有说亲按钮了")
		check(hud._family.has("ealhswith"), "家人那一排有未婚妻")
	key(KEY_ESCAPE)


func test_match_window_tabs_and_pages() -> void:
	main.play_as("wessex")
	hud.show_person("alfred")
	hud._open_match()
	check(click_hud(hud._win_tab_rect(1, 3).get_center()))
	eq(hud.window.tab, 1, "按身份排")
	var st: Array = hud.window.rows.map(func(r: Dictionary) -> int: return r.status)
	for i in st.size() - 1:
		check(st[i] >= st[i + 1], "身份高的在前")
	if hud._win_pages() > 1:
		check(click_hud(Rect2(WINDOW_NEXT(), Vector2(10, 10)).position))
		eq(hud.window.page, 1, "翻到第二页")
	key(KEY_ESCAPE)
	check(hud.window.is_empty(), "Esc 先关说亲窗口")
	check(hud.person_id != "", "人物窗口还开着")


func WINDOW_NEXT() -> Vector2:
	return Vector2(Hud.WINDOW.end.x - 120, Hud.WINDOW.end.y - 40)


func test_choose_teacher() -> void:
	main.play_as("wessex")
	var kid: Person = world.people["aethelhelm"]
	kid.birth_day = main.clock.day - 7 * 365
	world._grow(kid, main.clock.day, [])
	hud.show_person("aethelhelm")
	var at := person_button("教育")
	check(at.x > 0, "7 岁的孩子有教育按钮")
	check(click_hud(at))
	eq(hud.window.get("kind", ""), "teacher")
	check(click_hud(hud._win_tab_rect(4, 5).get_center()))
	eq(kid.focus, "learning", "改学学识")
	var rows: Array = hud.window.rows
	check(not rows.is_empty())
	var last: Person = rows[rows.size() - 1].person
	check(click_hud(hud._win_row_rect(mini(rows.size() - 1, Hud.WIN_ROWS - 1)).get_center()))
	if rows.size() <= Hud.WIN_ROWS:
		eq(kid.guardian, last.id, "请了点的那个人当老师")
	check(hud._school_tip(kid).contains("老师"))


func test_birth_popup_and_naming() -> void:
	main.play_as("wessex")
	var king := world.ruler("wessex")
	var queen: Person = world.people["wulfthryth"]
	queen.pregnant = {"father": king.id, "due": main.clock.day}
	var events := []
	world._give_birth(queen, main.clock.day, events)
	main.handle_events(events)
	eq(hud.popup.get("kind", ""), "birth", "你的孩子出生跳窗口")
	check(main.clock.paused, "游戏暂停")
	var baby: Person = world.people[hud.popup.child]
	var names: Array = hud.popup.names
	eq(hud._popup_faces[0].person, baby, "起名时显示孩子的动态头像")
	eq(names[0], baby.name, "第一个是现在的名字")
	check(names.size() >= 4, "有几个名字可以挑")
	check(names.has(king.name) or baby.female, "儿子可以用父亲的名字")
	check(click_hud(hud._name_rect(2).get_center()))
	eq(baby.name, names[2], "点了哪个就叫哪个")
	check(hud.popup.is_empty() or hud.popup.child != baby.id, "起完名窗口关上")


func test_birth_popup_enter_keeps_name() -> void:
	main.play_as("wessex")
	var king := world.ruler("wessex")
	var queen: Person = world.people["wulfthryth"]
	queen.pregnant = {"father": king.id, "due": main.clock.day}
	var events := []
	world._give_birth(queen, main.clock.day, events)
	main.handle_events(events)
	var baby: Person = world.people[hud.popup.child]
	var before := baby.name
	key(KEY_ENTER)
	eq(baby.name, before, "回车就用第一个名字")


func test_allies_shown_for_rulers() -> void:
	main.play_as("wessex")
	hud.show_person(world.realms.wessex.ruler_id)
	var tip := ""
	for s in hud._person_spots:
		if Rect2(s.position, s.size) == Hud.CHAR_ALLIES:
			tip = s.tooltip_text
	has_text(tip, "麦西亚", "人物窗口写着同盟")


## 你的国王的妻子生个孩子, 跳起名窗口, 返回孩子
func baby_popup() -> Person:
	main.play_as("wessex")
	var king := world.ruler("wessex")
	var queen: Person = world.people["wulfthryth"]
	queen.pregnant = {"father": king.id, "due": main.clock.day}
	var events := []
	world._give_birth(queen, main.clock.day, events)
	main.handle_events(events)
	return world.people[hud.popup.child]


func test_type_your_own_name() -> void:
	var baby := baby_popup()
	var ids: Array=hud.popup.event.children
	check(hud.name_edit != null, "起名窗口有自己写名字的框")
	eq(hud.name_edit.max_length, Hud.NAME_MAX)
	hud.name_edit.text = "  阿特尔斯坦  "
	hud.name_edit.text_submitted.emit(hud.name_edit.text)
	eq(baby.name, "阿特尔斯坦", "按回车就用自己写的名字 (前后空格去掉)")
	if ids.size()==2:
		eq(hud.popup.get("child",""),ids[1],"双胞胎要给第二个孩子起名")
		key(KEY_ENTER)
	check(hud.name_edit == null, "起完名窗口关上")


func test_twin_naming() -> void:
	for seed in 2000:
		world.rng.seed=seed
		if world.rng.randf()<World.TWINS:
			world.rng.seed=seed
			break
	var first:=baby_popup()
	var ids: Array=hud.popup.event.children
	eq(ids.size(),2)
	hud.name_edit.text_submitted.emit("长子")
	eq(first.name,"长子")
	eq(hud.popup.get("child",""),ids[1])
	hud.name_edit.text_submitted.emit("幼子")
	eq(world.people[ids[1]].name,"幼子")
	check(hud.name_edit==null)


func test_typed_name_with_button() -> void:
	var baby := baby_popup()
	hud.name_edit.text = "小王子"
	check(click_hud(Hud.NAME_OK.get_center()), "点「就叫这个」")
	eq(baby.name, "小王子")


func test_empty_typed_name_keeps_first() -> void:
	var baby := baby_popup()
	var first: String = hud.popup.names[0]
	hud.name_edit.text = "   "
	hud.name_edit.text_submitted.emit(hud.name_edit.text)
	eq(baby.name, first, "什么都没写就用第一个名字")


# ---- 第 5 块: 封臣 ----

func test_realm_window_and_grant() -> void:
	main.play_as("wessex")
	check(click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[0])), "点右边的「领地」")
	eq(hud.window.get("kind", ""), "realm", "开了你的国家")
	var rows: Array = hud.window.rows
	check(rows.any(func(r: Dictionary) -> bool: return r.type == "vassal"), "有封臣")
	check(rows.any(func(r: Dictionary) -> bool: return r.type == "duchy"), "有能封副王的公国头衔 (肯特……)")
	var i := -1
	for k in rows.size():
		if rows[k].type == "county" and not rows[k].capital:
			i = k
			break
	check(i >= 0, "有能封出去的直辖领地")
	var c: Dictionary = rows[i].county
	check(click_hud(hud._win_row_rect(i).get_center()))
	eq(hud.window.get("kind", ""), "grant", "选给谁")
	check(not hud.window.rows.is_empty())
	var target: Person = hud.window.rows[0].person
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(c.lord, target.id, "封出去了")
	eq(hud.window.get("kind", ""), "realm", "回到你的国家")


func test_actions_gift_and_arrest() -> void:
	main.play_as("wessex")
	var me := world.ruler("wessex")
	me.gold = 100
	hud.show_person("wulfhere_wiltshire")
	var at := person_button("互动")
	check(at.x > 0, "对自己的封臣有互动按钮")
	check(click_hud(at))
	eq(hud.window.get("kind", ""), "actions")
	var names: Array = hud.window.rows.map(func(r: Dictionary) -> String: return r.name)
	for n in ["送礼", "收回领地", "关进大牢"]:
		check(names.has(n), "能" + n)
	check(click_hud(hud._win_row_rect(names.find("送礼")).get_center()))
	eq(me.gold, 75.0, "送礼花了 25 金币")
	names = hud.window.rows.map(func(r: Dictionary) -> String: return r.name)
	var arrest := names.find("关进大牢")
	me.base_skills.intrigue = 60
	check(click_hud(hud._win_row_rect(arrest).get_center()))
	eq(world.people["wulfhere_wiltshire"].prisoner_of, "", "狠的事点一次还不算")
	eq(hud.window.armed, arrest)
	# 抓人有机会失败 (最多 95%): 先把随机数定在一个抓得到的种子上
	for seed in range(1, 100):
		var probe := RandomNumberGenerator.new()
		probe.seed = seed
		if probe.randf() < 0.9:
			world.rng.seed = seed
			break
	check(click_hud(hud._win_row_rect(arrest).get_center()))
	eq(world.people["wulfhere_wiltshire"].prisoner_of, me.id, "点两次关起来了")
	names = hud.window.rows.map(func(r: Dictionary) -> String: return r.name)
	check(names.has("放了他") and names.has("处死"), "关着的人能放、能处死")


func test_play_as_vassal() -> void:
	main._on_county_clicked(world.by_id.berkshire.index)
	eq(hud._county_face.person, world.people["aethelwulf_berkshire"], "领地窗口的主人是郡长")
	check(click_hud(Vector2(280, 988)), "点「玩这个人」")
	eq(hud.player_id, "aethelwulf_berkshire", "玩伯克郡郡长")
	eq(hud.player, "wessex", "他在威塞克斯")
	eq(world.player, "aethelwulf_berkshire")
	check(hud._player_face.visible or hud.county != 0)
	var tip := ""
	for s in hud._res_spots:
		tip += s.tooltip_text
	has_text(tip, "交给上面", "钱的说明写着交给国王多少")
	hud._open_realm_window()
	eq(hud.window.rows[0].type, "liege", "你的领地窗口先写效忠谁")


func test_vassal_player_succession_and_game_over() -> void:
	main.play_as("aethelwulf_berkshire")
	var v: Person = world.people["aethelwulf_berkshire"]
	var son := Person.new()
	son.id = "test_son"
	son.name = "测试儿子"
	son.father = v.id
	son.house = v.house
	son.culture = v.culture
	son.birth_day = main.clock.day - 20 * GameDate.YEAR_DAYS
	son.traits = Traits.random_personality(world.rng)
	son.education = {"skill": "martial", "level": 2}
	son.dna = Portrait.random_dna(world.rng, son.culture)
	for c in world.children_of(v):  # 开局生成的孩子先死, 只留测试的儿子
		world.kill(c, main.clock.day, [])
	world._register(son)
	var events := []
	world.kill(v, main.clock.day, events)
	main.handle_events(events)
	eq(hud.popup.get("kind", ""), "vassal_succession", "你的郡长去世跳窗口")
	eq(hud.player_id, "test_son", "接着玩儿子")
	hud.close_popup()
	events = []
	world.kill(son, main.clock.day, events)
	main.handle_events(events)
	eq(hud.popup.get("kind", ""), "vassal_over", "家族没地了, 游戏结束")
	hud.close_popup()
	eq(hud.player_id, "", "可以换一个人")


func test_king_player_death_follows_heir_person() -> void:
	main.play_as("wessex")
	var events := []
	world.kill(world.ruler("wessex"), main.clock.day, events)
	main.handle_events(events)
	eq(hud.player_id, "alfred", "玩家换成继承人这个人")
	eq(world.player, "alfred")


## 游戏里不写谁是史料里的、谁是随机生成的 (用户 2026-10-10 说的), 也不提「三代」
func no_meta(where: String) -> void:
	for s in hud._spots + hud._county_spots + hud._person_spots + hud._window_spots + hud._popup_spots:
		for word in ["随机", "史料", "三代", "查不到"]:
			check(not s.tooltip_text.contains(word), "%s 的说明里有「%s」: %s" % [where, word, s.tooltip_text.left(60)])


func test_no_random_or_history_labels() -> void:
	main._on_county_clicked(world.by_id.wigtown.index)  # 加洛韦: 开局随机的统治者
	no_meta("领地窗口")
	main.play_as("wessex")
	for id in ["alfred", world.realms.galloway.ruler_id, world.by_id.devon.lord, "ealhswith", world.realms.wessex.ruler_id]:
		hud.show_person(id)
		no_meta("人物窗口 " + id)
	hud.show_person("alfred")
	hud._open_match()
	no_meta("说亲窗口")
	hud.close_window()
	hud.show_person(world.by_id.devon.lord)
	hud._open_actions()
	no_meta("互动窗口")
	hud._open_realm_window()
	no_meta("国家窗口")
	hud.close_window()
	hud.open_rules()
	no_meta("开局设置")
	hud.close_popup()


## 界面上的字的规矩 (用户 2026-12-25 说的): 不用「·」把几样东西串起来 (人名里的点不算), 不用装饰符号, 不写「点一下看……」
func test_ui_words() -> void:
	var quoted := RegEx.create_from_string("\"[^\"]*\"")
	var seen := 0
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var n := 0
		for line in FileAccess.get_file_as_string("res://scripts/" + file).split("\n"):
			n += 1
			if line.strip_edges().begins_with("#"):
				continue
			for hit in quoted.search_all(line):
				seen += 1
				for word in [" · ", "——", "→", "★", "›", "点一下"]:
					check(not hit.get_string().contains(word), "%s 第 %d 行的字里有「%s」" % [file, n, word])
	check(seen > 1000, "真的查到了字 (%d 句)" % seen)


func test_cannot_arrange_for_landed_relative() -> void:
	main.play_as("wessex")
	var k := world.ruler("wessex")
	hud.show_person("alfred")
	check(person_button("说亲").x > 0, "没领地的弟弟: 你给他说亲")
	var dom := world.lands_of(k)
	world.grant_county(k, dom[dom.size() - 1], world.people["alfred"], main.clock.day, [])
	hud.show_person("alfred")
	eq(person_button("说亲"), Vector2(-1, -1), "封了领地: 他自己找对象")
	hud.show_person(k.id)
	if not k.married():
		check(person_button("说亲").x > 0, "你自己的婚事你管")


# ---- 地图上分出国王和封臣 (学三代) ----

func test_map_shows_lords() -> void:
	var lords := {}
	map.set_mode(MapView.Mode.REALM)
	for c in world.counties:
		lords[c.lord] = map._lookup.get_pixel(c.index, 2)
	var ws := world.counties_of("wessex")
	var a: Dictionary = ws[0]
	var b: Dictionary = world.by_id.berkshire
	check(map._lookup.get_pixel(a.index, 2) != map._lookup.get_pixel(b.index, 2), "国王和伯克郡郡长的地之间画线 (主人不一样)")
	var shields: Array = map.overlay.shields()
	var who := shields.map(func(sh: Dictionary) -> String: return sh.person.id)
	check(who.has(world.realms.wessex.ruler_id) and who.has("aethelwulf_berkshire"), "国王和郡长都有纹章")
	for sh in shields:
		if sh.person.id == world.realms.wessex.ruler_id:
			check(sh.king, "国王的纹章带王冠")


func test_map_focus_highlights_domain() -> void:
	map.set_mode(MapView.Mode.REALM)
	var cap: Dictionary = world.by_id[world.realms.wessex.capital]
	var berk: Dictionary = world.by_id.berkshire
	var york: Dictionary = world.by_id.york
	var plain_cap := map._lookup.get_pixel(cap.index, 0)
	var plain_york := map._lookup.get_pixel(york.index, 0)
	main._on_county_clicked(cap.index)
	eq(map.focus_person, world.realms.wessex.ruler_id, "点国王的地: 选中国王")
	check(map._lookup.get_pixel(cap.index, 0).v > plain_cap.v, "国王直辖的地亮起来")
	check(map._lookup.get_pixel(york.index, 0).v < plain_york.v, "别的国家暗下去")
	var berk_col := map._lookup.get_pixel(berk.index, 0)
	check(berk_col.v < map._lookup.get_pixel(cap.index, 0).v, "郡长的地比国王直辖的暗")
	main.close_panel()
	eq(map.focus_person, "", "关了窗口就不选了")
	hud.show_person("aethelwulf_berkshire")
	eq(map.focus_person, "aethelwulf_berkshire", "看郡长的人物窗口: 选中郡长")


func test_house_map_mode() -> void:
	check(click_hud(Hud.MODE_SMALL[6]), "点「家族」地图模式")
	eq(map.mode, MapView.Mode.HOUSE)
	var a: Color = map._lookup.get_pixel(world.by_id[world.realms.wessex.capital].index, 0)
	var b: Color = map._lookup.get_pixel(world.by_id.berkshire.index, 0)
	check(not a.is_equal_approx(b), "国王家族和郡长家族颜色不一样")
	var texts: Array = map.overlay._groups().map(func(g: Dictionary) -> String: return g.text)
	check(texts.has(world.house_name(world.people["aethelwulf_berkshire"].house)), "地图上写着家族的名字")


# ---- 存档 (照三代: 菜单里随时能存、能读) ----

func test_menu_save_and_load() -> void:
	main.play_as("wessex")
	main.clock.paused = false
	check(click_hud(Vector2(1347, 1060)), "点右下角的「≡」菜单")
	eq(hud.popup.get("kind", ""), "menu")
	check(main.clock.paused, "打开菜单游戏暂停")
	check(click_hud(hud._menu_button(1).get_center()), "点「存档」")
	eq(hud.popup.view, "save")
	hud.name_edit.text = "我的第一个存档"
	hud.name_edit.text_submitted.emit(hud.name_edit.text)
	check(hud.popup.is_empty(), "存好了菜单关上")
	eq(SaveGame.list().size(), 1)
	var alfred_before: String = world.people["alfred"].name
	# 走几个月, 再读回来
	main.clock.paused = false
	for i in 20:
		main._process(1.0)
	var day_after: int = main.clock.day
	check(click_hud(Vector2(1347, 1060)))
	check(click_hud(hud._menu_button(2).get_center()), "点「读档」")
	eq(hud.popup.view, "load")
	check(click_hud(hud._menu_row(0).get_center()), "点一次")
	eq(main.clock.day, day_after, "点一次还不读")
	check(click_hud(hud._menu_row(0).get_center()), "再点一次读档")
	world = main.world
	hud = main.hud
	map = main.map
	eq(main.clock.day, world.start_day, "回到存档的那天")
	eq(hud.player_id, world.realms.wessex.ruler_id, "还是玩威塞克斯国王")
	eq(hud._player_face.person, world.ruler("wessex"), "读档后用新世界里的国王")
	eq(world.people["alfred"].name, alfred_before)
	check(main.clock.paused, "读完是暂停的")


func test_autosave_each_year() -> void:
	main.play_as("wessex")
	main.clock.paused = false
	main.clock.set_speed(5)
	while GameDate.from_day(main.clock.day)[0] == 867:
		if not hud.popup.is_empty():
			hud.close_popup()  # 打仗的弹窗 (盟友叫你帮忙……) 会暂停, 关掉接着走
			main.clock.paused = false
		main._process(1.0)
	check(SaveGame.list().any(func(x: Dictionary) -> bool: return x.auto), "到 868 年自动存了一次档")


# ---- 提醒 (照三代的「重要事项」) ----

func alert(kind: String) -> Dictionary:
	hud.redraw()
	for a in hud.alerts:
		if a.kind == kind:
			return a
	return {}


func test_alerts() -> void:
	eq(hud.alerts.size(), 0, "没选人时没有提醒")
	main.play_as("wessex")
	var k := world.ruler("wessex")
	check(not alert("marry").is_empty(), "阿尔弗雷德成年没结婚: 有提醒")
	has_text(alert("marry").tip, "阿尔弗雷德")
	# 孩子没有老师
	var kid: Person = world.people["aethelhelm"]
	kid.birth_day = main.clock.day - 7 * 365
	kid.guardian = ""
	check(not alert("teacher").is_empty(), "7 岁的孩子没有老师: 有提醒")
	var idx := -1
	for i in hud.alerts.size():
		if hud.alerts[i].kind == "teacher":
			idx = i
	var r := hud._alert_rect(idx, hud.alerts.size())
	check(click_hud(r.get_center()), "点提醒")
	eq(hud.person_id, "aethelhelm")
	eq(hud.window.get("kind", ""), "teacher", "直接打开请老师的窗口")
	# 直辖超过上限
	for c in world.counties_of("wessex"):
		c.lord = k.id
	world._feudal_dirty = true
	check(not alert("domain").is_empty(), "直辖超过上限: 有提醒")
	# 大牢
	world.people["wulfhere_wiltshire"].prisoner_of = k.id
	check(not alert("prison").is_empty(), "有人关在大牢里: 有提醒")
	world.people["wulfhere_wiltshire"].prisoner_of = ""
	check(alert("prison").is_empty(), "放了就没了")


func test_player_kids_get_no_automatic_teacher() -> void:
	# 照三代 (也是第 4 块清单写的): 你家孩子的老师你请, 电脑家的自动请
	main.play_as("wessex")
	var kid: Person = world.people["aethelhelm"]
	kid.birth_day = main.clock.day - 6 * 365 - 10
	kid.guardian = ""
	kid.edu_years = 0
	world._grow(kid, main.clock.day, [])
	eq(kid.guardian, "", "你家孩子不自动请老师")
	check(kid.focus != "", "学什么自动选了 (可以改)")
	var other: Person = world.people["owain_g"]  # 格利维辛国王的儿子
	other.guardian = ""
	world._grow(other, main.clock.day, [])
	check(other.guardian != "", "电脑家的孩子自动请老师")


# ---- 开局设置 ----

func test_rules_window_before_start() -> void:
	var seed := world.name_seed
	check(click_hud(Hud.RULES_BUTTON.get_center()), "点横幅下面的「开局设置」")
	eq(hud.popup.get("kind", ""), "rules")
	check(click_hud(hud._rule_option(0, 2).get_center()), "生成家人选「关」")
	world = main.world
	hud = main.hud
	map = main.map
	eq(world.rules.generate_families, "off")
	eq(world.name_seed, seed, "同一个种子重新开局")
	check(not world.ruler("east_anglia").married())
	eq(hud.popup.get("kind", ""), "rules", "设置窗口还开着")
	check(click_hud(hud._menu_back().get_center()), "开始选人")
	main.play_as("wessex")
	hud.open_rules()
	check(click_hud(hud._rule_option(0, 0).get_center()))
	eq(world.rules.generate_families, "off", "开始以后不能改")


func test_ironman_menu() -> void:
	main.new_game({"ironman": "on"}, 5)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	hud._menu()
	check(click_hud(hud._menu_button(1).get_center()), "点存档")
	eq(hud.popup.view, "main", "铁人模式不能自己存档")
	has_text(hud._toast, "铁人模式")
	hud.close_popup()
	main.clock.paused = false
	main.clock.set_speed(5)
	while GameDate.from_day(main.clock.day)[1] < 7:
		if not hud.popup.is_empty():
			hud.close_popup()
			main.clock.paused = false
		main._process(1.0)
	check(SaveGame.list().any(func(x: Dictionary) -> bool: return x.label == "铁人模式"), "过了半年自动存了铁人模式的档")


# ---- 打仗 (第 6 块) ----

func row_named(prefix: String) -> int:
	for i in hud.window.get("rows", []).size():
		var r: Dictionary = hud.window.rows[i]
		if r.has("name") and String(r.name).begins_with(prefix):
			return i
	return -1


func test_army_window_raise_and_move() -> void:
	main.play_as("wessex")
	check(click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[1])), "右边一列第二个「军队」")
	eq(hud.window.get("kind", ""), "army")
	var i := row_named("征兵")
	check(i >= 0, "有征兵")
	check(click_hud(hud._win_row_rect(i).get_center()))
	var a := world.warfare.army_of(hud.player_id)
	check(not a.is_empty(), "征了兵")
	eq(map.selected_army, int(a.id), "征了兵就选中了")
	check(row_named("解散军队") >= 0, "窗口里能解散")
	# 右键点伦敦: 军队走过去
	map.focus(world.by_id.london.seat, 1.0)
	click_map(map.map_to_screen(world.by_id.london.seat), MOUSE_BUTTON_RIGHT)
	check(not a.path.is_empty(), "右键点了地, 军队有路要走")
	eq(a.path[a.path.size() - 1][0], "london", "去伦敦")
	has_text(hud._toast, "去伦敦")
	# 点军队的小牌子也能选中
	map.selected_army = -1
	map.focus(world.warfare.army_pos(a), 1.0)
	click_map(map.army_rect(a).get_center())
	eq(map.selected_army, int(a.id), "点牌子选中了")
	key(KEY_ESCAPE)
	eq(map.selected_army, -1, "Esc 不选了")


func test_declare_war_from_actions() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("isles")
	var me := hud.me()
	hud.show_person(world.realms.man.ruler_id)
	check(click_hud(person_button("互动")))
	var i := row_named("宣战")
	check(i >= 0, "互动里有宣战")
	check(click_hud(hud._win_row_rect(i).get_center()))
	eq(hud.window.get("kind", ""), "declare", "打开宣战窗口")
	var j := row_named("征服")
	check(j >= 0, "维京人能征服")
	check(click_hud(hud._win_row_rect(j).get_center()))
	check(world.warfare.wars.is_empty(), "点一次还不算")
	check(click_hud(hud._win_row_rect(j).get_center()))
	eq(world.warfare.wars.size(), 1, "点两次宣战了")
	eq(hud.window.get("kind", ""), "war", "接着打开战争窗口")
	hud.redraw()
	eq(hud._war_spots.size(), 1, "右上角多了这场仗的小图标")
	check(me.prestige < War.START_PRESTIGE_KING, "花了威望")
	# 投降 (点两次)
	var k := row_named("投降")
	check(click_hud(hud._win_row_rect(k).get_center()))
	check(click_hud(hud._win_row_rect(k).get_center()))
	check(world.warfare.wars.is_empty(), "投降了, 仗打完了")
	eq(hud.popup.get("kind", ""), "info", "弹窗说仗打完了")
	has_text(hud.popup.title, "打输了")


func test_war_declared_on_player_pauses() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	main.play_as("man")
	main.clock.paused = false
	var att := world.ruler("isles")
	var o: Dictionary = {}
	for x in world.warfare.cb_options(att, hud.me()):
		if x.cb == "conquest":
			o = x
	var ev := []
	world.warfare.declare(att, o, main.clock.day, ev)
	main.handle_events(ev)
	check(main.clock.paused, "有人向你宣战, 暂停")
	has_text(hud.popup.title, "向你宣战")
	hud.close_popup()
	hud.redraw()
	eq(hud._war_spots.size(), 1)


func test_ally_call_popup() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var wf := world.warfare
	var ev := []
	wf.declare(world.ruler("great_army"), {"cb": "conquest", "target": "nottingham", "targets": ["nottingham"], "claimant": "", "cost": 0.0,
			"label": "抢诺丁汉", "defender": world.ruler("mercia").id, "ok": true, "why": "", "truce": false}, main.clock.day, ev, true)
	main.handle_events(ev)
	eq(hud.popup.get("kind", ""), "ask", "盟友麦西亚挨打了, 问你去不去")
	check(click_hud(Hud.ASK_BUTTONS[0].get_center()), "点「去帮忙」")
	check(wf.wars[0].defenders.has(hud.player_id), "加入了防守方")


# ---- 阴谋 (第 7 块) ----

func test_murder_scheme_from_actions() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var me := hud.me()
	me.base_skills.intrigue = 30
	var t := world.ruler("mercia")
	hud.show_person(t.id)
	check(click_hud(person_button("互动")))
	var i := row_named("暗杀")
	check(i >= 0, "互动里有暗杀")
	check(click_hud(hud._win_row_rect(i).get_center()))
	check(world.intrigue.schemes.is_empty(), "点一次还不算")
	check(click_hud(hud._win_row_rect(i).get_center()))
	var s := world.intrigue.scheme_of(me.id, "murder")
	check(not s.is_empty(), "开始暗杀了")
	eq(hud.window.get("kind", ""), "scheme", "打开这个阴谋")
	# 拉内应
	var j := row_named("拉内应")
	check(click_hud(hud._win_row_rect(j).get_center()))
	eq(hud.window.get("kind", ""), "agents")
	check(not hud.window.rows.is_empty(), "有能拉的人")
	me.gold = 500.0
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(hud.window.get("kind", ""), "scheme", "拉完回到阴谋窗口")
	# 右边一列「阴谋」
	hud.close_window()
	check(click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[4])), "右边一列第五个「阴谋」")
	eq(hud.window.get("kind", ""), "schemes")
	check(row_named("暗杀") >= 0, "阴谋窗口里有这个暗杀")
	# 攒够机会: 提醒, 动手
	s.advantages = Schemes.READY
	hud.redraw()
	check(hud.alerts.any(func(a: Dictionary) -> bool: return a.kind == "scheme_ready"), "提醒可以动手")
	hud._open_scheme(int(s.id))
	var k := row_named("动手")
	check(click_hud(hud._win_row_rect(k).get_center()))
	check(click_hud(hud._win_row_rect(k).get_center()))
	check(not world.intrigue.schemes.has(int(s.id)), "动手了, 阴谋结束")


func test_blackmail_popup() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var me := hud.me()
	var k := world.ruler("mercia")
	me.secrets.append({"type": "murder", "target": world.ruler("alba").id, "day": main.clock.day, "known": [k.id], "exposed": false})
	var ev := []
	world.intrigue.blackmail(k, me, me.secrets[0], main.clock.day, ev)
	main.handle_events(ev)
	eq(hud.popup.get("kind", ""), "ask", "被勒索: 问你给不给把柄")
	check(click_hud(Hud.ASK_BUTTONS[0].get_center()), "给他把柄")
	check(world.intrigue.held_by(me, k), "他攥着你的把柄了")
	check(world.warfare.cb_options(me, k).all(func(o: Dictionary) -> bool: return not o.ok), "不能对他宣战了")


# ---- 第 8 块: 决议、随机事件 ----

func test_decisions_window() -> void:
	main.play_as("alba")
	var k := world.ruler("alba")
	k.gold = 400.0
	var c: Vector2 = Hud.BOTTOM_ROW[3][0]
	check(click_hud(c), "左下角最右边的「决议」能点")
	eq(hud.window.get("kind", ""), "decisions")
	var i := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].id == "kingdom:scotland":
			i = j
	check(i >= 0, "列出建立苏格兰王国")
	var rect := hud._win_row_rect(i)
	click_hud(rect.get_center())
	eq(world.title_holder("kingdom", "scotland"), "", "要点两次")
	click_hud(rect.get_center())
	eq(world.title_holder("kingdom", "scotland"), "alba", "点两次就建立了")
	eq(world.realms.alba.title, "苏格兰国王")
	no_meta("决议窗口")


func test_decision_alert() -> void:
	main.play_as("alba")
	world.ruler("alba").gold = 400.0
	hud._dec_day = -1
	var kinds: Array = hud.alerts_now().map(func(a: Dictionary) -> String: return a.kind)
	check(kinds.has("decision"), "能建立王国: 上方有提醒 %s" % str(kinds))


func test_story_popup_click() -> void:
	main.play_as("wessex")
	var me := hud.me()
	var d := {}
	for x in StoryEvents.defs():
		if x.id == "wandering_poet":
			d = x
	me.gold = 0.0
	var s := world.story.build(d, {"w": world, "me": me, "day": main.clock.day, "events": []})
	s.face = me.id
	main.clock.paused = false
	main.handle_events([{"type": "story", "story": s, "day": main.clock.day}])
	eq(hud.popup.get("kind", ""), "story", "事件弹窗")
	check(main.clock.paused, "弹窗时暂停")
	eq(hud._popup_faces[0].person, me, "事件有主角时显示他的动态头像")
	no_meta("事件窗口")
	click_hud(hud.story_option_rect(0, s.options.size()).get_center())
	eq(hud.popup.get("kind", ""), "story", "钱不够: 点了没用")
	me.gold = 50.0
	var g0 := me.gold
	check(click_hud(hud.story_option_rect(0, s.options.size()).get_center()), "点第一个办法")
	check(hud.popup.is_empty(), "选了就关上")
	eq(me.gold, g0 - 10.0, "赏了诗人 10 金币")


func test_story_keys_and_history() -> void:
	main.play_as("wessex")
	var me := hud.me()
	var d := {}
	for x in StoryEvents.defs():
		if x.id == "eclipse_878":
			d = x
	var s := world.story.build(d, {"w": world, "me": me, "day": main.clock.day, "events": []})
	main.handle_events([{"type": "story", "story": s, "day": main.clock.day}])
	var book := false
	for sp in hud._popup_spots:
		if Rect2(sp.position, sp.size) == Hud.STORY_BOOK:
			book = sp.tooltip_text.begins_with("历史背景")
	check(book, "照史料来的事件右上角有历史背景")
	key(KEY_ESCAPE)
	eq(hud.popup.get("kind", ""), "story", "Esc 关不掉, 一定要选")
	var p0 := me.prestige
	key(KEY_1)
	check(hud.popup.is_empty(), "按 1 选第一个")
	eq(me.prestige, p0 + 5.0)


func test_player_abdicates_from_breakdown() -> void:
	main.play_as("wessex")
	var me := hud.me()
	var heir := world.heir("wessex", main.clock.day)
	me.stress = 330.0
	var ev := []
	world.story._check_breaks(main.clock.day, ev)
	main.handle_events(ev)
	eq(hud.popup.get("kind", ""), "story")
	var s: Dictionary = hud.popup.story
	var i := -1
	for k in s.options.size():
		if s.options[k].get("kind", "") == "abdicate":
			i = k
	check(i >= 0, "第 3 档能让位")
	click_hud(hud.story_option_rect(i, s.options.size()).get_center())
	eq(hud.player_id, heir.id, "让位以后接着玩继承人")
	eq(hud.popup.get("kind", ""), "succession", "弹出继位的窗口")
	check(hud.popup.event.abdicated)


func test_match_sort_keeps_people() -> void:
	main.play_as("wessex")
	hud.show_person("alfred")
	hud._open_match()
	var before: Array = hud.window.rows.map(func(r: Dictionary) -> String: return r.person.id)
	before.sort()
	check(click_hud(hud._win_tab_rect(1, Hud.MATCH_TABS.size()).get_center()), "点「身份最高的在前」")
	eq(hud.window.get("kind", ""), "match", "还是说亲窗口")
	eq(hud.window.tab, 1)
	var after: Array = hud.window.rows.map(func(r: Dictionary) -> String: return r.person.id)
	after.sort()
	eq(after, before, "换排法: 名单里的人不变 (不会又换一批本地贵族)")
	var st: Array = hud.window.rows.map(func(r: Dictionary) -> int: return r.status)
	for i in st.size() - 1:
		check(st[i] >= st[i + 1], "身份高的在前")


func test_rules_defaults_and_reset() -> void:
	hud.open_rules()
	click_hud(hud._rule_option(1, 1).get_center())  # 铁人模式: 开
	hud = main.hud  # 改了设置会用新设置重新开一局 (界面也是新的)
	eq(main.world.rules.ironman, "on", "改了设置")
	eq(hud.popup.get("kind", ""), "rules", "改了以后还开着设置")
	check(click_hud(hud._rules_reset().get_center()), "点「恢复默认」")
	hud = main.hud
	world = main.world
	eq(main.world.rules, Rules.defaults(), "都换回默认的")
	hud.close_popup()
	main.play_as("wessex")
	hud.open_rules()
	var has_reset := false
	for sp in hud._popup_spots:
		if Rect2(sp.position, sp.size) == hud._rules_reset():
			has_reset = true
	check(not has_reset, "开始以后没有「恢复默认」")


# ---- 第 9 块: 议会 ----

func test_council_window() -> void:
	main.play_as("wessex")
	var k := hud.me()
	check(click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[3])), "右边一列第四个「议会」能点")
	eq(hud.window.get("kind", ""), "council")
	eq(hud.window.rows.size(), 6, "五个大臣 + 心腹")
	# 左边点人: 换人
	click_hud(hud.council_half(2, false).get_center())  # 管家
	eq(hud.window.get("kind", ""), "council_pick")
	eq(hud.window.seat, "steward")
	var i := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].get("new", false):
			i = j
			break
	check(i >= 0, "列了能请来的本地人")
	var newbie: Person = hud.window.rows[i].person
	hud._turn_page(i / hud._win_rows())  # 宫廷里人多的时候排在第二页
	click_hud(hud._win_row_rect(i % hud._win_rows()).get_center())
	eq(hud.window.get("kind", ""), "council", "选了回到议会")
	eq(world.council.member(k, "steward"), newbie, "请来的本地人当了管家")
	check(world.people.has(newbie.id))
	# 右边点活: 换一件活
	click_hud(hud.council_half(0, true).get_center())  # 首相的活
	eq(hud.window.get("kind", ""), "council_task")
	var f := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].id == "foreign":
			f = j
	click_hud(hud._win_row_rect(f).get_center())
	eq(world.council.council_of(k).chancellor.task, "foreign", "首相改办外交")
	eq(hud.window.get("kind", ""), "council")
	no_meta("议会窗口")


func test_council_pick_target() -> void:
	main.play_as("mercia")
	var k := hud.me()
	hud._open_window("council_task", 0, {"seat": "chaplain"})
	var t := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].id == "target":
			t = j
	check(t >= 0, "编造宣称能换目标")
	click_hud(hud._win_row_rect(t).get_center())
	eq(hud.window.get("kind", ""), "council_target")
	var last: int = hud.window.rows.size() - 1
	var want: String = hud.window.rows[last].id
	click_hud(hud._win_row_rect(mini(last, hud._win_rows() - 1)).get_center())
	if last < hud._win_rows():
		eq(world.council.council_of(k).chaplain.target, want, "换了目标")
	eq(hud.window.get("kind", ""), "council")


# ---- 对犯人的处置 (照三代) ----

func test_prisoner_actions() -> void:
	main.play_as("wessex")
	var k := hud.me()
	var v: Person = world.vassals_of(k)[0]
	v.prisoner_of = k.id
	world.cultures.all.anglo_saxon.traditions.append("mercy")  # 有这条传统才能刺瞎 (第 14 块)
	hud.show_person(v.id)
	hud._open_actions()
	var names: Array = hud.window.rows.map(func(r: Dictionary) -> String: return r.name)
	for n in ["用刑", "刺瞎", "阉割", "逼他出家", "流放"]:
		check(names.has(n), "关着的人的互动里有「%s」" % n)
	var i: int = names.find("刺瞎")
	var page_rows: int = hud._win_rows()
	hud.window.page = i / page_rows
	hud._make_window_spots()
	var rect := hud._win_row_rect(i % page_rows)
	click_hud(rect.get_center())
	check(not v.has_trait("blind"), "狠的事要点两次")
	click_hud(rect.get_center())
	check(v.has_trait("blind"), "点两次刺瞎了")
	no_meta("对犯人的处置")
	hud.show_person(k.id)
	var dread_spot := false
	for sp in hud._person_spots:
		if Rect2(sp.position, sp.size) == Hud.CHAR_DREAD:
			dread_spot = sp.tooltip_text.begins_with("恐惧")
	check(dread_spot, "人物窗口里有恐惧")


# ---- 性别法、随母婚 ----

func test_gender_law_row() -> void:
	main.play_as("wessex")
	var k := hud.me()
	k.prestige = 600.0
	hud._open_realm_window()
	var i := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].type == "gender":
			i = j
	check(i >= 0, "国家窗口里有性别法")
	var rect := hud._win_row_rect(i)
	click_hud(rect.get_center())
	eq(world.gender_law("wessex"), "male_only", "要点两次")
	click_hud(rect.get_center())
	eq(world.gender_law("wessex"), "male_pref", "点两次改成男人优先")
	eq(k.prestige, 100.0)


func test_matri_toggle() -> void:
	main.play_as("wessex")
	var k := hud.me()
	var d := world.make_noble("anglo_saxon", true, 17, main.clock.day)
	d.house = k.house
	d.father = k.id
	world._register(d)
	hud.show_person(d.id)
	hud._open_match()
	eq(hud.window.get("matri", false), false, "普通女儿默认不随母")
	check(click_hud(Hud.MATCH_MATRI.get_center()), "女的说亲有随母婚开关")
	eq(hud.window.matri, true)
	var labels: Array = hud.window.rows[0].acc.parts.map(func(x: Array) -> String: return x[0])
	check(labels.any(func(l: String) -> bool: return l.begins_with("随母婚")), "肯不肯里算上随母婚")


# ---- 勾引、情人、私生子 (第 12 块的一部分) ----

## 造一个住在你国家里的贵族
func noble(female: bool, age: int) -> Person:
	var p := world.make_noble(hud.me().culture, female, age, main.clock.day)
	world._register(p)
	return p


## 互动窗口里有这一行就点它 (翻到那一页); 没有返回 false
func click_row(label: String) -> bool:
	var names: Array = hud.window.rows.map(func(r: Dictionary) -> String: return r.name)
	var i := names.find(label)
	if i < 0:
		return false
	hud.window.page = i / hud._win_rows()
	hud._make_window_spots()
	return click_hud(hud._win_row_rect(i % hud._win_rows()).get_center())


func row_names() -> Array:
	return hud.window.rows.map(func(r: Dictionary) -> String: return r.name)


func test_seduce_from_window() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var q := noble(true, 25)
	hud.show_person(q.id)
	hud._open_actions()
	check(click_row("勾引"), "互动里有勾引")
	eq(world.intrigue.scheme_of(k.id, "seduce").get("target", ""), q.id, "开始了")
	check(not row_names().has("勾引"), "已经在勾引了, 这一行就没了")
	hud._open_schemes_window()
	has_text(hud.window.rows[0].name, "勾引", "阴谋窗口里看得到")
	hud._open_scheme(int(world.intrigue.scheme_of(k.id, "seduce").id))
	eq(hud.window.kind, "scheme")
	for age in [15, 16, 17]:
		hud.show_person(noble(true, age).id)
		hud._open_actions()
		eq(row_names().has("勾引"), age >= 16, "%d 岁的互动" % age)
	hud.show_person(noble(false, 25).id)
	hud._open_actions()
	check(not row_names().has("勾引"), "同性的没有")


func test_lover_actions() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var q := noble(true, 25)
	q.last_birth = main.clock.day
	world.love.begin(k, q, main.clock.day, [])
	hud.show_person(q.id)
	hud._open_actions()
	check(click_row("避孕"))
	check(world.love.avoiding(k, q), "避孕了")
	check(click_row("不避孕了"))
	check(not world.love.avoiding(k, q))
	check(click_row("分手"))
	check(k.lovers.has(q.id), "分手要点两次")
	check(click_row("分手"))
	check(not k.lovers.has(q.id), "分手了")
	hud.show_person(k.living_spouse().id)
	hud._open_actions()
	check(row_names().has("避孕"), "对配偶也能避孕")
	check(not row_names().has("勾引"))


func test_known_lovers_only() -> void:
	main.play_as("mercia")
	var a := noble(false, 30)
	var b := noble(true, 30)
	b.last_birth = main.clock.day
	world.love.begin(a, b, main.clock.day, [])
	check(hud._known_lovers(a).is_empty(), "别人的情人你不知道")
	a.secrets[0].known.append(hud.player_id)
	eq(hud._known_lovers(a), [b], "有人告诉你就看得到")


func test_seduce_ask_popup() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var a := noble(true, 25)
	a.last_birth = main.clock.day
	main.handle_events([{"type": "seduce_ask", "owner": a.id, "target": k.id, "day": main.clock.day}])
	eq(hud.popup.get("kind", ""), "ask")
	click_hud(Hud.ASK_BUTTONS[0].get_center())
	check(k.lovers.has(a.id), "答应了就是情人")
	var b := noble(true, 25)
	main.handle_events([{"type": "seduce_ask", "owner": b.id, "target": k.id, "day": main.clock.day}])
	click_hud(Hud.ASK_BUTTONS[1].get_center())
	check(not k.lovers.has(b.id), "回绝了")


func test_bastard_popup_and_legitimize() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var q := noble(true, 25)
	q.pregnant = {"father": k.id, "due": main.clock.day, "lover": true, "husband": ""}
	for seed in range(1, 100):  # 先定一个不是双胞胎、母亲也没事的随机数
		var probe := RandomNumberGenerator.new()
		probe.seed = seed
		if probe.randf() > 0.5:
			world.rng.seed = seed
			break
	var ev := []
	world._give_birth(q, main.clock.day, ev)
	main.handle_events(ev)
	eq(hud.popup.get("kind", ""), "ask", "问认不认")
	has_text(hud.popup.title, "一个私生")
	click_hud(Hud.ASK_BUTTONS[0].get_center())
	var kid: Person = world.children_of(k).filter(func(c: Person) -> bool: return c.has_trait("bastard"))[0]
	eq(hud.popup.get("kind", ""), "birth", "认了就起名")
	hud._pick_typed("小埃德")
	eq(kid.name, "小埃德")
	k.prestige = 300.0
	hud.show_person(kid.id)
	check(hud._person_badges(kid).has("bastard"), "人物窗口有私生子的牌子")
	hud._open_actions()
	check(click_row("立为合法"))
	check(click_row("立为合法"), "点两次")
	check(kid.can_inherit())
	no_meta("私生子的人物窗口")


func test_bastard_twins_asked_once() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var q := noble(true, 25)
	var ev := []
	var a := world.love.child_born(q, k, null, main.clock.day, ev)
	var b := world.love.child_born(q, k, null, main.clock.day, ev)
	eq(ev.size(), 1, "双胞胎只问一次")
	main.handle_events(ev)
	has_text(hud.popup.title, "两个私生")
	click_hud(Hud.ASK_BUTTONS[0].get_center())
	eq(hud.popup.get("kind", ""), "birth", "先给第一个起名")
	hud._pick_typed("老大")
	eq(hud.popup.get("kind", ""), "birth", "再给第二个起名")
	hud._pick_typed("老二")
	eq([a.name, b.name], ["老大", "老二"])
	check(a.father == k.id and b.father == k.id, "两个都认了")
	check(hud.popup.is_empty())


func test_spouse_affair_popup_and_expose() -> void:
	main.play_as("mercia")
	var k := hud.me()
	var wife := k.living_spouse()
	var a := noble(false, 30)
	wife.last_birth = main.clock.day
	world.love.begin(a, wife, main.clock.day, [])
	wife.secrets[0].known.append(k.id)
	main.handle_events([{"type": "affair_found", "owner": wife.id, "lover": a.id, "spouse": k.id, "day": main.clock.day}])
	has_text(hud.popup.title, wife.name)
	hud.close_popup()
	hud.show_person(wife.id)
	hud._open_actions()
	var label := "揭发: %s跟%s偷情" % [wife.name, a.name]
	check(row_names().has(label), "知道了能揭发")
	check(click_row(label))
	check(click_row(label))
	check(wife.has_trait("adulterer"), "传出去了")
	main.handle_events([{"type": "blackmail_ask", "viewer": a.id, "owner": k.id, "secret": "lover", "target": "没有", "secret_day": 0, "day": main.clock.day}])
	check(hud.popup.is_empty(), "没有这个秘密就不弹")


# ---- 派系和造反 (第 11 块) ----

## 让你的封臣都恨你, 拉起一个派系
func angry_faction(kind := "liberty") -> Dictionary:
	var k := hud.me()
	k.dread = 0.0
	var vs := world.vassals_of(k).filter(func(v: Person) -> bool: return v.adult(main.clock.day))
	for v in vs:
		v.memories = []
		v.traits = []
		v.contract = 1
		v.remember(k.id, "测试", -60, main.clock.day + 9999)
	world.factions.create(vs[0], kind, "", main.clock.day, [])
	var f := world.factions.faction_of(vs[0].id)
	for v in vs.slice(1):
		world.factions.join(v, f, [])
	return f


# ---- 宫廷 (第 10 块) ----

func test_court_window() -> void:
	main.play_as("wessex")
	var k: Person = hud.me()
	k.gold = 200.0
	k.prestige = 200.0
	click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[2]))
	eq(hud.window.get("kind", ""), "court")
	eq(hud.window.tab, 0)
	no_meta("大厅")
	click_hud(hud._win_tab_rect(4, Hud.COURT_TABS.size()).get_center())
	eq(hud.window.tab, 4)
	has_text(hud.window.summary,"君主母语")
	no_meta("宫廷用语")
	click_hud(hud._win_tab_rect(3, Hud.COURT_TABS.size()).get_center())
	eq(hud._win_pages(), 1, "十一个职位一页放得下")
	check(hud._win_row_rect(10).end.y <= Hud.WINDOW.end.y - 4, "最后一行没出框")
	eq(hud.window.rows.size(), Household.POSITIONS.size())
	no_meta("宫廷窗口")
	click_hud(hud._win_row_rect(0).get_center())
	eq(hud.window.kind, "court_pick")
	no_meta("挑医生")
	var n: int = hud.window.rows.size()
	var doc: Person = hud.window.rows[n - 2].person
	hud._do_action(n - 2)
	eq(world.household.holders(k, "physician"), [doc], "请来一个好医生")
	near_gold(k.gold, 170.0)
	eq(hud.window.kind, "court", "挑完回到宫廷窗口")
	has_text(hud.window.rows[0].name, doc.name)
	hud._open_window("court_pick", 0, {"pos": "physician"})
	hud._do_action(0)
	hud._do_action(0)
	check(world.household.holders(k, "physician").is_empty(), "点两次撤掉")
	hud._open_court_window()
	click_hud(Hud.MATCH_MATRI.get_center())
	eq(hud.window.kind, "courtiers")
	no_meta("住在宫廷的人")


func near_gold(a: float, b: float) -> void:
	check(absf(a - b) < 0.5, "%.1f 应该是 %.1f" % [a, b])


func test_guest_and_hostage_actions() -> void:
	main.play_as("wessex")
	var k: Person = hud.me()
	k.gold = 100.0
	var ev := []
	world.household._arrive(k, main.clock.day, ev)
	main.handle_events(ev)
	var g: Person = world.people[ev[0].person]
	g.traits = []
	g.memories = []
	hud._open_window("courtiers")
	hud._do_action(hud.window.rows.map(func(r: Dictionary) -> Person: return r.person).find(g))
	eq(hud.window.kind, "actions", "点开看他能做什么")
	no_meta("客人")
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "请他留下":
			hud._do_action(i)
			break
	eq(g.guest_until, 0, "留下了")
	var foe := world.ruler("gwynedd")
	var kid := world.household.hostage_pick(foe)
	if kid == null:
		return
	ev = []
	world.household.take_hostage(k, foe, main.clock.day, ev)
	main.handle_events(ev)
	hud.show_person(kid.id)
	has_text(hud._status_line(kid), "当人质")
	hud._open_actions()
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "送他回家":
			hud._do_action(i)
			break
	eq(kid.hostage_of, "", "送回家了")
	main.handle_events([{"type": "hostage", "person": kid.id, "from": k.id, "to": foe.id, "day": main.clock.day}])
	has_text(hud.popup.get("title", ""), "人质")
	no_meta("孩子被带去当人质")


# ---- 宗教 (第 13 块) ----

func test_faith_window() -> void:
	main.play_as("great_army")
	var k: Person = hud.me()
	k.traits.erase("zealous")
	click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[7]))
	eq(hud.window.get("kind", ""), "faith")
	no_meta("宗教窗口")
	var i := -1
	for j in hud.window.rows.size():
		if hud.window.rows[j].name == "改信罗马教派":
			i = j
	check(i >= 0, "能改信罗马教派")
	check(not hud.window.rows[i].ok, "虔诚不够")
	k.piety = 300.0
	hud._open_faith_window()
	check(click_row("改信罗马教派"))
	eq(k.own_rite(), "norse", "点一次还没改")
	check(click_row("改信罗马教派"))
	eq(k.own_rite(), "roman", "点两次就改了")
	eq(int(k.piety), 50)
	hud.close_window()
	click_hud(Vector2(22, Hud.LEFT_SQUARES_Y[1]))
	eq(hud.window.get("kind", ""), "faith", "左边的十字也能打开")


func test_tenet_window() -> void:
	main.play_as("wessex")
	var k: Person = hud.me()
	hud._open_faith_window()
	for i in hud.window.rows.size():
		if hud.window.rows[i].name.begins_with("你的信条"):
			hud._do_action(i)
			break
	eq(hud.window.kind, "tenet")
	no_meta("挑信条")
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "布道":
			click_hud(hud._win_row_rect(i).get_center())
			break
	eq(k.tenet, "mendicant")
	eq(hud.window.kind, "faith", "挑完回到宗教窗口")


func test_found_rite() -> void:
	main.play_as("mercia")
	var k: Person = hud.me()
	k.piety = 5000.0
	hud._open_faith_window()
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "立新教派":
			hud._do_action(i)
			break
	eq(hud.window.kind, "rite")
	no_meta("立新教派")
	check(not hud.window.rows[0].ok, "还没改")
	eq(hud.window.rows.size(), 9, "一页放得下")
	click_hud(hud._win_row_rect(2).get_center())
	has_text(hud.window.rows[2].name, "男女平等")
	click_hud(hud._win_row_rect(6).get_center())
	check(hud.window.rows[0].ok, hud.window.rows[0].why)
	click_hud(hud._win_row_rect(0).get_center())
	click_hud(hud._win_row_rect(0).get_center())
	eq(hud.popup.get("kind", ""), "rite_name", "给教派起名")
	no_meta("给教派起名")
	hud.name_edit.text = "塔姆沃思教派"
	click_hud(Hud.NAME_OK.get_center())
	check(hud.popup.is_empty())
	eq(Rites.rite_name(k.own_rite()), "塔姆沃思教派")
	check(k.equal_rite())
	map.set_mode(MapView.Mode.FAITH)
	check(map.overlay._groups().any(func(g: Dictionary) -> bool: return g.text == "塔姆沃思教派"), "地图上有它")
	hud._open_realm_window()
	hud._open_window("grant", 0, {"county": world.lands_of(k).filter(func(c: Dictionary) -> bool: return c.id != world.realms.mercia.capital)[0].id})
	check(hud.window.rows.any(func(r: Dictionary) -> bool: return r.person.female), "能封给女人")


func test_excommunicate_action() -> void:
	main.play_as("wessex")
	var k: Person = hud.me()
	k.piety = 1000.0
	var t := world.ruler("mercia")
	t.traits = ["adulterer", "sadistic"]
	t.piety = 0.0
	hud.show_person(t.id)
	hud._open_actions()
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "请教会逐出他":
			hud._do_action(i)
			hud._do_action(i)
			break
	check(Church.is_out(t))
	hud.show_person(t.id)
	main.handle_events([{"type": "excommunicated", "person": k.id, "by": t.id, "day": main.clock.day}])
	eq(hud.popup.get("title", ""), "你被逐出了教会")
	no_meta("被逐出教会")


# ---- 活动 (第 18 块) ----

## 点名字以这个开头的那一行
func tap(prefix: String) -> bool:
	var i := row_named(prefix)
	return i >= 0 and click_row(hud.window.rows[i].name)


func test_wander_window() -> void:
	main.new_game({"wars": "off"}, 7)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var m := hud.me()
	m.gold = 300
	hud._open_life_window()
	click_hud(hud._win_tab_rect(5, 6).get_center())
	eq(hud.window.tab, 5)
	click_hud(hud.life_way_rect(0).get_center())
	eq(m.way, "destination")
	main.handle_events([{"type": "perk_point", "path": "wander", "day": world.today, "person": m.id}])
	for i in [1, 2, 3]:
		has_text(hud._trait_tip("walker_%d" % i), "行")
	hud._open_acts()
	click_row("看名胜")
	eq(hud.window.kind, "act_plan")
	tap("去哪里")
	eq(hud.window.kind, "act_place")
	no_meta("名胜")
	check(hud.window.rows.any(func(r: Dictionary) -> bool: return r.desc.contains("圣地")))
	hud._choose_row(0)
	tap("上路")
	tap("上路")
	eq(world.activities.current(m).kind, "sights")
	check(not row_names().any(func(n: String) -> bool: return n.contains("心思")))
	main.handle_events([{"type": "sight", "day": world.today, "place": "伦敦", "lines": ["王都, 漫游经验 +100"]}])


func test_wander_peers() -> void:
	main.new_game({"wars": "off"}, 7)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var m := hud.me()
	var kid := world._new_child(m, m.living_spouse(), world.today - 7 * GameDate.YEAR_DAYS)
	kid.remember(m.id, "测试", 40, world.today + 200)
	m.birth_day = world.today - 10 * GameDate.YEAR_DAYS
	hud._open_acts()
	eq(row_names(), ["见小伙伴"])
	click_row("见小伙伴")
	tap("发请帖")
	tap("发请帖")
	tap("心思")
	eq(hud.window.kind, "act_target")
	for n in row_names():
		check(n == "散心" or n.ends_with("交朋友"), n)


func test_acts_window() -> void:
	main.new_game({"wars": "off"}, 5)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	var ac := world.activities
	var m: Person = hud.me()
	m.gold = 300.0
	check(click_hud(Hud.BOTTOM_ROW[4][0]), "左下角最右边的「活动」")
	eq(hud.window.get("kind", ""), "acts")
	no_meta("活动")
	eq(row_names(), ["宴会", "打猎", "朝圣", "巡查", "看名胜", "巡游与比武"])
	click_row("打猎")
	eq(hud.window.kind, "act_plan")
	no_meta("安排打猎")
	tap("在哪里")
	eq(hud.window.kind, "act_place")
	no_meta("在哪里")
	var j := -1
	for i in hud.window.rows.size():
		if hud.window.rows[i].name != world.by_id[hud.act_draft.place].name and world.activities.trip_days(m, world.activities.places(m, "hunt")[i]) > 0.0:
			j = i
	var where: String = world.activities.places(m, "hunt")[j]
	hud._choose_row(j)
	eq(hud.act_draft.place, where)
	eq(hud.window.kind, "act_plan")
	tap("排场")
	eq(int(hud.act_draft.style), 1)
	tap("护卫")
	eq(hud.act_draft.kit, ["guards"])
	tap("护卫")
	eq(hud.act_draft.kit, [])
	tap("请 ")
	eq(hud.window.kind, "act_guests")
	no_meta("请谁")
	var n: int = hud.act_draft.guests.size()
	hud._choose_row(0)
	eq(hud.act_draft.guests.size(), n - 1, "不请他了")
	hud._open_window("act_plan")
	var gold := m.gold
	tap("发请帖")
	check(ac.current(m).is_empty(), "点一下还不算")
	tap("发请帖")
	var a := ac.current(m)
	check(not a.is_empty(), "办起来了")
	eq(a.place, where)
	check(m.gold < gold)
	eq(hud.window.kind, "acts")
	no_meta("在路上")
	has_text(hud._status_line(m), world.by_id[where].name + "打猎的路上")
	check(hud.alerts_now().any(func(x: Dictionary) -> bool: return x.kind == "act"))
	map.focus(world.by_id[where].seat, 1.0)
	map.overlay.queue_redraw()
	tap("心思")
	eq(hud.window.kind, "act_target")
	no_meta("心思")
	hud._choose_row(1)
	eq(a.intent, "friend")
	click_row("不办了")
	click_row("不办了")
	check(ac.current(m).is_empty())


func test_invited() -> void:
	main.new_game({"wars": "off"}, 5)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	var ac := world.activities
	var m: Person = hud.me()
	var foe := world.ruler("mercia")
	foe.gold = 200.0
	var ev := []
	var r := ac.host(foe, "feast", world.realms.mercia.capital, 0, [], [m.id], world.today, ev)
	check(r.ok, r.text)
	main.handle_events(ev)
	has_text(hud.popup.get("title", ""), "请你赴宴")
	hud.popup.on_yes.call()
	hud.close_popup()
	check(not m.journey.is_empty(), "上路了")
	eq(ac.current(m).id, r.act)
	hud._open_acts()
	no_meta("去赴宴")
	check(row_names().has("先走"))
	main.handle_events([{"type": "act_end", "kind": "feast", "host": foe.id, "place": "伦敦", "lines": ["威望 +10, 压力 -20"], "day": world.today}])
	has_text(hud.popup.get("title", ""), "散场")
	hud.close_popup()
	main.handle_events([{"type": "act_home", "day": world.today}, {"type": "act_cancel", "kind": "feast", "host": foe.id, "who": [m.id], "why": "打仗了", "day": world.today}])
	check(hud._notes.any(func(x: Array) -> bool: return x[0].contains("到家了")))


## 活动里和路上的每一件事都弹一遍: 字合规矩, 每个办法都能选
func test_activity_events_popup() -> void:
	main.new_game({"wars": "off"}, 5)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	var m: Person = hud.me()
	var foe := world.ruler("mercia")
	for d in ActivityEvents.defs() + [ActivityEvents._robbers(), ActivityEvents._storm(), ActivityEvents._fog(), ActivityEvents._flood(), ActivityEvents._pedlar(), ActivityEvents._well(), ActivityEvents._known(), ActivityEvents._fork()]:
		for i in d.options.size():
			m.gold = 100.0
			m.traits = m.traits.filter(func(t: String) -> bool: return not t in World.WOUNDS)
			m.journey = {"act": 1, "to": "dorset", "path": [["dorset", 5.0, false]], "leg": 0.0, "at": "wiltshire", "back": false, "kit": [], "kind": "hunt"}
			var act := {"id": 1, "kind": "feast", "host": foe.id if d.get("host", true) == false else m.id, "place": "dorset", "site": "", "guests": [], "host_here": true, "lines": [], "game": "", "style": 0}
			var c := {"w": world, "me": m, "day": world.today, "events": [], "act": act, "who": foe.id, "where": "多塞特"}
			var s := world.story.build(d, c)
			main.handle_events([{"type": "story", "story": s, "day": world.today}])
			if i == 0:
				no_meta("事件「%s」" % d.title)
			hud.close_popup()
			if i < s.options.size():
				check(world.story.choose(s, i) != "", "%s 第 %d 个办法有结果" % [d.title, i + 1])
			check(m.alive, d.title)
	var q := ActivityEvents.quarry(world, m, {"id": 1, "kind": "hunt", "host": m.id, "place": "dorset", "site": "", "guests": [], "host_here": true, "lines": [], "game": "", "style": 1}, world.today)
	eq(q.options.size(), 4)
	world.story.choose(q, 1)
	eq(q.ctx.act.game, "deer")
	m.journey = {}


func test_strain_shown() -> void:
	main.play_as("wessex")
	var m: Person = hud.me()
	m.traits = ["greedy", "compassionate"]
	var v: Person = world.vassals_of(m)[0]
	hud.show_person(v.id)
	hud._open_actions()
	for r in hud.window.rows:
		if r.name == "送礼" or r.name == "关进大牢":
			has_text(r.desc, "你压力 +")


func test_faith_map_mode() -> void:
	click_hud(Hud.MODE_SMALL[5])
	eq(map.mode, MapView.Mode.FAITH)
	var texts: Array = map.overlay._groups().map(func(g: Dictionary) -> String: return g.text)
	for t in ["罗马教派", "海岛教派", "北欧旧神"]:
		check(texts.has(t), "地图上写着" + t)


func test_concubine_window() -> void:
	main.play_as("orkney")
	var k: Person = hud.me()
	k.birth_day = main.clock.day - 30 * GameDate.YEAR_DAYS
	hud.show_person(k.id)
	check(hud._person_buttons(k).any(func(b: Array) -> bool: return b[0] == "纳妾"))
	hud._open_window("match", 0, {"concubine": true})
	check(hud.window.rows.size() >= 3)
	for r in hud.window.rows:
		check(r.person.age(main.clock.day) >= 16, "都满 16 岁")
	check(hud.window.rows[0].acc.total > 0, "有肯的")
	click_hud(hud._win_row_rect(0).get_center())
	eq(k.concubines.size(), 1)
	main.play_as("wessex")
	check(not hud._person_buttons(hud.me()).any(func(b: Array) -> bool: return b[0] == "纳妾"), "基督徒没有这个按钮")


func test_divorce_action() -> void:
	main.play_as("mercia")
	var k: Person = hud.me()
	var s := k.living_spouse()
	hud.show_person(s.id)
	var find := func() -> Dictionary: return hud._actions_for(s).filter(func(a: Dictionary) -> bool: return a.name == "离婚")[0]
	check(not find.call().ok, "没有理由不能离")
	s.traits.append("adulterer")
	hud._open_actions()
	for i in hud.window.rows.size():
		if hud.window.rows[i].name == "离婚":
			hud._do_action(i)
			hud._do_action(i)
			break
	check(not k.married(), "离了")


func test_baptism_popup() -> void:
	main.play_as("great_army")
	var k: Person = hud.me()
	k.prestige = 9999.0
	k.gold = 100.0
	var foe := world.ruler("mercia")
	for answer in [1, 0]:
		var war := world.warfare.war_between(k.id, foe.id)
		if war.is_empty():
			world.warfare.truces.clear()
			var opts := world.warfare.cb_options(k, foe).filter(func(o: Dictionary) -> bool: return o.ok)
			if opts.is_empty():
				foe = world.ruler("northumbria")
				war = world.warfare.war_between(k.id, foe.id)
				if war.is_empty():
					opts = world.warfare.cb_options(k, foe).filter(func(o: Dictionary) -> bool: return o.ok)
			if war.is_empty():
				check(not opts.is_empty(), "能开战")
				world.warfare.declare(k, opts[0], main.clock.day, [])
				war = world.warfare.war_between(k.id, foe.id)
		while not hud.popup.is_empty():
			hud.close_popup()
		main.handle_events([{"type": "baptism_ask", "war": war.id, "winner": foe.id, "day": main.clock.day}])
		eq(hud.popup.get("kind", ""), "ask")
		no_meta("要你受洗")
		click_hud(Hud.ASK_BUTTONS[answer].get_center())
		check(not world.warfare.wars.has(war), "仗打完了")
		eq(k.own_rite(), "roman" if answer == 0 else "norse")


func test_force_baptism_row() -> void:
	main.play_as("northumbria")
	var war := world.warfare.war_between(hud.player_id, world.ruler("great_army").id)
	check(not war.is_empty(), "开局就在打")
	var row: Dictionary = hud._war_rows(hud.me(), int(war.id)).filter(func(r: Dictionary) -> bool: return r.name == "逼他受洗")[0]
	check(not row.ok, "还没打赢")
	var dane := world.ruler("great_army")
	row.do.call([])
	eq(dane.own_rite(), "roman")


func test_faction_window() -> void:
	main.play_as("wessex")
	hud._open_factions_window()
	check(hud.window.rows.is_empty(), "没有派系")
	var f := angry_faction()
	f.discontent = 50.0
	hud._update_alerts()
	check(hud.alerts.any(func(a: Dictionary) -> bool: return a.kind == "faction"), "提醒派系快闹事了")
	hud._open_factions_window()
	eq(hud.window.rows.size(), 1)
	click_hud(hud._win_row_rect(0).get_center())
	eq(hud.window.kind, "faction", "点开看这个派系")
	eq(hud.window.rows.size(), f.members.size(), "列出参加的人")
	no_meta("派系窗口")


func test_ultimatum_yes() -> void:
	main.play_as("wessex")
	var f := angry_faction()
	var v: Person = world.people[f.leader]
	main.handle_events([{"type": "ultimatum", "faction": f.id, "realm": f.realm, "day": main.clock.day}])
	eq(hud.popup.get("title", ""), "最后通牒")
	click_hud(Hud.ASK_BUTTONS[0].get_center())
	eq(v.contract, 0, "答应了: 合同降一档")
	check(world.warfare.wars_of(hud.player_id).is_empty())


func test_ultimatum_no_starts_war() -> void:
	main.play_as("wessex")
	var f := angry_faction()
	main.handle_events([{"type": "ultimatum", "faction": f.id, "realm": f.realm, "day": main.clock.day}])
	click_hud(Hud.ASK_BUTTONS[1].get_center())
	eq(hud.popup.get("title", ""), "打内战了")
	hud.close_popup()
	var war: Dictionary = world.warfare.wars_of(hud.player_id)[0]
	hud._open_war(int(war.id))
	has_text(hud._war_title(war), "造反的封臣")
	check(not row_names().any(func(n: String) -> bool: return n.begins_with("花钱求和")), "造反的不收钱")
	hud._open_factions_window()
	has_text(hud.window.rows[0].name, "造反", "派系窗口里也看得到")


func test_ultimatum_claimant_ends_game() -> void:
	main.play_as("wessex")
	var k := hud.me()
	var q: Person = world.people["alfred"]
	q.claims = ["realm:wessex"]
	var vs := world.vassals_of(k).filter(func(v: Person) -> bool: return v.adult(main.clock.day))
	k.dread = 0.0
	vs[0].memories = []
	vs[0].traits = []  # 怯懦的人吓坏了拉不了派系
	vs[0].remember(k.id, "测试", -90, main.clock.day + 9999)
	check(world.factions.create(vs[0], "claimant", q.id, main.clock.day, []).ok)
	var f := world.factions.faction_of(vs[0].id)
	main.handle_events([{"type": "ultimatum", "faction": f.id, "realm": f.realm, "day": main.clock.day}])
	click_hud(Hud.ASK_BUTTONS[0].get_center())
	eq(hud.popup.get("title",""),"家族何去何从")
	check(click_hud(Hud.ASK_BUTTONS[1].get_center()))
	eq(hud.popup.get("title", ""), "你的王位被抢走了")
	hud.close_popup()
	eq(hud.player_id, "", "可以换一个人")


func test_vassal_makes_faction() -> void:
	main.play_as("wulfhere_wiltshire")
	var m := hud.me()
	m.traits = []  # 怯懦的人永远吓坏了, 拉不了派系
	m.contract = 1
	hud._open_factions_window()
	check(row_names().has("拉派系: 争取少交") and row_names().has("拉派系: 独立"), "封臣能自己拉派系")
	check(click_row("拉派系: 独立"))
	var f := world.factions.faction_of(m.id)
	eq(f.get("kind", ""), "independence")
	hud._open_faction(int(f.id))
	check(row_names().has("送最后通牒"), "带头的能送最后通牒")
	check(click_row("退出"))
	check(world.factions.faction_of(m.id).is_empty())


func test_vassal_leads_revolt() -> void:
	main.play_as("wulfhere_wiltshire")
	var m := hud.me()
	var k := world.liege_of(m)
	k.traits = ["brave", "arrogant", "stubborn"]
	m.traits = []
	m.contract = 1
	world.factions.create(m, "independence", "", main.clock.day, [])
	var f := world.factions.faction_of(m.id)
	hud._open_faction(int(f.id))
	check(click_row("送最后通牒"))
	check(click_row("送最后通牒"), "点两次")
	check(not world.warfare.wars_of(m.id).is_empty() or m.realm != "", "国王不答应就打起来, 答应就独立")
	hud._open_army_window()
	hud._update_alerts()


# ---- 生活方式 (第 12 块) ----

func test_life_window() -> void:
	main.play_as("mercia")
	var m := hud.me()
	var n := Lifestyle.by_age(m.age(main.clock.day))
	eq(Lifestyle.total_points(m), n, "开局的点数自己挑")
	check(hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "way"), "提醒挑重点")
	check(hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "perk" and a.count == n), "提醒能学技能")
	click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[6]))
	eq(hud.window.get("kind", ""), "life")
	click_hud(hud._win_tab_rect(1, Lifestyle.PATHS.size()).get_center())
	eq(hud.window.tab, 1, "换到军事")
	click_hud(hud.life_way_rect(2).get_center())
	eq(m.way, "strategy", "第一次挑重点点一下就行")
	click_hud(hud.life_way_rect(0).get_center())
	eq(m.way, "strategy", "五年里不能换")
	has_text(hud._toast, "才能换")
	var first := hud.life_perk_rect(0, 3, 0).get_center()
	click_hud(first)
	eq(m.perks.size(), 0, "点一下还没学")
	has_text(hud._toast, "再点一次")
	click_hud(first)
	eq(m.perks, ["strategist0"])
	eq(Lifestyle.total_points(m), n - 1)
	click_hud(hud.life_perk_rect(0, 3, 8).get_center())
	has_text(hud._toast, "要先学")
	click_hud(hud.life_reset_rect().get_center())
	click_hud(hud.life_reset_rect().get_center())
	eq(m.perks.size(), 0, "洗掉了")
	check(m.perks_reset)
	no_meta("生活方式窗口")
	click_hud(Vector2(22, Hud.LEFT_SQUARES_Y[0]))
	eq(hud.window.get("kind", ""), "life", "头像左边的蜡烛也能打开")


func test_life_actions() -> void:
	main.play_as("wessex")
	var m := hud.me()
	m.points = {"any": 40}
	m.gold = 500.0
	var q := world.ruler("mercia")
	hud.show_person(q.id)
	hud._open_actions()
	check(not row_names().has("交朋友"), "没学就没有")
	for t in ["patriarch", "schemer", "diplomat"]:
		for i in 9:
			check(world.lifestyle.learn(m, Lifestyle.perk_id(t, i)).ok)
	hud._open_actions()
	for n in ["交朋友", "造把柄", "绑架", "买停战"]:
		check(row_names().has(n), n)
	check(click_row("交朋友"))
	eq(world.intrigue.scheme_on(m.id, "friend", q.id).get("target", ""), q.id)
	hud._open_schemes_window()
	check(row_names().has("跟%s交朋友" % q.name), str(row_names()))
	no_meta("阴谋窗口")
	hud.show_person(q.id)
	hud._open_actions()
	click_row("绑架")
	click_row("绑架")
	eq(hud.window.get("kind", ""), "scheme", "点两次, 打开这个阴谋")
	world.lifestyle.befriend(m, q)
	hud.show_person(m.id)
	check(hud._family.has(q.id), "朋友在家人那一排")
	check(hud._person_badges(m).has("life_schemer"), "特点显示出来")


func test_life_messages() -> void:
	main.play_as("wessex")
	var m := hud.me()
	var q := world.ruler("mercia")
	var day: int = main.clock.day
	m.doom = day + 300
	main.handle_events([{"type": "foretold", "person": m.id, "day": day}])
	eq(hud.popup.get("title", ""), "你知道自己时候到了")
	hud.close_popup()
	main.handle_events([{"type": "abduct", "owner": q.id, "target": m.id, "ok": true, "found": true, "blocked": false, "chance": 50, "day": day}])
	eq(hud.popup.get("title", ""), "你被绑架了")
	hud.close_popup()
	for e in [{"type": "perk_point", "person": m.id, "path": "martial"}, {"type": "life_scheme", "kind": "friend", "owner": m.id, "target": q.id, "ok": true},
			{"type": "life_scheme", "kind": "hook", "owner": q.id, "target": m.id, "ok": false}, {"type": "pact", "a": q.id, "b": world.ruler("alba").id},
			{"type": "martyr", "owner": q.id, "target": m.id, "lover": world.ruler("alba").id, "found": true}]:
		e.day = day
		hud._notes.clear()
		main.handle_events([e])
		eq(hud._notes.size(), 1, e.type)
	# 一口气走过一个月，结盟的人可能已经失去王位。
	var rid := q.realm
	q.realm = ""
	hud._notes.clear()
	main.handle_events([{"type": "pact", "a": q.id, "b": world.ruler("alba").id, "day": day}])
	eq(hud._notes.size(), 0, "不再通知失效的同盟")
	q.realm = rid
	hud.show_popup({"kind": "story", "story": world.story.build(LifeEvents.defs()[0], {"w": world, "me": m, "day": day, "events": []})})
	no_meta("生活方式的事件")
	hud._pick_story(1)
	check(hud.popup.is_empty())


func test_pact_ask() -> void:
	main.play_as("wessex")
	var q := world.ruler("alba")
	for yes in [false, true]:
		main.handle_events([{"type": "pact_ask", "owner": q.id, "target": hud.player_id, "day": main.clock.day}])
		has_text(hud.popup.get("title", ""), "想跟你结盟")
		no_meta("结盟的窗口")
		click_hud(Hud.ASK_BUTTONS[0 if yes else 1].get_center())
		eq(world.allies("wessex").has("alba"), yes)
	has_text(hud._toast, world.realm_name("alba"))


func test_became_vassal() -> void:
	main.play_as("gwent")
	var m := hud.me()
	var ev := []
	world.subjugate(m, world.ruler("mercia"), main.clock.day, ev)
	main.handle_events(ev)
	eq(hud.popup.get("title", ""), "你成了封臣")
	hud.close_popup()
	eq(hud.player, "mercia", "接着玩封臣")
	check(world.is_landed(hud.me()))
	hud._open_realm_window()
	hud._open_army_window()
	hud._open_council_window()
	for i in 3:
		main.handle_events(world.advance(30, main.clock.day + 30 * (i + 1)))


# ---- 领地建设 (第 15 块) ----

func test_land_window() -> void:
	main.play_as("wessex")
	var m := hud.me()
	m.gold = 400.0
	var c: Dictionary = world.by_id.hampshire
	main._on_county_clicked(c.index)
	click_hud(Vector2(400, 915))
	eq(hud.window.get("kind", ""), "land", "领地窗口里点「聚落和建筑」")
	check(row_names().has("村庄") and row_names().has("港口"), str(row_names()))
	no_meta("聚落窗口")
	check(click_row("村庄"))
	eq(hud.window.kind, "land_district")
	check(row_names().has("麦田"))
	no_meta("一个区的窗口")
	check(click_row("麦田"))
	eq(hud.window.kind, "land", "盖上以后回到聚落窗口")
	eq(c.places[0].work.get("id", ""), "field")
	check(absf(m.gold - 370.0) < 0.5, "花了 30 金币: %.1f" % m.gold)
	check(row_names().has("正在盖: 麦田"))
	click_row("正在盖: 麦田")
	check(click_row("正在盖: 麦田"), "点两次不盖了")
	check(c.places[0].work.is_empty())
	click_hud(hud._win_tab_rect(1, 3).get_center())
	eq(hud.window.tab, 1, "建新聚落")
	click_row("建一座堡寨")
	check(click_row("建一座堡寨"))
	eq(c.founding.get("kind", ""), "burh")
	check(row_names().has("正在建: 汉普郡堡寨"), str(row_names()))


func test_land_new_district() -> void:
	main.play_as("wessex")
	var m := hud.me()
	m.gold = 400.0
	var c: Dictionary = world.lands_of(m).filter(func(x: Dictionary) -> bool: return x.id != "hampshire")[0]
	hud._open_land(c.id)
	check(click_row("空地"))
	eq(hud.window.kind, "land_new")
	eq(hud.window.rows.size(), Land.DISTRICTS.size() - 1, "除了村庄都列出来")
	check(click_row("住宅"))
	eq(c.places[0].work.get("id", ""), "housing")
	hud._update_alerts()
	check(hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "build"), "有钱有空地就提醒")
	main.handle_events([{"type": "built", "county": c.id, "place": 0, "text": "盖好了", "payer": m.id, "day": main.clock.day}])
	eq(hud._notes[0][0], "盖好了")


func test_land_before_choosing() -> void:
	main._on_county_clicked(world.by_id.london.index)
	hud._open_county_land()
	eq(hud.window.get("kind", ""), "land", "还没选人也能看")
	hud.close_window()
	var q := world.ruler("mercia")
	main.play_as("wessex")
	hud._open_land(world.lands_of(q)[0].id)
	for r in hud.window.rows:
		r.do.call([])  # 别人的地: 看得到, 盖不了
		hud._open_land(world.lands_of(q)[0].id)
	hud._open_window("land_new", 0, {"county": world.lands_of(q)[0].id, "place": 0})
	check(hud.window.rows.all(func(r: Dictionary) -> bool: return not r.ok), "别人的地盖不了")


func test_realm_window_opens_capital() -> void:
	main.play_as("wessex")
	hud._open_realm_window()
	for i in hud.window.rows.size():
		if hud.window.rows[i].type == "county" and hud.window.rows[i].capital:
			hud._choose_row(i)
			break
	eq(hud.window.get("kind", ""), "land")
	eq(hud.window.get("county", ""), world.realms.wessex.capital)


# ---- 市场 (第 15 块第二版) ----

func test_market_window() -> void:
	main.play_as("wessex")
	var tr := world.trade
	hud._open_realm_window()
	for i in hud.window.rows.size():
		if hud.window.rows[i].type == "markets":
			hud._choose_row(i)
			break
	eq(hud.window.get("kind", ""), "markets", "领地窗口里有市场")
	eq(hud.window.rows.size(), 3, "威塞克斯、肯特、萨塞克斯")
	no_meta("市场列表")
	check(click_row("威塞克斯的市场"))
	eq(hud.window.kind, "market")
	no_meta("一个市场")
	check(click_row("市场税 2%"))
	eq(int(tr.tolls.wessex), 3, "点一下加 1%")
	eq(hud.window.kind, "market", "还在市场窗口")
	check(click_row("跟别的市场连起来"))
	eq(hud.window.kind, "market_link")
	no_meta("连哪个市场")
	check(click_row("萨塞克斯"))
	eq(tr.links.size(), 1)
	eq(hud.window.kind, "market", "连上以后回到市场")
	check(row_names().has("断开跟萨塞克斯的调货"), str(row_names()))
	check(not hud.window.rows[-1].ok, "小国王只能连一条")
	click_row("断开跟萨塞克斯的调货")
	check(click_row("断开跟萨塞克斯的调货"), "点两次断开")
	eq(tr.links.size(), 0)


func test_market_of_others() -> void:
	main.play_as("wessex")
	hud._open_land("hampshire")
	click_hud(Hud.MATCH_MATRI.get_center())
	eq(hud.window.get("kind", ""), "market", "聚落窗口里点「市场」")
	hud._open_market("munster")
	for r in hud.window.rows:
		check(not r.ok, "别国的市场只能看: " + r.name)
	main.handle_events([{"type": "road", "realm": "wessex", "text": "路修好了", "day": main.clock.day}, {"type": "link_lost", "a": "wessex", "b": "kent", "day": main.clock.day}])
	check(hud._notes.any(func(n: Array) -> bool: return n[0] == "路修好了"))
	check(hud._notes.any(func(n: Array) -> bool: return n[0].contains("连不上")))
	hud.show_person(world.ruler("munster").id)
	hud.close_window()


# ---- 常备兵、骑士、雇佣兵 (第 17 块) ----

func test_army_tabs() -> void:
	main.play_as("wessex")
	var tr := world.troops
	var m := hud.me()
	m.gold = 500.0
	hud._open_army_window()
	no_meta("军队")
	click_hud(hud._win_tab_rect(1, 4).get_center())
	eq(hud.window.tab, 1)
	no_meta("常备兵")
	var n := tr.of(m).size()
	eq(hud.window.rows.size(), n + 1, "一队一行, 加上招新的")
	click_hud(hud._win_row_rect(0).get_center())
	eq(hud.window.kind, "reg")
	no_meta("一队兵")
	var was := int(tr.of(m)[0].size)
	click_hud(hud._win_row_rect(0).get_center())
	eq(int(tr.of(m)[0].size), was + 1, "扩了一倍")
	eq(hud.window.kind, "army")
	eq(hud.window.tab, 1, "回到常备兵")
	click_hud(hud._win_row_rect(0).get_center())
	click_row("解散这一队")
	eq(tr.of(m).size(), n, "点一下还不算")
	click_row("解散这一队")
	eq(tr.of(m).size(), n - 1)
	click_row("招一队新的")
	eq(hud.window.kind, "recruit")
	no_meta("招兵")
	check(click_row("弓箭手, 20 金币"), str(row_names()))
	eq(tr.of(m).size(), n)
	eq(tr.of(m)[n - 1].type, "bow")


func test_knight_tab() -> void:
	main.play_as("wessex")
	var tr := world.troops
	var m := hud.me()
	hud._open_window("army", 2)
	no_meta("骑士")
	var first: Person = tr.knights_of(m)[0]
	eq(hud.window.rows[0].person, first)
	click_hud(hud._win_row_rect(0).get_center())
	check(not tr.knights_of(m).has(first), "点一下不让他上场")
	eq(hud.window.tab, 2)
	var i := -1
	for k in hud.window.rows.size():
		if hud.window.rows[k].person == first:
			i = k
	has_text(hud.window.rows[i].desc, "你不让他上场")
	hud._choose_row(i)
	check(tr.knights_of(m).has(first), "再点一下点名上场")


func test_band_tab() -> void:
	main.play_as("wessex")
	var tr := world.troops
	var m := hud.me()
	m.gold = 300.0
	hud._open_window("army", 3)
	no_meta("雇佣兵")
	eq(hud.window.rows.size(), Troops.BANDS.size())
	click_hud(hud._win_row_rect(3).get_center())
	eq(tr.hired(m).size(), 0, "点一下还不算")
	click_hud(hud._win_row_rect(3).get_center())
	eq(tr.hired(m), ["man"])
	eq(m.gold, 260.0)
	no_meta("雇了")
	main.handle_events([{"type": "band_ask", "band": "man", "day": main.clock.day}])
	eq(hud.popup.get("kind", ""), "ask")
	var until: int = tr.bands.man.until
	hud.popup.on_yes.call()
	eq(int(tr.bands.man.until), until + 3 * GameDate.YEAR_DAYS, "续了三年")
	hud.close_popup()
	main.handle_events([{"type": "band_left", "band": "man", "day": main.clock.day}])
	check(hud._notes.any(func(x: Array) -> bool: return x[0].contains("回家了")))


func test_battle_row() -> void:
	main.new_game({"wars": "off"}, 3)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	var wf := world.warfare
	var m := hud.me()
	var foe := world.ruler("mercia")
	world.troops.regs[m.id] = [{"type": "spear", "size": 1, "men": 100.0, "fled": 0.0}]
	world.troops.regs[foe.id] = [{"type": "heavy", "size": 1, "men": 100.0, "fled": 0.0}]
	wf.declare(m, {"cb": "punitive", "target": "", "targets": [], "claimant": "", "cost": 0.0, "label": "x", "defender": foe.id, "ok": true, "why": "", "truce": false}, world.today, [], true)
	for p in [m, foe]:
		wf.raise(p, world.today)
		wf.army_of(p.id).loc = "oxford"
		wf.army_of(p.id).gather = 0
	wf._check_battle(wf.army_of(m.id), world.today, [])
	hud._open_window("army", 0)
	var r: Dictionary = hud.window.rows[0]
	check(r.name.begins_with("这一仗"), r.name)
	has_text(r.desc, "你的长矛兵少打 45%")
	no_meta("打仗时的军队窗口")
	map.hovered_army = int(wf.army_of(m.id).id)
	hud.redraw()


# ---- 王朝 (第 16 块) ----

func test_dynasty_window() -> void:
	main.play_as("wessex")
	var dy := world.dynasties
	check(click_hud(Vector2(1898, Hud.RIGHT_MENU_Y[9])))
	eq(hud.window.get("kind", ""), "dynasty")
	check(row_names().has("塞尔迪克家族"), str(row_names()))
	no_meta("王朝")
	click_hud(hud._win_tab_rect(1, Hud.DYNASTY_TABS.size()).get_center())
	eq(hud.window.tab, 1)
	no_meta("传承")
	hud._pick_legacy("war", 0)
	has_text(hud._toast, "名望不够")
	dy.all.cerdicing.renown = 9000.0
	check(hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "legacy"), "有提醒")
	hud._open_dynasty_window(1)
	click_hud(hud.legacy_rect(0, 0).get_center())
	eq(dy.learned("cerdicing", "war"), 0, "点一下还不算")
	click_hud(hud.legacy_rect(0, 0).get_center())
	eq(dy.learned("cerdicing", "war"), 1)
	eq(hud.window.tab, 1)
	for i in 3:
		hud._pick_legacy("blood", i)
		hud._pick_legacy("blood", i)
	hud._pick_legacy("blood", 3)
	eq(hud.window.kind, "look")
	no_meta("家族相")
	click_row("聪明")
	check(click_row("聪明"), "点两次")
	eq(dy.all.cerdicing.look, "intellect_good_1")
	eq(hud.window.kind, "dynasty")
	click_hud(hud._win_tab_rect(2, Hud.DYNASTY_TABS.size()).get_center())
	no_meta("族人")
	check(hud.window.rows.size() >= 4)
	click_hud(hud._win_tab_rect(3, Hud.DYNASTY_TABS.size()).get_center())
	no_meta("恩怨")
	hud._choose_row(0)
	check(hud.window.house != "cerdicing", "点一家看那一家")
	click_hud(Hud.BOTTOM_ROW[0][0])
	eq(int(hud.window.tab), 2, "左下角的家族: 看族人")


func test_marriage_news_when_realm_is_gone() -> void:
	main.play_as("wessex")
	var h := world.ruler("mercia")
	main._on_marriage({"husband": h.id, "wife": h.spouse, "alliance": ["dublin_27", "wessex"], "history": "", "day": world.today})
	check(hud._notes.size() > 0 and not hud._notes[-1][0].contains("同盟"), "有一国已经没了: 不说结盟")


func test_kin_actions() -> void:
	main.play_as("wessex")
	hud.show_person("alfred")
	hud._open_actions()
	check(row_names().has("剥夺继承权") and row_names().has("当众谴责"), str(row_names()))
	no_meta("对族人")
	hud.show_person(world.ruler("mercia").id)
	hud._open_actions()
	check(not row_names().has("剥夺继承权"), "别家的人没有")


func test_name_new_house() -> void:
	main.play_as("gwynedd")
	hud.show_popup({"kind": "house_name", "house": "merfyn"})
	check(hud.name_edit != null)
	hud._pick_typed("测试家族")
	eq(world.house_name("merfyn"), "测试家族")
	check(hud.popup.is_empty())


# ---- 文化 (第 14 块) ----

func test_culture_window() -> void:
	main.play_as("mercia")
	var cu := world.cultures
	eq(cu.head_of("anglo_saxon"), hud.me(), "麦西亚的地最多, 是盎格鲁-撒克逊的文化首领")
	hud._open_culture_window()
	eq(hud.window.get("kind", ""), "culture")
	check(row_names().has("贤人会议") and row_names().has("精神: 重文书"), str(row_names()))
	no_meta("传统")
	click_hud(hud._win_tab_rect(1, Hud.CULTURE_TABS.size()).get_center())
	eq(hud.window.tab, 1)
	no_meta("发明")
	hud._choose_row(2)
	eq(hud.window.tab, 1, "挑了发明还在这一页")
	check(cu.all.anglo_saxon.focus != "")
	check(hud.window.rows.any(func(r: Dictionary) -> bool: return r.name.contains("专心学")))
	click_hud(hud._win_tab_rect(2, Hud.CULTURE_TABS.size()).get_center())
	no_meta("别的文化")
	hud._choose_row(0)
	check(hud.window.culture != "anglo_saxon", "点一族看那一族的文化")
	hud._open_culture_window(3)
	no_meta("学话")
	check(click_row("学诺斯话"))
	eq(hud.me().learning.get("lang", ""), "norse")
	hud.me().prestige = 1000.0
	hud._open_culture_window(0)
	check(click_row("加一条传统"))
	eq(hud.window.kind, "tradition")
	no_meta("加传统")
	click_row("老矿工")
	check(click_row("老矿工"), "点两次加上")
	eq(cu.all.anglo_saxon.adding.id, "miners")
	eq(int(hud.me().prestige), 500)
	eq(hud.window.kind, "culture")
	check(row_names().has("正在传开: 老矿工"))


func test_culture_not_head() -> void:
	main.play_as("wessex")
	hud._open_culture_window(1)
	var before: String = world.cultures.all.anglo_saxon.focus
	hud._choose_row(3)
	eq(world.cultures.all.anglo_saxon.focus, before, "不是首领, 点了没用")
	hud._open_window("tradition", 0, {"culture": "anglo_saxon"})
	check(hud.window.rows.all(func(r: Dictionary) -> bool: return not r.ok))
	check(not hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "invent"))
	main.play_as("mercia")
	world.cultures.all.anglo_saxon.focus = ""
	hud._update_alerts()
	check(hud.alerts_now().any(func(a: Dictionary) -> bool: return a.kind == "invent"), "首领没挑发明就提醒")
	main.handle_events([{"type": "culture_news", "culture": "anglo_saxon", "text": "学会了", "day": main.clock.day}, {"type": "map_changed", "day": main.clock.day},
			{"type": "tongue", "person": hud.player_id, "text": "会说了", "day": main.clock.day}])
	check(hud._notes.any(func(n: Array) -> bool: return n[0] == "学会了"))
	check(hud._notes.any(func(n: Array) -> bool: return n[0] == "会说了"))


func test_promote_target() -> void:
	main.play_as("great_army")
	var m := hud.me()
	if world.council.council_of(m).get("steward", {}).get("who", "") == "":
		var c := world.council.candidates(m, "steward")
		world.council.appoint(m, "steward", c[0], main.clock.day)
	hud._open_window("council_task", 0, {"seat": "steward"})
	check(row_names().has("推广文化"), str(row_names()))
	check(world.council.set_task(m, "steward", "promote").ok)
	hud._open_window("council_target", 0, {"seat": "steward"})
	check(hud.window.rows.size() > 0)
	has_text(hud.window.rows[0].desc, "盎格鲁-撒克逊人")
	no_meta("推广到哪")
	hud._choose_row(0)


func test_culture_map() -> void:
	click_hud(Hud.MODE_SMALL[4])
	eq(main.map.mode, MapView.Mode.CULTURE)
	main.map.show_all()
	hud.redraw()


func test_terrain_map() -> void:
	click_hud(Hud.MODE_SMALL[3])
	eq(map.mode, MapView.Mode.TERRAIN)
	check(map.overlay._groups().is_empty())
	hud.set_map_hover(world.by_id.badenoch.index)


func test_county_mood_shown() -> void:
	main._on_county_clicked(world.by_id.york.index)
	has_text(hud._mood_spot.tooltip_text, "信仰不同", "约克的民心写着为什么低")


func test_tribal_reform_row() -> void:
	main.play_as("alba")
	var k := hud.me()
	k.prestige = 200.0
	world.by_id[world.realms.alba.capital].control = 80
	hud._open_realm_window()
	var gov: int = hud.window.rows.find_custom(func(r: Dictionary) -> bool: return r.type == "government")
	check(gov >= 0)
	click_hud(hud._win_row_rect(gov).get_center())
	var clan: int = hud.window.rows.find_custom(func(r: Dictionary) -> bool: return r.get("to", "") == "clan")
	check(clan >= 0)
	var at := hud._win_row_rect(clan).get_center()
	click_hud(at)
	eq(world.government(k), "tribal")
	click_hud(at)
	eq(world.government(k), "clan")
	eq(k.prestige, 50.0)
	has_text(hud._government_line(k), "税官")


func test_north_atlantic_map() -> void:
	main.play_as("faroe")
	eq(hud.me(), world.ruler("faroe"))
	var seat: Vector2 = world.islands[0].county.seat
	map.focus(seat, 2.0)
	click_map(map.map_to_screen(seat))
	eq(hud.county, 0)
	var events := []
	world._settle_islands(GameDate.to_day(870, 1, 1), events)
	main.handle_events(events)
	map.set_mode(MapView.Mode.KINGDOM)
	click_map(map.map_to_screen(seat))
	eq(hud.county, world.by_id.iceland.index)
	eq(map.selected, hud.county)


func test_atlas_switch_and_policy() -> void:
	main.new_game({},7)
	world=main.world
	hud=main.hud
	map=main.map
	check(click_hud(Hud.MAP_SHEETS.get_center()))
	eq(map.sheet,1)
	var c: Dictionary=world.by_id.zarang
	click_map(map.map_to_screen(c.seat))
	eq(hud.county,c.index)
	main.play_as("saffarid")
	main.close_panel()
	check(click_hud(Hud.CAMPAIGN_BOOK.get_center()))
	check(tap("波斯风云"))
	check(click_hud(hud._win_tab_rect(1,4).get_center()))
	check(tap("自署官员"))
	check(world.east.s.next.has("saffarid"))
	var path:String=main.save_game("扎兰季")
	main.load_game(path)
	eq(main.map.sheet,1)
	eq(main.hud.me().id,"ruler_saffarid")
	for i in main.world.atlas.ids.size():
		main.hud._turn_sheet()
	eq(main.map.sheet,0)
	eq(main.hud.me().id,"ruler_saffarid")
	eq(main.map.pmap.index_at(main.world.by_id.faroe.seat),main.world.by_id.faroe.index)


func _ward_game(realm := "wessex") -> void:
	main.new_game({"wars":"off"},7)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as(realm)
	hud.me().gold = 200
	hud.me().prestige = 100


func test_wards_classroom_click_and_reopen() -> void:
	_ward_game("gwynedd")
	hud._open_court_window()
	check(click_hud(Hud.WARD_LINK.get_center()))
	eq(hud.window.kind,"wards")
	check(tap("梅里格"))
	check(tap("卷首"))
	eq(hud.popup.story.id,"ward_verse")
	var path: String = main.save_game("灯下读诗")
	main.load_game(path)
	hud = main.hud
	eq(hud.popup.story.id,"ward_verse")
	check(click_hud(hud.story_option_rect(1,3).get_center()))
	check(main.world.wards.pending.is_empty())
	check(main.world.people.meurig_ap_rhodri.taught.has("patient"))
	hud.show_person("meurig_ap_rhodri")
	hud._open_teacher()
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	eq(hud.window.kind,"wards")
	check(tap("传授性格"))
	eq(hud.window.view,"traits_meurig_ap_rhodri")
	no_meta("成长")


func test_wards_nurse_and_hostage() -> void:
	_ward_game()
	hud._open_window("wards")
	check(click_hud(hud._win_tab_rect(1,4).get_center()))
	check(tap("聘请奶妈"))
	eq(hud.window.kind,"court_pick")
	eq(hud.window.pos,"nurse")
	var q := world.household.stranger(hud.me(),"nurse",true,world.household.rng)
	check(world.household.appoint(hud.me(),"nurse",q,world.today).ok)
	hud._open_window("wards",1)
	check(tap("埃塞尔赫尔姆"))
	eq(hud.popup.story.id,"ward_word")
	check(click_hud(hud.story_option_rect(0,3).get_center()))
	check(hud.popup.is_empty())
	var other := world.ruler("gwynedd")
	var p := world.household.hostage_pick(other)
	world.household.take_hostage(hud.me(),other,world.today,[])
	check(click_hud(hud._win_tab_rect(2,4).get_center()))
	check(tap(p.name))
	check(tap("在宫廷求学"))
	check(tap("拜师"))
	eq(p.guardian,hud.me().id)
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	check(tap("远方"))
	check(click_hud(hud.story_option_rect(2,3).get_center()))
	eq(p.hostage_of,"")
	check(world.wards.pending.is_empty())
	no_meta("人质来信")


func test_wards_designate_and_inspect() -> void:
	_ward_game()
	hud._open_council_window()
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	eq(hud.window.kind,"wards")
	eq(hud.window.tab,3)
	check(tap("指定摄政"))
	check(tap("指定"))
	var k := hud.me()
	check(world.regency.designated.has(k.id))
	k.birth_day = world.today-12*365
	k.focus="learning"
	k.guardian="alfred"
	world.regency.check(k,[])
	hud.show_person(k.id)
	check(click_hud(Hud.MINOR_SCHOOL.get_center()))
	eq(hud.window.kind,"teacher")
	hud._open_window("wards",3)
	var x := world.regency.current(k)
	var before := int(x.power)
	check(tap("亲自查账"))
	eq(x.power,before-15)
	check(tap("印玺旁"))
	check(click_hud(hud.story_option_rect(0,3).get_center()))
	eq(x.power,before-5)
	no_meta("幼主")


func test_wards_persuasion() -> void:
	_ward_game()
	var k := hud.me()
	k.birth_day = world.today-15*365
	var r := world.regency
	r.check(k,[],"alfred")
	r.current(k).power = 90
	k.birth_day -= 365
	r.daily([])
	hud._open_window("wards",3)
	check(tap("争取议会"))
	var votes := r.backing(k)
	for i in votes.need:
		check(tap("争取"))
	check(r.current(k).is_empty())
	eq(hud.window.tab,3)
	check(row_named("指定摄政")>=0)


func test_wards_confirm_negotiation() -> void:
	_ward_game()
	var k := hud.me()
	k.birth_day = world.today-15*365
	var r := world.regency
	r.check(k,[],"alfred")
	r.current(k).power = 95
	k.birth_day -= 365
	r.daily([])
	hud._open_window("wards",3)
	check(tap("谈判交权"))
	check(not r.current(k).is_empty())
	check(tap("谈判交权"))
	eq(k.prestige,75.0)
	check(r.current(k).is_empty())


func _grand_game() -> void:
	main.new_game({"wars":"off"},7)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("wessex")
	hud.me().gold = 400
	hud.me().prestige = 300


func test_grand_route_buttons() -> void:
	_grand_game()
	hud._open_acts()
	check(click_row("巡游与比武"))
	eq(hud.window.kind,"grand")
	check(tap("巡游目的"))
	check(tap("选择路线"))
	for i in [1,2,3]:
		check(click_hud(hud._win_row_rect(i).get_center()))
	eq(hud.grand_panel.plans.progress.route.size(),3)
	check(not hud._window_faces.is_empty())
	hud.show_popup({"kind":"info", "title":"出行", "lines":["确认出行顺序"]})
	check(hud._window_faces.all(func(f: Control) -> bool: return not f.visible))
	hud.close_popup()
	check(not hud._window_faces.is_empty() and hud._window_faces.all(func(f: Control) -> bool: return f.visible))
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	check(tap("启程"))
	var a := world.activities.current(hud.me())
	eq(a.kind,"progress")
	eq(a.plan.mode,1)
	eq(a.plan.route.size(),3)
	no_meta("巡游")
	check(tap("行程与宾客"))
	eq(hud.window.kind,"acts")
	check(tap("查看盛会"))
	eq(hud.window.tab,0)


func test_grand_tournament_popup_load() -> void:
	_grand_game()
	hud._open_window("grand")
	check(click_hud(hud._win_tab_rect(1,4).get_center()))
	check(tap("选择项目"))
	check(tap("步战"))
	check(not hud.window.rows[row_named("马上长枪")].ok)
	check(tap("返回筹备"))
	check(tap("出场"))
	check(tap("派"))
	check(tap("举办大会"))
	var a := world.activities.current(hud.me())
	check(a.plan.entry != hud.me().id)
	eq(a.plan.games,["archery","foot"])
	var ev := []
	for i in 100:
		world.today += 1
		world.activities.daily(world.today,ev)
		if a.prompt != "":
			break
	main.clock.day = world.today
	main.handle_events(ev.filter(func(e: Dictionary) -> bool: return e.type == "grand_choice"))
	eq(hud.popup.story.id,"grand_tourney")
	var path: String = main.save_game("决赛前")
	main.load_game(path)
	hud = main.hud
	eq(hud.popup.story.id,"grand_tourney")
	check(click_hud(hud.story_option_rect(2,3).get_center()))
	eq(main.world.activities.current(hud.me()).cursor,1)
	check(hud.popup.is_empty())


func test_grand_honour_button() -> void:
	_grand_game()
	hud._open_window("grand")
	check(click_hud(hud._win_tab_rect(3,4).get_center()))
	check(tap("称号"))
	check(tap("授予称号"))
	check(not world.grand.honours.has(hud.me().id))
	check(tap("授予称号"))
	eq(world.grand.honours[hud.me().id].name,"守桥骑士")
	check(tap("指定接任"))
	check(world.grand.honours[hud.me().id].next != "")
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	eq(hud.window.view,"history")
	no_meta("骑士荣誉")


func test_grand_marriage_promise_button() -> void:
	_grand_game()
	hud.show_person("alfred")
	hud._open_match()
	check(click_hud(Hud.MATCH_GRAND.get_center()))
	check(hud.window.promise)
	var i: int = hud.window.rows.find_custom(func(r: Dictionary) -> bool: return r.new and r.acc.total>0 and r.person.adult(world.today))
	check(i >= 0)
	if i < 0:
		return
	hud.window.page = i / hud._win_rows()
	hud._make_window_spots()
	check(click_hud(hud._win_row_rect(i % hud._win_rows()).get_center()))
	check(world.grand.promises.has(hud.me().id))
	hud._open_acts()
	check(click_row("巡游与比武"))
	eq(hud.window.tab,2)
	no_meta("盛大婚礼")
	check(tap("发出请帖"))
	eq(world.activities.current(hud.me()).kind,"wedding")


func test_bonds_panel_and_letter() -> void:
	main.play_as("wessex")
	var a := hud.me()
	var b := world.ruler("mercia")
	a.gold = 60.0
	hud.show_person(b.id)
	check(click_hud(person_button("往事")))
	eq(hud.window.kind,"bonds")
	check(click_hud(hud._win_tab_rect(2,3).get_center()))
	eq(hud.window.rows.size(),1)
	check(hud.window.rows[0].ok)
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(hud.popup.kind,"story")
	eq(hud.popup.story.id,"bonds_bridge")
	eq(hud.popup.story.face,b.id)
	check(click_hud(hud.story_option_rect(1,3).get_center()))
	eq(a.gold,50.0)
	check(hud.popup.is_empty())
	check(click_hud(person_button("往事")))
	check(click_hud(hud._win_tab_rect(2,3).get_center()))
	check(not hud.window.rows[0].ok)
	hud.show_person(a.id)
	check(click_hud(person_button("往事")))
	has_text(hud.window.rows[0].name, "修复断桥")
	no_meta("往事")
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(hud.person_id,b.id)


func test_bonds_list_and_dead() -> void:
	main.play_as("wessex")
	var a := hud.me()
	var b := world.ruler("mercia")
	world.lifestyle.befriend(a,b,"漫步林间")
	world.bonds.deepen(a,b,"见证盟约")
	hud.show_person(a.id)
	check(click_hud(person_button("往事")))
	check(click_hud(hud._win_tab_rect(1,3).get_center()))
	has_text(hud.window.rows[0].name,"挚友")
	has_text(hud.window.rows[0].desc,"见证盟约")
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(hud.person_id,b.id)
	world.kill(b, world.today, [])
	hud.show_person(b.id)
	check(click_hud(person_button("往事")))
	has_text(hud.window.summary,"卒于")
	check(click_hud(hud._win_tab_rect(2,3).get_center()))
	has_text(hud.window.summary,"故人已逝")


func test_bonds_inherit_popup_and_load() -> void:
	main.play_as("wessex")
	var g := world.bonds
	var a := hud.me()
	var b := world.ruler("mercia")
	g.offend(a,b,"席间争执",world.today)
	g.deepen(a,b,"折断的箭")
	var ev := []
	world.kill(a,world.today,ev)
	main.handle_events(ev)
	eq(hud.popup.kind,"succession")
	hud.close_popup()
	eq(hud.popup.story.id,"bonds_inherit")
	eq(hud.popup.story.options.size(),3)
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_SPACE)
	eq(hud.popup.story.id,"bonds_inherit")
	has_text(hud.popup.story.text, "席间争执")
	has_text(hud.popup.story.text, "折断的箭")
	eq(g.letters.size(), 1)
	var file: String = main.save_game("未回的信")
	main.load_game(file)
	hud = main.hud
	eq(hud.popup.story.id,"bonds_inherit")
	eq(hud.player_id,"alfred")
	var n: int = main.world.warfare.wars.size()
	check(click_hud(hud.story_option_rect(1,3).get_center()))
	check(hud.me().rivals.has(b.id))
	eq(main.world.warfare.wars.size(),n)
	check(main.world.bonds.letters.is_empty() and hud.popup.is_empty())


func test_frontier_window() -> void:
	main.play_as("wessex")
	hud.me().gold = 140.0
	hud._open_decisions()
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	eq(hud.window.kind, "frontier")
	eq(hud.window.rows[1].name, "开设边市")
	check(click_hud(hud._win_row_rect(1).get_center()))
	eq(hud.me().gold, 115.0)
	eq(world.frontier.points.trade, 24)
	check(not hud.window.rows[0].ok)
	check(click_hud(hud._win_tab_rect(2, 3).get_center()))
	has_text(hud.window.rows[0].name, "开设边市")
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	eq(hud.window.kind, "decisions")
	check(click_hud(Hud.MATCH_MATRI.get_center()))
	check(click_hud(hud._win_tab_rect(1, 3).get_center()))
	eq(hud.window.rows.size(), 6)
	var person: Person = hud.window.rows[0].person
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(hud.person_id, person.id)


func test_timeline_unlimited() -> void:
	main.new_game({"end_date":"none"}, 7)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	world.today = World.Chronicle.END - 1
	main.clock.day = world.today
	main.clock.set_speed(5)
	main.clock.paused = false
	main._process(1.0)
	eq(main.clock.day, World.Chronicle.END)
	eq(hud.popup.get("title", ""), "家族纪事")
	check(click_hud(Hud.ASK_BUTTONS[0].get_center()))
	check(not main.clock.paused)
	main._process(0.05)
	check(world.today > World.Chronicle.END and not world.finished())
	check(hud.popup.get("title", "") != "家族纪事")


func test_timeline_switch() -> void:
	hud.open_rules()
	check(click_hud(hud._rule_option(5, 1).get_center()))
	hud = main.hud
	eq(main.world.rules.timeline, "free")
	eq(main.world.rules.wars, "opening")
	check(click_hud(hud._rule_option(4, 1).get_center()))
	for pos in [[3, 1], [6, 1], [5, 0]]:
		hud = main.hud
		check(click_hud(hud._rule_option(pos[0], pos[1]).get_center()))
	hud = main.hud
	eq(main.world.rules.timeline, "historical")
	eq(main.world.rules.history, "off")
	eq(main.world.rules.wars, "on")
	eq(main.world.rules.end_date, "none")


func test_timeline_ending() -> void:
	main.play_as("wessex")
	world.today = World.Chronicle.END - 1
	main.clock.day = world.today
	main.clock.set_speed(5)
	main.clock.paused = false
	main._process(1.0)
	eq(main.clock.day, World.Chronicle.END)
	eq(hud.popup.get("title",""), "中世纪的落幕")
	check(main.clock.paused)
	hud._answer(true)
	eq(hud.popup.get("view", ""), "book")
	hud.close_popup()
	hud._toggle_pause()
	check(main.clock.paused)
	eq(hud.popup.get("title",""), "中世纪的落幕")


func test_timeline_landing() -> void:
	main.new_game({"wars":"on"}, 7)
	world = main.world
	hud = main.hud
	main.play_as(world.by_id.lewes.holder)
	world.player = hud.player_id
	var when := GameDate.to_day(1066, 9, 28)
	world.today = when
	main.clock.day = when
	var events := []
	world.chronicle.on_day(world, when, events)
	main.handle_events(events)
	eq(hud.popup.get("kind",""), "story")
	check(hud._popup_queue.is_empty())
	check(click_hud(hud.story_option_rect(1,2).get_center()))
	has_text(world.chronicle.entries[-1].choice, "疏散")
	hud._menu()
	hud._book_page(0)
	check(click_hud(hud._book_rect(0).get_center()))
	eq(hud.person_id, "hc_william")


func test_plan_buttons_and_map() -> void:
	main.play_as("wessex")
	hud.me().gold = 100.0
	hud._plan_act("inspect")
	eq(hud.window.kind, "act_plan")
	check(hud.window.travel)
	check(hud._plan_rect().position.x > 960)
	eq(map.plan_county, hud._act_at())
	check(map.zoom() > MapView.DETAIL_ZOOM)
	var seen := []
	var guard := -1
	for i in hud.window.rows.size():
		var box := hud._win_row_rect(i)
		check(hud._plan_rect().encloses(box))
		for other in seen:
			check(not box.intersects(other))
		seen.append(box)
		if hud.window.rows[i].get("kit","") == "guards":
			guard = i
	check(guard >= 0)
	var cost: int = hud.window.rows[-1].total
	check(click_hud(hud._win_row_rect(guard).get_center()))
	eq(hud.act_draft.kit, ["guards"])
	check(hud.window.rows[-1].total > cost)
	var start := hud._win_row_rect(hud.window.rows.size() - 1).get_center()
	check(click_hud(start))
	eq(hud.me().gold, 100.0)
	check(click_hud(start))
	check(hud.me().gold < 100.0)
	eq(map.plan_county, "")


func test_settlement_art() -> void:
	for key in ["stead", "hall", "port", "abbey", "burh", "keep", "town", "borough", "mill", "minster", "wood", "marsh", "farm", "croft"]:
		var img := MapView.Art.paint(key)
		eq(img.get_size(), MapView.Art.SIZE)
		check(img.get_used_rect().size.x >= 40)
		for x in img.get_width():
			for y in img.get_height():
				var c := img.get_pixel(x,y)
				if c.a > 0.0 and c.s > 0.51:
					check(false, key + " 配色过艳")
					return
	var v := {"rite":"roman", "folk":"anglo_saxon", "terrain":"plains", "places":[{"kind":"seat", "districts":[]}]}
	eq(MapView.Art.style(v, world.today, world.cultures), "stead")
	v.places[0].districts.append({"id":"walls"})
	eq(MapView.Art.style(v, world.today, world.cultures), "burh")
	eq(MapView.Art.style(v, 1200 * 365, world.cultures), "burh", "不会建石堡时仍是木寨")
	world.cultures.all.anglo_saxon.known.append("castle")
	eq(MapView.Art.style(v, 1200 * 365, world.cultures), "keep")
	v.places[0].districts.append({"id":"port"})
	eq(MapView.Art.style(v, world.today, world.cultures), "port")
	v.places[0].districts = [{"id":"village", "lv":2}]
	world.cultures.all.anglo_saxon.known.append_array(["windmill", "charter", "cathedral"])
	eq(MapView.Art.style(v, 1200 * 365, world.cultures), "mill")
	v.places[0].districts.append_array([{"id":"housing"}, {"id":"market"}])
	eq(MapView.Art.style(v, 1200 * 365, world.cultures), "borough")
	v.places[0].districts = [{"id":"church"}]
	eq(MapView.Art.style(v, 1200 * 365, world.cultures), "minster")


func test_raid_army_window() -> void:
	main.new_game({"wars": "off"}, 7)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("dublin")
	world.player = hud.player_id
	var wf := world.warfare
	world.ruler("dyfed").prisoner_of = world.ruler("wessex").id
	hud._open_army_window()
	check(click_row("召集劫掠队"))
	var a := wf.army_of(hud.player_id)
	eq(map.selected_army, a.id)
	check(a.has("raid"))
	no_meta("召集劫掠队")
	var c: Dictionary = world.by_id.dyfed
	has_text(" ".join(wf.raids.preview(a, c)), "船费")
	has_text(" ".join(wf.raids.preview(a, c)), "粮草")
	map.focus(c.seat, 1.0)
	click_map(map.map_to_screen(c.seat), MOUSE_BUTTON_RIGHT)
	eq(a.raid.goal, "dyfed")
	var events := []
	for i in 45:
		world.today += 1
		wf.daily(world.today, events)
	main.handle_events(events)
	hud._open_army_window()
	check(a.raid.loot > 0)
	has_text(" ".join(wf.raids.preview(a, world.by_id.dublin)), "预计抵达剩")
	check(click_row("带队回国"))
	eq(a.raid.goal, "dublin")
	check(not a.path.is_empty())


func test_raid_guard_window() -> void:
	main.new_game({"wars": "off"}, 7)
	world = main.world
	hud = main.hud
	map = main.map
	main.play_as("dyfed")
	world.player = hud.player_id
	var wf := world.warfare
	var foe := world.ruler("dublin")
	check(wf.raids.muster(foe, world.today).ok)
	var a := wf.army_of(foe.id)
	check(wf.order_move(a, "dyfed").ok)
	var events := []
	main.clock.paused = false
	for i in 25:
		world.today += 1
		wf.daily(world.today, events)
		if a.raid.need > 0:
			break
	main.handle_events(events)
	check(main.clock.paused)
	hud._open_army_window()
	no_meta("拦截劫掠队")
	check(click_row("拦截劫掠队"))
	check(not wf.army_of(hud.player_id).is_empty())
	check(wf.wars.is_empty())
	var guard := wf.army_of(hud.player_id)
	guard.gather = 0
	guard.path = []
	var order := wf.split(guard)
	check(order.ok)
	if order.ok:
		map.selected_army = order.id
		hud._open_army_window()
		check(click_row("拦截劫掠队"))
		eq(map.selected_army, order.id, "拦截时沿用选中的分队")
		check(guard.path.is_empty(), "主力留守")


func test_hall_rulings_and_tabs() -> void:
	main.new_game({"wars":"off"}, 7)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var k := hud.me()
	k.prestige = 400
	k.gold = 200
	var cap := world.cultures.capital_of(k)
	cap.raid_until = world.today + 500
	hud._open_court_window()
	check(click_hud(hud._win_row_rect(0).get_center()))
	eq(k.prestige, 400, "朝会需确认")
	click_hud(hud._win_row_rect(0).get_center())
	eq(k.prestige, 365)
	has_text(hud.window.case_name, "劫后重建")
	eq(hud.window.guests.size(), 2)
	no_meta("陈情")
	var id: String = hud.window.guests[1].id
	click_hud(Hud.HALL_FACES[1].get_center())
	eq(hud.person_id, id)
	hud.close_person()
	hud._alert_click("petition")
	check(click_hud(hud._win_row_rect(1).get_center()))
	check(cap.relief_until > world.today)
	check(world.hall.audience(k).is_empty())
	check(not hud.window.rows[0].ok)
	click_hud(hud._win_tab_rect(1, Hud.COURT_TABS.size()).get_center())
	check(hud._window_frame().size.y < Hud.WINDOW.size.y)
	hud._choose_row(1)
	hud._choose_row(1)
	eq(world.hall.bill(k), 0.15)
	no_meta("宫廷排场")
	click_hud(hud._win_tab_rect(2, Hud.COURT_TABS.size()).get_center())
	eq(hud.window.tab, 2)
	hud._choose_row(0)
	hud._choose_row(0)
	no_meta("工匠")
	var maker: String = hud.window.maker
	hud._choose_row(2)
	hud._choose_row(2)
	eq(world.hall.orders[k.id].maker, maker)
	world.today += 365
	main.clock.day = world.today
	world.hall.monthly(world.today, [])
	hud.refresh_hall()
	eq(hud.window.rows.size(), 2)
	hud._choose_row(1)
	no_meta("陈列")
	hud._choose_row(0)
	eq(world.hall.collection(k)[0].place, "display")
	hud._choose_row(1)
	hud._choose_row(2)
	var to: Person = hud.window.rows[0].person
	hud._choose_row(0)
	hud._choose_row(0)
	check(world.hall.collection(k).is_empty())
	eq(world.hall.collection(to).size(), 1)


func test_new_cultural_paths() -> void:
	main.play_as("wessex")
	var p := hud.me()
	var cu := world.cultures
	p.prestige = 1200
	var cap := cu.capital_of(p)
	var c: Dictionary = world.lands_of(p).filter(func(x: Dictionary) -> bool: return x.id != cap.id)[0]
	cu.turn(c, "welsh")
	cu.accept[Cultures.key(p.culture, "welsh")] = 60
	hud._open_culture_window()
	check(click_hud(hud._win_tab_rect(4, Hud.CULTURE_TABS.size()).get_center()))
	eq(hud.window.tab, 4)
	hud._choose_row(0)
	no_meta("分化选精神")
	hud._choose_row(0)
	no_meta("分化选传统")
	hud._open_culture_window(4)
	hud._choose_row(1)
	no_meta("混合预览")
	eq(hud.window.rows.size(), 5)
	var id: String = hud.window.mix
	hud._choose_row(0)
	hud._choose_row(0)
	eq(p.culture, id)
	eq(hud.window.culture, id)
	main._on_mode(MapView.Mode.CULTURE)
	eq(main.map.mode, MapView.Mode.CULTURE)
	hud._open_culture_window(1)
	no_meta("新文化的发明")


func _lose_last() -> Person:
	_ward_game("east_anglia")
	var p:=hud.me()
	var ev:=[]
	for c in world.counties_of(p.realm):
		world.transfer_county(c,"mercia",world.ruler("mercia"),world.today,ev)
	main.handle_events(ev)
	eq(hud.popup.get("kind",""),"ask")
	return p


func test_road_family() -> void:
	var p:=_lose_last()
	var esc:=InputEventKey.new()
	esc.pressed=true
	esc.keycode=KEY_ESCAPE
	main._unhandled_key_input(esc)
	eq(hud.popup.get("kind",""),"ask")
	hud._answer(true)
	eq(hud.me(),p)
	check(not world.service.camp(p).is_empty())
	eq(hud.window.get("book",""),"service")
	hud.close_window()
	hud.open_section(0)
	eq(hud.window.get("book",""),"service")
	for i in Hud.MENU.size():
		hud.open_section(i)
		hud.close_window()
	var kid:=world._new_child(p,p.living_spouse(),world.today)
	var ev:=[]
	world.kill(p,world.today,ev)
	main.handle_events(ev)
	check(hud.me()!=p)
	check(hud.me().house==kid.house)
	check(not world.service.camp(hud.me()).is_empty())


func test_road_finish() -> void:
	_lose_last()
	hud._answer(false)
	check(hud.popup.get("over",false))
	hud.close_popup()
	eq(hud.player_id,"")


func test_road_open() -> void:
	main._on_county_clicked(world.by_id.hampshire.index)
	hud._start_camp()
	check(not world.service.camp(hud.me()).is_empty())
	hud.campaign_panel.open("tour",1)
	check(not hud.window.rows.is_empty())
	var ev:=[]
	world.kill(hud.me(),world.today,ev)
	main.handle_events(ev)
	check(hud.popup.get("over",false))


func test_synod_start_and_succession() -> void:
	check(click_hud(Hud.ABBEY_BUTTON.get_center()))
	eq(world.synod.seat(hud.me()),"canterbury")
	eq(hud.window.book,"synod")
	hud.close_window()
	hud.open_section(0)
	eq(hud.window.book,"synod")
	var ev:=[]
	var p:=hud.me()
	world.kill(p,world.today,ev)
	main.handle_events(ev)
	eq(world.synod.seat(hud.me()),"canterbury")
	check(hud.me().id!=p.id)
	hud.close_popup()
	for i in Hud.MENU.size():
		hud.open_section(i)
		hud.close_window()
	var path:String=main.save_game("教座")
	main.load_game(path)
	eq(main.world.synod.seat(main.hud.me()),"canterbury")


func test_merchant_open_and_deliver() -> void:
	main._on_county_clicked(world.by_id.london.index)
	check(click_hud(Hud.SHOP_BUTTON.get_center()))
	eq(hud.window.book,"merchant")
	hud.close_window()
	hud.open_section(0)
	eq(hud.window.book,"merchant")
	check(tap("挑选"))
	hud._choose_row(0)
	check(tap("发运"))
	check(tap("发运"))
	var p:=hud.me()
	eq(world.merchants.shop(p).active,1)
	var ev:=[]
	world.kill(p,world.today,ev)
	main.handle_events(ev)
	check(hud.me().id!=p.id)
	eq(hud.me().house,p.house)
	eq(world.merchants.shop(hud.me()).active,1)
	hud.close_popup()
	var path:String=main.save_game("商船")
	main.load_game(path)
	eq(main.world.merchants.shop(main.hud.me()).active,1)


func test_place_finder() -> void:
	var day:=world.today
	check(click_hud(Hud.FIND_PLACE.get_center()))
	var finder:=hud.finder
	check(finder.visible)
	eq(finder.result.size(),740)
	finder._filter("平安京")
	eq(finder.result[0].id,"heian")
	finder.choose(0)
	check(not finder.visible)
	eq(map.sheet,3)
	eq(map.selected,world.by_id.heian.index)
	eq(hud.county,map.selected)
	main.close_panel()
	main.play_as("heian_court")
	var start_id:=world.player
	var shortcut:=InputEventKey.new()
	shortcut.keycode=KEY_F
	shortcut.ctrl_pressed=true
	shortcut.pressed=true
	main._unhandled_key_input(shortcut)
	check(finder.visible)
	finder.region=1
	finder._filter("长安")
	check(finder.result.is_empty())
	finder._filter("")
	eq(finder.result.size(),121)
	finder.move(9)
	eq(finder.current,9)
	finder._filter("巴格达")
	finder.choose(0)
	eq(map.sheet,1)
	eq(map.selected,world.by_id.baghdad.index)
	eq(world.player,start_id)
	eq(world.today,day)
	hud.find_place()
	finder._filter("埃塞尔雷德")
	check(not finder.result.is_empty())
	var cancel:=InputEventKey.new()
	cancel.keycode=KEY_ESCAPE
	cancel.pressed=true
	finder._input(cancel)
	check(not finder.visible)
	eq(map.selected,world.by_id.baghdad.index)




func test_regional_book() -> void:
	_ward_game("tang")
	map.switch_sheet(3)
	main.close_panel()
	check(click_hud(Hud.CAMPAIGN_BOOK.get_center()))
	check(tap("地方志"))
	eq(hud.window.book,"lore")
	eq(hud.window.labels.size(),7)
	for n in 4:
		map.switch_sheet(n)
		for i in 7:
			hud.campaign_panel.open("lore",i)
			check(hud.window.rows.size()>0)
			has_text(hud.window.head,world.atlas.sheets[n].label)
			for row in hud.window.rows:
				check(row.desc != "" and row.name != "")
	var before:=world.people.size()
	hud._choose_row(0)
	eq(hud.window.detail,"all")
	has_text(hud.window.rows[1].name,"1453")
	hud._choose_row(1)
	has_text(hud.window.summary,"癸酉靖难")
	eq(world.people.size(),before)
	eq(world.today,world.start_day)
	check(click_hud(hud._win_tab_rect(0,7).get_center()))
	hud._choose_row(0)
	eq(hud.window.detail,"han")
	eq(hud.window.tab,1)
	has_text(hud.window.rows[1].name,"990")
	world.today=GameDate.to_day(990,1,1)
	hud.refresh_campaign()
	hud._choose_row(1)
	eq(world.cultures.all.han.focus,"local_han_1")
	world.troops.regs[hud.me().id]=[]
	hud.campaign_panel.open("lore",3)
	hud._choose_row(0)
	eq(world.troops.of(hud.me()).size(),0)
	hud._choose_row(0)
	eq(world.troops.of(hud.me())[0].type,"local_han_0")
	hud.campaign_panel.open("lore",5)
	var who:String=hud.window.rows[0].person.id
	hud._choose_row(0)
	eq(hud.person_id,who)


func test_chronicle_pending_on_load() -> void:
	main.new_game({"wars":"on"}, 68)
	main.play_as("wessex")
	world = main.world
	hud = main.hud
	var day: int = World.Chronicle.by_id.norman.at
	world.today = day
	main.clock.day = day
	hud.me().gold = 35
	var events := []
	world.chronicle.on_day(world, day, events)
	main.handle_events(events)
	eq(hud.popup.story.id, "chronicle_norman")
	var file: String = main.save_game("等候海岸决定")
	main.load_game(file)
	hud = main.hud
	eq(main.clock.day, day)
	eq(hud.popup.story.id, "chronicle_norman")
	eq(hud.me().gold, 35.0)
	check(click_hud(hud.story_option_rect(0, 2).get_center()))
	eq(hud.me().gold, 25.0)
	var after: String = main.save_game("已增援")
	main.load_game(after)
	check(main.hud.popup.is_empty())
	eq(main.hud.me().gold,25.0)
	main.load_game(file)
	main.world.by_id.lewes.occupier = main.world.ruler("mercia").id
	main.hud._pick_story(0)
	check(main.hud.popup.is_empty())
	check(not main.world.chronicle.entries[-1].has("pending"))
	eq(main.hud.me().gold, 35.0)


func _funeral_inherit(minor := false) -> Array:
	main.new_game({"wars":"off"}, 7)
	world = main.world
	hud = main.hud
	main.play_as("wessex")
	var a := hud.me()
	var b := world.ruler("mercia")
	if minor:
		world.people.alfred.birth_day = world.today - 12 * GameDate.YEAR_DAYS
		world.people.alfred.guardian = ""
	check(world.bonds.make_friends(a,b,"冰河解冻时一同修桥"))
	check(world.bonds.deepen(a,b,"饥年互借种粮"))
	var ev := []
	world.kill(a,world.today,ev)
	main.handle_events(ev)
	eq(hud.popup.kind,"succession")
	hud.close_popup()
	eq(hud.player_id,"alfred")
	var child: Person = world.people.aethelhelm
	child.birth_day = world.today - 9 * GameDate.YEAR_DAYS
	child.guardian = child.mother
	for p: Person in world.living.values():
		if p.guardian == b.id:
			p.guardian = ""
	hud.me().gold = 30
	hud._open_window("campaign",1,{"book":"memory"})
	return [a,b,child]


func test_funeral_public_save_and_invite_a_student() -> void:
	var family := _funeral_inherit()
	var dead: Person = family[0]
	var friend: Person = family[1]
	var child: Person = family[2]
	friend.remember("alfred","旧谊",90,world.today+365)
	var label := "为"+dead.name+"举行葬礼"
	check(tap(label))
	eq(hud.me().gold,30.0)
	check(tap(label))
	eq(hud.me().gold,15.0)
	eq(hud.popup.story.id,"funeral_friend")
	has_text(hud.popup.story.text,"饥年互借种粮")
	var file: String = main.save_game("故交尚未答复")
	main.load_game(file)
	hud = main.hud
	world = main.world
	eq(hud.popup.story.id,"funeral_friend")
	eq(hud.popup.story.options.size(),3)
	check(click_hud(hud.story_option_rect(1,3).get_center()))
	eq(hud.window.detail,dead.id)
	var ask := "为"+child.name+"递拜帖"
	check(row_named(ask) >= 0 and row_named(ask) < hud._win_rows())
	check(tap(ask))
	eq(world.people[child.id].guardian,child.mother)
	check(tap(ask))
	eq(world.people[child.id].guardian,friend.id)
	eq(world.memory.s.friends[dead.id].stage,"taught")
	check(tap("回到葬礼"))
	check(row_named(label)<0)
	eq(hud.me().gold,15.0)


func test_funeral_keep_and_return_from_school() -> void:
	var family := _funeral_inherit(true)
	var dead: Person = family[0]
	var friend: Person = family[1]
	friend.remember("alfred","旧谊",90,world.today+365)
	check(tap("送别"+dead.name))
	check(tap("送别"+dead.name))
	eq(hud.popup.story.id,"funeral_friend")
	eq(hud.popup.story.options[1].label,"请这位长辈教导我")
	check(click_hud(hud.story_option_rect(0,3).get_center()))
	eq(world.memory.s.friends[dead.id].stage,"keep")
	hud._open_window("wards",0,{"view":"alfred"})
	check(tap("向"+friend.name+"递拜帖"))
	eq(hud.window.detail,dead.id)
	check(row_named("亲自拜师") >= 0 and row_named("亲自拜师") < hud._win_rows())
	check(tap("亲自拜师"))
	eq(hud.me().guardian,"")
	check(tap("亲自拜师"))
	eq(world.wards.teacher(hud.me()),friend)
	check(hud._teacher_rows(hud.me()).any(func(row: Dictionary) -> bool: return row.person == friend))
	eq(hud.me().gold,30.0)


func test_funeral_refusal_keeps_previous_teacher() -> void:
	var family := _funeral_inherit()
	var dead: Person = family[0]
	var friend: Person = family[1]
	var child: Person = family[2]
	friend.remember("alfred","旧嫌",-100,world.today+365)
	check(tap("送别"+dead.name))
	check(tap("送别"+dead.name))
	check(click_hud(hud.story_option_rect(1,3).get_center()))
	var ask := "为"+child.name+"递拜帖"
	check(tap(ask))
	check(tap(ask))
	eq(world.memory.s.friends[dead.id].stage,"refused")
	eq(child.guardian,child.mother)
	check(not hud.me().rivals.has(friend.id))
	check(row_named(ask)<0)


func _exchange_begin(rid: String) -> void:
	main.new_game({"wars":"off"},7)
	hud = main.hud
	world = main.world
	main.play_as(rid)
	hud.me().gold = 100.0
	hud._open_culture_window()
	check(click_hud(hud._win_tab_rect(5,Hud.CULTURE_TABS.size()).get_center()))
	eq(hud.window.tab,5)


func test_exchange_steppe_choose_craft_and_cancel() -> void:
	_exchange_begin("oguz")
	var h := hud.me()
	check(tap("向葛逻禄人请教"))
	check(tap("铸币"))
	check(tap(h.name))
	check(tap("延请工匠"))
	check(tap("付 30 金币"))
	eq(h.gold,100.0)
	check(tap("付 30 金币"))
	eq(h.gold,70.0)
	var e := world.cultures.exchange
	eq(e.job(h).mode,"craft")
	world.cultures.monthly(world.today,[])
	hud._open_culture_window(5)
	has_text(hud.window.summary,"1 / 18")
	check(tap("换人或改道"))
	check(tap("向葛逻禄人请教"))
	check(tap("交给"+h.name))
	check(tap("交给"+h.name))
	eq(h.gold,70.0)
	check(tap("撤回委托"))
	check(tap("撤回委托"))
	check(e.job(h).is_empty())
	check(tap("委托记录"))
	has_text(hud.window.rows[1].name,"铸币")
	check(tap("返回学艺"))


func test_exchange_study_then_translate_and_reload() -> void:
	_exchange_begin("wessex")
	var p := hud.me()
	check(tap("向阿拉伯人请教"))
	check(tap("看星行船"))
	check(tap("亲自学阿拉伯语"))
	eq(p.learning.lang,"arabic")
	p.learning.done = 99
	world.cultures.monthly(world.today,[])
	hud._open_culture_window(5)
	check(tap("向阿拉伯人请教"))
	check(tap("看星行船"))
	check(tap(p.name))
	check(tap("译书"))
	check(tap("付 18 金币"))
	check(tap("付 18 金币"))
	var f: String = main.save_game("译稿未完")
	main.load_game(f)
	hud = main.hud
	world = main.world
	hud._open_culture_window(5)
	has_text(hud.window.summary,"看星行船")
	eq(hud.me().gold,82.0)
	world.by_id.samarra.occupier = world.ruler("mercia").id
	world.cultures.monthly(world.today,[])
	hud._open_culture_window(5)
	has_text(hud.window.rows[0].name,"暂停")
	world.by_id.samarra.occupier = ""
	world.cultures.monthly(world.today,[])
	eq(world.cultures.exchange.job(hud.me()).months,1)
	hud._open_culture_window(1)
	check(hud.window.rows.any(func(row: Dictionary) -> bool: return "学艺中" in row.name))


func test_exchange_religious_support_and_mandate() -> void:
	_exchange_begin("oguz")
	var p := hud.me()
	p.piety = 100.0
	var q := world.council.member(p,"chaplain")
	q.remember(p.id,"帮忙抄书",100,world.today+365)
	check(tap("向葛逻禄人请教"))
	check(tap("铸币"))
	check(tap(p.name))
	check(tap("译书"))
	check(tap("请"+world.council.seat_name(p,"chaplain")))
	check(tap("请"+world.council.seat_name(p,"chaplain")))
	eq(p.piety,40.0)
	eq(p.gold,100.0)
	hud._open_window("campaign",0,{"book":"orient","detail":""})
	has_text(hud.window.rows[1].desc,"%d 地" % ceili(world.orient.central_count/2.0))
	has_text(hud.window.rows[2].desc,"%d 地" % (world.orient.central_count/2+1))


func test_exchange_train_a_courtier_when_ruler_lacks_language() -> void:
	_exchange_begin("wessex")
	var p := hud.me()
	var q := world.council.make_local(p,"chancellor",world.rng)
	world.council._bring_in(p,q)
	check(tap("向阿拉伯人请教"))
	check(tap("看星行船"))
	check(tap("培养译者"))
	var title := "让"+q.name+"学阿拉伯语"
	check(tap(title))
	check(q.learning.is_empty())
	check(tap(title))
	eq(q.learning.lang,"arabic")
	q.learning.done = 99
	world.cultures.monthly(world.today,[])
	check(tap("向阿拉伯人请教"))
	check(tap("看星行船"))
	check(tap(q.name))
	check(tap("译书"))
	check(tap("付 18 金币"))
	check(tap("付 18 金币"))
	world.cultures.monthly(world.today,[])
	hud.refresh_exchange()
	has_text(hud.window.summary,"1 / 12")
	eq(world.cultures.exchange.job(p).who,q.id)


## 分家用真实窗口点击，选人后仍保留原本的继承结果。
func _relative41(owner: Person, label: String) -> Person:
	var q := world.make_noble(owner.culture,true,18,world.today,owner.own_rite())
	q.father = owner.id
	q.house = owner.house
	q.name = label
	q.homeland = owner.homeland
	world._register(q)
	return q


func test_family41_views_and_preference() -> void:
	main.play_as("wessex")
	var p := hud.me()
	var q := _relative41(p,"女儿")
	hud._open_dynasty_window()
	check(click_hud(hud._win_tab_rect(4,Hud.DYNASTY_TABS.size()).get_center()))
	eq(hud.window.tab,4)
	eq(hud.window.rows[0].person,world.heir(p.realm,world.today))
	no_meta("分家")
	check(click_hud(Hud.PartitionPanel.view_rect(1).get_center()))
	eq(hud.window.view,1)
	no_meta("地方制度")
	check(click_hud(Hud.PartitionPanel.view_rect(2).get_center()))
	check(click_row("偏爱    女儿"))
	eq(HeirPaths.favourite(world,p),q.id)
	no_meta("偏爱")
	check(click_row("取消偏爱    女儿"))
	eq(HeirPaths.favourite(world,p),"")


func test_family41_choose_a_kin() -> void:
	main.play_as("wessex")
	var p := hud.me()
	var q := _relative41(p,"离家的女儿")
	var next := world.heir(p.realm,world.today)
	HeirPaths.prefer(world,p,q.id)
	var events := []
	world.kill(p,world.today,events)
	main.handle_events(events)
	eq(hud.popup.kind,"succession")
	check(click_hud(Hud.ASK_BUTTONS[1].get_center()))
	eq(hud.popup.kind,"lineage")
	eq(hud.popup.list[0].id,q.id)
	check(click_hud(Hud.LineagePanel.rect(0,hud.popup.list.size()).get_center()))
	eq(hud.me(),next)
	check(click_hud(Hud.LineagePanel.rect(0,hud.popup.list.size()).get_center()))
	eq(hud.me(),q)
	eq(world.player,q.id)
	eq(world.ruler("wessex"),next)
	check(not world.service.camp(q).is_empty())
	eq(hud.window.get("book"),"service")
	check(hud.popup.is_empty())


func test_family41_stay_with_heir() -> void:
	main.play_as("wessex")
	# 其他地区开局已有正式过继，选留继承人只应清掉本次选择。
	var prior:=world.lineage.duplicate(true)
	var p := hud.me()
	for i in 8:
		_relative41(p,"族人"+str(i))
	var events := []
	world.kill(p,world.today,events)
	main.handle_events(events)
	check(click_hud(Hud.ASK_BUTTONS[1].get_center()))
	check(click_hud(Hud.LineagePanel.NEXT.get_center()))
	eq(hud.popup.page,1)
	check(click_hud(Hud.LineagePanel.PREVIOUS.get_center()))
	eq(hud.popup.page,0)
	check(click_hud(Hud.LineagePanel.keep_rect(hud.popup.list.size()).get_center()))
	eq(hud.me(),world.ruler("wessex"))
	eq(world.lineage,prior)
	check(not world.lineage.has("choice"))
	check(hud.popup.is_empty())


func test_family41_rules_can_be_chosen_independently() -> void:
	hud.open_rules()
	for i in [7,8]:
		check(hud._rule_option(i,0).end.y < hud._menu_back().position.y)
		check(click_hud(hud._rule_option(i,1).get_center()))
		hud = main.hud
		eq(main.world.rules.local_laws,"off")
		eq(main.world.rules.supplies,"on" if i == 7 else "off")
	check(click_hud(hud._rule_option(7,0).get_center()))
	eq(main.world.rules.local_laws,"on")
	eq(main.world.rules.supplies,"off")
