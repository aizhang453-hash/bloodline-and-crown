extends TestCase
const Book := preload("res://scripts/chronicle.gd")
var w:World
var k:Person
var p:Person
var q:Person
var z:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	k=w.ruler("heian_court")
	p=w.people[w.by_id.sagami.lord]
	q=w.people[w.by_id.izu.lord]
	z=w.people[w.by_id.kazusa.lord]
	w.player=p.id
	p.gold=400
	p.prestige=300
	q.remember(p.id,"同门",60,w.today+10*GameDate.YEAR_DAYS)
	z.remember(p.id,"同门",60,w.today+10*GameDate.YEAR_DAYS)


func strong() -> void:
	var j:=w.orient.jp
	check(j.houses.invest(p,"sagami",[]).ok)
	check(j.houses.invest(p,"sagami",[]).ok)
	check(w.troops.recruit(p,"local_yamato_0").ok)
	for year in 3:
		check(j.houses.service(p,"sagami","guard",[]).ok)
		check(not j.houses.service(p,"sagami","guard",[]).ok)
		w.today+=GameDate.YEAR_DAYS
		j.houses.clean([])
	check(j.houses.invite(p,q.id,false,[]).ok)
	check(j.houses.invite(p,z.id,false,[]).ok)
	eq(j.rule.requirements(p,"found","sagami"),"")
	eq(j.houses.record(p).arms,3)


func found() -> void:
	strong()
	var r:=w.orient.jp.rule
	check(r.request(p,p.id,"found","sagami",[]).ok)
	check(w.orient.jp.s.bakufu.is_empty())
	var id:int=w.orient.jp.s.serial
	check(r.judge_request(k,p.id,id,true,[]).ok)
	eq(w.orient.jp.general(),p)
	check(not r.judge_request(k,p.id,id,true,[]).ok)


func fire(id:String) -> Dictionary:
	w.today=int(Book.by_id[id].at)
	var events:=[]
	w.chronicle.on_day(w,w.today,events)
	for e in events:
		if e.type=="chronicle" and e.entry.id==id:
			return e
	return {}


func reload_game() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func test_867_court_and_foster_family() -> void:
	var j:=w.orient.jp
	var f:=j.premier()
	var m:Person=w.people[j.SON]
	eq(k.mother,j.MOTHER)
	eq(w.people[k.mother].father,f.id)
	eq(j.rule.kin(f),"天皇母族")
	check(w.legal_child(f,m))
	eq(w.title_of(f),"摄政")
	w.player=f.id
	var owner:String=w.by_id.sagami.lord
	check(j.rule.request(f,m.id,"province","sagami",[]).ok)
	eq(w.service.post(m),"sagami")
	eq(w.by_id.sagami.lord,owner)
	eq(w.title_of(m),"相模国司")
	check(not j.rule.request(f,f.id,"province","sagami",[]).ok)
	var ev:=[]
	w.kill(f,w.today,ev)
	eq(w.player,m.id)
	eq(j.premier(),null)
	eq(j.houses.head(j.KIN),m)
	eq(j.houses.built(m),1)
	var back:=reload_game()
	eq(back.me().id,m.id)
	eq(back.orient.jp.premier(),null)
	eq(back.service.post(back.me()),"sagami")
	check(back.orient.jp.rule.request(back.me(),m.id,"civil","",[]).ok)
	back.today+=63
	back.orient.jp.monthly([])
	eq(back.orient.jp.premier(),back.me())
	eq(back.title_of(back.me()),"关白")


func test_armies_territory_and_blocked_petition() -> void:
	var j:=w.orient.jp
	strong()
	var troops:=w.troops.of(p)
	var n:float=troops[0].men
	troops[0].men=0
	check(j.rule.requirements(p,"found","sagami")!="")
	troops[0].men=n
	w.player=k.id
	var ev:=[]
	check(j.rule.request(p,p.id,"found","sagami",ev).ok)
	check(ev.any(func(e):return e.type=="jp_request"))
	w.today+=90
	j.monthly([])
	check(j.s.bakufu.is_empty())
	check(j.rule.judge_request(k,p.id,j.s.serial,false,[]).ok)
	check(not j.rule.request(p,p.id,"found","sagami",[]).ok)
	w.today+=GameDate.YEAR_DAYS
	check(j.rule.request(p,p.id,"found","sagami",[]).ok)
	check(j.houses.bloc_action(q,p.house,"leave",[]).ok)
	check(not j.rule.judge_request(k,p.id,j.s.serial,true,[]).ok)
	check(j.s.bakufu.is_empty())


func test_real_offices_income_restoration_and_rebuild() -> void:
	found()
	var j:=w.orient.jp
	var before:int=w.income(q).own_levy
	check(j.rule.post(p,q.id,"izu","guard",[]).ok)
	check(not j.rule.post(p,q.id,"izu","guard",[]).ok)
	check(j.rule.post(p,z.id,"kazusa","steward",[]).ok)
	eq(w.income(q).own_levy,before+60)
	var gold:=p.gold
	w.today+=GameDate.YEAR_DAYS
	j.rule.monthly([])
	j.rule.monthly([])
	eq(p.gold,gold+2)
	var back:=reload_game()
	eq(back.orient.jp.general(),back.me())
	eq(back.orient.jp.rule.levies(back.people[q.id]),60)
	check(not j.rule.restoration(k,"reclaim",[]).ok)
	j.s.right=95
	# 一年巡防会提高当地掌控，所以用撤职当日的征召兵数核对。
	var with_guard:int=w.income(q).own_levy
	check(j.rule.restoration(k,"reclaim",[]).ok)
	eq(j.rule.levies(q),0)
	eq(w.income(q).own_levy,with_guard-60)
	eq(j.s.terms.size(),1)
	check(j.rule.request(p,p.id,"found","sagami",[]).ok)
	check(j.rule.judge_request(k,p.id,j.s.serial,true,[]).ok)
	check(j.rule.restoration(p,"return",[]).ok)
	eq(j.s.terms.size(),2)


func test_vacancy_clears_posts_and_confers_no_automatic_command() -> void:
	found()
	var j:=w.orient.jp
	check(j.rule.post(p,q.id,"izu","guard",[]).ok)
	w.kill(p,w.today,[])
	eq(j.general(),null)
	check(not j.s.bakufu.is_empty() and j.s.bakufu.posts.is_empty())
	q.gold=200
	q.prestige=160
	j.houses.record(q).arms=2
	check(w.troops.recruit(q,"local_yamato_0").ok)
	check(j.rule.request(q,q.id,"succeed","izu",[]).ok)
	check(j.rule.judge_request(k,q.id,j.s.serial,true,[]).ok)
	eq(j.general(),q)
	eq(j.s.bakufu.line.size(),2)
	w.kill(q,w.today,[])
	w.today+=GameDate.YEAR_DAYS+1
	j.monthly([])
	check(j.s.bakufu.is_empty())
	eq(j.s.terms.size(),1)


func test_saved_decision_and_no_historical_installation() -> void:
	var initial:=w.warfare.wars.size()
	var first:=fire("jp_gate")
	check(not first.is_empty() and first.entry.pending)
	var back:=reload_game()
	var ev:=[]
	back.chronicle.resume_pending(back,ev)
	eq(ev.size(),1)
	var ctx:Dictionary=Book.story(back,ev[0]).ctx
	var gold:=back.me().gold
	check(Book.respond(ctx,"1")!="")
	eq(back.me().gold,gold-4)
	eq(Book.respond(ctx,"1"),"")
	check(fire("jp_gate").is_empty())
	var east:=fire("jp_east")
	var fam:=w.orient.jp.houses.record(w.people[east.entry.target])
	var arms:int=fam.arms
	check(Book.respond(Book.story(w,east).ctx,"2")!="")
	eq(fam.arms,arms+2)
	fire("rh_1192_sagami")
	check(fire("rh_1221_sagami").is_empty())
	has_text(w.chronicle.reports.rh_1221_sagami,"没有在任将军")
	check(fire("rh_1333_sagami").is_empty())
	eq(w.warfare.wars.size(),initial)
	check(w.orient.jp.s.bakufu.is_empty())


func test_struggle_depends_on_discord_and_players_choice() -> void:
	found()
	var j:=w.orient.jp
	j.s.right=55
	j.s.unrest=50
	var before:int=j.s.bakufu.order
	var initial:=w.warfare.wars.size()
	var conflict:=fire("rh_1221_sagami")
	eq(conflict.entry.options.size(),3)
	eq(j.s.bakufu.order,before)
	check(Book.respond(Book.story(w,conflict).ctx,"1")!="")
	eq(j.s.bakufu.order,before-18)
	eq(j.s.right,70)
	eq(w.warfare.wars.size(),initial)
	eq(j.general(),p)
	check(j.rule.restoration(k,"reclaim",[]).ok)


func test_free_timeline_and_legacy_world() -> void:
	w.rules.timeline="off"
	check(fire("jp_gate").is_empty())
	check(fire("jp_wave").is_empty())
	check(fire("rh_1192_sagami").is_empty())
	found()
	var save:=w.to_save()
	save.orient.erase("japan")
	var back:=World.from_save(JSON.parse_string(JSON.stringify(save,"",false,true)))
	check(back.orient.jp.s.bakufu.is_empty())
	eq(back.orient.jp.premier(),null)
	eq(back.me().id,p.id)


func test_estate_petition_follows_a_successor_and_settles_once() -> void:
	var j:=w.orient.jp
	var f:=j.premier()
	w.player=f.id
	check(j.houses.invest(f,"heian",[]).ok)
	check(j.houses.answer(f,"petition","collect",[]).ok)
	check(not j.houses.answer(f,"petition","collect",[]).ok)
	w.kill(f,w.today,[])
	var back:=reload_game()
	eq(back.me().id,j.SON)
	var u:=back.orient.jp.houses
	back.today+=GameDate.YEAR_DAYS
	u.harvest([])
	var l:Dictionary=back.orient.jp.s.letters[j.KIN]
	eq(l.stage,"hearing")
	eq(l.sign,f.id)
	check(u.answer(back.me(),"hearing","rectify",[]).ok)
	check(not u.answer(back.me(),"hearing","rectify",[]).ok)
	eq(l.stage,"done")


func test_house_support_is_lost_and_six_months_later_the_bakufu_dissolves() -> void:
	found()
	var j:=w.orient.jp
	check(j.houses.bloc_action(q,p.house,"leave",[]).ok)
	check(j.houses.bloc_action(z,p.house,"leave",[]).ok)
	for i in 5:
		w.today+=32
		j.monthly([])
		j.monthly([])
		eq(j.s.bakufu.weak,i+1)
	w.today+=32
	j.monthly([])
	eq(j.general(),null)
	eq(j.s.terms.size(),1)


func test_war_suspends_rent_and_a_paid_task_cannot_be_inherited() -> void:
	var j:=w.orient.jp
	check(j.houses.invest(p,"sagami",[]).ok)
	check(j.houses.service(p,"sagami","guard",[]).ok)
	var money:=p.gold
	w.by_id.sagami.occupier="tang"
	w.today+=120
	j.houses.clean([])
	eq(j.houses.built(p),0)
	eq(j.houses.record(p).arms,0)
	eq(p.gold,money)
	w.by_id.sagami.occupier=""
	eq(j.houses.built(p),1)
	j.houses.year([])
	eq(p.gold,money+3)
