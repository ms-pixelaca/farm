extends Node
## 상점에서 산 건물 놓기 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_place.tscn

var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	for id in ["plant", "water", "energy", "build"]:
		gs.tutorial_talked[id] = true
	for id in ["plant", "water", "energy"]:
		gs.tutorial_done[id] = true
	gs.tours_seen["shop"] = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	gs.start_placing_building("kitchen")
	await _wait(0.6)
	await _shot("1_ghost_center")
	gs.placing_at = gs.FIELD_RECT.position  # 밭 위로 끌면 빨갛게
	await _wait(0.3)
	await _shot("2_drag_bad")
	gs.placing_at = gs.building_spot("kitchen")
	await _wait(0.3)
	await _shot("3_drag_ok")
	gs.place_building(gs.placing_at, true)
	await _wait(0.6)
	await _shot("4_built")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
