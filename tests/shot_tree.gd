extends Node
## 숲길 큰 나무 치우기(거북 할아버지 트랙터) 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_tree.tscn

var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.tutorial_over = true
	for id in ["plant", "water", "energy", "build"]:
		gs.tutorial_talked[id] = true
	for id in ["plant", "water", "energy"]:
		gs.tutorial_done[id] = true
	for k in ["shop", "edit", "field", "daily", "bag", "date", "level"]:
		gs.tours_seen[k] = true
	gs.level = 5
	gs.xp = 500
	gs.story_chapter = gs.expand_chapter()
	gs.story_seen = true
	gs.open_expansion()
	gs.energy = 60
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	var player = main.get_node("Player")
	player.grid_pos = Vector2(16.5, 12.5)
	await _wait(0.5)
	await _shot("0_gate")
	gs.open_tile_menu.emit(Vector2i(17, 12))
	await _wait(0.4)
	await _shot("1_menu_low")
	main.get_node("HUD")._close_tile_menu()
	gs.energy = 120
	gs.open_tile_menu.emit(Vector2i(17, 12))
	await _wait(0.4)
	await _shot("1_menu")
	main.get_node("HUD")._close_tile_menu()
	player.go_and_act(Vector2i(17, 12), "push_tree")
	await _wait(1.0)
	await _shot("2_drive")
	await _wait(1.0)
	await _shot("3_push")
	await _wait(1.2)
	await _shot("4_fall")
	await _wait(1.2)
	await _shot("5_done")
	print("energy ", gs.energy, " ground ", gs.tiles[Vector2i(17, 12)].ground)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
