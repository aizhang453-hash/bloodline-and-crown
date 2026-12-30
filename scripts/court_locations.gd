extends RefCounted
## 疫年使用现有的旅程、驻地和寄居关系。查询不修改人物归属。
var w: World


func _init(world: World) -> void:
	w = world


func heir(p: Person) -> Person:
	if w.hall.independent(p):
		return w.heir(p.realm, w.today)
	if w.is_landed(p):
		return Succession.distribution(w, p, w.today).heir
	return null


func roster(p: Person) -> Dictionary:
	var out := {}
	if p == null or not p.alive:
		return out
	out[p.id] = "本人"
	var next := heir(p)
	if next != null:
		out[next.id] = "继承人"
	for q in w.wives_of(p):
		if q.alive:
			out.get_or_add(q.id, "配偶")
	for q in w.legal_children(p):
		if q.alive:
			out.get_or_add(q.id, "女儿" if q.female else "儿子")
	for q in w._close_family(p):
		out.get_or_add(q.id, "至亲")
	for q in w.household.at_court(p):
		if q.alive:
			var job := w.household.job_of(p, q)
			out.get_or_add(q.id, Household.title(p, job) if job != "" else "廷臣")
	for seat in Councils.SEATS:
		var q := w.council.member(p, seat)
		if q != null and q.alive:
			out.get_or_add(q.id, w.council.seat_name(p, seat))
	for q in w.household.hostages(p):
		out.get_or_add(q.id, "人质")
	for q in w.house_members(p.house):
		if q.alive and (q.guardian == p.id or (w.me() == p and w.is_player_court(q))):
			out.get_or_add(q.id, "族人")
	if not w.service.camp(p).is_empty():
		for q in w.service.company.members(p):
			out.get_or_add(q.id,"营中同伴")
	return out


func armies() -> Dictionary:
	var out := {}
	for a in w.warfare.armies.values():
		var at: String = a.get("loc","")
		if not w.by_id.has(at):
			continue
		if a.get("commander","") != "":
			out[a.commander] = at
		for q in w.troops.knights_in(a):
			out.get_or_add(q.id, at)
	return out


func alone(q: Person) -> bool:
	return w.is_landed(q) or w.synod.seat(q) != "" or not w.service.camp(q).is_empty()


## 分家后有自己的住处。在外作人质、被囚和赴他廷求学有独立的归属。
func keeper(q: Person) -> Person:
	if q.prisoner_of != "":
		return w.living.get(q.prisoner_of)
	if q.hostage_of != "" and w.realms.has(q.hostage_of):
		return w.ruler(q.hostage_of)
	if alone(q):
		return q
	var captain:=w.service.company.leader(q)
	if captain!=null:
		return captain
	if q.court != "":
		var owner := w.council.owner_of(q.court)
		if owner != null and owner.alive:
			return owner
	if not q.adult(w.today) and w.living.has(q.guardian):
		var teacher: Person = w.living[q.guardian]
		if alone(teacher):
			return teacher
		if teacher.court != "":
			var host := w.council.owner_of(teacher.court)
			if host != null and host.alive:
				return host
	var tie: Dictionary = w.lineage.get("adoptions",{}).get(q.id,{})
	if not tie.is_empty() and w.living.has(tie.parent) and (tie.formal or not q.adult(w.today)):
		var adopter: Person = w.living[tie.parent]
		if alone(adopter):
			return adopter
	var spouse := q.living_spouse()
	if spouse != null and alone(spouse):
		return spouse
	for id in [q.father, q.mother]:
		if w.living.has(id) and alone(w.living[id]):
			return w.living[id]
	var rid := w.kin_realm(q)
	if w.realms.has(rid):
		return w.ruler(rid)
	if w.me() != null and w.me().alive and w.is_player_court(q):
		return w.me()
	return null


func home(q: Person) -> String:
	if q == null:
		return ""
	var host := keeper(q)
	return w.activities.home(host if host != null else q)


func place(q: Person, field: Dictionary) -> String:
	if q == null or not q.alive:
		return ""
	if q.prisoner_of != "":
		return home(q)
	if not q.journey.is_empty():
		return q.journey.get("at","")
	if field.has(q.id):
		return field[q.id]
	for x in w.east.s.envoys:
		if x.who == q.id:
			return x.to if int(x.arrive) == w.today else ""
	if w.orient!=null and w.orient.jp.dual.divided() and w.orient.jp.dual.rival()==q:
		return w.orient.jp.dual.state().at
	if w.orient!=null and w.orient.jp.d.get("terms",{}).has(q.id):
		var duty:=w.orient.jp.tenure.stationed(q)
		if duty!="":
			return duty
	if w.orient!=null and w.orient.jp.d.get("locals",{}).has(q.house):
		var village:=w.orient.jp.roots.station(q)
		if village!="":
			return village
	var camp := w.service.camp(q)
	if camp.is_empty() and not w.service.s.camps.is_empty():
		camp=w.service.camp(keeper(q))
	if not camp.is_empty() and not camp.job.is_empty() and not camp.job.landed:
		return ""
	return home(q)


func route_problem(path: Array) -> String:
	if w.memory.s.sick.is_empty():
		return ""
	for leg in path:
		var id: String = leg[0]
		if w.by_id.has(id) and int(w.memory.s.sick.get(id,{}).get("end",0)) > w.today:
			return "途经疫区" + w.by_id[id].name
	return ""


func warning(p: Person, at: String) -> String:
	if w.memory.s.sick.is_empty():
		return ""
	if int(w.memory.s.sick.get(at,{}).get("end",0)) > w.today and w.by_id.has(at):
		return "目的地正在闹疫"
	var origin := w.activities.home(p)
	if origin == "" or at == "":
		return ""
	return route_problem(w.activities._path(origin, at))
