extends Node
## 건물을 누르면 막힌 곳을 돌아서라도 걸어가 창을 여는지 확인해요.
## 명령줄: godot --headless --path . res://tests/path_test.tscn

var _fails := 0
var _opened := ""
var _msg := ""


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.level = 10
	gs.intro_seen = true
	gs.turtle_met = true
	gs.tutorial_over = true
	for k in gs.tutorial_talked.keys():
		gs.tutorial_talked[k] = true
	for k in gs.tutorial_done.keys():
		gs.tutorial_done[k] = true
	gs._place_buildings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	gs.open_place.connect(func(k): _opened = k)
	gs.message.connect(func(m): _msg = m)
	await _wait(0.5)
	var player = main.get_node("Player")
	var home := Vector2(gs.PLAYER_START) + Vector2(0.5, 0.5)
	check(not gs.is_blocked(gs.PLAYER_START), "시작 칸은 막히지 않음")
	Engine.time_scale = 4.0

	# 1) 모든 건물: 집 앞에서 눌러도 걸어가서 열어요
	for kind in ["kitchen", "market", "lab", "coop", "barn"]:
		check(gs.has_building(kind), "%s 있음" % kind)
		var ok := await _tap(player, home, gs.building_tile(kind) + Vector2i(1, 1), kind)
		check(ok, "%s 누르면 걸어가서 열림 (%s)" % [kind, _msg])

	# 2) 닭장 위·왼쪽을 숲으로 막고 왼쪽 바깥에서 누르면 돌아서 가요
	var a: Vector2i = gs.building_tile("coop")
	var saved := {}
	var wall: Array[Vector2i] = []
	for x in range(a.x - 1, a.x + 2):
		wall.append(Vector2i(x, a.y - 1))   # 위
	for y in range(a.y - 1, a.y + 3):
		wall.append(Vector2i(a.x - 1, y))   # 왼쪽
	for q in wall:
		if gs.tiles.has(q) and not gs.GameData.is_bld(gs.tiles[q].ground):
			saved[q] = gs.tiles[q].ground
			gs.tiles[q].ground = "forest"
	# 벽 바깥에서 막히지 않았고 길이 있는 칸을 골라요 (닭장 뒤쪽·옆쪽)
	var start := Vector2(-1, -1)
	for c in [Vector2i(a.x - 2, a.y), Vector2i(a.x - 2, a.y + 1), Vector2i(a.x, a.y - 2), Vector2i(a.x + 3, a.y), Vector2i(a.x + 1, a.y - 2)]:
		if gs.tiles.has(c) and not gs.is_blocked(c):
			player.grid_pos = Vector2(c) + Vector2(0.5, 0.5)
			player.go_and_act(a)
			var n: int = player._path.size()
			player._has_target = false
			if n >= 4:  # 바로 옆이 아니라 빙 돌아가야 하는 칸
				start = player.grid_pos
				break
	check(start.x >= 0, "벽 바깥 시작 칸 찾음")
	var ok2 := await _tap(player, start, a, "coop")
	check(player._path.is_empty(), "돌아가는 길 끝까지 감")
	check(ok2, "막힌 쪽에서 눌러도 돌아가서 닭장 열림 (%s)" % _msg)

	# 3) 사방이 막힌 닭장: 갈 수 없어도 창은 열어 줘요
	var walls: Array[Vector2i] = []
	for x in range(a.x - 1, a.x + 3):
		walls.append(Vector2i(x, a.y + 2))
		walls.append(Vector2i(x, a.y - 1))
	for y in range(a.y - 1, a.y + 3):
		walls.append(Vector2i(a.x + 2, y))
	for q in walls:
		if gs.tiles.has(q) and not gs.GameData.is_bld(gs.tiles[q].ground):
			if not saved.has(q):
				saved[q] = gs.tiles[q].ground
			gs.tiles[q].ground = "forest"
	var ok3 := await _tap(player, home, a, "coop", 1.0)
	check(ok3, "갈 수 없는 닭장도 누르면 창이 열림")
	for q in saved:
		gs.tiles[q].ground = saved[q]

	# 4) 닭장을 하나 더 지어도 똑같이
	gs.placing_building = "coop#2"
	gs.coins = 99999
	var spot: Vector2i = gs.building_spot("coop")
	var built: bool = spot.x >= 0 and gs.place_building(spot, true)
	check(built, "닭장 2 지음")
	if built:
		var ok4 := await _tap(player, home, gs.building_tile("coop#2"), "coop")
		check(ok4, "닭장 2 누르면 걸어가서 열림 (%s)" % _msg)

	# 5) 숲 한가운데 풀밭은 여전히 '갈 수 없어요'
	var g := Vector2i(-1, -1)
	for p in gs.tiles:
		if gs.tiles[p].ground == "grass" and gs.tiles[p].obstacle == "":
			var shut := true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not gs.is_blocked(p + d):
					shut = false
			if shut:
				g = p
				break
	if g.x >= 0:
		_msg = ""
		player.grid_pos = home
		player.go_and_act(g)
		await _wait(0.2)
		check(_msg == "거기까지 갈 수 없어요", "막힌 풀밭은 갈 수 없다고 알려 줌")

	Engine.time_scale = 1.0
	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _tap(player, from: Vector2, tile: Vector2i, want: String, limit := 12.0) -> bool:
	_opened = ""
	_msg = ""
	player.grid_pos = from
	player.go_and_act(tile)
	var t := 0.0
	while t < limit:
		await _wait(0.1)
		t += 0.1
		if _opened == want:
			return true
		if _msg == "거기까지 갈 수 없어요":
			return false
	return false


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout
