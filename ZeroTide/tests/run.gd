extends SceneTree

var g
var failures = 0
var checks = 0
var actor_hashes = []
var frames = 0


func _initialize():
	run.call_deferred()


func verify(ok, label):
	checks += 1
	if ok:
		print("PASS  ", label)
	else:
		failures += 1
		printerr("FAIL  ", label)


func wait_ticks(n):
	for i in n:
		await physics_frame
		frames += 1


func point(pos):
	g.player.position = pos + Vector3(0, .04, 1.51)
	g.player.position.y = .044
	g.player.velocity = Vector3.ZERO
	g.player.rotation.y = 0.
	g.pitch = -.22
	await wait_ticks(4)


func fingerprint():
	var transforms = PackedByteArray()
	for actor in g.actors:
		transforms.append_array(var_to_bytes(actor.root.transform))
		transforms.append_array(var_to_bytes(actor.segments.left.transform))
		transforms.append_array(var_to_bytes(actor.root.visible))
	return transforms


func approach(item):
	var where = item + Vector3.BACK * 1.46
	for i in 470:
		var step = where - g.player.position
		step.y = 0
		if step.length() < .22 or g.death > 0:
			break
		g.test_direction = step.normalized()
		await physics_frame
	g.test_direction = Vector3.ZERO
	g.pitch = -.22
	await wait_ticks(9)
	g.interact()


func run():
	g = load("res://Harbor.tscn").instantiate()
	root.add_child(g)
	g.controlled_test = true
	await wait_ticks(3)
	verify(
		(
			g.rig.quality == 3
			and g.rig.env.sdfgi_enabled
			and g.rig.env.ssao_enabled
			and g.rig.env.ssr_enabled
			and g.rig.env.volumetric_fog_enabled
			and g.rig.sun.shadow_enabled
			and g.rig.taa
		),
		"Ultra defaults"
	)
	verify(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics", "Jolt selected")
	for n in 4:
		g.rig.preset(n)
		verify(
			g.rig.quality == n and g.rig.env.sdfgi_enabled == (n == 3) and g.rig.env.ssr_enabled == (n >= 2),
			"graphics preset " + str(n)
		)
	g.pause_game(true)
	var now = g.tick
	await wait_ticks(5)
	verify(g.tick == now and paused, "pause freezes timeline")
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	g.hud._input(esc)
	verify(not paused and not g.menu, "ESC resumes while paused")
	g.pause_game(false)
	g.start_loop()
	# Exact samples from the live scene (including both transforms and IK).
	for i in 420:
		await physics_frame
		actor_hashes.append(fingerprint())
	verify(g.tick == 420 and g.actors[0].root.position.z < 0, "theft starts on tick 300")
	g.player.position = Vector3(0, .08, -32)
	var waited = 0
	while g.death == 0 and waited < 2400:
		await physics_frame
		waited += 1
	verify(g.death > 0 and g.ambush_hits > 0, "standing in the ambush is lethal")
	if g.death == 0:
		g.die("test")
	while g.death > 0:
		await physics_frame
	verify(
		(
			g.tick == 0
			and g.loop == 2
			and g.player.position == g.SPAWN
			and g.hp == 100.
			and g.speaker.contains("ЭХО")
		),
		"death resets spawn and unlocks remembered dialogue"
	)
	var matches = 0
	for i in 420:
		await physics_frame
		if fingerprint() == actor_hashes[i]:
			matches += 1
	verify(matches == 420, "exact repeat of 25 NPCs for " + str(matches) + " ticks")
	g.hurt("right", 12., true, true)
	verify(
		(
			g.free_hand() == "left"
			and g.marks.parts.size() == 2
			and g.marks.bonds.size() == 1
			and g.hero.tips.right.visible == false
		),
		"severing hand creates a jointed Jolt limb"
	)
	g.bandage()
	await wait_ticks(78)
	verify(g.bandages == 2 and g.bleed.is_empty(), "bandage stops bleeding")
	verify(
		g.marks.parts[0].position.y < .6 and g.marks.stains.size() > 1,
		"detached segment falls and leaves decals"
	)
	g.hurt("leg_l", 9., true)
	await wait_ticks(65)
	verify(
		g.crawling() and g.camera.position.y < .7 and g.shape.shape.height < .8,
		"leg loss switches to prone locomotion"
	)
	g.hurt("left", 7., true)
	verify(g.free_hand() == "", "both hands disabled")
	await wait_ticks(49)
	g.hurt("head", 100., true)
	verify(g.death > 0 and g.marks.parts.size() == 7, "head fragment and death transition")
	g.start_loop()
	await wait_ticks(4)
	verify(
		g.marks.parts.is_empty() and g.marks.stains.is_empty() and g.gone.is_empty() and g.hero.bag.visible,
		"loop clears transient state and restores body"
	)
	var box = g.city.boxes[2][0]
	await point(Vector3(0, 0, -47.6))
	g.interact()
	await wait_ticks(16)
	verify(box.position.z < -47.93 and g.reach > 0, "E pushes crate and activates arm IK")
	g.start_loop()
	await wait_ticks(4)
	verify(absf(box.position.z + 47.6) < .08, "crate reset")
	# Route traversal uses the regular CharacterBody movement controller and Jolt collisions.
	for goal in [Vector3(0, 0, -86), Vector3(16, 0, -93), Vector3(16, 0, -145)]:
		var budget = 1580
		while budget > 0 and g.death == 0:
			var diff = goal - g.player.position
			diff.y = 0
			if diff.length() < .39:
				break
			g.test_direction = diff.normalized()
			g.test_sprint = g.player.position.z < -21 and g.player.position.z > -74
			if g.target == "push" and g.reach == 0:
				g.interact()
			if g.bleed.size() and not g.hold_bandage and g.bandages > 0:
				g.bandage()
			await physics_frame
			budget -= 1
		g.test_direction = Vector3.ZERO
		verify(budget > 0 and g.death == 0, "route " + str(goal) + " from " + str(g.player.position))
		if g.death or budget == 0:
			break
	g.test_direction = Vector3.ZERO
	g.test_sprint = false
	await approach(g.City.CLOCK)
	await approach(g.City.KEY)
	await approach(g.City.CHAIN)
	await approach(g.City.BELL)
	verify(
		g.victory and g.tick > 9000,
		"continuous playthrough from spawn to the final bell using movement and E"
	)
	g.start_loop()
	await point(g.City.CLOCK)
	g.interact()
	verify(g.tick == g.EARLY and not g.actors[3].root.visible, "hourglass skips to 02:27")
	await wait_ticks(36)
	await point(g.City.KEY)
	g.interact()
	verify(g.has_key, "collect key")
	await wait_ticks(38)
	await point(g.City.CHAIN)
	g.interact()
	verify(not g.unlocked, "premature chain blocked")
	await wait_ticks(105)
	verify(g.actors[3].root.visible and g.tick >= 9000, "bell-keeper arrives on schedule")
	g.interact()
	verify(g.unlocked, "chain activates in boss phase")
	await wait_ticks(37)
	await point(g.City.BELL)
	g.interact()
	verify(g.victory, "bell ends loop")
	g.start_loop()
	g.tick = 9000
	g.tick += 140 - g.schedule.beat(3, g.tick) - 1
	g.player.position = g.schedule.position(3, g.tick + 1) + Vector3(0, .08, 1.25)
	g.player.rotation.y = 0
	g.guard()
	await wait_ticks(1)
	verify(g.boss_hits == 0 and g.hp == 100 and g.damage_lock > 0, "timed guard intercepts a frontal strike")
	g.start_loop()
	g.tick = 9000
	for j in 5:
		var beat = g.schedule.beat(3, g.tick)
		g.tick += 140 - beat - 1
		g.player.position = g.schedule.position(3, g.tick + 1) + Vector3(.32, .08, 0)
		g.damage_lock = 0
		await wait_ticks(1)
	verify(g.boss_hits == 5 and g.death > 0, "five stages of boss attack")
	print("RESULT    ", checks - failures, "/", checks, " checks passed")
	quit(1 if failures > 0 else 0)
