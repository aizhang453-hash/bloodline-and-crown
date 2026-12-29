class_name Roaming
extends RefCounted
## 漫游。名胜随王国、会战改变。同一人同一地的每种见闻只记一次。
const CAPITAL := 1
const HOLY := 2
const FIELD := 4
const PEAK := 8
var journals := {}
const BATTLE_LOSS := 100
const HOLY_PIETY := 100
const SITE_XP := 100
const VISIT_YEARS := 2
const INSPECTIONS := [
	[10, 1, 10], [15, 1, 15], [20, 2, 20]
]  # 掌控、繁荣、民心

var w: World
var _sites := {}  # 一地可能有多处圣地，是否开放仍按当前年份判断
var battles := {}  # 地点 -> 首次大战日期
var welcome := {}  # 地点 -> 沿途施惠到哪天


func _init(world: World) -> void:
	w = world
	for site in Church.PLACES.values():
		if not _sites.has(site.county):
			_sites[site.county] = []
		_sites[site.county].append(site)


func sights(at: String) -> int:
	if at == "rome":
		return HOLY
	var c: Dictionary = w.by_id[at]
	var r: Dictionary = w.realms.get(c.holder, {})
	var flags := 0
	if r.get("capital", "") == at and (String(r.get("title", "")).ends_with("国王") or not r.get("kingdoms", []).is_empty() or r.get("empire", false)):
		flags |= CAPITAL
	for s in _sites.get(at, []):
		if w.church.site_open(s):
			flags |= HOLY
			break
	if c.terrain == "mountain":
		flags |= PEAK
	if battles.has(at):
		flags |= FIELD
	return flags


## 出发时只复核选中的目的地，不必再给全图名胜排一次序。
func can_visit(p: Person, at: String) -> bool:
	if not w.by_id.has(at) or w.by_id[at].occupier != "" or sights(at) == 0:
		return false
	var home := w.activities.home(p)
	return at != home and w.warfare.days_between(home, at) < INF


func destinations(p: Person) -> Array:
	var home := w.activities.home(p)
	var choices := []
	for c in w.counties:
		if c.id == home or c.occupier != "":
			continue
		var flags := sights(c.id)
		if flags == 0:
			continue
		var days := w.warfare.days_between(home, c.id)
		if days < INF:
			choices.append([c.id, days + (10000 if unseen(p, c.id, flags) == 0 else 0)])
	choices.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return choices.map(func(x: Array) -> String: return x[0])


static func unseen(p: Person, at: String, flags: int) -> int:
	return flags & ~int(p.visited.get(at, 0))


func icon_at(at: String) -> String:
	var flags := sights(at)
	if flags & FIELD:
		return "swords"
	if flags & HOLY:
		return "hammer" if at == "york" else "cross"
	return "mountain" if flags & PEAK else "crown"


func describe(p: Person, at: String) -> String:
	var flags := sights(at)
	var left := unseen(p, at, flags)
	var parts := []
	if flags & CAPITAL:
		parts.append("王都" + (" 漫游经验 +%d" % SITE_XP if left & CAPITAL else ""))
	if flags & HOLY:
		parts.append("圣地" + (" 虔诚 +%d" % HOLY_PIETY if left & HOLY else ""))
	if flags & FIELD:
		parts.append("古战场" + (" 军事经验 +%d" % [SITE_XP + int(p.mod("battle_xp"))] if left & FIELD else ""))
	if flags & PEAK:
		parts.append("山巅" + (" 漫游经验 +75" if left & PEAK else ""))
	if flags and not left:
		parts.append("去过了")
	return ", ".join(parts)


func visit(p: Person, at: String, day: int, events: Array) -> void:
	var home := w.activities.home(p)
	if at == home:
		return
	observe(p, at, day, events)
	var fresh := unseen(p, at, sights(at))
	p.visited[at] = int(p.visited.get(at, 0)) | fresh
	if at != "rome" and p.mod("road_mood") > 0:
		var c: Dictionary = w.by_id[at]
		if int(welcome.get(at, 0)) <= day:
			c.mood = minf(100, c.mood + p.mod("road_mood"))
		welcome[at] = day + VISIT_YEARS * GameDate.YEAR_DAYS
	if not fresh:
		return
	var place: String = "罗马" if at == "rome" else w.by_id[at].name
	var lines := []
	var count := 0
	if fresh & CAPITAL:
		count += 1
		w.lifestyle.add_xp(p, "wander", SITE_XP, day, events)
		lines.append("王都, 漫游经验 +%d" % SITE_XP)
	if fresh & HOLY:
		count += 1
		p.piety += HOLY_PIETY
		for site in _sites.get(at, []):
			if w.church.site_open(site):
				place = site.name
		lines.append("圣地, 虔诚 +%d" % HOLY_PIETY)
	if fresh & FIELD:
		count += 1
		var n := SITE_XP + int(p.mod("battle_xp"))
		w.lifestyle.add_xp(p, "martial", n, day, events)
		lines.append("%d 年的战场, 军事经验 +%d" % [GameDate.from_day(int(battles[at]))[0], n])
	if fresh & PEAK:
		count += 1
		w.lifestyle.add_xp(p,"wander",75,day,events)
		lines.append("登上山巅，漫游经验 +75")
	var fame := int(p.mod("sight_fame")) * count
	var calm := p.mod("sight_calm") * count
	if fame:
		p.prestige += fame
		lines.append("威望 +%d" % fame)
	if calm:
		var before := p.stress
		p.add_stress(-calm)
		lines.append("压力 -%.1f" % (before - p.stress))
	if p.mod("journal") > 0:
		w.lifestyle.add_xp(p, "wander", p.mod("journal") * count, day, events)
		lines.append("日志, 漫游经验 +%d" % int(p.mod("journal") * count))
	if p.mod("tales_xp") > 0:
		w.lifestyle.add_xp(p, "diplomacy", p.mod("tales_xp") * count, day, events)
		lines.append("外交经验 +%d" % int(p.mod("tales_xp") * count))
	if p.mod("carry_home") > 0 and w.by_id.has(home):
		w.by_id[home].prosper_xp += p.mod("carry_home") * count
	if p.id == w.player:
		events.append({"type": "sight", "day": day, "place": place, "lines": lines})


func inspect_places(p: Person) -> Array:
	var cs := w.counties_of(p.realm) if p.realm != "" else w.lands_of(p)
	var choices := []
	for c in cs:
		if c.occupier != "":
			continue
		var edge: bool = c.neighbors.any(func(n: String) -> bool: return w.by_id[n].holder != c.holder)
		choices.append([c.id, c.control - (10 if edge else 0)])
	choices.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return choices.map(func(x: Array) -> String: return x[0])


static func gains(p: Person, style: int) -> Array:
	var base: Array = INSPECTIONS[style]
	return [base[0] + int(p.mod("inspect_order")), base[1] + int(p.mod("inspect_prosper")), base[2] + int(p.mod("inspect_mood"))]


static func gain_text(values: Array) -> String:
	return "掌控 +%d, 繁荣 +%d, 民心 +%d" % values


func inspect(p: Person, a: Dictionary, day: int, events: Array, lines: Array) -> void:
	var c: Dictionary = w.by_id[a.place]
	var v := gains(p, int(a.style))
	var prev := [c.control, c.prosper, c.mood]
	c.control = minf(100, c.control + v[0])
	c.prosper = minf(100, c.prosper + v[1])
	c.mood = minf(100, c.mood + v[2])
	w.land.refresh(c)
	lines.append("%s%s" % [c.name, gain_text([c.control - prev[0], c.prosper - prev[1], c.mood - prev[2]])])
	var lord: Person = w.people.get(c.lord)
	if lord != null and lord != p:
		lord.remember(p.id, "亲自巡查", 10, day + 2 * GameDate.YEAR_DAYS, true)
	w.lifestyle.add_xp(p, "wander", 100, day, events)
	lines.append("漫游经验 +100")
	for kid in w.activities.here(a):
		if kid != p and not kid.adult(day) and not kid.feats.has("inspect"):
			kid.feats.inspect = 1
			kid.base_skills.stewardship = int(kid.base_skills.get("stewardship", 0)) + 1
			lines.append("%s学会了看账, 管理 +1" % kid.name)


static func peer(p: Person, day: int) -> bool:
	var age := p.age(day)
	return age >= 4 and age <= 13


func meet(all: Array, style: int, day: int, lines: Array) -> void:
	var amount := int(Activities.STYLES.peers[style][2])
	for p in all:
		for q in all:
			if p != q:
				p.remember(q.id, "儿时的玩伴", amount, day + 5 * GameDate.YEAR_DAYS, true)
	lines.append("一起玩了几天, 彼此好感 +%d" % amount)


const TALES := {
	"mountain":["雪线上的石堆","向导说，雾里辨不清归路，只能摸着石堆走。","添设路标","画下山脊"],
	"wetland":["浮桥断了两块板","卖盐的母女把盐袋搁在桥头，等人过来搭手。","出钱补桥","记下浅滩"],
	"forest":["榛树下的炭窑","窑工朝树皮敲了三下。林子深处也传来三声。","捎去粮食","学认暗号"],
	"plains":["落单的小马","驿道边有匹枣红小马，鞍囊里装着一只童鞋。","托人送还","抄下烙印"],
	"farmland":["水渠边的刻痕","农夫用木桩上的刻度，轮流给麦田放水。","添一架水车","拓下水尺"],
	"hills":["山坡上的钟声","老牧人听见山谷里响了两声，收杖往山下跑。","替他雇帮手","记下牧路"],
	"capital":["城门的秤","城门口争吵不休。同一袋谷子，城里比城外轻。","置办公秤","比较两地量制"],
	"field":["无人认领的盾牌","犁尖翻出半面盾牌，边沿还刻着一个名字。","请人埋葬遗物","拓下铭文"]
}


func journal(p: Person) -> Dictionary:
	if not journals.has(p.id):
		journals[p.id]={"pages":{},"volumes":[]}
	return journals[p.id]


func observe(p: Person, at: String, day: int, events: Array) -> void:
	if p.id!=w.player or not w.by_id.has(at):
		return
	var pages:Dictionary=journal(p).pages
	if pages.has(at):
		return
	var flags:=sights(at)
	var theme:String="field" if flags & FIELD else ("capital" if flags & CAPITAL else w.by_id[at].terrain)
	pages[at]={"date":day,"theme":theme,"answer":-1,"volume":0}
	events.append({"type":"ward_news","person":p.id,"text":w.by_id[at].name+"遇见「"+TALES[theme][0]+"」，可在漫游贵族中处理"})


func respond(ev: Array,p: Person,at: String,n: int) -> Dictionary:
	var page:Dictionary=journal(p).pages.get(at,{})
	if page.get("answer",0)!=-1 or n not in [0,1] or not p.alive:
		return {"ok":false,"text":"没有未决的见闻"}
	if n==0:
		if p.gold<4:
			return {"ok":false,"text":"需要 4 金币"}
		p.gold-=4
		var c:Dictionary=w.by_id[at]
		c.mood=minf(100,c.mood+8)
		p.prestige+=12
		var q:Person=w.living.get(c.lord)
		if q!=null and q!=p:
			q.remember(p.id,"沿途相助",10,w.today+2*GameDate.YEAR_DAYS,true)
	else:
		w.lifestyle.add_xp(p,"wander",60,w.today,ev)
	page.answer=n
	return {"ok":true,"text":w.by_id[at].name+"    "+TALES[page.theme][n+2]}


func unbound(p: Person) -> Array:
	var pages:Dictionary=journal(p).pages
	return pages.keys().filter(func(id:String)->bool:return pages[id].answer>=0 and not pages[id].volume)


func bind_book(p: Person) -> Dictionary:
	var ids:=unbound(p)
	if ids.size()<3 or not p.alive:
		return {"ok":false,"text":"要处理三处见闻"}
	var j:=journal(p)
	var name:String="《"+w.by_id[ids[0]].name+"道中记》"
	j.volumes.append({"name":name,"day":w.today,"places":ids})
	for id in ids:
		j.pages[id].volume=j.volumes.size()
	p.prestige+=ids.size()*12
	p.add_stress(-15)
	return {"ok":true,"text":name+"写成了"}
