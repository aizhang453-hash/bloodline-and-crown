extends TestCase
var main:Node
var h:Hud
var w:World
var k:Person
var n:Person
var r:Person
var p:Person
var q:Person
var z:Person


func before_each() -> void:
	main=load("res://scenes/main.tscn").instantiate()
	main.allow_quit=false
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game({"wars":"off"},7)
	main.close_panel()
	main.clock.paused=true
	w=main.world
	h=main.hud
	var j:=w.orient.jp
	k=j.throne()
	n=j.insei.heir(k)
	k.birth_day=w.today-50*GameDate.YEAR_DAYS
	n.birth_day=w.today-27*GameDate.YEAR_DAYS
	n.court="r:"+j.REALM
	r=j.historical("trial_prince","朝成",846,false,"diplomacy","试玩中的皇子",k.id,k.house)
	r.remember(k.id,"争储",-65,w.today+8*GameDate.YEAR_DAYS)
	p=w.living[w.by_id.yamato_p.lord]
	q=w.living[w.by_id.izu.lord]
	z=w.living[w.by_id.sagami.lord]
	j.s.right=45
	j.s.unrest=58
	for m:Person in [p,q,z,k,n,r]:
		m.gold=80
		m.prestige=210


func after_each() -> void:
	main.free()


func view(person:Person) -> void:
	h.set_player(person.id)
	h._open_window("campaign",0,{"book":"japan","detail":""})
	choose("两朝议事")


func choose(label:String,confirm:=false) -> void:
	for i in h.window.rows.size():
		var row:Dictionary=h.window.rows[i]
		if row.ok and row.name.contains(label):
			h.window.page=int(i/h._win_rows())
			h._choose_row(i)
			if confirm:
				eq(h.window.armed,i)
				h._choose_row(i)
			return
	check(false,"缺少可用操作"+label+"  "+str(h.window.rows.map(func(row):return row.name)))


func assemble() -> void:
	view(p)
	choose("商议拥立")
	choose("奉朝成为主")
	choose("在大和发檄文",true)
	view(q)
	choose("支持行朝",true)
	check(w.orient.jp.dual.divided())


func sign_accord() -> void:
	assemble()
	view(p)
	choose("遣使议和")
	choose("约定下次传位",true)
	view(k)
	choose("使者求见")
	choose("签下和议",true)
	eq(w.orient.jp.dual.state().phase,"pact")
	eq(w.orient.jp.insei.heir(k),n)


func test_rival_succeeds_after_kyoto_designates() -> void:
	sign_accord()
	choose("立朝成为皇嗣",true)
	eq(w.orient.jp.insei.heir(k),r)
	choose("回到朝廷")
	choose("让位与院政")
	choose("商议让位")
	choose("让位后扮演新天皇",true)
	eq(h.me(),r)
	eq(w.me(),r)
	eq(w.orient.jp.dual.state().phase,"kept")


func test_break_word_and_raise_again() -> void:
	sign_accord()
	choose("明令废约",true)
	eq(w.orient.jp.insei.heir(k),n)
	view(q)
	choose("商议拥立")
	choose("奉朝成为主")
	choose("在伊豆发檄文",true)
	eq(w.orient.jp.dual.state().at,"izu")
	eq(w.orient.jp.dual.state().phase,"call")


func test_moving_and_stipend() -> void:
	assemble()
	view(p)
	choose("迁移行朝")
	choose("迁往伊豆",true)
	eq(w.orient.jp.dual.state().at,"izu")
	view(k)
	choose("遣使议和")
	choose("给付归京费",true)
	view(p)
	choose("使者求见")
	choose("签下和议",true)
	eq(w.orient.jp.dual.state().phase,"peace")
	eq(w.orient.jp.insei.heir(k),n)
	eq(k.gold,64)


func test_revoking_after_designation_refreshes_preview() -> void:
	sign_accord()
	check(h.popup.is_empty())
	choose("立朝成为皇嗣",true)
	eq(w.orient.jp.insei.heir(k),r)
	choose("明令废约",true)
	eq(w.orient.jp.dual.state().phase,"broken")
	eq(w.orient.jp.insei.heir(k),n)


func historical_choice(u:Person,id:String) -> Dictionary:
	h.set_player(u.id)
	var ev:=[]
	w.chronicle._episode(w,World.Chronicle.by_id[id],w.today,ev)
	main.handle_events(ev)
	eq(h.popup.get("kind",""),"story")
	return h.popup.story.ctx.entry


func test_closed_history_windows_do_not_make_commitments() -> void:
	var d:=w.orient.jp.dual
	var letter:=historical_choice(p,"jp_yoshino")
	h.close_popup()
	check(not d.opened())
	eq(p.gold,80)
	check(not letter.get("pending",false))
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	check(d.change_side(q,d.state().id,"hill",[]).ok)
	var offer:=historical_choice(k,"rh_1392_heian")
	h.close_popup()
	eq(k.gold,80)
	check(d.state().offer.is_empty())
	check(not offer.get("pending",false))


func test_historical_abdication_switches_the_actual_player() -> void:
	var e:=historical_choice(k,"rh_1086_heian")
	eq(e.options[2].key,"heir")
	h._pick_story(2)
	eq(w.me(),n)
	eq(h.me(),n)
	eq(w.orient.jp.throne(),n)
	check(w.orient.jp.insei.prior(k))
