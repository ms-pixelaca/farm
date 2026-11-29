extends Node2D
## 거북 할아버지: 공판장 근처를 천천히 돌아다니는 NPC.
## 걸어갈 칸을 하나 골라 느릿느릿 걸어가고, 잠깐 쉬었다가 또 다른 칸으로 가요.
## 밭(작물)은 밟지 않아요. 해달이 말을 걸면 멈추고 해달 쪽을 봐요.
## 처음 안내(튜토리얼)나 화면 설명 중에는 돌아다니지 않고 집 문 옆(GameState.turtle_post)에 가만히 서 있어요.
## 그림은 farm.gd 가 다른 물건들과 앞뒤 순서를 맞춰서 그려요.

const Iso = preload("res://scripts/iso.gd")
const SPEED := 0.8          # 초당 칸 수 (거북이라 느려요)
const WANDER_RADIUS := 6    # 집(공판장) 에서 이만큼 칸 안에서만 돌아다녀요

var grid_pos := Vector2.ZERO
var flip := false           # 화면 왼쪽으로 걸으면 좌우 반전
var walking := false
var talking := false        # 해달과 대화 중이면 멈춰요
var hold := false           # 안내 중이면 true (hud.gd 가 정해요): 집 문 옆에 서 있어요

var _goal := Vector2.ZERO
var _rest := 2.0            # 남은 쉬는 시간
var _stuck := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	grid_pos = Vector2(GameState.turtle_home()) + Vector2(0.5, 0.5)
	if not GameState.tutorial_over:
		grid_pos = Vector2(GameState.turtle_post()) + Vector2(0.5, 0.5)
	position = Iso.to_screen(grid_pos)


func _process(delta: float) -> void:
	walking = false
	if talking:
		position = Iso.to_screen(grid_pos)
		return
	if hold:
		_hold_still(delta)
	elif _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_pick_goal()
	else:
		var to_goal := _goal - grid_pos
		if to_goal.length() < 0.1:
			_rest = _rng.randf_range(3.0, 7.0)  # 도착하면 잠깐 쉬어요
		else:
			var before := grid_pos
			_move(to_goal.normalized() * SPEED * delta)
			walking = true
			var s := Iso.to_screen(to_goal)
			if absf(s.x) > 0.01:
				flip = s.x < 0.0
			if grid_pos.distance_to(before) < 0.0005:
				_stuck += delta
				if _stuck > 0.5:
					_stuck = 0.0
					_rest = 1.0
			else:
				_stuck = 0.0
	position = Iso.to_screen(grid_pos)
	GameState.turtle_tile = Iso.tile_of(grid_pos)


func _hold_still(delta: float) -> void:
	## 집 문 옆 자리로 가서 가만히 서 있어요. 길이 막히면 그 자리로 바로 옮겨요
	var post := Vector2(GameState.turtle_post()) + Vector2(0.5, 0.5)
	var to_post := post - grid_pos
	if to_post.length() < 0.1:
		flip = false  # 화면 쪽(오른쪽 아래)을 봐요
		_rest = 2.0
		return
	if to_post.length() > 8.0:
		grid_pos = post  # 너무 멀면 바로 옮겨요 (안내 창 뒤라 잘 안 보여요)
		return
	var before := grid_pos
	_move(to_post.normalized() * SPEED * 2.0 * delta)
	walking = true
	var s := Iso.to_screen(to_post)
	if absf(s.x) > 0.01:
		flip = s.x < 0.0
	if grid_pos.distance_to(before) < 0.0005:
		_stuck += delta
		if _stuck > 0.5:
			_stuck = 0.0
			grid_pos = post
	else:
		_stuck = 0.0


func can_walk(p: Vector2i) -> bool:
	var t = GameState.get_tile(p)
	if t == null or GameState.is_blocked(p) or t.ground == "soil":
		return false
	# 밭 바로 옆 칸도 피해요: 몸이 밭을 가리면 밭을 누르려다 할아버지가 눌려요
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var n = GameState.get_tile(p + Vector2i(dx, dy))
			if n != null and n.ground == "soil":
				return false
	return p.x < GameState.FARM_W or t.ground != "locked"


func _pick_goal() -> void:
	var home: Vector2i = GameState.turtle_home()
	for i in 20:
		var p := home + Vector2i(_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS), _rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS))
		if can_walk(p):
			_goal = Vector2(p) + Vector2(0.5, 0.5)
			return
	_rest = 2.0


func _move(step: Vector2) -> void:
	var nx := grid_pos + Vector2(step.x, 0)
	if can_walk(Iso.tile_of(nx)):
		grid_pos = nx
	var ny := grid_pos + Vector2(0, step.y)
	if can_walk(Iso.tile_of(ny)):
		grid_pos = ny


func start_talk(otter_pos: Vector2) -> void:
	talking = true
	flip = Iso.to_screen(otter_pos - grid_pos).x < 0.0


func end_talk() -> void:
	talking = false
	_rest = 2.0
