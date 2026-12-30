extends TestCase

var w: World
var h: Person
var g: HouseService


func _world(rid: String="wessex",regions: Array=[],version: int=0) -> void:
	w=World.load_867(7,{"wars":"off"},false,regions,version)
	g=w.service
	h=w.ruler(rid)
	w.player=h.id
	h.gold=200
	h.prestige=200


func _child(p: Person,age:=18) -> Person:
	var q:=w.make_noble(p.culture,false,age,w.today)
	q.father=p.id
	q.house=p.house
	w._register(q)
	return q


func _restore() -> void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	g=w.service
	h=w.me()


func test_school_uses_local_tradition_in_all_four_regions() -> void:
	_world("tang",RegionAtlas.CURRENT,1)
	for c in w.counties:
		check(g.studies.COURSES.has(c.folk),c.name)
	for id in Cultures.LocalLore.LINES:
		check(g.studies.COURSES.has(id),id)
	eq(g.studies.course(w.by_id.hampshire),["郡庭判例","stewardship"])
	eq(g.studies.course(w.by_id.gwent),["吟游与答辩","diplomacy"])
	eq(g.studies.course(w.by_id.samarra),["译注与算学","learning"])
	eq(g.studies.course(w.by_id.nishapur),["诗文与书札","diplomacy"])
	eq(g.studies.course(w.by_id.yengi),["转场与骑射","martial"])
	eq(g.studies.course(w.by_id.suyab),["绿洲商账","stewardship"])
	eq(g.studies.course(w.by_id.changan),["经义与策论","learning"])
	eq(g.studies.course(w.by_id.heian),["和歌与仪礼","diplomacy"])
	eq(g.studies.course(w.by_id.harihara),["水利与田赋","stewardship"])
	w.by_id.changan.folk="yamato"
	eq(g.studies.course(w.by_id.changan)[0],"和歌与仪礼")


func test_own_training_once_per_subject() -> void:
	_world()
	var x:=g.studies.offer(h,h,"hampshire")
	var skill:=h.skill(x.skill,w.today)
	check(g.studies.enroll(h,h,x.at,x.subject).ok)
	check(not g.studies.enroll(h,h,x.at,x.subject).ok)
	eq(h.gold,188)
	eq(h.journey.kind,"study")
	w.today+=179
	g.monthly()
	check(g.s.classes.has(h.id))
	w.today+=1
	var ev:=[]
	g.monthly(ev)
	eq(ev.size(),1)
	eq(g.s.merit[h.id],10)
	eq(h.skill(x.skill,w.today),skill+1)
	check(h.journey.is_empty())
	check(not g.studies.enroll(h,h,x.at,x.subject).ok)
	_restore()
	eq(g.s.diplomas[h.id].stewardship.subject,"郡庭判例")
	eq(g.s.merit[h.id],10)


func test_adult_travel_save_school_and_return() -> void:
	_world()
	var q:=_child(h)
	var pid:=q.id
	var x:=g.studies.offer(h,q,"gwent")
	var days:=0
	eq(x.span,210)
	check(g.studies.enroll(h,q,x.at,x.subject).ok)
	check(not g.candidates(h).has(q))
	_restore()
	q=w.living[pid]
	check(w.activities.roads.has(q.id))
	while not q.journey.path.is_empty() and days<100:
		w.today+=1
		days+=1
		w.activities.daily(w.today,[])
	eq(q.journey.at,"gwent")
	eq(g.s.classes[pid].start,w.today)
	check(not q.journey.back)
	_restore()
	q=w.living[pid]
	w.today+=210
	g.monthly()
	eq(g.s.diplomas[pid].diplomacy.subject,x.subject)
	eq(g.s.merit[pid],10)
	check(q.journey.back)
	check(q.memories.any(func(m:Dictionary)->bool:return m.text=="授业之恩"))
	for i in 100:
		w.today+=1
		w.activities.daily(w.today,[])
	check(q.journey.is_empty())
	check(g.candidates(h).has(q))


func test_ineligible_student_and_insufficient_funds() -> void:
	_world()
	var q:=_child(h,15)
	check(not g.studies.enroll(h,q,"hampshire","郡庭判例").ok)
	q.birth_day-=365
	q.prisoner_of="prison"
	check(not g.studies.enroll(h,q,"hampshire","郡庭判例").ok)
	q.prisoner_of=""
	q.hostage_of="some"
	check(not g.studies.enroll(h,q,"hampshire","郡庭判例").ok)
	q.hostage_of=""
	eq(h.gold,200)
	h.gold=11
	check(not g.studies.enroll(h,q,"hampshire","郡庭判例").ok)
	eq(h.gold,11)
	h.gold=100
	check(not g.studies.enroll(h,w.ruler("mercia"),"hampshire","郡庭判例").ok)
	check(not g.studies.enroll(h,q,"hampshire","吟游与答辩").ok)
	check(not g.studies.enroll(h,q,"missing","郡庭判例").ok)
	eq(h.gold,100)


func test_abandoned_and_interrupted_classes() -> void:
	_world()
	check(g.studies.enroll(h,h,"hampshire","郡庭判例").ok)
	check(g.studies.withdraw(h,h).ok)
	check(not g.studies.withdraw(h,h).ok)
	eq(h.gold,188)
	check(h.journey.is_empty())
	check(g.studies.enroll(h,h,"hampshire","郡庭判例").ok)
	w.warfare.sieges.hampshire={}
	w.today+=180
	g.monthly()
	check(h.journey.is_empty())
	check(g.s.diplomas.is_empty())
	eq(h.gold,176)
	check(not g.studies.enroll(h,h,"hampshire","郡庭判例").ok)


func test_manor_improvements_are_shared_and_distinct() -> void:
	_world()
	var q:=_child(h)
	var old:=g.studies.offer(h,q,"gwent")
	check(not g.construct(h,"library").ok)
	check(g.estate(h).ok)
	check(g.construct(h,"library").ok)
	eq(g.studies.offer(h,q,"gwent").span,old.span-30)
	check(not g.construct(h,"stud").ok)
	check(g.estate(h).ok)
	check(not g.construct(h,"library").ok)
	check(g.construct(h,"stud").ok)
	eq(g.studies.offer(h,q,"gwent").fee,maxi(12,old.fee-4))
	check(g.estate(h).ok)
	check(g.construct(h,"guest").ok)
	eq(h.gold,104)
	var pid:=q.id
	_restore()
	q=w.living[pid]
	check(g.has_wing(q,"library"))
	check(g.has_wing(q,"stud"))
	check(g.has_wing(q,"guest"))
	check(not g.has_wing(w.ruler("mercia"),"guest"))


func test_old_manor_keeps_levels_and_can_build() -> void:
	_world()
	g.s.houses[h.house]=3
	var data:=w.to_save()
	for key in ["classes","diplomas","wings","petitions"]:
		data.service.erase(key)
	for key in ["cohorts","disciples","named","deeds"]:
		data.orient.erase(key)
	w=World.from_save(JSON.parse_string(JSON.stringify(data,"",false,true)))
	h=w.me()
	g=w.service
	eq(g.estate_score(h),3)
	check(g.construct(h,"library").ok)
	check(g.s.classes.is_empty())
	check(w.orient.s.cohorts.is_empty())


func test_petition_open_selection_prevents_double_appointments() -> void:
	_world()
	check(g.reform(h).ok)
	var at:=g.opening(h)
	var rank:=g.contest(h,at)
	var winner:String=rank[0].who
	check(not g.compete(h,at,null,rank[-1].who).ok)
	check(g.compete(h,at,null,winner).ok)
	eq(g.post(w.people[winner]),at)
	check(not g.compete(h,at,null,winner).ok)
	var other:=g.opening(h)
	check(g.contest(h,other).all(func(x: Dictionary)->bool:return x.who!=winner))
	eq(h.prestige,125)


func test_kin_petition_bonus_and_reuse_limit() -> void:
	_world()
	check(g.reform(h).ok)
	var q:=_child(h)
	q.base_skills.stewardship=40
	var at:=g.opening(h)
	var first: Dictionary=g.contest(h,at,q)[0]
	eq(first.who,q.id)
	eq(first.bonus,3)
	check(g.estate(h).ok)
	check(g.construct(h,"guest").ok)
	eq(g.contest(h,at,q)[0].bonus,5)
	check(g.compete(h,at,q,q.id).ok)
	eq(h.prestige,110)
	var other:=_child(h,19)
	check(not g.contest_problem(h,g.opening(h),other).is_empty())
	w.today+=365
	eq(g.contest_problem(h,g.opening(h),other),"")


func test_losing_petition_spends_prestige_without_stealing_post() -> void:
	_world()
	check(g.reform(h).ok)
	var q:=_child(h)
	g.s.merit[g.candidates(h)[0].id]=500
	var at:=g.opening(h)
	var rank:=g.contest(h,at,q)
	var winner:String=rank[0].who
	check(winner!=q.id)
	check(g.compete(h,at,q,winner).ok)
	eq(g.post(q),"")
	eq(g.post(w.people[winner]),at)
	eq(h.prestige,110)


func test_vassal_may_stand_in_person_and_cannot_pick_others() -> void:
	_world()
	check(g.reform(h).ok)
	var q:Person=g.candidates(h).filter(func(p:Person)->bool:return w.is_landed(p))[0]
	w.player=q.id
	q.prestige=200
	q.base_skills.stewardship=50
	var at:=g.opening(q)
	eq(g.contest_problem(q,at,q),"")
	check(not g.compete(q,at,null,q.id).ok)
	check(g.compete(q,at,q,q.id).ok)
	eq(g.post(q),at)
	eq(g.s.seats[at].realm,h.realm)


func test_post_does_not_pass_to_child_but_manor_does() -> void:
	_world()
	check(g.reform(h).ok)
	var q:=_child(h)
	var child:=_child(q,2)
	check(not g.construct(h,"guest").ok)
	check(g.estate(h).ok)
	check(g.construct(h,"guest").ok)
	check(g.appoint(h,"hampshire",q).ok)
	w.kill(q,w.today,[],"病故")
	check(not g.s.seats.has("hampshire"))
	eq(g.post(child),"")
	check(g.has_wing(child,"guest"))


func test_exam_peers_in_office_and_teacher() -> void:
	_world("tang",RegionAtlas.CURRENT)
	var a:=w.orient
	check(a.examine(h).ok)
	var list:=a.ranking()
	var q:Person=list[0]
	var other:Person=list[1]
	eq(a.s.cohorts[q.id].peers.size(),2)
	check(a.s.cohorts[q.id].peers.has(other.id))
	check(not a.take_pupil(h,list[3]).ok)
	check(a.take_pupil(h,q).ok)
	check(not a.take_pupil(h,other).ok)
	eq(h.prestige,185)
	eq(a.support(q)["师门"],1)
	eq(a.support(q)["同年"],0)
	check(g.appoint(h,"youzhou",other).ok)
	eq(a.support(q)["同年"],1)
	eq(g.score(q,"youzhou"),g.ability(q)+2)
	eq(g.score(q,"samarra"),g.ability(q))
	_restore()
	eq(w.orient.support(w.living[q.id])["同年"],1)
	check(not w.orient.take_pupil(h,w.living[list[2].id]).ok)


func test_adviser_and_engineering_aid_younger_house() -> void:
	_world("tang",RegionAtlas.CURRENT)
	var a:=w.orient
	var child:=_child(h,18)
	var elder:=_child(h,24)
	var before:=g.score(child,"youzhou")
	check(g.appoint(h,"yangzhou",elder).ok)
	check(a.build(h,"changan").ok)
	eq(g.score(child,"youzhou"),before+1)
	eq(a.family_credit(elder),0)
	eq(g.s.merit[elder.id],5)
	for i in 3:
		w.today+=365
		g.monthly()
	eq(g.post(elder),"")
	eq(g.score(child,"youzhou"),before+3)
	eq(g.post(child),"")
	eq(a.family_credit(h),0)
	_restore()
	eq(w.orient.family_credit(w.living[child.id]),3)


func test_teacher_house_benefits_only_while_pupil_serves() -> void:
	_world("tang",RegionAtlas.CURRENT)
	var a:=w.orient
	var child:=_child(h)
	check(a.examine(h).ok)
	var q:Person=a.ranking()[0]
	check(a.take_pupil(h,q).ok)
	eq(a.support(child)["师门"],0)
	check(g.appoint(h,"youzhou",q).ok)
	eq(a.support(child)["师门"],1)
	q.prisoner_of="some"
	g.monthly()
	eq(a.support(child)["师门"],0)


func test_no_provincial_posts_without_an_administrative_court() -> void:
	_world("oguz",RegionAtlas.CURRENT)
	check(g.contest(h,"yengi").is_empty())
	eq(g.opening(h),"")
	check(not g.compete(h,"yengi",null,h.id).ok)
	check(not w.orient.examine(h).ok)
	check(g.studies.enroll(h,h,"yengi","转场与骑射").ok)


const Play:=preload("res://tests/test_play.gd")


func _play(rid:String) -> Play:
	var t:=Play.new()
	t.before_each()
	t.main.play_as(rid)
	w=t.world
	h=t.hud.me()
	g=w.service
	h.gold=200
	h.prestige=200
	t.hud._open_window("campaign",0,{"book":"service","detail":""})
	return t


func test_ui_organise_study_and_recall() -> void:
	var t:=_play("wessex")
	check(t.tap("出门进修"))
	eq(t.hud.window.tab,4)
	check(t.tap("阿尔弗雷德"))
	check(t.tap(w.by_id.gwent.name))
	check(not g.s.classes.has("alfred"))
	check(t.tap(w.by_id.gwent.name))
	check(g.s.classes.has("alfred"))
	has_text(t.hud._journey_line(w.people.alfred),"进修")
	check(t.tap("中止进修"))
	check(t.tap("中止进修"))
	check(not g.s.classes.has("alfred"))
	t.after_each()


func test_ui_renovate_then_install_governor() -> void:
	var t:=_play("tang")
	var before:Dictionary=g.s.seats.duplicate(true)
	check(t.tap("家族庄园"))
	check(t.tap("扩建庄园"))
	check(t.tap("添建藏书楼"))
	check(t.tap("添建藏书楼"))
	check(g.has_wing(h,"library"))
	check(t.tap("荐官评议"))
	check(t.tap("公开择优"))
	check(t.tap("议定由"))
	check(t.tap("议定由"))
	eq(g.s.seats.size(),before.size()+1)
	for at in g.s.seats:
		if before.has(at):
			eq(g.s.seats[at],before[at])
		else:
			eq(g.s.seats[at].realm,"tang")
	t.after_each()


func test_ui_receive_pupil() -> void:
	var t:=_play("tang")
	t.hud._open_window("campaign",1,{"book":"orient","detail":""})
	check(t.tap("开科取士"))
	check(t.tap("同年与门生"))
	check(t.tap("收"))
	check(t.tap("收"))
	eq(w.orient.s.disciples.size(),1)
	check(t.tap("本家荐官"))
	eq(t.hud.window.tab,5)
	t.after_each()
