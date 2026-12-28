extends TestCase
## 电脑乱玩: 随便乱点、乱按、乱滚、让时间走, 每一步检查状态没坏 (脚本出错也会被算成不对)。

const STEPS := 3000

var main: Node
var rng := RandomNumberGenerator.new()


func before_each() -> void:
	SaveGame.dir = OS.get_temp_dir().path_join("bloodline_test_saves_%d" % OS.get_process_id())  # 不碰真的存档
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	rng.seed = 20261010


func after_each() -> void:
	main.free()
	for file in DirAccess.get_files_at(SaveGame.dir) if DirAccess.dir_exists_absolute(SaveGame.dir) else []:
		DirAccess.remove_absolute(SaveGame.dir.path_join(file))


func test_random_play() -> void:
	var map: MapView = main.map
	var hud: Hud = main.hud
	var clock: Clock = main.clock
	var keys := [KEY_SPACE, KEY_EQUAL, KEY_MINUS, KEY_1, KEY_3, KEY_5, KEY_ESCAPE, KEY_F1, KEY_HOME]
	var last_day := clock.day
	for i in STEPS:
		var p := Vector2(rng.randf_range(0, 1920), rng.randf_range(0, 1080))
		match rng.randi_range(0, 9):
			0, 1:
				_click_map(map, p, MOUSE_BUTTON_LEFT if rng.randf() < 0.8 else MOUSE_BUTTON_RIGHT)
			2:
				var all: Array = hud._spots + hud._alert_spots + hud._war_spots + hud._county_spots + hud._person_spots + hud._window_spots + hud._popup_spots
				all.reverse()
				for s in all:
					if s.visible and Rect2(s.position, s.size).has_point(p):
						if s.on_click.is_valid():
							s.on_click.call()
						break
			3:
				var ev := InputEventKey.new()
				ev.keycode = keys[rng.randi_range(0, keys.size() - 1)]
				ev.pressed = true
				main._unhandled_key_input(ev)
			4:
				var ev := InputEventMouseButton.new()
				ev.position = p
				ev.button_index = MOUSE_BUTTON_WHEEL_UP if rng.randf() < 0.5 else MOUSE_BUTTON_WHEEL_DOWN
				ev.pressed = true
				map._unhandled_input(ev)
			5:
				var ev := InputEventMouseMotion.new()
				ev.position = p
				ev.relative = Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80))
				map._unhandled_input(ev)
			6:
				if hud.county and hud.player == "" and rng.randf() < 0.3:
					hud._play_this()
			7:
				main._process(rng.randf_range(0.0, 0.5))
				map._process(0.016)
				hud._process(0.016)
			9:
				# 打开你的国家, 或者对你国家里随便一个人「互动」 (第 5 块)
				if hud.player_id != "" and hud.popup.is_empty():
					var r := rng.randf()
					if r < 0.2:
						hud._open_realm_window()
					elif r < 0.3:
						hud._open_schemes_window()  # 阴谋 (第 7 块)
					elif r < 0.305:
						# 领地建设 (第 15 块): 打开一块地的聚落, 有时给点钱乱盖
						var lands: Array = main.world.lands_of(hud.me())
						if not lands.is_empty():
							hud._open_land(lands[rng.randi_range(0, lands.size() - 1)].id, rng.randi_range(0, 1))
							if rng.randf() < 0.3:
								hud.me().gold += 100.0
							for n in 3:
								if not hud.window.is_empty() and hud.window.get("kind", "").begins_with("land") and not hud.window.rows.is_empty():
									var j := rng.randi_range(0, hud.window.rows.size() - 1)
									hud._choose_row(j)
					elif r < 0.31:
						# 市场 (第 15 块第二版): 打开一个市场, 乱点
						var ds := Trade.START_ROADS.keys()[rng.randi_range(0, Trade.START_ROADS.size() - 1)].split("|") as PackedStringArray
						hud._open_window("markets")
						if hud.window.is_empty() or hud.window.rows.is_empty() or rng.randf() < 0.3:
							hud._open_market(ds[0])
						for n in 4:
							if not hud.window.is_empty() and hud.window.get("kind", "").begins_with("market") and not hud.window.rows.is_empty():
								hud._choose_row(rng.randi_range(0, hud.window.rows.size() - 1))
					elif r < 0.315:
						# 文化 (第 14 块): 有时给点威望, 乱点
						hud._open_culture_window(rng.randi_range(0, 3))
						if rng.randf() < 0.3:
							hud.me().prestige += 300.0
						for n in 5:
							if not hud.window.is_empty() and hud.window.get("kind", "") in ["culture", "tradition"] and not hud.window.rows.is_empty():
								hud._choose_row(rng.randi_range(0, hud.window.rows.size() - 1))
					elif r < 0.322:
						# 王朝 (第 16 块): 有时给点名望, 乱学乱点
						hud._open_dynasty_window(rng.randi_range(0, 3))
						var dy: Dynasties = main.world.dynasties
						var dn := dy.dyn_of(hud.me().house)
						if dy.all.has(dn) and rng.randf() < 0.3:
							dy.all[dn].renown += 1000.0
						for n in 5:
							if hud.window.get("kind", "") == "dynasty" and int(hud.window.tab) == 1:
								var tr: String = Dynasties.TRACKS.keys()[rng.randi_range(0, 6)]
								hud._pick_legacy(tr, dy.learned(dn, tr))
								hud._pick_legacy(tr, dy.learned(dn, tr))
							elif hud.window.get("kind", "") in ["dynasty", "look"] and not hud.window.rows.is_empty():
								hud._choose_row(rng.randi_range(0, hud.window.rows.size() - 1))
					elif r < 0.33:
						hud._open_life_window()  # 生活方式 (第 12 块): 有时给几点, 乱学
						if rng.randf() < 0.3:
							hud.me().points["any"] = 5
						if not hud.window.is_empty() and rng.randf() < 0.7:
							hud._pick_way(Lifestyle.WAYS.keys()[rng.randi_range(0, Lifestyle.WAYS.size() - 1)])
							var trees := Lifestyle.TREES.keys()
							for n in 6:
								var id := Lifestyle.perk_id(trees[rng.randi_range(0, trees.size() - 1)], rng.randi_range(0, 3))
								hud._pick_perk(id)
								hud._pick_perk(id)
							if rng.randf() < 0.1:
								hud._reset_perks()
					elif r < 0.345:
						hud._open_factions_window()  # 派系 (第 11 块)
						if not main.world.factions.list.is_empty() and rng.randf() < 0.5:
							hud._open_faction(int(main.world.factions.list[0].id))
					elif r < 0.35:
						hud._open_decisions()  # 决议 (第 8 块)
						if rng.randf() < 0.6:
							# 活动 (第 18 块): 有时给点钱, 乱点
							if rng.randf() < 0.5:
								hud.me().gold += 100.0
							hud._open_acts()
							for n in 14:
								if String(hud.window.get("kind", "")).begins_with("act") and not hud.window.rows.is_empty():
									hud._choose_row(rng.randi_range(0, hud.window.rows.size() - 1))
					elif r < 0.4:
						# 议会 (第 9 块): 打开议会, 有时换人、换活
						hud._open_council_window()
						if not hud.window.is_empty() and rng.randf() < 0.5:
							hud._council_click(rng.randi_range(0, 4), rng.randf() < 0.5)
					elif r < 0.47:
						# 军队 (第 6、17 块): 打开军队窗口, 有时给点钱, 招兵、换骑士、雇船队, 有时选中自己的军队
						hud._open_army_window()
						if rng.randf() < 0.3:
							hud.me().gold += 150.0
						hud._open_window("army", rng.randi_range(0, 3))
						for n in 5:
							if hud.window.get("kind", "") in ["army", "reg", "recruit"] and not hud.window.rows.is_empty():
								hud._choose_row(rng.randi_range(0, hud.window.rows.size() - 1))
						var mine: Dictionary = main.world.warfare.army_of(hud.player_id)
						if not mine.is_empty() and rng.randf() < 0.5:
							map.selected_army = mine.id
					else:
						var them: Array = main.world.living.values().filter(func(x: Person) -> bool: return main.world.home_realm(x) == hud.player)
						if not them.is_empty():
							hud.show_person(them[rng.randi_range(0, them.size() - 1)].id)
							if not hud._actions_for(main.world.people[hud.person_id]).is_empty():
								hud._open_actions()
			8:
				# 打开你家族里随便一个人的人物窗口 (这样乱点才点得到说亲、教育、起名这些)
				if hud.player != "" and hud.popup.is_empty():
					var mine: Array = main.world.living.values().filter(func(x: Person) -> bool: return main.world.is_player_family(x))
					if not mine.is_empty():
						hud.show_person(mine[rng.randi_range(0, mine.size() - 1)].id)
						if rng.randf() < 0.5:
							for b in hud._person_buttons(main.world.people[hud.person_id]):
								if rng.randf() < 0.5:
									b[2].call()
									break
		check(clock.day >= last_day, "日期只往前走")
		last_day = clock.day
		check(clock.speed >= 1 and clock.speed <= Clock.MAX_SPEED, "速度在一到五档")
		check(map.zoom() >= MapView.ZOOM_MIN - 0.001 and map.zoom() <= MapView.ZOOM_MAX + 0.001, "缩放在范围里")
		check(hud.county == 0 or not main.world.county_at(hud.county).is_empty(), "左边窗口开着的是一块真的领地")
		check(hud.player == "" or main.world.realms.has(hud.player), "玩家的国家是真的")
		check(hud.player != "" or clock.paused, "没选国王时间不走")
		check(main.world.player == hud.player_id or clock.paused, "世界知道玩家是谁")
		check(hud.window.is_empty() or hud.window.kind in ["realm", "grant", "army", "reg", "recruit", "acts", "act_plan", "act_place", "act_guests", "act_target", "war", "commander", "schemes", "scheme", "agents", "decisions", "council", "council_pick", "council_task", "council_target", "factions", "faction", "faith", "tenet", "rite", "court", "court_pick", "courtiers", "life", "land", "land_new", "land_district", "markets", "market", "market_link", "culture", "tradition", "dynasty", "look"] or hud.person_id == hud.window.person, "说亲、教育、互动、宣战的窗口跟着人物窗口")
		for a in main.world.warfare.armies.values():
			check(a.levy >= 0.0 and a.special >= 0.0, "军队的人数不是负数")
			check(main.world.by_id.has(a.loc), "军队在一块真的地上")
		check(hud.player_id == "" or main.world.is_landed(main.world.people[hud.player_id]) or not hud.popup.is_empty(), "玩家有领地 (不然游戏结束)")
		check(hud.popup.get("kind", "") != "story" or not hud.popup.story.options.is_empty(), "事件至少有一个办法")
		if hud.player_id != "":
			var me: Person = main.world.people[hud.player_id]
			check(me.stress >= 0.0 and me.stress <= Person.MAX_STRESS, "压力在 0 到 %d" % int(Person.MAX_STRESS))
		if not failures.is_empty():
			failures.append("第 %d 步出的错" % i)
			return
	check(hud.player != "", "乱玩 %d 步, 应该选上了国王" % STEPS)
	check(clock.day > main.world.start_day, "时间走过")


func _click_map(map: MapView, p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = p
		ev.button_index = button
		ev.pressed = pressed
		map._unhandled_input(ev)
