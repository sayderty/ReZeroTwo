extends RefCounted

# Local forward is -Z. The eyes are a separate sibling of the articulated body.
var root = Node3D.new()
var body = Node3D.new()
var segments = {}
var tips = {}
var knees = {}
var bag
var k
var role
var costume = ""
var jacket
var skin
var trim
var hair
var scarf
const SLOTS = ["left", "right", "leg_l", "leg_r", "head", "chest"]


func bone(parent, p):
	var node = Node3D.new()
	parent.add_child(node)
	node.position = p
	return node


func mesh(parent, shape, mat, p, s, r = Vector3.ZERO):
	return k.piece(parent, shape, mat, p, s, r)


func _init(parent, kit, identity, style = 0):
	k = kit
	role = identity
	parent.add_child(root)
	root.name = role
	root.add_child(body)
	var designs = {
		"Яр": ["track", "flint", "skin3", "tar"],
		"Ива": ["moss", "cream", "skin", "copper"],
		"Лада": ["pearl", "gold", "skin2", "silverhair"],
		"Горн": ["timber", "red", "skin", "salt"],
		"Звонарь": ["coal", "gold", "skin2", "night"],
		"Страж": ["red", "iron", "skin", "tar"],
		"Житель":
		[
			["teal", "cream", "indigo", "rust", "moss"][style % 5],
			"umber",
			["skin", "skin2", "skin3"][style % 3],
			["salt", "tar", "copper"][style % 3]
		]
	}
	var look = designs[role]
	jacket = look[0]
	trim = look[1]
	skin = look[2]
	hair = look[3]
	var torso = bone(body, Vector3(0, 1.22, 0))
	segments.chest = torso
	costume = {"Яр": "runner", "Ива": "scout", "Лада": "warden", "Звонарь": "keeper"}.get(role, "")
	if costume != "":
		k.wear(torso, costume + "Chest", skin)
		if costume in ["warden", "keeper"]:
			scarf = bone(torso, Vector3(0, .21, .115))
			k.wear(scarf, costume + "Cape", skin)
	else:
		mesh(torso, "taper", jacket, Vector3(0, .026, 0), Vector3(.491, .522, .306), Vector3(PI, 0, 0))
		mesh(torso, "orb", jacket, Vector3(0, .195, 0), Vector3(.566, .19, .317))
		mesh(torso, "taper", jacket, Vector3(0, -.254, 0), Vector3(.477, .254, .336))
		mesh(torso, "post", "tar", Vector3(0, -.183, 0), Vector3(.451, .09, .34))
		mesh(torso, "box", "gold", Vector3(0, -.18, -.171), Vector3(.097, .066, .028))
		mesh(torso, "post", skin, Vector3(0, .313, 0), Vector3(.17, .198, .16))
		mesh(torso, "post", trim, Vector3(0, .262, 0), Vector3(.335, .09, .319))
		mesh(torso, "box", trim, Vector3(.023, .055, -.158), Vector3(.038, .394, .021), Vector3(0, 0, -.32))
		for i in 3:
			mesh(torso, "orb", "gold", Vector3(-.048, .115 - i * .087, -.151), Vector3.ONE * .023)
		if identity == "Горн":
			scarf = bone(torso, Vector3(0, .21, .115))
			mesh(scarf, "taper", jacket, Vector3(0, -.404, .122), Vector3(.64, .99, .14), Vector3(-.21, 0, 0))
			mesh(scarf, "box", trim, Vector3(0, -.86, .22), Vector3(.53, .055, .15))
	face()
	for i in 4:
		make_limb(i)
	if role == "Яр":
		bag = bone(tips.left, Vector3(0, -.03, 0))
		mesh(bag, "box", "cream", Vector3(-.018, -.326, 0), Vector3(.27, .358, .354))
		for s in [-1, 1]:
			mesh(
				bag,
				"ring",
				"rust",
				Vector3(.058 * s, -.106, 0),
				Vector3(.28, .225, .245),
				Vector3(0, 0, PI / 2)
			)
			mesh(
				bag,
				"box",
				"rust",
				Vector3(-.018, -.326, s * .182),
				Vector3(.116, .116, .017),
				Vector3(0, 0, .785)
			)
		mesh(bag, "orb", "plank", Vector3(.081, -.107, -.08), Vector3(.106, .38, .119), Vector3(.24, 0, .21))
	if identity == "Горн":
		root.scale = Vector3(1.47, 1.27, 1.47)
	if identity == "Звонарь":
		root.scale = Vector3.ONE * 1.1
	if identity == "Ива":
		root.scale = Vector3.ONE * .955
	pose(0., 0., 0.)


func face():
	var head = bone(body, Vector3(0, 1.68, -.016))
	segments.head = head
	if costume in ["scout", "warden"]:
		k.wear(head, costume + "Head", skin)
		return
	mesh(head, "orb", skin, Vector3.ZERO, Vector3(.286, .356, .303))
	mesh(head, "orb", skin, Vector3(0, -.073, -.032), Vector3(.224, .201, .226))
	mesh(head, "taper", skin, Vector3(0, -.04, -.15), Vector3(.045, .073, .042))
	mesh(head, "orb", hair, Vector3(0, .089, .019), Vector3(.315, .245, .324))
	mesh(head, "orb", hair, Vector3(0, .016, .097), Vector3(.295, .284, .165))
	mesh(head, "box", "tar", Vector3(0, -.094, -.14), Vector3(.067, .009, .009))
	for s in [-1, 1]:
		mesh(head, "orb", skin, Vector3(.138 * s, -.021, 0), Vector3(.055, .108, .056))
		mesh(head, "orb", "salt", Vector3(.061 * s, .001, -.137), Vector3(.069, .033, .019))
		mesh(head, "orb", "eye", Vector3(.06 * s, 0, -.148), Vector3(.027, .031, .011))
		mesh(
			head,
			"box",
			hair,
			Vector3(.058 * s, .033, -.143),
			Vector3(.078, .013, .012),
			Vector3(0, 0, .14 * s)
		)
		mesh(head, "taper", hair, Vector3(.129 * s, .043, -.055), Vector3(.074, .21, .132), Vector3(0, 0, PI))
	if role == "Горн":
		mesh(head, "taper", "salt", Vector3(0, -.157, -.091), Vector3(.255, .24, .191), Vector3(PI, 0, 0))
		mesh(head, "orb", "salt", Vector3(0, -.085, -.157), Vector3(.207, .065, .067))
	elif role == "Звонарь":
		mesh(head, "orb", "coal", Vector3(0, .06, .025), Vector3(.412, .482, .41))
		mesh(head, "orb", "gold", Vector3(0, -.018, -.146), Vector3(.269, .311, .116))
		for s in [-1, 1]:
			mesh(head, "orb", "ink", Vector3(.058 * s, .005, -.197), Vector3(.087, .057, .024))
			mesh(head, "orb", "danger", Vector3(.058 * s, .006, -.212), Vector3(.026, .017, .01))
	elif role == "Страж":
		mesh(head, "post", "red", Vector3(0, -.098, 0), Vector3(.324, .11, .342))
		mesh(head, "orb", "iron", Vector3(0, .123, 0), Vector3(.364, .212, .374))
	elif role == "Яр":
		for child in head.get_children():
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func make_limb(i):
	var arm = i < 2
	var id = SLOTS[i]
	var upper = bone(body, Vector3.ZERO)
	var lower = bone(body, Vector3.ZERO)
	var tip = bone(body, Vector3.ZERO)
	segments[id] = upper
	knees[id] = lower
	tips[id] = tip
	if costume != "":
		var side = "L" if i % 2 == 0 else "R"
		k.wear(upper, costume + ("Arm" if arm else "Thigh") + side, skin)
		k.wear(lower, costume + ("Sleeve" if arm else "Shin") + side, skin)
		if arm:
			var grip = role == "Звонарь" or (role == "Яр" and i == 0)
			k.wear(tip, ("grip" if grip else "hand") + side, skin)
			if role == "Звонарь":
				k.wear(tip, "crescent" + side, skin)
		elif role == "Яр":
			k.wear(tip, "shoe" + side, skin)
		else:
			mesh(tip, "orb", "tar", Vector3(0, -.039, -.062), Vector3(.159, .153, .296))
			mesh(tip, "orb", "ink", Vector3(0, -.094, -.054), Vector3(.155, .052, .283))
		return
	var mat = jacket if arm else "night"
	var length = .32 if arm else .436
	var w = .151 if arm else .196
	mesh(
		upper, "taper", mat, Vector3.DOWN * length * .5, Vector3(w * .86, length, w * .89), Vector3(PI, 0, 0)
	)
	mesh(upper, "orb", mat, Vector3.ZERO, Vector3.ONE * w)
	mesh(lower, "orb", mat, Vector3.ZERO, Vector3.ONE * (w * .82))
	mesh(
		lower,
		"taper",
		mat if arm else "tar",
		Vector3.DOWN * length * .46,
		Vector3(w * .73, length * .99, w * .75),
		Vector3(PI, 0, 0)
	)
	mesh(
		lower, "post", trim if arm else "umber", Vector3.DOWN * length * .79, Vector3(w * .79, .065, w * .79)
	)
	if arm:
		mesh(upper, "post", trim, Vector3.DOWN * .106, Vector3(w * .999, .039, w * .97))
		mesh(tip, "orb", skin, Vector3(0, -.041, -.015), Vector3(.089, .146, .11))
		mesh(tip, "orb", skin, Vector3(.038 if i == 0 else -.038, -.04, -.047), Vector3(.041, .091, .042))

	else:
		mesh(tip, "orb", "tar", Vector3(0, -.039, -.062), Vector3(.159, .153, .296))
		mesh(tip, "box", "ink", Vector3(0, -.097, -.058), Vector3(.153, .043, .266))


# Analytic two-link IK: project pole onto the plane perpendicular to the target.
func solve(id, start, end, pole, length):
	var axis = (end - start).normalized()
	var d = clampf(start.distance_to(end), .055, 2 * length - .0001)
	var height = sqrt(maxf(0., length * length - d * d * .25))
	var bend = (pole - axis * axis.dot(pole)).normalized()
	var joint = start + axis * d * .5 + bend * height
	end = start + axis * d
	segments[id].transform = Transform3D(Basis(Quaternion(Vector3.DOWN, (joint - start).normalized())), start)
	knees[id].transform = Transform3D(Basis(Quaternion(Vector3.DOWN, (end - joint).normalized())), joint)
	tips[id].position = end


func pose(
	t, phase, motion, reach = 0., target = Vector3.ZERO, hand = "right", limp = 0., crawl = false, attack = 0.
):
	var stride = sin(phase) * motion
	var lift = sin(t * 2.7) * .006 + absf(stride) * .028 - absf(limp) * .062
	body.position.y = lift
	body.rotation.x = 0.
	if crawl:
		body.rotation.x = -1.24
		body.position.y = -.12 + lift * .5
	segments.chest.rotation.y = stride * .105
	segments.head.rotation.y = sin(t * 1.44) * .087
	if scarf:
		scarf.rotation.x = -.07 - motion * .32 + cos(phase) * .07 * motion
	for i in 2:
		var s = -1 if i == 0 else 1
		var id = SLOTS[i]
		var wrist = Vector3(
			s * .331 + .012 * sin(t * 2), .868 + absf(stride) * .133, -.103 + s * .348 * stride
		)
		if crawl:
			wrist = Vector3(s * .33, 1.68 + s * .24 * stride, -.38)
		if id == hand and reach > 0:
			wrist = wrist.lerp(body.to_local(target), reach)
		if attack > 0.:
			wrist = wrist.lerp(Vector3(.224 * s, 1.45, -.688), attack)
		solve(id, Vector3(s * .256, 1.438, 0), wrist, Vector3(s * .37, 0, .97), .32)
		var extend = reach if id == hand else 0.
		tips[id].rotation.x = extend * 1.35 + attack * .39 + stride * s * .095
		tips[id].rotation.z = -s * extend * .27
		var step = s * stride
		var foot = Vector3(s * .115, .117 + maxf(0., s * cos(phase)) * motion * .172 - lift, step * .318)
		if crawl:
			foot = Vector3(s * .156, .197, s * .12 * stride)
		solve(SLOTS[2 + i], Vector3(s * .112, .933, 0), foot, Vector3(.061 * s, 0, -1), .436)
	if bag:
		bag.rotation.x = sin(phase - .37) * motion * .32 - tips.left.rotation.x
		bag.visible = tips.left.visible and not crawl


func disable(id, removed):
	segments[id].visible = not removed
	if tips.has(id):
		knees[id].visible = not removed
		tips[id].visible = not removed


func reset():
	for id in SLOTS:
		disable(id, false)
	pose(0., 0., 0.)
