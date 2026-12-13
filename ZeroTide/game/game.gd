extends Node3D
const City = preload("res://game/city.gd")
const Kit = preload("res://game/kit.gd")
const Figure = preload("res://game/figure.gd")
const Score = preload("res://game/score.gd")
const LightRig = preload("res://game/light.gd")
const Traces = preload("res://game/traces.gd")
const Interface = preload("res://game/interface.gd")
const LINES = [
	"Слышишь прилив? Теперь он по твою душу.",
	"Тише. Ты ведь уже знаешь, что будет дальше.",
	"Даже на коленях ты ещё можешь ползти.",
	"Сколько раз мне придётся тебя провожать?",
	"Поздно. Море забирает своё."
]
const SPAWN = Vector3(0, .08, 7.3)
const EARLY = 8820
var kit
var city
var rig
var marks
var schedule = Score.new()
var actors = []
var hero
var player = CharacterBody3D.new()
var shape = CollisionShape3D.new()
var camera = Camera3D.new()
var hud
var key_mesh = Node3D.new()
var waves = []
var cues = {}
var threat_rings = []
var tick = 0
var loop = 1
var hp = 100.0
var stamina = 100.0
var bandages = 3
var bleed = []
var broken = []
var gone = []
var pain = 0.0
var limp = 0.
var shift = 0.0
var speed_blend = 0.0
var gait = 0.0
var pitch = -.03
var sprint = false
var target = ""
var prompt = ""
var target_pos = Vector3.ZERO
var loose
var hand = "right"
var reach = 0
var reach_pos = Vector3.ZERO
var damage_lock = 0
var death = 0
var film = preload("res://game/relapse.gd").new()
var boss_hits = 0
var ambush_hits = 0
var text = ""
var speaker = ""
var speech_left = 0
var warning = ""
var has_key = false
var unlocked = false
var victory = false
var menu = false
var first_entry = true
var first_ambush = true
var memories = {}
var reason = ""
var zone = ""
var objective = ""
var waypoint = Vector3.ZERO
var controlled_test = false
var test_sprint = false
var test_direction = Vector3.ZERO
var hold_bandage = 0
var pending_aid = false
var sprint_lock = false
var evade = 0
var guard_ticks = 0
var dodge_vector = Vector3.ZERO
var fallen_npc = false


func _ready():
	kit = Kit.new(self)
	city = City.new(kit)
	var ground_collision = GPUParticlesCollisionBox3D.new()
	ground_collision.position = Vector3(0, -.45, -67)
	ground_collision.size = Vector3(174, .91, 246)
	add_child(ground_collision)
	marks = Traces.new(kit, self)
	player.collision_layer = 2
	player.collision_mask = 1 | 4
	player.floor_snap_length = .25
	player.floor_max_angle = deg_to_rad(49.)
	add_child(player)
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = .305
	player.add_child(shape)
	camera.fov = 78
	camera.near = .042
	camera.far = 290
	player.add_child(camera)
	camera.current = true
	hero = Figure.new(player, kit, "Яр")
	for i in Score.COUNT:
		actors.append(Figure.new(self, kit, Score.CAST[i] if i < Score.CAST.size() else "Житель", i))
	for i in range(3, 7):
		var indicator = kit.piece(self, "ring", "danger", Vector3.ZERO, Vector3(1, .15, 1))
		indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		indicator.visible = false
		threat_rings.append(indicator)
	add_child(key_mesh)
	kit.piece(key_mesh, "ring", "gold", Vector3.ZERO, Vector3.ONE * .39, Vector3(PI / 2, 0, 0))
	kit.piece(key_mesh, "box", "signal", Vector3.ZERO, Vector3(.158, .158, .06), Vector3(0, 0, PI / 4))
	rig = LightRig.new(self, city, camera)
	sound_setup()
	hud = Interface.new()
	hud.game = self
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_loop()
	print("Severin loaded: ", kit.object_count, " static pieces, ", actors.size(), " actors / Ultra / 60 Hz")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func sound_setup():
	# Preserve headroom when the pulse, impact and stereo whispers coincide.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter = AudioEffectLimiter.new()
		limiter.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, limiter)
	for name_id in [
		"step",
		"bell",
		"thud",
		"pulse",
		"echo",
		"breath",
		"rustle",
		"rewind",
		"voice0",
		"voice1",
		"voice2",
		"voice3",
		"voice4"
	]:
		cues[name_id] = load("res://audio/" + name_id + ".wav")
	for track in ["day", "dusk"]:
		var p = AudioStreamPlayer.new()
		add_child(p)
		p.stream = load("res://audio/" + track + ".ogg")
		p.volume_db = -65
		waves.append(p)


func play(cue, volume = -8.0, rate = 1.0):
	if controlled_test or DisplayServer.get_name() == "headless":
		return
	var p = AudioStreamPlayer.new()
	add_child(p)
	p.stream = cues[cue]
	p.volume_db = volume
	p.pitch_scale = rate
	p.finished.connect(p.queue_free)
	p.add_to_group("cue")
	p.play()


func speak(who, line, duration = 240):
	speaker = who
	text = line
	speech_left = duration


func taunt(n):
	speak("ЗВОНАРЬ", LINES[n], 242)
	play("voice" + str(n), -1, .88)


func start_loop(awakening = false):
	tick = 0
	film.clear(awakening)
	camera.fov = 78.0
	marks.clear()
	for cue in get_tree().get_nodes_in_group("cue"):
		cue.queue_free()
	for track in waves:
		if DisplayServer.get_name() != "headless":
			track.play()
	if awakening:
		play("breath", -7)
	hp = 100.
	stamina = 100.
	bandages = 3
	bleed.clear()
	broken.clear()
	gone.clear()
	player.position = SPAWN
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	pitch = -.03
	shape.shape.height = 1.82
	shape.position.y = .91
	camera.position = Vector3(0, 1.688, -.153)
	camera.rotation = Vector3(pitch, 0, 0)
	hero.root.position = Vector3.ZERO
	hero.reset()
	for actor in actors:
		actor.reset()
	for halo in threat_rings:
		halo.visible = false
	city.restore()
	warning = ""
	target = ""
	prompt = ""
	reason = ""
	sprint_lock = false
	hold_bandage = 0
	pending_aid = false
	death = 0
	gait = 0.
	shift = 0.
	limp = 0.
	speed_blend = 0.
	pain = 0.
	damage_lock = 0
	evade = 0
	guard_ticks = 0
	boss_hits = 0
	ambush_hits = 0
	reach = 0
	has_key = false
	unlocked = false
	victory = false
	fallen_npc = false
	first_entry = true
	first_ambush = true
	rig.history = false
	rig.set_sun(0.)
	schedule.update(actors, 0, SPAWN)
	refresh_props()
	compass()
	if loop == 1:
		speak("ЯР", "Что за город?.. Я же только что вышел из лавки.", 272)
	else:
		speak(
			"ЯР  /  ЭХО %02d" % loop,
			(
				"Звонарь войдёт в 02:30. Надо успеть к цепи."
				if memories.has("boss")
				else "Опять площадь. Я помню, где стоят трое. За ящиками есть выход."
			),
			290
		)


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pause_game(not menu)
			return
		if event.keycode == KEY_F11:
			var win = get_window()
			win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			return
		if victory and event.physical_keycode == KEY_R:
			loop += 1
			start_loop()
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if menu or death > 0 or victory:
			return
		match event.physical_keycode:
			KEY_E:
				interact()
			KEY_B:
				bandage()
			KEY_SPACE:
				dodge()
			KEY_Q:
				guard()
	if (
		event is InputEventMouseMotion
		and not menu
		and not victory
		and death == 0
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	):
		player.rotate_y(-event.screen_relative.x * .0021)
		pitch = clampf(pitch - event.screen_relative.y * .0021, -1.47, 1.38)
	elif event is InputEventMouseButton and event.pressed and not menu and not victory:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func pause_game(active):
	menu = active
	get_tree().paused = active
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu or victory else Input.MOUSE_MODE_CAPTURED
	hud.queue_redraw()


func crawling():
	return "leg_l" in gone or "leg_r" in gone


func free_hand():
	if not "right" in gone:
		return "right"
	if not "left" in gone:
		return "left"
	return ""


func bandage():
	if hold_bandage > 0:
		return
	if reach > 0 and not bleed.is_empty() and bandages > 0 and free_hand() != "":
		pending_aid = true
		return
	if free_hand() == "":
		speak("ЯР", "Я не могу удержать бинт.")
	elif bandages <= 0:
		speak("ЯР", "Бинтов больше нет.")
	elif bleed.is_empty():
		speak("ЯР", "Кровотечения нет.", 100)
	else:
		hold_bandage = 69
		play("rustle", -4)


func guard():
	if guard_ticks or evade or free_hand() == "" or hold_bandage > 0 or reach > 0 or stamina < 16:
		return
	guard_ticks = 57
	stamina -= 16
	hand = free_hand()
	reach = 30
	reach_pos = camera.global_position - camera.global_basis.z * .77 - Vector3.UP * .14
	play("rustle", -6, 1.52)


func deflect(attacker):
	if guard_ticks < 38 or free_hand() == "":
		return false
	var delta = attacker.root.position - player.position
	delta.y = 0.
	if delta.normalized().dot(-player.basis.z) < .25:
		return false
	damage_lock = 34
	play("bell", -11, 1.91)
	speak("ЯР", "Успел!", 52)
	return true


func dodge():
	if evade > 0 or guard_ticks > 0 or crawling() or stamina < 22 or hold_bandage > 0:
		return
	var dir = movement()
	if dir.length_squared() < .1:
		dir = player.basis.z
	evade = 42
	dodge_vector = dir
	stamina -= 22.


func movement():
	if controlled_test:
		return test_direction
	var x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	return player.basis * Vector3(x, 0, z).normalized()


func move_player(dt):
	var dir = movement()
	var prone = crawling()
	if stamina > 33:
		sprint_lock = false
	var hurt_leg = "leg_l" in broken or "leg_r" in broken or "leg_l" in bleed or "leg_r" in bleed
	sprint = (
		(test_sprint if controlled_test else Input.is_physical_key_pressed(KEY_SHIFT))
		and not sprint_lock
		and not prone
		and dir.length() > .1
	)
	stamina = clampf(stamina + (-8.1 if sprint else 10.) * dt, 0., 100.)
	if stamina <= .01:
		sprint_lock = true
	var pace = 7.65 if sprint else 4.25
	if prone:
		pace = 1.29
	elif hurt_leg:
		pace *= .61 + .16 * sin(gait)
	if hold_bandage > 0:
		pace *= .48
	if evade > 0:
		evade -= 1
		if evade >= 30:
			dir = dodge_vector
			pace = 10.6
	shape.shape.height = .675 if prone else 1.82
	shape.position.y = shape.shape.height * .5
	player.velocity.x = move_toward(player.velocity.x, dir.x * pace, dt * 38)
	player.velocity.z = move_toward(player.velocity.z, dir.z * pace, dt * 38)
	player.velocity.y = -.7 if player.is_on_floor() else maxf(-20, player.velocity.y - 22 * dt)
	player.move_and_slide()
	for j in player.get_slide_collision_count():
		var hit = player.get_slide_collision(j)
		var b = hit.get_collider()
		if (
			b is RigidBody3D
			and b.is_in_group("loose")
			and free_hand() != ""
			and absf(hit.get_normal().y) < .7
		):
			b.apply_central_impulse(-hit.get_normal() * minf(1.38, pace * .27))
	var speed = Vector2(player.velocity.x, player.velocity.z).length()
	speed_blend = lerpf(speed_blend, clampf(speed * .235, 0., 1.), .19)
	var old = gait
	gait += speed * dt * (1.93 if sprint else 2.43)
	if int(gait / PI) != int(old / PI) and speed > .45 and player.is_on_floor():
		play("step", -14 if not prone else -19, 1. + sin(gait / 2.) * .094)
	limp = maxf(0., sin(gait)) * speed_blend if hurt_leg else 0.
	var eye = .564 if prone else 1.672
	shift = lerpf(shift, eye - 1.672, .15)
	var sway = sin(gait) * speed_blend
	camera.position = Vector3(
		sway * .019, 1.672 + shift + absf(sway) * .034 + sin(tick / 31.) * .006 - limp * .083, -.166
	)
	camera.rotation = Vector3(pitch + pain * .042, 0, -sway * .012 + limp * .081 + pain * .032)
	camera.fov = lerpf(camera.fov, 82. if sprint else 78., .09)
	hero.root.position.z = 1.29 if prone else 0.
	if reach > 0:
		reach -= 1
	var amount = sin(PI * reach / 34.)
	if hold_bandage > 0:
		hand = free_hand()
		reach_pos = player.to_global(Vector3(0, 1.16 + shift, -.296))
		amount = .86
	hero.pose(tick / 60., gait, speed_blend, amount, reach_pos, hand, limp, prone)


func hurt(part, damage, sever = false, fracture = false):
	if death > 0 or victory or damage_lock > 0 or evade >= 29:
		return
	if part in gone:
		part = "chest"
	damage_lock = 44
	pain = 1.
	play("thud", -3)
	hp -= damage
	marks.wound(hero, part)
	if not part in bleed:
		bleed.append(part)
	if fracture and not part in broken:
		broken.append(part)
	if sever and part != "chest":
		if hand == part:
			reach = 0
		marks.detach(hero, part)
		gone.append(part)
		if part == "head":
			hp = 0
		if free_hand() == "":
			hold_bandage = 0
	if hp <= 0:
		die("Звонарь" if boss_hits else "Засада")


func die(cause):
	if death or victory:
		return
	hp = 0
	death = film.TOTAL
	reason = cause
	memories["boss" if boss_hits else "lane"] = true
	film.begin(self)


func wounds():
	if death > 0:
		return
	if pending_aid and reach == 0:
		pending_aid = false
		bandage()
	if hold_bandage > 0:
		hold_bandage -= 1
		if hold_bandage == 0 and bleed.size() > 0 and free_hand() != "":
			bandages -= 1
			bleed.clear()
			speak("ЯР", "Кровь остановлена.", 88)
	if bleed.size() > 0:
		hp -= float(bleed.size()) * 2.42 / 60.
		if tick % 28 == 0:
			marks.puddle(player.position, .69 if player.velocity.length() > 1 else 1.6)
		if tick % 51 == 0:
			play("pulse", -8)
		if hp <= 0:
			die("Потеря крови")
	if player.position.y < -6:
		die("Падение")


func inside():
	var p = player.position
	return p.x > 5 and p.x < 27 and p.z < -142 and p.z > -166


func enemies():
	warning = ""
	for i in range(3, 7):
		var halo = threat_rings[i - 3]
		var until = schedule.strike_period(i) - schedule.beat(i, tick)
		halo.visible = (
			actors[i].root.visible
			and until <= 30
			and player.position.distance_to(actors[i].root.position) < 10.5
		)
		if halo.visible:
			var width = 6.7 if i == 3 else 6.24
			var radius = lerpf(width, 1.5, until / 30.)
			halo.position = actors[i].root.position + Vector3.UP * .021
			halo.scale = Vector3(radius, .25, radius)
	var p = player.position
	if p.z < -24 and p.z > -72 and absf(p.x) < 3.6:
		if first_ambush:
			speak("СБОРЩИК", "Плата за проход. Клади сумку и стой смирно.", 164)
			first_ambush = false
		for i in range(4, 7):
			var dist = p.distance_to(actors[i].root.position)
			var beat = schedule.beat(i, tick)
			if dist < 3.12 and (beat >= 99 or beat == 0):
				warning = "ЗАСАДА    /    ПРОБЕЛ  Рывок     Q  Блок"
				if beat == 0 and damage_lock == 0 and evade < 29:
					if deflect(actors[i]):
						continue
					ambush_hits += 1
					hurt(
						["left", "leg_l", "right", "chest"][mini(3, ambush_hits - 1)],
						21.0,
						ambush_hits == 3,
						ambush_hits == 2
					)
	if inside() and first_entry:
		first_entry = false
		play("bell", -13, .7)
		speak("ГОРН", "Ключ на столе справа. Когда войдёт Звонарь, тяни цепь и бей в колокол!", 324)
	if tick < Score.BOSS_TICK:
		return
	if tick >= Score.BOSS_TICK + 318:
		actors[2].body.position.y -= smoothstep(9318., 9370., float(tick)) * .49
		actors[2].body.rotation.x -= smoothstep(9318., 9370., float(tick)) * .54
	if tick >= Score.BOSS_TICK + 318 and not fallen_npc:
		fallen_npc = true
		marks.wound(actors[2], "left")
		marks.detach(actors[2], "left")
		if inside():
			play("thud")
	if not inside():
		return
	if tick == Score.BOSS_TICK:
		taunt(0)
	var beat = schedule.beat(3, tick)
	var near = p.distance_to(actors[3].root.position) < 3.35
	if beat >= 109:
		warning = "ЗВОНАРЬ    /    ПРОБЕЛ  Рывок     Q  Блок" if near else ""
	if beat == 0 and near and damage_lock == 0 and evade < 29:
		if deflect(actors[3]):
			return
		boss_hits += 1
		var stage = mini(boss_hits - 1, 4)
		taunt([1, 3, 2, 1, 4][stage])
		hurt(
			["right", "left", "leg_r", "leg_l", "head"][stage],
			[9., 13., 12., 16., 100.][stage],
			stage >= 1,
			stage == 0
		)


func refresh_props():
	var t = tick / 60.
	city.cycle(t)
	city.bell.rotation.z = sin(t * 12.) * .31 if victory else 0.
	key_mesh.visible = not has_key
	key_mesh.position = (
		City.KEY + Vector3.UP * (.23 + sin(t * 2) * .044)
		if tick >= 2500
		else actors[0].root.position + Vector3(0, 1.08, .245)
	)
	key_mesh.rotation.y = t * 1.72
	rig.set_sun(smoothstep(82., 145., -player.position.z))
	waves[0].volume_db = -15 - 36 * rig.day
	waves[1].volume_db = -15 - 36 * (1. - rig.day)


func _physics_process(dt):
	if menu or victory:
		return
	if death > 0:
		death -= 1
		if death == 0:
			loop += 1
			start_loop(true)
		else:
			film.update(self, film.TOTAL - death)
			if not film.darkness:
				marks.tick(tick + film.TOTAL - death)
		return
	tick += 1
	pain = maxf(0., pain - dt * 1.9)
	damage_lock = maxi(0, damage_lock - 1)
	guard_ticks = maxi(0, guard_ticks - 1)
	speech_left = maxi(0, speech_left - 1)
	move_player(dt)
	film.wake_step(self)
	schedule.update(actors, tick, player.position)
	refresh_props()
	marks.tick(tick)
	if tick == 335:
		speak("ЛАДА", "Держи её! Она унесла ключ от приливных ворот!", 212)
	if tick == 450:
		play("bell", -8)
	enemies()
	wounds()
	compass()
	scan()


func _process(dt):
	if menu:
		return
	rig.frame(film.seconds if death else tick / 60., minf(1., pain + maxf(0., .45 - hp / 170.)), film, dt)
	hud.queue_redraw()


func compass():
	var p = player.position
	if inside():
		zone = "Соляной склад"
		if not has_key:
			objective = "Возьми ключ со стола" if tick >= 2500 else "Дождись Иву или переведи часы"
			waypoint = City.KEY if tick >= 2500 else City.CLOCK
		elif tick < Score.BOSS_TICK:
			objective = "Дождись Звонаря  ·  E у песочных часов"
			waypoint = City.CLOCK
		elif not unlocked:
			objective = "Потяни светящуюся цепь"
			waypoint = City.CHAIN
		else:
			objective = "Ударь в колокол"
			waypoint = City.BELL
	elif p.x > 11.8 and p.z < -15 and p.z > -87:
		zone = "Двор красилен" if p.x > 24 else "Улица ткачей"
		objective = "По улице ткачей к докам"
		if p.x > 24:
			waypoint = Vector3(18, 1.4, -51)
		elif p.z > -63:
			waypoint = Vector3(17, 1.4, -64)
		else:
			waypoint = Vector3(16.6, 1.4, -90)
	elif p.z > -22:
		zone = "Часовая площадь"
		objective = "К часам или вправо через красильни"
		waypoint = Vector3(0, 1.3, -24.5)
	elif p.z > -73:
		zone = "Глухой проезд"
		objective = "Мимо троих  ·  E толкает ящики"
		waypoint = Vector3(0, 1.3, -74)
	else:
		zone = "Нижние доки"
		objective = "Найди склад с медным кольцом"
		if p.z > -85:
			waypoint = Vector3(1, 1.4, -87)
		elif p.x < 10 and p.z > -100:
			waypoint = Vector3(16, 1.4, -93)
		else:
			waypoint = Vector3(16, 1.4, -143.3)


func consider(tag, pos, hint, range_limit = 2.4):
	var delta = pos - camera.global_position
	if delta.length() > range_limit:
		return
	var aim = delta.normalized().dot(-camera.global_basis.z)
	if aim < .44 and delta.length() > 1.27:
		return
	if target != "" and delta.length() > camera.global_position.distance_to(target_pos):
		return
	target = tag
	target_pos = pos
	prompt = hint


func scan():
	target = ""
	prompt = ""
	loose = null
	if inside():
		if not has_key and tick >= 2500:
			consider("key", key_mesh.position, "Взять ключ")
		if tick < EARLY:
			consider("wait", City.CLOCK, "Перевести часы на 02:27")
		if not unlocked:
			consider("chain", City.CHAIN, "Потянуть цепь")
		consider("bell", City.BELL, "Ударить в колокол")
	for i in [0, 1, 2]:
		consider(str(i), actors[i].root.position + Vector3.UP * 1.35, "Говорить  ·  " + Score.CAST[i])
	for obj in get_tree().get_nodes_in_group("loose"):
		consider("push", obj.position, "Толкнуть ящик" if obj.collision_layer == 1 else "Отодвинуть", 2.57)
		if target == "push" and target_pos == obj.position:
			loose = obj


func interact():
	if reach > 0 or hold_bandage > 0 or death > 0 or menu or victory:
		return
	scan()
	if target == "":
		return
	hand = free_hand()
	if hand == "" and not target.is_valid_int():
		speak("ЯР", "Я больше не могу пользоваться руками.")
		return
	if hand != "":
		reach = 34
		reach_pos = target_pos
	match target:
		"key":
			has_key = true
			key_mesh.visible = false
			play("bell", -10, 1.67)
			speak("ИВА", "Я взяла его, чтобы спасти доки. Затвор откроется с приливом.")
		"wait":
			tick = EARLY
			schedule.update(actors, tick, player.position)
			refresh_props()
			play("rewind", -15, 1.76)
			speak("ЯР", "За дверью шаги…", 135)
		"chain":
			if not has_key:
				speak("ЯР", "Нужен ключ Ивы.")
			elif tick < Score.BOSS_TICK:
				speak("ГОРН", "Рано. Дождись, пока он войдёт.")
			else:
				unlocked = true
				play("thud")
				speak("ЛАДА", "Затвор открыт! Теперь колокол!", 150)
		"bell":
			if unlocked:
				victory = true
				play("bell", 0, .89)
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				speak("ЯР", "Колокол заблокирован. Сначала цепь.")
		"push":
			if is_instance_valid(loose):
				var push = -player.basis.z
				if loose.collision_layer == 1:
					var direction = (
						1.0 if (loose.position - player.position).dot(player.basis.x) > -.05 else -1.0
					)
					push = (push + player.basis.x * direction * .69).normalized()
				loose.apply_central_impulse((push + Vector3.UP * .13) * loose.mass * 7.9)
				play("thud", -9)
		"0", "1", "2":
			var i = int(target)
			if loop == 1:
				speak(
					Score.CAST[i].to_upper(),
					[
						"Слышишь? Вода под полом. Мне пришлось украсть ключ.",
						"Я шла за ней с площади. Здесь что-то неладно.",
						"Если ждёшь прилива, переверни песочные часы у входа."
					][i]
				)
			else:
				speak(
					"ЯР  /  ПАМЯТЬ",
					[
						"Ива, я уже видел, куда ты прячешь ключ.",
						"Лада, в проезде трое. Они движутся по кругу.",
						(
							"Горн, отойди от стола. На прошлой петле я не успел тебя предупредить."
							if memories.has("boss")
							else "Я уже умирал в этом городе. Теперь я тебе верю."
						)
					][i]
				)


func _exit_tree():
	for track in waves:
		if is_instance_valid(track):
			track.stop()
