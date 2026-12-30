extends RefCounted
## 选项只存人名对应的编号、地点和报价。读档和收到答复时仍按当日局势复核。
static func add(e: Dictionary, key: String, label: String, tip: String, gold := 0, details := {}) -> void:
	var option := {"key":key, "label":label, "tip":tip, "gold":gold}
	option.merge(details)
	e.options.append(option)


static func offer(e: Dictionary, p: Person) -> void:
	if e.options.is_empty():
		return
	e.decision_by = p.id
	if not e.has("ai"):
		e.ai = "wait"
		for o in e.options:
			if o.gold == 0 or p.gold >= o.gold:
				e.ai = o.key
				break
	if e.ai=="wait" and p.gold<e.options[0].gold and e.options[0].gold>0 and p.id!="":
		e.result+="。府库不足，首项需 %d 金币" % e.options[0].gold
	var refuse := "谢绝提议" if e.get("answer",false) else "暂不采纳"
	e.options.push_front({"key":"wait", "label":refuse, "tip":"维持原有安排，不支付费用。", "gold":0})


static func queue(w: World, e: Dictionary, kind: String, days: int, fields: Dictionary) -> void:
	var t := w.chronicle.threads
	if not t.has("orders"):
		t.orders = {}
	t.orders[e.id] = {"kind":kind, "due":w.today + days}
	t.orders[e.id].merge(fields)


static func news(w: World, e: Dictionary, ev: Array, message: String) -> void:
	if e.choice!=message:
		e.followup = message
	if w.player != "" and w.player in [e.get("decision_by",""),e.get("sender",""),e.get("peer",""),e.get("king","")]:
		ev.append({"type":"ward_news","person":w.player,"text":e.title+"  "+message})
