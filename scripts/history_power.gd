extends RefCounted
const O := preload("res://scripts/history_options.gd")
const KINDS := ["mutiny","challenger","liberty","oath","heir","assembly","defend","garrison","levy","refuge","petition"]


static func eligible(w: World, v: Person, k: Person, route: String) -> bool:
	if v==null or not w.is_landed(v) or w.factions.problem(v,k)!="" or not w.factions.faction_of(v.id).is_empty():
		return false
	if route=="mutiny" and not w.factions._eligible(v,k):
		return false
	return w.factions.troops(v)>0 and (v.id==w.player or v.opinion_of(k).total<20)


static func leader(w: World, c: Dictionary, k: Person, route: String) -> Person:
	var v: Person=w.living.get(c.lord)
	if v!=k and eligible(w,v,k,route):
		return v
	var best: Person
	var score:=0.0
	for q: Person in w.vassals_of(k):
		if not eligible(w,q,k,route):
			continue
		var near:=false
		for land in w.lands_of(q):
			if land.occupier=="" and (land.duchy==c.duchy or w.warfare.days_between(c.id,land.id,18.0)<=18.0):
				near=true
				break
		if not near:
			continue
		var value:=w.factions.troops(q)
		if value>score:
			best=q
			score=value
	return best


static func prepare(w: World, item: Dictionary, e: Dictionary, k: Person) -> Person:
	var c: Dictionary=w.by_id[e.county]
	match e.route:
		"mutiny","liberty","challenger":
			if c.occupier!="":
				e.result="城中仍驻有敌军，各家无法在此集结"
				return null
			var v:=leader(w,c,k,e.route)
			if v==null:
				e.result="当地没有能聚兵且愿与"+k.name+"对抗的封臣"
				return null
			var claimant: Person
			e.kind="claimant"
			if e.route=="liberty":
				e.kind="liberty" if w.government(v)=="feudal" and v.contract>0 and item.id in ["galloway","madog","gower"] else "independence"
			elif e.route=="mutiny":
				claimant=v
			else:
				var candidates:=w.factions.claimants(k.realm)
				if candidates.is_empty():
					e.result="没有合资格的王位宣称者，朝臣转而议论继承人的职掌"
					heir(w,e,k)
					return k
				claimant=v if v in candidates else candidates[0]
			e.claimant=claimant.id if claimant!=null else ""
			var demand: String={"independence":"争取独立","liberty":"要求减免赋役","claimant":"拥立"+(claimant.name if claimant!=null else "")}[e.kind]
			e.result="%s掌兵约 %d 人，部众希望%s" % [v.name,int(w.factions.troops(v)),demand]
			var tip:="邀请其他不满的封臣。能否迫使主君让步，取决于派系的兵力与不满。"
			if e.route=="mutiny":
				tip="接受军士拥戴，取得本国王位的弱宣称。"+tip
			O.add(e,"organize",demand,tip)
			return v
		"assembly":
			assembly(w,e,k)
		"heir":
			e.result="朝中请议下一代如何参与政务"
			heir(w,e,k)
		"oath":
			e.result="各家等候"+k.name+"决定是否召集见证人"
			ceremony(w,e,k)
		"petition":
			e.result=c.name+"的乡民请领主减免赋役"
			if item.id=="hunger":
				e.result="连年歉收，受灾各郡请求救济"
			if c.lord!=k.id:
				k=w.living.get(c.lord)
			if k!=null and c.occupier=="" and int(c.get("relief_until",0))<=w.today:
				O.add(e,"relieve","准许十年减征","当地十年内少交一半税，民心得以恢复。")
			else:
				e.result="本地已有免征安排或在敌军手中"
		_:
			defense(w,e,c,k)
	return k


static func ceremony(w: World, e: Dictionary, k: Person) -> void:
	if not w.crowning.eligible(k):
		if e.options.is_empty():
			e.result="当权者已行过典礼，或因年龄、战乱、出行而无法主持"
		return
	for vow in ["peace","mercy"]:
		O.add(e,vow,"召集见证人，立"+Crowning.OATHS[vow][0]+"之誓","花 12 金币筹备典礼。"+Crowning.OATHS[vow][1],12)


static func heir(w: World, e: Dictionary, k: Person) -> void:
	var h:=w.heir(k.realm,w.today)
	if h!=null:
		e.result+="。依现行家法，首位继承人是"+h.name
		if h.id!=w.player and h!=k:
			for seat in ["steward","chancellor","marshal"]:
				if w.council.problem(k,seat,h)!="" or w.council.member(k,seat)==h:
					continue
				var old:=w.council.member(k,seat)
				if old!=null and old.id==w.player:
					continue
				O.add(e,"heir","让"+h.name+"出任"+w.council.seat_name(k,seat),"按议会任职资格办理，不改变继承顺序。"+("现任"+old.name+"将离职。" if old!=null else ""),0,
					{"child":h.id,"seat":seat,"old":old.id if old!=null else ""})
				break
	if e.options.is_empty():
		ceremony(w,e,k)


static func assembly(w: World, e: Dictionary, k: Person) -> void:
	var lands:=w.steppe.herds()
	var herd:=w.steppe.herd(k.realm,lands)
	if herd.is_empty() or not k.adult(w.today) or w.warfare.is_at_war(k.id) or w.steppe.s.winner!="":
		e.result="现无能以独立部族身份召集大会的当地首领"
		return
	var votes:=w.steppe.votes(k.realm,lands)
	e.result="%s获 %d 处牧地拥护，大会需要 %d 处" % [k.name,votes,w.steppe.majority()]
	if votes>=w.steppe.majority() and k.prestige>=250 and herd.stock>=160:
		O.add(e,"proclaim","请大会推举大汗","按各部盟誓和牧地核定支持，须有 250 威望和 160 头牲畜。")
	for rid in lands:
		if w.steppe.reason(k,rid,lands)=="":
			O.add(e,"pledge","与"+w.ruler(rid).name+"议盟","送出 8 金币，争取六年盟誓。",8,{"target":rid})
			break
	if herd.stock>=30 and herd.fair<=w.today:
		O.add(e,"fair","设会盟宴","用 15 头牲畜接待各部，开启一年的议盟机会。")
	if e.options.is_empty():
		e.result+="。没有能再争取的部族，或牧群不足"


static func defense(w: World, e: Dictionary, c: Dictionary, k: Person) -> void:
	if e.route=="defend" and e.war<0:
		if e.result=="":
			e.result="未见大军来犯，守军照常轮值"
		if c.occupier=="" and w.rules.wars!="on":
			var officer:=w.council.member(k,"marshal")
			if officer!=null:
				var job:="train" if w.council.council_of(k).marshal.task=="organize" else "organize"
				O.add(e,"drill","令"+officer.name+Councils.TASK_INFO[job].name,"只调整守备差事，不开战。原任务进度重置。",0,{"job":job,"officer":officer.id})
			if e.options.is_empty() or c.garrison<w.warfare.max_garrison(c):
				O.add(e,"watch","派人巡守","花 6 金币，安排三个月的巡守，期间城破时先疏散百姓。",6)
		return
	if c.occupier!="":
		e.result="城池已在敌军手中，不能在此征募"
		return
	var war:=w.warfare.war_by_id(e.war)
	if war.is_empty():
		for x in w.warfare.wars_of(k.id):
			if x.target==c.id or c.id in x.targets or w.warfare.sieges.has(c.id):
				war=x
				e.war=x.id
				break
	if e.result=="":
		e.result=c.name+("正受战火威胁" if not war.is_empty() else "传来边报，尚未发生争城之战")
	if not war.is_empty():
		if k.id in war.defenders and w.warfare.can_raise(k)=="":
			O.add(e,"raise","征召守军","按现有军役征兵，在集结地会合，按月支付军费。")
		if k.id in war.defenders:
			O.add(e,"shelter","疏散当地百姓","本次战争中这座城若被攻下，聚落规模损失减半。")
	elif e.route=="levy" and w.warfare.is_at_war(k.id) and w.warfare.can_raise(k)=="":
		O.add(e,"raise","征集本国军队","按实际军役出兵，军队仍须给养。")
	if e.route=="refuge":
		var guest: Person=w.living.get(e.who)
		if guest!=null and guest.id!=w.player and guest.guest_until>w.today and guest.court==w.council.key_of(k):
			O.add(e,"asylum","收留"+guest.name,"支付 5 金币安排住处，让来客留在宫廷。",5)
		if int(c.get("relief_until",0))<=w.today:
			O.add(e,"relieve","减免安置地的赋役","十年内少征一半税，留粮安置流民。")
	if c.garrison<w.warfare.max_garrison(c):
		O.add(e,"repair","补充驻军","花 10 金币，补充至多 120 人，不超过城防容量。",10)
	if e.options.is_empty():
		var seat:=w.council.member(k,"marshal")
		var job: String="train" if e.route=="levy" else "organize"
		if seat!=null and w.council.council_of(k).marshal.task!=job:
			O.add(e,"drill","令"+seat.name+Councils.TASK_INFO[job].name,"改派军事总管，原任务进度重置。",0,{"job":job,"officer":seat.id})
		else:
			if e.route=="garrison":
				O.add(e,"watch","派人沿城巡守","花 6 金币，三个月内城破时先疏散百姓，聚落损失减半。",6)
			else:
				e.result+="。驻军已足，无须另征"


static func organize(w: World, e: Dictionary, v: Person, ev: Array) -> String:
	var k: Person=w.living.get(e.king)
	if k==null or not eligible(w,v,k,e.route) or w.by_id[e.county].occupier!="" or w.by_id[e.county].lord!=e.lord:
		return "领地或军权有变，众人已散"
	if e.route=="challenger" and w.living.get(e.claimant) not in w.factions.claimants(k.realm):
		return "原有人选已失去宣称资格"
	var result:=w.factions.create(v,e.kind,e.claimant,w.today,ev)
	if not result.ok:
		return result.text
	if e.route=="mutiny":
		var claim:="realm:"+k.realm
		if claim not in v.claims and claim not in v.weak_claims:
			v.weak_claims.append(claim)
	var f:=w.factions.faction_of(v.id)
	for q: Person in w.vassals_of(k):
		if q.id==w.player or q==v or q.opinion_of(k).total>=0 or q.opinion_of(v).total<q.opinion_of(k).total:
			continue
		w.factions.join(q,f,ev)
	e.faction=f.id
	e.sponsor=v.id
	e.backers=f.members.size()
	if e.id=="rh_870_samarra" and w.east.struggle.native(k.realm):
		w.east.struggle.shift(-4,"萨迈拉军士拥立新主")
	O.queue(w,e,"audience",14,{})
	var action: String="接受军士拥立" if e.route=="mutiny" else w.factions.label(f)
	return "%s，%d 家参与，兵力比 %d%%" % [action,e.backers,roundi(w.factions.power(f)*100)]


static func audience(w: World, e: Dictionary, _order: Dictionary, ev: Array) -> void:
	var k: Person=w.living.get(e.king)
	var v: Person=w.living.get(e.sponsor)
	var a:=w.factions.accords
	var f:=w.factions.by_id(e.faction)
	if k==null or v==null or w.by_id[e.county].holder!=e.owner or f.is_empty() or a.faction_problem(k,v,e.faction)!="":
		O.news(w,e,ev,"朝中复议时，原议的两方已无法交涉")
		return
	# 玩家领衔的派系只走平常的谈判与答复，主君不能替他接受。
	if v.id==w.player:
		O.news(w,e,ev,"朝廷已得知此事，后续交涉由派系处理")
		return
	var pressure:=roundi(w.factions.power(f)*100)
	var offers: Array=[]
	for kind in ["seat","tax"]:
		for term in a.options(k,v,kind):
			if a.willing(v,k,f,term)!="" or (kind=="seat" and term.old!="" and term.old==w.player):
				continue
			if k.id!=w.player and (pressure<30 or not a.affordable(k,v,term,pressure)):
				continue
			offers.append(term)
			break
	if offers.is_empty():
		O.news(w,e,ev,"朝廷未提出可接受的条件，派系仍在活动")
		return
	e.result=e.choice+"。朝臣建议以让步换取"+v.name+"退出派系"
	e.choice=""
	e.answer=true
	e.options=[]
	e.erase("ai")
	for t in offers:
		O.add(e,"settle_"+t.kind,a.describe(t),"谈成后，"+v.name+"三年内不参与派系。",0,{"term":t})
	O.offer(e,k)
	w.chronicle._dispatch(w,e,w.today,ev)


static func resolve(w: World, e: Dictionary, o: Dictionary, p: Person, ev: Array) -> String:
	var c: Dictionary=w.by_id[e.county]
	match o.key:
		"organize":
			return organize(w,e,p,ev)
		"settle_seat","settle_tax":
			return w.factions.accords.settle(p,w.living.get(e.sponsor),e.faction,o.term,ev).text
		"peace","mercy":
			var r:=w.crowning.start(p,o.key,false)
			return "筹备典礼，立"+Crowning.OATHS[o.key][0]+"之誓" if r.ok else r.text
		"heir":
			var child: Person=w.living.get(o.child)
			var old:=w.council.member(p,o.seat)
			if child==null or child!=w.heir(p.realm,w.today) or child.id==w.player or (old.id if old!=null else "")!=o.old:
				return "继承人或官员已经更换"
			return w.council.appoint(p,o.seat,child,w.today).text
		"fair":
			return w.steppe.manage(p,"fair").text
		"pledge":
			if not w.realms.has(o.target):
				return "对方部族已经迁离"
			return w.steppe.pledge(p,o.target).text
		"proclaim":
			return w.steppe.proclaim(p,ev).text
	if c.occupier!="" or c.lord!=e.lord:
		return "城防已易手"
	var war:=w.warfare.war_by_id(e.war)
	if e.war>=0 and (war.is_empty() or p.id not in war.defenders):
		return "原来的战局已变"
	match o.key:
		"relieve":
			if int(c.get("relief_until",0))>w.today:
				return "已经减征"
			w.factions.relieve(c,Factions.RELIEF_MOOD,true,w.today)
			return c.name+"十年减半征税"
		"raise":
			if w.warfare.is_at_war(p.id):
				return w.warfare.raise(p,w.today).text
			return "战事已了，无须征兵"
		"shelter":
			if war.is_empty():
				return "战事已经结束"
			e.shelter=true
			return "疏散"+c.name+"的百姓"
		"asylum":
			var q: Person=w.living.get(e.who)
			if q==null or q.id==w.player or q.court!=w.council.key_of(p) or q.guest_until<=w.today or q.prisoner_of!="":
				return "来客已不在此处"
			p.gold-=o.gold
			q.guest_until=0
			q.remember(p.id,"流离时收留了我",15,w.today+5*GameDate.YEAR_DAYS,true)
			return q.name+"在宫廷安顿下来"
		"repair":
			var n:=mini(120,ceili(w.warfare.max_garrison(c)-c.garrison))
			if n<=0:
				return "驻军已足"
			p.gold-=o.gold
			c.garrison=minf(w.warfare.max_garrison(c),c.garrison+n)
			return "为"+c.name+"补充 %d 名守军" % n
		"watch":
			p.gold-=o.gold
			if not w.chronicle.threads.has("watch"):
				w.chronicle.threads.watch={}
			w.chronicle.threads.watch[c.id]={"owner":c.holder,"until":w.today+90}
			return "在"+c.name+"巡守三个月"
		"drill":
			if w.council.member(p,"marshal")!=w.living.get(o.officer) or not w.living.has(o.officer):
				return "军官已换人"
			return w.council.set_task(p,"marshal",o.job).text
	return ""
