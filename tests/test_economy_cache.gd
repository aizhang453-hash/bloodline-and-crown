extends TestCase
## 当月结构相同的郡可沿用产需，变化和读档后仍要与全量重算一致。


func test_district_changes() -> void:
	var w := World.load_867(37)
	var c: Dictionary = w.by_id.hampshire
	var p: Dictionary = c.places[0]
	var village := Land._new_district("village")
	p.districts = [village, Land._new_district("walls")]
	p.size = 99.0
	var first := w.trade._production(c)
	var old_food: float = w.land.food(c)[0]
	village.builds.field = 1
	var after := w.trade._production(c)
	check(after.made.grain > first.made.grain)
	check(w.land.food(c)[0] > old_food)
	village.builds.field = 2
	check(w.trade._production(c).made.grain > after.made.grain)
	p.size = 100.0
	var town := w.trade._production(c)
	check(town.need.stone > 0.0)
	p.size = 99.0
	check(not w.trade._production(c).need.has("stone"))
	c.lodes.iron = 42.0
	eq(w.trade._production(c).made, w.trade.makes(c))


func test_warm_and_cold_simulation() -> void:
	var hot := World.load_867(37)
	var cold := World.load_867(37)
	for m in 6:
		for w: World in [hot, cold]:
			if w == cold:
				w.land._profiles.clear()
				w.trade._routes.clear()
				w.trade._output.clear()
				w.cultures._candidates.clear()
			w.today = GameDate.to_day(867, m+1, 1)
			w.trade.monthly(w.today, [])
			w.land.monthly(w.today, [])
			w.cultures.monthly(w.today, [])
		eq(hot.land.rng.state, cold.land.rng.state)
		eq(hot.cultures.rng.state, cold.cultures.rng.state)
		check(hot.trade.markets == cold.trade.markets)
		check(hot.land.to_save() == cold.land.to_save())
		check(hot.cultures.to_save() == cold.cultures.to_save())
