class_name SaveGame
extends RefCounted
## 一个存档一个 JSON 文件。测试要把 dir 换成临时文件夹，不碰玩家真的存档。

const AUTO := "autosave"
const VERSION := 1
const HEADER_END := ',"world":'
const HEADER_LIMIT := 4096
const WRITING := ".bc-writing"
const PREVIOUS := ".bc-previous"  # 覆盖时暂存原档，程序中断后仍可读

static var dir := "user://saves"


## 世界、日期、速度、玩家、地图看哪里。返回正式路径，写入失败返回空字符串。
static func write(label: String, world: World, clock: Clock, extra: Dictionary, file := "") -> String:
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return ""
	if file == "":
		file = "save_%d" % int(Time.get_unix_time_from_system() * 1000.0)
	var path := dir.path_join(file + ".json")
	var temp := path + WRITING
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return ""
	# 首行放列表字段和换行后正文的 UTF-8 字节数。整份文件仍是旧版能读的 JSON 对象。
	var me: Person = world.me()
	var head := {
		"version": VERSION, "label": label, "saved_at": Time.get_datetime_string_from_system(false, true),
		"day": clock.day, "speed": clock.speed, "who": ("%s %s" % [world.title_of(me), me.name]) if me != null else "",
	}
	var body := JSON.stringify(world.to_save(), "", false, true).to_utf8_buffer()  # 不重排、小数存全
	var tail := (',"extra":' + JSON.stringify(extra, "", false, true) + "}").to_utf8_buffer()
	head.body_bytes = body.size() + tail.size()
	var header := (JSON.stringify(head, "", false, true).trim_suffix("}") + HEADER_END + "\n").to_utf8_buffer()
	var ok := f.store_buffer(header) and f.store_buffer(body) and f.store_buffer(tail)
	f.flush()
	ok = ok and f.get_error() == OK and f.get_length() == header.size() + head.body_bytes
	f.close()
	if not ok or not _replace(temp, path):
		DirAccess.remove_absolute(temp)
		return ""
	return path


## Windows 上先把原档移开，避免直接覆盖时先删除目标。两次改名之间意外退出也有原档可读。
static func _replace(temp: String, path: String) -> bool:
	var previous := path + PREVIOUS
	if DirAccess.dir_exists_absolute(path) or DirAccess.dir_exists_absolute(previous):
		return false
	if FileAccess.file_exists(path):
		# 上次中断可能留下截断的主档。下次覆盖成功前保留仍可读的旧进度。
		var has_previous := FileAccess.file_exists(previous)
		if has_previous and _read_file(path, false).is_empty() and not _read_file(previous, false).is_empty():
			if DirAccess.remove_absolute(path) != OK:
				return false
		else:
			if has_previous and DirAccess.remove_absolute(previous) != OK:
				return false
			if DirAccess.rename_absolute(path, previous) != OK:
				return false
	if DirAccess.rename_absolute(temp, path) != OK:
		if FileAccess.file_exists(previous):
			DirAccess.rename_absolute(previous, path)
		return false
	if FileAccess.file_exists(previous):
		DirAccess.remove_absolute(previous)
	return true


static func _parse(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func read(path: String) -> Dictionary:
	return _recover(path, false)


static func _summary(path: String) -> Dictionary:
	return _recover(path, true)


## 列表和读档都用正式路径，主档缺失或截断时再查同名副本。
static func _recover(path: String, summary_only: bool) -> Dictionary:
	for candidate: String in [path, path + PREVIOUS]:
		if FileAccess.file_exists(candidate):
			var data := _read_file(candidate, summary_only)
			if not data.is_empty():
				return data
	return {}


static func _read_file(path: String, summary_only: bool) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d := _metadata(f)
	if not d.get("day") is float and not d.get("day") is int:
		return {}
	if not d.get("saved_at", "") is String or not d.get("label", "") is String or not d.get("who", "") is String:
		return {}
	if summary_only or d.has("world"):
		return d
	f.seek(0)
	d = _parse(f.get_as_text())
	return d if d.get("world") is Dictionary else {}


## 只读开头一小段。旧格式没有换行，超长档名也走完整读取，避免把一个很大的旧档当成一行。
static func _metadata(f: FileAccess) -> Dictionary:
	var size := f.get_length()
	if size == 0:
		return {}
	var start := f.get_buffer(mini(size, HEADER_LIMIT))
	var lf := start.find(10)
	if lf >= 0:
		var line := start.slice(0, lf).get_string_from_utf8()
		if line.ends_with(HEADER_END):
			var head := _parse(line.trim_suffix(HEADER_END) + "}")
			if head.has("body_bytes"):
				if not head.body_bytes is float and not head.body_bytes is int:
					return {}
				if head.body_bytes != size - lf - 1 or size <= lf + 1:
					return {}
				f.seek(size - 1)
				return head if f.get_8() == "}".unicode_at(0) else {}  # 正文应以 } 结束
	f.seek(0)
	var data := _parse(f.get_as_text())
	return data if data.get("world") is Dictionary else {}


## 所有存档，新的在前。
static func list() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json" + PREVIOUS):
			file = file.trim_suffix(PREVIOUS)
			if FileAccess.file_exists(dir.path_join(file)):
				continue
		if not file.ends_with(".json"):
			continue
		var path := dir.path_join(file)
		var d := _summary(path)
		if d.is_empty():
			continue
		out.append({"path": path, "label": d.get("label", file), "saved_at": d.get("saved_at", ""), "day": int(d.day),
				"who": d.get("who", ""), "auto": file == AUTO + ".json"})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.saved_at > b.saved_at)
	return out


static func remove(path: String) -> void:
	if FileAccess.file_exists(path + PREVIOUS):
		DirAccess.remove_absolute(path + PREVIOUS)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
