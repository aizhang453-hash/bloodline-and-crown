extends RefCounted
## 宫室和庄园共用的陈设。场景只在绘制分界换图，年代详见 docs/风土图卷.md。
const DATES := {"persian":950,"sillan":1275,"yamato":1400,"han":1400,"khmer":1100,"qarluq":1300,"shiwei_folk":1300}
const PATTERNS := {"persian":"ink","sillan":"celadon","yamato":"lacquer","han":"blue","khmer":"lid","qarluq":"silk","shiwei_folk":"silk"}


static func piece(f:String,year:int) -> String:
	if f=="arabic" and year<1000:
		return "cobalt"
	if DATES.has(f) and year>=DATES[f]:
		return PATTERNS[f]
	return ""


static func put(p,x:int,y:int,key:String) -> void:
	p.block(x-16,y-1,32,2,"39271f")
	match key:
		"cobalt","ink","blue","lacquer":
			var ink := "2e5481" if key in ["blue","cobalt"] else "42373a"
			var dark:=key=="lacquer"
			if dark:
				p.block(x-11,y-3,22,3,"a4422b")
				p.block(x-15,y-6,30,3,"743225")
				p.block(x-14,y-6,28,1,"e08444")
				y-=5
			for j in 11:
				var r:=4+roundi(10*sqrt(j/10.0))
				p.block(x-r,y-j,r*2,1,"272126")
				p.block(x-r+1,y-j,r*2-2,1,"423537" if dark else "c2baa1")
				p.block(x-r+1,y-j,r+4,1,"5e4940" if dark else "ede3c8")
			p.block(x-14,y-10,28,1,"ad865c" if dark else ink)
			if not dark:
				p.block(x-9,y-2,18,1,ink)
				for j in range(-9,10,6):
					p.block(x+j,y-8,2,4,ink)
					p.block(x+j-2,y-7,5,1,ink)
					if key=="blue":
						p.block(x+j+2,y-6,2,2,"567599")
		"celadon","lid":
			var green:=key=="celadon"
			var h:=24 if green else 17
			for i in h:
				var r:=roundi(5+5*sin((i-3)*PI/24)) if green else 10
				if i>=h-5: r=3 if green else 8
				p.block(x-r,y-i,r*2,1,"313639")
				p.block(x-r+1,y-i,r*2-2,1,"507972" if green else "825133")
				p.block(x-r+1,y-i,r+2,1,"8bb6a4" if green else "b58355")
				p.block(x-r+2,y-i,1,1,"d1d9bb" if green else "dda977")
			if green:
				p.block(x-4,y-h,8,2,"80a495")
				for i in range(-3,4):
					p.block(x+i,y-10-absi(i),2,1,"ede6cc")
					p.block(x+i-4,y-15-absi(i),2,1,"40524e")
			else:
				p.block(x-10,y-15,20,2,"533527")
				p.block(x-3,y-18,6,3,"8a522c")
		"silk":
			for j in 3:
				p.block(x-14+j,y-5-j*5,28,6,"392527")
				p.block(x-13+j,y-4-j*5,26,4,"884634" if j%2 else "3a6c70")
				for k in range(-11,13,5):
					p.block(x+k+j,y-3-j*5,2,2,"e4b360")
