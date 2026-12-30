extends RefCounted
const O := preload("res://scripts/history_options.gd")
const Politics := preload("res://scripts/history_power.gd")
const Envoys := preload("res://scripts/history_envoys.gd")
const Works := preload("res://scripts/history_works.gd")


static func prepare(w: World, item: Dictionary, e: Dictionary) -> void:
	var c: Dictionary = w.by_id[e.county]
	if not w.realms.has(c.holder):
		e.result = "当地没有能接办此事的领主"
		return
	var k := w.ruler(c.holder)
	e.king = k.id
	e.owner = c.holder
	e.lord = c.lord
	var actor := k
	if e.route in Envoys.KINDS:
		actor = Envoys.prepare(w,item,e,k)
	elif e.route in Politics.KINDS:
		actor = Politics.prepare(w,item,e,k)
	else:
		Works.prepare(w,item,e,k)
	if e.result == "":
		e.result = "当地主事者暂时没有可行的办法"
	if actor != null and actor.prisoner_of == "" and actor.alive:
		O.offer(e,actor)
	elif actor != null:
		e.options.clear()
		e.result = actor.name+"无法主持此事"


static func choose(w: World, e: Dictionary, key: String, p: Person, ev: Array) -> String:
	if w.rules.timeline != "historical" or p.id != e.decision_by or not p.alive or e.choice != "":
		return ""
	var option: Dictionary = {}
	for o in e.options:
		if o.key == key:
			option = o
	if option.is_empty() or (option.gold > 0 and p.gold < option.gold):
		return ""
	if key == "wait":
		return p.name+"谢绝了提议" if e.get("answer",false) else p.name+"决定暂不采纳"
	var c: Dictionary = w.by_id[e.county]
	if (p.prisoner_of != "" and not (e.has("captive") and p.id==e.captive and key=="accept")) or e.owner != c.holder or not w.realms.has(c.holder) or w.ruler(c.holder).id != e.king:
		return "主事者或辖地有变，原议撤回"
	var reply: String
	if e.route in Envoys.KINDS:
		reply = Envoys.resolve(w,e,option,p,ev)
	elif e.route in Politics.KINDS:
		reply = Politics.resolve(w,e,option,p,ev)
	else:
		reply = Works.resolve(w,e,option,p,ev)
	if reply=="":
		return ""
	return p.name+"，"+reply.replace("你的",p.name+"的").replace("你现在","当下").replace("拉起了派系: ","组成派系")


## 只遍历尚未办完的委托。先摘除到期项，接续阶段可在同一条目下重新登记。
static func tick(w: World, day: int, ev: Array) -> void:
	var t := w.chronicle.threads
	var orders: Dictionary = t.orders
	for id in orders.keys():
		var deal: Dictionary = orders[id]
		if int(deal.due) > day:
			continue
		orders.erase(id)
		for e in w.chronicle.entries:
			if e.id != id:
				continue
			match deal.kind:
				"envoy", "annual", "cargo":
					Envoys.arrive(w,e,deal,ev)
				"japan":
					preload("res://scripts/history_japan_tasks.gd").convene(w,e,deal,ev)
				"study":
					Works.complete(w,e,deal,ev)
				"audience":
					Politics.audience(w,e,deal,ev)
			break
	if orders.is_empty():
		t.erase("orders")
