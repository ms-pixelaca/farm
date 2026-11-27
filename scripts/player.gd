extends Node2D
## 주인공 해달. 키보드(방향키/WASD + 스페이스)나 터치로 움직여요.
## 터치: 칸을 누르면 그 칸 앞까지 걸어가서 알맞은 행동(치우기/심기/물 주기/수확)을 해요.

const TILE := 16
const SPEED := 64.0       # 초당 픽셀
const REACH := 12.0       # 이 거리 안에 들어오면 행동해요

var facing := Vector2i.DOWN
var _target := Vector2i(-1, -1)
var _has_target := false
var _stuck_time := 0.0
var _walk_time := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
@onready var farm = get_node("../Farm")

var _tex_down := preload("res://assets/art/otter_down.png")
var _tex_up := preload("res://assets/art/otter_up.png")
var _tex_side := preload("res://assets/art/otter_side.png")


func _ready() -> void:
	_setup_keys()
	position = (Vector2(GameState.PLAYER_START) + Vector2(0.5, 0.5)) * TILE
	camera.limit_left = 0
	camera.limit_top = -48   # 위쪽 UI 아래로 지도가 보이도록 여유
	camera.limit_right = GameState.MAP_W * TILE
	camera.limit_bottom = GameState.MAP_H * TILE + 96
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
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_has_target = false
	elif _has_target:
		var goal := (Vector2(_target) + Vector2(0.5, 0.5)) * TILE
		var to_goal := goal - position
		if to_goal.length() <= REACH:
			_face(to_goal)
			_has_target = false
			GameState.act_on_tile(_target)
		else:
			dir = to_goal.normalized()

	if dir != Vector2.ZERO:
		var before := position
		_move(dir * SPEED * delta)
		_face(dir)
		_walk_time += delta
		if position.distance_to(before) < 0.01:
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

	_update_sprite()
	farm.cursor_tile = _target if _has_target else facing_tile()


func _move(step: Vector2) -> void:
	# 가로, 세로를 따로 움직여서 벽에 비스듬히 부딪혀도 미끄러지듯 지나가요
	var nx := position + Vector2(step.x, 0)
	if not GameState.is_blocked(_tile_at(nx)):
		position = nx
	var ny := position + Vector2(0, step.y)
	if not GameState.is_blocked(_tile_at(ny)):
		position = ny


func _tile_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


func facing_tile() -> Vector2i:
	return _tile_at(position) + facing


func _face(v: Vector2) -> void:
	if absf(v.x) > absf(v.y):
		facing = Vector2i.RIGHT if v.x > 0 else Vector2i.LEFT
	elif v.y != 0.0:
		facing = Vector2i.DOWN if v.y > 0 else Vector2i.UP


func _update_sprite() -> void:
	match facing:
		Vector2i.UP:
			sprite.texture = _tex_up
			sprite.flip_h = false
		Vector2i.DOWN:
			sprite.texture = _tex_down
			sprite.flip_h = false
		Vector2i.LEFT:
			sprite.texture = _tex_side
			sprite.flip_h = true
		Vector2i.RIGHT:
			sprite.texture = _tex_side
			sprite.flip_h = false
	# 걸을 때 콩콩 뛰는 느낌
	sprite.position.y = -6.0 - (absf(sin(_walk_time * 14.0)) * 1.5 if _walk_time > 0.0 else 0.0)
