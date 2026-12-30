extends RefCounted
## 让位沿用本局继承法。上皇别有院厅，须有人办事、能付院费，才有机会掌任官权。
const YEAR:=GameDate.YEAR_DAYS
const OPEN:=12
const AID:=24
const ROLES:={"scribe":"院司","guard":"北面武士"}
var w:World


func _init(world:World) -> void:
	w=world


func house() -> Dictionary:
	return w.orient.jp.d.get("palace",{})


func prior(p:Person) -> bool:
	return p!=null and p.alive and p.realm=="" and w.orient.jp.d.get("retired",{}).has(p.id)


func elder() -> Person:
	return w.living.get(house().get("who",""))


func heir(p:Person) -> Person:
	if p==null or p!=w.orient.jp.throne():
		return null
	return Succession.distribution(w,p,w.today).heir


func reason(p:Person,uid:String) -> String:
	var j:=w.orient.jp
	if p==null or p!=j.throne() or not j.able(p) or not j.secure("heian"):
		return "须由能主持朝政的在位天皇决定"
	if not p.journey.is_empty() or w.east.travelling(p) or w.warfare.is_at_war(p.id):
		return "出行或战时不能让位"
	if p.prestige<100:
		return "让位须有 100 威望"
	var q:=heir(p)
	if q==null or q.id!=uid or q==p or q.house!=p.house or q.realm!="" or q.prisoner_of!="" or q.hostage_of!="" or not q.can_inherit():
		return "须有能接位的本家法定继承人"
	if not q.journey.is_empty() or w.east.travelling(q):
		return "继承人尚未归来"
	if j.d.get("last_transfer",0)+YEAR>w.today:
		return "前次交接未满一年"
	return ""


func retire(p:Person,uid:String,stay:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var why:=reason(p,uid)
	if why!="":
		return j.result(false,why)
	var was_player:bool=w.player==p.id
	var first:=ev.size()
	w.abdicate(p,w.today,ev)
	var q:=j.throne()
	# 只处理这次天皇交接，分家等事件仍按原有顺序结算。
	for i in range(first,ev.size()):
		var e:Dictionary=ev[i]
		if e.type=="succession" and e.dead==p.id and e.realm==j.REALM:
			e.insei=true
			e.stay=stay and was_player
	if was_player:
		w.player=p.id if stay else q.id
	j.note(p.name+"让位于"+q.name+"，退居为上皇",ev)
	return j.result(true,"皇位已交接，院厅须另行筹办")


func record(p:Person,q:Person,ev:Array) -> void:
	var j:=w.orient.jp
	if q==null or j.throne()!=q or p==q or p.realm!="" or w.is_landed(p) or p.house!=q.house:
		return
	j.tenure.lost(q,ev)
	j.d.retired.erase(q.id)
	if elder()==q:
		disband("上皇复位，院厅停办",ev)
	p.rank="noble"
	p.court="r:"+j.REALM
	j.d.retired[p.id]={"since":w.today,"next":0}
	j.d.last_transfer=w.today
	j.s.court=q.house
	j.s.emperor=q.id
	w.regency.check(p,ev)
	w.regency.check(q,ev)
	j.dual.succession(p,ev)
	change_reign(ev)


func change_reign(ev:Array) -> void:
	var j:=w.orient.jp
	var a:=house()
	if a.is_empty():
		return
	if not prior(elder()) or j.throne()==null or elder().house!=j.throne().house:
		disband("皇统已经变更，旧院厅散去",ev)
		return
	a.emperor=j.throne().id
	a.stipend=false
	a.review=0
	a.ask={}
	a.seal=false
	a.defied=0
	a.after=w.today+60
	refresh()
	j.note("新君即位，院料与任官权须另议",ev)


func death(p:Person,ev:Array) -> void:
	var j:=w.orient.jp
	if j.d.is_empty():
		return
	var a:=house()
	if j.d.retired.has(p.id):
		j.d.retired.erase(p.id)
		if a.get("who","")==p.id:
			disband(p.name+"去世，院厅散去，院宣作废",ev)
		var k:=j.throne()
		if k!=null and k.house==p.house:
			k.gold+=maxf(0,p.gold)
			p.gold=0
		if p.id==w.player and not w.is_landed(p) and not ev.any(func(e):return e.get("dead","")==p.id and e.type in ["succession","vassal_succession","office_heir","camp_heir"]):
			if k!=null and k.house==p.house:
				ev.append({"type":"office_heir","dead":p.id,"person":k.id,"icon":"crown","title":"回到御座","text":"由本家在位天皇"+k.name+"继续执掌朝廷。"})
			else:
				ev.append({"type":"jp_end","dead":p.id,"text":"上皇去世，已无本家天皇可以接手。"})
		return
	if not a.is_empty():
		a.staff.erase(p.id)
		a.invites.erase(p.id)
		if a.emperor==p.id:
			change_reign(ev)
	if j.throne()!=null:
		j.d.retired.erase(j.throne().id)


func refresh() -> void:
	var j:=w.orient.jp
	j.d.serial+=1
	house().id=j.d.serial


func disband(msg:String,ev:Array) -> void:
	var j:=w.orient.jp
	if house().is_empty():
		return
	var u:=elder()
	if prior(u):
		j.d.retired[u.id].next=w.today+YEAR
	j.d.palace={}
	j.note(msg,ev)


func opening(p:Person) -> String:
	var j:=w.orient.jp
	if not prior(p) or not house().is_empty() or not j.able(p) or p.house!=j.throne().house or not j.secure("heian"):
		return "须由本家上皇在平安京安定时开院，已有院厅时不可另开"
	if j.d.retired[p.id].next>w.today:
		return "散院后须等一年"
	return "开设院厅须有 12 金币" if p.gold<OPEN else ""


func establish(p:Person,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var why:=opening(p)
	if why!="":
		return j.result(false,why)
	p.gold-=OPEN
	j.d.palace={"who":p.id,"emperor":j.throne().id,"staff":{},"invites":{},"ask":{},"seal":false,"stipend":false,
		"since":w.today,"pay":w.today+YEAR,"after":0,"review":0,"appeal":0,"ledger":"尚未结算","funds":{}}
	refresh()
	j.note(p.name+"在京中开设院厅，招揽近臣",ev)
	return j.result(true,"院厅已开，先延请院司办理文书")


func member(q:Person,role:String) -> bool:
	var j:=w.orient.jp
	if not ROLES.has(role) or not j.houses.eligible(q) or q==j.premier() or q==j.general() or j.defiance.in_charge(q):
		return false
	if not q.journey.is_empty() or w.east.travelling(q) or j.s.edicts.get(q.house,0)>w.today:
		return false
	return role=="scribe" or (w.is_landed(q) and not w.warfare.is_at_war(q.id))


func fee() -> int:
	var amount:=2
	for role in house().get("staff",{}).values():
		amount+=2 if role=="scribe" else 4
	return amount


func weight(q:Person,role:String) -> int:
	if not member(q,role):
		return 0
	var j:=w.orient.jp
	if role=="guard":
		return 6+mini(15,w.warfare.headcount(q)/30+q.skill("martial",w.today)/3)
	return 9+mini(12,j.kin.rank(q)+j.houses.clout(q)/3+q.skill("diplomacy",w.today)/3)


func power() -> int:
	var j:=w.orient.jp
	var p:=elder()
	if not prior(p) or not j.able(p) or not j.secure("heian") or p.house!=j.throne().house:
		return 0
	var a:=house()
	var score:=6+mini(12,p.skill("diplomacy",w.today)/2)+clampi(int(p.gold/6),0,6)
	if w.legal_child(p,j.throne()):
		score+=8
	for uid in a.staff:
		score+=weight(w.living.get(uid),a.staff[uid])
	return score


func resistance() -> int:
	var j:=w.orient.jp
	var k:=j.throne()
	if k==null:
		return 100
	var n:=14+int(j.s.right)/3
	n+=k.skill("diplomacy",w.today)/2 if k.adult(w.today) else -7
	if j.able(j.premier()):
		n+=8
	for h in j.s.edicts:
		if j.s.edicts[h]>w.today and j.houses.eligible(j.houses.head(h)):
			n+=4
	return n


func ready() -> bool:
	var a:=house()
	if a.is_empty() or power()<25:
		return false
	for id in a.staff:
		if a.staff[id]=="scribe" and member(w.living.get(id),"scribe"):
			return true
	return false


func presides() -> bool:
	var a:=house()
	return a.get("seal",false) and w.orient.jp.throne()!=null and a.emperor==w.orient.jp.throne().id and ready()


func will(q:Person) -> int:
	var j:=w.orient.jp
	var p:=elder()
	var ambition:=10 if q.has_trait("ambitious") else 0
	return 9+ambition+int(q.opinion_of(p).total)/2-int(q.opinion_of(j.throne()).total)/3+int(j.s.unrest)/5-int(j.s.right)/5


func trouble(p:Person,key:String,ref:="") -> String:
	var j:=w.orient.jp
	var a:=house()
	var u:=elder()
	var k:=j.throne()
	var child_emperor:=p!=null and p==k and j.local(k) and k.prisoner_of=="" and k.hostage_of=="" and not k.adult(w.today) and key in ["permit","deny","fund","cut"]
	if a.is_empty() or not prior(u) or k==null or k.id!=a.emperor or (not j.able(p) and not child_emperor) or not j.secure("heian"):
		return "当事人或朝局已变"
	if key in ["scribe","guard"]:
		var q:Person=w.living.get(ref)
		if p!=u or not member(q,key) or a.staff.has(ref) or a.invites.has(ref):
			return "此人暂不能入院"
		if a.staff.size()+a.invites.size()>=3 or (key=="guard" and ("guard" in a.staff.values() or a.invites.values().any(func(i):return i.role=="guard"))):
			return "院中限三人，北面武士只领一席"
		if p.gold<4:
			return "须备 4 金币聘礼"
		if q.id!=w.player and will(q)<0:
			return "此人不愿入院"
		return ""
	if key in ["join","decline"]:
		if not a.invites.has(p.id) or w.today>=a.invites[p.id].due:
			return "延请已过期"
		if key=="join" and (not member(p,a.invites[p.id].role) or u.gold<4):
			return "人选已变或上皇无力付聘礼"
		return ""
	if key=="gift":
		if not j.houses.eligible(p) or a.funds.get(p.house,0)>w.today or p.gold<6:
			return "每家每年可资助一次，须有 6 金币"
		return ""
	if key=="leave":
		return "" if a.staff.has(p.id) else "没有院职"
	if p==k:
		if key=="fund":
			return "本年院料已付或不足 6 金币" if a.stipend or a.review>w.today or p.gold<6 else ""
		if key=="cut":
			return "" if a.stipend else "未拨院料"
		if key=="recall":
			if not a.seal or not a.ask.is_empty() or a.appeal>w.today:
				return "尚未授权或未到复议之时"
			return "须朝廷实力不低于院方，或院厅已无人办事" if ready() and resistance()<power() else ""
		if key in ["permit","deny"] and not a.ask.is_empty() and a.ask.due>w.today:
			return "须有院司且院方实力达 25" if key=="permit" and not ready() else ""
	if p==u:
		if key=="release":
			return "" if a.staff.has(ref) else "院职已变"
		if key=="close":
			return ""
		if key=="press":
			if a.seal or not a.ask.is_empty() or a.after>w.today:
				return "已有授权、尚待答复或未到再议之日"
			if not ready():
				return "须有院司且院方实力达 25"
			return "须花 4 金币递送院宣" if p.gold<4 else ""
		if key=="insist":
			if a.seal or not a.ask.is_empty() or a.get("defied",0)<=w.today:
				return "须在驳回后半年内行动"
			if not ready() or power()<resistance()+8:
				return "须有院司，院方实力超过朝廷至少 8"
			return "须有 10 金币" if p.gold<10 else ""
	return "当前身份不能作此决定"


func welcome(q:Person,role:String,ev:Array) -> void:
	var a:=house()
	var p:=elder()
	a.staff[q.id]=role
	p.gold-=4
	q.gold+=4
	q.remember(p.id,"院中受职",18,w.today+3*YEAR)
	w.orient.jp.note(q.name+"出任"+ROLES[role]+"，为"+p.name+"效力",ev)


func decide(p:Person,id:int,key:String,ref:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var a:=house()
	if a.get("id",-1)!=id:
		return j.result(false,"院中情形已变，请重新查看")
	var why:=trouble(p,key,ref)
	if why!="":
		return j.result(false,why)
	var u:=elder()
	var k:=j.throne()
	var msg:=""
	match key:
		"scribe","guard":
			if ref==w.player:
				a.invites[ref]={"role":key,"due":w.today+90}
				msg=u.name+"延请"+w.me().name+"担任"+ROLES[key]+"，请在三个月内答复"
				ev.append({"type":"jp_request","person":ref,"text":msg})
			else:
				welcome(w.living[ref],key,ev)
		"join","decline":
			if key=="join":
				welcome(p,a.invites[p.id].role,ev)
			else:
				msg=p.name+"辞谢院职"
			a.invites.erase(p.id)
		"gift":
			p.gold-=6
			u.gold+=6
			a.funds[p.house]=w.today+YEAR
			u.remember(p.id,"资助院厅",20,w.today+YEAR)
			msg=p.name+"拿出 6 金币资助院厅"
		"leave","release":
			var q:Person=w.people[p.id if key=="leave" else ref]
			a.staff.erase(q.id)
			q.remember(u.id,"辞去院职",-10,w.today+YEAR)
			msg=q.name+"离开院厅"
		"fund":
			a.stipend=true
			a.review=w.today+YEAR
			k.gold-=6
			u.gold+=6
			u.remember(k.id,"恩给院料",20,w.today+YEAR)
			msg="天皇拨给院厅 6 金币，此后按年给付"
		"cut":
			a.stipend=false
			u.remember(k.id,"断绝院料",-20,w.today+YEAR)
			msg="天皇停拨院料"
		"press":
			u.gold-=4
			a.ask={"due":w.today+120,"since":w.today}
			a.defied=0
			msg=u.name+"发出院宣，要求接手国司任命"
			if k.id==w.player:
				ev.append({"type":"jp_request","person":k.id,"text":msg+"，须在四个月内答复"})
		"permit","insist":
			if key=="insist":
				u.gold-=10
				k.remember(u.id,"强行夺权",-40,w.today+5*YEAR)
				j.change(-10,14)
			else:
				j.change(-5,-3)
			a.seal=true
			a.ask={}
			a.defied=0
			a.appeal=w.today+180
			msg="上皇"+u.name+("强行接掌" if key=="insist" else "获准裁定")+"国司任命"
		"deny":
			reject(ev,"天皇驳回院宣")
		"recall":
			a.seal=false
			a.after=w.today+YEAR
			j.change(6,5)
			msg="天皇撤回授权，国司复由朝中裁定"
		"close":
			disband(p.name+"主动散院，任官权归还朝廷",ev)
			return j.result(true,"院厅已散")
	if msg!="":
		j.note(msg,ev)
	refresh()
	return j.result(true,msg if msg!="" else "院中事务已办妥")


func reject(ev:Array,why:String) -> void:
	var a:=house()
	a.ask={}
	a.after=w.today+YEAR
	a.defied=w.today+180
	w.orient.jp.note(why+"，半年内院方仍可凭实力争权",ev)


func yearly(a:Dictionary,ev:Array) -> void:
	var j:=w.orient.jp
	var p:=elder()
	var k:=j.throne()
	if a.stipend and a.review<=w.today:
		a.review=w.today+YEAR
		if k.gold>=6:
			k.gold-=6
			p.gold+=6
		else:
			a.stipend=false
			j.note("朝廷无钱拨付，院料中断",ev)
	if w.today<a.pay:
		return
	a.pay=w.today+YEAR
	var cost:=fee()
	if p.gold<cost:
		disband("上皇无力支付院费，近臣散去",ev)
		return
	p.gold-=cost
	for uid in a.staff:
		w.people[uid].gold+=2 if a.staff[uid]=="scribe" else 4
	a.ledger="上次院费 %d 金币，含院俸 %d 金币"%[cost,cost-2]


func choose_staff(p:Person,a:Dictionary,ev:Array) -> void:
	if a.staff.size()+a.invites.size()>=3 or p.gold<fee()+5:
		return
	var j:=w.orient.jp
	var best:Person
	var score:=-1
	var role:="guard" if "scribe" in a.staff.values() and "guard" not in a.staff.values() else "scribe"
	for h in j.s.houses:
		var q:=j.houses.head(h)
		if not member(q,role) or a.staff.has(q.id) or a.invites.has(q.id) or a.get("asked",{}).get(q.id,0)>w.today:
			continue
		var value:=weight(q,role)+clampi(will(q),-25,25)
		if value>score and will(q)>=0:
			best=q
			score=value
	if best!=null:
		a.get_or_add("asked",{})[best.id]=w.today+YEAR
		decide(p,a.id,role,best.id,ev)


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var k:=j.throne()
	var a:=house()
	if k==null:
		disband("朝廷离京，院厅停办",ev)
		return
	if not a.is_empty() and a.emperor!=k.id:
		change_reign(ev)
		a=house()
	if not prior(elder()) or elder().house!=k.house:
		disband("旧院厅已经散去",ev)
		for uid in j.d.retired.keys():
			var other:Person=w.living.get(uid)
			if other==null or other==k:
				j.d.retired.erase(uid)
			elif other.id!=w.player and other.gold>=24 and opening(other)=="":
				establish(other,ev)
				break
		return
	var p:=elder()
	for uid in a.staff.keys():
		if not member(w.living.get(uid),a.staff[uid]):
			a.staff.erase(uid)
			j.note(w.people[uid].name+"不再为院厅效力",ev)
	for uid in a.invites.keys():
		if a.invites[uid].due<=w.today or not member(w.living.get(uid),a.invites[uid].role):
			a.invites.erase(uid)
	yearly(a,ev)
	if house().is_empty():
		return
	if a.seal and not ready():
		a.seal=false
		a.after=w.today+90
		refresh()
		j.note("院厅人手不足，国司任命权回到朝廷",ev)
	if not j.secure("heian"):
		return
	if not a.ask.is_empty():
		if a.ask.due<=w.today:
			reject(ev,"院宣未获答复")
			refresh()
		elif k.id!=w.player and w.today>=a.ask.since+35:
			# 幼主的院宣由朝中代议，成年天皇自行决定。
			var approve:=ready() and (not k.adult(w.today) or power()+clampi(int(k.opinion_of(p).total)/4,-10,10)>=resistance()+4)
			if k.adult(w.today):
				decide(k,a.id,"permit" if approve else "deny","",ev)
			elif approve:
				a.seal=true
				a.ask={}
				a.appeal=w.today+180
				refresh()
				j.note("幼主尚未亲政，公卿同意由上皇主持国司任命",ev)
		return
	if k.id!=w.player:
		if a.seal and resistance()>=power()+6:
			decide(k,a.id,"recall","",ev)
		elif not a.stipend and k.gold>=25 and p.gold<15 and k.opinion_of(p).total>=10:
			decide(k,a.id,"fund","",ev)
		elif a.stipend and (k.gold<8 or k.opinion_of(p).total<0):
			decide(k,a.id,"cut","",ev)
	if p.id!=w.player and j.able(p):
		if trouble(p,"insist")=="":
			decide(p,a.id,"insist","",ev)
		elif trouble(p,"press")=="" and p.gold>=fee()+4:
			decide(p,a.id,"press","",ev)
		else:
			choose_staff(p,a,ev)


func year(ev:Array) -> void:
	var j:=w.orient.jp
	var k:=j.throne()
	if k==null or k.id==w.player or not j.d.retired.is_empty() or k.age(w.today)<45 or k.gold<30:
		return
	if k.age(w.today)<60 and not k.has_trait("ambitious") and k.stress_level()<2:
		return
	var q:=heir(k)
	if q!=null and q.id!=w.player and w.legal_child(k,q) and reason(k,q.id)=="":
		retire(k,q.id,false,ev)


func patron_problem(u:Person,m:Person) -> String:
	var j:=w.orient.jp
	if not prior(u) or not j.able(u) or not house().is_empty() or not member(m,"scribe") or not j.secure("heian"):
		return "本家或院厅情形已变"
	if u.gold>=OPEN+8 or u.house!=j.throne().house or j.d.retired[u.id].has("patron"):
		return "每位缺钱开院的上皇只能求助一次"
	if m.gold<AID+6 or m.id==w.player or m.opinion_of(u).total< -5:
		return "此家不愿出资"
	return ""


func sponsor(u:Person,uid:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var m:Person=w.living.get(uid)
	var why:=patron_problem(u,m)
	if why!="":
		return j.result(false,why)
	j.d.retired[u.id].patron=uid
	m.gold-=AID
	u.gold+=AID
	j.kin.change(m.house,6)
	u.remember(uid,"资助开院",30,w.today+4*YEAR)
	j.note(m.name+"出资筹办院厅，家族影响上升",ev)
	return j.result(true,"收到 24 金币，可筹备院厅并延请近臣")
