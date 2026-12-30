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
const Tenure:=preload("res://scripts/japan_tenure.gd")
const Domains:=preload("res://scripts/japan_domains.gd")
const Fiefs:=preload("res://scripts/japan_fiefs.gd")
const Kin:=preload("res://scripts/japan_kin.gd")
const Roots:=preload("res://scripts/japan_roots.gd")
const Defiance:=preload("res://scripts/japan_defiance.gd")
const Insei:=preload("res://scripts/japan_insei.gd")
const Board:=preload("res://scripts/japan_board.gd")
const Courts:=preload("res://scripts/japan_courts.gd")
const Accord:=preload("res://scripts/japan_accord.gd")
var dual:Courts
var accord:Accord
var board:Board
var insei:Insei
var roots:Roots
var defiance:Defiance
var tenure:Tenure
var domains:Domains
var fiefs:Fiefs
var kin:Kin
var d:Dictionary={}
var w: World
var houses: Houses
var rule: Rule
var s := {}


func _init(world: World) -> void:
	w = world
	houses = Houses.new(w)
	rule = Rule.new(w)
	tenure=Tenure.new(w)
	domains=Domains.new(w)
	fiefs=Fiefs.new(w)
	kin=Kin.new(w)
	insei=Insei.new(w)
	board=Board.new(w)
	dual=Courts.new(w)
	accord=Accord.new(w)
	roots=Roots.new(w)
	defiance=Defiance.new(w)


func prepare(fresh: bool) -> void:
	if not w.by_id.has("heian"):
		return
	s = w.orient.s.get_or_add("japan",{"court":"","civil":"","since":0,"right":40,"unrest":15,"next":{},
		"houses":{},"blocs":{},"truce":{},"edicts":{},"office":{},"claims":{},"bakufu":{},"terms":[],
		"news":[],"last":-1,"petitions":{},"serial":0,"letters":{},"restoration":{},"veto":{},"vows":{}})
	d=s.get_or_add("provinces",{"terms":{},"careers":{},"plots":{},"requests":{},"seals":{},"bonds":{},"wards":{},"log":[],"next":{},"serial":0,"influence":{},"ledger":{},"cadets":{},"year":-1})
	d.merge({"locals":{},"gentry":{},"holds":{},"palace":{},"retired":{}})
	if throne()==null:
		return
	if fresh:
		_founders()
	var k := throne()
	s.court = k.house
	for q: Person in w.vassals_of(k):
		if local(q):
			houses.record(q)
	if fresh:
		kin.founders()
	tenure.recover()


func _founders() -> void:
	# 只在新局立传，不把 867 年的人和朝职补进后世的存档。
	w.houses[KIN] = {"id":KIN,"name":"藤原北家","desc":"平安京的公卿世家","color":Color("894f83"),"design":12}
	var f := historical(FOUNDER,"藤原良房",804,false,"diplomacy","清和天皇的外祖父。应天门之变后受命主持朝政。")
	var a := historical(MOTHER,"藤原明子",828,true,"learning","文德天皇的女御，清和天皇的母亲。",f.id)
	historical("jp_nagara","藤原长良",802,false,"diplomacy","良房的兄长，藤原基经的生父。","",KIN,856)
	var m := historical(SON,"藤原基经",836,false,"stewardship","藤原长良之子，过继给叔父藤原良房。","jp_nagara")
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


func historical(id: String, label: String, born: int, female: bool, skill: String, info: String, father:="",family:=KIN, died:=0) -> Person:
	var p := Person.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 86700+born
	p.id = id
	p.name = label
	p.culture = "yamato"
	p.rite = "kami"
	p.rank = "noble"
	p.house = family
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
	if died>0:
		p.alive=false
		p.death_day=GameDate.to_day(died,1,1)
		p.court=""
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
	if not w.service.camp(p).is_empty():
		return false
	if p.court==w.council.key_of(throne()):
		return s.houses.has(p.house) or p.house==KIN or p.house==throne().house
	var h:=houses.head(p.house)
	return h!=null and h!=p and p.court in ["","p:"+h.id] and (h.court=="r:"+REALM or (w.is_landed(h) and w.realm_of_person(h)==REALM))


func able(p: Person) -> bool:
	return local(p) and p.adult(w.today) and p.prisoner_of=="" and p.hostage_of=="" and not p.clergy


# 朝廷在职者、本家常住公卿与领禄家臣不能被当作无事可做的游客遣散。
func retained(p:Person) -> bool:
	if s.is_empty():
		return false
	if p.court=="r:"+REALM:
		return dual.retained(p) or insei.prior(p) or p.house==KIN or p.id==s.civil or s.office.has(p.id) or houses.head(p.house)==p or d.get("careers",{}).has(p.id) or d.get("gentry",{}).values().has(p.id) or roots.station(p)!=""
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
	if dual.divided() and p==dual.rival():
		return "行朝天皇"
	if insei.prior(p):
		return "上皇"
	if p.id==s.bakufu.get("who",""):
		return "征夷大将军"
	if p==board.chief():
		return "幕府执权"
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
	var former:bool=d.get("retired",{}).has(dead.id)
	insei.death(dead,ev)
	dual.succession(dead,ev)
	if s.is_empty() or throne()==null:
		return
	if dead.id==s.civil:
		s.civil = ""
		note(dead.name+"去世，朝廷重新议定由谁辅政",ev)
	if s.court!=throne().house:
		s.court = throne().house
	tenure.lost(dead,ev)
	fiefs.lost(dead,ev)
	kin.succession(dead,ev)
	s.office.erase(dead.id)
	var fam: Dictionary = s.houses.get(dead.house,{})
	if not former and not fam.is_empty() and fam.head==dead.id:
		var successor := houses.next(dead,heir)
		fam.head = successor.id if successor!=null else ""
		fam.preferred = ""
		kin.inherit(dead,successor,ev)
		if dead.id==w.player and heir==null and dead.realm=="" and not ev.any(func(e):return e.type in ["escheat","camp_heir","office_heir","succession"] and e.get("dead","")==dead.id):
			if successor!=null:
				successor.gold += maxf(0.0,dead.gold)
				ev.append({"type":"office_heir","dead":dead.id,"person":successor.id,"icon":"book","title":"接过家业","text":successor.name+"接手家中庄园。朝职和兵权另议。"})
			else:
				ev.append({"type":"jp_end","dead":dead.id})
	defiance.succession(dead,ev)
	if dead.id==s.bakufu.get("who",""):
		rule.vacancy(dead,ev)
	elif dead.id==board.book().get("chief",""):
		board.disband(dead.name+"去世，执权出缺",ev)
	if dead.id==s.get("emperor",""):
		s.emperor = throne().id
		change(-8,5)


# 月初先结算政务，再走年表。当天已有史事时，只让对应的日常提议等到年表处理。
func history_today(uid:String) -> bool:
	if w.rules.timeline!="historical":
		return false
	var item:Dictionary=World.Chronicle.by_id[uid]
	return w.today==int(item.at) and province(item.places[0]) and item.places.all(func(at):return w.by_id.has(at))


func monthly(ev: Array) -> void:
	if s.is_empty():
		return
	var month := w._month_index(w.today)
	if s.last==month:
		return
	s.last = month
	tenure.monthly(ev)
	fiefs.monthly(ev)
	defiance.monthly(ev)
	insei.monthly(ev)
	dual.monthly(ev)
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
		kin.year(ev)
		houses.year(ev)
		rule.year(ev)
		if not history_today("rh_1086_heian"):
			insei.year(ev)
		if not history_today("jp_yoshino"):
			dual.year(ev)
