extends Node
## 타이틀 화면 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_title.tscn

var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	hud.show_title()
	await _wait(2.7)
	await _shot("title_tap")
	# 터치하면 이어서 게임으로, 새 게임은 설정 안에
	hud._title_start(false)
	await _wait(1.0)
	hud._open_settings()
	await _wait(0.3)
	await _shot("settings_new_game")
	hud._settings_layer.visible = false
	hud._title_confirm.visible = true
	hud._title_confirm.move_to_front()
	await _wait(0.3)
	await _shot("new_game_confirm")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
