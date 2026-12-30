extends TestCase
const YEAR:=GameDate.YEAR_DAYS
var w:World
var k:Person
var n:Person
var p:Person
var q:Person
var z:Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var j:=w.orient.jp
	k=j.throne()
	w.player=k.id
	k.prestige=220
	k.gold=110
	n=j.insei.heir(k)
	p=w.living[w.by_id.sagami.lord]
	q=w.living[w.by_id.izu.lord]
	z=w.living[w.by_id.kazusa.lord]
	for m:Person in [p,q,z]:
		m.remember(k.id,"旧臣",75,w.today+5*YEAR)


func setup(stay:=true) -> Dictionary:
	var j:=w.orient.jp
	var i:=j.insei
	check(i.retire(k,n.id,stay,[]).ok)
	check(i.establish(k,[]).ok)
	var a:=i.house()
	check(i.decide(k,a.id,"scribe",p.id,[]).ok)
	check(i.decide(k,a.id,"guard",q.id,[]).ok)
	return a


func test_succession_and_play_as_elder() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	var at:=w.by_id.heian.lord as String
	check(not i.retire(k,p.id,true,[]).ok)
	eq(w.by_id.heian.lord,at)
	var ev:=[]
	check(i.retire(k,n.id,true,ev).ok)
	check(ev.any(func(e):return e.type=="succession" and e.stay and e.abdicated))
	eq(j.throne(),n)
	eq(w.me(),k)
	eq(w.title_of(k),"上皇")
	eq(w.by_id.heian.lord,n.id)
	check(j.retained(k))
	eq(k.prestige,120)
	check(not w.is_landed(k) and k.alive and j.local(k))
	check(not i.retire(k,n.id,false,ev).ok)
	eq(j.rule.judge_for("province"),j.premier())
	check(not j.rule.requirements(k,"province","izu").is_empty())
	check(i.establish(k,[]).ok)
	var cash:=k.gold
	var old:=n.gold
	ev.clear()
	w.kill(k,w.today,ev)
	eq(w.me(),n)
	eq(n.gold,old+cash)
	eq(j.throne(),n)
	check(i.house().is_empty())
	check(ev.any(func(e):return e.type=="office_heir" and e.person==n.id))


func test_child_court_delegates_and_honors_living_officers() -> void:
	var j:=w.orient.jp
	var a:=setup()
	var i:=j.insei
	var stale:int=a.id
	check(i.decide(k,a.id,"press","",[]).ok)
	check(not i.decide(k,stale,"press","",[]).ok)
	w.today+=46
	i.monthly([])
	eq(j.rule.judge_for("province"),k)
	eq(j.rule.judge_for("found"),n)
	var u:Person=w.living[j.SON]
	check(j.rule.request(k,u.id,"province","izu",[]).ok)
	eq(w.service.post(u),"izu")
	eq(j.premier().id,j.FOUNDER)
	check(i.decide(p,a.id,"leave","",[]).ok)
	eq(j.rule.judge_for("province"),j.premier())
	eq(w.service.post(u),"izu")


func test_saved_decree_and_lapsed_salaries() -> void:
	var j:=w.orient.jp
	var a:=setup()
	check(j.insei.decide(k,a.id,"press","",[]).ok)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	j=back.orient.jp
	eq(back.me().id,k.id)
	eq(j.insei.elder(),back.me())
	eq(j.insei.house().staff.size(),2)
	eq(j.insei.house().ask.due,w.today+120)
	back.today+=60
	j.insei.monthly([])
	check(j.insei.presides())
	var funds:=back.me().gold
	var salary:float=back.people[q.id].gold
	back.today=a.pay
	j.insei.monthly([])
	j.insei.monthly([])
	eq(back.me().gold,funds-8)
	eq(back.people[q.id].gold,salary+4)
	back.me().gold=0
	back.today+=YEAR
	j.insei.monthly([])
	check(j.insei.house().is_empty())
	eq(back.me().id,k.id)
	eq(j.rule.judge_for("province"),j.premier())


func test_new_emperor_can_refuse_and_withdraw_grant() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	var a:=setup(false)
	eq(w.me(),n)
	n.birth_day=w.today-19*YEAR
	n.gold=20
	var cash:=k.gold
	check(i.decide(n,a.id,"fund","",[]).ok)
	eq(n.gold,14)
	eq(k.gold,cash+6)
	check(i.decide(n,a.id,"cut","",[]).ok)
	check(not i.decide(n,a.id,"fund","",[]).ok)
	check(i.decide(k,a.id,"press","",[]).ok)
	w.today+=45
	i.monthly([])
	check(not a.ask.is_empty())
	check(i.decide(n,a.id,"deny","",[]).ok)
	j.s.right=5
	check(i.decide(k,a.id,"scribe",z.id,[]).ok)
	check(i.decide(k,a.id,"insist","",[]).ok)
	check(not i.decide(n,a.id,"recall","",[]).ok)
	w.today+=181
	j.s.right=100
	check(i.decide(q,a.id,"leave","",[]).ok)
	check(i.decide(n,a.id,"recall","",[]).ok)
	eq(j.rule.judge_for("province"),j.premier())


func test_human_invitation_and_no_automatic_vote() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	check(i.retire(k,n.id,true,[]).ok)
	check(i.establish(k,[]).ok)
	w.player=q.id
	var a:=i.house()
	var ev:=[]
	var before:=q.gold
	check(i.decide(k,a.id,"guard",q.id,ev).ok)
	check(ev.any(func(e):return e.type=="jp_request" and e.person==q.id))
	check(a.staff.is_empty())
	eq(q.gold,before)
	check(i.decide(q,a.id,"join","",[]).ok)
	eq(q.gold,before+4)
	check(not i.decide(q,a.id,"join","",[]).ok)
	w.kill(q,w.today,[])
	check(a.staff.is_empty())
	check(not i.ready())


func test_no_anachronistic_office_or_auto_retirement() -> void:
	var j:=w.orient.jp
	w.today=GameDate.to_day(1086,1,1)
	j.insei.year([])
	eq(j.throne(),k)
	check(j.insei.house().is_empty())
	var data:=w.to_save()
	for key in ["retired","palace"]:
		data.orient.japan.provinces.erase(key)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(data,"",false,true)))
	eq(back.me().id,k.id)
	check(back.orient.jp.d.retired.is_empty())
	check(back.orient.jp.insei.house().is_empty())


func test_patron_can_get_a_poor_retiree_started_only_once() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	k.gold=0
	p.gold=30
	check(i.retire(k,n.id,true,[]).ok)
	check(i.sponsor(k,p.id,[]).ok)
	eq(p.gold,6)
	eq(k.gold,24)
	q.gold=60
	check(not i.sponsor(k,q.id,[]).ok)
	check(i.establish(k,[]).ok)
	var a:=i.house()
	check(i.decide(k,a.id,"scribe",p.id,[]).ok)
	check(i.decide(k,a.id,"guard",q.id,[]).ok)
	check(i.decide(k,a.id,"press","",[]).ok)
	eq(k.gold,0)
	n.gold=20
	check(i.decide(n,a.id,"fund","",[]).ok)
	eq(n.gold,14)
	eq(k.gold,6)
	check(i.decide(n,a.id,"cut","",[]).ok)
	check(not i.decide(n,a.id,"fund","",[]).ok)
	check(i.decide(k,a.id,"close","",[]).ok)
	w.today+=YEAR+1
	check(not i.sponsor(k,q.id,[]).ok)


func test_new_reign_resets_stipend_and_permission_to_press() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	var a:=setup()
	n.gold=55
	check(i.decide(n,a.id,"fund","",[]).ok)
	check(i.decide(k,a.id,"press","",[]).ok)
	check(i.decide(n,a.id,"deny","",[]).ok)
	var old:int=a.id
	# 模拟换朝时已有旧院宣，复用正式登基后的清理入口。
	i.change_reign([])
	check(a.id!=old and not a.stipend and not a.seal and a.ask.is_empty())
	eq(a.defied,0)
	check(not i.decide(k,old,"insist","",[]).ok)
	check(i.decide(n,a.id,"fund","",[]).ok)


func test_insei_lease_event_requires_real_authority() -> void:
	const Book=preload("res://scripts/chronicle.gd")
	const Story=preload("res://scripts/history_japan.gd")
	var j:=w.orient.jp
	var entry:Dictionary=Book.by_id["rh_1086_heian"]
	# 威望不足以让位时，仍可处理租讼，未开院前不能交院厅。
	k.prestige=90
	var plain:=Story.evaluate(w,entry,w.today,[],{})
	eq(plain.options.size(),2)
	k.prestige=220
	var a:=setup()
	check(j.insei.decide(k,a.id,"press","",[]).ok)
	check(j.insei.decide(n,a.id,"permit","",[]).ok)
	var ev:=[]
	w.chronicle._episode(w,entry,w.today,ev)
	var e:Dictionary=ev.back()
	eq(e.entry.options.size(),3)
	has_text(e.entry.scene,k.name)
	var money:=k.gold
	var ctx:Dictionary=Book.story(w,e).ctx
	check(Book.respond(ctx,"3")!="")
	eq(k.gold,money-4)
	eq(Book.respond(ctx,"3"),"")
	eq(k.gold,money-4)


func test_elder_returns_to_living_grandchild_after_two_changes_of_reign() -> void:
	var j:=w.orient.jp
	var i:=j.insei
	k.birth_day=w.today-52*YEAR
	n.birth_day=w.today-26*YEAR
	var a:=setup()
	n.gold=85
	var other:=w.make_noble(n.culture,true,23,w.today,n.own_rite())
	w._register(other)
	var child:=w._new_child(n,other,w.today,0)
	eq(child.house,k.house)
	eq(i.heir(n),child)
	check(i.decide(n,a.id,"fund","",[]).ok)
	check(i.decide(k,a.id,"press","",[]).ok)
	check(i.decide(n,a.id,"permit","",[]).ok)
	check(i.presides())
	var stale:int=a.id
	w.kill(n,w.today,[])
	eq(j.throne(),child)
	eq(w.me(),k)
	eq(i.elder(),k)
	eq(i.house().emperor,child.id)
	check(i.house().id!=stale and not i.house().stipend and not i.presides())
	var ev:=[]
	w.kill(k,w.today,ev)
	eq(w.me(),child)
	check(ev.any(func(e):return e.type=="office_heir" and e.person==child.id))
