extends RefCounted
## 以在任者及本局领地为准。皇位、家产、朝职、幕府各自交接。
const YEAR := GameDate.YEAR_DAYS
const REALM := "heian_court"
const KIN := "fujiwara_hokke"
const FOUNDER := "jp_yoshifusa"
const SON := "jp_mototsune"
const MOTHER := "jp_akiko"
const Houses := preload("res://scripts/japan_houses.gd")
const Rule := preload("res://scripts/japan_rule.gd")
var w: World
var houses: Houses
var rule: Rule
var s := {}


func _init(world: World) -> void:
	w = world
	houses = Houses.new(w)
	rule = Rule.new(w)


func prepare(fresh: bool) -> void:
	if not w.by_id.has("heian"):
		return
	s = w.orient.s.get_or_add("japan",{"court":"","civil":"","since":0,"right":40,"unrest":15,"next":{},
		"houses":{},"blocs":{},"truce":{},"edicts":{},"office":{},"claims":{},"bakufu":{},"terms":[],
		"news":[],"last":-1,"petitions":{},"serial":0,"letters":{},"restoration":{},"veto":{},"vows":{}})
	if throne()==null:
		return
	if fresh:
		_founders()
	var k := throne()
	s.court = k.house
	for q: Person in w.vassals_of(k):
		if local(q):
			houses.record(q)


func _founders() -> void:
	# 只在新局立传，不把 867 年的人和朝职补进后世的存档。
	w.houses[KIN] = {"id":KIN,"name":"藤原北家","desc":"平安京的公卿世家","color":Color("894f83"),"design":12}
	var f := historical(FOUNDER,"藤原良房",804,false,"diplomacy","清和天皇的外祖父。应天门之变后受命主持朝政。")
	var a := historical(MOTHER,"藤原明子",828,true,"learning","文德天皇的女御，清和天皇的母亲。",f.id)
	var m := historical(SON,"藤原基经",836,false,"stewardship","藤原长良之子，过继给叔父藤原良房。")
	w.lineage.get_or_add("adoptions",{})[m.id] = {"parent":f.id,"birth_house":KIN,"formal":true,"groom":false,"day":w.today,"custom":"yamato"}
	w.lineage.get_or_add("families",{})[f.id] = [m.id]
	var k := throne()
	k.mother = a.id
	w._link_child(a.id,k.id)
	w._kin_dirty = true
	w.ancestor_cache.clear()
	w.dynasties._entry(w.dynasties.dyn_of(KIN))
	s.civil = f.id
	s.since = w.today
	var fam := houses.record(f)
	fam.manors.heian = 1
	fam.court = 4
	fam.preferred = m.id
	w.service.s.houses[KIN] = 1
	note("清和天皇在位，外祖父藤原良房主持朝政",[])


func historical(id: String, label: String, born: int, female: bool, skill: String, info: String, father:="") -> Person:
	var p := Person.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 86700+born
	p.id = id
	p.name = label
	p.culture = "yamato"
	p.rite = "kami"
	p.rank = "noble"
	p.house = KIN
	p.father = father
	p.female = female
	p.birth_day = GameDate.to_day(born,1,1)
	p.birth_estimated = true
	p.dna = Portrait.random_dna(dice,p.culture)
	p.traits = ["diligent","patient","ambitious"] if id!=MOTHER else ["calm","generous","patient"]
	p.education = {"skill":skill,"level":3}
	w._random_skills(dice,p)
	p.base_skills[skill] = 12
	p.court = w.council.key_of(throne())
	p.homeland = "yamato_k"
	p.gold = 36 if id==FOUNDER else 12
	p.prestige = 175 if id==FOUNDER else 65
	p.note = info
	w._register(p)
	return p


func throne() -> Person:
	if not w.realms.has(REALM) or not w.by_id.has("heian") or w.by_id.heian.holder!=REALM:
		return null
	return w.ruler(REALM)


func province(at: String) -> bool:
	return w.by_id.has(at) and w.by_id[at].holder==REALM and w.kingdom_of(w.by_id[at]).id=="yamato_k"


func secure(at: String) -> bool:
	return province(at) and w.by_id[at].occupier=="" and not w.warfare.sieges.has(at)


func local(p: Person) -> bool:
	if p==null or not p.alive or s.is_empty() or throne()==null or p.house=="":
		return false
	if w.is_landed(p):
		return w.realm_of_person(p)==REALM and (p==throne() or w.lands_of(p).any(func(c):return province(c.id)))
	return p.court==w.council.key_of(throne()) and w.service.camp(p).is_empty() and (s.houses.has(p.house) or p.house==KIN or p.house==throne().house)


func able(p: Person) -> bool:
	return local(p) and p.adult(w.today) and p.prisoner_of=="" and p.hostage_of=="" and not p.clergy


# 朝廷在职者、本家常住公卿与领禄家臣不能被当作无事可做的游客遣散。
func retained(p:Person) -> bool:
	if s.is_empty():
		return false
	if p.court=="r:"+REALM:
		return p.house==KIN or p.id==s.civil or s.office.has(p.id) or houses.head(p.house)==p
	if p.court.begins_with("p:"):
		var owner:Person=w.council.owner_of(p.court)
		return owner!=null and p.id in s.houses.get(owner.house,{}).get("retainers",[])
	return false


func premier() -> Person:
	return w.living.get(s.get("civil",""))


func general() -> Person:
	return w.living.get(s.get("bakufu",{}).get("who",""))


func rank(p: Person) -> String:
	if s.is_empty() or p==null or not p.alive or throne()==null or p==throne():
		return ""
	if p.id==s.bakufu.get("who",""):
		return "征夷大将军"
	if p.id==s.civil:
		return "摄政" if p.id==FOUNDER or not throne().adult(w.today) else "关白"
	if p.id==MOTHER and throne().mother==p.id:
		return "皇太后"
	if s.office.has(p.id):
		var at: String = s.office[p.id]
		if w.service.post(p)==at and province(at):
			return w.by_id[at].name+"国司"
	if p.house==KIN and p.realm=="" and not w.is_landed(p):
		return "平安京公卿"
	return ""


func note(line: String, ev: Array, house:="") -> void:
	s.news.push_front(GameDate.text(w.today)+"    "+line)
	s.news.resize(mini(s.news.size(),40))
	var me := w.me()
	if local(me) and (house=="" or house==me.house):
		ev.append({"type":"ward_news","person":me.id,"text":line})


func change(right: int, unrest: int) -> void:
	s.right = clampi(int(s.right)+right,0,100)
	s.unrest = clampi(int(s.unrest)+unrest,0,100)


func result(ok: bool, text: String) -> Dictionary:
	return Regencies.result(ok,text)


func order(ev: Array, cb: Callable, args: Array) -> Dictionary:
	return cb.callv(args+[ev])


func on_death(dead: Person, heir: Person, ev: Array) -> void:
	if s.is_empty() or throne()==null:
		return
	if dead.id==s.civil:
		s.civil = ""
		note(dead.name+"去世，朝廷重新议定由谁辅政",ev)
	if s.court!=throne().house:
		s.court = throne().house
	s.office.erase(dead.id)
	var fam: Dictionary = s.houses.get(dead.house,{})
	if not fam.is_empty() and fam.head==dead.id:
		var successor := houses.next(dead,heir)
		fam.head = successor.id if successor!=null else ""
		fam.preferred = ""
		if dead.id==w.player and heir==null and dead.realm=="" and not ev.any(func(e):return e.type in ["escheat","camp_heir","office_heir","succession"] and e.get("dead","")==dead.id):
			if successor!=null:
				successor.gold += maxf(0.0,dead.gold)
				ev.append({"type":"office_heir","dead":dead.id,"person":successor.id,"icon":"book","title":"接过家业","text":successor.name+"接手家中庄园。朝职和兵权另议。"})
			else:
				ev.append({"type":"jp_end","dead":dead.id})
	if dead.id==s.bakufu.get("who",""):
		rule.vacancy(dead,ev)
	if dead.id==s.get("emperor",""):
		s.emperor = throne().id
		change(-8,5)


func monthly(ev: Array) -> void:
	if s.is_empty():
		return
	var month := w._month_index(w.today)
	if s.last==month:
		return
	s.last = month
	if throne()==null:
		if not s.bakufu.is_empty():
			rule.close("朝廷失去平安京",ev)
		s.civil = ""
		s.petitions.clear()
		return
	s.emperor = throne().id
	s.court = throne().house
	if not local(premier()):
		s.civil = ""
	for id in s.office.keys():
		if not w.living.has(id) or w.service.post(w.living[id])!=s.office[id]:
			s.office.erase(id)
	houses.clean(ev)
	houses.harvest(ev)
	rule.monthly(ev)
	if month%12==0:
		houses.year(ev)
		rule.year(ev)
