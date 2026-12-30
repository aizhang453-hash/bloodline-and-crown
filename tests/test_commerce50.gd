extends TestCase
var w: World
var g: MerchantHouses
var p: Person
var f: Dictionary
var house: String
var q: Person
var t: Dictionary


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	g = w.merchants
	p = g.start("london")
	w.player = p.id
	f = g.shop(p)
	house = g.competition.rivals(p)[0]
	q = g.competition.rival(p,house)
	t = g.shop(q)


func saved() -> World:
	return World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))


func test_weighted_allocation_and_capacity() -> void:
	var bids := [{"id":"a","score":3,"limit":9},{"id":"b","score":1,"limit":9}]
	eq(g.Exchange.split(8,bids),{"a":6,"b":2})
	bids[0].limit = 4
	eq(g.Exchange.split(8,bids),{"a":4,"b":4})
	bids[1].limit = 1
	eq(g.Exchange.split(8,bids),{"a":4,"b":1})
	for n in 14:
		var total := 0
		var result := g.Exchange.split(n,bids)
		for b in bids:
			check(result[b.id]<=b.limit and result[b.id]>=0)
			total += int(result[b.id])
		eq(total,mini(5,n))


func test_no_stock_and_stale_quote() -> void:
	has_text(g.offer(p,"bodmin","lead").why,"余货")
	check(not g.ship(p,"bodmin","lead").ok)
	check(g.offer(p,"london","wool").is_empty())
	var x := g.offer(p,"bodmin","leather")
	check(x.share.bids.size()==3)
	check(g.ship(q,x.at,x.key).ok)
	var changed := g.offer(p,x.at,x.key)
	if x.lots==changed.lots and x.cost==changed.cost:
		x.cost += 1
	check(not g.ship(p,x.at,x.key,x).ok)
	eq(p.gold,40)
	eq(f.active,0)
	check(g.ship(p,x.at,x.key,changed).ok)
	check(not g.ship(p,x.at,x.key).ok)
	check(g.exchange.reserved("cornwall","leather")<=x.want)
	check(g.expand(p,"london").ok)
	check(not g.ship(p,x.at,"wool").ok)


func test_shipment_cache_and_round_trip() -> void:
	var x := g.offer(p,"bodmin","leather")
	var count := w.trade.supply("essex","leather")
	var made: float = w.trade.markets.cornwall.goods.leather.make
	check(g.ship(p,x.at,x.key,x).ok)
	eq(w.trade.supply("essex",x.key),count-x.lots)
	eq(w.trade.markets.cornwall.goods.leather.make,made)
	eq(g.offer(q,x.at,x.key).want,x.want-x.lots)
	var goods: Dictionary = w.trade.markets.essex.goods.duplicate(true)
	w.trade.recount()
	eq(w.trade.markets.essex.goods,goods)
	var re := saved()
	eq(re.trade.supply("essex",x.key),count-x.lots)
	eq(re.merchants.shop(re.me()).active,1)
	re.today = x.due
	re.merchants.deliver([])
	re.merchants.deliver([])
	eq(re.me().gold,40+x.profit)
	eq(re.trade.orders("cornwall",x.key).remaining,x.want-x.lots)
	eq(re.trade.markets.cornwall.goods.leather.make,made+x.lots)
	re.trade.recount()
	eq(re.trade.markets.cornwall.goods.leather.make,made+x.lots)
	re.trade.clear_freight()
	eq(re.trade.supply("essex",x.key),count)
	eq(re.trade.markets.cornwall.goods.leather.make,made)


func test_failed_delivery_returns_only_the_goods() -> void:
	var x := g.offer(p,"bodmin","leather")
	var count := w.trade.supply("essex",x.key)
	check(g.ship(p,x.at,x.key).ok)
	w.by_id.bodmin.occupier="wessex"
	w.today = x.due
	g.deliver([])
	g.deliver([])
	eq(w.trade.supply("essex",x.key),count)
	eq(w.trade.orders("cornwall",x.key).arrived,0)
	eq(p.gold,40-x.freight)
	eq(f.expertise,{})
	eq(f.calls,{})


func test_old_contract_no_phantom_cargo() -> void:
	var data := w.to_save()
	data.merchants = {"cities":{"london":g.s.cities.london.duplicate(true)},"companies":{},"shipments":[{"house":p.house,"from":"london","at":"bodmin","key":"leather","cost":12,"sales":16,"lots":2,"due":w.today+5,"freight":1}]}
	data.merchants.cities.london.erase("rivals")
	data.merchants.companies[p.house] = {"home":"london","master":p.id,"trade":0,"standing":0,"net":0,"lv":1,"posts":{},"log":[],"office":false,"election":false}
	data.trade.erase("freight")
	var re := World.from_save(JSON.parse_string(JSON.stringify(data,"",false,true)))
	var a := re.merchants
	eq(a.s.cities.london.rivals,[])
	eq(a.shop(re.me()).active,1)
	re.today += 6
	a.deliver([])
	eq(re.me().gold,56)
	eq(re.trade.freight,{})
	a.competition.open_month([])
	eq(a.s.cities.london.rivals.size(),2)
	eq(a.shop(re.me()).active,0)


func test_family_steward_and_profession() -> void:
	var kin: Person = w.house_members(p.house)[1]
	check(not g.exchange.appoint(p,q.id,"train").ok)
	check(g.exchange.appoint(p,kin.id,"haul").ok)
	check(g.exchange.capacity(p)>2)
	check(g.exchange.appoint(p,kin.id,"train").ok)
	var x := g.offer(p,"bodmin","leather")
	check(x.xp>=2)
	check(g.ship(p,x.at,x.key).ok)
	check(g.exchange.appoint(p,p.id,"bargain").ok)
	w.today = x.due
	g.deliver([])
	eq(f.expertise[x.key],x.xp)
	eq(f.calls.cornwall.leather,1)
	var old := g.exchange.strength(p,x.at,x.key)
	check(g.expand(p,x.at).ok)
	eq(f.standing,8)
	eq(g.exchange.strength(p,x.at,x.key),old+10+1)  # 分号加十点，另五点商誉折合一点
	check(g.prefer(p,"canterbury","wool").ok)
	eq(f.route.key,"wool")
	check(g.prefer(p,"","").ok)
	eq(f.route,{})


func test_charter_revocation_preserves_orders() -> void:
	var c := g.competition
	p.gold = 100
	f.standing = 45
	check(not c.charter(p,"cornwall","leather").ok)
	var x := g.offer(p,"bodmin","leather")
	check(g.ship(p,x.at,x.key).ok)
	w.today = x.due
	g.deliver([])
	# 本家已卸货，撤回常跑安排，保证同行能在专营生效前装货。
	check(g.prefer(p,"","").ok)
	check(g.ship(q,x.at,x.key).ok,"许可前发货")
	check(c.charter(p,"cornwall","leather","").ok,"新授专营")
	check(not c.charter(p,"cornwall","leather","").ok)
	has_text(g.offer(q,x.at,x.key).why,"专营")
	check(not g.offer(q,x.at,"wool").why.contains("专营"))
	check(not c.charter(q,"cornwall","leather").ok)
	w.today += x.days
	g.deliver([])
	eq(t.trade,1)
	var owner := w.trade.owner_of("cornwall")
	owner.prestige = 60
	check(not c.rescind(q,"cornwall","leather",p.house).ok)
	check(c.rescind(owner,"cornwall","leather",p.house).ok)
	eq(owner.prestige,30)
	check(not c.rescind(owner,"cornwall","leather",p.house).ok)
	check(c.charter(p,"cornwall","leather").ok)
	t.standing = 45
	w.today += 2*g.YEAR
	check(c.charter(q,"cornwall","leather",p.house).ok)
	eq(c.right(q,"cornwall","leather").house,"")


func test_rival_and_player_inherit_independently() -> void:
	t.standing = 45
	q.gold = 100
	t.calls.cornwall = {"leather":1}
	t.expertise.leather = 9
	check(g.competition.charter(q,"cornwall","leather").ok)
	check(g.ship(q,"bodmin","leather").ok)
	var expected: Dictionary = g.s.shipments[0]
	var id: String = t.manager
	w.kill(q,w.today,[])
	var next := g.competition.rival(p,house)
	check(next!=null)
	if next==null:
		return
	eq(next.id,id)
	eq(g.shop(next).expertise.leather,9)
	eq(g.shop(next).active,1)
	check(g.competition.right(next,"cornwall","leather").own)
	f.standing = 45
	f.calls.essex = {"wool":1}
	check(g.competition.charter(p,"essex","wool").ok)
	w.kill(p,w.today,[])
	var heir: Person = w.living[f.master]
	check(g.competition.right(heir,"essex","wool").own)
	eq(g.exchange.steward(heir),heir)
	w.today = expected.due
	g.deliver([])
	eq(t.trade,1)
	eq(t.active,0)


func test_plans_save_retaliation_and_defense() -> void:
	f.standing = 45
	t.expertise.wool = 7
	check(g.competition.plot(p,house,"learn").ok)
	check(not g.competition.plot(p,house,"combine").ok)
	var save := saved()
	var a := save.merchants
	var x: Dictionary = a.s.plans[p.house]
	save.today = x.due-1
	a.monthly([])
	check(a.shop(save.me()).expertise.is_empty())
	save.today += 1
	a.monthly([])
	a.monthly([])
	eq(a.shop(save.me()).expertise.wool,4)
	eq(a.s.plans[house].target,p.house)
	check(a.competition.watch(save.me()).ok)
	check(not a.competition.watch(save.me()).ok)
	save.today += 61
	a.monthly([])
	eq(a.shop(save.me()).hampered,0)
	check(a.s.plans.is_empty())


func test_intercept_discounts_and_expiry() -> void:
	var c := g.competition
	f.standing = 45
	p.gold = 150
	f.trade = 5
	var first := g.exchange.strength(p,"bodmin","leather")
	var other := g.exchange.strength(q,"bodmin","leather")
	check(c.plot(p,house,"divert").ok)
	w.today += 60
	c.resolve([])
	eq(g.exchange.strength(p,"bodmin","leather"),first+10)
	eq(g.exchange.strength(q,"bodmin","leather"),maxi(1,int(other/2.0)))
	w.today += g.YEAR
	c.resolve([])
	check(not c.merge_quote(p,house).discounted)
	check(c.plot(p,house,"combine").ok)
	w.today += 120
	c.resolve([])
	check(c.merge_quote(p,house).discounted)
	var price: int = c.merge_quote(p,house).cost
	w.today += g.YEAR
	check(c.merge_quote(p,house).cost>price)


func test_buyout_transfers_assets_and_inflight_once() -> void:
	var c := g.competition
	p.gold = 250
	q.gold = 150
	check(not c.merge(p,house).ok)
	f.trade = 4
	f.standing = 45
	t.standing = 45
	t.trade = 4
	t.expertise.leather = 8
	t.calls.cornwall = {"leather":1}
	check(g.expand(q,"bodmin").ok)
	check(c.charter(q,"cornwall","leather").ok)
	var prev := c.merge_quote(p,house)
	check(g.ship(q,"bodmin","leather").ok)
	var item: Dictionary = g.s.shipments[0]
	check(not c.merge(p,house,prev).ok)
	var deal := c.merge_quote(p,house)
	var seller := q.gold
	check(c.merge(p,house,deal).ok)
	eq(q.gold,seller+deal.cost)
	eq(p.gold,250-deal.cost)
	eq(item.house,p.house)
	eq(item.basis,item.sales)
	eq(deal.receivables,item.sales)
	eq(f.active,1)
	check(f.posts.has("bodmin"))
	eq(f.expertise.leather,8)
	eq(f.calls.cornwall.leather,1)
	check(c.right(p,"cornwall","leather").own)
	check(g.shop(q).is_empty() and q.alive)
	check(not c.merge(p,house).ok)
	w.today = item.due
	g.deliver([])
	g.deliver([])
	eq(f.trade,5)
	eq(f.net,0,"已按应收价买下，到账不能重复赚取旧东家的差价")
	eq(f.active,0)
	eq(p.gold,250-deal.cost+item.sales)
	eq(c.rivals(p).size(),1)
	w.today += g.YEAR
	c.open_month([])
	eq(c.rivals(p).size(),2)
	check(not house in c.rivals(p))


func test_real_month_opens_then_ai_reinvests() -> void:
	check(g.ship(p,"bodmin","leather").ok)
	w.advance(32,w.today+32)
	eq(f.trade,1)
	check(g.s.shipments.any(func(z: Dictionary) -> bool:return z.house==house))
	for i in 19:
		w.today += 31
		g.deliver([])
		g.competition.open_month([])
		g.monthly([])
	for name in g.competition.rivals(p):
		var shop: Dictionary = g.s.companies[name]
		check(shop.trade>=6)
		check(not shop.posts.is_empty())
		check(shop.lv>1)
		check(not shop.expertise.is_empty())
	check(not g.s.rights.is_empty())


func test_buyout_does_not_rewrite_return_terms() -> void:
	p.gold = 250
	f.trade = 3
	f.standing = 45
	var x := g.offer(q,"bodmin","leather")
	check(g.ship(q,x.at,x.key,x).ok)
	check(g.competition.merge(p,house).ok)
	var before := p.gold
	var re := saved()
	re.by_id.bodmin.occupier = "wessex"
	re.today = x.due
	re.merchants.deliver([])
	var refund := int(x.cost)-int(x.freight)
	eq(re.me().gold,before+refund)
	eq(re.merchants.shop(re.me()).net,refund-x.sales)
	eq(re.merchants.shop(re.me()).active,0)
	eq(re.trade.orders("cornwall",x.key).arrived,0)
