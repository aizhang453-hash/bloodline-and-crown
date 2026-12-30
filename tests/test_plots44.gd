extends TestCase
## 密谋分工与反间。所有行动都经实际开局和存档的接口。
var w: World
var ig: Intrigue
var p: Person
var t: Person
var s: Dictionary
var q: Person
var ev := []


func before_each() -> void:
	w = World.load_867(7,{"wars":"off"})
	p = w.ruler("wessex")
	t = w.ruler("mercia")
	p.gold = 100
	t.gold = 100
	w.player = p.id
	ig = w.intrigue
	s = ig.schemes[ig.start(p,t,"murder",w.today,ev).scheme]
	q = w.vassals_of(t)[0]


func _hire() -> void:
	q.friends.append(p.id)
	q.rivals.append(t.id)
	check(ig.invite(s,q,w.today).ok)
	eq(ig.plots.member(s,q.id).deal,"free")


func _pick(a: Person, op: String, id := "") -> Dictionary:
	return ig.plots.order(a,s,op,id,w.today,ev)


func _force_roll(odds: int, win := true) -> void:
	var probe := RandomNumberGenerator.new()
	for n in range(1,10000):
		probe.seed = n
		if (probe.randi_range(1,100)<=odds)==win:
			ig.plots.rng.seed = n
			return
	check(false,"应能选择测试所需的骰子")


func _step() -> void:
	w.today += 1
	s.progress = 1000.0
	ig.daily(w.today,ev)


func _row(a: Person, op: String) -> Dictionary:
	for row in ig.plot_rows(a,s,w.today):
		if row.get("plot_order","")==op:
			return row
	return {}


func test_local_language_changes_roles() -> void:
	q.culture = "norse"
	t.culture = "anglo_saxon"
	q.tongues.clear()
	check(not ig.plots.fluent(s,q))
	var days := ig.plots.scout_days(s,q)
	var bonus := ig.plots.cover_points(s,q)
	q.tongues.append(Cultures.language_of(t.culture))
	check(ig.plots.fluent(s,q))
	eq(ig.plots.scout_days(s,q),days+1)
	eq(ig.plots.cover_points(s,q),bonus+3)


func test_scout_and_cover() -> void:
	_hire()
	var turns := ig.phase_days(s)
	var value: float = ig.potential(s).total
	var hidden := ig.secrecy(s)
	check(_pick(p,"scout",q.id).ok)
	check(ig.phase_days(s)<turns and ig.potential(s).total<value)
	for i in 4:
		_step()
	eq(int(s.leads),3,"最多三条")
	check(not _pick(p,"cover",q.id).ok,"不能临时换岗")
	w.today += 30
	check(_pick(p,"cover",q.id).ok)
	check(ig.secrecy(s)>hidden)
	check(ig.plots.assigned(s,"scout")==null)
	eq(int(ig.plots.parts(s,w.today)[0][1]),9)


func test_one_agent_per_post() -> void:
	_hire()
	var v: Person = ig.agent_candidates(s)[0]
	ig.give_hook(p,v)
	check(ig.invite(s,v,w.today).ok)
	check(_pick(p,"cover",q.id).ok)
	check(not _pick(p,"cover",v.id).ok)
	check(_pick(p,"scout",v.id).ok)
	eq(ig.plots.assigned(s,"cover"),q)
	eq(ig.plots.assigned(s,"scout"),v)


func test_bribe_and_pledge() -> void:
	var chosen: Person
	for v: Person in ig.agent_candidates(s):
		var acc: int = ig.agent_accept(s,v).total
		if acc<=0 and acc+Schemes.BRIBE_ACCEPT>0:
			chosen = v
			break
	check(chosen!=null)
	var gold := chosen.gold
	check(ig.invite(s,chosen,w.today).ok)
	eq(chosen.gold,gold+Schemes.BRIBE)
	eq(ig.plots.member(s,chosen.id).deal,"bribe")
	var risk := ig.plots.chance_to_turn(s,chosen)
	check(_pick(p,"reward",chosen.id).ok)
	check(ig.plots.chance_to_turn(s,chosen)<risk)
	check(not _pick(p,"reward",chosen.id).ok)
	check(not ig.invite(s,chosen,w.today).ok)
	eq(p.gold,100.0-Schemes.BRIBE-ig.plots.REWARD)
	eq(chosen.gold,gold+Schemes.BRIBE+ig.plots.REWARD)


func test_blackmailed_agent_defects() -> void:
	q.traits = ["honest","compassionate"]
	q.friends.append(t.id)
	ig.give_hook(p,q)
	check(ig.invite(s,q,w.today).ok)
	eq(ig.plots.member(s,q.id).deal,"hook")
	check(not ig.hook_ready(p,q,w.today))
	s.advantages = 3
	s.leads = 2
	_force_roll(ig.plots.betrayal(s,q))
	_step()
	check(s.revealed and s.agents.is_empty())
	eq(int(s.advantages),2)
	eq(int(s.leads),0)
	eq(int(s.breaches),0,"倒戈不提前计入走漏")
	check(not ig.invite(s,q,w.today).ok)
	check(ev.any(func(e:Dictionary)->bool: return e.type=="scheme_revealed"))
	check(ev.any(func(e:Dictionary)->bool: return e.type=="plot_notice" and e.viewer==p.id))


func test_false_information_and_inquiry() -> void:
	_hire()
	s.advantages = 7
	s.leads = 2
	ig.plots.expose(s,w.today,ev)
	var normal := ig.phase_days(s)
	_force_roll(ig.plots.false_chance(s))
	check(_pick(t,"false").ok)
	eq(int(s.advantages),6)
	check(ig.phase_days(s)>normal)
	eq(t.gold,100.0-ig.plots.FALSE_COST)
	check(not _pick(t,"turn",q.id).ok)
	check(_pick(p,"check").ok)
	eq(int(s.leads),1)
	eq(ig.phase_days(s),normal)
	check(not _pick(p,"check").ok)
	eq(p.gold,100.0)


func test_check_blocks_one_turn_attempt() -> void:
	_hire()
	check(_pick(p,"check").ok)
	eq(p.gold,100.0-ig.plots.CHECK_COST)
	ig.plots.expose(s,w.today,ev)
	_force_roll(ig.plots.chance_to_turn(s,q))
	check(_pick(t,"turn",q.id).ok)
	check(s.agents.has(q.id))
	eq(int(s.checked),0)
	s.advantages = 6
	s.leads = 3
	w.today += ig.plots.RESPONSE_DAYS
	_force_roll(ig.plots.chance_to_turn(s,q))
	var gold := q.gold
	check(_pick(t,"turn",q.id).ok)
	check(not s.agents.has(q.id))
	eq(q.gold,gold+ig.plots.TURN_COST)
	eq(t.gold,100.0-2*ig.plots.TURN_COST)
	eq(int(s.advantages),4)
	eq(int(s.leads),0)


func test_watch_expires() -> void:
	check(not _pick(t,"watch").ok)
	ig.plots.expose(s,w.today,ev)
	var turns := ig.phase_days(s)
	var prior := t.stress
	check(_pick(t,"watch").ok)
	check(t.stress>prior)
	eq(ig.phase_days(s),turns+5.0)
	eq(int(ig.plots.parts(s,w.today)[0][1]),-12)
	w.today += ig.plots.GUARD_DAYS
	eq(ig.phase_days(s),turns)
	check(ig.plots.parts(s,w.today).is_empty())


func test_failed_counter_costs_money() -> void:
	ig.plots.expose(s,w.today,ev)
	_force_roll(ig.plots.false_chance(s),false)
	check(_pick(t,"false").ok)
	eq(t.gold,90.0)
	check(not s.has("falsehood"))
	check(not _pick(t,"watch").ok)
	check(not _pick(p,"watch").ok)


func test_agent_lost_or_released() -> void:
	_hire()
	check(_pick(p,"scout",q.id).ok)
	q.prisoner_of = t.id
	check(ig.plots.assigned(s,"scout")==null)
	ig.daily(w.today,ev)
	check(s.agents.is_empty() and s.crew.is_empty())
	q.prisoner_of = ""
	check(ig.invite(s,q,w.today).ok)
	check(_pick(p,"release",q.id).ok)
	check(not ig.agent_candidates(s).has(q))
	check(not ig.invite(s,q,w.today).ok)


func test_death_clears_crew() -> void:
	_hire()
	check(_pick(p,"cover",q.id).ok)
	w.kill(q,w.today,ev)
	check(s.agents.is_empty() and s.crew.is_empty())
	check(not _pick(p,"reward",q.id).ok)


func test_browse_and_dispatch_rows() -> void:
	_hire()
	var original := JSON.stringify(ig.to_save())
	check(ig.plot_rows(t,s,w.today).is_empty(),"未揭露时受害人不可见")
	check(_row(p,"inspect").do.call(ev).ok)
	check(_row(p,"cover").ok)
	eq(JSON.stringify(ig.to_save()),original,"浏览不改状态")
	check(_row(p,"scout").do.call(ev).ok)
	eq(ig.plots.role(s,q.id),"scout")
	ig.plots.expose(s,w.today,ev)
	check(_row(t,"watch").ok)
	check(_row(t,"false").ok)
	var act := _row(t,"turn")
	check(act.ok and act.harsh)
	check(not act.do.call(ev).ok,"不能以其他人的身份下令")
	w.player = t.id
	check(act.do.call(ev).ok)
	check(not act.do.call(ev).ok,"旧按钮不能重复扣费")


func test_block_stale_orders_and_personal_schemes() -> void:
	check(not ig.invite(s,t,w.today).ok)
	check(not ig.invite(s,p,w.today).ok)
	_hire()
	ig.cancel(s)
	check(not _pick(p,"reward",q.id).ok)
	check(not ig.execute(s,w.today,ev).ok)
	var sid: int = ig.start(p,t,"sway",w.today,ev).scheme
	s = ig.schemes[sid]
	check(ig.plot_rows(p,s,w.today).is_empty())
	check(not ig.invite(s,q,w.today).ok)
	check(not _pick(p,"check").ok)


func test_ai_avoids_player_and_assigns_work() -> void:
	var first: Person = ig.agent_candidates(s)[0]
	w.player = first.id
	for v: Person in ig.agent_candidates(s):
		v.friends.append(p.id)
		v.rivals.append(t.id)
	p.traits = ["paranoid"]
	ig._ai_agents(s,w.today,"inherit")
	check(not s.agents.has(w.player))
	eq(s.agents.size(),2)
	check(ig.plots.assigned(s,"cover")!=null)
	eq(s.motive,"inherit")


func test_ai_defense_preferences() -> void:
	ig.plots.expose(s,w.today,ev)
	t.gold = 0
	ig.plots.ai_defend(s,w.today,ev)
	check(int(s.watch)>w.today)
	w.today += 91
	t.gold = 100
	t.traits = ["deceitful"]
	_force_roll(ig.plots.false_chance(s))
	ig.plots.ai_defend(s,w.today,ev)
	check(int(s.falsehood)>w.today)
	w.player = t.id
	w.today += 91
	var gold := t.gold
	ig.plots.ai_defend(s,w.today,ev)
	eq(t.gold,gold,"不替玩家反间")


func test_player_has_time_to_respond() -> void:
	_hire()
	w.player = t.id
	p.base_skills.intrigue = 60
	s.advantages = 20
	ig.plots.expose(s,w.today,ev)
	_step()
	check(ig.schemes.has(s.id),"刚发现威胁，还来得及反间")
	check(_pick(t,"watch").ok)


func test_legacy_and_json_roundtrip() -> void:
	s.agents.append(q.id)
	var old := ig.to_save()
	old.erase("plot_rng")
	ig.from_save(JSON.parse_string(JSON.stringify(old)))
	s = ig.scheme_of(p.id,"murder")
	eq(ig.plots.role(s,q.id),"aid")
	check(_pick(p,"scout",q.id).ok)
	check(_pick(p,"reward",q.id).ok)
	ig.plots.expose(s,w.today,ev)
	check(_pick(t,"watch").ok)
	ig.plots.rng.randf()
	var state := ig.plots.rng.state
	var r := World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var sc := r.intrigue.scheme_of(p.id,"murder")
	eq(r.intrigue.plots.rng.state,state)
	eq(r.intrigue.plots.role(sc,q.id),"scout")
	check(r.intrigue.plots.member(sc,q.id).paid)
	check(int(sc.watch)>r.today)
	eq(r.intrigue.phase_days(sc),ig.phase_days(s))
	eq(r.intrigue.plots.rng.randi(),ig.plots.rng.randi())
