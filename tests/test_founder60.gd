extends TestCase
const D:=preload("res://scripts/founder_draft.gd")
const YEAR:=GameDate.YEAR_DAYS
var w:World


func before_each() -> void:
	w=World.load_867(7,{"wars":"on","generate_families":"ai"},false,RegionAtlas.CURRENT)


func reload_world() -> void:
	w=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func test_draft_does_not_consume_world_state() -> void:
	var next:=w._next_id
	var state:=w.rng.state
	var n:=w.people.size()
	var houses:=w.houses.size()
	var d:=D.new(w,"yunzhou")
	for id in d.cultures:
		d.p.culture=id
		d.new_name()
		d.new_face()
		check(not d.p.name.is_empty())
		check(not Portrait.make(d.p.looks(w.today)).is_empty())
	eq(w.rng.state,state)
	eq(w._next_id,next)
	eq(w.people.size(),n)
	eq(w.houses.size(),houses)
	eq(w.player,"")
	eq(w.service.s.camps.size(),0)


func test_inconsistent_draft_cannot_create_a_family() -> void:
	var d:=D.new(w,"samarra")
	var n:=w.people.size()
	d.sons=1
	check(not d.begin().ok)
	d.sons=0
	d.family="  "
	check(not d.begin().ok)
	d.family="河畔家族"
	d.traits=["brave","craven"]
	check(not d.begin().ok)
	d.traits=["brave"]
	check(d.toggle("craven")!="")
	d.sons=6
	d.married=true
	d.age=19
	check(not d.begin().ok)
	d.age=35
	w.player=w.ruler("wessex").id
	check(not d.begin().ok)
	eq(w.people.size(),n)


func test_custom_family_joins_camp_and_keeps_its_emblem() -> void:
	var d:=D.new(w,"yunzhou")
	var prior:String=w.by_id.yunzhou.lord
	d.p.female=true
	d.p.name="阿云"
	d.family="云中赵氏"
	d.married=true
	d.daughters=2
	d.sons=1
	d.field=3
	d.design=6
	d.silver=true
	d.gift=2
	d.p.dna.hair="auburn"
	var start:=d.begin()
	check(start.ok,start.text)
	w.player=d.p.id
	check(not d.begin().ok)
	eq(w.by_id.yunzhou.lord,prior)
	eq(w.me().gold,12)
	eq(w.me().prestige,30)
	eq(w.service.camp(w.me()).at,"yunzhou")
	var partner:=w.me().spouse
	check(w.service.depart(w.me(),"daizhou",0).ok)
	reload_world()
	var p:=w.me()
	check(p.has_trait("intellect_good_2"))
	eq(p.name,"阿云")
	eq(p.dna.hair,"auburn")
	eq(p.spouse,partner)
	eq(w.living[partner].spouse,p.id)
	eq(w.house_name(p.house),"云中赵氏")
	eq(w.houses[p.house].design,15)
	eq(w.houses[p.house].color.to_html(),Color(D.COLORS[3]).to_html())
	eq(w.kids_of[p.id].size(),3)
	var girls:=0
	for id in w.kids_of[p.id]:
		var q:Person=w.people[id]
		eq(q.house,p.house)
		eq(q.mother,p.id)
		eq(q.father,partner)
		check(q.age(w.today)+18<=p.age(w.today))
		girls+=int(q.female)
	eq(girls,2)
	var until:int=w.service.camp(p).job.until
	w.advance(until-w.today,until)
	eq(w.service.camp(p).done,1)
	eq(w.service.camp(p).at,"daizhou")
	check(p.gold>12)


func test_local_vassal_not_sovereign() -> void:
	var d:=D.new(w,"yunzhou")
	d.role="lord"
	var old:=d.previous()
	var who:=w.ruler("tang")
	var count:=w.lands_of(old).size()
	var relatives:=w.kids_of.get(old.id,[]).duplicate() as Array
	var spouse:=old.spouse
	var folk:String=w.by_id.yunzhou.folk
	var faith:String=w.by_id.yunzhou.rite
	d.p.rite="sunni"
	d.p.culture="persian"
	d.married=true
	d.sons=1
	d.daughters=1
	check(d.begin().ok)
	eq(w.ruler("tang"),who)
	eq(w.by_id.yunzhou.lord,d.p.id)
	eq(d.p.liege_realm,"tang")
	eq(w.liege_of(d.p),who)
	eq(w.lands_of(d.p).size(),count)
	eq(w.by_id.yunzhou.rite,faith)
	eq(w.by_id.yunzhou.folk,folk)
	eq(d.p.rite,"sunni")
	eq(d.p.culture,"persian")
	eq(old.spouse,spouse)
	eq(w.kids_of.get(old.id,[]),relatives)
	check(old.alive and not w.is_landed(old))
	eq(w.kids_of[d.p.id].size(),2)
	check(w.service.camp(d.p).is_empty())


func test_crown_handover_keeps_family_and_real_succession() -> void:
	var d:=D.new(w,"yunzhou")
	var lord:String=w.by_id.yunzhou.lord
	var old:=w.ruler("tang")
	var old_house:=old.house
	var family:Array=w.kids_of.get(old.id,[]).duplicate()
	var spouse:=old.spouse
	var holdings:=w.lands_of(old).size()
	d.role="king"
	d.p.female=true
	d.p.name="明月"
	d.family="河东郭氏"
	d.married=true
	d.sons=1
	check(d.begin().ok)
	w.player=d.p.id
	var id:=d.p.id
	eq(w.by_id.yunzhou.lord,lord)
	eq(w.by_id.changan.lord,id)
	eq(w.lands_of(d.p).size(),holdings)
	eq(w.ruler("tang"),d.p)
	eq(w.dynasties.house_head(d.p.house),d.p)
	check(not w.is_landed(old))
	eq(old.realm,"")
	var heir:String=w.kids_of[id][0]
	eq(w.heir("tang",w.today).id,heir)
	reload_world()
	eq(w.ruler("tang"),w.me())
	eq(w.people[old.id].house,old_house)
	eq(w.people[old.id].spouse,spouse)
	eq(w.kids_of.get(old.id,[]),family)
	w.kill(w.me(),w.today,[])
	eq(w.ruler("tang").id,heir)
	check(w.living.has(old.id))
	check(w.living[heir].mother==id)


func test_starting_war_and_personal_followers() -> void:
	var prior:=w.ruler("great_army")
	var d:=D.new(w,w.realms.great_army.capital)
	d.role="king"
	var ids:=w.warfare.wars.map(func(m):return m.id)
	var men:=w.troops.of(prior).size()
	check(men>0 and not ids.is_empty())
	check(d.begin().ok)
	w.player=d.p.id
	check(w.warfare.is_at_war(w.player))
	check(not w.warfare.is_at_war(prior.id))
	eq(w.troops.of(d.p).size(),men)
	eq(w.troops.of(prior).size(),0)
	eq(w.warfare.wars.map(func(m):return m.id),ids)
	reload_world()
	check(w.warfare.is_at_war(w.player))
	w.advance(35,w.today+35)
	check(w.people[prior.id].alive)


func test_cannot_confirm_stale_choice() -> void:
	var d:=D.new(w,"yunzhou")
	d.role="lord"
	var before:=w.people.size()
	d.owner="unknown"
	check(not d.begin().ok)
	eq(w.people.size(),before)
	eq(w.player,"")


func test_custom_leader_still_receives_persian_episode() -> void:
	var d:=D.new(w,"zarang")
	d.role="king"
	d.p.rite="sunni"
	check(d.begin().ok)
	w.player=d.p.id
	d.p.gold=60
	w.today=World.Chronicle.by_id.rh_879_zarang.at
	var ev:=[]
	w.chronicle.on_day(w,w.today,ev)
	check(ev.any(func(e):return e.type=="chronicle" and e.entry.id=="rh_879_zarang" and e.entry.get("pending",false) and e.entry.sender==w.player))
