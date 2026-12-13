extends RefCounted

# A separate 60 Hz clock keeps the simulated day frozen until the hard cut ends.
const FALL = 180
const BLACK = 120
const TOTAL = FALL + BLACK
const WAKE = 64
const BEATS = [0, 43, 82, 117, 148, 171]
var start_height = 1.67
var start_fov = 78.
var start_angles = Vector3.ZERO
var beat = 0.
var tear = 0.
var red = 0.
var waking = 0
var darkness = false
var seconds = 0.


func clear(awakening):
	beat = 0.
	tear = 0.
	red = 0.
	darkness = false
	seconds = 0.
	waking = WAKE if awakening else 0


func silence(g):
	for track in g.waves:
		track.stop()
	for sound in g.get_tree().get_nodes_in_group("cue"):
		sound.stop()
		sound.queue_free()


func begin(g):
	clear(false)
	start_height = g.camera.position.y
	start_angles = g.camera.rotation
	start_fov = g.camera.fov
	silence(g)
	g.play("rewind", -14, 1.3)
	g.play("echo", -6)
	update(g, 0)


func update(g, t):
	darkness = t >= FALL
	if darkness:
		if t == FALL:
			silence(g)
			g.rig.history = false
			beat = 0.
			tear = 0.
			red = 0.
		return
	seconds = t / 60.
	var f = t / float(FALL)
	var fall = smoothstep(.04, .44, f)
	var impact = exp(-pow((f - .44) / .056, 2))
	if t in BEATS:
		g.play("pulse", lerpf(-4., -1., f), .81 + .22 * f)
		beat = 1.
	else:
		beat *= .83
	if t == 77:
		g.play("thud", -6, .72)
	# Brief scanline displacement follows the beats and intensifies just before the cut.
	tear = .11 + .31 * beat + .46 * smoothstep(.58, .98, f) + .25 * impact
	red = clampf(.27 + .66 * smoothstep(.02, .85, f) + .28 * beat, 0., 1.)
	g.camera.position.y = lerpf(start_height, .256, fall) - .049 * impact
	g.camera.position.x = .061 * fall + sin(t * .72) * .007 * beat
	g.camera.rotation = Vector3(
		lerpf(start_angles.x, -.14, fall) - .16 * impact + .026 * beat,
		.034 * sin(f * PI),
		lerpf(start_angles.z, 1.38, fall) + .096 * impact
	)
	g.camera.fov = lerpf(start_fov, 65., f) + beat * 3. - impact * 6.


func wake_step(g):
	if waking == 0:
		return
	var t = 1. - waking / float(WAKE)
	g.camera.rotation.x -= .19 * (1. - smoothstep(.0, .63, t))
	g.camera.position.y -= .107 * exp(-5. * t)
	g.camera.fov += .84 * sin(PI * t * 2.)
	waking -= 1


func aperture():
	if darkness:
		return 0.
	if not waking:
		return 1.
	var t = 1. - waking / float(WAKE)
	return clampf(
		(
			.025
			+ .64 * smoothstep(0., .26, t)
			- .21 * exp(-pow((t - .36) / .086, 2))
			+ .34 * smoothstep(.36, .88, t)
		),
		.02,
		1.
	)
