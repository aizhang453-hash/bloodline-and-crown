class_name Remembrance
extends RefCounted
## 家族纪事和各地疫年。
const Locations := preload("res://scripts/court_locations.gd")
var locations: Locations
const Epidemics := preload("res://scripts/epidemics.gd")
var plagues: Epidemics
const Health := preload("res://scripts/court_health.gd")
var health: Health
var w: World
var s:={"tales":{},"books":{},"rites":{},"sick":{},"aid":{},"safe":{},"next":0,"stones":{},"friends":{},
	"exposed":{}, "patients":{}, "shelter":{}, "journal":[], "moving":{},
	"charity":{}, "watches":{}, "regional":{}, "calamity":{}, "recent_local":{}}
const YEAR:=GameDate.YEAR_DAYS

func _init(world: World) -> void:
	w=world
	locations = Locations.new(w)
	health = Health.new(w)
	plagues = Epidemics.new(w)
	s.next=w.start_day+YEAR*3+int(w.name_seed%220)


func result(ok: bool,msg: String) -> Dictionary:
	return Regencies.result(ok,msg)


func subjects(p: Person) -> Array:
	var list: Array=[p]
	for id in [p.father,p.mother]:
		if w.people.has(id):
			list.append(w.people[id])
	for q: Person in w.people.values():
		if q.house!="" and q.house==p.house and not q.alive and not list.has(q) and q.death_day>0 and q.death_day>=w.today-10*YEAR:
			list.append(q)
	return list


func compose(p: Person,q: Person) -> Dictionary:
	var home:=w.east.capital(p)
	if p.house=="" or home=="" or s.tales.has(p.house) or p.gold<12 or not subjects(p).has(q):
		return result(false,"须有家族、领地和 12 金币，同家只写一卷")
	if s.books.get(p.house,[]).any(func(x: Dictionary)->bool:return x.hero==q.id):
		return result(false,"这个人的故事已成书")
	p.gold-=12
	var line:String=q.past[0].text if not q.past.is_empty() else ("在"+w.by_id[home].name+"治下的岁月" if q==p else w.house_name(q.house)+"的旧事")
	s.tales[p.house]={"hero":q.id,"title":q.name+"传","story":line,"start":w.today,"heard":[home],"due":w.today+90,"scribe":false,"owner":p.id}
	return result(true,"从"+w.by_id[home].name+"开始传颂")


func commission(p: Person) -> Dictionary:
	var t:Dictionary=s.tales.get(p.house,{})
	if t.is_empty() or t.scribe or p.gold<10:
		return result(false,"本卷只需一位书记官")
	p.gold-=10
	t.scribe=true
	t.due=mini(t.due,w.today+35)
	return result(true,"已请书记官整理抄本")


func publish(p: Person) -> Dictionary:
	var t:Dictionary=s.tales.get(p.house,{})
	if t.is_empty() or t.heard.size()<3:
		return result(false,"传到三地后可成书")
	var grade:=mini(3,int(t.heard.size()/3))
	t.grade=grade
	t.finished=w.today
	if not s.books.has(p.house):
		s.books[p.house]=[]
	s.books[p.house].push_front(t)
	s.tales.erase(p.house)
	p.prestige+=grade*40
	var key:=w.dynasties.dyn_of(p.house)
	if w.dynasties.all.has(key):
		w.dynasties.all[key].renown+=grade*20
	w.bonds.note(p,w.people[t.hero],"book","传记成书    "+t.title,w.today)
	return result(true,"传记成书，威望 +%d，王朝名望 +%d"%[grade*40,grade*20])


func monument(p: Person) -> Dictionary:
	var home:=w.east.capital(p)
	var books:Array=s.books.get(p.house,[])
	if home=="" or s.stones.has(home) or p.gold<30 or not books.any(func(t:Dictionary)->bool:return t.grade>=2):
		return result(false,"需要二级传记与 30 金币")
	p.gold-=30
	s.stones[home]=p.house
	w.by_id[home].prosper=minf(100,w.by_id[home].prosper+8)
	w.land.refresh(w.by_id[home])
	return result(true,"家族碑廊建成，每年获得 5 威望")


func can_mourn(p: Person, q: Person) -> bool:
	if p == null or not p.alive or q == null or q.alive or q.death_day <= 0 or q.death_day > w.today:
		return false
	if w.today - q.death_day > 2 * YEAR or s.rites.has(q.id):
		return false
	var old: Dictionary = s.friends.get(q.id, {})
	return (q.house != "" and p.house == q.house) or p.id in [q.father,q.mother,q.spouse,q.best_friend] \
		or q.id in [p.mother,p.father,p.spouse,p.best_friend] or p.id in [old.get("who",""), old.get("owner","")]


func mourners(p: Person) -> Array:
	return w.people.values().filter(func(q: Person) -> bool: return not q.alive and can_mourn(p,q))


func funeral(p: Person,q: Person,public: bool) -> Dictionary:
	if not can_mourn(p,q) or (public and p.gold<15):
		return result(false,"已经安葬、时间已过或费用不足")
	if public:
		p.gold-=15
		p.piety+=30
		for v:Person in w.vassals_of(p):
			v.remember(p.id,"一同追思",10,w.today+3*YEAR,true)
	var text:="为"+q.name+("举行公开葬礼" if public else "举行家人告别礼")
	s.rites[q.id]=[w.today,p.id,text]
	w.bonds.note(p,q,"funeral",text,w.today)
	p.add_stress(-25 if public else -10)
	var kept: Dictionary = s.friends.get(q.id, {})
	if kept.get("owner","") == p.id:
		if w.living.has(kept.who):
			kept.stage = "waiting"
			w.bonds.note(p, w.people[kept.who], "farewell", "送别%s时，听到了故交的往事" % q.name, w.today)
		else:
			kept.stage = "gone"
			kept.reply = "故交也已离世，家中只留下旧日的记载。"
	return result(true,text)


func strike(id: String,level:=2,already:=false,disease:="时疫",severe:=false,day:=-1,tier:=-1,district:=false) -> void:
	plagues.begin(id,level,already,disease,severe,w.today if day<0 else day,tier,district)


func affected(id: String) -> bool:
	return w.by_id.has(id) and int(s.sick.get(id, {}).get("end",0)) > w.today


func aid_problem(p: Person, id: String) -> String:
	if not affected(id):
		return "当地疫情已过"
	if s.aid.has(id):
		return "已开仓赈济"
	if p == null or not p.alive or p.prisoner_of != "":
		return "无法调拨粮食"
	var c: Dictionary = w.by_id[id]
	if c.lord != p.id and (p.realm == "" or c.holder != p.realm):
		return "不在治下"
	if p.gold < 7:
		return "需要 7 金币"
	return ""


func relief(p: Person,id: String) -> Dictionary:
	var why := aid_problem(p, id)
	if why != "":
		return result(false, why)
	var c:Dictionary=w.by_id[id]
	p.gold-=7
	c.mood=minf(100,c.mood+10)
	c.prosper=minf(100,c.prosper+2)
	s.aid[id]=true
	s.sick[id].end=mini(s.sick[id].end,w.today+45)
	w.land.refresh(c)
	if p == w.me():
		health.record(c.name + "开仓赈济，花 7 金币",p.id,id)
	return result(true,"已开仓救济，民心 +10，繁荣 +2")


func monthly(ev: Array) -> void:
	for t in s.tales.values():
		if w.today<t.due or t.heard.size()>=9:
			continue
		var heard:Array=t.heard
		var pool:=[]
		for id in heard:
			for n in w.by_id[id].neighbors:
				if not heard.has(n) and not pool.has(n):
					pool.append(n)
		if pool.is_empty():
			for id in heard:
				for edge in w.warfare._graph[id]:
					if not heard.has(edge[0]):
						pool.append(edge[0])
		if not pool.is_empty():
			heard.append(pool.front())
		t.due=w.today+(35 if t.scribe else 90)
	health._clear(ev)
	plagues.monthly(ev)
	for id in s.sick.keys():
		plagues.expand(id)
	if GameDate.from_day(w.today)[1]==1:
		for id in s.stones:
			w.people[w.by_id[id].lord].prestige+=5
	if w.me()!=null:
		for id in s.sick:
			if not s.aid.has(id) and (w.by_id[id].lord==w.player or w.by_id[id].holder==w.me().realm) and not s.sick[id].has("reported"):
				ev.append({"type":"ward_news","person":w.player,"text":w.by_id[id].name+"闹疫，王朝纪事可赈济"})
				s.sick[id].reported=true


## 送别与拜师分开记账。这里只存人物编号、当时的缘由和答复，不存人物引用。
func keep_friend(dead: Person, heir: Person, friend: Person, cause: String, since: int) -> void:
	if s.friends.has(dead.id):
		return
	var owner := ""
	if heir != null and heir.alive and heir != friend and friend.house != dead.house and friend.house != "":
		owner = heir.id
	s.friends[dead.id] = {"owner":owner, "who":friend.id, "cause":cause, "since":since, "stage":"before", "reply":""}


const LETTER_ORIGINS := {
	"spouse":"为披肩画下两家的纹样", "home":"回到老屋前，一起种了棵树",
	"boundary":"趁春耕前一道丈量田界", "ledger":"一起核清了那本缺了收据的账",
	"guest":"在大雨里一起安顿旅人", "verse":"为一首故乡歌谣往返通信",
	"return":"因修桥时遗落的一枚银扣结识", "gift":"互赠礼物，结成朋友",
	"freed":"因一纸释放令有了交情"
}


func account(dead: String) -> String:
	var x: Dictionary = s.friends.get(dead, {})
	if x.is_empty() or not w.people.has(dead) or not w.people.has(x.who):
		return ""
	var a: Person = w.people[dead]
	var b: Person = w.people[x.who]
	if x.cause == "":
		return "%s和%s曾是挚友，家中没有留下他们初识的记载。" % [a.name,b.name]
	var when := "%d 年，" % GameDate.from_day(int(x.since))[0] if int(x.since) >= 0 else ""
	var cause := String(x.cause).trim_suffix("。")
	# 有些旧信只留下题名，讲述时还原当时双方所做的事。
	for key in LETTER_ORIGINS:
		var title: String = Bonds.TITLES[key]
		if cause == title or cause.begins_with(title+"。"):
			cause = LETTER_ORIGINS[key] + cause.substr(title.length())
			break
	return "%s%s和%s%s。" % [when,a.name,b.name,cause]


func pupils(p: Person) -> Array:
	# 人质由寄居地负责。已分家或另有宫廷的孩子不能由本家替他换老师。
	return w.wards.children(p).filter(func(q: Person) -> bool:
		return q.hostage_of == "" and w.is_player_court(q) and q.age(w.today) >= 6)


func _realm(p: Person) -> String:
	if w.realm_of_person(p) == "" and p.court != "":
		var owner := w.council.owner_of(p.court)
		if owner != null and owner.alive:
			return w.home_realm(owner)
	return w.home_realm(p)


func lesson_problem(p: Person, dead: String, child: Person) -> String:
	var x: Dictionary = s.friends.get(dead, {})
	if p == null or not p.alive or p.id != w.player or x.get("owner","") != p.id or x.stage not in ["waiting", "keep"]:
		return "这封拜帖已不再适用"
	var friend: Person = w.living.get(x.who)
	if friend == null:
		return "故交已经离世"
	if child == null or not child.alive or child.age(w.today) < 6 or child.adult(w.today):
		return "孩子须满 6 岁且未满 16 岁"
	if child.hostage_of != "":
		return "寄居中的孩子由当地安排老师"
	if not w.is_player_court(child) or not w.wards.cares_for(p,child):
		return "孩子已不归你教养"
	if child.guardian == friend.id:
		return "已经跟随这位老师学习"
	if not friend.adult(w.today) or friend.hostage_of != "" or friend == child:
		return "故交目前不能授课"
	if p.prisoner_of != "" or friend.prisoner_of != "" or child.prisoner_of != "":
		return "有人被囚，暂时无法拜师"
	if not child.journey.is_empty() or not friend.journey.is_empty():
		return "师生有人在旅途上，归来后再请"
	if w.wards_of(friend) >= World.MAX_WARDS:
		return "老师已经带满三名学生"
	var home := _realm(p)
	var away := _realm(friend)
	if w.warfare.hostile(p.id,friend.id) or (w.realms.has(home) and w.realms.has(away) and w.warfare.hostile(w.ruler(home).id,w.ruler(away).id)):
		return "双方仍在交战"
	return ""


func answer(p: Person, dead: String, key: String, child_id := "") -> Dictionary:
	var x: Dictionary = s.friends.get(dead, {})
	if p == null or not p.alive or p.id != w.player or x.get("owner","") != p.id or not s.rites.has(dead):
		return result(false,"这不是你的邀约")
	if x.stage != "waiting" and not (x.stage == "keep" and key == "teach"):
		return result(false,"此事已经答复过了")
	var friend: Person = w.living.get(x.who)
	if friend == null:
		x.stage = "gone"
		x.reply = "故交已经离世。"
		return result(false,x.reply)
	match key:
		"keep":
			x.stage = "keep"
			x.reply = "与%s保持书信往来，日后仍可请教。" % friend.name
			friend.remember(p.id,"葬礼后仍有书信往来",5,w.today+3*YEAR,true)
			w.bonds.pair(p, friend, "correspond", "送别%s后开始通信" % w.people[dead].name,w.today)
		"leave":
			x.stage = "leave"
			x.reply = "谢过%s，未再相邀。" % friend.name
			w.bonds.note(p,friend,"farewell",x.reply,w.today)
		"teach":
			var child: Person = w.living.get(child_id)
			var why := lesson_problem(p,dead,child)
			if why != "":
				return result(false,why)
			# 先问故交，愿意收徒才替换原老师。重读存档不重掷结果。
			if p.rivals.has(friend.id) or friend.rivals.has(p.id) or friend.rivals.has(child.id) or friend.opinion_of(p).total < -20:
				x.stage = "refused"
				x.reply = "%s婉拒了拜帖，%s的课业照旧。" % [friend.name,child.name]
				w.bonds.note(p,friend,"decline",x.reply,w.today)
			else:
				child.guardian = friend.id
				x.stage = "taught"
				x.reply = "%s拜%s为师。" % [child.name,friend.name]
				w.bonds.pair(child,friend,"mentor","经%s的旧交相引，%s拜%s为师" % [w.people[dead].name, child.name,friend.name],w.today)
				if child != p:
					w.bonds.note(p,friend,"mentor",x.reply,w.today)
			x.child = child.id
		_:
			return result(false,"没有这项决定")
	x.answered = w.today
	return result(true,x.reply)


func _tell(_ctx: Dictionary, text: String) -> String:
	return text


func _respond(ctx: Dictionary, key: String) -> String:
	var x: Dictionary = s.friends.get(ctx.dead,{})
	if ctx.me != w.me() or x.get("owner","") != w.player or x.get("stage","") != "waiting":
		return "这封信已不需你答复"
	if key == "pick" and w.living.has(x.who):
		ctx.events.append({"type":"choose_pupil","dead":ctx.dead})
		return ""
	var r := answer(ctx.me,ctx.dead,key,ctx.me.id if key == "teach" else "")
	if not r.ok and s.friends[ctx.dead].stage == "waiting":
		ctx.events.append({"type":"choose_pupil","dead":ctx.dead})
	return r.text


func _option(key: String, title: String, tip: String) -> Dictionary:
	return {"label":title, "tip":_tell.bind(tip), "do":_respond.bind(key)}


func story(dead: String) -> Dictionary:
	var x: Dictionary = s.friends.get(dead, {})
	if x.get("stage","") != "waiting" or x.owner != w.player or not w.living.has(w.player) or not w.living.has(x.who):
		return {}
	var p := w.me()
	var friend: Person = w.people[x.who]
	var name: String = w.people[dead].name
	var past := account(dead)
	var words := "给老友写信时，我从不打草稿。给你的这一封，我写了三遍。"
	if "修桥" in past:
		words = "昨天我又过了那座桥。走到桥心，才想起往后只能一个人走了。"
	elif "儿时相伴" in past:
		words = "我们小时候总在溪边放木船。那条溪还在。"
	elif "歌谣" in past:
		words = "那首歌的最后一句，我终于知道该怎么唱了。"
	var text := "送别%s时，你收到一封署名%s的信。\n%s\n\n「%s」" % [name,friend.name,past,words]
	var options := [_option("keep","回一封信，日后再请教","对方好感三年内提高 5 点，日后可在葬礼记录里递上拜帖。")]
	var why := lesson_problem(p,dead,p)
	if why == "" and p.guardian == "":
		options.append(_option("teach","请这位长辈教导我","对方可以拒绝，婉拒不会结仇。"))
	elif not pupils(p).is_empty():
		options.append(_option("pick","挑选学生，商量拜师","查看可以拜师的孩子和现任老师，递帖前可以再考虑。"))
	options.append(_option("leave","只行谢礼，保持距离","不再递拜帖，已有关系保持不变。"))
	return {"id":"funeral_friend", "title":"故人留下的交情", "text":text, "face":friend.id, "history":"",
		"options":options, "ctx":{"w":w,"me":p,"day":w.today,"dead":dead,"farewell":true,"events":[]}}
