extends RefCounted

var k
var rng := RandomNumberGenerator.new()
var lights := []
var boxes := []
var streams := []
var pendulum
var bell
const BELL = Vector3(10, 1.3, -160)
const KEY = Vector3(21, 1.19, -151)
const CHAIN = Vector3(23.6, 1.32, -161)
const CLOCK = Vector3(12, 1.22, -147)


func _init(kit):
	k = kit
	rng.seed = 89276
	k.box("pave", Vector3(0, -.32, -67), Vector3(174, .64, 246), true)
	for side in [-1, 1]:
		k.box("pier", Vector3(85 * side, 2, -67), Vector3(2, 5, 244), true)
		k.box("pier", Vector3(0, 2, -67 + side * 122), Vector3(170, 5, 2), true)
	# Distant spires rise behind the streets.
	for i in 55:
		var x = rng.randf_range(62, 81) * (-1 if i % 2 else 1)
		var pos = Vector3(x, 0, rng.randf_range(-179, 41))
		if i < 14:
			pos = Vector3(-62 + i * 9, 0, -184 if i < 9 else 45)
		turret(pos, rng.randf_range(14, 32), rng.randf_range(4, 8))
	plaza()
	lane()
	wharf()
	warehouse()
	dressing()
	east_quarter()
	k.flush()


func turret(p, h, w):
	k.put("oct", "brick", p + Vector3.UP * h / 2, Vector3(w, h, w), Vector3.ZERO, true)
	for j in 3:
		k.put(
			"oct", "pier", p + Vector3.UP * (h - j * .44), Vector3(w + .55 - j * .18, .23, w + .55 - j * .18)
		)
	k.put("spire", "slate", p + Vector3.UP * (h + w * .77), Vector3(w + 1, w * 1.6, w + 1))
	k.put("post", "gold", p + Vector3.UP * (h + w * 1.6), Vector3(.11, 2.4, .11))
	k.put("orb", "gold", p + Vector3.UP * (h + w * 1.6 + .5), Vector3(.55, .55, .55))
	for i in 8:
		var yaw = i * PI / 4 + PI / 8
		var aim = Vector3(sin(yaw), 0, cos(yaw))
		k.box(
			"glass",
			p + aim * (w * .464) + Vector3.UP * (h - 2.7),
			Vector3(.66, 1.66, .08),
			false,
			Vector3(0, yaw, 0)
		)


func house(p, w, d, floors, yaw, poor = false):
	var front = Vector3(sin(yaw), 0, cos(yaw))
	var right = Vector3(cos(yaw), 0, -sin(yaw))
	var h = floors * 3.35
	var skin = ["stucco", "redwall", "lime", "brick"][rng.randi() % 4]
	if poor:
		skin = ["timber", "plank", "hull"][rng.randi() % 3]
	var rot = Vector3(0, yaw, 0)
	var base = p + front * d * .5
	var roof = "tile" if rng.randf() > .5 and not poor else "slate"
	ornaments(p, w, d, h, yaw, poor, roof)
	k.box(skin, p + Vector3.UP * h * .5, Vector3(w, h, d), true, rot)
	k.box("pier", p + Vector3.UP * .34, Vector3(w + .16, .68, d + .16), false, rot)
	for s in [-1, 1]:
		k.box(
			roof,
			p + front * s * d * .245 + Vector3.UP * (h + d * .118),
			Vector3(w + .56, .23, d * .62),
			false,
			Vector3(s * .458, yaw, 0)
		)
		k.box("umber", p + front * s * (d * .5 + .24) + Vector3.UP * h, Vector3(w + .65, .28, .3), false, rot)
		k.beam(
			"umber",
			base + right * s * (w * .5 - .08),
			base + right * s * (w * .5 - .08) + Vector3.UP * h,
			.23
		)
	k.box("umber", p + Vector3.UP * (h + d * .244), Vector3(w + .58, .23, .29), false, rot)
	k.box("brick", p + right * w * .28 + Vector3.UP * (h + 1.6), Vector3(.86, 3.8, .85), false, rot)
	k.box("pier", p + right * w * .28 + Vector3.UP * (h + 3.45), Vector3(1, .31, 1), false, rot)
	for n in floors:
		var row = base + Vector3.UP * (n * 3.35) + front * .06
		k.box("umber", row + Vector3.UP * 3.24, Vector3(w, .24, .29), false, rot)
		var cols = maxi(2, floori(w / 2.48))
		for j in cols:
			var c = row + right * ((j + .5) / cols - .5) * w
			if j == 0 and n == 0:
				k.box("umber", c + Vector3.UP * 1.18, Vector3(1.63, 2.4, .16), false, rot)
				k.box("timber", c + Vector3.UP * 1.13 + front * .09, Vector3(1.27, 2.25, .1), false, rot)
				k.put("orb", "gold", c + Vector3.UP * 1.05 + front * .22 + right * .43, Vector3.ONE * .12)
				continue
			var win = c + Vector3.UP * 1.83
			k.box("umber", win, Vector3(1.46, 1.98, .14), false, rot)
			k.box(
				"window" if rng.randf() < .21 else "glass",
				win + front * .083,
				Vector3(1.18, 1.71, .045),
				false,
				rot
			)
			k.box("timber", win + front * .12, Vector3(.09, 1.73, .08), false, rot)
			k.box("timber", win + front * .13 + Vector3.UP * .26, Vector3(1.24, .095, .08), false, rot)
			k.box("plank", win + front * .17 - Vector3.UP * .96, Vector3(1.62, .12, .43), false, rot)
			if not poor and n > 0:
				k.box(
					"umber",
					c - right * w / cols * .5 + Vector3.UP * 1.65,
					Vector3(.16, 3.31, .18),
					false,
					rot
				)
				k.beam("timber", c + Vector3.UP * .13 - right * .86, c + Vector3.UP * .82 + right * .79, .12)
				if j % 2 == 0:
					for s in [-1, 1]:
						k.box(
							"hull", win + front * .15 + right * s * .965, Vector3(.44, 1.84, .12), false, rot
						)


func lamp(p):
	k.put("post", "iron", p + Vector3.UP * 1.45, Vector3(.115, 2.9, .115))
	k.put("taper", "pier", p + Vector3.UP * .38, Vector3(.47, .76, .47))
	k.put("post", "gold", p + Vector3.UP * 2.7, Vector3(.57, .12, .57))
	k.put("taper", "flame", p + Vector3.UP * 3.04, Vector3(.37, .65, .37))
	k.put("cone", "iron", p + Vector3.UP * 3.51, Vector3(.74, .46, .74))
	for i in 4:
		k.put(
			"post",
			"iron",
			p + Vector3(cos(i * PI * .5) * .212, 3, sin(i * PI * .5) * .212),
			Vector3(.044, .69, .044)
		)
	var light = OmniLight3D.new()
	light.position = p + Vector3.UP * 3.02
	light.light_color = Color("ff9951")
	light.omni_range = 9.6
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32
	light.distance_fade_shadow = 19
	light.distance_fade_length = 9
	light.shadow_enabled = true
	light.light_volumetric_fog_energy = 1.7
	k.level.add_child(light)
	lights.append(light)


func pennants(a, b, number):
	var last = a
	for i in number:
		var t = float(i + 1) / number
		var q = a.lerp(b, t) - Vector3.UP * 1.48 * sin(t * PI)
		k.beam("rope", last, q, .038)
		var mid = (last + q) * .5
		var cloth = ["teal", "cream", "rust", "amber"][i % 4]
		k.box(
			cloth,
			mid - Vector3.UP * .42,
			Vector3(.58, .85, .047),
			false,
			Vector3(.11, .03, cos(t * PI) * .21)
		)
		k.put("cone", cloth, mid - Vector3.UP * 1.035, Vector3(.72, .39, .066), Vector3(PI, 0, 0))
		last = q


func stall(p, yaw, cloth):
	var r = Vector3(0, yaw, 0)
	var right = Vector3(cos(yaw), 0, -sin(yaw))
	var front = Vector3(sin(yaw), 0, cos(yaw))
	k.box("timber", p + Vector3.UP * .54, Vector3(4.5, 1.08, 1.84), true, r)
	for i in 4:
		k.box(
			"umber",
			p + right * (2.08 if i % 2 else -2.08) + front * (.84 if i < 2 else -.84) + Vector3.UP * 1.44,
			Vector3(.12, 2.88, .12),
			false,
			r
		)
	for i in 10:
		var c = p + right * (i - 4.5) * .5
		var color = cloth if i % 2 else "cream"
		k.box(color, c + Vector3.UP * 2.88, Vector3(.505, .085, 3.12), false, Vector3(.19, yaw, 0))
		k.box(color, c + front * 1.49 + Vector3.UP * 2.39, Vector3(.505, .46, .08), false, r)
		k.put("orb", color, c + front * 1.49 + Vector3.UP * 2.17, Vector3(.5, .31, .08), r)
		for j in 4:
			k.put(
				"orb",
				"apple" if i < 5 else "pear",
				(
					c
					+ Vector3.UP * rng.randf_range(1.19, 1.26)
					+ front * (j * .31 - .37)
					+ right * rng.randf_range(-.11, .1)
				),
				Vector3(.28, .29, .28)
			)
	k.box("plank", p + Vector3.UP * 1.1, Vector3(4.68, .09, 2.02), false, r)


func fountain(p):
	for j in 3:
		k.put("post", "brick", p + Vector3.UP * (.1 + .19 * j), Vector3(6.6 - j * .53, .23, 6.6 - j * .53))
	k.put("post", "water", p + Vector3.UP * .65, Vector3(5.33, .16, 5.33))
	k.put("ring", "lime", p + Vector3.UP * .77, Vector3(5.85, 3.96, 5.85))
	k.put("taper", "pier", p + Vector3.UP * 1.4, Vector3(1.1, 2.8, 1.1))
	k.put("taper", "brick", p + Vector3.UP * 2.54, Vector3(3.2, .64, 3.2), Vector3(PI, 0, 0))
	k.put("ring", "gold", p + Vector3.UP * 2.87, Vector3(3.3, 1.83, 3.3))
	k.put("orb", "gold", p + Vector3.UP * 3.19, Vector3.ONE * .88)
	for i in 12:
		var axis = Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12))
		for j in 6:
			var t = j / 6.0
			var u = (j + 1) / 6.0
			k.beam(
				"foam",
				p + axis * (1.56 + t * .67) + Vector3.UP * (2.84 - 2.13 * t * t),
				p + axis * (1.56 + u * .67) + Vector3.UP * (2.84 - 2.13 * u * u),
				.054
			)
		k.put("orb", "foam", p + axis * 2.23 + Vector3.UP * .735, Vector3(.4, .08, .37))
	var col = CollisionShape3D.new()
	col.shape = CylinderShape3D.new()
	col.shape.radius = 2.92
	col.shape.height = .93
	col.position = p + Vector3.UP * .46
	k.solid.add_child(col)
	var jet = CPUParticles3D.new()
	jet.position = p + Vector3.UP * 3.49
	jet.mesh = k.shapes.orb
	jet.material_override = k.palette.foam
	jet.amount = 110
	jet.direction = Vector3.UP
	jet.spread = 17
	jet.gravity = Vector3.DOWN * 8
	jet.initial_velocity_min = 3.1
	jet.initial_velocity_max = 4.2
	jet.scale_amount_min = .022
	jet.scale_amount_max = .063
	k.level.add_child(jet)
	streams.append(jet)


func plaza():
	for s in [-1, 1]:
		for i in 6:
			house(Vector3(s * 33, 0, -16 + i * 9), 8.95, 9, rng.randi_range(3, 5), -s * PI / 2)
		for i in 3:
			var floors = rng.randi_range(3, 5)
			if not (s == 1 and i == 1):
				house(Vector3(s * (9 + i * 9), 0, -25), 8.95, 8, floors, 0)
			else:
				# Consume the original facade variations so the rest of the city stays fixed.
				rng.randi()
				rng.randf()
				for q in range(floors * 3 - 1):
					rng.randf()
			house(Vector3(s * (5 + i * 10), 0, 36), 9.9, 9, 4, PI)
		for i in 4:
			stall(
				Vector3(s * (15 + i % 2 * 2), 0, -12 + i * 11),
				-s * PI / 2,
				"rust" if (s == 1) == (i % 2 == 0) else "teal"
			)
			lamp(Vector3(s * 11, 0, -16 + i * 13))
		for i in 8:
			k.box("pier", Vector3(s * 3.65, .011, -18 + i * 6), Vector3(.22, .019, 5.97))
		for i in 3:
			var origin = Vector3(s * 23, 0, -7 + i * 14)
			k.put("post", "timber", origin + Vector3.UP * 2, Vector3(.45, 4, .45))
			for j in 7:
				k.put(
					"orb",
					"ivy" if j % 2 else "leaf",
					(
						origin
						+ Vector3(
							rng.randf_range(-1.6, 1.6), rng.randf_range(3.5, 6.1), rng.randf_range(-1.4, 1.4)
						)
					),
					Vector3(3.8, 3, 3.8)
				)
			k.box("pier", origin + Vector3.UP * .34, Vector3(2, .68, 2), true)
		turret(Vector3(s * 6, 0, -21), 15, 5.4)
		k.box("teal", Vector3(s * 5.45, 7.36, -18.31), Vector3(1.95, 6.12, .08))
		k.put(
			"ring", "gold", Vector3(s * 5.45, 7.44, -18.2), Vector3(1.53, 1.53, 1.53), Vector3(PI / 2, 0, 0)
		)
		k.box("cream", Vector3(s * 5.45, 7.43, -18.15), Vector3(.52, .52, .06), false, Vector3(0, 0, PI / 4))
	# North gate, individual voussoirs and an astronomical dial.
	k.box("brick", Vector3(0, 10.05, -21), Vector3(9, 5.8, 4.7), true)
	for i in 21:
		var a = i * PI / 20
		k.box(
			"lime",
			Vector3(cos(a) * 3.94, 3.89 + sin(a) * 3.94, -19.58),
			Vector3(.94, .58, 3),
			false,
			Vector3(0, 0, a)
		)
	k.put("post", "night", Vector3(0, 10.34, -18.54), Vector3(4.45, .4, 4.45), Vector3(PI / 2, 0, 0))
	k.put("ring", "gold", Vector3(0, 10.34, -18.28), Vector3.ONE * 4.44, Vector3(PI / 2, 0, 0))
	for i in 12:
		var a = i * TAU / 12
		k.box(
			"cream",
			Vector3(sin(a) * 1.69, 10.34 + cos(a) * 1.69, -18.23),
			Vector3(.083, .4, .06),
			false,
			Vector3(0, 0, -a)
		)
	k.beam("gold", Vector3(0, 10.34, -18.2), Vector3(-.56, 11.06, -18.2), .135)
	pendulum = k.piece(k.level, "box", "gold", Vector3(0, 10.34, -18.17), Vector3(.083, 2.97, .086))
	k.box("slate", Vector3(0, 13.07, -21), Vector3(9.4, .46, 5.25))
	pennants(Vector3(-19, 9, -9), Vector3(19, 9, -9), 32)
	pennants(Vector3(-24, 10, 9), Vector3(24, 10, 9), 39)
	fountain(Vector3(-8, 0, 1.5))
	fountain(Vector3(9, 0, 22))


func crate(p, dynamic = false):
	if dynamic:
		var b = RigidBody3D.new()
		b.mass = 6
		b.linear_damp = 1.36
		b.angular_damp = 3.0
		b.position = p + Vector3.UP * .575
		k.level.add_child(b)
		k.collider(b, Vector3.ZERO, Vector3.ONE * 1.12)
		k.piece(b, "box", "plank", Vector3.ZERO, Vector3.ONE * 1.09)
		for s in [-1, 1]:
			for j in [-1, 1]:
				k.piece(b, "box", "umber", Vector3(0, j * .48, s * .55), Vector3(1.11, .105, .05))
				k.piece(
					b,
					"box",
					"timber",
					Vector3(0, 0, s * .556),
					Vector3(.088, 1.37, .052),
					Vector3(0, 0, j * .82)
				)
		boxes.append([b, b.transform])
		b.add_to_group("loose")
	else:
		k.box("timber", p + Vector3.UP * .56, Vector3.ONE * 1.12, true)
		for s in [-1, 1]:
			k.box("plank", p + Vector3(0, .56, .58), Vector3(.1, 1.4, .06), false, Vector3(0, 0, s * .787))
			k.box("umber", p + Vector3(0, .56 + s * .49, 0), Vector3(1.16, .11, 1.17))


func mist(p, size):
	var volume = FogVolume.new()
	volume.position = p
	volume.size = size
	volume.material = FogMaterial.new()
	volume.material.albedo = Color("72889a")
	volume.material.density = .061
	volume.material.edge_fade = 2.1
	volume.material.height_falloff = .29
	k.level.add_child(volume)


func lane():
	for s in [-1, 1]:
		for i in 6:
			house(Vector3(s * 7.58, 0, -29 - i * 8), 8, 8.35, rng.randi_range(3, 5), -s * PI / 2)
			if i % 2 == 0:
				lamp(Vector3(s * 2.88, 0, -29 - i * 8))
			else:
				crate(Vector3(s * 2.7, 0, -29 - i * 8))
		for i in 2:
			k.box("timber", Vector3(s * 2.97, 2.4, -38 - i * 21), Vector3(.23, 4.8, .26), true)
	for i in 2:
		k.box("timber", Vector3(0, 4.82, -38 - i * 21), Vector3(7.4, .29, 5.25), true)
		k.box("hull", Vector3(0, 6.42, -38 - i * 21), Vector3(7.4, 3.04, 5))
		for s in [-1, 1]:
			k.beam(
				"umber",
				Vector3(s * 3.3, 2.95, -35.44 - i * 21),
				Vector3(s * 1.63, 4.83, -35.44 - i * 21),
				.25
			)
	for x in [-2.32, -1.16, 0, 1.16, 2.32]:
		crate(Vector3(x, 0, -47.6), true)
	for z in [-24, -41, -55, -67]:
		k.put("orb", "water", Vector3(1.66 * sin(z), .002, z), Vector3(2.2, .015, 4.88))
	mist(Vector3(0, 1, -48), Vector3(9, 8, 50))
	pennants(Vector3(-4, 6, -65), Vector3(4, 6, -65), 9)


func bridge(x, z, length):
	var a = Vector3(x - length * .5, 4.84, z)
	var b = Vector3(x + length * .5, 4.84, z)
	var last = a
	for i in range(1, 31):
		var t = float(i) / 30
		var point = a.lerp(b, t) - Vector3.UP * 1.56 * sin(PI * t)
		k.box(
			"plank" if i % 2 else "timber",
			(point + last) / 2,
			Vector3(point.distance_to(last) - .017, .14, 2),
			true,
			Vector3(0, 0, atan2(point.y - last.y, point.x - last.x))
		)
		for s in [-1, 1]:
			var end = Vector3(0, 1.13, s * .91)
			k.beam("rope", point + end, last + end, .065)
			if i % 3 == 0:
				k.beam("umber", point + end, point + Vector3(0, 0, s * .91), .11)
		last = point


func wharf():
	for row in 9:
		for col in 13:
			var x = (col - 6) * 11
			var z = -78 - row * 10
			if (abs(x) < 10 and z >= -98) or (x >= -2 and x <= 33 and z <= -88):
				continue
			var pos = Vector3(x + rng.randf_range(-.86, .86), 0, z + rng.randf_range(-1, 1))
			house(
				pos,
				rng.randf_range(6.6, 8.02),
				rng.randf_range(5.5, 7.6),
				rng.randi_range(1, 3),
				[0, PI * .5, PI, -PI * .5][rng.randi() % 4],
				true
			)
			if row % 2 and not (x == 11 and z == -88):
				crate(pos + Vector3(4.55, 0, 3.32))
	for i in 4:
		var z = -101 - 10 * i
		house(Vector3(5.2, 0, z), 8.36, 9.3, rng.randi_range(1, 3), PI / 2, true)
		house(Vector3(27, 0, z), 8.36, 9.3, rng.randi_range(2, 3), -PI / 2, true)
		crate(Vector3(10.73, 0, z))
		crate(Vector3(21.3, 0, z - .9), i % 2 == 0)
		lamp(Vector3(11 if i % 2 else 21, 0, z + 2))
	bridge(0, -81, 16)
	bridge(16, -106, 14.4)
	bridge(16, -128, 14.4)
	for j in 3:
		pennants(Vector3(8, 6, -99 - j * 11), Vector3(24, 7, -99 - j * 11), 14)
	for p in [Vector3(4, 0, -88), Vector3(11, 0, -96), Vector3(16, 0, -113), Vector3(16, 0, -136)]:
		k.put("orb", "water", p + Vector3.UP * .001, Vector3(3.12, .025, 4.6))
		if p.z > -100:
			lamp(p + Vector3(-2.51, 0, -2.36))
	for z in [-87, -112, -140]:
		mist(Vector3(13, 1, z), Vector3(68, 6, 40))
	for i in 7:
		turret(Vector3(-53 + i * 18, 0, -177), 11.5, 6.55)


func warehouse():
	var c = Vector3(16, 0, -154)
	# Walls, threshold, exposed trusses and lanterns.
	k.box("plank", c - Vector3.UP * .068, Vector3(22, .17, 24), true)
	k.box("timber", c + Vector3(0, 3.73, -12), Vector3(22, 7.5, .51), true)
	for s in [-1, 1]:
		k.box("timber", c + Vector3(s * 11, 3.73, 0), Vector3(.47, 7.5, 24), true)
		k.box("hull", c + Vector3(s * 6.58, 3.73, 12), Vector3(8.86, 7.5, .49), true)
		k.box(
			"slate",
			c + Vector3(s * 5.61, 8.82, 0),
			Vector3(12.54, .46, 25.69),
			false,
			Vector3(0, 0, -s * .241)
		)
		k.box("plank", c + Vector3(s * 2.21, 2.36, 12.25), Vector3(.36, 4.74, .64), true)
		lamp(c + Vector3(s * 3, 0, 13))
		lamp(c + Vector3(s * 8.9, 0, 1.7))
		lamp(c + Vector3(s * 6, 0, -10))
		for j in 8:
			var p = c + Vector3(s * 10.51, 0, -10.51 + j * 3)
			k.box("umber", p + Vector3.UP * 3.77, Vector3(.44, 7.54, .44), true)
			k.box("window", p + Vector3(-s * .18, 5.43, 1.48), Vector3(.12, 1.49, 1.28))
			k.box("iron", p + Vector3(-s * .26, 5.43, 1.48), Vector3(.13, .093, 1.42))
			if j % 2 == 0:
				k.box("timber", p + Vector3(-s * 10.51, 7.37, 0), Vector3(21.6, .33, .41))
				k.beam("umber", p + Vector3.UP * 4.74, p + Vector3(-s * 3, 7.29, 0), .34)
		for j in 6:
			var p = c + Vector3(s * (8.9 - j % 2), 0, -3 + j * 2.3)
			if p.distance_to(KEY) > 2.6 and p.distance_to(CLOCK) > 2:
				crate(p)
				if j % 2 == 0:
					crate(p + Vector3.UP * 1.133)
	k.box("hull", c + Vector3(0, 6.02, 12), Vector3(4.48, 3.12, .5))
	k.box("umber", c + Vector3(0, 4.83, 12.44), Vector3(7, .71, .64))
	k.put("ring", "gold", c + Vector3(0, 6.18, 12.5), Vector3.ONE * 2.36, Vector3(PI / 2, 0, 0))
	k.box("signal", c + Vector3(0, 6.18, 12.57), Vector3(.88, .88, .13), false, Vector3(0, 0, .785))
	for obj in [KEY, CLOCK]:
		k.box("timber", obj - Vector3.UP * 1.07, Vector3(1.91, .27, 1), true)
		for side in [-1, 1]:
			k.box("umber", obj + Vector3(.74 * side, -.66, 0), Vector3(.13, 1.04, .46), true)
		k.box("plank", obj - Vector3.UP * .21, Vector3(2.11, .19, 1.13), true)
	for p in [CLOCK, CHAIN, BELL]:
		k.put("ring", "signal", p + Vector3.UP * .71, Vector3.ONE * .54, Vector3(PI / 2, 0, 0))
	k.put("cone", "gold", CLOCK, Vector3(.42, .37, .42))
	k.put("cone", "gold", CLOCK + Vector3.UP * .35, Vector3(.42, .37, .42), Vector3(PI, 0, 0))
	for j in 17:
		k.put("ring", "iron", CHAIN + Vector3.UP * j * .289, Vector3.ONE * .4, Vector3(PI / 2, j * PI / 2, 0))
	k.put("ring", "gold", CHAIN, Vector3.ONE * .62, Vector3(PI / 2, 0, 0))
	bell = k.piece(k.level, "taper", "gold", BELL + Vector3.UP * .97, Vector3(1.44, 1.4, 1.44))
	k.put("post", "umber", BELL + Vector3.UP * 3.61, Vector3(.21, 4.85, .21))
	k.put("ring", "iron", BELL + Vector3.UP * .26, Vector3(1.53, 2, 1.53))
	k.put("orb", "gold", BELL, Vector3.ONE * .42)


func cycle(t):
	pendulum.rotation.z = -t * .31
	for i in lights.size():
		lights[i].light_energy = 3.45 + .32 * sin(13 * t + i * 2.1) + .14 * sin(23 * t + i * .51)


func restore():
	for pair in boxes:
		var body = pair[0]
		body.transform = pair[1]
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.sleeping = false


func cask(p):
	k.put("post", "timber", p + Vector3.UP * .604, Vector3(.874, 1.204, .874))
	for h in [.11, .43, .85, 1.14]:
		k.put("post", "iron", p + Vector3.UP * h, Vector3(.905, .072, .905))
	for i in 12:
		var yaw = i * PI / 6
		k.box(
			"plank",
			p + Vector3(cos(yaw) * .431, .61, sin(yaw) * .431),
			Vector3(.015, 1.139, .029),
			false,
			Vector3(0, -yaw, 0)
		)
	k.collider(k.solid, p + Vector3.UP * .591, Vector3(.837, 1.182, .837))


func signboard(p, message, width, yaw = 0.):
	var rot = Vector3(0, yaw, 0)
	var front = Vector3(sin(yaw), 0, cos(yaw))
	var right = Vector3(cos(yaw), 0, -sin(yaw))
	k.box("umber", p, Vector3(width, .79, .17), false, rot)
	k.box("night", p + front * .089, Vector3(width - .142, .655, .044), false, rot)
	for s in [-1, 1]:
		k.put("orb", "gold", p + front * .126 + right * s * (width * .5 - .19), Vector3.ONE * .083)
		k.box("gold", p + front * .132 + Vector3.UP * s * .269, Vector3(width - .237, .02, .036), false, rot)
	var title = Label3D.new()
	title.text = message
	title.font = preload("res://art/DejaVuSerif.ttf")
	title.font_size = 68
	title.modulate = Color("f7daa1")
	title.outline_size = 3
	title.pixel_size = .0047
	title.position = p + front * .142
	title.rotation = rot
	title.visibility_range_end = 48
	title.visibility_range_end_margin = 3
	k.level.add_child(title)


func dressing():
	signboard(Vector3(0, 7.53, -17.88), "С Е В Е Р И Н", 4.45)
	signboard(Vector3(0, 4.31, -35.26), "П Р О Е З Д", 3.41)
	signboard(Vector3(16, 4.74, -141.13), "С О Л Я Н О Й    С К Л А Д", 6.13)
	signboard(Vector3(4, 2.52, -89), "Д О К И    →", 3.81)
	k.box("umber", Vector3(4, 1.25, -89.21), Vector3(.19, 2.67, .19), true)
	for i in 8:
		var p = Vector3(8.04 + i * 2.35, 0, -164.82)
		cask(p)
		cask(p + Vector3.RIGHT * .94)
		if i % 2:
			cask(p + Vector3(.44, 1.21, 0))
	for i in 5:
		var p = Vector3(25.698, 0, -146 - i * 2.91)
		for y in range(1, 4):
			k.box("plank", p + Vector3.UP * (y * 1.03), Vector3(1, .119, 2.74))
			for j in 3:
				k.put(
					"orb",
					"cream" if j % 2 else "timber",
					p + Vector3(0, y * 1.03 + .365, j * .85 - .84),
					Vector3(.76, .67, .769)
				)
				k.put("post", "rope", p + Vector3(0, y * 1.03 + .706, j * .85 - .84), Vector3(.19, .168, .19))
		for s in [-1, 1]:
			k.box("umber", p + Vector3(-.44, 1.977, s * 1.36), Vector3(.159, 3.98, .159))
		k.collider(k.solid, p + Vector3.UP * 2, Vector3(1, 4, 2.72))
	for i in 4:
		for s in [-1, 1]:
			cask(Vector3(s * 19.25, 0, -13 + i * 11))
			cask(Vector3(s * 20.23, 0, -13 + i * 11))
			if i % 2:
				cask(Vector3(s * 19.76, 1.21, -13 + i * 11))
	# Mooring winches, hanging iron chains and lantern embers.
	for i in 4:
		var pos = Vector3(7.7 + i * 5.3, 4.64, -158.38)
		k.put("ring", "iron", pos, Vector3.ONE * 1.42, Vector3(PI / 2, 0, 0))
		k.put("post", "gold", pos, Vector3(.31, .47, .31), Vector3(PI / 2, 0, 0))
		for j in 5:
			k.box("umber", pos, Vector3(.061, 1.236, .13), false, Vector3(0, 0, PI * j / 5.))
		k.beam("rope", pos + Vector3.RIGHT * .67, pos + Vector3(.67, 2.81, 0), .093)
		k.beam("rope", pos - Vector3.RIGHT * .67, pos + Vector3(-.67, 2.81, 0), .093)
	for p in [
		Vector3(-2.87, 2.55, -32),
		Vector3(2.87, 2.55, -56),
		Vector3(16, 3.53, -164.3),
		Vector3(9.8, 2.58, -113),
		Vector3(22.13, 2.58, -113)
	]:
		k.put("taper", "iron", p - Vector3.UP * .31, Vector3(.56, .26, .56), Vector3(PI, 0, 0))
		k.put("post", "iron", p - Vector3.UP * 1.46, Vector3(.11, 2.42, .11))
		k.put("cone", "flame", p, Vector3(.31, .62, .31))
		var embers = CPUParticles3D.new()
		embers.position = p
		embers.mesh = k.shapes.orb
		embers.material_override = k.palette.flame
		embers.amount = 32
		embers.direction = Vector3.UP
		embers.lifetime = .89
		embers.initial_velocity_min = .4
		embers.initial_velocity_max = 1.49
		embers.scale_amount_min = .013
		embers.scale_amount_max = .044
		embers.gravity = Vector3(.16, .29, -.181)
		embers.spread = 19.
		k.level.add_child(embers)
		var fire = OmniLight3D.new()
		fire.position = p + Vector3.UP * .12
		fire.light_color = Color("ff832c")
		fire.omni_range = 7.6
		fire.distance_fade_enabled = true
		fire.distance_fade_begin = 22
		fire.distance_fade_shadow = 17
		fire.distance_fade_length = 7
		k.level.add_child(fire)
		lights.append(fire)


# No extra scenes or streaming gates: both routes share the same world and clock.
func east_quarter():
	var rowseed = rng.state
	rng.seed = 22910
	for z in [-33, -42, -51, -60, -69]:
		if z != -51:
			house(Vector3(26.8, 0, z), 8.83, 8.94, 3 if z > -55 else 2, -PI / 2, z < -51)
		house(Vector3(48.4, 0, z), 8.76, 8.2, 3, -PI / 2, z < -51)
	for z in [-32, -70]:
		for x in [35., 41.]:
			house(Vector3(x, 0, z), 6.48, 7.36, 3 if z == -32 else 2, 0 if z == -70 else PI, z == -70)
	# Colonnaded entry to the dyers' courtyard.
	for x in [13.66, 22.26]:
		for z in [-22, -28]:
			k.put("post", "lime", Vector3(x, 2.4, z), Vector3(.68, 4.8, .68), Vector3.ZERO, true)
			for y in [.21, 4.63]:
				k.put("oct", "pier", Vector3(x, y, z), Vector3(1.05, .42, 1.05))
	k.box("timber", Vector3(18, 5., -25), Vector3(10.2, .43, 7.8), true)
	k.box("stucco", Vector3(18, 6.86, -25), Vector3(9.56, 3.55, 7.8))
	k.box("tile", Vector3(18, 8.8, -25), Vector3(10.2, .38, 8.42))
	for i in [-1, 0, 1]:
		k.box("glass", Vector3(18 + i * 2.7, 6.94, -21.03), Vector3(1.29, 1.86, .19))
		k.box("gold", Vector3(18 + i * 2.7, 6.94, -20.92), Vector3(.072, 1.85, .04))
	signboard(Vector3(18, 4.84, -20.91), "К Р А С И Л Ь Н И", 5.2)
	signboard(Vector3(18, 4.78, -29.06), "П Л О Щ А Д Ь", 5.2, PI)
	for z in [-33., -42., -60., -66.]:
		lamp(Vector3(21.54, 0, z))
		crate(Vector3(12.81, 0, z))
		pennants(Vector3(11.9, 7.5, z), Vector3(22.33, 7.63, z), 11)
	for j in 3:
		var z = -39 - j * 10
		pennants(Vector3(28., 8, z), Vector3(44., 7, z), 17)
		# Dye vats with a raised copper lip and suspended drying cloth.
		for x in [32., 42.]:
			k.put("post", "umber", Vector3(x, .655, z), Vector3(2.57, 1.31, 2.57), Vector3.ZERO, true)
			k.put("ring", "gold", Vector3(x, 1.33, z), Vector3(2.67, 1.5, 2.67))
			k.put("post", ["rust", "teal", "iris"][j], Vector3(x, 1.32, z), Vector3(2.37, .032, 2.37))
			for i in 4:
				k.box(
					["teal", "rust", "iris", "cream"][(i + j) % 4],
					Vector3(x + i * .62 - 1, 4.15, z),
					Vector3(.589, 3.31, .064),
					false,
					Vector3(.075, .03, .044 * i)
				)
	stall(Vector3(42, 0, -45), -PI / 2, "iris")
	stall(Vector3(33, 0, -64), 0, "rust")
	mist(Vector3(18, 1., -51), Vector3(16, 6.5, 44))
	bridge(17, -61, 11.3)
	signboard(Vector3(17, 2.86, -59.85), "Д О К И", 3.38)
	lamp(Vector3(31.3, 0, -46.5))
	lamp(Vector3(41, 0, -54))
	rng.state = rowseed


func ornaments(p, w, d, h, yaw, poor, roof):
	var front = Vector3(sin(yaw), 0, cos(yaw))
	var right = Vector3(cos(yaw), 0, -sin(yaw))
	var base = p + front * d * .5
	var rot = Vector3(0, yaw, 0)
	var number = absi(roundi(p.x * 87 + p.z * 39))
	if not poor or absf(p.x - 16) < 20:
		var count_x = maxi(1, int((w + .56) / .465))
		var count_z = maxi(1, int(d * .62 / .57))
		var width = (w + .56) / count_x
		var deep = d * .62 / count_z
		for s in [-1, 1]:
			var slope = Basis.from_euler(Vector3(.458, yaw + (PI if s < 0 else 0.), 0))
			var center = p + front * s * d * .245 + Vector3.UP * (h + d * .118)
			for row in count_z:
				for col in count_x:
					var offset = Vector3(
						(col + .5 - count_x * .5) * width, .121, (row + .5 - count_z * .5) * deep
					)
					k.put(
						"pantile",
						roof,
						center + slope * offset,
						Vector3(width * 1.007, .39, deep * 1.079),
						slope.get_euler()
					)
	if h > 6. and (not poor or number % 3 == 0):
		var mid = base + Vector3.UP * 3.47 + front * .745
		var span = minf(w * .57, 4.66)
		k.box("timber", mid, Vector3(span, .172, 1.56), false, rot)
		k.box("umber", mid + front * .721 + Vector3.UP * .96, Vector3(span, .112, .115), false, rot)
		for s in [-1, 1]:
			var end = mid + right * s * (span * .5 - .073)
			k.beam("umber", end + front * .61, end - front * .71 - Vector3.UP * 1.24, .149)
			k.box("timber", end + Vector3.UP * .959, Vector3(.092, .11, 1.48), false, rot)
			for j in 4:
				k.box(
					"iron",
					end + front * (j * .44 - .63) + Vector3.UP * .48,
					Vector3(.054, .95, .054),
					false,
					rot
				)
			k.put(
				"taper",
				"tile",
				end + front * .56 + Vector3.UP * 1.17,
				Vector3(.426, .36, .426),
				Vector3(PI, 0, 0)
			)
			for j in 4:
				k.put(
					"orb",
					"ivy" if j % 2 else "leaf",
					end + front * (.59 + j * .093) + Vector3.UP * (1.46 - j * .14),
					Vector3(.351, .35, .331)
				)
		for j in 14:
			var rail = mid + front * .725 + right * (j / 13. - .5) * (span - .12)
			k.box("iron", rail + Vector3.UP * .51, Vector3(.054, .96, .054), false, rot)
			k.put("orb", "gold", rail + Vector3.UP * .91, Vector3.ONE * .121)
		if number % 2 == 0:
			k.box(
				"teal" if number % 4 else "rust",
				mid + front * .812 + Vector3.UP * .386,
				Vector3(1.193, 1.29, .061),
				false,
				rot
			)
	if absf(p.x) < 36. and p.z > -78. and not poor and number % 3 == 1:
		var pos = base + front * .22 + Vector3.UP * 2.83
		var names = ["ПЕКАРНЯ", "ПРЯНОСТИ", "СУКНО", "ЛАВКА СОЛИ", "СТЕКЛО", "МЁД И ВИНО"]
		signboard(pos, names[number % names.size()], 3.32, yaw)
