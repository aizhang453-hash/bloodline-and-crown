extends Node2D
## 游戏入口: 地图 + 界面 + 时间。
## 开局先选一个国王 (在地图上点领地, 再点「玩这个人」), 然后按空格让时间走起来。

var world: World
var clock: Clock
var map: MapView
var hud: Hud


var _year := 0     # 现在是哪一年 (换年时自动存档)
var allow_quit := true  # 测试里关掉 (乱玩点到「退出游戏」不能把测试关了)


func _ready() -> void:
	get_tree().auto_accept_quit = false
	new_game({}, randi())


## 开一局新游戏 (开局设置改了也是重新开: 同一个种子, 名字这些不变)
func new_game(rules: Dictionary, seed: int) -> void:
	var w := World.load_867(seed, rules, false, RegionAtlas.CURRENT)
	_build(w, Clock.new(w.start_day))


## 搭起地图和界面 (开新游戏、读档都用)
func _build(w: World, c: Clock) -> void:
	for old in [map, hud]:
		if old != null:
			remove_child(old)
			old.queue_free()
	world = w
	clock = c
	var ym: Array = GameDate.from_day(clock.day)
	_year = int(ym[0]) * 2 + (1 if int(ym[1]) >= 7 else 0)
	map = MapView.new(world, ProvinceMap.new())
	add_child(map)
	hud = Hud.new(world, clock, map)
	add_child(hud)
	map.county_clicked.connect(_on_county_clicked)
	map.county_hovered.connect(hud.set_map_hover)
	map.army_clicked.connect(_on_army_clicked)
	map.county_right_clicked.connect(_on_county_right_clicked)
	hud.play_requested.connect(play_as)
	hud.mode_requested.connect(_on_mode)
	hud.close_requested.connect(close_panel)
	hud.events_happened.connect(handle_events)
	hud.save_requested.connect(save_game)
	hud.load_requested.connect(load_game)
	hud.quit_requested.connect(_quit)
	hud.rules_changed.connect(func(r: Dictionary) -> void:
		new_game(r, world.name_seed)
		hud.open_rules())
	hud.new_game_requested.connect(func() -> void: new_game({}, randi()))


func _process(delta: float) -> void:
	if hud.finder.visible or hud.founder!=null:
		return
	if world.finished():
		clock.paused = true
		return
	var before := clock.day
	var days := clock.advance(delta)
	# 高速时也停在总结当天。不限年份的局从次日继续。
	if before < World.Chronicle.END and clock.day > World.Chronicle.END:
		clock.day = World.Chronicle.END
		days = clock.day - before
	if days > 0:
		world.player = hud.player_id
		var before_ward: Dictionary = world.regency.current(hud.me())
		var old_agent: String = before_ward.get("agent","")
		var shared: bool = before_ward.get("delayed",false)
		var sick_before: int = world.memory.s.sick.size()
		var ships_before: int = world.merchants.s.shipments.size()
		var meeting: Dictionary = world.merchants.civic.home(hud.me()) if hud.window.get("book","")=="merchant" and hud.me()!=null else {}
		var debate_due := int(meeting.get("debate",{}).get("due",0))
		var meeting_due := int(world.synod.s.council.get("due", 0))
		handle_events(world.advance(days, clock.day))
		if meeting_due > 0 and clock.day >= meeting_due and hud.window.get("book", "") == "synod":
			hud.refresh_campaign()
		var after_ward: Dictionary = world.regency.current(hud.me())
		if old_agent != after_ward.get("agent","") or shared != after_ward.get("delayed",false):
			hud.refresh_wards()
		if hud.window.get("kind") == "grand" and not world.activities.current(hud.me()).is_empty():
			hud.refresh_grand()
		if hud.window.get("book","")=="service" and not world.service.camp(hud.me()).is_empty():
			hud.refresh_campaign()
		if hud.window.get("kind", "") == "army" and int(hud.window.tab) == 0:
			var page := int(hud.window.page)
			hud._open_window("army", 0)
			hud.window.page = mini(page, hud._win_pages() - 1)
			hud._make_window_spots()
		if not world.warfare.armies.is_empty() or not world.warfare.sieges.is_empty() or sick_before != world.memory.s.sick.size() or (sick_before > 0 and int(GameDate.from_day(clock.day)[2]) <= days):
			map.overlay.queue_redraw()
		var ym: Array = GameDate.from_day(clock.day)
		if int(ym[2]) > days and hud.window.get("book","")=="merchant" and (ships_before!=world.merchants.s.shipments.size() or (debate_due>0 and debate_due<=clock.day)):
			hud.refresh_campaign()
		if int(ym[2]) > days and (hud.window.get("book","") == "health" or (hud.window.get("book","") == "memory" and hud.window.get("tab",-1) == 2)):
			hud.refresh_campaign()
		if hud.window.get("kind") == "act_route":
			if hud.window.get("tracking", false):
				Hud.RoutePanel.track(hud)
			elif hud.popup.is_empty() and (sick_before != world.memory.s.sick.size() or int(ym[2]) <= days):
				Hud.RoutePanel.refresh(hud)
		if sick_before != world.memory.s.sick.size() and hud.window.get("kind","") in ["act_place","act_plan"] and hud.popup.is_empty():
			hud._open_window(hud.window.kind)
		if int(ym[2]) <= days:
			hud.refresh_hall()
			hud.refresh_frontier()
			hud.refresh_bonds()
			hud.refresh_grand()
			hud.refresh_campaign()
			hud.refresh_wards()
			hud.refresh_exchange()
			Hud.PartitionPanel.refresh(hud)
			Hud.KinPanel.refresh(hud)
		var half: int = int(ym[0]) * 2 + (1 if int(ym[1]) >= 7 else 0)
		if half != _year:
			var new_year: bool = int(ym[0]) != _year / 2
			_year = half
			if hud.player_id != "":
				# 照三代: 平时每年自动存一次; 铁人模式每半年存一次 (只有这一个档)
				if world.rules.ironman == "on":
					save_game("铁人模式", _ironman_file())
				elif new_year:
					save_game("自动存档", SaveGame.AUTO)
		hud.redraw()


## 时间走的时候出的事: 你的国王死了、你的孩子出生跳窗口 (游戏暂停), 别的写进右边的消息
func handle_events(events: Array) -> void:
	var map_changed := false
	for e in events:
		match e.type:
			"end_of_era":
				clock.paused = true
				hud.show_ending()
			"ward_choice":
				_show_ward(e.item)
			"county_lost":
				if hud.player_id==e.person and not world.is_landed(hud.me()):
					clock.paused=true
					hud.show_popup({"kind":"info","icon":"banner","bad":true,"over":true,"at":e.at,"title":"最后一块领地易主","lines":["你失去了"+world.by_id[e.at].name+"。"]})
			"pasture_grant":
				map_changed = true
			"khan_change":
				if hud.player_id==e.person:
					clock.paused = true
					hud.show_popup({"kind":"info","title":"诸部议汗","icon":"crown","lines":[e.line,e.why.left(37),"在王朝纪事的草原可汗页查看各部动向。"]})
				map_changed = true
			"league_call":
				_show_trade_call(e)
			"merchant_grant":
				if e.person==hud.player_id and world.living.has(e.person):
					clock.paused = true
					hud.sync_player()
					hud.refresh_campaign()
					hud.show_popup({"kind":"info","icon":"banner","title":"商人受封","lines":[
						world.people[e.lord].name+"把"+world.by_id[e.at].name+"授予了你。",
						"你成为"+world.title_of(hud.me())+"，依当地制度纳税出兵。",
						"从领地页可回到商号。执政官仍由议会选出。"]})
					map_changed = true
			"merchant_end":
				if hud.player_id==e.dead:
					clock.paused=true
					hud.show_popup({"kind":"info","over":true,"icon":"coins","title":"商号歇业","lines":["家中已无人接手商号。"]})
			"jp_march":
				var hold:=world.orient.jp.defiance.get_hold(e.at)
				if hud.player_id==e.person and hold.get("id",-1)==e.id and hold.get("stage","")=="march":
					clock.paused=true
					hud.show_popup({"kind":"info","icon":"banner","title":world.by_id[e.at].name+"追讨军在途","lines":[e.text,"到武家与朝廷查看双方兵力，可动员乡兵或交还税簿。"]})
			"persian_phase":
				if hud.player_id==e.person:
					hud.notify(e.text)
				if hud.window.get("book","")=="east":
					hud.refresh_campaign()
			"persian_letter":
				var letter:Dictionary=world.east.s.rivalry.mail.get(str(int(e.id)),{})
				if hud.player_id==e.person and letter.get("to","")==hud.player_id:
					clock.paused=true
					hud.refresh_campaign()
					hud.show_popup({"kind":"ask","icon":"quill","title":"波斯驿使抵达",
						"lines":[e.text+"。","请在 "+GameDate.text(letter.due)+" 前答复。","稍后可在「王朝纪事」的「波斯风云」查阅国书。"],
						"yes":"查看国书","no":"稍后答复","on_yes":_persian_reply.bind(int(e.id))})
			"mandala_reply":
				if hud.player_id==e.person and world.orient.s.missions.letters.has(str(e.id)):
					clock.paused=true
					hud.refresh_campaign()
					var m:Dictionary=world.orient.s.missions.letters[str(e.id)]
					hud.show_popup({"kind":"ask","icon":"quill","title":"南方使者抵达",
						"lines":[e.text+"。","请在 "+GameDate.text(m.due)+" 前答复。","稍后可在「王朝纪事」的「天下」页打开「贡使」。"],
						"yes":"查看国书","no":"稍后答复","on_yes":_open_letter.bind(int(e.id))})
			"jp_request":
				if hud.player_id==e.person:
					clock.paused=true
					hud.show_popup({"kind":"info","icon":"quill","title":e.get("title","平安京的奏请"),"lines":[e.text,e.get("tip","在王朝纪事的武家与朝廷中裁决。")]})
			"jp_follow":
				if hud.player_id==e.from and world.living.has(e.person):
					clock.paused=true
					hud.close_window()
					hud.set_player(e.person)
					world.lifestyle.hand_over(hud.me())
					hud.map.focus(world.by_id[e.at].seat,1.2)
					hud.campaign_panel.open("japan",2)
			"jp_end":
				if hud.player_id==e.dead:
					clock.paused=true
					hud.show_popup({"kind":"info","over":true,"icon":"book","title":"家门断绝","lines":[e.get("text","家中已无人能接手庄园。")]})
			"office_heir":
				if hud.player_id==e.dead:
					clock.paused=true
					hud.close_window()
					hud.set_player(e.person)
					world.lifestyle.hand_over(hud.me())
					hud.show_popup({"kind":"info","icon":e.icon,"title":e.title,"lines":[world.people[e.dead].name+"去世了。",e.text]})
			"camp_heir":
				if hud.player_id==e.dead:
					clock.paused=true
					if e.person!="":
						hud.set_player(e.person)
						hud.show_popup({"kind":"info","icon":"banner","title":"接过行囊","lines":[world.people[e.dead].name+"去世了。",hud.me().name+"接手了家族的营地。"]})
					else:
						hud.show_popup({"kind":"info","icon":"banner","over":true,"title":"营火熄灭","lines":["家里已无人能接手营地。"]})
			"ward_news":
				if hud.player_id == e.person:
					hud.notify(e.text)
			"grand_news":
				hud.notify(e.text)
			"grand_choice":
				_show_grand(world.activities.by_id(e.id))
			"bond_letter":
				_show_letter(e.letter)
			"funeral_friend":
				_show_funeral_friend(e.dead)
			"choose_pupil":
				clock.paused = true
				hud._open_window("campaign",1,{"book":"memory","detail":e.dead})
			"frontier":
				hud.notify("英格兰之争    %s" % e.text)
				hud.refresh_frontier()
			"chronicle":
				var entry: Dictionary = World.Chronicle.by_id[e.entry.id]
				if e.local != "" and (entry.kind not in World.Chronicle.QUIET or e.entry.get("pending",false)) and world.me() != null and world.me().alive:
					clock.paused = true
					hud.show_popup({"kind":"story", "story":World.Chronicle.story(world, e)})
				elif entry.kind != "settlement" and (e.local != "" or not entry.has("region") or entry.region == world.atlas.sheets[hud.map.sheet].id):
					hud.notify("%s  %s" % [World.Chronicle.date_text(entry), e.entry.get("title",entry.title)])
			"settlement":
				hud.notify("诺斯人在%s建立了聚落，港口是%s" % [world.by_id[e.county].name, e.port])
				map_changed = true
			"vassal_succession":
				if hud.player_id != "" and e.dead == hud.player_id:
					clock.paused = true
					hud.close_window()
					hud.set_player(e.heir)
					hud.show_popup({"kind": "vassal_succession", "event": e})
				elif _in_my_realm(e.realm):
					hud.notify("%s去世了, %s继承了领地 (%s)" % [world.people[e.dead].name, world.people[e.heir].name, world.title_of(world.people[e.heir])])
				map_changed = true
			"escheat":
				if hud.player_id != "" and e.dead == hud.player_id:
					clock.paused = true
					if e.to != "" and not e.has("merchant_heir"):
						hud.show_popup({"kind": "vassal_over", "event": e})
				elif _in_my_realm(e.realm):
					hud.notify("%s家绝后了, 他的领地归了%s" % [world.people[e.dead].name, world.people[e.to].name if e.to != "" else "上面"])
				map_changed = true
			"grant":
				if _in_my_realm(world.realm_of_person(world.people[e.liege])) and e.liege != hud.player_id:
					hud.notify("%s封%s当了%s" % [world.people[e.liege].name, world.people[e.target].name, world.title_of(world.people[e.target])])
				map_changed = true
			"revoke", "arrest":
				map_changed = true
			"escape":
				var who: Person = world.people[e.person]
				if e.jailer == hud.player_id or e.person == hud.player_id or _mine(who):
					hud.notify("%s从%s的大牢里逃出来了" % [who.name, world.people[e.jailer].name])
			"birth":
				_on_birth(e)
			"marriage":
				_on_marriage(e)
			"grew_up":
				var p: Person = world.people[e.person]
				if _mine(p):
					hud.notify("你家的%s满 16 岁了: %s" % [p.name, Traits.education_name(p.education)])
			"guardian":
				var kid: Person = world.people[e.child]
				if _mine(kid):
					var who: String = ("换成了" + world.people[e.new].name) if e.new != "" else "要给他请一个新老师 (上面的提醒)"
					hud.notify("%s的老师%s去世了, %s" % [kid.name, world.people[e.old].name, who])
			"succession", "extinct":
				map_changed = map_changed or not e.splits.is_empty() or e.merged_into != "" or e.type == "extinct"
				if hud.player_id != "" and e.dead == hud.player_id:
					clock.paused = true
					if e.get("insei",false):
						hud.close_window()
						hud.set_player(e.dead if e.stay else e.heir)
						if not e.stay:
							world.lifestyle.hand_over(hud.me())
						hud._open_window("campaign",0,{"book":"japan","detail":"palace"})
						hud.toast("上皇退居别院，"+world.people[e.heir].name+"即位")
						map_changed=true
					elif e.type == "extinct":
						hud.show_popup({"kind": "game_over", "event": e})
					else:
						hud.close_window()
						hud.set_player(e.heir)
						hud.show_popup({"kind": "succession", "event": e})
				else:
					var dead: Person = world.people[e.dead]
					var heir: Person = world.people[e.heir]
					var king_word := "女王" if dead.female else "国王"
					var text := ("%s%s%s让位, %s继位" if e.get("abdicated", false) else "%s%s%s去世了, %s继位") % [e.realm_name, king_word, dead.name, heir.name]
					if e.type == "extinct":
						text = "%s%s%s去世, 家族绝后, 贵族推举%s当了国王" % [e.realm_name, king_word, dead.name, heir.name]
					for sp in e.splits:
						text += "; %s分到了%s" % [world.people[sp[1]].name, world.realm_name(sp[0])]
					hud.notify(text)
			"death":
				var p: Person = world.people[e.person]
				if not e.was_ruler and e.person != hud.player_id and _mine(p):
					hud.notify("你的家人%s%s, 享年 %d 岁" % [p.name, e.get("cause", "") if e.get("cause", "") != "" else "去世了", p.age(e.day)])
			"war", "war_end", "battle", "raid", "siege", "ally_call", "peace_offer", "realm_gone", "independent", "crowned", "vassalized", "army_lost", "reinforce":
				map_changed = _on_war_event(e) or map_changed
			"plot_notice", "line_notice":
				if e.viewer == hud.player_id:
					hud.notify(e.text)
			"scheme_ready", "scheme_revealed", "scheme_failed", "murder", "abduct", "martyr", "sway", "exposed", "blackmail", "blackmail_ask", \
					"seduce", "seduce_ask", "dumped", "affair_found", "child_ask", "secret_child":
				_on_scheme_event(e)
				_on_love_event(e)
			"story", "mental_break", "title", "danelaw_ask":
				map_changed = _on_story_event(e) or map_changed
			"faction_new", "faction_join", "faction_end", "ultimatum":
				map_changed = _on_faction_event(e) or map_changed
			"converted", "county_rite", "divorce", "concubine", "baptism_ask", "rite_founded", "heresy", "excommunicated", "absolved", "pilgrim", "pilgrim_back":
				_on_faith_event(e)
				map_changed = true
			"act_ask", "act_begin", "act_end", "act_cancel", "act_home", "fair_missed", "sight":
				_on_act_event(e)
				map_changed = true
			"band_ask", "band_left":
				_on_band_event(e)
			"guest", "guest_left", "hostage", "hostage_home", "court_left":
				_on_court_event(e)
			"perk_point", "foretold", "life_scheme", "pact", "pact_ask":
				_on_life_event(e)
			"map_changed", "county_culture":
				map_changed = true
				if e.has("county") and _in_my_realm(world.by_id[e.county].holder):
					hud.notify("%s的人现在是%s了" % [world.by_id[e.county].name, Cultures.culture_name(world.by_id[e.county].folk)])
			"realm_law":
				if hud.me() != null and (hud.player == e.realm or world.allies(hud.player).has(e.realm)):
					hud.notify(e.text)
			"culture_news":
				map.overlay.queue_redraw()
				if hud.me() != null and hud.me().culture == e.culture:
					hud.notify(e.text)
			"house_news":
				hud.notify(e.text)
			"branch":
				var bp: Person = world.people[e.person]
				if hud.me() != null and e.person != hud.player_id and world.dynasties.same(bp.house, hud.me().house):
					hud.notify("%s自立门户: %s" % [bp.name, world.house_name(e.house)])
				map_changed = true
			"treasure":
				if e.person == hud.player_id:
					hud.notify(e.text)
			"tongue":
				if e.person == hud.player_id:
					hud.notify(e.text)
			"road":
				if hud.player != "" and e.realm == hud.player:
					hud.notify(e.text)
			"link_lost":
				hud.notify("%s和%s的市场连不上了" % [world.duchies[e.a].name, world.duchies[e.b].name])
			"built", "founded":
				map.overlay.queue_redraw()
				var c: Dictionary = world.by_id[e.county]
				if e.payer == hud.player_id or c.lord == hud.player_id:
					hud.notify(e.text)
					if hud.window.get("kind", "") == "land" and hud.window.get("county", "") == e.county:
						hud._open_land(e.county, int(hud.window.tab))
			"council_left":
				hud.notify("%s不再是你的%s了 (%s), 位子空着" % [world.people[e.person].name, e.seat, e.why])
			"council_done":
				hud.notify(e.text)
				map_changed = map_changed or e.get("map", false)
	if map_changed:
		map.refresh_colors()
	if not events.is_empty():
		hud.refresh_person()


## 打开国书前再核对本局的收信人和答复状态。
func _persian_reply(id:int) -> void:
	var m:Dictionary=world.east.s.rivalry.mail.get(str(id),{})
	if m.get("to","")==hud.player_id and m.get("stage","")=="reply":
		hud._open_window("campaign",0,{"book":"east","detail":"reply:"+str(id)})


func _open_letter(id:int) -> void:
	var m:Dictionary=world.orient.s.missions.letters.get(str(id),{})
	if m.get("to","")==hud.player_id and m.get("stage","")=="answer":
		hud._open_window("campaign",4,{"book":"orient","detail":"reply:"+str(id)})


func _show_trade_call(e: Dictionary) -> void:
	if hud.me()==null or hud.me().house!=e.house or world.merchants.shop(hud.me()).is_empty():
		return
	var l: Dictionary = world.merchants.pacts.league(e.home)
	if not l.get("requests",{}).has(e.town):
		return
	var city: Dictionary = world.merchants.s.cities[e.home]
	clock.paused = true
	hud.show_popup({"kind":"ask","icon":"tower","title":world.by_id[e.town].name+"来信求援",
		"lines":["盟城正受围。公库现有 %d 金币。"%city.coffers,"拨 8 金币缓解断粮，三十天内围攻进度增速降低四分之一。",
		"援助增加 5 凝聚力，拒绝减少 3。双方领主的参战状态不变。"],
		"yes":"拨款援防","no":"婉拒求援","on_yes":_trade_reply.bind(e,true),"on_no":_trade_reply.bind(e,false)})


func _trade_reply(e: Dictionary, agree: bool) -> void:
	if hud.me()==null:
		return
	var answer: Dictionary = world.merchants.pacts.answer(hud.me(),e.town,int(e.issued),agree)
	hud.toast(answer.text)
	hud.refresh_campaign()
	map.overlay.queue_redraw()


func _on_war_event(e: Dictionary) -> bool:
	var wf := world.warfare
	var me := hud.player_id
	match e.type:
		"war":
			var att: Person = world.people[e.attacker]
			var def: Person = world.people[e.defender]
			var text := "%s向%s宣战 (%s: %s)" % [hud._side_name(att.id), hud._side_name(def.id), War.cb_name(e.cb), e.label]
			if e.defender == me:
				clock.paused = true
				if e.cb == "landing":
					# 登陆当日的编年史已经会给玩家防守选项。
					return true
				if e.cb in War.REVOLTS or e.cb == "peasants":
					hud.show_popup({"kind": "info", "icon": "torch", "bad": true, "title": "农民起义了" if e.cb == "peasants" else "打内战了",
							"lines": ["带头的是%s (%s)。" % [att.name, e.label], "造反的人不再给你交钱交兵。" if e.cb != "peasants" else "他们聚起了一支农民军。",
								"打开右边一列的「军队」征兵。"]})
					return true
				hud.show_popup({"kind": "info", "icon": "swords", "bad": true, "title": "%s向你宣战了" % att.name,
						"lines": ["%s %s向你宣战。" % [world.title_of(att), att.name], "理由: %s (%s)" % [War.cb_name(e.cb), e.label],
						"打开右边一列的「军队」征兵; 右上角的小图标是这场仗。"]})
			elif e.attacker != me and (att.realm != "" or def.realm != ""):
				hud.notify(text)
		"war_end":
			var war: Dictionary = e.war
			var names := {"attacker": "进攻方赢了", "defender": "防守方赢了", "white": "平局", "bought": "花钱求和", "invalid": "打不下去了"}
			var text := "%s 的仗打完了: %s" % [hud._war_title(war), names.get(e.result, e.result)]
			if e.result == "bought":
				text += " (%d 金币)" % int(e.price)
			if me != "" and (war.attackers.has(me) or war.defenders.has(me)):
				var mine_side := 1 if war.attackers.has(me) else -1
				var won: bool = (e.result == "attacker" and mine_side == 1) or (e.result == "defender" and mine_side == -1) or (e.result == "bought" and mine_side == 1)
				var lost: bool = (e.result == "attacker" and mine_side == -1) or (e.result == "defender" and mine_side == 1) or (e.result == "bought" and mine_side == -1)
				var lines := [text]
				if war.get("baptize", false):
					var loser: Person = world.people[war.defender if e.result == "attacker" else war.attacker]
					lines.append("%s受洗了, 改信了%s。" % ["你" if loser.id == me else loser.name, Rites.rite_name(loser.own_rite())])
				if not e.gained.is_empty():
					lines.append("拿到: " + "、".join(e.gained.map(func(id: String) -> String: return world.by_id[id].name)))
				if int(e.get("truce", 0)) > 0:
					lines.append("停战 %d 年。" % int(e.truce))
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "crown" if won else "banner", "bad": lost,
						"title": "打赢了" if won else ("打输了" if lost else "仗打完了"), "lines": lines})
			else:
				hud.notify(text)
			return true
		"raid":
			var place: String = world.by_id[e.loc].name
			var mine: bool = e.realm == hud.player
			match e.stage:
				"start":
					if mine and e.owner != me:
						clock.paused = true
						var can_lead: bool = world.people.has(me) and world.people[me].realm == e.realm
						hud.notify("%s有 %d 名劫掠者" % [place, int(e.men)] + ("，可在军队里拦截" if can_lead else ""))
					elif e.owner == me:
						hud.notify("开始搜掠%s，期间不能移动" % place)
				"taken":
					if e.owner == me:
						clock.paused = true
						var army := wf.army_of(me)
						var full := army.has("raid") and int(army.raid.loot) >= wf.raids.capacity(army)
						hud.notify("在%s取得 %d 份战利品" % [place, int(e.value)] + ("，已满载，请回国" if full else "，可以回国或继续劫掠"))
					elif mine:
						hud.notify("%s遭到劫掠，掌控下降，建设放慢" % place)
				"home":
					if e.owner == me:
						hud.notify("带回战利品，获得 %d 金币和 %d 威望" % [int(e.value), int(e.value)])
				"drop":
					if e.owner == me:
						hud.notify("兵力不足，丢下了 %d 份战利品" % int(e.value))
				"recover":
					if e.winner == me:
						hud.notify("拦截成功，夺回 %d 金币" % int(e.value))
					elif e.owner == me:
						hud.notify("劫掠队战败，失去 %d 份战利品" % int(e.value))
				"cancel":
					if e.owner == me:
						hud.notify("%s已经无法劫掠，队伍准备回国" % place)
			return true
		"battle":
			var involved: bool = e.winners.has(me) or e.losers.has(me)
			if involved or _in_war_with_me(e.winner) or _in_war_with_me(e.loser):
				var text := "在%s打了一仗: %s赢了 (死了 %d 人), %s输了 (死了 %d 人)%s" % [world.by_id[e.loc].name, hud._side_name(e.winner), e.lost_w, hud._side_name(e.loser), e.lost_l, ", 全军覆没" if e.wiped else ""]
				for id in e.captured:
					if not _is_foe_knight(e, id):
						text += "; %s被抓了" % world.people[id].name
				hud.notify(text)
				var k: Dictionary = e.get("knights", {}).get(me, {})
				var parts := []
				for x in [["dead", "战死"], ["hurt", "受伤"]]:
					if not k.get(x[0], []).is_empty():
						parts.append("、".join(k[x[0]].map(func(id: String) -> String: return world.people[id].name)) + x[1])
				if not parts.is_empty():
					hud.notify("你的骑士: " + "; ".join(parts))
		"siege":
			var c: Dictionary = world.by_id[e.county]
			if e.by == me or e.from == me or _in_war_with_me(e.by):
				var text := ("%s收复了%s" if e.liberated else "%s围下了%s") % [hud._side_name(e.by), c.name]
				for id in e.captured:
					text += "; 抓到了%s" % world.people[id].name
				hud.notify(text)
			return true
		"ally_call":
			var war := wf.war_by_id(int(e.war))
			if war.is_empty() or me == "":
				return false
			var leader: Person = world.people[e.leader]
			var s: int = e.side
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "rings", "title": "%s请你帮忙打仗" % leader.name,
					"lines": ["%s (%s)" % [hud._war_title(war), War.cb_name(war.cb)], "%s, 他%s。" % ["你承诺保护他的部族" if e.get("tribute",false) else ("他是你的家长" if e.get("kin", false) else "你们是盟友"), "要去打人" if s == 1 else "挨打了"],
						"不去的话他对你好感 %d (%d 年)。" % [War.DECLINE_ATTACK if s == 1 else War.DECLINE_DEFEND, 5 if s == 1 else 10]],
					"yes": "去帮忙", "no": "不去",
					"on_yes": func() -> void:
						wf.join(war, world.people[me], s)
						hud.toast("你加入了这场仗"),
					"on_no": func() -> void: wf.decline(war, world.people[me], s, clock.day)})
		"peace_offer":
			var war := wf.war_by_id(int(e.war))
			if war.is_empty():
				return false
			var def: Person = world.people[war.defender]
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "coins", "title": "%s出钱求和" % def.name,
					"lines": ["%s愿意给你 %d 金币, 换你收兵回去。" % [def.name, int(e.price)], "收了钱这场仗就算打完, 停战 5 年。"],
					"yes": "收钱", "no": "不收, 接着打",
					"on_yes": func() -> void:
						var ev := []
						if wf.wars.has(war):
							wf.end_war(war, "bought", clock.day, ev, int(e.price))
						handle_events(ev),
					"on_no": func() -> void: pass})
		"realm_gone", "independent", "crowned", "vassalized":
			var text := ""
			match e.type:
				"vassalized":
					text = "%s打输了, %s成了%s的封臣" % [world.people[e.person].name, e.name, world.people[e.to].name]
					if e.person == me:
						hud.sync_player()
						clock.paused = true
						hud.show_popup({"kind": "info", "icon": "coronet", "bad": true, "title": "你成了封臣",
								"lines": ["%s现在归%s, 你的地还是你管。" % [e.name, world.people[e.to].name], "以后要给他交钱、出兵。"]})
				"realm_gone":
					text = "%s灭亡了" % e.name
					if e.ruler == me:
						clock.paused = true
						hud.show_popup({"kind": "info", "icon": "banner", "bad": true, "over": true, "at":e.get("at",""), "title": "你的国家灭亡了",
								"lines": ["%s的最后一块地也丢了。" % e.name, "游戏结束。" + ("你可以换一个人接着玩。" if world.rules.ironman != "on" else "")]})
				"independent":
					text = "%s独立了, 成了%s" % [world.people[e.person].name, world.realm_name(e.realm) if world.realms.has(e.realm) else "国王"]
				"crowned":
					text = "%s当上了%s的国王, %s下台了" % [world.people[e.person].name, world.realm_name(e.realm) if world.realms.has(e.realm) else "", world.people[e.old].name]
					if e.old == me:
						clock.paused = true
						hud.show_popup({"kind": "info", "icon": "banner", "bad": true, "over": true, "title": "你的王位被抢走了",
								"lines": [text + "。", "游戏结束。" + ("你可以换一个人接着玩。" if world.rules.ironman != "on" else "")]})
			if text != "":
				hud.notify(text)
			return true
		"reinforce":
			var where: String = world.by_id[e.where].name if world.by_id.has(e.where) else ""
			hud.notify("一支很大的夏季大军渡海来到%s, %s多了 %d 人" % [where if where != "" else "英格兰", world.realm_name(e.realm) if world.realms.has(e.realm) else "维京人", e.men])
		"army_lost":
			if e.owner == me:
				var reason := "断粮" if e.get("cause", "") == "famine" else "深入敌境"
				hud.notify("你的军队因%s在%s走散了" % [reason, world.by_id[e.loc].name])
	return false


## 别人的骑士被抓了 (不是你抓的) 不用说
func _is_foe_knight(e: Dictionary, id: String) -> bool:
	for owner in e.get("knights", {}):
		if e.knights[owner].captured.has(id):
			return owner != hud.player_id and e.winner != hud.player_id
	return false


## 活动 (第 18 块): 有人请你、开始了、散场了、到家了
func _on_act_event(e: Dictionary) -> void:
	var ac := world.activities
	var m := hud.me()
	if m == null:
		return
	match e.type:
		"act_ask":
			var a := ac.by_id(int(e.act))
			if a.is_empty():
				return
			var h: Person = world.people[a.host]
			var info: Dictionary = Activities.KINDS[a.kind]
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": info.icon, "title": "%s请你%s" % [h.name, {"feast": "赴宴", "hunt": "打猎", "blot": "去大祭", "fair": "去塔尔蒂大会", "peers": "一起玩", "inspect": "一起巡查"}[a.kind]],
					"lines": ["在%s, 路上大约 %d 天, 办 %d 天。" % [ac.place_name(a), ceili(ac.trip_days(m, a.place)), int(info.days)], "压力 -%d。出门的时候不能带兵。" % int(Activities.calm(m, a.kind, false)),
						"%s对你好感 %+d; 不去的话 -5 (三年)。" % [h.name, int(h.opinion_of(m).total)]],
					"yes": "去", "no": "不去",
					"on_yes": func() -> void:
						if ac.by_id(int(a.id)).is_empty():
							return
						ac.join(m, a)
						hud.toast("你上路了"),
					"on_no": func() -> void: ac.decline(m, a, clock.day)})
		"act_begin":
			var a := ac.by_id(int(e.act))
			if not a.is_empty() and Activities.social(a.kind):
				hud.notify("%s开始了, 来了 %d 个客人" % [Activities.KINDS[a.kind].name, a.guests.size()])
		"sight":
			hud.notify("%s: %s" % [e.place, ", ".join(e.lines)])
		"act_end":
			clock.paused = true
			hud.show_popup({"kind": "info", "icon": Activities.KINDS[e.kind].icon, "title": "从%s回家" % e.place if e.kind in ["pilgrim", "inspect", "sights"] else "%s散场了" % Activities.KINDS[e.kind].name, "lines": e.lines.slice(0, 7)})
		"act_cancel":
			if e.who.has(m.id) or e.host == m.id:
				hud.notify("%s散了: %s" % [Activities.KINDS[e.kind].name, e.why])
		"act_home":
			hud.notify("你到家了")
		"fair_missed":
			hud.notify("去年没办成塔尔蒂大会, 威望 -%d" % int(Activities.FAIR_MISS))


## 雇来的船队 (第 17 块): 快到期了问续不续
func _on_band_event(e: Dictionary) -> void:
	var tr := world.troops
	var m := hud.me()
	if m == null:
		return
	var id: String = e.band
	if e.type == "band_left":
		hud.notify("%s的三年到了, 回家了" % tr.band_name(id))
		return
	clock.paused = true
	hud.show_popup({"kind": "ask", "icon": "ship", "title": "%s的三年快到了" % tr.band_name(id),
			"lines": ["再花 %d 金币, 他们多干三年。" % int(tr.price(m, id)), "你有 %d 金币。" % int(m.gold)],
			"yes": "续三年", "no": "让他们走",
			"on_yes": func() -> void: hud.toast(tr.extend(m, id).text),
			"on_no": func() -> void: pass})


## 阴谋的事 (第 7 块): 有人暗害你被发现了、你被勒索弹窗; 你家的人被暗杀、阴谋成没成写消息
func _on_scheme_event(e: Dictionary) -> void:
	var me := hud.player_id
	var ig := world.intrigue
	var owner: Person = world.people.get(e.get("owner", ""))
	var target: Person = world.people.get(e.get("target", ""))
	match e.type:
		"scheme_ready":
			hud.notify("%s: 机会攒够了, 可以动手 (上方的提醒)" % Schemes.title(e.get("kind", "murder"), target.name))
		"scheme_revealed":
			if e.target == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "p_dagger", "bad": true, "title": "有人要%s你" % Schemes.scheme_name(e.get("kind", "murder")),
						"lines": ["你发现%s %s在密谋%s你。" % [world.title_of(owner), owner.name, Schemes.scheme_name(e.get("kind", "murder"))],
							"打开「阴谋」可以反间。", "走漏 %d 次后密谋失败，主谋获罪。" % Schemes.MAX_BREACHES]})
			elif e.owner == me:
				hud.notify("糟了: %s知道你在密谋害他" % target.name)
			elif _mine(target):
				hud.notify("%s发现%s在密谋害他" % [target.name, owner.name])
		"scheme_failed":
			if e.owner == me:
				hud.notify("%s的事走漏太多, 失败了; 大家都知道是你" % Schemes.title(e.get("kind", "murder"), target.name))
			elif e.target == me or _mine(target):
				hud.notify("%s想%s, 事情败露了" % [owner.name, Schemes.title(e.get("kind", "murder"), target.name)])
		"abduct":
			if e.owner == me:
				hud.notify("绑架: " + ("%s关在你的大牢里了" % target.name if e.ok else "没得手, %s跑了%s" % [target.name, "; 他知道是你" if e.found else ""]))
			elif e.target == me and e.ok:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "torch", "bad": true, "title": "你被绑架了",
						"lines": ["%s %s的人半夜把你带走了。" % [world.title_of(owner), owner.name], "你现在关在他的大牢里。"]})
			elif e.target == me or _mine(target):
				hud.notify("%s被%s绑架了" % [target.name, owner.name] if e.ok else "有人想绑架%s, 没得手%s" % [target.name, " (是%s)" % owner.name if e.found else ""])
			elif e.ok and (target.realm != "" or owner.realm != ""):
				hud.notify("%s绑架了%s" % [owner.name, target.name])
		"martyr":
			var dear: Person = world.people[e.lover]
			if e.owner == me or e.target == me or _mine(target):
				hud.notify("有人暗杀%s, %s替%s挡了刀, 死了%s" % [target.name, dear.name, "她" if target.female else "他", "; 是%s干的" % owner.name if e.found and e.owner != me else ""])
		"murder":
			if e.owner == me:
				var t1 := ("%s死了" % target.name) if e.ok else ("没得手, %s逃过一劫" % target.name)
				if e.get("blocked", false):
					t1 = "没得手, %s的护卫挡住了" % target.name
				hud.notify("暗杀: " + t1 + ("; 可是被人发现是你干的!" if e.found else "; 没人知道是你"))
			elif e.target == me or _mine(target):
				var who := ("是%s干的" % owner.name) if e.found else "不知道是谁干的"
				hud.notify(("%s被人暗杀了, %s" % [target.name, who]) if e.ok else ("有人想暗杀%s, 没得手 (%s)" % [target.name, who]))
			elif e.ok and target.realm != "":
				hud.notify("%s %s被人暗杀了" % [world.title_of(target), target.name])
		"sway":
			if e.owner == me:
				hud.notify(("拉拢成了: %s对你好感 +%d" % [target.name, Schemes.SWAY_GAIN]) if e.ok else ("拉拢%s没成, 他好感 %d, 以后不能再拉拢他" % [target.name, Schemes.SWAY_FAIL]))
		"exposed":
			var viewer: Person = world.people[e.viewer]
			if e.owner == me or e.viewer == me or _mine(owner) or (e.secret == "lover" and e.target == me):
				hud.notify("%s揭发了%s: %s" % [viewer.name, owner.name, Schemes.secret_name(e.secret)])
		"blackmail":
			if e.owner == me or e.viewer == me:
				hud.notify("%s拿秘密要挟%s, 拿到了把柄" % [world.people[e.viewer].name, owner.name])
		"blackmail_ask":
			var viewer: Person = world.people[e.viewer]
			var sec := ig.find_secret(owner, e.secret, e.target, int(e.secret_day))
			if sec.is_empty() or sec.exposed:
				return
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "decree", "bad": true, "title": "%s在要挟你" % viewer.name,
					"lines": ["%s知道你%s。" % [viewer.name, ig.deed_text(sec)],
						"他要你给他一个把柄 (他能逼你答应婚事、交出领地%s)," % ("; 你不能对他宣战、不能关他" if ig.hook_strong(owner, sec) else ""),
						"不给他就把事情抖出来 (你丢威望%s)。" % (", 算有罪" if ig.hook_strong(owner, sec) else "")],
					"yes": "给他把柄", "no": "不给",
					"on_yes": func() -> void:
						ig.give_hook(viewer, owner, sec)
						hud.toast("%s攥住了你的把柄" % viewer.name),
					"on_no": func() -> void:
						var ev := []
						hud.toast(ig.expose(viewer, owner, sec, clock.day, ev).text)
						handle_events(ev)})


## 派系 (第 11 块): 有人送最后通牒弹窗问; 你国家里拉起派系、谁参加了写消息。返回地图要不要重新上色
func _on_faction_event(e: Dictionary) -> bool:
	var fs := world.factions
	var me := hud.player_id
	match e.type:
		"faction_new":
			if _in_my_realm(e.realm) and e.leader != me:
				var f := fs.by_id(int(e.faction))
				if f.is_empty():
					return false
				hud.notify("%s聚起来闹事" % fs.label(f) if e.kind == "peasants" else "%s拉起了派系: %s" % [world.people[e.leader].name, fs.label(f)])
		"faction_join":
			var f := fs.by_id(int(e.faction))
			if _in_my_realm(e.realm) and e.person != me and not f.is_empty():
				hud.notify("%s参加了派系: %s" % [world.people[e.person].name, fs.label(f)])
		"faction_end":
			var king: Person = world.people[e.king]
			if _in_my_realm(e.faction.realm) and e.king != me:
				hud.notify("%s答应了派系的要求: %s" % [king.name, fs.label(e.faction)])
			return true
		"ultimatum":
			var f := fs.by_id(int(e.faction))
			var k: Person = hud.me()
			if f.is_empty() or k == null or fs.king_of(f) != k:
				return false
			var peasants: bool = f.kind == "peasants"
			var lines := ["%s找上门来。" % fs.label(f) if peasants else "%s等 %d 个封臣送来了最后通牒。" % [world.people[f.leader].name, f.members.size()],
					"要求: %s。" % fs.demand(f)]
			if f.kind == "claimant":
				lines.append("答应的话你就不是国王了。")
			else:
				lines.append("答应的话恐惧 -%d%s。" % [int(Factions.YIELD_DREAD), ", 威望 -%d" % int(Factions.PRESTIGE[f.kind]) if not peasants else ""])
			lines.append("不答应就打起来, 他们的力量是你这边的 %d%%。" % int(fs.power(f) * 100))
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "torch", "bad": true, "title": "最后通牒", "lines": lines, "yes": "答应", "no": "不答应",
					"on_yes": func() -> void:
						var ev := []
						if fs.list.has(f):
							fs.accept(f, clock.day, ev)
						handle_events(ev),
					"on_no": func() -> void:
						var ev := []
						if fs.list.has(f):
							fs.refuse(f, clock.day, ev)
						handle_events(ev)})
	return false


## 宫廷 (第 10 块): 来客人、有人走了写消息; 你家的孩子被要去当人质弹窗
func _on_court_event(e: Dictionary) -> void:
	var me := hud.player_id
	var p: Person = world.people[e.person]
	match e.type:
		"guest":
			hud.notify("%s来你的宫廷做客 (%s)" % [p.name, e.what])
		"guest_left":
			hud.notify("客人%s走了" % p.name)
		"court_left":
			if p.alive:
				hud.notify("%s不再是你的%s (%s)" % [p.name, e.job, e.why])
			else:
				hud.notify("你的%s%s去世了" % [e.job, p.name])
		"hostage":
			if e.from == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "cradle", "bad": true, "title": "%s被带去当人质" % p.name,
						"lines": ["%s要你的%s去他那里住到 16 岁。" % [world.people[e.to].name, "女儿" if p.female else "儿子"], "这期间你再打他, 多丢 %d 威望。" % int(War.HOSTAGE_BREAK)]})
			elif e.to == me:
				hud.notify("%s的孩子%s来你这里当人质" % [world.people[e.from].name, p.name])
		"hostage_home":
			if _mine(p):
				hud.notify("%s当完人质回家了" % p.name)
			elif e.from == me:
				hud.notify("人质%s回家了" % p.name)


## 宗教 (第 13 块): 谁改信了、离婚、纳妾写消息; 你打输了、赢的人要你受洗, 弹窗问
func _on_faith_event(e: Dictionary) -> void:
	var me := hud.player_id
	match e.type:
		"converted":
			var p: Person = world.people[e.person]
			if p.id != me and e.get("leader", "") == "" and (p.realm != "" or _mine(p) or (world.is_landed(p) and _in_my_realm(p.liege_realm))):
				hud.notify("%s %s改信了%s" % [world.title_of(p), p.name, Rites.rite_name(e.rite)] if world.title_of(p) != "" else "%s改信了%s" % [p.name, Rites.rite_name(e.rite)])
		"county_rite":
			var c: Dictionary = world.by_id[e.county]
			if _in_my_realm(c.holder):
				hud.notify("%s的人改信了%s" % [c.name, Rites.rite_name(c.rite)])
		"heresy":
			var c: Dictionary = world.by_id[e.county]
			var m: Person = hud.me()
			if m != null and (_in_my_realm(c.holder) or Rites.info(e.rite).founder == m.id):
				hud.notify("%s的人信了%s" % [c.name, Rites.rite_name(e.rite)])
		"excommunicated":
			var p: Person = world.people[e.person]
			var by: Person = world.people[e.by]
			if p.id == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "cross", "bad": true, "title": "你被逐出了教会",
						"lines": ["%s请教会逐出了你。" % by.name, "同信仰的人对你好感 %d, 谁关你都不算暴政。" % Church.EXCOM_OPINION, "朝圣回来, 或者在左下角「决议」里认错, 教会会原谅你。"]})
			elif by.id != me and (p.realm != "" or _mine(p)):
				hud.notify("%s被逐出了教会" % p.name)
		"absolved":
			var p: Person = world.people[e.person]
			if p.realm != "" and p.id != me:
				hud.notify("教会原谅了%s" % p.name)
		"pilgrim":
			var p: Person = world.people[e.person]
			if p.id != me and e.to == "rome":
				hud.notify("%s上路去罗马朝圣" % p.name)
		"pilgrim_back":
			var t := Church.trip(e.to)
			if e.person == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "cross", "title": "你从%s回来了" % Church.PLACES[e.to].name,
						"lines": ["虔诚 +%d, 压力 -%d。" % [int(t.piety), int(t.stress)]]})
		"divorce":
			var a: Person = world.people[e.person]
			var b: Person = world.people[e.spouse]
			if a.id != me and (a.realm != "" or b.realm != "" or _mine(a) or _mine(b)):
				hud.notify("%s跟%s离婚了" % [a.name, b.name])
		"concubine":
			var man: Person = world.people[e.man]
			var woman: Person = world.people[e.woman]
			if man.id != me and (_mine(man) or _mine(woman)):
				hud.notify("%s当了%s的妾" % [woman.name, man.name])
		"baptism_ask":
			var war := world.warfare.war_by_id(int(e.war))
			var winner: Person = world.people[e.winner]
			var m: Person = hud.me()
			if war.is_empty() or m == null:
				return
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "cross", "bad": true, "title": "%s要你受洗" % winner.name,
					"lines": ["你打输了。%s让你改信%s, 认你当义子。" % [winner.name, Rites.rite_name(winner.own_rite())],
						"不受洗就赔 %d 金币。" % War.loser_pays(world.income(m).gold)],
					"yes": "受洗", "no": "赔钱",
					"on_yes": func() -> void: _end_lost_war(war, true),
					"on_no": func() -> void: _end_lost_war(war, false)})


func _end_lost_war(war: Dictionary, baptize: bool) -> void:
	var ev := []
	if world.warfare.wars.has(war):
		war.baptize = baptize
		world.warfare.end_war(war, "defender", clock.day, ev)
	handle_events(ev)


## 勾引、情人、私生子 (第 12 块的一部分): 有人勾引你、有人生了你的孩子弹窗问, 别的写消息
## 生活方式的事 (第 12 块): 攒够经验、知天命、交朋友、造把柄、单独结盟
func _on_life_event(e: Dictionary) -> void:
	var me := hud.player_id
	match e.type:
		"perk_point":
			hud.notify("%s的经验攒够了, 能学一项技能" % Lifestyle.path_name(e.path))
			if hud.window.get("kind", "") == "life":
				hud._open_window("life", int(hud.window.tab))
		"foretold":
			var p: Person = world.people[e.person]
			if e.person == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "candle", "bad": true, "title": "你知道自己时候到了",
						"lines": ["你活不过 %d 年 %d 月了。" % [GameDate.from_day(p.doom)[0], GameDate.from_day(p.doom)[1]], "还有一年, 把要紧的事办完。"]})
			elif _mine(p):
				hud.notify("%s说自己活不过一年了" % p.name)
		"life_scheme":
			var p: Person = world.people[e.owner]
			var t: Person = world.people[e.target]
			if e.owner == me:
				if e.kind == "friend":
					hud.notify("%s成了你的朋友, 好感 +%d" % [t.name, Lifestyle.FRIEND_OPINION] if e.ok else "跟%s交朋友没成, 他好感 %d" % [t.name, Lifestyle.FRIEND_FAIL])
				else:
					hud.notify("你攥住了%s一个弱把柄" % t.name if e.ok else "没抓到%s的把柄, 他好感 %d" % [t.name, Lifestyle.HOOK_FAIL])
			elif e.target == me:
				if e.kind == "friend" and e.ok:
					hud.notify("%s成了你的朋友" % p.name)
				elif e.kind == "hook":
					hud.notify("%s攥住了你一个弱把柄" % p.name if e.ok else "%s想抓你的把柄, 没抓到" % p.name)
		"pact_ask":
			var p: Person = world.people[e.owner]
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "rings", "title": "%s想跟你结盟" % p.name,
					"lines": ["%s %s想跟你单独结盟, 不用结婚。" % [world.title_of(p), p.name], "他打仗会叫你帮忙, 你打仗也能叫他; 一直到你们有人去世。"],
					"yes": "结盟", "no": "不结",
					"on_yes": func() -> void:
						var ev := []
						if hud.me() != null and world.lifestyle.pact_problem(p, hud.me()) == "":
							hud.toast(world.lifestyle.seal(p, hud.me(), clock.day, ev).text.replace(world.realm_name(hud.me().realm), world.realm_name(p.realm)))
						handle_events(ev),
					"on_no": func() -> void: p.remember(hud.player_id, "不肯跟我结盟", -10, clock.day + 5 * GameDate.YEAR_DAYS, true)})
		"pact":
			var a: Person = world.people[e.a]
			var b: Person = world.people[e.b]
			if e.a != me and e.b != me and a.alive and b.alive and world.realms.has(a.realm) and world.realms.has(b.realm):
				hud.notify("%s跟%s结了盟" % [world.realm_name(a.realm), world.realm_name(b.realm)])


func _on_love_event(e: Dictionary) -> void:
	var me := hud.player_id
	var lv := world.love
	match e.type:
		"seduce":
			if e.owner == me:
				var name: String = world.people[e.target].name
				hud.notify("勾引成了: %s成了你的情人" % name if e.ok else "勾引%s没成%s, 以后不能再勾引" % [name, ", " + e.text if e.text != "" else ""])
		"seduce_ask":
			var p: Person = world.people[e.owner]
			var m: Person = world.people[e.target]
			var crime := Love.severity(m, "lover") == "crime"
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "rose", "title": "%s想当你的情人" % p.name,
					"lines": ["%s%s, %d 岁。" % [world.title_of(p) + " " if world.title_of(p) != "" else "", p.name, p.age(clock.day)],
						"答应的话, %s对你好感 +%d。" % ["她" if p.female else "他", Love.OPINION],
						"传出去你丢 %d 威望%s。" % [int(Love.PRESTIGE["crime" if crime else "shame"]), ", 算有罪" if crime else ""]],
					"yes": "答应", "no": "回绝",
					"on_yes": func() -> void:
						if lv.problem(p, m) == "":
							lv.begin(p, m, clock.day, [])
							hud.toast("%s成了你的情人" % p.name),
					"on_no": func() -> void: lv.refuse(p, m)})
		"dumped":
			if e.target == me:
				hud.notify("%s跟你分手了" % world.people[e.owner].name)
		"affair_found":
			var p: Person = world.people[e.owner]
			var other: Person = world.people[e.lover]
			if e.spouse == me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "broken_heart", "bad": true, "title": "%s有情人" % p.name,
						"lines": ["你发现%s跟%s偷情。" % [p.name, other.name], "右边一列的「阴谋」里能揭发、勒索。"]})
			elif e.owner == me:
				hud.notify("%s发现了你跟%s的事, 好感 %d" % [world.people[e.spouse].name, other.name, Love.SPOUSE_OPINION])
		"secret_child":
			hud.notify("%s其实是%s的孩子, 别人还不知道" % [world.people[e.child].name, "你" if e.father == me else world.people[e.father].name])
		"child_ask":
			var kids: Array = e.children.map(func(id: String) -> Person: return world.people[id])
			var m: Person = world.people[e.father]
			var mum: Person = world.people[e.mother]
			var twins: bool = kids.size() > 1
			var word := "女" if kids.all(func(k: Person) -> bool: return k.female) else "子"
			var lines := ["%s生了一%s, 是你的。" % [mum.name, "对双胞胎" if twins else ("个女儿" if word == "女" else "个儿子")],
					"认了就算你家族的人, %s。" % ("照当地的习惯能继承" if Love.custom(m.culture, m.homeland) else "立为合法以后才能继承")]
			if m.married():
				lines.append("%s会知道, 好感 %d。" % [m.living_spouse().name, Love.SPOUSE_OPINION])
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "cradle", "title": "你有了%s私生%s" % ["两个" if twins else "一个", word], "lines": lines,
					"yes": "认", "no": "不认",
					"on_yes": func() -> void:
						for kid: Person in kids:
							hud.toast(lv.acknowledge(m, kid, clock.day).text)
							if kid.alive:
								hud.show_popup({"kind": "birth", "child": kid.id, "names": hud.birth_names(kid),
										"event": {"type": "birth", "children": e.children, "mother": mum.id, "father": m.id, "mother_died": not mum.alive, "day": e.day}}),
					"on_no": func() -> void: pass})


## 这个人在跟你打仗吗 (或者是你)
func _in_war_with_me(pid: String) -> bool:
	return pid != "" and hud.player_id != "" and (pid == hud.player_id or world.warfare.hostile(pid, hud.player_id))


## 你家族里的人
func _mine(p: Person) -> bool:
	return hud.player_id != "" and world.is_player_family(p)


## 随机事件、压力崩溃、头衔、特别决议 (第 8 块)。返回地图要不要重新上色
func _on_story_event(e: Dictionary) -> bool:
	var me := hud.player_id
	match e.type:
		"story":
			clock.paused = true
			hud.show_popup({"kind": "story", "story": e.story})
		"mental_break":
			var p: Person = world.people[e.person]
			if _mine(p) or (hud.me() != null and world.liege_of(p) == hud.me()):
				hud.notify("%s压力太大, 崩溃了: %s" % [p.name, e.text])
		"title":
			var p: Person = world.people[e.person]
			var name := world.title_name(e.kind, e.id)
			var mine_realm := hud.player
			if e.usurped != "" and e.usurped == mine_realm and e.person != me:
				clock.paused = true
				hud.show_popup({"kind": "info", "icon": "crown", "bad": true, "title": "%s被篡夺了" % name,
						"lines": ["%s %s控制了%s大半的地," % [world.title_of(p), p.name, name], "把这个头衔从你手里夺走了。",
							"你可以把地打回来, 再篡夺回来 (左下角「决议」)。"]})
			elif e.person != me:
				hud.notify("%s%s了%s" % [p.name, "篡夺" if e.usurped != "" else "建立", name])
			return true
		"danelaw_ask":
			var p: Person = world.people[e.person]
			var partner: Person = world.people[e.partner]
			clock.paused = true
			hud.show_popup({"kind": "ask", "icon": "crown", "title": "%s要跟你划界" % p.name,
					"lines": ["%s派人来谈: 他在英格兰占着的那些公国划给他的「丹麦法区」," % p.name,
						"你当英格兰国王, 两边停战 25 年, 互相好感 +50。", "不答应的话, 他对你好感 -20 (十年), 仗接着打。"],
					"yes": "答应划界", "no": "不答应",
					"on_yes": func() -> void:
						var ev := []
						if p.alive and partner.alive and p.realm != "" and partner.realm != "" and world.title_holder("kingdom", "danelaw") == "":
							hud.toast(world.danelaw_apply(p, partner, clock.day, ev).text)
						handle_events(ev),
					"on_no": func() -> void: p.remember(partner.id, "不肯跟我划界", -20, clock.day + 10 * GameDate.YEAR_DAYS)})
	return false


## 是你 (所在) 的国家
func _in_my_realm(realm_id: String) -> bool:
	return hud.player != "" and realm_id == hud.player


## 生孩子: 你 (国王) 的孩子跳窗口起名, 家里别人的孩子写消息
func _on_birth(e: Dictionary) -> void:
	var me: Person = hud.me()
	for id in e.children:
		var baby: Person = world.people[id]
		if me != null and (e.father == me.id or (e.mother == me.id and baby.house == me.house)):
			clock.paused = true
			hud.show_popup({"kind": "birth", "event": e, "child": id, "names": hud.birth_names(baby)})
		elif _mine(baby) or (me != null and e.mother == me.id):
			hud.notify("%s生了一个%s: %s" % [world.people[e.mother].name, "女儿" if baby.female else "儿子", baby.name])


## 结婚: 你家的人、国王、史料里的婚事写进消息
func _on_marriage(e: Dictionary) -> void:
	var h: Person = world.people[e.husband]
	var wf: Person = world.people[e.wife]
	var text := "%s娶了%s%s" % [h.name, wf.name, "当次妻 (爱尔兰古法)" if e.get("secondary", false) else ""]
	if e.alliance.size() == 2 and e.alliance.all(func(r: String) -> bool: return world.realms.has(r)):  # 同一段时间里有一国没了就不说
		text += "; %s和%s结成同盟" % [world.realm_name(e.alliance[0]), world.realm_name(e.alliance[1])]
	if _mine(h) or _mine(wf):
		hud.notify("你家的婚事: " + text)
	elif h.realm != "" or wf.realm != "" or e.history != "":
		hud.notify(text)


## 退出: 铁人模式退出前先存
func _quit() -> void:
	if world.rules.ironman == "on" and hud.player_id != "":
		if save_game("铁人模式", _ironman_file()) == "":
			return
	if allow_quit:
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and world != null:
		_quit()


func _ironman_file() -> String:
	return "ironman_%d" % world.name_seed


## 存档: 世界、日期、速度, 还有玩家在看地图的哪里、哪种地图模式
func save_game(label: String, file := "") -> String:
	var extra := {"mode": map.mode, "cam_x": map.camera.position.x, "cam_y": map.camera.position.y, "zoom": map.zoom()}
	var path := SaveGame.write(label, world, clock, extra, file)
	if path == "":
		clock.paused = true
		hud.toast("存档失败，请检查磁盘空间和文件权限")
		return ""
	if file != SaveGame.AUTO and not file.begins_with("ironman"):
		hud.toast("存好了: " + label)
	return path


func _show_ward(item: Dictionary) -> void:
	var st := world.wards.story(item)
	if not st.is_empty():
		clock.paused = true
		hud.show_popup({"kind":"story","story":st})


func _show_grand(a: Dictionary) -> void:
	var st := world.grand.story(a)
	if not st.is_empty():
		clock.paused = true
		hud.show_popup({"kind": "story", "story": st})


func _show_funeral_friend(dead: String) -> void:
	var st := world.memory.story(dead)
	if not st.is_empty():
		clock.paused = true
		hud.show_popup({"kind":"story","story":st})


func _show_letter(x: Dictionary) -> void:
	var st := world.bonds.story(x)
	if not st.is_empty():
		clock.paused = true
		hud.show_popup({"kind": "story", "story": st})


## 读档: 换掉现在的世界 (读完是暂停的)
func load_game(path: String) -> void:
	var d := SaveGame.read(path)
	if d.is_empty() or not d.has("world"):
		hud.toast("这个存档读不了")
		return
	var w := World.from_save(d.world)
	var c := Clock.new(int(d.day))
	c.speed = int(d.get("speed", 1))
	c.paused = true
	_build(w, c)
	if w.player != "" and w.people.has(w.player):
		hud.set_player(w.player)
	var ex: Dictionary = d.get("extra", {})
	map.set_mode(int(ex.get("mode", 0)))
	if ex.has("cam_x") and ex.has("cam_y"):
		var pos := Vector2(float(ex.cam_x), float(ex.cam_y))
		if d.world.counties.size() < w.by_id.faroe.index:
			pos += w.mainland_offset
		map.focus(pos, float(ex.get("zoom", 0.5)))
	var waiting := []
	w.chronicle.resume_pending(w, waiting)
	if not waiting.is_empty():
		handle_events(waiting)
	for entry in w.wards.pending:
		_show_ward(entry)
	for x in w.bonds.letters:
		_show_letter(x)
	for dead in w.memory.s.friends:
		if w.memory.s.friends[dead].stage == "waiting":
			_show_funeral_friend(dead)
	for a in w.activities.list:
		if a.has("prompt"):
			_show_grand(a)
	if w.finished():
		hud.show_ending()
	elif w.lineage.has("choice"):
		w.lineage.choice.browse = true
		Hud.LineagePanel.resume(hud)
	hud.toast("读了存档: %s (%s)" % [d.get("label", ""), GameDate.text(c.day)])


## 选一个人来玩: 给国家 id 就是那个国家的国王, 不然是人的 id (国王或者封臣)
func play_as(who: String) -> void:
	var id: String = world.realms[who].ruler_id if world.realms.has(who) else who
	if world.rules.generate_families == "ai":
		world.remove_generated_family(id)  # 开局设置「生成家人: 只给电脑」
	hud.set_player(id)
	world.lifestyle.hand_over(world.people[id])
	hud.redraw()
	hud.toast("你现在是%s %s。按空格让时间走起来" % [world.title_of(world.people[id]), world.people[id].name])


func close_panel() -> void:
	hud.close_window()
	hud.close_county()
	hud.close_person()
	map.set_selected(0)


## 点了地图上的军队: 自己的就选中 (再右键点地让它走), 别人的看他是谁
func _on_army_clicked(id: int) -> void:
	var a: Dictionary = world.warfare.armies.get(id, {})
	if a.is_empty():
		return
	if a.owner == hud.player_id:
		map.selected_army = id
		if hud.window.get("kind", "") == "army" and int(hud.window.tab) == 0:
			hud._open_window("army", 0)
		map.overlay.queue_redraw()
		hud.toast("已选中 %d 人，右键行军，Shift 加右键设途经地" % int(world.warfare.soldiers(a)))
	else:
		hud.show_person(a.owner)


## 右键点了一块地: 选中了自己的军队就让它走过去
func _on_county_right_clicked(index: int) -> void:
	if hud.window.get("kind") == "act_route":
		Hud.RoutePanel.undo(hud)
		return
	var a: Dictionary = world.warfare.armies.get(map.selected_army, {})
	if a.is_empty() or a.owner != hud.player_id:
		map.selected_army = -1
		return
	if index == 0:
		hud.toast("那里是海 (要坐船就右键点对岸靠海的地)")
		return
	var r := Hud.FieldPanel.order(map, a, world.county_at(index).id)
	if hud.window.get("kind", "") == "army" and int(hud.window.tab) == 0:
		hud._open_window("army", 0)
	hud.toast(r.text)
	map.overlay.queue_redraw()


func _on_county_clicked(index: int) -> void:
	if hud.window.get("kind") == "act_route":
		if index > 0:
			Hud.RoutePanel.toggle(hud, world.county_at(index).id)
		return
	if index == 0:
		close_panel()
		return
	map.set_selected(index)
	hud.show_county(index)


func _on_mode(mode: int) -> void:
	map.set_mode(mode)
	hud.redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not k.pressed or k.echo or hud.finder.visible or hud.founder!=null:
		return
	if k.keycode == KEY_F and k.ctrl_pressed:
		hud.find_place()
		get_viewport().set_input_as_handled()
		return
	if not hud.popup.is_empty():
		if hud.popup.get("must_decide",false):
			if k.keycode in [KEY_1,KEY_2]:
				hud._answer(k.keycode==KEY_1)
			get_viewport().set_input_as_handled()
			return
		if hud.popup.kind == "story":
			# 随机事件: 一定要选一个办法, 数字键 1～4 选 (回车、Esc 不管用, 免得点错)
			var n: int = k.keycode - KEY_1
			if n >= 0 and n < hud.popup.story.options.size():
				hud._pick_story(n)
				get_viewport().set_input_as_handled()
			return
		# 中间的窗口开着: 回车、空格、Esc 都是「继续」
		if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			hud.close_popup()
			get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_SPACE:
			hud._toggle_pause()
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			clock.faster()
		KEY_MINUS, KEY_KP_SUBTRACT:
			clock.slower()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			clock.set_speed(k.keycode - KEY_0)
		KEY_ESCAPE:
			if hud.show_help:
				hud._toggle_help()
			elif hud.window.get("kind") == "act_route":
				Hud.RoutePanel.finish(hud, false)
			elif map.selected_army >= 0:
				map.selected_army = -1
				map.overlay.queue_redraw()
			elif not hud.window.is_empty():
				hud.close_window()
			else:
				close_panel()
		KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11:
			if k.alt_pressed or k.ctrl_pressed or k.meta_pressed or hud.show_help:
				return
			hud.open_section(k.keycode - KEY_F2)
		KEY_PAGEUP, KEY_PAGEDOWN:
			if hud.window.is_empty() or hud.show_help or hud._win_pages() < 2:
				return
			hud._turn_page(-1 if k.keycode == KEY_PAGEUP else 1)
		KEY_F1:
			hud._toggle_help()
		KEY_HOME:
			map.show_all()
		_:
			return
	hud.redraw()
	get_viewport().set_input_as_handled()
