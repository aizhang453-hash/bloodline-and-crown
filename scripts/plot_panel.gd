extends RefCounted
## 分工页和防守行动沿用阴谋窗口，聚焦的人物不写入存档。
const Ops := preload("res://scripts/plot_ops.gd")
var w: World
var focus := ""
var scheme_id := -1


func _init(world: World) -> void:
	w = world


func rows(m: Person, s: Dictionary, day: int) -> Array:
	if not w.intrigue.plots.active(s):
		return []
	if s.target==m.id and s.revealed:
		return _defense(m,s,day)
	if s.owner!=m.id:
		return []
	if scheme_id==int(s.id) and w.intrigue.plots.enlisted(s,focus):
		return _jobs(m,s,day,w.people[focus])
	return _crew(m,s,day)


func _pick(_ev: Array, sid: int, id: String) -> Dictionary:
	scheme_id = sid
	focus = id
	return {"ok":true,"text":""}


func _dispatch(events: Array, m: Person, s: Dictionary, action: String, id: String, day: int) -> Dictionary:
	if w.player!=m.id:
		return {"ok":false,"text":"请以当前人物重新安排"}
	var r := w.intrigue.plots.order(m,s,action,id,maxi(day,w.today),events)
	if r.ok:
		focus = ""
	return r


func _action(m: Person, s: Dictionary, day: int, op: String, id: String, title: String, desc: String, icon: String, costly := false) -> Dictionary:
	var why := w.intrigue.plots.problem(m,s,op,id,day)
	return {"name":title,"desc":desc,"icon":icon,"ok":why=="","why":why,"harsh":costly,"plot_order":op,
			"do":_dispatch.bind(m,s,op,id,day)}


func _crew(m: Person, s: Dictionary, day: int) -> Array:
	var ops := w.intrigue.plots
	var result := []
	for id in s.agents:
		if not ops.enlisted(s,id):
			continue
		var q: Person = w.people[id]
		var deal: String = Ops.DEAL[ops.member(s,id).get("deal","free")]
		var note := "轮到此人时倒戈风险 %d%%" % ops.betrayal(s,q)
		var job := ops.role(s,id)
		var effect := "上限 +%d%%" % int(ops.value(s,q,job))
		if job=="scout":
			effect = "每次快 %d 天" % ops.scout_days(s,q)
		elif job=="cover":
			effect = "保密 +%d%%" % ops.cover_points(s,q)
		result.append({"name":q.name+"负责"+Ops.ROLE[job],"person":q,"icon":"council",
			"desc":"%s，%s，%s。可改派或赏赐" % [deal,effect,note],"ok":true,"why":"","harsh":false,
			"plot_order":"inspect","do":_pick.bind(int(s.id),id)})
	var leads := int(s.get("leads",0))
	var review := day<int(s.get("falsehood",0))
	var action := "核查假消息" if review else "核对口信"
	var price := "一条线索" if leads>0 else "%d 金币" % Ops.CHECK_COST
	var effect := "消除假消息的影响" if review else "九十天内抵御一次假消息或倒戈"
	var row := _action(m,s,day,"check","",action+"，现有 %d 条线索" % leads,"花%s，%s" % [price,effect],"quill",true)
	if day<int(s.get("checked",0)):
		row.name = "口信已经核过，现有 %d 条线索" % leads
		row.desc = "可抵御一次假消息或倒戈，还有 %d 天" % (int(s.checked)-day)
		row.hint = true
	elif review:
		row.name = "核查假消息，行动成功率暂减 %d%%" % Ops.FALSE_LOSS
		if not row.ok:
			row.desc = row.why+"，影响还有 %d 天" % (int(s.falsehood)-day)
			row.hint = true
	if s.agents.is_empty() and not review and leads==0:
		row.tip = "可先招募内应，点击人名派去打探或掩护。"+row.desc
	if review:
		result.push_front(row)
	else:
		result.append(row)
	if day<int(s.get("watch",0)):
		result.append({"name":"对方加强了戒备","desc":"还有 %d 天，每次机会多等五天，成功率减 %d%%" % [int(s.watch)-day,Ops.GUARD_LOSS],
			"ok":false,"hint":true,"why":"等对方放松戒备","icon":"helmet","harsh":false})
	return result


func _jobs(m: Person, s: Dictionary, day: int, q: Person) -> Array:
	var ops := w.intrigue.plots
	var result := []
	var job := ops.role(s,q.id)
	for choice in Ops.ROLE:
		if choice==job:
			continue
		var name := "派%s%s" % [q.name,Ops.ROLE[choice]]
		var benefit := "全力接应"
		if choice=="scout":
			benefit = "每次快 %d 天，得一条线索" % ops.scout_days(s,q)
		elif choice=="cover":
			benefit = "保密 +%d%%，更难被蒙骗" % ops.cover_points(s,q)
		var points := int(ops.value(s,q,choice))
		var desc := "%s，成功率上限贡献 %d%%" % [benefit,points]
		var row := _action(m,s,day,choice,q.id,name,desc,"intrigue")
		row.tip = desc+"。改派后 %d 天内不能换岗。" % Ops.ROLE_DAYS
		if choice=="scout":
			row.tip += "最多积攒三条线索，每条使成功率提高 %d%%。" % Ops.INTEL_BONUS
		if not ops.fluent(s,q) and choice!="aid":
			row.tip += "听不懂对方的母语，打探少快一天，掩护少加 3%。"
		result.append(row)
	var danger := ops.chance_to_turn(s,q)
	var reward := _action(m,s,day,"reward",q.id,"赏赐"+q.name,"%d 金币，降低倒戈风险。对方策反成功率现为 %d%%" % [Ops.REWARD,danger],"coins",true)
	result.append(reward)
	result.append({"name":"返回内应名单","icon":"council","desc":"%s目前负责%s" % [q.name,Ops.ROLE[job]],
			"ok":true,"why":"","harsh":false,"plot_order":"back","do":_pick.bind(-1,"")})
	result.append(_action(m,s,day,"release",q.id,"让%s退出" % q.name,"此人不能再加入这场阴谋","banner",true))
	return result


func _defense(m: Person, s: Dictionary, day: int) -> Array:
	var ops := w.intrigue.plots
	var who: String = w.people[s.owner].name
	if day<int(s.get("response",0)):
		var effect := "对方仍在密谋"
		if day<int(s.get("watch",0)):
			effect = "戒备还剩 %d 天" % (int(s.watch)-day)
		elif day<int(s.get("falsehood",0)):
			effect = "假消息还会干扰对方 %d 天" % (int(s.falsehood)-day)
		return [{"name":"提防"+who,"icon":"intrigue","ok":false,"harsh":false,"hint":true,"why":"刚采取了行动",
				"desc":"%s，再过 %d 天可反间" % [effect,int(s.response)-day]}]
	var result := [_action(m,s,day,"watch","","提防"+who,"压力 +%d，九十天内对方成功率减 %d%%，进度放慢" % [roundi(m.stress_gain(Ops.WATCH_STRESS)),Ops.GUARD_LOSS],"helmet",true),
			_action(m,s,day,"false","","给%s假消息" % who,"%d 金币，奏效机会 %d%%。拖延一次机会，成功率减 %d%%" % [Ops.FALSE_COST,ops.false_chance(s),Ops.FALSE_LOSS],"quill",true)]
	for id in s.agents:
		if ops.enlisted(s,id):
			var q: Person = w.people[id]
			result.append(_action(m,s,day,"turn",q.id,"策反"+q.name,"%d 金币，机会 %d%%。%s损失两次机会和全部线索" % [Ops.TURN_COST,ops.chance_to_turn(s,q),who],"coins",true))
	for r in result:
		r.tip = r.desc+"。反间每 %d 天一次。" % Ops.RESPONSE_DAYS
		if r.plot_order!="watch":
			r.tip += "对方核过口信时可识破，未成也须付钱。"
		if r.plot_order=="false":
			r.tip += "消息可干扰九十天，对方查明后提前结束。"
	return result
