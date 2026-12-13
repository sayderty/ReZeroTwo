extends SceneTree

var g
var count = 0
var failed = 0
var original_root


func _initialize():
	run.call_deferred()


func check(ok, what):
	count += 1
	if ok:
		print("PASS  ", what)
	else:
		printerr("FAIL  ", what)
		failed += 1


func frames(n):
	for i in n:
		await physics_frame


func walk(x, z):
	var target = Vector3(x, 0, z)
	var before = g.tick
	for i in 700:
		var delta = target - g.player.position
		delta.y = 0
		if delta.length() < .26:
			break
		g.test_direction = delta.normalized()
		await physics_frame
	g.test_direction = Vector3.ZERO
	var p = g.player.position
	p.y = 0
	check(
		(
			p.distance_to(target) < .3
			and g.tick > before
			and g.get_instance_id() == original_root
			and g.loop == 1
		),
		"continuous side street to " + str(target) + " reached " + str(p)
	)


func run():
	g = load("res://Harbor.tscn").instantiate()
	root.add_child(g)
	original_root = g.get_instance_id()
	g.controlled_test = true
	await frames(5)
	var maps = true
	for material in ["linen", "stone", "wood"]:
		for layer in ["color", "normal", "rough"]:
			var tex = load("res://art/" + material + "_" + layer + ".png")
			maps = maps and tex.get_width() == 4096 and tex.get_height() == 4096
	check(maps, "nine 4096 x 4096 PBR inputs")
	check(
		(
			g.kit.palette.pave is ShaderMaterial
			and g.kit.palette.pave.get_shader_parameter("road")
			and g.kit.palette.brick.get_shader_parameter("deposits") != null
		),
		"wet stone and wall sediment"
	)
	var form_count = 0
	for key in g.kit.forms:
		form_count += g.kit.forms[key].size()
	check(
		form_count == 125 and g.kit.forms.has("runnerChest") and g.kit.forms.has("wardenCape"),
		"subdivided clothing library"
	)
	check(
		g.hero.tips.right.has_node("handR_nail") and g.hero.tips.leg_r.has_node("shoeR_flint"),
		"player hand detail and sneakers"
	)
	check(
		(
			g.actors[3].tips.right.has_node("crescentR_silver")
			and g.actors[3].tips.left.has_node("crescentL_silver")
		),
		"keeper props"
	)
	check(
		g.cues.echo.get_length() > 2.5 and g.cues.breath.get_length() > 1.,
		"whisper and awakening samples loaded"
	)
	g.test_sprint = true
	for destination in [
		Vector2(12., 7.),
		Vector2(12., -16.),
		Vector2(18., -18.),
		Vector2(18., -33.),
		Vector2(18., -51.),
		Vector2(37., -51.),
		Vector2(17., -51.),
		Vector2(16.6, -71.),
		Vector2(16.6, -91.),
		Vector2(16., -137.),
		Vector2(16., -145.)
	]:
		await walk(destination.x, destination.y)
		if failed > 0 and g.player.position.distance_to(Vector3(destination.x, 0, destination.y)) > 1.5:
			break
	g.test_sprint = false
	check(g.inside() and g.rig.day > .98 and g.ambush_hits == 0, "alternate unbroken route to dusk warehouse")
	g.start_loop()
	await frames(5)
	g.hurt("right", 12., false, true)
	check(g.marks.spray.size() > 0 and g.marks.spray[0][0] is GPUParticles3D, "GPU burst starts at hit")
	check(g.hud.region_color("right") == g.hud.CRIMSON, "active bleeding zone")
	g.reach = 6
	g.bandage()
	check(g.pending_aid, "first aid queues behind reach")
	await frames(36)
	check(g.marks.spray.size() == 3 and g.hold_bandage > 0, "three pressure pulses and one pending treatment")
	await frames(80)
	check(
		g.marks.spray.size() == 0 and g.bandages == 2 and g.hud.region_color("right") == g.hud.ALERT,
		"fracture remains after bandage, spent emitters released"
	)
	var old_stain = g.marks.stains[0]
	check(is_instance_valid(old_stain) and not old_stain.distance_fade_enabled, "persistent decal")
	g.hurt("left", 5., true)
	await frames(80)
	check(
		g.marks.bonds[0] is HingeJoint3D and g.marks.bonds[0].get_flag(HingeJoint3D.FLAG_USE_LIMIT),
		"bounded Jolt joint"
	)
	check(g.marks.smears > 0, "sliding smears " + str(g.marks.smears))
	g.tick = 9317
	await frames(48)
	var pool_exists = false
	for pool in g.marks.pools:
		if pool[0].position.distance_to(g.actors[2].root.position) < .5 and pool[0].size.x > .35:
			pool_exists = true
	check(pool_exists, "NPC pool follows warehouse event")
	var world_time = g.tick
	var previous_loop = g.loop
	g.die("test")
	var blackout = 0
	var shock = 0
	var aperture_valid = true
	var frozen = true
	while g.death > 0:
		frozen = frozen and g.tick == world_time
		if g.film.darkness:
			blackout += 1
			aperture_valid = aperture_valid and g.film.aperture() == 0.
		else:
			if g.film.red > 0 and g.film.tear > 0:
				shock += 1
		await physics_frame
	check(blackout == 120 and aperture_valid, "hard cut holds exactly 120 ticks")
	check(shock == 180 and frozen, "three-second first-person relapse freezes day")
	check(
		(
			g.loop == previous_loop + 1
			and g.tick == 0
			and g.film.aperture() < .1
			and g.player.position == g.SPAWN
		),
		"wake on the square"
	)
	check(
		(
			g.marks.stains.is_empty()
			and g.marks.spray.is_empty()
			and g.marks.wounded.is_empty()
			and g.marks.parts.is_empty()
		),
		"no prior loop effects"
	)
	await frames(64)
	check(
		g.film.aperture() == 1. and g.tick == 64 and g.film.red == 0,
		"lids fully open without shifting NPC clock"
	)
	var same = true
	for n in [0, 300, 931, 967, 1701, 2500, 8820, 8999, 9000, 9280, 9318, 10020, 10560]:
		var on_square = sample_pose(n, g.SPAWN)
		var on_wharf = sample_pose(n, Vector3(16, 0, -151))
		same = same and on_square == on_wharf
	check(same, "NPC transform and IK sampling is independent of distance culling")
	g.start_loop()
	g.player.position = Vector3(2.84, .041, -39)
	await frames(2)
	g.hurt("right", 4.)
	await frames(38)
	var wall_mark = false
	for mark in g.marks.stains:
		if mark.get_parent() == g and absf(mark.basis.y.y) < .22:
			wall_mark = true
	check(wall_mark, "projected spray reaches nearby vertical wall")
	g.start_loop()
	await frames(3)
	g.hurt("leg_r", 10., true)
	await frames(104)
	var total = g.marks.smears
	for limb in g.marks.parts:
		limb.apply_central_impulse(Vector3(0, 0, -limb.mass * 2.7))
	await frames(45)
	check(g.marks.smears > total, "moving detached parts leaves more contact trails")
	g.start_loop()
	await frames(3)
	check(
		g.marks.trails.is_empty() and g.marks.stains.is_empty() and g.marks.bonds.is_empty(),
		"repeat reset clears contacts, joints and previous marks"
	)
	print("POLISH ", count - failed, "/", count, " passed")
	quit(1 if failed > 0 else 0)


func sample_pose(t, origin):
	g.schedule.update(g.actors, t, origin)
	var bytes = PackedByteArray()
	for actor in g.actors:
		bytes.append_array(var_to_bytes(actor.root.transform))
		for limb in actor.segments.values():
			bytes.append_array(var_to_bytes(limb.transform))
		for hand in actor.tips.values():
			bytes.append_array(var_to_bytes(hand.transform))
	return bytes
