extends RefCounted

var k
var scene
var trails = []
var stains = []
var spray = []
var parts = []
var pools = []
var bonds = []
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
	var q = Quaternion(Vector3.UP, normal.normalized())
	decal.transform = Transform3D(Basis(q) * Basis(Vector3.UP, random.randf_range(-PI, PI)), point)
	parent.add_child(decal)
	stains.append(decal)
	return decal


func puddle(point, diameter):
	var d = paint(scene, Vector3(point.x, .034, point.z), Vector3.UP, .27)
	pools.append([d, diameter])


func wound(person, id):
	var segment = person.segments[id]
	var point = segment.global_position
	if id != "head":
		point.y -= .107
	var burst = CPUParticles3D.new()
	burst.amount = 48
	burst.lifetime = .68
	burst.one_shot = true
	burst.explosiveness = .95
	burst.position = point
	burst.direction = Vector3(.4, .8, -.4)
	burst.spread = 109
	burst.initial_velocity_min = 1.3
	burst.initial_velocity_max = 4.4
	burst.scale_amount_min = .013
	burst.scale_amount_max = .045
	burst.gravity = Vector3.DOWN * 10
	burst.mesh = k.shapes.orb
	burst.material_override = k.palette.wound
	scene.add_child(burst)
	burst.emitting = true
	spray.append(burst)
	paint(segment, Vector3(0, -.087, -.08), Vector3.FORWARD, .41, .29)
	paint(person.segments.chest, Vector3(.046, .065, -.151), Vector3.FORWARD, .55, .31)
	puddle(person.root.global_position, 1.3)
	for i in 12:
		var angle = TAU * i / 12.
		var dir = Vector3(sin(angle), random.randf_range(-.47, .15), cos(angle))
		var query = PhysicsRayQueryParameters3D.create(point, point + dir * 4.6, 1)
		var hit = scene.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			paint(scene, hit.position, hit.normal, random.randf_range(.27, .96))


func fragment(node, length, radius):
	var item = RigidBody3D.new()
	item.mass = 2.1
	item.collision_layer = 4
	item.collision_mask = 1 | 4
	item.add_to_group("loose")
	scene.add_child(item)
	item.global_transform = node.global_transform.orthonormalized()
	item.position -= item.basis.y * length * .5
	var geometry = node.duplicate()
	item.add_child(geometry)
	geometry.transform = Transform3D(Basis.IDENTITY, Vector3.UP * length * .5)
	for child in geometry.find_children("*", "MeshInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = radius
	shape.shape.height = maxf(radius * 2, length + .025)
	item.add_child(shape)
	k.piece(item, "orb", "wound", Vector3.UP * length * .5, Vector3.ONE * radius * 1.86)
	item.linear_velocity = Vector3(.62, 1.52, -1.23)
	item.angular_velocity = Vector3(1.37, .64, 2.4)
	parts.append(item)
	return item


func detach(person, id):
	var arm = id == "left" or id == "right"
	var length = .32 if arm else .436
	var upper = fragment(person.segments[id], 0 if id == "head" else length, .146 if id == "head" else .082)
	if id != "head":
		var lower = fragment(person.knees[id], length, .086)
		var end = person.tips[id].duplicate()
		lower.add_child(end)
		end.transform = Transform3D(Basis.IDENTITY, Vector3.DOWN * length * .5)
		var joint = PinJoint3D.new()
		scene.add_child(joint)
		joint.global_position = person.knees[id].global_position
		joint.node_a = joint.get_path_to(upper)
		joint.node_b = joint.get_path_to(lower)
		bonds.append(joint)
	trails.append([upper, upper.position, 0])
	person.disable(id, true)


func tick(n):
	for pool in pools:
		var d = pool[0]
		var v = move_toward(d.size.x, pool[1], .006)
		d.size = Vector3(v, .18, v)
	if n % 7 == 0:
		for trace in trails:
			var b = trace[0]
			if b.position.y < .46 and b.position.distance_to(trace[1]) > .16:
				paint(scene, Vector3(b.position.x, .022, b.position.z), Vector3.UP, .46)
				trace[1] = b.position
			if b.sleeping and trace[2] == 0:
				puddle(b.position, 1.66)
				trace[2] = 1


func clear():
	for batch in [bonds, stains, parts, spray]:
		for obj in batch:
			if is_instance_valid(obj):
				obj.queue_free()
		batch.clear()
	trails.clear()
	pools.clear()
	random.seed = 9781
