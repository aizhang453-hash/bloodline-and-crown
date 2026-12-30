extends RefCounted
## 请封只记录意向。两道答复均有效且再次核验任所、产权与身份后，才交给常规分封系统。
const PRICE:=8
var w:World


func _init(world:World) -> void:
	w=world


func land_problem(at:String) -> String:
	var j:=w.orient.jp
	if j.throne()==null or not j.secure(at):
		return "当地失守或战事未平"
	if at=="heian" or w.realms[j.REALM].capital==at:
		return "京畿不可授"
	if j.s.bakufu.get("at","")==at:
		return "幕府驻地不可授"
	var lord:Person=w.living.get(w.by_id[at].lord)
	if not j.local(lord) or not w.is_landed(lord):
		return "须有可裁定的当地领主"
	if w.lands_of(lord).size()<2:
		return "领主仅此一地，可经营庄园"
	return ""


func conditions(p:Person,q:Person,mode:String,t:Dictionary) -> String:
	var j:=w.orient.jp
	if q==null or not j.houses.eligible(p) or p.house!=q.house or mode not in ["keep","branch"]:
		return "须由国司所属的家主请封"
	if not j.tenure.valid(t) or t.who!=q.id or w.today>=t.until or w.today<t.arrive:
		return "须在任所到任后、卸任前办理"
	if j.d.holds.has(t.at) or t.has("refusal"):
		return "须先结束抗命或撤回拒交决定"
	if w.is_landed(q) or q==j.premier() or q==j.general() or q.hostage_of!="" or j.d.bonds.has(q.id):
		return "受封者须为尚无领地的地方官"
	var why:=land_problem(t.at)
	if why!="":
		return why
	var lord:Person=w.living[w.by_id[t.at].lord]
	if p==lord or lord.house==p.house:
		return "本家直辖的土地可直接分封"
	why=w.grant_problem(lord,q,w.today)
	if why!="":
		return why
	if t.cases<2 or t.score<4 or t.graft>0:
		return "须办妥两件地方事务，考绩达 4，且无贪墨"
	var l:=j.domains.plot(p.house,t.at)
	if not j.domains.own(p,t.at) or int(l.get("fields",0))<1:
		return "先在任所置庄并登记一块田地"
	if l.case!="":
		return "先了结庄户的诉状"
	if p.gold<PRICE:
		return "交割须备 %d 金币补偿原领主"%PRICE
	if mode=="branch":
		if p==q or q==w.me() and p.id!=w.player or w.legal_child(q,p):
			return "分家须由家主以外的晚辈或旁支开立"
		if l.stipend!="":
			return "此庄已许给本家家臣田禄，只可留在本家"
	return ""


func problem(p:Person,q:Person,mode:String) -> String:
	var j:=w.orient.jp
	var t:Dictionary=j.d.terms.get(q.id,{}) if q!=null else {}
	var why:=conditions(p,q,mode,t)
	if why!="":
		return why
	if j.d.requests.has(t.at):
		return "此地正在议封"
	if j.d.next.get(q.id,0)>w.today:
		return GameDate.text(j.d.next[q.id])+"后可再请"
	return ""


func apply(p:Person,uid:String,mode:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	var why:=problem(p,q,mode)
	if why!="":
		return j.result(false,why)
	var t:Dictionary=j.d.terms[uid]
	j.d.serial+=1
	var r:={"id":j.d.serial,"term":t.id,"from":p.id,"who":uid,"house":p.house,"at":t.at,"mode":mode,
		"owner":w.by_id[t.at].lord,"emperor":j.throne().id,"petitioner":p.id==w.player,"stage":"lord","due":w.today+30,"until":mini(w.today+180,t.until)}
	j.d.requests[t.at]=r
	j.note(p.name+"为"+q.name+"请封"+w.by_id[t.at].name+"，正等领主答复",ev,p.house)
	alert(r,ev)
	return j.result(true,"地契仍归原主。领主同意后，还须朝廷核准")


func judge(r:Dictionary) -> Person:
	return w.living.get(r.owner if r.stage=="lord" else r.emperor)


func alert(r:Dictionary,ev:Array) -> void:
	var who:=judge(r)
	if who!=null and who.id==w.player:
		ev.append({"type":"jp_request","person":who.id,"text":w.people[r.who].name+"请求受封"+w.by_id[r.at].name+"，请在"+GameDate.text(r.until)+"前裁定"})


func current(r:Dictionary) -> String:
	var j:=w.orient.jp
	if w.today>=r.until:
		return "议封已过期"
	if j.throne()==null or j.throne().id!=r.emperor or not j.province(r.at) or w.by_id[r.at].lord!=r.owner:
		return "领主或朝廷已有变化"
	var p:Person=w.living.get(r.from)
	var q:Person=w.living.get(r.who)
	var t:Dictionary=j.d.terms.get(r.who,{})
	if t.get("id",-1)!=r.term or t.at!=r.at or p==null or p.house!=r.house:
		return "任官或家主已变"
	return conditions(p,q,r.mode,t)


func cancel(r:Dictionary,why:String,ev:Array) -> void:
	var j:=w.orient.jp
	j.d.requests.erase(r.at)
	j.d.next[r.who]=w.today+180
	j.note(w.by_id[r.at].name+"请封未成，"+why,ev,r.house)


func review(p:Person,at:String,id:int,stage:String,yes:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var r:Dictionary=j.d.requests.get(at,{})
	if r.get("id",-1)!=id or r.stage!=stage or not j.able(p) or judge(r)!=p:
		return j.result(false,"裁定人或议封进度已有变化")
	var why:=current(r)
	if why!="":
		cancel(r,why,ev)
		return j.result(false,why)
	if not yes:
		cancel(r,"领主拒绝割让" if stage=="lord" else "朝廷不予核准",ev)
		return j.result(true,"已驳回，家产和任官不变")
	var q:Person=w.living[r.who]
	if stage=="lord":
		r.stage="court"
		r.due=w.today+30
		r.consent=w.today
		j.note(p.name+"同意割让"+w.by_id[at].name+"，等待朝廷核准",ev,r.house)
		alert(r,ev)
		return j.result(true,"已送交朝廷，尚未移交领地")
	if stage!="court" or not r.has("consent"):
		return j.result(false,"须有原领主的答复")
	var h:Person=w.living[r.from]
	var owner:Person=w.living[r.owner]
	var grant:=w.grant_county(owner,w.by_id[at],q,w.today,ev)
	if not grant.ok:
		cancel(r,grant.text,ev)
		return grant
	q.court=""
	h.gold-=PRICE
	owner.gold+=PRICE
	j.d.requests.erase(at)
	install_house(h,q,at,r.mode,r.get("petitioner",false),ev)
	j.d.seals[at]={"day":w.today,"who":q.id,"house":q.house,"owner":r.owner,"emperor":r.emperor,"term":r.term}
	j.kin.change(q.house,3)
	j.note(p.name+"核准"+q.name+"领有"+w.by_id[at].name+"，国司按期卸任",ev)
	return j.result(true,"已受封，领地依当地家法继承")


func install_house(h:Person,q:Person,at:String,mode:String,followable:bool,ev:Array) -> void:
	var j:=w.orient.jp
	j.d.locals.get(h.house,{}).erase(at)
	if mode=="branch":
		var a:=j.houses.record(h)
		var family:=w.by_id[at].name as String
		w.dynasties._found_branch(q,w.today,ev,family+w.house_name(h.house)+"分家")
		if w.living.has(a.preferred) and w.living[a.preferred].house!=h.house:
			a.preferred=""
		j.domains.split(h,q,at)
		if followable:
			j.d.cadets[q.house].follow=h.id
		j.note(q.name+"带着当地庄田另立"+w.house_name(q.house),ev)


func lost(dead:Person,ev:Array) -> void:
	var j:=w.orient.jp
	for r in j.d.requests.values():
		if dead.id in [r.from,r.who,r.owner,r.emperor]:
			cancel(r,"当事人已去世",ev)


func willing(r:Dictionary) -> bool:
	var j:=w.orient.jp
	var t:Dictionary=j.d.terms[r.who]
	var opinion:=int(judge(r).opinion_of(w.living[r.from]).total)
	if r.stage=="lord":
		return opinion+t.support*4+t.score*2>=18 and t.support>=2
	return opinion+t.score*3+j.kin.support(w.living[r.who])>=17 and j.s.unrest<85


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	for r in j.d.requests.values():
		var why:=current(r)
		if why!="":
			cancel(r,why,ev)
			continue
		var p:=judge(r)
		if p.id!=w.player and j.able(p) and w.today>=r.due:
			review(p,r.at,r.id,r.stage,willing(r),ev)
	if j.throne()==null:
		return
	for t in j.d.terms.values():
		if t.cases<2 or t.score<4 or t.graft>0 or t.until<w.today+65 or j.d.requests.has(t.at) or land_problem(t.at)!="":
			continue
		var q:Person=w.living.get(t.who)
		if q==null or w.is_landed(q) or q.id==w.player:
			continue
		var p:=j.houses.head(q.house)
		if not j.houses.eligible(p) or p.id==w.player or (w.me()!=null and w.me().house==q.house):
			continue
		if j.defiance.seeks_power(q,t.at):
			continue
		if p.gold>=24 and not j.domains.own(p,t.at):
			j.houses.invest(p,t.at,ev)
		if p.gold>=12 and j.domains.plot(p.house,t.at).is_empty():
			for idx in j.domains.strips(t.at).size():
				if j.domains.holder(t.at,idx)=="":
					j.domains.register(p,t.at,idx,ev)
					break
		if problem(p,q,"keep")=="":
			apply(p,q.id,"keep",ev)


func follow(p:Person,h:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var r:Dictionary=j.d.cadets.get(h,{})
	var q:=j.houses.head(h)
	if p!=w.me() or not j.houses.eligible(p) or r.get("follow","")!=p.id or p.house!=r.root or not j.local(q) or q.id!=r.founder or not w.is_landed(q):
		return j.result(false,"受封者或本家主事人已变")
	r.erase("follow")
	ev.append({"type":"jp_follow","from":p.id,"person":q.id,"at":r.at})
	return j.result(true,"从今往后由"+q.name+"当家")
