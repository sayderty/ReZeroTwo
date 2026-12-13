extends RefCounted

# Every entry is sampled from an integer tick. Routes have no dependency on
# player position, rendering, RNG, integration, or a previous actor transform.
const BOSS_TICK = 9000
const CAST = ["Ива", "Лада", "Горн", "Звонарь", "Страж", "Страж", "Страж"]
const COUNT = 25
const CHASE = [
	[0, -11, 0],
	[300, -11, 0],
	[445, -1, -5],
	[630, 0, -22],
	[930, -.35, -46],
	[1000, -.35, -49],
	[1350, 0, -78],
	[1500, 2, -86],
	[1710, 15, -93],
	[2260, 16, -137],
	[2370, 16, -145],
	[2500, 19, -151]
]
const DUEL = [
	[0, 16, -141],
	[200, 16, -153],
	[345, 21, -155],
	[512, 23, -161],
	[721, 16, -157],
	[916, 10, -160],
	[1080, 12, -154],
	[1290, 16, -149],
	[1440, 16, -141]
]


func interpolate(points, t):
	for j in range(1, points.size()):
		var end = points[j]
		if t <= end[0]:
			var start = points[j - 1]
			var alpha = clampf(float(t - start[0]) / (end[0] - start[0]), 0, 1)
			return Vector3(lerpf(start[1], end[1], alpha), .022, lerpf(start[2], end[2], alpha))
	var last = points.back()
	return Vector3(last[1], .022, last[2])


func position(i, tick):
	if i < 2:
		var t = tick - i * 117
		var p = interpolate(CHASE, t)
		if i == 1:
			p.x += .895
			if t > 2320:
				p = Vector3(16.895, .022, -141.36).lerp(
					Vector3(13.4, .022, -148.7), clampf((t - 2320.) / 145., 0, 1)
				)
		if tick >= BOSS_TICK + 80:
			var exit_point = Vector3(8.7, .022, -145.9) if i == 0 else Vector3(17.2, .022, -156.0)
			p = p.lerp(exit_point, smoothstep(BOSS_TICK + 80., BOSS_TICK + 371., float(tick)))
		if t >= 930 and t < 1000:
			p.y += 1.38 * sin(PI * (t - 930) / 70.)
		return p
	if i == 2:
		return Vector3(22.8, .022, -152.1)
	if i == 3:
		if tick < BOSS_TICK:
			return Vector3(16, .022, -141)
		return interpolate(DUEL, (tick - BOSS_TICK) % 1440)
	if i < 7:
		var t = (tick + i * 171) % 660
		var x = sin(TAU * t / 330.) * 1.95
		var middle = [-32., -42., -60.][i - 4]
		var span = 4.5 if i == 5 else 6.6
		return Vector3(x, .022, middle + span * sin(TAU * t / 660.))
	var phase = TAU * ((tick + i * 271) % 1800) / 1800.0
	if i < 17:
		var side = 1 if i % 2 else -1
		var p = Vector3(side * (4.9 + ((i - 7) / 2) * 1.44) + cos(phase) * .72, .02, 6 + sin(phase) * 13.2)
		if side < 0:
			p.x += (-3.85 if i >= 12 else 3.85) * exp(-pow((p.z - 1.5) / 4.3, 2))
		return p
	return Vector3(-10.2 + (i - 17) * 2.85 + cos(phase) * 1.32, .02, 26.8 + sin(phase) * 1.34)


func strike_period(i):
	return 140 if i == 3 else 126


func beat(i, tick):
	return (tick + i * 43) % strike_period(i)


func update(actors, tick, origin):
	for i in actors.size():
		var person = actors[i]
		var point = position(i, tick)
		person.root.position = point
		person.root.visible = (i != 3 or tick >= BOSS_TICK) and point.distance_squared_to(origin) < 78 * 78
		var direction = position(i, tick + 2) - point
		direction.y = 0
		var yaw = (
			atan2(-direction.x, -direction.z)
			if direction.length() > .0001
			else [0.83, -.59, 1.39, 0][mini(i, 3)]
		)
		person.root.rotation.y = yaw
		# Culling is visual only. Pose sampling and the injured merchant must never
		# depend on which district the player is looking at.
		var speed = clampf(direction.length() * 9.7, 0., 1.)
		var attack = 0.0
		if i >= 3 and i <= 6:
			attack = maxf(0., 1. - minf(beat(i, tick), strike_period(i) - beat(i, tick)) / 20.)
		person.pose(
			tick / 60., tick * (.233 if i < 2 else .126), speed, 0., Vector3.ZERO, "right", 0., false, attack
		)
