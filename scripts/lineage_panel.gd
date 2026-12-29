extends RefCounted
## 有合法继承人时，玩家可以选择另一位同王朝的族人。改玩不会重新分配家产。
const BOX := Rect2(439,152,1042,776)
const PER_PAGE := 6
const PREVIOUS := Rect2(475,833,159,56)
const NEXT := Rect2(1286,833,159,56)
const KEEP := Rect2(745,833,430,56)


static func inset(count: int) -> int:
	return 163 if count < 3 else (82 if count < 5 else 0)


static func rect(i: int, count: int) -> Rect2:
	var x := 722 if count == 1 else 475+(i%2)*495
	return Rect2(x,322+inset(count)+floori(i/2.0)*163,475,148)


static func keep_rect(count: int) -> Rect2:
	return Rect2(KEEP.position-Vector2(0,inset(count)),KEEP.size)


static func available(ui: Hud, event: Dictionary) -> bool:
	var pending: Dictionary = ui.world.lineage.get("choice",{})
	return not pending.is_empty() and pending.dead == event.dead and pending.heir == ui.player_id and event.get("heir","") == ui.player_id


static func resume(ui: Hud) -> void:
	var state: Dictionary = ui.world.lineage.get("choice",{})
	if state.is_empty() or not ui.popup.is_empty() or ui.world.finished():
		return
	var candidates := HeirPaths.options(ui.world)
	if candidates.is_empty():
		HeirPaths.finish(ui.world)
		return
	ui.clock.paused = true
	ui.show_popup({"kind":"lineage","list":candidates,"page":0,"armed":""})


static func bind_page(ui: Hud) -> void:
	var pop := ui.popup
	var start: int = pop.page * PER_PAGE
	for i in mini(PER_PAGE,pop.list.size()-start):
		var item: Dictionary = pop.list[start+i]
		var q: Person = ui.world.people[item.id]
		ui._spot(rect(i,pop.list.size()),"改玩%s，保留此人已有的财产和身份。再点一次确认。" % q.name,choose.bind(ui,q.id),ui._popup_spots)
	if start > 0:
		ui._spot(PREVIOUS,"上一页",page.bind(ui,-1),ui._popup_spots)
	if start+PER_PAGE < pop.list.size():
		ui._spot(NEXT,"下一页",page.bind(ui,1),ui._popup_spots)
	ui._spot(keep_rect(pop.list.size()),"按原继承结果继续",ui.close_popup,ui._popup_spots)


static func page(ui: Hud, step: int) -> void:
	var pop := ui.popup
	pop.page += step
	pop.armed = ""
	ui._clear_popup()
	ui.show_popup(pop)


static func choose(ui: Hud, id: String) -> void:
	if ui.popup.get("armed","") != id:
		ui.popup.armed = id
		ui.redraw()
		return
	var outcome := HeirPaths.follow(ui.world,id)
	if not outcome.ok:
		ui.toast(outcome.text)
		return
	ui.close_person()
	ui.close_county()
	ui.map.set_selected(0)
	ui.map.selected_army = -1
	ui.set_player(id)
	ui.map.refresh_colors()
	ui.map.focus(ui.world.by_id[outcome.at].seat,1.0)
	ui.close_popup()
	if not ui.world.service.camp(ui.me()).is_empty():
		ui._open_window("campaign",0,{"book":"service","detail":""})
	else:
		ui.show_person(id)
	ui.toast(outcome.text)


static func draw(canvas,ui: Hud) -> void:
	var pop := ui.popup
	var w := ui.world
	var state: Dictionary = w.lineage.choice
	var dead: Person = w.people[state.dead]
	var shift := inset(pop.list.size())
	Look.panel(canvas,Rect2(BOX.position+Vector2(0,shift),BOX.size-Vector2(0,shift*2)),Color("191e20"))
	var n := ceili(pop.list.size()/float(PER_PAGE))
	var caption := "选择接下来扮演的族人"
	if n > 1:
		caption += "    %d / %d" % [int(pop.page)+1,n]
	Look.text_center(canvas,Rect2(455,172+shift,1010,54),caption,32,Look.GOLD)
	Look.text_center(canvas,Rect2(462,233+shift,996,38),"%s的家业已按继承法分配，改玩其他族人不会改变结果。" % dead.name,20,Look.TEXT,"sans")
	Look.text_center(canvas,Rect2(462,271+shift,996,33),"有地的子孙保留领地，无地的成年族人可在家乡扎营。",17,Look.TEXT_DIM,"sans")
	var start: int = pop.page * PER_PAGE
	for i in mini(PER_PAGE,pop.list.size()-start):
		var item: Dictionary = pop.list[start+i]
		var q: Person = w.people[item.id]
		var box := rect(i,pop.list.size())
		var a := box.position
		var on: bool = pop.armed == q.id
		var hot: bool = canvas.hot(box)
		canvas.draw_rect(box,Color("3d3627") if on else (Color("323b39") if hot else Color("23292b")))
		canvas.draw_rect(box,Look.GOLD if on or hot else Color("5e5848"),false,2.0)
		var frame := Rect2(a+Vector2(16,16),Vector2(100,116))
		canvas.draw_texture_rect(ui.face(q),frame,false)
		canvas.draw_rect(frame,Look.GOLD_DIM,false,2.0)
		var rel := w.relation(dead,q)
		var tag: String = "偏爱    " if item.favourite else ""
		Look.text(canvas,a+Vector2(133,36),tag+q.name,22,Look.GOLD if item.favourite else Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,330,"sans")
		Look.text(canvas,a+Vector2(133,66),"%s    %d 岁    %s" % [rel if rel != "" else "族人",q.age(w.today),w.house_name(q.house)],17,Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,330,"sans")
		var place: String = w.by_id[item.at].name
		Look.text(canvas,a+Vector2(133,96),place+"    "+HeirPaths.path_title(w,q),18,Look.TEXT,HORIZONTAL_ALIGNMENT_LEFT,330,"sans")
		Look.text(canvas,a+Vector2(133,126),"再点一次，改玩此人" if on else "%d 金币    %d 威望" % [int(q.gold),int(q.prestige)],17,Look.GOLD if on else Look.TEXT_DIM,HORIZONTAL_ALIGNMENT_LEFT,330,"sans")
	if start > 0:
		canvas._wide_button(PREVIOUS,"上一页",false)
	if start+PER_PAGE < pop.list.size():
		canvas._wide_button(NEXT,"下一页",false)
	canvas._wide_button(keep_rect(pop.list.size()),"继续扮演"+ui.me().name,true)
