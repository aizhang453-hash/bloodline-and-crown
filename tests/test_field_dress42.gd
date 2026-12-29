extends TestCase
## 实际征兵和解散，核对正在显示的头像、名单缩略图与临时预览。
const View := preload("res://scripts/portrait_view.gd")
var main: Node
var w: World
var wf: Warfare
var hud: Hud
var king: Person
var old_dir: String


func before_each() -> void:
	old_dir = SaveGame.dir
	SaveGame.dir = OS.get_temp_dir().path_join("field_dress42_%d" % OS.get_process_id())
	main = load("res://scenes/main.tscn").instantiate()
	main.allow_quit = false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.play_as("wessex")
	w = main.world
	wf = w.warfare
	hud = main.hud
	king = w.ruler("wessex")


func after_each() -> void:
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for f in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(f))
	SaveGame.dir = old_dir


func _raise_main() -> Dictionary:
	check(wf.raise(king,w.today).ok)
	var a := wf.army_of(king.id)
	a.gather = 0
	eq(a.commander,king.id)
	hud.redraw()
	return a


func _split(a: Dictionary) -> Dictionary:
	var result := wf.split(a)
	check(result.ok,result.text)
	return wf.armies[result.id]


func test_king_in_player_person_and_county_views() -> void:
	check(not hud.in_field(king))
	check(not hud._player_face.painter.armed)
	var a := _raise_main()
	check(hud.in_field(king))
	check(hud._player_face.painter.armed)
	hud.show_county(w.lands_of(king)[0].index)
	check(hud._county_face.painter.armed)
	hud.show_person(king.id)
	check(hud._person_face.painter.armed)
	check(wf.disband(a).ok)
	hud.redraw()
	check(not hud.in_field(king) and not hud._person_face.painter.armed)
	hud.close_person()
	check(not hud._player_face.painter.armed)


func test_detachment_leader_and_standing_down() -> void:
	var a := _raise_main()
	var b := _split(a)
	var q: Person = w.people[b.commander]
	check(q != king)
	# 把他从骑士名单移除，确认单凭分队将领身份就能着甲。
	w.troops.order(king,q,"no")
	check(hud.in_field(q))
	hud.show_person(q.id)
	check(hud._person_face.painter.armed)
	check(wf.merge(a,b).ok)
	hud.redraw()
	check(not hud.in_field(q) and not hud._person_face.painter.armed)
	check(hud.in_field(king))
	check(wf.set_commander(a,q).ok)
	check(hud.in_field(q) and not hud.in_field(king),"领主没随军就不披甲")
	check(wf.disband(a).ok)
	check(not hud.in_field(q))


func test_knight_muster_and_detachment() -> void:
	var choices := w.troops.candidates(king)
	check(choices.size()>=2)
	for q: Person in choices:
		w.troops.order(king,q,"yes")
		check(not hud.in_field(q),"点名但尚未征召")
	var a := _raise_main()
	var b := _split(a)
	eq(w.troops.knights_in(b),[])
	var knight: Person = w.troops.knights_in(a)[0]
	check(hud.in_field(knight))
	# 单独检查分队，避免主力也在场时掩盖它误带骑士的问题。
	wf.armies.erase(a.id)
	check(not hud.in_field(knight))
	check(hud.in_field(w.people[b.commander]))
	wf.armies[a.id] = a
	check(hud.in_field(knight))
	w.troops.order(king,knight,"no")
	check(not hud.in_field(knight),"临时撤下")
	w.troops.order(king,knight,"yes")
	check(hud.in_field(knight))
	check(wf.disband(b).ok)
	check(not hud.in_field(knight),"骑士还在名单上，已经解散")


func test_temporary_armor_view_never_changes_person() -> void:
	var view := View.new()
	hud.add_child(view)
	view.size = Vector2(240,280)
	var dna := king.dna.duplicate(true)
	view.show_person(king,w.today)
	view.advance(14)
	var civilian := view.frame.get_data()
	view.show_person(king,w.today,true)
	view.advance(14)
	check(view.painter.armed and view.frame.get_data()!=civilian)
	check(not hud.in_field(king) and not king.looks(w.today).has("armed"))
	check(not king.to_save().has("armed"))
	view.show_person(king,w.today)
	view.advance(14)
	check(not view.painter.armed and view.frame.get_data()==civilian)
	eq(king.dna,dna)


func test_culture_change_keeps_dna_refreshes_dress() -> void:
	var dna := king.dna.duplicate(true)
	var a := _raise_main()
	var old := hud.face(king)
	king.prestige = 10000
	var result := w.cultures.adopt(king,"han",w.today,[])
	check(result.ok,result.text)
	hud.redraw()
	eq(king.dna,dna)
	eq(hud._player_face.painter.folk,"han")
	check(hud._player_face.painter.armed)
	check(hud.face(king)!=old)
	check(wf.disband(a).ok)
	hud.redraw()
	check(not hud._player_face.painter.armed)
	eq(hud._player_face.painter.folk,"han")
	eq(king.dna,dna)


func test_popup_and_miniature_armor_cache() -> void:
	var plain := hud.face(king)
	var a := _raise_main()
	var field := hud.face(king)
	check(plain!=field)
	hud._window_face(Vector2.ZERO,king)
	eq(hud._window_faces.back().texture,field)
	hud._popup_portrait(king,Vector2.ZERO)
	check(hud._popup_faces.back().painter.armed)
	var n := hud._faces.size()
	var preview := Person.from_save(king.to_save().duplicate(true))
	preview.id = World.PREVIEW_PREFIX+"candidate"
	check(not hud.in_field(preview))
	check(hud.face(preview)!=field)
	eq(hud._faces.size(),n)
	check(wf.disband(a).ok)
	hud.redraw()
	eq(hud.face(king),plain)
	hud._popup_portrait(king,Vector2.ZERO)
	check(not hud._popup_faces.back().painter.armed)
