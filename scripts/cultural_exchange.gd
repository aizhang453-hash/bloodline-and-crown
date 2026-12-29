class_name CulturalExchange
extends RefCounted
## 向外地请教。委托随领主继承，已经学到的技艺归本地文化。
const METHODS := {
	"book":{"name":"译书","skill":"learning","months":12,"gold":18,"piety":60},
	"craft":{"name":"延请工匠","skill":"stewardship","months":18,"gold":30,"piety":90}
}
var w: World
var jobs := {}
var records := {}


func _init(world: World) -> void:
	w = world


func job(p: Person) -> Dictionary:
	return jobs.get(p.id,{}) if p != null else {}


func _problem(text: String) -> Dictionary:
	return {"ok":false,"text":text}


func _done(text: String) -> Dictionary:
	return {"ok":true,"text":text}


func _patron(p: Person) -> String:
	if p == null or not p.alive or not w.is_landed(p):
		return "需要有领地的领主"
	if p.prisoner_of != "":
		return "获释后才能安排"
	if not w.cultures.all.has(p.culture) or w.cultures.land_count(p.culture) == 0:
		return "本族还没有定居地"
	return ""


func _link(p: Person, a: String, b: String, kind: String, blocked: Dictionary, out: Dictionary) -> void:
	if not w.by_id.has(a) or not w.by_id.has(b) or blocked.has(a) or blocked.has(b):
		return
	var first: Dictionary = w.by_id[a]
	var other: Dictionary = w.by_id[b]
	var folk: String = other.folk
	if folk == p.culture or out.has(folk) or not w.cultures.all.has(folk):
		return
	if first.holder != w.realm_of_person(p) or first.occupier != "" or other.occupier != "":
		return
	if not w.realms.has(other.holder) or not w.realms.has(first.holder):
		return
	var ruler := w.ruler(other.holder)
	if w.warfare.hostile(w.ruler(first.holder).id,ruler.id) or w.warfare.hostile(p.id,ruler.id) or w.warfare.hostile(p.id,other.lord):
		return
	out[folk] = {"a":a,"b":b,"kind":kind}


## 只用本国能接触到的城镇。遇阻时可经同一文化的另一座城往来。
func routes(p: Person) -> Dictionary:
	var out := {}
	if p == null or not p.alive or not w.is_landed(p):
		return out
	var realm := w.realm_of_person(p)
	var blocked := {}
	for id in w.warfare.sieges:
		blocked[id] = true
	for battle in w.warfare.battles.values():
		blocked[battle.loc] = true
	for link in w.trade.links:
		if link.realm == realm and float(link.moved) > 0:
			var a: String = w.trade.hubs.get(link.a,"")
			var b: String = w.trade.hubs.get(link.b,"")
			if w.by_id.has(a) and w.by_id.has(b) and w.by_id[a].holder == realm and w.by_id[b].holder == realm:
				_link(p,a,b,"商路",blocked,out)
				_link(p,b,a,"商路",blocked,out)
	for link in w.atlas.routes:
		var kind := "海路" if link[3] else "驿路"
		_link(p,link[0],link[1],kind,blocked,out)
		_link(p,link[1],link[0],kind,blocked,out)
	for c in w.counties_of(realm):
		for id in c.neighbors:
			if w.by_id[id].holder != realm:
				_link(p,c.id,id,"邻国",blocked,out)
	for c in w.counties:
		for id in c.get("routes",{}):
			_link(p,c.id,id,"海路",blocked,out)
			_link(p,id,c.id,"海路",blocked,out)
	return out


func offers(p: Person, source: String) -> Array:
	if not w.cultures.all.has(source) or p.culture == source or not w.cultures.all.has(p.culture):
		return []
	return w.cultures.learnable(p.culture).filter(func(inv: String) -> bool:
		return w.cultures.knows(source,inv))


func _available(q: Person) -> String:
	if q == null or not q.alive:
		return "人选已去世，请另选一人"
	if not q.adult(w.today):
		return "人选尚未成年"
	if q.hostage_of != "" or q.guest_until > 0:
		return "寄居者和访客不能受命"
	if q.prisoner_of != "":
		return "人选被囚"
	if not q.journey.is_empty() or w.east.travelling(q):
		return "人选尚在途中"
	return ""


func _belongs(p: Person, q: Person) -> bool:
	if q == p:
		return true
	if q.court != "" and q.court != w.council.key_of(p):
		return false
	if w.council.seat_of(p,q) != "" or w.household.job_of(p,q) != "":
		return true
	if w.is_landed(q):
		return w.liege_of(q) == p
	return w.council.at_court(p,q) or (p.id == w.player and w.is_player_court(q))


func envoy_problem(p: Person, q: Person, source: String) -> String:
	var why := _available(q)
	if why != "":
		return why
	if not _belongs(p,q):
		return "人选已离廷"
	if not w.cultures.all.has(source):
		return "来源不明"
	for id in [p.culture,source]:
		var lang: String = w.cultures.all[id].language
		if not Cultures.speaks(q,lang):
			return "需会" + Cultures.LANGUAGES[lang]
	return ""


func court(p: Person) -> Array:
	var people := [p]
	for q: Person in w.regency.council(p) + w.household.at_court(p) + w.vassals_of(p) + w.house_members(p.house):
		if not people.has(q) and _available(q) == "" and _belongs(p,q):
			people.append(q)
	return people


func trainee_language(p: Person, q: Person, source: String) -> String:
	if q == p or _available(q) != "" or w.is_landed(q) or not _belongs(p,q) or not w.cultures.all.has(source):
		return ""
	var local: String = w.cultures.all[p.culture].language
	var foreign: String = w.cultures.all[source].language
	if Cultures.speaks(q,local) == Cultures.speaks(q,foreign):
		return ""
	return foreign if Cultures.speaks(q,local) else local


func train(p: Person, q: Person, source: String) -> Dictionary:
	if p != w.me() or _patron(p) != "" or not routes(p).has(source):
		return _problem("这条路线已不可用")
	var lang := trainee_language(p,q,source)
	if lang == "" or not q.learning.is_empty():
		return _problem("不能改派此人学话")
	var result := w.cultures.study(q,lang)
	if result.ok:
		result.text = q.name + result.text
	return result


func envoys(p: Person, source: String, pool := []) -> Array:
	var result := []
	for q: Person in (court(p) if pool.is_empty() else pool):
		if envoy_problem(p,q,source) == "":
			result.append(q)
	result.sort_custom(func(a: Person,b: Person) -> bool:
		return a.skill("learning",w.today) + a.skill("stewardship",w.today) > b.skill("learning",w.today) + b.skill("stewardship",w.today))
	return result


func aid_problem(p: Person) -> String:
	var seat := w.council.seat_name(p,"chaplain")
	var q := w.council.member(p,"chaplain")
	if q == null or not q.alive:
		return "请先任命" + seat
	if _available(q) != "":
		return seat + "暂时无法相助"
	if q.faith() != p.faith():
		return seat + "与你信仰不同"
	if q.opinion_of(p).total < 0:
		return seat + "对你的好感需达到 0"
	return ""


func _study_problem(p: Person, source: String, inv: String, who: String, road: Dictionary) -> String:
	var why := _patron(p)
	if why != "":
		return why
	if source == p.culture or not w.cultures.knows(source,inv):
		return "对方尚未掌握这项技艺"
	if not w.cultures.learnable(p.culture).has(inv):
		return "本族已掌握或暂不能研究这项技艺"
	if road.is_empty():
		return "道路不通，等待复通或另选来源"
	return envoy_problem(p,w.living.get(who),source)


func cost_problem(p: Person, mode: String, aid: bool) -> String:
	if not METHODS.has(mode):
		return "没有这种学法"
	var method: Dictionary = METHODS[mode]
	if aid:
		var why := aid_problem(p)
		if why != "":
			return why
		return "需要 %d 虔诚" % method.piety if p.piety < method.piety else ""
	return "需要 %d 金币" % method.gold if p.gold < method.gold else ""


func monthly_gain(q: Person, mode: String) -> float:
	var value := clampi(q.skill(METHODS[mode].skill,w.today),0,30)
	return (0.8 if mode == "book" else 0.9) + 0.04 * value


func start(p: Person, source: String, inv: String, who: String, mode: String, aid: bool) -> Dictionary:
	if p == null or p.id != w.player or jobs.has(p.id):
		return _problem("一次只能安排一项委托")
	var road: Dictionary = routes(p).get(source,{})
	var why := _study_problem(p,source,inv,who,road)
	if why == "":
		why = cost_problem(p,mode,aid)
	if why != "":
		return _problem(why)
	var method: Dictionary = METHODS[mode]
	var patron := ""
	if aid:
		p.piety -= method.piety
		patron = w.council.member(p,"chaplain").id
	else:
		p.gold -= method.gold
	jobs[p.id] = {"culture":p.culture,"source":source,"inv":inv,"who":who,"mode":mode,"aid":aid,
		"patron":patron,"months":0,"gain":0.0,"paused":"","road":road,"start":w.today}
	return _done("已托%s向%s请教%s" % [w.people[who].name,w.cultures.all[source].name,Cultures.INVENTIONS[inv].name])


func change(p: Person, source: String, who: String) -> Dictionary:
	var x := job(p)
	if x.is_empty() or w.player != p.id or x.culture != p.culture:
		return _problem("没有可接手的委托")
	var road: Dictionary = routes(p).get(source,{})
	var why := _study_problem(p,source,x.inv,who,road)
	if why != "":
		return _problem(why)
	x.source = source
	x.who = who
	x.road = road
	x.paused = ""
	return _done("%s接手余下的工作，无需另付费用" % w.people[who].name)


func _file(p: Person, status: String) -> String:
	var x := job(p)
	var name: String = Cultures.INVENTIONS[x.inv].name
	var title := "%s    %s" % [name,status]
	var line := "%s向%s请教了 %d 个月，研究进度增加 %.1f%%" % [w.people[x.who].name,w.cultures.all[x.source].name,x.months,x.gain]
	var book: Array = records.get_or_add(p.id,[])
	book.push_front({"date":GameDate.text(w.today),"title":title,"text":line,"mode":x.mode})
	if book.size() > 6:
		book.pop_back()
	jobs.erase(p.id)
	return "%s，累计增加 %.1f%%" % [title,x.gain]


func cancel(p: Person) -> Dictionary:
	if job(p).is_empty() or w.player != p.id:
		return _problem("没有进行中的委托")
	return _done(_file(p,"已撤回"))


func succession(p: Person, heir: Person, events: Array) -> void:
	if not jobs.has(p.id) and not records.has(p.id):
		return
	var pass_on := heir != null and heir.alive and events.any(func(ev: Dictionary) -> bool:
		return ev.type in ["succession","vassal_succession"] and ev.dead == p.id and ev.heir == heir.id)
	if pass_on:
		if jobs.has(p.id):
			if jobs.has(heir.id) or job(p).culture != heir.culture:
				_file(p,"委托结束")
			else:
				jobs[heir.id] = job(p)
		if records.has(p.id):
			var book: Array = records.get(heir.id,[]) + records[p.id]
			records[heir.id] = book.slice(0,6)
	jobs.erase(p.id)
	records.erase(p.id)


func _notify(p: Person, line: String, events: Array) -> void:
	if p.id == w.player:
		events.append({"type":"culture_news","culture":p.culture,"text":line,"day":w.today})


func _tick(p: Person, day: int, events: Array) -> void:
	var x := job(p)
	var cu := w.cultures
	if x.culture != p.culture or not w.is_landed(p):
		_notify(p,_file(p,"委托结束"),events)
		return
	if cu.knows(p.culture,x.inv):
		_notify(p,_file(p,"已经掌握"),events)
		return
	var road: Dictionary = routes(p).get(x.source,{})
	var why := _study_problem(p,x.source,x.inv,x.who,road)
	var name: String = Cultures.INVENTIONS[x.inv].name
	if why != "":
		if why != x.paused:
			_notify(p,"%s暂停，%s" % [name,why],events)
		x.paused = why
		return
	if x.paused != "":
		_notify(p,"继续向%s请教%s" % [cu.all[x.source].name,name],events)
	x.road = road
	x.paused = ""
	var progress: Dictionary = cu.all[p.culture].progress
	var before := float(progress.get(x.inv,0.0))
	var amount := minf(monthly_gain(w.people[x.who],x.mode),100.0-before)
	x.months += 1
	x.gain += amount
	progress[x.inv] = before + amount
	if progress[x.inv] >= 100.0:
		cu._know(p.culture,x.inv,day,events)
		_file(p,"已经掌握")
	elif x.months >= METHODS[x.mode].months:
		_notify(p,_file(p,"委托完成"),events)


func monthly(day: int, events: Array) -> void:
	for id in jobs.keys():
		if w.living.has(id):
			_tick(w.living[id],day,events)
		else:
			jobs.erase(id)


func restore(data: Dictionary) -> void:
	jobs = data.get("jobs",{})
	records = data.get("records",{})
	for id in jobs.keys():
		var x: Dictionary = jobs[id]
		if not w.people.has(id) or not w.people.has(x.who) or not METHODS.has(x.mode) or not Cultures.INVENTIONS.has(x.inv) or not w.cultures.all.has(x.source):
			jobs.erase(id)
			continue
		x.months = int(x.months)
		x.start = int(x.start)
