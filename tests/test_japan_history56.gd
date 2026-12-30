extends TestCase
const YEAR:=GameDate.YEAR_DAYS
var w:World
var k:Person
var n:Person
var r:Person
var p:Person
var q:Person
var z:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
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
	w.player=k.id


func raise_court() -> Dictionary:
	var d:=w.orient.jp.dual
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	var a:=d.state()
	check(d.change_side(q,a.id,"hill",[]).ok)
	check(d.divided())
	return a

const Book:=preload("res://scripts/chronicle.gd")


func abroad() -> void:
	w.player=w.ruler("wessex").id


func scene(uid:String) -> Dictionary:
	var events:=[]
	w.chronicle._episode(w,Book.by_id[uid],w.today,events)
	for e in events:
		if e.type=="chronicle" and e.entry.id==uid:
			return e
	return {}


# 让预设人物在相应史实年份作决定，不模拟数百年的出生和死亡。
func stage(uid:String) -> void:
	var at:=int(Book.by_id[uid].at)
	for u:Person in w.living.values():
		u.birth_day+=at-w.today
	w.today=at


func dated(uid:String) -> Array:
	var events:=[]
	w.chronicle.on_day(w,w.today,events)
	return events.filter(func(e):return e.type=="chronicle" and e.entry.id==uid)


func test_yoshino_abroad_rallies_without_annual_ai() -> void:
	abroad()
	stage("jp_yoshino")
	var j:=w.orient.jp
	j.s.unrest=48
	p.remember(k.id,"失望",-70,w.today+YEAR)
	q.remember(r.id,"支持",85,w.today+YEAR)
	var total:=w.warfare.wars.size()
	var d:=j.dual
	d.year([])
	check(not d.opened())
	var ev:=dated("jp_yoshino")
	eq(ev.size(),1)
	eq(ev[0].local,"")
	eq(ev[0].entry.jp_actor,p.id)
	has_text(ev[0].entry.choice,"发檄文")
	var a:=d.state()
	eq(a.phase,"call")
	eq(a.at,"yamato_p")
	eq(a.fund,9)
	eq(a.letters.size(),1)
	eq(d.members("hill").size(),1)
	eq(p.gold,68)
	eq(p.prestige,170)
	check(dated("jp_yoshino").is_empty())
	w.today+=30
	d.monthly([])
	check(d.divided())
	eq(w.warfare.wars.size(),total)
	eq(w.me(),w.ruler("wessex"))


func test_host_can_decline_after_reload_and_cannot_be_impersonated() -> void:
	w.player=p.id
	var e:=scene("jp_yoshino")
	check(e.entry.pending)
	var f:Dictionary=Book.story(w,e).ctx
	f.me=q
	eq(Book.respond(f,"raise"),"")
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var events:=[]
	back.chronicle.resume_pending(back,events)
	eq(events.size(),1)
	var ctx:Dictionary=Book.story(back,events[0]).ctx
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"raise"),"")
	eq(back.me().gold,80)
	check(back.orient.jp.dual.state().is_empty())


func test_yoshino_costs_and_deadline_are_real() -> void:
	w.player=p.id
	var d:=w.orient.jp.dual
	var e:=scene("jp_yoshino")
	var ctx:Dictionary=Book.story(w,e).ctx
	check(Book.respond(ctx,"raise")!="")
	eq(p.gold,68)
	eq(p.prestige,170)
	eq(d.state().fund,12)
	eq(Book.respond(ctx,"raise"),"")
	w.today=d.state().due
	d.monthly([])
	eq(d.state().phase,"ended")
	check(not d.divided())


func test_host_loses_seat_before_reply() -> void:
	w.player=p.id
	var ctx:Dictionary=Book.story(w,scene("jp_yoshino")).ctx
	w.by_id.yamato_p.occupier="wessex"
	check(Book.respond(ctx,"raise")!="")
	eq(p.gold,80)
	eq(p.prestige,210)
	check(not w.orient.jp.dual.opened())


func test_no_second_house_or_consent_on_behalf_of_human() -> void:
	w.player=r.id
	p.remember(k.id,"失望",-75,w.today+YEAR)
	var e:=scene("jp_yoshino")
	var d:=w.orient.jp.dual
	eq(e.local,"")
	eq(d.rival(),r)
	check(not d.state().accepted)
	check(d.state().letters.is_empty())
	check(d.change_side(q,d.state().id,"hill",[]).ok)
	check(not d.divided())
	check(d.act(r,d.state().id,"refuse","",[]).ok)
	eq(d.state().phase,"ended")


func test_existing_call_invites_one_house_without_refounding() -> void:
	var d:=w.orient.jp.dual
	w.player=p.id
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	var e:=scene("jp_yoshino")
	eq(e.entry.jp_actor,p.id)
	var ctx:Dictionary=Book.story(w,e).ctx
	check(Book.respond(ctx,"invite")!="")
	eq(d.state().fund,9)
	eq(d.state().letters.size(),1)
	eq(p.gold,68)
	eq(d.state().phase,"call")


func test_unavailable_line_does_not_create_a_claimant() -> void:
	r.prisoner_of=k.id
	var before:=w.people.size()
	check(scene("jp_yoshino").is_empty())
	eq(w.people.size(),before)
	check(w.chronicle.reports.has("jp_yoshino"))
	check(not w.orient.jp.dual.opened())


func test_1392_abroad_uses_actual_messengers_and_waits() -> void:
	stage("rh_1392_heian")
	var a:=raise_court()
	abroad()
	var j:=w.orient.jp
	var wars:=w.warfare.wars.size()
	var ev:=dated("rh_1392_heian")
	eq(ev.size(),1)
	eq(ev[0].local,"")
	eq(a.phase,"split")
	eq(a.offer.term,"turn")
	eq(a.offer.from,ev[0].entry.jp_actor)
	eq(a.named,"")
	eq(j.insei.heir(k),n)
	var sent:int=a.id
	check(dated("rh_1392_heian").is_empty())
	eq(a.id,sent)
	w.today+=45
	j.s.unrest=80
	j.accord.monthly([])
	eq(a.phase,"pact")
	eq(a.named,"")
	eq(j.insei.heir(k),n)
	eq(w.warfare.wars.size(),wars)


func test_1392_local_observer_does_not_control_negotiations() -> void:
	var a:=raise_court()
	w.player=q.id
	var e:=scene("rh_1392_heian")
	eq(e.local,"")
	check(e.entry.jp_actor!=q.id)
	eq(a.offer.term,"turn")
	eq(q.gold,80)
	eq(a.phase,"split")


func test_history_off_has_no_push_but_keeps_the_same_actions() -> void:
	abroad()
	w.rules.timeline="free"
	w.rules.wars="on"
	stage("jp_yoshino")
	check(dated("jp_yoshino").is_empty())
	check(w.orient.jp.dual.state().is_empty())
	stage("rh_1392_heian")
	var a:=raise_court()
	check(dated("rh_1392_heian").is_empty())
	check(a.offer.is_empty())
	check(w.orient.jp.accord.propose(k,a.id,"turn",[]).ok)


func test_extra_offer_never_replaces_a_pending_armistice() -> void:
	var a:=raise_court()
	var j:=w.orient.jp
	check(j.accord.propose(k,a.id,"pension",[]).ok)
	var old:int=a.id
	abroad()
	scene("rh_1392_heian")
	eq(a.id,old)
	eq(a.offer.term,"pension")
	check(j.accord.settle(r,a.id,false,[]).ok)
	scene("rh_1392_heian")
	check(a.offer.is_empty())
	eq(a.phase,"split")


func test_1392_patron_can_put_off_talks_or_send_offer() -> void:
	var a:=raise_court()
	w.player=p.id
	var ctx:Dictionary=Book.story(w,scene("rh_1392_heian")).ctx
	eq(ctx.entry.jp_actor,p.id)
	check(Book.respond(ctx,"wait")!="")
	eq(Book.respond(ctx,"turn"),"")
	check(a.offer.is_empty())
	eq(a.phase,"split")


func test_1086_can_keep_the_throne_or_choose_who_to_play() -> void:
	var j:=w.orient.jp
	var e:=scene("rh_1086_heian")
	eq(e.entry.jp_actor,k.id)
	var ctx:Dictionary=Book.story(w,e).ctx
	check(Book.respond(ctx,"keep")!="")
	eq(j.throne(),k)
	var retry:Dictionary=Book.story(w,scene("rh_1086_heian")).ctx
	check(Book.respond(retry,"elder")!="")
	eq(j.throne(),n)
	eq(w.me(),k)
	check(j.insei.prior(k))
	check(j.insei.house().is_empty())
	check(retry.events.any(func(v):return v.type=="succession" and v.stay))


func test_1086_ai_uses_same_family_and_needs_its_own_treasury() -> void:
	var j:=w.orient.jp
	abroad()
	k.gold=4
	scene("rh_1086_heian")
	eq(j.throne(),k)
	k.gold=60
	scene("rh_1086_heian")
	eq(j.throne(),n)
	check(j.insei.prior(k))
	eq(w.me(),w.ruler("wessex"))


func prepare_bloc() -> void:
	var j:=w.orient.jp
	p=w.living[w.by_id.sagami.lord]
	z=w.living[w.by_id.kazusa.lord]
	w.player=p.id
	p.gold=400
	p.prestige=300
	for m:Person in [q,z]:
		m.remember(p.id,"同门",65,w.today+10*YEAR)
	check(j.houses.invest(p,"sagami",[]).ok)
	check(j.houses.invest(p,"sagami",[]).ok)
	check(w.troops.recruit(p,"local_yamato_0").ok)
	for year in 3:
		check(j.houses.service(p,"sagami","guard",[]).ok)
		w.today+=YEAR
		j.houses.clean([])
	check(j.houses.invite(p,q.id,false,[]).ok)
	check(j.houses.invite(p,z.id,false,[]).ok)
	eq(j.rule.requirements(p,"found","sagami"),"")


func test_1192_has_a_real_petition_and_can_be_denied() -> void:
	prepare_bloc()
	var j:=w.orient.jp
	w.player=k.id
	var e:=scene("rh_1192_sagami")
	eq(e.local,"")
	eq(e.entry.jp_actor,p.id)
	check(j.s.bakufu.is_empty())
	var req:Dictionary=j.s.petitions[p.id]
	eq(req.kind,"found")
	check(j.rule.judge_request(k,p.id,req.id,false,[]).ok)
	check(j.s.bakufu.is_empty())
	check(not j.s.petitions.has(p.id))


func test_1338_rechecks_the_army_when_petitioning() -> void:
	prepare_bloc()
	var j:=w.orient.jp
	var ctx:Dictionary=Book.story(w,scene("rh_1338_heian")).ctx
	eq(ctx.entry.jp_actor,p.id)
	p.prestige=0
	check(Book.respond(ctx,"found")!="")
	check(j.s.bakufu.is_empty())
	check(j.s.petitions.is_empty())


func test_1333_actual_recovery_requires_imperial_authority() -> void:
	var j:=w.orient.jp
	j.rule.install(p,"yamato_p",[])
	j.s.bakufu.order=20
	j.s.right=74
	var ctx:Dictionary=Book.story(w,scene("rh_1333_sagami")).ctx
	eq(ctx.entry.jp_actor,k.id)
	eq(j.general(),p)
	check(Book.respond(ctx,"reclaim")!="")
	eq(j.general(),null)
	check(j.s.bakufu.is_empty())
	eq(w.by_id.yamato_p.lord,p.id)


func test_1351_guard_is_a_case_not_a_grant() -> void:
	var j:=w.orient.jp
	var local:Person=w.living[w.by_id.iyo.lord]
	w.player=p.id
	for u:Person in [p,q,local]:
		u.gold=125
		u.prestige=260
		u.remember(p.id,"友好",85,w.today+5*YEAR)
	check(j.houses.invite(p,local.id,false,[]).ok)
	check(j.houses.invite(p,q.id,false,[]).ok)
	j.rule.install(p,"yamato_p",[])
	check(j.board.appoint(p,q.id,[]).ok)
	abroad()
	var prior:=local.prestige
	var e:=scene("jp_iyo")
	eq(e.entry.jp_actor,local.id)
	eq(local.prestige,prior-15)
	var casefile:Dictionary=j.board.book().cases["guard:iyo"]
	check(local.id not in casefile.voters)
	eq(casefile.from,local.id)
	check(not j.s.bakufu.posts.has("guard:iyo"))


func test_1392_court_can_offer_silver_only_if_it_is_available() -> void:
	var a:=raise_court()
	var e:=scene("rh_1392_heian")
	var ctx:Dictionary=Book.story(w,e).ctx
	eq(e.entry.options[0].key,"wait")
	check(Book.respond(ctx,"pension")!="")
	eq(a.offer.term,"pension")
	eq(k.gold,80)
	check(w.orient.jp.accord.settle(r,a.id,true,[]).ok)
	eq(a.phase,"peace")
	eq(k.gold,64)
	eq(w.orient.jp.insei.heir(k),n)


func test_1392_no_double_charge_or_superseding_a_new_offer() -> void:
	var a:=raise_court()
	k.gold=0
	var e:=scene("rh_1392_heian")
	var ctx:Dictionary=Book.story(w,e).ctx
	eq(e.entry.options.size(),2)
	eq(Book.respond(ctx,"pension"),"")
	check(w.orient.jp.accord.propose(r,a.id,"turn",[]).ok)
	check(Book.respond(ctx,"turn")!="")
	eq(a.offer.from,r.id)
	eq(k.gold,0)
	eq(a.phase,"split")


func test_first_of_month_does_not_let_ordinary_ai_preempt_yoshino() -> void:
	stage("jp_yoshino")
	w.player=p.id
	q.remember(k.id,"反目",-90,w.today+YEAR)
	var day:=w.today
	w.today-=1
	var events:=w.advance(1,day)
	var replies:=events.filter(func(e):return e.type=="chronicle" and e.entry.id=="jp_yoshino")
	eq(replies.size(),1)
	eq(replies[0].entry.jp_actor,p.id)
	check(replies[0].entry.pending)
	check(not w.orient.jp.dual.opened())


func test_january_1392_keeps_the_actual_players_first_choice() -> void:
	stage("rh_1392_heian")
	var a:=raise_court()
	a.since-=YEAR*2
	w.player=p.id
	var day:=w.today
	w.today-=1
	var events:=w.advance(1,day)
	var replies:=events.filter(func(e):return e.type=="chronicle" and e.entry.id=="rh_1392_heian")
	eq(replies.size(),1)
	eq(replies[0].entry.jp_actor,p.id)
	check(replies[0].entry.pending)
	check(a.offer.is_empty())


func test_no_historical_priority_in_a_free_timeline() -> void:
	stage("rh_1392_heian")
	abroad()
	w.rules.timeline="free"
	var a:=raise_court()
	a.since-=2*YEAR
	var j:=w.orient.jp
	check(not j.history_today("rh_1392_heian"))
	j.accord.monthly([])
	check(not a.offer.is_empty())
