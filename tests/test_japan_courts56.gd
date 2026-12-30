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


func vow() -> Dictionary:
	var a:=raise_court()
	var t:=w.orient.jp.accord
	check(t.propose(k,a.id,"turn",[]).ok)
	check(t.settle(r,a.id,true,[]).ok)
	eq(a.phase,"pact")
	return a


func test_split_requires_another_family_and_actual_seat() -> void:
	var j:=w.orient.jp
	var d:=j.dual
	var old:=w.warfare.wars.size()
	j.s.unrest=10
	check(not d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	j.s.unrest=45
	check(not d.raise_flag(p,0,n.id,"yamato_p",[]).ok)
	check(not d.raise_flag(p,0,r.id,"izu",[]).ok)
	eq(p.gold,80)
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	var a:=d.state()
	var token:int=a.id
	check(not d.divided())
	eq(p.gold,68)
	eq(a.fund,12)
	check(d.change_side(q,a.id,"hill",[]).ok)
	check(not d.change_side(z,token,"city",[]).ok)
	check(d.divided())
	eq(w.title_of(r),"行朝天皇")
	eq(w.by_id.yamato_p.lord,p.id)
	eq(w.warfare.wars.size(),old)
	check(d.blocks("izu"))
	has_text(j.rule.requirements(w.people[j.SON],"province","izu"),"行朝")
	check(not d.change_side(q,a.id,"city",[]).ok)
	check(not d.act(k,a.id,"reward",q.house,[]).ok)
	w.today+=91
	check(d.act(r,a.id,"reward",q.house,[]).ok)
	eq(q.gold,86)
	eq(a.fund,6)
	check(not d.act(r,a.id,"reward",q.house,[]).ok)
	check(d.act(q,a.id,"aid","",[]).ok)
	check(not d.act(q,a.id,"aid","",[]).ok)
	eq(a.fund,12)
	w.today+=YEAR
	check(d.change_side(q,a.id,"city",[]).ok)
	check(not d.blocks("izu"))
	eq(w.by_id.izu.lord,q.id)


func test_as_claimant_no_automatic_consent() -> void:
	var d:=w.orient.jp.dual
	w.player=r.id
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	var a:=d.state()
	check(d.change_side(q,a.id,"hill",[]).ok)
	check(not d.divided())
	check(not d.act(p,a.id,"accept","",[]).ok)
	check(d.act(r,a.id,"accept","",[]).ok)
	check(d.divided())
	check(not d.act(p,a.id,"withdraw","",[]).ok)
	check(d.act(r,a.id,"withdraw","",[]).ok)
	check(not d.opened())


func test_only_formal_choice_reorders_and_survives_save() -> void:
	var j:=w.orient.jp
	var a:=vow()
	eq(j.throne(),k)
	eq(j.insei.heir(k),n)
	eq(w.heir(j.REALM,w.today),n)
	check(not j.accord.name_heir(k,a.id,n.id,[]).ok)
	check(not j.accord.name_heir(p,a.id,r.id,[]).ok)
	check(j.accord.name_heir(k,a.id,r.id,[]).ok)
	eq(Succession.distribution(w,k,w.today,true).heir,r)
	eq(j.insei.heir(k),r)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	j=back.orient.jp
	eq(j.insei.heir(j.throne()).id,r.id)
	eq(j.dual.state().named,r.id)
	back.kill(j.throne(),back.today,[])
	eq(j.throne().id,r.id)
	eq(back.me().id,r.id)
	eq(j.dual.state().phase,"kept")
	eq(j.dual.state().named,"")


func test_reneging_and_old_supporters() -> void:
	var j:=w.orient.jp
	var a:=vow()
	check(j.accord.name_heir(k,a.id,r.id,[]).ok)
	check(j.accord.name_heir(k,a.id,"",[]).ok)
	eq(a.phase,"broken")
	eq(j.insei.heir(k),n)
	j.s.unrest=0
	j.s.right=80
	check(not j.dual.raise_flag(z,a.id,r.id,"sagami",[]).ok)
	check(j.dual.raise_flag(q,a.id,r.id,"izu",[]).ok)
	eq(j.dual.state().phase,"call")
	check(j.dual.change_side(p,j.dual.state().id,"hill",[]).ok)
	check(j.dual.divided())
	eq(j.throne(),k)


func test_unfulfilled_promise_does_not_override_death_or_abdication() -> void:
	var j:=w.orient.jp
	var a:=vow()
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	w.kill(k,w.today,[])
	eq(j.throne(),n)
	eq(w.me(),n)
	eq(a.phase,"broken")
	j=back.orient.jp
	var old:=j.throne()
	check(j.accord.name_heir(old,j.dual.state().id,r.id,[]).ok)
	check(not j.insei.retire(old,n.id,true,[]).ok)
	check(j.insei.retire(old,r.id,true,[]).ok)
	eq(j.throne().id,r.id)
	eq(j.dual.state().phase,"kept")
	eq(back.me(),old)
	back.kill(old,back.today,[])
	eq(back.me().id,r.id)


func test_dead_claimant_and_disqualified_nominee() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	var child:=j.historical("trial_son","定成",866,false,"learning","测试",r.id,k.house)
	w.kill(r,w.today,[])
	eq(a.other,child.id)
	check(j.dual.divided())
	w.player=p.id
	check(j.accord.propose(p,a.id,"turn",[]).ok)
	check(j.accord.settle(k,a.id,true,[]).ok)
	check(j.accord.name_heir(k,a.id,child.id,[]).ok)
	eq(j.insei.heir(k),child)
	child.prisoner_of=z.id
	eq(j.insei.heir(k),n)
	j.dual.monthly([])
	eq(a.named,"")


func test_relocation_and_end_without_payment() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	w.player=p.id
	w.by_id.yamato_p.occupier="enemy"
	j.dual.maintain([])
	check(a.weak>0)
	check(not j.dual.act(p,a.id,"move","sagami",[]).ok)
	check(j.dual.act(p,a.id,"move","izu",[]).ok)
	eq(a.at,"izu")
	eq(a.weak,0)
	eq(a.fund,9)
	w.today=a.pay
	j.dual.maintain([])
	eq(a.fund,5)
	j.dual.maintain([])
	eq(a.fund,5)
	a.fund=0
	w.today=a.pay
	j.dual.maintain([])
	eq(a.phase,"ended")
	check(not j.dual.blocks("izu"))


func test_opposing_sides_required_for_agreement() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	check(j.accord.propose(k,a.id,"pension",[]).ok)
	check(not j.accord.settle(k,a.id,true,[]).ok)
	var cash:=k.gold
	k.gold=0
	check(not j.accord.settle(r,a.id,true,[]).ok)
	k.gold=cash
	var old:int=a.id
	check(j.accord.settle(r,a.id,true,[]).ok)
	eq(k.gold,cash-16)
	eq(r.gold,80+12+16)
	check(not j.accord.settle(r,old,true,[]).ok)
	eq(j.insei.heir(k),n)
	eq(a.phase,"peace")


func test_legacy_save_and_no_forced_split_or_war() -> void:
	const Book=preload("res://scripts/chronicle.gd")
	var data:=w.to_save()
	data.orient.japan.erase("courts")
	var back:=World.from_save(JSON.parse_string(JSON.stringify(data,"",false,true)))
	var j:=back.orient.jp
	eq(j.insei.heir(j.throne()).id,n.id)
	var count:=back.warfare.wars.size()
	j.s.right=90
	j.s.unrest=5
	for uid in ["jp_yoshino","jp_iyo","rh_1392_heian"]:
		var item:Dictionary=Book.by_id[uid]
		var ev:=[]
		back.chronicle._episode(back,item,back.today,ev)
		check(back.chronicle.reports.has(uid))
		check(j.dual.state().is_empty())
	eq(back.warfare.wars.size(),count)
	eq(j.throne().id,k.id)


func test_history_support_and_1392_opens_a_proposal_only() -> void:
	const Book=preload("res://scripts/chronicle.gd")
	var j:=w.orient.jp
	var a:=raise_court()
	w.player=q.id
	var ev:=[]
	w.chronicle._episode(w,Book.by_id.jp_yoshino,w.today,ev)
	var e:Dictionary=ev.back()
	eq(e.entry.options.size(),3)
	var ctx:Dictionary=Book.story(w,e).ctx
	check(Book.respond(ctx,"3")!="")
	eq(q.gold,74)
	eq(a.fund,18)
	eq(Book.respond(ctx,"3"),"")
	ev=[]
	w.player=k.id
	w.chronicle._episode(w,Book.by_id.rh_1392_heian,w.today,ev)
	e=ev.back()
	eq(e.entry.options.size(),3)
	ctx=Book.story(w,e).ctx
	check(Book.respond(ctx,"turn")!="")
	eq(a.offer.term,"turn")
	check(j.dual.divided())
	eq(j.insei.heir(k),n)
	check(j.accord.settle(r,a.id,false,[]).ok)
	check(j.dual.divided())


func test_pending_letters_and_human_choice_cannot_be_forged() -> void:
	var j:=w.orient.jp
	var d:=j.dual
	check(d.raise_flag(p,0,r.id,"yamato_p",[]).ok)
	var a:=d.state()
	w.player=q.id
	check(d.act(r,a.id,"invite",q.house,[]).ok)
	w.today+=60
	d.persuade([])
	eq(d.side_of(q.house),"")
	check(a.letters.has(q.house))
	check(d.change_side(q,a.id,"hill",[]).ok)
	check(d.divided())
	check(j.accord.propose(k,a.id,"turn",[]).ok)
	w.player=p.id
	w.today+=65
	j.accord.monthly([])
	eq(a.offer.term,"turn")
	w.today+=60
	check(not j.accord.settle(p,a.id,true,[]).ok)
	j.accord.monthly([])
	check(a.offer.is_empty())
	eq(a.phase,"split")


func test_decree_allows_six_months_to_find_support() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	w.today+=181
	j.s.right=100
	for h in j.s.houses:
		var m:=j.houses.head(h)
		if j.dual.lord(m) and j.dual.side_of(h)=="" and j.dual.strength("city")<j.dual.strength("hill")+15:
			check(j.dual.change_side(m,a.id,"city",[]).ok)
	check(j.dual.act(k,a.id,"decree","",[]).ok)
	w.today=a.decree-1
	j.dual.maintain([])
	check(j.dual.divided())
	j.s.right=0
	w.today+=1
	j.dual.maintain([])
	check(j.dual.divided())
	check(not j.dual.act(k,a.id,"decree","",[]).ok)


func test_change_dynasty_without_alive_branch_ends_promise() -> void:
	var j:=w.orient.jp
	var a:=vow()
	check(j.accord.name_heir(k,a.id,r.id,[]).ok)
	w.kill(r,w.today,[])
	eq(j.insei.heir(k),n)
	w.kill(k,w.today,[])
	eq(w.me(),n)
	eq(a.phase,"ended")
	check(not j.dual.return_right())


func test_seat_tracks_location_and_all_governor_routes() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	var m:Person=w.people[j.SON]
	eq(w.memory.locations.place(r,{}),"yamato_p")
	check(not w.service._install(k,"izu",m).ok)
	check(not w.service._install(k,"heian",r).ok)
	check(not w.service._install(k,"heian",q).ok)
	check(j.dual.act(r,a.id,"move","izu",[]).ok)
	eq(w.memory.locations.place(r,{}),"izu")
	check(j.accord.propose(k,a.id,"pension",[]).ok)
	check(j.accord.settle(r,a.id,true,[]).ok)
	check(not j.dual.blocks("izu"))
	check(w.service._install(k,"izu",m).ok)
	eq(w.service.post(m),"izu")


func test_declared_prince_dies_without_branch() -> void:
	var j:=w.orient.jp
	var a:=raise_court()
	w.player=r.id
	w.kill(r,w.today,[])
	eq(a.phase,"ended")
	eq(w.me(),k)
	eq(j.throne(),k)
