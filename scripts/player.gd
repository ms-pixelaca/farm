extends Node2D
## 주인공 해달. 키보드(방향키/WASD + 스페이스)나 터치로 움직여요.
## 터치: 칸을 누르면 그 칸 앞까지 걸어가서 알맞은 행동(치우기/심기/물 주기/수확)을 해요.
## 해달 그림은 farm.gd 가 다른 물건들과 앞뒤 순서를 맞춰서 그려요. 여기는 움직임과 카메라만 맡아요.

const Iso = preload("res://scripts/iso.gd")
const SPEED := 3.0        # 초당 칸 수
const REACH := 0.8        # 목표 칸 중심에서 이 거리(칸) 안에 들어오면 행동해요

var grid_pos := Vector2.ZERO          # 격자 좌표 (칸 단위, 소수)
var facing := Vector2i(1, 0)          # 바라보는 칸 방향 (격자)
var looks_back := false               # 화면 위쪽으로 걸으면 뒷모습
var flip := false                     # 화면 왼쪽으로 걸으면 좌우 반전
var hop := 0.0                        # 걸을 때 콩콩 뛰는 높이

var _target := Vector2i(-1, -1)
var _has_target := false
var _stuck_time := 0.0
var _walk_time := 0.0

@onready var camera: Camera2D = $Camera2D
@onready var farm = get_node("../Farm")


func _ready() -> void:
	_setup_keys()
	grid_pos = Vector2(GameState.PLAYER_START) + Vector2(0.5, 0.5)
	position = Iso.to_screen(grid_pos)
	# 카메라가 지도 밖으로 너무 나가지 않게
	camera.limit_left = int(-GameState.MAP_H * Iso.HALF_W) - 40
	camera.limit_right = int(GameState.MAP_W * Iso.HALF_W) + 40
	camera.limit_top = -260
	camera.limit_bottom = int((GameState.MAP_W + GameState.MAP_H) * Iso.HALF_H) + 160
	camera.reset_smoothing()


func _setup_keys() -> void:
	# 키 설정을 코드로 등록 (에디터의 입력 맵에서 바꿔도 돼요)
	var keys := {
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S],
		"act": [KEY_SPACE, KEY_E, KEY_ENTER],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func go_and_act(tile: Vector2i) -> void:
	_target = tile
	_has_target = true
	_stuck_time = 0.0


func _process(delta: float) -> void:
	var dir := Vector2.ZERO  # 격자 방향
	var screen_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if screen_input != Vector2.ZERO:
		_has_target = false
		# 화면 방향(위/아래/왼쪽/오른쪽)을 격자 방향으로 바꿔요
		dir = Iso.to_grid(screen_input * Vector2(Iso.HALF_W, Iso.HALF_H)).normalized()
	elif _has_target:
		var to_goal := Vector2(_target) + Vector2(0.5, 0.5) - grid_pos
		if to_goal.length() <= REACH:
			_face(to_goal)
			_has_target = false
			GameState.act_on_tile(_target)
		else:
			dir = to_goal.normalized()

	if dir != Vector2.ZERO:
		var before := grid_pos
		_move(dir * SPEED * delta)
		_face(dir)
		_walk_time += delta
		if grid_pos.distance_to(before) < 0.001:
			_stuck_time += delta
			if _has_target and _stuck_time > 0.4:
				_has_target = false
				GameState.message.emit("거기까지 갈 수 없어요")
		else:
			_stuck_time = 0.0
	else:
		_walk_time = 0.0

	if Input.is_action_just_pressed("act"):
		GameState.act_on_tile(facing_tile())

	position = Iso.to_screen(grid_pos)
	hop = absf(sin(_walk_time * 12.0)) * 6.0 if _walk_time > 0.0 else 0.0
	farm.cursor_tile = _target if _has_target else facing_tile()


func _move(step: Vector2) -> void:
	# x, y 를 따로 움직여서 벽에 비스듬히 부딪혀도 미끄러지듯 지나가요
	var nx := grid_pos + Vector2(step.x, 0)
	if not GameState.is_blocked(Iso.tile_of(nx)):
		grid_pos = nx
	var ny := grid_pos + Vector2(0, step.y)
	if not GameState.is_blocked(Iso.tile_of(ny)):
		grid_pos = ny


func facing_tile() -> Vector2i:
	return Iso.tile_of(grid_pos) + facing


func _face(g: Vector2) -> void:
	if absf(g.x) >= absf(g.y):
		facing = Vector2i(1, 0) if g.x > 0 else Vector2i(-1, 0)
	else:
		facing = Vector2i(0, 1) if g.y > 0 else Vector2i(0, -1)
	var s := Iso.to_screen(g)
	if absf(s.y) > 0.01:
		looks_back = s.y < 0.0
	if absf(s.x) > 0.01:
		flip = s.x < 0.0
