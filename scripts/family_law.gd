extends RefCounted
## 养亲关系留在世界的 lineage 里，生父母、血缘、基因和血亲禁婚都不改。
const FEE := 15
const TRANSFER := 35
const MAX_FOSTERS := 3
const LOCAL := {
	"han":["同宗立嗣","本家无合资格子女时，可从同宗里过继下一辈。官职须另选。"],
	"yamato":["亲族收养","亲属可入家。后期还可接纳已成婚的女婿。官位不随家业交接。"],
	"ward":["抚养与赠与","可抚养和赠与财物，保留生家与原有继承资格。"],
	"steppe":["部众见证","只许同宗下一辈入家。推举和分领仍照当地制度。"],
	"khmer":["王族见证","同宗下一辈入家须有宗亲支持。王位仍按本局继承法选定。"],
	"church":["教会见证","须有同宗关系和足够虔诚。照料外姓孩子不赋予王位继承权。"],
	"kin":["宗亲见证","同宗下一辈可过继。抚养外姓孩子保留其生家。"]
}


static func tradition(w: World,p: Person) -> String:
	var line: String=w.cultures.all.get(p.culture,{}).get("line",p.culture)
	if Rites.faith_of(p.own_rite())=="islam":
		return "ward"
	if line in ["han","yamato","khmer"]:
		return line
	if line in ["oghuz","qarluq","yenisei","kimek_folk","shiwei_folk"]:
		return "steppe"
	return "church" if Rites.faith_of(p.own_rite())=="christian" else "kin"


static func relation(w: World, p: Person, q: Person) -> String:
	var record: Dictionary=w.lineage.get("adoptions",{}).get(q.id,{})
	if record.get("parent","")==p.id:
		if record.formal:
			return "嗣女" if q.female else ("婿养子" if record.get("groom",false) else "嗣子")
		return "抚养的女孩" if q.female else "抚养的男孩"
	record=w.lineage.get("adoptions",{}).get(p.id,{})
	if record.get("parent","")==q.id:
		return ("养母" if q.female else "养父") if record.formal else "抚养人"
	return ""


static func close_family(w: World,p: Person,q: Person) -> bool:
	# 养亲和亲生谱系并存。这里查直系与手足，血缘亲疏仍由 Marriage 另算。
	var ties: Dictionary=w.lineage.get("adoptions",{})
	if not ties.has(p.id) and not ties.has(q.id) and not w.lineage.get("families",{}).has(p.id) and not w.lineage.get("families",{}).has(q.id):
		return false
	for pair in [[p,q],[q,p]]:
		var a: Person=pair[0]
		var b: Person=pair[1]
		var foster: String=ties.get(a.id,{}).get("parent","")
		if foster!="" and (foster in [b.id,b.father,b.mother,b.spouse,ties.get(b.id,{}).get("parent","")] or Marriage.ancestors(w,b).has(foster) or (w.people.has(foster) and Marriage.ancestors(w,w.people[foster]).has(b.id))):
			return true
		if w.lineage.get("families",{}).has(a.id):
			for anc in Marriage.ancestors(w,b):
				if ties.get(anc,{}).get("parent","")==a.id:
					return true
	return false


static func direct(w: World,p: Person) -> bool:
	var law:=w.gender_law(w.realm_of_person(p))
	for q: Person in w.legal_children(p):
		if q.alive and q.can_inherit() and (not q.female or law!="male_only") and q.house==p.house:
			return true
	return false


static func groom(w: World,p: Person,q: Person) -> bool:
	if q.female or not q.adult(w.today) or not q.married() or not w.living.has(q.spouse):
		return false
	var girl: Person=w.living[q.spouse]
	return girl.adult(w.today) and girl.house==p.house and p.id in [girl.father,girl.mother] and girl.spouse==q.id


static func kin(w: World,p: Person,q: Person) -> bool:
	if not w.dynasties.same(p.house,q.house):
		return false
	for id in [q.father,q.mother]:
		if id=="" or not w.people.has(id):
			continue
		var other: Person=w.people[id]
		if other in w.siblings_of(p):
			return true
		# 堂表亲下一辈，只认能在谱中实际查到的同代关系。
		for grand in [other.father,other.mother]:
			if w.people.has(grand):
				for own in [p.father,p.mother]:
					if w.people.has(own) and w.people[grand] in w.siblings_of(w.people[own]):
						return true
	return false


static func sponsor_problem(w: World,p: Person) -> String:
	if p==null or not p.alive or p.house=="" or not w.houses.has(p.house):
		return "需要在世的家族成员"
	if not p.adult(w.today) or p.prisoner_of!="" or p.clergy:
		return "成年且自由的世俗家主才能作主"
	if not w.is_landed(p) and w.dynasties.house_head(p.house)!=p and w.service.camp(p).is_empty() and w.service.post(p)=="":
		return "由家主或有领地的族人作主"
	return ""


static func problem(w: World,p: Person,q: Person,formal: bool) -> String:
	var why:=sponsor_problem(w,p)
	if why!="":
		return why
	if q==null or not q.alive or q==p or q.id==w.player or w.is_landed(q) or q.clergy or q.prisoner_of!="" or q.hostage_of!="":
		return "当事人已不符合条件"
	if p.age(w.today)-q.age(w.today)<16:
		return "两人须相差至少十六岁"
	if p.id in [q.father,q.mother,q.real_father,q.spouse] or q.id in [p.father,p.mother,p.spouse] or q in w.siblings_of(p) or Marriage.ancestors(w,p).has(q.id) or Marriage.ancestors(w,q).has(p.id):
		return "不能在直系、配偶或手足之间改立亲属关系"
	var record: Dictionary=w.lineage.get("adoptions",{}).get(q.id,{})
	if not record.is_empty() and (record.parent!=p.id or record.formal or not formal):
		return "已有抚养人或已办过过继"
	if q.betrothed!="" or q.concubine_of!="" or not q.secondary.is_empty() or not q.concubines.is_empty():
		return "已有婚约或另有家室"
	var son_in_law:=groom(w,p,q)
	if q.married() and not son_in_law:
		return "已成家，不能转入"
	if not w.children_of(q).is_empty() or not w.lineage.get("families",{}).get(q.id,[]).is_empty():
		return "本人已有子女"
	var relative:=kin(w,p,q)
	if not relative and not son_in_law:
		if q.guardian!=p.id and record.is_empty():
			return "请先建立师生关系"
		if w.living.has(q.father) or w.living.has(q.mother):
			return "只接纳没有在世生亲照管的门生"
	for id in [q.father,q.mother]:
		var elder: Person=w.living.get(id)
		if elder==null:
			continue
		if elder.id==w.player or elder.opinion_of(p).total < -15:
			return elder.name+"不同意"
		if formal and w.is_landed(elder) and not w.legal_children(elder).any(func(c: Person)->bool:
				return c!=q and c.alive and c.house==elder.house and c.can_inherit() and (not c.female or w.gender_law(w.realm_of_person(elder))!="male_only")):
			return elder.name+"需留人承家"
	if not formal:
		if q.adult(w.today):
			return "只接纳未成年的孩子"
		if living_count(w,p)>=MAX_FOSTERS:
			return "家中已有三名需要照看的孩子"
		return "" if p.gold>=FEE else "需 %d 金币安置" % FEE
	var style:=tradition(w,p)
	if style=="ward":
		return "抚养关系不改变谱系和继承权"
	if not relative and not (style=="yamato" and son_in_law and w.today>=1200*365):
		return "须是本家同宗的下一辈"
	if style=="han" and direct(w,p):
		return "已有可承家的直系子女"
	if not q.can_inherit():
		return "过继不能解除原有的继承限制"
	if q.adult(w.today) and q.opinion_of(p).total<0:
		return q.name+"不愿过继"
	for sibling in w.lineage.get("families",{}).get(p.id,[]):
		if w.living.has(sibling) and w.lineage.adoptions[sibling].formal:
			return "家中已有在世的嗣子女"
	if style=="church" and p.piety<25:
		return "请教会见证需 25 虔诚"
	if style in ["khmer","steppe"]:
		var head:=w.dynasties.house_head(p.house)
		if head!=null and head!=p and head.opinion_of(p).total<0:
			return head.name+"不愿见证"
	if p.prestige<TRANSFER:
		return "需 %d 威望" % TRANSFER
	return ""


static func living_count(w: World,p: Person) -> int:
	var count:=0
	for id in w.lineage.get("families",{}).get(p.id,[]):
		if w.living.has(id) and not w.people[id].adult(w.today):
			count+=1
	return count


static func candidates(w: World,p: Person,with_pupils:=true) -> Array:
	var list:=[]
	var pool:=w.dynasties.members(w.dynasties.dyn_of(p.house)).duplicate()
	for child: Person in w.children_of(p):
		if child.female and w.living.has(child.spouse):
			pool.append(w.living[child.spouse])
	if with_pupils:
		for child: Person in w.living.values():
			if child.guardian==p.id and not child.adult(w.today):
				pool.append(child)
		for id in w.lineage.get("families",{}).get(p.id,[]):
			if w.living.has(id):
				pool.append(w.living[id])
	for q: Person in pool:
		if q==p or q in list or not q.alive or w.is_landed(q) or p.age(w.today)-q.age(w.today)<16:
			continue
		if w.lineage.get("adoptions",{}).get(q.id,{}).get("formal",false):
			continue
		if kin(w,p,q) or groom(w,p,q) or (q.guardian==p.id and p.id not in [q.father,q.mother] and not w.living.has(q.father) and not w.living.has(q.mother)):
			list.append(q)
	list.sort_custom(func(a: Person,b: Person)->bool:return a.id<b.id if a.birth_day==b.birth_day else a.birth_day<b.birth_day)
	return list


static func receive(w: World,p: Person,q: Person,formal: bool) -> Dictionary:
	var why:=problem(w,p,q,formal)
	if why!="":
		return {"ok":false,"text":why}
	return _welcome(w,p,q,formal)


static func _welcome(w: World,p: Person,q: Person,formal:=false) -> Dictionary:
	var style:=tradition(w,p)
	var records: Dictionary=w.lineage.get_or_add("adoptions",{})
	var old: String=records.get(q.id,{}).get("birth_house",q.house)
	var son_in_law:=groom(w,p,q)
	var family: Array=w.lineage.get_or_add("families",{}).get_or_add(p.id,[])
	if q.id not in family:
		family.append(q.id)
	records[q.id]={"parent":p.id,"birth_house":old,"formal":formal,"groom":son_in_law,"day":w.today,"custom":style}
	if formal:
		p.prestige-=TRANSFER
		if style=="church":
			p.piety-=25
		if q.house!=p.house:
			if not w._school_roll.is_empty():
				w._school_houses.get(q.house,[]).erase(q)
				w._school_houses.get_or_add(p.house,[]).append(q)
			q.house=p.house
			w._house_dirty=true
			w._kin_dirty=true
			w.lifestyle.refresh(q)
		w._kin_dirty=true
	else:
		p.gold-=FEE
		q.gold+=FEE
		if q.guardian=="" and w.wards_of(p)<World.MAX_WARDS:
			q.guardian=p.id
			if not w._school_roll.is_empty():
				w._school_load[p.id]=int(w._school_load.get(p.id,0))+1
		if style=="yamato":
			q.prestige+=10.0
	q.remember(p.id,"立为继嗣" if formal else "接入家中抚养",30,w.today+20*365,true)
	return {"ok":true,"child":q.id,"text":q.name+("已正式入家，分家页可看顺序" if formal else "已受抚养，生家和继承顺序不变")}


static func shelter_problem(w: World,p: Person) -> String:
	var why:=sponsor_problem(w,p)
	if why!="":
		return why
	if p.age(w.today)<22:
		return "须比六岁的孩子年长十六岁"
	if p.gold<FEE:
		return "需 %d 金币" % FEE
	if living_count(w,p)>=MAX_FOSTERS:
		return "家中已有三名需要照看的孩子"
	if int(w.lineage.get("shelter",{}).get(p.id,0))>w.today:
		return "三年内只能新接纳一名当地孤儿"
	return ""


static func shelter(w: World,p: Person) -> Dictionary:
	var why:=shelter_problem(w,p)
	if why!="":
		return {"ok":false,"text":why}
	# 只有作出选择时才创建本地来投的无亲孩子，不占史实人物，不借用无关人物的谱系。
	var girl:=w.rng.randi_range(0,1)==1
	var q:=w.make_noble(p.culture,girl,6,w.today,p.own_rite())
	q.homeland=p.homeland
	q.note="幼时失去亲人，由"+p.name+"收留"
	q.focus=Traits.pick_focus(w.rng,q.childhood())
	w.houses[q.house].desc="来自当地的孩子，生亲失考"
	w._register(q)
	w.lineage.get_or_add("shelter",{})[p.id]=w.today+3*365
	# 无人照看的新孩子可入家受养，但老师人数仍受上限约束。
	return _welcome(w,p,q)


static func monthly(w: World,day: int,month: int,events: Array) -> void:
	# 各家轮流商议，每年一次。只考虑有可查谱系的亲属，不为电脑生成孩子。
	if not Succession.local_laws(w) or w.dynasties==null:
		return
	for rid in w.realm_order:
		if not w.realms.has(rid) or posmod(hash(rid),12)!=month%12:
			continue
		var p:=w.ruler(rid)
		if p==null or w.is_player_family(p) or p.id==w.player or p.age(day)<45 or p.prestige<TRANSFER or p.has_trait("arbitrary") or direct(w,p) or sponsor_problem(w,p)!="":
			continue
		var heir:=w.heir(rid,day)
		if heir!=null and (w.is_player_family(heir) or heir.id==w.player):
			continue
		if heir!=null and heir.adult(day) and heir.opinion_of(p).total>=10 and not p.has_trait("ambitious"):
			continue
		var choice: Person=null
		var best:=-10000
		for q: Person in candidates(w,p,false):
			if w.is_player_family(q) or q.id==w.player or (w.player!="" and w.player in [q.father,q.mother,q.spouse]) or (q.female and w.gender_law(rid)=="male_only"):
				continue
			if problem(w,p,q,true)!="":
				continue
			var score:=q.skill("stewardship",day)+q.skill("diplomacy",day)+int(q.opinion_of(p).total)/5
			if score>best:
				best=score
				choice=q
		if choice!=null and receive(w,p,choice,true).ok:
			events.append({"type":"line_notice","viewer":p.id,"text":p.name+"选择了"+choice.name+"入家承嗣"})


## 族谱不全时可另找同宗晚辈。候选只存在于预览，确认入家才注册角色。
static func search_problem(w: World,p: Person) -> String:
	var why:=sponsor_problem(w,p)
	if why!="":
		return why
	if tradition(w,p)=="ward":
		return "当地抚养不改变继承权"
	if direct(w,p):
		return "已有合资格的直系子女"
	if p.age(w.today)<22:
		return "年满二十二岁后可接纳六岁以上的晚辈"
	if w.lineage.get("sought",{}).has(p.id):
		return "已经为本家寻访过一人"
	for id in w.lineage.get("families",{}).get(p.id,[]):
		if w.living.has(id) and w.lineage.adoptions[id].formal:
			return "已有在世嗣子女"
	return ""


static func prospect(w: World,p: Person,female:=false) -> Person:
	var draft:=w.noble_preview()
	draft.rng.seed=hash("%s/%s/%s" % [w.name_seed,p.id,female])
	var age:=mini(6+posmod(hash(p.id),7),p.age(w.today)-16)
	var q:=draft.make_noble(p.culture,female,age,w.today,p.own_rite())
	q.house=p.house
	q.homeland=p.homeland
	q.focus=Traits.pick_focus(draft.rng,q.childhood())
	q.edu_years=age-6
	q.edu_points=float(q.edu_years)*World.SELF_STUDY/10.0
	q.note="同宗远房晚辈，父母失考。寻访时加入本局的推演人物。"
	return q


static func petition(w: World,p: Person,female: bool,commit:=false) -> Dictionary:
	var why:=search_problem(w,p)
	if why=="" and p.id!=w.player:
		why="只能由家主本人寻访"
	if why=="" and female and w.gender_law(w.realm_of_person(p))=="male_only":
		why="当地只许男性承家"
	if why!="":
		return {"ok":false,"text":why}
	var q:=prospect(w,p,female)
	var style:=tradition(w,p)
	if p.prestige<TRANSFER:
		why="需 %d 威望" % TRANSFER
	elif style=="church" and p.piety<25:
		why="请教会见证需 25 虔诚"
	elif style in ["khmer","steppe"]:
		var head:=w.dynasties.house_head(p.house)
		if head!=null and head!=p and head.opinion_of(p).total<0:
			why=head.name+"不愿见证"
	if not commit or why!="":
		return {"ok":why=="","text":why,"candidate":q}
	w._register(q)
	w.lineage.get_or_add("sought",{})[p.id]=q.id
	var result:=_welcome(w,p,q,true)
	w.lineage.adoptions[q.id].remote=true
	return result
