extends TestCase
const YEAR:=GameDate.YEAR_DAYS
var w:World
var p:Person
var q:Person
var z:Person
var b:Dictionary


func before_each() -> void:
	w=World.load_867(7,{"wars":"off"},false,RegionAtlas.CURRENT)
	var j:=w.orient.jp
	p=w.living[w.by_id.sagami.lord]
	q=w.living[w.by_id.izu.lord]
	z=w.living[w.by_id.kazusa.lord]
	w.player=p.id
	for who:Person in [p,q,z]:
		who.prestige=300
		who.gold=100
		who.remember(p.id,"同盟",90,w.today+5*YEAR)
	check(j.houses.invite(p,q.id,false,[]).ok)
	check(j.houses.invite(p,z.id,false,[]).ok)
	j.rule.install(p,"sagami",[])
	b=j.s.bakufu


func seated() -> Dictionary:
	var j:=w.orient.jp
	check(j.board.appoint(p,q.id,[]).ok)
	eq(w.title_of(q),"幕府执权")
	return j.board.book()


func test_human_answer_and_impeachment() -> void:
	var j:=w.orient.jp
	var u:=j.board
	w.player=q.id
	var cash:=p.prestige
	check(u.appoint(p,q.id,[]).ok)
	eq(u.chief(),null)
	check(u.reply(q,b.offer.id,false,[]).ok)
	eq(p.prestige,cash)
	w.today+=181
	check(u.appoint(p,q.id,[]).ok)
	check(u.reply(q,b.offer.id,true,[]).ok)
	eq(u.chief(),q)
	var a:=u.book()
	check(u.policy(p,a.id,"delegate",[]).ok)
	eq(u.appoints(),q)
	check(not u.policy(p,a.id,"fire",[]).ok)
	check(not j.rule.post(p,z.id,"izu","guard",[]).ok)
	check(j.rule.post(q,z.id,"izu","guard",[]).ok)
	check(u.open_case(p,a.id,"remove","",[]).ok)
	var r:Dictionary=a.cases["remove:"]
	check(not u.vote(q,r.key,r.id,false,[]).ok)
	check(u.vote(z,r.key,r.id,true,[]).ok)
	w.today=r.due
	u.clean([])
	eq(u.chief(),null)
	eq(u.appoints(),p)
	eq(j.rule.levies(z),60)
	eq(j.general(),p)


func test_guard_vote_reload_and_recheck() -> void:
	var j:=w.orient.jp
	var a:=seated()
	check(j.board.open_case(z,a.id,"guard","izu",[]).ok)
	var r:Dictionary=a.cases["guard:izu"]
	check(not j.rule.post(p,z.id,"izu","guard",[]).ok)
	check(not j.board.vote(z,r.key,r.id,true,[]).ok)
	check(j.board.vote(p,r.key,r.id,true,[]).ok)
	check(not j.board.vote(p,r.key,r.id,true,[]).ok)
	var back:=World.from_save(JSON.parse_string(JSON.stringify(w.to_save(),"",false,true)))
	var u:=back.orient.jp.board
	check(u.vote(back.living[q.id],r.key,r.id,true,[]).ok)
	check(not u.seal(back.living[q.id],r.key,r.id,false,[]).ok)
	back.today=r.due
	var before:int=back.income(back.people[z.id]).own_levy
	check(u.seal(back.living[q.id],r.key,r.id,false,[]).ok)
	check(not u.seal(back.living[q.id],r.key,r.id,false,[]).ok)
	eq(back.income(back.people[z.id]).own_levy,before+60)
	eq(back.by_id.izu.lord,q.id)
	eq(u.book().grip,49)


func test_contract_redirects_real_revenue() -> void:
	var j:=w.orient.jp
	var a:=seated()
	check(j.rule.post(p,z.id,"izu","steward",[]).ok)
	check(j.board.open_case(q,a.id,"rent","izu",[]).ok)
	var r:Dictionary=a.cases["rent:izu"]
	eq(r.voters.size(),1)
	check(j.board.vote(p,r.key,r.id,true,[]).ok)
	check(not j.board.vote(z,r.key,r.id,false,[]).ok)
	w.today=r.due
	check(j.board.seal(p,r.key,r.id,false,[]).ok)
	eq(j.board.steward("izu").contract,q.id)
	w.today+=YEAR
	j.rule.mandates([])
	j.rule.mandates([])
	eq(z.gold,101)
	eq(q.gold,102)
	eq(p.gold,102)
	eq(w.by_id.izu.lord,q.id)
	check(not j.board.open_case(q,a.id,"rent","izu",[]).ok)


func test_code_locks_vote_and_change_of_member_cancels() -> void:
	var j:=w.orient.jp
	var a:=seated()
	check(j.board.policy(p,a.id,"code",[]).ok)
	check(j.board.open_case(z,a.id,"guard","sagami",[]).ok)
	var r:Dictionary=a.cases["guard:sagami"]
	check(j.board.vote(p,r.key,r.id,false,[]).ok)
	w.today=r.due
	check(not j.board.seal(q,r.key,r.id,true,[]).ok)
	check(j.board.seal(q,r.key,r.id,false,[]).ok)
	eq(j.rule.levies(z),0)
	check(j.board.open_case(z,a.id,"guard","izu",[]).ok)
	r=a.cases["guard:izu"]
	check(j.houses.bloc_action(z,p.house,"leave",[]).ok)
	j.board.clean([])
	check(a.cases.is_empty())
	check(not j.board.vote(p,r.key,r.id,true,[]).ok)
	eq(j.rule.levies(z),0)


func test_override_damages_order_and_vacancy_clears_seats() -> void:
	var j:=w.orient.jp
	var a:=seated()
	check(j.board.open_case(z,a.id,"guard","sagami",[]).ok)
	var r:Dictionary=a.cases["guard:sagami"]
	check(j.board.vote(p,r.key,r.id,false,[]).ok)
	w.today=r.due
	var power:int=b.order
	var fame:=q.prestige
	check(j.board.seal(q,r.key,r.id,true,[]).ok)
	check(b.order<power)
	eq(q.prestige,fame-25)
	eq(j.rule.levies(z),60)
	w.kill(p,w.today,[])
	check(j.board.book().is_empty())
	eq(j.rule.levies(z),0)
	eq(j.board.chief(),null)


func test_pending_player_and_successor_cannot_inherit_vote() -> void:
	var j:=w.orient.jp
	var a:=seated()
	w.player=z.id
	check(j.board.open_case(q,a.id,"guard","sagami",[]).ok)
	var r:Dictionary=a.cases["guard:sagami"]
	w.today+=30
	j.board.clean([])
	check(not r.votes.has(z.id))
	check(r.votes.has(p.id))
	w.kill(q,w.today,[])
	eq(j.board.chief(),null)
	check(not j.board.vote(z,r.key,r.id,true,[]).ok)


func test_written_code_from_1232_binds_current_board() -> void:
	const Book=preload("res://scripts/chronicle.gd")
	var a:=seated()
	var j:=w.orient.jp
	var u:=j.board
	var ev:=[]
	var item:Dictionary=Book.by_id["rh_1232_sagami"]
	w.today=item.at
	w.chronicle.on_day(w,w.today,ev)
	var found:=false
	for e in ev:
		if e.type=="chronicle" and e.entry.id==item.id:
			found=true
			check(not b.get("code",false))
			has_text(e.entry.options[0].tip,"不得推翻合议")
			has_text(Book.respond(Book.story(w,e).ctx,"1"),"颁行式目")
			check(b.get("code",false))
	check(found)
	check(u.open_case(z,a.id,"guard","sagami",[]).ok)
	var r:Dictionary=a.cases["guard:sagami"]
	check(u.vote(p,r.key,r.id,false,[]).ok)
	w.today=r.due
	check(not u.seal(q,r.key,r.id,true,[]).ok)
	check(u.seal(q,r.key,r.id,false,[]).ok)
	eq(j.rule.levies(z),0)
