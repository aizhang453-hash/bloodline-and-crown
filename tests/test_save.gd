extends TestCase
## 存档 (照三代: 随时能存、能读, 每年自动存一次)。存档写到临时文件夹, 不碰真的存档。

var w: World


func before_each() -> void:
	SaveGame.dir = OS.get_temp_dir().path_join("bloodline_test_save_%d" % OS.get_process_id())
	w = World.load_867(42)


func after_each() -> void:
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))


func _run(world: World, months: int, from: int) -> int:
	var day := from
	for m in months:
		day += 30
		world.advance(30, day)
	return day


func test_round_trip_keeps_everything() -> void:
	w.player = w.realms.wessex.ruler_id
	var day := _run(w, 30, w.start_day)
	var clock := Clock.new(day)
	var path := SaveGame.write("测试", w, clock, {})
	check(FileAccess.file_exists(path), "存档文件在")
	var d := SaveGame.read(path)
	var w2 := World.from_save(d.world)
	eq(w2.people.size(), w.people.size(), "人数一样")
	eq(w2.living.size(), w.living.size())
	eq(w2.player, w.player)
	eq(w2.realm_order, w.realm_order)
	for id in ["alfred", "ealhswith", "aethelwulf_berkshire", w.realms.wessex.ruler_id]:
		var a: Person = w.people[id]
		var b: Person = w2.people[id]
		eq(b.name, a.name)
		eq(b.alive, a.alive)
		eq(b.spouse, a.spouse)
		eq(b.traits, a.traits)
		eq(b.birth_day, a.birth_day)
		check(absf(b.gold - a.gold) < 0.000001, "金钱 %f %f" % [b.gold, a.gold])  # 存成字再读, 小数最后一位可能差一点
		eq(b.married(), a.married(), "配偶接上了")
	for i in w.counties.size():
		eq(w2.counties[i].lord, w.counties[i].lord)
		eq(w2.counties[i].holder, w.counties[i].holder)
	for rid in w.realm_order:
		eq(w2.ruler(rid).id, w.ruler(rid).id)
		eq(w2.realms[rid].color, w.realms[rid].color)
		var before := w.income(w.ruler(rid))
		var after := w2.income(w2.ruler(rid))
		# JSON 读回后累加的最后一位可能不同，兵数必须完全相同。
		check(absf(after.gold - before.gold) < 1e-12, "%s 月收入差 %.16f" % [rid, after.gold - before.gold])
		eq(after.levy, before.levy, rid + " 征召兵一样")
	eq(w2.children_of(w2.people["ruler_gwynedd"]).size(), w.children_of(w.people["ruler_gwynedd"]).size())


func test_loaded_world_continues_the_same() -> void:
	# 存了再读, 接着走, 跟没存过一样 (随机数也接着原来的)
	var day := _run(w, 12, w.start_day)
	var path := SaveGame.write("测试", w, Clock.new(day), {})
	var w2 := World.from_save(SaveGame.read(path).world)
	_run(w, 24, day)
	_run(w2, 24, day)
	eq(w2.living.size(), w.living.size(), "两年后活着的人数一样")
	var a: Array = w.living.keys()
	var b: Array = w2.living.keys()
	a.sort()
	b.sort()
	eq(b, a, "两年后活着的是同一批人")
	for rid in w.realm_order:
		eq(w2.ruler(rid).id, w.ruler(rid).id, rid + " 的国王一样")


func test_list_and_autosave_name() -> void:
	SaveGame.write("第一个", w, Clock.new(w.start_day), {})
	SaveGame.write("自动存档", w, Clock.new(w.start_day + 40), {}, SaveGame.AUTO)
	var list := SaveGame.list()
	eq(list.size(), 2)
	check(list.any(func(x: Dictionary) -> bool: return x.auto and x.label == "自动存档"))
	check(list.any(func(x: Dictionary) -> bool: return x.label == "第一个" and not x.auto))
	SaveGame.write("自动存档", w, Clock.new(w.start_day + 80), {}, SaveGame.AUTO)
	eq(SaveGame.list().size(), 2, "自动存档每次盖掉上一次")


func test_save_header_utf8_and_truncation() -> void:
	var label := "长安\n「新档」\\第 \"一\" 年"
	var path := SaveGame.write(label, w, Clock.new(w.start_day), {"place": "七河"})
	var head := SaveGame._summary(path)
	eq(head.get("label"), label)
	check(not head.has("world") and not head.has("extra"), "新档列表只读表头")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	eq(data.extra.place, "七河", "整个文件仍能按普通 JSON 读取")
	eq(data.world.name_seed, w.name_seed)
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	# 删去最外层右花括号后，末字节仍是 extra 的右花括号，靠字节数才能看出截断。
	eq(f.resize(f.get_length() - 1), OK)
	f.close()
	check(SaveGame.list().is_empty(), "列表排除截断的档")
	check(SaveGame.read(path).is_empty(), "读档失败返回空字典")


func test_save_legacy_layout_and_bad_json() -> void:
	DirAccess.make_dir_recursive_absolute(SaveGame.dir)
	var path := SaveGame.dir.path_join("legacy.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "day": w.start_day, "label": "旧档", "speed": 2,
			"world": w.to_save(), "extra": {"mode": 3}}, "", false, true))
	f.close()
	f = FileAccess.open(SaveGame.dir.path_join("broken.json"), FileAccess.WRITE)
	f.store_string('{"label":')
	f.close()
	f = FileAccess.open(SaveGame.dir.path_join("empty.json"), FileAccess.WRITE)
	f.close()
	f = FileAccess.open(SaveGame.dir.path_join("wrong.json"), FileAccess.WRITE)
	f.store_string('{"day":0,"body_bytes":"损坏","world":\n{}}')
	f.close()
	var saves := SaveGame.list()
	eq(saves.size(), 1, "略过损坏文件")
	eq(saves[0].label, "旧档")
	var data := SaveGame.read(saves[0].path)
	eq(data.extra.mode, 3)
	eq(World.from_save(data.world).people.size(), w.people.size(), "原版单行 JSON 可继续游戏")


func test_save_interrupted_replacement() -> void:
	var clock := Clock.new(w.start_day)
	var path := SaveGame.write("旧进度", w, clock, {}, SaveGame.AUTO)
	var previous := path + SaveGame.PREVIOUS
	eq(DirAccess.rename_absolute(path, previous), OK, "模拟移走原档后程序中断")
	var f := FileAccess.open(path + SaveGame.WRITING, FileAccess.WRITE)
	f.store_string('{"label":')
	f.close()
	var saves := SaveGame.list()
	eq(saves.size(), 1)
	check(saves[0].auto and saves[0].path == path)
	eq(SaveGame.read(path).label, "旧进度")
	eq(SaveGame.write("新进度", w, clock, {}, SaveGame.AUTO), path)
	check(not FileAccess.file_exists(previous), "覆盖成功后没有残留备份")
	eq(DirAccess.make_dir_absolute(previous), OK, "模拟无法移走原档")
	eq(SaveGame.write("未存成", w, clock, {}, SaveGame.AUTO), "")
	eq(DirAccess.remove_absolute(previous), OK)
	eq(SaveGame.read(path).label, "新进度", "覆盖失败不损坏已有存档")
	check(not FileAccess.file_exists(path + SaveGame.WRITING), "失败时清理临时文件")
	SaveGame.remove(path)
	check(SaveGame.list().is_empty())


func test_truncated_primary_recovers_previous() -> void:
	var path := SaveGame.write("上一年", w, Clock.new(w.start_day), {"place": "长安"}, SaveGame.AUTO)
	var previous := path + SaveGame.PREVIOUS
	eq(DirAccess.rename_absolute(path, previous), OK)
	var fresh := SaveGame.write("新一年", w, Clock.new(w.start_day + 365), {"place": "约克"}, "fresh")
	eq(DirAccess.rename_absolute(fresh, path), OK)
	eq(SaveGame.list().size(), 1)
	eq(SaveGame.read(path).label, "新一年", "主档完整时优先读取主档")
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	eq(f.resize(f.get_length() - 1), OK, "主档表头完整，正文少了最后一个字节")
	f.close()
	var saves := SaveGame.list()
	eq(saves.size(), 1, "同一进度只显示一次")
	check(saves[0].auto and saves[0].path == path)
	eq(saves[0].label, "上一年")
	eq(saves[0].day, w.start_day)
	check(not SaveGame._summary(path).has("world"), "副本也只读表头")
	var data := SaveGame.read(saves[0].path)
	eq(data.label, saves[0].label)
	eq(data.extra.place, "长安")
	eq(data.world.name_seed, w.name_seed)
	check(FileAccess.file_exists(previous), "列出和读取时保留副本")
	check(not SaveGame._replace(path + SaveGame.WRITING, path), "模拟下一次写入时临时档丢失")
	eq(SaveGame.read(path).label, "上一年", "再次覆盖失败后仍能恢复")


func _war_digest(world: World) -> String:
	var parts := []
	for a in world.warfare.armies.values():
		parts.append("%s@%s:%d" % [a.owner, a.loc, int(world.warfare.soldiers(a))])
	for war in world.warfare.wars:
		parts.append("war %s>%s %d" % [war.attacker, war.defender, int(world.warfare.score(war).total)])
	for c in world.counties:
		if c.occupier != "":
			parts.append("occ %s %s" % [c.id, c.occupier])
	return " | ".join(parts)


func test_mid_war_save_continues_the_same() -> void:
	# 打仗打到一半 (开局维京大军和诺森布里亚就在打) 存档, 读回来接着走, 军队、战争、占领都跟没存过一样
	var day := w.start_day
	for i in 50:
		day += 1
		w.advance(1, day)
	check(not w.warfare.armies.is_empty(), "存档时有军队在外面")
	var path := SaveGame.write("打仗中", w, Clock.new(day), {})
	var w2 := World.from_save(SaveGame.read(path).world)
	eq(_war_digest(w2), _war_digest(w), "读回来一样")
	for i in 400:
		day += 1
		w.advance(1, day)
		w2.advance(1, day)
	eq(_war_digest(w2), _war_digest(w), "接着走 400 天还一样")
