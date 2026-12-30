extends RefCounted
## 封地由当地领主授予。商号和议会都不能把别人的封地转给申请人。
const WAIT := 30
const GIFT := 8
var w: World


func _init(world: World) -> void:
	w = world


func branch(f: Dictionary, c: Dictionary) -> String:
	for at in f.posts:
		var town: Dictionary = w.by_id[at]
		if town.duchy==c.duchy and town.holder==c.holder and town.occupier=="" and not w.warfare.sieges.has(at):
			return at
	return ""


func holdings(p: Person) -> Array:
	var f := w.merchants.shop(p)
	var result := []
	for at in f.get("posts",{}):
		var c: Dictionary = w.by_id[at]
		if not w.realms.has(c.holder):
			continue
		var lord := w.ruler(c.holder)
		for land in w.lands_of(lord):
			if land.duchy==c.duchy and land.holder==c.holder and land.id!=w.realms[c.holder].capital and not land.id in result:
				result.append(land.id)
	return result


func _status(p: Person, f: Dictionary) -> String:
	if f.is_empty() or f.robot or not p.alive or not p.adult(w.today) or p.hostage_of!="" or p.prisoner_of!="" or p.clergy:
		return "须由自由的成年东家出面"
	if w.is_landed(p):
		return "已有领地"
	if not w.service.camp(p).is_empty() or w.synod.seat(p)!="":
		return "先卸下现职"
	return ""


func offer(p: Person, at: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	if not w.by_id.has(at) or f.is_empty():
		return {}
	var c: Dictionary = w.by_id[at]
	if not w.realms.has(c.holder):
		return {}
	var lord := w.ruler(c.holder)
	var post := branch(f,c)
	var visits := g.pacts.contacts(f,at)
	var gift: bool = f.get("service",{}).get(c.duchy,"")==c.holder
	var merit := 3*mini(10,visits)+int(f.standing)+12*int(gift)
	var regard := clampi(int(lord.opinion_of(p).total/3.0),-15,15)
	var why := _status(p,f)
	if why=="":
		if c.lord!=lord.id or c.id==w.realms[c.holder].capital or w.lands_of(lord).size()<2:
			why = "须为领主直辖的非都城领地"
		elif not lord.alive or not lord.adult(w.today) or lord.prisoner_of!="" or lord.id==w.player:
			why = "领主无法授封"
		elif c.occupier!="" or w.warfare.sieges.has(at):
			why = "领地被占或受围"
		elif post=="":
			why = "须有当地分号"
		elif visits<3:
			why = "至少在本地交割三笔"
		elif not gift and visits<6:
			why = "须赈济当地或交割六笔"
		elif merit+regard<30:
			why = "功绩与领主支持不足"
		else:
			why = w.grant_problem(lord,p,w.today)
	return {"why":why,"lord":lord.id,"realm":c.holder,"post":post,"visits":visits,"gift":gift,"merit":merit,"regard":regard,"score":merit+regard}


func serve(p: Person, at: String, expected: String) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var x := offer(p,at)
	if x.is_empty() or x.lord!=expected or x.post=="" or x.gift or x.visits==0 or p.gold<GIFT or _status(p,f)!="" or not at in holdings(p):
		return Regencies.result(false,"须在当地有生意，且尚未赈济")
	var c: Dictionary = w.by_id[at]
	if c.occupier!="" or w.warfare.sieges.has(at):
		return Regencies.result(false,"无法向当地运粮")
	p.gold -= GIFT
	if not f.has("service"):
		f.service = {}
	f.service[c.duchy] = c.holder
	c.mood = minf(100,c.mood+8)
	c.control = minf(100,c.control+5)
	w.land.refresh(c)
	g.record(f,"自付 8 金币赈济"+c.name+"，当地功绩加 12",[])
	return Regencies.result(true,"赈济完成，民心和掌控上升")


func request(p: Person, at: String, expected: String) -> Dictionary:
	var f := w.merchants.shop(p)
	var x := offer(p,at)
	if x.is_empty() or x.lord!=expected:
		return Regencies.result(false,"领主已换人，须重新请封")
	if x.why!="":
		return Regencies.result(false,x.why)
	if not f.get("petition",{}).is_empty() or w.today<f.get("next_request",0):
		return Regencies.result(false,"已有请封或尚未到期")
	f.petition = {"at":at,"who":p.id,"lord":expected,"realm":x.realm,"due":w.today+WAIT}
	return Regencies.result(true,"已呈上请封书，"+GameDate.text(f.petition.due)+"答复")


func resolve(f: Dictionary, events: Array) -> void:
	var x: Dictionary = f.get("petition",{})
	if x.is_empty() or w.today<x.due:
		return
	f.petition = {}
	var g := w.merchants
	var p: Person = w.living.get(x.who)
	if p==null or p.id!=f.master:
		g.record(f,"申请人已变，请封作罢",events)
		return
	var check := offer(p,x.at)
	var c: Dictionary = w.by_id[x.at]
	var why := "领主已变"
	if not check.is_empty() and check.lord==x.lord and check.realm==x.realm:
		why = check.why
		if why=="":
			var result := w.grant_county(w.living[x.lord],c,p,w.today,events)
			if result.ok:
				f.next_request = w.today+2*GameDate.YEAR_DAYS
				f.patent = {"at":c.id,"day":w.today,"liege":x.lord,"who":p.id}
				g.record(f,"受封"+c.name+"，依当地制度纳税出兵",events)
				events.append({"type":"merchant_grant","person":p.id,"at":c.id,"lord":x.lord})
				return
			why = result.text
	g.record(f,c.name+"未授封，"+why,events)
