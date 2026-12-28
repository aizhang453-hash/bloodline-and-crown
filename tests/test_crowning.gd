extends TestCase
var w:World
var k:Person
var g:Crowning
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"})
	k=w.ruler("wessex")
	w.player=k.id
	g=w.crowning
	k.gold=90


func test_exclusive_and_interrupted() -> void:
	check(g.start(k,"peace",false).ok)
	check(not g.start(k,"mercy",true).ok)
	w.by_id[w.activities.home(k)].occupier="mercia"
	g.daily([])
	check(g.ceremony(k).is_empty())
	eq(k.gold,84)


func test_invite_and_save() -> void:
	var q:Person=g.guests(k)[0]
	check(g.invite(k,q).ok)
	check(g.start(k,"peace",true).ok)
	check(g.decide(q,k,0).ok)
	check(not g.decide(q,k,0).ok)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var d:=re.crowning.ceremony(re.me())
	re.today=d.day
	re.crowning.daily([])
	eq(d.state,"pledged")
	eq(d.count,1)
	re.today=d.day
	re.crowning.daily([])
	eq(d.state,"kept")
	check(not re.crowning.start(re.me(),"peace",false).ok)


func test_oath_failure() -> void:
	check(g.start(k,"mercy",false).ok)
	w.today+=60
	g.daily([])
	var d:=g.ceremony(k)
	check(g.contribute(k).ok)
	check(not g.contribute(k).ok)
	k.gold=-1
	w.today=d.day
	g.daily([])
	eq(d.state,"broken")
	var n:=k.prestige
	g.daily([])
	eq(k.prestige,n)


func test_visitor() -> void:
	w.player="aethelwulf_berkshire"
	g.monthly([])
	check(g.ceremony(k).get("attend",[]).has(w.player))
	check(g.decide(w.me(),k,1).ok)
