extends Node
## 설정 창(테스트용 배속 1~64배, 테스트 버튼) 스크린샷: xvfb-run godot --rendering-driver opengl3 tests/shot_settings.tscn

var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.tutorial_over = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.0)
	gs.time_scale = 64.0
	hud._open_settings()
	await _wait(0.5)
	await _shot("settings_speed64")
	hud._settings_layer.visible = false
	gs.dev_level_up()
	await _wait(0.8)
	await _shot("dev_level_up")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
