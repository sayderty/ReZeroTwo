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


# The diagnostic silhouette is drawn in anatomical regions. Positions, long
# bones and rib arcs share the same local coordinates at every screen size.
const HEAD = [
	[0, -101],
	[10, -98],
	[14, -90],
	[13, -79],
	[8, -71],
	[0, -68],
	[-8, -71],
	[-13, -79],
	[-14, -90],
	[-10, -98]
]
const CHEST = [
	[-6, -72],
	[-9, -65],
	[-24, -60],
	[-23, -48],
	[-18, -35],
	[-15, -19],
	[-20, -7],
	[-18, 1],
	[-9, 7],
	[0, 9],
	[9, 7],
	[18, 1],
	[20, -7],
	[15, -19],
	[18, -35],
	[23, -48],
	[24, -60],
	[9, -65],
	[6, -72]
]
const ARM = [
	[21, -60],
	[29, -59],
	[34, -49],
	[37, -29],
	[42, -17],
	[45, -4],
	[50, 3],
	[50, 12],
	[46, 17],
	[43, 15],
	[41, 7],
	[38, 9],
	[38, -1],
	[29, -17],
	[28, -27],
	[23, -38],
	[20, -51]
]
const LEG = [
	[2, 6],
	[12, 3],
	[19, -3],
	[22, 14],
	[18, 40],
	[19, 54],
	[16, 73],
	[16, 88],
	[23, 96],
	[21, 100],
	[9, 99],
	[8, 89],
	[7, 72],
	[5, 55],
	[7, 43],
	[3, 29]
]
const ALERT = Color("f6d350")
const XRAY = Color("a7dedc")


func region_color(id):
	if id in game.gone:
		return Color("16222a")
	if id in game.bleed:
		return CRIMSON
	if id in game.broken:
		return ALERT
	return XRAY


func contour(center, points, side):
	var result = PackedVector2Array()
	for q in points:
		result.append(Vector2(q[0] * side, q[1]) + center)
	# Two corner-cutting passes preserve the silhouette while rounding joints.
	for pass_id in 2:
		var next = PackedVector2Array()
		for j in result.size():
			var a = result[j]
			var b = result[(j + 1) % result.size()]
			next.append(a.lerp(b, .25))
			next.append(a.lerp(b, .75))
		result = next
	return result


func region(center, id, points, side = 1):
	var path = contour(center, points, side)
	var col = region_color(id)
	var alarm = id in game.bleed or id in game.broken
	var pulse = .56 + .11 * sin(game.tick * .175) if alarm else .13
	draw_colored_polygon(path, Color(col, .9 if id in game.gone else pulse))
	path.append(path[0])
	if alarm and not id in game.gone:
		draw_polyline(path, Color(col, .17), 7., true)
	draw_polyline(path, Color(CRIMSON if id in game.gone else col, .5 if not alarm else .86), 1.25, true)


func bone_line(a, b, shade, width = 2.):
	stroke(a, b, Color(shade, .21), width + 2.6)
	stroke(a, b, Color(shade, .86), width)
	for end in [a, b]:
		draw_circle(end, width * .86, Color(shade, .74), true, -1, true)


func body(p):
	region(p, "head", HEAD)
	region(p, "chest", CHEST)
	if not "head" in game.gone:
		draw_arc(p + Vector2(0, -88), 9.2, PI * .93, PI * 2.08, 18, Color(XRAY, .54), 2., true)
		for s in [-1, 1]:
			draw_circle(p + Vector2(4.7 * s, -84), 3.12, Color("193342cf"), true, -1, true)
		stroke(p + Vector2(-5, -76), p + Vector2(5, -76), Color(XRAY, .67), 1.6)
	for j in 17:
		draw_rect(Rect2(p + Vector2(-1.85, j * 4 - 68), Vector2(3.7, 3)), Color(XRAY, .64))
	for s in [-1, 1]:
		var arm = "left" if s < 0 else "right"
		var leg = "leg_l" if s < 0 else "leg_r"
		region(p, arm, ARM, s)
		region(p, leg, LEG, s)
		bone_line(p + Vector2(2 * s, -57), p + Vector2(20 * s, -55), XRAY, 1.45)
		for i in 6:
			var start = p + Vector2(2 * s, -53 + i * 4)
			var end = start + Vector2((15 - i * .5) * s, 4)
			var rib = PackedVector2Array()
			for j in 12:
				var u = j / 11.
				rib.append(start.lerp(end, u) + Vector2(0, -sin(PI * u) * 3.2))
			draw_polyline(rib, Color(XRAY, .63), 1.46, true)
		var hip = p + Vector2(11 * s, 1)
		bone_line(p + Vector2(0, -7), p + Vector2(13 * s, -12), XRAY, 2.1)
		bone_line(p + Vector2(13 * s, -12), hip, XRAY, 3.8)
		if not arm in game.gone:
			var elbow = p + Vector2(32 * s, -27)
			var wrist = p + Vector2(42 * s, -1)
			bone_line(p + Vector2(27 * s, -53), elbow, XRAY, 2.66)
			for offset in [-1.6, 1.6]:
				bone_line(elbow + Vector2(offset, 3), wrist + Vector2(offset, 0), XRAY, 1.25)
			for i in 4:
				stroke(
					wrist + Vector2(s * (i - 1), 2),
					wrist + Vector2(s * (2 * i - 1), 12 + sin(i) * 2),
					Color(XRAY, .71),
					1.
				)
			if arm in game.broken:
				diamond(elbow, 5., ALERT, true)
		else:
			stroke(p + Vector2(22 * s, -45), p + Vector2(34 * s, -52), CRIMSON, 2.4)
		if not leg in game.gone:
			var knee = p + Vector2(12 * s, 42)
			var ankle = p + Vector2(12 * s, 87)
			bone_line(hip + Vector2(0, 4), knee - Vector2(0, 4), XRAY, 3.7)
			draw_circle(knee, 3.54, Color(IVORY, .67), true, -1, true)
			bone_line(knee + Vector2(-s, 5), ankle, XRAY, 2.75)
			bone_line(knee + Vector2(s * 5, 6), ankle + Vector2(s * 2, 0), XRAY, 1.24)
			bone_line(ankle + Vector2(0, 3), ankle + Vector2(s * 6, 9), XRAY, 2.)
			if leg in game.broken:
				diamond(knee, 5.3, ALERT, true)
		else:
			stroke(p + Vector2(4 * s, 13), p + Vector2(20 * s, 6), CRIMSON, 2.4)
	var heart = p + Vector2(6, -41)
	draw_circle(heart, 3.2 + maxf(0., sin(game.tick * .15)) * 1.45, Color(CRIMSON, .85), true, -1, true)


func condition():
	var p = Vector2(39, size.y - 274)
	var active = game.bleed.size() > 0
	var fracture = game.broken.size() > 0
	var accent = CRIMSON if active else (ALERT if fracture else SEAGLASS)
	draw_rect(Rect2(p, Vector2(354, 237)), Color("06151ed4"))
	stroke(p, p + Vector2(354, 0), Color(accent, .63))
	stroke(p + Vector2(0, 237), p + Vector2(354, 237), Color(accent, .25))
	var center = p + Vector2(70, 118)
	for i in range(-10, 11):
		var y = i * 10
		for s in [-1, 1]:
			stroke(
				center + Vector2(59 * s, y),
				center + Vector2((54 if i % 5 == 0 else 56) * s, y),
				Color(XRAY, .31),
				1.
			)
	body(center)
	var col = p + Vector2(142, 0)
	label_at(col + Vector2(0, 30), "СОСТОЯНИЕ", 14, FADE)
	var msg = "Стабильно"
	if game.crawling():
		msg = "Только ползком"
	elif game.gone.size():
		msg = "Потеря конечности"
	elif fracture:
		msg = "Перелом"
	if active:
		msg = "Кровотечение"
	label_at(col + Vector2(0, 62), msg, 18, accent, 0, true)
	label_at(col + Vector2(0, 91), "%d%%" % ceili(game.hp), 21, IVORY)
	var wave = PackedVector2Array()
	for i in 105:
		var f = fposmod(i * .011 - game.tick * (.017 if active else .011), 1.)
		var displacement = (
			-3. * exp(-pow((f - .28) * 31., 2))
			+ 5. * exp(-pow((f - .39) * 42., 2))
			- 13. * exp(-pow((f - .45) * 40., 2))
			+ 5. * exp(-pow((f - .5) * 43., 2))
		)
		wave.append(col + Vector2(85 + i, 84 + displacement))
	draw_polyline(wave, Color(accent, .9), 1.65, true)
	label_at(col + Vector2(0, 119), "ВЫНОСЛИВОСТЬ", 13, FADE)
	bar(col + Vector2(0, 130), 190, game.stamina * .01, SEAGLASS)
	if game.guard_ticks > 0:
		bar(col + Vector2(0, 137), 190, 1. - game.guard_ticks / 57., GOLD)
	stroke(col + Vector2(0, 151), col + Vector2(190, 151), Color(XRAY, .27), 1.)
	var aid = IVORY if game.bandages else CRIMSON
	var hot = active and game.bandages > 0 and game.free_hand() != ""
	var key = col + Vector2(0, 164)
	draw_rect(Rect2(key, Vector2(35, 32)), Color(CRIMSON, .23) if hot else Color(XRAY, .11))
	draw_rect(Rect2(key, Vector2(35, 32)), CRIMSON if hot else FADE, false, 1.)
	label_at(key + Vector2(17, 23), "B", 18, IVORY, .5)
	label_at(key + Vector2(49, 23), "Бинты", 17, aid)
	label_at(key + Vector2(188, 24), "%d / 3" % game.bandages, 19, aid, 1.)
	var action = "Кровь не идёт"
	if not game.bandages:
		action = "Запас исчерпан"
	elif game.free_hand() == "":
		action = "Руки недоступны"
	elif game.hold_bandage:
		action = "Перевязка  %d%%" % roundi(100. * (1. - game.hold_bandage / 69.))
	elif game.pending_aid:
		action = "Готовлю бинт…"
	elif active:
		action = "Нажми B для перевязки"
	label_at(key + Vector2(0, 56), action, 15, GOLD if game.hold_bandage else (CRIMSON if hot else FADE))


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
		p + Vector2(48, 523), "B  Бинт       Красная зона  Кровотечение       Жёлтая зона  Перелом", 17, FADE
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
		if game.film.darkness:
			draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(.41, .002, .013, .14 * game.film.red))
	elif game.film.waking:
		eyelids(game.film.aperture())
	else:
		compass()
		condition()
		dialogue()
		draw_circle(mid, 4, Color("07141bad"), true, -1, true)
		draw_circle(mid, 2.4, IVORY, true, -1, true)
		if game.hold_bandage > 0:
			draw_arc(mid, 29, -PI * .5, TAU * (1. - game.hold_bandage / 69.) - PI * .5, 48, SEAGLASS, 4, true)


func eyelids(openness):
	# A curved, slightly asymmetric opening, followed by a short reflex blink.
	for side in [-1, 1]:
		var edge = -size.y if side < 0 else size.y * 2.
		var lid = PackedVector2Array([Vector2(0, edge)])
		for j in 65:
			var u = j / 64.
			var dy = openness * (.65 - .12 * pow(2. * u - 1., 2))
			lid.append(Vector2(u * size.x, (.5 + side * dy) * size.y))
		lid.append(Vector2(size.x, edge))
		draw_colored_polygon(lid, Color.BLACK)
		for j in 5:
			var shadow = PackedVector2Array()
			for i in range(1, 66):
				shadow.append(lid[i] - Vector2(0., side * j * 3.))
			draw_polyline(shadow, Color(0, 0, 0, .4 - .07 * j), 6., true)
