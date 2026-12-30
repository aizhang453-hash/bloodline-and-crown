extends RefCounted
## 城中的九个席位既选执政官，也议决地方公库怎样使用。
## 商号沿用家族继承。议案、公库、任期和施政方向留在城里。
const YEAR := GameDate.YEAR_DAYS
const SEATS := ["街坊代表","织工行首","行商代表","粮市长老","营造行首","远商代表","街区长老","工匠代表","货栈行首"]
const GROUP := ["街坊","工坊","商旅"]
const STYLE := {
	"common":["街坊共治","每年民心加 2，赈济少花 3 金币"],
	"civic":["市政营建","每年繁荣加 1，公共工程少花 4 金币"],
	"guild":["行会兴业","全城商号每笔交割多学 1 点行艺"],
	"caravan":["驿路通商","路程满 30 天，争单加 5，运费少 1"],
	"port":["海商自治","沿海两城间每队多装 1 份，争单加 4"]
}
const LAWS := {
	"years":{"3":"三年一选","5":"五年一选","7":"七年一选"},
	"need":{"5":"过半通过","6":"三分之二通过","9":"全票通过"}
}
const ACTIONS := {"relief":"开仓赈济","health":"市集防疫","fair":"开办大集"}
const LEAGUE := ["invite","leave","expel","handover","claim"]
var w: World


func _init(world: World) -> void:
	w = world


func prepare(city: Dictionary) -> void:
	city.merge({"years":3,"need":5,"style":"common","debate":{},"next_bill":0,"pledges":{},
		"poll":{},"annals":[],"edict":"","end":0,"speaker":"","ai_day":w.today+YEAR,"next_edict":0})
	if city.speaker=="":
		for house in city.rivals:
			if w.merchants.exchange.title(house)==city.chief:
				city.speaker = house
		if w.merchants.s.companies.get(city.founder,{}).get("office",false):
			city.speaker = city.founder


func _free(p: Person) -> bool:
	return p!=null and p.alive and p.adult(w.today) and p.prisoner_of=="" and p.hostage_of==""


func home(p: Person) -> Dictionary:
	var f := w.merchants.shop(p)
	if f.is_empty():
		return {}
	return w.merchants.s.cities[f.home]


func log_event(city: Dictionary, line: String, events: Array) -> void:
	city.annals.push_front({"day":w.today,"line":line})
	if city.annals.size()>24:
		city.annals.pop_back()
	var f: Dictionary = w.merchants.s.companies.get(city.founder,{})
	if not f.is_empty():
		w.merchants.record(f,line,events)


func vacate(city: Dictionary, house: String) -> void:
	if city.get("speaker","")==house:
		city.speaker = ""
		city.chief = "市议会代管"
	if city.founder==house:
		city.pledges = {}
		city.debate = {}
		city.ai_day = w.today+YEAR


func election(p: Person) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var d := home(p)
	var houses := [p.house]
	houses.append_array(g.competition.rivals(p))
	var strengths := [-100,-100,-100]
	for j in houses.size():
		var a: Dictionary = g.s.companies[houses[j]]
		var h: Person = w.living.get(a.master)
		if not _free(h) or (j==0 and not a.election):
			continue
		var speech := h.skill("diplomacy",w.today)
		strengths[j] = mini(65,int(a.standing)+speech+int(a.lv)*3) if j==0 else 18+int(a.lv)*2+int(speech/2.0)+int(a.standing/3.0)
	var votes := [0,0,0]
	var rows := []
	for i in SEATS.size():
		var factors := []
		for j in houses.size():
			var firm: Dictionary = g.s.companies[houses[j]]
			var weight: int = strengths[j]
			match i%3:
				0: weight += mini(6,int(firm.standing/7.0))
				1: weight += int(firm.lv)*2
				2: weight += mini(8,firm.posts.size()*2)
			if (int(i/3.0)+i%3)%3==j:
				weight += 6+i%3
			factors.append(weight)
		var seat: int = factors.find(factors.max()) if factors.max()>=0 else -1
		var held: bool = d.pledges.has(str(i)) and strengths[0]>=0
		if held:
			seat = 0
		if seat>=0:
			votes[seat] += 1
		rows.append({"name":SEATS[i],"seat":seat,"held":held,"scores":factors})
	return {"votes":votes,"rows":rows,"houses":houses}


func canvass(p: Person, index: int, round_id: int) -> Dictionary:
	var d := home(p)
	var f := w.merchants.shop(p)
	if d.is_empty() or not _free(p) or not f.election or d.round!=round_id or index<0 or index>=SEATS.size():
		return Regencies.result(false,"须先在本届参选")
	if d.pledges.size()>=3 or d.pledges.has(str(index)) or p.gold<4:
		return Regencies.result(false,"每届至多三席，每席 4 金币")
	if election(p).rows[index].seat==0:
		return Regencies.result(false,"该席已支持本家")
	p.gold -= 4
	d.coffers += 4
	d.pledges[str(index)] = true
	return Regencies.result(true,SEATS[index]+"承诺本届支持本家")


func elect(p: Person, f: Dictionary, events: Array) -> void:
	var g := w.merchants
	var d := home(p)
	var poll := election(p)
	var votes: Array = poll.votes
	var winner: int = votes.find(votes.max()) if votes.max()>0 and votes.count(votes.max())==1 else -1
	d.round += 1
	d.term = w.today+int(d.years)*YEAR
	d.votes = votes[0]
	d.pledges = {}
	d.speaker = poll.houses[winner] if winner>=0 else ""
	d.chief = g.exchange.title(d.speaker) if winner>=0 else "市议会代管"
	d.poll = {"day":w.today,"votes":votes,"houses":poll.houses,"winner":d.chief}
	f.office = winner==0
	f.election = false
	f.standing = maxi(0,int(f.standing)-9)
	log_event(d,"改选由%s%s，本家得 %d 票"%[d.chief,"执政" if winner>=0 else "",votes[0]],events)


func decree(d: Dictionary, key: String) -> bool:
	return d.get("edict","")==key and w.today<d.get("end",0)


func works_price(d: Dictionary) -> int:
	return 11 if d.style=="civic" else 15


func yearly(d: Dictionary, at: String) -> void:
	var town: Dictionary = w.by_id[at]
	d.year = w.today+YEAR
	d.coffers += 5
	if town.occupier!="":
		return
	if d.style=="common":
		town.mood = minf(100,town.mood+2)
	elif d.style=="civic":
		town.prosper = minf(100,town.prosper+1)
		w.land.refresh(town)


func trade_effect(at: String, dest: String, days: int) -> Dictionary:
	var d: Dictionary = w.merchants.s.cities[at]
	var trade: bool = d.style=="caravan" and days>=30
	var coast: bool = d.style=="port" and w.by_id[at].coastal and w.by_id[dest].coastal
	var health := decree(d,"health")
	var fair := decree(d,"fair")
	return {"xp":int(d.style=="guild"),"capacity":int(coast),"freight":int(trade),"sales":int(fair),
		"power":5*int(trade)+4*int(coast)+3*int(fair)-5*int(health)}

func option(p: Person, kind: String, value: String) -> Dictionary:
	var g := w.merchants
	var d := home(p)
	if d.is_empty():
		return {}
	var at: String = g.shop(p).home
	var title := ""
	var effect := ""
	var price := 0
	var interest := 0
	var why := ""
	if kind=="style" and STYLE.has(value):
		title = STYLE[value][0]
		effect = STYLE[value][1]
		interest = int({"common":0,"civic":1,"guild":1,"caravan":2,"port":2}[value])
		price = 8
		if d.style==value:
			why = "已实行"
		elif value=="port" and not w.by_id[at].coastal:
			why = "本城不沿海"
	elif LAWS.has(kind) and LAWS[kind].has(value):
		title = LAWS[kind][value]
		effect = "从下次选举起调整任期" if kind=="years" else "下次议案起生效，当前仍需 %d 票"%d.need
		interest = 0 if int(value)<int(d[kind]) else 1
		if int(value)==int(d[kind]):
			why = "现行章程"
	elif kind=="act" and ACTIONS.has(value):
		title = ACTIONS[value]
		match value:
			"relief":
				effect = "本城民心加 12，掌控加 5"
				price = 7 if d.style=="common" else 10
			"health":
				effect = "一年内本城防疫加 15，商号争单减 5"
				price = 7
			"fair":
				effect = "一年内每笔回款加 1，争单加 3"
				interest = 2
				price = 9
		if w.today<d.next_edict:
			why = "一年内只能颁一道政令"
	elif kind in LEAGUE:
		var choice := g.pacts.option(p,kind,value)
		if choice.is_empty():
			return {}
		interest = 2
		title = choice.title
		effect = choice.effect
		price = choice.price
		why = choice.why
	else:
		return {}
	if why=="":
		if w.by_id[at].occupier!="":
			why = "本城被占"
		elif d.coffers<price:
			why = "公库不足"
	return {"kind":kind,"value":value,"title":title,"effect":effect,"price":price,"group":interest,"why":why}


func problem(p: Person, bill: Dictionary) -> String:
	var d := home(p)
	if d.is_empty() or not _free(p) or w.merchants.shop(p).robot:
		return "须由自由的成年东家提案"
	if not d.debate.is_empty():
		return "已有议案在表决"
	if w.today<d.next_bill:
		return GameDate.text(int(d.next_bill))+"再开议"
	if bill.is_empty() or bill.why!="":
		return bill.get("why","议案无效")
	return "须自付 2 金币" if p.gold<2 else ""


func propose(p: Person, kind: String, value: String) -> Dictionary:
	var d := home(p)
	var bill := option(p,kind,value)
	var why := problem(p,bill)
	if why!="":
		return Regencies.result(false,why)
	p.gold -= 2
	_open(d,bill,p.house)
	return Regencies.result(true,"已送交九席，"+GameDate.text(d.debate.due)+"表决")


func _open(d: Dictionary, bill: Dictionary, sponsor: String) -> void:
	# 本席可随时改票。外席已取得的承诺随家业保留，未承诺的继续看市情。
	bill.sponsor = sponsor
	bill.opened = w.today
	bill.due = w.today+90
	bill.need = int(d.need)
	bill.stance = sponsor==d.founder
	bill.fixed = {}
	d.debate = bill


func ballot(p: Person, bill: Dictionary) -> Dictionary:
	var g := w.merchants
	var f := g.shop(p)
	var d := home(p)
	var c: Dictionary = w.by_id[f.home]
	var basis := int(f.standing/10.0)+int(p.skill("diplomacy",w.today)/6.0)+2*int(f.office)
	var rows := []
	var yes := 0
	for i in SEATS.size():
		var interest: bool = i%3==bill.group
		var score := basis+int(interest)*5+int(d.coffers>=int(bill.price)+10)
		var reason: String = "重视"+GROUP[i%3]+"利益" if interest else "考虑开支和商誉"
		if bill.kind=="act" and bill.value=="health" and w.memory.affected(c.id):
			score += 4
			reason = "疫情正盛"
		if i%3==0 and c.mood<0 and bill.price>0 and bill.group!=0:
			score -= 3
			reason = "民心低落"
		var needed := 3+int(i/3.0)*2
		var support := score>=needed
		var promised: bool = bill.fixed.has(str(i))
		if i==0:
			support = bill.stance
			reason = "本家表决"
		elif promised:
			support = bill.fixed[str(i)]
			reason = "已承诺，不能再改"
		elif bill.sponsor!=p.house and i==1:
			support = true
			reason = "同行提案"
			promised = true
		yes += int(support)
		rows.append({"name":SEATS[i],"yes":support,"why":reason,"pledged":promised,"score":score,"need":needed})
	return {"yes":yes,"need":bill.need,"rows":rows}


func persuade(p: Person, index: int, opened: int, yes: bool) -> Dictionary:
	var d := home(p)
	if d.is_empty() or not _free(p) or index<0 or index>=SEATS.size():
		return Regencies.result(false,"无法出席")
	var x: Dictionary = d.debate
	if x.is_empty() or x.opened!=opened or w.today>=x.due:
		return Regencies.result(false,"议案已变")
	if index==0:
		x.stance = yes
		return Regencies.result(true,"本家改为"+("赞成" if yes else "反对"))
	var row: Dictionary = ballot(p,x).rows[index]
	if row.pledged or row.yes==yes or p.gold<3:
		return Regencies.result(false,"席位已表态或金币不足")
	p.gold -= 3
	x.fixed[str(index)] = yes
	return Regencies.result(true,SEATS[index]+"承诺"+("赞成" if yes else "反对"))


func _enact(p: Person, d: Dictionary, x: Dictionary) -> void:
	var g := w.merchants
	var c: Dictionary = w.by_id[g.shop(p).home]
	d.coffers -= int(x.price)
	if x.kind=="style":
		d.style = x.value
	elif LAWS.has(x.kind):
		d[x.kind] = int(x.value)
	elif x.kind=="act":
		d.next_edict = w.today+YEAR
		d.edict = x.value
		d.end = w.today+YEAR
		if x.value=="relief":
			c.mood = minf(100,c.mood+12)
			c.control = minf(100,c.control+5)
			w.land.refresh(c)
	else:
		g.pacts.enact(p,x)


func resolve(p: Person, events: Array) -> void:
	var d := home(p)
	var x: Dictionary = d.debate
	if x.is_empty() or w.today<x.due:
		return
	var vote := ballot(p,x)
	d.debate = {}
	d.next_bill = w.today+90
	d.ai_day = w.today+YEAR
	var check := option(p,x.kind,x.value)
	var result := "未通过"
	if vote.yes>=int(x.need):
		if check.is_empty() or check.why!="" or check.price!=x.price:
			result = "搁置，"+check.get("why","条件已变")
		else:
			_enact(p,d,x)
			result = "通过，支出 %d 公款"%x.price if x.price>0 else "通过"
	log_event(d,"%s得 %d 票，%s"%[x.title,vote.yes,result],events)


func auto_debate(p: Person, d: Dictionary, events: Array) -> void:
	if w.today<d.ai_day or w.today<d.next_bill or not d.debate.is_empty() or d.speaker=="" or d.speaker==p.house:
		return
	d.ai_day = w.today+YEAR
	var f := w.merchants.shop(p)
	var t: Dictionary = w.merchants.s.companies.get(d.speaker,{})
	if t.is_empty():
		return
	var at: String = f.home
	var key := "health" if w.memory.affected(at) else ("relief" if w.by_id[at].mood<0 else "fair")
	var bill := option(p,"act",key)
	if bill.why=="" and d.coffers>=int(bill.price)+6:
		_open(d,bill,d.speaker)
		log_event(d,"执政家族提议"+bill.title+"，可在议会投票",events)


func daily(events: Array) -> void:
	var g := w.merchants
	for d in g.s.cities.values():
		var f: Dictionary = g.s.companies.get(d.founder,{})
		if not f.get("petition",{}).is_empty():
			g.grants.resolve(f,events)
		if not f.is_empty() and d.term<=w.today and w.living.has(f.master):
			elect(w.living[f.master],f,events)
		if d.debate.is_empty() or d.debate.due>w.today:
			continue
		var p: Person = w.living.get(f.get("master",""))
		if p!=null:
			resolve(p,events)
	g.pacts.daily(events)
