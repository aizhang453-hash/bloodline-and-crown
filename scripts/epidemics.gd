extends RefCounted
## 各分区独立排期。等级决定灾期、受灾程度和邻郡事件上限，地方病只影响当地。
const D := preload("res://scripts/ailments.gd")
const YEAR := GameDate.YEAR_DAYS
var w: World


func _init(world: World) -> void:
	w = world


func sheet(c: Dictionary) -> String:
	return w.atlas.sheets[int(c.get("sheet",0))].id


func local(c: Dictionary) -> Array:
	return D.district(c,sheet(c))


func _pick(key: String, count: int) -> int:
	return posmod(hash("local/%d/%s" % [w.name_seed,key]),count)


func black_year() -> int:
	return 1200 + _pick("calamity",226)


func _schedule_black(year: int, ev: Array) -> void:
	var s := w.memory.s
	if w.rules.black_death != "variable" or not s.calamity.is_empty() or year != black_year():
		return
	var c: Dictionary = w.counties[_pick("arrival",w.counties.size())]
	s.calamity = {"day":w.today, "at":c.id}
	w.memory.strike(c.id,3,false,"黑死病",true,w.today,2)
	if w.me() != null:
		var line: String = c.name + "出现黑死病，附近各郡需要戒备"
		w.memory.health.record(line,"",c.id)
		ev.append({"type":"ward_news","person":w.player,"text":line})


func monthly(ev: Array) -> void:
	var date := GameDate.from_day(w.today)
	_schedule_black(int(date[0]),ev)
	var s := w.memory.s
	for id in s.charity.keys():
		if s.charity[id] <= w.today:
			s.charity.erase(id)
	for id in s.watches.keys():
		if watch(id) == null:
			s.watches.erase(id)
	for id in s.safe.keys():
		if int(s.safe[id]) <= w.today:
			s.safe.erase(id)
			s.recent_local.erase(id)
	if w.today < int(s.next):
		return
	var soon := w.today+YEAR*25
	for page in w.atlas.sheets:
		var key: String = page.id
		var due := int(s.regional.get(key,int(s.next)+int(page.get("start",0)>0)*_pick(key+"/first",540)))
		if w.today >= due:
			var token := key + "/" + str(w.today)
			var gap := (4+_pick(token,4))*YEAR
			if w.rules.epidemics == "rare":
				gap *= 2
			elif w.rules.epidemics == "often":
				gap = int(gap*0.5)
			_regional_event(key,token,int(date[1]))
			due = w.today + gap + _pick(token+"/month",360)
		s.regional[key] = due
		soon = mini(soon,due)
	s.next = soon


func _regional_event(key: String, token: String, month: int) -> void:
	var s := w.memory.s
	var choices := []
	var seasonal := []
	for c in w.counties:
		if sheet(c) != key or s.sick.has(c.id):
			continue
		var recent := int(s.safe.get(c.id,0))>w.today
		var after_local: bool = s.recent_local.get(c.id,false)
		if not recent or after_local:
			choices.append(c)
		var profile := local(c)
		if (not recent or not after_local) and (profile[2].is_empty() or month in profile[2]):
			seasonal.append(c)
	if not seasonal.is_empty() and (choices.is_empty() or _pick(token+"/kind",3)==0):
		var place: Dictionary = seasonal[_pick(token+"/place",seasonal.size())]
		w.memory.strike(place.id,0,false,local(place)[0],false,w.today,0,true)
		return
	if choices.is_empty():
		return
	var c: Dictionary = choices[_pick(token+"/place",choices.size())]
	var names := ["血痢","麻疹","天花","时疫"]
	if month in [11,12,1,2]:
		names.append("冬疫")
	var kind: String = names[_pick(token+"/name",names.size())]
	var value := _pick(token+"/tier",100)
	var tier := 2 if value < 5 else (1 if value < 33 else 0)
	w.memory.strike(c.id,tier+1,false,kind,tier>0,w.today,tier)


func doctor(h: Person) -> Person:
	return w.memory.health.officer(h,"physician",w.activities.home(h),w.memory.locations.armies())


func watch(at: String) -> Person:
	var entry: Dictionary = w.memory.s.watches.get(at,{})
	if entry.is_empty() or not w.living.has(entry.owner):
		return null
	var h: Person = w.living[entry.owner]
	if w.activities.home(h) != at or h.prisoner_of != "" or not w.by_id.has(at) or not controls(h,w.by_id[at]):
		return null
	var q := doctor(h)
	return q if q != null and q.id == entry.doctor else null


func watch_problem(h: Person) -> String:
	if h == null or not h.alive or h.prisoner_of != "":
		return "无法指派医师"
	var at := w.activities.home(h)
	if not w.by_id.has(at) or not controls(h,w.by_id[at]):
		return "需要在自己治下的居所"
	var doc := doctor(h)
	if doc == null:
		return "需要一位在廷的健康医师"
	if watch(at) != null:
		return "已经有人主持防疫"
	if w.memory.health.attending(doc) != null:
		return "须先撤回专护"
	return ""


func assign(h: Person, enable: bool) -> Dictionary:
	var at := w.activities.home(h)
	var line := ""
	if enable:
		var why := watch_problem(h)
		if why != "":
			return Regencies.result(false,why)
		var doc := doctor(h)
		w.memory.s.watches[at] = {"owner":h.id, "doctor":doc.id}
		line = doc.name + "在" + w.by_id[at].name + "主持防疫"
	else:
		if w.memory.s.watches.get(at,{}).get("owner","") != h.id:
			return Regencies.result(false,"没有这项差事")
		w.memory.s.watches.erase(at)
		line = "医师回廷，可安排专护或诊治"
	if h == w.me():
		w.memory.health.record(line,h.id,at)
	return Regencies.result(true,line)


func controls(h: Person, c: Dictionary) -> bool:
	return c.lord == h.id or (h.realm != "" and c.holder == h.realm)


func works(c: Dictionary) -> Dictionary:
	var result := {"sickhouse":0,"alms":0}
	for place in c.places:
		for i in mini(Land.slots(place),place.districts.size()):
			var d: Dictionary = place.districts[i]
			for id in result:
				result[id] += int(d.builds.get(id,0))
	return result


func protection(c: Dictionary) -> Dictionary:
	var buildings := works(c)
	var parts := []
	var total := 0
	for id in buildings:
		var n := int(buildings[id])*int(Land.BUILDS[id].mods.resist)
		if n > 0:
			parts.append([Land.called(id,c),n])
	var doc := watch(c.id)
	if doc != null:
		var h: Person = w.living[w.memory.s.watches[c.id].owner]
		parts.append(["医师防疫",6 + w.household.level(h,"physician")*2])
	if w.merchants!=null and w.merchants.civic.decree(w.merchants.s.cities.get(c.id,{}),"health"):
		parts.append(["市集防疫",15])
	if int(w.memory.s.charity.get(c.id,0)) > w.today:
		parts.append(["教座施济院",6])
	for item in parts:
		total += int(item[1])
	return {"total":mini(50,total),"parts":parts}


## 这是郡的游戏进度值，上限取决于等级和已经完工的设施。
func pressure(id: String) -> Dictionary:
	if not w.memory.affected(id):
		return {"value":0,"limit":0,"phase":"已平息","resist":0}
	var x: Dictionary = w.memory.s.sick[id]
	var resist: int = protection(w.by_id[id]).total
	var tier := D.grade(x)
	var peak: int = 28 if x.get("local",false) else D.CAP[tier]
	var limit := maxi(1,roundi(peak*(100-resist)/100.0))
	var days := maxi(0,w.today-int(x.get("since",w.today)))
	var left := int(x.end)-w.today
	var amount := minf(1.0,minf(days/40.0,left/45.0))
	var phase := "渐退" if left <= 45 else ("初起" if days<40 else "正盛")
	return {"value":maxi(1,roundi(limit*(0.40+0.60*amount))),"limit":limit,"phase":phase,"resist":resist}


func begin(id: String, hops: int, already: bool, name: String, severe: bool, day: int, tier: int, district: bool) -> void:
	var s := w.memory.s
	if not w.by_id.has(id):
		return
	if tier < 0:
		tier = 2 if name == "黑死病" else (1 if severe else 0)
	tier = clampi(tier,0,2)
	var old: Dictionary = s.sick.get(id,{})
	if not old.is_empty() and int(old.end)>day:
		if D.name_of(old) == name or D.name_of(old) == "黑死病" or (not already and name != "黑死病"):
			return
	elif int(s.safe.get(id,0)) > day and name != "黑死病" and not already and s.get("recent_local",{}).get(id,false) == district:
		return
	s.aid.erase(id)
	s.safe.erase(id)
	s.recent_local.erase(id)
	var c: Dictionary = w.by_id[id]
	var duration: int = 105 if district else D.PERIODS[tier]
	var remaining := 0 if district else clampi(hops,0,tier+1)
	s.sick[id] = {"level":remaining,"grade":tier,"since":day,"end":day+duration,
		"move":day+60,"disease":name,"severe":tier>0,"local":district}
	if not already:
		var penalty := (1.0-0.01*int(protection(c).total))*(0.5 if district else 1.0)
		c.prosper=maxf(0,c.prosper-(3+tier*2)*penalty)
		c.mood=maxf(-100,c.mood-(6+tier*3)*penalty)
		w.land.refresh(c)


func expand(id: String) -> void:
	var s := w.memory.s
	var x: Dictionary = s.sick[id]
	if s.aid.has(id) or int(x.level)<=0 or w.today<int(x.move) or x.get("local",false):
		return
	var count := 2 if D.grade(x)==2 else 1
	for near in w.by_id[id].neighbors:
		if s.sick.has(near) or (s.safe.get(near,0)>w.today and not s.recent_local.get(near,false)):
			continue
		var shield: int = protection(w.by_id[near]).total
		if shield>0 and _pick(str(x.get("since",0))+"/"+id+"/"+near,100)<shield:
			continue
		begin(near,int(x.level)-1,false,D.name_of(x),D.grade(x)>0,w.today,D.grade(x),false)
		count -= 1
		if count <= 0:
			break
	x.level=0
