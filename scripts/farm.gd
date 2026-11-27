extends Node2D
## 농장 지도를 그리고, 화면을 터치(클릭)한 칸을 해달에게 알려 주는 스크립트예요.

const GameData = preload("res://scripts/game_data.gd")
const TILE := 16

var cursor_tile := Vector2i(-1, -1)
var _tex := {}
var _time := 0.0

@onready var player = get_node("../Player")


func _ready() -> void:
	for name in ["grass", "soil", "soil_wet", "path", "water", "fence", "house",
			"weed", "stump", "rock", "crop_turnip", "crop_potato", "crop_pumpkin"]:
		_tex[name] = load("res://assets/art/%s.png" % name)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# 터치는 마우스 클릭으로 자동 변환돼요 (project.godot: emulate_mouse_from_touch)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world := get_global_mouse_position()
		var tile := Vector2i(floori(world.x / TILE), floori(world.y / TILE))
		if GameState.get_tile(tile) != null:
			player.go_and_act(tile)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	for y in GameState.MAP_H:
		for x in GameState.MAP_W:
			var p := Vector2i(x, y)
			var t: Dictionary = GameState.tiles[p]
			var pos := Vector2(x * TILE, y * TILE)
			match t.ground:
				"soil":
					draw_texture(_tex.soil_wet if t.watered else _tex.soil, pos)
				"path":
					draw_texture(_tex.path, pos)
				"water":
					draw_texture(_tex.water, pos)
				"fence":
					draw_texture(_tex.grass, pos)
					draw_texture(_tex.fence, pos)
				_:
					draw_texture(_tex.grass, pos)
			if t.obstacle != "":
				draw_texture(_tex[t.obstacle], pos)
			if t.crop != "":
				_draw_crop(t, pos)

	draw_texture(_tex.house, Vector2(GameState.HOUSE_RECT.position * TILE))

	if GameState.get_tile(cursor_tile) != null:
		var pulse := 0.55 + 0.35 * sin(_time * 6.0)
		draw_rect(Rect2(Vector2(cursor_tile * TILE), Vector2(TILE, TILE)), Color(1, 1, 1, pulse), false, 1.0)


func _draw_crop(t: Dictionary, pos: Vector2) -> void:
	var grow: float = GameData.CROPS[t.crop].grow_seconds
	var progress: float = t.elapsed / grow
	# 그림 4단계: 0 씨앗, 1 새싹, 2 자라는 중, 3 다 자람
	var stage := 0
	if progress >= 1.0:
		stage = 3
	elif progress >= 0.5:
		stage = 2
	elif progress > 0.0:
		stage = 1
	var offset := Vector2.ZERO
	if stage == 3:
		offset.y = -absf(sin(_time * 3.0)) * 1.5  # 다 자란 작물은 살짝 통통 튀어요
	draw_texture_rect_region(_tex["crop_" + t.crop], Rect2(pos + offset, Vector2(TILE, TILE)),
			Rect2(stage * TILE, 0, TILE, TILE))
	if not t.watered:
		# 물이 필요한 작물 위에 작은 물방울 표시
		draw_circle(pos + Vector2(12, 3), 2.0, Color(0.4, 0.7, 1.0, 0.9))
