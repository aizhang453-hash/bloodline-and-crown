extends TestCase
var w:World
var g:MerchantHouses
var p:Person
func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	g=w.merchants
	p=g.start("london")
	w.player=p.id


func test_profit_save_once() -> void:
	var x:Dictionary=g.offers(p)[0]
	check(x.profit>0)
	check(g.ship(p,x.at,x.key).ok)
	check(not g.ship(p,x.at,x.key).ok)
	var re:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	re.today=x.due
	re.merchants.deliver([])
	re.merchants.deliver([])
	eq(re.me().gold,40+x.profit)
	eq(re.merchants.shop(re.me()).trade,1)
	check(re.merchants.expand(re.me(),x.at).ok)
	check(not re.merchants.expand(re.me(),x.at).ok)


func test_occupation_and_freight() -> void:
	var x:=g.offer(p,"changan","wool")
	check(x.days>150)
	check(g.ship(p,"changan","wool").ok)
	w.by_id.changan.occupier="nanzhao"
	w.today=x.due
	g.deliver([])
	eq(p.gold,40-x.freight)
	eq(g.shop(p).trade,0)
	eq(g.shop(p).active,0)


func test_election_loss_and_return() -> void:
	var f:=g.shop(p)
	var d:Dictionary=g.s.cities.london
	check(g.campaign(p).ok)
	check(not g.campaign(p).ok)
	w.today=d.term
	g.monthly([])
	check(not f.office)
	eq(g.shop(p).master,p.id)
	check(not g.works(p,"hall").ok)
	f.standing=45
	check(g.campaign(p).ok)
	w.today=d.term
	g.monthly([])
	check(f.office)
	check(g.works(p,"hall").ok)
	check(not g.works(p,"hall").ok)
	w.today=d.term
	g.monthly([])
	check(not f.office)
	check(g.campaign(p).ok)
	eq(w.player,p.id)


func test_household_keeps_company() -> void:
	check(g.expand(p,"london").ok)
	var x:Dictionary=g.offers(p)[0]
	check(g.ship(p,x.at,x.key).ok)
	var ev:=[]
	w.kill(p,w.today,ev)
	var next:Person=w.people[g.s.companies[p.house].master]
	check(next.id!=p.id)
	eq(g.shop(next).lv,2)
	check(ev.any(func(e:Dictionary)->bool:return e.type=="office_heir"))
	w.today=x.due
	g.deliver([])
	eq(g.shop(next).trade,1)


func test_lord_may_invest() -> void:
	var k:=w.ruler("heian_court")
	k.gold=20
	check(g.establish(k).ok)
	check(not g.establish(k).ok)
	eq(k.gold,5)
	eq(w.title_of(k),"日本天皇")
