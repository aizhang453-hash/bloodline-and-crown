extends SceneTree
## 四区长局检查。每次推进到下月初，仍由 World.advance 逐日处理。
## Godot --headless --path . -s tests/tools/long_run.gd -- [结束年] [检查点路径]
## 每次在临时目录另建文件夹。检查点只用于测试，不写入游戏存档目录。

var world: World
var output: String
var report: FileAccess
var errors := preload("res://tests/tools/run_part.gd").ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(errors)
	var args := OS.get_cmdline_user_args()
	var end_year := int(args[0]) if not args.is_empty() else 1453
	if end_year < 867 or end_year > 1453:
		_fail("结束年份须在 867 到 1453 之间")
		return
	output = OS.get_temp_dir().path_join("bloodline_long_%d_%d" % [Time.get_unix_time_from_system(), OS.get_process_id()])
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		_fail("无法创建临时目录")
		return
	print("本次推演写入 ", output)
	if args.size() > 1:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
		if not data is Dictionary or not data.has("regions") or data.regions != RegionAtlas.CURRENT or not data.has("today") or int(data.today) % GameDate.YEAR_DAYS != 0:
			_fail("请使用四区长局检查生成的年初检查点")
			return
		world = World.from_save(data)
	else:
		world = World.load_867(867, {}, false, RegionAtlas.CURRENT)
	if world.today / GameDate.YEAR_DAYS > end_year or world.finished():
		_fail("结束年早于起始日期")
		return
	report = FileAccess.open(output.path_join("years.csv"), FileAccess.WRITE)
	if report == null:
		_fail("无法写入年度统计")
		return
	_record("year,elapsed_ms,people,living,realms,counties,wars,chronicle,ram_mb,save_bytes,save_ms,events")
	var year := world.today / GameDate.YEAR_DAYS
	var count := 0
	var t := Time.get_ticks_msec()
	while year <= end_year:
		var month: int = GameDate.from_day(world.today)[1]
		var next := mini(World.Chronicle.END, GameDate.to_day(year + month / 12, month % 12 + 1, 1))
		var events := world.advance(next - world.today, next)
		if world.today != next or not errors.messages.is_empty():
			_fail("月结失败 " + GameDate.text(world.today))
			return
		count += events.size()
		if month != 12:
			continue
		var elapsed := Time.get_ticks_msec() - t
		var problem := _check()
		if problem != "":
			_fail("%d 年 %s" % [year, problem])
			return
		var size := 0
		var ms := 0
		var stop := FileAccess.file_exists(output.path_join("stop"))
		if year == 867 or year % 10 == 9 or year == end_year or stop:
			var start := Time.get_ticks_msec()
			size = _save(year)
			if size <= 0 or not errors.messages.is_empty():
				_fail("无法写入检查点")
				return
			ms = Time.get_ticks_msec() - start
		_record("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [year, elapsed, world.people.size(), world.living.size(), world.realm_order.size(), world.counties.size(), world.warfare.wars.size(), world.chronicle.entries.size(), OS.get_static_memory_usage() / 1048576, size, ms, count])
		if stop:
			print("已在年末暂停")
			break
		year += 1
		count = 0
		t = Time.get_ticks_msec()
	if year > 1453 and not world.finished():
		_fail("未按规则在 1453 年末结算")
		return
	print("结束于 ", GameDate.text(world.today), "，终局 ", world.finished())
	OS.remove_logger(errors)
	quit()


func _record(line: String) -> void:
	report.store_line(line)
	report.flush()
	print(line)


func _save(year: int) -> int:
	var file := FileAccess.open(output.path_join("%d.json" % year), FileAccess.WRITE)
	if file == null:
		return 0
	if not file.store_string(JSON.stringify(world.to_save(), "", false, true)):
		return 0
	file.flush()
	var size := file.get_length() if file.get_error() == OK else 0
	file.close()
	return size


func _check() -> String:
	for c in world.counties:
		if not world.realms.has(c.holder) or not world.living.has(c.lord) or not world.trade.markets.has(c.duchy):
			return "领地缺少有效国家、领主或市场 " + c.id
		if world.realm_of_person(world.living[c.lord]) != c.holder:
			return "领主效忠关系与领地归属不符 " + c.id
	for id in world.realm_order:
		if not world.realms.has(id) or not world.living.has(world.realms[id].ruler_id) or world.ruler(id).realm != id:
			return "在位统治者记录有误 " + id
		for pid in world.realms[id].get("viceroys", {}).values():
			if not world.living.has(pid) or world.living[pid].liege_realm != id or world.living[pid].realm != "":
				return "副王与任职国不符 " + pid
	return ""


func _fail(message: String) -> void:
	printerr(message)
	OS.remove_logger(errors)
	quit(1)
