extends TestCase
var w:World
var g:EasternCourts
var k:Person
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	g=w.orient
	k=w.ruler("tang")
	w.player=k.id
	k.gold=100


func test_page() -> void:
	eq(w.counties.size(),740)
	eq(w.ruler("heian_court").name,"惟仁")
	eq(w.ruler("silla").name,"金膺廉")
	eq(w.government(w.ruler("angkor")),"mandala")
	eq(w.by_id.taihe.holder,"nanzhao")
	var pm:=ProvinceMap.new()
	pm.page(w.atlas,3)
	for c in w.counties:
		if c.get("sheet",0)==3:
			eq(pm.index_at(c.seat),c.index,c.name)
			check(is_finite(w.warfare.days_between("changan",c.id)),c.name)
	check(is_finite(w.warfare.days_between("hampshire","changan")))


func test_mandate() -> void:
	eq(g.central(k.realm).size(),150)
	check(not g.claim(k,[]).ok)
	var p:=w.ruler("nanzhao")
	w.transfer_county(w.by_id.changan,p.realm,p,w.today,[])
	w.today=GameDate.to_day(868,1,1)
	g.monthly([])
	eq(g.s.mandate,"")
	check(not g.claim(p,[]).ok)
	w.transfer_county(w.by_id.changan,k.realm,k,w.today,[])
	k.prestige=175
	check(g.claim(k,[]).ok)
	eq(g.s.mandate,"tang")


func test_exams_and_save() -> void:
	check(g.examine(k).ok)
	check(not g.examine(k).ok)
	var p:Person=g.ranking()[0]
	eq(w.service.s.merit[p.id],30)
	check(w.service.appoint(k,"youzhou",p).ok)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(re.orient.ranking()[0].id,p.id)
	eq(re.service.post(re.people[p.id]),"youzhou")
	check(re.orient.build(re.me(),"changan").ok)
	check(not re.orient.build(re.me(),"changan").ok)


func test_clans() -> void:
	var p:=w.ruler("heian_court")
	w.player=p.id
	p.prestige=80
	var q:Person=w.service.candidates(p)[0]
	check(g.sponsor(p,q).ok)
	check(not g.sponsor(p,q).ok)
	w.today=g.s.regent.end
	g.monthly([])
	check(g.s.regent.is_empty())


func test_temple_city() -> void:
	var p:=w.ruler("angkor")
	w.player=p.id
	p.gold=30
	check(not g.tributary(p,"taihe").ok)
	check(g.build(p,"harihara").ok)
	w.ruler("nanzhao").remember(p.id,"亲近",100,w.today+500,true)
	check(g.tributary(p,"taihe").ok)
	check(not g.tributary(p,"taihe").ok)
	w.today=GameDate.to_day(868,1,1)
	g.monthly([])
	eq(p.gold,23)
