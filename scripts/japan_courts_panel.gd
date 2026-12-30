extends RefCounted
## 与院政共用朝廷页，保持原九个分页和旧存档中的位置。
const Japan:=preload("res://scripts/japan.gd")
const Courts:=preload("res://scripts/japan_courts.gd")
const Accord:=preload("res://scripts/japan_accord.gd")
var b:RefCounted
var j:Japan
var d:Courts
var t:Accord
var a:Dictionary
var w:World
var p:Person
var k:Person
var r:Person
var win:Dictionary


func _init(view:RefCounted) -> void:
	b=view
	j=b.j
	d=j.dual
	t=j.accord
	a=d.state()
	w=j.w
	p=b.p
	k=b.k
	r=d.rival()
	win=b.win


func entry() -> void:
	var tip:="查看皇统与拥立条件"
	if d.opened():
		tip=d.PHASE[a.phase]+"    京都 %d    行朝 %d"%[d.strength("city"),d.strength("hill")]
		if not a.offer.is_empty():
			tip=t.TERMS[a.offer.term]+"    "+GameDate.text(a.offer.due)+"前答复"
		elif a.letters.has(p.house):
			tip=d.SIDES[a.letters[p.house].side]+"遣使请本家表态"
	elif not a.is_empty():
		tip=d.PHASE[a.phase]+"    "+("查看皇嗣与约定" if a.phase=="pact" else "查阅和议与后续")
	go("两朝议事","crown",tip,"courts")


func go(title:String,icon:String,hint:String,page:String) -> void:
	b.nav(title,icon,hint,0,page)


func act(key:String,title:String,hint:String,icon:="quill",ref:="") -> void:
	b.act(title,icon,hint,d.problem(p,key,ref),d.act,[p,a.id,key,ref])


func show(kind:String,id:String) -> void:
	if kind=="assembly" and not d.opened() and a.get("phase","")!="pact":
		assembly(id)
	elif d.opened() and r!=null:
		match kind:
			"oaths":oaths()
			"envoys":envoys(id)
			"remove_seat":move_to()
			"terms":terms()
			_:contest()
	elif a.get("phase","")=="pact":
		pledge()
	else:
		waiting()


func waiting() -> void:
	win.summary="朝权 %d    纷争 %d    "%[j.s.right,j.s.unrest]+("尚无对立朝廷" if a.is_empty() else d.PHASE[a.phase])
	if not a.is_empty():
		b.note("前议","book",a.last)
		if d.return_right():
			b.note("重举旗号","banner",GameDate.text(a.until)+"前，原拥立诸家可再奉该支皇嗣")
	var pool:=d.choices()
	var next:=j.insei.heir(k)
	b.note("京都    "+k.name,"crown","在位天皇    现定继承人"+(next.name if next!=null else "未定"),k)
	if d.lord(p):
		var why:=d.gate(p)
		if why=="" and not pool.is_empty():
			go("商议拥立","banner","花 40 威望和 12 金币，先选皇族，再定驻地","assembly")
		else:
			b.note("拥立条件","banner",why if why!="" else "尚无合资格且愿意另立朝廷的成年皇族")
	b.note("谁能出面","book","有地家主须遇纷争达 40 或朝权不高于 25，失信后旧部可提前举事")
	b.note("皇族人选    %d 人"%pool.size(),"quill","须为在京或闲居的本家成年皇族，与居首皇嗣分属两支")
	for q:Person in pool:
		b.note(q.name,"crown","%d 岁    威望 %d"%[q.age(w.today),q.prestige],q)
	go("回到朝廷","book","处理任命与院政","")


func assembly(uid:String) -> void:
	win.summary="发檄文须有 40 威望和 12 金币    半年内须有两家响应"
	go("返回两朝议事","book","查看本局形势","courts")
	var pool:=d.choices()
	var why:=d.gate(p)
	if why!="" or pool.is_empty():
		b.note("暂不能拥立","quill",why if why!="" else "人选已变")
		return
	var q:Person=w.living.get(uid)
	if q not in pool:
		for m:Person in pool:
			go("奉"+m.name+"为主","crown","%d 岁    威望 %d    选取驻地"%[m.age(w.today),m.prestige],"assembly:"+m.id)
		return
	for at in d.seats(p):
		b.act("在"+w.by_id[at].name+"发檄文","banner","拥立"+q.name+"，不转让领地。所筹银钱归行朝","",d.raise_flag,[p,a.get("id",0),uid,at])


func contest() -> void:
	var voice:=d.speaker(p)
	var side:=d.side_of(p.house)
	win.summary="京都 %d    行朝 %d    库银 %d    "%[d.strength("city"),d.strength("hill"),a.fund]+d.PHASE[a.phase]
	b.note("京都    "+k.name,"crown","拥立 %d 家    朝权 %d    纷争 %d"%[d.members("city").size(),j.s.right,j.s.unrest],k)
	var at:String=w.by_id[a.at].name
	var condition:=GameDate.text(a.pay)+"付俸 4 金币" if d.divided() else GameDate.text(a.due)+"前须有两家支持"
	b.note(at+"    "+r.name,"throne","拥立 %d 家    "%d.members("hill").size()+condition,r)
	if a.letters.has(p.house):
		win.summary="京都 %d    行朝 %d    "%[d.strength("city"),d.strength("hill")]+d.SIDES[a.letters[p.house].side]+"遣使争取本家"
	if a.weak>0:
		b.note("行朝危急","banner",GameDate.text(a.weak)+"前须有两家拥立和安定驻地")
	if a.decree>0:
		b.note("招抚诏已下","quill",GameDate.text(a.decree)+"京都仍领先 15 则行朝散去")
	if p==r and not a.accepted:
		act("accept","接受拥立","诸家齐备后设行朝","crown")
		act("refuse","谢绝拥立","撤下檄文，终止争端")
	if d.divided() and not a.offer.is_empty():
		go("使者求见","quill",t.TERMS[a.offer.term]+"    "+GameDate.text(a.offer.due)+"前答复","terms")
	if d.lord(p):
		var until:int=a.sides.get(p.house,{}).get("until",0)
		var why:="本家须等到"+GameDate.text(until) if until>w.today else ""
		if why!="":
			b.note("本家    "+d.SIDES[side],"banner",why+"方可改意")
		else:
			for key in ["city","hill",""]:
				if key==side:
					continue
				var desc:="一年内不能改意" if side=="" else "花 15 威望，得罪原主，一年内不能改意"
				var no:="奉诏期间不能另投行朝" if key=="hill" and j.s.edicts.get(p.house,0)>w.today else ""
				b.act("支持"+d.SIDES[key] if key!="" else "退回观望","banner",desc,no,d.change_side,[p,a.id,key])
		if side!="":
			act("aid","接济"+d.SIDES[side],"付 6 金币，家族影响加 2，每年一次","coins")
	if voice!="" and (voice!="hill" or a.accepted):
		if d.divided() and a.offer.is_empty():
			go("遣使议和","quill","可议传位或付归京费，须经对方同意","terms")
		go("派使争取诸家","quill","每次花 3 金币，请尚未表态的家主支持","envoys:invite")
		if d.divided():
			go("发给感状与赏钱","coins","酬谢拥立满九十天的家族","envoys:reward")
		if voice=="hill":
			go("迁移行朝","banner","花 3 金币，改驻支持者的安定领地","remove_seat")
			act("withdraw","撤去行朝","撤下檄文，保留各家现有领地")
		elif d.divided():
			act("decree","下诏招抚","花 12 金币与 40 威望，半年后须仍领先 15","banner")
	go("诸家立场","book","查看各家拥立、领地与兵势","oaths")
	go("回到朝廷","crown","查阅朝职和奏请","")


func oaths() -> void:
	win.summary="行朝辖地暂缓京都的新任命    现任官员照旧"
	go("返回两朝议事","quill","查看两朝与和议","courts")
	for h in j.s.houses:
		var m:=j.houses.head(h)
		if not d.lord(m):
			continue
		var side:=d.side_of(h)
		var tail:="    已酬功" if a.grants.has(h) else ""
		b.note(m.name+"    "+d.SIDES[side],"banner","领地 %d    兵力 %d    声援 %d"%[w.lands_of(m).size(),w.warfare.headcount(m),d.weight(m)]+tail,m)


func envoys(key:String) -> void:
	win.summary="每家可受赏一次" if key=="reward" else "两次派使相隔 60 天    各家自行决定"
	go("返回两朝议事","quill","查看诸家立场","courts")
	for h in j.s.houses:
		var m:=j.houses.head(h)
		if not d.lord(m):
			continue
		if key=="reward" and d.side_of(h)==d.speaker(p) and d.side_of(h)!="":
			act(key,"酬谢"+m.name,"赏 6 金币、15 威望，家族影响加 4","coins",h)
		elif key=="invite" and d.side_of(h)=="":
			act(key,"争取"+m.name,w.house_name(h)+"    声援 %d    派使花 3 金币"%d.weight(m),"quill",h)
	if b.rows.size()==1:
		b.note("没有合适的人选","book","可在诸家立场中查看")


func move_to() -> void:
	win.summary="迁驻只动用库银，不改领地归属"
	go("返回两朝议事","quill","留在原处","courts")
	for m:Person in d.members("hill"):
		for at in d.seats(m):
			if at!=a.at:
				act("move","迁往"+w.by_id[at].name,"由"+m.name+"接纳，花 3 金币","banner",at)
	if b.rows.size()==1:
		b.note("暂无去处","book","须先争取握有安定领地的家族支持")


func terms() -> void:
	win.summary="京都 %d    行朝 %d    京都家财 %d"%[d.strength("city"),d.strength("hill"),int(k.gold)]
	go("返回两朝议事","quill","不改变现有条款","courts")
	var notes:={"turn":"合一后，京都须另立该支皇嗣。失信可再起","pension":"京都付 16 金币，行朝归京，原顺位照旧"}
	if a.offer.is_empty():
		for key in t.TERMS:
			b.act(t.TERMS[key],"quill",notes[key],t.proposal_problem(p,key),t.propose,[p,a.id,key])
		b.note("议和之后","book","行朝交还神器，余银归行朝皇族，京都恢复任命")
		return
	var offer:Dictionary=a.offer
	b.note(d.SIDES[offer.side]+"提议"+t.TERMS[offer.term],"book",notes[offer.term])
	if d.speaker(p)==d.opposite(offer.side):
		var why:="京都已付不起归京费" if offer.term=="pension" and k.gold<16 else ""
		b.act("签下和议","quill","撤去行朝，交还神器，原有领地照旧",why,t.settle,[p,a.id,true])
		b.act("拒绝和议","banner","双方各守驻地，三个月后可再谈","",t.settle,[p,a.id,false])
	b.note("使者回程","book",GameDate.text(offer.due)+"前须由对方答复")


func pledge() -> void:
	var next:=j.insei.heir(k)
	var ordered:=t.ordinary(k)
	var pool:=t.line(k,a.root)
	win.summary="两朝合一    "+("已立皇嗣" if a.named!="" and w.living.get(a.named) in pool else "尚未依约立嗣")
	b.note("交接预览","crown","原顺位居首    "+(ordered[0].name if not ordered.is_empty() else "未定")+"    现由"+(next.name+"接位" if next!=null else "朝中另议"),next)
	b.note("传位之约","book","立约后仍须正式改立。到交接时，若另一支有人却未接位，视为失信")
	if p==k:
		for m:Person in pool:
			if m.id==a.named:
				b.note("已立    "+m.name,"crown","交接时仍须合资格",m)
			else:
				b.act("立"+m.name+"为皇嗣","crown","%d 岁    正式立嗣将改变下次皇位交接"%m.age(w.today),"",t.name_heir,[p,a.id,m.id])
		b.act("明令废约","banner","威望减 50，朝权减 16，纷争加 24。旧部十年内可再起","",t.name_heir,[p,a.id,""])
	else:
		for m:Person in pool:
			b.note(m.name+"    "+("已获册立" if a.named==m.id else "可立为嗣"),"quill","由在位朝廷决定是否改立",m)
	go("回到朝廷","book","查看让位与院政","")
