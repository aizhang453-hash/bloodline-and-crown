extends TestCase
const D:=preload("res://scripts/founder_draft.gd")
const Book:=preload("res://scripts/chronicle.gd")
const Honor:=preload("res://scripts/history_surname.gd")
const EVENT:="rh_870_yunzhou"
var w:World
var p:Person
var k:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	p=w.people[w.by_id.yunzhou.lord]
	k=w.ruler("tang")
	p.base_skills.martial=16
	k.prestige=100
	w.player=w.ruler("wessex").id
	k.remember(p.id,"协力",60,w.today+5000,true)
	p.remember(k.id,"协力",60,w.today+5000,true)


func trigger() -> Dictionary:
	w.today=Book.by_id[EVENT].at
	var ev:=[]
	w.chronicle.on_day(w,w.today,ev)
	w.chronicle.on_day(w,w.today,ev)
	for e in ev:
		if e.type=="chronicle" and e.entry.id==EVENT:
			return e.entry
	return {}


func answer(e:Dictionary,key:String) -> String:
	var ctx:={"entry":e,"me":w.me(),"w":w,"events":[],"day":e.day}
	return Book.respond(ctx,key)


func test_emperor_can_decline() -> void:
	w.player=k.id
	var former:=w.house_name(p.house)
	var e:=trigger()
	eq(e.get("decision_by",""),k.id)
	check(e.get("pending",false))
	check(answer(e,"wait")!="")
	eq(answer(e,"proceed"),"")
	eq(k.prestige,100)
	eq(w.house_name(p.house),former)


func test_automatic_bestowal_retains_bloodline() -> void:
	var surname:=p.house
	var former:=w.house_name(surname)
	var e:=trigger()
	check(e.get("choice","")!="",str(w.chronicle.reports.get(EVENT,"")))
	eq(w.house_name(surname),"云州李氏")
	eq(w.houses[surname].bestowal.former,former)
	eq(p.house,surname)
	check(not w.dynasties.same(p.house,k.house))
	eq(k.prestige,80)
	check(not Honor.grant(w,k,p,"yunzhou",[]).ok)
	eq(k.prestige,80)
	eq(w.warfare.wars.size(),0)


func test_founder_can_keep_original_name() -> void:
	w.player=""
	var d:=D.new(w,"yunzhou")
	d.p.base_skills.martial=15
	d.family="云中赵氏"
	d.role="lord"
	check(d.begin().ok)
	w.player=d.p.id
	var e:=trigger()
	check(e.get("pending",false))
	eq(e.decision_by,w.player)
	check(answer(e,"wait")!="")
	eq(k.prestige,100)
	eq(w.house_name(d.p.house),"云中赵氏")


func test_waiting_recipient_and_confirmed_grant_survive_load() -> void:
	w.player=p.id
	check(trigger().get("pending",false))
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var ev:=[]
	w.chronicle.resume_pending(w,ev)
	eq(ev.size(),1)
	var story:=Book.story(w,ev[0])
	check(story.options[1].label=="接受赐姓")
	check(w.story.choose(story,1)!="")
	eq(w.house_name(w.me().house),"云州李氏")
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(w.house_name(w.me().house),"云州李氏")
	eq(w.ruler("tang").prestige,80)
	ev=[]
	w.chronicle.resume_pending(w,ev)
	eq(ev.size(),0)


func test_no_authority_no_grant() -> void:
	k.prestige=19
	check(trigger().is_empty())
	check(w.chronicle.reports.has(EVENT))
	eq(k.prestige,19)
	check(not w.houses[p.house].has("bestowal"))


func test_free_timeline_still_allows_personal_request() -> void:
	w.rules.timeline="free"
	w.player=p.id
	check(trigger().is_empty())
	check(not w.chronicle.reports.has(EVENT))
	var at:=Honor.place(w,p)
	var res:=Honor.submit([],w,p,k,p,at)
	check(res.ok,res.text)
	eq(w.house_name(p.house),w.by_id[at].name+"李氏")
	eq(k.prestige,80)


func test_no_grant_to_replaced_commander() -> void:
	w.player=k.id
	var e:=trigger()
	w._set_lord(w.by_id.yunzhou,k)
	check(answer(e,"proceed")!="")
	eq(k.prestige,100)
	check(not w.houses[p.house].has("bestowal"))
