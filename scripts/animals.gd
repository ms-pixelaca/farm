extends Node2D
## 닭, 젖소: GameState.animals 하나마다 돌아다니는 그림 하나. 자기 집(닭장/축사) 근처를 어슬렁거려요.
## 그림은 farm.gd 가 앞뒤 순서를 맞춰서 그려요. 눌렀을 때 할 일은 farm.gd 가 집 창을 열어요.

const Iso = preload("res://scripts/iso.gd")

var walkers := []  # [{"kind", "grid", "goal", "rest", "flip", "walking"}], GameState.animals 와 같은 순서
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	var list: Array = GameState.animals
	while walkers.size() > list.size():
		walkers.pop_back()
	while walkers.size() < list.size():
		var kind: String = list[walkers.size()].kind
		var home := _home(kind)
		walkers.append({"kind": kind, "grid": home, "goal": home, "rest": _rng.randf_range(0.5, 3.0), "flip": false, "walking": false})
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		w.kind = list[i].kind
		_step(w, delta)


func _home(kind: String) -> Vector2:
	var b: Vector2i = GameState.building_tile(GameState.GameData.ANIMALS[kind].home)
	return Vector2(b) + Vector2(1.0, 2.5)  # 2x2 건물 바로 앞


func _speed(kind: String) -> float:
	return 1.2 if kind == "chicken" else 0.7


func _step(w: Dictionary, delta: float) -> void:
	w.walking = false
	var home := _home(w.kind)
	if w.grid.distance_to(home) > 6.0 or not _can_walk(Iso.tile_of(w.grid)):
		w.grid = _free_spot(home)  # 건물을 옮기면 따라가요. 밭 위에 서 있으면 풀밭으로
		w.goal = w.grid
	if w.rest > 0.0:
		w.rest -= delta
		if w.rest <= 0.0:
			for k in 12:
				var g: Vector2 = home + Vector2(_rng.randf_range(-2.2, 2.2), _rng.randf_range(-1.0, 2.2))
				if _can_walk(Iso.tile_of(g)):
					w.goal = g
					break
		return
	var to: Vector2 = w.goal - w.grid
	if to.length() < 0.08:
		w.rest = _rng.randf_range(1.5, 5.0)
		return
	var step: Vector2 = to.normalized() * minf(_speed(w.kind) * delta, to.length())
	if _can_walk(Iso.tile_of(w.grid + step)):
		w.grid += step
		w.walking = true
		var s := Iso.to_screen(step)
		if absf(s.x) > 0.001:
			w.flip = s.x > 0.0
	else:
		w.rest = 1.0


func _free_spot(home: Vector2) -> Vector2:
	## 집 근처에서 걸을 수 있는 가장 가까운 칸
	for r in range(0, 5):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var p := Iso.tile_of(home) + Vector2i(dx, dy)
				if _can_walk(p):
					return Vector2(p) + Vector2(_rng.randf_range(0.3, 0.7), _rng.randf_range(0.3, 0.7))
	return home


func _can_walk(p: Vector2i) -> bool:
	var t = GameState.get_tile(p)
	return t != null and t.ground in ["grass", "path"] and t.obstacle == ""


func screen_pos(i: int) -> Vector2:
	return Iso.to_screen(walkers[i].grid)
