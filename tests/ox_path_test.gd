extends Node
## 쟁기 소가 나무를 돌아서 굳은 밭까지 걸어가나요? (2026-12-03: 끼였다가 순간이동하던 문제)
## 명령줄: godot --headless --path . res://tests/ox_path_test.tscn

var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.tutorial_over = true
	gs.research_done["ox"] = true
	gs.ox_owned = true
	# 풀밭 한가운데에 벽(숲)을 세우고, 벽 너머에 굳은 밭 하나
	var base := Vector2i(-1, -1)
	for q in gs.tiles:
		var ok := true
		for dx in range(-1, 8):
			for dy in range(-4, 5):
				var t = gs.tiles.get(q + Vector2i(dx, dy))
				if t == null or not t.ground in ["grass", "soil"]:
					ok = false
		if ok:
			base = q
			break
	check(base.x >= 0, "빈 풀밭 찾기")
	for dx in range(-1, 8):
		for dy in range(-4, 5):
			var t: Dictionary = gs.tiles[base + Vector2i(dx, dy)]
			t.ground = "grass"
			t.obstacle = ""
	for dy in range(-3, 4):
		gs.tiles[base + Vector2i(3, dy)].ground = "forest"
	for q in gs.tiles:
		if gs.tiles[q].ground == "soil":
			gs.tiles[q].tilled = true  # 다른 밭은 할 일이 아니게
	var job: Vector2i = base + Vector2i(6, 0)
	gs.tiles[job].ground = "soil"
	gs.tiles[job].tilled = false
	var ox = load("res://scripts/ox.gd").new()
	add_child(ox)
	ox.grid_pos = Vector2(base) + Vector2(0.5, 0.5)
	var max_jump := 0.0
	var bad := false
	var prev: Vector2 = ox.grid_pos
	for i in 1200:
		ox._process(1.0 / 30.0)
		max_jump = maxf(max_jump, ox.grid_pos.distance_to(prev))
		prev = ox.grid_pos
		var tp: Vector2i = Vector2i(floor(ox.grid_pos.x), floor(ox.grid_pos.y))
		if gs.tiles[tp].ground == "forest":
			bad = true
		if gs.tiles[job].tilled:
			break
	check(gs.tiles[job].tilled, "벽 너머 밭을 갈았음")
	check(not bad, "숲 칸을 지나가지 않음")
	check(max_jump < 0.3, "순간이동 없음 (한 번에 가장 많이 움직인 거리 %.2f)" % max_jump)
	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
