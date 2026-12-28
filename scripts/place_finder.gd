extends Control
## 只列当前存档已出现的领地。直接用地图中的编号跳转，兼容旧地图和同名地。
const BOX := Rect2(520,108,880,864)
const CLOSE := Rect2(1290,130,80,43)
const PREV := Rect2(550,902,128,44)
const NEXT := Rect2(1242,902,128,44)
const ROWS := 9
var hud: Hud
var edit := LineEdit.new()
var result := []
var current := 0
var region := -1
var hovered := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	visible=false
	edit.position=Vector2(550,191)
	edit.size=Vector2(820,58)
	edit.placeholder_text="输入地名、辖区、国名或领主姓名"
	edit.clear_button_enabled=true
	edit.max_length=40
	edit.add_theme_font_override("font",Look.font("sans"))
	edit.add_theme_font_size_override("font_size",24)
	edit.add_theme_color_override("font_color",Look.TEXT)
	edit.add_theme_color_override("font_placeholder_color",Color("b8b09f"))
	var box:=StyleBoxFlat.new()
	box.bg_color=Color("111718")
	box.border_color=Look.GOLD_DIM
	box.set_border_width_all(2)
	box.content_margin_left=16
	edit.add_theme_stylebox_override("normal",box)
	edit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	edit.text_changed.connect(_filter)
	edit.text_submitted.connect(func(_s:String)->void: choose(current))
	add_child(edit)


func open() -> void:
	region=-1
	hovered=-1
	edit.clear()
	_filter("")
	visible=true
	edit.grab_focus()


func dismiss() -> void:
	edit.release_focus()
	visible=false
	hud.redraw()


func _filter(q:String) -> void:
	q=q.strip_edges()
	current=0
	result=[]
	var others:=[]
	var w:=hud.world
	for c in w.counties:
		if region!=-1 and region!=c.get("sheet",0):
			continue
		if q.is_empty() or q==c.name or q.to_lower()==c.id:
			result.append(c)
		elif q in c.name or q in w.duchy_of(c).name or q in w.realm_name(c.holder) or q in w.people[c.lord].name or q.to_lower() in c.id:
			others.append(c)
	result.append_array(others)
	queue_redraw()


func choose(index:int) -> void:
	if index<0 or index>=result.size():
		return
	var c:Dictionary=result[index]
	dismiss()
	hud.map.focus(c.seat,2.5)
	hud.map.set_selected(c.index)
	hud.show_county(c.index)


func move(delta:int) -> void:
	current=clampi(current+delta,0,maxi(0,result.size()-1))
	queue_redraw()


func _input(ev:InputEvent) -> void:
	if not visible or not ev is InputEventKey or not ev.pressed:
		return
	match ev.keycode:
		KEY_ESCAPE: dismiss()
		KEY_UP: move(-1)
		KEY_DOWN: move(1)
		KEY_PAGEUP: move(-ROWS)
		KEY_PAGEDOWN: move(ROWS)
		_: return
	get_viewport().set_input_as_handled()


func tab_rect(i:int) -> Rect2:
	var span:=830.0/(hud.world.atlas.sheets.size()+1)
	return Rect2(550+(i+1)*span,268,span-10,46)


func row_rect(i:int) -> Rect2:
	return Rect2(550,343+i*60,820,58)


func _gui_input(ev:InputEvent) -> void:
	if ev is InputEventMouseMotion:
		hovered=-1
		for i in ROWS:
			if row_rect(i).has_point(ev.position):
				hovered=i
				break
		queue_redraw()
		return
	if not ev is InputEventMouseButton or not ev.pressed:
		return
	accept_event()
	match ev.button_index:
		MOUSE_BUTTON_WHEEL_UP: move(-ROWS)
		MOUSE_BUTTON_WHEEL_DOWN: move(ROWS)
		MOUSE_BUTTON_LEFT:
			var p:Vector2=ev.position
			if not BOX.has_point(p) or CLOSE.has_point(p):
				dismiss()
				return
			if NEXT.has_point(p):
				move(ROWS)
			if PREV.has_point(p):
				move(-ROWS)
			for i in range(-1,hud.world.atlas.sheets.size()):
				if tab_rect(i).has_point(p):
					region=i
					_filter(edit.text)
			for i in ROWS:
				if row_rect(i).has_point(p):
					choose((current/ROWS)*ROWS+i)
					return
			edit.grab_focus()


func button(r:Rect2,title:String,on:=false) -> void:
	draw_rect(r,Color("454236") if on else Look.PANEL_LIGHT)
	draw_rect(r,Look.GOLD if on else Look.GOLD_DIM,false,1.5)
	Look.text_center(self,r,title,21,Look.TEXT)


func _draw() -> void:
	var w:=hud.world
	draw_rect(Rect2(Vector2.ZERO,size),Color("090b0da9"))
	Look.panel(self,BOX,Look.PANEL)
	Look.text(self,Vector2(550,158),"查找领地",32,Look.GOLD)
	button(CLOSE,"关闭")
	for i in range(-1,w.atlas.sheets.size()):
		button(tab_rect(i),"全部" if i<0 else w.atlas.sheets[i].label,region==i)
	for column in [[570,"领地"],[785,"辖区"],[968,"所属势力"],[1160,"领主"]]:
		Look.text(self,Vector2(column[0],336),column[1],17,Look.GOLD)
	for i in ROWS:
		var index:=(current/ROWS)*ROWS+i
		if index>=result.size():
			break
		var c:Dictionary=result[index]
		var r:=row_rect(i)
		draw_rect(r,Color("433c30") if current==index else Look.PANEL_LIGHT if i%2==0 else Look.PANEL)
		if current==index or hovered==i:
			draw_rect(r,Look.GOLD if hovered==i else Look.GOLD_DIM,false,1.5)
		var y:=r.position.y+37
		Look.text(self,Vector2(570,y),c.name,24,Look.GOLD,HORIZONTAL_ALIGNMENT_LEFT,203)
		Look.text(self,Vector2(785,y),w.duchy_of(c).name,20,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,170)
		Look.text(self,Vector2(968,y),w.realm_name(c.holder),20,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,180)
		Look.text(self,Vector2(1160,y),w.people[c.lord].name,20,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,190)
	if result.is_empty():
		Look.text_center(self,Rect2(550,535,820,64),"未找到领地，试试别的地名或切到全部",23,Look.TEXT)
	button(PREV,"上一页")
	button(NEXT,"下一页")
	var count:=result.size()
	Look.text_center(self,Rect2(690,901,540,44),"共 %d 地    第 %d / %d 页    回车定位"%[count,current/ROWS+1,maxi(1,ceili(count/float(ROWS)))],20,Look.TEXT)
