class_name Icons
extends RefCounted
## 欧洲中世纪风格的小图标和纹章, 全用代码画 (不用原版的图, 也不用汉字当图标)。
## draw(画在哪, 图标名, 中心, 大小, 颜色): 大小是图标所在方块的边长。

const OUTLINE := Color(0.05, 0.04, 0.03, 0.85)
const STEEL := Color("b7bab9")
const GOLD := Color("bca16a")
const SILVER := Color("d6d2c7")
const SABLE := Color("2b2622")
const WOOD := Color("7a5332")
const PARCHMENT := Color("e6d6ae")
const WAX := Color("874738")
const FLAME := Color("b4804e")
const FLAME_CORE := Color("e1c995")

## 所有图标的名字 (测试用)
const NAMES := ["coins", "crown", "coronet", "imperial_crown", "cross", "tree", "helmet", "tower", "swords",
		"throne", "council", "intrigue", "torch", "quill", "chalice", "book", "candle", "banner", "bust",
		"decree", "house", "mountain", "plus", "rings", "cradle", "rose", "broken_heart", "herbs", "hammer", "wheat", "anvil", "ship", "hut",
		"g_cattle", "g_fish", "g_salt", "g_honey", "g_wool", "g_cloth", "g_leather", "g_wood", "g_stone", "g_iron", "g_lead",
		"t_light", "t_bow", "t_spear", "t_heavy", "t_horse", "t_guard", "t_engine", "t_crossbow", "t_bombard"]


static func draw(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color) -> void:
	var t := Transform2D(0.0, Vector2(s, s), 0.0, c)
	match name:
		"coins":
			for k in 3:
				_ellipse(ci, t, Vector2(0, 0.26 - k * 0.17), Vector2(0.34, 0.13), col)
			_ellipse(ci, t, Vector2(0, -0.25), Vector2(0.34, 0.13), col.lightened(0.25))
		"crown":
			_crown(ci, t, col, 0)
		"coronet":
			_crown(ci, t, col, 1)
		"imperial_crown":
			_crown(ci, t, col, 2)
		"cross":
			_poly(ci, t, [Vector2(-0.08, -0.45), Vector2(0.08, -0.45), Vector2(0.08, -0.2), Vector2(0.28, -0.2),
					Vector2(0.28, -0.05), Vector2(0.08, -0.05), Vector2(0.08, 0.45), Vector2(-0.08, 0.45),
					Vector2(-0.08, -0.05), Vector2(-0.28, -0.05), Vector2(-0.28, -0.2), Vector2(-0.08, -0.2)], col)
		"tree":
			_poly(ci, t, [Vector2(-0.07, 0.05), Vector2(0.07, 0.05), Vector2(0.1, 0.45), Vector2(-0.1, 0.45)], WOOD)
			_circle(ci, t, Vector2(-0.19, 0.0), 0.19, col.darkened(0.15))
			_circle(ci, t, Vector2(0.19, 0.0), 0.19, col.darkened(0.15))
			_circle(ci, t, Vector2(0, -0.17), 0.26, col)
		"helmet":
			var dome := [Vector2(-0.3, 0.32)]
			for k in 17:
				var a := PI + PI * k / 16.0
				dome.append(Vector2(cos(a) * 0.3, -0.02 + sin(a) * 0.36))
			dome.append(Vector2(0.3, 0.32))
			_poly(ci, t, dome, col)
			_line(ci, t, Vector2(-0.24, 0.1), Vector2(-0.06, 0.1), OUTLINE, 0.06)
			_line(ci, t, Vector2(0.06, 0.1), Vector2(0.24, 0.1), OUTLINE, 0.06)
			_line(ci, t, Vector2(0, -0.05), Vector2(0, 0.36), col.darkened(0.35), 0.08)
		"t_light":  # 轻步兵: 两根投枪和小圆盾
			for x in [-0.16, 0.2]:
				_line(ci, t, Vector2(x - 0.12, 0.44), Vector2(x + 0.1, -0.3), WOOD, 0.05)
				_poly(ci, t, [Vector2(x + 0.13, -0.46), Vector2(x + 0.17, -0.26), Vector2(x + 0.03, -0.29)], STEEL)
			_circle(ci, t, Vector2(-0.04, 0.14), 0.22, col)
			_circle(ci, t, Vector2(-0.04, 0.14), 0.07, STEEL)
		"t_bow":  # 弓箭手: 弓和搭着的箭
			ci.draw_arc(t * Vector2(-0.16, 0.0), 0.42 * t.get_scale().x, -PI * 0.42, PI * 0.42, 24, col, maxf(2.0, t.get_scale().x * 0.08), true)
			_line(ci, t, Vector2(-0.06, -0.4), Vector2(-0.06, 0.4), PARCHMENT, 0.03)
			_line(ci, t, Vector2(-0.34, 0.0), Vector2(0.34, 0.0), WOOD, 0.05)
			_poly(ci, t, [Vector2(0.46, 0.0), Vector2(0.3, -0.09), Vector2(0.3, 0.09)], STEEL)
			_line(ci, t, Vector2(-0.42, -0.08), Vector2(-0.32, 0.0), PARCHMENT, 0.04)
			_line(ci, t, Vector2(-0.42, 0.08), Vector2(-0.32, 0.0), PARCHMENT, 0.04)
		"t_spear":  # 长矛兵: 三根竖着的长矛
			for x in [-0.24, 0.0, 0.24]:
				_line(ci, t, Vector2(x, 0.46), Vector2(x, -0.24), WOOD, 0.06)
				_poly(ci, t, [Vector2(x, -0.48), Vector2(x + 0.09, -0.24), Vector2(x - 0.09, -0.24)], STEEL)
			_line(ci, t, Vector2(-0.34, 0.16), Vector2(0.34, 0.16), col, 0.08)
		"t_heavy":  # 重步兵: 大圆盾后面一把剑
			_line(ci, t, Vector2(-0.36, 0.4), Vector2(0.38, -0.44), STEEL, 0.09)
			_circle(ci, t, Vector2(0, 0.04), 0.33, col)
			_circle(ci, t, Vector2(0, 0.04), 0.25, WAX)
			_line(ci, t, Vector2(-0.25, 0.04), Vector2(0.25, 0.04), col, 0.05)
			_line(ci, t, Vector2(0, -0.21), Vector2(0, 0.29), col, 0.05)
			_circle(ci, t, Vector2(0, 0.04), 0.09, STEEL)
		"t_horse":  # 骑兵: 马头
			_poly(ci, t, [Vector2(-0.3, 0.44), Vector2(-0.26, 0.08), Vector2(-0.1, -0.24), Vector2(0.02, -0.46), Vector2(0.1, -0.3), Vector2(0.3, -0.06), Vector2(0.4, 0.12),
					Vector2(0.3, 0.22), Vector2(0.12, 0.12), Vector2(0.1, 0.26), Vector2(0.2, 0.44)], col)
			_line(ci, t, Vector2(-0.32, 0.3), Vector2(-0.12, -0.24), WOOD, 0.08)
			_circle(ci, t, Vector2(0.09, -0.12), 0.035, OUTLINE)
			_line(ci, t, Vector2(0.13, 0.1), Vector2(0.24, -0.1), WAX, 0.04)
		"t_guard":  # 亲兵: 长柄大斧
			_line(ci, t, Vector2(-0.22, 0.46), Vector2(0.1, -0.44), WOOD, 0.07)
			_poly(ci, t, [Vector2(0.02, -0.34), Vector2(0.3, -0.42), Vector2(0.38, -0.16), Vector2(0.26, 0.06), Vector2(-0.04, -0.14)], STEEL)
			_line(ci, t, Vector2(0.3, -0.42), Vector2(0.38, -0.16), col, 0.05)
			_line(ci, t, Vector2(0.38, -0.16), Vector2(0.26, 0.06), col, 0.05)
		"t_crossbow":
			_line(ci,t,Vector2(0,0.42),Vector2(0,-0.33),WOOD,0.14)
			for side in [-1,1]:
				_line(ci,t,Vector2(0,-0.27),Vector2(side*0.42,-0.12),col,0.08)
				_line(ci,t,Vector2(side*0.42,-0.12),Vector2(0,0.14),STEEL,0.038)
			_line(ci,t,Vector2(0,0.12),Vector2(0,-0.41),STEEL,0.044)
		"t_bombard":
			_line(ci,t,Vector2(-0.45,0.3),Vector2(0.32,0.08),WOOD,0.16)
			_line(ci,t,Vector2(-0.35,0.1),Vector2(0.4,-0.24),STEEL,0.27)
			for x in [-0.28,-0.12,0.31]:
				_line(ci,t,Vector2(x-0.07,-x*0.45-0.19),Vector2(x+0.07,-x*0.45+0.08),col,0.06)
			_circle(ci,t,Vector2(-0.08,0.24),0.2,WOOD)
			_circle(ci,t,Vector2(-0.08,0.24),0.11,OUTLINE)
			_circle(ci,t,Vector2(-0.08,0.24),0.05,col)
		"t_engine":  # 投石机: 木架子和甩石头的长臂
			_line(ci, t, Vector2(-0.4, 0.4), Vector2(0.4, 0.4), WOOD, 0.1)
			_line(ci, t, Vector2(-0.26, 0.4), Vector2(0.02, -0.08), WOOD, 0.08)
			_line(ci, t, Vector2(0.3, 0.4), Vector2(0.02, -0.08), WOOD, 0.08)
			_line(ci, t, Vector2(0.34, 0.16), Vector2(-0.3, -0.34), col, 0.07)
			_circle(ci, t, Vector2(-0.32, -0.36), 0.11, STEEL)
		"tower":
			_poly(ci, t, [Vector2(-0.28, -0.22), Vector2(0.28, -0.22), Vector2(0.28, 0.45), Vector2(-0.28, 0.45)], col)
			for x in [-0.28, -0.07, 0.14]:
				_poly(ci, t, [Vector2(x, -0.4), Vector2(x + 0.14, -0.4), Vector2(x + 0.14, -0.21), Vector2(x, -0.21)], col)
			_arch(ci, t, Vector2(0, 0.45), 0.1, 0.22, OUTLINE)
			_line(ci, t, Vector2(0, -0.1), Vector2(0, 0.05), OUTLINE, 0.05)
		"swords":
			for sign in [-1.0, 1.0]:
				var tip := Vector2(0.36 * sign, -0.38)
				var hilt := Vector2(-0.22 * sign, 0.24)
				_line(ci, t, hilt, tip, STEEL, 0.08)
				var dir := (tip - hilt).normalized()
				var side := Vector2(-dir.y, dir.x)
				_line(ci, t, hilt - side * 0.13, hilt + side * 0.13, col, 0.07)
				_line(ci, t, hilt, hilt - dir * 0.16, WOOD, 0.07)
				_circle(ci, t, hilt - dir * 0.2, 0.05, col)
		"throne":
			_poly(ci, t, [Vector2(-0.22, 0.08), Vector2(-0.22, -0.32), Vector2(0, -0.46), Vector2(0.22, -0.32), Vector2(0.22, 0.08)], col)
			_poly(ci, t, [Vector2(-0.13, 0.02), Vector2(-0.13, -0.26), Vector2(0, -0.34), Vector2(0.13, -0.26), Vector2(0.13, 0.02)], WAX)
			_poly(ci, t, [Vector2(-0.32, 0.04), Vector2(0.32, 0.04), Vector2(0.32, 0.18), Vector2(-0.32, 0.18)], col.darkened(0.15))
			_line(ci, t, Vector2(-0.27, 0.18), Vector2(-0.27, 0.45), col.darkened(0.15), 0.08)
			_line(ci, t, Vector2(0.27, 0.18), Vector2(0.27, 0.45), col.darkened(0.15), 0.08)
		"council":
			for x in [-0.25, 0.25]:
				_half_ellipse(ci, t, Vector2(x, 0.42), Vector2(0.17, 0.26), col.darkened(0.25))
				_circle(ci, t, Vector2(x, -0.08), 0.11, col.darkened(0.25))
			_half_ellipse(ci, t, Vector2(0, 0.46), Vector2(0.22, 0.3), col)
			_circle(ci, t, Vector2(0, -0.14), 0.14, col)
		"intrigue":
			_scroll(ci, t, Rect2(-0.34, -0.3, 0.46, 0.62), PARCHMENT)
			_line(ci, t, Vector2(-0.2, 0.32), Vector2(0.3, -0.36), STEEL, 0.07)
			_line(ci, t, Vector2(-0.1, 0.12), Vector2(0.02, 0.24), col, 0.07)
			_line(ci, t, Vector2(-0.2, 0.32), Vector2(-0.3, 0.44), col.darkened(0.3), 0.07)
		"torch":
			_poly(ci, t, [Vector2(-0.07, -0.02), Vector2(0.07, -0.02), Vector2(0.05, 0.46), Vector2(-0.05, 0.46)], WOOD)
			_poly(ci, t, [Vector2(0, -0.48), Vector2(0.19, -0.22), Vector2(0.16, -0.03), Vector2(0, 0.04), Vector2(-0.16, -0.03), Vector2(-0.19, -0.22)], col)
			_poly(ci, t, [Vector2(0, -0.3), Vector2(0.08, -0.15), Vector2(0, -0.04), Vector2(-0.08, -0.15)], FLAME_CORE, false)
		"quill":
			var pts := []
			var other := []
			var a := Vector2(0.34, -0.44)
			var b := Vector2(-0.18, 0.28)
			var n := (b - a).normalized()
			var side := Vector2(-n.y, n.x)
			for k in 11:
				var f := k / 10.0
				var w := sin(PI * f) * (0.15 if f < 0.6 else 0.11)
				pts.append(a.lerp(b, f) + side * w)
				other.push_front(a.lerp(b, f) - side * w * 0.7)
			_poly(ci, t, pts + other, col)
			_line(ci, t, a + n * 0.05, Vector2(-0.32, 0.46), col.darkened(0.4), 0.04)
		"chalice":
			_poly(ci, t, [Vector2(-0.28, -0.4), Vector2(0.28, -0.4), Vector2(0.22, -0.16), Vector2(0.07, -0.03), Vector2(-0.07, -0.03), Vector2(-0.22, -0.16)], col)
			_poly(ci, t, [Vector2(-0.05, -0.04), Vector2(0.05, -0.04), Vector2(0.05, 0.28), Vector2(-0.05, 0.28)], col.darkened(0.15))
			_poly(ci, t, [Vector2(-0.12, 0.27), Vector2(0.12, 0.27), Vector2(0.25, 0.43), Vector2(-0.25, 0.43)], col)
		"book":
			_poly(ci, t, [Vector2(-0.44, -0.26), Vector2(-0.02, -0.18), Vector2(-0.02, 0.36), Vector2(-0.44, 0.28)], PARCHMENT)
			_poly(ci, t, [Vector2(0.44, -0.26), Vector2(0.02, -0.18), Vector2(0.02, 0.36), Vector2(0.44, 0.28)], PARCHMENT)
			for k in 3:
				var y := -0.08 + k * 0.12
				_line(ci, t, Vector2(-0.36, y), Vector2(-0.1, y + 0.04), col.darkened(0.2), 0.03)
				_line(ci, t, Vector2(0.1, y + 0.04), Vector2(0.36, y), col.darkened(0.2), 0.03)
			_line(ci, t, Vector2(0, -0.2), Vector2(0, 0.38), col, 0.06)
		"candle":
			_ellipse(ci, t, Vector2(0, 0.4), Vector2(0.28, 0.08), col.darkened(0.3))
			_poly(ci, t, [Vector2(-0.12, -0.1), Vector2(0.12, -0.1), Vector2(0.12, 0.38), Vector2(-0.12, 0.38)], SILVER)
			_poly(ci, t, [Vector2(0, -0.46), Vector2(0.1, -0.26), Vector2(0, -0.14), Vector2(-0.1, -0.26)], col)
		"banner":
			_line(ci, t, Vector2(-0.3, -0.46), Vector2(-0.3, 0.46), WOOD, 0.07)
			_poly(ci, t, [Vector2(-0.27, -0.4), Vector2(0.38, -0.4), Vector2(0.24, -0.15), Vector2(0.38, 0.1), Vector2(-0.27, 0.1)], col)
			_circle(ci, t, Vector2(-0.3, -0.46), 0.05, GOLD)
		"bust":
			_half_ellipse(ci, t, Vector2(0, 0.46), Vector2(0.34, 0.3), col)
			_circle(ci, t, Vector2(0, -0.14), 0.2, col)
		"decree":
			_scroll(ci, t, Rect2(-0.3, -0.34, 0.6, 0.66), PARCHMENT)
			for k in 3:
				_line(ci, t, Vector2(-0.18, -0.16 + k * 0.12), Vector2(0.18, -0.16 + k * 0.12), Color(0.35, 0.28, 0.2), 0.03)
			_circle(ci, t, Vector2(0.12, 0.22), 0.1, WAX)
		"house":
			var r := Rect2(c - Vector2(s, s) * 0.36, Vector2(s, s) * 0.72)
			arms(ci, r, 2, col, GOLD)
		"mountain":
			_poly(ci, t, [Vector2(-0.46, 0.36), Vector2(-0.12, -0.3), Vector2(0.08, 0.02), Vector2(0.22, -0.16), Vector2(0.46, 0.36)], col)
			_poly(ci, t, [Vector2(-0.12, -0.3), Vector2(0.0, -0.07), Vector2(-0.07, -0.1), Vector2(-0.12, -0.04), Vector2(-0.2, -0.14)], SILVER, false)
		"plus":
			_line(ci, t, Vector2(-0.3, 0), Vector2(0.3, 0), col, 0.1)
			_line(ci, t, Vector2(0, -0.3), Vector2(0, 0.3), col, 0.1)
		"rings":  # 两个套在一起的结婚戒指, 一个上面有颗宝石 (说亲)
			ci.draw_arc(t * Vector2(-0.13, 0.08), 0.24 * s, 0, TAU, 32, col.darkened(0.2), maxf(2.0, s * 0.09), true)
			ci.draw_arc(t * Vector2(0.13, 0.08), 0.24 * s, 0, TAU, 32, col, maxf(2.0, s * 0.09), true)
			_poly(ci, t, [Vector2(0.13, -0.3), Vector2(0.22, -0.2), Vector2(0.13, -0.1), Vector2(0.04, -0.2)], WAX)
		"rose":  # 一枝红玫瑰 (勾引)
			_line(ci, t, Vector2(0.02, 0.0), Vector2(-0.06, 0.46), Color("5f8f52"), 0.06)
			_poly(ci, t, [Vector2(-0.03, 0.26), Vector2(0.2, 0.1), Vector2(0.26, 0.26), Vector2(0.08, 0.34)], Color("6fa45f"))
			_circle(ci, t, Vector2(0, -0.17), 0.27, Color("b8323c"))
			_ellipse(ci, t, Vector2(-0.1, -0.12), Vector2(0.13, 0.17), Color("cf4a52"))
			_ellipse(ci, t, Vector2(0.11, -0.14), Vector2(0.12, 0.16), Color("a42832"))
			_circle(ci, t, Vector2(0, -0.23), 0.1, Color("e0707a"))
		"broken_heart":  # 裂开的心 (分手)
			_poly(ci, t, _heart_pts(), Color("b8323c"))
			for k in 3:
				var zig := [Vector2(0.02, -0.27), Vector2(-0.09, -0.08), Vector2(0.07, 0.08), Vector2(-0.02, 0.3)]
				_line(ci, t, zig[k], zig[k + 1], Color("1c1410"), 0.07)
		"hammer":  # 雷神的锤子 (北欧旧神): 锤头朝下, 上面一个环
			_poly(ci, t, [Vector2(-0.07, -0.26), Vector2(0.07, -0.26), Vector2(0.07, 0.1), Vector2(-0.07, 0.1)], col.darkened(0.15))
			_poly(ci, t, [Vector2(-0.34, 0.06), Vector2(0.34, 0.06), Vector2(0.4, 0.2), Vector2(0.32, 0.34), Vector2(0.1, 0.34), Vector2(0.0, 0.42), Vector2(-0.1, 0.34), Vector2(-0.32, 0.34), Vector2(-0.4, 0.2)], col)
			ci.draw_arc(t * Vector2(0, -0.34), 0.09 * s, 0.0, TAU, 20, col, maxf(1.5, s * 0.05), true)
		"wheat":  # 一捆麦子 (繁荣、村庄)
			for x in [-0.2, 0.0, 0.2]:
				_line(ci, t, Vector2(x * 0.35, 0.44), Vector2(x, -0.1), Color("b08c3a"), 0.05)
				for k in 4:
					for side in [-1.0, 1.0]:
						_ellipse(ci, t, Vector2(x * 1.25 + side * 0.06, -0.04 - k * 0.1), Vector2(0.05, 0.075), Color("e6c35a") if k % 2 == 0 else Color("d4ab45"))
			_line(ci, t, Vector2(-0.13, 0.2), Vector2(0.13, 0.2), WOOD, 0.09)
		"anvil":  # 铁砧和锤子 (盖东西、作坊)
			_poly(ci, t, [Vector2(-0.42, 0.02), Vector2(-0.2, -0.06), Vector2(0.32, -0.06), Vector2(0.32, 0.08), Vector2(0.12, 0.16), Vector2(0.12, 0.28), Vector2(0.26, 0.42), Vector2(-0.22, 0.42), Vector2(-0.08, 0.28), Vector2(-0.08, 0.16), Vector2(-0.24, 0.1)], col)
			_line(ci, t, Vector2(0.06, -0.14), Vector2(0.34, -0.42), WOOD, 0.07)
			_poly(ci, t, [Vector2(-0.12, -0.24), Vector2(0.02, -0.4), Vector2(0.16, -0.27), Vector2(0.02, -0.1)], STEEL)
		"g_cattle":  # 牛头
			for side in [-1.0, 1.0]:
				_poly(ci, t, [Vector2(side * 0.16, -0.18), Vector2(side * 0.42, -0.42), Vector2(side * 0.34, -0.1)], PARCHMENT)
				_ellipse(ci, t, Vector2(side * 0.3, -0.02), Vector2(0.12, 0.06), Color("8a5a3a"))
			_poly(ci, t, [Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(0.18, 0.2), Vector2(0.0, 0.4), Vector2(-0.18, 0.2)], Color("a06a42"))
			_ellipse(ci, t, Vector2(0, 0.26), Vector2(0.13, 0.09), Color("e0b898"))
			for side in [-1.0, 1.0]:
				_circle(ci, t, Vector2(side * 0.1, -0.02), 0.035, OUTLINE)
		"g_fish":  # 一条鱼
			_poly(ci, t, [Vector2(0.18, 0.0), Vector2(0.44, -0.2), Vector2(0.44, 0.2)], Color("7fa0b8"))
			_ellipse(ci, t, Vector2(-0.08, 0.0), Vector2(0.34, 0.18), Color("a8c4d4"))
			_circle(ci, t, Vector2(-0.26, -0.04), 0.035, OUTLINE)
			_line(ci, t, Vector2(-0.12, -0.14), Vector2(-0.12, 0.14), Color("7fa0b8"), 0.03)
		"g_salt":  # 一堆盐
			_poly(ci, t, [Vector2(-0.4, 0.3), Vector2(-0.12, -0.16), Vector2(0.02, -0.28), Vector2(0.16, -0.14), Vector2(0.4, 0.3)], Color("eef0f2"))
			_line(ci, t, Vector2(-0.44, 0.34), Vector2(0.44, 0.34), WOOD, 0.08)
			for x in [-0.14, 0.04, 0.18]:
				_circle(ci, t, Vector2(x, 0.1), 0.03, Color("c4ccd4"))
		"g_honey":  # 一罐蜂蜜
			_poly(ci, t, [Vector2(-0.26, -0.18), Vector2(0.26, -0.18), Vector2(0.32, 0.12), Vector2(0.22, 0.4), Vector2(-0.22, 0.4), Vector2(-0.32, 0.12)], Color("d99a2e"))
			_line(ci, t, Vector2(-0.28, -0.24), Vector2(0.28, -0.24), WOOD.lightened(0.2), 0.12)
			_line(ci, t, Vector2(0.06, -0.24), Vector2(0.28, -0.46), WOOD, 0.05)
		"g_wool":  # 一只羊
			for x in [-0.16, 0.12]:
				_line(ci, t, Vector2(x, 0.14), Vector2(x, 0.4), Color("5a4a40"), 0.06)
			for p in [Vector2(-0.2, 0.0), Vector2(0.0, -0.1), Vector2(0.18, 0.0), Vector2(-0.04, 0.08)]:
				_circle(ci, t, p, 0.19, Color("eee6d4"))
			_ellipse(ci, t, Vector2(0.34, -0.08), Vector2(0.11, 0.14), Color("5a4a40"))
		"g_cloth":  # 一卷布
			_poly(ci, t, [Vector2(-0.36, -0.1), Vector2(0.24, -0.3), Vector2(0.38, 0.06), Vector2(-0.24, 0.3)], Color("8a4a5a"))
			_poly(ci, t, [Vector2(-0.24, 0.3), Vector2(0.38, 0.06), Vector2(0.36, 0.2), Vector2(-0.2, 0.42)], Color("6c3646"))
			_circle(ci, t, Vector2(-0.3, 0.1), 0.11, Color("b87a88"))
		"g_leather":  # 一张皮
			_poly(ci, t, [Vector2(-0.12, -0.42), Vector2(0.12, -0.42), Vector2(0.2, -0.2), Vector2(0.42, -0.28), Vector2(0.28, 0.02), Vector2(0.4, 0.34), Vector2(0.12, 0.26), Vector2(0.0, 0.42), Vector2(-0.12, 0.26), Vector2(-0.4, 0.34), Vector2(-0.28, 0.02), Vector2(-0.42, -0.28), Vector2(-0.2, -0.2)], Color("9a6238"))
		"g_wood":  # 三根木头
			for p in [Vector2(-0.18, 0.2), Vector2(0.18, 0.2), Vector2(0.0, -0.1)]:
				_circle(ci, t, p, 0.19, WOOD.lightened(0.1))
				_circle(ci, t, p, 0.12, Color("d8b080"))
				_circle(ci, t, p, 0.05, WOOD)
		"g_stone":  # 几块石头
			_poly(ci, t, [Vector2(-0.42, 0.36), Vector2(-0.38, 0.04), Vector2(-0.06, 0.02), Vector2(0.0, 0.36)], Color("9a9a96"))
			_poly(ci, t, [Vector2(0.02, 0.36), Vector2(0.06, 0.06), Vector2(0.38, 0.02), Vector2(0.42, 0.36)], Color("84847f"))
			_poly(ci, t, [Vector2(-0.22, 0.02), Vector2(-0.16, -0.3), Vector2(0.18, -0.32), Vector2(0.24, 0.02)], Color("b0b0ab"))
		"g_iron", "g_lead":  # 两块金属锭 (铁发亮, 铅发暗)
			var metal := STEEL if name == "g_iron" else Color("6a6e78")
			for o in [Vector2(0.06, 0.14), Vector2(-0.08, -0.14)]:
				_poly(ci, t, [o + Vector2(-0.32, 0.14), o + Vector2(-0.22, -0.08), o + Vector2(0.22, -0.08), o + Vector2(0.32, 0.14)], metal)
				_line(ci, t, o + Vector2(-0.18, -0.03), o + Vector2(0.18, -0.03), metal.lightened(0.35), 0.03)
		"hut":  # 茅草顶的木屋 (住宅、城镇、庄园)
			_poly(ci, t, [Vector2(-0.3, -0.02), Vector2(0.3, -0.02), Vector2(0.3, 0.4), Vector2(-0.3, 0.4)], WOOD.lightened(0.15))
			_poly(ci, t, [Vector2(-0.44, 0.04), Vector2(-0.22, -0.4), Vector2(0.22, -0.4), Vector2(0.44, 0.04)], col)
			_arch(ci, t, Vector2(0.02, 0.4), 0.09, 0.26, OUTLINE)
			for x in [-0.2, 0.0, 0.2]:
				_line(ci, t, Vector2(x * 0.8, -0.36), Vector2(x * 1.5, 0.0), col.darkened(0.3), 0.03)
		"ship":  # 一条单桅船 (港口)
			_line(ci, t, Vector2(0, 0.16), Vector2(0, -0.44), WOOD, 0.05)
			_poly(ci, t, [Vector2(-0.26, -0.36), Vector2(0.26, -0.36), Vector2(0.3, 0.04), Vector2(-0.3, 0.04)], PARCHMENT)
			for x in [-0.14, 0.02, 0.18]:
				_line(ci, t, Vector2(x - 0.02, -0.34), Vector2(x - 0.02, 0.02), WAX, 0.05)
			_poly(ci, t, [Vector2(-0.46, 0.1), Vector2(-0.34, 0.18), Vector2(0.34, 0.18), Vector2(0.46, 0.1), Vector2(0.32, 0.4), Vector2(-0.32, 0.4)], col)
		"herbs":  # 扎成一把的草药 (避孕)
			for x in [-0.2, 0.0, 0.2]:
				_line(ci, t, Vector2(x * 0.3, 0.42), Vector2(x, -0.3), Color("5f8f52"), 0.05)
				for y in [-0.3, -0.12, 0.04]:
					_ellipse(ci, t, Vector2(x * (0.75 - y) - 0.07, y), Vector2(0.08, 0.05), Color("7fb56c"))
					_ellipse(ci, t, Vector2(x * (0.75 - y) + 0.07, y), Vector2(0.08, 0.05), Color("7fb56c"))
			_line(ci, t, Vector2(-0.14, 0.2), Vector2(0.14, 0.2), PARCHMENT, 0.08)
		"cradle":  # 木摇篮, 里面躺着包好的婴儿
			_half_ellipse(ci, t, Vector2(0, -0.02), Vector2(0.42, -0.34), WOOD)
			_poly(ci, t, [Vector2(-0.42, -0.06), Vector2(-0.3, -0.36), Vector2(-0.22, -0.06)], WOOD.darkened(0.15))
			_ellipse(ci, t, Vector2(0.06, -0.08), Vector2(0.24, 0.1), SILVER)
			_circle(ci, t, Vector2(-0.14, -0.12), 0.09, Color("f0d0b0"))
			var rocker := PackedVector2Array()
			for k in 13:
				var a := PI * 0.2 + PI * 0.6 * k / 12.0
				rocker.append(t * (Vector2(cos(a) * 0.48, sin(a) * 0.2 + 0.2)))
			ci.draw_polyline(rocker, col, maxf(2.0, t.get_scale().x * 0.07), true)
		_:
			if not _pictogram(ci, name, t, col):
				push_error("没有这个图标: " + name)


# ---- 特点和本事的小图标 (第 2 块): 带底色的小方牌 + 里面一个小图画 ----

const INK := Color("eadfc4")  # 小图画的颜色 (羊皮纸色)
const BADGE := {
	"personality": [Color("4a3b28"), Color("b8955a")],
	"good": [Color("27432a"), Color("8fbf6a")],
	"bad": [Color("4a2424"), Color("c06a5a")],
	"education": [Color("24344a"), Color("7fa0c8")],
	"childhood": [Color("2e4040"), Color("8cc0b0")],
	"coping": [Color("362e44"), Color("9a86b8")],   # 排解压力的毛病 (第 8 块)
	"stress": [Color("40222e"), Color("b0607a")],   # 崩溃得重了才有的 (忧郁、疯癫)
	"skill": [Color("2a2c33"), Color("8a7a5a")],
	"lifestyle": [Color("3a3014"), Color("e0b850")],   # 学满一棵技能树 (第 12 块)
}
const SKILL_ICONS := {
	"diplomacy": "decree", "martial": "swords", "stewardship": "coins",
	"intrigue": "p_dagger", "learning": "book", "prowess": "p_round_shield", "wander": "mountain",
}


## 画一个特点的图标。what: 性格或天生特点的 id, 或者教育 {skill, level}
static func trait_icon(ci: CanvasItem, what: Variant, c: Vector2, size: float) -> void:
	if what is Dictionary:
		_badge(ci, "education", c, size)
		draw(ci, SKILL_ICONS[what.skill], c + Vector2(0, -size * 0.06), size * 0.62, INK)
		_pips(ci, c, size, int(what.level), Color("a8c8f0"))
		return
	var info := Traits.get_trait(what)
	if info.get("kind", "") in ["personality", "childhood", "coping", "stress"]:
		_badge(ci, info.kind, c, size)
		draw(ci, "p_" + String(what), c, size * 0.72, INK)
		return
	if info.get("kind", "") in ["lifestyle", "feat"]:
		_badge(ci, "lifestyle" if info.kind == "lifestyle" else "good", c, size)
		draw(ci, info.icon, c, size * 0.66, INK)
		return
	var good: bool = info.get("good", false)
	_badge(ci, "good" if good else "bad", c, size)
	var id := String(what)
	var level := 0
	for g in ["intellect", "beauty", "physique"]:
		if id.begins_with(g + "_"):
			level = int(id.right(1))
			id = id.left(id.length() - 2)  # intellect_good_2 -> intellect_good
	draw(ci, "p_" + id, c + Vector2(0, -size * (0.06 if level else 0.0)), size * (0.62 if level else 0.72), INK)
	if level:
		_pips(ci, c, size, level, Color("d9e8a0") if good else Color("f0a090"))


## 本事的图标 (六种本事一排时用)
static func skill_icon(ci: CanvasItem, skill: String, c: Vector2, size: float) -> void:
	_badge(ci, "skill", c, size)
	draw(ci, SKILL_ICONS[skill], c, size * 0.7, INK)


## 小方牌: 切掉四个角的方块
static func _badge(ci: CanvasItem, kind: String, c: Vector2, size: float) -> void:
	var h := size / 2.0
	var k := size * 0.16
	var pts := PackedVector2Array([
		c + Vector2(-h + k, -h), c + Vector2(h - k, -h), c + Vector2(h, -h + k), c + Vector2(h, h - k),
		c + Vector2(h - k, h), c + Vector2(-h + k, h), c + Vector2(-h, h - k), c + Vector2(-h, -h + k)])
	ci.draw_colored_polygon(pts, BADGE[kind][0])
	pts.append(pts[0])
	ci.draw_polyline(pts, BADGE[kind][1], maxf(1.0, size * 0.05), true)


## 底下一排小圆点表示第几档
static func _pips(ci: CanvasItem, c: Vector2, size: float, n: int, col: Color) -> void:
	var gap := size * 0.17
	for i in n:
		var x := c.x + (i - (n - 1) / 2.0) * gap
		ci.draw_circle(Vector2(x, c.y + size * 0.36), size * 0.055, col)


## 特点的小图画 (名字都以 p_ 开头)
static func _pictogram(ci: CanvasItem, name: String, t: Transform2D, col: Color) -> bool:
	match name:
		"p_brave":  # 竖起来的剑
			_poly(ci, t, [Vector2(-0.05, -0.36), Vector2(0, -0.48), Vector2(0.05, -0.36), Vector2(0.05, 0.12), Vector2(-0.05, 0.12)], STEEL)
			_line(ci, t, Vector2(-0.22, 0.13), Vector2(0.22, 0.13), col, 0.07)
			_line(ci, t, Vector2(0, 0.14), Vector2(0, 0.36), WOOD, 0.07)
			_circle(ci, t, Vector2(0, 0.41), 0.06, col)
		"p_craven":  # 白旗
			draw(ci, "banner", t.origin, t.get_scale().x, Color("f4f0e6"))
		"p_calm":  # 水面上的夕阳
			_half_ellipse(ci, t, Vector2(0, 0.06), Vector2(0.26, 0.26), Color("e8b860"))
			for k in 3:
				_line(ci, t, Vector2(-0.38 + k * 0.08, 0.16 + k * 0.12), Vector2(0.38 - k * 0.08, 0.16 + k * 0.12), Color("8fb8d8"), 0.05)
		"p_wrathful":  # 火
			_poly(ci, t, [Vector2(0, -0.46), Vector2(0.14, -0.22), Vector2(0.24, -0.3), Vector2(0.24, 0.08), Vector2(0.12, 0.32), Vector2(-0.12, 0.32), Vector2(-0.24, 0.08), Vector2(-0.2, -0.16), Vector2(-0.08, -0.08)], Color("e06a30"))
			_poly(ci, t, [Vector2(0, -0.12), Vector2(0.1, 0.08), Vector2(0.06, 0.24), Vector2(-0.06, 0.24), Vector2(-0.1, 0.08)], FLAME_CORE, false)
		"p_chaste":  # 百合花
			_line(ci, t, Vector2(0, 0.05), Vector2(0, 0.46), Color("6aa060"), 0.05)
			_poly(ci, t, [Vector2(0, -0.44), Vector2(0.09, -0.16), Vector2(0, 0.06), Vector2(-0.09, -0.16)], col)
			_poly(ci, t, [Vector2(-0.36, -0.28), Vector2(-0.06, -0.06), Vector2(-0.08, 0.08), Vector2(-0.26, -0.02)], col)
			_poly(ci, t, [Vector2(0.36, -0.28), Vector2(0.06, -0.06), Vector2(0.08, 0.08), Vector2(0.26, -0.02)], col)
		"p_lustful", "p_compassionate":  # 红心 (仁慈的心上有个白十字)
			_poly(ci, t, _heart_pts(), Color("c83a3a") if name == "p_lustful" else Color("e07a8a"))
			if name == "p_compassionate":
				_line(ci, t, Vector2(0, -0.14), Vector2(0, 0.12), Color("fff4ec"), 0.06)
				_line(ci, t, Vector2(-0.11, -0.03), Vector2(0.11, -0.03), Color("fff4ec"), 0.06)
		"p_content":  # 小屋
			_poly(ci, t, [Vector2(-0.28, -0.04), Vector2(0.28, -0.04), Vector2(0.28, 0.4), Vector2(-0.28, 0.4)], col)
			_poly(ci, t, [Vector2(-0.4, 0.0), Vector2(0, -0.38), Vector2(0.4, 0.0)], Color("a0522d"))
			_poly(ci, t, [Vector2(-0.07, 0.16), Vector2(0.07, 0.16), Vector2(0.07, 0.4), Vector2(-0.07, 0.4)], WOOD, false)
		"p_ambitious":  # 王冠上一个往上的箭头
			_crown(ci, Transform2D(0.0, t.get_scale() * 0.62, 0.0, t * Vector2(0, 0.2)), GOLD, 0)
			_line(ci, t, Vector2(0, -0.02), Vector2(0, -0.42), col, 0.07)
			_poly(ci, t, [Vector2(-0.13, -0.3), Vector2(0, -0.48), Vector2(0.13, -0.3)], col)
		"p_diligent":  # 锤子
			_line(ci, t, Vector2(-0.28, 0.38), Vector2(0.12, -0.08), WOOD, 0.09)
			_poly(ci, t, [Vector2(-0.02, -0.3), Vector2(0.14, -0.44), Vector2(0.38, -0.18), Vector2(0.22, -0.04)], STEEL)
		"p_lazy":  # 月亮和星星 (睡觉)
			var moon := []
			for k in 13:
				var a := deg_to_rad(70 + k * 18.0)
				moon.append(Vector2(cos(a), sin(a)) * 0.34 + Vector2(0.04, 0))
			for k in 13:
				var a := deg_to_rad(286 - k * 18.0)
				moon.append(Vector2(cos(a), sin(a)) * 0.27 + Vector2(0.16, -0.03))
			_poly(ci, t, moon, Color("e8d890"))
			_circle(ci, t, Vector2(0.28, -0.3), 0.04, col)
			_circle(ci, t, Vector2(0.36, 0.06), 0.03, col)
		"p_forgiving":  # 鸽子
			_ellipse(ci, t, Vector2(0, 0.06), Vector2(0.3, 0.16), Color("f4f0e6"))
			_poly(ci, t, [Vector2(-0.12, 0.0), Vector2(0.1, -0.42), Vector2(0.16, -0.02)], Color("f4f0e6"))
			_circle(ci, t, Vector2(0.3, -0.06), 0.1, Color("f4f0e6"))
			_poly(ci, t, [Vector2(0.38, -0.08), Vector2(0.48, -0.04), Vector2(0.38, -0.01)], GOLD, false)
			_poly(ci, t, [Vector2(-0.3, 0.06), Vector2(-0.48, -0.06), Vector2(-0.46, 0.16)], Color("f4f0e6"))
		"p_vengeful", "p_dagger":  # 匕首 (记仇的带一滴血)
			_poly(ci, t, [Vector2(-0.05, -0.1), Vector2(0.05, -0.1), Vector2(0.04, 0.34), Vector2(0, 0.46), Vector2(-0.04, 0.34)], STEEL)
			_line(ci, t, Vector2(-0.2, -0.12), Vector2(0.2, -0.12), GOLD, 0.07)
			_line(ci, t, Vector2(0, -0.14), Vector2(0, -0.36), WOOD, 0.08)
			_circle(ci, t, Vector2(0, -0.41), 0.06, GOLD)
			if name == "p_vengeful":
				_poly(ci, t, [Vector2(0.22, 0.14), Vector2(0.28, 0.28), Vector2(0.22, 0.34), Vector2(0.16, 0.28)], WAX)
		"p_generous":  # 打开的钱袋, 钱往外掉
			_scroll_sack(ci, t, Vector2(-0.08, 0.06), col)
			for v in [Vector2(0.26, -0.2), Vector2(0.34, 0.06), Vector2(0.24, 0.3)]:
				_ellipse(ci, t, v, Vector2(0.08, 0.05), GOLD)
		"p_greedy":  # 扎紧的钱袋和一堆钱
			_scroll_sack(ci, t, Vector2(-0.1, 0.04), col)
			for k in 3:
				_ellipse(ci, t, Vector2(0.26, 0.36 - k * 0.08), Vector2(0.14, 0.05), GOLD)
		"p_gregarious":  # 两个杯子碰在一起
			for sign in [-1.0, 1.0]:
				var o := Vector2(sign * 0.17, 0)
				_poly(ci, t, [o + Vector2(-0.14, -0.3), o + Vector2(0.14, -0.3), o + Vector2(0.1, 0.0), o + Vector2(-0.1, 0.0)], GOLD)
				_line(ci, t, o + Vector2(0, 0.0), o + Vector2(0, 0.3), GOLD, 0.06)
				_line(ci, t, o + Vector2(-0.1, 0.32), o + Vector2(0.1, 0.32), GOLD, 0.06)
		"p_shy":  # 戴兜帽、低着头的人
			_poly(ci, t, [Vector2(-0.34, 0.46), Vector2(-0.26, -0.1), Vector2(0, -0.42), Vector2(0.26, -0.1), Vector2(0.34, 0.46)], Color("7a6a58"))
			_ellipse(ci, t, Vector2(0, -0.04), Vector2(0.13, 0.17), Color("2a221c"))
		"p_honest":  # 太阳
			for k in 8:
				var a := TAU * k / 8.0
				_line(ci, t, Vector2(cos(a), sin(a)) * 0.26, Vector2(cos(a), sin(a)) * 0.44, Color("f0c850"), 0.06)
			_circle(ci, t, Vector2.ZERO, 0.2, Color("f0c850"))
		"p_deceitful":  # 面具
			_poly(ci, t, [Vector2(-0.38, -0.26), Vector2(0.38, -0.26), Vector2(0.34, 0.06), Vector2(0.12, 0.34), Vector2(-0.12, 0.34), Vector2(-0.34, 0.06)], Color("f4f0e6"))
			_ellipse(ci, t, Vector2(-0.15, -0.06), Vector2(0.1, 0.06), Color("2a221c"))
			_ellipse(ci, t, Vector2(0.15, -0.06), Vector2(0.1, 0.06), Color("2a221c"))
			_line(ci, t, Vector2(-0.38, -0.2), Vector2(-0.48, -0.36), WAX, 0.04)
		"p_humble":  # 麦穗
			_line(ci, t, Vector2(0, -0.3), Vector2(0, 0.46), Color("c8a040"), 0.05)
			for k in 4:
				var y := -0.36 + k * 0.14
				_ellipse(ci, t, Vector2(-0.08, y), Vector2(0.07, 0.1), Color("e0b850"))
				_ellipse(ci, t, Vector2(0.08, y + 0.07), Vector2(0.07, 0.1), Color("e0b850"))
		"p_arrogant":  # 孔雀羽毛
			draw(ci, "quill", t.origin, t.get_scale().x, Color("3a8a6a"))
			_circle(ci, t, Vector2(0.16, -0.2), 0.11, Color("2a5aa0"))
			_circle(ci, t, Vector2(0.16, -0.2), 0.05, Color("e8c040"))
		"p_just":  # 天平
			_line(ci, t, Vector2(0, -0.4), Vector2(0, 0.36), GOLD, 0.06)
			_line(ci, t, Vector2(-0.32, -0.3), Vector2(0.32, -0.3), GOLD, 0.06)
			_line(ci, t, Vector2(-0.18, 0.4), Vector2(0.18, 0.4), GOLD, 0.07)
			for x in [-0.32, 0.32]:
				_line(ci, t, Vector2(x, -0.3), Vector2(x - 0.12, 0.04), col, 0.03)
				_line(ci, t, Vector2(x, -0.3), Vector2(x + 0.12, 0.04), col, 0.03)
				_half_ellipse(ci, t, Vector2(x, 0.04), Vector2(0.14, -0.1), GOLD)
		"p_arbitrary":  # 两个骰子
			for d in [[Vector2(-0.16, 0.06), 2], [Vector2(0.18, -0.12), 5]]:
				var o: Vector2 = d[0]
				_poly(ci, t, [o + Vector2(-0.16, -0.16), o + Vector2(0.16, -0.16), o + Vector2(0.16, 0.16), o + Vector2(-0.16, 0.16)], Color("f4f0e6"))
				var spots: Array = [Vector2(-0.08, -0.08), Vector2(0.08, 0.08)] if d[1] == 2 else [Vector2(-0.08, -0.08), Vector2(0.08, -0.08), Vector2(0, 0), Vector2(-0.08, 0.08), Vector2(0.08, 0.08)]
				for sp in spots:
					_circle(ci, t, o + sp, 0.025, Color("2a221c"))
		"p_patient", "p_impatient":  # 沙漏 (急躁的漏得飞快, 裂了)
			_line(ci, t, Vector2(-0.24, -0.4), Vector2(0.24, -0.4), WOOD, 0.07)
			_line(ci, t, Vector2(-0.24, 0.4), Vector2(0.24, 0.4), WOOD, 0.07)
			_poly(ci, t, [Vector2(-0.18, -0.36), Vector2(0.18, -0.36), Vector2(0.03, 0.0), Vector2(0.18, 0.36), Vector2(-0.18, 0.36), Vector2(-0.03, 0.0)], Color(0.85, 0.88, 0.9, 0.5))
			_poly(ci, t, [Vector2(-0.12, 0.36), Vector2(0.12, 0.36), Vector2(0.0, 0.2)], Color("e0c070"), false)
			_poly(ci, t, [Vector2(-0.1, -0.22), Vector2(0.1, -0.22), Vector2(0.0, -0.06)], Color("e0c070"), false)
			if name == "p_impatient":
				_line(ci, t, Vector2(0.06, -0.3), Vector2(0.16, -0.1), WAX, 0.04)
				_line(ci, t, Vector2(0.16, -0.1), Vector2(0.08, 0.04), WAX, 0.04)
		"p_temperate":  # 一杯清水
			_poly(ci, t, [Vector2(-0.22, -0.3), Vector2(0.22, -0.3), Vector2(0.16, 0.4), Vector2(-0.16, 0.4)], Color(0.85, 0.88, 0.9, 0.6))
			_poly(ci, t, [Vector2(-0.19, -0.12), Vector2(0.19, -0.12), Vector2(0.155, 0.38), Vector2(-0.155, 0.38)], Color("6aa0d0"), false)
		"p_gluttonous":  # 鸡腿
			_ellipse(ci, t, Vector2(-0.1, -0.1), Vector2(0.26, 0.2), Color("b06a3a"))
			_line(ci, t, Vector2(0.08, 0.06), Vector2(0.3, 0.3), Color("f4f0e6"), 0.08)
			_circle(ci, t, Vector2(0.32, 0.26), 0.06, Color("f4f0e6"))
			_circle(ci, t, Vector2(0.26, 0.34), 0.06, Color("f4f0e6"))
		"p_trusting":  # 扣在一起的两个环
			var s := t.get_scale().x
			ci.draw_arc(t * Vector2(-0.12, 0), 0.22 * s, 0, TAU, 32, GOLD, maxf(1.5, s * 0.07), true)
			ci.draw_arc(t * Vector2(0.12, 0), 0.22 * s, 0, TAU, 32, col, maxf(1.5, s * 0.07), true)
		"p_paranoid":  # 眼睛
			var eye := []
			for k in 20:
				var a := TAU * k / 20.0
				eye.append(Vector2(cos(a) * 0.42, sin(a) * 0.22 * (1.0 if sin(a) > 0 else 1.0)))
			_poly(ci, t, eye, Color("f4f0e6"))
			_circle(ci, t, Vector2.ZERO, 0.15, Color("5a8a5a"))
			_circle(ci, t, Vector2.ZERO, 0.07, Color("1a1612"))
		"p_zealous":  # 发光的十字架
			for k in 8:
				var a := TAU * k / 8.0 + 0.39
				_line(ci, t, Vector2(cos(a), sin(a)) * 0.3, Vector2(cos(a), sin(a)) * 0.44, Color("f0d070"), 0.04)
			draw(ci, "cross", t.origin, t.get_scale().x * 0.8, Color("f4f0e6"))
		"p_cynical":  # 断了的十字架
			var tt := Transform2D(0.25, t.get_scale() * 0.8, 0.0, t * Vector2(0.04, -0.06))
			_poly(ci, tt, [Vector2(-0.08, -0.45), Vector2(0.08, -0.45), Vector2(0.08, -0.2), Vector2(0.28, -0.2), Vector2(0.28, -0.05), Vector2(-0.28, -0.05), Vector2(-0.28, -0.2), Vector2(-0.08, -0.2)], col)
			_poly(ci, t, [Vector2(-0.07, 0.08), Vector2(0.07, 0.08), Vector2(0.07, 0.44), Vector2(-0.07, 0.44)], col)
		"p_callous":  # 一块冷冰冰的石头
			_poly(ci, t, [Vector2(-0.36, 0.3), Vector2(-0.3, -0.06), Vector2(-0.08, -0.3), Vector2(0.22, -0.26), Vector2(0.38, 0.04), Vector2(0.32, 0.32)], Color("8a9098"))
			_line(ci, t, Vector2(-0.08, -0.3), Vector2(0.0, 0.0), Color("6a7078"), 0.03)
		"p_sadistic":  # 流星锤
			_line(ci, t, Vector2(-0.36, 0.42), Vector2(-0.12, 0.14), WOOD, 0.09)
			for k in 3:
				_circle(ci, t, Vector2(-0.06 + k * 0.08, 0.06 - k * 0.1), 0.03, STEEL)
			for k in 8:
				var a := TAU * k / 8.0
				_line(ci, t, Vector2(0.22, -0.26), Vector2(0.22, -0.26) + Vector2(cos(a), sin(a)) * 0.2, STEEL, 0.04)
			_circle(ci, t, Vector2(0.22, -0.26), 0.13, Color("6a7078"))
		"p_stubborn":  # 牛角
			_circle(ci, t, Vector2(0, 0.12), 0.18, Color("7a5a3a"))
			for sign in [-1.0, 1.0]:
				_poly(ci, t, [Vector2(sign * 0.12, 0.0), Vector2(sign * 0.4, -0.08), Vector2(sign * 0.42, -0.4), Vector2(sign * 0.3, -0.12), Vector2(sign * 0.1, -0.1)], Color("f0e6d0"))
		"p_fickle":  # 风向标
			_line(ci, t, Vector2(0, -0.2), Vector2(0, 0.44), STEEL, 0.05)
			_poly(ci, t, [Vector2(-0.38, -0.24), Vector2(0.24, -0.24), Vector2(0.24, -0.32), Vector2(0.42, -0.2), Vector2(0.24, -0.08), Vector2(0.24, -0.16), Vector2(-0.38, -0.16)], col)
			_circle(ci, t, Vector2(0, -0.2), 0.05, GOLD)
		"p_eccentric":  # 螺旋
			var spiral := PackedVector2Array()
			for k in 60:
				var a := k * 0.32
				spiral.append(t * (Vector2(cos(a), sin(a)) * (0.03 + k * 0.0065)))
			ci.draw_polyline(spiral, Color("c8a0e0"), maxf(1.5, t.get_scale().x * 0.06), true)
		"p_intellect_good":  # 猫头鹰
			_ellipse(ci, t, Vector2(0, 0.06), Vector2(0.3, 0.36), Color("a07a4a"))
			_poly(ci, t, [Vector2(-0.3, -0.18), Vector2(-0.28, -0.44), Vector2(-0.1, -0.24)], Color("a07a4a"))
			_poly(ci, t, [Vector2(0.3, -0.18), Vector2(0.28, -0.44), Vector2(0.1, -0.24)], Color("a07a4a"))
			for x in [-0.13, 0.13]:
				_circle(ci, t, Vector2(x, -0.06), 0.11, Color("f4f0e6"))
				_circle(ci, t, Vector2(x, -0.06), 0.05, Color("1a1612"))
			_poly(ci, t, [Vector2(-0.05, 0.06), Vector2(0.05, 0.06), Vector2(0, 0.16)], GOLD, false)
		"p_intellect_bad":  # 一团雾 (脑子糊涂)
			for v in [Vector2(-0.2, 0.06), Vector2(0.2, 0.06), Vector2(0.0, -0.08), Vector2(-0.06, 0.16), Vector2(0.12, 0.16)]:
				_circle(ci, t, v, 0.2, Color("a8adb4"))
			for v in [Vector2(-0.2, 0.06), Vector2(0.2, 0.06), Vector2(0.0, -0.08), Vector2(-0.06, 0.16), Vector2(0.12, 0.16)]:
				ci.draw_circle(t * v, 0.17 * t.get_scale().x, Color("a8adb4"))
		"p_beauty_good":  # 玫瑰
			_line(ci, t, Vector2(0, 0.08), Vector2(0, 0.46), Color("5a9a50"), 0.05)
			_ellipse(ci, t, Vector2(0.12, 0.28), Vector2(0.1, 0.05), Color("5a9a50"))
			_circle(ci, t, Vector2(0, -0.12), 0.24, Color("c83a4a"))
			var sp := PackedVector2Array()
			for k in 30:
				var a := k * 0.4
				sp.append(t * (Vector2(0, -0.12) + Vector2(cos(a), sin(a)) * (0.02 + k * 0.006)))
			ci.draw_polyline(sp, Color("8a2030"), maxf(1.0, t.get_scale().x * 0.03), true)
		"p_beauty_bad":  # 裂了的镜子
			_line(ci, t, Vector2(0, 0.16), Vector2(0, 0.46), WOOD, 0.08)
			_ellipse(ci, t, Vector2(0, -0.12), Vector2(0.26, 0.3), GOLD)
			_ellipse(ci, t, Vector2(0, -0.12), Vector2(0.2, 0.24), Color("b8c8d4"))
			_line(ci, t, Vector2(-0.12, -0.3), Vector2(0.02, -0.1), Color("3a3a40"), 0.03)
			_line(ci, t, Vector2(0.02, -0.1), Vector2(-0.06, 0.06), Color("3a3a40"), 0.03)
			_line(ci, t, Vector2(0.02, -0.1), Vector2(0.14, -0.04), Color("3a3a40"), 0.03)
		"p_physique_good":  # 鼓起来的胳膊
			_line(ci, t, Vector2(-0.4, 0.22), Vector2(0.06, 0.22), Color("e0b090"), 0.18)
			_line(ci, t, Vector2(0.06, 0.22), Vector2(0.16, -0.24), Color("e0b090"), 0.16)
			_circle(ci, t, Vector2(-0.12, 0.1), 0.15, Color("e0b090"))
			_circle(ci, t, Vector2(0.17, -0.3), 0.12, Color("e0b090"))
		"p_physique_bad":  # 拐杖
			_line(ci, t, Vector2(0, -0.32), Vector2(0, 0.46), Color("c89a68"), 0.08)
			_line(ci, t, Vector2(-0.2, -0.36), Vector2(0.2, -0.36), Color("c89a68"), 0.1)
			_line(ci, t, Vector2(-0.14, 0.04), Vector2(0.0, 0.04), Color("c89a68"), 0.07)
		"p_giant", "p_dwarf":  # 一高一矮两个人 (主角是亮的那个)
			var big := name == "p_giant"
			_figure(ci, t, Vector2(-0.16, 0.44), 0.86, col if big else Color(col, 0.35))
			_figure(ci, t, Vector2(0.22, 0.44), 0.46, col if not big else Color(col, 0.35))
		"p_clubfooted":  # 歪了的靴子
			_poly(ci, t, [Vector2(-0.12, -0.42), Vector2(0.12, -0.42), Vector2(0.12, 0.08), Vector2(0.0, 0.3), Vector2(-0.36, 0.38), Vector2(-0.4, 0.22), Vector2(-0.14, 0.12)], Color("7a5232"))
		"p_hunchbacked":  # 弯着腰的人
			_circle(ci, t, Vector2(0.22, -0.08), 0.11, col)
			_poly(ci, t, [Vector2(0.14, 0.02), Vector2(-0.08, -0.22), Vector2(-0.3, -0.06), Vector2(-0.22, 0.44), Vector2(0.06, 0.44)], col)
		"p_stuttering":  # 断成几截的话 (卷轴条)
			for k in 3:
				var x := -0.36 + k * 0.26
				_poly(ci, t, [Vector2(x, -0.08 + k * 0.04), Vector2(x + 0.18, -0.08 + k * 0.04), Vector2(x + 0.18, 0.08 + k * 0.04), Vector2(x, 0.08 + k * 0.04)], PARCHMENT)
		"p_rowdy":  # 淘气: 木头剑和皮球
			_line(ci, t, Vector2(-0.34, 0.36), Vector2(0.12, -0.38), Color("c89a68"), 0.08)
			_line(ci, t, Vector2(-0.3, 0.12), Vector2(-0.08, 0.26), Color("8a5a32"), 0.07)
			_circle(ci, t, Vector2(0.22, 0.22), 0.17, Color("c84a3a"))
			_line(ci, t, Vector2(0.06, 0.22), Vector2(0.38, 0.22), Color("f4f0e6"), 0.04)
		"p_charming":  # 讨人喜欢: 雏菊
			for k in 8:
				var a := TAU * k / 8.0
				_ellipse(ci, t, Vector2(cos(a), sin(a)) * 0.22 + Vector2(0, -0.06), Vector2(0.1, 0.1), Color("f4f0e6"))
			_circle(ci, t, Vector2(0, -0.06), 0.12, Color("f0c040"))
			_line(ci, t, Vector2(0, 0.2), Vector2(0, 0.46), Color("6aa060"), 0.05)
		"p_curious":  # 好奇: 一把老钥匙
			var s := t.get_scale().x
			ci.draw_arc(t * Vector2(-0.22, -0.18), 0.15 * s, 0, TAU, 24, Color("c8a050"), maxf(1.5, s * 0.07), true)
			_line(ci, t, Vector2(-0.12, -0.08), Vector2(0.34, 0.38), Color("c8a050"), 0.07)
			_line(ci, t, Vector2(0.22, 0.26), Vector2(0.32, 0.16), Color("c8a050"), 0.06)
			_line(ci, t, Vector2(0.3, 0.34), Vector2(0.4, 0.24), Color("c8a050"), 0.06)
		"p_pensive":  # 爱琢磨: 一盏油灯
			_poly(ci, t, [Vector2(-0.36, 0.1), Vector2(0.2, 0.1), Vector2(0.36, -0.02), Vector2(0.26, 0.24), Vector2(-0.3, 0.24)], Color("b07a4a"))
			_line(ci, t, Vector2(-0.36, 0.14), Vector2(-0.44, 0.02), Color("b07a4a"), 0.05)
			_poly(ci, t, [Vector2(0.3, -0.42), Vector2(0.38, -0.2), Vector2(0.3, -0.06), Vector2(0.22, -0.2)], FLAME)
			_poly(ci, t, [Vector2(0.3, -0.28), Vector2(0.34, -0.18), Vector2(0.3, -0.1), Vector2(0.26, -0.18)], FLAME_CORE, false)
		"p_bossy":  # 爱管人: 举起来的小权杖
			_line(ci, t, Vector2(-0.2, 0.44), Vector2(0.14, -0.22), Color("a07040"), 0.08)
			_circle(ci, t, Vector2(0.18, -0.3), 0.12, GOLD)
			_poly(ci, t, [Vector2(0.06, -0.12), Vector2(0.4, 0.0), Vector2(0.06, 0.06)], WAX)
		"p_inbred":  # 近亲繁殖: 枯萎低头的花
			var stem := PackedVector2Array()
			for k in 9:
				var f := k / 8.0
				stem.append(t * Vector2(-0.1 + sin(f * 2.2) * 0.3, 0.46 - f * 0.66))
			ci.draw_polyline(stem, Color("7a8a5a"), maxf(1.5, t.get_scale().x * 0.05), true)
			for k in 5:
				var a := PI * 0.15 + PI * 0.7 * k / 4.0
				_ellipse(ci, t, Vector2(0.2, -0.16) + Vector2(cos(a), sin(a)) * 0.13, Vector2(0.07, 0.11), Color("9a8aa0"))
			_circle(ci, t, Vector2(0.2, -0.16), 0.06, Color("6a6058"))
		# ---- 排解压力的毛病、崩溃后的特点 (第 8 块) ----
		"p_drunkard":  # 酗酒: 冒着泡沫往外淌的木头酒杯
			_poly(ci, t, [Vector2(-0.24, -0.18), Vector2(0.16, -0.18), Vector2(0.13, 0.42), Vector2(-0.21, 0.42)], Color("8a5a32"))
			for y in [-0.04, 0.26]:
				_line(ci, t, Vector2(-0.23, y), Vector2(0.15, y), Color("4a3020"), 0.04)
			ci.draw_arc(t * Vector2(0.18, 0.1), 0.13 * t.get_scale().x, -PI / 2, PI / 2, 12, Color("8a5a32"), maxf(1.5, t.get_scale().x * 0.06), true)
			for v in [Vector2(-0.18, -0.22), Vector2(-0.04, -0.27), Vector2(0.1, -0.22), Vector2(0.2, -0.14)]:
				_circle(ci, t, v, 0.09, Color("f4ecd8"))
			_ellipse(ci, t, Vector2(0.27, 0.0), Vector2(0.035, 0.06), Color("d8a840"))
			_ellipse(ci, t, Vector2(0.33, 0.2), Vector2(0.03, 0.05), Color("d8a840"))
		"p_flagellant":  # 苦修: 打自己的鞭子 (木柄、三根打结的绳子)
			_line(ci, t, Vector2(-0.36, 0.42), Vector2(-0.06, 0.04), WOOD, 0.1)
			for end in [Vector2(0.26, -0.4), Vector2(0.38, -0.12), Vector2(0.3, 0.16)]:
				var mid: Vector2 = (Vector2(-0.06, 0.04) + end) / 2.0 + Vector2(0.04, 0.04)
				_line(ci, t, Vector2(-0.06, 0.04), mid, Color("c8b088"), 0.035)
				_line(ci, t, mid, end, Color("c8b088"), 0.035)
				_circle(ci, t, mid, 0.035, Color("8a6a48"))
				_circle(ci, t, end, 0.045, Color("8a6a48"))
		"p_comfort_eater":  # 暴饮暴食: 一大个圆面包和一块奶酪
			_half_ellipse(ci, t, Vector2(-0.06, 0.2), Vector2(0.36, 0.42), Color("c08a4a"))
			for x in [-0.2, -0.04, 0.12]:
				_line(ci, t, Vector2(x - 0.04, -0.08), Vector2(x + 0.06, 0.06), Color("8a5a2a"), 0.04)
			_poly(ci, t, [Vector2(0.06, 0.44), Vector2(0.44, 0.44), Vector2(0.44, 0.2)], Color("f0c850"))
			_circle(ci, t, Vector2(0.32, 0.38), 0.03, Color("c89a30"))
		"p_inappetetic":  # 茶饭不思: 空碗, 勺子搁在旁边
			_poly(ci, t, [Vector2(-0.38, 0.0), Vector2(0.38, 0.0), Vector2(0.26, 0.26), Vector2(0.1, 0.34), Vector2(-0.1, 0.34), Vector2(-0.26, 0.26)], Color("9a6a40"))
			_ellipse(ci, t, Vector2(0, 0.0), Vector2(0.38, 0.08), Color("4a3020"))
			_line(ci, t, Vector2(-0.1, -0.22), Vector2(0.42, -0.38), Color("b8b0a0"), 0.04)
			_ellipse(ci, t, Vector2(-0.16, -0.2), Vector2(0.09, 0.05), Color("b8b0a0"))
		"p_reclusive":  # 闭门不出: 关上的拱门, 横着一根门闩
			_arch(ci, t, Vector2(0, 0.46), 0.3, 0.9, WOOD)
			for x in [-0.1, 0.1]:
				_line(ci, t, Vector2(x, -0.3), Vector2(x, 0.46), Color("4a3020"), 0.03)
			_line(ci, t, Vector2(-0.36, 0.08), Vector2(0.36, 0.08), Color("5a5a60"), 0.09)
			ci.draw_arc(t * Vector2(0.17, -0.06), 0.06 * t.get_scale().x, 0, TAU, 12, Color("c8c8d0"), maxf(1.0, t.get_scale().x * 0.03), true)
		"p_profligate":  # 乱花钱: 钱币撒得到处都是
			for v in [Vector2(-0.26, 0.28), Vector2(0.0, 0.32), Vector2(0.24, 0.22), Vector2(-0.12, 0.0), Vector2(0.16, -0.08), Vector2(-0.26, -0.26), Vector2(0.08, -0.36)]:
				_circle(ci, t, v, 0.1, GOLD)
				_circle(ci, t, v, 0.045, Color("b8902a"))
			_line(ci, t, Vector2(0.28, -0.3), Vector2(0.42, -0.42), Color(INK, 0.7), 0.03)
			_line(ci, t, Vector2(-0.38, -0.12), Vector2(-0.46, -0.04), Color(INK, 0.7), 0.03)
		"p_journaller":  # 写日记: 打开的本子和一支羽毛笔
			_poly(ci, t, [Vector2(-0.42, -0.2), Vector2(0.0, -0.14), Vector2(0.0, 0.36), Vector2(-0.42, 0.3)], PARCHMENT)
			_poly(ci, t, [Vector2(0.0, -0.14), Vector2(0.42, -0.2), Vector2(0.42, 0.3), Vector2(0.0, 0.36)], PARCHMENT.darkened(0.08))
			for k in 4:
				_line(ci, t, Vector2(-0.34, -0.08 + k * 0.09), Vector2(-0.08, -0.05 + k * 0.09), Color("6a5a48"), 0.02)
			_poly(ci, t, [Vector2(0.1, 0.18), Vector2(0.44, -0.42), Vector2(0.3, -0.12)], Color("f4f0e6"))
			_line(ci, t, Vector2(0.1, 0.18), Vector2(0.06, 0.26), Color("2a2622"), 0.03)
		"p_confider":  # 找人倾诉: 两个人凑在一起说话
			_figure(ci, t, Vector2(-0.18, 0.46), 0.78, col)
			_figure(ci, t, Vector2(0.2, 0.46), 0.7, Color(col, 0.65))
			for k in 3:
				_circle(ci, t, Vector2(-0.02 + k * 0.08, -0.42 + k * 0.03), 0.025, Color("c8b0e0"))
		"p_athletic":  # 拼命练武: 两把交叉的木头练习剑
			_line(ci, t, Vector2(-0.36, 0.4), Vector2(0.32, -0.38), Color("c89a68"), 0.09)
			_line(ci, t, Vector2(0.36, 0.4), Vector2(-0.32, -0.38), Color("b08050"), 0.09)
			_line(ci, t, Vector2(-0.3, 0.16), Vector2(-0.12, 0.32), Color("6a4a2a"), 0.07)
			_line(ci, t, Vector2(0.3, 0.16), Vector2(0.12, 0.32), Color("6a4a2a"), 0.07)
		"p_melancholic":  # 忧郁: 下雨的乌云
			for v in [Vector2(-0.2, -0.1), Vector2(0.06, -0.2), Vector2(0.24, -0.08), Vector2(-0.02, -0.02)]:
				_circle(ci, t, v, 0.17, Color("8a909a"))
			for v in [Vector2(-0.2, 0.2), Vector2(0.0, 0.32), Vector2(0.2, 0.22), Vector2(-0.1, 0.42), Vector2(0.12, 0.44)]:
				_ellipse(ci, t, v, Vector2(0.03, 0.06), Color("7aa0d0"))
		"p_lunatic":  # 疯癫: 月牙 (英语「疯」这个词就是从月亮来的) 和一圈乱转的线
			_circle(ci, t, Vector2(-0.08, -0.04), 0.3, Color("e8d890"))
			ci.draw_circle(t * Vector2(0.06, -0.12), 0.27 * t.get_scale().x, BADGE.stress[0])
			var sp := PackedVector2Array()
			for k in 40:
				var a := k * 0.45
				sp.append(t * (Vector2(0.26, 0.26) + Vector2(cos(a), sin(a)) * (0.01 + k * 0.004)))
			ci.draw_polyline(sp, Color("c8a0e0"), maxf(1.0, t.get_scale().x * 0.03), true)
		# ---- 身体上的 (对犯人的处置) ----
		"p_blind":  # 瞎子: 眼睛上缠着一条布
			_ellipse(ci, t, Vector2(0, 0.0), Vector2(0.36, 0.2), Color("ece6dc"))
			_circle(ci, t, Vector2(0, 0.0), 0.12, Color("b9b4ab"))
			_poly(ci, t, [Vector2(-0.46, -0.16), Vector2(0.46, 0.04), Vector2(0.46, 0.18), Vector2(-0.46, -0.02)], Color("6a5a48"))
			_line(ci, t, Vector2(0.4, 0.12), Vector2(0.3, 0.42), Color("6a5a48"), 0.06)
		"p_eunuch", "p_beardless_eunuch":  # 阉人: 空摇篮上一道红杠 (不能生孩子)
			var rocker := PackedVector2Array()
			for k in 13:
				var a := PI * 0.2 + PI * 0.6 * k / 12.0
				rocker.append(t * (Vector2(cos(a) * 0.44, sin(a) * 0.18 + 0.18)))
			ci.draw_polyline(rocker, WOOD.lightened(0.2), maxf(2.0, t.get_scale().x * 0.07), true)
			_poly(ci, t, [Vector2(-0.34, -0.1), Vector2(0.34, -0.1), Vector2(0.28, 0.22), Vector2(-0.28, 0.22)], WOOD)
			_line(ci, t, Vector2(-0.42, 0.38), Vector2(0.42, -0.38), Color("d04a3a"), 0.08)
		"p_wounded", "p_severely_injured", "p_brutally_mauled":  # 受伤: 交叉的白布条, 血点越多伤越重
			_line(ci, t, Vector2(-0.34, -0.3), Vector2(0.34, 0.3), Color("f0ead8"), 0.16)
			_line(ci, t, Vector2(0.34, -0.3), Vector2(-0.34, 0.3), Color("f0ead8"), 0.16)
			var n: int = {"p_wounded": 1, "p_severely_injured": 2, "p_brutally_mauled": 3}[name]
			for k in n:
				_circle(ci, t, [Vector2(0.0, 0.0), Vector2(-0.24, 0.3), Vector2(0.26, -0.28)][k], 0.08, Color("b02a22"))
		# ---- 名声和出身 (第 12 块): 盾牌上一条从左下到右上的斜杠是欧洲纹章里私生子的记号 ----
		"p_bastard", "p_legitimized", "p_disputed", "p_concubine_child":
			var sh := [Vector2(-0.34, -0.36), Vector2(0.34, -0.36), Vector2(0.34, 0.02), Vector2(0.2, 0.28), Vector2(0, 0.44), Vector2(-0.2, 0.28), Vector2(-0.34, 0.02)]
			if name == "p_disputed":  # 来历有争议: 左右两半颜色不一样, 中间裂开
				_poly(ci, t, [Vector2(-0.38, -0.36), Vector2(-0.04, -0.36), Vector2(-0.1, -0.1), Vector2(-0.02, 0.1), Vector2(-0.06, 0.42), Vector2(-0.24, 0.28), Vector2(-0.38, 0.02)], Color("4a78b0"))
				_poly(ci, t, [Vector2(0.06, -0.36), Vector2(0.38, -0.36), Vector2(0.38, 0.02), Vector2(0.24, 0.28), Vector2(0.04, 0.42), Vector2(0.08, 0.1), Vector2(0.0, -0.1)], Color("a8402f"))
			else:
				_poly(ci, t, sh, Color("4a78b0"))
				if name == "p_concubine_child":  # 妾生的: 盾牌上一颗小星
					_circle(ci, t, Vector2(0.0, -0.02), 0.15, Color("ece6d6"))
				else:
					_line(ci, t, Vector2(-0.24, 0.2), Vector2(0.3, -0.3), Color("ece6d6"), 0.12)
				if name == "p_legitimized":  # 立为合法: 上面加一顶小王冠
					_crown(ci, Transform2D(0.0, t.get_scale() * 0.5, 0.0, t * Vector2(0, -0.36)), GOLD, 0)
		"p_disinherited":  # 剥夺继承权: 王冠上一道红杠
			_crown(ci, t, GOLD, 1)
			_line(ci, t, Vector2(-0.38, 0.34), Vector2(0.38, -0.34), Color("c0392b"), 0.12)
		"p_denounced":  # 被族里谴责: 光秃秃的树
			_line(ci, t, Vector2(0, 0.44), Vector2(0, -0.1), WOOD, 0.1)
			_line(ci, t, Vector2(0, 0.1), Vector2(-0.28, -0.2), WOOD, 0.06)
			_line(ci, t, Vector2(0, 0.0), Vector2(0.28, -0.3), WOOD, 0.06)
			_line(ci, t, Vector2(0, -0.1), Vector2(-0.08, -0.42), WOOD, 0.06)
			_line(ci, t, Vector2(-0.16, -0.08), Vector2(-0.34, -0.02), WOOD, 0.04)
			_line(ci, t, Vector2(0.16, -0.18), Vector2(0.34, -0.08), WOOD, 0.04)
		"p_excommunicated":  # 被逐出教会: 十字架上一道红杠
			_poly(ci, t, [Vector2(-0.07, -0.44), Vector2(0.07, -0.44), Vector2(0.07, 0.44), Vector2(-0.07, 0.44)], Color("ece6d6"))
			_poly(ci, t, [Vector2(-0.28, -0.22), Vector2(0.28, -0.22), Vector2(0.28, -0.08), Vector2(-0.28, -0.08)], Color("ece6d6"))
			_line(ci, t, Vector2(-0.38, 0.34), Vector2(0.38, -0.34), Color("c0392b"), 0.12)
		"p_adulterer":  # 通奸: 断成两半的结婚戒指
			var wd := maxf(2.0, t.get_scale().x * 0.1)
			ci.draw_arc(t * Vector2(-0.1, 0.02), 0.3 * t.get_scale().x, PI * 0.62, PI * 1.42, 20, GOLD, wd, true)
			ci.draw_arc(t * Vector2(0.1, 0.02), 0.3 * t.get_scale().x, -PI * 0.38, PI * 0.42, 20, GOLD, wd, true)
			_poly(ci, t, [Vector2(0.0, -0.46), Vector2(0.09, -0.36), Vector2(0.0, -0.26), Vector2(-0.09, -0.36)], WAX)
		"p_fornicator":  # 私通: 面具
			_poly(ci, t, [Vector2(-0.44, -0.2), Vector2(-0.14, -0.24), Vector2(0, -0.14), Vector2(0.14, -0.24), Vector2(0.44, -0.2), Vector2(0.36, 0.12), Vector2(0.16, 0.2), Vector2(0, 0.06), Vector2(-0.16, 0.2), Vector2(-0.36, 0.12)], Color("7a3a5a"))
			_ellipse(ci, t, Vector2(-0.2, -0.02), Vector2(0.09, 0.06), Color("1c1410"))
			_ellipse(ci, t, Vector2(0.2, -0.02), Vector2(0.09, 0.06), Color("1c1410"))
			_line(ci, t, Vector2(0.36, 0.1), Vector2(0.42, 0.42), GOLD, 0.05)
		"p_round_shield":  # 圆盾 (武力)
			_circle(ci, t, Vector2.ZERO, 0.42, Color("8a5a3a"))
			for k in 6:
				var a := TAU * k / 6.0
				_line(ci, t, Vector2.ZERO, Vector2(cos(a), sin(a)) * 0.4, Color("6a4228"), 0.03)
			_circle(ci, t, Vector2.ZERO, 0.13, STEEL)
		_:
			return false
	return true


## 小人 (站着的人), foot 是脚底中间, h 是高
static func _figure(ci: CanvasItem, t: Transform2D, foot: Vector2, h: float, col: Color) -> void:
	var w := h * 0.3
	_circle(ci, t, foot + Vector2(0, -h * 0.86), h * 0.13, col)
	_poly(ci, t, [foot + Vector2(-w / 2, -h * 0.7), foot + Vector2(w / 2, -h * 0.7), foot + Vector2(w * 0.4, 0), foot + Vector2(-w * 0.4, 0)], col, false)


## 钱袋
static func _scroll_sack(ci: CanvasItem, t: Transform2D, o: Vector2, col: Color) -> void:
	_poly(ci, t, [o + Vector2(-0.1, -0.24), o + Vector2(0.1, -0.24), o + Vector2(0.26, 0.1), o + Vector2(0.2, 0.34), o + Vector2(-0.2, 0.34), o + Vector2(-0.26, 0.1)], Color("b08a5a"))
	_line(ci, t, o + Vector2(-0.12, -0.2), o + Vector2(0.12, -0.2), WAX, 0.05)


# ---- 纹章 (盾牌上的图案): 底色 + 一种图案 ----

const DESIGNS := 9


## 盾牌的形状 (上面平, 下面尖)
static func shield_points(r: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	var left := PackedVector2Array()
	for k in range(0, 13):
		var f := k / 12.0
		var a := Vector2(r.end.x, r.position.y + r.size.y * 0.5)
		var b := Vector2(r.end.x, r.position.y + r.size.y * 0.85)
		var c := Vector2(r.get_center().x, r.end.y)
		pts.append(a.lerp(b, f).lerp(b.lerp(c, f), f))
	for k in range(1, 13):
		var f := k / 12.0
		var a := Vector2(r.get_center().x, r.end.y)
		var b := Vector2(r.position.x, r.position.y + r.size.y * 0.85)
		var c := Vector2(r.position.x, r.position.y + r.size.y * 0.5)
		left.append(a.lerp(b, f).lerp(b.lerp(c, f), f))
	pts.append_array(left)
	return pts


## 画一面纹章盾: design 是第几种图案 (十字、斜十字、人字纹、横带、竖带、斜带、四分、半分、镶边)
static func arms(ci: CanvasItem, r: Rect2, design: int, field: Color, metal: Color) -> void:
	var shape := shield_points(r)
	ci.draw_colored_polygon(shape, Color.from_hsv(field.h, field.s * 0.55, field.v * 0.9))
	var x0 := r.position.x
	var y0 := r.position.y
	var w := r.size.x
	var h := r.size.y
	var band := w * 0.22
	var cx := r.get_center().x
	var charge: Array = []
	match design % DESIGNS:
		0:  # 十字
			charge = [_rect_pts(cx - band / 2, y0, band, h), _rect_pts(x0, y0 + h * 0.38 - band / 2, w, band)]
		1:  # 斜十字
			charge = [_band(Vector2(x0, y0), Vector2(r.end.x, r.end.y), band), _band(Vector2(r.end.x, y0), Vector2(x0, r.end.y), band)]
		2:  # 人字纹
			var top := y0 + h * 0.3
			var low := y0 + h * 0.72
			charge = [PackedVector2Array([Vector2(x0, low), Vector2(cx, top), Vector2(r.end.x, low),
					Vector2(r.end.x, low + band), Vector2(cx, top + band), Vector2(x0, low + band)])]
		3:  # 横带
			charge = [_rect_pts(x0, y0 + h * 0.36, w, h * 0.24)]
		4:  # 竖带
			charge = [_rect_pts(cx - w * 0.16, y0, w * 0.32, h)]
		5:  # 斜带
			charge = [_band(Vector2(x0, y0), Vector2(r.end.x, y0 + w), band * 1.2)]
		6:  # 四分
			charge = [_rect_pts(cx, y0, w / 2, h * 0.45), _rect_pts(x0, y0 + h * 0.45, w / 2, h)]
		7:  # 半分 (右边一半)
			charge = [_rect_pts(cx, y0, w / 2, h)]
		8:  # 镶边
			var inner := Geometry2D.offset_polygon(shape, -w * 0.12)
			ci.draw_colored_polygon(shape, metal)
			if not inner.is_empty():
				ci.draw_colored_polygon(inner[0], field)
	for piece in charge:
		for clipped in Geometry2D.intersect_polygons(shape, piece):
			ci.draw_colored_polygon(clipped, metal)
	var outline := shape.duplicate()
	outline.append(shape[0])
	ci.draw_polyline(outline, Color("b3a07b"), maxf(1.5, w * 0.035), true)


## 这个国家用哪种图案、什么金属色 (按国家的编号固定下来)
static func realm_arms(ci: CanvasItem, r: Rect2, realm: Dictionary) -> void:
	var i: int = realm.index
	arms(ci, r, i % DESIGNS, realm.color, charge_color(realm.color, i))


## 图案的颜色: 金或银轮着用; 底色太浅 (跟金银分不清) 就用深色
static func charge_color(field: Color, i: int) -> Color:
	if field.get_luminance() > 0.5:
		return SABLE
	return GOLD if (i / DESIGNS) % 2 == 0 else SILVER


# ---- 画图用的小工具 (坐标是 -0.5 到 0.5 的方块里) ----

static func _heart_pts() -> Array:
	var pts := []
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * 0.025 + Vector2(0, -0.02))
	return pts


static func _poly(ci: CanvasItem, t: Transform2D, pts: Array, col: Color, outline := true) -> void:
	var p := PackedVector2Array()
	for v in pts:
		p.append(t * v)
	ci.draw_colored_polygon(p, col)
	if outline:
		p.append(p[0])
		ci.draw_polyline(p, OUTLINE, maxf(1.0, t.get_scale().x * 0.035), true)


static func _line(ci: CanvasItem, t: Transform2D, a: Vector2, b: Vector2, col: Color, width: float) -> void:
	ci.draw_line(t * a, t * b, col, maxf(1.0, t.get_scale().x * width), true)


static func _circle(ci: CanvasItem, t: Transform2D, c: Vector2, r: float, col: Color) -> void:
	var s := t.get_scale().x
	ci.draw_circle(t * c, r * s, col)
	ci.draw_arc(t * c, r * s, 0, TAU, 24, OUTLINE, maxf(1.0, s * 0.035), true)


static func _ellipse(ci: CanvasItem, t: Transform2D, c: Vector2, radius: Vector2, col: Color) -> void:
	var pts := []
	for k in 20:
		var a := TAU * k / 20.0
		pts.append(c + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	_poly(ci, t, pts, col)


## 上半个椭圆 (人的肩膀)
static func _half_ellipse(ci: CanvasItem, t: Transform2D, c: Vector2, radius: Vector2, col: Color) -> void:
	var pts := []
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(c + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	_poly(ci, t, pts, col)


## 拱门 (门洞)
static func _arch(ci: CanvasItem, t: Transform2D, bottom: Vector2, half_w: float, h: float, col: Color) -> void:
	var pts := [bottom + Vector2(-half_w, 0)]
	for k in 9:
		var a := PI + PI * k / 8.0
		pts.append(bottom + Vector2(cos(a) * half_w, -h + half_w + sin(a) * half_w))
	pts.append(bottom + Vector2(half_w, 0))
	_poly(ci, t, pts, col, false)


## 卷轴: 一张羊皮纸, 上下卷起来
static func _scroll(ci: CanvasItem, t: Transform2D, r: Rect2, col: Color) -> void:
	_poly(ci, t, [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], col)
	_ellipse(ci, t, Vector2(r.get_center().x, r.position.y), Vector2(r.size.x * 0.56, 0.06), col.darkened(0.15))
	_ellipse(ci, t, Vector2(r.get_center().x, r.end.y), Vector2(r.size.x * 0.56, 0.06), col.darkened(0.15))


static func _rect_pts(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


## 从 a 到 b 的一条带子
static func _band(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var n := (b - a).normalized()
	var side := Vector2(-n.y, n.x) * width / 2.0
	a -= n * width
	b += n * width
	return PackedVector2Array([a + side, b + side, b - side, a - side])


static func _crown(ci: CanvasItem, t: Transform2D, col: Color, kind: int) -> void:
	var band_top := 0.12
	if kind == 1:  # 公爵的小冠: 矮, 三片叶子
		_poly(ci, t, [Vector2(-0.4, 0.3), Vector2(-0.4, 0.05), Vector2(0.4, 0.05), Vector2(0.4, 0.3)], col)
		for x in [-0.26, 0.0, 0.26]:
			_poly(ci, t, [Vector2(x - 0.1, 0.06), Vector2(x, -0.16), Vector2(x + 0.1, 0.06)], col)
		band_top = 0.05
	else:
		_poly(ci, t, [Vector2(-0.42, 0.32), Vector2(-0.42, -0.2), Vector2(-0.22, 0.02), Vector2(0, -0.3),
				Vector2(0.22, 0.02), Vector2(0.42, -0.2), Vector2(0.42, 0.32)], col)
		for p in [Vector2(-0.42, -0.24), Vector2(0, -0.34), Vector2(0.42, -0.24)]:
			_circle(ci, t, p, 0.06, col.lightened(0.3))
		if kind == 2:  # 皇冠: 上面一道拱, 顶上一个十字
			var arc := []
			for k in 9:
				var a := PI + PI * k / 8.0
				arc.append(Vector2(cos(a) * 0.3, -0.1 + sin(a) * 0.28))
			for k in 8:
				_line(ci, t, arc[k], arc[k + 1], col.darkened(0.2), 0.06)
			_line(ci, t, Vector2(0, -0.38), Vector2(0, -0.5), col, 0.06)
			_line(ci, t, Vector2(-0.06, -0.45), Vector2(0.06, -0.45), col, 0.06)
	_line(ci, t, Vector2(-0.38, band_top + 0.1), Vector2(0.38, band_top + 0.1), WAX, 0.06)
