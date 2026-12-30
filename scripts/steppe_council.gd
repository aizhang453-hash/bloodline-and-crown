extends RefCounted
## 席位跟随本部，个人承诺只对受誓人有效。
const YEAR := GameDate.YEAR_DAYS
const TASKS := ["安抚诸部","照料牧群","整顿营地","筹备迁徙"]
const EFFECTS := ["提高盟部和贡部的服从","每季为本部增添牧畜","稳定驻地掌控，减轻灾损","减少转场所需牲畜"]
const SKILLS := ["diplomacy","stewardship","martial","learning"]
const LEVELS := ["各自为政","诸帐听命","号令各部","统领草原","共主威权"]
const NEED := [0,100,145,190,240]
var w: World


func _init(world: World) -> void:
	w = world


func state(rid: String) -> Dictionary:
	var s := w.steppe.s
	if not s.halls.has(rid):
		s.halls[rid] = {"seats":["","","",""],"tier":0,"next":0,"trained":{},"feats":{},
			"losses":[],"promise":{},"tutor":0,"disaster":0,"spring":0,"replace":{}}
	return s.halls[rid]


func subject(rid: String, other: String) -> bool:
	var s := w.steppe.s
	var link: Dictionary = s.tribute.get(other,s.oaths.get(other,{}))
	return link.get("to","")==rid and int(link.get("until",w.today+1))>w.today


func eligible(p: Person, q: Person) -> bool:
	if q==null or q==p or not q.alive or not q.adult(w.today) or q.prisoner_of!="" or q.hostage_of!="" or q.clergy:
		return false
	if q.realm!="":
		return subject(p.realm,q.realm)
	if w.is_landed(q):
		return q.liege_realm==p.realm
	return q.house==p.house or w.council.key_of(p)==q.court or q==w.partner_of(p) or w.regency.council(p).has(q)


func pool(p: Person) -> Array:
	var out := []
	var all := w.vassals_of(p)+w.house_members(p.house)+w.household.at_court(p)+w.regency.council(p)
	for rid in w.realm_order:
		if w.realms.has(rid) and subject(p.realm,rid):
			all.append(w.ruler(rid))
	for q: Person in all:
		if not out.has(q) and eligible(p,q):
			out.append(q)
	return out


func seat(p: Person, i: int) -> Person:
	var q: Person = w.living.get(state(p.realm).seats[i])
	return q if eligible(p,q) else null


func benefit(p: Person, i: int) -> int:
	var q := seat(p,i)
	if q==null or q.opinion_of(p).total< -25:
		return 0
	return clampi(1+int(q.skill(SKILLS[i],w.today)/9.0),1,3)


func appoint(p: Person, i: int, uid: String) -> Dictionary:
	if not active(p) or i not in range(4):
		return Regencies.result(false,"须由在位首领出面")
	var h := state(p.realm)
	var q: Person = w.living.get(uid)
	if not eligible(p,q) or uid in h.seats or h.replace.get(str(i),0)>w.today:
		return Regencies.result(false,"已有席位、资格已变或尚未到改任期")
	var former := seat(p,i)
	if former!=null:
		former.remember(p.id,"被撤去议席",-18,w.today+3*YEAR)
	h.seats[i] = uid
	h.replace[str(i)] = w.today+90
	return Regencies.result(true,q.name+"负责"+TASKS[i])


func fill(p: Person) -> void:
	var h := state(p.realm)
	var choices := pool(p)
	for i in 4:
		if seat(p,i)!=null:
			continue
		h.seats[i] = ""
		var best := -1000
		for q: Person in choices:
			if q.id in h.seats:
				continue
			var points: int = q.skill(SKILLS[i],w.today)*2+int(q.opinion_of(p).total/4.0)
			if points>best:
				best = points
				h.seats[i] = q.id


func active(p: Person) -> bool:
	return p!=null and p.alive and p.prisoner_of=="" and p.hostage_of=="" and p.realm!="" and w.realms.has(p.realm) and w.realms[p.realm].government=="nomad" and w.ruler(p.realm)==p


func raise_reason(p: Person) -> String:
	if not active(p) or not p.adult(w.today):
		return "须成年首领出面"
	var h := state(p.realm)
	var lv := int(h.tier)+1
	if lv>=NEED.size():
		return "已到最高级"
	if int(h.next)>w.today:
		return GameDate.text(int(h.next))+"后可再提高"
	if lv==4 and w.steppe.s.lord!=p.realm:
		return "须受各部拥戴为大汗"
	if w.steppe.s.camps.get(p.realm,{}).get("stock",0)<NEED[lv] or p.prestige<40*lv:
		return "牧群或威望不足"
	return ""


func promote(p: Person) -> Dictionary:
	var why := raise_reason(p)
	if why!="":
		return Regencies.result(false,why)
	var h := state(p.realm)
	h.tier += 1
	p.prestige -= 40*int(h.tier)
	h.next = w.today+5*YEAR
	return Regencies.result(true,"支配力提高，牧群上限与号召力增加")


func mentor(p: Person, uid: String) -> Dictionary:
	if not active(p) or not p.adult(w.today) or not w.living.has(uid) or w.heir(p.realm,w.today)!=w.living[uid]:
		return Regencies.result(false,"继承人已经变化")
	var h := state(p.realm)
	if h.tutor>w.today or p.prestige<30 or h.trained.get(uid,0)>=3:
		return Regencies.result(false,"每年一次，每人最多三次，需 30 威望")
	p.prestige -= 30
	h.trained[uid] = int(h.trained.get(uid,0))+1
	h.tutor = w.today+YEAR
	return Regencies.result(true,w.people[uid].name+"随行议事，诸部渐渐熟悉这位继承人")


func defeats(h: Dictionary) -> int:
	return mini(3,h.losses.filter(func(t):return t>w.today-3*YEAR).size())


func trust(p: Person, q: Person, future: Person = null) -> Dictionary:
	var h := state(p.realm)
	var who := p if future==null else future
	var own := int(w.steppe.s.camps.get(p.realm,{}).get("stock",0))
	var other := int(w.steppe.s.camps.get(q.realm,{}).get("stock",0))
	var regard := clampi(int(q.opinion_of(who).total),-80,70)
	var close := 12*int(q.house==who.house)+16*int(q.id in who.friends)-35*int(q.id in who.rivals)
	var force := 0
	if q.realm!="" and q.realm!=p.realm:
		force = (-20 if other>own else 6) + (-15 if w.warfare.strength(q)>w.warfare.strength(p) else 0)
	var vow: Dictionary = h.promise.get(q.id,{})
	var oath := 30 if vow.get("to","")==who.id and vow.until>w.today else 0
	var seat_bonus := 10 if q.id in h.seats else 0
	var authority := 5*int(h.tier)+clampi(int(who.prestige/40.0),0,16)+int(who.dread/8.0)
	var training := 8*int(h.trained.get(who.id,0))
	var troubles := 10*defeats(h)+12*int(own<55)+15*int(h.disaster>w.today)+12*int(not who.adult(w.today))
	var score := 33+regard+close+force+oath+seat_bonus+authority+training+2*benefit(p,0)-troubles
	return {"score":score,"regard":regard,"ties":close+oath+seat_bonus,"power":force+authority+2*benefit(p,0),"training":training,"burden":troubles}


func pledge(p: Person, who: String, uid: String) -> Dictionary:
	if not active(p) or not p.adult(w.today):
		return Regencies.result(false,"须由成年首领出面")
	var q: Person = w.living.get(uid)
	var heir := w.heir(p.realm,w.today)
	if not eligible(p,q) or who!=p.id and (heir==null or who!=heir.id) or who==uid or q.id==w.player:
		return Regencies.result(false,"须本人应允，或继承人已变")
	var h := state(p.realm)
	var a: Dictionary = w.steppe.s.camps.get(p.realm,{})
	var vow: Dictionary = h.promise.get(uid,{})
	if vow.get("until",0)>w.today or p.prestige<45 or a.get("stock",0)<35:
		return Regencies.result(false,"已立誓或未备足 45 威望和 35 头牲畜")
	if trust(p,q,w.living[who]).score<20 or w.steppe.s.crises.has(p.realm):
		return Regencies.result(false,"对方不肯立誓，争位期间也不能重立誓言")
	h.promise[uid] = {"to":who,"until":w.today+5*YEAR}
	p.prestige -= 45
	a.stock -= 10
	if w.steppe.s.camps.has(q.realm):
		w.steppe.s.camps[q.realm].stock += 10
	return Regencies.result(true,q.name+"宣誓五年内支持"+w.people[who].name)
