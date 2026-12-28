extends SceneTree
## 查界面上的字有没有超出框: 打开各种窗口 (每块领地、每个国王、各种窗口、所有事件), 列出超出的字。
##   Godot --headless --path . -s tests/text_fit.gd
## (无窗口也会执行界面的 _draw; 超出的字会自动缩小一点, 这里列的是缩小了还放不下、或者没给宽度超出面板的)

var main: Node
var drawn := 0


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	SaveGame.dir = OS.get_temp_dir().path_join("bloodline_fit_saves_%d" % OS.get_process_id())  # 不碰真的存档
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frame() -> void:
	Look._boxes.clear()
	main.hud.redraw()
	await process_frame
	await process_frame
	if not Look._boxes.is_empty():
		drawn += 1


func _run() -> void:
	var spec := OS.get_cmdline_user_args()[0].split(":")
	var t0 := Time.get_ticks_msec()
	var views := 0
	Look.check = true
	var w: World = main.world
	var hud: Hud = main.hud
	await _frame()
	hud.open_rules()
	await _frame()
	hud.close_popup()
	for c in (w.counties if spec[0] == "land" else []):
		main._on_county_clicked(c.index)
		await _frame()
	main.close_panel()
	hud._toggle_help()
	await _frame()
	hud._toggle_help()
	var rids: Array = w.realm_order.duplicate()
	for rid in rids:
		if spec[0] != "kings" or rids.find(rid) % int(spec[2]) != int(spec[1]):
			continue
		views += 1
		if not w.realms.has(rid):
			continue
		main.play_as(rid)
		var k: Person = hud.me()
		k.gold = 300.0
		k.stress = 150.0
		hud.show_person(k.id)
		await _frame()
		for tab in Hud.BOND_TABS.size():
			hud._open_window("bonds", tab)
			await _frame()
		hud.close_window()
		for v in w.vassals_of(k).slice(0, 5):  # 派系: 让几个封臣拉一个
			v.contract = 1
			if w.factions.faction_of(v.id).is_empty():
				w.factions.create(v, "liberty" if randf() < 0.7 else "independence", "", main.clock.day, [])
		for f in w.factions.against(rid):
			hud._open_faction(int(f.id))
			await _frame()
		hud._open_window("realm", 0, {"reforms": true})
		await _frame()
		if w.government(k) == "tribal":
			w.realms[rid].government = "clan"
			hud._open_window("realm")
			await _frame()
			w.realms[rid].government = "tribal"
		k.points = {"any": 200}  # 生活方式: 六个方向都画, 学满几棵树, 互动里就有新的做法
		k.xp = {"diplomacy": 999.0, "martial": 999.0, "stewardship": 999.0, "intrigue": 999.0, "learning": 999.0, "wander": 999.0}
		for t in Lifestyle.TREES:
			for i in Lifestyle.NEEDS.size():
				w.lifestyle.learn(k, Lifestyle.perk_id(t, i))
		for i in Lifestyle.PATHS.size():
			hud._open_window("life", i)
			await _frame()
		if not w.lands_of(k).is_empty():  # 领地建设: 聚落、每种区、新聚落
			var home: Dictionary = w.lands_of(k)[0]
			home.places[0].size = 950.0
			for id in Land.DISTRICTS:
				if not Land.has_district(home.places[0], id):
					home.places[0].districts.append(Land._new_district(id))
				home.places[0].districts[-1].lv = 2
				for b in Land.DISTRICTS[home.places[0].districts[-1].id].builds:
					home.places[0].districts[-1].builds[b] = 1 + randi() % 2
			w.land.refresh(home)
			for tab in 2:
				hud._open_land(home.id, tab)
				await _frame()
				hud._turn_page(1)
				await _frame()
			for d in home.places[0].districts.size():
				hud._open_window("land_district", 0, {"county": home.id, "place": 0, "d": d})
				await _frame()
			var other: Dictionary = w.lands_of(k)[-1]
			hud._open_window("land_new", 0, {"county": other.id, "place": 0})
			await _frame()
			main._on_county_clicked(home.index)
			await _frame()
			main.close_panel()
			for tab in Hud.CULTURE_TABS.size():
				hud._open_culture_window(tab)
				await _frame()
				for turn in hud._win_pages() - 1:
					hud._turn_page(1)
					await _frame()
			if k.house != "":  # 王朝: 四个标签, 挑家族相, 起名
				var dy := w.dynasties
				var dn := dy.dyn_of(k.house)
				dy._entry(dn).head = k.id
				dy.all[dn].renown = 99999.0
				for t in Dynasties.TRACKS:
					for i in 1 + randi() % 5:
						dy.learn(k, t, "intellect_good_1")
				for tab in 4:
					hud._open_dynasty_window(tab)
					await _frame()
					for turn in hud._win_pages() - 1:
						hud._turn_page(1)
						await _frame()
				hud._open_window("look")
				await _frame()
				hud.show_popup({"kind": "house_name", "house": k.house})
				await _frame()
				hud.close_popup()
			hud._open_window("tradition", 0, {"culture": k.culture})
			await _frame()
			hud._turn_page(1)
			await _frame()
			hud._open_window("markets")  # 市场
			await _frame()
			for d in [home.duchy, "munster"]:
				hud._open_market(d)
				await _frame()
			var ms := w.trade.markets_of(k)
			if k.realm != "" and ms.size() > 1:
				w.trade.link(k, ms[0], ms[1])
				hud._open_market(ms[0])
				await _frame()
				hud._open_window("market_link", 0, {"duchy": ms[0]})
				await _frame()
			if w.council.set_task(k, "steward", "promote").ok:
				hud._open_window("council_target", 0, {"seat": "steward"})
				await _frame()
			for seat in ["steward", "marshal"]:
				w.council.set_task(k, seat, {"steward": "prosper", "marshal": "train"}[seat])
				hud._open_window("council_target", 0, {"seat": seat})
				await _frame()
		if w.realm_order.size() > 1:
			w.lifestyle.befriend(k, w.ruler(w.realm_order[(w.realm_order.find(rid) + 1) % w.realm_order.size()]))
			hud.show_person(w.ruler(w.realm_order[(w.realm_order.find(rid) + 2) % w.realm_order.size()]).id)
			hud._open_actions()
			await _frame()
			hud._open_window("declare")
			await _frame()
		k.stress = 150.0  # 活动 (第 18 块): 每种都安排一遍, 办一个, 每件事都弹
		k.gold = 900.0
		hud._open_acts()
		await _frame()
		for tab in WardPanel.TABS.size():
			hud._open_window("wards",tab)
			await _frame()
			for page in hud._win_pages() - 1:
				hud._turn_page(1)
				await _frame()
		hud._open_window("wards",3,{"view":"regents"})
		await _frame()
		for page in hud._win_pages() - 1:
			hud._turn_page(1)
			await _frame()
		var wards: Array = w.wards.children(k)
		if not wards.is_empty():
			hud._open_window("wards",0,{"view":wards[0].id})
			await _frame()
			hud._open_window("wards",0,{"view":"traits_"+wards[0].id})
			await _frame()
		for tab in GrandPanel.TABS.size():
			hud._open_window("grand",tab)
			await _frame()
			for view in [["route"],["games","sites","entry"],[],["history"]][tab]:
				hud._open_window("grand",tab,{"view":view})
				await _frame()
				for page in hud._win_pages() - 1:
					hud._turn_page(1)
					await _frame()
		for kind in w.activities.kinds(k):
			hud._plan_act(kind)
			hud.act_draft.style = randi() % 3
			for what in ["act_plan", "act_place", "act_guests"]:
				hud._open_window(what)
				await _frame()
				if what == "act_place":
					for turn in hud._win_pages() - 1:
						hud._turn_page(1)
						await _frame()
		var born := k.birth_day
		k.birth_day = w.today - 10 * GameDate.YEAR_DAYS
		hud._open_acts()
		await _frame()
		hud._plan_act("peers")
		await _frame()
		hud._open_window("act_guests")
		await _frame()
		k.birth_day = born
		var spots: Array = w.activities.places(k, "feast")
		if not spots.is_empty() and w.activities.problem(k, "feast") == "":
			var got: Dictionary = w.activities.host(k, "feast", spots[spots.size() - 1], 1, [], w.activities.pick_guests(k, "feast", spots[spots.size() - 1], 1), main.clock.day, [])
			if got.ok:
				for what in ["acts", "act_target"]:
					hud._open_window(what)
					await _frame()
				var act: Dictionary = w.activities.by_id(int(got.act))
				for d in ActivityEvents.defs() + [ActivityEvents._robbers(), ActivityEvents._storm(), ActivityEvents._fog(), ActivityEvents._flood(), ActivityEvents._pedlar(), ActivityEvents._well(), ActivityEvents._known(), ActivityEvents._fork()]:
					var guest: String = act.guests[randi() % act.guests.size()].id if not act.guests.is_empty() else k.id
					main.handle_events([{"type": "story", "story": w.story.build(d, {"w": w, "me": k, "day": main.clock.day, "events": [], "act": act, "who": guest, "where": w.by_id[spots[0]].name}), "day": main.clock.day}])
					await _frame()
					hud.close_popup()
				var quarry := ActivityEvents.quarry(w, k, {"id": 1, "kind": "hunt", "host": k.id, "place": spots[0], "site": "", "guests": [], "lines": [], "game": "", "style": 1}, main.clock.day)
				main.handle_events([{"type": "story", "story": quarry, "day": main.clock.day}])
				await _frame()
				hud.close_popup()
				w.activities.cancel(act, "打仗了", main.clock.day, [])
		k.journey = {}
		k.gold = 900.0  # 军队的四个标签、一队兵、招兵、雇船队、续约 (第 17 块)
		for id in w.troops.bands:
			if w.troops.hire(k, id).ok:
				main.handle_events([{"type": "band_ask", "band": id, "day": main.clock.day}])
				await _frame()
				hud.close_popup()
				break
		w.warfare.raise(k, main.clock.day)
		for i in 4:
			hud._open_window("army", i)
			await _frame()
		if not w.troops.of(k).is_empty():
			hud._open_window("reg", 0, {"reg": 0})
			await _frame()
		hud._open_window("recruit")
		await _frame()
		for kind in ["realm", "army", "schemes", "decisions", "council", "factions", "faith", "tenet", "court", "courtiers"]:
			hud._open_window(kind)
			await _frame()
		if w.faith.can_keep(k) == "":
			hud._open_window("match", 0, {"concubine": true})
			await _frame()
		hud.draft = {"doctrines": Rites.info(k.own_rite()).doctrines.duplicate(), "tenets": Rites.info(k.own_rite()).tenets.duplicate()}
		for turn in 5:
			hud._open_window("rite")
			await _frame()
			for i in range(1, hud.window.rows.size()):
				hud.window.rows[i].do.call([])
		k.gold = 300.0
		for pos in Household.POSITIONS:  # 宫廷: 每个职位挑人, 再都填上
			hud._open_window("court_pick", 0, {"pos": pos})
			await _frame()
			if randf() < 0.7:
				w.household.appoint(k, pos, w.household.stranger(k, pos, randf() < 0.5, w.household.rng), main.clock.day)
		w.household._arrive(k, main.clock.day, [])
		for tab in Hud.FRONTIER_TABS.size():
			hud._open_window("frontier", tab)
			await _frame()
		for tab in Hud.COURT_TABS.size():
			hud._open_window("court", tab)
			await _frame()
		hud._open_window("court", 2, {"makers": true})
		await _frame()
		hud._open_window("court", 1, {"amenity": 0})
		await _frame()
		for kind in ["court", "courtiers"]:
			hud._open_window(kind)
			await _frame()
		for seat in Councils.SEATS:
			for kind in ["council_pick", "council_task", "council_target"]:
				hud._open_window(kind, 0, {"seat": seat})
				await _frame()
		hud.close_window()
		for q in w.vassals_of(k).slice(0, 2) + w.children_of(k).slice(0, 2):
			hud.show_person(q.id)
			await _frame()
			hud._open_actions()
			await _frame()
			if q.alive and not q.married():
				hud._open_match()
				await _frame()
			hud.close_window()
		for other in rids:
			if other != rid and w.realms.has(other) and randf() < 0.15:
				hud.show_person(w.ruler(other).id)
				await _frame()
				hud._open_actions()
				await _frame()
				hud.close_window()
		# 事件: 能出的都弹一遍
		for d in StoryEvents.defs() + LifeEvents.defs():
			var ctx := {"w": w, "me": k, "day": main.clock.day, "events": []}
			if d.has("window"):
				ctx.day = int(d.window[0])
			if not d.when.call(ctx):
				continue
			main.handle_events([{"type": "story", "story": w.story.build(d, ctx), "day": main.clock.day}])
			await _frame()
			hud.close_popup()
		for lv in [1, 2, 3]:
			hud.show_popup({"kind": "story", "story": w.story.mental_break(k, lv, main.clock.day)})
			await _frame()
			hud.popup.done = true
			hud.close_popup()
		while not hud.popup.is_empty():
			hud.close_popup()
		hud.close_person()
	# 再让时间走 30 年 (玩威塞克斯): 弹出来的窗口 (仗、阴谋、继位……) 都画一遍, 每半年打开一些窗口
	main.new_game({}, 5)
	w = main.world
	hud = main.hud
	main.play_as("wessex")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for m in (30 * 12 if spec[0] == "years" else 0):
		var day: int = main.clock.day + 30
		main.clock.day = day
		main.handle_events(w.advance(30, day))
		var mine: bool = m % int(spec[2]) == int(spec[1])
		while not hud.popup.is_empty():
			if mine:
				views += 1
				await _frame()
			hud.close_popup()
		if hud.me() == null:
			var heir := w.ruler("wessex") if w.realms.has("wessex") else null
			if heir == null:
				break
			main.play_as(heir.id)
		if m % 6 == 0 and (m / 6) % int(spec[2]) == int(spec[1]):
			views += 1
			var me: Person = hud.me()
			for i in range(1, 4):
				hud._open_window("army", i)
				await _frame()
			hud._open_acts()
			await _frame()
			for kind in ["realm", "army", "schemes", "decisions", "factions", "faith", "court", "courtiers"]:
				hud._open_window(kind)
				await _frame()
			for war in w.warfare.wars_of(me.id):
				hud._open_war(int(war.id))
				await _frame()
			for sc in w.intrigue.schemes_of(me.id):
				hud._open_scheme(int(sc.id))
				await _frame()
			hud.close_window()
			var alive: Array = w.living.values()
			for i in 8:
				var q: Person = alive[rng.randi_range(0, alive.size() - 1)]
				hud.show_person(q.id)
				await _frame()
				hud._open_actions()
				await _frame()
				hud.close_window()
			hud.close_person()
	if drawn == 0:
		push_error("界面没画出来，无法查字")
		quit(1)
		return
	print("实际画了 %d 帧" % drawn)
	var list: Array = Look.overflows.keys()
	list.sort_custom(func(a: String, b: String) -> bool: return Look.overflows[a] > Look.overflows[b])
	for s in list:
		print("超出 %d 像素: %s" % [int(Look.overflows[s]), s])
	print("FIT %s 画=%d 超出=%d 秒=%d 游戏日=%d" % [":".join(spec), views, list.size(), (Time.get_ticks_msec() - t0) / 1000, main.clock.day - w.start_day])
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))
	quit()
