class_name Hud
extends CanvasLayer
## 界面: 照三代的截图摆 (画面 1920×1080, 位置常量都是从三代 1920×1080 的截图上量的)。
## 只学摆法, 图标是自己用代码画的欧洲中世纪小图 (icons.gd), 不用原版的图和名字。还没做的按钮点了提示「以后才有」。

signal play_requested(realm_id: String)
signal mode_requested(mode: int)
signal close_requested
signal events_happened(events: Array)  # 界面上做的事 (说亲……) 引出的事, 交给 main 处理
signal save_requested(label: String, file: String)   # 菜单里点了存档 (file 空 = 新存一个)
signal load_requested(path: String)
signal quit_requested
signal rules_changed(rules: Dictionary)   # 开局前改了开局设置 (main 用新设置重新开一局)
signal new_game_requested                 # 铁人模式家族没了: 重新开一局

const PortraitView := preload("res://scripts/portrait_view.gd")
const FieldPanel := preload("res://scripts/field_panel.gd")
const RoutePanel := preload("res://scripts/route_panel.gd")

# ---- 位置 (从三代截图量的) ----
const TOP_BAR := Rect2(1222, 0, 698, 58)             # 右上角: 钱、威望、虔诚、名望、兵力、领地上限
const TOP_SLOTS := [1236, 1350, 1463, 1576, 1689, 1808]
const RIGHT_MENU := Rect2(1790, 106, 130, 688)        # 右边一列按钮
const RIGHT_MENU_Y := [140, 192, 244, 312, 364, 416, 484, 536, 588, 640, 708, 760]
const PORTRAIT := Rect2(52, 800, 240, 280)           # 左下角头像
const LEFT_SQUARES_Y := [850, 902, 953]              # 头像左边三个小方块
const TITLE_SHIELD := Rect2(5, 1013, 54, 62)         # 左下角: 主要头衔的盾牌 (上面有王冠)
const BOTTOM_ROW := [[Vector2(90, 1049), 22.0], [Vector2(145, 1049), 22.0], [Vector2(270, 1049), 25.0], [Vector2(330, 1049), 25.0], [Vector2(390, 1049), 25.0]]
const STRESS_BAR := Rect2(162, 1039, 62, 20)
const DATE_BAR := Rect2(1322, 1040, 598, 40)         # 右下角: 日期和速度
const SPEED_BOXES_X := 1752.0
const MAP_MODES := Rect2(1644, 900, 276, 136)
const CAMPAIGN_BOOK := Rect2(1448,850,184,44)
const FIND_PLACE := Rect2(1448,902,184,44)
const MAP_SHEETS := Rect2(1644,850,276,44)
const MODE_BIG := Vector2(1683, 937)
const MODE_SMALL := [Vector2(1749, 937), Vector2(1815, 937), Vector2(1881, 937),
		Vector2(1683, 999), Vector2(1749, 999), Vector2(1815, 999), Vector2(1881, 999)]
const LAYERS := [MapView.Mode.REALM, MapView.Mode.DUCHY, MapView.Mode.KINGDOM, MapView.Mode.EMPIRE,
		MapView.Mode.TERRAIN, MapView.Mode.CULTURE, MapView.Mode.FAITH, MapView.Mode.HOUSE]
const LAYER_ICONS := ["banner", "coronet", "crown", "imperial_crown", "mountain", "book", "cross", "house"]
const Townscape := preload("res://scripts/townscape.gd")
const CountyFolio := preload("res://scripts/county_folio.gd")
const COUNTY_VIEWS := [Rect2(32,581,121,40),Rect2(157,581,121,40),Rect2(282,581,121,40),Rect2(407,581,121,40)]
const FOLIO_TABS := [Rect2(32,626,162,34),Rect2(199,626,162,34),Rect2(366,626,162,34)]
const SIDE_PANEL := Rect2(0, 0, 560, 1080)           # 点了领地以后左边的窗口 (跟三代的人物、领地窗口一样宽)
const NAME_PLATE := Rect2(52, 766, 240, 32)          # 头像框上面写名字的小牌子
const PANEL_FACE := Rect2(36, 168, 120, 140)         # 领地窗口里主人的头像 (原大)
# 人物窗口 (点头像打开, 跟领地窗口一样在左边)
const CHAR_FACE := Rect2(24, 24, 240, 280)
const CHAR_HEALTH := Rect2(24, 326, 512, 34)
const CHAR_STRESS := Rect2(24, 366, 512, 34)
const CHAR_TRAITS_Y := 477.0
const CHAR_SKILLS_Y := 668.0
const CHAR_NAME := Rect2(276, 30, 240, 156)          # 名字这一块 (鼠标指着看名字、头衔、家族)
const CHAR_OPINION := Rect2(24, 766, 512, 40)
const CHAR_DREAD := Rect2(390, 326, 146, 34)          # 人物窗口: 恐惧 (健康那一行的右边)
const CHAR_HEIR := Rect2(24, 808, 512, 36)
const MINOR_OPINION := Rect2(24,760,512,32)
const MINOR_SCHOOL := Rect2(24,792,512,29)
const MINOR_HEIR := Rect2(24,821,512,30)
const FAMILY_Y := 884.0                              # 家人小头像那一排
const FAMILY_FACE := Vector2(56, 65)
const FAMILY_MAX := 8
const CHAR_BUTTON := Rect2(40, 994, 480, 52)
const BADGE := 47.0
const POPUP := Rect2(560, 240, 800, 470)              # 国王去世的窗口 (画面正中)
const POPUP_BUTTON := Rect2(780, 630, 360, 54)
const NOTES := Rect2(1412, 70, 366, 36)               # 右边的消息, 一条一条往下排
const CHAR_ALLIES := Rect2(276, 278, 260, 30)         # 国王的同盟 (人物窗口名字下面)
# 说亲、教育的窗口 (第 4 块, 开在人物窗口右边)
const PLAN := Rect2(1030, 110, 748, 796)
const WINDOW := Rect2(580, 60, 820, 960)              # 右边到 1400 为止, 不挡右上角的消息
const WIN_ROW_Y := 244.0
const WIN_ROW_H := 78.0
const WIN_ROWS := 9
const WARD_LINK := Rect2(870,74,187,36)
const MATCH_GRAND := Rect2(1020, 84, 155, 42)
const MATCH_LINEAGE := Rect2(1185, 84, 135, 42)
const MATCH_MATRI := Rect2(1070, 74, 250, 36)        # 说亲窗口: 随母婚 (自家是女的时)
const MATCH_TABS := ["最肯答应的在前", "身份最高的在前", "本事最好的在前"]   # 说亲名单的排法 (人不变, 只换先后)
const NAME_BUTTON := Vector2(230, 46)                 # 起名窗口里一个名字的按钮
const MENU_BOX := Rect2(610, 120, 700, 820)           # 菜单 (存档、读档)
const MENU_ROWS := 8                                  # 存档名单一页几个
const FUJI_BUTTON := Rect2(850,222,220,42)
const BITCHU_BUTTON := Rect2(1076,222,220,42)
const ARIWARA_BUTTON := Rect2(1310,222,188,42)
const ABBEY_BUTTON := Rect2(624,172,110,42)
const ROME_BUTTON := Rect2(740,172,105,42)
const SHOP_BUTTON := Rect2(1310,172,188,42)
const CAMP_BUTTON := Rect2(1076,172,220,42)
const FOUNDER_BUTTON := Rect2(624,222,220,42)
const RULES_BUTTON := Rect2(860, 172, 200, 42)        # 开局时横幅下面的「开局设置」
const BIRTH := Rect2(560, 180, 800, 600)              # 孩子出生、起名的窗口 (比国王去世的高, 下面有写名字的框)
const NAME_EDIT := Rect2(600, 676, 500, 50)           # 自己写名字的框
const NAME_OK := Rect2(1120, 676, 200, 50)            # 「就叫这个」
const NAME_MAX := 12                                  # 名字最多几个字
const BANNER := Rect2(560, 64, 800, 96)
const ALERT_LABELS := {"inheritance":"继位","regency": "摄政", "teacher": "教育", "marry": "婚事", "way": "重点", "perk": "技能", "invent": "发明",
		"legacy": "传承", "domain": "超限", "enforce": "议和", "scheme_ready": "行动", "plot": "威胁", "faction": "派系",
		"decision": "决议", "build": "建设", "act": "活动", "relax": "减压", "cope": "压力", "council": "空缺", "prison": "囚犯", "petition": "请愿"}
const WAR_ICON_X := 1180.0       # 在打的仗: 右上角资源条左边一排 (第 6 块)
const WAR_ICON_GAP := 48.0
const WAR_ICON_R := 19.0
const LIFE_WAY_Y := 156.0         # 生活方式窗口: 重点按钮、技能树从窗口上边往下多少 (第 12 块)
const LIFE_BAR_Y := 236.0
const LIFE_TREE_Y := 284.0
const LIFE_ROW := 106.0
const LIFE_COL := 82.0
const LIFE_R := 27.0
const CULTURE_TABS := ["传统", "发明", "别的文化", "学话", "混合与分化", "学艺"]
const ExchangePanel := preload("res://scripts/exchange_panel.gd")
var exchange_panel := ExchangePanel.new()
const KinPanel := preload("res://scripts/kin_panel.gd")
const HousePoliticsPanel := preload("res://scripts/house_politics_panel.gd")
const PartitionPanel := preload("res://scripts/partition_panel.gd")
const LineagePanel := preload("res://scripts/lineage_panel.gd")
const DYNASTY_TABS := ["王朝", "传承", "族人", "恩怨", "分家", "继嗣", "宗族"]        # 王朝窗口的标签 (第 16 块)
const ARMY_TABS := ["军队", "常备兵", "骑士", "雇佣兵"]       # 军队窗口的标签 (第 17 块)
const LEGACY_TOP := 262.0         # 传承: 从窗口上边往下多少
const LEGACY_H := 94.0
const LEGACY_X := 122.0
const COUNCIL_SPLIT := 390.0      # 议会窗口一行: 左边是人 (点了换人), 右边是活 (点了换活)
const ASK_BUTTONS := [Rect2(640, 630, 300, 54), Rect2(980, 630, 300, 54)]   # 问你要不要的窗口: 两个按钮
const STORY := Rect2(510, 190, 900, 700)          # 随机事件的窗口 (第 8 块, 照三代: 正中间, 左边头像, 右边说的事, 下面几个办法)
const STORY_BOOK := Rect2(1336, 208, 52, 52)      # 事件窗口右上角的书: 鼠标指着看历史背景 (只有照史料来的事件有)
const STORY_ICONS := {"家里": "house", "宫廷": "throne", "领地": "tower", "身体": "bust", "打仗": "swords", "阴谋": "intrigue", "史料": "quill", "本事": "candle", "活动": "chalice"}

# 右边一列: [图标, 颜色, 名字, 第几块做]
const MENU := [
	["crown", "8fcf7a", "领地", 5], ["swords", "e07060", "军队", 6], ["throne", "6fc4b0", "宫廷", 10],
	["council", "86a9e0", "议会", 9], ["intrigue", "d58fd0", "阴谋", 7], ["torch", "e0803a", "派系", 11],
	["quill", "e6dcc4", "生活方式", 12], ["chalice", "d9b44a", "宗教", 13], ["book", "9fb6c9", "文化", 14], ["tree", "6fa04a", "王朝", 16],
	["decree", "c2ad86", "决议", 8], ["chalice", "b9a47c", "活动", 18],
]
# 右上角: [图标, 颜色, 名字, 说明]
const RESOURCES := [
	["coins", "e8c860", "金钱", "欠钱不能宣战, 打仗吃亏"],
	["crown", "e0b850", "威望", "宣战要花, 打赢会涨"],
	["cross", "ece6d6", "虔诚", "改信、离婚、圣战要花"],
	["tree", "6fa04a", "名望", "全王朝一起攒, 学传承、王朝长办事要花"],
	["helmet", "b8c0c8", "兵力", "征着的兵每 1000 人每月 3 金币"],
	["tower", "a8a090", "亲自管的领地", "超过上限的不出钱、不出兵"],
]

var world: World
var clock: Clock
var map: MapView
var player := ""       # 玩家所在的国家 (国王是自己的国家, 封臣是他效忠的国家), 没选之前是空的
var player_id := ""    # 玩家这个人 (第 5 块起可以玩封臣, 不一定是国王)
var county_view := 0
var county_page := 0
var _county_arrows := []
var _folio_tabs := []
var county_folio := 0
const COUNTY_ROWS := 8
const COUNTY_PAGES := [Rect2(340,627,72,34),Rect2(456,627,72,34)]
var county := 0        # 左边窗口在看的领地, 0 = 没开
var person_id := ""    # 左边人物窗口在看的人, 空 = 没开
var hover_index := 0   # 鼠标指着的地图上的领地
var show_help := false

var _root := Root.new()
var finder := preload("res://scripts/place_finder.gd").new()
var _spots: Array = []
var _hover_spot: Control
var _county_spots: Array = []
var _toast := ""
var _ember_tick := 0
var _toast_time := 0.0
var _mood_spot: Spot            # 领地窗口的民心 (指着看为什么)
var _faces := {}                     # 家人和名单的小头像
var _back := Control.new()           # 最底下一层: 头像框的底色和左下角的头像 (按钮要画在头像上面)
var _player_face := PortraitView.new()
var _county_face := PortraitView.new()
var _person_face := PortraitView.new()
var _person_spots: Array = []
var _family: Array = []          # 人物窗口里家人那一排是谁 (人的 id)
var _family_faces: Array = []    # 家人的小头像 (TextureRect)
var popup := {}                  # 正中间的窗口 ({kind: "succession" / "game_over", event}), 空 = 没有
var _popup_spots: Array = []
var _popup_faces: Array = []
var _notes: Array = []           # 右边的消息: [[文字, 还剩几秒], ...]
var _stress_spot: Spot
var _dec_day := -1               # 提醒里的决议是哪天算的 (一天只算一次)
var _dec_ready: Array = []
var _build_day := -1             # 能盖东西的地是哪天算的
var _build_ready: Array = []
var _res_spots: Array = []       # 右上角六样资源的方块 (说明跟着数字变)
var alerts: Array = []           # 现在的提醒: [{kind, icon, color, count, tip, click}]
var _alert_spots: Array = []
var _alert_key := ""
var _vocation_spots:=[]
var _shop_spot: Spot
var _camp_spot: Spot
var _founder_spot: Spot
var founder: Control
var _fuji_spot: Spot
var _bitchu_spot: Spot
var _ariwara_spot: Spot
var _rules_spot: Spot
var draft := {}                  # 正在立的新教派: {doctrines, tenets}
var window := {}                 # 右边的窗口: {kind: "match" 说亲 / "teacher" 教育, person, tab, page, rows}; 空 = 没开
var _window_spots: Array = []
var _window_faces: Array = []
var campaign_panel: CampaignPanel
var ward_panel: WardPanel
var grand_panel: GrandPanel
var act_draft := {}                  # 正在安排的活动: {kind, place, style, kit, guests}
var _popup_queue: Array = []     # 等着跳出来的窗口 (一次只开一个)
var name_edit: LineEdit          # 起名窗口里自己写名字的框 (开着起名窗口时才有)
var _war_spots: Array = []       # 右上角在打的仗的小图标 (第 6 块)
var _war_key := ""


func _init(p_world: World, p_clock: Clock, p_map: MapView) -> void:
	world = p_world
	clock = p_clock
	map = p_map


func _ready() -> void:
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.hud = self
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_theme()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(func() -> void: Look.hall(_back, PORTRAIT, true))
	add_child(_back)
	add_child(_root)
	finder.hud=self
	add_child(finder)
	_make_spots()
	for face in [_player_face, _county_face, _person_face]:
		face.visible = false
	_back.add_child(_player_face)
	_root.add_child(_county_face)  # 领地窗口、人物窗口里的头像在窗口上面
	_root.add_child(_person_face)
	_person_face.position = CHAR_FACE.position
	_person_face.size = CHAR_FACE.size
	_player_face.position = PORTRAIT.position
	_player_face.size = PORTRAIT.size
	_county_face.position = PANEL_FACE.position
	_county_face.size = PANEL_FACE.size


func _process(delta: float) -> void:
	if window.get("kind", "") == "court" and window.tab == 0:
		var tick := Time.get_ticks_msec() / 160
		if tick != _ember_tick:
			_ember_tick = tick
			_root.queue_redraw()
	if _toast_time > 0.0:
		_toast_time -= delta
		_root.queue_redraw()
	if not _notes.is_empty():
		for n in _notes:
			n[1] -= delta
		_notes = _notes.filter(func(n: Array) -> bool: return n[1] > 0.0)
		_root.queue_redraw()


## 右边加一条消息 (别国的国王死了这类事), 12 秒后消失
func notify(text: String) -> void:
	_notes.push_front([text, 12.0])
	if _notes.size() > 6:
		_notes.resize(6)
	_root.queue_redraw()


## 正中间跳一个窗口 (你的国王死了、你的孩子出生)。窗口开着时点不到别的地方; 已经开着一个就排队
func show_popup(data: Dictionary) -> void:
	if not popup.is_empty():
		_popup_queue.append(data)
		return
	if not data.get("decided",false) and (data.kind in ["game_over","vassal_over"] or data.get("over",false)) and me()!=null and not world.is_landed(me()):
		var q:=world.service.kin(me())
		if q!=null and world.service.camp(q).is_empty():
			var at:=world.service.road(q,data.get("at",""))
			var end:=data.duplicate()
			end.decided=true
			data={"kind":"ask","must_decide":true,"icon":"banner","title":"家族何去何从","lines":["家族失去了最后一块领地。",q.name+"可以带家人在"+world.by_id[at].name+"扎营。","沿途接委托，求取官职，或重新获封。"],"yes":"带家人流浪","no":"结束本局","on_yes":_take_road.bind(q,at,end),"on_no":show_popup.bind(end)}
	popup = data
	_spot(Rect2(0, 0, 1920, 1080), "", Callable(), _popup_spots)
	if data.kind == "menu":
		_make_menu(data)
		redraw()
		return
	if data.kind == "rules":
		_make_rules()
		redraw()
		return
	if data.kind == "ask":
		_spot(ASK_BUTTONS[0], data.get("yes_tip", ""), _answer.bind(true), _popup_spots)
		_spot(ASK_BUTTONS[1], data.get("no_tip", ""), _answer.bind(false), _popup_spots)
		redraw()
		return
	if data.kind == "info":
		_spot(POPUP_BUTTON, "", close_popup, _popup_spots)
		redraw()
		return
	if data.kind == "story":
		_make_story_popup(data)
		redraw()
		return
	if data.kind == "house_name":
		_add_name_edit()
		name_edit.text = world.house_name(data.house)
		redraw()
		return
	if data.kind == "rite_name":
		_add_name_edit()
		name_edit.text = Rites.rite_name(data.rite)
		redraw()
		return
	if data.kind == "lineage":
		LineagePanel.bind_page(self)
		redraw()
		return
	var e: Dictionary = data.event
	if data.kind == "birth":
		_make_birth_popup(data)
		redraw()
		return
	if data.kind in ["succession","vassal_succession"] and LineagePanel.available(self,e):
		data.choose_kin = true
		_spot(ASK_BUTTONS[0],"跟随继承人",close_popup,_popup_spots)
		_spot(ASK_BUTTONS[1],"查看其他族人，头衔归属不变",_choose_kin,_popup_spots)
	else:
		_spot(POPUP_BUTTON, "", close_popup, _popup_spots)
	for i in 2:
		var who: Person = world.people[e.dead if i == 0 else e.get("heir", e.get("to", e.dead))]
		_popup_portrait(who, POPUP.position + (Vector2(40, 120) if i == 0 else Vector2(POPUP.size.x - 160, 120)), i == 0)
	redraw()


func _popup_portrait(p: Person, pos: Vector2, dim := false) -> void:
	var tex := PortraitView.new()
	tex.position = pos
	tex.size = Vector2(Portrait.W, Portrait.H)
	tex.show_person(p, clock.day, in_field(p))
	if dim:
		tex.modulate = Color(0.6, 0.6, 0.6)
	_root.add_child(tex)
	_popup_faces.append(tex)


func _choose_kin() -> void:
	# 先处理与合法继承人有关的已排队事件，再让玩家改换身份。
	world.lineage.choice.browse = true
	popup.choose_kin = false
	close_popup()


func _clear_popup() -> void:
	popup = {}
	name_edit = null
	for s in _popup_spots + _popup_faces:
		if _hover_spot == s:
			_hover_spot = null
		s.queue_free()
	_popup_spots.clear()
	_popup_faces.clear()


func close_popup() -> void:
	if popup.is_empty():
		return
	if popup.kind == "story" and not popup.get("done", false):
		_pick_story(world.story.first_ok(popup.story))  # 事件一定要选一个办法 (程序里直接关的, 当作选第一个能选的)
		return
	var game_over: bool = popup.kind in ["game_over", "vassal_over"] or popup.get("over", false)
	if popup.kind == "menu":
		clock.paused = popup.was_paused
	if game_over and world.rules.ironman == "on":
		popup = {}
		new_game_requested.emit()  # 铁人模式: 家族没了只能重新开一局
		return
	if popup.get("choose_kin",false) or popup.kind == "lineage":
		HeirPaths.finish(world)
	_clear_popup()
	if game_over:
		# 家族绝嗣 (或者没地了): 游戏结束, 可以换一个人接着玩
		player = ""
		player_id = ""
		world.player = ""
		_popup_queue.clear()
		close_person()
		toast("在地图上点一块领地, 换一个人接着玩")
	if not _popup_queue.is_empty():
		show_popup(_popup_queue.pop_front())
	elif world.lineage.get("choice",{}).get("browse",false):
		LineagePanel.resume(self)
	elif window.get("kind") == "wards":
		refresh_wards()
	elif window.get("kind") == "grand":
		refresh_grand()
	elif window.get("kind") == "acts" and player_id != "":
		_open_acts()
	redraw()


## 你的孩子出生了: 孩子的头像, 几个名字按钮 (点一个就用这个名字; 回车用第一个)
func _make_birth_popup(data: Dictionary) -> void:
	var baby: Person = world.people[data.child]
	_popup_portrait(baby, BIRTH.position + Vector2(40, 110))
	for i in data.names.size():
		_spot(_name_rect(i), "就叫%s" % data.names[i], _pick_name.bind(data.names[i]), _popup_spots)
	_add_name_edit()


## 自己写名字的框: 打字 (中文用输入法) 再按回车, 或者点「就叫这个」; 什么都不写按回车就用第一个
func _add_name_edit() -> void:
	var edit := LineEdit.new()
	edit.position = NAME_EDIT.position
	edit.size = NAME_EDIT.size
	edit.max_length = NAME_MAX
	edit.add_theme_font_override("font", Look.font("sans"))
	edit.add_theme_font_size_override("font_size", 22)
	edit.add_theme_color_override("font_color", Look.TEXT)
	edit.add_theme_color_override("font_placeholder_color", Look.TEXT_DIM)
	edit.add_theme_color_override("caret_color", Look.GOLD)
	for state in ["normal", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.105, 0.12)
		box.border_color = Look.GOLD if state == "focus" else Look.GOLD_DIM
		box.set_border_width_all(2)
		box.set_content_margin_all(10)
		edit.add_theme_stylebox_override(state, box)
	edit.text_submitted.connect(_pick_typed)
	_root.add_child(edit)
	_popup_faces.append(edit)
	name_edit = edit
	_spot(NAME_OK, "用框里写的名字", func() -> void: _pick_typed(edit.text), _popup_spots)
	edit.grab_focus.call_deferred()


func _name_rect(i: int) -> Rect2:
	return Rect2(BIRTH.position + Vector2(40 + (i % 3) * (NAME_BUTTON.x + 15), 330 + (i / 3) * (NAME_BUTTON.y + 12)), NAME_BUTTON)


## 用玩家自己写的名字 (前后的空格去掉; 什么都没写就用第一个)
func _pick_typed(text: String) -> void:
	var n := text.strip_edges()
	if popup.is_empty():
		return
	if popup.kind == "house_name":
		if n != "":
			world.houses[popup.house].name = n
		close_popup()
		refresh_person()
		return
	if popup.kind == "rite_name":
		world.church.rename(popup.rite, n)
		close_popup()
		refresh_person()
		if window.get("kind", "") == "faith":
			_open_window("faith")
		return
	if popup.kind != "birth":
		return
	_pick_name(n if n != "" else popup.names[0])


## 孩子起名可以挑的: 现在的名字 (史料里的或者随机的) 在第一个, 再是长辈的名字 (中世纪常用) 和几个当时当地的名字
func birth_names(baby: Person) -> Array:
	var list := [baby.name]
	var elders := [baby.father, world.people[baby.father].father if world.people.has(baby.father) else ""] if not baby.female \
			else [baby.mother, world.people[baby.mother].mother if world.people.has(baby.mother) else ""]
	for id in elders:
		if id != "" and world.people.has(id) and not list.has(world.people[id].name):
			list.append(world.people[id].name)
	var tries := 0
	while list.size() < 6 and tries < 30:
		tries += 1
		var n := world.random_name(world.rng, baby.culture, baby.female)
		if not list.has(n):
			list.append(n)
	return list


func _pick_name(n: String) -> void:
	var baby: Person = world.people[popup.child]
	baby.name = n
	close_popup()


func redraw() -> void:
	_sync_faces()
	_update_war_icons()
	_update_alerts()
	_root.queue_redraw()


# ---- 提醒 (照三代的「重要事项」: 屏幕上方一排小图标, 点一下就去处理) ----

## 现在该提醒玩家的事
func alerts_now() -> Array:
	var m := me()
	var out := []
	if m == null or not m.alive:
		return out
	var day := clock.day
	var outbreak := world.memory.health.alert(m)
	if not outbreak.is_empty():
		out.append({"kind":"health","icon":"herbs","color":Look.RED,"count":outbreak.count,"tip":outbreak.tip,
			"click":_open_window.bind("campaign",int(outbreak.tab),{"book":"health","detail":""})})
	if not World.Dispute.current(world,m).is_empty():
		out.append({"kind":"inheritance","icon":"crown","color":Look.RED,"count":1,"tip":"王位继承受到质疑，前往继嗣页处理","click":_open_dynasty_window.bind(5)})
	if not world.regency.current(m).is_empty():
		out.append({"kind":"regency","icon":"crown","color":Look.GOLD,"count":1,
			"tip":"查看摄政与交权进度","click":_open_window.bind("wards",3)})
	if world.hall.halls.has(m.realm):
		var pending: int = world.hall.halls[m.realm].cases.size()
		if pending > 0:
			out.append({"kind": "petition", "icon": "throne", "color": Look.GOLD, "count": pending,
					"tip": "还有 %d 件请愿待裁决" % pending, "click": _open_court_window})
	var family: Array = world.house_members(m.house).duplicate() if m.house != "" else []
	if not family.has(m):
		family.append(m)
	var mine := family.filter(func(p: Person) -> bool: return p.alive and world.is_player_court(p))
	# 孩子没有老师 (三代原版有这个提醒)
	var kids := mine.filter(func(p: Person) -> bool: return p.age(day) >= 6 and p.hostage_of == "" and not p.adult(day) and p.guardian == "" and world.household.tutor_for(p) == null)
	if not kids.is_empty():
		out.append({"kind": "teacher", "icon": "book", "color": Look.GOLD, "count": kids.size(),
				"tip": "孩子没有老师: %s" % _names(kids),
				"click": func() -> void:
					show_person(kids[0].id)
					_open_teacher()})
	# 家里有成年人没结婚
	var single := mine.filter(func(p: Person) -> bool:
		return p.adult(day) and not p.married() and p.betrothed == "" and p.prisoner_of == "" and p.age(day) <= (40 if p.female else 60))
	if not single.is_empty():
		out.append({"kind": "marry", "icon": "rings", "color": Look.GOLD, "count": single.size(),
				"tip": "家里有成年人没结婚: %s" % _names(single),
				"click": func() -> void:
					show_person(single[0].id)
					_open_match()})
	# 生活方式: 还没挑重点、有技能能学 (第 12 块)
	if not Lifestyle.off and m.adult(day):
		if m.way == "":
			out.append({"kind": "way", "icon": "candle", "color": Look.GOLD, "count": 1, "tip": "还没挑生活重点", "click": _open_life_window})
		var pts := Lifestyle.total_points(m)
		if pts > 0:
			out.append({"kind": "perk", "icon": "book", "color": Look.GREEN, "count": pts, "tip": "能学 %d 项技能" % pts, "click": _open_life_window})
	# 你是文化首领, 还没挑学哪样发明 (第 14 块)
	if not Cultures.off and world.cultures.all.has(m.culture) and world.cultures.all[m.culture].focus == "" and world.cultures.head_of(m.culture) == m and not world.cultures.learnable(m.culture).is_empty():
		out.append({"kind": "invent", "icon": "anvil", "color": Look.GOLD, "count": 1, "tip": "%s还没挑专心学哪样发明" % m.culture_name(), "click": _open_culture_window.bind(1)})
	# 你是王朝长, 名望够学一样传承 (第 16 块)
	var dyn := world.dynasties
	if not Dynasties.off and dyn.is_dynasty_head(m) and Dynasties.TRACKS.keys().any(func(t: String) -> bool: return dyn.learn_problem(m, t) == ""):
		out.append({"kind": "legacy", "icon": "tree", "color": Look.GREEN, "count": 1, "tip": "能学一样传承", "click": _open_dynasty_window.bind(1)})
	# 直辖领地超过上限
	var inc := world.income(m)
	if inc.domain > inc.limit:
		out.append({"kind": "domain", "icon": "tower", "color": Look.RED, "count": inc.domain - inc.limit,
				"tip": "直辖领地 %d 块, 上限 %d 块\n超过的不出钱、不出兵" % [inc.domain, inc.limit],
				"click": _open_realm_window})
	# 打仗: 战争分数到了, 能逼对方答应了
	for war in world.warfare.wars_of(m.id):
		var lead_side: int = 1 if war.attacker == m.id else (-1 if war.defender == m.id else 0)
		if lead_side != 0 and world.warfare.score(war).total * lead_side >= 100.0:
			out.append({"kind": "enforce", "icon": "crown", "color": Look.GREEN, "count": 1,
					"tip": "%s: 可以逼对方答应了" % _war_title(war),
					"click": _open_war.bind(int(war.id))})
			break
	# 阴谋: 机会攒够了能动手; 有人在暗害你 (发现了)
	for sc in world.intrigue.schemes_of(m.id):
		if sc.kind in Schemes.HOSTILE and int(sc.advantages) >= Schemes.READY:
			out.append({"kind": "scheme_ready", "icon": Schemes.ICONS[sc.kind], "color": Look.GREEN, "count": 1,
					"tip": "%s: 可以动手了 (成功率 %d%%)" % [Schemes.title(sc.kind, world.people[sc.target].name), int(world.intrigue.success(sc).total)],
					"click": _open_scheme.bind(int(sc.id))})
			break
	var plots := world.intrigue.known_against(m.id)
	if not plots.is_empty():
		out.append({"kind": "plot", "icon": "p_dagger", "color": Look.RED, "count": plots.size(),
				"tip": "有人在密谋害你: %s" % "、".join(plots.map(func(x: Dictionary) -> String: return world.people[x.owner].name)),
				"click": _open_schemes_window})
	# 派系快闹事了 (你是国王)
	if m.realm != "":
		var hot := world.factions.against(m.realm).filter(func(f: Dictionary) -> bool: return float(f.discontent) >= 30.0 and world.factions.power(f) >= world.factions.need(f))
		if not hot.is_empty():
			out.append({"kind": "faction", "icon": "torch", "color": Look.RED, "count": hot.size(),
					"tip": "派系快闹事了: %s" % "、".join(hot.map(func(f: Dictionary) -> String: return "%s (不满 %d%%)" % [world.factions.label(f), int(f.discontent)])),
					"click": _open_faction.bind(int(hot[0].id))})
	# 决议: 能建立 (篡夺) 的头衔、能做的特别决议 (照三代的「可以建立头衔」提醒); 一天只算一次
	if _dec_day != day:
		_dec_day = day
		_dec_ready = Decisions.list_for(world, m).filter(func(r: Dictionary) -> bool: return r.ok and not (String(r.id).get_slice(":", 0) in ["coping", "trip", "blot", "life", "branch"]))  # 朝圣、大祭、技能带的决议随时能做, 不提醒
	if not _dec_ready.is_empty():
		out.append({"kind": "decision", "icon": "crown", "color": Look.GREEN, "count": _dec_ready.size(),
				"tip": "能做的决议: %s" % "、".join(_dec_ready.map(func(r: Dictionary) -> String: return r.name)),
				"click": _open_decisions})
	# 有闲钱、有地方没在盖东西 (第 15 块); 一天只算一次
	if _build_day != day:
		_build_day = day
		_build_ready = _idle_places(m)
	if not _build_ready.is_empty():
		out.append({"kind": "build", "icon": "anvil", "color": Look.GOLD, "count": _build_ready.size(),
				"tip": "能盖东西的地: %s" % "、".join(_build_ready.map(func(c: Dictionary) -> String: return c.name)),
				"click": func() -> void: _open_land(_build_ready[0].id)})
	# 正在办的、去的活动; 压力大又能办活动 (第 18 块)
	var act := world.activities.current(m)
	if not act.is_empty():
		out.append({"kind": "act", "icon": Activities.KINDS[act.kind].icon, "color": Look.GOLD, "count": 1, "tip": _act_line(m, act), "click": _open_acts})
	elif m.stress >= Person.STRESS_PER_LEVEL * 0.6:
		var can := world.activities.kinds(m).filter(func(k: String) -> bool: return k != "pilgrim" and world.activities.problem(m, k) == "" and m.gold >= world.activities.cost(m, k, "", 0))
		if not can.is_empty():
			out.append({"kind": "relax", "icon": "chalice", "color": Look.GREEN, "count": 1, "tip": "压力 %d, 能办: %s" % [int(m.stress), "、".join(can.map(func(k: String) -> String: return Activities.KINDS[k].name))], "click": _open_acts})
	# 压力到了一档, 有排解压力的决议能做
	if m.stress >= Person.STRESS_PER_LEVEL:
		var cope := Decisions.list_for(world, m).filter(func(r: Dictionary) -> bool: return r.ok and String(r.id).begins_with("coping:")) if not m.coping().is_empty() else []
		if not cope.is_empty():
			out.append({"kind": "cope", "icon": "candle", "color": Look.RED, "count": 1,
					"tip": "压力 %d, 可以「%s」" % [int(m.stress), cope[0].name], "click": _open_decisions})
	# 议会有空位子 (第 9 块)
	if world.council.key_of(m) != "":
		var empty := []
		for seat in Councils.SEATS:
			if world.council.member(m, seat) == null:
				empty.append(world.council.seat_name(m, seat))
		if not empty.is_empty():
			out.append({"kind": "council", "icon": "council", "color": Look.GOLD, "count": empty.size(),
					"tip": "议会有空位子: %s" % "、".join(empty), "click": _open_council_window})
	# 有人关在你的大牢里
	var held := world.living.values().filter(func(p: Person) -> bool: return p.alive and p.prisoner_of == m.id)
	if not held.is_empty():
		out.append({"kind": "prison", "icon": "helmet", "color": Look.TEXT, "count": held.size(),
				"tip": "关在你大牢里的人: %s" % _names(held),
				"click": func() -> void:
					show_person(held[0].id)
					_open_actions()})
	return out


func _names(list: Array) -> String:
	var shown := list.slice(0, 6).map(func(p: Person) -> String: return p.name)
	return "、".join(shown) + (" 等 %d 人" % list.size() if list.size() > 6 else "")


func _alert_rect(i: int, n: int) -> Rect2:
	# 常见的三五项显示名称，事项很多时让出战争图标的位置。
	var right := minf(1210.0, WAR_ICON_X + 22.0 - _war_spots.size() * WAR_ICON_GAP)
	var space := maxf(320.0, right - 576.0)
	var gap := minf(104.0, floorf(space / maxi(1, n)))
	var start := minf(960.0 - n * gap * 0.5, right - n * gap)
	return Rect2(start + i * gap, 5, gap - 3, 48)


func _update_alerts() -> void:
	alerts = alerts_now()
	var key := ",".join(alerts.map(func(a: Dictionary) -> String: return "%s%d" % [a.kind, a.count]))
	key += "|%d" % _war_spots.size()
	if key != _alert_key:
		_alert_key = key
		for s in _alert_spots:
			if _hover_spot == s:
				_hover_spot = null
			s.queue_free()
		_alert_spots.clear()
		for i in alerts.size():
			_spot(_alert_rect(i, alerts.size()), "", _alert_click.bind(alerts[i].kind), _alert_spots)
	for i in mini(alerts.size(), _alert_spots.size()):
		_alert_spots[i].tooltip_text = alerts[i].tip


func _alert_click(kind: String) -> void:
	for a in alerts:
		if a.kind == kind:
			a.click.call()
			return


## 读取当前出征名单。候选将领和未出征的骑士保持平日装束。
func in_field(p: Person) -> bool:
	if world == null or world.warfare == null or p == null or not p.alive or not p.adult(clock.day) or p.prisoner_of != "":
		return false
	var armies := world.warfare.armies.values()
	for a: Dictionary in armies:
		if a.get("commander","") == p.id:
			return true
	if p.realm == "" and world.troops != null and not world.troops.off:
		for a: Dictionary in armies:
			for owner in world.troops.owners(a):
				if world.troops.is_knight(world.people[owner],p):
					return true
	return false


## 只有 56 像素宽的缩略图保留静态，避免缩小以后跳动
func face(p: Person) -> Texture2D:
	# 临时编号只在一张名单里有效，不把候选人头像留在全局缓存里。
	if p.id.begins_with(World.PREVIEW_PREFIX):
		return ImageTexture.create_from_image(Portrait.make(p.looks(clock.day)))
	var armored := in_field(p)
	var key := [p.id, p.age(clock.day), p.portrait_year(clock.day), p.rank, p.culture, p.has_trait("blind"), p.has_trait("beardless_eunuch"), armored]
	if not _faces.has(key):
		if _faces.size() >= 512:
			_faces.erase(_faces.keys()[0])
		var appearance := p.looks(clock.day)
		appearance.armed = armored
		_faces[key] = ImageTexture.create_from_image(Portrait.make(appearance))
	return _faces[key]


## 头像跟着玩家、开着的窗口换 (左边窗口开着时盖住左下角的头像, 跟三代一样)
func _sync_faces() -> void:
	sync_player()
	# 名单头像是独立节点，绘制顺序在弹窗之后。弹窗打开时让出位置。
	for portrait in _window_faces:
		portrait.visible = popup.is_empty()
	if _rules_spot:
		_rules_spot.visible = player_id == ""
	for spot in _vocation_spots:
		spot.visible = player_id==""
	if _camp_spot:
		_camp_spot.visible = player_id=="" and county>0
		_shop_spot.visible = _camp_spot.visible
		_founder_spot.visible = _camp_spot.visible
		_fuji_spot.visible = _camp_spot.visible and world.orient.jp.province(world.county_at(county).id) and world.living.has("jp_yoshifusa")
		_bitchu_spot.visible = _fuji_spot.visible and world.living.has("jp_yasunori")
		_ariwara_spot.visible = _fuji_spot.visible and world.living.has("jp_yukihira")
	_player_face.visible = player_id != "" and county == 0 and person_id == ""
	if _player_face.visible:
		_player_face.show_person(me(), clock.day, in_field(me()))
	_county_face.visible = county != 0
	if _county_face.visible:
		var holder: Person = world.people[world.county_at(county).lord]
		_county_face.show_person(holder, clock.day, in_field(holder))
	_update_resource_tips()
	if player_id != "" and _stress_spot:
		var me := me()
		_stress_spot.tooltip_text = "压力 %d (第 %d 档)" % [int(me.stress), me.stress_level()]
	_person_face.visible = person_id != ""
	if _person_face.visible:
		_person_face.show_person(world.people[person_id], clock.day, in_field(world.people[person_id]))


## 右上角资源的说明: 每一项是怎么来的
func _update_resource_tips() -> void:
	if _res_spots.size() < RESOURCES.size():
		return
	var m := me()
	for i in RESOURCES.size():
		var r: Array = RESOURCES[i]
		var tip := "%s\n%s" % [r[2], r[3]]
		if m != null:
			var inc := world.income(m)
			match i:
				0:
					tip += "\n\n现在 %d 金币, 每月 %+.1f:\n  直辖领地 %d 块 (上限 %d) +%.1f\n  封臣交上来 +%.1f" % [int(m.gold), inc.gold, inc.active, inc.limit, inc.own_gold, inc.from_gold]
					if inc.paid_gold > 0.0:
						tip += "\n  交给上面 (%s) -%.1f" % [Feudal.basis(world, m), inc.paid_gold]
					if inc.wages > 0.0:
						tip += "\n  宫廷的工资 -%.1f" % inc.wages
					if inc.splendor > 0.0:
						tip += "\n  宫廷排场 -%.2f" % inc.splendor
					if inc.guard > 0.0:
						tip += "\n  常备兵 -%.1f" % inc.guard
				1:
					var fame := world.prestige_gain(m)
					tip += "\n\n" + _parts_text("每月 %+.1f" % fame.total, fame.parts, true)
				2:
					var g := world.faith.piety_gain(m)
					tip += "\n\n" + _parts_text("每月 %+.1f" % g.total, g.parts, true)
				3:
					var dy := world.dynasties
					if m.house != "":
						var gain := dy.gain_parts(dy.dyn_of(m.house))
						tip += "\n\n" + _parts_text("%s每月 %+.1f" % [dy.dyn_name(dy.dyn_of(m.house)), gain.total], _short_parts(gain.parts), true)
				4:
					tip += "\n\n常备兵和雇佣兵 %d 人" % int(world.troops.men_with({"owner": m.id})) if world.troops.men_with({"owner": m.id}) >= 1.0 else ""
					tip += "\n\n直辖领地 %d 人, 封臣交上来 %d 人%s" % [inc.own_levy, inc.from_levy, ("\n交给上面 %d 人" % inc.paid_levy) if inc.paid_levy > 0 else ""]
				5:
					tip += "\n\n现在 %d 块, 最多 %d 块" % [inc.domain, inc.limit]
		_res_spots[i].tooltip_text = tip


## 太长的只列前面大的几样, 剩下的合成一行
func _short_parts(parts: Array, most := 12) -> Array:
	var list := parts.duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if list.size() <= most:
		return list
	var rest := 0.0
	for x in list.slice(most - 1):
		rest += x[1]
	return list.slice(0, most - 1) + [["别的 %d 样" % (list.size() - most + 1), rest]]


func toast(text: String) -> void:
	_toast = text
	_toast_time = 3.0
	_root.queue_redraw()


func later(name: String, _block: int) -> void:
	toast("「%s」以后才有" % name)


func _show_county_view(tab: int) -> void:
	if county <= 0:
		return
	county_view = tab
	for button in _folio_tabs:
		button.visible = tab == 3
	var c := world.county_at(county)
	var areas := world.counties_in_duchy(world.duchy_of(c).id)
	county_page = maxi(0, areas.find(c)) / COUNTY_ROWS
	for button in _county_arrows:
		button.visible = tab == 1 and areas.size() > COUNTY_ROWS
	_root.queue_redraw()


func _choose_folio(page: int) -> void:
	if county<=0 or county_view!=3 or page<0 or page>=FOLIO_TABS.size():
		return
	county_folio = page
	_root.queue_redraw()


func _turn_county_page(delta: int) -> void:
	if county == 0 or county_view != 1:
		return
	var areas := world.counties_in_duchy(world.duchy_of(world.county_at(county)).id)
	var pages := ceili(float(areas.size()) / COUNTY_ROWS)
	county_page = posmod(county_page + delta, maxi(pages,1))
	_root.queue_redraw()


func show_county(index: int) -> void:
	if county == 0:
		county_view = 0
		county_folio = 0
	_drop_person()
	close_window()
	county = index
	map.set_focus_person(world.county_at(index).lord)
	show_help = false
	for s in _county_spots:
		s.visible = true
	_show_county_view(county_view)
	var mb := world.factions.mood_base(world.county_at(index))
	_mood_spot.tooltip_text = _parts_text("民心 %+d, 慢慢往 %+d 走" % [int(world.county_at(index).mood), int(mb.total)], mb.parts, false)
	redraw()


func close_county() -> void:
	county = 0
	if person_id == "":
		map.set_focus_person("")
	for s in _county_spots:
		s.visible = false
	redraw()


## 打开人物窗口 (领地窗口会关上, 跟三代一样左边只有一个窗口)
func show_person(id: String) -> void:
	county = 0
	for s in _county_spots:
		s.visible = false
	_drop_person()
	close_window()  # 说亲、教育的窗口是跟着人的, 换人就关上
	person_id = id
	map.set_focus_person(id if world.is_landed(world.people[id]) else "")
	show_help = false
	_make_person_spots()
	redraw()


func close_person() -> void:
	_drop_person()
	close_window()
	if county == 0:
		map.set_focus_person("")
	redraw()


## 人物窗口开着时, 时间走了 (有人出生、结婚、去世) 就重做一遍能点的地方。
## 说亲、教育的窗口开着就先不动 (不然名单一直在变), 关上以后再点开就是新的
func refresh_person() -> void:
	if person_id != "" and world.people.has(person_id) and window.is_empty():
		show_person(person_id)


func _drop_person() -> void:
	person_id = ""
	for f in _family_faces:
		f.queue_free()
	_family_faces.clear()
	_family.clear()
	for s in _person_spots:
		s.queue_free()
		if _hover_spot == s:
			_hover_spot = null
	_person_spots.clear()


func set_map_hover(index: int) -> void:
	hover_index = index
	_root.queue_redraw()


## 选一个人来玩 (国王或者封臣)
func set_player(id: String) -> void:
	player_id = id
	world.player = id
	if world.living.has(id):
		world.regency.check(world.people[id],[])
	world.wards.prune()
	sync_player()
	redraw()


## 玩家这个人, 还没选是 null
func me() -> Person:
	return world.people.get(player_id) if player_id != "" else null


## 玩家所在的国家跟着变 (封臣的国王换了、国家合并……)
func sync_player() -> void:
	player = world.realm_of_person(me()) if player_id != "" and world.people.has(player_id) else ""
	world.player = player_id


# ---- 能点的地方 (看不见的方块, 管鼠标指着的说明和点击) ----

func _spot(rect: Rect2, tip: String, click: Callable, group := _spots) -> Spot:
	var s := Spot.new()
	s.hud = self
	s.position = rect.position
	s.size = rect.size
	s.tooltip_text = tip
	s.on_click = click
	_root.add_child(s)
	group.append(s)
	return s


const SECTIONS := ["realm", "army", "court", "council", "schemes", "factions", "life", "faith", "culture", "dynasty", "decisions", "acts"]


static func layer_rect(i: int) -> Rect2:
	var center: Vector2 = MODE_BIG if i == 0 else MODE_SMALL[i - 1]
	return Rect2(center - Vector2(31, 29), Vector2(62, 58))


static func section_rect(i: int) -> Rect2:
	return Rect2(RIGHT_MENU.position.x + 4, RIGHT_MENU_Y[i] - 25, RIGHT_MENU.size.x - 6, 50)


func open_section(i: int) -> void:
	if not popup.is_empty() or i < 0 or i >= SECTIONS.size():
		return
	if window.get("kind", "") == SECTIONS[i]:
		close_window()
		redraw()
		return
	var actions := [_open_realm_window, _open_army_window, _open_court_window, _open_council_window,
			_open_schemes_window, _open_factions_window, _open_life_window, _open_faith_window,
			_open_culture_window, _open_dynasty_window, _open_decisions, _open_acts]
	actions[i].call()


func _make_spots() -> void:
	# 右上角
	_spot(TOP_BAR, "", Callable())
	for i in RESOURCES.size():
		var r: Array = RESOURCES[i]
		var x: float = TOP_SLOTS[i]
		var w: float = (TOP_SLOTS[i + 1] if i + 1 < TOP_SLOTS.size() else TOP_BAR.end.x) - x
		_res_spots.append(_spot(Rect2(x, 0, w - 4, TOP_BAR.size.y), "%s\n%s" % [r[2], r[3]], Callable()))
	# 右边一列
	_spot(RIGHT_MENU, "", Callable())
	for i in MENU.size():
		var key := "    F%d" % (i + 2) if i < 10 else ""
		_spot(section_rect(i), MENU[i][2] + key, open_section.bind(i))
	# 左下角
	_spot(PORTRAIT, "你的人物窗口", _open_player)
	_rules_spot = _spot(RULES_BUTTON, "开局设置", open_rules)
	_vocation_spots=[_spot(ABBEY_BUTTON,"执掌坎特伯雷教座",_start_clergy.bind("canterbury")),_spot(ROME_BUTTON,"执掌罗马教座，从坎特伯雷联络各地主教",_start_clergy.bind("rome"))]
	_fuji_spot=_spot(FUJI_BUTTON,"从平安京的摄政之家开始",_start_fujiwara)
	_bitchu_spot=_spot(BITCHU_BUTTON,"从备中国司藤原保则开始",_start_province.bind("jp_yasunori"))
	_ariwara_spot=_spot(ARIWARA_BUTTON,"从在原行平和弟弟业平开始",_start_province.bind("jp_yukihira"))
	_shop_spot=_spot(SHOP_BUTTON,"在此开商号，参与市议会选举",_start_merchant)
	_founder_spot=_spot(FOUNDER_BUTTON,"在此自建人物，设计相貌、家徽与家人",_start_founder)
	_camp_spot=_spot(CAMP_BUTTON,"在选中的郡扎营，从委托起家",_start_camp)
	var squares := [["生活重点", 12], ["信仰", 13], ["文化", 14]]
	for i in 3:
		_spot(Rect2(0, LEFT_SQUARES_Y[i] - 20, 45, 40), "你的" + squares[i][0], [_open_life_window, _open_faith_window, _open_culture_window][i])
	_spot(Rect2(5, 983, 54, 92), "在地图上看你的地", _focus_player)
	var bottom := [["家族", 3], ["压力", 2], ["召集军队", 6], ["决议", 8], ["活动", 18]]
	for i in 5:
		var c: Vector2 = BOTTOM_ROW[i][0]
		var r: float = BOTTOM_ROW[i][1]
		if i == 1:
			_stress_spot = _spot(Rect2(c - Vector2(r, r), Vector2(r * 2 + 62, r * 2)), "压力", _open_player)
		elif i == 2:
			_spot(Rect2(c - Vector2(r, r), Vector2(r, r) * 2), "召集军队", _open_army_window)
		elif i == 3:
			_spot(Rect2(c - Vector2(r, r), Vector2(r, r) * 2), "决议", _open_decisions)
		elif i == 4:
			_spot(Rect2(c - Vector2(r, r), Vector2(r, r) * 2), "活动", _open_acts)
		else:
			_spot(Rect2(c - Vector2(r, r), Vector2(r, r) * 2), bottom[i][0], _open_dynasty_window.bind(2))
	# 右下角: 日期和速度
	_spot(DATE_BAR, "", Callable())
	_spot(Rect2(1330, 1042, 34, 36), "菜单", _menu)
	_spot(Rect2(1368, 1042, 34, 36), "操作说明 (F1)", _toggle_help)
	_spot(Rect2(1410, 1040, 330, 40), "暂停 / 继续 (空格)", _toggle_pause)
	for i in 5:
		_spot(Rect2(SPEED_BOXES_X + i * 33, 1044, 31, 32),
				"速度 %d: 每秒 %s 天" % [i + 1, str(Clock.DAYS_PER_SECOND[i + 1])],
				_set_speed.bind(i + 1))
	# 右下角: 地图模式
	if world.atlas.sheets.size()>1:
		_spot(MAP_SHEETS,"切换地区，保留当前君主和日期",_turn_sheet)
	_spot(FIND_PLACE,"按地名或领主查找领地  Ctrl+F",find_place)
	_spot(CAMPAIGN_BOOK,"王朝纪事与各地事务",_book)
	_spot(MAP_MODES, "", Callable())
	for i in LAYERS.size():
		var name: String = MapView.MODE_NAMES[LAYERS[i]]
		_spot(layer_rect(i), ("法理" if i in [1, 2, 3] else "") + name + "地图", mode_requested.emit.bind(LAYERS[i]))
	# 左边的领地窗口 (开着的时候才有)
	_spot(SIDE_PANEL, "", Callable(), _county_spots)
	_spot(PANEL_FACE, "", _open_holder, _county_spots)
	_mood_spot = _spot(Rect2(390, 380, 140, 34), "民心", Callable(), _county_spots)
	_spot(Rect2(SIDE_PANEL.end.x - 52, 14, 38, 38), "关上 (Esc)", close_requested.emit, _county_spots)
	_spot(Rect2(40, 960, 480, 56), "", _play_this, _county_spots)
	_spot(Rect2(40, 890, 234, 50), "", _focus_holder, _county_spots)
	for i in COUNTY_VIEWS.size():
		_spot(COUNTY_VIEWS[i], "", _show_county_view.bind(i), _county_spots)
	for i in FOLIO_TABS.size():
		_folio_tabs.append(_spot(FOLIO_TABS[i], "", _choose_folio.bind(i), _county_spots))
	for i in COUNTY_PAGES.size():
		_county_arrows.append(_spot(COUNTY_PAGES[i], "", _turn_county_page.bind(i*2-1), _county_spots))
	_spot(Rect2(286, 890, 234, 50), "", _open_county_land, _county_spots)
	for s in _county_spots:
		s.visible = false


func _focus_player() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	var mine := world.lands_of(me())
	if me().realm != "" or mine.is_empty():
		_focus_realm(player)
	else:
		_focus_counties(mine)


func _open_player() -> void:
	if player_id != "":
		show_person(player_id)


func _open_holder() -> void:
	if county:
		show_person(world.county_at(county).lord)


## 人物窗口里能指、能点的地方 (每个人的特点不一样, 打开时现做)
func _make_person_spots() -> void:
	var p: Person = world.people[person_id]
	var day := clock.day
	_spot(SIDE_PANEL, "", Callable(), _person_spots)
	_spot(Rect2(SIDE_PANEL.end.x - 52, 14, 38, 38), "关上 (Esc)", close_requested.emit, _person_spots)
	# 游戏里不写谁是史料里的、谁是随机生成的 (用户 2026-10-10 说的); 史料依据留在数据文件里
	var about := [p.name]
	if world.title_of(p) != "":
		about.append(world.title_of(p))
	about.append("%s, %s" % [p.culture_name(), world.house_name(p.house)])
	about.append("信%s, 虔诚 %d" % [Rites.rite_name(p.own_rite()), int(p.piety)] if p.realm != "" or world.is_landed(p) else "信" + Rites.rite_name(p.own_rite()))
	if p.way != "":
		about.append("重点是%s, 学会 %d 项技能" % [Lifestyle.WAYS[p.way].name, p.perks.size()])
	if p.celibate:
		about.append("守贞")
	if p.doom > 0 and (p.id == player_id or world.is_player_family(p)):
		about.append("活不过 %d 年 %d 月" % [GameDate.from_day(p.doom)[0], GameDate.from_day(p.doom)[1]])
	if p.real_father != "" and player_id != "" and (p.real_father == player_id or p.mother == player_id):
		about.append("其实是%s的孩子" % ("你" if p.real_father == player_id else world.people[p.real_father].name))
	_spot(CHAR_NAME, "\n".join(about), Callable(), _person_spots)
	if not p.alive:
		_spot(CHAR_HEALTH, "%s已经去世了" % p.name, Callable(), _person_spots)
	else:
		var state := world.memory.health
		var text := _parts_text("健康 %s (%.1f)\n按目前健康，每月死亡风险约 %.2f%%" % [p.health_text(day), p.health(day), p.monthly_death_chance(day) * 100.0], p.health_parts(day), true)
		var sick := state.complaint(p)
		var watch := state.exposed(p)
		var action := Callable()
		if not sick.is_empty():
			text += "\n" + sick.text + "    预计" + GameDate.text(int(sick.until)) + "病愈"
		if not watch.is_empty():
			text += "\n" + world.by_id[watch.at].name + "正有疫情"
		if me() != null and (not sick.is_empty() or not watch.is_empty()) and world.memory.locations.roster(me()).has(p.id):
			text += "\n点击查看照护安排"
			action = _open_window.bind("campaign",1,{"book":"health","detail":p.id})
		_spot(CHAR_HEALTH, text, action, _person_spots)
	if p.realm != "":
		var al := world.allies(p.realm).map(func(r: String) -> String: return world.realm_name(r))
		var tyr := ("\n\n暴政 %d: 封臣对他好感 %d, 每月降 %.2f" % [int(p.tyranny), -int(p.tyranny / 2.0), Feudal.TYRANNY_DECAY]) if p.tyranny >= 1.0 else ""
		_spot(CHAR_ALLIES, ("同盟: %s" % "、".join(al) if not al.is_empty() else "还没有同盟") +
				"\n两个国王的近亲结了婚, 两国就是同盟" + tyr, Callable(), _person_spots)
	elif p.alive and _status_line(p) != "":
		_spot(CHAR_ALLIES, _status_tip(p), (show_person.bind(world.liege_of(p).id) if world.liege_of(p) != null else Callable()), _person_spots)
	if p.alive and (p.dread >= 1.0 or world.is_landed(p)) and p.pregnant.is_empty():
		_spot(CHAR_DREAD, _dread_tip(p), Callable(), _person_spots)
	var cope_n := p.coping().size()
	_spot(CHAR_STRESS, "压力 %d (第 %d 档, 最多 %d)\n每年降 %d%s%s\n每涨一档会崩溃一次, 第 2 档起健康变差" % [
			int(p.stress), p.stress_level(), int(Person.MAX_STRESS), int(Person.STRESS_DECAY * p.stress_decay()), " (冷静)" if p.has_trait("calm") else "",
			(", 排解压力的毛病再快 %d%%" % int(cope_n * Person.COPING_DECAY * 100)) if cope_n > 0 else ""],
			Callable(), _person_spots)
	var badges := _person_badges(p)
	for i in badges.size():
		var more := ""
		if badges[i] is String and badges[i] == "bastard":
			more = "\n照当地的习惯, 父亲认了, 能继承" if p.can_inherit() else "\n不能继承"
		_spot(_badge_rect(i), _trait_tip(badges[i]) + more, Callable(), _person_spots)
	for i in Traits.SKILLS.size():
		var sk: String = Traits.SKILLS[i]
		var info := Traits.skill_info(sk)
		_spot(_skill_rect(i), _parts_text("%s %d\n%s" % [info.name, p.skill(sk, day), info.desc], p.skill_parts(sk, day), false), Callable(), _person_spots)
	if player_id != "" and player_id != p.id:
		var o := p.opinion_of(me())
		_spot(MINOR_OPINION if p.realm != "" and not p.adult(day) else CHAR_OPINION, _parts_text("他对你的好感: %+d" % o.total, o.parts, false), Callable(), _person_spots)
	if p.alive and not p.adult(day):
		_spot(MINOR_SCHOOL if p.realm != "" else CHAR_HEIR, _school_tip(p), _open_teacher if _can_teach(p) else (show_person.bind(p.guardian) if p.guardian != "" else Callable()), _person_spots)
	if p.alive and p.realm != "":
		var law := Succession.realm_law(world, p.realm)
		var h := world.heir(p.realm, day)
		var tip := "%s: %s" % [Succession.NAMES[law], Succession.DESCS[law]]
		if h:
			tip = "继承人: %s\n%s" % [h.name, tip]
			_spot(CHAR_HEIR if p.adult(day) else MINOR_HEIR, tip, show_person.bind(h.id), _person_spots)
		else:
			_spot(CHAR_HEIR if p.adult(day) else MINOR_HEIR, "没有能继承的男人, 他死了家族就丢了这个国家\n" + tip, Callable(), _person_spots)
	_make_family(p)
	var buttons := _person_buttons(p)
	for i in buttons.size():
		_spot(_button_rect(i, buttons.size()), buttons[i][3], buttons[i][2], _person_spots)


## 人物窗口下面一排按钮: [字, 图标, 点了做什么, 说明]
func _person_buttons(p: Person) -> Array:
	var list := []
	if p.realm != "":
		list.append(["国家", "banner", _focus_person_realm, "在地图上看整个%s" % world.realm_name(p.realm)])
	elif not world.lands_of(p).is_empty():
		list.append(["领地", "tower", _focus_person_realm, "在地图上看%s管的地" % p.name])
	if _can_arrange(p):
		var more := p.married()
		list.append(["再娶一个" if more else "说亲", "rings", _open_match,
				("爱尔兰古法准许再娶 (正妻加最多两个次妻)" if more else "给%s找对象" % p.name)])
	if p.id == player_id and world.faith.can_keep(p) == "" and p.prisoner_of == "":
		list.append(["纳妾", "rose", _open_window.bind("match", 0, {"concubine": true}), "最多 %d 个" % Faith.CONCUBINES])
	if _can_teach(p):
		list.append(["教育", "book", _open_teacher, "给%s选学什么、请老师" % p.name])
	list.append(["往事", "quill", _open_window.bind("bonds"), "生平、敌与友和书信"])
	if player_id == "" and p.alive and world.is_landed(p):
		list.append(["玩这个人", "crown", play_requested.emit.bind(p.id), "选%s来玩 (%s)" % [p.name, world.title_of(p)]])
	elif not _actions_for(p).is_empty():
		list.append(["互动", "decree", _open_actions, "对%s做事" % p.name])
	return list


## 人物窗口名字下面那一行 (不是国王的人): 关在大牢里、给谁当封臣、合同
func _status_line(p: Person) -> String:
	if p.prisoner_of != "" and world.people.has(p.prisoner_of):
		return "关在%s的%s" % [world.people[p.prisoner_of].name, "地牢里" if p.dungeon else "大牢里 (软禁)"]
	if p.hostage_of != "" and world.realms.has(p.hostage_of):
		return "在%s当人质" % world.realm_name(p.hostage_of)
	if p.guest_until > 0:
		return "在%s做客" % (world.realm_name(p.court.substr(2)) if p.court.begins_with("r:") and world.realms.has(p.court.substr(2)) else "你这里")
	if not p.journey.is_empty():
		return _journey_line(p)
	var l := world.liege_of(p)
	if l != null:
		return "效忠%s, %s" % [l.name, Feudal.basis(world, p)]
	return ""


## 出门在外的人: 去哪、还要几天
func _journey_line(p: Person) -> String:
	var j := p.journey
	if not j.has("act"):
		return "在去%s朝圣的路上" % Church.PLACES[j.to].name  # 旧存档
	var days := world.activities.remaining(p)
	if j.back:
		return "在回家的路上, 还要 %d 天" % days
	var where: String = Church.PLACES[j.to].name if j.kind == "pilgrim" else world.by_id[j.to].name
	var what: String = {"progress": "巡游", "tourney": "参加比武", "wedding": "赴婚礼", "feast": "赴宴", "hunt": "打猎", "pilgrim": "朝圣", "blot": "办大祭", "fair": "参加大会", "inspect": "巡查", "sights": "看名胜", "peers": "见小伙伴", "study": "进修"}[j.kind]
	return "在去%s%s的路上, 还要 %d 天" % [where, what, days] if not j.path.is_empty() else "在%s%s" % [where, what]


func _status_tip(p: Person) -> String:
	var lines := [_status_line(p)]
	if p.prisoner_of != "":
		lines.append("每个月有 %.1f%% 的机会逃跑%s" % [Feudal.escape_chance(p, clock.day) * 100.0, "; 地牢伤身体 (健康 %.1f)" % Person.DUNGEON_HEALTH if p.dungeon else ""])
	var l := world.liege_of(p)
	if l != null:
		var inc := world.income(p)
		lines.append(Feudal.kind_desc(world.vassal_kind(p)))
		lines.append("%s (每月交 %.1f 金币、%d 个兵)" % [Feudal.obligations(world, p), inc.paid_gold, inc.paid_levy])
	var crimes := Feudal.crime_text(p, clock.day)
	if crimes != "":
		lines.append("犯过的罪: %s" % crimes)
	return "\n".join(lines)


func _button_rect(i: int, n: int) -> Rect2:
	var w := (CHAR_BUTTON.size.x - (n - 1) * 12) / n
	return Rect2(CHAR_BUTTON.position.x + i * (w + 12), CHAR_BUTTON.position.y, w, CHAR_BUTTON.size.y)


## 能不能给这个人说亲: 归你管的人 (你自己, 你家族里没领地的人; 照三代), 活着、还能结婚、没订婚
func _can_arrange(p: Person) -> bool:
	return (player != "" or world.orient.jp.local(me())) and p.alive and world.is_player_court(p) and Marriage.free_to_marry(world, p) and p.betrothed == ""


func _can_teach(p: Person) -> bool:
	return player != "" and p.alive and p.hostage_of == "" and world.is_player_court(p) and p.age(clock.day) >= 6 and not p.adult(clock.day)


## 孩子上学的说明
func _school_tip(p: Person) -> String:
	var a := p.age(clock.day)
	var lines := []
	if a < 6:
		lines.append("%d 岁, 6 岁开始跟老师学" % a)
	else:
		lines.append("学%s, 学了 %d 年, 攒了 %.1f 分" % [Traits.track_name(p.focus), p.edu_years, p.edu_points])
		if p.guardian != "":
			var g: Person = world.people[p.guardian]
			lines.append("老师: %s (%s %d), 带着 %d 个学生" % [g.name, Traits.skill_info(p.focus).name, g.skill(p.focus, clock.day), world.wards_of(g)])
		else:
			lines.append("宫廷的老师%s在教" % world.household.tutor_for(p).name if world.household.tutor_for(p) != null else "没有老师, 自己学")
	if p.childhood() != "":
		var info := Traits.get_trait(p.childhood())
		lines.append("小时候的性格「%s」: 学%s合适" % [info.name, "、".join(info.focus.map(func(s: String) -> String: return Traits.skill_info(s).name))])
	return "\n".join(lines)


## 家人那一排: 父母、配偶、孩子、兄弟姐妹 (最多 8 个), 每个一张小头像, 点了看那个人
func _make_family(p: Person) -> void:
	var list := []
	for id in [p.father, p.mother, p.spouse] + p.secondary + p.concubines + [p.concubine_of, p.betrothed]:
		if id != "" and world.people.has(id):
			list.append(world.people[id])
	var guardian: String=world.lineage.get("adoptions",{}).get(p.id,{}).get("parent","")
	if world.people.has(guardian) and world.people[guardian] not in list:
		list.append(world.people[guardian])
	for id in world.lineage.get("families",{}).get(p.id,[]):
		if world.people.has(id) and world.people[id] not in list:
			list.append(world.people[id])
	list.append_array(_known_lovers(p))
	list.append_array(_plain_friends(p))
	list.append_array(world.children_of(p))
	list.append_array(world.siblings_of(p))
	for i in mini(list.size(), FAMILY_MAX):
		var f: Person = list[i]
		_family.append(f.id)
		var r := _family_rect(i)
		var tex := TextureRect.new()
		tex.texture = face(f)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # 不然图不肯比原来小
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.position = r.position
		tex.size = r.size
		if not f.alive:
			tex.modulate = Color(0.55, 0.55, 0.55)
		_root.add_child(tex)
		_family_faces.append(tex)
		var state := ("%d 岁" % f.age(clock.day)) if f.alive else ("已故, 享年 %d 岁" % f.age(clock.day))
		_spot(r, "%s: %s (%s)" % [_tie(p, f), f.name, state], show_person.bind(f.id), _person_spots)
	if list.size() > FAMILY_MAX:
		var rest := list.slice(FAMILY_MAX).map(func(f: Person) -> String: return "%s: %s" % [_tie(p, f), f.name])
		_spot(Rect2(_family_rect(FAMILY_MAX - 1).end.x + 4, FAMILY_Y, 40, FAMILY_FACE.y), "还有:\n" + "\n".join(rest), Callable(), _person_spots)


## 不是亲戚的朋友 (亲戚已经在别处列了)
func _plain_friends(p: Person) -> Array:
	return world.lifestyle.friends_of(p).filter(func(q: Person) -> bool: return world.relation(p, q) == "")


func _tie(p: Person, q: Person) -> String:
	var r := world.relation(p, q)
	return p.bond(q.id) if r == "" else r


## 他的情人里你知道的: 你自己的、传出去的、有人告诉你的
func _known_lovers(p: Person) -> Array:
	return p.lovers.filter(func(id: String) -> bool:
		if player_id != "" and (p.id == player_id or id == player_id):
			return true
		return p.secrets.any(func(s: Dictionary) -> bool: return s.type == "lover" and s.target == id and (s.exposed or (player_id != "" and s.known.has(player_id))))
	).map(func(id: String) -> Person: return world.people[id])


func _family_rect(i: int) -> Rect2:
	return Rect2(Vector2(30 + i * 62, FAMILY_Y), FAMILY_FACE)


func _focus_person_realm() -> void:
	var p: Person = world.people[person_id]
	if p.realm != "":
		_focus_realm(p.realm)
	elif not world.lands_of(p).is_empty():
		_focus_counties(world.lands_of(p))


## 一个人身上的特点牌子: 先性格, 再天生的, 最后教育
func _person_badges(p: Person) -> Array:
	var list: Array = p.personality() + p._of_kind("stress") + p.coping() + p.mastered() + p._of_kind("feat") + p.status() + p.physical() + p.congenital()
	if p.childhood() != "":
		list.push_front(p.childhood())
	if not p.education.is_empty():
		list.append(p.education)
	return list


## 恐惧的说明 (照三代)
func _dread_tip(p: Person) -> String:
	var lines := ["恐惧 %d (每月往 %d 走 %.1f)" % [int(p.dread), int(p.natural_dread()), World.DREAD_DRIFT],
		"怕你的人不太敢暗害你, 你关他也更容易抓到"]
	var m := me()
	if m != null and m != p:
		lines.append(["他不怕你", "他怕你", "他被你吓坏了"][p.fear_of(m)])
	return "\n".join(lines)


func _badge_rect(i: int) -> Rect2:
	var c := Vector2(58 + (i % 7) * 74, CHAR_TRAITS_Y + (i / 7) * 74)
	return Rect2(c - Vector2(BADGE, BADGE) / 2, Vector2(BADGE, BADGE))


func _skill_rect(i: int) -> Rect2:
	var c := Vector2(66 + i * 85, CHAR_SKILLS_Y)
	return Rect2(c - Vector2(38, 30), Vector2(76, 110))


func _trait_tip(what: Variant) -> String:
	if what is Dictionary:
		var name := Traits.education_name(what)
		var desc := ""
		for t in Traits.data().education.tracks:
			if t.skill == what.skill:
				desc = t.desc
		return "%s\n%s\n%s +%d" % [name, desc, Traits.skill_info(what.skill).name, Traits.education_bonus(int(what.level))]
	var info := Traits.get_trait(what)
	var lines := [info.name, info.desc]
	var effects := []
	for sk in info.get("skills", {}):
		var v := int(info.skills[sk])
		effects.append("%s %+d" % ["六项本事" if sk == "all" else Traits.skill_info(sk).name, v])
	if info.has("health"):
		effects.append("健康 %+.2f" % float(info.health))
	if info.has("opinion"):
		effects.append("别人对他的好感 %+d" % int(info.opinion))
	if info.has("house_opinion"):
		effects.append("同家族的人对他好感 %+d" % int(info.house_opinion))
	if not effects.is_empty():
		lines.append("  ".join(effects))
	if info.get("kind", "") == "personality" and player_id != "":
		if Church.virtues(me()).has(what):
			lines.append("你的信仰里是美德")
		elif Church.sins(me()).has(what):
			lines.append("你的信仰里是罪过")
	if info.get("kind", "") == "personality":
		var opp := []
		for o in info.get("opposite", []):
			opp.append("「%s」" % Traits.get_trait(o).name)
		lines.append("跟同样%s的人合得来%s" % ["「" + info.name + "」", ("; 跟" + "、".join(opp) + "的人合不来") if not opp.is_empty() else ""])
	elif info.get("kind", "") == "congenital":
		var inherit := int(info.get("inherit", 0))
		lines.append("天生的: 爸妈一个有, 孩子有 %d%% 的机会也有 (两个都有翻倍)" % inherit if inherit > 0 else "天生的 (不遗传)")
	elif info.get("kind", "") == "coping":
		lines.append("排解压力的毛病 (压力太大崩溃时染上的): 压力降得快 %d%%\n能「%s」, 三年一次" % [int(Person.COPING_DECAY * 100), info.decision.name])
	elif info.get("kind", "") == "stress":
		lines.append("压力太大崩溃时染上的")
	elif info.get("kind", "") == "lifestyle":
		var tree := String(what).trim_prefix("life_")
		lines.append(Lifestyle.perk(Lifestyle.perk_id(tree, Lifestyle.NEEDS.size() - 1))[1])
	elif info.get("kind", "") == "feat":
		lines.append({"hunter": "打猎更容易打着", "reveler": "去的宴席多了", "pilgrim": "出门走得快 5%, 路上安全些", "walker": "常年在外行走"}[String(what).left(-2)])
	elif info.get("kind", "") == "physical":
		var rec := float(info.get("recover", 0.0))
		lines.append(("身上的伤: 每年 %d%% 的机会好一档" % int(rec * 100)) if rec > 0.0 else "好不了")
		if info.has("fertility") and float(info.fertility) > 0.0:
			lines.append("生育 ×%.2f" % float(info.fertility))
	elif info.get("kind", "") == "childhood":
		lines.append("小时候的性格 (3 岁到 16 岁): 学%s合适" % "、".join(info.focus.map(func(s: String) -> String: return Traits.skill_info(s).name)))
		lines.append("长大以后多半有「%s」里的一个" % "」「".join(info.grows_into.map(func(t: String) -> String: return Traits.get_trait(t).name)))
	return "\n".join(lines)


## 「标题 + 每一项加了多少」的说明
func _parts_text(title: String, parts: Array, decimal: bool) -> String:
	var lines := [title, ""]
	for x in parts:
		lines.append(("%s  %+.1f" if decimal else "%s  %+d") % [x[0], x[1]])
	if parts.is_empty():
		lines.append("(没有加减)")
	return "\n".join(lines)


# ---- 说亲、教育的窗口 (第 4 块) ----

func _open_match() -> void:
	_open_window("match")


func _open_teacher() -> void:
	_open_window("teacher")


## 右边的窗口: match 说亲、teacher 教育、actions 互动 (跟着人物窗口里的人); realm 你的国家、grant 封地 (跟着玩家)
func _open_window(kind: String, tab := 0, extra := {}) -> void:
	close_window()
	var pid := person_id if kind in ["match", "teacher", "actions", "declare", "bonds"] else player_id
	if pid == "" and kind == "land" and world.by_id.has(extra.get("county", "")):
		pid = world.by_id[extra.county].lord  # 还没选人也能看
	if pid == "" or not world.people.has(pid):
		return
	var p: Person = world.people[pid]
	window = {"kind": kind, "person": pid, "tab": tab, "page": 0, "armed": -1}
	window.merge(extra)
	if kind == "match" and not window.get("concubine", false) and p.female and (p.realm != "" or world.is_landed(p) or (player != "" and world.heir(player, clock.day) == p)):
		window.matri = true  # 女统治者、女继承人默认随母婚
	if kind == "teacher" and p.focus == "":
		p.focus = Traits.pick_focus(world.rng, p.childhood())
	match kind:
		"match":
			window.rows = _match_rows(p, tab)
			if window.get("matri", false):
				for r in window.rows:
					r.acc = Marriage.acceptance(world, me(), p, r.person, clock.day, true)
				_sort_match_rows(window.rows, tab)
		"teacher":
			window.rows = _teacher_rows(p)
		"actions":
			window.rows = _actions_for(p)
		"realm":
			window.rows = _realm_rows(p)
		"grant":
			window.rows = _grant_rows(p, extra)
		"army":
			window.rows = [_army_rows, _reg_rows, _knight_rows, _band_rows][tab].call(p)
		"reg":
			window.rows = _reg_actions(p, int(extra.get("reg", 0)))
		"recruit":
			window.rows = _recruit_rows(p)
		"acts":
			window.rows = _acts_rows(p)
		"act_route":
			RoutePanel.setup(self)
		"act_plan":
			window.rows = _act_plan_rows(p)
			var dest := _act_at()
			if world.by_id.has(dest):
				map.plan_county = dest
				var z := maxf(map.zoom(), 1.55)
				map.focus(world.by_id[dest].seat, z)
				map.camera.position.x += 385.0 / z
				map._clamp_camera()
		"act_place":
			window.rows = _act_place_rows(p)
		"act_guests":
			window.rows = _act_guest_rows(p)
		"act_target":
			window.rows = _act_target_rows(p)
		"war":
			window.rows = _war_rows(p, int(extra.get("war", -1)))
		"declare":
			window.rows = _declare_rows(p)
		"commander":
			window.rows = _commander_rows(p)
		"schemes":
			window.rows = _schemes_rows(p)
		"scheme":
			window.rows = _scheme_rows(p, int(extra.get("scheme", -1)))
		"agents":
			window.rows = _agent_rows(p, int(extra.get("scheme", -1)))
		"factions":
			window.rows = _factions_rows(p)
		"faith":
			window.rows = _faith_rows(p)
		"life":
			window.rows = []
		"land":
			window.rows = _land_rows(p)
		"land_new", "land_district":
			window.rows = _land_options(p)
		"markets":
			window.rows = _markets_rows(p)
		"market":
			window.rows = _market_rows(p)
		"market_link":
			window.rows = _market_link_rows(p)
		"culture":
			window.rows = _culture_rows(p)
		"tradition":
			window.rows = _tradition_rows(p)
		"dynasty":
			window.rows = _dynasty_rows(p)
		"look":
			window.rows = _look_pick_rows(p)
		"court":
			window.rows = _hall_rows(p)
		"court_pick":
			window.rows = _court_pick_rows(p, String(extra.get("pos", "")))
		"courtiers":
			window.rows = _courtier_rows(p)
		"tenet":
			window.rows = _tenet_rows(p)
		"rite":
			window.rows = _rite_rows(p)
		"faction":
			window.rows = _faction_rows(p, int(extra.get("faction", -1)))
		"campaign":
			window.get_or_add("detail", "")
			if campaign_panel==null:
				campaign_panel=CampaignPanel.new(self)
			window.rows=campaign_panel.rows(p)
		"wards":
			if ward_panel == null:
				ward_panel = WardPanel.new(self)
			window.rows = ward_panel.rows(p)
		"grand":
			if grand_panel == null:
				grand_panel = GrandPanel.new(self)
			window.rows = grand_panel.rows(p)
		"bonds":
			window.rows = _bond_rows(p)
		"frontier":
			window.rows = _frontier_rows(p)
		"decisions":
			window.rows = Decisions.list_for(world, p)
		"council":
			window.rows = _council_rows(p)
		"council_pick":
			window.rows = _council_pick_rows(p, String(extra.get("seat", "")))
		"council_task":
			window.rows = _council_task_rows(p, String(extra.get("seat", "")))
		"council_target":
			window.rows = _council_target_rows(p, String(extra.get("seat", "")))
	_make_window_spots()
	redraw()


func close_window() -> void:
	if map != null and (not map.travel_preview.is_empty() or map.plan_county != ""):
		map.travel_preview = {}
		map.plan_county = ""
		map._clamp_camera()
	window = {}
	_clear_window_spots()
	_root.queue_redraw()


func _clear_window_spots() -> void:
	for s in _window_spots + _window_faces:
		if _hover_spot == s:
			_hover_spot = null
		s.queue_free()
	_window_spots.clear()
	_window_faces.clear()


## 说亲名单: 能嫁娶的人 (不是近亲、没结婚……) 加三个本地贵族家的 (随机生成的, 选上了才放进世界)
func _match_rows(p: Person, tab: int) -> Array:
	var day := clock.day
	var rows := []
	if window.get("concubine", false):
		return _concubine_rows(p, tab)
	for c in world.living.values():
		if not c.alive or c.female == p.female or absi(c.age(day) - p.age(day)) > 30:
			continue
		if Marriage.problem(world, p, c, day, true) != "":
			continue
		rows.append({"person": c, "acc": Marriage.acceptance(world, me(), p, c, day), "new": false})
	var a := p.age(day)
	var locals := world.noble_preview()
	for i in 3:
		var age := clampi(a + (-3 - i * 2 if not p.female else 2 + i * 3), 16, 40) if p.adult(day) else clampi(a + i - 1, 0, 15)
		var n := locals.make_noble(p.culture, not p.female, age, day, p.own_rite())
		n.homeland = p.homeland
		rows.append({"person": n, "acc": Marriage.acceptance(world, me(), p, n, day), "new": true})
	for r in rows:
		var c: Person = r.person
		r.history = world.historical_match(p, c) != ""
		r.status = Marriage.status(world, c)
		var sum := 0
		for sk in Traits.SKILLS:
			sum += c.skill(sk, day)
		r.skills = sum
	_sort_match_rows(rows, tab)
	return rows


## 纳妾的名单: 已成年、没结婚、身份不高的女人, 再加几个本地的
func _concubine_rows(p: Person, tab: int) -> Array:
	var rows := []
	for c in world.living.values():
		if c.alive and c.female and c.age(clock.day) <= 45 and Marriage.status(world, c) < 2 and world.faith.concubine_problem(p, c) == "":
			rows.append({"person": c, "acc": world.faith.concubine_acceptance(p, c), "new": false})
	var locals := world.noble_preview()
	for i in 3:
		var n := locals.make_noble(p.culture, true, 20 + i * 4, clock.day, p.own_rite())
		n.homeland = p.homeland
		rows.append({"person": n, "acc": world.faith.concubine_acceptance(p, n), "new": true})
	for r in rows:
		r.history = false
		r.status = Marriage.status(world, r.person)
		r.skills = 0
		for sk in Traits.SKILLS:
			r.skills += r.person.skill(sk, clock.day)
	_sort_match_rows(rows, tab)
	return rows


## 说亲名单换排法 (照三代: 同一张名单, 只是重新排, 人不变)
func _sort_match_rows(rows: Array, tab: int) -> void:
	match tab:
		0:
			rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				return x.history if x.history != y.history else x.acc.total > y.acc.total)
		1:
			rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				return x.status > y.status if x.status != y.status else x.acc.total > y.acc.total)
		_:
			rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.skills > y.skills)


## 能当老师的人, 学的那一样本事好的在前
func _teacher_rows(child: Person) -> Array:
	var rows := []
	var candidates := world.teacher_candidates(child, clock.day)
	# 应邀来教的故交可能来自别的宫廷。只显示现任老师，不给其他人开放任命权。
	var current: Person = world.living.get(child.guardian)
	if current != null and not candidates.has(current):
		candidates.push_front(current)
	for t in candidates:
		rows.append({"person": t, "skill": t.skill(child.focus, clock.day), "wards": world.wards_of(t)})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.skill > y.skill)
	return rows


## 出门和在家共用安排窗口。没有路程或不用请客时收起相应的整段。
func _plan_rect() -> Rect2:
	var r := PLAN
	r.size.y -= 0 if window.travel else 252
	r.size.y -= 0 if window.invites else 94
	return r


func _plan_row(i: int) -> Rect2:
	var r := _plan_rect()
	var x := r.position.x + 32
	var y := r.position.y
	var w := r.size.x - 64
	var row: Dictionary = window.rows[i]
	if row.harsh:
		return Rect2(r.end.x - 312, r.end.y - 94, 280, 64)
	if row.has("kit"):
		var start := y + (452 if window.invites else 358)
		if row.kit == "haste":
			return Rect2(x, start + 120, w, 66)
		var j := Activities.KIT.keys().find(row.kit)
		var width := (w - 24) / 3
		return Rect2(x + j * (width + 12), start, width, 108)
	if i == 0:
		return Rect2(x, y + 86, w, 106)
	return Rect2(x, y + 206 + 94 * (i - 1), w, 84)


func _win_row_rect(i: int) -> Rect2:
	if window.get("kind", "") == "act_plan":
		return _plan_row(i)
	if window.kind == "court" and window.tab == 3:
		return Rect2(WINDOW.position.x + 20, _row_top() + i * 72, WINDOW.size.x - 40, 68)
	return Rect2(WINDOW.position.x + 20, _row_top() + i * WIN_ROW_H, WINDOW.size.x - 40, WIN_ROW_H - 6)


## 名单从哪里开始: 说亲、教育上面有一排按钮, 别的窗口往上挪
func _row_top() -> float:
	if window.get("kind","") == "culture" and int(window.tab) == 5:
		return 452.0
	if window.get("kind", "") in ["campaign", "wards", "grand", "bonds"]:
		return 452.0
	if window.get("kind", "") == "frontier":
		return 260.0 if window.tab != 0 else (536.0 if world.frontier._active() else 452.0)
	if window.get("kind", "") == "war":
		return WINDOW.position.y + 440  # 上面是战争分数和两边
	if window.get("kind", "") == "scheme":
		return WINDOW.position.y + 420  # 上面是成功率、机会、保密、内应
	if window.get("kind", "") == "faction":
		return WINDOW.position.y + 270  # 上面是力量、不满、要求
	if window.get("kind", "") == "land":
		return WINDOW.position.y + 300  # 上面是聚落、繁荣、掌控、粮食
	if window.get("kind", "") == "market":
		return WINDOW.position.y + 440  # 上面是十二种货
	if window.get("kind", "") == "army":
		return WINDOW.position.y + 200  # 上面是四个标签和一行字
	if window.get("kind", "") == "culture" and int(window.tab) == 1:
		return WINDOW.position.y + 246
	if window.get("kind", "") in ["culture", "dynasty"]:
		return WINDOW.position.y + 228  # 上面是四个标签和两行介绍
	if window.get("kind", "") == "court":
		return 684.0 if window.tab == 0 else (216.0 if window.tab == 3 else 310.0)
	return WIN_ROW_Y if window.get("kind", "") in ["match", "teacher"] else WINDOW.position.y + 112


## 简单名册按实际行数收底。多页尽量均分，保持翻页按钮位置不变。
const COMPACT_LISTS := ["campaign", "wards", "grand", "bonds", "frontier", "army", "reg", "recruit", "decisions", "acts", "actions", "culture", "realm",
		"schemes", "factions", "commander", "court_pick", "courtiers", "declare", "look", "markets", "market_link"]


func _window_frame() -> Rect2:
	if window.kind == "act_route":
		return RoutePanel.FRAME
	if window.kind == "act_plan":
		return _plan_rect()
	var frame := WINDOW
	if window.kind in COMPACT_LISTS or (window.kind == "court" and window.tab != 3):
		var n := mini(_win_rows(), window.rows.size())
		var height := WIN_ROW_H * n if n > 0 else 120.0
		frame.end = Vector2(WINDOW.end.x, _row_top() + height + (70 if _win_pages() > 1 else 16))
	return frame


## 一页放几行 (下面留出翻页的地方)
func _win_rows() -> int:
	if window.get("kind", "") == "act_route":
		return RoutePanel.PER_PAGE
	if window.get("kind", "") == "court":
		if window.tab == 3:
			return Household.POSITIONS.size()
		if window.tab == 0:
			return 3
	var limit := mini(WIN_ROWS, int((WINDOW.end.y - 70.0 - _row_top()) / WIN_ROW_H))
	if (window.get("kind", "") in COMPACT_LISTS or window.get("kind", "") == "court") and window.has("rows") and window.rows.size() > limit:
		var pages := ceili(window.rows.size() / float(limit))
		return ceili(window.rows.size() / float(pages))
	return limit


func _win_tab_rect(i: int, n: int) -> Rect2:
	var w := (WINDOW.size.x - 40 - (n - 1) * 10) / n
	return Rect2(WINDOW.position.x + 20 + i * (w + 10), WINDOW.position.y + 100, w, 44)


func _win_pages() -> int:
	return maxi(1, ceili(window.rows.size() / float(_win_rows())))


func _make_window_spots() -> void:
	_clear_window_spots()
	var p: Person = world.people[window.person]
	var frame := _window_frame()
	_spot(frame, "", Callable(), _window_spots)
	if window.kind == "act_route":
		RoutePanel.spots(self)
		return
	if window.kind == "act_plan" and window.travel:
		_spot(RoutePanel.OPEN, "分别安排去程和回程，比较用时、花费和危险", RoutePanel.open.bind(self), _window_spots)
	_spot(Rect2(frame.end.x - 52, frame.position.y + 14, 38, 38), "关上", close_window, _window_spots)
	if window.kind == "match":
		for i in MATCH_TABS.size():
			_spot(_win_tab_rect(i, MATCH_TABS.size()), "", _set_window_tab.bind(i), _window_spots)
		if not window.get("concubine", false):
			_spot(MATCH_GRAND, "先订婚，双方成年后三年内从活动中筹办。逾期威望 -40，改办普通婚事", _toggle_wedding, _window_spots)
		if p.female:
			_spot(MATCH_LINEAGE, "孩子算你家的, 男方不太肯 (%d)" % Marriage.MATRI_ACCEPT, _toggle_matri, _window_spots)
	elif window.kind == "land":
		_make_land_spots()
		_spot(MATCH_MATRI, "看这里的市场", _open_market.bind(world.by_id[window.county].duchy), _window_spots)
	elif window.kind == "market":
		_make_market_spots()
	elif window.kind == "culture":
		if window.tab == 1:
			for i in 5:
				_spot(_era_rect(i), "全部发明" if i == 0 else Cultures.ERAS[i - 1][0], _show_era.bind(i - 1), _window_spots)
		for i in CULTURE_TABS.size():
			_spot(_win_tab_rect(i, CULTURE_TABS.size()), "", _open_culture.bind(window.culture, i), _window_spots)
	elif window.kind == "army":
		for i in ARMY_TABS.size():
			_spot(_win_tab_rect(i, ARMY_TABS.size()), "", _open_window.bind("army", i), _window_spots)
	elif window.kind == "dynasty":
		for i in DYNASTY_TABS.size():
			_spot(_win_tab_rect(i, DYNASTY_TABS.size()), "", _open_dynasty.bind(window.house, i), _window_spots)
		if int(window.tab) == 1:
			_make_legacy_spots(p)
		elif int(window.tab) == PartitionPanel.TAB:
			for i in PartitionPanel.VIEWS.size():
				_spot(PartitionPanel.view_rect(i),"",PartitionPanel.open.bind(self,i),_window_spots)
	elif window.kind == "decisions":
		_spot(MATCH_MATRI, "英格兰之争    " + world.frontier.heading(), _open_window.bind("frontier"), _window_spots)
	elif window.kind=="campaign":
		for i in window.labels.size():
			_spot(_win_tab_rect(i,window.labels.size()),"",_open_window.bind("campaign",i,{"book":window.book,"detail":""}),_window_spots)
		if window.book!="":
			_spot(MATCH_MATRI,"返回纪事",_book,_window_spots)
	elif window.kind == "wards":
		for i in WardPanel.TABS.size():
			_spot(_win_tab_rect(i, WardPanel.TABS.size()), "", _open_window.bind("wards",i), _window_spots)
		var back: Dictionary = window.back
		_spot(MATCH_MATRI, back.title, _open_window.bind(back.kind,back.tab,{"view":back.view}), _window_spots)
	elif window.kind == "grand":
		for i in GrandPanel.TABS.size():
			_spot(_win_tab_rect(i, GrandPanel.TABS.size()), "", _open_window.bind("grand", i), _window_spots)
		var target := "history" if window.get("view", "") == "" else ""
		_spot(MATCH_MATRI, window.extra_label, _open_window.bind("grand", window.tab, {"view": target}), _window_spots)
	elif window.kind == "bonds":
		for i in BOND_TABS.size():
			_spot(_win_tab_rect(i, BOND_TABS.size()), "", _open_window.bind("bonds", i), _window_spots)
	elif window.kind == "frontier":
		_spot(MATCH_MATRI, "返回决议", _open_decisions, _window_spots)
		for i in FRONTIER_TABS.size():
			_spot(_win_tab_rect(i, FRONTIER_TABS.size()), "", _open_window.bind("frontier", i), _window_spots)
	elif window.kind == "court":
		_spot(WARD_LINK,"成长、奶妈、人质和摄政",_open_window.bind("wards"),_window_spots)
		for i in COURT_TABS.size():
			var allowed := i in [2, 3] or world.hall.independent(p)
			_spot(_win_tab_rect(i, COURT_TABS.size()), "" if allowed else "独立后可用", _open_window.bind("court", i) if allowed else Callable(), _window_spots)
		if window.tab == 0:
			_hall_faces()
		_spot(MATCH_MATRI, "看谁住在这里", _open_window.bind("courtiers"), _window_spots)
	elif window.kind == "teacher":
		_spot(MATCH_MATRI,"成长往事和老师的性格",_open_window.bind("wards",0,{"view":p.id}),_window_spots)
		var tracks: Array = Traits.data().education.tracks
		for i in tracks.size():
			var info := Traits.skill_info(tracks[i].skill)
			var fits := Traits.focus_fits(p.childhood(), tracks[i].skill)
			_spot(_win_tab_rect(i, tracks.size()), "学%s: %s%s" % [tracks[i].name, tracks[i].desc, "\n合他小时候的性格" if fits else ""], _set_focus.bind(tracks[i].skill), _window_spots)
	if window.kind == "life":
		_make_life_spots(p)
		return
	if window.kind == "council":
		_spot(MATCH_MATRI,"指定摄政、查账或收回印玺",_open_window.bind("wards",3),_window_spots)
		for i in window.rows.size():
			var cr: Dictionary = window.rows[i]
			_spot(council_half(i, false), _council_person_tip(p, cr), _council_click.bind(i, false), _window_spots)
			_spot(council_half(i, true), _council_task_tip(p, cr), _council_click.bind(i, true), _window_spots)
			if cr.has("person"):
				_window_face(_win_row_rect(i).position + Vector2(8, 4), cr.person)
		return
	var start: int = window.page * _win_rows()
	for i in range(start, mini(start + _win_rows(), window.rows.size())):
		var r: Dictionary = window.rows[i]
		var rect := _win_row_rect(i - start)
		_spot(rect, _row_tip(p, r), _choose_row.bind(i), _window_spots)
		if not r.has("person") or window.kind == "actions":
			continue
		_window_face(rect.position + Vector2(8, 4), r.person)
	if _win_pages() > 1:
		_spot(Rect2(frame.position.x + 20, frame.end.y - 62, 200, 46), "上一页", _turn_page.bind(-1), _window_spots)
		_spot(Rect2(frame.end.x - 220, frame.end.y - 62, 200, 46), "下一页", _turn_page.bind(1), _window_spots)


## 窗口一行左边的小头像
func _window_face(pos: Vector2, c: Person) -> void:
	var tex := TextureRect.new()
	tex.texture = face(c)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.position = pos
	tex.size = Vector2(56, 65)
	_root.add_child(tex)
	_window_faces.append(tex)


func _row_tip(p: Person, r: Dictionary) -> String:
	match window.kind:
		"match":
			return _match_tip(p, r)
		"teacher":
			return _teacher_tip(p, r)
		"council_pick":
			return _council_pick_tip(p, r)
		"actions", "army", "war", "declare", "schemes", "scheme", "campaign", "wards", "grand", "bonds", "frontier", "decisions", "council_task", "council_target", "factions", "faction", "faith", "tenet", "rite", "court", "court_pick", "courtiers", "land", "land_new", "land_district", "markets", "market", "market_link", "culture", "tradition", "dynasty", "look", "reg", "recruit", "acts", "act_plan", "act_place", "act_guests", "act_target":
			return "%s\n%s%s" % [r.name, r.get("tip", r.desc), ("\n做不了: %s" % r.why) if not r.ok else ("\n要点两次" if r.harsh else "")]
		"agents":
			var q: Person = r.person
			var sc: Dictionary = world.intrigue.schemes.get(int(window.get("scheme", -1)), {})
			if sc.is_empty():
				return q.name
			return _parts_text("%s (%d 岁)\n当内应能让成功率上限 +%d\n%s" % [q.name, q.age(clock.day), int(r.value), "肯不肯: %+d" % int(r.acc.total)], r.acc.parts, false) + "\n%s" % r.how
		"commander":
			var c: Person = r.person
			return "%s (%d 岁)\n军事 %d (国王亲自带 +%d)\n武力 %d" % [
					c.name, c.age(clock.day), r.martial, War.ADV_LIEGE, r.prowess]
		"realm":
			return _realm_tip(r)
		"grant":
			return _grant_tip(r)
	return ""


# ---- 互动: 送礼、改合同、收回领地、关大牢、处置关着的人 (第 5 块) ----

func _open_actions() -> void:
	_open_window("actions")


## 你能对这个人做的事: [{name, icon, desc, ok, why, harsh, do: Callable(events) -> {ok, text}}]
func _actions_for(p: Person) -> Array:
	var m := me()
	var acts := []
	if m == null or p == m or not p.alive:
		return _add_strain(acts, m, p)
	var day := clock.day
	if p.prisoner_of == m.id:
		acts.append({"name": "放了他", "icon": "plus", "desc": "他对你好感 +20 (十年)",
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return world.release(m, p, day)})
		var cost := Feudal.ransom(world, p)
		var payer := p if p.gold >= cost else world.head_of(p)
		acts.append({"name": "要赎金", "icon": "coins", "desc": "要 %d 金币才放人 (他自己出, 不够就%s出); 他好感 -10" % [cost, payer.name],
				"ok": payer != m and payer.gold >= cost, "why": "他家拿不出 %d 金币" % cost, "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return world.ransom(m, p, day)})
		acts.append({"name": "改成软禁" if p.dungeon else "关进地牢", "icon": "tower",
				"desc": "不伤身体" if p.dungeon else "伤身体 (健康 %.1f)、更难逃跑, 他更恨你" % Person.DUNGEON_HEALTH,
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return world.toggle_dungeon(p)})
		var just := Feudal.has_crime(p, day)
		var holy := int(world.sacrifice_piety(m, p))
		acts.append({"name": "处死", "icon": "swords", "desc": "他的家人好感 -50 (三十年); %s%s" % ["他有罪, 不算暴政" if just else "暴政 +%d" % int(Feudal.TYRANNY_EXECUTE), ", 虔诚 +%d" % holy if holy > 0 else ""],
				"ok": true, "why": "", "harsh": true, "do": func(ev: Array) -> Dictionary: return world.execute(m, p, day, ev)})
		# 对犯人的处置 (照三代): 用刑、刺瞎、阉割、逼他出家、流放
		var dr := int(world.cruelty_dread(m, p))
		var st := World.cruelty_stress(m)
		var hurt := "他好感 %d (%d 年)、他家里人 %d; 恐惧 +%d%s" % [World.CRUEL_OPINION, 50, World.CRUEL_FAMILY, dr, ("; 你的压力 %+d" % int(m.stress_gain(st))) if st != 0.0 else ""]
		var why_t := world.punish_problem(m, p, "torture")
		acts.append({"name": "用刑", "icon": "torch", "desc": "他会受伤, 伤得最重再用刑会死; 一半机会招出秘密; 恐惧 +%d; %s" % [dr, "他有罪" if just else "没罪: 暴政 +%d" % int(Feudal.TYRANNY_EXECUTE)],
				"tip": "他会受伤 (伤得最重再用刑会死); 一半机会招出一个秘密; %s; %s" % [hurt, "他有罪, 不算暴政" if just else "没罪: 暴政 +%d" % int(Feudal.TYRANNY_EXECUTE)],
				"ok": why_t == "", "why": why_t, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.torture(m, p, day, ev)})
		var why_b := world.punish_problem(m, p, "blind")
		acts.append({"name": "刺瞎", "icon": "p_blind", "desc": "他变成瞎子 (军事 -6、管理 -2、密谋 -2、武力 -10); 恐惧 +%d" % dr,
				"tip": "他变成瞎子 (军事 -6、管理 -2、密谋 -2、武力 -10, 长相 -10); %s" % hurt,
				"ok": why_b == "", "why": why_b, "harsh": true, "do": func(_ev: Array) -> Dictionary: return world.blind(m, p, day)})
		var why_c := world.punish_problem(m, p, "castrate")
		acts.append({"name": "阉割", "icon": "p_eunuch", "desc": "他不能再结婚、生孩子, 也不能继承 (宣称没了); 恐惧 +%d" % dr,
				"tip": "他不能再结婚、生孩子, 也不能继承 (宣称没了)%s; %s" % ["; 不满 12 岁: 不长胡子、武力 -4" if p.age(day) < 12 else "", hurt],
				"ok": why_c == "", "why": why_c, "harsh": true, "do": func(_ev: Array) -> Dictionary: return world.castrate(m, p, day)})
		var why_v := world.punish_problem(m, p, "vows")
		acts.append({"name": "逼他出家", "icon": "cross", "desc": "他肯 (机会 %d%%) 就进修道院当修士: 不结婚、不继承; 不肯就接着关" % int(world.vows_chance(p) * 100),
				"tip": "他肯的话 (机会 %d%%) 放出来进修道院当修士: 不结婚、不继承、宣称没了%s; 不肯就接着关, 过一年能再逼" % [int(world.vows_chance(p) * 100), "; 他的领地照继承法传下去" if world.is_landed(p) else ""],
				"ok": why_v == "", "why": why_v, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.force_vows(m, p, day, ev)})
		if p.faith() != m.faith():
			var why_f := world.punish_problem(m, p, "convert")
			acts.append({"name": "逼他改信", "icon": "chalice", "desc": "他肯 (机会 %d%%) 就改信%s, 放出来; 他好感 %d" % [int(world.faith.demand_chance(p) * 100), Rites.rite_name(m.own_rite()), Faith.DEMAND_OPINION],
					"ok": why_f == "", "why": why_f, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.faith.demand(m, p, day, ev)})
		var why_n := world.punish_problem(m, p, "banish")
		acts.append({"name": "流放", "icon": "banner", "desc": "他肯 (机会 %d%%) 就赶到别的国家, 钱没收; %s" % [int(world.banish_chance(p, day) * 100), "他有罪" if just else "没理由: 暴政 +%d" % int(World.BANISH_TYRANNY)],
				"tip": "他肯的话 (机会 %d%%) 放出来赶到别的国家: %s钱没收, 你攥着他一个把柄, 他好感 -20 (十年); %s" % [int(world.banish_chance(p, day) * 100), "领地照继承法传下去, " if world.is_landed(p) else "", "他有罪, 不算暴政" if just else "没理由: 暴政 +%d" % int(World.BANISH_TYRANNY)],
				"ok": why_n == "", "why": why_n, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.banish(m, p, day, ev)})
	else:
		acts.append({"name": "送礼", "icon": "coins", "desc": "花 %d 金币, 他对你好感 +%d (五年)" % [int(World.gift_cost(m)), World.gift_opinion(m)],
				"ok": m.gold >= World.gift_cost(m), "why": "钱不够 (有 %d, 要 %d)" % [int(m.gold), int(World.gift_cost(m))], "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return world.gift(m, p, day)})
	if world.liege_of(p) == m:
		if world.government(m) == "feudal" and p.contract > 0:
			var lv: int = p.contract - 1
			acts.append({"name": "让他少交", "icon": "coins", "desc": "合同改成「%s」(交税 %d%%、交兵 %d%%): 你少收一些, 他好感 +15 (十年)" % [Feudal.CONTRACTS[lv], int(Feudal.TAX_SHARE[lv] * 100), int(Feudal.LEVY_SHARE[lv] * 100)],
					"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return world.set_contract(m, p, lv, day)})
		if world.government(m) == "feudal" and p.contract < Feudal.CONTRACTS.size() - 1:
			var lv2: int = p.contract + 1
			acts.append({"name": "让他多交", "icon": "coins", "desc": "合同改成「%s」(交税 %d%%、交兵 %d%%): 你多收一些; 暴政 +%d, 他好感 -20 (十年)" % [Feudal.CONTRACTS[lv2], int(Feudal.TAX_SHARE[lv2] * 100), int(Feudal.LEVY_SHARE[lv2] * 100), int(Feudal.TYRANNY)],
					"ok": true, "why": "", "harsh": true, "do": func(_ev: Array) -> Dictionary: return world.set_contract(m, p, lv2, day)})
		var tyr := Feudal.revoke_tyranny(world, p, day)
		var o: int = p.opinion_of(m).total
		var will: bool = p.prisoner_of != "" or o >= 0
		var why_t := "撤换郡长不算暴政" if world.vassal_kind(p) == "郡长" and tyr == 0.0 else ("有正当理由, 不算暴政" if tyr == 0.0 else "暴政 +%d%s" % [int(tyr), " (爱尔兰小国王翻倍)" if world.vassal_kind(p) == "小国王" else ""])
		var will_t := "关着的人不能不肯" if p.prisoner_of != "" else ("他会交出来" if will else "他不肯交 (算抗命)")
		acts.append({"name": "收回领地", "icon": "tower", "desc": "收回 %d 块领地, %s, %s" % [world.lands_of(p).size(), why_t, will_t],
				"tip": "收回他的 %d 块领地归你直辖。\n%s。\n他好感 -%d (二十年), 他家里人 -15 (十年)。\n%s" % [
				world.lands_of(p).size(), why_t, 30 if world.vassal_kind(p) == "郡长" else 40,
				"关着的人不能不肯" if p.prisoner_of != "" else ("他对你好感 %+d: %s" % [o, "好感不小于 0, 会交出来" if will else "好感小于 0, 不肯交。不肯算抗命, 你就有理由把他关起来 (关了再收回不算暴政)"])],
				"ok": true, "why": "", "harsh": true, "do": func(ev: Array) -> Dictionary: return world.revoke(m, p, day, ev)})
	# 打仗 (第 6 块): 对别国的国王宣战; 封臣对自己的国王宣布独立; 在跟他打的仗
	var wf := world.warfare
	var at_war := wf.war_between(m.id, p.id)
	if not at_war.is_empty():
		acts.append({"name": "看这场仗", "icon": "swords", "desc": "%s, 战争分数 %+d" % [_war_title(at_war), int(wf.score(at_war).total * wf.side(at_war, m.id))],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_war(int(at_war.id))
					return {"ok": true, "text": ""}})
	elif p.realm != "" and (m.realm != "" or world.liege_of(m) == p or m.liege_realm == p.realm):
		var opts := wf.cb_options(m, p)
		var label := "宣布独立" if world.liege_of(m) == p or (m.realm == "" and m.liege_realm == p.realm) else "宣战"
		var ok := opts.any(func(o: Dictionary) -> bool: return o.ok)
		var why: String = "没有宣战的理由 (要有宣称、你手里公国的地, 或者信仰不同又挨着)" if opts.is_empty() else opts[0].why
		acts.append({"name": label, "icon": "swords", "desc": ("有 %d 个理由可以打%s, 点开挑一个" % [opts.size(), "" if ok else " (现在都打不了)"]) if not opts.is_empty() else why,
				"ok": not opts.is_empty(), "why": why, "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary:
					_open_window("declare")
					return {"ok": true, "text": ""}})
	# 阴谋 (第 7 块): 暗杀、拉拢; 你知道他的秘密: 揭发、勒索; 你攥着他的把柄
	var ig := world.intrigue
	var mine_murder := ig.scheme_on(m.id, "murder", p.id)
	if not mine_murder.is_empty():
		var sid: int = mine_murder.id
		acts.append({"name": "看暗杀他的阴谋", "icon": "p_dagger", "desc": "成功率 %d%%, 机会 %d/%d" % [int(ig.success(mine_murder).total), int(mine_murder.advantages), Schemes.READY],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_scheme(sid)
					return {"ok": true, "text": ""}})
	else:
		var why_m := ig.start_problem(m, p, "murder")
		var stress := 0.0
		for tr in Schemes.STRESS:
			if m.has_trait(tr):
				stress += Schemes.STRESS[tr]
		acts.append({"name": "暗杀", "icon": "p_dagger",
				"desc": "成功率最高 %d%%, 大约每 %d 天攒一次机会, 攒够 %d 次能动手%s" % [
					int(minf(Schemes.OWN_POTENTIAL_MAX, m.skill("intrigue", day) * Schemes.OWN_POTENTIAL_PER)),
					int(maxf(Schemes.PHASE_MIN, Schemes.PHASE_DAYS - Schemes.PHASE_PER_SKILL * m.skill("intrigue", day)) - m.mod("murder_days")), Schemes.READY,
					(", 压力 +%d" % int(m.stress_gain(stress))) if stress > 0.0 else ""],
				"ok": why_m == "", "why": why_m, "harsh": true, "nav": true, "do": func(ev: Array) -> Dictionary:
					var r := ig.start(m, p, "murder", day, ev)
					if r.ok:
						_open_scheme(int(r.scheme))
					return r})
	var mine_sway := ig.scheme_of(m.id, "sway")
	if mine_sway.is_empty() or mine_sway.target != p.id:
		var why_s := ig.start_problem(m, p, "sway")
		acts.append({"name": "拉拢", "icon": "decree",
				"desc": "花一段时间讨好他 (外交越高越快): 成了他对你好感 +%d (十年); 没成 %d, 以后不能再拉拢他" % [Schemes.SWAY_GAIN, Schemes.SWAY_FAIL],
				"ok": why_s == "", "why": why_s, "harsh": false, "do": func(ev: Array) -> Dictionary: return ig.start(m, p, "sway", day, ev)})
	if p.guest_until > 0 and p.court == world.council.key_of(m):
		var why_g := world.household.keep_problem(m, p)
		acts.append({"name": "请他留下", "icon": "house", "desc": "花 %d 金币, 以后就住在你的宫廷%s" % [int(Household.keep_cost(m)), ", 能替他的宣称宣战" if not p.claims.is_empty() else ""],
				"ok": why_g == "", "why": why_g, "harsh": false, "do": func(_ev: Array) -> Dictionary: return world.household.keep(m, p)})
	if m.realm != "" and p.hostage_of == m.realm:
		acts.append({"name": "送他回家", "icon": "house", "desc": "他父母对你好感 +20 (十年)", "ok": true, "why": "", "harsh": false,
				"do": func(ev: Array) -> Dictionary: return world.household.send_home(m, p, day, ev, true)})
	_love_actions(m, p, day, acts)
	_life_actions(m, p, day, acts)
	_kin_actions(m, p, day, acts)
	if m.faith() == "christian" and p.faith() == "christian" and not Rites.apart(m.own_rite(), p.own_rite()) and p.adult(day) and (p.realm != "" or world.is_landed(p)):
		var ch := world.church
		var score := ch.excom_score(m, p)
		var why_x := ch.excom_problem(m, p)
		acts.append({"name": "请教会逐出他", "icon": "cross", "desc": "花 %d 虔诚; 同信仰的人对他好感 %d, 关他不算暴政" % [int(ch.excom_cost(m)), Church.EXCOM_OPINION],
				"tip": _parts_text("教会肯不肯: %+d" % score.total, score.parts, false),
				"ok": why_x == "", "why": why_x, "harsh": true, "do": func(ev: Array) -> Dictionary: return ch.excommunicate(m, p, day, ev)})
	for pair in ig.secrets_known_by(m):
		if pair[0] != p:
			continue
		var sec: Dictionary = pair[1]
		var txt := ig.secret_text(p, sec)
		acts.append({"name": "揭发: " + txt, "icon": "torch", "desc": ig.expose_desc(p, sec),
				"ok": true, "why": "", "harsh": true, "do": func(ev: Array) -> Dictionary: return ig.expose(m, p, sec, day, ev)})
		if ig.can_blackmail(m, p, sec):
			acts.append({"name": "勒索: " + txt, "icon": "decree", "desc": "拿这件事要挟他, 他给你一个%s把柄; 不给你就揭发" % ("强" if ig.hook_strong(p, sec) else "弱"),
					"ok": true, "why": "", "harsh": true, "do": func(ev: Array) -> Dictionary: return ig.blackmail(m, p, sec, day, ev)})
	var my_f := world.factions.faction_of(m.id)
	if not my_f.is_empty() and not my_f.members.has(p.id) and m.realm == "" and world.liege_of(p) == world.liege_of(m) and world.is_landed(p) and ig.hook_on(m, p).get("strong", false):
		var can := ig.hook_ready(m, p, day)
		acts.append({"name": "逼他参加派系", "icon": "torch", "desc": "用掉这次把柄, 十年不能退", "ok": can, "why": "把柄五年内用过了", "harsh": true,
				"do": func(ev: Array) -> Dictionary: return world.factions.force(m, p, day, ev)})
	if not ig.hook_on(m, p).is_empty():
		var h: Dictionary = ig.hook_on(m, p)
		acts.append({"name": "你攥着他的把柄 (%s)" % ("强" if h.strong else "弱"), "icon": "decree",
				"desc": "说亲、关他、收他的地、拉他当内应, 他都得答应" + ("" if ig.hook_ready(m, p, day) else ", 五年内用过, 还不能再用"),
				"ok": false, "why": "用得上的时候自动用", "harsh": false, "do": func(_ev: Array) -> Dictionary: return {"ok": false, "text": ""}})
	if p.prisoner_of == "" and world.arrest_problem(m, p) == "":
		var just2 := Feudal.has_crime(p, day)
		acts.append({"name": "关进大牢", "icon": "tower", "desc": "抓到的机会 %d%%, %s, 他的家人好感 -20" % [
				int(Feudal.arrest_chance(m, p, day) * 100), ("他有罪 (%s), 不算暴政" % Feudal.crime_text(p, day)) if just2 else "没有理由: 暴政 +%d" % int(Feudal.TYRANNY)],
				"ok": true, "why": "", "harsh": true, "do": func(ev: Array) -> Dictionary: return world.arrest(m, p, day, ev)})
	return _add_strain(acts, m, p)


## 勾引、分手、避孕、认孩子、立为合法 (第 12 块的一部分, 规矩在 Love)
func _love_actions(m: Person, p: Person, day: int, acts: Array) -> void:
	var lv := world.love
	var ig := world.intrigue
	var couple: bool = m.lovers.has(p.id) or world.wives_of(m).has(p) or m.concubines.has(p.id) or m.concubine_of == p.id
	if m.lovers.has(p.id):
		acts.append({"name": "分手", "icon": "broken_heart", "desc": "%s对你好感 %d (十年)%s" % ["她" if p.female else "他", Love.BREAK_OPINION, ", 你压力 +%d" % int(m.stress_gain(Love.BREAK_STRESS)) if m.has_trait("lustful") or m.has_trait("compassionate") else ""],
				"ok": true, "why": "", "harsh": true, "do": func(_ev: Array) -> Dictionary: return lv.break_up(m, p, day)})
	elif m.age(day) >= Love.AGE and p.age(day) >= Love.AGE and m.female != p.female and not couple and not lv.close_kin(m, p):
		var now := ig.scheme_of(m.id, "seduce")
		if now.is_empty() or now.target != p.id:
			var why := ig.start_problem(m, p, "seduce")
			acts.append({"name": "勾引", "icon": "rose", "desc": "大约 %d 天, 成的机会 %d%%" % [int(lv.days(m)), int(lv.chance(m, p).total)],
					"tip": _parts_text("成的机会 %d%%" % int(lv.chance(m, p).total), lv.chance(m, p).parts, false),
					"ok": why == "", "why": why, "harsh": false, "do": func(ev: Array) -> Dictionary: return ig.start(m, p, "seduce", day, ev)})
	if couple and m.age(day) >= Love.AGE and p.age(day) >= Love.AGE:
		var on := lv.avoiding(m, p)
		acts.append({"name": "不避孕了" if on else "避孕", "icon": "herbs", "desc": "现在怀孕的机会只有十分之一" if on else "怀孕的机会降到十分之一",
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return lv.toggle_avoid(m, p)})
	if world.wives_of(m).has(p):
		var why_d := world.faith.divorce_problem(m, p)
		var cost := int(world.faith.divorce_cost(m))
		acts.append({"name": "离婚", "icon": "broken_heart", "desc": "%s%s对你好感 %d (十年)" % ["花 %d 虔诚, " % cost if cost > 0 else "", "她" if p.female else "他", Faith.DIVORCE_OPINION],
				"ok": why_d == "", "why": why_d, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.faith.divorce(m, p, day, ev)})
	if m.concubines.has(p.id):
		acts.append({"name": "放她走", "icon": "broken_heart", "desc": "她对你好感 %d (十年)" % Faith.LEAVE_OPINION,
				"ok": true, "why": "", "harsh": true, "do": func(_ev: Array) -> Dictionary: return world.faith.let_go(m, p, day)})
	if p.real_father == m.id and p.father == "":
		acts.append({"name": "认这个孩子", "icon": "cradle", "desc": "算你家族的人%s" % (", 你的配偶好感 %d" % Love.SPOUSE_OPINION if m.married() else ""),
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return lv.acknowledge(m, p, day)})
	if p.has_trait("bastard") and p.house == m.house and p.house != "":
		var why := lv.legit_problem(m, p)
		acts.append({"name": "立为合法", "icon": "crown", "desc": "花 %d 威望, 他能继承%s" % [int(Love.LEGIT_COST), ", 你压力 +%d" % int(m.stress_gain(Love.LEGIT_STRESS)) if m.has_trait("arrogant") else ""],
				"ok": why == "", "why": why, "harsh": true, "do": func(_ev: Array) -> Dictionary: return lv.legitimize(m, p)})


func _do_action(i: int) -> void:
	var act: Dictionary = window.rows[i]
	if not act.ok:
		toast("做不了: " + act.why)
		return
	if act.harsh and window.armed != i:
		window.armed = i
		toast("再点一次确定: " + act.name)
		_root.queue_redraw()
		return
	var events := []
	var kind: String = window.kind
	var keep := window.duplicate()
	var r: Dictionary = act.do.call(events)
	if r.get("text", "") != "":
		toast(r.text)
	var pid: String = keep.person
	if not events.is_empty():
		events_happened.emit(events)
	if act.get("nav", false):
		return  # 这一行是去别的窗口 (已经打开了)
	match kind:
		"actions":
			if person_id == pid:
				_make_person_spots_again()
				_open_window("actions")
		"declare":
			if r.ok:
				var war := world.warfare.war_between(player_id, act.target)
				if not war.is_empty():
					_open_window("war", 0, {"war": int(war.id)})
				else:
					close_window()
			else:
				_open_window("declare")
		"war":
			if world.warfare.war_by_id(int(keep.war)).is_empty():
				_open_army_window()
			else:
				_open_window("war", 0, {"war": int(keep.war)})
		"army":
			_open_window("army", int(keep.tab))
		"reg", "recruit":
			_open_window("army", 1)
		"acts", "act_target":
			_open_window("acts")
		"act_plan":
			_open_window("acts" if r.get("ok", false) and r.has("act") else "act_plan")
		"act_place":
			_open_window("act_plan")
		"act_guests":
			_open_window("act_guests")
			window.page = mini(int(keep.page), _win_pages() - 1)
			_make_window_spots()
			redraw()
		"dynasty":
			_open_dynasty_window(int(keep.tab))
			refresh_person()
		"factions":
			_open_window("factions")
		"market", "market_link":
			_open_market(keep.duchy)
		"culture", "tradition":
			_open_window("culture", int(keep.tab), {"culture": me().culture if keep.tab == 4 else keep.culture, "era_filter": keep.get("era_filter", -1)})
			refresh_person()
		"look":
			_open_dynasty_window(1)
		"land", "land_new", "land_district":
			_build_day = -1
			_open_window("land", int(keep.get("place", keep.tab)), {"county": keep.county})
		"court":
			_open_window("court", int(keep.tab))
			refresh_person()
		"court_pick":
			_open_window("court", 3)
			refresh_person()
		"faith", "tenet":
			_open_window("faith")
			refresh_person()
		"rite":
			if r.has("rite"):
				_open_window("faith")
				refresh_person()
				show_popup({"kind": "rite_name", "rite": r.rite})
			else:
				_open_window("rite")
		"faction":
			if world.factions.by_id(int(keep.faction)).is_empty():
				_open_factions_window()
			else:
				_open_faction(int(keep.faction))
		"schemes":
			_open_schemes_window()
		"scheme":
			if world.intrigue.schemes.has(int(keep.scheme)):
				_open_scheme(int(keep.scheme))
			else:
				_open_schemes_window()
		"frontier":
			_dec_day = -1
			_open_window("frontier", int(keep.tab))
		"decisions":
			_open_window("decisions")
			_dec_day = -1
			refresh_person()
			if r.has("house"):
				show_popup({"kind": "house_name", "house": r.house})
		"council_task", "council_target":
			_open_window("council")
			refresh_person()


## 违背你性格的互动: 说明后面写上压力 (第 18 块)
const STRAIN_ROWS := {"送礼": "gift", "放了他": "release", "让他多交": "squeeze", "收回领地": "revoke", "关进大牢": "arrest", "勾引": "seduce", "交朋友": "friend", "请他留下": "keep_guest"}

func _add_strain(acts: Array, m: Person, p: Person) -> Array:
	for a in acts:
		var what: String = STRAIN_ROWS.get(a.name, "blackmail" if String(a.name).begins_with("勒索") else "")
		if what == "":
			continue
		if what == "arrest" and not Feudal.has_crime(p, clock.day):
			what = "arrest_unjust"
		elif what == "revoke" and Feudal.revoke_tyranny(world, p, clock.day) > 0.0:
			what = "revoke_unjust"
		var v := World.strain_of(m, what)
		if v > 0.0:
			a.desc += "; 你压力 +%d" % int(m.stress_gain(v))
	return acts


# ---- 宫廷 (第 10 块) ----

func _take_road(q:Person,at:String,end:Dictionary) -> void:
	if not world.service.begin(q,at).ok:
		show_popup(end)
		return
	set_player(q.id)
	close_person()
	map.focus(world.by_id[at].seat,1.0)
	var book := "steppe" if world.steppe.s.refuge.has(q.id) else "service"
	_open_window("campaign",0,{"book":book,"detail":""})


func _start_clergy(key:String) -> void:
	if player_id!="" or not popup.is_empty():
		return
	var p:=world.synod.start(key)
	if p!=null:
		close_person()
		close_county()
		map.set_selected(0)
		map.focus(world.by_id.canterbury.seat,1.0)
		play_requested.emit(p.id)
		_open_window("campaign",0,{"book":"synod","detail":""})


func _start_fujiwara() -> void:
	if county==0 or player_id!="" or not popup.is_empty() or not _fuji_spot.visible or not world.living.has("jp_yoshifusa"):
		return
	close_person()
	close_county()
	map.set_selected(0)
	play_requested.emit("jp_yoshifusa")
	_open_window("campaign",0,{"book":"japan","detail":""})


func _start_province(uid:String) -> void:
	if county==0 or player_id!="" or not popup.is_empty() or not _fuji_spot.visible or uid not in ["jp_yasunori","jp_yukihira"] or not world.living.has(uid):
		return
	close_person()
	close_county()
	map.set_selected(0)
	play_requested.emit(uid)
	map.focus(world.by_id["bitchu" if uid=="jp_yasunori" else "heian"].seat,1.1)
	_open_window("campaign",1,{"book":"japan","detail":"duty:"+uid if uid=="jp_yasunori" else "houses"})


func _start_merchant() -> void:
	if county==0 or player_id!="" or not popup.is_empty():
		return
	var p:=world.merchants.start(world.county_at(county).id)
	if p!=null:
		close_person()
		close_county()
		map.set_selected(0)
		play_requested.emit(p.id)
		_open_window("campaign",0,{"book":"merchant","detail":""})


func _start_founder() -> void:
	if founder!=null or county==0 or player_id!="" or not popup.is_empty() or not window.is_empty():
		return
	var panel:=preload("res://scripts/founder_panel.gd").new()
	founder=panel
	add_child(panel)
	panel.open(self,world.county_at(county).id)


func _start_camp() -> void:
	if county==0 or player_id!="" or not popup.is_empty():
		return
	var at: Dictionary=world.county_at(county)
	var p:=world.service.create(at.id)
	if p!=null:
		close_county()
		map.set_selected(0)
		play_requested.emit(p.id)
		_open_window("campaign",0,{"book":"service","detail":""})


func _book() -> void:
	if player_id!="" and popup.is_empty():
		_open_window("campaign",0,{"book":"","detail":""})


func refresh_campaign() -> void:
	if window.get("kind")=="campaign" and popup.is_empty() and player_id!="":
		var page:int=window.page
		campaign_panel.open(window.book,window.tab,window.detail)
		if page>0 and not window.is_empty():
			window.page=mini(page,_win_pages()-1)
			_make_window_spots()


func find_place() -> void:
	if not popup.is_empty() or finder.visible:
		return
	map.clear_hover()
	finder.open()


func _turn_sheet() -> void:
	if not popup.is_empty():
		return
	if window.get("kind") == "act_route":
		RoutePanel.turn_sheet(self)
		return
	close_county()
	close_person()
	close_window()
	map.switch_sheet((map.sheet+1)%world.atlas.sheets.size())
	toast(world.atlas.sheets[map.sheet].name)
	redraw()


func _open_court_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("court")


const COURT_TABS := ["大厅", "排场", "宝物", "职位", "用语"]
const HallArt := preload("res://scripts/hall_art.gd")
const HALL_AREA := Rect2(600, 220, 780, 312)
const HALL_FACES := [Rect2(745, 328, 144, 168), Rect2(1095, 342, 132, 154)]


## 时间继续走时保留当前页和筛选，每月刷新账目和工期。新一轮确认需重新点击。
func refresh_hall() -> void:
	if window.get("kind", "") != "court" or not popup.is_empty() or player_id == "":
		return
	var extra := {}
	for k in ["maker", "makers", "piece", "gift", "amenity", "language", "train_language"]:
		if window.has(k):
			extra[k] = window[k]
	var page := int(window.page)
	_open_window("court", int(window.tab), extra)
	if page > 0:
		window.page = mini(page, _win_pages() - 1)
		_make_window_spots()


func _hall_faces() -> void:
	for i in window.guests.size():
		var q: Person = window.guests[i]
		var box: Rect2 = HALL_FACES[i]
		var tex := PortraitView.new()
		tex.position = box.position
		tex.size = box.size
		tex.show_person(q, clock.day, in_field(q))
		_root.add_child(tex)
		_window_faces.append(tex)
		_spot(box.grow_side(SIDE_BOTTOM, 34), q.name, show_person.bind(q.id), _window_spots)


func _go_row(title: String, icon: String, desc: String, tab: int, extra := {}, kind := "court") -> Dictionary:
	var row := _look_row(title, icon, desc)
	row.do = func(_ev: Array) -> Dictionary:
		_open_window(kind, tab, extra)
		return GreatHall.success("")
	return row


func _choice(title: String, icon: String, desc: String, why: String, act: Callable, harsh := false) -> Dictionary:
	return {"name": title, "icon": icon, "desc": desc, "ok": why == "", "why": why, "harsh": harsh, "do": act}


func _hall_rows(p: Person) -> Array:
	var g := world.hall
	if window.tab == 3:
		return _court_rows(p)
	if window.tab == 2:
		return _treasure_rows(p)
	if not g.independent(p):
		window.tab = 3
		return _court_rows(p)
	if window.tab == 4:
		return preload("res://scripts/court_language_panel.gd").new().rows(self, p)
	var h := g.state(p)
	if window.tab == 1:
		return _amenity_rows(p)
	var a := g.audience(p)
	var cap := world.cultures.capital_of(p)
	window.guests = [p]
	window.art = HallArt.new().interior(world, p, cap)
	window.case_name = ["地方大厅", "王座大厅", "帝国王庭"][world.rank_bonus(p)]
	window.summary = "%s    气派 %d / 100    国库 %d 金币    威望 %d" % [cap.name, h.grandeur, p.gold, p.prestige]
	if a.is_empty():
		var count := 1 if world.rank_bonus(p) == 0 else 3
		window.request = "每五年一次，每次听取 %d 件请愿。" % count
		if world.rank_bonus(p) == 0:
			window.request += "建立王国后可听三件。"
		return [_choice("举行朝会", "throne", "花 %d 威望，听取地方请愿" % GreatHall.FEES[world.rank_bonus(p)], g.problem(p), func(_ev: Array) -> Dictionary: return g.hold(p), true),
			_go_row("安排宫廷开支", "coins", "排场每月 %.2f 金币，宫廷薪俸每月 %.2f 金币" % [g.bill(p), world.household.pay(p)], 1),
			_go_row("查看宝物", "rings", "共 %d 件藏品，%d 个陈列位" % [g.collection(p).size(), g.space(p)], 2)]
	var c: Dictionary = world.by_id[a.county]
	if a.speaker != "":
		window.guests.append(world.people[a.speaker])
	window.case_name = "%s的%s    还有 %d 件" % [c.name, GreatHall.TITLES[a.kind], h.cases.size()]
	window.summary = "民心 %d    掌控 %d    守军 %d / %d    繁荣 %d    国库 %d 金币" % [c.mood, c.control, c.garrison, world.warfare.max_garrison(c), c.prosper, p.gold]
	window.request = ("呈文写道，" if clock.day >= 1200 * 365 else "") + {
		"raid": "村庄刚遭洗劫，乡民请求减税，好修补屋顶，置办种粮。",
		"watch": "巡夜人看不清远处的岔路，请求在路边增设哨岗。",
		"market": "雨后集市泥泞，商贩请领主出钱铺路。",
		"school": "老匠人想多收几名学徒，可穷人家买不起工具。",
		"peace": "两村为牧场的界石争执不下，希望派人重划边界。",
	}[a.kind]
	var rows := []
	var choices := g.options(p, a)
	for i in choices.size():
		var option: Array = choices[i]
		var why := "国库不足" if option[2] > 0 and p.gold < option[2] else g.absent(p)
		rows.append(_choice(option[0], ["coins", "decree", "p_round_shield"][i], option[1], why,
			func(_ev: Array) -> Dictionary: return g.decide(p, a.id, i)))
	return rows


func _amenity_rows(p: Person) -> Array:
	var g := world.hall
	var h := g.state(p)
	var rows := []
	var net: float = world.income(p).gold
	window.summary = "排场 %.2f 金币 / 月    每月结余 %+.2f    气派 %.1f，趋向 %d" % [g.bill(p), net, h.grandeur, g.target(p)]
	window.detail = "期望 %d    封臣好感 %+d    每项一年可改一次    %s" % [g.expected(p), g.favor(p), "部落最多二档" if world.government(p) == "tribal" else ("小国最多三档" if world.rank_bonus(p) == 0 else "最多五档")]
	if not window.has("amenity"):
		for i in 4:
			var lv := int(h.levels[i])
			rows.append(_go_row("%s    %s" % [GreatHall.AMENITIES[i], GreatHall.LEVELS[lv]], ["rings", "chalice", "hut", "bust"][i],
				"每月 %.2f 金币，气派目标 +%d" % [GreatHall.PRICES[lv], lv * 5], 1, {"amenity": i}))
		return rows
	var i := int(window.amenity)
	for n in 5:
		var delta: float = GreatHall.PRICES[n] - GreatHall.PRICES[int(h.levels[i])]
		var row := _choice("%s    %s" % [GreatHall.AMENITIES[i], GreatHall.LEVELS[n]], "coins",
			"每月 %.2f 金币，调整后每月结余 %+.2f，气派目标 +%d" % [GreatHall.PRICES[n], net - delta, n * 5],
			g.adjust_problem(p, i, n), func(_ev: Array) -> Dictionary: return g.adjust(p, i, n))
		if n == int(h.levels[i]):
			row.name += "    当前"
			row.hint = true
		rows.append(row)
	return rows


func _treasure_rows(p: Person) -> Array:
	var g := world.hall
	var rows := []
	var mine := g.collection(p)
	var used := mine.filter(func(x: Dictionary) -> bool: return x.place == "display").size()
	window.summary = "国库 %d 金币    宝物 %d 件    已陈列 %d / %d    佩戴每月威望 +%.2f" % [p.gold, mine.size(), used, g.space(p), g.worn(p)]
	window.detail = "陈列品不损耗，其他宝物每年失去一点耐久。"
	if window.has("maker") and world.living.has(window.maker):
		var q: Person = world.living[window.maker]
		window.detail = "%s的工坊    手艺 %d / 4" % [q.name, g.craft(q)]
		for kind in GreatHall.WORKS:
			var offer := g.quote(q, kind)
			var info: Array = GreatHall.WORKS[kind]
			rows.append(_choice(info[0], info[1], "%d 金币，约 %d 天，%s" % [offer[0], offer[1], "可佩戴" if info[4] else "可陈列"],
				"国库不足" if p.gold < offer[0] else "", func(_ev: Array) -> Dictionary: return g.commission(p, q, kind), true))
			rows.back().relic = kind
		return rows
	if window.has("makers"):
		for q in g.makers(p):
			var row := _go_row(q.name, "anvil", "手艺 %d / 4，报价 %d 金币起" % [g.craft(q), g.quote(q, "arm")[0]], 2, {"maker": q.id})
			row.person = q
			rows.append(row)
		if rows.is_empty():
			rows.append(_go_row("请人入廷", "house", "可任命一位廷臣，或等宾客到来", 3))
		return rows
	var id: String = window.get("piece", "")
	if g.items.has(id) and g.items[id].owner == p.id:
		var a: Dictionary = g.items[id]
		var info: Array = GreatHall.WORKS[a.kind]
		var source := "由%s赢得" if a.get("won", false) else "由%s制作"
		window.detail = "%s    %d 年%s    品质 %d    耐久 %d / 60" % [info[0], a.year, source % world.people[a.maker].name, a.quality, a.life]
		if window.has("gift"):
			var people := world.household.at_court(p) + world.children_of(p) + world.vassals_of(p)
			if world.living.has(p.spouse):
				people.append(world.living[p.spouse])
			for rid in world.realm_order:
				people.append(world.ruler(rid))
			var seen := {}
			for q in people:
				if q == p or not q.alive or q.prisoner_of != "" or seen.has(q.id):
					continue
				seen[q.id] = true
				var row: Dictionary = _choice("赠给" + q.name, "rings", "%s，五年好感 +%d" % [world.title_of(q), 5 * int(a.quality)], "",
					func(_ev: Array) -> Dictionary: return g.give(p, id, q), true)
				row.person = q
				rows.append(row)
			return rows
		var action := "收入箱中" if a.place != "" else ("佩戴" if info[4] else "陈列")
		rows.append(_choice(action, info[1], "佩戴时每月威望 +%.2f" % (0.05 * a.quality) if info[4] else "陈列时气派目标 +%d" % (2 * a.quality),
			"", func(_ev: Array) -> Dictionary: return g.place(p, id)))
		rows.back().relic = a.kind
		var cost := g.repair_cost(a)
		rows.append(_choice("修复", "anvil", "花 %d 金币，耐久恢复到 60" % cost, "完好无损" if cost == 0 else ("国库不足" if p.gold < cost else ""), func(_ev: Array) -> Dictionary: return g.repair(p, id)))
		rows.append(_go_row("赠送", "rings", "受赠者获得这件宝物", 2, {"piece": id, "gift": true}))
		for j in range(a.history.size() - 1, -1, -1):
			var owner: Person = world.people[a.history[j]]
			var row: Dictionary = _look_row(owner.name, "book", "现任主人" if j == a.history.size() - 1 else "第 %d 任主人" % (j + 1))
			row.person = owner
			row.do = func(_ev: Array) -> Dictionary:
				show_person(owner.id)
				return GreatHall.success("")
			rows.append(row)
		return rows
	if g.orders.has(p.id):
		var job: Dictionary = g.orders[p.id]
		rows.append(_look_row("正在制作" + GreatHall.WORKS[job.kind][0], "anvil", "工匠%s，预计 %s 完工" % [world.people[job.maker].name, GameDate.text(int(job.due))]))
	elif g.independent(p):
		rows.append(_go_row("委托工匠", "anvil", "选一位在场的廷臣或议员，查看手艺、工期和报价", 2, {"makers": true}))
	for a in mine:
		var info: Array = GreatHall.WORKS[a.kind]
		rows.append(_go_row(info[0] + {"": "    收藏", "wear": "    佩戴中", "display": "    陈列中"}[a.place], info[1],
			"%d 年制成，品质 %d，耐久 %d / 60" % [a.year, a.quality, a.life], 2, {"piece": a.id}))
		rows.back().relic = a.kind
	return rows


## 十一个职位: 谁在当、几档、有什么好处
func _court_rows(m: Person) -> Array:
	var hh := world.household
	var rows := []
	for id in Household.POSITIONS:
		var pos: String = id
		var d: Dictionary = Household.POSITIONS[pos]
		var who := hh.holders(m, pos)
		var names := "、".join(who.map(func(q: Person) -> String: return "%s (%s)" % [q.name, Household.LEVELS[Household.rank(hh.fit(m, pos, q).total)]]))
		var room := "" if who.size() == int(d.max) or who.is_empty() else ", 还能再要一个"
		rows.append({"name": "%s: %s" % [Household.title(m, pos), names if names != "" else "没人"], "icon": d.icon,
				"desc": (Household.effect(pos, hh.level(m, pos)) + room) if not who.is_empty() else "最好时: %s; 每月 %.1f 金币" % [Household.effect(pos, 5 * int(d.max)), d.pay],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("court_pick", 0, {"pos": pos})
					return {"ok": true, "text": ""}})
	return rows


## 挑谁当: 先是撤人, 再是宫廷里能当的 (合适的在前), 最后两个能请来的
func _court_pick_rows(m: Person, pos: String) -> Array:
	var hh := world.household
	var rows := []
	var day := clock.day
	for x in hh.holders(m, pos):
		var q: Person = x
		rows.append({"name": "撤掉%s" % q.name, "person": q, "icon": "bust", "desc": "花 %d 威望, 他对你好感 %d (十年)" % [int(Household.FIRE_PRESTIGE), Household.FIRE_OPINION],
				"ok": m.prestige >= Household.FIRE_PRESTIGE, "why": "威望不够 (要 %d)" % int(Household.FIRE_PRESTIGE), "harsh": true,
				"do": func(_ev: Array) -> Dictionary: return hh.dismiss(m, pos, q, day)})
	var full: bool = hh.holders(m, pos).size() >= int(Household.POSITIONS[pos].max)
	var people := []
	for q in hh.candidates(m, pos).slice(0, 12):
		people.append([q, 0.0])
	var r := RandomNumberGenerator.new()
	r.seed = hash([day, pos, m.id])
	var locals := Household.new(world.noble_preview())
	for better in [true, false]:
		people.append([locals.stranger(m, pos, better, r), Household.HIRE[1 if better else 0]])
	for pair in people:
		var q: Person = pair[0]
		var cost: float = pair[1]
		var f := hh.fit(m, pos, q)
		var bonus := world.hall.speech.fit(m, pos, q)
		var why := "满了, 先撤一个" if full else ("钱不够 (有 %d, 要 %d)" % [int(m.gold), int(cost)] if m.gold < cost else "")
		var how := "请来要 %d 金币" % int(cost) if cost > 0.0 else _court_how(m, q)
		rows.append({"name": "%s (%d 岁): %s" % [q.name, q.age(day), Household.LEVELS[Household.rank(f.total)]], "person": q, "icon": "bust",
				"desc": "%s    %s%s" % [how, Household.effect(pos, Household.rank(f.total)), "    用语 %+d" % bonus if bonus != 0 else ""], "tip": _parts_text("合适程度 %d" % f.total, f.parts, false),
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return hh.appoint(m, pos, q, day, cost)})
	return rows


## 住在你宫廷的人: 干什么的、客人住到哪年、人质
func _courtier_rows(m: Person) -> Array:
	var hh := world.household
	var rows := []
	for x in hh.at_court(m):
		var q: Person = x
		var what := ""
		if q.hostage_of != "":
			what = "人质, %s的孩子" % (world.people[q.father].name if world.people.has(q.father) else "别国国王")
		elif q.guest_until > 0:
			what = "客人, 大约住到 %d 年" % GameDate.from_day(q.guest_until)[0]
		elif hh.job_of(m, q) != "":
			what = "你的%s" % Household.title(m, hh.job_of(m, q))
		elif world.council.seat_of(m, q) != "":
			what = "你的%s" % world.council.seat_name(m, world.council.seat_of(m, q))
		else:
			what = "没有差事"
		rows.append({"name": "%s (%d 岁)" % [q.name, q.age(clock.day)], "person": q, "icon": "bust", "desc": "%s, 对你好感 %+d" % [what, q.opinion_of(m).total],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					show_person(q.id)
					_open_actions()
					return {"ok": true, "text": ""}})
	return rows


# ---- 宗教 (第 13 块) ----

func _open_faith_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("faith")


## 你的虔诚、心安、信条、美德罪过、宫廷牧师在干什么, 立新教派, 再是各个教派 (别的能改信)
func _faith_rows(m: Person) -> Array:
	var fa := world.faith
	var ch := world.church
	var look := func(_ev: Array) -> Dictionary: return {"ok": true, "text": ""}
	var g := fa.piety_gain(m)
	var rows := [
		{"name": "虔诚 %d, 每月 %+.1f" % [int(m.piety), g.total], "icon": Rites.icon(m.own_rite()),
			"desc": ", ".join(_short_parts(g.parts, 6).map(func(x: Array) -> String: return "%s %+.1f" % x)), "tip": _parts_text("每月 %+.1f" % g.total, g.parts, true), "ok": true, "why": "", "harsh": false, "nav": true, "do": look},
		{"name": "心安 %+d (%s)" % [int(Church.peace(m).total), Church.peace_level(Church.peace(m).total)[1]], "icon": "candle",
			"desc": _peace_text(Church.peace_level(Church.peace(m).total)),
			"tip": _parts_text("心安 %+d" % int(Church.peace(m).total), Church.peace(m).parts, false), "ok": true, "why": "", "harsh": false, "nav": true, "do": look},
		{"name": "你的信条: %s" % (Rites.TENETS[m.tenet].name if m.tenet != "" else "没有"), "icon": "book",
			"desc": "教派的信条: " + "、".join(Rites.info(m.own_rite()).tenets.map(func(x: String) -> String: return Rites.TENETS[x].name)),
			"tip": "\n".join((Rites.info(m.own_rite()).tenets + ([m.tenet] if m.tenet != "" else [])).map(func(x: String) -> String: return "%s: %s" % [Rites.TENETS[x].name, Rites.TENETS[x].desc])),
			"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
				_open_window("tenet")
				return {"ok": true, "text": ""}},
		{"name": "美德: " + Rites.trait_names(Church.virtues(m)), "icon": "torch", "desc": "罪过: " + Rites.trait_names(Church.sins(m)),
			"tip": "有一个美德, 每月虔诚 +1, 同教派的人好感 +%d\n有一个罪过, 每月虔诚 -1, 同信仰的人好感 -%d" % [Faith.TRAIT_OPINION, Faith.TRAIT_OPINION],
			"ok": true, "why": "", "harsh": false, "nav": true, "do": look},
	]
	var st: Dictionary = world.council.council_of(m).get("chaplain", {})
	var q := world.council.member(m, "chaplain")
	if not st.is_empty():
		var info: Dictionary = Councils.TASK_INFO[st.task]
		rows.append({"name": "%s: %s" % [world.council.seat_name(m, "chaplain"), info.name + (" (%s)" % world.council.target_name(st.task, st.target) if st.get("target", "") != "" else "")],
				"icon": "chalice", "desc": council_effect(st.task, q.skill("learning", clock.day)) if q != null else "位子空着",
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("council_task", 0, {"seat": "chaplain"})
					return {"ok": true, "text": ""}})
	if m.realm != "":
		var why_f := ch.found_problem(m)
		rows.append({"name": "立新教派", "icon": "quill", "desc": "改教义、换信条, 一辈子一次", "ok": why_f == "", "why": why_f, "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary:
					draft = {"doctrines": Rites.info(m.own_rite()).doctrines.duplicate(), "tenets": Rites.info(m.own_rite()).tenets.duplicate()}
					_open_window("rite")
					return {"ok": true, "text": ""}})
	for id in ch.all_rites():
		var rid: String = id
		var land: int = world.counties.filter(func(c: Dictionary) -> bool: return c.rite == rid).size()
		var kings: int = world.realm_order.filter(func(r: String) -> bool: return world.ruler(r).own_rite() == rid).size()
		var count := "%d 块地, %d 个国王%s" % [land, kings, ["", ", 异端", ", 新信仰"][Rites.level(rid)]]
		if rid == m.own_rite():
			rows.append({"name": Rites.rite_name(rid) + "  (你信的)", "icon": Rites.icon(rid), "desc": count, "ok": true, "why": "", "harsh": false, "nav": true, "do": look})
			continue
		var why := fa.convert_problem(m, rid)
		rows.append({"name": "改信" + Rites.rite_name(rid), "icon": Rites.icon(rid), "desc": "花 %d 虔诚, 没成年的孩子跟着改; %s" % [int(maxf(Faith.CONVERT, fa.reach(m, rid))), count],
				"ok": why == "", "why": why, "harsh": true, "do": func(ev: Array) -> Dictionary: return fa.adopt(m, rid, clock.day, ev)})
	return rows


func _peace_text(level: Array) -> String:
	if level[2] == 1.0:
		return "压力和虔诚照常涨"
	var bits := []
	for x in [["压力", level[2]], ["虔诚", level[3]]]:
		bits.append("%s涨得%s %d%%" % [x[0], "快" if x[1] > 1.0 else "慢", roundi(absf(x[1] - 1.0) * 100)])
	return ", ".join(bits)


## 挑个人信条
func _tenet_rows(m: Person) -> Array:
	var rows := []
	for id in Rites.tenets_for(m.faith()):
		if Rites.core(m.own_rite(), id):
			continue  # 教派里已经有的
		var t: String = id
		var d: Dictionary = Rites.TENETS[t]
		var why := world.church.tenet_problem(m, t)
		rows.append({"name": d.name + ("  (你信的)" if m.tenet == t else ""), "icon": "book", "desc": "%s; %s" % [d.desc, _tenet_marks(d)],
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return world.church.set_tenet(m, t)})
	return rows


func _tenet_marks(d: Dictionary) -> String:
	return "美德「%s」%s" % [Traits.get_trait(d.virtue).name, ", 罪过「%s」" % Traits.get_trait(d.sin).name if d.sin != "" else ""]


## 立新教派: 第一行是立, 下面点教义、信条换一个
func _rite_rows(m: Person) -> Array:
	var parent := m.own_rite()
	var bill := Church.bill_for(m, draft.doctrines, draft.tenets)
	var state := "" if bill.div < Rites.HERESY else (", 别人当你是异端" if bill.div < Rites.NEW_FAITH else ", 成了新信仰")
	var why := world.church.found_problem(m)
	if why == "" and int(bill.cost) == 0:
		why = "至少改一条"
	elif why == "" and m.piety < bill.cost:
		why = "虔诚不够 (有 %d, 要 %d)" % [int(m.piety), int(bill.cost)]
	var name := "%s教派" % world.realm_name(m.realm)
	var rows := [{"name": "立%s: 花 %d 虔诚" % [name, int(bill.cost)], "icon": Rites.icon(parent), "desc": "跟%s差 %d%%%s" % [Rites.rite_name(parent), int(bill.div), state],
			"ok": why == "", "why": why, "harsh": true, "do": func(ev: Array) -> Dictionary: return world.church.found(m, name, draft.doctrines, draft.tenets, clock.day, ev)}]
	for id in Rites.DOCTRINES:
		var k: String = id
		var d: Dictionary = Rites.DOCTRINES[k]
		var steps := absi(d.options.find(draft.doctrines[k]) - d.options.find(Rites.rule(parent, k)))
		rows.append({"name": "%s: %s" % [d.name, Rites.option_name(k, draft.doctrines[k])], "icon": "decree",
				"desc": "没改" if steps == 0 else "原来是「%s」, 花 %d 虔诚" % [Rites.option_name(k, Rites.rule(parent, k)), int(d.cost[steps])],
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary:
					draft.doctrines[k] = d.options[(d.options.find(draft.doctrines[k]) + 1) % d.options.size()]
					return {"ok": true, "text": ""}})
	for i in draft.tenets.size():
		var n: int = i
		var t: Dictionary = Rites.TENETS[draft.tenets[i]]
		rows.append({"name": "信条: %s" % t.name, "icon": "book",
				"desc": "%s; %s%s" % [t.desc, _tenet_marks(t), "" if Rites.core(parent, draft.tenets[i]) else ", 花 %d 虔诚" % Rites.TENET_COST],
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary:
					var all := Rites.tenets_for(m.faith()).filter(func(x: String) -> bool: return x == draft.tenets[n] or not draft.tenets.has(x))
					draft.tenets[n] = all[(all.find(draft.tenets[n]) + 1) % all.size()]
					return {"ok": true, "text": ""}})
	return rows


# ---- 生活方式 (第 12 块): 五个方向、三个重点、技能树 ----

func _open_life_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	if not me().adult(clock.day):
		toast("满 16 岁才能学")
		return
	var path := Lifestyle.path_of(me())
	if path == "":
		path = me().education.get("skill", "diplomacy")
	_open_window("life", maxi(0, Lifestyle.PATHS.find(path)))


func life_way_rect(i: int) -> Rect2:
	var w := (WINDOW.size.x - 60) / 3.0
	return Rect2(WINDOW.position.x + 20 + i * (w + 10), WINDOW.position.y + LIFE_WAY_Y, w, 64)


## 第几棵树 (一共 n 棵) 的第 k 项画在哪
func life_perk_rect(i: int, n: int, k: int) -> Rect2:
	var c := Vector2(WINDOW.position.x + WINDOW.size.x * (i + 0.5) / n + (float(Lifestyle.SPOTS[k][1]) - 1.0) * LIFE_COL,
			WINDOW.position.y + LIFE_TREE_Y + 62 + int(Lifestyle.SPOTS[k][0]) * LIFE_ROW)
	return Rect2(c - Vector2(LIFE_R, LIFE_R), Vector2(LIFE_R, LIFE_R) * 2)


func life_reset_rect() -> Rect2:
	return Rect2(WINDOW.end.x - 160, WINDOW.position.y + LIFE_BAR_Y - 9, 140, 38)


func _make_life_spots(m: Person) -> void:
	var path: String = Lifestyle.PATHS[window.tab]
	for i in Lifestyle.PATHS.size():
		_spot(_win_tab_rect(i, Lifestyle.PATHS.size()), "", _open_window.bind("life", i), _window_spots)
	var ways := Lifestyle.ways_of(path)
	for i in ways.size():
		var why := world.lifestyle.way_problem(m, ways[i])
		var d: Dictionary = Lifestyle.WAYS[ways[i]]
		_spot(life_way_rect(i), "%s\n%s\n%s" % [d.name, d.desc, ("做不了: " + why) if why != "" else "五年能换一次"], _pick_way.bind(ways[i]), _window_spots)
	var gain := world.lifestyle.xp_gain(m)
	_spot(Rect2(WINDOW.position.x + 20, WINDOW.position.y + LIFE_BAR_Y - 4, WINDOW.size.x - 190, 32), _parts_text("经验每月 %+.1f" % gain.total, gain.parts, true), Callable(), _window_spots)
	var trees := Lifestyle.trees_of(path)
	for i in trees.size():
		for k in Lifestyle.NEEDS.size():
			var id := Lifestyle.perk_id(trees[i], k)
			var why := world.lifestyle.perk_problem(m, id)
			_spot(life_perk_rect(i, trees.size(), k), "%s\n%s\n%s" % [Lifestyle.perk(id)[0], Lifestyle.perk_text(id), why if why != "" else "点两次学会"], _pick_perk.bind(id), _window_spots)
	var stop := world.lifestyle.reset_problem(m)
	_spot(life_reset_rect(), "学过的都退成点数, 压力 +%d, 一辈子一次%s" % [int(m.stress_gain(Lifestyle.RESET_STRESS)), "\n做不了: " + stop if stop != "" else ""], _reset_perks, _window_spots)


## 点两次才算数: 第一次记住点的是哪个
func _sure(key: String, text: String) -> bool:
	if window.get("arm", "") == key:
		return true
	window.arm = key
	toast("再点一次确定: " + text)
	_root.queue_redraw()
	return false


func _life_done(r: Dictionary) -> void:
	toast(r.text if r.ok else "做不了: " + r.text)
	_make_person_spots_again()
	_open_window("life", int(window.get("tab", 0)))


func _pick_way(way: String) -> void:
	var m := me()
	var why := world.lifestyle.way_problem(m, way)
	if why != "":
		toast("做不了: " + why)
	elif m.way == "" or _sure("way:" + way, Lifestyle.WAYS[way].name):
		_life_done(world.lifestyle.set_way(m, way, clock.day))


func _pick_perk(id: String) -> void:
	var why := world.lifestyle.perk_problem(me(), id)
	if why != "":
		toast("%s: %s" % [Lifestyle.perk(id)[0], why])
	elif _sure(id, "学「%s」" % Lifestyle.perk(id)[0]):
		_life_done(world.lifestyle.learn(me(), id))


func _reset_perks() -> void:
	var why := world.lifestyle.reset_problem(me())
	if why != "":
		toast("做不了: " + why)
	elif _sure("reset", "洗掉重学"):
		_life_done(world.lifestyle.reset(me()))


## 交朋友、造把柄、绑架、单独结盟、买停战、把柄换钱: 学了那一项技能才有
func _life_actions(m: Person, p: Person, day: int, acts: Array) -> void:
	var lf := world.lifestyle
	var ig := world.intrigue
	for x in [["befriend", "friend", "交朋友", "成了好感 +%d; 没成 %d, 以后不能再试" % [Lifestyle.FRIEND_OPINION, Lifestyle.FRIEND_FAIL]],
			["make_hook", "hook", "造把柄", "成了你攥着他一个弱把柄; 没成好感 %d, 以后不能再试" % Lifestyle.HOOK_FAIL]]:
		var kind: String = x[1]
		if m.mod(x[0]) == 0.0 or m.friends.has(p.id) or not p.adult(day) or not ig.scheme_on(m.id, kind, p.id).is_empty():
			continue
		var why := ig.start_problem(m, p, kind)
		var ch := lf.scheme_chance(m, p, kind)
		var st := Intrigue.start_stress(m, kind)
		acts.append({"name": x[2], "icon": Schemes.ICONS[kind], "desc": "大约 %d 天, 成的机会 %d%%; %s%s" % [int(lf.scheme_days(m, kind)), int(ch.total), x[3], "; 压力 +%d" % int(m.stress_gain(st)) if st > 0.0 else ""],
				"tip": _parts_text("成的机会 %d%%" % int(ch.total), ch.parts, false), "ok": why == "", "why": why, "harsh": st > 0.0,
				"do": func(ev: Array) -> Dictionary: return ig.start(m, p, kind, day, ev)})
	if m.mod("abduct") != 0.0 and p.age(day) >= Lifestyle.ABDUCT_AGE and p.prisoner_of == "":
		var now := ig.scheme_on(m.id, "abduct", p.id)
		if not now.is_empty():
			var sid: int = now.id
			acts.append({"name": "看绑架他的阴谋", "icon": "torch", "desc": "成功率 %d%%, 机会 %d/%d" % [int(ig.success(now).total), int(now.advantages), Schemes.READY],
					"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
						_open_scheme(sid)
						return {"ok": true, "text": ""}})
		else:
			var why := ig.start_problem(m, p, "abduct")
			var st := Intrigue.start_stress(m, "abduct")
			acts.append({"name": "绑架", "icon": "torch", "desc": "得手了他关在你的大牢里, 大家都知道是你; 算有罪%s" % (", 压力 +%d" % int(m.stress_gain(st)) if st > 0.0 else ""),
					"ok": why == "", "why": why, "harsh": true, "nav": true, "do": func(ev: Array) -> Dictionary:
						var r := ig.start(m, p, "abduct", day, ev)
						if r.ok:
							_open_scheme(int(r.scheme))
						return r})
	if m.mod("pact") != 0.0 and m.realm != "" and p.realm != "":
		if not world.allies(m.realm).has(p.realm):
			var acc := lf.pact_accept(m, p)
			var why := lf.pact_problem(m, p)
			if why == "" and acc.total <= Lifestyle.PACT_NEED:
				why = "他不肯 (%+d)" % acc.total
			acts.append({"name": "单独结盟", "icon": "rings", "desc": "不用结婚, 一直到你们有人去世", "tip": _parts_text("肯不肯: %+d" % acc.total, acc.parts, false),
					"ok": why == "", "why": why, "harsh": false, "do": func(ev: Array) -> Dictionary: return lf.make_pact(m, p, day, ev)})
	if (m.mod("pact") != 0.0 or m.mod("buy_truce") != 0.0) and m.realm != "" and p.realm != "":
		var why_t := lf.truce_problem(m, p)
		acts.append({"name": "买停战", "icon": "coins", "desc": "花 %d 金币, 停战 %d 年" % [lf.truce_price(m, p), War.TRUCE_YEARS],
				"ok": why_t == "", "why": why_t, "harsh": false, "do": func(_ev: Array) -> Dictionary: return lf.buy_truce(m, p, day)})
	if m.mod("hook_gold") != 0.0 and not ig.hook_on(m, p).is_empty():
		var n := lf.hook_gold(m, p)
		var why := "" if ig.hook_ready(m, p, day) else "把柄五年内用过了"
		if why == "" and n < 5:
			why = "他没钱"
		acts.append({"name": "拿把柄要钱", "icon": "coins", "desc": "他给你 %d 金币, 用掉这次把柄" % n, "ok": why == "", "why": why, "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return lf.cash_hook(m, p, day)})


# ---- 领地建设 (第 15 块): 聚落、区、楼 ----

func _open_county_land() -> void:
	if county > 0:
		_open_land(world.county_at(county).id)


func _open_land(id: String, place := 0) -> void:
	_open_window("land", place, {"county": id})


## 你直辖的地里, 有哪几块闲着、钱也够盖点什么
func _idle_places(m: Person) -> Array:
	if m.gold < Land.BUILD_COST[0] or Land.flat:
		return []
	return world.land.active(m).filter(func(c: Dictionary) -> bool:
		for i in c.places.size():
			if c.places[i].work.is_empty() and world.land.options(m, c, i).any(func(o: Dictionary) -> bool: return o.why == ""):
				return true
		return false)


func _land_cost(o: Dictionary) -> String:
	return "花 %d 金币, %d 天" % [int(o.cost), o.days]


## 一个聚落里: 正在盖的、有的区、空地; 最后一页是建新聚落
func _land_rows(m: Person) -> Array:
	var ld := world.land
	var c: Dictionary = world.by_id[window.county]
	var i: int = window.tab
	var day := clock.day
	var rows := []
	if i >= c.places.size():
		if not c.founding.is_empty():
			var k: Dictionary = c.founding
			rows.append({"name": "正在建: %s" % k.name, "icon": Land.KINDS[k.kind].icon, "desc": "还要 %s 年; 现在不建, 退还没用完的钱" % str(snappedf(maxi(0, int(k.done) - day) / 365.0, 0.1)).trim_suffix(".0"),
					"ok": ld.order_problem(m, c) == "", "why": ld.order_problem(m, c), "harsh": true, "do": func(_ev: Array) -> Dictionary: return ld.cancel(c, -1, day)})
			return rows
		for kind in ["burh", "town", "abbey"]:
			var kd: String = kind
			var cost := ld.cost_of(m, c, "found", kd, 1)
			var why := ld.found_problem(m, c, kd, cost)
			rows.append({"name": "建一座%s" % Land.called(kd, c), "icon": Land.KINDS[kd].icon, "desc": "%s; 花 %d 金币, %s 年" % [Land.KINDS[kd].desc, int(cost), str(snappedf(ld.days_of(m, c, "found", 1) / 365.0, 0.1)).trim_suffix(".0")],
					"ok": why == "", "why": why, "harsh": true, "do": func(_ev: Array) -> Dictionary: return ld.found(m, c, kd, day)})
		return rows
	var place: Dictionary = c.places[i]
	if not place.work.is_empty():
		var k: Dictionary = place.work
		rows.append({"name": "正在盖: %s%s" % [Land.called(k.id, c), " (%s)" % Land.LEVEL_NAMES[int(k.lv)] if int(k.lv) > 1 else ""], "icon": "anvil", "desc": "还要 %d 天; 现在不盖, 退还没用完的钱" % maxi(0, int(k.done) - day),
				"ok": ld.order_problem(m, c) == "", "why": ld.order_problem(m, c), "harsh": true, "do": func(_ev: Array) -> Dictionary: return ld.cancel(c, i, day)})
	for k in place.districts.size():
		var d: Dictionary = place.districts[k]
		var di: int = k
		var names: Array = d.builds.keys().map(func(b: String) -> String: return Land.called(b, c) + (" " + Land.LEVEL_NAMES[int(d.builds[b])] if int(d.builds[b]) > 1 else ""))
		var off: bool = k >= Land.slots(place)
		rows.append({"name": "%s%s" % [Land.called(d.id, c), " (%s)" % Land.LEVEL_NAMES[int(d.lv)] if int(d.lv) > 1 else ""], "icon": Land.DISTRICTS[d.id].icon,
				"desc": "聚落变小了, 用不了" if off else ("、".join(names) + ("; " if not names.is_empty() else "") + ("还能盖 %d 座楼" % (Land.rooms(d) - names.size()) if Land.rooms(d) > names.size() else "楼盖满了")),
				"tip": Land.DISTRICTS[d.id].desc + ("\n" + "\n".join(d.builds.keys().map(func(b: String) -> String: return "%s: %s" % [Land.called(b, c), Land.BUILDS[b].desc])) if not d.builds.is_empty() else ""),
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("land_district", 0, {"county": c.id, "place": i, "d": di})
					return {"ok": true, "text": ""}})
	var free: int = Land.slots(place) - place.districts.size()
	rows.append({"name": "空地" if free > 0 else "没有空地了", "icon": "plus", "desc": "还能盖 %d 个区" % free if free > 0 else "", "ok": free > 0,
			"why": "聚落长到 %d 能再盖一个区" % ((Land.slots(place) - 1) * 200 + 100), "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
				_open_window("land_new", 0, {"county": c.id, "place": i})
				return {"ok": true, "text": ""}})
	return rows


## 挑一个新的区, 或者一个区里的楼 (升级、盖、拆)
func _land_options(m: Person) -> Array:
	var ld := world.land
	var c: Dictionary = world.by_id[window.county]
	var i: int = window.place
	var day := clock.day
	var k: int = window.get("d", -1)
	var rows := []
	for o in ld.options(m, c, i):
		if o.d != k:
			continue
		var x: Dictionary = o
		var d: Dictionary = Land.DISTRICTS[x.id] if x.what == "district" else Land.BUILDS[x.id]
		var name := Land.called(x.id, c)
		if int(x.lv) > 1:
			name += "升到" + Land.LEVEL_NAMES[int(x.lv)]
		var goods := Trade.goods_text(x.id)
		var desc: String = d.desc + (", " + goods if goods != "" else "")
		rows.append({"name": name, "icon": d.get("icon", Land.DISTRICTS[c.places[i].districts[k].id].icon if k >= 0 else "anvil"), "desc": "%s%s; %s" % ["每级" if int(x.lv) > 1 else "", desc, _land_cost(x)],
				"tip": "%s\n%s" % [desc, _land_cost(x)], "ok": x.why == "", "why": x.why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return ld.begin(m, c, i, x, day)})
	if k >= 0 and c.places[i].districts[k].id != "village" and ld.order_problem(m, c) == "":
		rows.append({"name": "拆掉%s" % Land.called(c.places[i].districts[k].id, c), "icon": "torch", "desc": "里面的楼也没了, 不退钱", "ok": true, "why": "", "harsh": true,
				"do": func(_ev: Array) -> Dictionary: return ld.pull_down(c, i, k)})
	return rows


func land_bar_rect(k: int) -> Rect2:
	return Rect2(WINDOW.position.x + 24, WINDOW.position.y + 160 + k * 32, WINDOW.size.x - 48, 28)


## 上面几个聚落的标签, 和聚落、繁荣、掌控、粮食四行的说明
func _make_land_spots() -> void:
	var ld := world.land
	var c: Dictionary = world.by_id[window.county]
	for i in mini(Land.MAX_PLACES, c.places.size() + 1):
		_spot(_win_tab_rect(i, Land.MAX_PLACES), "", _open_land.bind(c.id, i), _window_spots)
	var i: int = window.tab
	if i < c.places.size():
		var s := ld.size_base(c, i)
		_spot(land_bar_rect(0), _parts_text("%s: 能长到 %d" % [c.places[i].name, int(s.total)], s.parts, false), Callable(), _window_spots)
	var g := ld.prosper_gain(c)
	_spot(land_bar_rect(1), _parts_text("繁荣 %d: 税 +%d%%, 攒了 %d%%, 每月 %+.1f%%" % [int(c.prosper), int(c.prosper * Land.PROSPER_TAX * 100), int(c.prosper_xp), g.total], g.parts, true), Callable(), _window_spots)
	var o := ld.control_base(c)
	_spot(land_bar_rect(2), _parts_text("掌控 %d, 每月往 %d 走: 收得到 %d%% 的税和兵" % [int(c.control), int(o.total), int(Land.control_rate(c.control) * 100)], o.parts, false), Callable(), _window_spots)
	var fd := ld.food(c)
	_spot(land_bar_rect(3), "粮食 %d, 这里的人要吃 %d%s%s" % [int(fd[0]), int(fd[1]), "\n从市场买来 %d" % int(c.trade.food) if c.trade.food >= 1.0 else "", "\n不够: 聚落变小, 民心变低" if fd[1] > fd[0] else ""], Callable(), _window_spots)
	var ctl := Land.control_rate(c.control)
	_spot(Rect2(WINDOW.end.x - 226, WINDOW.position.y + 190, 210, 28), "每月 %.2f 金币\n\n税  %.2f\n卖货  %.2f\n市场税  %.2f" % [c.out.gold, c.out.gold - (c.trade.sales + c.trade.toll) * ctl, c.trade.sales * ctl, c.trade.toll * ctl], Callable(), _window_spots)


# ---- 市场 (第 15 块第二版) ----

func _open_market(duchy: String) -> void:
	_open_window("market", 0, {"duchy": duchy})


## 你有地的、或者市场在你国家里的公国
func _markets_rows(m: Person) -> Array:
	var tr := world.trade
	var mine := {}
	for d in tr.markets_of(m) if m.realm != "" else []:
		mine[d] = true
	for c in world.lands_of(m):
		mine[c.duchy] = true
	var rows := []
	for d in mine:
		var id: String = d
		var mk: Dictionary = tr.markets[id]
		var dear := Trade.GOODS.keys().filter(func(g: String) -> bool: return Trade.rate_name(mk.goods[g].price) == "贵" and mk.goods[g].use > 0.0)
		rows.append({"name": "%s的市场" % world.duchies[id].name, "icon": "coins", "desc": "在%s, %s%s" % [tr.hub(id).name, "你的" if tr.hub(id).lord == m.id else tr.owner_of(id).name + "的",
				", 缺" + "、".join(dear.slice(0, 5).map(func(g: String) -> String: return Trade.GOODS[g].name)) if not dear.is_empty() else ""],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_market(id)
					return {"ok": true, "text": ""}})
	return rows


## 市场窗口下面: 市场税、连着的市场、再连一个
func _market_rows(m: Person) -> Array:
	var tr := world.trade
	var d: String = window.duchy
	var toll := int(tr.tolls[d])
	var why := tr.toll_problem(m, d)
	var rows := [{"name": "市场税 %d%%" % toll, "icon": "coins", "desc": "每月收 %.2f 金币; 每 1%% 让这里的地繁荣慢一点" % tr.hub(d).trade.toll,
			"ok": why == "", "why": "市场是%s的" % tr.owner_of(d).name, "harsh": false, "do": func(_ev: Array) -> Dictionary: return tr.set_toll(m, d, (toll + 1) % (Trade.TOLL_MAX + 1))}]
	if tr.owner_of(d)==m:
		var g := world.merchants
		for key in g.s.rights.get(d,{}):
			var holder: String = g.s.rights[d][key].house
			var release: Callable = g.competition.rescind.bind(m,d,key,holder)
			rows.append(_choice("收回"+Trade.GOODS[key].name+"专营","quill",g.exchange.title(holder)+"持有，耗费 30 威望，对方好感减 20","威望不足" if m.prestige<30 else "",func(_ev: Array) -> Dictionary:return release.call(),true))
	for l in tr.links:
		if l.a != d and l.b != d:
			continue
		var x: Dictionary = l
		var o: String = l.b if l.a == d else l.a
		var own: bool = m.realm != "" and l.realm == m.realm
		var steps: Array = tr.path(d, o)
		var lv: int = steps.map(func(k: String) -> int: return int(tr.roads.get(k, {}).get("lv", 0))).min() if not steps.is_empty() else 0
		rows.append({"name": "断开跟%s的调货" % world.duchies[o].name, "icon": "ship" if steps.is_empty() else "banner", "desc": "现在每月调 %d 份货, %s" % [roundi(l.moved), "走海路" if steps.is_empty() else ("路 %d 级" % lv if lv > 0 else "还没有路")],
				"ok": own, "why": "是%s的国王连的" % (world.realm_name(l.realm) if world.realms.has(l.realm) else "别国"), "harsh": true, "do": func(_ev: Array) -> Dictionary: return tr.cut(x)})
	if m.realm != "" and tr.hub(d).holder == m.realm:
		var room := tr.links_of(m).size() < tr.max_links(m)
		rows.append({"name": "跟别的市场连起来", "icon": "plus", "desc": "多的补缺的; 现在 %d 条, 最多 %d 条" % [tr.links_of(m).size(), tr.max_links(m)], "ok": room and tr.markets_of(m).size() > 1,
				"why": "最多连 %d 条" % tr.max_links(m) if not room else "你国家里只有这一个市场", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("market_link", 0, {"duchy": d})
					return {"ok": true, "text": ""}})
	return rows


func _market_link_rows(m: Person) -> Array:
	var tr := world.trade
	var d: String = window.duchy
	var rows := []
	for x in tr.markets_of(m):
		if x == d:
			continue
		var o: String = x
		var why := tr.link_problem(m, d, o)
		rows.append({"name": world.duchies[o].name, "icon": "coins", "desc": "每月大约能调 %d 份货" % int(tr._would_move(d, o)), "ok": why == "", "why": why, "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return tr.link(m, d, o)})
	return rows


func market_cell(i: int) -> Rect2:
	return Rect2(WINDOW.position.x + 24 + (i % 2) * 392, WINDOW.position.y + 158 + (i / 2) * 45, 380, 41)


func _make_market_spots() -> void:
	var mk: Dictionary = world.trade.markets[window.duchy]
	var i := 0
	for g in Trade.GOODS:
		var x: Dictionary = mk.goods[g]
		_spot(market_cell(i), "%s\n每月拿来卖 %.1f 份, 要用 %.1f 份\n价钱是平常的 %d%%" % [Trade.GOODS[g].name, x.make, x.use, int(x.price * 100)], Callable(), _window_spots)
		i += 1


# ---- 文化 (第 14 块) ----

func _open_culture_window(tab := 0) -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_culture(me().culture, tab)


func refresh_exchange() -> void:
	if window.get("kind") != "culture" or int(window.tab) != 5 or player_id == "" or not popup.is_empty():
		return
	var page: int = window.page
	var options := {}
	for key in ["culture","source","inv","who","mode","train","replace","archive"]:
		if window.has(key):
			options[key] = window[key]
	_open_window("culture",5,options)
	if page > 0 and not window.is_empty():
		window.page = mini(page,_win_pages()-1)
		_make_window_spots()


func _open_culture(id: String, tab := 0) -> void:
	_open_window("culture", tab, {"culture": id})


func _branch_link(title: String, desc: String, extra: Dictionary) -> Dictionary:
	extra.culture = window.culture
	return _go_row(title, "book", desc, 4, extra, "culture")


func _branch_rows(p: Person) -> Array:
	var cu := world.cultures
	if p.culture != window.culture:
		return [_branch_link("返回本族文化", "只能为自己的文化选择分支", {}).merged({"do": func(_ev: Array) -> Dictionary:
			_open_culture_window(4)
			return GreatHall.success("")}, true)]
	var rows := []
	var x: Dictionary = cu.all[p.culture]
	var opts := cu.hybrids_for(p)
	if window.has("mix"):
		for o in opts:
			if o.id != window.mix:
				continue
			var y := cu.blend(p, o)
			var lands := world.lands_of(p).filter(func(c: Dictionary) -> bool: return c.folk in [p.culture, o.other])
			var names := lands.map(func(c: Dictionary) -> String: return c.name)
			var tech: Array = y.known.filter(func(i: String) -> bool: return not x.known.has(i))
			var traditions: Array = y.traditions.map(func(t: String) -> String: return Cultures.TRADITIONS[t].name)
			var id: String = o.id
			rows.append(_choice("成为" + o.name, "rings", "花 %d 威望，你和本家未成年的孩子改随新文化" % o.cost,
				o.why, func(ev: Array) -> Dictionary: return cu.merge(p, id, clock.day, ev), true))
			rows.append(_look_row("语言和精神", "book", "%s，%s" % [Cultures.LANGUAGES[y.language], Cultures.ETHOS[y.ethos].name]))
			rows.append(_look_row("传统", "banner", "、".join(traditions)))
			rows.append(_look_row("共 %d 项发明，新增 %d 项" % [y.known.size(), tech.size()], "anvil", "沿用新文化的研究进度",
				"、".join(y.known.map(func(i: String) -> String: return Cultures.INVENTIONS[i].name))))
			rows.append(_look_row("跟随的直辖郡共 %d 个" % names.size(), "hut", "、".join(names.slice(0, 4)) + ("等" if names.size() > 4 else ""), "、".join(names)))
			return rows
	if window.has("ethos"):
		var ethos: String = window.ethos
		for key in cu.new_traditions(p.culture):
			var t: String = key
			var d: Dictionary = Cultures.TRADITIONS[t]
			var title := "%s，选%s" % [Cultures.ETHOS[ethos].name, d.name]
			if x.traditions.size() >= cu.slots(p.culture):
				title += "替换" + Cultures.TRADITIONS[x.traditions.back()].name
			var row := _choice(title, d.icon, d.desc, cu.divergence_problem(p), func(ev: Array) -> Dictionary: return cu.diverge(p, ethos, t, clock.day, ev), true)
			row.tip = "花 %d 威望，首府%s改随新文化，保留所有发明和语言。\n%s" % [Cultures.TRADITION_COST, cu.capital_of(p).name, d.desc]
			rows.append(row)
		return rows
	if window.has("diverge"):
		for name in Cultures.ETHOS:
			if name != x.ethos:
				rows.append(_branch_link("改为" + Cultures.ETHOS[name].name, Cultures.ETHOS[name].desc, {"ethos": name}))
		return rows
	var why := cu.divergence_problem(p)
	var label := "分化出本地文化"
	if why == "":
		label = "分化为" + cu._local_name(p, "本地人")
	var split := _branch_link(label, "花 %d 威望，首府和认同你的廷臣改随新文化，保留语言与发明" % Cultures.TRADITION_COST, {"diverge": true})
	split.ok = why == ""
	split.why = why
	rows.append(split)
	for o in opts:
		rows.append(_branch_link("与%s混合" % Cultures.culture_name(o.other), "接纳度 %d%%，需要 %d%%，花 %d 威望" % [cu.accepted(p.culture, o.other), o.need, o.cost], {"mix": o.id}))
	if opts.is_empty():
		rows.append(_look_row("混合文化", "rings", "领内需有本族和另一种不同祖源的文化"))
	return rows


func _culture_rows(m: Person) -> Array:
	match int(window.tab):
		0:
			return _culture_traditions(m)
		1:
			return _culture_inventions(m)
		2:
			return _culture_others()
		4:
			return _branch_rows(m)
		5:
			return exchange_panel.rows(self,m)
	return _culture_tongues(m)


## 只能看的一行
func _look_row(name: String, icon: String, desc: String, tip := "") -> Dictionary:
	var row := {"name": name, "icon": icon, "desc": desc, "ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary: return {"ok": true, "text": ""}}
	if tip != "":
		row.tip = tip
	return row


func _culture_traditions(m: Person) -> Array:
	var cu := world.cultures
	var id: String = window.culture
	var x: Dictionary = cu.all[id]
	var rows := [_look_row("精神: " + Cultures.ETHOS[x.ethos].name, "torch", Cultures.ETHOS[x.ethos].desc)]
	for t in x.traditions:
		rows.append(_look_row(Cultures.TRADITIONS[t].name, Cultures.TRADITIONS[t].icon, Cultures.TRADITIONS[t].desc))
	if not x.adding.is_empty():
		rows.append(_look_row("正在传开: " + Cultures.TRADITIONS[x.adding.id].name, Cultures.TRADITIONS[x.adding.id].icon, "%s以后算数" % GameDate.text(int(x.adding.done))))
	if m.culture == id:
		var why := cu.add_problem(m, id)
		rows.append({"name": "加一条传统", "icon": "plus", "desc": "%d 威望起, 要 %d 年传开%s" % [int(Cultures.TRADITION_COST), cu.tradition_years(id), "; " + why if why != "" else ""], "ok": true, "why": "", "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary:
					_open_window("tradition", 0, {"culture": id})
					return {"ok": true, "text": ""}})
	return rows


## 挑一条传统: 精神合的在前
func _tradition_rows(m: Person) -> Array:
	var cu := world.cultures
	var id: String = window.culture
	var list := Cultures.TRADITIONS.keys().filter(func(t: String) -> bool: return not cu.has_tradition(id, t) and Cultures._allowed(Cultures.TRADITIONS[t], cu.all[id].heritage))
	var fits := list.filter(func(t: String) -> bool: return Cultures.TRADITIONS[t].likes.has(cu.all[id].ethos))
	var rows := []
	for k in fits + list.filter(func(t: String) -> bool: return not fits.has(t)):
		var t: String = k
		var why := cu.tradition_problem(m, id, t)
		rows.append({"name": Cultures.TRADITIONS[t].name, "icon": Cultures.TRADITIONS[t].icon, "desc": "%s; 花 %d 威望" % [Cultures.TRADITIONS[t].desc, int(cu.tradition_cost(id, t))],
				"tip": Cultures.TRADITIONS[t].desc, "ok": why == "", "why": "%s (%s)" % [why, Cultures.TRADITIONS[t].desc], "harsh": true, "do": func(_ev: Array) -> Dictionary: return cu.add_tradition(m, id, t, clock.day)})
	return rows


## 发明: 学得快的在前, 会了的在后
func _era_rect(i: int) -> Rect2:
	var width := (WINDOW.size.x - 40.0) / 5.0
	return Rect2(WINDOW.position + Vector2(20 + i * width, 154), Vector2(width, 42))


func _show_era(era: int) -> void:
	_open_window("culture", 1, {"culture": window.culture, "era_filter": era})


func _culture_inventions(m: Person) -> Array:
	var cu := world.cultures
	var id: String = window.culture
	var x: Dictionary = cu.all[id]
	var filter := int(window.get("era_filter", -1))
	var list := cu.learnable(id)
	var current := cu.exchange.job(m)
	var head := cu.head_of(id)
	var rate := {}
	for i in list:
		rate[i] = cu.learn_rate(id, i)
	list.sort_custom(func(a: String, b: String) -> bool:
		if (x.focus == a) != (x.focus == b):
			return x.focus == a
		if rate[a].total != rate[b].total:
			return rate[a].total > rate[b].total
		return float(x.progress.get(a, 0.0)) > float(x.progress.get(b, 0.0)))
	var rows := []
	for k in list:
		var i: String = k
		var tech: Dictionary = Cultures.INVENTIONS[i]
		if filter >= 0 and tech.era != filter:
			continue
		var done := float(x.progress.get(i, 0.0))
		var focused: bool = x.focus == i
		var row := _look_row(tech.name + ("  专心学" if focused else ""), _invention_icon(i), Cultures.effect_text(i))
		var per_month: float = cu.learn_rate(id, i, true).total
		var years := ceili((100.0 - done) / maxf(0.001, per_month) / 12.0)
		var eta := ("约 %d 年" if focused else "专注后约 %d 年") % years if per_month > 0.0 else "暂无领地"
		row.merge({"progress": done, "state": "active" if focused else "ready", "estimate": eta,
				"tip": "%s\n%s\n%s" % [row.desc, "\n".join(rate[i].parts.map(func(p: Array) -> String: return "%s  每月 +%.2f%%" % p)),
				"点击设为研究重点" if m == head else "由文化首领决定研究重点"]})
		if current.get("inv","") == i and current.culture == id:
			row.name += "    学艺中" if current.paused == "" else "    学艺暂停"
			row.tip += "\n学艺已另加 %.2f%%，可在学艺页查看详情" % current.gain
			if current.paused == "":
				var extra := cu.exchange.monthly_gain(world.people[current.who],current.mode)
				var remaining: int = CulturalExchange.METHODS[current.mode].months - current.months
				var next := minf(remaining,(100.0-done)/(per_month+extra))
				var rest := maxf(0.0,100.0-done-next*(per_month+extra))
				var months := ceili(next+rest/maxf(0.001,per_month))
				var unit := "%d 个月" % months if months<=12 else "%d 年" % ceili(months/12.0)
				row.estimate = ("约 " if focused else "专注后约 ")+unit
				row.tip += "\n学艺每月另加 %.2f%%，还剩 %d 个月" % [extra,remaining]
		if head == m and m.culture == id and not focused:
			row.nav = false
			row.do = func(_ev: Array) -> Dictionary: return cu.set_focus(m, id, i)
		rows.append(row)
	for i in Cultures.INVENTIONS:
		var tech: Dictionary = Cultures.INVENTIONS[i]
		if (filter >= 0 and tech.era != filter) or list.has(i) or not cu.local_match(id,tech) or not Cultures._allowed(tech, x.heritage):
			continue
		if x.known.has(i):
			continue
		var row := _look_row(tech.name, _invention_icon(i), Cultures.effect_text(i))
		var first_year := int(tech.get("year", Cultures.ERAS[tech.era][1]))
		row.merge({"state": "locked", "estimate": "%s  %d 年起" % [Cultures.ERAS[tech.era][0].trim_prefix("中世纪"), first_year],
				"tip": row.desc + "\n进入%s且达到 %d 年后可研究" % [Cultures.ERAS[tech.era][0], first_year]})
		rows.append(row)
	for i in x.known:
		if filter >= 0 and Cultures.INVENTIONS[i].era != filter:
			continue
		var row := _look_row(Cultures.INVENTIONS[i].name, _invention_icon(i), Cultures.effect_text(i))
		row.merge({"state": "known", "estimate": "已掌握"})
		rows.append(row)
	return rows


func _invention_icon(i: String) -> String:
	var d: Dictionary = Cultures.INVENTIONS[i]
	return Land.DISTRICTS[d.unlock[0]].icon if d.has("unlock") else {"martial": "swords", "stewardship": "coins", "learning": "book", "diplomacy": "decree"}[d.skill]


func _culture_others() -> Array:
	var cu := world.cultures
	var id: String = window.culture
	var list := cu.all.keys().filter(func(o: String) -> bool: return o != id)
	list.sort_custom(func(a: String, b: String) -> bool: return cu.accepted(id, a) > cu.accepted(id, b))
	var rows := []
	for k in list:
		var o: String = k
		var parts := cu.accept_parts(id, o)
		var row := _look_row("%s  接纳度 %d%%" % [Cultures.culture_name(o), int(cu.accepted(id, o))], "book", "%d 块地, %s%s" % [cu.land_count(o), Cultures.ETHOS[cu.all[o].ethos].name, "; 互相好感 -%d" % cu.dislike(id, o) if cu.dislike(id, o) > 0 else ""],
				_parts_text("%s和%s" % [Cultures.culture_name(id), Cultures.culture_name(o)], parts, false))
		row.do = func(_ev: Array) -> Dictionary:
			_open_culture(o)
			return {"ok": true, "text": ""}
		rows.append(row)
	return rows


func _culture_tongues(m: Person) -> Array:
	var cu := world.cultures
	var rows := []
	for k in Cultures.LANGUAGES:
		var lang: String = k
		var who := cu.all.keys().filter(func(o: String) -> bool: return cu.all[o].language == lang and cu.land_count(o) > 0).map(func(o: String) -> String: return Cultures.culture_name(o))
		var talk := "、".join(who) + "说"
		if Cultures.speaks(m, lang):
			rows.append(_look_row(Cultures.LANGUAGES[lang] + "  (你会)", "quill", talk))
			continue
		var mine: bool = m.learning.get("lang", "") == lang
		var why := cu.tongue_problem(m, lang)
		rows.append({"name": "学%s" % Cultures.LANGUAGES[lang] if not mine else "正在学%s  %d%%" % [Cultures.LANGUAGES[lang], int(m.learning.done)], "icon": "quill",
				"desc": "%s; 要 %d 个月, 学会了他们好感 +%d" % [talk, ceili(100.0 / cu.tongue_rate(m)), Cultures.TONGUE_OPINION], "ok": why == "", "why": why, "harsh": not m.learning.is_empty(),
				"do": func(_ev: Array) -> Dictionary: return cu.study(m, lang)})
	return rows


# ---- 王朝 (第 16 块) ----

func _open_dynasty_window(tab := 0) -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	if me().house == "" or not world.houses.has(me().house):
		toast("你没有家族")
		return
	_open_dynasty(me().house, tab)


func _open_dynasty(house: String, tab := 0) -> void:
	if tab == PartitionPanel.TAB:
		PartitionPanel.open(self,0)
		return
	_open_window("dynasty", tab, {"house": me().house if tab>=5 else house})


## 写人名: 是自己就写「你」
func _who(p: Person) -> String:
	return "没有" if p == null else ("你" if p.id == player_id else p.name)


func _dynasty_rows(m: Person) -> Array:
	if int(window.tab) == PartitionPanel.TAB:
		return PartitionPanel.rows(self,m)
	if int(window.tab)==5:
		return KinPanel.rows(self,m)
	if int(window.tab)==6:
		return HousePoliticsPanel.rows(self,m)
	match int(window.tab):
		0:
			return _dynasty_houses()
		1:
			return []
		2:
			return _dynasty_people(m)
	return _dynasty_ties()


func _dynasty_houses() -> Array:
	var dy := world.dynasties
	var d := dy.dyn_of(window.house)
	var gain := dy.gain_parts(d)
	var lv := dy.level(d)
	var rows := [_look_row("名望每月 %+.1f" % gain.total, "tree", "族人越多、头衔越高、嫁娶得越好, 攒得越快", _parts_text("每月 %+.1f" % gain.total, _short_parts(gain.parts), true)),
			_look_row("声势「%s」" % Dynasties.LEVEL_NAMES[lv], "crown", "孩子一出生有 %d 威望, 别家跟你家结亲得 %d 威望" % [int(Dynasties.BIRTH_PRESTIGE * lv), int(Dynasties.MARRY_PRESTIGE * maxi(0, lv - 1))])]
	for t in Dynasties.TRACKS:
		var n := dy.learned(d, t)
		if n > 0:
			rows.append(_look_row("传承「%s」 %d/%d" % [Dynasties.TRACKS[t].name, n, Dynasties.STEPS], Dynasties.TRACKS[t].icon, "; ".join(Dynasties.TRACKS[t].perks.slice(0, n).map(func(x: Array) -> String: return x[0])),
					"\n".join(Dynasties.TRACKS[t].perks.slice(0, n).map(func(x: Array) -> String: return "%s: %s" % [x[0], x[1]]))))
	var hs := dy.houses_of(d).filter(func(h: String) -> bool: return world.houses.has(h) and not world.house_members(h).is_empty())
	hs.sort_custom(func(a: String, b: String) -> bool: return world.house_members(a).size() > world.house_members(b).size())
	for h in hs:
		var id: String = h
		var row := _look_row(world.house_name(id), "house", "家长: %s; %d 个人" % [_who(dy.house_head(id)), world.house_members(id).size()], world.houses[id].desc if world.houses[id].desc != "" else "%d 个人" % world.house_members(id).size())
		row.do = func(_ev: Array) -> Dictionary:
			_open_dynasty(id, 3)
			return {"ok": true, "text": ""}
		rows.append(row)
	return rows


## 族人: 有领地的在前, 再是年纪大的
func _dynasty_people(m: Person) -> Array:
	var dy := world.dynasties
	var list := dy.members(dy.dyn_of(window.house))
	var rank := {}
	for p in list:
		rank[p.id] = dy._might(p)
	list.sort_custom(func(a: Person, b: Person) -> bool: return rank[a.id] > rank[b.id] if rank[a.id] != rank[b.id] else a.birth_day < b.birth_day)
	var rows := []
	for x in list:
		var q: Person = x
		var bits := []
		if dy.is_dynasty_head(q):
			bits.append("王朝长")
		elif dy.house_head(q.house) == q:
			bits.append("家长")
		if world.title_of(q) != "":
			bits.append(world.title_of(q))
		var rel := world.relation(m, q)
		if rel != "":
			bits.append("你的" + rel)
		if q.has_trait(Dynasties.OUT):
			bits.append("剥夺了继承权")
		if q.has_trait(Dynasties.BLAMED):
			bits.append("被谴责")
		if dy.houses_of(dy.dyn_of(q.house)).size() > 1:
			bits.append(world.house_name(q.house))
		if bits.is_empty():
			bits.append(q.culture_name())
		rows.append({"name": "%s (%d 岁)" % [q.name, q.age(clock.day)], "person": q, "icon": "bust", "desc": ", ".join(bits), "ok": true, "why": "", "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary:
					show_person(q.id)
					if q.id != player_id:
						_open_actions()
					return {"ok": true, "text": ""}})
	return rows


func _dynasty_ties() -> Array:
	var dy := world.dynasties
	var rows := []
	for x in dy.ties_of(window.house):
		var o: String = x[0]
		var t: Dictionary = x[1]
		var lv := int(t.lv)
		var say := ""
		if t.xp != 0.0:
			var to := clampi(lv + signi(int(t.xp)), -3, 3)
			if to != lv:
				say = "往「%s」走了 %d%%" % [Dynasties.TIES[to], int(absf(t.xp))]
		var last: Array = t.log[-1] if not t.log.is_empty() else []
		if not last.is_empty() and int(last[0]) > 0:
			say += ("; " if say != "" else "") + "%d 年%s" % [GameDate.from_day(int(last[0]))[0], last[1]]
		elif say == "" and not last.is_empty():
			say = last[1]
		var tip := "%s\n好感 %+d%s" % [Dynasties.TIES[lv], lv * Dynasties.TIE_OPINION, ", 说亲 %+d" % (Dynasties.TIE_MATCH * signi(lv)) if lv != 0 else ""]
		for g in t.log:
			tip += "\n%s%s" % ["%d 年" % GameDate.from_day(int(g[0]))[0] if int(g[0]) > 0 else "", g[1]] + (" (%+d%%)" % int(g[2]) if int(g[2]) != 0 else "")
		var row := _look_row("%s: %s" % [world.house_name(o), Dynasties.TIES[lv]], "swords" if lv < 0 else ("rings" if lv > 0 else "house"), say, tip)
		row.do = func(_ev: Array) -> Dictionary:
			_open_dynasty(o, 0)
			return {"ok": true, "text": ""}
		rows.append(row)
	return rows


func legacy_rect(i: int, k: int) -> Rect2:
	var w := (WINDOW.size.x - LEGACY_X - 24 - 40) / Dynasties.STEPS
	return Rect2(WINDOW.position.x + LEGACY_X + k * (w + 10), WINDOW.position.y + LEGACY_TOP + i * LEGACY_H, w, LEGACY_H - 18)


func _make_legacy_spots(m: Person) -> void:
	var dy := world.dynasties
	var d := dy.dyn_of(window.house)
	var i := 0
	for t in Dynasties.TRACKS:
		var n := dy.learned(d, t)
		for k in Dynasties.STEPS:
			var perk: Array = Dynasties.TRACKS[t].perks[k]
			var say := "有了"
			if k > n:
				say = "要先学「%s」" % Dynasties.TRACKS[t].perks[k - 1][0]
			elif k == n:
				var why := dy.learn_problem(m, t) if dy.same(m.house, window.house) else "不是你的王朝"
				say = why if why != "" else "点两次学会, 花 %d 名望" % int(dy.next_cost(d))
			elif t == "blood" and k == 3:
				say = "挑了「%s」" % Traits.get_trait(dy.all[d].look).name
			_spot(legacy_rect(i, k), "%s\n%s\n%s" % [perk[0], perk[1], say], _pick_legacy.bind(t, k), _window_spots)
		i += 1


func _pick_legacy(track: String, k: int) -> void:
	var dy := world.dynasties
	var m := me()
	if not dy.same(m.house, window.house) or k != dy.learned(dy.dyn_of(m.house), track):
		return
	var why := dy.learn_problem(m, track)
	if why != "":
		toast("%s: %s" % [Dynasties.TRACKS[track].perks[k][0], why])
	elif track == "blood" and k == 3:
		_open_window("look")
	elif _sure(track, "学「%s」" % Dynasties.TRACKS[track].perks[k][0]):
		toast(dy.learn(m, track).text)
		_open_dynasty_window(1)


## 「家族相」挑哪一样
func _look_pick_rows(m: Person) -> Array:
	var rows := []
	for x in Dynasties.LOOKS:
		var id: String = x
		var info := Traits.get_trait(id)
		rows.append({"name": info.name, "icon": "p_" + (id.left(id.length() - 2) if id.ends_with("_1") else id), "desc": info.desc, "ok": true, "why": "", "harsh": true,
				"do": func(_ev: Array) -> Dictionary: return world.dynasties.learn(m, "blood", id)})
	return rows


## 王朝长对族人办的事
func _kin_actions(m: Person, p: Person, day: int, acts: Array) -> void:
	var dy := world.dynasties
	if Dynasties.off or not dy.is_dynasty_head(m) or not dy.same(m.house, p.house):
		return
	var list := [["restore", "恢复继承权", "crown"] if p.has_trait(Dynasties.OUT) else ["disinherit", "剥夺继承权", "crown"],
			["forgive", "原谅他", "decree"] if p.has_trait(Dynasties.BLAMED) else ["denounce", "当众谴责", "torch"]]
	if dy.claim_on(p) != "" and not m.claims.has(dy.claim_on(p)) and p.realm != world.realm_of_person(m):
		list.append(["claim", "要他的头衔", "quill"])
	if not dy.kin_wars(p).is_empty():
		list.append(["stop", "叫他停手", "banner"])
	for x in list:
		var kind: String = x[0]
		var why := dy.act_problem(m, p, kind)
		acts.append({"name": x[1], "icon": x[2], "desc": dy.act_desc(m, p, kind), "ok": why == "", "why": why, "harsh": true,
				"do": func(ev: Array) -> Dictionary: return dy.act(m, p, kind, day, ev)})


# ---- 派系 (第 11 块) ----

func _open_factions_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("factions")


func _open_faction(id: int) -> void:
	if player_id != "":
		_open_window("faction", 0, {"faction": id})


## 你在哪个国家的派系里说得上话: 你是国王就看你的国家, 你是封臣就看你的国王的国家
func _faction_realm(m: Person) -> String:
	return m.realm if m.realm != "" else m.liege_realm


## 派系窗口: 现在有的派系; 你是封臣的话还能自己拉一个
func _factions_rows(m: Person) -> Array:
	var fs := world.factions
	var rid := _faction_realm(m)
	var rows := []
	rows.append_array(fs.accords.ledger(self,m))
	for war in world.warfare.wars_of(m.id):
		if war.has("f"):
			rows.append({"name": _war_title(war), "icon": "swords", "desc": "%s, 战争分数 %+d" % [war.label, int(world.warfare.score(war).total * world.warfare.side(war, m.id))],
					"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
						_open_war(int(war.id))
						return {"ok": true, "text": ""}})
	for f in fs.against(rid):
		var fid: int = f.id
		var who: String = ", 带头的是%s" % world.people[f.leader].name if f.leader != "" else ""
		rows.append({"name": fs.label(f) + (" (你在里面)" if f.members.has(m.id) else ""), "icon": "torch",
				"desc": "%s力量 %d%%, 不满 %d%%%s" % ["%d 个人, " % f.members.size() if f.kind != "peasants" else "", int(fs.power(f) * 100), int(f.discontent), who],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_faction(fid)
					return {"ok": true, "text": ""}})
	var k := world.liege_of(m)
	if m.realm == "" and k != null and k.realm != "" and fs.faction_of(m.id).is_empty():
		var why := fs.problem(m, k)
		var day := clock.day
		var have: Array = fs.against(rid).map(func(f: Dictionary) -> String: return f.kind + f.claimant)
		var picks := [["liberty", "", "拉派系: 争取少交", "合同都降一档"], ["independence", "", "拉派系: 独立", "各自当国王"]]
		if world.government(m) != "feudal":
			picks.pop_front()
		for q in fs.claimants(rid).slice(0, 6):
			picks.append(["claimant", q.id, "拉派系: 拥立%s" % ("自己" if q == m else q.name), "让%s当国王" % ("你" if q == m else q.name)])
		for pk in picks:
			if have.has(pk[0] + pk[1]):
				continue
			var no: String = why if why != "" else ("你的合同已经是最少的了" if pk[0] == "liberty" and m.contract == 0 else "")
			rows.append({"name": pk[2], "icon": "plus", "desc": pk[3], "ok": no == "", "why": no, "harsh": false,
					"do": func(ev: Array) -> Dictionary: return fs.create(m, pk[0], pk[1], day, ev)})
	return rows


## 一个派系: 你能做的事, 再是参加的人 (按兵多少排)
func _faction_rows(m: Person, id: int) -> Array:
	var fs := world.factions
	var f := fs.by_id(id)
	var rows := []
	if f.is_empty():
		return rows
	if window.get("envoy","")!="":
		return fs.accords.panel(self,m,f)
	var day := clock.day
	if f.leader == m.id:
		rows.append({"name": "送最后通牒", "icon": "decree", "desc": "国王不答应就打内战", "ok": true, "why": "", "harsh": true,
				"do": func(ev: Array) -> Dictionary: return fs.send(f, day, ev)})
	if f.members.has(m.id):
		var stuck: bool = int(f.forced.get(m.id, 0)) > day
		rows.append({"name": "退出", "icon": "banner", "desc": "不跟他们闹了", "ok": not stuck, "why": "你是被人攥着把柄逼进来的", "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return fs.leave(m)})
	elif f.kind != "peasants" and m.realm == "" and world.liege_of(m) == fs.king_of(f) and fs.king_of(f) != null:
		var why := fs.problem(m, fs.king_of(f), f)
		if why == "" and not fs.faction_of(m.id).is_empty():
			why = "你已经在别的派系里了"
		rows.append({"name": "参加", "icon": "plus", "desc": "你的兵算进他们的力量", "ok": why == "", "why": why, "harsh": false,
				"do": func(ev: Array) -> Dictionary: return fs.join(m, f, ev)})
	if f.kind == "claimant" and f.claimant != m.id:
		rows.append(_faction_person(world.people[f.claimant], "想让他当国王"))
	var list: Array = f.members.map(func(x: String) -> Person: return world.people[x])
	list.sort_custom(func(a: Person, b: Person) -> bool: return fs.troops(a) > fs.troops(b))
	for v in list:
		if v == m:
			continue
		var k := fs.king_of(f)
		var member_row := _faction_person(v, "%s%d 个兵, 对%s好感 %+d" % ["带头, " if v.id == f.leader else "", int(fs.troops(v)), "你" if k == m else "国王", v.opinion_of(k).total])
		rows.append(fs.accords.talk(self,m,v,f,member_row) if k == m else member_row)
	for cid in f.counties:
		var c: Dictionary = world.by_id[cid]
		rows.append({"name": c.name, "icon": "tower", "desc": "民心 %+d" % int(c.mood), "ok": true, "why": "", "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary:
					close_window()
					_focus_counties([c])
					return {"ok": true, "text": ""}})
	return rows


func _faction_person(p: Person, desc: String) -> Dictionary:
	return {"name": "%s %s" % [world.title_of(p), p.name] if world.title_of(p) != "" else p.name, "icon": "bust", "desc": desc,
			"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
				show_person(p.id)
				_open_actions()
				return {"ok": true, "text": ""}}


# ---- 军队、打仗 (第 6 块) ----

func _open_army_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("army")


func _open_war(id: int) -> void:
	if player_id != "":
		_open_window("war", 0, {"war": id})


## 一场仗的名字: 「威塞克斯 对 维京大军」(进攻方在前)
func _war_title(war: Dictionary) -> String:
	if war.cb == "landing":
		return war.label
	if war.has("f"):
		return "%s 对 %s" % ["农民起义" if war.cb == "peasants" else "造反的封臣", _side_name(war.defender)]
	return "%s 对 %s" % [_side_name(war.attacker), _side_name(war.defender)]


func _side_name(pid: String) -> String:
	if not world.people.has(pid):
		return "?"
	var p: Person = world.people[pid]
	return world.realm_name(p.realm) if p.realm != "" and world.realms.has(p.realm) else p.name


## 军队现在在干什么
func _army_status(a: Dictionary) -> String:
	var wf := world.warfare
	var here: String = world.by_id[a.loc].name
	if int(a.battle) != -1:
		return "正在%s打仗" % here
	if int(a.gather) > 0:
		return "在%s集合, 还要 %d 天" % [here, int(a.gather)]
	if int(a.retreat) > 0:
		return "打输了, 正在撤退"
	if not a.path.is_empty():
		var days := 0
		for i in a.path.size():
			days += maxi(1, ceili(float(a.path[i][1]) - (a.leg if i == 0 else 0.0)))
		return "正在去%s，还要 %d 天" % [world.by_id[a.path.back()[0]].name, days]
	if a.has("raid"):
		if int(a.raid.need) > 0:
			return "正在搜掠%s，还要 %d 天" % [here, int(a.raid.need) - int(a.raid.days)]
		return "劫掠队停在%s" % here
	if wf.sieges.has(a.loc):
		return "正在围%s: %d%%" % [here, int(100.0 * wf.sieges[a.loc].progress / wf.siege_needed(world.by_id[a.loc]))]
	return "停在%s" % here


func _select_army(id: int) -> void:
	map.selected_army = id
	var a: Dictionary = world.warfare.armies.get(id, {})
	if not a.is_empty():
		map.focus(world.warfare.army_pos(a), maxf(map.zoom(), 0.9))
	map.overlay.queue_redraw()


## 军队窗口: 你的军队 (征兵、解散、谁带兵), 在打的仗
func _army_rows(m: Person) -> Array:
	var wf := world.warfare
	var day := clock.day
	var rows := []
	var a := FieldPanel.current(self, m)
	if not a.is_empty():
		var aid: int = a.id
		if int(a.battle) != -1:
			rows.append(_battle_row(a))
		rows.append({"name": "%s    %d 人" % [FieldPanel.label(a), int(wf.soldiers(a))], "icon": "swords", "desc": _army_status(a),
				"tip": "%s\n农民兵每月 %.1f 金币, 常备兵 %.1f %s" % [_army_kinds(a), wf.upkeep(a), world.troops.pay(m), world.troops.currency(m)],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					close_window()
					_select_army(aid)
					return {"ok": true, "text": "右键行军，Shift 加右键设途经地"}})
		var c: Person = world.people.get(a.commander)
		rows.append({"name": "带兵的人: %s" % (c.name if c != null else "没有"), "icon": "helmet",
				"desc": ("军事 %d" % c.skill("martial", day)) if c != null else "没人带兵, 打仗没有优势",
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("commander", 0, {"army_id":aid})
					return {"ok": true, "text": ""}})
		if c != null:
			rows.back().person = c
		if a.has("raid"):
			var back: bool = wf.raids.home(m, world.by_id[a.loc]) and a.path.is_empty()
			var busy := int(a.battle) != -1 or int(a.raid.need) > 0
			rows.append({"name": "带队回国", "icon": "banner",
					"desc": "战利品 %d / %d 份，回国换金币和威望" % [int(a.raid.loot), wf.raids.capacity(a)],
					"tip": "每份换 1 金币和 1 威望，战败会丢掉全部战利品",
					"ok": not back and not busy, "why": "已在本国" if back else "正在搜掠或交战", "harsh": false,
					"do": func(_ev: Array) -> Dictionary: return wf.raids.return_home(a)})
		if not a.has("raid"):
			rows.append_array(FieldPanel.rows(self, a))
		var why := wf.can_disband(a)
		var many := wf.armies_of(m.id).size() > 1
		rows.append({"name": "解散全部军队" if many else "解散军队", "icon": "banner", "desc": "同次征召的部队一并回乡" if many else "士兵回家，停止支付军费",
				"ok": why == "", "why": why, "harsh": many, "do": func(_ev: Array) -> Dictionary:
					map.selected_army = -1
					return wf.disband(a)})
	else:
		var why := wf.can_raise(m)
		var lv := wf.levy_of(m)
		var extra := (", 不用养的 %d 人" % int(lv.special)) if lv.special > 0.0 else ""
		rows.append({"name": "征兵", "icon": "swords",
				"desc": "农民兵 %d 人 (补到 %d 成)%s, 常备兵和雇佣兵 %d 人" % [int(lv.levy), roundi(m.levy_ratio * 10), extra, int(world.troops.men_with({"owner": m.id}))],
				"tip": "在都城集合, 国家越大越久\n农民兵每 1000 人每月 %d 金币, 常备兵按战时算\n征起来每月农民兵 %.1f 金币，常备兵 %.1f %s" % [int(War.UPKEEP_PER_1000), lv.levy / 1000.0 * War.UPKEEP_PER_1000, world.troops.pay_out(m), world.troops.currency(m)],
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary:
					var r := wf.raise(m, day)
					if r.ok:
						map.selected_army = int(wf.army_of(m.id).id)
					return r})
		if wf.raids.eligible(m):
			var reason := wf.raids.problem(m)
			var sail := wf.raids.ships(m)
			rows.append({"name": "召集劫掠队", "icon": "ship" if sail else "torch",
					"desc": ("可乘长船出海" if sail else "只能走陆路去邻地") + "，军费减半，不占地",
					"tip": "右键选目标，搜掠期间不能移动\n战利品带回本国才入账，战败会被夺走\n有停战约定的国家和盟友不能劫掠",
					"ok": reason == "", "why": reason, "harsh": false, "do": func(_ev: Array) -> Dictionary:
						var r := wf.raids.muster(m, day)
						if r.ok:
							map.selected_army = int(wf.army_of(m.id).id)
							map.overlay.queue_redraw()
						return r})
	var raider := wf.raids.threat(m.id)
	if not raider.is_empty():
		var why := wf.can_raise(m) if a.is_empty() else ""
		if a.has("raid"):
			why = "先让劫掠队回国解散"
		rows.append({"name": "拦截劫掠队", "icon": "helmet",
				"desc": "%s附近有 %d 名来敌" % [world.by_id[raider.loc].name, int(wf.soldiers(raider))],
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary:
					if wf.army_of(m.id).is_empty():
						var r := wf.raise(m, day)
						if not r.ok:
							return r
					var guard := FieldPanel.current(self, m)
					map.selected_army = int(guard.id)
					return wf.order_move(guard, raider.loc)})
	for war in wf.wars_of(m.id):
		var wid: int = war.id
		var sc := int(wf.score(war).total * wf.side(war, m.id))
		rows.append({"name": _war_title(war), "icon": War.CB_ICONS.get(war.cb, "swords"),
				"desc": "%s: %s, 战争分数 %+d, 打了 %d 个月" % [War.cb_name(war.cb), war.label, sc, int(war.months)],
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_war(wid)
					return {"ok": true, "text": ""}})
	if wf.wars_of(m.id).is_empty() and raider.is_empty() and not a.has("raid"):
		var tr := world.troops
		if not tr.off:
			var units := PackedStringArray()
			for troop in tr.regs.get(m.id, []):
				units.append("%s %d" % [Troops.info(troop.type).name, int(troop.men)])
			var composition := "尚未招募常备兵" if units.is_empty() else "、".join(units)
			rows.append(_army_link(1, "swords", "常备兵   %d / %d 队" % [tr.used(m), tr.slots(m)], composition))
			var knights := tr.knights_of(m)
			var best := "尚未任命骑士"
			if not knights.is_empty():
				var champion: Person = knights[0]
				for knight in knights:
					if knight.skill("prowess", day) > champion.skill("prowess", day):
						champion = knight
				best = "武力最高   %s   %d" % [champion.name, champion.skill("prowess", day)]
			rows.append(_army_link(2, "helmet", "骑士   %d / %d 人" % [knights.size(), tr.knight_slots(m)], best))
			rows.append(_army_link(3, "coins", "雇佣兵   %d / %d 支" % [tr.hired(m).size(), tr.band_limit(m)], "国库有 %d 金币，查看各地佣兵团与雇价" % int(m.gold)))
		rows.append({"name": "和平时期", "icon": "decree", "desc": "选择对方君主，在「互动」里查看宣战理由",
				"ok": false, "why": "当前没有战争", "hint": true, "harsh": false, "do": func(_ev: Array) -> Dictionary: return {"ok": false, "text": ""}})
	return rows


func _army_link(tab: int, icon: String, title: String, detail: String) -> Dictionary:
	return {"name": title, "icon": icon, "desc": detail, "ok": true, "why": "", "nav": true, "harsh": false,
			"do": func(_ev: Array) -> Dictionary:
				_open_window("army", tab)
				return {"ok": true, "text": ""}}


## 军队里都有什么兵: 「农民兵 1200、弓箭手 97」
func _army_kinds(a: Dictionary) -> String:
	return "、".join(world.troops.summary(a).map(func(x: Array) -> String: return "%s %d" % x))


## 正在打的这一仗: 两边几个人, 谁被克了
func _battle_row(a: Dictionary) -> Dictionary:
	var wf := world.warfare
	var b: Dictionary = wf.battles.get(int(a.battle), {})
	var left: Array = b.a if b.a.has(a.id) else b.b
	var right: Array = b.b if b.a.has(a.id) else b.a
	var mine := wf._units(wf._side(left))
	var foes := wf._units(wf._side(right))
	var words := []
	for x in [["你的", world.troops.countered(mine, foes)], ["对方的", world.troops.countered(foes, mine)]]:
		for c in x[1]:
			words.append("%s%s少打 %d%%" % [x[0], Troops.CATS[c], int(float(x[1][c]) * 100)])
	return {"name": "这一仗: 你 %d 人, 对方 %d 人" % [int(wf._side_men(left)), int(wf._side_men(right))], "icon": "torch",
			"desc": "谁也没克谁" if words.is_empty() else "、".join(words.slice(0, 4)), "tip": "你这边: %s\n对方: %s" % [_kinds_of(left), _kinds_of(right)] + ("\n" + "\n".join(words) if not words.is_empty() else ""),
			"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary: return {"ok": true, "text": ""}}


func _kinds_of(ids: Array) -> String:
	return "; ".join(world.warfare._side(ids).map(func(x: Dictionary) -> String: return _army_kinds(x)))


## 一种兵的说明
func _type_tip(t: String) -> String:
	var i: Dictionary = Troops.TYPES[t]
	var lines := [i.name]
	if i.has("siege"):
		lines.append("不打仗, 围城每天多 %.1f 点" % float(i.siege))
	else:
		lines.append("伤害 %d, 韧性 %d" % [int(i.dmg), int(i.tough)] + (", 追击 %d" % int(i.chase) if i.chase > 0.0 else "") + (", 掩护 %d" % int(i.screen) if i.screen > 0.0 else ""))
		lines.append("农民兵的伤害和韧性都是 10")
	if not i.beats.is_empty():
		lines.append("克" + "、".join(i.beats.keys().map(func(c: String) -> String: return Troops.CATS[c])))
	for x in [["good", "厉害"], ["bad", "不行"]]:
		if not i[x[0]].is_empty():
			lines.append("在%s%s" % ["、".join(i[x[0]].map(func(k: String) -> String: return Land.TERRAIN[k].name)), x[1]])
	lines.append("每 %d 人平时每月 %.2f %s, 打仗 %.2f" % [int(i.men), i.idle, world.troops.currency(me()), i.raised])
	return "\n".join(lines)


func _type_short(t: String) -> String:
	var i: Dictionary = Troops.TYPES[t]
	if i.has("siege"):
		return "围城每天 +%.1f" % float(i.siege)
	return ("克" + "、".join(i.beats.keys().map(func(c: String) -> String: return Troops.CATS[c]))) if not i.beats.is_empty() else ""


## 常备兵: 一队一行, 最后是招新的
func _reg_rows(m: Person) -> Array:
	var tr := world.troops
	var rows := []
	var list := tr.of(m)
	for i in list.size():
		var r: Dictionary = list[i]
		var n: int = i
		rows.append({"name": "%s %d/%d 人" % [Troops.TYPES[r.type].name, int(r.men), int(Troops.full(r))], "icon": Troops.TYPES[r.type].icon,
				"desc": _type_short(r.type) + (", 不用养, 死了不补" if r.get("free", false) else ", 平时每月 %.1f %s" % [int(r.size) * float(Troops.TYPES[r.type].idle), tr.currency(m)]),
				"tip": _type_tip(r.type), "ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("reg", 0, {"reg": n})
					return {"ok": true, "text": ""}})
	rows.append({"name": "招一队新的", "icon": "plus", "desc": "满了" if tr.used(m) >= tr.slots(m) else "挑一种兵", "ok": true, "why": "", "harsh": false, "nav": true,
			"do": func(_ev: Array) -> Dictionary:
				_open_window("recruit")
				return {"ok": true, "text": ""}})
	return rows


func _reg_actions(m: Person, i: int) -> Array:
	var tr := world.troops
	if i >= tr.of(m).size():
		return []
	var r: Dictionary = tr.of(m)[i]
	var why := tr.grow_problem(m, r)
	return [{"name": "多招 %d 人" % int(Troops.TYPES[r.type].men), "icon": "plus", "desc": "花 %d %s, 现在满员 %d 人" % [int(tr.cost(m, r.type)), tr.currency(m), int(Troops.full(r))], "tip": _type_tip(r.type),
				"ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return tr.grow(m, r)},
			{"name": "解散这一队", "icon": "banner", "desc": "免去军费，招募花费不退",
				"ok": true, "why": "", "harsh": true, "do": func(_ev: Array) -> Dictionary: return tr.dismiss(m, r)}]


func _recruit_rows(m: Person) -> Array:
	var tr := world.troops
	var rows := []
	for x in tr.shown(m):
		var t: String = x
		var why := tr.recruit_problem(m, t)
		rows.append({"name": "%s, %d %s" % [Troops.TYPES[t].name, int(tr.cost(m, t)), tr.currency(m)], "icon": Troops.TYPES[t].icon, "desc": "%d 人, %s, 平时每月 %.2f %s" % [int(Troops.TYPES[t].men), _type_short(t), Troops.TYPES[t].idle, tr.currency(m)],
				"tip": _type_tip(t), "ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary: return tr.recruit(m, t)})
	return rows


## 骑士: 上场的在前; 点一下换成不上场, 再点一下点名上场
func _knight_rows(m: Person) -> Array:
	var tr := world.troops
	var on := tr.knights_of(m)
	var rows := []
	for x in on + tr.candidates(m).filter(func(c: Person) -> bool: return not on.has(c)):
		var q: Person = x
		var fights := on.has(q)
		var bits := [("点了名上场" if tr.ordered(m, q) == "yes" else "上场") if fights else ("你不让他上场" if tr.ordered(m, q) == "no" else "没上场")]
		var rel := world.relation(m, q)
		if rel != "":
			bits.append("你的" + rel)
		if world.title_of(q) != "":
			bits.append(world.title_of(q))
		var honour: Dictionary = world.grand.honours.get(m.id,{})
		if honour.get("who") == q.id:
			bits.append("%s %d 级" % [honour.name, world.grand.rank(honour)])
		if q.has_trait("wounded"):
			bits.append("有伤")
		rows.append({"name": "%s (武力 %d)" % [q.name, q.skill("prowess", clock.day)], "person": q, "icon": "helmet", "desc": ", ".join(bits),
				"tip": "%d 岁\n顶 %d 个农民兵" % [q.age(clock.day), int(q.skill("prowess", clock.day) * Troops.KNIGHT_DMG / 10.0 * tr.knight_power(m))],
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return tr.order(m, q, "no" if fights else "yes")})
	return rows


## 雇佣兵: 五支船队
func _band_rows(m: Person) -> Array:
	var tr := world.troops
	var rows := []
	for x in Troops.BANDS:
		var id: String = x
		var b: Dictionary = tr.bands[id]
		var mine: bool = b.by == m.id
		var why := tr.extend_problem(m, id) if mine else tr.hire_problem(m, id)
		var kinds := "、".join(b.regs.map(func(r: Dictionary) -> String: return "%s %d" % [Troops.TYPES[r.type].name, int(r.men)]))
		var left := maxi(1, roundi((int(b.until) - clock.day) / 30.4))
		rows.append({"name": "%s: %d 人, %d 金币" % [tr.band_name(id), tr.band_men(id), int(tr.price(m, id))], "icon": "ship",
				"desc": ("还干 %d 个月, 再花 %d 金币多干三年" % [left, int(tr.price(m, id))]) if mine else "%s、骑士 %d 个; 干三年, 不用再养" % [kinds, int(Troops.BANDS[id].knights)],
				"tip": "%s\n%s、骑士 %d 个 (武力 %d)\n干三年, 不用再养" % ["雇着呢, 还干 %d 个月" % left if mine else "老家在%s" % world.by_id[Troops.BANDS[id].home].name, kinds, int(Troops.BANDS[id].knights), Troops.BAND_KNIGHT],
				"ok": why == "", "why": why, "harsh": true, "do": func(_ev: Array) -> Dictionary: return tr.extend(m, id) if mine else tr.hire(m, id)})
	return rows


## 赢了 / 输了会怎样 (s: 1 进攻方赢, -1 防守方赢)
func _outcome(war: Dictionary, s: int) -> String:
	var att: Person = world.people[war.attacker]
	if war.cb == "landing":
		return "%s取得王位" % att.name if s == 1 else "海外军队撤退"
	if war.has("f"):
		if s == 1:
			if war.cb == "peasants":
				return "%s各自独立, 或者十年少交一半钱" % "、".join(war.f.counties.map(func(id: String) -> String: return world.by_id[id].name))
			return world.factions.demand(war.f)
		return "带头的%s被关进大牢" % att.name if war.cb == "peasants" else "造反的 %d 个人都关进大牢" % war.attackers.size()
	if s == -1:
		match war.cb:
			"claim":
				return "宣称没了"
			"independence":
				return "%s被关进大牢" % att.name
		return "%s赔 %d 金币" % [att.name, War.loser_pays(world.income(att).gold)]
	match war.cb:
		"vassalize":
			return "%s当%s的封臣" % [world.people[war.defender].name, att.name]
		"rescue":
			return war.label.trim_prefix("救出") + "放出来"
		"claim":
			var q: Person = world.people.get(war.claimant, att)
			if war.target.begins_with("realm:"):
				return "%s当%s的国王" % [q.name, world.realm_name(war.target.substr(6))] if world.realms.has(war.target.substr(6)) else "%s当国王" % q.name
			return "%s归%s" % [world.by_id[war.target.substr(7)].name, q.name]
		"independence":
			return "%s自立为王" % att.name
		"punitive":
			return "%s赔 %d 金币" % [world.people[war.defender].name, War.loser_pays(world.income(world.people[war.defender]).gold)]
	return "%s归%s" % ["、".join(war.targets.map(func(id: String) -> String: return world.by_id[id].name)), _side_name(war.attacker)]


## 战争窗口: 下面是能做的事 (逼他答应、求和、花钱求和、投降、叫盟友)
func _war_rows(m: Person, war_id: int) -> Array:
	var wf := world.warfare
	var war := wf.war_by_id(war_id)
	var rows := []
	if war.is_empty():
		return rows
	var day := clock.day
	var s := wf.side(war, m.id)
	var sc: float = wf.score(war).total * s
	var lead: bool = war.attacker == m.id or war.defender == m.id
	if not lead:
		rows.append({"name": "你是来帮忙的", "icon": "decree", "desc": "只有两边带头的人能谈和; 你的军队可以帮着打",
				"ok": false, "why": "只有带头的人能谈和", "harsh": false, "do": func(_ev: Array) -> Dictionary: return {"ok": false, "text": ""}})
		return rows
	var other: Person = world.people[war.defender if s == 1 else war.attacker]
	rows.append({"name": "逼他答应" if s == 1 else "逼他认输", "icon": "crown", "desc": _outcome(war, s) + "; 停战 5 年",
			"ok": sc >= 100.0, "why": "战争分数到 100 才行 (现在 %+d)" % int(sc), "harsh": true,
			"do": func(ev: Array) -> Dictionary:
				wf.end_war(war, "attacker" if s == 1 else "defender", day, ev)
				return {"ok": true, "text": "打赢了: " + _outcome(war, s)}})
	if not war.has("f") and world.faith.can_baptize(m, other):
		rows.append({"name": "逼他受洗", "icon": "cross", "desc": "他改信%s, 认你当教父, 你虔诚 +%d; 不要地也不要钱" % [Rites.rite_name(m.own_rite()), int(Faith.BAPTISM_PIETY)],
				"ok": sc >= 100.0, "why": "战争分数到 100 才行 (现在 %+d)" % int(sc), "harsh": true,
				"do": func(ev: Array) -> Dictionary:
					war.baptize = true
					wf.end_war(war, "attacker" if s == 1 else "defender", day, ev)
					return {"ok": true, "text": "%s受洗了" % other.name}})
	var kid: Person = world.household.hostage_pick(other) if not war.has("f") and war.cb != "independence" and m.realm != "" and other.realm != "" else null
	if kid != null:
		var on: bool = war.get("hostage", false)
		rows.append({"name": "打赢了要人质: %s" % ("要" if on else "不要"), "icon": "cradle", "desc": "%s的%s%s (%d 岁) 来你这里住到 16 岁, 他再打你多丢 %d 威望" % [other.name, "女儿" if kid.female else "儿子", kid.name, kid.age(day), int(War.HOSTAGE_BREAK)],
				"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary:
					war.hostage = not on
					return {"ok": true, "text": ""}})
	var white_ok := wf.takes_white(war, -s)
	rows.append({"name": "求和 (平局)", "icon": "decree",
			"desc": "造反的人都算有罪" if war.has("f") and war.cb not in ["peasants", "landing"] else "两边都不拿东西, 停战 5 年%s" % ((", 你丢 %d 威望" % int(War.WHITE_CONQUEST)) if war.cb == "conquest" and s == 1 else ""),
			"ok": white_ok, "why": ("打了不到三个月, %s不肯" % other.name) if int(war.months) < 3 else "%s占着上风, 不肯平局" % other.name, "harsh": true,
			"do": func(ev: Array) -> Dictionary:
				wf.end_war(war, "white", day, ev)
				return {"ok": true, "text": "平局收场, 停战 5 年"}})
	if s == -1 and not war.has("f"):
		var price := wf.price_of(war)
		var why := "钱不够 (有 %d, 要 %d)" % [int(m.gold), price] if m.gold < price else "%s快赢了, 不肯收钱" % other.name
		rows.append({"name": "花钱求和: %d 金币" % price, "icon": "coins", "desc": "给%s %d 金币, 他就收兵回去, 停战 5 年" % [other.name, price],
				"tip": "给%s %d 金币, 停战 5 年" % [other.name, price],
				"ok": m.gold >= price and wf.takes_money(war), "why": why, "harsh": true,
				"do": func(ev: Array) -> Dictionary:
					wf.end_war(war, "bought", day, ev, price)
					return {"ok": true, "text": "给了%s %d 金币, 他收兵回去了" % [other.name, price]}})
	rows.append({"name": "投降", "icon": "banner", "desc": "认输: " + _outcome(war, -s) + "; 停战 5 年", "ok": true, "why": "", "harsh": true,
			"do": func(ev: Array) -> Dictionary:
				wf.end_war(war, "defender" if s == 1 else "attacker", day, ev)
				return {"ok": true, "text": "投降了: " + _outcome(war, -s)}})
	if m.realm != "" and world.realms.has(m.realm):
		for rid in world.allies(m.realm):
			if not world.realms.has(rid):
				continue
			var q := world.ruler(rid)
			if wf.side(war, q.id) != 0 or q == other:
				continue
			var o: int = q.opinion_of(m).total
			var need := 20 if s == 1 else -20
			rows.append({"name": "叫%s来帮忙" % q.name, "icon": "rings", "desc": "%s, 对你好感 %+d (%s要 %+d 以上)" % [world.realm_name(rid), o, "进攻" if s == 1 else "防守", need],
					"ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return wf.call_ally(war, m, q)})
	for x in world.dynasties.callable(m, war):
		var q: Person = x[0]
		var cost: int = x[1]
		if q == other:
			continue
		var need := 20 if s == 1 else -20
		rows.append({"name": "叫%s来帮忙" % q.name, "icon": "tree", "desc": "%s, 对你好感 %+d (%s要 %+d 以上)%s" % [world.realm_name(q.realm), q.opinion_of(m).total, "进攻" if s == 1 else "防守", need, "; 花 %d 名望" % cost if cost > 0 else ""],
				"ok": true, "why": "", "harsh": cost > 0, "do": func(_ev: Array) -> Dictionary: return world.dynasties.call_kin(m, war, q, cost)})
	return rows


## 宣战窗口: 能用的理由 (点两次就宣战)
func _declare_rows(target: Person) -> Array:
	var m := me()
	var rows := []
	if m == null:
		return rows
	var wf := world.warfare
	var day := clock.day
	for o in wf.cb_options(m, target):
		var opt: Dictionary = o
		rows.append({"name": "%s: %s" % [War.cb_name(opt.cb), opt.label], "icon": War.CB_ICONS.get(opt.cb, "swords"),
				"desc": "花 %s%s, %s" % ["%d 虔诚" % int(opt.piety) if opt.piety > 0.0 else "%d 威望" % int(opt.cost), " (还在停战, 多花 %d, 大家都不高兴)" % int(War.TRUCE_BREAK) if opt.truce else "", ("你家的孩子在他那里当人质; " if opt.hostage else "") + War.CB_DESCS[opt.cb]],
				"ok": opt.ok, "why": opt.why, "harsh": true, "target": target.id,
				"do": func(ev: Array) -> Dictionary: return wf.declare(m, opt, day, ev)})
	return rows


## 能带兵的人 (军事好的在前)
func _commander_rows(m: Person) -> Array:
	var rows := []
	for q in world.warfare.commander_candidates(m, int(window.get("army_id", -1))):
		rows.append({"person": q, "martial": q.skill("martial", clock.day), "prowess": q.skill("prowess", clock.day)})
	return rows


## 右上角在打的仗: 每场一个小图标 (点了打开战争窗口)
func _update_war_icons() -> void:
	var list := world.warfare.wars_of(player_id) if player_id != "" else []
	var key := ",".join(list.map(func(x: Dictionary) -> String: return str(x.id)))
	if key != _war_key:
		_war_key = key
		for sp in _war_spots:
			if _hover_spot == sp:
				_hover_spot = null
			sp.queue_free()
		_war_spots.clear()
		for i in list.size():
			_spot(_war_icon_rect(i), "", _open_war.bind(int(list[i].id)), _war_spots)
	for i in mini(list.size(), _war_spots.size()):
		var war: Dictionary = list[i]
		var wf := world.warfare
		var sc := int(wf.score(war).total * wf.side(war, player_id))
		_war_spots[i].tooltip_text = "%s\n%s: %s\n战争分数 %+d" % [_war_title(war), War.cb_name(war.cb), war.label, sc]


func _war_icon_rect(i: int) -> Rect2:
	var c := Vector2(WAR_ICON_X - i * WAR_ICON_GAP, 23)
	return Rect2(c - Vector2(WAR_ICON_R, WAR_ICON_R), Vector2(WAR_ICON_R, WAR_ICON_R) * 2)


# ---- 议会 (第 9 块; 右边一列第四个按钮) ----

func _open_council_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	if world.council.key_of(me()) == "":
		toast("没有领地, 就没有议会")
		return
	_open_window("council")


## 议会窗口: 五个大臣一行一个, 最后是心腹 (配偶)
func _council_rows(m: Person) -> Array:
	var rows := []
	var c := world.council.council_of(m)
	for seat in Councils.SEATS:
		var st: Dictionary = c.get(seat, {"who": "", "task": Councils.DEFAULT_TASK[seat], "progress": 0.0, "target": ""})
		var row := {"seat": seat, "task": st.task, "progress": float(st.progress), "target": st.target}
		if st.who != "" and world.people.has(st.who):
			row.person = world.people[st.who]
		rows.append(row)
	var conf := {"seat": "confidant"}
	if m.living_spouse() != null:
		conf.person = m.living_spouse()
	rows.append(conf)
	return rows


func council_half(i: int, right: bool) -> Rect2:
	var r := _win_row_rect(i)
	return Rect2(r.position.x + (COUNCIL_SPLIT if right else 0.0), r.position.y, (r.size.x - COUNCIL_SPLIT) if right else COUNCIL_SPLIT, r.size.y)


func _council_click(i: int, right: bool) -> void:
	var row: Dictionary = window.rows[i]
	if row.seat == "confidant":
		toast("心腹是配偶自动当的")
		return
	_open_window("council_task" if right else "council_pick", 0, {"seat": row.seat})


## 一个人跟你是什么关系 (议会里写): 弟弟、你的封臣、住在你的宫廷……
func _court_how(m: Person, q: Person) -> String:
	var rel := world.relation(m, q)
	if world.liege_of(q) == m:
		return ((rel + ", ") if rel != "" else "") + "你的封臣 (%s)" % world.title_of(q)
	if rel != "":
		return rel
	if q.house == m.house and q.house != "":
		return "族人"
	if q.court != "":
		return ("修士" if q.clergy else "本地贵族") + ", 住在你的宫廷"
	return world.house_name(q.house)


func _council_person_tip(m: Person, row: Dictionary) -> String:
	if row.seat == "confidant":
		var sp: Person = row.get("person")
		if sp == null:
			return "你还没有配偶"
		return "心腹: %s %s\n本事的五分之一加给你 (武力除外)%s" % ["妻子" if sp.female else "丈夫", sp.name, "" if m.realm != "" else "\n只有国王的配偶帮得上"]
	var name := world.council.seat_name(m, row.seat)
	var sk: String = Councils.SEAT_INFO[row.seat].skill
	if not row.has("person"):
		return "%s: 空着\n要%s好的人" % [name, Traits.skill_info(sk).name]
	var q: Person = row.person
	return "%s %s (%d 岁), %s\n%s %d" % [name, q.name, q.age(clock.day), _court_how(m, q), Traits.skill_info(sk).name, q.skill(sk, clock.day)]


func _council_task_tip(m: Person, row: Dictionary) -> String:
	if row.seat == "confidant":
		return _council_person_tip(m, row)
	var info: Dictionary = Councils.TASK_INFO[row.task]
	var lines := ["%s: %s" % [info.name, info.desc]]
	var q: Person = row.get("person")
	if q == null:
		lines.append("位子空着, 没人干")
	else:
		var tie := m.bond(q.id)
		if tie != "":
			lines.append("%s，办事本领 %+d%%" % [tie, Bonds.EFFICIENCY[tie]])
		lines.append("现在: " + council_effect(row.task, world.council.work_skill(m, q, row.seat)))
	if row.target != "":
		lines.append("目标: %s, 进度 %d%%" % [world.council.target_name(row.task, row.target), int(row.progress)])
	return "\n".join(lines)


## 这件活在这个本事下现在的效果
func council_effect(task: String, sk: int) -> String:
	match task:
		"domestic":
			return "直属封臣对你好感 +%d, 暴政降得快 %d%%" % [int(Councils.DOMESTIC_OPINION * sk), int(Councils.DOMESTIC_TYRANNY * sk * 100)]
		"foreign":
			return "每月威望 +%.1f, 别国国王对你好感 +%d" % [Councils.FOREIGN_PRESTIGE * sk, int(Councils.FOREIGN_OPINION * sk)]
		"relations":
			return "每月虔诚 +%.1f" % (Faith.PER_CHAPLAIN * sk)
		"integrate", "fabricate", "convert":
			return "每月进度 +%.1f%%" % world.council.monthly_progress(task, sk)
		"promote":
			return "每月进度 +%.2f%%, 繁荣的、大的地方慢" % world.council.monthly_progress(task, sk)
		"organize":
			return "养兵的钱 -%d%%, 兵补得快 +%d%%, 守军 +%d%%" % [int(Councils.ORGANIZE_UPKEEP * sk * 100), int(Councils.ORGANIZE_REFILL * sk * 100), int(Councils.ORGANIZE_GARRISON * sk * 100)]
		"train":
			return "骑士和常备兵厉害 %d%%, 每月 %.1f%% 的机会让一个带兵的人军事 +1" % [int(Councils.TRAIN_DAMAGE * sk * 100), Councils.TRAIN_CHANCE * sk * 100]
		"taxes":
			return "直辖领地的钱 +%.1f%%" % (Councils.TAX_PER * sk * 100)
		"prosper":
			return "每月进度 +%.1f%%, 越繁荣越慢" % (Land.STEWARD_BASE + Land.STEWARD_PER * sk)
		"order":
			return "掌控每月多恢复 %.1f" % (Land.MARSHAL_BASE + Land.MARSHAL_PER * sk)
		"disrupt":
			return "别人害你的阴谋慢 %.1f 天, 保密 -%d" % [Councils.DISRUPT_DAYS + Councils.DISRUPT_PER * sk, int(Councils.DISRUPT_SECRECY * sk)]
		"support":
			return "你的阴谋快 %d 天, 成功率 +%.1f%%" % [int(Councils.SUPPORT_DAYS * sk), Councils.SUPPORT_SUCCESS + Councils.SUPPORT_PER * sk]
		"secrets":
			return "每年 %d%% 的机会查出一个秘密" % int(Councils.SECRETS_PER_YEAR * sk * 100)
	return ""


## 挑谁当这个位子: 最上面是「撤掉」(位子有人时), 再是你宫廷里能当的人 (本事好的在前), 最后几个能请来的本地人
func _council_pick_rows(m: Person, seat: String) -> Array:
	var rows := []
	var cur := world.council.member(m, seat)
	if cur != null:
		rows.append({"remove": true, "person": cur})
	var powerful := world.council.powerful_vassals(m)
	var sk: String = Councils.SEAT_INFO[seat].skill
	var list := []
	for q in world.council.candidates(m, seat):
		list.append({"person": q, "skill": q.skill(sk, clock.day), "powerful": powerful.has(q), "how": _court_how(m, q), "new": false})
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.skill > y.skill)
	rows.append_array(list)
	# 请来的本地人: 同一年里列的是同一批 (不动游戏的随机数)
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %s %d" % [world.council.key_of(m), seat, GameDate.from_day(clock.day)[0]])
	var locals := Councils.new(world.noble_preview())
	for i in Councils.LOCALS:
		var q := locals.make_local(m, seat, r)
		var how := ("修士" if q.clergy else "祭司") if seat == "chaplain" else "本地贵族"
		rows.append({"person": q, "skill": q.skill(sk, clock.day), "powerful": false, "how": how + ", 请来住在你的宫廷", "new": true})
	return rows


func _council_pick_tip(m: Person, r: Dictionary) -> String:
	var seat: String = window.seat
	var q: Person = r.person
	if r.get("remove", false):
		return "撤掉%s, 这个位子空着\n他对你好感 %d (记 %d 年)" % [q.name, Councils.FIRED_OPINION, Councils.FIRED_YEARS]
	var sk: String = Councils.SEAT_INFO[seat].skill
	var lines := ["%s (%d 岁), %s" % [q.name, q.age(clock.day), r.how], "%s %d" % [Traits.skill_info(sk).name, int(r.skill)]]
	if r.powerful:
		lines.append("他是有实力的封臣: 不让他进议会, 他对你好感 %d" % Councils.POWERFUL_OPINION)
	if m.bond(q.id) != "":
		lines.append("%s，办事本领 %+d%%，任职后为 %d" % [m.bond(q.id), Bonds.EFFICIENCY[m.bond(q.id)], world.council.work_skill(m, q, seat)])
	var cur := world.council.member(m, seat)
	if cur != null:
		lines.append("换掉现在的%s: 他对你好感 %d (记 %d 年)" % [cur.name, Councils.FIRED_OPINION, Councils.FIRED_YEARS])
	return "\n".join(lines)


## 换一件活
func _council_task_rows(m: Person, seat: String) -> Array:
	var rows := []
	var st: Dictionary = world.council.council_of(m).get(seat, {})
	var q := world.council.member(m, seat)
	var sk := world.council.work_skill(m, q, seat) if q != null else 0
	for t in Councils.TASKS[seat]:
		var info: Dictionary = Councils.TASK_INFO[t]
		var why := world.council.task_problem(m, t)
		var on: bool = st.get("task", "") == t
		var tt: String = t
		rows.append({"id": t, "name": info.name + ("  (现在在干)" if on else ""), "icon": info.icon, "desc": info.desc,
				"tip": info.desc + ("\n现在: " + council_effect(t, sk) if q != null else "\n位子空着, 没人干"), "ok": why == "", "why": why, "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return world.council.set_task(m, seat, tt)})
		if on and info.has("target") and why == "":
			rows.append({"id": "target", "name": "换%s的目标 (现在: %s)" % [info.name, world.council.target_name(t, st.get("target", ""))], "icon": "plus",
					"desc": "挑别的%s" % ("地" if info.target == "county" else "公国"), "ok": true, "why": "", "harsh": false, "nav": true,
					"do": func(_ev: Array) -> Dictionary:
						_open_window("council_target", 0, {"seat": seat})
						return {"ok": true, "text": ""}})
	return rows


## 编造宣称 (整合头衔) 挑目标
func _council_target_rows(m: Person, seat: String) -> Array:
	var rows := []
	var st: Dictionary = world.council.council_of(m).get(seat, {})
	var task: String = st.get("task", "")
	var mine_duchies := world.realm_duchies(world.realm_of_person(m))
	for id in world.council.target_options(m, task):
		var tid: String = id
		var desc := ""
		if task == "fabricate":
			var c: Dictionary = world.by_id[id]
			var k := world.ruler(c.holder)
			desc = "%s的地, %s能征 %d 人%s" % [world.realm_name(c.holder), k.name, world.warfare.headcount(k), ", 法理上本来就能要" if mine_duchies.has(c.duchy) else ""]
		elif task in ["prosper", "order"]:
			var c: Dictionary = world.by_id[id]
			desc = "繁荣 %d, 掌控 %d, 每月 %.1f 金币%s" % [int(c.prosper), int(c.control), c.out.gold, ", 你直辖的" if c.lord == m.id else ", %s的" % world.people[c.lord].name]
		elif task == "convert":
			var c: Dictionary = world.by_id[id]
			desc = "信%s, 民心 %+d%s" % [Rites.rite_name(c.rite), int(c.mood), ", 你直辖的" if c.lord == m.id else ", %s的" % world.people[c.lord].name]
		elif task == "promote":
			var c: Dictionary = world.by_id[id]
			var q := world.council.member(m, seat)
			var per := world.cultures.promote_rate(c, q.skill("stewardship", clock.day) if q != null else 0)
			desc = "%s, 大约 %d 年%s" % [Cultures.culture_name(c.folk), ceili(100.0 / maxf(0.01, per) / 12.0), ", 你直辖的" if c.lord == m.id else ", %s的" % world.people[c.lord].name]
		else:
			desc = "改归%s" % world.title_name("kingdom", world.realms[m.realm].kingdoms[0])
		rows.append({"id": id, "name": world.council.target_name(task, id) + ("  (现在的目标)" if st.get("target", "") == id else ""),
				"icon": {"fabricate": "quill", "convert": "chalice", "prosper": "wheat", "order": "tower", "promote": "book"}.get(task, "crown"), "desc": desc, "ok": true, "why": "", "harsh": false,
				"do": func(_ev: Array) -> Dictionary: return world.council.set_task(m, seat, task, tid)})
	return rows


# ---- 活动 (第 18 块; 左下角最右边的圆按钮) ----

func _open_acts() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("acts")


## 一个活动现在怎么样了
func _act_line(m: Person, a: Dictionary) -> String:
	var ac := world.activities
	var name: String = Activities.KINDS[a.kind].name
	if a.kind in GrandGatherings.KINDS and a.phase == "on":
		var when := "等待决定" if a.prompt != "" else "还有 %d 天" % maxi(0,int(a.next) - clock.day)
		if a.kind == "progress":
			return "第 %d 站    %s    %s" % [int(a.cursor)+1,ac.place_name(a),when]
		if a.kind == "tourney":
			return "第 %d 场    %s    %s" % [int(a.cursor)+1,GrandGatherings.GAMES[a.plan.games[a.cursor]],when]
		return "典礼    %s    %s" % [ac.place_name(a),when]
	if a.phase == "on":
		return "%s办到第 %d 天, 一共 %d 天" % [name, clock.day - int(a.begin) + 1, int(a.end) - int(a.begin)]
	if not m.journey.is_empty() and not m.journey.path.is_empty():
		return _journey_line(m)
	var n: int = a.guests.filter(func(g: Dictionary) -> bool: return g.here).size()
	return "%s在等人: 到了 %d 个, 还有 %d 个在路上" % [name, n, a.guests.size() - n] if ac.has_guests(m, a.kind) else name


## 活动窗口: 在办的看怎么样了; 不在的列出能办哪几种
func _acts_rows(m: Person) -> Array:
	var ac := world.activities
	var day := clock.day
	var rows := []
	var a := ac.current(m)
	if not a.is_empty():
		var g: Dictionary = a if a.host == m.id else Activities._guest(a, m.id)
		rows.append({"name": "%s的%s" % [ac.place_name(a), Activities.KINDS[a.kind].name], "icon": Activities.KINDS[a.kind].icon, "desc": _act_line(m, a), "ok": true, "why": "", "harsh": false, "nav": true,
				"do": func(_ev: Array) -> Dictionary: return {"ok": true, "text": ""}})
		if RoutePanel.can_follow(m):
			rows[0].name += "    查看旅路"
			rows[0].do = func(ev: Array) -> Dictionary: return RoutePanel.follow(self, ev)
		if a.kind in GrandGatherings.KINDS:
			rows.append(_go_row("查看盛会", "banner", "赛程、沿途进展与往届记录", GrandGatherings.KINDS.find(a.kind), {}, "grand"))
		if Activities.social(a.kind):
			rows.append({"name": "心思: %s%s" % [Activities.INTENTS[g.intent], (", " + world.people[g.target].name) if g.target != "" and world.people.has(g.target) else ""], "icon": "bust",
					"desc": "散场的时候见分晓", "ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
						_open_window("act_target")
						return {"ok": true, "text": ""}})
		for x in ac.members(a):
			var q: Person = world.people[x]
			if q == m:
				continue
			var there: bool = a.host_here if a.host == q.id else Activities._guest(a, q.id).here
			rows.append({"name": q.name, "person": q, "icon": "bust", "desc": "%s%s, 对你好感 %+d" % ["主人, " if a.host == q.id else "", "到了" if there else "在路上", int(q.opinion_of(m).total)],
					"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
						show_person(q.id)
						_open_actions()
						return {"ok": true, "text": ""}})
		rows.append({"name": "不办了" if a.host == m.id else "先走", "icon": "banner", "desc": "大家都回家, 钱不退" if a.host == m.id else "主人对你好感 -5 (三年)", "ok": true, "why": "", "harsh": true,
				"do": func(ev: Array) -> Dictionary: return ac.leave(m, day, ev)})
		return rows
	if not m.journey.is_empty():
		rows.append({"name": _journey_line(m), "icon": "house", "desc": "到家才能办活动", "ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary: return {"ok": true, "text": ""}})
		if RoutePanel.can_follow(m):
			rows[0].desc = "查看剩余旅路"
			rows[0].do = func(ev: Array) -> Dictionary: return RoutePanel.follow(self, ev)
	if not m.adult(day) and not Roaming.peer(m, day):
		rows.append(_look_row("见小伙伴", "tree", "4 到 13 岁能参加, 16 岁能办大人的活动"))
	for x in ac.kinds(m):
		var k: String = x
		var info: Dictionary = Activities.KINDS[k]
		var why := ac.problem(m, k)
		var calm := int(Activities.calm(m, k, true))
		var says: String = {"feast": "客人更喜欢你, 压力 -%d, 五年一次", "hunt": "威望, 压力 -%d, 两年一次", "pilgrim": "虔诚, 压力 -%d, 一个圣地五年一次", "blot": "虔诚, 客人更喜欢你, 压力 -%d, 五年一次",
				"fair": "盖尔人的王都来, 威望, 压力 -%d, 一年一次", "inspect": "掌控、繁荣和民心, 压力 -%d, 两年一次",
				"sights": "王都、圣地和古战场, 压力 -%d", "peers": "结识玩伴, 压力 -%d, 三年一次"}[k] % calm
		rows.append({"name": info.name, "icon": info.icon, "desc": says if k == "peers" else "%s, %d 金币起" % [says, ac.cost(m, k, "", 0)], "ok": why == "", "why": why, "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_plan_act(k)
					return {"ok": true, "text": ""}})
	if m.adult(day):
		rows.append(_go_row("巡游与比武", "banner", "大巡游、比武大会、盛大婚礼和骑士荣誉", 2 if world.grand.promises.has(m.id) else 0, {}, "grand"))
		for host_event in ac.list:
			if not world.grand.can_visit(m, host_event):
				continue
			var ref: int = host_event.id
			for only_watch: bool in [false, true]:
				rows.append(_choice(("观赛    " if only_watch else "参赛    ") + world.people[host_event.host].name + "的比武大会", "helmet",
					"在%s，途中约 %d 天" % [ac.place_name(host_event), ceili(ac.trip_days(m,host_event.place))], "",
					func(_ev: Array) -> Dictionary: return world.grand.visit(m,ref,only_watch)))
	return rows


func _plan_act(kind: String) -> void:
	var m := me()
	var ps := world.activities.places(m, kind)
	if kind == "pilgrim":  # 先挑能去的
		var open := ps.filter(func(s: String) -> bool: return world.activities.problem(m, kind, s) == "" and s != "rome")
		if not open.is_empty():
			ps = open
	if ps.is_empty():
		toast("没有能办的地方")
		return
	act_draft = {"kind": kind, "place": ps[0], "style": 0, "kit": [], "guests": []}
	act_draft.guests = world.activities.pick_guests(m, kind, _act_at(), 0)
	_open_window("act_plan")


## 要去的那块地 (罗马不在地图上)
func _act_at() -> String:
	if act_draft.kind != "pilgrim":
		return act_draft.place
	var c: String = Church.PLACES[act_draft.place].county
	return c if c != "" else "rome"


func _act_place_label(kind: String, place: String) -> String:
	return Church.PLACES[place].name if kind == "pilgrim" else world.by_id[place].name


func _act_plan_rows(m: Person) -> Array:
	var ac := world.activities
	var d := act_draft
	var st: Array = Activities.STYLES[d.kind][d.style]
	var at := _act_at()
	var trip := ac.routes.book(m, at, d.kit, d.get("route", {}))
	window.trip = trip
	window.travel = at != ac.home(m)
	window.invites = ac.has_guests(m, d.kind)
	var travel := "在家举办，无需赶路"
	var warning := ac.routes.warning(trip)
	if window.travel:
		travel = "去程 %d 天，回程 %d 天" % [trip.out.days, trip.back.days]
		if warning != "":
			travel += "，" + warning
		elif d.place == "rome":
			travel += "，远航有性命之忧"
		else:
			travel += "，去程遇险 %.1f%%" % trip.out.risk
	elif warning != "":
		travel = warning
	var rows := [{"name": "去哪里: " + _act_place_label(d.kind, d.place) if d.kind in ["pilgrim", "sights"] else "在哪里: " + _act_place_label(d.kind, d.place), "icon": "tower",
			"desc": travel, "risk":warning != "", "ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
				_open_window("act_place")
				return {"ok": true, "text": ""}}]
	var bits := []
	if d.kind == "pilgrim":
		bits.append("虔诚 +%d" % int(Church.trip(d.place).piety * Activities.WALK_PIETY[d.style] * (1.0 + m.mod("pilgrim"))))
	elif d.kind == "inspect":
		bits.append(Roaming.gain_text(Roaming.gains(m, d.style)))
	elif d.kind == "sights":
		bits.append("漫游经验 +50")
	else:
		bits.append(("彼此好感 +%d" if d.kind == "peers" else "客人好感 +%d") % st[2])
		bits.append("最多 %d 个客人" % st[4])
	if int(st[3]) > 0:
		bits.append("威望 +%d" % st[3])
	var extra := ac.cost(m, d.kind, d.place, d.style) - ac.cost(m, d.kind, d.place, 0)
	rows.append({"name": ("安排: " if d.kind in ["inspect", "peers", "sights"] else "排场: ") + st[0], "icon": Activities.KINDS[d.kind].icon, "desc": ("多花 %d 金币, " % extra if extra > 0 else "") + ", ".join(bits), "ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary:
				d.style = (int(d.style) + 1) % 3
				if ac.has_guests(m, d.kind):
					d.guests = ac.pick_guests(m, d.kind, at, d.style)
				return {"ok": true, "text": ""}})
	if ac.has_guests(m, d.kind):
		rows.append({"name": "带孩子" if d.kind == "inspect" else "请 %d 个人" % d.guests.size(), "icon": "council", "desc": _names(d.guests.map(func(id: String) -> Person: return world.people[id])) if not d.guests.is_empty() else ("可带一个 4 到 13 岁的孩子" if d.kind == "inspect" else "没有人肯来"),
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("act_guests")
					return {"ok": true, "text": ""}})
	if window.travel:
		for x in Activities.KIT:
			var k: String = x
			var kit: Dictionary = Activities.KIT[k]
			var on: bool = d.kit.has(k)
			var gold := ac.kit_price(m, k)
			rows.append({"kit": k, "active": on, "price": gold, "name": "%s%s" % [kit.name, ": 带上了" if on else ""], "icon": {"guards": "helmet", "guide": "mountain", "captain": "ship", "haste": "banner"}[k],
					"desc": kit.desc + (", %d 金币" % gold if gold > 0 else ""), "ok": on or d.kit.size() < Activities.KIT_MAX, "why": "最多带两样", "harsh": false, "do": func(_ev: Array) -> Dictionary:
						if on:
							d.kit.erase(k)
						else:
							d.kit.append(k)
						return {"ok": true, "text": ""}})
	var total := ac.cost(m, d.kind, d.place, d.style, d.kit) + int(trip.fee)
	var why := ac.problem(m, d.kind, d.place if d.kind == "pilgrim" else "")
	if why == "" and not trip.ok:
		why = trip.why
	if why == "" and m.gold < total:
		why = "钱不够 (有 %d, 要 %d)" % [int(m.gold), total]
	if why == "" and d.guests.is_empty() and d.kind in ["feast", "blot", "fair", "peers"]:
		why = "没有客人"
	var st2 := World.strain_of(m, "party") if d.kind in ["feast", "blot", "fair"] else 0.0
	rows.append({"total": total, "name": ("发请帖" if Activities.social(d.kind) else "上路") + (", 花 %d 金币" % total if total else ""), "icon": Activities.KINDS[d.kind].icon, "desc": "持有 %d 金币%s%s" % [int(m.gold), "，绕行费 %d" % trip.fee if trip.fee else "", "，压力 +%d" % int(m.stress_gain(st2)) if st2 > 0.0 else ""],
			"ok": why == "", "why": why, "harsh": true, "do": func(ev: Array) -> Dictionary:
				return ac.host(m, d.kind, d.place, d.style, d.kit, d.guests, clock.day, ev, d.get("route", {}), {"total": total, "trip": trip})})
	return rows


func _act_place_rows(m: Person) -> Array:
	var ac := world.activities
	var kind: String = act_draft.kind
	var rows := []
	for x in ac.places(m, kind):
		var id: String = x
		var at: String = id
		if kind == "pilgrim":
			at = Church.PLACES[id].county if Church.PLACES[id].county != "" else "rome"
		var why := ac.problem(m, kind, id if kind == "pilgrim" else "")
		var days := Activities.TravelRoutes.duration(ac._path(ac.home(m), at), ac.speed(m, act_draft.kit))
		var bits := ["在你家里" if days <= 0 else "路上 %d 天" % days]
		if kind == "hunt":
			bits.append(Land.terrain(world.by_id[id]).name)
			bits.append("打着的机会 +%d%%" % int(Activities.hunting(world.by_id[id])))
		elif kind == "pilgrim":
			bits.append("虔诚 +%d" % int(Church.trip(id).piety))
		elif kind == "inspect":
			var c: Dictionary = world.by_id[id]
			bits.append("掌控 %d, 繁荣 %d, 民心 %+d" % [int(c.control), int(c.prosper), int(c.mood)])
		elif kind == "sights":
			bits.append(ac.roam.describe(m, at))
		var warning := world.memory.locations.warning(m, at)
		if warning != "":
			bits = [warning, bits[0]]
		rows.append({"name": _act_place_label(kind, id), "icon": ac.roam.icon_at(at) if kind == "sights" else ("cross" if kind == "pilgrim" else "tower"), "desc": ", ".join(bits), "ok": why == "", "why": why, "harsh": false, "do": func(_ev: Array) -> Dictionary:
					if act_draft.place != id:
						act_draft.erase("route")
					act_draft.place = id
					if at == ac.home(m):
						act_draft.kit.clear()
					if ac.has_guests(m, kind):
						act_draft.guests = ac.pick_guests(m, kind, id, act_draft.style)
					return {"ok": true, "text": ""}})
	return rows


## 请谁: 肯来的在前
func _act_guest_rows(m: Person) -> Array:
	var ac := world.activities
	var d := act_draft
	var rows := []
	for x in ac.invitees(m, d.kind):
		var q: Person = x
		var will := ac.willing(m, q, d.kind, _act_at())
		var on: bool = d.guests.has(q.id)
		var full: bool = d.guests.size() >= int(Activities.STYLES[d.kind][d.style][4])
		var bits := ["请了" if on else "没请", "肯来 %+d" % will.total if will.total >= 0 else "不肯来 %+d" % will.total]
		if d.kind in ["peers", "inspect"]:
			bits.append("%d 岁" % q.age(clock.day))
		var rel := world.relation(m, q)
		if rel != "":
			bits.append("你的" + rel)
		elif world.title_of(q) != "":
			bits.append(world.title_of(q))
		rows.append({"name": q.name, "person": q, "icon": "bust", "desc": ", ".join(bits), "tip": _parts_text("肯不肯来: %+d" % will.total, will.parts, false), "sort": will.total + (1000 if on else 0) - (2000 if will.why != "" else 0),
				"ok": will.why == "" and (on or not full), "why": will.why if will.why != "" else "请满了", "harsh": false, "do": func(_ev: Array) -> Dictionary:
					if on:
						d.guests.erase(q.id)
					else:
						d.guests.append(q.id)
					return {"ok": true, "text": ""}})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sort > b.sort)
	return rows


## 带着什么心思: 散心, 或者对一个一起去的人
func _act_target_rows(m: Person) -> Array:
	var ac := world.activities
	var a := ac.current(m)
	if a.is_empty():
		return []
	var rows := [{"name": "散心", "icon": "candle", "desc": "压力多降四分之一", "ok": true, "why": "", "harsh": false, "do": func(_ev: Array) -> Dictionary: return ac.set_intent(m, a, "relax")}]
	for x in ac.members(a):
		var q: Person = world.people[x]
		if q == m:
			continue
		if ac.intent_problem(m, a, "friend", q.id) == "":
			rows.append({"name": "跟%s交朋友" % q.name, "person": q, "icon": "rings", "desc": "成的机会 %d%%" % int(ac.friend_chance(m, q)), "ok": true, "why": "", "harsh": false,
					"do": func(_ev: Array) -> Dictionary: return ac.set_intent(m, a, "friend", q.id)})
		if ac.intent_problem(m, a, "seduce", q.id) == "":
			rows.append({"name": "勾引%s" % q.name, "person": q, "icon": "rose", "desc": "成的机会 %d%%" % int(world.love.chance(m, q).total), "ok": true, "why": "", "harsh": false,
					"do": func(_ev: Array) -> Dictionary: return ac.set_intent(m, a, "seduce", q.id)})
		if ac.intent_problem(m, a, "murder", q.id) == "":
			rows.append({"name": "对%s下手" % q.name, "person": q, "icon": "p_dagger", "desc": "成的机会 %d%%, 可能被发现" % int(ac.murder_chance(m, q)), "ok": true, "why": "", "harsh": true,
					"do": func(_ev: Array) -> Dictionary: return ac.set_intent(m, a, "murder", q.id)})
	return rows


# ---- 决议 (第 8 块; 左下角的圆按钮) ----


# ---- 英格兰之争 ----
const FRONTIER_TABS := ["局势", "诸侯", "纪事"]
const BondArt := preload("res://scripts/bond_art.gd")
const BOND_TABS := ["生平", "敌与友", "写信"]
var _desk := {}


func _bond_link(q: Person, title: String, description: String) -> Dictionary:
	var row := _look_row(title, "book", description)
	row.person = q
	row.do = func(_ev: Array) -> Dictionary:
		show_person(q.id)
		return {"ok": true}
	return row


func _bond_contacts(p: Person) -> Array:
	var ids := []
	for id in [p.best_friend, p.nemesis] + p.friends + p.rivals + [p.spouse, p.father, p.mother]:
		if _living_contact(p, id) and not ids.has(id):
			ids.append(id)
	for q in world.siblings_of(p) + world.children_of(p) + world.vassals_of(p) + world.household.at_court(p):
		if _living_contact(p, q.id) and not ids.has(q.id):
			ids.append(q.id)
	for rid in world.realm_order:
		var q := world.ruler(rid)
		if q != null and _living_contact(p, q.id) and not ids.has(q.id):
			ids.append(q.id)
	return ids


func _living_contact(p: Person, id: String) -> bool:
	return p.id != id and world.living.has(id) and world.people[id].adult(clock.day)


func _letter_row(m: Person, q: Person) -> Dictionary:
	var g := world.bonds
	var rel := _tie(m, q)
	var name := q.name + ("    " + rel if rel != "" else "")
	var title: String = Bonds.TITLES[g.topic(m, q)]
	var rank := world.title_of(q)
	var desc := title if rank == "" else rank + "    " + title
	var row := _choice(name, "quill", desc, g.problem(m, q),
		func(ev: Array) -> Dictionary:
			var result := g.write_to(m, q, ev)
			if result.ok:
				close_window()
			return result)
	row.nav = true
	row.person = q
	row.tip = title + "\n每两年可主动写一封。回信时再决定如何应对"
	return row


func _bond_rows(p: Person) -> Array:
	var rows := []
	var tab: int = window.tab
	if not _desk.has(tab):
		_desk[tab] = BondArt.new().paint(tab)
	window.art = _desk[tab]
	window.summary = "%s    朋友 %d 人    仇敌 %d 人" % [p.name, p.friends.size(), p.rivals.size()]
	match tab:
		0:
			window.summary = "生平记事    %d 件" % p.past.size()
			if not p.alive:
				window.summary += "    卒于" + GameDate.text(p.death_day)
			for item in p.past:
				var q: Person = world.people.get(item.who)
				var title: String = GameDate.text(int(item.day)) + "    " + item.text
				if q != null:
					var tie := p.bond(q.id)
					rows.append(_bond_link(q, title, q.name + ("    已故" if not q.alive else ("    " + tie if tie != "" else ""))))
				else:
					rows.append(_look_row(title, "quill", "往事"))
		1:
			var listed := []
			for id in [p.best_friend, p.nemesis] + p.friends + p.rivals:
				if not world.living.has(id) or listed.has(id):
					continue
				listed.append(id)
				var q: Person = world.people[id]
				var tie := p.bond(id)
				var origin: Dictionary = p.origins.get(id, {})
				var desc: String = "相识已久，未记下年月" if origin.is_empty() else GameDate.text(int(origin.day)) + "    " + origin.text
				var row := _bond_link(q, "%s    %s    好感 %+d" % [tie, q.name, Bonds.OPINION[tie]], desc)
				var history := desc if origin.is_empty() else world.bonds.cause_of(p, id)
				row.tip = history + "\n担任对方的大臣时，办事本领 %+d%%" % Bonds.EFFICIENCY[tie]
				rows.append(row)
		2:
			window.summary = "书信往来    每两年可主动写一封"
			if me() == null or not me().alive:
				window.summary = "选好领主后可写信"
			elif not p.alive:
				window.summary = "故人已逝"
			elif p.id == player_id:
				for id in _bond_contacts(p):
					rows.append(_letter_row(p, world.people[id]))
			else:
				rows.append(_letter_row(me(), p))
	if rows.is_empty():
		if window.tab < 2 and p.alive and me() != null:
			rows.append(_go_row("给人写信" if p.id == player_id else "给%s写信" % p.name, "quill", "书信可结交新友，也可调解旧怨", 2, {}, "bonds"))
		else:
			rows.append(_look_row(["尚无记事", "没有在世的故交或仇敌", "暂无可通信的人"][tab], "book", ""))
	return rows


func refresh_bonds() -> void:
	if window.get("kind", "") != "bonds" or person_id == "" or not popup.is_empty():
		return
	var page: int = window.page
	_open_window("bonds", int(window.tab))
	if page > 0:
		_turn_page(page)


const FrontierArt := preload("res://scripts/frontier_art.gd")


func refresh_frontier() -> void:
	if window.get("kind", "") != "frontier" or player_id == "" or not popup.is_empty():
		return
	var page := int(window.page)
	_open_window("frontier", int(window.tab))
	if page > 0:
		window.page = mini(page, _win_pages() - 1)
		_make_window_spots()


func _frontier_rows(p: Person) -> Array:
	var g := world.frontier
	var rows := []
	var n := g.counts()
	var rid := world.realm_of_person(p)
	window.role = "%s    本国 %d 郡    全境 %d 郡" % [g.status(rid), n.get(rid, 0), g.region.size()]
	if window.tab == 1:
		var order := n.keys()
		order.sort_custom(func(a: String, b: String) -> bool: return n[a] > n[b])
		for country in order:
			var q := world.ruler(country)
			var signatory: bool = not g.treaty.is_empty() and country in [g.treaty.a, g.treaty.b]
			var note := "    划界缔约国" if signatory else ("    盟书署名国" if g.pledges.has(country) else "")
			var row := _look_row("%s    %s" % [world.realm_name(country), q.name], "banner",
					"%s    占有 %d 郡    %s%s" % [g.status(country), n[country], "交战中" if world.warfare.is_at_war(q.id) else "和平", note])
			row.person = q
			row.do = func(_ev: Array) -> Dictionary:
				show_person(q.id)
				return {"ok": true}
			rows.append(row)
		return rows
	if window.tab == 2:
		for entry in g.journal:
			rows.append(_look_row("%s    %s" % [GameDate.text(entry.day), entry.title], "book", entry.detail))
		if rows.is_empty():
			rows.append(_look_row("尚无记载", "book", "各国尚未卷入争斗"))
		return rows
	window.art = FrontierArt.new().panorama(world)
	if g.ending != "":
		rows.append(_look_row(GameDate.text(g.ended), "crown", g.journal.front().detail))
		rows.append(_go_row("回顾争端", "book", "查看改变局势的大事", 2, {}, "frontier"))
		return rows
	if g.start == 0:
		return [_go_row("英格兰诸侯", "banner", "战事、劫掠或划界会掀起争端", 1, {}, "frontier")]
	if not g.treaty.is_empty():
		var left := maxi(0, int(g.treaty.until) - world.today)
		rows.append(_look_row("划界和约    还需 %d 年 %d 天" % [left / 365, left % 365], "decree",
				"守至%s。换君不重算，缔约双方交战或一方失国则失效" % GameDate.text(g.treaty.until)))
	for key in Frontier.POLICIES:
		var action: String = key
		var info: Array = Frontier.POLICIES[key]
		var row := _choice(info[0], info[1], info[2], g.problem(p, key), func(ev: Array) -> Dictionary: return g.act(p, action, ev))
		row.tip = info[2] + "\n作用于首府，两项合计每五年一次，推动下一阶段 24 点"
		rows.append(row)
	if g.treaty.is_empty():
		var why := world.special_problem(p, "danelaw")
		var boundary := _choice("划出丹麦法区", "decree", "双方守约二十五年，各获 100 威望", why,
				func(ev: Array) -> Dictionary: return world.special_decision(p, "danelaw", world.today, ev), true)
		boundary.tip = "维京领主占有至少三郡，花 %d 威望议定边界\n守约二十五年，双方各获 100 威望" % World.DANELAW_PRESTIGE
		rows.append(boundary)
		var unification := _choice("一统英格兰    %d / %d 郡" % [n.get(rid, 0), ceili(g.region.size() * 0.8)], "crown",
				"控制约克和全境八成郡县，获 250 威望", g.problem(p, "united"), func(ev: Array) -> Dictionary: return g.act(p, "united", ev), true)
		unification.tip = "争端满十年，控制约克及全境八成郡县\n和平时宣告一统，获 250 威望"
		rows.append(unification)
		var pledge := _choice("共治盟书    %d 国署名    共 %d 郡" % [g.pledges.size(), g.pledged_land(n)], "quill",
				"三国以上署名，共占过半郡县，各获 100 威望并停战十年", g.problem(p, "pledge"),
				func(ev: Array) -> Dictionary: return g.act(p, "pledge", ev), true)
		pledge.tip = "争端满十年，当地连续太平五年，无一国独占过半\n通商或休整时，至少三国署名，共占过半郡县\n各获 100 威望并停战十年。开战或劫掠将撤销署名"
		rows.append(pledge)
	return rows


func _open_decisions() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("decisions")


# ---- 随机事件 (第 8 块): 正中间的窗口, 选一个办法 ----

func _make_story_popup(data: Dictionary) -> void:
	var st: Dictionary = data.story
	for i in st.options.size():
		_spot(story_option_rect(i, st.options.size()), world.story.tip_of(st, i), _pick_story.bind(i), _popup_spots)
	if st.history != "":
		_spot(STORY_BOOK, "历史背景\n" + st.history, Callable(), _popup_spots)
	if st.face != "" and world.people.has(st.face):
		_popup_portrait(world.people[st.face], STORY.position + Vector2(40, 120))


## 事件窗口下面第 i 个办法的按钮 (一共 n 个, 从下往上排)
func story_option_rect(i: int, n: int) -> Rect2:
	return Rect2(STORY.position.x + 60, STORY.end.y - 36 - (n - i) * 70, STORY.size.x - 120, 60)


## 选了第 i 个办法: 照办, 关上窗口, 结果写在下面; 引出的事 (让位、去世……) 交给 main
func _pick_story(i: int) -> void:
	if popup.is_empty() or popup.kind != "story" or popup.get("done", false):
		return
	var st: Dictionary = popup.story
	if not world.story.can_choose(st, i):
		toast("钱不够: 要 %d 金币" % world.story.cost_of(st, i))
		return
	popup.done = true
	var said: String = world.story.choose(st, i)
	if st.ctx.has("entry") and not world.memory.s.sick.is_empty():
		map.overlay.queue_redraw()
	if said == "" and String(st.get("id","")).begins_with("chronicle_") and st.ctx.has("entry"):
		st.ctx.entry.erase("pending")
		said = "当地情势已变，这次决定未执行。"
	var ev: Array = st.ctx.events
	close_popup()
	if said != "":
		notify(said)
	if not ev.is_empty():
		events_happened.emit(ev)
	_dec_day = -1
	refresh_person()
	if st.ctx.has("letter"):
		refresh_bonds()
	if st.ctx.has("farewell"):
		refresh_campaign()
		refresh_wards()
	if st.ctx.has("activity"):
		refresh_grand()
		if window.get("kind") == "acts":
			_open_acts()
	redraw()


# ---- 阴谋 (第 7 块; 右边一列的「阴谋」按钮) ----

func _open_schemes_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	_open_window("schemes")


func _open_scheme(id: int) -> void:
	if player_id != "":
		_open_window("scheme", 0, {"scheme": id})


## 阴谋窗口: 你的阴谋、有人在害你、你知道的秘密、你攥着的把柄、别人攥着你的
func _schemes_rows(m: Person) -> Array:
	var ig := world.intrigue
	var rows := []
	for sc in ig.schemes_of(m.id):
		var sid: int = sc.id
		var t: Person = world.people[sc.target]
		var desc := ""
		if sc.kind in Schemes.HOSTILE:
			desc = "成功率 %d%%, 机会 %d/%d, 保密 %d%%, 走漏 %d/%d, 内应 %d 个" % [int(ig.success(sc).total), int(sc.advantages), Schemes.READY, int(ig.secrecy(sc)), int(sc.breaches), Schemes.MAX_BREACHES, sc.agents.size()]
		else:
			desc = "还要大约 %d 天, 成的机会 %d%%" % [maxi(0,ceili(ig.phase_days(sc)-sc.progress)), int(ig.sway_chance(sc))]
		rows.append({"name": Schemes.title(sc.kind, t.name), "icon": Schemes.ICONS[sc.kind], "desc": desc,
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_scheme(sid)
					return {"ok": true, "text": ""}})
	for sc in ig.known_against(m.id):
		var o: Person = world.people[sc.owner]
		rows.append({"name": "%s在密谋%s你!" % [o.name, Schemes.scheme_name(sc.kind)], "icon": Schemes.ICONS[sc.kind], "desc": world.title_of(o) if world.title_of(o) != "" else o.culture_name(),
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					show_person(o.id)
					return {"ok": true, "text": ""}})
		rows.append_array(ig.plot_rows(m,sc,clock.day))
	for pair in ig.secrets_known_by(m):
		var q: Person = pair[0]
		rows.append({"name": "秘密: " + ig.secret_text(q, pair[1]), "icon": "torch", "desc": "只有少数人知道",
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					show_person(q.id)
					_open_actions()
					return {"ok": true, "text": ""}})
	for id in m.hooks:
		if not world.people.has(id) or not world.people[id].alive:
			continue
		var q: Person = world.people[id]
		var h: Dictionary = m.hooks[id]
		rows.append({"name": "你攥着%s的把柄 (%s)" % [q.name, "强" if h.strong else "弱"], "icon": "decree",
				"desc": ("现在能用" if ig.hook_ready(m, q, clock.day) else "五年内用过, 还不能再用"),
				"ok": true, "why": "", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					show_person(q.id)
					return {"ok": true, "text": ""}})
	for q in world.living.values():
		if q.hooks.has(m.id) and q.hooks[m.id].get("strong", false):
			rows.append({"name": "%s攥着你的把柄!" % q.name, "icon": "decree", "desc": "你不能对他宣战、不能关他; 他能逼你答应婚事、交出领地……",
					"ok": false, "why": "没办法, 除非他死了", "harsh": false, "do": func(_ev: Array) -> Dictionary: return {"ok": false, "text": ""}})
	if rows.is_empty():
		rows.append({"name": "现在没有阴谋", "icon": "p_dagger", "desc": "在别人的「互动」里开始",
				"ok": false, "why": "没有阴谋", "harsh": false, "do": func(_ev: Array) -> Dictionary: return {"ok": false, "text": ""}})
	return rows


## 一个阴谋: 动手、拉内应、不搞了
func _scheme_rows(m: Person, id: int) -> Array:
	var ig := world.intrigue
	var sc: Dictionary = ig.schemes.get(id, {})
	var rows := []
	if sc.is_empty():
		return rows
	var day := clock.day
	var t: Person = world.people[sc.target]
	if sc.kind in Schemes.HOSTILE:
		var ready := int(sc.advantages) >= Schemes.READY
		rows.append({"name": "动手", "icon": "p_dagger",
				"desc": "成功率 %d%%; 被人发现是你干的机会 %d%%" % [int(ig.success(sc).total), 100 if sc.revealed else int(100.0 - ig.secrecy(sc))],
				"ok": ready, "why": "机会还没攒够 (%d/%d)" % [int(sc.advantages), Schemes.READY], "harsh": true,
				"do": func(ev: Array) -> Dictionary: return ig.execute(sc, day, ev)})
		var n: int = sc.agents.size()
		rows.append({"name": "拉内应 (%d/%d)" % [n, Schemes.MAX_AGENTS], "icon": "council",
				"desc": "可从双方宫廷选人，再派去打探或掩护",
				"ok": n < Schemes.MAX_AGENTS, "why": "内应满了", "harsh": false, "nav": true, "do": func(_ev: Array) -> Dictionary:
					_open_window("agents", 0, {"scheme": int(sc.id)})
					return {"ok": true, "text": ""}})
		rows.append_array(ig.plot_rows(m,sc,day))
	rows.append({"name": "不搞了", "icon": "banner", "desc": "攒的机会就没了" if sc.kind in Schemes.HOSTILE else "以后还能再来", "ok": true, "why": "", "harsh": true,
			"do": func(_ev: Array) -> Dictionary: return ig.cancel(sc)})
	return rows


## 能拉来当内应的人
func _agent_rows(m: Person, id: int) -> Array:
	var ig := world.intrigue
	var sc: Dictionary = ig.schemes.get(id, {})
	var rows := []
	if sc.is_empty():
		return rows
	var t: Person = world.people[sc.target]
	for q in ig.agent_candidates(sc):
		var pv := ig.invite_preview(sc, q, clock.day)
		rows.append({"person": q, "value": ig.agent_value(q, t), "acc": ig.agent_accept(sc, q), "how": pv.how, "can": pv.ok, "close": ig.closeness(q, t)[0]})
	return rows


# ---- 正中间问你要不要 (盟友叫你帮忙、对方出钱求和) ----

func _answer(yes: bool) -> void:
	var cb: Callable = popup.get("on_yes" if yes else "on_no", Callable())
	close_popup()
	if cb.is_valid():
		cb.call()
	redraw()


# ---- 你的国家: 直辖领地、公国头衔、封臣 (第 5 块; 右边一列的「领地」按钮) ----

func _merchant_estate(id: String) -> Dictionary:
	if id=="":
		_open_realm_window()
	elif world.by_id.has(id) and world.by_id[id].lord==player_id:
		_open_land(id)
	else:
		return Regencies.result(false,"领地已经易主")
	return Regencies.result(true,"")


func _open_realm_window() -> void:
	if player_id == "":
		toast("先选一个人来玩")
		return
	if player=="" and me()!=null:
		var key:="synod" if world.synod.seat(me())!="" else ("service" if not world.service.camp(me()).is_empty() else "merchant")
		_open_window("campaign",0,{"book":key,"detail":""})
		return
	_open_window("realm")


func _realm_rows(m: Person) -> Array:
	var rows := []
	var l := world.liege_of(m)
	if l != null:
		rows.append({"type": "liege", "person": l})
	if m.realm != "":
		rows.append({"type": "gender"})
	rows.append({"type": "government"})
	if m.realm != "" and world.government(m) == "tribal" and window.get("reforms", false):
		for to in ["feudal", "clan"]:
			rows.append({"type": "reform", "to": to})
	if not world.merchants.shop(m).is_empty():
		rows.append({"type":"merchant_house"})
	rows.append({"type": "markets"})
	var inc := world.income(m)
	var dom := world.lands_of(m)
	var used := world.land.active(m)
	for i in dom.size():
		rows.append({"type": "county", "county": dom[i], "active": used.has(dom[i]) or dom[i].occupier != "" and i < inc.limit,
				"capital": m.realm != "" and dom[i].id == world.realms[m.realm].capital})
	if m.realm != "":
		var titles: Array = world.realms[m.realm].titles
		for t in titles.slice(1):
			rows.append({"type": "duchy", "duchy": t})
	for v in world.vassals_of(m):
		rows.append({"type": "vassal", "person": v})
	return rows


func _government_line(m: Person) -> String:
	var rid:=world.realm_of_person(m)
	if not world.realms.has(rid):
		return "目前没有领地"
	var k := world.ruler(rid)
	match world.government(m):
		"administrative":
			return "行省定额，税金 24%，征兵 18%，官职任期三年"
		"mandala":
			return "庙城与贡使，税金 15%，征兵 12%"
		"nomad":
			return "随季节转场，首领威望 %d，%s" % [int(k.prestige), Feudal.rate_text(world,m)]
		"tribal":
			return "首领威望 %d，%s" % [int(k.prestige), Feudal.rate_text(world, m)]
		"clan":
			var taxer := Feudal.collector(world, k)
			return "家族团结 %d，税官%s，%s" % [Feudal.unity(world, k), taxer.name if taxer != null else "空缺", Feudal.rate_text(world, m)]
	return "封臣按合同交税出兵，常备兵用金币供养"


func _realm_tip(r: Dictionary) -> String:
	match r.type:
		"government":
			match world.government(me()):
				"administrative","mandala","nomad":
					return _government_line(me())
				"tribal":
					return "常备兵用威望招募和供养\n首领威望不足 50、达到 50、达到 200 时\n交税分别为 10%、20%、30%，交兵为 15%、25%、40%"
				"clan":
					return "同族成年人对首领的好感影响团结，越团结交税出兵越多\n派管家征税就能兼任税官，管理越高收得越多"
			return "封臣的合同分少交、照常、多交三档"
		"reform":
			var why := Feudal.reform_problem(world, me(), r.to)
			return "和平时都城掌控达到 %d，花 %d 威望改制\n常备兵改用金币，不能改回部落制%s" % [Feudal.REFORM_CONTROL, Feudal.REFORM_COST, "" if why == "" else "\n" + why]
		"gender":
			var law := world.gender_law(player)
			var to := world.next_gender_law(me())
			var cost := int(world.gender_law_cost(player, to))
			var why := world.gender_law_problem(me(), to)
			return "性别法: %s\n点两次改成「%s」%s%s" % [
					World.GENDER_LAWS[law], World.GENDER_LAWS[to], ", 花 %d 威望" % cost if cost > 0 else ", 不花", ("\n现在改不了: " + why) if why != "" else ""]
		"liege":
			return "你效忠的%s" % r.person.name
		"merchant_house":
			return "管理家族商号、参加市议会和贸易同盟"
		"markets":
			return "货物、市场税、调货"
		"county":
			if r.capital:
				return "%s: 你的都城\n看它的聚落和建筑" % r.county.name
			return "%s: 你直辖的领地%s" % [r.county.name, "" if r.active else ", 超过上限, 不出钱不出兵"]
		"duchy":
			return "%s: 你手里的公国头衔\n封给家里人当副王, 那里的领地和封臣都归他管" % world.duchies[r.duchy].name
		"vassal":
			var v: Person = r.person
			return "%s\n%s\n他对你的好感 %+d" % [world.title_of(v), _status_tip(v), v.opinion_of(me()).total]
	return ""


func _realm_click(r: Dictionary) -> void:
	match r.type:
		"government":
			if me().realm != "":
				match world.government(me()):
					"tribal":
						_open_window("realm", 0, {"reforms": not window.get("reforms", false)})
					"clan":
						_open_council_window()
		"reform":
			var why := Feudal.reform_problem(world, me(), r.to)
			if why != "":
				toast(why)
				return
			var index: int = window.rows.find(r)
			if window.armed != index:
				window.armed = index
				toast("再点一次改为%s，花 %d 威望，不能改回" % [Feudal.GOVERNMENTS[r.to], Feudal.REFORM_COST])
				_root.queue_redraw()
				return
			toast(Feudal.reform(world, me(), r.to).text)
			_open_window("realm")
		"gender":
			var to := world.next_gender_law(me())
			var cost := int(world.gender_law_cost(player, to))
			var i: int = window.rows.find(r)
			if window.armed != i:
				window.armed = i
				toast("再点一次: 性别法改成「%s」%s" % [World.GENDER_LAWS[to], " (花 %d 威望)" % cost if cost > 0 else ""])
				_root.queue_redraw()
				return
			toast(world.change_gender_law(me(), to).text)
			_open_window("realm")
		"liege", "vassal":
			show_person(r.person.id)
		"merchant_house":
			campaign_panel.open("merchant",0)
		"markets":
			_open_window("markets")
		"county":
			if r.capital:
				_open_land(r.county.id)  # 都城不能封出去, 点了看它的聚落 (第 15 块)
			else:
				_open_window("grant", 0, {"county": r.county.id})
		"duchy":
			_open_window("grant", 0, {"duchy": r.duchy})


# ---- 封地: 选一个人 (家里的人, 或者本地贵族) ----

func _grant_rows(m: Person, what: Dictionary) -> Array:
	var rows := []
	var day := clock.day
	for p in world.house_members(m.house):
		if p != m and world.grant_problem(m, p, day) == "" and world.realm_of_person(p) in ["", world.realm_of_person(m)]:
			rows.append({"person": p, "new": false})
	if what.has("county"):
		var locals := world.noble_preview()
		for i in 3:
			var n := locals.make_noble(m.culture if m.realm == "" else world.realms[m.realm].culture, false, 22 + i * 9, day, m.own_rite())
			n.homeland = m.homeland
			rows.append({"person": n, "new": true})
		if m.equal_rite():
			var lady := locals.make_noble(m.culture if m.realm == "" else world.realms[m.realm].culture, true, 28, day, m.own_rite())
			lady.homeland = m.homeland
			rows.append({"person": lady, "new": true})
	return rows


func _grant_tip(r: Dictionary) -> String:
	var p: Person = r.person
	var lines := ["%s (%d 岁)" % [p.name, p.age(clock.day)]]
	lines.append("本地贵族家的儿子" if r.new else ((world.relation(me(), p) + ", ") if world.relation(me(), p) != "" else "") + world.house_name(p.house))
	if window.has("county"):
		lines.append("把%s封给他: 他好感 +40 (二十年), 他按合同给你交钱交兵" % world.by_id[window.county].name)
	else:
		lines.append("封他当%s副王: 他好感 +60 (二十年)" % world.duchies[window.duchy].name)
	return "\n".join(lines)


func _grant_click(r: Dictionary) -> void:
	var events := []
	var res: Dictionary
	if window.has("county"):
		res = world.grant_county(me(), world.by_id[window.county], r.person, clock.day, events)
	else:
		res = world.grant_viceroy(me(), window.duchy, r.person, clock.day, events)
	toast(res.text)
	if res.ok:
		events_happened.emit(events)
		_open_window("realm")


func _match_tip(p: Person, r: Dictionary) -> String:
	var c: Person = r.person
	var lines := ["%s (%d 岁, %s)" % [c.name, c.age(clock.day), c.culture_name()]]
	var kin := world.ruler_kin(c)
	lines.append(kin if kin != "" else (("本地贵族家的" + ("女儿" if c.female else "儿子")) if r.new else world.house_name(c.house)))
	if window.get("promise", false):
		lines.append("许诺盛大婚礼，双方成年后三年内须举办")
	elif not (p.adult(clock.day) and c.adult(clock.day)):
		lines.append("先订婚, 都满 16 岁再成亲")
	lines.append(_parts_text("%s家%s: %+d" % [c.name, "答应" if r.acc.total > 0 else "不答应", r.acc.total], r.acc.parts, false))
	return "\n".join(lines)


func _teacher_tip(child: Person, r: Dictionary) -> String:
	var t: Person = r.person
	var rel := world.relation(child, t)
	return "%s (%d 岁)%s\n%s %d: 一年能让%s攒 %.1f 分\n带着 %d 个学生 (最多 %d 个)" % [
			t.name, t.age(clock.day), (", " + rel) if rel != "" else "", Traits.skill_info(child.focus).name, r.skill,
			child.name, (r.skill + (2.0 if Traits.focus_fits(child.childhood(), child.focus) else 0.0)) / 10.0, r.wards, World.MAX_WARDS]


func _set_window_tab(i: int) -> void:
	if window.get("kind", "") != "match":
		_open_window("match", i)
		return
	window.tab = i
	window.page = 0
	_sort_match_rows(window.rows, i)
	_make_window_spots()
	redraw()


func _toggle_wedding() -> void:
	if window.get("kind") != "match" or window.get("concubine", false):
		return
	if world.grand.promises.has(player_id):
		toast("先办妥已承诺的婚礼")
		return
	window.promise = not window.get("promise",false)
	window.armed = -1
	redraw()


func refresh_wards() -> void:
	if window.get("kind") != "wards" or player_id == "" or not popup.is_empty():
		return
	var page: int = window.page
	_open_window("wards",int(window.tab),{"view":window.get("view","")})
	if page > 0 and not window.is_empty():
		window.page = mini(page,_win_pages()-1)
		_make_window_spots()


func refresh_grand() -> void:
	if window.get("kind") == "grand" and player_id != "" and popup.is_empty():
		grand_panel._show(int(window.tab), window.get("view",""), int(window.page))


func _toggle_matri() -> void:
	if window.get("kind", "") != "match":
		return
	window.matri = not window.get("matri", false)
	var p: Person = world.people[window.person]
	for r in window.rows:
		r.acc = Marriage.acceptance(world, me(), p, r.person, clock.day, window.matri)
	_sort_match_rows(window.rows, window.tab)
	_make_window_spots()
	redraw()


func _set_focus(skill: String) -> void:
	var p: Person = world.people[window.person]
	p.focus = skill
	_open_window("teacher")
	toast("%s改学%s" % [p.name, Traits.track_name(skill)])
	_make_person_spots_again()


func _turn_page(step: int) -> void:
	window.armed = -1
	window.page = clampi(window.page + step, 0, _win_pages() - 1)
	_make_window_spots()
	redraw()


func _choose_row(i: int) -> void:
	var p: Person = world.people[window.person]
	var row: Dictionary = window.rows[i]
	match window.kind:
		"actions", "army", "war", "declare", "schemes", "scheme", "campaign", "wards", "grand", "bonds", "frontier", "decisions", "council_task", "council_target", "factions", "faction", "faith", "tenet", "rite", "court", "court_pick", "courtiers", "land", "land_new", "land_district", "markets", "market", "market_link", "culture", "tradition", "dynasty", "look", "reg", "recruit", "acts", "act_plan", "act_place", "act_guests", "act_target":
			_do_action(i)
			return
		"council_pick":
			var seat: String = window.seat
			toast((world.council.fire(p, seat, clock.day) if row.get("remove", false) else world.council.appoint(p, seat, row.person, clock.day)).text)
			_open_window("council")
			refresh_person()
			return
		"agents":
			var sc: Dictionary = world.intrigue.schemes.get(int(window.get("scheme", -1)), {})
			if not sc.is_empty():
				toast(world.intrigue.invite(sc, row.person, clock.day).text)
				_open_scheme(int(sc.id))
			return
		"commander":
			var a: Dictionary = world.warfare.armies.get(int(window.get("army_id", -1)), {}) if window.has("army_id") else world.warfare.army_of(player_id)
			if a.get("owner") == player_id:
				toast(world.warfare.set_commander(a, row.person).text)
				map.selected_army = a.id
			_open_window("army")
			return
		"realm":
			_realm_click(row)
			return
		"grant":
			_grant_click(row)
			return
	var c: Person = row.person
	if window.kind == "teacher":
		p.guardian = c.id
		toast("请%s当%s的老师" % [c.name, p.name])
		_open_window("teacher")
		_make_person_spots_again()
		return
	var events := []
	var r := world.faith.take_concubine(p, c, clock.day, events) if window.get("concubine", false) else world.propose(p, c, clock.day, events, window.get("matri", false), window.get("promise", false))
	toast(r.text)
	if r.ok:
		close_window()
		events_happened.emit(events)
		_make_person_spots_again()


## 人物窗口还开着: 重做能点的地方 (说亲、换老师以后)
func _make_person_spots_again() -> void:
	if person_id == "":
		return
	var keep := window.duplicate()
	var pages: int = window.get("page", 0)
	for f in _family_faces:
		f.queue_free()
	_family_faces.clear()
	_family.clear()
	for s in _person_spots:
		if _hover_spot == s:
			_hover_spot = null
		s.queue_free()
	_person_spots.clear()
	_make_person_spots()
	if not keep.is_empty():
		window = keep
		window.page = pages
		_make_window_spots()  # 窗口的方块要在人物窗口上面
	redraw()


func _focus_holder() -> void:
	if county:
		_focus_realm(world.county_at(county).holder)


func _focus_realm(realm_id: String) -> void:
	_focus_counties(world.counties_of(realm_id))


func _focus_counties(cs: Array) -> void:
	var box := Rect2(cs[0].rect)
	for c in cs:
		box = box.merge(Rect2(c.rect))
	var z := clampf(minf(1300.0 / box.size.x, 900.0 / box.size.y), MapView.ZOOM_MIN, 1.6)
	map.focus(box.get_center(), z)


func _play_this() -> void:
	if county and player_id == "":
		play_requested.emit(world.county_at(county).lord)


# ---- 菜单: 存档、读档、退出 (照三代: 随时能存、能读; 打开菜单时游戏暂停) ----

func _menu() -> void:
	if not popup.is_empty():
		return
	var was := clock.paused
	clock.paused = true
	show_popup({"kind": "menu", "view": "main", "was_paused": was, "armed": -1})


## 菜单里换一页 (main 主菜单 / save 存档 / load 读档)
const BOOK_SIZE := 7


func _book_page(page: int) -> void:
	popup.page = page
	_menu_view("book")


func _book_rect(i: int) -> Rect2:
	return Rect2(MENU_BOX.position + Vector2(28, 94 + 90 * i), Vector2(644, 84))


func _book_button(i: int) -> Rect2:
	return Rect2(MENU_BOX.position.x + 370 + i * 150, MENU_BOX.end.y - 76, 130, 52)


func _book_person(id: String) -> void:
	close_popup()
	clock.paused = true
	if world.people.has(id):
		show_person(id)


func _return_from_menu() -> void:
	close_popup()
	if world.finished():
		show_ending()


func show_ending() -> void:
	clock.paused = true
	var m := me()
	var lines := ["1453 年 12 月 31 日"]
	if not world.chronicle.entries.is_empty():
		lines.append("本局编年史收录了 %d 件大事与地方见闻。" % world.chronicle.entries.size())
	if m != null:
		lines.append("%s  %s" % [world.house_name(m.house), m.name])
		lines.append("直辖 %d 块地，威望 %d，虔诚 %d" % [world.lands_of(m).size(), int(m.prestige), int(m.piety)])
		lines.append("家族在世成员 %d 人" % world.house_members(m.house).filter(func(p: Person) -> bool: return p.alive).size())
	if not world.finished():
		lines.append("往后的岁月，家族的故事仍将继续。")
		show_popup({"kind":"ask", "title":"家族纪事", "icon":"book", "lines":lines,
				"yes":"继续游戏", "no":"回看编年史" if not world.chronicle.entries.is_empty() else "返回地图",
				"on_yes":_toggle_pause, "on_no":_ending_book if not world.chronicle.entries.is_empty() else Callable()})
		return
	show_popup({"kind":"ask", "title":"中世纪的落幕", "icon":"book", "lines":lines,
			"yes":"回看编年史" if not world.chronicle.entries.is_empty() else "返回菜单", "no":"另开新局",
			"on_yes":_ending_book if not world.chronicle.entries.is_empty() else _menu, "on_no":func() -> void: new_game_requested.emit()})


func _ending_book() -> void:
	_menu()
	_book_page(0)


func _menu_view(view: String) -> void:
	var keep := popup.duplicate()
	keep.view = view
	keep.armed = -1
	for s in _popup_spots + _popup_faces:
		if _hover_spot == s:
			_hover_spot = null
		s.queue_free()
	_popup_spots.clear()
	_popup_faces.clear()
	name_edit = null
	popup = keep
	_spot(Rect2(0, 0, 1920, 1080), "", Callable(), _popup_spots)
	_make_menu(popup)
	redraw()


func _menu_button(i: int) -> Rect2:
	return Rect2(MENU_BOX.position.x + 150, MENU_BOX.position.y + 130 + i * 76, 400, 58)


func _menu_row(i: int) -> Rect2:
	return Rect2(MENU_BOX.position.x + 30, MENU_BOX.position.y + (220 if popup.view == "save" else 110) + i * 62, MENU_BOX.size.x - 60, 56)


func _menu_back() -> Rect2:
	return Rect2(MENU_BOX.position.x + 30, MENU_BOX.end.y - 76, 200, 52)


func _make_menu(data: Dictionary) -> void:
	match data.view:
		"main":
			var iron: bool = world.rules.ironman == "on"
			var items := [["继续游戏", _return_from_menu],
					["存档", (func() -> void: toast("铁人模式不能自己存档 (每半年和退出时自动存)")) if iron else _menu_view.bind("save")],
					["读档", (func() -> void: toast("铁人模式不能读档")) if iron else _menu_view.bind("load")],
					["退出游戏", _menu_quit],
					["开局设置", func() -> void:
						close_popup()
						open_rules()]]
			if world.rules.timeline == "historical":
				items.append(["编年史", _book_page.bind(0)])
			for i in items.size():
				_spot(_menu_button(i), "", items[i][1], _popup_spots)
		"book":
			var entries := world.chronicle.entries
			for i in BOOK_SIZE:
				var at: int = entries.size() - 1 - data.page * BOOK_SIZE - i
				if at < 0:
					break
				var entry: Dictionary = entries[at]
				var row: Dictionary = World.Chronicle.by_id[entry.id]
				var view: Callable = _book_person.bind(entry.who) if world.people.has(entry.who) else Callable()
				_spot(_book_rect(i), row.fact + "\n" + entry.result + ("\n" + entry.choice if entry.choice != "" else ""), view, _popup_spots)
			_spot(_menu_back(), "", _menu_view.bind("main"), _popup_spots)
			if data.page > 0:
				_spot(_book_button(0), "", _book_page.bind(data.page - 1), _popup_spots)
			if (data.page + 1) * BOOK_SIZE < entries.size():
				_spot(_book_button(1), "", _book_page.bind(data.page + 1), _popup_spots)
		"save":
			popup.saves = SaveGame.list().filter(func(x: Dictionary) -> bool: return not x.auto).slice(0, MENU_ROWS)
			var me := me()
			var edit := LineEdit.new()
			edit.position = MENU_BOX.position + Vector2(30, 110)
			edit.size = Vector2(450, 52)
			edit.max_length = 40
			edit.text = ("%s %s" % [me.name, GameDate.text(clock.day)]) if me != null else GameDate.text(clock.day)
			edit.add_theme_font_override("font", Look.font("sans"))
			edit.add_theme_font_size_override("font_size", 20)
			edit.add_theme_color_override("font_color", Look.TEXT)
			for state in ["normal", "focus"]:
				var box := StyleBoxFlat.new()
				box.bg_color = Color(0.1, 0.105, 0.12)
				box.border_color = Look.GOLD if state == "focus" else Look.GOLD_DIM
				box.set_border_width_all(2)
				box.set_content_margin_all(10)
				edit.add_theme_stylebox_override(state, box)
			edit.text_submitted.connect(func(t: String) -> void: _save_new(t))
			_root.add_child(edit)
			_popup_faces.append(edit)
			name_edit = edit
			_spot(Rect2(MENU_BOX.position + Vector2(495, 110), Vector2(175, 52)), "用这个名字存一个新的档", func() -> void: _save_new(edit.text), _popup_spots)
			for i in popup.saves.size():
				_spot(_menu_row(i), "点两次: 盖掉这个旧存档", _menu_pick.bind(i), _popup_spots)
			_spot(_menu_back(), "", _menu_view.bind("main"), _popup_spots)
		"load":
			popup.saves = SaveGame.list().slice(0, MENU_ROWS + 2)
			for i in popup.saves.size():
				_spot(_menu_row(i), "点两次: 读这个存档 (现在没存的进度会没了)", _menu_pick.bind(i), _popup_spots)
			_spot(_menu_back(), "", _menu_view.bind("main"), _popup_spots)


## 退出要点两次 (没存的进度会没了)
func _menu_quit() -> void:
	if popup.armed != 99:
		popup.armed = 99
		toast("再点一次「退出游戏」就退出 (没存的进度会没了)")
		redraw()
		return
	quit_requested.emit()


# ---- 开局设置 (照三代的游戏规则: 开局前选, 开始以后只能看) ----

func open_rules() -> void:
	if not popup.is_empty():
		return
	show_popup({"kind": "rules", "view": "rules", "armed": -1})


func _make_rules() -> void:
	for i in Rules.LIST.size():
		var r: Array = Rules.LIST[i]
		for j in r[3].size():
			_spot(_rule_option(i, j), r[2], _pick_rule.bind(r[0], r[3][j][0]), _popup_spots)
	_spot(_menu_back(), "", close_popup, _popup_spots)
	if player_id == "":
		_spot(_rules_reset(), "每一条都换回默认的", _reset_rules, _popup_spots)


## 开局设置里的「恢复默认」
func _rules_reset() -> Rect2:
	return Rect2(MENU_BOX.end.x - 230, MENU_BOX.end.y - 76, 200, 52)


func _reset_rules() -> void:
	if player_id != "":
		return
	if world.rules == Rules.defaults():
		toast("现在就是默认的")
		return
	close_popup()
	rules_changed.emit(Rules.defaults())


const RULES_BOX := Rect2(520,120,880,820)
const RULE_STEP := 59


func _rule_option(i: int, j: int) -> Rect2:
	return Rect2(RULES_BOX.position.x + 200 + j * 218, RULES_BOX.position.y + 82 + i * RULE_STEP, 208, 47)


func _pick_rule(id: String, value: String) -> void:
	if player_id != "":
		toast("游戏开始以后不能改开局设置")
		return
	if world.rules[id] == value:
		return
	var r: Dictionary = world.rules.duplicate()
	r[id] = value
	close_popup()
	rules_changed.emit(r)


func _save_new(label: String) -> void:
	var t := label.strip_edges()
	if t == "":
		t = GameDate.text(clock.day)
	close_popup()
	save_requested.emit(t, "")


## 存档名单里点了一个: 点两次才算 (盖掉旧档、读档都不能反悔)
func _menu_pick(i: int) -> void:
	if popup.armed != i:
		popup.armed = i
		toast("再点一次确定")
		redraw()
		return
	var s: Dictionary = popup.saves[i]
	if popup.view == "save":
		close_popup()
		save_requested.emit(s.label, s.path.get_file().get_basename())
	else:
		close_popup()
		load_requested.emit(s.path)


func _toggle_help() -> void:
	show_help = not show_help
	_root.queue_redraw()


func _toggle_pause() -> void:
	if not popup.is_empty():
		return
	if player_id == "":
		toast("先在地图上点一块领地, 选一个国王或者封臣来玩")
		return
	if world.finished():
		show_ending()
		return
	clock.toggle_pause()
	_root.queue_redraw()


func _set_speed(s: int) -> void:
	clock.set_speed(s)
	_root.queue_redraw()


func _make_theme() -> Theme:
	var t := Theme.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.065, 0.075, 0.97)
	box.border_color = Look.GOLD_DIM
	box.set_border_width_all(2)
	box.set_content_margin_all(10)
	t.set_stylebox("panel", "TooltipPanel", box)
	t.set_font("font", "TooltipLabel", Look.font("sans"))
	t.set_font_size("font_size", "TooltipLabel", 19)
	t.set_color("font_color", "TooltipLabel", Look.TEXT)
	return t


## 看不见的方块: 鼠标指着显示说明, 点一下做事
class Spot:
	extends Control

	var hud: Hud
	var on_click: Callable

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		if on_click.is_valid():
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)

	func _on_enter() -> void:
		hud._hover_spot = self
		hud.map.clear_hover()
		hud.redraw()

	func _on_exit() -> void:
		if hud._hover_spot == self:
			hud._hover_spot = null
		hud.redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and hud.popup.is_empty() and hud._window_spots.has(self) and not hud.window.is_empty():
			accept_event()
			if hud._win_pages() > 1:
				hud._turn_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and on_click.is_valid():
			on_click.call()
			accept_event()


## 所有的画都在这里画
class Root:
	extends Control

	var hud: Hud

	func hot(rect: Rect2) -> bool:
		return hud._hover_spot != null and hud._hover_spot.visible and Rect2(hud._hover_spot.position, hud._hover_spot.size).is_equal_approx(rect)

	func _draw() -> void:
		Look.begin_frame()
		_top_bar()
		_right_menu()
		_bottom_left()
		_map_modes()
		_date_bar()
		if hud.player_id == "":
			_banner()
		_alert_row()
		_war_row()
		if hud.person_id != "":
			_person_panel()
		if hud.county:
			_county_panel()
		if not hud.window.is_empty():
			_window()
		if hud.show_help:
			_help()
		_notifications()
		_map_tooltip()
		_toast()
		if not hud.popup.is_empty():
			_popup()

	# ---- 右上角 ----
	func _top_bar() -> void:
		var r := TOP_BAR
		var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
				Vector2(r.position.x + 22, r.end.y), Vector2(r.position.x, r.end.y - 22)])
		draw_colored_polygon(pts, Look.PANEL)
		draw_polyline(PackedVector2Array([Vector2(r.end.x, r.end.y), Vector2(r.position.x + 22, r.end.y),
				Vector2(r.position.x, r.end.y - 22), r.position]), Look.GOLD_DIM, 2.0, true)
		for i in RESOURCES.size():
			var res: Array = RESOURCES[i]
			var x: float = TOP_SLOTS[i]
			var caption: String = ["金币", "威望", "虔诚", "名望", "兵力", "直辖"][i]
			Look.text(self, Vector2(x + 39, 21), caption, 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 65, "sans")
			if i > 0:
				draw_line(Vector2(x - 6, 8), Vector2(x - 6, 50), Color(Look.GOLD_DIM, 0.5), 1.0)
			draw_circle(Vector2(x + 17, 29), 16, Color("0d0f11"))
			draw_arc(Vector2(x + 17, 29), 16, 0, TAU, 32, Color(Look.GOLD_DIM, 0.73), 1.5, true)
			Icons.draw(self, Rites.icon(hud.me().own_rite()) if i == 2 and hud.me() != null else res[0], Vector2(x + 17, 29), 24, Color(res[1]).lerp(Look.TEXT_DIM, 0.34))
			if hud.player_id == "" or not hud.world.people.has(hud.player_id) or (i == 3 and hud.me().house == ""):
				Look.text(self, Vector2(x + 39, 45), "—", 20, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			else:
				var m := hud.me()
				var inc := hud.world.income(m)
				var value := "—"
				var gain := ""
				match i:
					0:
						value = str(int(m.gold))
						gain = "%+.1f" % inc.gold
					1:
						value = str(int(m.prestige))
						gain = "%+.1f" % hud.world.prestige_gain(m).total
					2:
						value = str(int(m.piety))
						gain = "%+.1f" % hud.world.faith.piety_gain(m).total
					3:
						var dy := hud.world.dynasties
						value = str(int(dy.renown(dy.dyn_of(m.house))))
						gain = "%+.1f" % float(dy._gain.get(dy.dyn_of(m.house), 0.0))
					4:
						value = str(int(inc.levy))
					5:
						value = "%d/%d" % [inc.domain, inc.limit]
				Look.text(self, Vector2(x + 39, 47), value, 21, Look.RED if (i == 5 and inc.domain > inc.limit) or value.begins_with("-") else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 66, "sans")
				Look.text(self, Vector2(x + 71, 21), gain, 14, Look.RED if gain.begins_with("-") else Look.GREEN, HORIZONTAL_ALIGNMENT_RIGHT, 35, "sans")

	# ---- 屏幕上方正中: 提醒 ----
	func _alert_row() -> void:
		var n := hud.alerts.size()
		for i in n:
			var a: Dictionary = hud.alerts[i]
			var r := hud._alert_rect(i, n)
			var c := r.get_center()
			var label: String = ALERT_LABELS.get(a.kind, "")
			var wide := r.size.x >= 83
			var tint: Color = a.color
			draw_rect(r, Color("353e3b") if hot(r) else Color("1a1e1fee"))
			draw_rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), tint.darkened(0.3))
			if wide:
				Icons.draw(self, a.icon, Vector2(r.position.x + 18, c.y), 23, tint)
				Look.text_center(self, Rect2(r.position.x + 30, r.position.y, r.size.x - 52, 48), label, 16, Look.TEXT, "sans")
				Look.text_center(self, Rect2(r.end.x - 23, r.position.y, 21, 48), str(a.count), 15, tint, "sans")
			else:
				Icons.draw(self, a.icon, c - Vector2(0, 8), minf(22, r.size.x), tint)
				var brief := label + " " + str(a.count) if r.size.x >= 51 else str(a.count)
				Look.text_center(self, Rect2(r.position + Vector2(0, 26), Vector2(r.size.x, 19)), brief, 14, Look.TEXT, "sans")

	# ---- 右上角资源条左边: 在打的仗 (第 6 块) ----
	func _war_row() -> void:
		if hud.player_id == "":
			return
		var wf := hud.world.warfare
		var list := wf.wars_of(hud.player_id)
		for i in list.size():
			var war: Dictionary = list[i]
			var r := hud._war_icon_rect(i)
			var c := r.get_center()
			var sc: float = wf.score(war).total * wf.side(war, hud.player_id)
			var col := Look.GREEN if sc > 0.5 else (Look.RED if sc < -0.5 else Look.TEXT)
			Look.round_button(self, c, WAR_ICON_R, War.CB_ICONS.get(war.cb, "swords"), col, false, hot(r))
			Look.text_center(self, Rect2(c.x - 26, c.y + 16, 52, 18), "%+d" % int(sc), 14, col, "sans")

	# ---- 右边一列 ----
	func _right_menu() -> void:
		var r := RIGHT_MENU
		draw_rect(r.grow(3), Color("111515ac"))
		draw_rect(r, Color("1b2223f7"))
		draw_rect(r, Look.GOLD_DIM, false, 2.0)
		Look.corners(self, r.grow(-4))
		for y in [278, 450, 674]:
			draw_line(Vector2(r.position.x + 12, y), Vector2(r.end.x - 12, y), Color(Look.GOLD_DIM, 0.65), 1.0)
			draw_rect(Rect2(r.get_center().x - 3, y - 2, 6, 4), Look.GOLD_DIM)
		for i in MENU.size():
			var m: Array = MENU[i]
			var box := Hud.section_rect(i)
			var on: bool = hud.window.get("kind", "") == SECTIONS[i]
			if on or hot(box):
				draw_rect(box, Color("394942") if on else Color("353a38"))
				draw_rect(Rect2(box.position, Vector2(4, box.size.y)), Look.GOLD)
			var tint := Color(m[1]).lerp(Look.TEXT_DIM, 0.56)
			Icons.draw(self, m[0], box.position + Vector2(24, 25), 29, Look.GOLD if on else tint)
			Look.text_center(self, Rect2(box.position + Vector2(40, 0), Vector2(78, 50)), m[2], 18,
					Look.GOLD if on else Look.TEXT, "sans")

	## 头像框的形状: 上面是圆拱的窗户
	func arch() -> PackedVector2Array:
		var r := PORTRAIT
		var pts := PackedVector2Array()
		var radius := r.size.x / 2.0
		var top := r.position.y + radius
		for k in range(0, 33):
			var a := PI + PI * k / 32.0
			pts.append(Vector2(r.get_center().x + cos(a) * radius, top + sin(a) * radius))
		pts.append(r.end)
		pts.append(Vector2(r.position.x, r.end.y))
		return pts

	# ---- 左下角 ----
	func _bottom_left() -> void:
		# 头像框 (底色和头像在下面一层 _back 里画, 这里只描边)
		var r := PORTRAIT
		var arch := arch()
		var outline := arch.duplicate()
		outline.append(arch[0])
		draw_polyline(outline, Color("171514"), 7.0, true)
		draw_polyline(outline, Look.GOLD_DIM, 2.0, true)
		draw_arc(Vector2(r.get_center().x, r.position.y + r.size.x / 2), r.size.x / 2 - 5, PI, TAU, 48, Color(Look.GOLD, 0.37), 1.0, true)
		if hud.player_id != "":
			var me := hud.me()
			Look.panel(self, NAME_PLATE, Look.PANEL)
			Look.text_center(self, NAME_PLATE, "%s  %d 岁" % [me.name, me.age(hud.clock.day)], 20, Look.TEXT)
		else:
			Look.text_center(self, Rect2(r.position.x, 890, r.size.x, 40), "还没选人", 22, Look.TEXT_DIM)
		# 头像左边三个小方块
		var squares := [["candle", Icons.FLAME], ["cross", Icons.SILVER], ["banner", Color("4a78b0")]]
		for i in 3:
			var box := Rect2(0, LEFT_SQUARES_Y[i] - 20, 45, 40)
			Look.panel(self, box, Look.PANEL, false)
			draw_rect(box, Look.GOLD if hot(box) else Look.GOLD_DIM, false, 1.5)
			var sq: String = Rites.icon(hud.me().own_rite()) if i == 1 and hud.me() != null else squares[i][0]
			Icons.draw(self, sq, box.get_center(), 30, squares[i][1])
		# 主要头衔: 王冠 + 纹章盾
		Icons.draw(self, "crown", Vector2(33, 997), 40, Icons.GOLD)
		_shield(TITLE_SHIELD, hud.player, hud.me())
		# 下面一排圆按钮: 家族、压力、召集军队、决议
		var labels := ["house", "bust", "swords", "decree", "chalice"]
		for i in 5:
			var c: Vector2 = BOTTOM_ROW[i][0]
			var rad: float = BOTTOM_ROW[i][1]
			if i == 1:
				draw_rect(STRESS_BAR, Color(0.06, 0.065, 0.075, 0.95))
				if hud.player_id != "":
					var st := hud.me().stress / Person.MAX_STRESS
					draw_rect(Rect2(STRESS_BAR.position, Vector2(STRESS_BAR.size.x * st, STRESS_BAR.size.y)), Color("985c4c"))
				draw_rect(STRESS_BAR, Look.GOLD_DIM, false, 1.5)
			Look.round_button(self, c, rad, labels[i], [Color("8a3a32"), Look.TEXT_DIM, Color("e0e4e8"), Icons.PARCHMENT, Icons.GOLD][i], false, hot(Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2)))

	## 国家的纹章盾 (封臣用自己家族的纹章); 还没选人时是一面灰盾牌, 上面一个问号
	func _shield(r: Rect2, realm_id: String, who: Person = null) -> void:
		if who != null and who.realm == "" and hud.world.houses.has(who.house):
			var hs: Dictionary = hud.world.houses[who.house]
			Icons.arms(self, r, int(hs.design) % Icons.DESIGNS, hs.color, Icons.charge_color(hs.color, int(hs.design)))
			return
		if realm_id != "" and hud.world.realms.has(realm_id):
			Icons.realm_arms(self, r, hud.world.realms[realm_id])
			return
		var pts := Icons.shield_points(r)
		draw_colored_polygon(pts, Color(0.3, 0.3, 0.32))
		pts.append(pts[0])
		draw_polyline(pts, Color("d9c08a"), 2.0, true)
		Look.text_center(self, Rect2(r.position, Vector2(r.size.x, r.size.y * 0.85)), "?", int(r.size.x * 0.5), Color(1, 0.97, 0.9), "sans")

	# ---- 右下角: 地图模式 ----
	func _map_modes() -> void:
		if hud.player_id!="":
			_wide_button(CAMPAIGN_BOOK,"王朝纪事",hud.window.get("kind")=="campaign")
		var regions := hud.world.atlas.sheets
		if regions.size()>1:
			var at := hud.map.sheet
			_wide_button(MAP_SHEETS,"%s    前往%s"%[regions[at].label,regions[(at+1)%regions.size()].label],false)
		_wide_button(FIND_PLACE,"查找领地",false)
		Look.panel(self, MAP_MODES, Look.PANEL)
		for i in LAYERS.size():
			var box := Hud.layer_rect(i)
			var on: bool = hud.map.mode == LAYERS[i]
			Look.tab(self, box, on, hot(box))
			Icons.draw(self, LAYER_ICONS[i], box.get_center() - Vector2(0, 10), 23, Look.GOLD if on else Look.TEXT_DIM)
			Look.text_center(self, Rect2(box.position + Vector2(0, 31), Vector2(62, 22)), MapView.MODE_NAMES[LAYERS[i]], 16, Look.TEXT if on else Look.TEXT_DIM, "sans")

	# ---- 右下角: 日期和速度 ----
	func _date_bar() -> void:
		var r := DATE_BAR
		var pts := PackedVector2Array([Vector2(r.position.x + 18, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + 18)])
		draw_colored_polygon(pts, Look.PANEL)
		draw_polyline(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + 18), Vector2(r.position.x + 18, r.position.y), Vector2(r.end.x, r.position.y)]), Look.GOLD_DIM, 2.0, true)
		Look.text_center(self, Rect2(1330, 1042, 34, 36), "≡", 24, Look.TEXT, "sans")
		Look.text_center(self, Rect2(1368, 1042, 34, 36), "?", 22, Look.TEXT, "sans")
		var paused := hud.clock.paused
		Look.text_center(self, Rect2(1410, 1040, 300, 40), hud.clock.text(), 24, Look.TEXT_DIM if paused else Look.TEXT)
		Look.text_center(self, Rect2(1708, 1040, 40, 40), "‖" if paused else "▶", 20, Look.RED if paused else Look.GREEN, "sans")
		for i in 5:
			var box := Rect2(SPEED_BOXES_X + i * 33, 1048, 31, 26)
			var on: bool = i < hud.clock.speed
			var fill := Color(0.12, 0.13, 0.14)
			if on:
				fill = Color("79483e") if paused else Color("52664a")
			draw_rect(box, fill)
			draw_rect(Rect2(box.position + Vector2(4, 4), Vector2(23, 2)), Color(Look.TEXT, 0.13 if on else 0.035))
			draw_rect(box, Look.GOLD if hot(Rect2(SPEED_BOXES_X + i * 33, 1044, 31, 32)) else Color(0, 0, 0, 0.6), false, 1.5)
		if paused and hud.player_id != "":
			var tag := Rect2(1508, 1004, 132, 32)
			Look.panel(self, tag, Look.PANEL)
			Look.text_center(self, tag, "已暂停", 16, Look.RED, "sans")

	# ---- 还没选国王: 上面的提示 ----
	func _banner() -> void:
		Look.panel(self, BANNER)
		Look.text_center(self, BANNER, "867 年的%s    点一块领地选人" % (hud.world.atlas.sheets[hud.map.sheet].name if hud.map.sheet>0 else "不列颠群岛"), 30, Look.GOLD)
		_wide_button(RULES_BUTTON, "开局设置", false)
		if hud._fuji_spot.visible:
			_wide_button(FUJI_BUTTON,"执掌藤原北家",false)
		if hud._bitchu_spot.visible:
			_wide_button(BITCHU_BUTTON,"出任备中国司",false)
		if hud._ariwara_spot.visible:
			_wide_button(ARIWARA_BUTTON,"执掌在原家",false)
		_wide_button(ABBEY_BUTTON,"当主教",false)
		_wide_button(ROME_BUTTON,"当教皇",false)
		if hud.county>0:
			_wide_button(FOUNDER_BUTTON,"自建人物",true)
			_wide_button(CAMP_BUTTON,"在这里当冒险者",false)
			_wide_button(SHOP_BUTTON,"在这里当商人",false)

	# ---- 左边的领地窗口 ----
	# ---- 左边的人物窗口 ----
	func _person_panel() -> void:
		var w := hud.world
		var p: Person = w.people[hud.person_id]
		var day := hud.clock.day
		var r := SIDE_PANEL
		Look.panel(self, r, Color("171c1e"))
		var realm: Dictionary = w.realms.get(p.realm, {})
		var liege_realm: Dictionary = w.realms.get(p.liege_realm, {})
		var band: Color = realm.color if not realm.is_empty() else (Color(liege_realm.color, 0.6) if not liege_realm.is_empty() and w.is_landed(p) else Look.GOLD_DIM)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 312)), Color(band.lerp(Look.TEXT_DIM, 0.32), 0.2))
		draw_line(Vector2(0, 312), Vector2(r.size.x, 312), Look.GOLD_DIM, 2.0)
		Look.hall(self, CHAR_FACE)
		draw_rect(CHAR_FACE.grow(2), Look.GOLD_DIM, false, 2.0)
		Look.corners(self, CHAR_FACE.grow(9))
		Look.text_center(self, Rect2(r.end.x - 52, 14, 38, 38), "✕", 24, Look.TEXT if hot(Rect2(r.end.x - 52, 14, 38, 38)) else Look.TEXT_DIM, "sans")
		# 名字、头衔、岁数、文化
		var name_size := 34 if p.name.length() <= 6 else 26
		if Look.font().get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > 224 and p.name.contains("·"):
			# 长名字 (爱尔兰人带父名: 梅尔·辛希尔·麦克·穆格龙) 在中间的「·」那里分两行
			var cut := p.name.length() / 2
			var best := -1
			for i in p.name.length():
				if p.name[i] == "·" and (best < 0 or absi(i - cut) < absi(best - cut)):
					best = i
			Look.text(self, Vector2(284, 58), p.name.left(best + 1), 24, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 224)
			Look.text(self, Vector2(284, 88), p.name.substr(best + 1), 24, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 224)
		else:
			Look.text(self, Vector2(284, 76), p.name, name_size, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 224)
		var title := w.title_of(p) if p.alive else ""
		if title == "" and p.alive and p.clergy:
			title = "修士"
		if title != "":
			Look.text(self, Vector2(286, 110), title, 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 250, "sans")
		var born: int = GameDate.from_day(p.birth_day)[0]
		if p.alive:
			Look.text(self, Vector2(286, 144), "%d 岁 (%d 年生), %s" % [p.age(day), born, Rites.rite_name(p.own_rite())], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 256, "sans")
		else:
			Look.text(self, Vector2(286, 144), "已故, 享年 %d 岁 (%d 年)" % [p.age(day), GameDate.from_day(p.death_day)[0]], 18, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		Look.text(self, Vector2(286, 174), "%s, %s" % [p.culture_name(), w.house_name(p.house)], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 250, "sans")
		if not realm.is_empty():
			Icons.realm_arms(self, Rect2(286, 196, 56, 66), realm)
			Look.text(self, Vector2(354, 236), w.realm_name(p.realm), 20, Look.TEXT)
			var al := w.allies(p.realm)
			var al_text := "同盟: " + ("、".join(al.slice(0, 2 if al.size() > 3 else 3).map(func(r: String) -> String: return w.realm_name(r))) if not al.is_empty() else "没有")
			if al.size() > 3:
				al_text += " 等 %d 国" % al.size()  # 太多放不下, 鼠标指着看全部
			if p.tyranny >= 1.0:
				al_text += ", 暴政 %d" % int(p.tyranny)
			Look.text(self, CHAR_ALLIES.position + Vector2(10, 22), al_text, 15, Look.GOLD if hot(CHAR_ALLIES) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, CHAR_ALLIES.size.x - 10, "sans")
		elif w.houses.has(p.house):
			var hs: Dictionary = w.houses[p.house]
			Icons.arms(self, Rect2(286, 196, 56, 66), int(hs.design) % Icons.DESIGNS, hs.color, Icons.charge_color(hs.color, int(hs.design)))
			Look.text(self, Vector2(354, 236), hs.name, 20, Look.TEXT)
		# 封臣效忠谁、合同; 关在大牢里
		if realm.is_empty() and p.alive:
			var line := hud._status_line(p)
			if line != "":
				var red := p.prisoner_of != ""
				Look.text(self, CHAR_ALLIES.position + Vector2(10, 22), line, 15, Look.RED if red else (Look.GOLD if hot(CHAR_ALLIES) else Look.TEXT_DIM), HORIZONTAL_ALIGNMENT_LEFT, CHAR_ALLIES.size.x - 10, "sans")
		# 健康、压力
		Look.text(self, CHAR_HEALTH.position + Vector2(8, 25), "健康", 20, Look.GOLD)
		var ht := p.health_text(day) if p.alive else "已故"
		var hcol := Look.GREEN if ht in ["好", "很好"] else (Look.RED if ht in ["差", "很差"] else Look.TEXT)
		Look.text(self, CHAR_HEALTH.position + Vector2(80, 25), ht, 20, hcol, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		if p.alive and p.pregnant.is_empty():
			var illness := w.memory.health.complaint(p)
			var exposure := w.memory.health.exposed(p)
			var notice: String = ""
			if not illness.is_empty():
				notice = "%s    余 %d 天" % [illness.text,int(illness.until)-day]
			elif not exposure.is_empty():
				notice = "疫区预警"
			if notice != "":
				Look.text(self, CHAR_HEALTH.position + Vector2(144,25), notice, 16, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 214, "sans")
		if p.alive and (p.dread >= 1.0 or w.is_landed(p)) and p.pregnant.is_empty():
			Look.text(self, CHAR_DREAD.position + Vector2(8, 25), "恐惧", 18, Look.GOLD if hot(CHAR_DREAD) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			Look.text(self, CHAR_DREAD.position + Vector2(60, 25), str(int(p.dread)), 20, Look.RED if p.dread >= 45.0 else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		if p.alive and not p.pregnant.is_empty():
			var due := GameDate.from_day(int(p.pregnant.due))
			Icons.draw(self, "cradle", CHAR_HEALTH.position + Vector2(196, 17), 28, Look.GOLD)
			Look.text(self, CHAR_HEALTH.position + Vector2(216, 25), "怀孕了, 大约 %d 年 %d 月生" % [due[0], due[1]], 17, Color("e0a0b0"), HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		Look.text(self, CHAR_STRESS.position + Vector2(8, 25), "压力", 20, Look.GOLD)
		var bar := Rect2(CHAR_STRESS.position + Vector2(80, 9), Vector2(300, 16))
		draw_rect(bar, Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * p.stress / Person.MAX_STRESS, bar.size.y)), Color("b0503a"))
		for k in [1, 2, 3]:
			draw_line(bar.position + Vector2(bar.size.x * k / 4.0, 0), bar.position + Vector2(bar.size.x * k / 4.0, bar.size.y), Color(0, 0, 0, 0.6), 2.0)
		draw_rect(bar, Look.GOLD_DIM, false, 1.0)
		Look.text(self, bar.position + Vector2(bar.size.x + 14, 15), "%d (第 %d 档)" % [int(p.stress), p.stress_level()], 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		# 性格特点
		draw_line(Vector2(30, 420), Vector2(r.size.x - 30, 420), Color(Look.GOLD_DIM, 0.5), 1.0)
		Look.text(self, Vector2(32, 445), "性格与经历", 20, Look.GOLD)
		var badges := hud._person_badges(p)
		for i in badges.size():
			var br := hud._badge_rect(i)
			Icons.trait_icon(self, badges[i], br.get_center(), BADGE)
			if i < 14:
				var tag: String = Traits.education_name(badges[i]) if badges[i] is Dictionary else Traits.get_trait(badges[i]).name
				if tag.length() > 5:
					tag = tag.left(4) + "…"
				Look.text_center(self, Rect2(br.get_center().x - 35, br.end.y, 70, 21), tag, 15, Look.TEXT_DIM, "sans")
			if hot(br):
				draw_rect(br.grow(3), Look.GOLD, false, 2.0)
		# 本事
		draw_line(Vector2(30, 600), Vector2(r.size.x - 30, 600), Color(Look.GOLD_DIM, 0.5), 1.0)
		Look.text(self, Vector2(32, 626), "能力", 20, Look.GOLD)
		for i in Traits.SKILLS.size():
			var sr := hud._skill_rect(i)
			var c := Vector2(sr.get_center().x, CHAR_SKILLS_Y)
			draw_rect(sr, Color("2c3434") if hot(sr) else Color("21282a"))
			var sk: String = Traits.SKILLS[i]
			Icons.skill_icon(self, sk, c, 40)
			Look.text_center(self, Rect2(sr.position.x, c.y + 22, sr.size.x, 24), Traits.skill_info(sk).name, 17, Look.TEXT_DIM, "sans")
			Look.text_center(self, Rect2(sr.position.x, c.y + 45, sr.size.x, 32), str(p.skill(sk, day)), 24, Look.TEXT, "sans")
			if hot(sr):
				draw_rect(sr.grow(3), Look.GOLD, false, 2.0)
		# 对你的好感
		draw_line(Vector2(30, 758), Vector2(r.size.x - 30, 758), Color(Look.GOLD_DIM, 0.5), 1.0)
		var young := p.alive and p.realm != "" and not p.adult(day)
		var oy := MINOR_OPINION.position.y+23 if young else CHAR_OPINION.position.y + 29
		if hud.player_id == "":
			pass
		elif hud.player_id == p.id:
			Look.text(self, Vector2(32, oy), "这就是你", 20, Look.GREEN)
		elif p.alive and hud.player_id != "":
			var o := p.opinion_of(hud.me())
			Look.text(self, Vector2(32, oy), "他对你的好感", 19, Look.GOLD)
			var ocol := Look.GREEN if o.total > 0 else (Look.RED if o.total < 0 else Look.TEXT)
			Look.text(self, Vector2(190, oy + 2), "%+d" % o.total, 26, ocol)
			var fear: int = p.fear_of(hud.me())
			if fear > 0:
				Look.text(self, Vector2(270, oy), "怕你" if fear == 1 else "被你吓坏了", 17, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 100, "sans")
		# 小孩: 学什么、老师是谁
		if p.alive and not p.adult(day):
			var school_box := MINOR_SCHOOL if young else CHAR_HEIR
			var sy := school_box.position.y + (21 if young else 25)
			Look.text(self, Vector2(32, sy), "上学", 19, Look.GOLD)
			var school := "6 岁开始跟老师学"
			if p.age(day) >= 6:
				var g: String = ("老师 " + w.people[p.guardian].name) if p.guardian != "" else ("宫廷老师 " + w.household.tutor_for(p).name if w.household.tutor_for(p) != null else "没有老师")
				school = "学%s, %s" % [Traits.skill_info(p.focus).name, g]
			Look.text(self, Vector2(100, sy), school, 18, Look.GOLD if hot(school_box) else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 420, "sans")
		# 继承人
		if p.alive and p.realm != "":
			var law := Succession.realm_law(w, p.realm)
			var h := w.heir(p.realm, day)
			var heir_box := MINOR_HEIR if young else CHAR_HEIR
			var hy := heir_box.position.y + (21 if young else 25)
			Look.text(self, Vector2(32, hy), "继承人", 19, Look.GOLD)
			if h:
				var rel := w.relation(p, h)
				Look.text(self, Vector2(110, hy), "%s (%s%d 岁)" % [h.name, (rel + ", ") if rel != "" else "", h.age(day)], 19, Look.TEXT if not hot(heir_box) else Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
			else:
				Look.text(self, Vector2(110, hy), "没有能继承的男人", 18, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			Look.text(self, Vector2(430, hy), Succession.NAMES[law], 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		# 家人
		draw_line(Vector2(30, 852), Vector2(r.size.x - 30, 852), Color(Look.GOLD_DIM, 0.5), 1.0)
		Look.text(self, Vector2(32, 876), "家人", 19, Look.GOLD)
		if hud._family.is_empty():
			Look.text(self, Vector2(90, 876), "没有", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		for i in hud._family.size():
			var fr := hud._family_rect(i)
			draw_rect(fr, Color(0.12, 0.12, 0.13))
			draw_rect(fr.grow(1), Look.GOLD if hot(fr) else Look.GOLD_DIM, false, 1.0)
			var f: Person = w.people[hud._family[i]]
			Look.text_center(self, Rect2(fr.position.x - 4, fr.end.y + 2, fr.size.x + 8, 18), hud._tie(p, f), 13, Look.TEXT_DIM if f.alive else Color(Look.TEXT_DIM, 0.5), "sans")
		var total := 4 + p.secondary.size() + p.concubines.size() + hud._known_lovers(p).size() + hud._plain_friends(p).size() + w.children_of(p).size() + w.siblings_of(p).size()
		if hud._family.size() == FAMILY_MAX and total > FAMILY_MAX:
			Look.text(self, Vector2(hud._family_rect(FAMILY_MAX - 1).end.x + 8, FAMILY_Y + 38), "…", 22, Look.TEXT_DIM)
		var buttons := hud._person_buttons(p)
		for i in buttons.size():
			_icon_button(hud._button_rect(i, buttons.size()), buttons[i][0], buttons[i][1], i > 0)

	func _icon_button(r: Rect2, label: String, icon: String, main: bool) -> void:
		var lit := hot(r)
		Look.plate(self, r, lit, main)
		var f := Look.font()
		var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		if tw + 40 > r.size.x:
			Look.text_center(self, r, label, 18, Look.TEXT)
			return
		var x0 := r.get_center().x - (tw + 34) / 2.0
		Icons.draw(self, icon, Vector2(x0 + 14, r.get_center().y), 30, Look.GOLD)
		Look.text(self, Vector2(x0 + 34, r.get_center().y + 8), label, 20, Look.TEXT)

	# ---- 右边的窗口: 说亲、教育、互动、你的国家、封地 ----
	func _travel_plan(win: Dictionary) -> void:
		var r := hud._plan_rect()
		var d := hud.act_draft
		var x := r.position.x + 32
		var y := r.position.y
		var kind: Dictionary = Activities.KINDS[d.kind]
		Look.panel(self, r, Color("141518"))
		Icons.draw(self, kind.icon, Vector2(x + 18, y + 42), 32, Look.GOLD)
		Look.text(self, Vector2(x + 52, y + 52), kind.name, 31, Look.TEXT)
		var close := Rect2(r.end.x - 52, y + 14, 38, 38)
		Look.text_center(self, close, "✕", 24, Look.TEXT if hot(close) else Look.TEXT_DIM, "sans")
		draw_line(Vector2(x, y + 73), Vector2(r.end.x - 32, y + 73), Look.GOLD_DIM)
		if win.travel:
			Look.plate(self, RoutePanel.OPEN, hot(RoutePanel.OPEN), true)
			Look.text_center(self, RoutePanel.OPEN, "调整旅路" if d.has("route") else "筹划旅路", 21, Look.TEXT, "sans")
			var line := y + (426 if win.invites else 332)
			Look.text(self, Vector2(x, line), "路上安排", 22, Look.GOLD)
			Look.text(self, Vector2(x + 360, line), "已选 %d / %d" % [d.kit.size(), Activities.KIT_MAX], 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 424, "sans")
		for i in win.rows.size():
			var row: Dictionary = win.rows[i]
			var box := hud._plan_row(i)
			var a := box.position
			if row.harsh:
				draw_line(Vector2(x, a.y - 28), Vector2(r.end.x - 32, a.y - 28), Color(Look.GOLD_DIM, 0.65))
				var armed: bool = win.armed == i
				var verb := "发请帖" if Activities.social(d.kind) else "上路"
				Look.text(self, Vector2(x, a.y + 29), row.desc, 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 375, "sans")
				if not row.ok:
					Look.text(self, Vector2(x, a.y + 56), row.why, 17, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 375, "sans")
				else:
					Look.text(self, Vector2(x, a.y + 56), "付完还剩 %d 金币" % (int(hud.me().gold) - int(row.total)), 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 375, "sans")
				Look.plate(self, box, hot(box), row.ok)
				Look.text_center(self, box, ("确认" if armed else "") + "%s    %d 金币" % [verb, row.total], 23, Look.TEXT if row.ok else Look.TEXT_DIM, "sans")
			elif row.has("kit"):
				_travel_kit(box, row)
			elif i == 0:
				Look.plate(self, box, hot(box))
				var dest := hud._act_at()
				if hud.world.by_id.has(dest):
					var c: Dictionary = hud.world.by_id[dest]
					draw_texture_rect(MapView.Art.texture(MapView.Art.map_key(hud.world,c)), Rect2(a + Vector2(8, 21), Vector2(104, 64)), false)
				else:
					Icons.draw(self, "cross", a + Vector2(56, 52), 42, Look.GOLD)
				Look.text(self, a + Vector2(126, 40), hud._act_place_label(d.kind, d.place), 28, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 406)
				Look.text(self, a + Vector2(532, 39), "换个地方", 17, Look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 126, "sans")
				Look.text(self, a + Vector2(126, 78), row.desc, 17, Look.RED if row.get("risk",false) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 141, "sans")
			else:
				Look.plate(self, box, hot(box))
				Icons.draw(self, row.icon, a + Vector2(34, 42), 29, Look.GOLD)
				Look.text(self, a + Vector2(68, 33), row.name.get_slice(": ", 1) if i == 1 else row.name, 22, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 414, "sans")
				Look.text(self, a + Vector2(492, 33), "换个安排" if i == 1 else "挑选", 16, Look.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 166, "sans")
				Look.text(self, a + Vector2(68, 63), row.desc, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 83, "sans")

	func _travel_kit(box: Rect2, row: Dictionary) -> void:
		var a := box.position
		var info: Dictionary = Activities.KIT[row.kit]
		Look.plate(self, box, hot(box), row.active)
		var ink := Look.TEXT if row.ok else Look.TEXT_DIM
		draw_rect(Rect2(a + Vector2(15, 25), Vector2(14, 14)), Look.GOLD_DIM, false, 1.5)
		if row.active:
			draw_rect(Rect2(a + Vector2(18, 28), Vector2(8, 8)), Look.GOLD)
		Icons.draw(self, row.icon, a + Vector2(54, 32), 27, Look.GOLD if row.ok else Look.TEXT_DIM)
		Look.text(self, a + Vector2(76, 39), info.name, 20, ink, HORIZONTAL_ALIGNMENT_LEFT, 98, "sans")
		if row.kit == "haste":
			Look.text(self, a + Vector2(184, 39), info.desc, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 211, "sans")
		else:
			Look.text(self, a + Vector2(15, 68), info.desc, 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 26, "sans")
			Look.text(self, a + Vector2(15, 93), "%d 金币" % row.price, 16, Look.GOLD if row.ok else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 100, "sans")

	func _window() -> void:
		var w := hud.world
		var win := hud.window
		if win.kind == "act_route":
			RoutePanel.draw(self, hud)
			return
		if win.kind == "act_plan":
			_travel_plan(win)
			return
		var p: Person = w.people[win.person]
		var day := hud.clock.day
		var r := hud._window_frame()
		Look.panel(self, r, Color("171c1e"))
		Look.text_center(self, Rect2(r.end.x - 52, r.position.y + 14, 38, 38), "✕", 24, Look.TEXT if hot(Rect2(r.end.x - 52, r.position.y + 14, 38, 38)) else Look.TEXT_DIM, "sans")
		var kind: String = win.kind
		var title := ""
		var icon := "rings"
		match kind:
			"match":
				title = "给%s说亲" % p.name
				if win.get("concubine", false):
					title = "纳妾"
				elif p.married():
					title = "给%s再娶一个" % p.name
			"teacher":
				title = "%s的教育" % p.name
				icon = "book"
			"actions":
				title = "对%s做事" % p.name
				icon = "decree"
			"realm":
				title = ("我的国家: " + w.realm_name(p.realm)) if p.realm != "" else "我的领地: " + w.title_of(p)
				icon = "tower"
			"army":
				title = "军队"
				icon = "swords"
			"reg":
				var rg: Array = w.troops.of(p)
				title = Troops.TYPES[rg[int(win.reg)].type].name if int(win.reg) < rg.size() else "常备兵"
				icon = Troops.TYPES[rg[int(win.reg)].type].icon if int(win.reg) < rg.size() else "helmet"
			"recruit":
				title = "招一队兵"
				icon = "helmet"
			"acts":
				title = "活动"
				icon = "chalice"
			"act_place":
				title = "去哪里" if hud.act_draft.kind in ["sights", "pilgrim"] else "在哪里"
				icon = "tower"
			"act_guests":
				title = "请谁 (%d/%d)" % [hud.act_draft.guests.size(), Activities.STYLES[hud.act_draft.kind][hud.act_draft.style][4]]
				icon = "council"
			"act_target":
				title = "带着什么心思"
				icon = "bust"
			"war":
				var war := w.warfare.war_by_id(int(win.get("war", -1)))
				title = hud._war_title(war) if not war.is_empty() else "仗打完了"
				icon = "swords"
			"declare":
				title = "对%s宣战 (你 %d 人, 他 %d 人)" % [p.name, w.warfare.headcount(hud.me()), w.warfare.headcount(p)]
				icon = "swords"
			"schemes":
				title = "阴谋"
				icon = "intrigue"
			"scheme":
				var sc: Dictionary = w.intrigue.schemes.get(int(win.get("scheme", -1)), {})
				title = Schemes.title(sc.kind, w.people[sc.target].name) if not sc.is_empty() else "阴谋结束了"
				icon = Schemes.ICONS[sc.kind] if not sc.is_empty() else "p_dagger"
			"agents":
				var sc2: Dictionary = w.intrigue.schemes.get(int(win.get("scheme", -1)), {})
				title = ("拉谁当内应 (%d/%d)" % [sc2.agents.size(), Schemes.MAX_AGENTS]) if not sc2.is_empty() else "拉谁当内应"
				icon = "council"
			"commander":
				title = "谁来带兵"
				icon = "helmet"
			"council":
				title = "议会"
				icon = "council"
			"council_pick":
				title = "谁来当%s" % w.council.seat_name(p, win.seat)
				icon = Councils.SEAT_INFO[win.seat].icon
			"council_task":
				title = "%s干什么" % w.council.seat_name(p, win.seat)
				icon = Councils.SEAT_INFO[win.seat].icon
			"council_target":
				title = "挑目标"
				icon = "quill"
			"factions":
				title = "派系"
				icon = "torch"
			"faith":
				title = "信仰: " + Rites.rite_name(p.own_rite())
				icon = Rites.icon(p.own_rite())
			"land":
				title = w.by_id[win.county].name
				icon = "anvil"
			"markets":
				title = "市场"
				icon = "coins"
			"market":
				title = "%s的市场" % w.duchies[win.duchy].name
				icon = "coins"
			"culture":
				title = "%s的文化" % Cultures.culture_name(win.culture)
				icon = "book"
			"tradition":
				title = "加一条传统"
				icon = "book"
			"dynasty":
				title = w.dynasties.dyn_name(w.dynasties.dyn_of(win.house))
				icon = "tree"
			"look":
				title = "挑一样家族相"
				icon = "p_physique_good"
			"market_link":
				title = "%s的市场跟哪里连起来" % w.duchies[win.duchy].name
				icon = "coins"
			"land_new":
				title = "%s盖什么区" % w.by_id[win.county].places[win.place].name
				icon = "anvil"
			"land_district":
				title = "%s: %s" % [w.by_id[win.county].places[win.place].name, Land.called(w.by_id[win.county].places[win.place].districts[win.d].id, w.by_id[win.county])]
				icon = Land.DISTRICTS[w.by_id[win.county].places[win.place].districts[win.d].id].icon
			"life":
				title = "生活方式"
				icon = "candle"
			"tenet":
				title = "挑一条信条"
				icon = "book"
			"court":
				title = "宫廷"
				icon = "throne"
			"court_pick":
				title = "谁来当%s" % Household.title(p, win.pos)
				icon = Household.POSITIONS[win.pos].icon
			"courtiers":
				title = "住在你宫廷的人"
				icon = "house"
			"rite":
				title = "立新教派"
				icon = "quill"
			"faction":
				var fa := w.factions.by_id(int(win.get("faction", -1)))
				title = "派系: " + w.factions.label(fa) if not fa.is_empty() else "派系散了"
				icon = "torch"
			"campaign":
				title=win.head
				icon="book"
			"wards":
				title = "监护与摄政"
				icon = "book"
			"grand":
				title = "巡游与比武"
				icon = "banner"
			"bonds":
				title = p.name + "的往事"
				icon = "quill"
			"frontier":
				title = "英格兰之争"
				icon = "banner"
			"decisions":
				title = "决议"
				icon = "decree"
			"grant":
				if win.has("county"):
					title = "把%s封给谁" % w.by_id[win.county].name
				else:
					title = "封谁当%s副王" % w.duchies[win.duchy].name
				icon = "crown"
		draw_line(r.position + Vector2(22, 84), r.position + Vector2(r.size.x - 22, 84), Color("645b49"), 1.0)
		draw_rect(Rect2(r.position + Vector2(24, 82), Vector2(40, 4)), Look.GOLD_DIM)
		Icons.draw(self, icon, r.position + Vector2(44, 46), 40, Look.GOLD)
		var title_width: float = MATCH_GRAND.position.x - r.position.x - 95 if kind == "match" else r.size.x - 140
		if kind in ["teacher","wards","council","court"]:
			title_width = (WARD_LINK.position.x if kind=="court" else MATCH_MATRI.position.x)-r.position.x-92
		Look.text(self, r.position + Vector2(80, 56), title, 30, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, title_width)
		if kind == "life":
			_life_window(p)
			return
		if kind == "council":
			var left_out := w.council.powerful_vassals(p).filter(func(v: Person) -> bool: return w.council.seat_of(p, v) == "")
			if not left_out.is_empty():
				Look.text(self, Vector2(r.position.x + 24, r.end.y - 34), "没进议会的有实力封臣 (好感 %d): %s" % [Councils.POWERFUL_OPINION, hud._names(left_out)], 17, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		# 上面一排: 说亲是排法, 教育是学什么
		if kind == "match" and not win.get("concubine",false):
			_wide_button(MATCH_GRAND, ("✓ " if win.get("promise",false) else "") + "盛大婚礼",win.get("promise",false))
		if kind == "match" and p.female:
			_wide_button(MATCH_LINEAGE, ("✓ " if win.get("matri",false) else "") + "随母婚",win.get("matri",false))
		if kind == "land":
			_wide_button(MATCH_MATRI, "市场", false)
		if kind == "decisions":
			_wide_button(MATCH_MATRI, "英格兰之争    " + w.frontier.heading(), false)
		if kind=="campaign":
			if win.book!="":
				_wide_button(MATCH_MATRI,"返回纪事",false)
			_bond_header(win,win.labels)
		if kind == "wards":
			_wide_button(MATCH_MATRI,win.back.title,false)
			_bond_header(win,WardPanel.TABS)
		if kind == "teacher":
			_wide_button(MATCH_MATRI,"成长与教导",false)
		if kind == "council":
			_wide_button(MATCH_MATRI,"摄政",false)
		if kind == "grand":
			_wide_button(MATCH_MATRI,win.extra_label,false)
			_bond_header(win, GrandPanel.TABS)
		if kind == "bonds":
			_bond_header(win)
		if kind == "frontier":
			_frontier_header(win)
		if kind == "court":
			_hall_header(win)
			Look.text(self,Vector2(728,114),"月支 %.2f 金币" % (w.household.pay(p)+w.hall.bill(p)),16,Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,135,"sans")
			_wide_button(WARD_LINK,"监护与摄政",false)
			_wide_button(MATCH_MATRI, "住在这里的人 (%d)" % w.household.at_court(p).size(), false)
		if kind == "match":
			for i in MATCH_TABS.size():
				var tr := hud._win_tab_rect(i, MATCH_TABS.size())
				var on: bool = win.tab == i
				draw_rect(tr, Color(0.2, 0.17, 0.11) if on else Color(0.11, 0.115, 0.13))
				draw_rect(tr, Look.GOLD if on or hot(tr) else Look.GOLD_DIM, false, 2.0)
				Look.text_center(self, tr, MATCH_TABS[i], 19, Look.TEXT if on else Look.TEXT_DIM, "sans")
		elif kind == "teacher":
			var tracks: Array = Traits.data().education.tracks
			for i in tracks.size():
				var tr := hud._win_tab_rect(i, tracks.size())
				var on: bool = p.focus == tracks[i].skill
				draw_rect(tr, Color(0.14, 0.2, 0.28) if on else Color(0.11, 0.115, 0.13))
				draw_rect(tr, Look.GOLD if on or hot(tr) else Look.GOLD_DIM, false, 2.0)
				Icons.skill_icon(self, tracks[i].skill, tr.position + Vector2(24, 22), 32)
				var fits := Traits.focus_fits(p.childhood(), tracks[i].skill)
				Look.text(self, tr.position + Vector2(46, 29), tracks[i].name + (" (合适)" if fits else ""), 16, Look.TEXT if on else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 50, "sans")
		# 表头
		var hy := hud._row_top() - 10
		var x0 := r.position.x + 20
		match kind:
			"match":
				Look.text(self, Vector2(x0 + 76, hy), "名字", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 382, hy), "本事: 外交 军事 管理 密谋 学识 武力", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 680, hy), "肯不肯", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"teacher":
				Look.text(self, Vector2(x0 + 76, hy), "名字", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 450, hy), Traits.skill_info(p.focus).name, 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 570, hy), "带着几个学生", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"grant":
				Look.text(self, Vector2(x0 + 76, hy), "名字", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 382, hy), "本事: 外交 军事 管理 密谋 学识 武力", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"commander":
				Look.text(self, Vector2(x0 + 76, hy), "名字", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 450, hy), "军事", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 570, hy), "武力", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"war":
				_war_header(win)
			"land":
				_land_header(win)
			"market":
				_market_header(win)
			"culture":
				_culture_header(win)
			"dynasty":
				_dynasty_header(win)
			"army":
				_army_header(win, p)
			"scheme":
				_scheme_header(win)
			"faction":
				_faction_header(win)
			"agents":
				Look.text(self, Vector2(x0 + 76, hy), "名字", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 450, hy), "加成功率", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				Look.text(self, Vector2(x0 + 600, hy), "肯不肯", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		if win.rows.is_empty():
			var none := {"match": "没有合适的人", "teacher": "没有能当老师的大人", "actions": "现在没有能对他做的事",
					"realm": "你没有领地", "grant": "没有合适的人", "declare": "没有宣战的理由", "commander": "没有能带兵的人", "war": "这场仗已经打完了",
					"scheme": "这个阴谋已经结束了", "factions": "现在没有派系", "faction": "这个派系已经散了", "agents": "没有能拉的人", "schemes": "",
					"council_pick": "没有能当的人", "courtiers": "没有人住在这里", "dynasty": "" if int(win.tab) == 1 else "跟谁家都没有恩怨", "council_target": "没有能挑的目标",
					"court": "没有宝物", "decisions": "现在没有能做的决议", "army": "没有能打的人", "act_guests": "没有能请的人"}
			Look.text_center(self, Rect2(r.position.x, hud._row_top() + 60, r.size.x, 40), none.get(kind, ""), 20, Look.TEXT_DIM, "sans")
		var start: int = win.page * hud._win_rows()
		var action_like: bool = kind in ["actions", "army", "war", "declare", "schemes", "scheme", "campaign", "wards", "grand", "bonds", "frontier", "decisions", "council_task", "council_target", "factions", "faction", "faith", "tenet", "rite", "court", "court_pick", "courtiers", "land", "land_new", "land_district", "markets", "market", "market_link", "culture", "tradition", "dynasty", "look", "reg", "recruit", "acts", "act_plan", "act_place", "act_guests", "act_target"]
		for i in range(start, mini(start + hud._win_rows(), win.rows.size())):
			var row: Dictionary = win.rows[i]
			var rr := hud._win_row_rect(i - start)
			var army: Dictionary = w.warfare.armies.get(int(win.army_id), {}) if win.has("army_id") else (w.warfare.army_of(hud.player_id) if kind == "commander" else {})
			var chosen: bool = (kind == "teacher" and p.guardian == row.person.id) or (kind == "commander" and not army.is_empty() and army.commander == row.person.id)
			var armed: bool = action_like and win.armed == i
			var off: bool = action_like and not row.ok
			Look.entry(self, rr, i, hot(rr), chosen, armed, off)
			if kind == "culture" and int(win.tab) == 1:
				_tech_row(rr, row)
				continue
			match kind:
				"council":
					_council_row(rr, row, p, i)
				"actions", "army", "war", "declare", "schemes", "scheme", "campaign", "wards", "grand", "bonds", "frontier", "decisions", "council_task", "council_target", "factions", "faction", "faith", "tenet", "rite", "court", "court_pick", "courtiers", "land", "land_new", "land_district", "markets", "market", "market_link", "culture", "tradition", "dynasty", "look", "reg", "recruit", "acts", "act_plan", "act_place", "act_guests", "act_target":
					if row.has("person") and kind != "actions":
						draw_rect(Rect2(rr.position + Vector2(8, 4), Vector2(56, 65)), Color(0.12, 0.12, 0.13), false, 1.0)
					else:
						draw_circle(rr.position + Vector2(38, 36), 25, Color("161b1c"))
						if row.has("relic"):
							HallArt.object(self, row.relic, rr.position + Vector2(38, 36))
						else:
							Icons.draw(self, row.icon, rr.position + Vector2(38, 36), 34, Look.TEXT_DIM if off else Look.GOLD)
					Look.text(self, rr.position + Vector2(76, 30), row.name + ("  (再点一次确定)" if armed else ""), 20, Look.RED if armed else (Look.TEXT_DIM if off else Look.TEXT), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 90, "sans")
					if off and kind in ["land_new", "land_district", "land", "recruit", "act_guests", "act_place", "frontier", "bonds", "grand", "wards", "campaign"] and row.desc != "":  # 盖不了也要看得到有什么用
						var reason_x := 385 if kind in ["frontier", "bonds", "grand", "wards", "campaign"] else 330
						Look.text(self, rr.position + Vector2(reason_x, 30), row.why, 16, Look.RED, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - reason_x - 20, "sans")
						Look.text(self, rr.position + Vector2(76, 58), row.desc, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 90, "sans")
					else:
						Look.text(self, rr.position + Vector2(76, 58), row.desc if row.ok or row.get("hint", false) else "做不了: " + row.why, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 90, "sans")
				"realm":
					_realm_row(rr, row)
				_:
					var c: Person = row.person
					draw_rect(Rect2(rr.position + Vector2(8, 4), Vector2(56, 65)), Color(0.12, 0.12, 0.13), false, 1.0)
					Look.text(self, rr.position + Vector2(76, 30), "%s  %d 岁" % [c.name, c.age(day)], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
					if kind == "match" or kind == "grant":
						var kin := w.ruler_kin(c)
						var who: String = kin if kin != "" else ("本地贵族" if row.new else w.house_name(c.house))
						if kind == "grant" and not row.new:
							var rel := w.relation(hud.me(), c)
							who = (rel + ", " if rel != "" else "") + w.house_name(c.house)
						Look.text(self, rr.position + Vector2(76, 58), "%s, %s" % [c.culture_name(), who], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 296, "sans")
						for k in Traits.SKILLS.size():
							Look.text_center(self, Rect2(rr.position.x + 380 + k * 46, rr.position.y + 18, 44, 30), str(c.skill(Traits.SKILLS[k], day)), 19, Look.TEXT, "sans")
					if kind == "match":
						var tags := []
						if not (p.adult(day) and c.adult(day)):
							tags.append("先订婚")
						if not tags.is_empty():
							Look.text(self, rr.position + Vector2(384, 64), ", ".join(tags), 14, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						var ok: bool = row.acc.total > 0
						Look.text(self, rr.position + Vector2(676, 44), ("肯 %+d" if ok else "不肯 %+d") % row.acc.total, 21, Look.GREEN if ok else Look.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
					elif kind == "agents":
						Look.text(self, rr.position + Vector2(76, 58), row.close if row.close != "" else (w.title_of(c) if w.title_of(c) != "" else c.culture_name()), 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 340, "sans")
						Look.text(self, rr.position + Vector2(450, 46), "+%d" % int(row.value), 24, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						Look.text(self, rr.position + Vector2(600, 46), row.how, 19, Look.GREEN if row.can else Look.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
					elif kind == "council_pick":
						if row.get("remove", false):
							Look.text(self, rr.position + Vector2(76, 58), "撤掉他 (他对你好感 %d)" % Councils.FIRED_OPINION, 15, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 600, "sans")
						else:
							Look.text(self, rr.position + Vector2(76, 58), row.how, 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 360, "sans")
							Icons.skill_icon(self, Councils.SEAT_INFO[win.seat].skill, rr.position + Vector2(470, 37), 40)
							Look.text(self, rr.position + Vector2(500, 46), str(row.skill), 26, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
							if row.powerful:
								Look.text(self, rr.position + Vector2(560, 46), "有实力的封臣", 16, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 120, "sans")
							elif row.new:
								Look.text(self, rr.position + Vector2(560, 46), "请来", 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 120, "sans")
					elif kind == "commander":
						var rel := w.relation(p, c)
						var what := rel if rel != "" else (w.title_of(c) if w.title_of(c) != "" else w.house_name(c.house))
						Look.text(self, rr.position + Vector2(76, 58), what, 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 340, "sans")
						Icons.skill_icon(self, "martial", rr.position + Vector2(450, 37), 40)
						Look.text(self, rr.position + Vector2(480, 46), str(row.martial), 26, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						Icons.skill_icon(self, "prowess", rr.position + Vector2(570, 37), 40)
						Look.text(self, rr.position + Vector2(600, 46), str(row.prowess), 26, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						if chosen:
							Look.text(self, rr.position + Vector2(670, 46), "现在带兵", 16, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
					elif kind == "teacher":
						var rel := w.relation(p, c)
						Look.text(self, rr.position + Vector2(76, 58), (rel + ", " if rel != "" else "") + c.culture_name(), 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 340, "sans")
						Icons.skill_icon(self, p.focus, rr.position + Vector2(450, 37), 40)
						Look.text(self, rr.position + Vector2(480, 46), str(row.skill), 26, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						Look.text(self, rr.position + Vector2(590, 46), "%d / %d" % [row.wards, World.MAX_WARDS], 19, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
						if chosen:
							Look.text(self, rr.position + Vector2(670, 46), "现在的老师", 16, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		if hud._win_pages() > 1:
			for k in 2:
				var br := Rect2(r.position.x + 20, r.end.y - 62, 200, 46) if k == 0 else Rect2(r.end.x - 220, r.end.y - 62, 200, 46)
				_wide_button(br, "上一页" if k == 0 else "下一页", false)
			Look.text_center(self, Rect2(r.position.x, r.end.y - 62, r.size.x, 46), "第 %d / %d 页 (一共 %d 个)" % [win.page + 1, hud._win_pages(), win.rows.size()], 17, Look.TEXT_DIM, "sans")

	## 领地窗口上半: 聚落的标签, 聚落、繁荣、掌控、粮食
	func _land_header(win: Dictionary) -> void:
		var w := hud.world
		var c: Dictionary = w.by_id[win.county]
		for i in mini(Land.MAX_PLACES, c.places.size() + 1):
			var tr := hud._win_tab_rect(i, Land.MAX_PLACES)
			var on: bool = win.tab == i
			Look.tab(self, tr, on, hot(tr))
			var name: String = "建新的聚落"
			if i < c.places.size():
				name = "%s (%s)" % [c.places[i].name, Land.LEVELS[Land.level(c.places[i])]]
			elif not c.founding.is_empty():
				name = c.founding.name + " (在建)"
			Look.text_center(self, tr, name, 18, Look.TEXT if on else Look.TEXT_DIM, "sans")
		var r := WINDOW
		if win.tab < c.places.size():
			var p: Dictionary = c.places[win.tab]
			_land_bar(0, "聚落", fmod(p.size, 100.0) / 100.0, Color("c8a660"), "%d (%s), 能长到 %d" % [int(p.size), Land.LEVELS[Land.level(p)], int(w.land.size_base(c, win.tab).total)])
		_land_bar(1, "繁荣", c.prosper / 100.0, Look.GREEN, "%d, 税 +%d%%" % [int(c.prosper), int(c.prosper * Land.PROSPER_TAX * 100)])
		_land_bar(2, "掌控", c.control / 100.0, Color("7fa0c8") if c.control >= 35.0 else Look.RED, "%d, 收得到 %d%% 的税和兵" % [int(c.control), int(Land.control_rate(c.control) * 100)])
		var fd := w.land.food(c)
		_land_bar(3, "粮食", fd[1] / maxf(1.0, fd[0]), Color("d4ab45") if fd[1] <= fd[0] else Look.RED, "有 %d, 要 %d" % [int(fd[0]), int(fd[1])])
		Look.text(self, Vector2(r.end.x - 220, r.position.y + 178), "%s%s" % [Land.terrain(c).name, ", 靠海" if c.coastal else ""], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")
		Look.text(self, Vector2(r.end.x - 220, r.position.y + 210), "每月 %.1f 金币" % c.out.gold, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")
		Look.text(self, Vector2(r.end.x - 220, r.position.y + 242), "%d 个兵" % c.out.levy, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")
		Look.text(self, Vector2(r.end.x - 220, r.position.y + 274), "城墙 %d 级, 守军 %d" % [w.warfare.fort(c), int(w.warfare.max_garrison(c))], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")

	## 文化窗口上面: 四个标签, 两行介绍
	func _tech_header(win: Dictionary, cu: Cultures, x: Dictionary, h: Person) -> void:
		var era := int(x.era)
		for i in 5:
			var box := hud._era_rect(i)
			var active := int(win.get("era_filter", -1)) == i - 1
			var label := "全部"
			if i > 0:
				var e: Array = Cultures.ERAS[i - 1]
				label = "%s  %d" % [String(e[0]).trim_prefix("中世纪").trim_suffix("时代"), e[1]]
			if active or hot(box):
				draw_rect(box, Color("343c37"))
			if i == era + 1:
				draw_rect(Rect2(box.position + Vector2(6, 18), Vector2(6, 6)), Look.GREEN)
			Look.text_center(self, box, label, 17, Look.GOLD if active else (Look.TEXT if i <= era + 1 else Look.TEXT_DIM), "sans")
			draw_rect(Rect2(box.position + Vector2(2, 40), Vector2(box.size.x - 4, 2)), Look.GOLD if active else Look.GOLD_DIM)
		var total := cu.era_count(win.culture)
		var status := "%s  已掌握 %d 项" % [Cultures.ERAS[era][0], total]
		if era + 1 < Cultures.ERAS.size():
			status = "%s   %d / %d 项    下个时代最早 %d 年" % [Cultures.ERAS[era][0], total, Cultures.ERA_NEED, Cultures.ERAS[era + 1][1]]
		var who := "你" if h != null and h == hud.me() else (h.name if h != null else "暂无")
		Look.text(self, WINDOW.position + Vector2(24, 227), status, 18, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 478, "sans")
		Look.text(self, WINDOW.position + Vector2(510, 227), "文化首领  " + who, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 284, "sans")

	func _tech_row(rr: Rect2, row: Dictionary) -> void:
		var active: bool = row.state == "active"
		var ink := Look.GREEN if active or row.state == "known" else (Look.TEXT_DIM if row.state == "locked" else Look.GOLD)
		if active:
			draw_rect(rr.grow(-1), Color("36453e"))
			draw_rect(Rect2(rr.position, Vector2(5, rr.size.y)), Look.GREEN)
		Icons.draw(self, row.icon, rr.position + Vector2(38, 36), 34, ink)
		Look.text(self, rr.position + Vector2(74, 29), row.name, 21, ink if active else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 400, "sans")
		Look.text(self, rr.position + Vector2(74, 57), row.desc, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 475, "sans")
		var side := rr.position + Vector2(560, 0)
		if row.has("progress"):
			var bar := Rect2(side + Vector2(0, 44), Vector2(146, 9))
			draw_rect(bar, Color("111617"))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(row.progress) * 0.01, 0, 1), 9)), ink)
			Look.text(self, side + Vector2(151, 55), "%d%%" % int(row.progress), 16, ink, HORIZONTAL_ALIGNMENT_RIGHT, 52, "sans")
		Look.text(self, side + Vector2(0, 29 if row.has("progress") else 43), row.estimate, 17, ink, HORIZONTAL_ALIGNMENT_RIGHT, 203, "sans")

	func _bond_header(win: Dictionary, labels := BOND_TABS) -> void:
		for i in labels.size():
			var box := hud._win_tab_rect(i, labels.size())
			Look.tab(self, box, win.tab == i, hot(box))
			Look.text_center(self, box, labels[i], 19, Look.TEXT if win.tab == i else Look.TEXT_DIM, "sans")
		var art := Rect2(600, 218, 780, 180)
		draw_texture_rect(win.art, art, false)
		if win.has("cargo_chart"):
			preload("res://scripts/merchant_panel.gd").draw_chart(self,win.cargo_chart)
		draw_rect(art, Look.GOLD_DIM, false, 2)
		Look.text(self, Vector2(606, 433), win.summary, 20, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 768, "sans")


	func _frontier_header(win: Dictionary) -> void:
		var g := hud.world.frontier
		_wide_button(MATCH_MATRI, "返回决议", false)
		for i in FRONTIER_TABS.size():
			var box := hud._win_tab_rect(i, FRONTIER_TABS.size())
			var active: bool = win.tab == i
			Look.tab(self, box, active, hot(box))
			Look.text_center(self, box, FRONTIER_TABS[i], 19, Look.TEXT if active else Look.TEXT_DIM, "sans")
		if win.tab != 0:
			Look.text(self, Vector2(606, 242), win.role, 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 764, "sans")
			return
		var art := Rect2(600, 218, 780, 180)
		draw_texture_rect(win.art, art, false)
		draw_rect(art, Look.GOLD_DIM, false, 2)
		var status: String = Frontier.PHASES[g.phase] if g._active() else g.heading()
		Look.text(self, Vector2(606, 431), status, 24, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 250)
		Look.text(self, Vector2(864, 430), win.role, 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 508, "sans")
		if not g._active():
			return
		var targets: Array = Frontier.NEXT[g.phase]
		for i in targets.size():
			var dest: String = targets[i]
			var x := 606 + 396 * i
			var size := 370 if targets.size() == 2 else 766
			var amount := int(g.points[dest])
			var hue := Color("b5806b") if dest == "war" else Color("99aa92")
			Look.text(self, Vector2(x, 464), Frontier.PHASES[dest], 18, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")
			Look.text(self, Vector2(x, 464), "%d / %d" % [amount, Frontier.LIMIT], 17, hue, HORIZONTAL_ALIGNMENT_RIGHT, size, "sans")
			draw_rect(Rect2(x, 475, size, 8), Color("383a36"))
			draw_rect(Rect2(x, 475, size * amount / float(Frontier.LIMIT), 8), hue)
		var line: String = Frontier.EFFECTS[g.phase]
		if g.pending != "":
			line = "%s将进入%s" % [GameDate.text(g.due), Frontier.PHASES[g.pending]]
		Look.text(self, Vector2(606, 516), line, 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 768, "sans")


	func _hall_header(win: Dictionary) -> void:
		for i in COURT_TABS.size():
			var box := hud._win_tab_rect(i, COURT_TABS.size())
			var active: bool = win.tab == i
			Look.tab(self, box, active, hot(box))
			Look.text_center(self, box, COURT_TABS[i], 19, Look.TEXT if active else Look.TEXT_DIM, "sans")
		if win.tab == 3:
			return
		if win.tab != 0:
			Look.text(self, Vector2(606, 250), win.summary, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 766, "sans")
			Look.text(self, Vector2(606, 286), win.detail, 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 766, "sans")
			return
		draw_texture_rect(win.art, HALL_AREA, false)
		for i in 5:
			var step := (hud._ember_tick + i * 3) % 13
			var x := 176 + i * 9 + roundi(2.0 * sin(step * 0.8 + i))
			draw_rect(Rect2(HALL_AREA.position + Vector2(x * 2, 226 - step * 3), Vector2(2, 2)), Color("d5a26c") if step < 6 else Color("976c46"))
		draw_rect(HALL_AREA, Look.GOLD_DIM, false, 2)
		for i in win.guests.size():
			var face_box: Rect2 = HALL_FACES[i]
			var label := Rect2(face_box.get_center().x - 107, 496, 214, 34)
			draw_rect(label, Color("211e1b"))
			draw_rect(label, Look.GOLD if hot(face_box) else Look.GOLD_DIM, false, 1)
			Look.text_center(self, label, win.guests[i].name, 17, Look.TEXT, "sans")
		Look.text(self, Vector2(605, 577), win.case_name, 26, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 765)
		Look.text(self, Vector2(605, 616), win.summary, 19, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 765, "sans")
		Look.text(self, Vector2(605, 658), win.request, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 765, "sans")


	func _culture_header(win: Dictionary) -> void:
		if win.tab == 5:
			_bond_header(win,CULTURE_TABS)
			return
		var cu := hud.world.cultures
		var x: Dictionary = cu.all[win.culture]
		for i in CULTURE_TABS.size():
			var tr := hud._win_tab_rect(i, CULTURE_TABS.size())
			var on: bool = win.tab == i
			Look.tab(self, tr, on, hot(tr))
			Look.text_center(self, tr, CULTURE_TABS[i], 18, Look.TEXT if on else Look.TEXT_DIM, "sans")
		var r := WINDOW
		var h := cu.head_of(win.culture)
		if int(win.tab) == 1:
			_tech_header(win, cu, x, h)
			return
		Look.text(self, r.position + Vector2(24, 176), "%s, %s的后代, 说%s; %d 块地, 平均繁荣 %d" % [Cultures.ERAS[int(x.era)][0], Cultures.HERITAGES[x.heritage], Cultures.LANGUAGES[x.language], cu.land_count(win.culture), int(cu.prosperity(win.culture))],
				17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		Look.text(self, r.position + Vector2(24, 206), "文化首领: %s" % (("%s %s" % [hud.world.title_of(h), h.name] if h != hud.me() else "你") if h != null else "没有"),
				17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")

	## 王朝窗口上面: 四个标签, 声势和名望; 传承那一页下面画七条
	func _dynasty_header(win: Dictionary) -> void:
		var dy := hud.world.dynasties
		var d := dy.dyn_of(win.house)
		for i in DYNASTY_TABS.size():
			var tr := hud._win_tab_rect(i, DYNASTY_TABS.size())
			var on: bool = win.tab == i
			Look.tab(self, tr, on, hot(tr))
			Look.text_center(self, tr, DYNASTY_TABS[i], 18, Look.TEXT if on else Look.TEXT_DIM, "sans")
		if int(win.tab) == PartitionPanel.TAB:
			PartitionPanel.header(self,hud,win)
			return
		if int(win.tab) in [5,6]:
			Look.text(self,WINDOW.position+Vector2(24,174),win.get("heading","家门议事"),20,Look.GOLD,HORIZONTAL_ALIGNMENT_LEFT,772,"sans")
			Look.text(self,WINDOW.position+Vector2(24,207),win.get("summary",""),17,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,772,"sans")
			return
		var r := WINDOW
		var lv := dy.level(d)
		var line := "声势「%s」" % Dynasties.LEVEL_NAMES[lv]
		if lv + 1 < Dynasties.LEVELS.size():
			line += ", 挣过 %d 名望, 到 %d 升一级" % [int(dy.fame(d)), Dynasties.LEVELS[lv + 1]]
		Look.text(self, r.position + Vector2(24, 176), line, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		var second := "王朝长: %s; 手里有 %d 名望, 每月 %+.1f" % [hud._who(dy.dynasty_head(d)), int(dy.renown(d)), float(dy._gain.get(d, 0.0))]
		match int(win.tab):
			1:
				second = "手里有 %d 名望, 每月 %+.1f; 下一样要 %d" % [int(dy.renown(d)), float(dy._gain.get(d, 0.0)), int(dy.next_cost(d))]
			2:
				second = "一共 %d 个人" % dy.members(d).size()
			3:
				second = hud.world.house_name(win.house)
		Look.text(self, r.position + Vector2(24, 206), second, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		if int(win.tab) == 1:
			_legacies(d)

	func _legacies(d: String) -> void:
		var dy := hud.world.dynasties
		var i := 0
		for t in Dynasties.TRACKS:
			var x: Dictionary = Dynasties.TRACKS[t]
			var y := WINDOW.position.y + LEGACY_TOP + i * LEGACY_H
			var n := dy.learned(d, t)
			Icons.draw(self, x.icon, Vector2(WINDOW.position.x + 60, y + 28), 40, Look.GOLD if n > 0 else Look.TEXT_DIM)
			Look.text_center(self, Rect2(WINDOW.position.x + 16, y + 52, 88, 24), x.name, 18, Look.GOLD if n > 0 else Look.TEXT, "sans")
			for k in Dynasties.STEPS:
				var b := hud.legacy_rect(i, k)
				var have: bool = k < n
				var next: bool = k == n
				var can: bool = next and hud.me() != null and dy.dyn_of(hud.me().house) == d and dy.learn_problem(hud.me(), t) == ""
				var armed: bool = hud.window.get("arm", "") == t and next
				draw_rect(b, Color("6a5420") if have else (Color(0.3, 0.1, 0.08) if armed else (Color(0.13, 0.12, 0.1) if hot(b) else Color(0.09, 0.095, 0.11))))
				draw_rect(b, Look.GOLD if have or hot(b) else (Look.GREEN if can else Color(Look.GOLD_DIM, 0.5)), false, 2.0 if have or can else 1.5)
				if k > 0:
					draw_line(Vector2(b.position.x - 10, b.get_center().y), Vector2(b.position.x, b.get_center().y), Look.GOLD if have else Color(Look.GOLD_DIM, 0.4), 2.0)
				var col := Look.TEXT if have or can else Look.TEXT_DIM
				var name: String = x.perks[k][0]
				if t == "blood" and k == 3 and have:
					name = Traits.get_trait(dy.all[d].look).name
				if name.length() > 6:
					Look.text_center(self, Rect2(b.position + Vector2(0, 8), Vector2(b.size.x, 30)), name.left(4), 17, col, "sans")
					Look.text_center(self, Rect2(b.position + Vector2(0, 34), Vector2(b.size.x, 30)), name.substr(4), 17, col, "sans")
				else:
					Look.text_center(self, b, name, 18, col, "sans")
			i += 1

	## 市场窗口上半: 十二种货, 出多少、用多少、贵不贵
	func _market_header(win: Dictionary) -> void:
		var tr := hud.world.trade
		var d: String = win.duchy
		var mk: Dictionary = tr.markets[d]
		var r := WINDOW
		Look.text(self, r.position + Vector2(24, 116), "在%s, %s; 平均繁荣 %d, 卖价 +%d%%" % [tr.hub(d).name, "你的" if hud.me() != null and tr.hub(d).lord == hud.me().id else tr.owner_of(d).name + "的", int(mk.prosper), int(mk.prosper * Trade.MARKET_PROSPER * 100)],
				17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		var note := ""
		if not mk.coin:
			note = "这里还不铸钱, 卖货的钱只有七成"
		if mk.fill < 0.99:
			note += ("; " if note != "" else "") + "粮食不够, 缺粮的地只买得到 %d%%" % int(mk.fill * 100)
		Look.text(self, r.position + Vector2(24, 142), note, 15, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, "sans")
		var i := 0
		for g in Trade.GOODS:
			var x: Dictionary = mk.goods[g]
			var cell := hud.market_cell(i)
			draw_rect(cell, Color(0.13, 0.12, 0.1) if hot(cell) else Color(0.09, 0.095, 0.11))
			draw_rect(cell, Look.GOLD if hot(cell) else Color(Look.GOLD_DIM, 0.4), false, 1.5)
			Icons.draw(self, Trade.GOODS[g].icon, cell.position + Vector2(24, 20), 30, Look.GOLD)
			Look.text(self, cell.position + Vector2(48, 27), Trade.GOODS[g].name, 18, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 70, "sans")
			Look.text(self, cell.position + Vector2(122, 27), "卖 %d, 用 %d" % [roundi(x.make), roundi(x.use)], 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 160, "sans")
			var word := Trade.rate_name(x.price)
			Look.text(self, cell.position + Vector2(310, 27), word, 17, Look.RED if word == "贵" else (Look.GREEN if word == "便宜" else Look.TEXT), HORIZONTAL_ALIGNMENT_LEFT, 60, "sans")
			i += 1

	func _land_bar(k: int, name: String, frac: float, col: Color, label: String) -> void:
		var b := hud.land_bar_rect(k)
		Look.text(self, b.position + Vector2(0, 19), name, 17, Look.GOLD if hot(b) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var bar := Rect2(b.position + Vector2(48, 5), Vector2(200, 16))
		draw_rect(bar, Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(frac, 0.0, 1.0), bar.size.y)), col)
		draw_rect(bar, Look.GOLD_DIM, false, 1.5)
		Look.text(self, bar.position + Vector2(212, 14), label, 16, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 280, "sans")

	## 生活方式: 五个方向、三个重点、经验、技能树
	func _life_window(m: Person) -> void:
		var r := WINDOW
		var lf := hud.world.lifestyle
		var path: String = Lifestyle.PATHS[hud.window.tab]
		for i in Lifestyle.PATHS.size():
			var tr := hud._win_tab_rect(i, Lifestyle.PATHS.size())
			var on: bool = hud.window.tab == i
			Look.tab(self, tr, on, hot(tr))
			Icons.skill_icon(self, Lifestyle.PATHS[i], tr.position + Vector2(28, 22), 32)
			Look.text(self, tr.position + Vector2(54, 30), Lifestyle.path_name(Lifestyle.PATHS[i]), 19, Look.TEXT if on else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var ways := Lifestyle.ways_of(path)
		for i in ways.size():
			var wr := hud.life_way_rect(i)
			var d: Dictionary = Lifestyle.WAYS[ways[i]]
			var on: bool = m.way == ways[i]
			var armed: bool = hud.window.get("arm", "") == "way:" + ways[i]
			draw_rect(wr, Color(0.3, 0.1, 0.08) if armed else (Color(0.14, 0.2, 0.28) if on else Color(0.09, 0.095, 0.11)))
			draw_rect(wr, Look.GOLD if on or hot(wr) else Color(Look.GOLD_DIM, 0.6), false, 2.0 if on else 1.5)
			Icons.draw(self, d.icon, wr.position + Vector2(28, 32), 36, Look.GOLD if on or lf.way_problem(m, ways[i]) == "" else Look.TEXT_DIM)
			Look.text(self, wr.position + Vector2(56, 27), d.name, 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			Look.text(self, wr.position + Vector2(56, 51), d.desc, 14, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 62, "sans")
		var xp := float(m.xp.get(path, 0.0))
		var pts := Lifestyle.points(m, path)
		var label := "经验 %d/%d" % [int(xp), int(Lifestyle.NEED)]
		if Lifestyle.path_of(m) == path:
			label += ", 每月 %+.0f" % lf.xp_gain(m).total
		if pts > 0:
			label += ", 能学 %d 项" % pts
		_bar(Rect2(r.position.x + 24, r.position.y + LIFE_BAR_Y, 290, 20), xp / Lifestyle.NEED, Color("7fa0c8"), label)
		draw_line(Vector2(r.position.x + 24, r.position.y + LIFE_TREE_Y - 14), Vector2(r.end.x - 24, r.position.y + LIFE_TREE_Y - 14), Color(Look.GOLD_DIM, 0.5), 1.0)
		var trees := Lifestyle.trees_of(path)
		var span := r.size.x / trees.size()
		for i in trees.size():
			var t: Dictionary = Lifestyle.TREES[trees[i]]
			Look.text_center(self, Rect2(r.position.x + span * i, r.position.y + LIFE_TREE_Y - 8, span, 34), t.name, 22, Look.GOLD)
			for k in Lifestyle.NEEDS.size():
				for n in Lifestyle.NEEDS[k]:
					var done: bool = m.perks.has(Lifestyle.perk_id(trees[i], n))
					# 从上面那项的名字下面连到这一项
					draw_line(hud.life_perk_rect(i, trees.size(), n).get_center() + Vector2(0, LIFE_R + 28), hud.life_perk_rect(i, trees.size(), k).get_center() - Vector2(0, LIFE_R + 3), Look.GOLD if done else Color(Look.GOLD_DIM, 0.4), 2.0, true)
			for k in Lifestyle.NEEDS.size():
				_perk(trees[i], k, hud.life_perk_rect(i, trees.size(), k), m)
		var rr := hud.life_reset_rect()
		draw_rect(rr, Color(0.3, 0.1, 0.08) if hud.window.get("arm", "") == "reset" else Color(0.11, 0.115, 0.13))
		draw_rect(rr, Look.GOLD if hot(rr) else Look.GOLD_DIM, false, 1.5)
		Look.text_center(self, rr, "再点一次" if hud.window.get("arm", "") == "reset" else "洗掉重学", 17, Look.TEXT if lf.reset_problem(m) == "" else Look.TEXT_DIM, "sans")

	## 一项技能: 学会了是金的, 能学的亮边, 别的暗
	func _perk(tree: String, k: int, pr: Rect2, m: Person) -> void:
		var id := Lifestyle.perk_id(tree, k)
		var have: bool = m.perks.has(id)
		var can: bool = not have and hud.world.lifestyle.perk_problem(m, id) == ""
		var armed: bool = hud.window.get("arm", "") == id
		var c := pr.get_center()
		var last := k == Lifestyle.NEEDS.size() - 1
		var fill := Color("6a5420") if have else (Color(0.3, 0.1, 0.08) if armed else Color(0.1, 0.105, 0.12))
		var edge := Look.GOLD if have or hot(pr) else (Look.GREEN if can else Color(Look.GOLD_DIM, 0.6))
		if last:
			draw_rect(pr.grow(2), fill)
			draw_rect(pr.grow(2), edge, false, 2.5)
		else:
			draw_circle(c, LIFE_R, fill)
			draw_arc(c, LIFE_R - 1.0, 0, TAU, 40, edge, 2.5 if have or can else 1.5, true)
		Icons.draw(self, Traits.get_trait("life_" + tree).icon, c, 34 if last else 26, Look.TEXT if have else (Look.GOLD if can else Color(Look.TEXT_DIM, 0.55)))
		Look.text_center(self, Rect2(c.x - LIFE_COL / 2.0, pr.end.y + 3, LIFE_COL, 22), Lifestyle.perk(id)[0], 15, Look.TEXT if have or can else Look.TEXT_DIM, "sans")

	## 议会窗口的一行: 左边 位子、人、本事; 右边 在干的活、进度
	func _council_row(rr: Rect2, row: Dictionary, m: Person, i: int) -> void:
		var w := hud.world
		var day := hud.clock.day
		var left := hud.council_half(i, false)
		var right := hud.council_half(i, true)
		if hot(left) or hot(right):
			draw_rect(left if hot(left) else right, Color(Look.GOLD, 0.08))
		draw_line(Vector2(right.position.x, rr.position.y + 8), Vector2(right.position.x, rr.end.y - 8), Color(Look.GOLD_DIM, 0.4), 1.0)
		draw_rect(Rect2(rr.position + Vector2(8, 4), Vector2(56, 65)), Color(0.12, 0.12, 0.13), false, 1.0)
		var q: Person = row.get("person")
		if row.seat == "confidant":
			Look.text(self, rr.position + Vector2(76, 26), "心腹 (配偶)", 17, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
			Look.text(self, rr.position + Vector2(76, 56), q.name if q != null else "还没有配偶", 20, Look.TEXT if q != null else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
			Look.text(self, right.position + Vector2(16, 44 if m.realm != "" else 30), "本事的五分之一加给你", 18, Look.TEXT if q != null and m.realm != "" else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, right.size.x - 30, "sans")
			Look.text(self, right.position + Vector2(16, 56), "" if m.realm != "" else "只有国王的配偶帮得上", 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, right.size.x - 30, "sans")
			return
		var info: Dictionary = Councils.SEAT_INFO[row.seat]
		Icons.draw(self, info.icon, rr.position + Vector2(36, 38), 34, Look.TEXT_DIM)
		Look.text(self, rr.position + Vector2(76, 26), w.council.seat_name(m, row.seat), 17, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
		if q == null:
			Look.text(self, rr.position + Vector2(76, 56), "空着", 19, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 300, "sans")
		else:
			Look.text(self, rr.position + Vector2(76, 56), q.name, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 220, "sans")
			Icons.skill_icon(self, info.skill, rr.position + Vector2(318, 37), 34)
			Look.text(self, rr.position + Vector2(342, 46), str(q.skill(info.skill, day)), 22, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var task: Dictionary = Councils.TASK_INFO[row.task]
		Icons.draw(self, task.icon, right.position + Vector2(30, 37), 32, Look.GOLD if q != null else Look.TEXT_DIM)
		Look.text(self, right.position + Vector2(56, 30), task.name, 20, Look.TEXT if q != null else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, right.size.x - 70, "sans")
		if row.target != "":
			var bar := Rect2(right.position + Vector2(56, 44), Vector2(160, 12))
			draw_rect(bar, Color(0.12, 0.12, 0.13))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(row.progress / 100.0, 0.0, 1.0), bar.size.y)), Look.GOLD)
			draw_rect(bar, Look.GOLD_DIM, false, 1.0)
			Look.text(self, right.position + Vector2(226, 56), "%s %d%%" % [w.council.target_name(row.task, row.target), int(row.progress)], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, right.size.x - 236, "sans")
		elif q != null:
			Look.text(self, right.position + Vector2(56, 56), hud.council_effect(row.task, q.skill(info.skill, day)), 14, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, right.size.x - 70, "sans")

	## 战争窗口上半: 战争分数 (你这边看)、分数怎么来的、两边都有谁
	func _war_header(win: Dictionary) -> void:
		var w := hud.world
		var wf := w.warfare
		var war := wf.war_by_id(int(win.get("war", -1)))
		if war.is_empty():
			return
		var r := WINDOW
		var s := wf.side(war, hud.player_id)
		var sc := wf.score(war)
		var total: float = sc.total * s
		var bar := Rect2(r.position.x + 40, r.position.y + 112, r.size.x - 80, 22)
		draw_rect(bar, Color(0.12, 0.12, 0.13))
		var mid := bar.get_center().x
		var half := bar.size.x / 2.0
		if total > 0.0:
			draw_rect(Rect2(mid, bar.position.y, half * total / 100.0, bar.size.y), Look.GREEN)
		elif total < 0.0:
			draw_rect(Rect2(mid + half * total / 100.0, bar.position.y, -half * total / 100.0, bar.size.y), Look.RED)
		draw_line(Vector2(mid, bar.position.y - 4), Vector2(mid, bar.end.y + 4), Look.GOLD, 2.0)
		draw_rect(bar, Look.GOLD_DIM, false, 1.5)
		Look.text_center(self, Rect2(r.position.x, bar.end.y + 4, r.size.x, 30), "战争分数 %+d" % int(total), 17, Look.TEXT, "sans")
		var y := bar.end.y + 56
		if sc.parts.is_empty():
			Look.text(self, Vector2(r.position.x + 40, y), "还没分出高下", 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		for i in mini(5, sc.parts.size()):
			var part: Array = sc.parts[i]
			var v: float = part[1] * s
			Look.text(self, Vector2(r.position.x + 40, y + i * 24), part[0], 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 420, "sans")
			Look.text(self, Vector2(r.position.x + 470, y + i * 24), "%+d" % int(v), 16, Look.GREEN if v > 0 else Look.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		# 两边
		var cols := [[1 if s == 1 else -1, "你这边"], [-1 if s == 1 else 1, "对方"]]
		for k in 2:
			var x: float = r.position.x + 40 + k * 390
			var side: int = cols[k][0]
			Look.text(self, Vector2(x, r.position.y + 318), cols[k][1], 18, Look.GOLD)
			var people: Array = war.attackers if side == 1 else war.defenders
			if war.cb in War.REVOLTS and side == 1:
				people = [war.attacker]  # 兵都在带头的那里
				Look.text(self, Vector2(x, r.position.y + 366), "一共 %d 个封臣造反" % war.attackers.size(), 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 370, "sans")
			for j in mini(3, people.size()):
				var pid: String = people[j]
				var a := wf.army_of(pid)
				var line := "%s%s" % [hud._side_name(pid), ("，军队 %d 人" % wf.headcount(w.people[pid])) if not a.is_empty() else ", 没征兵"]
				Look.text(self, Vector2(x, r.position.y + 344 + j * 22), line, 15, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 370, "sans")
		draw_line(Vector2(r.position.x + 30, r.position.y + 416), Vector2(r.end.x - 30, r.position.y + 416), Color(Look.GOLD_DIM, 0.5), 1.0)

	## 军队窗口上面: 四个标签, 一行字
	func _army_header(win: Dictionary, p: Person) -> void:
		var tr := hud.world.troops
		for i in ARMY_TABS.size():
			var tab := hud._win_tab_rect(i, ARMY_TABS.size())
			var on: bool = win.tab == i
			Look.tab(self, tab, on, hot(tab))
			Look.text_center(self, tab, ARMY_TABS[i], 18, Look.TEXT if on else Look.TEXT_DIM, "sans")
		var line := ""
		match int(win.tab):
			0:
				line = "可出征 %d 人    常备军费每月 %.1f %s    出征时 %.1f %s" % [hud.world.warfare.headcount(p), tr.pay(p), tr.currency(p), tr.pay_out(p), tr.currency(p)]
			1:
				line = "%d 队, 最多 %d 队; 每月 %.1f %s%s" % [tr.used(p), tr.slots(p), tr.pay(p), tr.currency(p), "" if p.realm != "" else "; 不交给上面, 造反时才用"]
			2:
				line = "%d 个骑士上场, 最多 %d 个; 顶 %d 个农民兵" % [tr.knights_of(p).size(), tr.knight_slots(p), int(tr.knights_of(p).reduce(func(s: int, q: Person) -> int: return s + q.skill("prowess", hud.clock.day), 0) * Troops.KNIGHT_DMG / 10.0 * tr.knight_power(p))]
			3:
				line = "雇了 %d 支, 最多 %d 支; 你有 %d 金币" % [tr.hired(p).size(), tr.band_limit(p), int(p.gold)]
		Look.text(self, Vector2(WINDOW.position.x + 26, WINDOW.position.y + 178), line, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, WINDOW.size.x - 60, "sans")

	## 派系窗口上半: 力量、不满、要求什么
	func _faction_header(win: Dictionary) -> void:
		var w := hud.world
		var f := w.factions.by_id(int(win.get("faction", -1)))
		if f.is_empty():
			return
		var r := WINDOW
		var x := r.position.x + 40
		var y := r.position.y + 112
		var pw := w.factions.power(f)
		var ch := w.factions.change(f)
		var need := hud.world.factions.need(f)
		_bar(Rect2(x, y, 360, 20), minf(1.0, pw), Look.RED if pw >= need else Look.GOLD, "力量 %d%% (到 %d%% 不满才涨)" % [int(pw * 100), roundi(need * 100)])
		_bar(Rect2(x, y + 50, 360, 20), float(f.discontent) / 100.0, Look.RED, "不满 %d%%, 每月 %+d%%" % [int(f.discontent), int(ch)])
		Look.text(self, Vector2(x, y + 112), "要求: " + w.factions.demand(f), 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")
		draw_line(Vector2(r.position.x + 30, r.position.y + 246), Vector2(r.end.x - 30, r.position.y + 246), Color(Look.GOLD_DIM, 0.5), 1.0)

	## 阴谋窗口上半: 成功率、机会、保密、走漏、内应
	func _scheme_header(win: Dictionary) -> void:
		var w := hud.world
		var ig := w.intrigue
		var sc: Dictionary = ig.schemes.get(int(win.get("scheme", -1)), {})
		if sc.is_empty():
			return
		var r := WINDOW
		var x := r.position.x + 40
		var y := r.position.y + 120
		if not (sc.kind in Schemes.HOSTILE):
			Look.text(self, Vector2(x, y + 10), "成的机会 %d%%, 还要大约 %d 天" % [int(ig.sway_chance(sc)), maxi(0,ceili(ig.phase_days(sc)-sc.progress))], 22, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			return
		var su := ig.success(sc)
		var pot := ig.potential(sc)
		_bar(Rect2(x, y, 360, 20), su.total / 100.0, Look.GREEN, "成功率 %d%% (最高 %d%%)" % [int(su.total), int(pot.total)])
		_bar(Rect2(x, y + 50, 360, 20), minf(1.0, int(sc.advantages) / float(Schemes.READY)), Look.GOLD,
				("机会 %d/%d, 能动手了" % [int(sc.advantages), Schemes.READY]) if int(sc.advantages) >= Schemes.READY else
				"机会 %d/%d, 每 %d 天一次, 再过 %d 天" % [int(sc.advantages), Schemes.READY, int(ig.phase_days(sc)), maxi(0,ceili(ig.phase_days(sc)-sc.progress))])
		var sec := ig.secrecy(sc)
		_bar(Rect2(x, y + 100, 360, 20), sec / 100.0, Color("7fa0c8"), "保密 %d%%%s" % [int(sec), ", 他已经知道是你了" if sc.revealed else ""])
		_bar(Rect2(x, y + 150, 360, 20), int(sc.breaches) / float(Schemes.MAX_BREACHES), Look.RED, "走漏 %d/%d, 满了就失败" % [int(sc.breaches), Schemes.MAX_BREACHES])
		var names: Array = sc.agents.filter(func(id: String) -> bool: return w.people.has(id)).map(func(id: String) -> String: return w.people[id].name)
		Look.text(self, Vector2(x, y + 214), "内应: " + ("、".join(names) if not names.is_empty() else "还没有"), 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")
		draw_line(Vector2(r.position.x + 30, r.position.y + 396), Vector2(r.end.x - 30, r.position.y + 396), Color(Look.GOLD_DIM, 0.5), 1.0)

	func _bar(rect: Rect2, frac: float, col: Color, label: String) -> void:
		draw_rect(rect, Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(frac, 0.0, 1.0), rect.size.y)), col)
		draw_rect(rect, Look.GOLD_DIM, false, 1.5)
		Look.text(self, rect.position + Vector2(rect.size.x + 14, 16), label, 16, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 380, "sans")

	## 「我的国家」窗口里的一行
	func _realm_row(rr: Rect2, row: Dictionary) -> void:
		var w := hud.world
		var me := hud.me()
		match row.type:
			"government", "reform":
				var gov := w.government(me)
				var title: String = Feudal.GOVERNMENTS[gov]
				var note := hud._government_line(me)
				var action := ""
				if row.type == "reform":
					title = "改为" + Feudal.GOVERNMENTS[row.to]
					note = "按封臣合同交税出兵" if row.to == "feudal" else "按家族团结和税官的本事交税出兵"
					action = "确认" if hud.window.armed == hud.window.rows.find(row) else "%d 威望" % Feudal.REFORM_COST
				elif me.realm != "":
					if gov == "tribal":
						action = "收起" if hud.window.get("reforms", false) else "改制"
					elif gov == "clan":
						action = "议会"
				Icons.draw(self, "coronet", rr.position + Vector2(38, 38), 40, Look.GOLD)
				Look.text(self, rr.position + Vector2(76, 30), title, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
				Look.text(self, rr.position + Vector2(76, 58), note, 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
				Look.text(self, rr.position + Vector2(rr.size.x - 120, 46), action, 17, Look.GOLD if hot(rr) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 108, "sans")
			"gender":
				var law := w.gender_law(hud.player)
				var armed: bool = hud.window.armed == hud.window.rows.find(row)
				Icons.draw(self, "decree", rr.position + Vector2(38, 38), 40, Look.GOLD)
				Look.text(self, rr.position + Vector2(76, 44 if law == "male_only" else 30), "性别法: %s%s" % [World.GENDER_LAWS[law], "  (再点一次确定)" if armed else ""], 20, Look.RED if armed else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 600, "sans")
				Look.text(self, rr.position + Vector2(76, 58), {"male_only": "", "male_pref": "家里没有能继承的男人时, 女人也能继承", "equal": "儿子女儿一样继承"}[law], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
				Look.text(self, rr.position + Vector2(rr.size.x - 120, 46), "改", 17, Look.GOLD if hot(rr) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"merchant_house":
				Icons.draw(self,"ship",rr.position+Vector2(38,38),40,Look.GOLD)
				Look.text(self,rr.position+Vector2(76,30),"家族商号",20,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,430,"sans")
				Look.text(self,rr.position+Vector2(76,58),"商路、市议会和贸易同盟",15,Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,550,"sans")
			"markets":
				Icons.draw(self, "coins", rr.position + Vector2(38, 38), 40, Look.GOLD)
				var n := w.trade.max_links(me)
				Look.text(self, rr.position + Vector2(76, 44 if n == 0 else 30), "市场", 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 400, "sans")
				if n > 0:
					Look.text(self, rr.position + Vector2(76, 58), "调货 %d 条, 最多 %d 条" % [w.trade.links_of(me).size(), n], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
			"liege":
				var l: Person = row.person
				Look.text(self, rr.position + Vector2(76, 30), "效忠: %s %s" % [w.title_of(l), l.name], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 600, "sans")
				Look.text(self, rr.position + Vector2(76, 58), "%s, 他对你的好感 %+d" % [Feudal.obligations(w, me), l.opinion_of(me).total], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 640, "sans")
			"county":
				var c: Dictionary = row.county
				Icons.draw(self, "tower", rr.position + Vector2(38, 38), 40, Look.GOLD if row.active else Look.RED)
				Look.text(self, rr.position + Vector2(76, 30), c.name + ("  (都城)" if row.capital else ""), 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 400, "sans")
				var note := "每月 +%.1f 金币、%d 个兵, 繁荣 %d, 掌控 %d" % [c.out.gold, c.out.levy, int(c.prosper), int(c.control)] if row.active else "超过直辖上限, 不出钱不出兵"
				Look.text(self, rr.position + Vector2(76, 58), note, 15, Look.TEXT_DIM if row.active else Look.RED, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
				if not row.capital:
					Look.text(self, rr.position + Vector2(rr.size.x - 120, 46), "封出去", 17, Look.GOLD if hot(rr) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"duchy":
				Icons.draw(self, "coronet", rr.position + Vector2(38, 38), 40, Look.GOLD)
				Look.text(self, rr.position + Vector2(76, 44), "%s公国 (头衔)" % w.duchies[row.duchy].name, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 400, "sans")
				Look.text(self, rr.position + Vector2(rr.size.x - 120, 46), "封副王", 17, Look.GOLD if hot(rr) else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
			"vassal":
				var v: Person = row.person
				var inc := w.income(v)
				Look.text(self, rr.position + Vector2(76, 30), "%s %s" % [w.title_of(v), v.name], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 420, "sans")
				Look.text(self, rr.position + Vector2(76, 58), "%d 块领地, %s, 每月交 %.1f 金币、%d 个兵" % [w.lands_of(v).size(), Feudal.basis(w, v), inc.paid_gold, inc.paid_levy], 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 500, "sans")
				var o: int = v.opinion_of(me).total
				Look.text(self, rr.position + Vector2(rr.size.x - 130, 44), "好感 %+d" % o, 19, Look.GREEN if o > 0 else (Look.RED if o < 0 else Look.TEXT), HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
	func _county_panel() -> void:
		var w := hud.world
		var c := w.county_at(hud.county)
		var realm := w.realm_of(c)
		var r := SIDE_PANEL
		Look.panel(self, r, Color("171c1e"))
		# 顶上: 名字和爵位链
		draw_rect(Rect2(r.position, Vector2(r.size.x, 150)), Color(realm.color.lerp(Look.TEXT_DIM, 0.34), 0.23))
		draw_line(Vector2(0, 150), Vector2(r.size.x, 150), Look.GOLD_DIM, 2.0)
		_shield(Rect2(28, 26, 80, 96), c.holder)
		Look.text(self, Vector2(130, 68), c.name, 44, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 370)
		Look.text(self, Vector2(132, 102), "%s公国的伯爵领" % w.duchy_of(c).name, 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		Look.text(self, Vector2(132, 128), "%s王国, %s帝国 (按法理)" % [w.kingdom_of(c).name, c.get("group",w.empire.name)], 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		Look.text_center(self, Rect2(r.end.x - 52, 14, 38, 38), "✕", 24, Look.TEXT if hot(Rect2(r.end.x - 52, 14, 38, 38)) else Look.TEXT_DIM, "sans")
		# 主人
		var y := 200.0
		var lord: Person = w.people[c.lord]
		draw_rect(PANEL_FACE, Color(0.12, 0.12, 0.13))
		draw_rect(PANEL_FACE.grow(1), Look.GOLD_DIM, false, 1.5)
		draw_texture_rect(MapView.Art.texture(MapView.Art.map_key(hud.world,c)), Rect2(378, 166, 156, 96), false)
		if w.memory.affected(c.id):
			var helped: bool = w.memory.s.aid.has(c.id)
			var left := int(w.memory.s.sick[c.id].end) - w.today
			Look.text(self, Vector2(176,y), str(w.memory.s.sick[c.id].get("disease","时疫")) + ("    已赈济" if helped else "    余 %d 天" % left), 18, Look.GOLD if helped else Look.RED)
		else:
			Look.text(self, Vector2(176, y), "主人", 20, Look.GOLD)
		Look.text(self, Vector2(176, y + 36), w.title_of(lord), 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 200, "sans")
		Look.text(self, Vector2(176, y + 92), lord.name, 27, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 206)
		var born_text := "%d 岁 (%d 年生)" % [lord.age(hud.clock.day), GameDate.from_day(lord.birth_day)[0]]
		Look.text(self, Vector2(176, y + 118), born_text, 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		y = 240.0
		var mine := w.counties_of(c.holder)
		var area := 0
		for m in mine:
			area += m.area_km2
		Look.text(self, Vector2(40, y + 100), "这个国家有 %d 块领地, %d 平方公里" % [mine.size(), area], 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var liege := w.liege_of(lord)
		if liege != null:
			Look.text(self, Vector2(40, y + 124), "他是%s %s的%s" % [w.title_of(liege), liege.name, w.vassal_kind(lord)], 17, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 480, "sans")

		# 这块领地
		y = 410.0
		draw_line(Vector2(30, y - 30), Vector2(r.size.x - 30, y - 30), Color(Look.GOLD_DIM, 0.5), 1.0)
		Look.text(self, Vector2(40, y), "这块领地", 20, Look.GOLD)
		Look.text(self, Vector2(136, y), "%s, 信%s" % [Cultures.culture_name(c.folk), Rites.rite_name(c.rite)], 16, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 256, "sans")
		Look.text(self, Vector2(400, y), "民心 %+d" % int(c.mood), 19, Look.GREEN if c.mood >= 5.0 else (Look.RED if c.mood < 0.0 else Look.TEXT), HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var wf := w.warfare
		Look.text(self, Vector2(40, y + 32), "%d 平方公里, %s%s, 城墙 %d 级, 守军 %d/%d" % [c.area_km2, Land.terrain(c).name, ", 靠海" if c.coastal else "", wf.fort(c), int(c.garrison), int(wf.max_garrison(c))], 18, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")
		Look.text(self, Vector2(40, y + 60), "%s, 繁荣 %d, 掌控 %d, 每月 %.1f 金币、%d 个兵" % ["、".join(c.places.map(func(x: Dictionary) -> String: return Land.LEVELS[Land.level(x)])), int(c.prosper), int(c.control), c.out.gold, c.out.levy], 18, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")
		var war_line := ""
		if c.occupier != "" and w.people.has(c.occupier):
			war_line = "被%s占领了" % hud._side_name(c.occupier)
		if wf.sieges.has(c.id):
			var sg: Dictionary = wf.sieges[c.id]
			war_line += ("; " if war_line != "" else "") + "正在被%s围城: %d%%" % [hud._side_name(sg.by), int(100.0 * sg.progress / wf.siege_needed(c))]
		if war_line != "":
			Look.text(self, Vector2(40, 552), war_line, 18, Look.RED, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")
		var names := []
		for n in c.neighbors:
			names.append(w.by_id[n].name)
		var nb := "挨着: " + ("、".join(names) if not names.is_empty() else "没有 (是个岛)")
		draw_multiline_string(Look.font("sans"), Vector2(40, y + 88), nb, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, 17, 2, Look.TEXT_DIM)
		var tabs := ["地方风貌","公国领地","地方见闻","风土图卷"]
		for i in tabs.size():
			var tab: Rect2 = COUNTY_VIEWS[i]
			Look.tab(self,tab,hot(tab),hud.county_view==i)
			Look.text_center(self,tab,tabs[i],18,Look.GOLD if hud.county_view==i else Look.TEXT_DIM,"sans")
		if hud.county_view==0:
			var view := Townscape.details(w,c,hud.clock.day)
			var frame := Rect2(32,630,496,196)
			draw_texture_rect(Townscape.texture(view),frame,false)
			draw_rect(frame.grow(1),Look.GOLD_DIM,false,1.5)
			Look.text_center(self,Rect2(30,830,500,47),Townscape.caption(c,view),18,Look.TEXT,"sans")
		elif hud.county_view==2:
			var view := Townscape.details(w,c,hud.clock.day)
			var year := hud.clock.day/GameDate.YEAR_DAYS
			var note := Townscape.Sites.local_note(c.name,c.id,view,CountyFolio.Home.description(view.folk,year))
			Look.text(self,Vector2(40,656),note[0],22,Look.GOLD,HORIZONTAL_ALIGNMENT_LEFT,480,"sans")
			draw_multiline_string(Look.font("sans"),Vector2(40,691),note[1],HORIZONTAL_ALIGNMENT_LEFT,478,18,3,Look.TEXT)
			draw_multiline_string(Look.font("sans"),Vector2(40,770),note[2],HORIZONTAL_ALIGNMENT_LEFT,478,18,3,Look.TEXT)
			Look.text(self,Vector2(40,858),c.name+"的"+Townscape.Art.LOCAL_NAMES[view.folk],16,Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,480,"sans")
		elif hud.county_view==3:
			var view := Townscape.details(w,c,hud.clock.day)
			var year := hud.clock.day/GameDate.YEAR_DAYS
			for i in FOLIO_TABS.size():
				var control: Rect2 = FOLIO_TABS[i]
				Look.tab(self,control,hot(control),hud.county_folio==i)
				Look.text_center(self,control,CountyFolio.PAGES[i],17,Look.GOLD if hud.county_folio==i else Look.TEXT_DIM,"sans")
			var frame := Rect2(32,667,496,176)
			draw_texture_rect(CountyFolio.texture(view,year,hud.county_folio),frame,false)
			draw_rect(frame.grow(1),Look.GOLD_DIM,false,1.5)
			Look.text_center(self,Rect2(30,845,500,36),CountyFolio.caption(view,year,hud.county_folio),18,Look.TEXT,"sans")
		else:
			var duchy := w.duchy_of(c)
			var areas := w.counties_in_duchy(duchy.id)
			var page_count := ceili(float(areas.size()) / COUNTY_ROWS)
			Look.text(self,Vector2(40,650),"%s公国的法理领地" % duchy.name,20,Look.GOLD,HORIZONTAL_ALIGNMENT_LEFT,296 if page_count>1 else 478)
			if page_count>1:
				for j in 2:
					var control: Rect2 = COUNTY_PAGES[j]
					Look.plate(self,control,hot(control))
					Look.text_center(self,control,"上页" if j==0 else "下页",16,Look.TEXT,"sans")
				Look.text_center(self,Rect2(412,627,44,34),"%d/%d" % [hud.county_page+1,page_count],16,Look.TEXT_DIM,"sans")
			var start := hud.county_page * COUNTY_ROWS
			for i in range(start,mini(start+COUNTY_ROWS,areas.size())):
				var d: Dictionary = areas[i]
				var ly := 683+26*(i-start)
				draw_rect(Rect2(40,ly-13,13,13),w.realm_of(d).color.lerp(Look.TEXT_DIM,0.35))
				var size := 18
				Look.text(self,Vector2(64,ly),d.name,size,Look.GOLD if d.index==c.index else Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,192,"sans")
				Look.text(self,Vector2(270,ly),w.realm_name(d.holder),size,Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,247,"sans")
		# 下面的按钮
		_wide_button(Rect2(40, 890, 234, 50), "看整个%s" % w.realm_name(c.holder), false)
		_wide_button(Rect2(286, 890, 234, 50), "聚落和建筑", false)
		if hud.player_id == "":
			_wide_button(Rect2(40, 960, 480, 56), "玩这个人: %s" % lord.name, true)
		elif hud.player_id == c.lord:
			Look.text_center(self, Rect2(40, 960, 480, 56), "这是你的领地", 20, Look.GREEN, "sans")
		elif hud.player == c.holder:
			Look.text_center(self, Rect2(40, 960, 480, 56), "这是你国家里的领地", 20, Look.TEXT_DIM, "sans")

	func _wide_button(r: Rect2, label: String, main: bool) -> void:
		var lit := hot(r)
		draw_rect(r, Color(0.2, 0.17, 0.11) if main else Color(0.11, 0.115, 0.13))
		draw_rect(r, Look.GOLD if lit or main else Look.GOLD_DIM, false, 2.0)
		Look.text_center(self, r, label, 24 if main else 20, Look.TEXT)

	# ---- 操作说明 ----
	func _help() -> void:
		var r := Rect2(560, 180, 800, 640)
		Look.panel(self, r)
		Look.text_center(self, Rect2(r.position.x, r.position.y + 14, r.size.x, 44), "操作说明", 30, Look.GOLD)
		var lines := [
			"拖动地图或用 W A S D 移动，滚轮缩放",
			"选择领地查看主人、收入和守军",
			"左下角头像打开人物页，可安排婚事与教育",
			"选中其他人物，在「互动」里送礼、宣战或策划阴谋",
			"选中己方军队，按住 Shift 右键添加途经地，右键指定目的地",
			"军队每段海路按登船人数收费，每百人 %.1f 金币" % War.SHIP_GOLD,
			"空格暂停或继续，数字键 1 到 5 或 + - 调速",
			"F2 至 F11 依次打开右侧前十项，再按一次关闭",
			"右侧下方是决议和活动",
			"窗口内用滚轮或 Page Up 和 Page Down 翻页",
			"右下角「≡」可存档、读档和退出",
			"Esc 关闭当前窗口",
		]
		for i in lines.size():
			Look.text(self, Vector2(r.position.x + 40, r.position.y + 96 + i * 44), lines[i], 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80, "sans")

	# ---- 鼠标指着地图上的领地 ----
	func _map_tooltip() -> void:
		if hud._hover_spot != null:
			return
		var w := hud.world
		var wf := w.warfare
		var m := get_local_mouse_position()
		var lines := []
		var planning: bool = hud.window.get("kind", "") == "act_route"
		var ha: Dictionary = {} if planning else wf.armies.get(hud.map.hovered_army, {})
		if not ha.is_empty():
			var owner: Person = w.people[ha.owner]
			var cm: Person = w.people.get(ha.commander)
			lines = ["%s的军队: %d 人" % [hud._side_name(owner.id), int(wf.soldiers(ha))], hud._army_status(ha),
					"带兵: %s" % (("%s (军事 %d)" % [cm.name, cm.skill("martial", hud.clock.day)]) if cm != null else "没有")]
			if ha.owner == hud.player_id and Warfare.Supply.enabled(w):
				lines.append(FieldPanel.food(w, ha))
			if ha.has("raid"):
				lines.append("战利品 %d / %d 份" % [int(ha.raid.loot), wf.raids.capacity(ha)])
			for x in w.troops.summary(ha):
				lines.append("%s %d" % x)
			var kn := w.troops.knights_in(ha).size()
			if kn > 0:
				lines.append("骑士 %d 个" % kn)
		elif hud.hover_index == 0:
			return
		else:
			var c := w.county_at(hud.hover_index)
			var lord: Person = w.people[c.lord]
			lines = [c.name, "%s %s" % [w.title_of(lord), lord.name]]
			var liege := w.liege_of(lord)
			if liege != null:
				lines.append("(%s %s的封臣)" % [w.title_of(liege), liege.name])
			if c.occupier != "" and w.people.has(c.occupier):
				lines.append("被%s占领了" % hud._side_name(c.occupier))
			if hud.map.mode == MapView.Mode.CULTURE:
				lines.append(Cultures.culture_name(c.folk))
			if hud.map.mode == MapView.Mode.TERRAIN:
				lines.append(Land.terrain(c).name)
				var road := int(c.trade.road)
				if road > 0:
					lines.append("%d 级路，境内陆行快 %d%%" % [road, roundi(Trade.ROAD_SPEED[road] * 100)])
					lines.append("到访危险减 %d，跨境按相连道路计速" % (road * 2))
			if wf.sieges.has(c.id):
				lines.append("正在被围城: %d%%" % int(100.0 * wf.sieges[c.id].progress / wf.siege_needed(c)))
			if w.memory.affected(c.id):
				var status := w.memory.plagues.pressure(c.id)
				lines.append(Remembrance.Health.D.label(w.memory.s.sick[c.id]) + "    疫势 %d%%    %s" % [status.value,status.phase])
				lines.append(("已赈济" if w.memory.s.aid.has(c.id) else "尚未赈济") + "    余 %d 天    抵御 %d" % [int(w.memory.s.sick[c.id].end) - w.today,status.resist])
			elif hud.map.mode == MapView.Mode.TERRAIN:
				lines.append("地方疾患    " + w.memory.plagues.local(c)[0] + "    抵御 %d" % w.memory.plagues.protection(c).total)
			if int(c.get("raid_until", 0)) > w.today:
				lines.append("遭过劫掠，新建工期延长，繁荣增长放慢")
			if planning:
				var sight := w.activities.roam.describe(hud.me(), c.id)
				if sight != "":
					lines.append(sight)
				lines.append(RoutePanel.hint(hud, c.id))
			elif hud.map.selected_army >= 0 and wf.armies.has(hud.map.selected_army):
				var sa: Dictionary = wf.armies[hud.map.selected_army]
				if sa.has("raid"):
					lines.append_array(wf.raids.preview(sa, c))
				elif (c.id != sa.loc or not hud.map.march_stops.is_empty()) and int(sa.battle) == -1 and int(sa.retreat) <= 0:
					var plan := wf.march_plan(sa, c.id, hud.map.march_stops)
					if not plan.is_empty():
						lines.append("右键行军，%d 天可达" % plan.days if sa.gather <= 0 else "集合后行军 %d 天" % plan.days)
						if plan.ships > 0:
							lines.append("海路 %d 段，余下船费约 %.2f 金币" % [plan.ships, plan.fare])
						lines.append_array(FieldPanel.forecast(w, sa, plan, hud.map.march_stops))
		# 鼠标移出游戏窗口时，仍将路线预估显示在所指领地旁边。
		if not Rect2(0,0,1920,1080).has_point(m) and hud.hover_index > 0:
			m = hud.map.map_to_screen(w.county_at(hud.hover_index).seat)
		var r := Rect2(m + Vector2(22, 18), Vector2(340, 74 + (lines.size() - 2) * 24))
		if r.end.x > 1900:
			r.position.x = m.x - 22 - r.size.x
		if r.end.y > 1070:
			r.position.y = m.y - 18 - r.size.y
		r.position = r.position.clamp(Vector2(12,12),Vector2(1908,1068)-r.size)
		Look.panel(self, r, Color(0.06, 0.065, 0.075, 0.95))
		Look.text(self, r.position + Vector2(14, 30), lines[0], 22, Look.TEXT)
		for k in range(1, lines.size()):
			Look.text(self, r.position + Vector2(14, 58 + (k - 1) * 24), lines[k], 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, "sans")

	# ---- 右边的消息 ----
	func _notifications() -> void:
		var y := NOTES.position.y
		var f := Look.font("sans")
		for n in hud._notes:
			var a := clampf(float(n[1]), 0.0, 1.0)
			var lines := clampi(ceili(f.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / (NOTES.size.x - 30)), 1, 4)
			var x := PLAN.position.x - NOTES.size.x - 16 if hud.window.get("kind", "") in ["act_plan", "act_route"] else NOTES.position.x
			var r := Rect2(x, y, NOTES.size.x, NOTES.size.y + (lines - 1) * 24)
			draw_rect(r, Color(0.06, 0.065, 0.075, 0.9 * a))
			draw_rect(r, Color(Look.GOLD_DIM, a), false, 1.5)
			draw_multiline_string(f, r.position + Vector2(12, 23), n[0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, 16, lines, Color(Look.TEXT, a))
			y += r.size.y + 6

	# ---- 正中间的窗口: 你的国王去世了 ----
	func _popup() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.45))
		if hud.popup.kind == "lineage":
			LineagePanel.draw(self,hud)
			return
		if hud.popup.kind == "birth":
			_birth_popup()
			return
		if hud.popup.kind == "rite_name":
			_rite_popup()
			return
		if hud.popup.kind == "house_name":
			_house_popup()
			return
		if hud.popup.kind == "menu":
			_menu_popup()
			return
		if hud.popup.kind == "rules":
			_rules_popup()
			return
		if hud.popup.kind in ["info", "ask"]:
			_info_popup()
			return
		if hud.popup.kind == "story":
			_story_popup()
			return
		var w := hud.world
		var e: Dictionary = hud.popup.event
		var dead: Person = w.people[e.dead]
		var heir: Person = w.people[e.get("heir", e.get("to", e.dead))]
		var r := POPUP
		Look.panel(self, r, Color("171c1e"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(0.25, 0.12, 0.1, 0.6))
		var kind: String = hud.popup.kind
		var over: bool = kind in ["game_over", "vassal_over"]
		var abdicated: bool = e.get("abdicated", false)
		var head := ("%s让位了" if abdicated else "%s去世了") % dead.name
		if kind == "game_over":
			head = "你的家族绝嗣了"
		elif kind == "vassal_over":
			head = "你的家族没有领地了"
		Look.text_center(self, Rect2(r.position.x, r.position.y + 14, r.size.x, 56), head, 36, Look.GOLD)
		for i in 2:
			var fr := Rect2(r.position + (Vector2(40, 120) if i == 0 else Vector2(r.size.x - 160, 120)), Vector2(Portrait.W, Portrait.H))
			draw_rect(fr.grow(2), Look.GOLD_DIM, false, 2.0)
			Look.text_center(self, Rect2(fr.position.x - 30, fr.end.y + 6, fr.size.x + 60, 24), dead.name if i == 0 else heir.name, 18, Look.TEXT_DIM if i == 0 else Look.TEXT, "sans")
		var lines := []
		var law: String = Succession.NAMES.get(e.get("law", ""), "")
		if kind == "vassal_over":
			lines.append("%s去世了, 享年 %d 岁。" % [dead.name, dead.age(e.day)])
			lines.append("%s里没有能继承的男人了," % w.house_name(dead.house))
			lines.append("他的领地归了%s %s。" % [w.title_of(heir), heir.name])
			lines.append("游戏结束。你可以换一个人接着玩。" if w.rules.ironman != "on" else "游戏结束 (铁人模式)。")
		elif kind == "vassal_succession":
			var rel2 := w.relation(dead, heir)
			lines.append(("撑不住了, %d 岁让出了领地。" if abdicated else "享年 %d 岁。") % dead.age(e.day))
			lines.append("照%s, 由%s的%s%s继承领地。" % [law, "她" if dead.female else "他", rel2 if rel2 != "" else "族人", heir.name])
			lines.append("你现在是%s %s (%d 岁)。" % [w.title_of(heir), heir.name, heir.age(e.day)])
		elif over:
			lines.append("%s去世了, 享年 %d 岁。" % [dead.name, dead.age(e.day)])
			lines.append("%s里没有能继承的男人了。" % w.house_name(dead.house))
			lines.append("%s的贵族推举了%s当新国王。" % [e.realm_name, heir.name])
			lines.append("游戏结束。你可以换一个人接着玩。" if w.rules.ironman != "on" else "游戏结束 (铁人模式)。")
		else:
			var rel := w.relation(dead, heir)
			lines.append(("撑不住了, %d 岁让出了王位。" if abdicated else "享年 %d 岁。") % dead.age(e.day))
			lines.append("照%s, 由%s的%s%s继承%s。" % [law, "她" if dead.female else "他", rel if rel != "" else "族人", heir.name, e.realm_name])
			for sp in e.splits:
				var son: Person = w.people[sp[1]]
				lines.append("%s%s分到了%s, 成了那里的国王。" % [w.relation(dead, son), son.name, w.realm_name(sp[0])])
			if e.merged_into != "":
				lines.append("%s本来就是%s的国王, 两个国家归到了他一个人手里。" % [heir.name, w.realm_name(e.merged_into)])
			lines.append("你现在是%s (%d 岁)。" % [heir.name, heir.age(e.day)])
		for i in lines.size():
			Look.text_center(self, Rect2(r.position.x + 180, r.position.y + 130 + i * 40, r.size.x - 360, 34), lines[i], 19, Look.TEXT, "sans")
		var old: Dictionary = w.memory.s.friends.get(dead.id,{})
		if not over and not abdicated and lines.size() <= 5 and old.get("owner","") == heir.id and w.living.has(old.who):
			Look.text_center(self, Rect2(r.position.x+30,r.position.y+344,r.size.x-60,32),
				"先人的挚友有信。打开王朝纪事，在亡者传奇中为先人送别。",18,Look.GOLD,"sans")
		if hud.popup.get("choose_kin",false):
			_wide_button(ASK_BUTTONS[0],"跟随继承人",true)
			_wide_button(ASK_BUTTONS[1],"另选族人",false)
			return
		var iron_over: bool = over and w.rules.ironman == "on"
		_wide_button(POPUP_BUTTON, "开一局新游戏" if iron_over else ("换一个人接着玩" if over else "继续"), true)

	# ---- 正中间的窗口: 告诉你一件事 / 问你要不要 (第 6 块: 有人向你宣战、仗打完了、盟友叫你、对方出钱求和) ----
	func _info_popup() -> void:
		var pop := hud.popup
		var r := POPUP
		Look.panel(self, r, Color("171c1e"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(0.25, 0.12, 0.1, 0.6) if pop.get("bad", false) else Color(0.14, 0.17, 0.2, 0.7))
		Icons.draw(self, pop.get("icon", "swords"), r.position + Vector2(60, 42), 50, Look.GOLD)
		Look.text_center(self, Rect2(r.position.x + 90, r.position.y + 14, r.size.x - 180, 56), pop.title, 32, Look.GOLD)
		var lines: Array = pop.get("lines", [])
		for i in lines.size():
			Look.text_center(self, Rect2(r.position.x + 40, r.position.y + 120 + i * 40, r.size.x - 80, 34), lines[i], 19, Look.TEXT, "sans")
		if pop.kind == "ask":
			_wide_button(ASK_BUTTONS[0], pop.get("yes", "好"), true)
			_wide_button(ASK_BUTTONS[1], pop.get("no", "不"), false)
		else:
			_wide_button(POPUP_BUTTON, "换一个人接着玩" if pop.get("over", false) and hud.world.rules.ironman != "on" else ("开一局新游戏" if pop.get("over", false) else "知道了"), true)

	# ---- 正中间的窗口: 随机事件 (第 8 块) ----
	func _story_popup() -> void:
		var w := hud.world
		var st: Dictionary = hud.popup.story
		var r := STORY
		var me: Person = st.ctx.me
		Look.panel(self, r, Color("171c1e"))
		var breakdown := String(st.id).begins_with("break")
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(0.25, 0.12, 0.1, 0.6) if breakdown else Color(0.16, 0.14, 0.1, 0.75))
		var cat := ""
		for d in StoryEvents.defs():
			if d.id == st.id:
				cat = d.cat
		Icons.draw(self, "candle" if breakdown else STORY_ICONS.get(cat, "decree"), r.position + Vector2(60, 42), 48, Look.GOLD)
		Look.text_center(self, Rect2(r.position.x + 100, r.position.y + 14, r.size.x - 200, 56), st.title, 34, Look.GOLD)
		if st.history != "":
			Icons.draw(self, "book", STORY_BOOK.get_center(), 44, Look.GOLD if hot(STORY_BOOK) else Look.GOLD_DIM)
			Look.text_center(self, Rect2(STORY_BOOK.position.x - 40, STORY_BOOK.end.y - 2, STORY_BOOK.size.x + 80, 22), "历史背景", 14, Look.TEXT_DIM, "sans")
		var x := r.position.x + 40
		var tw := r.size.x - 80
		if st.face != "" and w.people.has(st.face):
			var fr := Rect2(r.position + Vector2(40, 120), Vector2(Portrait.W, Portrait.H))
			draw_rect(fr.grow(2), Look.GOLD_DIM, false, 2.0)
			var who: Person = w.people[st.face]
			Look.text_center(self, Rect2(fr.position.x - 30, fr.end.y + 6, fr.size.x + 60, 24), who.name, 18, Look.TEXT, "sans")
			x = fr.end.x + 36
			tw = r.end.x - 40 - x
		var f := Look.font("sans")
		draw_multiline_string(f, Vector2(x, r.position.y + 150), st.text, HORIZONTAL_ALIGNMENT_LEFT, tw, 22, 12, Look.TEXT)
		var n: int = st.options.size()
		Look.text(self, Vector2(r.position.x + 60, hud.story_option_rect(0, n).position.y - 16), "你怎么办?", 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		for i in n:
			var br := hud.story_option_rect(i, n)
			var o: Dictionary = st.options[i]
			var ok: bool = w.story.can_choose(st, i)
			var on := hot(br) and ok
			draw_rect(br, Color(0.2, 0.17, 0.11) if on else Color(0.11, 0.115, 0.13))
			draw_rect(br, Look.GOLD if on else (Look.GOLD_DIM if ok else Color(Look.GOLD_DIM, 0.35)), false, 2.0)
			Look.text(self, br.position + Vector2(20, 38), "%d. %s" % [i + 1, w.story.label_of(st, i)], 21, Look.TEXT if ok else Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 200, "sans")
			if not ok:
				Look.text(self, Vector2(br.end.x - 170, br.position.y + 38), "钱不够", 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 150, "sans")
				continue
			var sv := 0.0
			for t in o.get("stress", {}):
				if me.has_trait(t):
					sv += float(o.stress[t])
			if sv != 0.0:
				Look.text(self, Vector2(br.end.x - 170, br.position.y + 38), "压力 %+d" % int(sv), 18, Look.RED if sv > 0 else Look.GREEN, HORIZONTAL_ALIGNMENT_RIGHT, 150, "sans")

	# ---- 正中间的窗口: 开局设置 ----
	func _rules_popup() -> void:
		var r := RULES_BOX
		var w := hud.world
		var editable := hud.player_id == ""
		Look.panel(self, r, Color("171c1e"))
		Look.text_center(self, Rect2(r.position.x, r.position.y + 20, r.size.x, 56), "开局设置", 34, Look.GOLD)
		for i in Rules.LIST.size():
			var rule: Array = Rules.LIST[i]
			var y: float = hud._rule_option(i,0).position.y
			Look.text(self, Vector2(r.position.x + 34, y + 32), rule[1], 22, Look.GOLD)
			for j in rule[3].size():
				var br := hud._rule_option(i, j)
				var on: bool = w.rules[rule[0]] == rule[3][j][0]
				draw_rect(br, Color(0.3, 0.24, 0.12) if on else Color(0.11, 0.115, 0.13))
				draw_rect(br, Look.GOLD if on or (hot(br) and editable) else Color(Look.GOLD_DIM, 0.6), false, 3.0 if on else 1.5)
				Look.text_center(self, br, ("✓ " if on else "") + rule[3][j][1] + (" (默认)" if j == 0 else ""), 17, Look.TEXT if on else Look.TEXT_DIM, "sans")
		_wide_button(hud._menu_back(), "开始选人" if editable else "返回", true)
		if editable:
			_wide_button(hud._rules_reset(), "恢复默认", false)

	# ---- 正中间的窗口: 菜单 (存档、读档、退出) ----
	func _menu_popup() -> void:
		var r := MENU_BOX
		var pop := hud.popup
		Look.panel(self, r, Color("171c1e"))
		var title: String = {"main": "菜单", "save": "存档", "load": "读档", "book": "编年史"}[pop.view]
		Look.text_center(self, Rect2(r.position.x, r.position.y + 20, r.size.x, 56), title, 34, Look.GOLD)
		match pop.view:
			"main":
				var names := ["继续游戏", "存档", "读档", "再点一次就退出" if pop.armed == 99 else "退出游戏", "开局设置"]
				if hud.world.finished():
					names[0] = "回看结局"
				if hud.world.rules.timeline == "historical":
					names.append("编年史")
				for i in names.size():
					_wide_button(hud._menu_button(i), names[i], i == 0)
				var iron: bool = hud.world.rules.ironman == "on"
				Look.text_center(self, Rect2(r.position.x, hud._menu_button(names.size()).position.y + 10, r.size.x, 30),
						"铁人模式, 自动存档" if iron else "每年自动存一次档", 16, Look.TEXT_DIM, "sans")
			"book":
				var entries := hud.world.chronicle.entries
				if entries.is_empty():
					Look.text_center(self, hud._book_rect(0), "尚无新的记载", 20, Look.TEXT_DIM)
				for i in BOOK_SIZE:
					var at: int = entries.size() - 1 - pop.page * BOOK_SIZE - i
					if at < 0:
						break
					var entry: Dictionary = entries[at]
					var item: Dictionary = World.Chronicle.by_id[entry.id]
					var rr := hud._book_rect(i)
					var who: Person = hud.world.people.get(entry.who)
					draw_rect(rr, Color("292524") if hot(rr) and who != null else Color("19191d"))
					draw_rect(Rect2(rr.position, Vector2(3,rr.size.y)), Look.GOLD_DIM)
					Look.text(self, rr.position + Vector2(14,25), World.Chronicle.date_text(item) + "  " + entry.get("title",item.title), 19, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 425, "sans")
					if who != null:
						Look.text(self, rr.position + Vector2(445,25), who.name, 17, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 184, "sans")
					Look.text(self, rr.position + Vector2(14,49), entry.realm + "  " + entry.result + "  " + entry.peace, 16, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 612, "sans")
					Look.text(self, rr.position + Vector2(14,72), entry.choice if entry.choice != "" else entry.get("battle","史实  " + item.fact), 15, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, 612, "sans")
				_wide_button(hud._menu_back(), "返回", true)
				Look.text_center(self, Rect2(r.position.x + 239, r.end.y - 76, 120, 52), "%d / %d" % [pop.page + 1, maxi(1, ceili(entries.size()/float(BOOK_SIZE)))], 18, Look.GOLD)
				if pop.page > 0:
					_wide_button(hud._book_button(0), "较新", false)
				if (pop.page + 1) * BOOK_SIZE < entries.size():
					_wide_button(hud._book_button(1), "较早", false)
			"save", "load":
				if pop.view == "save":
					_wide_button(Rect2(r.position + Vector2(495, 110), Vector2(175, 52)), "存新的档", true)
					Look.text(self, r.position + Vector2(30, 205), "盖掉旧存档", 17, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
				var saves: Array = pop.get("saves", [])
				if saves.is_empty():
					Look.text_center(self, Rect2(r.position.x, hud._menu_row(0).position.y + 10, r.size.x, 40), "还没有存档", 20, Look.TEXT_DIM, "sans")
				for i in saves.size():
					var s: Dictionary = saves[i]
					var rr := hud._menu_row(i)
					var armed: bool = pop.armed == i
					draw_rect(rr, Color(0.3, 0.1, 0.08) if armed else (Color(0.13, 0.12, 0.1) if hot(rr) else Color(0.09, 0.095, 0.11)))
					draw_rect(rr, Look.RED if armed else (Look.GOLD if hot(rr) else Color(Look.GOLD_DIM, 0.4)), false, 1.5)
					Look.text(self, rr.position + Vector2(16, 24), s.label + ("  (再点一次确定)" if armed else ""), 19, Look.RED if armed else Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 32, "sans")
					Look.text(self, rr.position + Vector2(16, 47), "%s, %s, 存于 %s" % [s.who, GameDate.text(s.day), s.saved_at.replace("T", " ").left(16)], 14, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 32, "sans")
				_wide_button(hud._menu_back(), "返回", false)

	# ---- 正中间的窗口: 你的孩子出生了, 给孩子起名 ----
	func _rite_popup() -> void:
		var r := BIRTH
		var id: String = hud.popup.rite
		Look.panel(self, r, Color("171c1e"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(Rites.color(id), 0.35))
		Icons.draw(self, Rites.icon(id), r.position + Vector2(60, 42), 50, Look.GOLD)
		Look.text_center(self, Rect2(r.position.x, r.position.y + 14, r.size.x, 56), "你立了新教派", 34, Look.GOLD)
		var info := Rites.info(id)
		var lines := []
		for k in Rites.DOCTRINES:
			lines.append("%s: %s" % [Rites.DOCTRINES[k].name, Rites.option_name(k, info.doctrines[k])])
		lines.append("信条: " + "、".join(info.tenets.map(func(t: String) -> String: return Rites.TENETS[t].name)))
		lines.append("跟%s差 %d%%%s" % [Rites.rite_name(info.parent), int(info.divergence), ["", ", 别人当你是异端", ", 成了新信仰"][Rites.level(id)]])
		for i in lines.size():
			Look.text(self, r.position + Vector2(60, 140 + i * 38), lines[i], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 120, "sans")
		Look.text(self, r.position + Vector2(40, 480), "给教派起个名字 (最多 %d 个字)" % NAME_MAX, 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		_wide_button(NAME_OK, "就叫这个", true)

	func _house_popup() -> void:
		var r := BIRTH
		var w := hud.world
		var h: Dictionary = w.houses[hud.popup.house]
		Look.panel(self, r, Color("171c1e"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(h.color, 0.35))
		Look.text_center(self, Rect2(r.position.x, r.position.y + 14, r.size.x, 56), "你自立门户了", 34, Look.GOLD)
		Icons.arms(self, Rect2(r.position + Vector2(60, 130), Vector2(110, 126)), int(h.design) % Icons.DESIGNS, h.color, Icons.charge_color(h.color, int(h.design)))
		var lines := ["家长: 你", "族人: %d 个" % w.house_members(h.id).size(), "还是%s的人" % w.dynasties.dyn_name(w.dynasties.dyn_of(h.id)), "威望 +%d" % int(Dynasties.BRANCH_PRESTIGE)]
		for i in lines.size():
			Look.text(self, r.position + Vector2(210, 156 + i * 38), lines[i], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 260, "sans")
		Look.text(self, r.position + Vector2(40, 480), "给家族起个名字 (最多 %d 个字)" % NAME_MAX, 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		_wide_button(NAME_OK, "就叫这个", true)

	func _birth_popup() -> void:
		var w := hud.world
		var e: Dictionary = hud.popup.event
		var baby: Person = w.people[hud.popup.child]
		var mother: Person = w.people[e.mother]
		var r := BIRTH
		Look.panel(self, r, Color("171c1e"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 84)), Color(0.14, 0.2, 0.18, 0.7))
		var what := "女儿" if baby.female else "儿子"
		var title := "%s生了一个%s" % [mother.name, what]
		if e.children.size() == 2:
			title = "%s生了一对双胞胎" % mother.name
		Icons.draw(self, "cradle", r.position + Vector2(60, 42), 50, Look.GOLD)
		Look.text_center(self, Rect2(r.position.x, r.position.y + 14, r.size.x, 56), title, 34, Look.GOLD)
		var fr := Rect2(r.position + Vector2(40, 110), Vector2(Portrait.W, Portrait.H))
		draw_rect(fr.grow(2), Look.GOLD_DIM, false, 2.0)
		var lines := []
		if e.father != "":
			lines.append("父亲: %s    母亲: %s" % [w.people[e.father].name, mother.name])
		lines.append("算%s的人, 是%s" % [w.house_name(baby.house), baby.culture_name()])
		if e.mother_died:
			lines.append("%s生产时去世了。" % mother.name)
		for i in lines.size():
			var col := Look.RED if lines[i].ends_with("去世了。") else Look.TEXT
			Look.text(self, r.position + Vector2(190, 140 + i * 36), lines[i], 19, col, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 220, "sans")
		Look.text(self, r.position + Vector2(40, 314), "给%s起个名字" % ("她" if baby.female else "他"), 18, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		var names: Array = hud.popup.names
		for i in names.size():
			var nr := hud._name_rect(i)
			_wide_button(nr, names[i], i == 0)
		Look.text(self, r.position + Vector2(40, 480), "自己起名 (最多 %d 个字)" % NAME_MAX, 16, Look.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, "sans")
		_wide_button(NAME_OK, "就叫这个", false)

	func _toast() -> void:
		if hud._toast_time <= 0.0:
			return
		var a := clampf(hud._toast_time, 0.0, 1.0)
		var f := Look.font("sans")
		var width := f.get_string_size(hud._toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 60
		var r := Rect2(960 - width / 2.0, 930, width, 50)
		draw_rect(r, Color(0.06, 0.065, 0.075, 0.92 * a))
		draw_rect(r, Color(Look.GOLD_DIM, a), false, 2.0)
		Look.text_center(self, r, hud._toast, 22, Color(Look.TEXT, a), "sans")
