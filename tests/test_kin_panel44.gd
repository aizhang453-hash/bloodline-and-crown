extends TestCase
var main: Node
var w: World
var h: Hud
var p: Person
var before: String


func before_each() -> void:
	before=SaveGame.dir
	SaveGame.dir=OS.get_temp_dir().path_join("family_ui44_%d" % OS.get_process_id())
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off","local_laws":"on"},7)
	h=main.hud
	w=main.world
	p=w.ruler("mercia")
	h.set_player(p.id)
	w.player=p.id
	h._open_dynasty_window(5)


func after_each() -> void:
	main.free()
	if DirAccess.dir_exists_absolute(SaveGame.dir):
		for file in DirAccess.get_files_at(SaveGame.dir):
			DirAccess.remove_absolute(SaveGame.dir.path_join(file))
	SaveGame.dir=before


func click(label: String) -> bool:
	for i in h.window.rows.size():
		var row: Dictionary=h.window.rows[i]
		if row.name.begins_with(label):
			check(row.ok,str(row.get("why","")))
			h._choose_row(i)
			return true
	check(false,"缺少操作"+label)
	return false


func test_opening_search_and_confirmation() -> void:
	var n:=w.people.size()
	var rng:=w.rng.state
	var next:=w._next_id
	var prev:=w.heir(p.realm,w.today)
	var cost:=p.prestige
	if not click("寻访同宗"):
		return
	var child: Person=h.window.rows[1].person
	var name:=child.name
	check(child.id.begins_with(World.PREVIEW_PREFIX))
	click("返回继嗣")
	click("寻访同宗")
	eq(name,h.window.rows[1].person.name)
	click("立"+name)
	eq(w.people.size(),n)
	eq(w.rng.state,rng)
	eq(w._next_id,next)
	eq(w.heir(p.realm,w.today),prev)
	click("立"+name)
	eq(w.people.size(),n+1)
	var q: Person=w.people[w.lineage.sought[p.id]]
	eq(q.name,name)
	check(w.legal_child(p,q))
	eq(p.prestige,cost-World.FamilyLaw.TRANSFER)
	eq(q.father,"")
	eq(q.mother,"")
	check(not World.FamilyLaw.petition(w,p,false,true).ok)
	click("养亲与生家")
	check(h.window.rows[1].desc.contains("推演人物"))
	h._open_dynasty_window(6)
	check(not h.window.rows.is_empty())


func test_ward_does_not_change_succession() -> void:
	var first:=w.heir(p.realm,w.today)
	p.gold=0
	h._open_dynasty_window(5)
	check(h.window.rows.any(func(row: Dictionary)->bool: return row.name=="收留本地孤儿" and not row.ok))
	p.gold=35
	h._open_dynasty_window(5)
	var funds:=p.gold
	click("收留本地孤儿")
	eq(p.gold,funds)
	click("收留本地孤儿")
	eq(p.gold,funds-World.FamilyLaw.FEE)
	eq(w.heir(p.realm,w.today),first)
	click("养亲与生家")
	check(h.window.rows[1].desc.contains("保留生家"))
