extends RefCounted

var k
var scene
var trails = []
var stains = []
var spray = []
var parts = []
var pools = []
var bonds = []
var jets = []
var wounded = []
var smears = 0
var random = RandomNumberGenerator.new()


func _init(kit, parent):
	k = kit
	scene = parent
	random.seed = 9781


func paint(parent, point, normal, diameter, depth = .28):
	var decal = Decal.new()
	decal.texture_albedo = preload("res://art/stain.png")
	decal.size = Vector3(diameter, depth, diameter)
	decal.normal_fade = .37
	decal.distance_fade_enabled = false
	var q = Quaternion(Vector3.UP, normal.normalized())
	decal.transform = Transform3D(Basis(q) * Basis(Vector3.UP, random.randf_range(-PI, PI)), point)
	parent.add_child(decal)
	stains.append(decal)
	return decal


func ground(point, distance = 2.2):
	var query = PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * .096, point - Vector3.UP * distance, 1
	)
	return scene.get_world_3d().direct_space_state.intersect_ray(query)


func puddle(point, diameter):
	var hit = ground(point)
	if hit.is_empty():
		return
	# Coalesce stationary bleeding; finished decals live on until the loop changes.
	for pool in pools:
		if pool[0].position.distance_squared_to(hit.position) < .095:
			pool[1] = maxf(pool[1], diameter)
			return
	var d = paint(scene, hit.position, hit.normal, minf(.27, diameter), .15)
	pools.append([d, diameter])


func pulse(point, axis, power, seed_value):
	var burst = GPUParticles3D.new()
	burst.emitting = false
	burst.use_fixed_seed = true
	burst.seed = seed_value
	burst.amount = int(94 * power)
	burst.one_shot = true
	burst.lifetime = .89
	burst.explosiveness = .88
	burst.randomness = .25
	burst.local_coords = false
	burst.fixed_fps = 60
	burst.visibility_aabb = AABB(Vector3(-6, -7, -6), Vector3(12, 13, 12))
	burst.position = point
	var settings = ParticleProcessMaterial.new()
	settings.direction = axis
	settings.spread = 23. + 12. * (1. - power)
	settings.gravity = Vector3.DOWN * 10.4
	settings.initial_velocity_min = 2.27 * power
	settings.initial_velocity_max = 5.61 * power
	settings.damping_min = .18
	settings.damping_max = .67
	settings.particle_flag_align_y = true
	settings.scale_min = .008
	settings.scale_max = .038
	settings.lifetime_randomness = .36
	settings.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	burst.process_material = settings
	var drop = SphereMesh.new()
	drop.radial_segments = 6
	drop.rings = 3
	drop.radius = .45
	drop.height = 2.29
	drop.material = k.palette.wound
	burst.draw_pass_1 = drop
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(burst)
	burst.emitting = true
	spray.append([burst, 67])
	# Sample the spray's ballistic arc against actual level collision geometry.
	for i in 8:
		var v = (
			(
				(
					axis
					+ Vector3(
						random.randf_range(-.42, .42),
						random.randf_range(-.43, .34),
						random.randf_range(-.44, .44)
					)
				)
				. normalized()
			)
			* random.randf_range(2.27, 5.61)
			* power
		)
		var last = point
		for j in range(1, 11):
			var t = j * .09
			var to = point + v * t + Vector3.DOWN * 5.2 * t * t
			var ray = PhysicsRayQueryParameters3D.create(last, to, 1)
			var hit = scene.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				var mark = paint(scene, hit.position, hit.normal, random.randf_range(.15, .65) * power, .18)
				if hit.normal.y < .46:
					mark.size.z *= 1.53
				break
			last = to


func wound(person, id):
	var segment = person.segments[id]
	var side = -1. if id in ["left", "leg_l"] else 1.
	var axis = (person.root.global_basis * Vector3(side * .87, .26, -.64)).normalized()
	var point = segment.global_position - Vector3.UP * .06
	pulse(point, axis, 1., random.randi())
	jets.append([segment, axis, 0])
	paint(segment, Vector3(0, -.087, -.072), Vector3.FORWARD, .41, .25)
	paint(person.segments.chest, Vector3(.046, .065, -.151), Vector3.FORWARD, .55, .31)
	puddle(person.root.global_position, 1.3)
	if person.role != "Яр" and not person in wounded:
		wounded.append(person)


func fragment(node, length, radius, mass, impulse, scale_factor):
	var item = RigidBody3D.new()
	item.mass = mass
	item.continuous_cd = true
	item.contact_monitor = true
	item.max_contacts_reported = 6
	item.physics_material_override = PhysicsMaterial.new()
	item.physics_material_override.friction = .31
	item.physics_material_override.bounce = .055
	item.angular_damp = .84
	item.linear_damp = .24
	item.collision_layer = 4
	item.collision_mask = 1 | 4
	item.add_to_group("loose")
	scene.add_child(item)
	item.global_transform = node.global_transform.orthonormalized()
	item.position -= item.basis.y * length * scale_factor * .5
	var geometry = node.duplicate()
	item.add_child(geometry)
	geometry.transform = Transform3D(
		Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), Vector3.UP * length * scale_factor * .5
	)
	for child in geometry.find_children("*", "MeshInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = radius * scale_factor
	shape.shape.height = maxf(radius * 2, length + .025) * scale_factor
	item.add_child(shape)
	k.piece(
		item,
		"orb",
		"wound",
		Vector3.UP * length * scale_factor * .5,
		Vector3.ONE * radius * scale_factor * 1.86
	)
	item.linear_velocity = impulse
	item.angular_velocity = Vector3(
		random.randf_range(1.3, 4.), random.randf_range(-1., 1.), random.randf_range(-3.2, 3.2)
	)
	parts.append(item)
	trails.append([item, null, false])
	return item


func detach(person, id):
	var arm = id == "left" or id == "right"
	var length = .32 if arm else .436
	var scale_factor = person.root.global_basis.get_scale().y
	var side = -1. if id in ["left", "leg_l"] else 1.
	var momentum = person.root.global_basis * Vector3(2.29 * side, 1.09, -2.14)
	if person.root.get_parent() is CharacterBody3D:
		momentum += person.root.get_parent().velocity * .61
	var mass = 1.74 if arm else 5.2
	var upper = fragment(
		person.segments[id],
		0 if id == "head" else length,
		.146 if id == "head" else .082,
		4.52 if id == "head" else mass,
		momentum,
		scale_factor
	)
	if id != "head":
		var lower = fragment(
			person.knees[id], length, .068 if arm else .084, mass * .68, momentum, scale_factor
		)
		var end = person.tips[id].duplicate()
		lower.add_child(end)
		end.transform = Transform3D(
			Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), Vector3.DOWN * length * scale_factor * .5
		)
		# The hinge starts at the animated joint pose, with finite flexion and extension.
		var joint = HingeJoint3D.new()
		scene.add_child(joint)
		joint.global_transform = Transform3D(
			upper.global_basis.rotated(upper.global_basis.y, PI * .5), person.knees[id].global_position
		)
		joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -1.57 if arm else -.83)
		joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, 1.13 if arm else 1.84)
		joint.exclude_nodes_from_collision = true
		joint.node_a = joint.get_path_to(upper)
		joint.node_b = joint.get_path_to(lower)
		bonds.append(joint)
	person.disable(id, true)


func trail_step(trace):
	var b = trace[0]
	if b.sleeping:
		if not trace[2]:
			puddle(b.position, 1.02)
			trace[2] = true
		return
	trace[2] = false
	if b.get_contact_count() == 0:
		if absf(b.linear_velocity.y) > .48:
			trace[1] = null
		return
	var hit = ground(b.position, .42)
	if hit.is_empty() or hit.normal.y < .44:
		trace[1] = null
		return
	if trace[1] == null:
		trace[1] = hit.position
		paint(scene, hit.position, hit.normal, .29, .12)
		return
	var motion = hit.position - trace[1]
	var length = motion.length()
	if length < .041:
		return
	if length < .9:
		var forward = motion.slide(hit.normal).normalized()
		if forward.length_squared() > .8:
			var stain = paint(scene, (hit.position + trace[1]) * .5, hit.normal, .26, .125)
			stain.basis = Basis(hit.normal.cross(forward), hit.normal, forward).orthonormalized()
			stain.size.z = length * 2.7 + .17
			stain.modulate = Color(.75, .53, .53, .84)
			smears += 1
	trace[1] = hit.position


func tick(n):
	for pool in pools:
		var d = pool[0]
		var v = move_toward(d.size.x, pool[1], .008)
		d.size = Vector3(v, .15, v)
	for jet in jets:
		jet[2] += 1
		if jet[2] in [15, 34]:
			pulse(jet[0].global_position, jet[1], .74 if jet[2] == 15 else .49, random.randi())
	jets = jets.filter(func(j): return j[2] < 35)
	for burst in spray:
		burst[1] -= 1
		if burst[1] <= 0:
			burst[0].queue_free()
	spray = spray.filter(func(b): return b[1] > 0)
	if n % 2 == 0:
		for trace in trails:
			trail_step(trace)
	if n % 45 == 0:
		for person in wounded:
			puddle(person.root.global_position, 2.18)


func clear():
	for burst in spray:
		burst[0].queue_free()
	spray.clear()
	for batch in [bonds, stains, parts]:
		for obj in batch:
			if is_instance_valid(obj):
				obj.queue_free()
		batch.clear()
	jets.clear()
	wounded.clear()
	trails.clear()
	pools.clear()
	smears = 0
	random.seed = 9781
