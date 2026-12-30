extends RefCounted
## 病名和郡情是游戏里的事件表。地方疾患只作用于当地人物，不进入邻郡事件。
const GRADES := ["轻微","重大","灾难性"]
const PERIODS := [120,180,270]
const CAP := [38,70,100]
const BOOK := {
	"时疫":[2.0,120,0.5,0.5,"寻常疫年，幼儿与老人更难熬。"],
	"血痢":[2.3,90,0.7,0.6,"病期较短，体弱的孩子受损更重。"],
	"麻疹":[1.9,90,1.5,0.4,"幼儿受到的健康损失尤其大。"],
	"天花":[3.1,150,0.8,0.6,"病期长，壮年人也可能陷入危境。"],
	"冬疫":[1.7,105,0.4,1.0,"老年人更难熬过病期。"],
	"大疫":[3.5,180,0.5,0.5,"地方纪事所载的大疫。"],
	"黑死病":[4.8,150,0.5,0.5,"即使原本强健，染病后也可能病危。"],
	"圣火病":[1.9,120,0.3,0.4,"本地的谷物灾患，限于一郡。"],
	"疟疾":[2.1,150,0.7,0.4,"水乡的间歇热，病期较长。"],
	"瘴疠":[2.2,120,0.4,0.6,"南方旧称，泛指一类地方病。"],
	"脚气病":[1.5,180,0.2,0.5,"平安时代所说的脚病，恢复较慢。"],
	"暑病":[1.3,60,0.3,0.7,"酷热时节的地方疾患，老人损失较大。"],
	"冻伤":[1.5,105,0.6,0.5,"严冬易遇，限于当地。"],
	"冬咳":[1.2,75,0.3,0.6,"冬日久咳，老人更难恢复。"],
	"山瘿":[1.0,270,0.1,0.2,"山间久病，健康损失较小，恢复很慢。"],
}
const ISLANDS := ["heian","naniwa","izumo","musashi","mutsu","echigo","hakata","iyo"]
const SOUTH := ["tanzhou","hongzhou","guangzhou","fuzhou","guizhou_t","dailuo","taihe","yongchang","shanchan","yinsheng","harihara","west_lake","sambor","mekong_t"]
const LOWLANDS := ["basra","ahvaz","kufa","amol","sari","gurgan","yangzhou","ezhou","mingzhou","yuezhou","yuzhou","jeonju","silla_port","ili","suyab","jand"]
const DESERT := ["yazd","kerman","jiroft","zarang","bust","farah","siraf","gobi","yengi","shazhou","liangzhou","lingzhou"]
const STEPPE := ["oghuz","qarluq","kimek_folk","yenisei","shiwei_folk"]
const EAST := ["han","yamato","sillan","dali","khmer","bohai"]
const PERSIA := ["persian","tabari","arabic"]


static func building(c: Dictionary, id: String) -> String:
	if id == "sickhouse":
		if c.folk == "han":
			return "养病坊"
		if c.folk == "yamato":
			return "施药院"
		if c.folk in STEPPE:
			return "安养毡帐"
		if c.folk in PERSIA:
			return "医馆"
		if c.folk in EAST:
			return "养病舍"
		return "病舍"
	if c.folk in STEPPE:
		return "施粮帐"
	if c.folk in PERSIA:
		return "慈善食堂"
	if c.folk in EAST:
		return "施粥所"
	return "施济堂"


static func district(c: Dictionary, sheet: String) -> Array:
	# 地势优先于现任领主的身份。地名限定处即使改换领主也保留风土。
	if c.id in ISLANDS:
		return ["脚气病","日本列岛",[5,6,7,8]]
	if c.id in SOUTH:
		return ["瘴疠","南方山泽",[5,6,7,8,9]]
	if c.id in DESERT:
		return ["暑病","旱地与荒漠",[6,7,8]]
	if c.terrain == "wetland" or c.id in LOWLANDS:
		return ["疟疾","河湾与湿地",[6,7,8,9]]
	if c.terrain == "mountain" and sheet != "steppe":
		return ["山瘿","山间聚落",[]]
	if sheet == "steppe" or c.folk == "bohai" or c.terrain == "mountain":
		return ["冻伤","北地与牧场",[11,12,1,2]]
	if sheet == "persia":
		return ["暑病","内陆城镇",[6,7,8]]
	if sheet == "orient":
		return ["冬咳","北方聚落",[11,12,1,2]]
	return ["圣火病","谷物产区",[9,10,11]]


static func entry(name: String) -> Array:
	return BOOK.get(name,BOOK["时疫"])


static func malady(name: String, age: int, grade: int) -> Dictionary:
	var d := entry(name)
	var loss := float(d[0]) + (float(d[2]) if age < 10 else (float(d[3]) if age >= 60 else 0.0))
	if grade == 2 and name != "黑死病":
		loss += 0.5
	return {"loss":snappedf(loss,0.1),"days":int(d[1])}


static func name_of(wave: Dictionary) -> String:
	return wave.get("disease","时疫")


static func grade(wave: Dictionary) -> int:
	return clampi(int(wave.get("grade", 2 if name_of(wave) == "黑死病" else (1 if wave.get("severe",false) else 0))),0,2)


static func label(wave: Dictionary) -> String:
	return ("地方疾患" if wave.get("local",false) else GRADES[grade(wave)]) + "    " + name_of(wave)


static func is_local(name: String) -> bool:
	return name in ["圣火病","疟疾","瘴疠","脚气病","暑病","冻伤","山瘿","冬咳"]
