extends Control
## 自建人物只在选人时打开，姓名用系统输入法，其余选项直接在像素预览上生效。
const Draft:=preload("res://scripts/founder_draft.gd")
const TABS:=["出身","相貌","本领","性格","家人"]
const EM=Look.GOLD
const PALE=Look.TEXT_DIM
const INK=Look.TEXT
const ROW:=Color("222a2a")
const BOX:=Rect2(210,70,1500,940)
var hud:Hud
var d:Draft
var page:=0
var name_box:LineEdit
var house_box:LineEdit
var tex:Texture2D
var hits:=[]
var hover:=""
var note:=""
var review:=false
var closed:=false


func open(owner_hud:Hud,at:String) -> void:
	hud=owner_hud
	d=Draft.new(hud.world,at)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.clock.paused=true
	hud.map.set_process(false)
	name_box=edit_box(284,false)
	house_box=edit_box(357,true)
	copy_names()
	refresh()


func edit_box(y:int,house:bool) -> LineEdit:
	var box:=LineEdit.new()
	box.position=Vector2(924,y)
	box.size=Vector2(511,52)
	box.max_length=16
	box.add_theme_font_override("font",Look.font("sans"))
	box.add_theme_font_size_override("font_size",23)
	box.add_theme_color_override("font_color",INK)
	box.add_theme_color_override("caret_color",EM)
	for state in ["normal","focus"]:
		var style:=StyleBoxFlat.new()
		style.set_border_width_all(1)
		style.bg_color=Color("141a1b")
		style.border_color=EM if state=="focus" else Color("665941")
		style.set_content_margin_all(10)
		box.add_theme_stylebox_override(state,style)
	box.text_changed.connect(func(t:String):
		if house:
			d.family=t
		else:
			d.p.name=t
		note=""
		queue_redraw())
	box.text_submitted.connect(func(_t):box.release_focus())
	add_child(box)
	return box


func copy_names() -> void:
	name_box.text=d.p.name
	house_box.text=d.family


func refresh() -> void:
	d.refresh()
	tex=hud.face(d.p)
	name_box.visible=page==0 and not review
	house_box.visible=name_box.visible
	hover=""
	hits.clear()
	queue_redraw()


func leave() -> void:
	if closed:
		return
	closed=true
	hud.map.set_process(true)
	hud.founder=null
	hide()
	queue_free()


func _input(event:InputEvent) -> void:
	if closed:
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if name_box.has_focus() or house_box.has_focus():
			get_viewport().gui_release_focus()
		else:
			act("back")


func _gui_input(event:InputEvent) -> void:
	if closed:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		var key:=""
		for row in hits:
			if row[0].has_point(event.position):
				key=row[1]
				break
		if key!=hover:
			hover=key
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if key!="" else Control.CURSOR_ARROW
			queue_redraw()
		if event is InputEventMouseButton and event.pressed:
			accept_event()
			if event.button_index==MOUSE_BUTTON_LEFT:
				get_viewport().gui_release_focus()
				if key!="":
					if event.shift_pressed and key.begins_with("step:age:"):
						key="step:age:"+str(int(key.get_slice(":",2))*5)
					act(key)


func cycle(options:Array,old:Variant,step:int) -> Variant:
	return options[posmod(options.find(old)+step,options.size())]


func change(key:String,v:int) -> void:
	var p:=d.p
	var dna:=p.dna
	match key:
		"age":
			var before:=d.age
			d.age=clampi(d.age+v,18,80)
			if d.sons+d.daughters>d.limit():
				d.age=before
				note="请先减少子女人数"
		"culture":
			p.culture=cycle(d.cultures,p.culture,v)
		"rite":
			p.rite=cycle(d.rites,p.rite,v)
		"gift":d.gift=posmod(d.gift+v,d.GIFTS.size())
		"study":p.education.skill=cycle(d.STUDIES,p.education.skill,v)
		"level":p.education.level=clampi(p.education.level+v,1,4)
		"sons","daughters":
			if v>0 and d.sons+d.daughters>=d.limit():
				note="先选择已婚，年满十九岁可有一个孩子，此后每年多一个，最多六个"
			else:
				d.set(key,maxi(0,int(d.get(key))+v))
		"width":dna.face_w=clampf((roundf(dna.face_w*8)+v)/8.0,0,1)
		"jaw","eye_gap","brow_arch","mouth":dna[key]=posmod(dna[key]+v,3)
		"nose","style":dna[key]=posmod(dna[key]+v,4)
		"brows":dna.brows=1-int(dna.brows)
		"cloth":dna.cloth=posmod(dna.cloth+v,Portrait.CLOTH.size())
		"hair":dna.hair=cycle(Portrait.HAIRS.keys(),dna.hair,v)
		"eyes":dna.eyes=cycle(Portrait.EYES.keys(),dna.eyes,v)
		_:
			if key in Traits.SKILLS:
				p.base_skills[key]=clampi(p.base_skills[key]+v,0,25)


func act(key:String) -> void:
	if closed:
		return
	note=""
	var args:=key.split(":")
	var cmd:=args[0]
	match cmd:
		"back":
			if not review:
				leave()
				return
			review=false
		"ready":
			note=d.check()
			if note=="":
				if not review:
					review=true
				else:
					var res:=d.begin()
					if res.ok:
						var id:=d.p.id
						leave()
						hud.close_county()
						hud.close_person()
						hud.map.set_selected(0)
						hud.play_requested.emit(id)
						if d.role=="camp":
							hud._open_window("campaign",0,{"book":"service","detail":""})
						else:
							hud.map.refresh_colors()
							hud.map.focus(d.w.by_id[d.w.activities.home(d.p)].seat,1.2)
						return
					note=res.text
		"tab":
			page=int(args[1])
			review=false
		"role":d.role=args[1]
		"name":
			d.new_name()
			copy_names()
		"face":d.new_face()
		"sex":d.p.female=args[1]=="f"
		"trait":note=d.toggle(args[1])
		"field":d.field=int(args[1])
		"mark":d.design=int(args[1])
		"metal":d.silver=not d.silver
		"skin":d.p.dna.skin=int(args[1])
		"married":
			if d.sons+d.daughters>0:
				note="请先减少子女人数"
			else:
				d.married=not d.married
		"step":change(args[1],int(args[2]))
	refresh()


func line(x:float,y:float,label:String,font:=22,color:=INK,width:=880.0) -> void:
	Look.text(self,Vector2(x,y),label,font,color,HORIZONTAL_ALIGNMENT_LEFT,width,"sans")


func center(r:Rect2,label:String,font:=24,color:=INK) -> void:
	Look.text_center(self,r,label,font,color)


func button(r:Rect2,key:String,label:String,on:=false,font:=22) -> void:
	Look.plate(self,r,hover==key,on)
	center(r,label,font,EM if on else INK)
	hits.append([r,key])


func step(x:int,y:int,width:int,key:String,label:String,value:String) -> void:
	draw_rect(Rect2(x,y,width,55),ROW)
	line(x+14,y+35,label,21,PALE,width*0.38)
	var b:=x+int(width*0.39)
	for sign_value in [-1,1]:
		var r:=Rect2(b if sign_value==-1 else x+width-49,y+5,44,45)
		var id:="step:"+key+":"+str(sign_value)
		Look.plate(self,r,id==hover)
		var cp:=r.get_center()
		var offset:=Vector2(5*sign_value,0)
		if key in Traits.SKILLS or key in ["age","level","sons","daughters"]:
			draw_line(cp-Vector2(8,0),cp+Vector2(8,0),EM,2)
			if sign_value==1:
				draw_line(cp-Vector2(0,8),cp+Vector2(0,8),EM,2)
		else:
			draw_polyline(PackedVector2Array([cp-offset-Vector2(0,9),cp+offset,cp-offset+Vector2(0,9)]),EM,2.5,true)
		hits.append([r,id])
	center(Rect2(b+51,y,x+width-b-105,55),value,22)


func swatches(x:int,y:int,key:String,colors:Array,selected:int) -> void:
	for i in colors.size():
		var r:=Rect2(x+i*59,y,47,40)
		var id:=key+":"+str(i)
		draw_rect(r,Color(colors[i]))
		draw_rect(r.grow(3),EM if i==selected else (INK if hover==id else Color("433f35")),false,2.5 if i==selected else 1.0)
		if i==selected:
			draw_rect(Rect2(r.position+Vector2(13,46),Vector2(21,3)),EM)
		hits.append([r,id])


func identity() -> void:
	var c:Dictionary=d.w.by_id[d.at]
	line(764,257,c.name+"开局",26,EM)
	line(1060,255,"当地居民信奉"+Rites.rite_name(c.rite)+"，领地沿用原有风俗",19,PALE,590)
	line(766,319,"姓名")
	line(766,392,"家名")
	button(Rect2(1450,284,196,52),"name","按文化取名")
	button(Rect2(1450,357,196,52),"tab:4","设计家徽")
	line(766,467,"性别")
	button(Rect2(924,431,106,50),"sex:m","男",not d.p.female)
	button(Rect2(1041,431,106,50),"sex:f","女",d.p.female)
	step(1185,429,462,"age","年龄",str(d.age)+" 岁")
	step(764,514,883,"culture","所属文化",d.p.culture_name())
	step(764,585,883,"rite","信仰",Rites.rite_name(d.p.rite))
	line(764,700,"起家方式",23,EM)
	button(Rect2(764,723,268,55),"role:camp","带家人扎营",d.role=="camp")
	button(Rect2(1045,723,289,55),"role:lord","接任当地领主",d.role=="lord")
	if d.king!=d.owner:
		button(Rect2(1347,723,300,55),"role:king","接掌君主之位",d.role=="king")
	var old:=d.previous()
	var hint:="带 12 金币和 30 威望，从委托、地方任官或求封起家。"
	if old!=null:
		hint="原领主为%s。%s，直辖 %d 郡。"%[old.name,d.role_title(),d.w.lands_of(old).size()]
	line(766,820,hint,21,PALE,880)


func face() -> void:
	var dna:=d.p.dna
	line(766,261,"肤色",23,EM)
	swatches(868,228,"skin",Portrait.SKINS,dna.skin)
	button(Rect2(1479,221,168,54),"face","重新生成")
	var hairs:=["乌黑","深棕","棕色","栗色","赤红","金色","浅金","银灰"]
	var eyes:=["蓝色","灰色","绿色","榛色","棕色","深褐","栗色"]
	var rows:=[
		["hair","发色",hairs[Portrait.HAIRS.keys().find(dna.hair)]],["eyes","瞳色",eyes[Portrait.EYES.keys().find(dna.eyes)]],
		["width","脸宽",str(roundi(dna.face_w*8)+1)],["jaw","下颌",["圆","方","尖"][dna.jaw]],
		["eye_gap","眼距",["窄","中","宽"][dna.eye_gap]],["nose","鼻形",["直鼻","弯鼻","翘鼻","宽鼻"][dna.nose]],
		["brows","眉形",["细","浓"][dna.brows]],["brow_arch","眉峰",str(dna.brow_arch+1)],
		["mouth","唇形",str(dna.mouth+1)],["style","发式",str(dna.style+1)],
		["cloth","衣色",str(dna.cloth+1)]]
	for i in rows.size():
		step(764+i%2*450,325+i/2*76,430,rows[i][0],rows[i][1],rows[i][2])
	var shade:=Color(Portrait.CLOTH[dna.cloth])
	draw_rect(Rect2(1233,715,46,34),shade)
	line(1296,741,"常服底色",21,PALE)
	line(765,820,"面容可传给子女。服饰随文化和身份变化，冠帽会遮住部分发式。",19,PALE)


func abilities() -> void:
	step(764,228,477,"study","教育方向",Traits.skill_info(d.p.education.skill).name)
	step(1254,228,393,"level","学业",str(d.p.education.level)+" 级")
	line(766,334,"基础本领",23,EM)
	line(1259,334,"计入教育和特质后",20,PALE)
	for i in Traits.SKILLS.size():
		var id:String=Traits.SKILLS[i]
		var y:=361+i*68
		step(764,y,477,id,Traits.skill_info(id).name,str(d.p.base_skills[id]))
		var result:=d.p.skill(id,d.w.today,false)
		Icons.skill_icon(self,id,Vector2(1291,y+27),34)
		draw_rect(Rect2(1330,y+21,214,12),Color("111819"))
		draw_rect(Rect2(1330,y+21,mini(214,result*8),12),Color("95845a") if result<12 else Color("879974"))
		center(Rect2(1554,y,83,55),str(result),25,EM)
	line(765,824,"本领越高，加一点所花的点数越多。配偶的协助在开局后另计。",19,PALE)


func character() -> void:
	var talent:String=d.GIFTS[d.gift]
	step(764,229,883,"gift","天生特质","无" if talent=="" else Traits.get_trait(talent).name)
	line(765,332,"性格    %d / 3"%d.traits.size(),22,EM)
	line(1012,332,"点选性格，再点一次取消",19,PALE)
	var list:Array=Traits.data().personality
	for i in list.size():
		var t:Dictionary=list[i]
		var key:String="trait:"+t.id
		var r:=Rect2(764+i%6*148,357+i/6*62,139,53)
		var selected:bool=t.id in d.traits
		var locked:=not selected and d.allowed_trait(t.id)!=""
		Look.plate(self,r,hover==key,selected)
		center(r,t.name,22,EM if selected else (Color("a29b8d") if locked else INK))
		hits.append([r,key])
	var info:=hover.trim_prefix("trait:") if hover.begins_with("trait:") else talent
	if info!="":
		var t:=Traits.get_trait(info)
		line(765,776,t.name+"    "+t.get("desc",""),20,PALE,881)
		var changes:=[]
		for k in t.get("skills",{}):
			changes.append(("全部" if k=="all" else Traits.skill_info(k).get("name",k))+" %+d"%int(t.skills[k]))
		line(765,817,"    ".join(changes),20,EM)
	else:
		line(765,787,"选择性格前可将鼠标移上去，查看对本领的影响。",20,PALE)


func house() -> void:
	line(765,261,"家徽底色",23,EM)
	swatches(921,228,"field",d.COLORS,d.field)
	button(Rect2(1525,222,122,54),"metal","银纹" if d.silver else "金纹")
	for i in Icons.DESIGNS:
		var r:=Rect2(765+i*99,317,87,118)
		var id:="mark:"+str(i)
		hits.append([r,id])
		Look.plate(self,r,id==hover,i==d.design)
		var ink:=Color(d.COLORS[d.field])
		Icons.arms(self,Rect2(r.position+Vector2(17,12),Vector2(53,64)),i,ink,Icons.charge_color(ink,i+(Icons.DESIGNS if d.silver else 0)))
		center(Rect2(r.position+Vector2(0,79),Vector2(87,33)),d.MARKS[i],18)
	line(766,511,"同行家人",23,EM)
	button(Rect2(988,473,251,56),"married","已有配偶" if d.married else "尚未婚配",d.married)
	line(1284,508,"可设子女 %d 人"%d.limit(),21,PALE,364)
	step(765,572,425,"sons","儿子",str(d.sons))
	step(1216,572,431,"daughters","女儿",str(d.daughters))
	draw_rect(Rect2(764,675,883,149),ROW)
	line(789,716,"子女归入"+d.family,24,EM,816)
	line(789,758,"配偶与子女沿用你的文化和信仰。正式开局后按当地制度继承。",20,INK,816)
	line(789,795,"已婚者从十九岁起每长一岁可多设一个孩子，最多六个。",19,PALE,816)


func summary() -> void:
	line(766,265,"开局核对",29,EM)
	var rows:=[
		["开局",d.role_title()],
		["家族",d.family],
		["出身",d.p.culture_name()+"    "+Rites.rite_name(d.p.rite)],
		["教育",Traits.education_name(d.p.education)],
		["特质","、".join(d.p.traits.map(func(t):return Traits.get_trait(t).name)) if not d.p.traits.is_empty() else "无"],
		["家庭",("配偶一人，儿子 %d 人，女儿 %d 人"%[d.sons,d.daughters]) if d.married else "尚未婚配"],
		["原领主" if d.role!="camp" else "起家", ("%s，交出直辖 %d 郡"%[d.previous().name,d.w.lands_of(d.previous()).size()]) if d.role!="camp" else "12 金币，30 威望"]]
	for i in rows.size():
		var y:=300+i*70
		draw_rect(Rect2(765,y,880,61),ROW)
		line(783,y+39,rows[i][0],21,PALE,151)
		line(981,y+39,rows[i][1],22,INK,635)
	var status:="确认后登记家谱，原有领主仍在任。"
	if d.role!="camp":
		var old:=d.previous()
		status="原主仍在世，婚姻与亲属留在原家族。"
		if d.w.warfare.is_at_war(old.id):
			status+="你会接手正在进行的战争。"
		else:
			status+="本地文化和信仰不变。"
	line(765,836,status,20,PALE)


func portrait() -> void:
	var r:=Rect2(253,153,458,718)
	draw_rect(r,Color("12191a"))
	draw_rect(r,Color("504737"),false,1.5)
	var center_x:=481
	var border:=Color("806d4d")
	for i in 2:
		var radius:=190-i*10
		draw_arc(Vector2(center_x,380),radius,PI,TAU,64,border,2,true)
		for side in [-1,1]:
			var x:int=center_x+side*radius
			draw_line(Vector2(x,380),Vector2(x,632),border,2)
	for i in 63:
		var a:=PI+i*PI/62.0
		draw_circle(Vector2(center_x,380)+Vector2.from_angle(a)*185,1.7,border)
	var field:=Color(d.COLORS[d.field])
	draw_circle(Vector2(center_x,380),177,field.darkened(0.36))
	draw_rect(Rect2(304,380,354,251),field.darkened(0.36))
	for i in 15:
		var x:=313+i*24
		var y:=380-sqrt(177*177-(x-center_x)*(x-center_x))
		draw_rect(Rect2(x,y,5,630-y),Color("090b0c17"))
	draw_texture_rect(tex,Rect2(301,213,360,420),false)
	draw_rect(Rect2(274,629,417,6),border)
	Icons.arms(self,Rect2(581,529,95,115),d.design,field,Icons.charge_color(field,d.mark()))
	center(Rect2(274,657,418,55),d.p.name,33,EM)
	center(Rect2(274,713,418,40),d.family,24)
	center(Rect2(267,767,429,36),"%d 岁    %s"%[d.age,d.p.culture_name()],21,PALE)
	center(Rect2(267,811,429,35),Rites.rite_name(d.p.rite),20,PALE)


func _draw() -> void:
	if d==null or closed:
		return
	hits=[]
	draw_rect(Rect2(0,0,1920,1080),Color("080b0dc4"))
	Look.panel(self,BOX,Color("181e20"))
	Icons.draw(self,"quill",Vector2(280,114),40,EM)
	line(318,127,"自建人物",31,EM)
	line(517,125,"867 年",20,PALE)
	portrait()
	for i in TABS.size():
		var r:=Rect2(764+179*i,153,166,52)
		var id:="tab:"+str(i)
		Look.tab(self,r,i==page and not review,id==hover)
		center(r,TABS[i],23)
		hits.append([r,id])
	if review:
		summary()
	else:
		match page:
			0:identity()
			1:face()
			2:abilities()
			3:character()
			4:house()
	var points:=d.price()
	line(1215,124,"自建点数",19,PALE)
	line(1336,125,"%d / 400"%points,23,EM,161)
	line(1487,124,"超出仍可开局" if points>400 else "建议上限",19,PALE,175)
	draw_line(Vector2(252,897),Vector2(1662,897),Color("62573f"),1.5)
	button(Rect2(254,923,198,57),"back","继续修改" if review else "返回地图")
	if note!="":
		center(Rect2(464,918,884,67),note,20,Look.RED)
	else:
		center(Rect2(469,921,864,59),"可随时返回前一页修改" if review else ("按住 Shift 点击，每次调整五岁" if hover.begins_with("step:age:") else "选定前不会改动本局人物或家谱"),19,PALE)
	button(Rect2(1370,918,279,65),"ready","开始游戏" if review else "核对开局",true,25)
