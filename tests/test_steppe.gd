extends TestCase
var w:World
var g:Pastures
var k:Person
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,["persia","steppe"])
	g=w.steppe
	k=w.ruler("karluk")
	w.player=k.id
	k.gold=100


func test_map_and_routes() -> void:
	eq(w.counties.size(),186)
	eq(w.government(k),"nomad")
	eq(k.rite,"tengri")
	eq(g.herds().size(),5)
	var pm:=ProvinceMap.new()
	pm.page(w.atlas,2)
	for c in w.counties:
		if c.get("sheet",0)==2:
			eq(pm.index_at(c.seat),c.index,c.name)
			check(is_finite(w.warfare.days_between("shash",c.id)),c.name)
	check(is_finite(w.warfare.days_between("hampshire","deluun")))


func test_pasture_limit_and_seasons() -> void:
	check(g.manage(k,"move","talas").ok)
	check(not g.manage(k,"move","suyab").ok)
	check(not g.manage(k,"move","deluun").ok)
	check(g.manage(k,"hay").ok)
	check(not g.manage(k,"sell").ok)
	var a:=g.herd(k.realm,g.herds())
	w.today=GameDate.to_day(867,12,1)
	g.monthly([])
	eq(a.hay,0)
	var n:int=a.stock
	g.monthly([])
	eq(a.stock,n)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	eq(re.steppe.s.camps.karluk.at,"talas")
	eq(re.steppe.s.camps.karluk.stock,n)


func test_support_and_title() -> void:
	k.prestige=500
	var a:=g.herd(k.realm,g.herds())
	a.stock=200
	check(not g.proclaim(k,[]).ok)
	check(g.manage(k,"fair").ok)
	check(g.pledge(k,"oguz").ok)
	check(g.pledge(k,"kimek").ok)
	check(not g.pledge(k,"kimek").ok)
	eq(g.votes(k.realm,g.herds()),15)
	check(g.proclaim(k,[]).ok)
	check(not g.proclaim(k,[]).ok)
	eq(g.s.winner,k.id)
	w.today=GameDate.to_day(1178,1,1)
	g.monthly([])
	check(w.living.has(g.s.temujin))
	eq(g.s.winner,k.id)


func test_temujin_rules() -> void:
	w.today=GameDate.to_day(1177,1,1)
	g.monthly([])
	eq(g.s.temujin,"")
	w.today=GameDate.to_day(1178,1,1)
	w.rules.timeline="free"
	g.monthly([])
	eq(g.s.temujin,"")
	w.rules.timeline="historical"
	var ev:=[]
	g.monthly(ev)
	var p:Person=w.people[g.s.temujin]
	eq(p.name,"铁木真")
	eq(p.age(w.today),16)
	eq(g.s.winner,"")
	check(not ev.any(func(e:Dictionary)->bool:return e.type=="war"))
	var count:=w.people.size()
	g.monthly([])
	eq(w.people.size(),count)


func test_no_player_land_taken() -> void:
	w.player=w.ruler("shiwei").id
	var n:=w.counties_of("shiwei").size()
	w.today=GameDate.to_day(1178,1,1)
	g.monthly([])
	eq(w.counties_of("shiwei").size(),n)
	eq(w.people[g.s.temujin].realm,"")
