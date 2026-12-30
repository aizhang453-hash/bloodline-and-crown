extends TestCase
const Law:=preload("res://scripts/family_law.gd")
const Case:=preload("res://scripts/succession_dispute.gd")
var w: World
var p: Person
var kin: Person
var son: Person


func before_each() -> void:
	w=World.load_867(7,{"wars":"off","local_laws":"on"},false,RegionAtlas.CURRENT)
	p=w.ruler("wessex")
	p.prestige=300
	p.piety=100
	p.gold=200
	p.birth_day=w.today-52*365
	w.player=p.id
	# 补一房同宗的弟弟和他的儿子。所有登记均走正式的家谱索引。
	kin=relative(43,p.father)
	kin.remember(p.id,"信任",95,w.today+3650)
	son=relative(18,kin.id)
	son.remember(p.id,"愿意入家",90,w.today+3650)


func relative(age: int,dad: String,female:=false) -> Person:
	var q:=w.make_noble(p.culture,female,age,w.today,p.own_rite())
	q.house=p.house
	q.father=dad
	q.traits=[]
	w._register(q)
	return q


func test_adoption_preserves_blood() -> void:
	var before:=son.dna.duplicate(true)
	var blood:=Marriage.ancestors(w,son).duplicate()
	check(kin in w.siblings_of(p))
	check(son in Law.candidates(w,p))
	var answer:=Law.receive(w,p,son,true)
	check(answer.ok,answer.text)
	eq(w.relation(p,son),"嗣子")
	eq(w.relation(son,p),"养父")
	eq(w.relation(kin,son),"儿子")
	eq(son.father,kin.id)
	eq(Marriage.ancestors(w,son),blood)
	eq(son.dna,before)
	check(son in w.children_of(kin) and son not in w.children_of(p))
	check(son not in w.legal_children(kin) and son in w.legal_children(p))
	check(son not in Succession.candidates_for(w,kin,"seniority",w.today))
	check(son in HeirPaths.relatives(w,p))
	eq(p.piety,75.0)
	eq(p.prestige,265.0)
	check(not Law.receive(w,p,son,true).ok)
	eq(p.prestige,265.0)


func test_preview_and_death_agree() -> void:
	check(Law.receive(w,p,son,true).ok)
	w.realms.wessex.primogeniture=true
	eq(w.heir("wessex",w.today),son)
	eq(Succession.preview(w,p).heir,son.id)
	var old:=p.id
	w.kill(p,w.today,[])
	eq(w.ruler("wessex"),son)
	eq(w.player,son.id)
	eq(w.lineage.adoptions[son.id].parent,old)


func test_foster_without_claim() -> void:
	var before:=w.heir(p.realm,w.today)
	var res:=Law.shelter(w,p)
	check(res.ok,res.text)
	var c: Person=w.people[res.child]
	check(c.house!=p.house and not w.legal_child(p,c))
	eq(w.heir(p.realm,w.today),before)
	eq(c.gold,15.0)
	check(not Law.shelter(w,p).ok)
	eq(p.gold,185.0)
	check(not Law.receive(w,p,c,true).ok)
	check(w.is_player_court(c))
	check(Marriage.kin_problem(w,p,c)!="")
	var sister:=relative(8,p.id,true)
	check(Marriage.kin_problem(w,c,sister)!="")
	w.kill(p,w.today,[])
	check(not c.claims.has("realm:wessex"))


func test_customs_and_gender() -> void:
	p.culture="han"
	p.rite="vajra"
	son.female=true
	var first:=relative(12,p.id)
	eq(Law.tradition(w,p),"han")
	check(Law.problem(w,p,son,true).contains("已有"))
	first.traits.append("disinherited")
	for ch in w.children_of(p):
		ch.traits.append("disinherited")
	check(Law.receive(w,p,son,true).ok)
	check(son not in Succession.candidates_for(w,p,"partition",w.today,"male_only"))
	eq(Succession.candidates_for(w,p,"partition",w.today,"equal")[0],son)
	p.rite="sunni"
	eq(Law.tradition(w,p),"ward")
	var kid:=relative(7,kin.id)
	check(not Law.receive(w,p,kid,true).ok)
	check(Law.receive(w,p,kid,false).ok)
	eq(kid.house,kin.house)
	check(w.legal_child(kin,kid) and not w.legal_child(p,kid))


func test_recheck_consent_and_obstacle() -> void:
	var before:Dictionary=w.lineage.get("adoptions",{}).duplicate(true)
	kin.remember(p.id,"争吵",-250,w.today+365)
	check(not Law.receive(w,p,son,true).ok)
	kin.memories.clear()
	kin.remember(p.id,"同意",80,w.today+365)
	son.prisoner_of=kin.id
	check(not Law.receive(w,p,son,true).ok)
	son.prisoner_of=""
	son.traits.append("disinherited")
	check(not Law.receive(w,p,son,true).ok)
	eq(p.prestige,300.0)
	eq(w.lineage.get("adoptions",{}),before)
	check(not before.has(son.id))


func test_adopted_heir_dispute_and_settlement() -> void:
	var contender:=relative(16,p.id)
	w.realms.wessex.primogeniture=true
	check(Law.receive(w,p,son,true).ok)
	w.kill(p,w.today,[])
	var d:=Case.current(w,son)
	check(not d.is_empty())
	eq(d.rival,contender.id)
	son.gold=70
	var purse:=contender.gold
	var loaded:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save())))
	var h: Person=loaded.living[son.id]
	eq(Case.current(loaded,h).rival,contender.id)
	eq(loaded.relation(loaded.people[p.id],h),"嗣子")
	check(Case.settle(loaded,h,"grant",loaded.today).ok)
	eq(h.gold,25.0)
	eq(loaded.people[contender.id].gold,purse+45)
	check(not Case.settle(loaded,h,"grant",loaded.today).ok)
	check(loaded.people[contender.id].claims.has("realm:wessex"))
	eq(loaded.ruler("wessex"),h)


func test_dispute_time_and_death() -> void:
	var claimant:=relative(17,p.id)
	son.realm=p.realm
	w.realms.wessex.ruler_id=son.id
	Case.begin(w,p,son,p.realm,w.today,[])
	check(not Case.current(w,son).is_empty())
	check(not Case.settle(w,son,"lapse",w.today).ok)
	w.player=son.id
	Case.monthly(w,w.today+365,[])
	check(not Case.current(w,son).is_empty())
	Case.monthly(w,w.today+Case.TERM,[])
	check(Case.current(w,son).is_empty())
	check(claimant.weak_claims.has("realm:wessex"))
	Case.begin(w,p,son,p.realm,w.today,[])
	w.living.erase(claimant.id)
	Case.monthly(w,w.today+1,[])
	check(Case.current(w,son).is_empty())


func test_no_taking_player_family() -> void:
	var snapshot:=w.rng.state
	p.traits=["ambitious"]
	for ch in w.children_of(p):
		ch.traits.append("disinherited")
	var month:=posmod(hash(p.realm),12)
	Law.monthly(w,w.today,month,[])
	check(not w.legal_child(p,son))
	eq(w.rng.state,snapshot)
	w.player=""
	Law.monthly(w,w.today,month,[])
	check(w.legal_child(p,son))
	eq(w.rng.state,snapshot)


func test_pupil_and_formal_entry_are_separate() -> void:
	var child:=relative(10,kin.id)
	check(Law.receive(w,p,child,false).ok)
	check(not w.legal_child(p,child))
	check(Law.receive(w,p,child,true).ok)
	check(w.legal_child(p,child))
	eq(w.lineage.families[p.id].count(child.id),1)
	eq(w.legal_children(p).count(child),1)


func test_in_law_has_a_date_and_a_choice() -> void:
	p.culture="yamato"
	p.rite="vajra"
	var d:=relative(21,p.id,true)
	var man:=w.make_noble("yamato",false,25,w.today,"vajra")
	w._register(man)
	w.marry(man,d,w.today,[])
	man.traits=[]
	man.remember(p.id,"愿意承家",100,w.today+500*365)
	check(not Law.receive(w,p,man,true).ok)
	w.today=1200*365
	check(Law.receive(w,p,man,true).ok)
	eq(man.house,p.house)
	eq(w.relation(p,man),"婿养子")
	eq(man.spouse,d.id)


func test_player_controls_formal_household() -> void:
	check(Law.receive(w,p,son,true).ok)
	kin.liege_realm="wessex"
	eq(w.is_player_court(son),true)
	w.player=kin.id
	eq(w.is_player_court(son),false)
	w.player=p.id
	check(not Law.petition(w,kin,false,true).ok)


func test_player_does_not_start_dispute_by_ai() -> void:
	var c:=relative(20,p.id)
	c.traits=["ambitious"]
	w.player=c.id
	w.realms.wessex.ruler_id=son.id
	son.realm=p.realm
	Case.begin(w,p,son,p.realm,w.today,[])
	check(Case.current(w,son).get("rival","")!=c.id)
	w.lineage.erase("challenges")
	w.player=""
	Case.begin(w,p,son,p.realm,w.today,[])
	eq(Case.current(w,son).rival,c.id)
	w.player=c.id
	check(Case.settle(w,son,"withdraw",w.today).ok)
	check(Case.current(w,son).is_empty())
	check(not c.weak_claims.has("realm:wessex"))
