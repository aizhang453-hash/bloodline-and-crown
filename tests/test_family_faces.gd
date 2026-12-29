extends TestCase
## 面部特征在出生时决定，之后换装、迁居和播放动画都不应重抽。


func _face(g: Dictionary, folk: String) -> Portrait.Painter:
	var p := Portrait.Painter.new()
	p.setup({"culture":folk, "age":35, "dna":g})
	p._head()
	p._features()
	return p


func test_founder_variety() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41867
	for folk in Cultures.LocalLore.LINES:
		var schemes := {}
		var faces := {}
		for i in 8:
			var g := Portrait.random_dna(rng, folk)
			schemes[g.skin] = true
			check(Portrait.EYES.has(g.eyes))
			var p := _face(g, folk)
			var cut := p.img.get_region(Rect2i(42, 47, 36, 39))
			faces[hash(cut.get_data())] = true
		check(schemes.size() > 1, folk)
		eq(faces.size(), 8, folk)


func test_facial_parts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 412
	var g := Portrait.random_dna(rng, "norse")
	g.detail = 0
	var first := _face(g, "norse").img.get_data()
	for i in 10:
		g.detail = 7 << (3 * i)
		check(_face(g, "norse").img.get_data() != first, "第 %d 组能单独改变脸部" % i)
	var before := g.duplicate(true)
	eq(_face(g,"norse").img.get_data(), _face(g,"yamato").img.get_data())
	eq(g, before)


func test_parents_and_lineage() -> void:
	var w := World.load_867(7)
	var dad := w.ruler("wessex")
	var mum := w.ruler("dublin")
	var child := Person.new()
	child.culture = "khmer"
	child.father = dad.id
	child.mother = mum.id
	dad.dna.detail = 0
	mum.dna.detail = 0x3fffffff
	var rng := RandomNumberGenerator.new()
	rng.seed = 445
	var g := w._child_dna(rng, child)
	check(g.detail != dad.dna.detail and g.detail != mum.dna.detail)
	for i in 10:
		var part := (int(g.detail) >> (i * 3)) & 7
		check(part in [0,7], "每个部位单独从父母处继承")
	for k in ["skin","hair","eyes","jaw","nose","face_w"]:
		check(g[k] == dad.dna[k] or g[k] == mum.dna[k])
	var second := RandomNumberGenerator.new()
	second.seed = 445
	Portrait.random_dna(second, child.culture)
	for i in 11:
		second.randf()
	eq(rng.state, second.state, "新增细节不改变世界的随机序列")


func test_existing_face_and_animation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var g := Portrait.random_dna(rng,"gaelic")
	g.erase("detail")
	var before := g.duplicate(true)
	var old := {"age":36,"culture":"gaelic","dna":g}
	var p := Portrait.Painter.new()
	p.prepare(old)
	var first := p.expression(0,Vector4i.ZERO).get_data()
	check(first != p.expression(0,Vector4i(0,2,0,0)).get_data())
	eq(first,p.expression(0,Vector4i.ZERO).get_data())
	var legacy := Portrait.make(old)
	eq(g,before)
	g.detail = Portrait.features(g)
	eq(Portrait.make(old).get_data(),legacy.get_data())
