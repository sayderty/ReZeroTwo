extends Control

const GOLD = Color("f3c98d")
const IVORY = Color("fff5df")
const SEAGLASS = Color("8ce6d6")
const CRIMSON = Color("ff5453")
const AMBER = Color("ff9f3f")
const FADE = Color("b8c5c6")
const INK = Color("0a141e")
const PANEL = Color("09151fe3")
const SERIF = preload("res://art/DejaVuSerif.ttf")
var game
var buttons = []


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func label_at(p, words, sz = 20, tint = IVORY, align = 0, display = false):
	var font = SERIF if display else ThemeDB.fallback_font
	var w = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var start = p - Vector2(align * w, 0)
	draw_string_outline(font, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color("060c1494"))
	draw_string(font, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, tint)


func stroke(a, b, color, width = 1.5):
	draw_line(a, b, color, width, true)


func diamond(p, r, color, fill = false):
	var points = PackedVector2Array(
		[
			p + Vector2.UP * r,
			p + Vector2.RIGHT * r,
			p + Vector2.DOWN * r,
			p + Vector2.LEFT * r,
			p + Vector2.UP * r
		]
	)
	if fill:
		draw_colored_polygon(points, color)
	else:
		draw_polyline(points, color, 1.8, true)


func plate(rect):
	draw_rect(rect, PANEL)
	stroke(rect.position, rect.position + Vector2(rect.size.x, 0), Color("eac48b96"))
	stroke(rect.end - Vector2(rect.size.x, 0), rect.end, Color("eac48b47"))


func bar(p, w, progress, tint):
	draw_rect(Rect2(p, Vector2(w, 5)), Color("25353c"))
	draw_rect(Rect2(p, Vector2(w * clampf(progress, 0., 1.), 5)), tint)
	for i in 3:
		stroke(p + Vector2((i + 1) * w / 4, 0), p + Vector2((i + 1) * w / 4, 5), INK, 1.)


func body(p):
	for id in ["head", "chest", "left", "right", "leg_l", "leg_r"]:
		var shape_points = []
		var pt = Vector2.ZERO
		var m = -1 if id in ["left", "leg_l"] else 1
		var color = Color("d9dfd9") if not id in game.gone else Color("010407")
		match id:
			"head":
				draw_circle(p + Vector2(0, -62), 10., color, true, -1, true)
				pt = Vector2(0, -62)
			"chest":
				shape_points = [
					[-6, -52],
					[-7, -48],
					[-18, -44],
					[-15, -24],
					[-11, -10],
					[-14, 1],
					[0, 6],
					[14, 1],
					[11, -10],
					[15, -24],
					[18, -44],
					[7, -48],
					[6, -52]
				]
				pt = Vector2(0, -31)
			"left", "right":
				shape_points = [
					[20, -44],
					[26, -40],
					[29, -16],
					[35, 4],
					[33, 14],
					[28, 11],
					[26, 2],
					[20, -13],
					[17, -26]
				]
				pt = Vector2(24, -19)
			_:
				shape_points = [
					[2, 8],
					[14, 4],
					[16, 21],
					[14, 38],
					[16, 52],
					[14, 70],
					[18, 76],
					[8, 76],
					[5, 53],
					[6, 37],
					[2, 22]
				]
				pt = Vector2(10, 32)
		var points = PackedVector2Array()
		for q in shape_points:
			points.append(p + Vector2(m * q[0], q[1]))
		if points.size() > 2:
			draw_colored_polygon(points, color)
		pt.x *= m
		if id in game.broken:
			diamond(p + pt + Vector2(0, -10), 6, AMBER, true)
		if id in game.bleed:
			draw_circle(p + pt, 10 + sin(game.tick * .16) * 3, Color("ec3d3f60"), true, -1, true)
			draw_circle(p + pt, 5., CRIMSON, true, -1, true)
		if id in game.gone:
			stroke(p + pt - Vector2(5, 5), p + pt + Vector2(5, 5), CRIMSON, 2)
			stroke(p + pt - Vector2(5, -5), p + pt + Vector2(5, -5), CRIMSON, 2)


func condition():
	var p = Vector2(46, size.y - 215)
	plate(Rect2(p, Vector2(343, 175)))
	body(p + Vector2(57, 85))
	stroke(p + Vector2(103, 21), p + Vector2(103, 153), Color("ffffff33"), 1)
	label_at(p + Vector2(127, 34), "ЗДОРОВЬЕ", 15, GOLD)
	label_at(p + Vector2(318, 36), str(ceili(game.hp)), 26, IVORY, 1, true)
	bar(p + Vector2(127, 49), 191, game.hp * .01, CRIMSON if game.bleed.size() else IVORY)
	label_at(p + Vector2(127, 84), "ВЫНОСЛИВОСТЬ", 15, FADE)
	bar(p + Vector2(127, 96), 191, game.stamina * .01, SEAGLASS)
	if game.guard_ticks > 0:
		bar(p + Vector2(127, 106), 191, 1. - game.guard_ticks / 57., GOLD)
	var state = "Бинты    %d    [ B ]" % game.bandages
	var color = IVORY
	if game.hold_bandage > 0:
		state = "Перевязка…"
		color = SEAGLASS
	elif game.bleed.size() > 0:
		state = "Кровотечение  ·  B  × %d" % game.bandages
		color = CRIMSON
	elif game.broken.size() > 0:
		state = "Перелом   /   Бинты  × %d" % game.bandages
		color = AMBER
	label_at(p + Vector2(127, 141), state, 16, color)
	if game.crawling():
		label_at(p - Vector2(0, 14), "Только ползком", 18, AMBER)


func compass():
	var p = Vector2(46, 45)
	plate(Rect2(p, Vector2(449, 105)))
	diamond(p + Vector2(32, 34), 10, GOLD)
	diamond(p + Vector2(32, 34), 4, GOLD, true)
	label_at(p + Vector2(58, 44), game.zone, 29, IVORY, 0, true)
	label_at(p + Vector2(24, 81), game.objective, 18, SEAGLASS)
	var time_sec = int(game.tick / 60.)
	var clock = "%02d:%02d" % [int(time_sec / 60.), time_sec % 60]
	var end = Vector2(size.x - 46, 45)
	plate(Rect2(end - Vector2(224, 0), Vector2(224, 105)))
	label_at(end + Vector2(-201, 33), "ПЕТЛЯ   %02d" % game.loop, 16, GOLD)
	label_at(end + Vector2(-24, 73), clock, 34, IVORY, 1, true)
	label_at(end + Vector2(-201, 73), "до 02:30" if game.tick < 9000 else "прилив", 16, FADE)
	var aim = game.camera.to_local(game.waypoint)
	var angle = atan2(aim.x, -aim.z)
	var mid = Vector2(size.x * .5, 77)
	draw_rect(Rect2(mid - Vector2(231, 30), Vector2(462, 71)), Color("09141ca1"))
	stroke(mid - Vector2(212, 0), mid + Vector2(212, 0), Color("fff2db80"))
	for i in range(-9, 10):
		var a = mid + Vector2(i * 22, 0)
		stroke(a, a - Vector2(0, 12 if i % 3 == 0 else 5), FADE, 1.)
	var marker = mid + Vector2(clampf(angle * 153., -206., 206.), 0)
	diamond(marker, 11, INK, true)
	diamond(marker, 10, GOLD)
	diamond(marker, 4, GOLD, true)
	label_at(marker + Vector2(0, 29), "%d м" % ceili(aim.length()), 15, IVORY, .5)


func dialogue():
	var mid = size * .5
	if game.prompt != "" and not game.hold_bandage:
		var p = mid + Vector2(0, 82)
		plate(Rect2(p - Vector2(204, 31), Vector2(408, 48)))
		label_at(p, "[ E ]    " + game.prompt, 19, IVORY, .5)
	if game.warning != "":
		var p = mid - Vector2(0, 129)
		draw_rect(Rect2(p - Vector2(260, 30), Vector2(520, 49)), Color("501317e6"))
		label_at(p, game.warning, 18, IVORY, .5)
	if game.speech_left > 0:
		var p = Vector2(mid.x, size.y - 109)
		var w = minf(size.x - 840., 840.)
		plate(Rect2(p - Vector2(w * .5, 44), Vector2(w, 92)))
		label_at(p - Vector2(0, 12), game.speaker, 16, GOLD, .5)
		var font = ThemeDB.fallback_font
		var tw = font.get_string_size(game.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		var fs = mini(21, floori(21 * (w - 26) / maxf(1, tw)))
		label_at(p + Vector2(0, 25), game.text, fs, IVORY, .5)
	if game.speech_left <= 0 and game.tick < 1700:
		label_at(
			Vector2(mid.x, size.y - 67),
			"WASD   идти       SHIFT   бег       ПРОБЕЛ   рывок       E   действие       ESC   меню",
			17,
			IVORY,
			.5
		)
	if game.has_key:
		diamond(Vector2(size.x - 75, size.y - 74), 18, GOLD)
		diamond(Vector2(size.x - 75, size.y - 74), 8, SEAGLASS, true)
		label_at(Vector2(size.x - 112, size.y - 68), "Ключ от ворот", 17, IVORY, 1)


func button(id, r, title, checked = false):
	var pointer = get_local_mouse_position()
	var hot = r.has_point(pointer)
	var bg = Color("235153") if checked else Color("182b36")
	if hot:
		bg = bg.lightened(.14)
	draw_rect(r, bg)
	draw_rect(r, GOLD if hot else (SEAGLASS if checked else Color("6997987a")), false, 1.6)
	label_at(r.get_center() + Vector2(0, 7), title, 19, IVORY, .5)
	buttons.append([id, r])


func settings():
	draw_rect(Rect2(Vector2.ZERO, size), Color("030d16cc"))
	var p = size * .5 - Vector2(402, 337)
	plate(Rect2(p, Vector2(804, 674)))
	label_at(p + Vector2(48, 57), "Н У Л Е В О Й     П Р И Л И В", 16, GOLD)
	label_at(p + Vector2(46, 121), "Пауза", 52, IVORY, 0, true)
	label_at(p + Vector2(756, 108), "F11    На весь экран", 17, FADE, 1)
	label_at(p + Vector2(48, 178), "КАЧЕСТВО ГРАФИКИ", 16, SEAGLASS)
	var rig = game.rig
	for i in 4:
		button(i, Rect2(p + Vector2(48 + i * 180, 201), Vector2(168, 55)), rig.LABELS[i], rig.quality == i)
	for i in 3:
		var row = p + Vector2(48, 305 + i * 59)
		var yes = [rig.fog, rig.shadows, rig.taa][i]
		label_at(row, ["Объёмный туман", "Динамические тени", "Сглаживание TAA"][i], 21)
		button(i + 4, Rect2(row + Vector2(578, -29), Vector2(130, 42)), "Вкл." if yes else "Выкл.", yes)
	label_at(
		p + Vector2(48, 491),
		"WASD  Ходьба      Shift  Бег      Пробел  Рывок      Q  Блок      E  Действие",
		17,
		FADE
	)
	label_at(
		p + Vector2(48, 523), "B  Бинт       Красная точка  Кровь       Оранжевый ромб  Перелом", 17, FADE
	)
	button(7, Rect2(p + Vector2(48, 578), Vector2(300, 54)), "Продолжить    ESC", true)
	button(8, Rect2(p + Vector2(363, 578), Vector2(220, 54)), "Новая петля")
	button(9, Rect2(p + Vector2(598, 578), Vector2(158, 54)), "Выйти")


func _input(event):
	if not game or not game.menu:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		game.pause_game(false)
		return
	if event is InputEventMouseMotion:
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for pair in buttons:
			if not pair[1].has_point(event.position):
				continue
			var rig = game.rig
			match pair[0]:
				0, 1, 2, 3:
					rig.preset(pair[0])
				4:
					rig.fog = not rig.fog
					rig.apply()
				5:
					rig.shadows = not rig.shadows
					rig.apply()
				6:
					rig.taa = not rig.taa
					rig.apply()
				7:
					game.pause_game(false)
				8:
					game.pause_game(false)
					game.loop += 1
					game.start_loop()
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				9:
					get_tree().quit()
			get_viewport().set_input_as_handled()
			queue_redraw()
			return


func _draw():
	if not game or not game.rig:
		return
	var mid = size * .5
	buttons.clear()
	if game.menu:
		settings()
	elif game.victory:
		draw_rect(Rect2(Vector2.ZERO, size), Color("051822ce"))
		diamond(mid - Vector2(0, 147), 33, GOLD)
		diamond(mid - Vector2(0, 147), 13, SEAGLASS, true)
		label_at(mid - Vector2(0, 56), "С Е В Е Р И Н    /    П Е Т Л Я   %02d" % game.loop, 17, GOLD, .5)
		label_at(mid + Vector2(0, 25), "Ворота открыты", 62, IVORY, .5, true)
		label_at(mid + Vector2(0, 81), "Вода отступила. На этот раз доки уцелели.", 24, SEAGLASS, .5)
		label_at(mid + Vector2(0, 170), "R   Новая петля          ESC   Меню", 18, FADE, .5)
	elif game.death:
		var alpha = smoothstep(143., 70., float(game.death))
		draw_rect(Rect2(Vector2.ZERO, size), Color(.033, .009, .021, alpha * .85))
		label_at(mid - Vector2(0, 61), "П Е Т Л Я    %02d" % game.loop, 18, GOLD, .5)
		label_at(mid + Vector2(0, 14), game.reason, 54, IVORY, .5, true)
		label_at(mid + Vector2(0, 69), "Время отступает", 22, FADE, .5)
	else:
		compass()
		condition()
		dialogue()
		draw_circle(mid, 4, Color("07141bad"), true, -1, true)
		draw_circle(mid, 2.4, IVORY, true, -1, true)
		if game.hold_bandage > 0:
			draw_arc(mid, 29, -PI * .5, TAU * (1. - game.hold_bandage / 69.) - PI * .5, 48, SEAGLASS, 4, true)
