extends TestCase
const KinPanel:=preload("res://scripts/house_politics_panel.gd")
const YEAR:=GameDate.YEAR_DAYS
var w:World
var kin:HousePolitics
var p:Person
var a:Person
var b:Person
var d:String


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"})
	kin=w.house_politics
	p=w.ruler("wessex")
	p.prestige=100
	w.player=p.id
	d=w.dynasties.dyn_of(p.house)
	a=_relative("族弟",22,"示例父亲")
	b=_relative("族兄",26,"示例父亲")


func _relative(id:String,age:int,dad:="") -> Person:
	var q:=Person.new()
	q.id="kin_"+("a" if id=="族弟" else ("b" if id=="族兄" else id))
	q.name=id
	q.culture=p.culture
	q.rite=p.rite
	q.house=p.house
	q.birth_day=w.today-age*YEAR
	q.base_skills=p.base_skills.duplicate()
	q.dna=p.dna.duplicate()
	q.father=dad
	w._register(q)
	return q


func _case() -> Dictionary:
	a.rivals.append(b.id)
	b.rivals.append(a.id)
	kin.monthly(w.today,[])
	return kin.s.disputes.get(d,{})


func test_no_invented_feud() -> void:
	a.rivals.append(p.id)
	a.claims.append("county:no_such_county")
	check(kin.proposal(a,w.today).is_empty())
	a.rivals.append(b.id)
	w.lineage["challenges"]={b.id:{}}
	check(kin.proposal(a,w.today).is_empty())
	w.lineage.challenges.clear()
	a.prisoner_of=b.id
	check(kin.proposal(a,w.today).is_empty())
	a.prisoner_of=""
	b.birth_day=w.today-8*YEAR
	check(kin.proposal(a,w.today).is_empty())


func test_family_ballot() -> void:
	var c:=_case()
	eq(c.a,a.id)
	var before:=a.prestige
	var votes:=kin.votes(c,w.today)
	eq(votes,[0,0])
	check(kin.respond(p,c,"a",[]).ok)
	eq(a.prestige,before+10)
	check(not kin.respond(p,c,"a",[]).ok)
	eq(a.prestige,before+10)
	eq(p.prestige,100.0)
	eq(w.ruler("wessex"),p)
	check(kin.proposal(a,w.today).is_empty())
	check(b.memories.any(func(m):return m.who==p.id and m.value<0))


func test_recruit_and_elder() -> void:
	var leader:=_relative("长者",72)
	var cousin:=_relative("表弟",25)
	cousin.remember(a.id,"交情",90,w.today+YEAR)
	var c:=_case()
	eq(kin.elder(c,w.today),leader)
	kin.monthly(w.today+62,[])
	eq(c.voices.get(cousin.id),a.id)
	eq(kin.votes(c,w.today),[1,0])
	check(not c.voices.has(p.id))
	p.prestige=4
	check(not kin.respond(p,c,"elder",[]).ok)
	p.prestige=50
	check(kin.respond(p,c,"elder",[]).ok)
	eq(p.prestige,45.0)
	check(not kin.respond(p,c,"elder",[]).ok)
	eq(p.prestige,45.0)
	check(a.memories.any(func(m):return m.who==b.id and m.value==20))


func test_nephew_lost_claim_and_death() -> void:
	var nephew:=_relative("侄儿",19,a.id)
	nephew.traits.append(Dynasties.OUT)
	check(kin.proposal(nephew,w.today).is_empty())
	nephew.remember(b.id,"剥夺了我的继承权",-75,w.today+YEAR)
	kin.monthly(w.today,[])
	var c:Dictionary=kin.s.disputes[d]
	eq(c.b,b.id)
	eq(c.a,nephew.id)
	nephew.traits.erase(Dynasties.OUT)
	check(not kin.respond(p,c,"mend",[]).ok)
	eq(p.prestige,100.0)
	nephew.traits.append(Dynasties.OUT)
	w.kill(nephew,w.today,[])
	check(not kin.s.disputes.has(d))
	check(not kin.respond(p,c,"mend",[]).ok)
	eq(p.prestige,100.0)


func test_current_lord_and_petition() -> void:
	var claimant:=_relative("继承人",20)
	claimant.father=p.father
	if p.father!="":
		w._link_child(p.father,claimant.id)
	else:
		p.father="宗父"
		claimant.father=p.father
		w._link_child(p.father,p.id)
		w._link_child(p.father,claimant.id)
	w.player=claimant.id
	claimant.claims.append("realm:wessex")
	var c:=kin.proposal(claimant,w.today)
	eq(c.get("b"),p.id)
	check(kin.petition(claimant,c,[]).ok)
	check(not kin.petition(claimant,c,[]).ok)
	claimant.claims.erase("realm:wessex")
	check(not kin.respond(claimant,c,"a",[]).ok)
	kin.monthly(w.today+40,[])
	check(not kin.s.disputes.has(d))


func test_revival_only_once() -> void:
	var king:=w.ruler("ailech")
	var room:="brega"
	var house:Dictionary=w.houses[room]
	var h:=_relative("失地者",30)
	for q in w.house_members(room).duplicate():
		q.house=king.house
	h.house=room
	house.head=h.id
	w._house_dirty=true
	w.player=king.id
	w.service.s.seats["trial"]={"who":h.id}
	kin.monthly(w.today,[])
	eq(kin.s.branches[room].state,"settled")
	w.service.s.seats.erase("trial")
	w.today+=40
	kin.monthly(w.today,[])
	eq(kin.s.branches[room].state,"lost")
	king.gold=19
	check(not kin.aid(king,room,[]).ok)
	eq(king.gold,19.0)
	king.gold=32
	check(kin.aid(king,room,[]).ok)
	eq(king.gold,12.0)
	eq(w.service.estate_score(h),1)
	eq(kin.s.branches[room].state,"back")
	king.gold=32
	check(not kin.aid(king,room,[]).ok)
	eq(king.gold,32.0)
	check(not kin.aid(p,room,[]).ok)


func test_reloading_and_ai() -> void:
	var c:=_case()
	var loaded:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	eq(loaded.house_politics.s.disputes[d].a,c.a)
	var timeline:=loaded.house_politics
	timeline.monthly(loaded.today+YEAR,[])
	check(not timeline.s.disputes.has(d))
	var news:int=timeline.s.history[d].size()
	timeline.monthly(loaded.today+YEAR,[])
	eq(timeline.s.history[d].size(),news)
	eq(loaded.me().prestige,100.0)


func test_panel_is_read_only() -> void:
	var hud:=Hud.new(w,null,null)
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud.window={"house":p.house}
	var c:=_case()
	var old:=JSON.stringify(kin.s)
	var list:=KinPanel.rows(hud,p)
	check(list.size()>=5)
	eq(JSON.stringify(kin.s),old)
	check(kin.respond(p,c,"mend",[]).ok)
	eq(p.prestige,85.0)
	check(not kin.respond(p,c,"mend",[]).ok)
	eq(p.prestige,85.0)
	hud.free()


func test_branch_shares_dynasty_not_manor() -> void:
	var child:=_relative("幼子",2,p.id)
	var old:=p.house
	w.houses[old].head=b.id
	w.service.s.houses[old]=2
	var before:=p.prestige
	var events:=[]
	w.lineage["challenges"]={p.id:{}}
	check(not kin.branch(p,old,events).ok)
	w.lineage.challenges.clear()
	check(kin.branch(p,old,events).ok)
	check(p.house!=old)
	eq(child.house,p.house)
	eq(w.dynasties.dyn_of(p.house),d)
	eq(w.service.estate_score(p),0)
	eq(w.service.s.houses[old],2)
	check(not kin.branch(p,old,events).ok)
	eq(p.prestige,before+Dynasties.BRANCH_PRESTIGE)
	var count:int=kin.s.history[d].size()
	kin.monthly(w.today,events)
	eq(kin.s.history[d].size(),count)


func test_visit_once() -> void:
	w.player=a.id
	check(not kin.visit(a,p).ok)
	var score:int=b.opinion_of(a).total
	check(kin.visit(a,b).ok)
	eq(b.opinion_of(a).total,score+15)
	check(not kin.visit(a,b).ok)
	eq(b.opinion_of(a).total,score+15)
	w.today+=3*YEAR
	check(kin.visit(a,b).ok)
	eq(b.opinion_of(a).total,score+15)
