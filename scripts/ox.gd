extends Node2D
## 밭 가는 소: Lv.5 부터 농장에 와요. 수확해서 굳은 밭을 찾아가서 알아서 갈아 줘요 (에너지 안 들어요).
## 할 일이 없으면 밭 근처를 느릿느릿 돌아다녀요. 실제로 밭을 가는 규칙은 GameState.ox_till 에 있어요.
## 그림은 farm.gd 가 다른 물건들과 앞뒤 순서를 맞춰서 그려요.

const Iso = preload("res://scripts/iso.gd")
const SPEED := 1.4          # 초당 칸 수
const WANDER_RADIUS := 4

var grid_pos := Vector2.ZERO
var flip := false           # 그림은 왼쪽을 봐요. 오른쪽으로 갈 때 좌우 반전
var walking := false
var tilling := 0.0          # 0보다 크면 밭 가는 중 (남은 시간)

var _job := Vector2i(-999, -999)
var _goal := Vector2.ZERO
var _rest := 2.0
var _stuck := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	grid_pos = _home()
	position = Iso.to_screen(grid_pos)


func _home() -> Vector2:
	## 축사 앞에서 쉬어요 (축사가 없으면 밭 옆)
	if GameState.has_building("barn"):
		return Vector2(GameState.building_tile("barn")) + Vector2(1.5, 2.5)  # 2x2 축사 앞
	return Vector2(GameState.FIELD_RECT.position) + Vector2(-1.5, 2.5)


func _process(delta: float) -> void:
	visible = GameState.has_ox()
	walking = false
	if not visible:
		return
	if tilling > 0.0:
		tilling -= delta
		if tilling <= 0.0:
			GameState.ox_till(_job)
			_job = Vector2i(-999, -999)
		return
	# 할 일 찾기: 굳은 밭이 있으면 그리로 가요
	if _job.x == -999 or not _job_still_needed():
		_job = GameState.ox_job(grid_pos)
		if _job.x != -999:
			_goal = Vector2(_job) + Vector2(0.5, 0.5)
			_rest = 0.0
	if _job.x == -999 and _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_pick_wander()
		position = Iso.to_screen(grid_pos)
		return
	var to_goal := _goal - grid_pos
	if to_goal.length() < 0.15:
		if _job.x != -999:
			tilling = GameState.GameData.OX_TILL_SECONDS * float(GameState.ox_info().till)
		else:
			_rest = _rng.randf_range(2.0, 5.0)
	else:
		var before := grid_pos
		_move(to_goal.normalized() * minf(SPEED * float(GameState.ox_info().speed) * delta, to_goal.length()))
		walking = true
		var s := Iso.to_screen(to_goal)
		if absf(s.x) > 0.01:
			flip = s.x > 0.0
		if grid_pos.distance_to(before) < 0.0005:
			_stuck += delta
			if _stuck > 1.0:
				# 막히면 그냥 건너가요 (소는 힘이 세니까)
				grid_pos = _goal
				_stuck = 0.0
		else:
			_stuck = 0.0
	position = Iso.to_screen(grid_pos)


func _job_still_needed() -> bool:
	var t = GameState.get_tile(_job)
	return t != null and t.ground == "soil" and t.crop == "" and not t.tilled


func can_walk(p: Vector2i) -> bool:
	var t = GameState.get_tile(p)
	if t == null or t.ground in ["forest", "water", "sea", "deep_sea", "house", "locked"] or GameState.GameData.is_bld(t.ground):
		return false
	return t.obstacle == "" or t.ground == "soil"


func _pick_wander() -> void:
	var home := _home()
	for i in 20:
		var p := home + Vector2(_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS), _rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS))
		var tp := Iso.tile_of(p)
		var t = GameState.get_tile(tp)
		if can_walk(tp) and t.ground != "soil":
			_goal = Vector2(tp) + Vector2(0.5, 0.5)
			return
	_rest = 2.0


func _move(step: Vector2) -> void:
	var nx := grid_pos + Vector2(step.x, 0)
	if can_walk(Iso.tile_of(nx)):
		grid_pos = nx
	var ny := grid_pos + Vector2(0, step.y)
	if can_walk(Iso.tile_of(ny)):
		grid_pos = ny
