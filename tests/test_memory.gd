extends TestCase
var w:World
var m:Remembrance
var h:Person

func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,["persia"])
	w.player=w.ruler("wessex").id
	h=w.me()
	h.gold=100
	m=w.memory


func test_publisher() -> void:
	check(m.compose(h,h).ok)
	check(not m.compose(h,h).ok)
	check(not m.publish(h).ok)
	check(m.commission(h).ok)
	check(not m.commission(h).ok)
	for i in 8:
		w.today+=45
		m.monthly([])
	eq(m.s.tales[h.house].heard.size(),9)
	var before:=h.prestige
	check(m.publish(h).ok)
	eq(h.prestige,before+120)
	check(not m.publish(h).ok)
	check(not m.compose(h,h).ok)
	check(m.monument(h).ok)
	check(not m.monument(h).ok)


func test_inherited_manuscript() -> void:
	check(m.compose(h,h).ok)
	var family:=h.house
	w.kill(h,w.today,[])
	var next:=w.ruler("wessex")
	eq(family,next.house)
	w.player=next.id
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	for i in 2:
		re.today+=91
		re.memory.monthly([])
	check(re.memory.publish(re.me()).ok)
	eq(re.memory.s.books[family][0].hero,h.id)


func test_two_rites_only_one_choice() -> void:
	var q:Person=w.people.alfred
	w.kill(q,w.today,[])
	check(m.mourners(h).has(q))
	h.stress=50
	check(m.funeral(h,q,true).ok)
	eq(h.gold,85.0)
	eq(h.stress,25.0)
	check(not m.funeral(h,q,false).ok)


func test_neighbour_and_relief() -> void:
	var id:=w.activities.home(h)
	m.strike(id)
	w.today+=70
	m.monthly([])
	eq(m.s.sick.size(),2)
	check(m.relief(h,id).ok)
	check(not m.relief(h,id).ok)
	w.today+=46
	m.monthly([])
	check(not m.s.sick.has(id))
	m.strike(id)
	check(not m.s.sick.has(id))


func test_aided_before_movement() -> void:
	var id:=w.activities.home(h)
	m.strike(id)
	check(not m.relief(w.ruler("saffarid"),id).ok)
	check(m.relief(h,id).ok)
	w.today+=65
	m.monthly([])
	check(m.s.sick.is_empty())


func test_chronicle_starts_only_one_event_per_county() -> void:
	var d:=GameDate.to_day(1348,1,1)
	w.today=d
	w.chronicle.on_day(w,d,[])
	check(m.s.sick.has("dorset"))
	var size:int=m.s.sick.size()
	m.strike("dorset")
	eq(m.s.sick.size(),size)
