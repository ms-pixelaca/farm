extends Node2D
## 주인공 해달. 키보드(방향키/WASD + 스페이스)나 터치로 움직여요.
## 터치: 칸을 누르면 그 칸 앞까지 걸어가서 알맞은 행동(치우기/심기/물 주기/수확)을 해요.
## 해달 그림은 farm.gd 가 다른 물건들과 앞뒤 순서를 맞춰서 그려요. 여기는 움직임과 카메라만 맡아요.

const Iso = preload("res://scripts/iso.gd")
const SPEED := 3.0        # 초당 칸 수
const REACH := 0.8        # 목표 칸 중심에서 이 거리(칸) 안에 들어오면 행동해요
const WATER_REACH := 2.0  # 물 주기는 2칸 떨어진 곳에서 입으로 물을 뿜어요

var grid_pos := Vector2.ZERO          # 격자 좌표 (칸 단위, 소수)
var facing := Vector2i(1, 0)          # 바라보는 칸 방향 (격자)
var looks_back := false               # 화면 위쪽으로 걸으면 뒷모습
var flip := false                     # 화면 왼쪽으로 걸으면 좌우 반전
var hop := 0.0                        # 걸을 때 콩콩 뛰는 높이
var anim := "idle_front"              # 지금 동작 (assets/art/otter_<anim>.png)
var anim_frame := 0

const ANIM_FPS := {"idle_front": 4.0, "idle_back": 4.0, "walk_front": 10.0, "walk_side": 10.0, "walk_back": 10.0, "hoe_front": 12.0, "water_front": 5.0, "plant_front": 8.0, "cook_front": 8.0, "cheer_front": 8.0, "fish_front": 1.0}
const ACTION_FRAMES := {"hoe_front": 5, "water_front": 6, "plant_front": 4}
const COOK_TIME := 2.4                # 화덕 앞에서 뚝딱뚝딱 만드는 시간
var cooking_recipe := ""              # 만드는 중인 요리 ("" = 안 만드는 중)
var _cook_pop := 0.0
var water_target := Vector2.ZERO      # 물을 뿜는 칸의 화면 위치 (farm.gd 가 물줄기를 그려요)
var _action_anim := "hoe_front"       # 지금 하는 동작 (괭이질, 물 주기, 씨 뿌리기)
var _anim_time := 0.0
var _action_time := 0.0               # 0보다 크면 괭이질 같은 동작 중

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
	camera.limit_top = -560  # 집 지붕과 뒤편 폭포가 화면 위(날짜 줄)에 잘리지 않게 더 올라가요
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


var _action := ""                     # 도착하면 할 행동 ("" = 알아서)


var _talk_to: Node2D = null           # 말 걸러 가는 상대 (돌아다니는 거북 할아버지)
var stick := Vector2.ZERO             # 가상 조이스틱 방향 (화면 기준, 길이 0~1). joystick.gd 가 정해요
var drag_goal := Vector2.INF          # 화면을 끄는 중이면 손가락이 있는 격자 위치 (farm.gd 가 정해요)


# ---------- 확대/축소: 두 손가락 벌리기·오므리기, 마우스 휠 ----------
const ZOOM_MIN := 0.55
const ZOOM_MAX := 1.3
var _touches := {}          # 화면에 닿은 손가락: index -> 위치
var _pinch_dist := 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_dist = _touch_dist()
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			var d := _touch_dist()
			if _pinch_dist > 10.0 and d > 10.0:
				_set_zoom(camera.zoom.x * d / _pinch_dist)
			_pinch_dist = d
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		_set_zoom(camera.zoom.x * event.factor)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(camera.zoom.x * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera.zoom.x / 1.1)


func peek_at(world: Vector2, hold := 2.6) -> void:
	## 화면을 world 위치로 잠깐 옮겨요 (할 일 → 갈 건물 보여 주기)
	_peek_goal = world
	_peek_time = hold


func pinching() -> bool:
	## 두 손가락으로 확대 중이면 탭으로 걷지 않게 해요
	return _touches.size() >= 2


func _touch_dist() -> float:
	var pts := _touches.values()
	return pts[0].distance_to(pts[1]) if pts.size() >= 2 else 0.0


func _set_zoom(z: float) -> void:
	z = clampf(z, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)


func go_talk(npc: Node2D) -> void:
	## 움직이는 NPC 를 따라가서 가까워지면 말을 걸어요
	_talk_to = npc
	_has_target = false
	_stuck_time = 0.0


var queue := []   # 한 번에 여러 칸: 차례로 할 일 [[칸, 행동], ...]


func queue_act(tile: Vector2i, action: String) -> void:
	## 할 일 줄에 넣어요 (이미 있으면 건너뛰어요). 지금 하는 일이 끝나면 차례로 해요
	for q in queue:
		if q[0] == tile:
			return
	if _has_target and _target == tile:
		return
	queue.append([tile, action])


func queued(tile: Vector2i) -> bool:
	if _has_target and _target == tile and not queue.is_empty():
		return true
	for q in queue:
		if q[0] == tile:
			return true
	return false


func _next_in_queue() -> void:
	while not queue.is_empty():
		var q: Array = queue.pop_front()
		if GameState.brush_ok(q[0], q[1]):
			_talk_to = null
			_action = q[1]
			_target = q[0]
			_has_target = true
			_stuck_time = 0.0
			_plan_path()
			return


func go_and_act(tile: Vector2i, action := "") -> void:
	queue.clear()
	_talk_to = null
	_action = action
	_target = tile
	_has_target = true
	_stuck_time = 0.0
	_plan_path()


var guide_lift := 0.0    # 안내 상자를 피해 화면을 내릴 만큼 (월드 픽셀)
var lift_applied := 0.0  # 지금 실제로 내려간 만큼 (부드럽게 따라가요)
var _fish_off := 0.0     # 낚시 중 화면 내리기
var _peek_goal := Vector2.ZERO  # 할 일을 누르면 화면을 갈 곳(건물)으로 잠깐 옮겨요: 해달에서 떨어진 거리 (월드)
var _peek_off := Vector2.ZERO   # 지금 실제로 옮겨진 만큼 (부드럽게 따라가요)
var _peek_time := 0.0           # 남은 시간. 0 이 되면 해달에게 돌아와요
var _path: Array[Vector2] = []   # 목표까지 돌아가는 길 (칸 가운데들). 나무나 건물이 막고 있으면 돌아서 가요


func _goal_cells() -> Dictionary:
	## 여기 서면 목표에 닿는 칸들: 건물은 2x2 바로 옆 칸, 보통 칸은 그 칸이나 바로 옆 칸
	var cells := {}
	var tg = GameState.get_tile(_target)
	var core: Array = [_target]
	if tg != null and GameState.GameData.is_bld(tg.ground):
		core = GameState.building_cells(GameState.building_tile(tg.ground))
	if _action == "water" and tg != null and not GameState.GameData.is_bld(tg.ground):
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				if absi(dx) + absi(dy) <= 2:
					cells[_target + Vector2i(dx, dy)] = true
		return cells
	for c in core:
		cells[c] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			cells[c + d] = true
	return cells


func _plan_path() -> void:
	## 지금 칸에서 목표 옆 칸까지 막히지 않은 칸만 밟아 가는 가장 짧은 길을 찾아요 (넓이 우선 탐색)
	_path.clear()
	var start := Iso.tile_of(grid_pos)
	var goals := _goal_cells()
	if goals.has(start) and not GameState.can_swim(start):
		return
	var prev := {start: start}
	var frontier: Array[Vector2i] = [start]
	var found := Vector2i(-9999, -9999)
	while not frontier.is_empty() and found.x == -9999:
		var next: Array[Vector2i] = []
		for c in frontier:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if prev.has(n) or not _passable(n):
					continue
				prev[n] = c
				if goals.has(n) and not GameState.can_swim(n):  # 일은 물 밖에서 해요 (낚시도 물가에서)
					found = n
					break
				next.append(n)
			if found.x != -9999:
				break
		frontier = next
	if found.x == -9999:
		_unreachable()
		return
	var c := found
	while c != start:
		_path.push_front(Vector2(c) + Vector2(0.5, 0.5))
		c = prev[c]


func _unreachable() -> void:
	## 갈 길이 없어요. 건물이면 그래도 창을 열어 주고, 다른 곳이면 알려 줘요
	_has_target = false
	queue.clear()
	var tg = GameState.get_tile(_target)
	if tg != null and GameState.GameData.is_bld(tg.ground):
		_act(_target, _action)
	else:
		GameState.message.emit("거기까지 갈 수 없어요")


func _process(delta: float) -> void:
	_update_pull()
	var dir := Vector2.ZERO  # 격자 방향
	var screen_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed_k := 1.0
	var from_stick := false
	if screen_input == Vector2.ZERO and stick != Vector2.ZERO:
		# 화면 왼쪽 아래 조이스틱: 조금 밀면 천천히, 끝까지 밀면 빨리 걸어요
		screen_input = stick
		speed_k = clampf(stick.length(), 0.35, 1.0)
		from_stick = true
	if not queue.is_empty() and not _has_target and _talk_to == null and _action_time <= 0.0 and cooking_recipe == "":
		if GameState.energy <= 0:
			queue.clear()
		else:
			_next_in_queue()
	if screen_input != Vector2.ZERO:
		queue.clear()
		_has_target = false
		_talk_to = null
		# 화면 방향(위/아래/왼쪽/오른쪽)을 격자 방향으로 바꿔요
		if from_stick:
			dir = Iso.to_grid(screen_input).normalized()  # 조이스틱은 민 방향 그대로 (화면 기준)
		else:
			dir = Iso.to_grid(screen_input * Vector2(Iso.HALF_W, Iso.HALF_H)).normalized()
	elif drag_goal != Vector2.INF:
		# 화면을 끄는 동안 손가락 쪽으로 걸어가요
		_has_target = false
		_talk_to = null
		var to_finger := drag_goal - grid_pos
		if to_finger.length() > 0.25:
			dir = to_finger.normalized()
	elif _talk_to != null:
		var to_npc: Vector2 = _talk_to.grid_pos - grid_pos
		if to_npc.length() <= 1.1:
			_face(to_npc)
			_talk_to.start_talk(grid_pos)
			_talk_to = null
			GameState.open_place.emit("turtle")
		else:
			dir = to_npc.normalized()
	elif _has_target:
		var to_goal := Vector2(_target) + Vector2(0.5, 0.5) - grid_pos
		# 물대포는 조금 떨어져서 쏴요 (물줄기가 잘 보이게)
		var reach := WATER_REACH if _action == "water" else REACH
		var tg = GameState.get_tile(_target)
		if tg != null and GameState.GameData.is_bld(tg.ground):
			# 2x2 건물: 건물 가장자리 가장 가까운 곳까지만 가면 돼요
			var a := Vector2(GameState.building_tile(tg.ground))
			to_goal = Vector2(clampf(grid_pos.x, a.x, a.x + 2.0), clampf(grid_pos.y, a.y, a.y + 2.0)) - grid_pos
			reach = 0.6
			if to_goal.length() <= reach:
				to_goal = a + Vector2(1, 1) - grid_pos  # 건물 쪽을 봐요
				reach = 99.0
		if to_goal.length() <= reach and not (swimming() and not _path.is_empty()):
			_face(to_goal)
			_has_target = false
			_path.clear()
			_act(_target, _action)
		else:
			# 길을 따라 한 칸씩 가요 (막혀 있으면 돌아서)
			while not _path.is_empty() and grid_pos.distance_to(_path[0]) < 0.15:
				_path.pop_front()
			if not _path.is_empty():
				dir = (_path[0] - grid_pos).normalized()
			else:
				dir = to_goal.normalized()

	if cooking_recipe != "":
		_update_cooking(delta, dir)

	if dir != Vector2.ZERO:
		var before := grid_pos
		_move(dir * SPEED * speed_k * delta)
		_face(dir)
		_walk_time += delta
		if grid_pos.distance_to(before) < 0.001:
			_stuck_time += delta
			if (_has_target or _talk_to != null) and _stuck_time > 0.4:
				if _has_target and _path.is_empty() and _stuck_time < 0.5:
					_plan_path()  # 곧장 가다 막혔으면 돌아가는 길을 다시 찾아요
				else:
					_has_target = false
					_talk_to = null
					_path.clear()
					GameState.message.emit("거기까지 갈 수 없어요")
		else:
			_stuck_time = 0.0
	else:
		_walk_time = 0.0

	if Input.is_action_just_pressed("act"):
		var npc = get_node_or_null("../Turtle")
		if npc != null and npc.grid_pos.distance_to(grid_pos) <= 1.4:
			_face(npc.grid_pos - grid_pos)
			npc.start_talk(grid_pos)
			GameState.open_place.emit("turtle")
		else:
			_act(facing_tile(), "")

	position = Iso.to_screen(grid_pos)
	# 낚시 중에는 화면을 조금 내려서 아래 낚시 창 위로 해달과 연못이 보이게 해요
	_fish_off = lerpf(_fish_off, 150.0 if GameState.fishing.phase != "" else 0.0, minf(1.0, delta * 6.0))
	# 처음 안내 중 아래 안내 상자가 가리킬 밭을 덮으면 화면을 조금 내려서 밭이 상자 위로 보이게 해요 (hud 가 guide_lift 를 정해요)
	lift_applied = lerpf(lift_applied, guide_lift, minf(1.0, delta * 4.0))
	# 할 일 안내: 갈 곳을 잠깐 보여 주고 돌아와요. 해달을 움직이면 바로 돌아와요
	if _peek_time > 0.0:
		_peek_time -= delta
		if screen_input != Vector2.ZERO or _has_target:
			_peek_time = 0.0
	var peek := _peek_goal - position if _peek_time > 0.0 else Vector2.ZERO
	_peek_off = _peek_off.lerp(peek, minf(1.0, delta * 3.5))
	camera.offset = Vector2(_peek_off.x, _fish_off + lift_applied + _peek_off.y)
	_update_anim(delta, dir)
	farm.cursor_tile = _target if _has_target else facing_tile()


func _passable(p: Vector2i) -> bool:
	## 걸을 수 있는 땅이나 헤엄칠 수 있는 물
	return not GameState.is_blocked(p) or GameState.can_swim(p)


func swimming() -> bool:
	## 물에 들어가 있으면 배영으로 동동 (배에 조개를 올려요)
	return GameState.can_swim(Iso.tile_of(grid_pos))


func _move(step: Vector2) -> void:
	# x, y 를 따로 움직여서 벽에 비스듬히 부딪혀도 미끄러지듯 지나가요
	# 지금 선 칸이 막힌 칸이면(그 자리에 건물을 지었을 때 등) 빠져나올 수 있게 어디로든 움직여요
	if swimming():
		step *= 0.7  # 헤엄은 조금 느긋하게
	var inside := not _passable(Iso.tile_of(grid_pos))
	var nx := grid_pos + Vector2(step.x, 0)
	if inside or _passable(Iso.tile_of(nx)):
		grid_pos = nx
	var ny := grid_pos + Vector2(0, step.y)
	if inside or _passable(Iso.tile_of(ny)):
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


func _act(tile: Vector2i, action: String) -> void:
	# 치우기와 밭 갈기는 괭이질, 물 주기는 물뿌리개, 씨 뿌리기는 쪼그려 앉아 씨 뿌리는 동작
	var t = GameState.get_tile(tile)
	var act_anim := ""
	if t != null and (t.obstacle != "" or action == "till"):
		act_anim = "hoe_front"
	elif action == "water":
		act_anim = "water_front"
		water_target = Iso.tile_center(tile)
	elif action.begins_with("plant:") or action == "fertilize" or action == "weed":
		act_anim = "plant_front"  # 쪼그려 앉아 씨나 비료를 뿌려요
	if t != null and t.ground == "water":
		flip = Iso.to_screen(Vector2(tile) + Vector2(0.5, 0.5)).x < position.x  # 연못 쪽을 보고 낚싯대를 던져요
		looks_back = Iso.to_screen(Vector2(tile) + Vector2(0.5, 0.5)).y < position.y - 10.0
	var harvesting: bool = t != null and t.ground == "soil" and (action == "" or action == "harvest") and GameState.is_ready(t)
	if harvesting:
		act_anim = "plant_front"  # 쪼그려 앉아 작물을 잡고 "영차!" 뽑아요
	if act_anim != "":
		_action_anim = act_anim
		_action_time = ACTION_FRAMES[act_anim] / ANIM_FPS[act_anim]
		_anim_time = 0.0
		flip = Iso.to_screen(Vector2(tile) + Vector2(0.5, 0.5)).x < position.x
	if harvesting:
		# 수확 동작: 잡고 버티다가(앞 절반) 쑥 뽑는 순간 작물이 튀어 올라요
		_action_time = HARVEST_TIME
		_pull_tile = tile
		_pull_action = action
		_harvest_anim = true
		return
	_harvest_anim = false
	GameState.do_action(tile, action)


const HARVEST_TIME := 0.55            # 수확 동작 길이 (초)
const PULL_AT := 0.3                  # 이만큼 남았을 때 쑥 뽑혀요
var _pull_tile := Vector2i(-1, -1)    # 뽑는 중인 밭 (-1 = 없음)
var _pull_action := ""
var _harvest_anim := false            # 지금 동작이 수확 동작인지 (콩 뛰는 모양이 달라요)


func _update_pull() -> void:
	## 수확 동작 중간에 진짜로 수확해요 (다음 할 일은 동작이 끝난 뒤에)
	if _pull_tile.x < 0:
		return
	if _action_time <= PULL_AT:
		var tile := _pull_tile
		_pull_tile = Vector2i(-1, -1)
		GameState.do_action(tile, _pull_action)


func start_cook(recipe_id: String) -> void:
	## 화덕 앞에서 뚝딱뚝딱 요리하는 동작을 하고, 끝나면 요리가 만들어져요
	var why: String = GameState.can_cook(recipe_id)
	if why != "":
		GameState.cook(recipe_id)  # 안 되는 이유를 알려 줘요
		return
	cooking_recipe = recipe_id
	_cook_pop = 0.0
	_has_target = false
	_action_anim = "cook_front"
	_action_time = COOK_TIME
	_anim_time = 0.0
	var k := Iso.to_screen(GameState.building_center("kitchen"))
	if absf(k.x - position.x) > 4.0:
		flip = k.x < position.x
	looks_back = false


func _update_cooking(delta: float, dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		cooking_recipe = ""
		_action_time = 0.0
		GameState.message.emit("요리를 멈췄어요")
		return
	_cook_pop -= delta
	if _cook_pop <= 0.0:
		_cook_pop = 0.6
		GameState.tile_event.emit(GameState.building_tile("kitchen"), "plant", "뚝딱!")
		Sfx.play("clear")
	if _action_time <= delta:
		var id := cooking_recipe
		cooking_recipe = ""
		GameState.cook(id)


func cheering() -> bool:
	## 트랙터 장면 중이고 해달이 나무 가까이에 서 있으면 응원해요
	if not GameState.tree_pushing() or cooking_recipe != "":
		return false
	return grid_pos.distance_to(Vector2(GameState.tree_push.tile) + Vector2(0.5, 0.5)) <= 3.0


func is_spraying() -> bool:
	## 입에서 물을 뿜는 중인가요? (물 주기 동작의 3~5번째 그림)
	return _action_time > 0.0 and _action_anim == "water_front" and anim_frame >= 2 and anim_frame <= 4


func _update_anim(delta: float, dir: Vector2) -> void:
	var next := anim
	hop = 0.0
	if cooking_recipe != "":
		hop = absf(sin(_anim_time * 12.0)) * 7.0  # 뚝딱뚝딱 콩콩
	if _action_time > 0.0:
		_action_time -= delta
		next = _action_anim
		if _harvest_anim:
			if _action_time > PULL_AT:
				hop = absf(sin(_anim_time * 40.0)) * 2.5  # 낑낑 버티기
			else:
				hop = sin((1.0 - maxf(_action_time, 0.0) / PULL_AT) * PI) * 16.0  # 쑥! 뽑으며 콩
	elif dir != Vector2.ZERO:
		var s := Iso.to_screen(dir)
		if looks_back:
			next = "walk_back"
		elif absf(s.x) > absf(s.y) * 2.0:
			next = "walk_side"
		else:
			next = "walk_front"
	elif GameState.fishing.phase != "" and _fish_anim_ok():
		next = "fish_front"  # 낚싯대를 든 해달 (프레임은 아래에서 단계에 맞춰 골라요)
		looks_back = false
	elif cheering():
		# 거북 할아버지가 트랙터로 나무를 미는 동안 옆에서 폴짝폴짝 응원해요 (그림이 없으면 서 있는 그림으로)
		_face(Vector2(GameState.tree_push.tile) + Vector2(0.5, 0.5) - grid_pos)
		looks_back = false
		next = "cheer_front"
		hop = 0.0  # 그림에 폴짝 뛰는 동작이 들어 있어요
	else:
		next = "idle_back" if looks_back else "idle_front"
	if next != anim:
		anim = next
		_anim_time = 0.0
	_anim_time += delta
	var fps: float = ANIM_FPS[anim] * (2.5 if anim == "idle_back" and dir != Vector2.ZERO else 1.0)
	anim_frame = int(_anim_time * fps)
	if anim == "fish_front":
		anim_frame = fish_frame()


var _fish_phase := ""
var _fish_phase_t := 0.0


func _fish_anim_ok() -> bool:
	return farm != null and farm._tex.has("otter_fish_front")


func fish_frame() -> int:
	## 낚시 그림 4컷: 0 기다림, 1 꾸벅꾸벅 (오래 기다리면), 2 입질에 깜짝, 3 힘껏 당기기
	var ph: String = GameState.fishing.phase
	if ph != _fish_phase:
		_fish_phase = ph
		_fish_phase_t = 0.0
	_fish_phase_t += get_process_delta_time()
	match ph:
		"wait":
			return 1 if fmod(_fish_phase_t, 3.0) > 1.8 else 0
		"bite":
			return 2
		"reel":
			return 3
		"got":
			return 0
	return 0
