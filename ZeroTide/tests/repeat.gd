extends SceneTree
const Score = preload("res://game/score.gd")
const LAST = 10560


func _initialize():
	# Record every position and every attack phase in one loop, then visit the
	# same ticks in reverse, independent of the actual order of simulation.
	var timeline = Score.new()
	var path = PackedVector3Array()
	var events = PackedInt32Array()
	for t in range(LAST + 1):
		for id in Score.COUNT:
			path.append(timeline.position(id, t))
		for id in range(3, 7):
			events.append(timeline.beat(id, t))
	var next = Score.new()
	for t in range(LAST, -1, -1):
		for id in Score.COUNT:
			var p = next.position(id, t)
			if not p.is_finite() or p != path[t * Score.COUNT + id]:
				printerr("Mismatch on tick ", t, " actor ", id)
				quit(1)
				return
		for id in range(3, 7):
			if next.beat(id, t) != events[t * 4 + id - 3]:
				printerr("Attack mismatch on tick ", t)
				quit(1)
				return
	print("PASS: ", path.size(), " NPC positions and ", events.size(), " attack phases, ticks 0–", LAST)
	quit()
