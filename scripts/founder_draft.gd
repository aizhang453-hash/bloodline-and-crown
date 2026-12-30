extends RefCounted
## 开局草稿。只有确认时才登记家谱，重掷外貌也不消耗本局随机数。
const YEAR:=GameDate.YEAR_DAYS
const COLORS:=["713f36","37505a","48523a","72543c","514354","2d5753","494760","635a38","35383a","764940"]
const MARKS:=["十字","斜十字","山形","横带","竖带","斜带","四分","对分","镶边"]
const GIFTS:=["","intellect_good_1","intellect_good_2","intellect_good_3","physique_good_1","physique_good_2","physique_good_3","beauty_good_1","beauty_good_2","beauty_good_3","giant","dwarf","stuttering"]
const GIFT_COST:=[0,35,70,120,30,60,100,25,45,70,30,-10,-10]
const STUDIES:=["diplomacy","martial","stewardship","intrigue","learning"]
const PRICES:=[0,10,25,45,75]
var w:World
var at:String
var owner:String
var king:String
var random:=RandomNumberGenerator.new()
var cultures:=[]
var rites:=[]
var p:=Person.new()
var family:=""
var age:=26
var field:=0
var design:=2
var silver:=false
var gift:=0
var married:=false
var sons:=0
var daughters:=0
var traits:=["diligent","calm","just"]
var used:=false
var role:="camp"


func _init(world:World,place:String) -> void:
	w=world
	at=place
	var c:Dictionary=w.by_id[place]
	owner=c.lord
	king=w.ruler(c.holder).id
	random.seed=int(w.name_seed)*79+at.hash()
	for land in w.counties:
		if land.folk not in cultures:
			cultures.append(land.folk)
		if land.rite not in rites and Rites.has(land.rite):
			rites.append(land.rite)
	for id in Rites.BASE:
		if id not in rites:
			rites.append(id)
	p.id=World.PREVIEW_PREFIX+"founder"
	p.culture=c.folk
	p.rite=c.rite
	p.rank="noble"
	p.education={"skill":"stewardship","level":2}
	for key in Traits.SKILLS:
		p.base_skills[key]=6
	field=random.randi_range(0,COLORS.size()-1)
	design=random.randi_range(0,Icons.DESIGNS-1)
	new_face()
	new_name()
	refresh()


func new_name() -> void:
	p.name=w.random_name(random,p.culture,p.female).left(16)
	family=(p.name.left(1)+"氏") if p.culture=="han" else (p.name.left(12)+"家族")


func new_face() -> void:
	p.dna=Portrait.random_dna(random,p.culture)


func refresh() -> void:
	p.birth_day=w.today-age*YEAR
	p.rank="king" if role!="camp" and previous()==w.people[king] else "noble"
	p.traits=traits.duplicate()
	if gift>0:
		p.traits.append(GIFTS[gift])


func mark() -> int:
	return design+(Icons.DESIGNS if silver else 0)


func price() -> int:
	var total:int=maxi(0,60-2*absi(26-age))+PRICES[p.education.level]+GIFT_COST[gift]+(sons+daughters)*10
	for value in p.base_skills.values():
		var v:=int(value)
		total+=mini(v,5)*2+clampi(v-5,0,5)*4+clampi(v-10,0,5)*8+maxi(0,v-15)*12
	for id in traits:
		var t:=Traits.get_trait(id)
		var bonus:=0
		for v in t.get("skills",{}).values():
			bonus+=int(v)
		total+=clampi(12+3*bonus,2,35)
	return total


func allowed_trait(id:String) -> String:
	if id in traits:
		return ""
	if not Traits.data().personality.any(func(t):return t.id==id):
		return "没有这种性格"
	for other in traits:
		if Traits.opposite(id,other) or Traits.opposite(other,id):
			return "与"+Traits.get_trait(other).name+"相反"
	if traits.size()>=3:
		return "先取消一项性格"
	return ""


func toggle(id:String) -> String:
	var why:=allowed_trait(id)
	if why!="":
		return why
	if id in traits:
		traits.erase(id)
	else:
		traits.append(id)
	refresh()
	return ""


func limit() -> int:
	return mini(6,age-18) if married else 0


func check() -> String:
	if used or w.player!="" or w.today!=w.start_day or not w.by_id.has(at) or w.by_id[at].lord!=owner:
		return "开局已变，请重新选地"
	if role not in ["camp","lord","king"] or w.ruler(w.by_id[at].holder).id!=king:
		return "领主已经更换，请重新选地"
	if role!="camp":
		var prior:=previous()
		if prior==null or not prior.alive or not w.is_landed(prior) or w.realm_of_person(prior)!=w.by_id[at].holder:
			return "原领主的地位已经改变"
	for value in [p.name,family]:
		if value.strip_edges()=="" or value.length()>16 or value.contains("\n") or value.contains("\t"):
			return "请填写姓名和家名，各限十六字"
	if age<18 or age>80 or sons<0 or daughters<0 or sons+daughters>limit():
		return "请核对年龄和子女人数"
	if p.culture not in cultures or p.rite not in rites or gift<0 or gift>=GIFTS.size():
		return "请重新选择出身"
	if p.education.skill not in STUDIES or p.education.level<1 or p.education.level>4:
		return "请核对教育"
	for id in Traits.SKILLS:
		if p.base_skills.get(id,-1)<0 or p.base_skills[id]>25:
			return "基础本领须在零到二十五之间"
	if traits.size()>3:
		return "至多选择三项性格"
	for i in traits.size():
		var id:String=traits[i]
		if not Traits.data().personality.any(func(t):return t.id==id):
			return "请重新选择性格"
		for j in i:
			if traits[j]==id or Traits.opposite(traits[j],id) or Traits.opposite(id,traits[j]):
				return "性格不可重复或相反"
	return ""


func register_family() -> Person:
	refresh()
	var founder:=p
	founder.name=founder.name.strip_edges()
	founder.id=w._new_person_id()
	founder.homeland=w.kingdom_of(w.by_id[at]).id
	founder.house=w._new_house(founder,"始于"+w.by_id[at].name+"的家族")
	var house:Dictionary=w.houses[founder.house]
	house.name=family.strip_edges()
	house.color=Color(COLORS[field])
	house.design=mark()
	house.head=founder.id
	w._register(founder)
	w.dynasties._entry(founder.house).head=founder.id
	if married:
		var partner:=w.make_noble(founder.culture,not founder.female,clampi(age,18,48),w.today,founder.rite)
		partner.homeland=founder.homeland
		w._register(partner)
		w.marry(founder,partner,w.today,[],"",founder.female)
		var dad:=partner if founder.female else founder
		var mum:=founder if founder.female else partner
		var left:=sons
		var n:=sons+daughters
		for i in n:
			var girl:=random.randi_range(1,n-i)>left
			if not girl:
				left-=1
			var years:=mini(15,mini(age-19,partner.age(w.today)-19))
			var birth:=w.today-(years*(n-i)/n)*YEAR-1
			var kid:=w._new_child(dad,mum,birth,int(girl))
			w._setup_child(w.rng,kid)
	return founder


func begin() -> Dictionary:
	var why:=check()
	if why!="":
		return Regencies.result(false,why)
	used=true
	var founder:=register_family()
	if role=="camp":
		founder.gold=12
		founder.prestige=30
		w.service.begin(founder,at)
	else:
		replace(previous(),founder)
	w.dynasties._count()
	return Regencies.result(true,"家谱已登记")


func previous() -> Person:
	if role=="camp":
		return null
	return w.people.get(king if role=="king" else owner)


func role_title() -> String:
	var prior:=previous()
	if prior==null:
		return "在"+w.by_id[at].name+"扎营"
	return "接任"+w.title_of(prior)


func replace(prior:Person,founder:Person) -> void:
	# 只交接头衔带来的权力和军队。婚姻、血亲、宣称、私交均留给原主。
	var rid:=w.realm_of_person(prior)
	var sovereign:=prior.realm!=""
	var realm:Dictionary=w.realms[rid]
	w._move_domain(prior,founder)
	w._move_prisoners(prior,founder)
	if sovereign:
		w._set_ruler(rid,founder)
		realm.house=founder.house
		realm.culture=founder.culture
		founder.fresh=0
	else:
		founder.liege_realm=rid
		founder.contract=prior.contract
		for duchy in realm.viceroys:
			if realm.viceroys[duchy]==prior.id:
				realm.viceroys[duchy]=founder.id
	prior.realm=""
	prior.liege_realm=""
	prior.rank="noble"
	prior.court="r:"+rid
	prior.contract=1
	founder.piety=Faith.START_KING if sovereign else Faith.START_VASSAL
	founder.prestige=War.START_PRESTIGE_KING if sovereign else War.START_PRESTIGE_VASSAL
	w._feudal_dirty=true
	w._kin_dirty=true
	w.regency.check(prior,[])
	# 867 年已在进行的战争由同一方继续，不能让新人物凭空获得个人宣称。
	if w.troops.regs.has(prior.id):
		w.troops.regs[founder.id]=w.troops.regs[prior.id]
		w.troops.regs.erase(prior.id)
	for war in w.warfare.wars:
		for side in ["attacker","defender"]:
			var ids:Array=war[side+"s"]
			var index:=ids.find(prior.id)
			if index>=0:
				ids[index]=founder.id
			if war[side]==prior.id:
				war[side]=founder.id
	for army in w.warfare.armies.values():
		if army.owner==prior.id:
			army.owner=founder.id
		if army.commander==prior.id:
			army.commander=founder.id
		var payers:Array=army.get("pool",[])
		var idx:=payers.find(prior.id)
		if idx>=0:
			payers[idx]=founder.id
	for county in w.counties:
		if county.occupier==prior.id:
			county.occupier=founder.id
	w.warfare._rebuild_rebels()
	w.troops.dirty()
	w.council.refresh_opinions()
