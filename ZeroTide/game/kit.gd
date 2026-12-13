extends RefCounted

var shapes := {}
var palette := {}
var groups := {}
var level: Node3D
var solid: StaticBody3D
var object_count := 0


func _init(parent):
	level = parent
	solid = StaticBody3D.new()
	level.add_child(solid)
	shapes.box = BoxMesh.new()
	var ball = SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 9
	shapes.orb = ball
	for kind in ["post", "cone", "taper", "oct", "spire"]:
		var shape = CylinderMesh.new()
		shape.height = 1.0
		shape.radial_segments = 8 if kind in ["oct", "spire"] else 18
		shape.rings = 1
		if kind == "cone" or kind == "spire":
			shape.top_radius = 0.001
		if kind == "taper":
			shape.top_radius = 0.36
		shapes[kind] = shape
	var ring = TorusMesh.new()
	ring.outer_radius = 0.5
	ring.inner_radius = 0.432
	ring.rings = 32
	ring.ring_segments = 8
	shapes.ring = ring
	for data in [
		["pave", "bcc8d1", "stone", 0.30],
		["brick", "afa699", "stone", .41],
		["pier", "787b7c", "stone", .36],
		["stucco", "ebd6b3", "stone", .16],
		["lime", "fff5da", "stone", .16],
		["redwall", "d99171", "stone", .2],
		["umber", "684536", "wood", .44],
		["timber", "a68166", "wood", .31],
		["plank", "ddc7aa", "wood", .32],
		["hull", "6e7c84", "wood", .39],
		["slate", "45576c", "stone", .49],
		["tile", "af5841", "stone", .63],
		["teal", "207579", "linen", .8],
		["rust", "bb4623", "linen", .8],
		["cream", "ffedbc", "linen", .9],
		["indigo", "303f60", "linen", 1.3],
		["moss", "3f614e", "linen", 1.1],
		["coal", "282932", "linen", 1.4],
		["red", "962f3a", "linen", 1.3],
		["amber", "f28a3c", "linen", 1.5],
		["sea", "276165", "linen", 1.1]
	]:
		var mat = pigment(data[0], data[1])
		mat.albedo_texture = load("res://art/" + data[2] + "_color.png")
		mat.normal_enabled = true
		mat.normal_texture = load("res://art/" + data[2] + "_normal.png")
		mat.roughness_texture = load("res://art/" + data[2] + "_rough.png")
		mat.roughness = .92
		mat.normal_scale = .36 if data[2] == "linen" else .85
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = data[2] != "linen"
		mat.uv1_scale = Vector3.ONE * data[3]
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var colors = {
		"skin": "bb7959",
		"skin2": "8b503b",
		"skin3": "ddac81",
		"eye": "252032",
		"salt": "e4d6be",
		"copper": "923c22",
		"night": "1a222e",
		"tar": "292225",
		"rope": "9f744a",
		"ivy": "41634c",
		"leaf": "768753",
		"apple": "be3428",
		"pear": "e8b744",
		"wound": "5b0713",
		"glass": "203542",
		"ink": "0d1522",
		"foam": "bce6e4"
	}
	for key in colors:
		pigment(key, colors[key])
	pigment("gold", "dca75b", .73, .27)
	pigment("iron", "434752", .72, .47)
	pigment("water", "43858e", .38, .13)
	pigment("flame", "ffab48", 0, .44, 5.4)
	pigment("window", "ffce82", 0, .43, 1.3)
	pigment("signal", "82efe0", .1, .3, 1.6)
	pigment("danger", "ff482a", .1, .4, 2.4)
	palette.glass.roughness = .22
	palette.wound.roughness = .22


func pigment(key, hex, metal = 0.0, rough = .78, glow = 0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if glow > 0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	palette[key] = m
	return m


func piece(parent, shape, mat, p, size, rot = Vector3.ZERO):
	var m = MeshInstance3D.new()
	m.mesh = shapes[shape]
	m.material_override = palette[mat]
	m.transform = Transform3D(Basis.from_euler(rot).scaled_local(size), p)
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(m)
	return m


func collider(parent, p, size, rot = Vector3.ZERO):
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = p
	col.rotation = rot
	parent.add_child(col)
	return col


# Static geometry is submitted in blocks, so entire streets can be culled together.
func put(shape, mat, p, size, rot = Vector3.ZERO, block = false):
	var cell = Vector2i(floori(p.x / 36), floori(p.z / 36))
	var key = str(cell) + shape + mat
	if not groups.has(key):
		groups[key] = [shape, mat, []]
	groups[key][2].append(Transform3D(Basis.from_euler(rot).scaled_local(size), p))
	if block:
		collider(solid, p, size, rot)
	object_count += 1


func box(mat, p, size, block = false, rot = Vector3.ZERO):
	put("box", mat, p, size, rot, block)


func beam(mat, a, b, width):
	var axis = (b - a).normalized()
	var q = Quaternion(Vector3.UP, axis)
	box(mat, (a + b) * .5, Vector3(width, a.distance_to(b), width), false, q.get_euler())


func flush():
	for group in groups.values():
		var many = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shapes[group[0]]
		many.instance_count = group[2].size()
		for i in many.instance_count:
			many.set_instance_transform(i, group[2][i])
		var node = MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = palette[group[1]]
		node.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		level.add_child(node)
	groups.clear()
