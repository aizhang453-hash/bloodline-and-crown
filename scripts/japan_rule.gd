extends RefCounted
## 国司按原有任所发俸。任命、收权和空位争夺都由当事人决定。
const YEAR := GameDate.YEAR_DAYS
const NAMES := {"province":"出任国司","civil":"主持朝政","found":"开府","succeed":"接掌幕府"}
const POSTS := {"guard":"守护","steward":"地头"}
var w:World


func _init(world:World) -> void:
	w=world


func men(p:Person) -> int:
	var n:=0
	for r in w.troops.of(p):
		if not w.troops.TYPES[r.type].has("siege"):
			n+=int(r.men)
	return n


func kin(p:Person) -> String:
	var k:=w.orient.jp.throne()
	if k==null or p==null:
		return ""
	var spouse:=w.partner_of(k)
	if spouse!=null and spouse.house==p.house:
		return "皇室姻亲"
	if w.people.has(k.mother) and w.people[k.mother].house==p.house:
		return "天皇母族"
	for q:Person in w.legal_children(k):
		var other:=w.partner_of(q) if q.alive else null
		if other!=null and other.house==p.house:
			return "皇子女姻亲"
	return ""


func power(p:Person) -> Dictionary:
	var j:=w.orient.jp
	var count:=0
	var ids:=[]
	for id in j.houses.allies(p.house):
		var q:=j.houses.head(id)
		if not j.houses.eligible(q) or w.warfare.hostile(q.id,p.id):
			continue
		var land:=false
		for c in w.lands_of(q):
			if j.secure(c.id):
				ids.append(c.id)
				land=true
		if land:
			count+=1
	return {"houses":count,"lands":ids,"men":men(p),"manors":j.houses.built(p),"arms":int(j.houses.record(p).arms)}


func mandate(p:Person, kind:String) -> int:
	var j:=w.orient.jp
	var a:=j.houses.record(p)
	var help:=j.houses.allies(p.house).size()
	var approval:=clampi(int(j.throne().opinion_of(p).total)/4,-12,12)
	var relation:=16 if kin(p)!="" else 0
	var loyalty:=8 if j.s.edicts.get(p.house,0)>w.today else 0
	if kind=="province" or kind=="civil":
		return (26 if kind=="province" else 4)+w.service.ability(p)+mini(32,int(a.court)*4)+help*4+relation+j.kin.support(p)+loyalty+approval+clampi(int(p.prestige/15),0,12)
	var b:=power(p)
	var trust:=15 if kind=="succeed" and j.s.bakufu.get("house","")==p.house else 0
	return 15+int(b.houses)*8+mini(20,b.lands.size()*2)+mini(20,int(b.men)/15)+mini(24,int(a.arms)*3)+int(j.s.unrest)/3+approval+trust-int(j.s.right)/3


func judge_for(kind:String) -> Person:
	var j:=w.orient.jp
	if kind=="province" and j.insei.presides():
		return j.insei.elder()
	return j.premier() if kind=="province" and j.able(j.premier()) else j.throne()


func threshold(kind:String) -> int:
	return {"province":45,"civil":58,"found":65,"succeed":50}.get(kind,100)


func requirements(p:Person,kind:String,at:String) -> String:
	var j:=w.orient.jp
	var s:=j.s
	if not NAMES.has(kind) or not j.able(p) or j.insei.prior(p) or p==j.throne() or (kind!="province" and not j.houses.eligible(p)):
		return "须由能亲自出面的臣属家主提出"
	if j.dual.opened() and p==j.dual.rival():
		return "已受拥立，不能兼领朝职"
	if j.dual.divided() and (j.dual.side_of(p.house)=="hill" or (kind=="province" and j.dual.blocks(at))):
		return "行朝一方暂不接受京都的新任命"
	var a:=j.houses.record(p)
	if kind in ["civil","province"] and j.defiance.in_charge(p):
		return "须先交还国府或取得追认"
	if kind in ["civil","province"] and j.d.careers.get(p.id,{}).get("until",0)>w.today:
		return "上次考课未过，"+GameDate.text(j.d.careers[p.id].until)+"后可再任"
	if kind=="province":
		if not j.secure(at) or w.service.s.seats.has(at) or j.d.holds.has(at):
			return "任所须安定且出缺"
		if not w.service._eligible(j.throne(),p) and not (p.court.begins_with("p:") and j.local(p) and not j.d.bonds.has(p.id) and w.service.post(p)=="" and p.journey.is_empty() and not w.east.travelling(p)):
			return "已有任所或暂不能出仕"
		return ""
	if kind=="civil":
		if j.premier()!=null or p==j.general():
			return "已有辅政大臣，或正掌握幕府"
		if a.court<4 or p.prestige<60:
			return "须有朝望 4 和威望 60"
		return ""
	if not w.is_landed(p) or p==j.premier() or not j.secure(at) or w.by_id[at] not in w.lands_of(p):
		return "须有安定的本家领地，且未兼掌朝政"
	var b:=power(p)
	if kind=="succeed":
		if s.bakufu.is_empty() or j.general()!=null or w.today>=s.bakufu.due:
			return "将军之位没有空缺"
		if p.house not in s.bakufu.council or b.arms<1 or p.prestige<30 or b.men<30:
			return "须为旧幕府成员，有武功 1、实兵 30 和威望 30"
		return ""
	if not s.bakufu.is_empty():
		return "已有幕府"
	if j.houses.leader(p.house)!=p.house or b.houses<3 or b.lands.size()<5:
		return "须为盟主，有三家支持，合计五处安定领地"
	if b.manors<2 or b.arms<3 or b.men<60 or p.prestige<120:
		return "须有庄园 2 级、武功 3、实兵 60 和威望 120"
	return ""


# 在任时就能查看下一次推举。朝望、外戚和授业的加成与裁定共用同一份计算。
func rivals() -> Array:
	var j:=w.orient.jp
	var out:=[]
	for h in j.s.houses:
		var q:=j.houses.head(h)
		if not j.houses.eligible(q) or q==j.general() or q==j.premier():
			continue
		if int(j.houses.record(q).court)<4 or q.prestige<60 or j.d.careers.get(q.id,{}).get("until",0)>w.today:
			continue
		out.append({"who":q.id,"score":mandate(q,"civil")})
	out.sort_custom(func(x,y):return x.score>y.score)
	return out


func request(p:Person,uid:String,kind:String,at:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var s:=j.s
	var q:Person=w.living.get(uid)
	if not j.able(p) or q==null or not NAMES.has(kind):
		return j.result(false,"当事人无法出面")
	var judge:=judge_for(kind)
	if p!=q:
		var official:=p==judge and kind in ["province","civil"]
		var family:=kind=="province" and j.houses.eligible(p) and q.house in j.houses.allies(p.house)
		if not official and not family:
			return j.result(false,"只能举荐自己、本家或盟家")
	var why:=requirements(q,kind,at)
	if why!="":
		return j.result(false,why)
	if s.petitions.has(p.id) or s.next.get(p.id,0)>w.today:
		return j.result(false,"已有待议奏请或尚须等候")
	s.serial+=1
	var r:={"id":s.serial,"who":uid,"from":p.id,"kind":kind,"at":at,"due":w.today+60,"end":w.today+180}
	s.petitions[p.id]=r
	if judge==p:
		return judge_request(p,p.id,r.id,true,ev)
	j.note(p.name+"上奏，请让"+q.name+NAMES[kind],ev,p.house)
	if judge!=null and judge.id==w.player:
		ev.append({"type":"jp_request","person":judge.id,"text":q.name+"请求"+NAMES[kind]+"，请在半年内裁定"})
	return j.result(true,"奏请已送到"+judge.name+"手中")


func judge_request(king:Person,uid:String,id:int,yes:bool,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var s:=j.s
	var r:Dictionary=s.petitions.get(uid,{})
	if r.get("id",-1)!=id or not j.able(king) or judge_for(r.kind)!=king:
		return j.result(false,"奏请已结或裁定人有变")
	var p:Person=w.living.get(uid)
	var q:Person=w.living.get(r.who)
	s.petitions.erase(uid)
	if not j.able(p) or q==null or w.today>=r.end or requirements(q,r.kind,r.at)!="":
		return j.result(false,"人选、任所或时局已有变化")
	if q!=p and king!=p and q.house!=p.house and q.house not in j.houses.allies(p.house):
		return j.result(false,"两家已解除盟约")
	s.next[uid]=w.today+(90 if yes else YEAR)
	if not yes:
		q.remember(king.id,"奏请被驳回",-15,w.today+3*YEAR)
		j.change(2,6 if r.kind in ["found","succeed"] else 2)
		j.note(king.name+"驳回了"+q.name+NAMES[r.kind]+"的请求",ev,q.house)
		return j.result(true,"已驳回，来年方可再请")
	match r.kind:
		"province":
			w.service._install(j.throne(),r.at,q)
			s.office[q.id]=r.at
			if not w.is_landed(q):
				q.court=w.council.key_of(j.throne())
			j.tenure.start(q,r.at,w.today)
			j.houses.record(q).court+=1
			if p!=j.throne():
				j.houses.settle_pledge(p,q,ev)
			if p.house==q.house and p==j.premier():
				j.change(-5,6)
			else:
				j.change(2,-2)
			j.note(q.name+"受任为"+w.by_id[r.at].name+"国司，任期三年",ev)
		"civil":
			s.civil=q.id
			s.since=w.today
			j.change(-12,-5)
			j.note(q.name+"受命担任"+j.rank(q)+"，掌管国司任命",ev)
		"found","succeed":
			install(q,r.at,ev)
	return j.result(true,"已准奏，"+q.name+NAMES[r.kind])


func install(q:Person,at:String,ev:Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	var council:=j.houses.allies(q.house).duplicate()
	if s.bakufu.is_empty():
		s.bakufu={"founder":q.id,"at":at,"start":w.today,"order":65,"posts":{},"line":[],"weak":0}
		j.note(q.name+"获授征夷大将军，在"+w.by_id[at].name+"开府",ev)
	else:
		for h in s.bakufu.council:
			if h not in council and j.houses.leader(h)=="" and j.houses.head(h)!=null:
				council.append(h)
		j.note(q.name+"得到敕命，接掌幕府",ev)
		s.bakufu.order=clampi(s.bakufu.order+15,35,90)
		s.bakufu.at=at
	s.bakufu.merge({"who":q.id,"house":q.house,"council":council,"due":0},true)
	s.bakufu.line.append({"who":q.id,"day":w.today,"at":at})
	j.change(-22,-12)


func vacancy(p:Person,ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	j.board.disband("将军出缺，评定暂停",ev)
	b.who=""
	b.order=maxi(0,b.order-15)
	b.due=w.today+YEAR
	b.posts.clear()
	j.change(8,8)
	j.note(p.name+"不再领兵，旧部有一年时间推举新将军。守护和地头须重新任命",ev)


func close(why:String,ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	if b.is_empty():
		return
	j.s.terms.push_front({"start":b.start,"end":w.today,"founder":b.founder,"at":b.at,"line":b.line,"why":why})
	j.s.bakufu={}
	for id in j.s.petitions.keys():
		if j.s.petitions[id].kind in ["found","succeed"]:
			j.s.petitions.erase(id)
	j.change(14,8)
	j.note(why+"，"+w.by_id[b.at].name+"幕府解散",ev)


func can_post(p:Person,q:Person,at:String,role:String) -> bool:
	var j:=w.orient.jp
	return j.able(p) and p==j.board.appoints() and q!=p and not j.board.book().get("cases",{}).has(role+":"+at) and post_open(q,at,role)


func post_open(q:Person,at:String,role:String) -> bool:
	var j:=w.orient.jp
	if j.general()==null or not POSTS.has(role) or not j.houses.eligible(q) or q==j.general() or not j.secure(at) or j.d.holds.has(at):
		return false
	var b:Dictionary=j.s.bakufu
	if q.house not in b.council or b.posts.has(role+":"+at) or not w.is_landed(q):
		return false
	var lord:Person=w.living.get(w.by_id[at].lord)
	if lord==null or lord.house not in b.council:
		return false
	for post in b.posts.values():
		if post.id==q.id and post.role==role:
			return false
	return true


func post(p:Person,uid:String,at:String,role:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var q:Person=w.living.get(uid)
	if not can_post(p,q,at,role) or p.prestige<15:
		return j.result(false,"须有 15 威望、空缺和效力幕府的地方家主")
	p.prestige-=15
	return give_post(p,q,at,role,ev)


func give_post(p:Person,q:Person,at:String,role:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	b.posts[role+":"+at]={"at":at,"role":role,"id":q.id,"due":w.today+3*YEAR,"pay":w.today+YEAR}
	q.remember(p.id,"领受幕职",20,w.today+4*YEAR)
	b.order=mini(100,b.order+4)
	j.change(-2,1)
	j.note(q.name+"出任"+w.by_id[at].name+POSTS[role]+"，任期三年",ev)
	return j.result(true,"授予职权，当地领主与继承顺序不变")


func levies(p:Person) -> int:
	var j:=w.orient.jp
	if j.s.is_empty() or j.s.bakufu.is_empty() or j.general()==null:
		return 0
	var n:=0
	for r in j.s.bakufu.posts.values():
		if r.id==p.id and r.role=="guard" and w.today<r.due and j.secure(r.at):
			n+=60
	return n


func mandates(ev:Array) -> void:
	var j:=w.orient.jp
	var b:Dictionary=j.s.bakufu
	var g:=j.general()
	for slot in b.posts.keys():
		var r:Dictionary=b.posts[slot]
		var q:Person=w.living.get(r.id)
		var c:Dictionary=w.by_id[r.at]
		if not j.province(r.at) or not j.houses.eligible(q) or q.house not in b.council or not w.living.has(c.lord) or w.people[c.lord].house not in b.council:
			b.posts.erase(slot)
			continue
		if r.pay<=w.today and r.pay<=r.due:
			r.pay+=YEAR
			if j.secure(r.at):
				if r.role=="guard":
					c.control=minf(100,c.control+5)
					q.prestige+=6
				else:
					if r.get("contract","")==c.lord:
						q.gold+=1
						w.living[c.lord].gold+=2
					else:
						q.gold+=3
						r.erase("contract")
					g.gold+=2
					c.prosper=minf(100,c.prosper+2)
					c.mood=maxf(0,c.mood-3)
				w.land.refresh(c)
		if w.today>=r.due:
			b.posts.erase(slot)
			j.note(q.name+"的"+POSTS[r.role]+"任期已满",ev,q.house)


func restoration(p:Person,action:String,ev:Array) -> Dictionary:
	var j:=w.orient.jp
	var s:=j.s
	if not j.able(p):
		return j.result(false,"暂时不能出面")
	var k:=j.throne()
	if action=="return" and p==j.general():
		close("将军交还兵权",ev)
		return j.result(true,"幕臣散去，各家仍保有领地")
	if action=="resign" and p==j.premier():
		s.civil=""
		j.change(12,0)
		j.note(p.name+"辞去辅政之职",ev)
		return j.result(true,"国司仍由上皇裁定" if j.insei.presides() else "国司任命权回到天皇手中")
	if action=="back" and j.houses.eligible(p) and p!=j.general() and p!=j.premier():
		if s.edicts.get(p.house,0)>w.today or p.prestige<25:
			return j.result(false,"已经宣誓或威望不足 25")
		s.edicts[p.house]=w.today+3*YEAR
		p.prestige-=25
		if not s.bakufu.is_empty() and p.house in s.bakufu.council:
			s.bakufu.council.erase(p.house)
			s.bakufu.order=maxi(0,s.bakufu.order-15)
			j.houses.remove_member(p.house,j.houses.leader(p.house))
			s.truce[p.house]=w.today+2*YEAR
		k.remember(p.id,"奉诏拥立",25,w.today+3*YEAR)
		j.change(12,2)
		j.note(p.name+"奉诏支持天皇亲政",ev)
		return j.result(true,"三年内，朝廷优先听取本家奏请")
	if p!=k:
		return j.result(false,"须由天皇裁决")
	if action=="summon":
		if p.gold<12 or s.restoration.get("next",0)>w.today:
			return j.result(false,"每年可召集一次，须有 12 金币")
		s.restoration.next=w.today+YEAR
		p.gold-=12
		j.change(9,-4)
		j.note("天皇召集各家议政，重申朝廷的任命权",ev)
	elif action=="dismiss" and s.civil!="" and s.right>=55:
		j.premier().remember(k.id,"罢去辅政",-35,w.today+5*YEAR)
		s.civil=""
		j.change(-10,8)
		j.note("天皇罢去辅政大臣，"+("上皇仍掌国司任命" if j.insei.presides() else "亲自裁定国司"),ev)
	elif action=="reclaim" and not s.bakufu.is_empty() and s.right>=65 and s.right>s.bakufu.order:
		close("天皇收回兵权",ev)
		j.change(-25,0)
	else:
		return j.result(false,"罢辅臣须朝权 55，收兵权须朝权 65 且高过幕府威信")
	return j.result(true,"诏令已下")


func monthly(ev:Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	var b:Dictionary=s.bakufu
	if not b.is_empty():
		var g:=j.general()
		if g==null:
			if w.today>=b.due:
				close("一年无人继任",ev)
		elif not j.local(g) or not w.is_landed(g) or w.by_id[b.at] not in w.lands_of(g):
			vacancy(g,ev)
		else:
			b.council=j.houses.allies(g.house).filter(func(h):return j.houses.eligible(j.houses.head(h)) and s.edicts.get(h,0)<=w.today)
			mandates(ev)
			j.board.monthly(ev)
			if b.council.size()<2 or not j.secure(b.at) or b.order<20:
				b.weak+=1
				if b.weak>=6:
					close("诸家离散，幕府无力维持",ev)
			else:
				b.weak=0
	petitions(ev)
	if not s.bakufu.is_empty() and j.general()==null:
		# 留出半年的举荐时间，再由旧部中的有力家主主动争取。
		if s.bakufu.due-w.today<YEAR/2:
			for h in s.bakufu.council:
				var q:=j.houses.head(h)
				if j.houses.eligible(q) and q.id!=w.player and not w.lands_of(q).is_empty():
					if request(q,q.id,"succeed",w.lands_of(q)[0].id,ev).ok:
						break


func year(ev:Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	var k:=j.throne()
	if j.general()!=null:
		var b:Dictionary=s.bakufu
		b.order=clampi(b.order+(3 if b.posts.size()>=2 else -4)-(5 if s.unrest>60 else 0),0,100)
		var g:=j.board.appoints()
		if g!=null and g.id!=w.player:
			for h in b.council:
				var q:=j.houses.head(h)
				if q!=null and q!=g and q.id!=w.player and not w.lands_of(q).is_empty():
					if post(g,q.id,w.lands_of(q)[0].id,"guard" if b.posts.size()%2==0 else "steward",ev).ok:
						break
	var crisis:bool=j.general()!=null and (s.bakufu.order<40 or s.bakufu.weak>0) and j.secure("heian") and j.history_today("rh_1333_sagami")
	if not crisis and k.id!=w.player and s.right>=70 and s.unrest>40:
		restoration(k,"reclaim" if not s.bakufu.is_empty() else "dismiss",ev)
	if not s.petitions.is_empty():
		return
	var best:Person
	var high:=0
	var kind:=""
	var at:=""
	for h in s.houses:
		var q:=j.houses.head(h)
		if not j.houses.eligible(q) or q.id==w.player or s.next.get(q.id,0)>w.today:
			continue
		var seats:=j.houses.seats(q)
		var local:String=seats[0] if not seats.is_empty() else ""
		for choice in ["found","civil","province"]:
			var seat:String="" if choice=="civil" else local
			if choice=="province" and not w.is_landed(q) and w.service.post(q)=="":
				for c in w.counties_of(k.realm):
					if not w.service.s.seats.has(c.id) and j.fiefs.land_problem(c.id)=="":
						seat=c.id
						break
			if requirements(q,choice,seat)!="":
				continue
			var score:=mandate(q,choice)
			if score<threshold(choice):
				continue
			score+=100 if choice=="found" else (50 if choice=="civil" else 0)
			if score>high:
				best=q
				high=score
				kind=choice
				at=seat
	if kind=="found" and (j.history_today("rh_1192_sagami") or j.history_today("rh_1338_heian")):
		return
	if best!=null:
		request(best,best.id,kind,at,ev)


func petitions(ev:Array) -> void:
	var j:=w.orient.jp
	var s:=j.s
	if j.throne()==null:
		s.petitions.clear()
		return
	for uid in s.petitions.keys():
		var r:Dictionary=s.petitions[uid]
		if w.today<r.due:
			continue
		var king:=judge_for(r.kind)
		var q:Person=w.living.get(r.who)
		if not w.living.has(uid) or q==null or w.today>=r.end or requirements(q,r.kind,r.at)!="":
			s.petitions.erase(uid)
			if q!=null:
				j.note(q.name+"的奏请失效，朝廷未予任命",ev,q.house)
		elif w.today>=r.due and j.able(king) and king.id!=w.player:
			var score:=mandate(q,r.kind)
			var allowed:=score>=threshold(r.kind)
			if allowed and r.kind=="civil":
				for candidate in rivals():
					if candidate.score<=score:
						break
					var rival:Person=w.living[candidate.who]
					if s.petitions.get(rival.id,{}).get("kind","")=="civil":
						allowed=false
						break
					if rival.id==w.player or s.next.get(rival.id,0)>w.today or s.petitions.has(rival.id):
						continue
					allowed=false
					j.note(rival.name+"得诸家支持，朝廷请他参与辅政之议",ev)
					request(rival,rival.id,"civil","",ev)
					break
			judge_request(king,uid,r.id,allowed,ev)
