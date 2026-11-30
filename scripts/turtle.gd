extends Node2D
## 거북 할아버지: 공판장 근처를 천천히 돌아다니는 NPC.
## 걸어갈 칸을 하나 골라 느릿느릿 걸어가고, 잠깐 쉬었다가 또 다른 칸으로 가요.
## 밭(작물)은 밟지 않고, 칸을 따라 길을 찾아서 걸어요. 건물·밭 사이에 갇히면 넓은 곳으로 옮겨요.
## 건물 뒤에 가려지는 칸에서는 쉬지 않아요. 해달이 말을 걸면 멈추고 해달 쪽을 봐요.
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

var _rescue_wait := 0.0    # 옮기기를 너무 자주 하지 않게
var _rest := 2.0            # 남은 쉬는 시간
var _path := []          # 걸어갈 길: 칸 가운데 점들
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
	# 발밑에 건물이 지어졌거나 밭이 생겨서 서 있을 수 없는 칸이면 가까운 빈 칸으로 옮겨요
	_rescue_wait -= delta
	if _rescue_wait <= 0.0 and not GameState.npc_can_stand(Iso.tile_of(grid_pos), false):
		_rescue()
	if hold:
		_hold_still(delta)
	elif _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_pick_goal()
	else:
		_follow_path(delta, SPEED)
	position = Iso.to_screen(grid_pos)
	GameState.turtle_tile = Iso.tile_of(grid_pos)


func _hold_still(delta: float) -> void:
	## 집 문 옆 자리로 걸어가서 가만히 서 있어요. 길이 없으면 그 자리로 바로 옮겨요
	var post: Vector2i = GameState.turtle_post()
	var post_c := Vector2(post) + Vector2(0.5, 0.5)
	if grid_pos.distance_to(post_c) < 0.1:
		_path = []
		flip = false  # 화면 쪽(오른쪽 아래)을 봐요
		_rest = 2.0
		return
	if _path.is_empty() or _path[-1] != post_c:
		_path = _find_path(Iso.tile_of(grid_pos), post, false, 14)
		if _path.is_empty():
			grid_pos = post_c  # 막혀 있으면 바로 옮겨요 (안내 창 뒤라 잘 안 보여요)
			return
	_follow_path(delta, SPEED * 2.0)


func can_walk(p: Vector2i) -> bool:
	## 평소에 걷는 칸: 밭과 밭 바로 옆 칸은 피해요 (몸이 밭을 가리면 밭을 누르려다 할아버지가 눌려요)
	return GameState.npc_can_stand(p, true)


func _follow_path(delta: float, speed: float) -> void:
	## 찾아 둔 길(칸 가운데 점들)을 따라 걸어요. 도중에 길이 막히면 새 목적지를 골라요
	if _path.is_empty():
		_rest = _rng.randf_range(3.0, 7.0)  # 도착하면 잠깐 쉬어요
		return
	var next: Vector2 = _path[0]
	if not GameState.npc_can_stand(Iso.tile_of(next), false):
		_path = []
		_rest = 0.5
		return
	var to_next := next - grid_pos
	var step := speed * delta
	if to_next.length() <= step:
		grid_pos = next
		_path.pop_front()
	else:
		grid_pos += to_next.normalized() * step
	walking = true
	var s := Iso.to_screen(to_next)
	if absf(s.x) > 0.01:
		flip = s.x < 0.0


func _pick_goal() -> void:
	## 지금 칸에서 실제로 걸어갈 수 있는 칸들 가운데, 공판장 근처이고 건물 뒤에 가려지지 않는 칸을 골라요.
	## 갈 수 있는 칸이 거의 없으면(건물·밭 사이에 갇히면) 넓은 곳으로 옮겨요
	var home: Vector2i = GameState.turtle_home()
	var here := Iso.tile_of(grid_pos)
	for strict in [true, false]:
		var came := _flood(here, strict, home, WANDER_RADIUS + 3)
		var spots := []
		for p in came:
			if p != here and _near(p, home, WANDER_RADIUS) and not GameState.tile_hidden(p) and can_walk(p):
				spots.append(p)
		if spots.size() >= 3:
			var goal: Vector2i = spots[_rng.randi_range(0, spots.size() - 1)]
			_path = _path_from(came, goal)
			return
	_rescue()


func _rescue() -> void:
	## 갇혔을 때: 공판장 가까이에서 둘레가 넓게 트인 칸을 찾아 그리로 옮겨요
	_rescue_wait = 1.0
	var home: Vector2i = GameState.turtle_home()
	var best := Vector2i(-999, -999)
	for r in 13:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p := home + Vector2i(dx, dy)
				if not can_walk(p) or GameState.tile_hidden(p):
					continue
				if _flood(p, true, p, 3).size() >= 8:
					_teleport(p)
					return
				if best.x == -999:
					best = p
	if best.x == -999:
		best = GameState.turtle_post()
	_teleport(best)


func _teleport(p: Vector2i) -> void:
	grid_pos = Vector2(p) + Vector2(0.5, 0.5)
	_path = []
	_rest = _rng.randf_range(1.0, 3.0)


static func _near(p: Vector2i, c: Vector2i, r: int) -> bool:
	return absi(p.x - c.x) <= r and absi(p.y - c.y) <= r


func _flood(start: Vector2i, strict: bool, center: Vector2i, radius: int) -> Dictionary:
	## start 에서 위아래양옆으로 걸어서 닿는 칸들 (center 둘레 radius 칸 안에서만). 값은 바로 앞 칸
	var came := {start: start}
	var queue := [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if came.has(n) or not _near(n, center, radius) or not GameState.npc_can_stand(n, strict):
				continue
			came[n] = c
			queue.append(n)
	return came


func _path_from(came: Dictionary, goal: Vector2i) -> Array:
	var path := []
	var c := goal
	while came.has(c) and came[c] != c:
		path.push_front(Vector2(c) + Vector2(0.5, 0.5))
		c = came[c]
	return path


func _find_path(from: Vector2i, to: Vector2i, strict: bool, radius: int) -> Array:
	var came := _flood(from, strict, from, radius)
	return _path_from(came, to) if came.has(to) else []


func start_talk(otter_pos: Vector2) -> void:
	talking = true
	flip = Iso.to_screen(otter_pos - grid_pos).x < 0.0


func end_talk() -> void:
	talking = false
	_path = []
	_rest = 2.0
