extends RefCounted
## 奉旨之后，实际领命的人仍可以推辞。旧事和后续决定共用同一页编年史。
const O := preload("res://scripts/history_options.gd")


static func offer(w: World, e: Dictionary, index: int, p: Person, q: Person) -> String:
	var j:=w.orient.jp
	if e.id=="jp_wave" and index==1:
		var c: Dictionary=w.by_id[e.county]
		if j.secure(c.id) and int(c.get("relief_until",0))<=w.today:
			w.factions.relieve(c,Factions.RELIEF_MOOD,true,w.today)
			return "，受灾地十年减半征税"
		return ""
	var act:=""
	if e.id in ["jp_east","jp_hogen","rh_1167_heian","rh_1185_nagato"] and index==2 and q!=null:
		act="patrol"
		if e.id=="rh_1167_heian" and j.rule.requirements(q,"civil","")=="":
			act="civil"
	elif e.id=="rh_1221_sagami" and index==1:
		act="reclaim"
		q=j.throne()
	elif e.id=="jp_ako" and index==1:
		act="dismiss"
		q=j.throne()
	elif (e.id=="jp_gate" or e.id=="jp_hogen") and index==1:
		act="summon"
		q=j.throne()
	if act=="" or q==null:
		return ""
	O.queue(w,e,"japan",14,{"act":act,"person":q.id,"court":j.throne().id,"chief":j.s.get("civil",""),
		"general":j.s.bakufu.get("who",""),"source":p.id})
	return "，已请"+q.name+"另议后续处置"


static func convene(w: World, e: Dictionary, task: Dictionary, ev: Array) -> void:
	var j:=w.orient.jp
	var p: Person=w.living.get(task.person)
	if j.throne()==null or j.throne().id!=task.court or not j.able(p) or not j.secure(e.county):
		O.news(w,e,ev,"朝局已变，后议取消")
		return
	var action: String=task.act
	var label:=""
	var tip:=""
	var cost:=0
	var seat:=""
	var willing:=true
	match action:
		"patrol":
			var a:=j.houses.record(p)
			if not j.houses.eligible(p) or not w.is_landed(p) or not a.job.is_empty() or a.next>w.today:
				O.news(w,e,ev,"受命之家已有差事或失去封地")
				return
			for id in j.houses.seats(p):
				if j.secure(id) and (seat=="" or id==e.county):
					seat=id
			if seat=="":
				O.news(w,e,ev,"本家没有可以驻守的任所")
				return
			label="领兵巡守"+w.by_id[seat].name
			tip="自备 5 金币军粮，三个月后复核驻地和军功。"
			cost=5
		"civil":
			var why:=j.rule.requirements(p,"civil","")
			if why!="" or j.rule.judge_for("civil")==null:
				O.news(w,e,ev,"朝职已有安排，奏请搁置")
				return
			label="奏请辅政"
			tip="向掌任命权的人呈交奏书，须等对方裁决。"
		"reclaim":
			if j.general()==null or j.general().id!=task.general or j.s.right<65 or j.s.right<=j.s.bakufu.order:
				O.news(w,e,ev,"朝权不足以收兵，或幕府已换主")
				return
			label="收回兵权"
			tip="解散幕府，撤去幕职，各家仍保有领地。"
			willing=j.s.unrest>=40 or j.s.bakufu.order<35
		"dismiss":
			if j.premier()==null or j.premier().id!=task.chief or j.s.right<55:
				O.news(w,e,ev,"辅臣已换或朝权尚不足以罢免")
				return
			label="罢免"+j.premier().name
			tip="撤销辅政，朝权减 10，纷争加 8。"
			willing=p.opinion_of(j.premier()).total<0
		"summon":
			if int(j.s.restoration.get("next",0))>w.today:
				O.news(w,e,ev,"本年已经召集过诸家")
				return
			label="召集诸家议政"
			tip="花 12 金币重申朝廷任命权，一年内不能再召开。"
			cost=12
	e.result=e.choice
	e.choice=""
	e.scene="朝中旧议已送到"+p.name+"手中。"
	e.direct=true
	e.jp_actor=p.id
	e.emperor=task.court
	e.sender=task.source
	e.assignment=task
	e.seat=seat
	e.options=[]
	e.ai=action if willing and p.gold>=cost else "wait"
	O.add(e,"wait","暂缓办理","维持已有决定。")
	O.add(e,action,label,tip,cost)
	w.chronicle._dispatch(w,e,w.today,ev)


static func decide(w: World, e: Dictionary, key: String, p: Person, ev: Array) -> String:
	var j:=w.orient.jp
	var task: Dictionary=e.assignment
	if w.rules.timeline!="historical" or p.id!=task.person:
		return ""
	if key=="wait":
		return "暂缓办理"
	if j.throne()==null or j.throne().id!=task.court or not j.secure(e.county) or not j.able(p):
		return "朝局已变，后议取消"
	if key=="patrol":
		return j.houses.service(p,e.seat,"guard",ev).text
	if key=="civil":
		if j.rule.judge_for("civil")==null:
			return "无人能裁定奏请"
		return j.rule.request(p,p.id,"civil","",ev).text
	if key=="dismiss" and j.s.civil!=task.chief:
		return "辅臣已换，旧议作罢"
	if key=="reclaim" and j.s.bakufu.get("who","")!=task.general:
		return "将军已换，旧议作罢"
	var r:=j.rule.restoration(p,key,ev)
	return e.options[1].label if r.ok else r.text
