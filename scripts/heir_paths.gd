class_name HeirPaths
extends RefCounted
## 王位与扮演对象分别结算。生前的偏爱只改变候选顺序，不改变分家。
static func relatives(w: World, p: Person) -> Array:
	var kin := []
	for child: Person in w.children_of(p):
		if child.alive and w.dynasties.same(p.house, child.house):
			kin.append(child)
		for grandchild: Person in w.children_of(child):
			if grandchild.alive and w.dynasties.same(p.house, grandchild.house) and grandchild not in kin:
				kin.append(grandchild)
	return kin


static func favourite(w: World, p: Person) -> String:
	if p == null or w.lineage.get("owner","") != p.id:
		return ""
	var id: String = w.lineage.get("pick","")
	if not w.living.has(id) or not w.dynasties.same(p.house, w.people[id].house):
		return ""
	return id


static func prefer(w: World, p: Person, id: String) -> Dictionary:
	if p == null or not p.alive or p.id != w.player or not w.is_landed(p):
		return Regencies.result(false,"须由在位的领主选择")
	if id == "":
		w.lineage.erase("pick")
		w.lineage.erase("owner")
		return Regencies.result(true,"不再偏爱某位子孙")
	var q: Person = w.living.get(id)
	if q == null or q not in relatives(w,p):
		return Regencies.result(false,"须是同王朝的子女或孙辈")
	w.lineage.owner = p.id
	w.lineage.pick = q.id
	return Regencies.result(true,"继位时优先列出%s，不改变分家" % q.name)


## 有地产的子孙即使未成年也能由摄政照料。无地者须能独立扎营。
static func problem(w: World, q: Person) -> String:
	if q == null or not q.alive:
		return "已离世"
	if q.prisoner_of != "" or q.hostage_of != "":
		return "获释或归家后才可选"
	if q.clergy or w.synod.seat(q) != "" or not w.merchants.shop(q).is_empty():
		return "另有教职或商号"
	if not q.journey.is_empty() or not w.activities.current(q).is_empty() or w.east.travelling(q):
		return "行程结束后可选"
	if w.is_landed(q):
		return ""
	if not q.adult(w.today):
		return "无地子孙成年后可带家人出发"
	if w.warfare._commanding(q.id):
		return "带兵期间不能离队"
	if not w.service.camp(q).is_empty():
		return ""
	if q.concubine_of != "" or q.guest_until > w.today:
		return "尚不能自己立户"
	if q.court != "":
		var court: Person = w.council.owner_of(q.court)
		if court != null and (w.council.seat_of(court,q) != "" or w.household.job_of(court,q) != ""):
			return "卸任宫廷职务后可选"
	return ""


static func hometown(w: World, p: Person) -> String:
	var post := w.service.post(p)
	if w.by_id.has(post) and not w.is_landed(p) and w.service.camp(p).is_empty():
		return post
	return w.service.road(p,"")


static func path_title(w: World, p: Person) -> String:
	if w.is_landed(p):
		return w.title_of(p)
	if w.service.post(p) != "":
		return "在任行省官"
	return "带家人流浪" if w.service.camp(p).is_empty() else "经营营地"


static func options(w: World) -> Array:
	var state: Dictionary = w.lineage.get("choice",{})
	var p: Person = w.people.get(state.get("dead",""))
	var h: Person = w.living.get(state.get("heir",""))
	if p == null or p.alive or h == null or w.player != h.id or not w.is_landed(h) or not w.dynasties.same(p.house,h.house):
		return []
	var first := favourite(w,p)
	var out := []
	for q: Person in w.dynasties.members(w.dynasties.dyn_of(p.house)):
		if q == h or q == p or problem(w,q) != "":
			continue
		var score := (100 if q.id == first else 0) + (20 if p.id in [q.father,q.mother] else 0) + (8 if w.is_landed(q) else 0) + (4 if w.service.post(q) != "" else 0)
		out.append({"id":q.id,"score":score,"at":hometown(w,q),"favourite":q.id == first})
	out.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.score > b.score if a.score != b.score else a.id < b.id)
	return out


static func open_choice(w: World, dead: Person, id: String) -> void:
	w.lineage.choice = {"dead":dead.id,"heir":id}
	if options(w).is_empty():
		finish(w)


static func finish(w: World) -> void:
	w.lineage.erase("choice")
	w.lineage.erase("owner")
	w.lineage.erase("pick")


static func follow(w: World, id: String) -> Dictionary:
	var state: Dictionary = w.lineage.get("choice",{})
	if state.is_empty() or state.heir != w.player:
		return Regencies.result(false,"当前没有待选的族人")
	if id == w.player:
		finish(w)
		return Regencies.result(true,"跟随继承人")
	for item: Dictionary in options(w):
		if item.id != id:
			continue
		var q: Person = w.people[id]
		if not w.is_landed(q) and w.service.camp(q).is_empty():
			var result := w.service.begin(q,item.at)
			if not result.ok:
				return result
		w.player = q.id
		finish(w)
		return {"ok":true,"text":"接下来扮演"+q.name,"at":item.at}
	return Regencies.result(false,"这位族人已不能选择")
