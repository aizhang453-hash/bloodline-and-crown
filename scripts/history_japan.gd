extends RefCounted
## 史实在年表里。局中采用当时的朝廷、武家和任所，不按史实授官、改朝或宣战。
const Actions:=preload("res://scripts/history_japan_actions.gd")
const Tasks:=preload("res://scripts/history_japan_tasks.gd")
const IDS := ["jp_gate","jp_wave","jp_ako","jp_east","rh_1086_heian","jp_hogen","rh_1167_heian","rh_1185_nagato",
	"rh_1192_sagami","rh_1221_sagami","rh_1232_sagami","rh_1333_sagami","jp_yoshino","rh_1338_heian","jp_iyo","rh_1392_heian","rh_1449_heian"]
# 本局标题、选择、金币、朝权、纷争、幕府威信、地方掌控、民心。花费另在事件窗口显示。
const TALES := {
	"jp_gate":["门楼火案的余波",["复核供词",4,6,-3,0,0,5],["依旧案结卷",0,-4,5,0,3,-2]],
	"jp_wave":["海水越堤",["开仓接济灾民",8,3,-5,0,2,10],["先清出驿道",0,0,2,0,8,-2]],
	"jp_ako":["诏书上的官名",["写明天皇裁决",0,10,5,0,0,0],["保留辅臣的裁量",0,-6,-5,0,2,2]],
	"jp_east":["关东的国府告急",["遣使减征安抚",8,6,-10,0,2,8],["请当地武家平乱",0,-6,-5,0,12,-3]],
	"rh_1086_heian":["一田两印",["请朝廷核验旧契",5,6,-4,0,2,4],["由庄主自行调解",0,-3,4,0,0,3],["交院厅核对租簿",4,-4,-6,0,4,5]],
	"jp_hogen":["宫门前的两封信",["护送使者议和",6,5,-10,0,3,4],["请武家入京护卫",0,-8,6,4,10,-4]],
	"rh_1167_heian":["内海的通行税",["统一渡口税则",5,5,-4,0,0,5],["交给武家护航",0,-5,4,4,8,0]],
	"rh_1185_nagato":["海峡两岸的旗帜",["让两家撤船",6,4,-10,-4,0,6],["资助一家的船队",0,-6,9,5,8,-4]],
	"rh_1192_sagami":["京中的军功状",["逐一查验功劳",0,8,3,-3,2,0],["替武家联名请功",0,-5,-3,7,3,2]],
	"rh_1221_sagami":["京都的讨幕宣旨",["支持朝廷收兵权",0,15,9,-18,-3,0],["替将军召集旧部",0,-10,6,15,5,-4],["居中劝和",8,3,-18,3,0,6]],
	"rh_1232_sagami":["御家人的田契",["立成文的裁断规矩",6,0,-12,12,5,4],["仍请京都复核",0,6,4,-5,0,0]],
	"rh_1333_sagami":["幕府危局",["奉还军符",0,13,6,-25,0,2],["筹粮守住本阵",10,-4,-6,20,12,-3]],
	"jp_yoshino":["山路上的粮车",["交给沿途村寺赈济",4,3,-4,0,3,6],["依京都旧额征粮",0,8,7,0,4,-6],["送粮到行朝",6,-4,5,0,-2,1]],
	"jp_iyo":["两封任状",["请幕府核验军功",3,0,-4,5,6,2],["暂缓奉命",0,2,3,-5,-4,4]],
	"rh_1338_heian":["将军的使节",["限定征发范围",0,8,-4,-6,0,4],["借给幕府人马",6,-4,-5,12,8,0]],
	"rh_1392_heian":["两派公卿的名册",["保留两派的官位",8,4,-18,4,0,6],["重新核定功次",0,10,5,-5,0,-3],["遣使议定传位",0,0,0,0,0,0]],
	"rh_1449_heian":["新将军的近臣",["由旧部共同议事",0,-4,-5,10,3,0],["请朝臣监理",0,8,4,-6,0,0]]
}


const LETTERS := {
	"jp_gate":"朱雀大路的灰已经扫尽。一个守门人的寡母拦下牛车，说儿子当夜守在另一道门。旧供词上的花押却是他的。\n重查就得传唤办案的公卿。若把旧案封存，谁来听这户人家申诉？",
	"jp_wave":"一只渔船搁在稻田中央，归来的村人只能靠山寺的存粮过活。仓里的米只够分给一批人。\n救急的米若先送去山寺，修路的民夫就得各自筹粮。",
	"jp_ako":"诏书在御前读了两遍，帘后一片沉默。辅臣的家人送回印箱，说没有明文，便不敢落印。\n明日有三份任命要发往地方，今夜必须定下用印之法。",
	"jp_east":"运往京城的绢帛还在河对岸。国司想凭减征的文书开道，庄主们却已备好弓马。\n若由庄主领兵，平乱的功劳自然也归了他们。",
	"rh_1086_heian":"佃户指着两张收据说，去年交过两次租，种子都卖掉了。两边的使者各执一词，谁也不肯先收起印箱。",
	"jp_hogen":"家里的兄弟一人侍奉一边。若各依主命出门，明早隔着宫墙对峙的便是自家人。\n年长的家臣请求先留两位使者共饮一盏茶。",
	"rh_1167_heian":"同一条船过了三座关卡，每处都要收钱。船主愿出一笔护送费，只求下次能凭同一块木牌通行。",
	"rh_1185_nagato":"潮水将转，海峡两岸同时点起烽火。两家的领航人都从这座渔村长大，一旦出船，村里的亲族便要各走一边。",
	"rh_1192_sagami":"一份战功状写了三十七个名字，末尾却只有一枚花押。两名御家人说，领兵的人把旁支的战功也记在了自己名下。\n这些功劳可以影响朝廷的态度，将军的任命仍须另行奏请。",
	"rh_1221_sagami":"使者把朝廷的宣旨放在将军的安堵状旁。一个许诺日后保全庄园，一个曾替家里保住田地。\n天亮前就要回信。此时表态会影响两边的威望，是否出兵另议。",
	"rh_1232_sagami":"一方持有旧主的亲笔书信，另一方拿出十年税簿。今日若按一纸旧信断案，明天恐怕还有十家要来翻案。",
	"rh_1333_sagami":"军粮只够十日，山口的守军已派人回家接走妻儿。京都的使者提出，只要归还军符，便承认诸家现有的庄田。",
	"jp_yoshino":"山脚有人递来半截竹符。车夫摸着空粮袋问，若两边都来催讨，明春拿什么做种？",
	"jp_iyo":"前线催人出发，奉行却查不到正式授职的记录。是先把军功文书递上去，还是等两家分出胜负？",
	"rh_1338_heian":"武家使者说山路难行，换马的期限还得延长。庄园的管事指着账簿说，再交出最后几匹马，春耕也得耽搁。",
	"rh_1392_heian":"两份名册上，同一个官位各写着一个名字。若不把俸禄和任期谈清楚，今日的和议恐怕撑不过下次任命。",
	"rh_1449_heian":"夜深后，近臣在灯下展开将军的第一份命令。印章还锁在箱中，钥匙却分别握在两个家族手里。"
}


static func candidate(w:World,at:String) -> Person:
	var j:=w.orient.jp
	var best:Person
	var score:=-1
	for h in j.s.houses:
		var q:=j.houses.head(h)
		if not j.houses.eligible(q) or not w.is_landed(q):
			continue
		var v:=int(j.houses.record(q).arms)+j.rule.men(q)/20+int(q.id==w.by_id[at].lord)*6
		if v>score:
			score=v
			best=q
	return best


static func condition(w:World,item:Dictionary,day:int) -> String:
	var j:=w.orient.jp
	if j.throne()==null or not j.province(item.places[0]):
		return "朝廷已不再管辖事发地"
	var b:Dictionary=j.s.bakufu
	var id:String=item.id
	if id=="rh_1086_heian" and j.insei.elder()==null and j.premier()==null:
		return "京中没有另一处签发文书的官署"
	if id in ["jp_gate","jp_ako"] and j.premier()==null:
		return "当时由天皇亲政，没有辅臣分权"
	if id=="jp_hogen" and j.s.unrest<25 and j.premier()==null:
		return "朝中没有足以引起宫争的分歧"
	if id=="rh_1185_nagato" and (j.s.blocs.size()<2 or j.s.unrest<30):
		return "尚无两支相争的武家同盟"
	if id in ["rh_1192_sagami","rh_1167_heian"] and j.general()==null:
		var q:=candidate(w,item.places[0])
		if q==null or j.houses.record(q).arms<2:
			return "尚无建立军功的地方武家"
	if id in ["rh_1221_sagami","rh_1232_sagami","rh_1333_sagami","rh_1338_heian","rh_1449_heian"] and j.general()==null:
		return "本局没有在任将军"
	if id=="rh_1232_sagami" and b.get("code",false):
		return "本局幕府已有式目，田契之争照章审理"
	if id=="rh_1221_sagami" and (j.s.right<45 or j.s.unrest<30):
		return "朝廷与幕府未到决裂的地步"
	if id=="rh_1333_sagami" and b.order>=40 and b.weak==0:
		return "幕府仍有诸家拥戴"
	if id=="jp_yoshino" and not j.dual.divided():
		return "本局没有另立的行朝"
	if id=="jp_iyo" and (j.general()==null or (not j.dual.divided() and j.board.book().is_empty())):
		return "伊予未遇相争的两方"
	if id=="rh_1392_heian" and not j.dual.divided() and j.dual.state().get("phase","")!="pact":
		return "没有仍在议和或等待践约的两朝"
	if id=="rh_1449_heian" and j.general().age(day)>25:
		return "在任将军已能独当一面"
	return ""


static func effect(t:Array,has_general:bool) -> String:
	var changes:PackedStringArray=[]
	for n in 5:
		var x:=int(t[n+2])
		if x and (n!=2 or has_general):
			changes.append(["朝权","纷争","幕威","掌控","民心"][n]+("%+d"%x))
	return "，".join(changes)


static func evaluate(w:World,item:Dictionary,day:int,_ev:Array,state:Dictionary) -> Dictionary:
	var j:=w.orient.jp
	var direct:=Actions.initiative(w,item)
	if not direct.is_empty():
		if direct.active and item.has("person"):
			w.chronicle._actor(w,item,w.by_id[item.places[0]],day)
		return direct
	var why:=condition(w,item,day)
	if why!="":
		return {"active":false,"result":why}
	var id:String=item.id
	var c:Dictionary=w.by_id[item.places[0]]
	var who:=w.chronicle._actor(w,item,c,day)
	var scene:String=item.scene
	if id=="jp_yoshino":
		scene+=" 行朝现驻"+w.by_id[j.dual.state().at].name+"。"
	if id=="rh_1338_heian" and not j.dual.divided():
		scene="京都与幕府各派使者来索取马匹。"
	if id=="rh_1392_heian":
		if j.dual.divided():
			scene="两朝还未谈拢，眼下不能另派使者。"
		else:
			scene="两朝已有传位之约，须另行核定功臣名册。"
	if id=="rh_1086_heian" and j.insei.elder()!=null:
		scene="京中来了两封催租文书，一封出自国司，一封盖着上皇"+j.insei.elder().name+"的院印。"
	if id=="rh_1221_sagami":
		scene="京都的使者抵达"+w.by_id[j.s.bakufu.at].name+"，请诸家交还兵权。"
	var target:Person
	if id in ["jp_east","jp_hogen","rh_1167_heian","rh_1185_nagato","rh_1192_sagami"]:
		target=candidate(w,c.id)
		if target==null:
			return {"active":false,"result":"没有当地武家可以出面"}
		scene+=" "+target.name+"愿领命。"
	if id=="jp_wave":
		c.prosper=maxf(0,c.prosper-8)
		c.mood=maxf(0,c.mood-8)
		w.land.refresh(c)
		j.change(0,6)
	if id=="jp_east":
		c.control=maxf(0,c.control-12)
		w.land.refresh(c)
		j.change(0,12)
	if id=="jp_hogen" and state.get("jp_east",-1)==1:
		scene+=" 关东平乱的旧例又被提起。"
	scene+="\n"+LETTERS[id]
	var a:Array=TALES[id]
	var options:=[]
	for i in range(1,a.size()):
		if id=="rh_1086_heian" and i==3 and not j.insei.presides():
			continue
		if id=="rh_1392_heian" and i==3:
			continue
		var t:Array=a[i]
		var tip:=effect(t,j.general()!=null)
		if id=="jp_wave" and i==1:
			tip+="，未减征的安定灾区十年少交一半税"
		if (id in ["jp_east","jp_hogen","rh_1167_heian","rh_1185_nagato"] and i==2) or (id in ["jp_gate","jp_ako","jp_hogen","rh_1221_sagami"] and i==1):
			tip+="，两周后由当事人另议是否执行"
		if id=="jp_yoshino" and i==3:
			tip+="，行朝库银加 6"
		if id=="rh_1232_sagami" and i==1:
			tip+="，将军采纳后不得推翻合议"
		if target!=null and i==2:
			tip+="，"+target.name+"家武功加 2"
		var cost:String="    %d 金币"%t[1] if t[1]>0 else ""
		options.append({"label":t[0]+cost,"gold":t[1],"tip":tip,"key":str(i)})
	var status:="朝权 %d，诸家纷争 %d"%[j.s.right,j.s.unrest]
	if j.general()!=null:
		status+="，将军"+j.general().name+"的幕府威信 %d"%j.s.bakufu.order
	return {"active":true,"japan":true,"title":a[0],"result":status,"scene":scene,"who":who.id if who!=null else "",
		"target":target.id if target!=null else "","options":options,"ai":"1" if j.s.unrest>=40 or id=="jp_wave" else "2",
		"court_id":j.dual.state().get("id",0) if id in ["jp_yoshino","rh_1392_heian"] else 0,
		"palace":j.insei.house().get("who","") if id=="rh_1086_heian" else "",
		"command":j.general().id if j.general()!=null else ""}


static func choose(w:World,e:Dictionary,key:String,p:Person,_day:int,ev:Array,state:Dictionary) -> String:
	var j:=w.orient.jp
	if e.choice!="" or not j.province(e.county) or not j.local(p):
		return ""
	if e.has("assignment"):
		return Tasks.decide(w,e,key,p,ev)
	if e.get("direct",false):
		return Actions.resolve(w,e,key,p,ev)
	var index:=int(key)
	var t:Array=TALES[e.id][index]
	var q:Person=w.living.get(e.target)
	if e.target!="" and index==2 and (not j.houses.eligible(q) or not w.is_landed(q)):
		return "撤回已无人能接的差事"
	if e.command!="" and e.command!=j.s.bakufu.get("who",""):
		return "搁置前任将军的旧议"
	if e.id=="rh_1086_heian" and index==3 and (not j.insei.presides() or e.get("palace","")!=j.insei.elder().id):
		return "院厅已无法受理，旧契暂存京都"
	if e.id=="rh_1232_sagami" and j.s.bakufu.get("code",false):
		return "依新颁的式目复核田契"
	if e.id=="rh_1392_heian" and index==3:
		if w.rules.timeline!="historical" or not j.dual.divided() or j.accord.line(j.throne(),j.dual.state().root).is_empty():
			return "暂缓议和，朝局已有变化"
		var reply:=j.accord.propose(p,e.get("court_id",0),"turn",ev)
		if reply.ok:
			state[e.id]=index-1
			return "遣使提议传位，等候对方答复"
		return "暂缓议和，朝局已有变化"
	if e.id=="jp_yoshino" and index==3:
		var a:=j.dual.state()
		if not j.dual.divided() or e.get("court_id",0)!=a.id:
			return "行朝已变，粮车折返"
		a.fund+=t[1]
		j.dual.bump()
	p.gold-=t[1]
	var c:Dictionary=w.by_id[e.county]
	c.control=clampf(c.control+t[5],0,100)
	c.mood=clampf(c.mood+t[6],0,100)
	w.land.refresh(c)
	j.change(t[2],t[3])
	if e.command!="":
		j.s.bakufu.order=clampi(j.s.bakufu.order+t[4],0,100)
	var outcome:=""
	if e.id=="rh_1232_sagami" and index==1 and j.general()!=null:
		var g:=j.general()
		if p==g or (g.id!=w.player and (j.board.member(p) or g.opinion_of(p).total>=10)):
			j.s.bakufu.code=true
			outcome="，将军颁行式目，评定不得独断"
		else:
			outcome="，将军未采纳，仍照旧例裁断"
	if q!=null and index==2:
		j.houses.record(q).arms+=2
		q.prestige+=20
		if q!=p:
			q.remember(p.id,"让本家领兵",20,w.today+3*GameDate.YEAR_DAYS)
	if p!=j.throne() and j.houses.eligible(p) and index==1:
		j.houses.record(p).court+=1
	outcome+=Tasks.offer(w,e,index,p,q)
	state[e.id]=index-1
	j.note(e.title+"，"+p.name+"选择"+t[0]+outcome,ev)
	return t[0]+"，"+effect(t,e.command!="")+outcome
