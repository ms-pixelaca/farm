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
	# 처음 켠 사람: '시작하기'만
	gs.intro_seen = false
	hud.show_title()
	await _wait(1.5)
	await _shot("title_first")
	# 이어할 농장이 있는 사람: 이어하기 / 새 게임 / 설정
	gs.intro_seen = true
	hud.show_title()
	await _wait(1.5)
	await _shot("title_continue")
	hud._title_confirm.visible = true
	await _wait(0.3)
	await _shot("title_confirm")
	hud._title_confirm.visible = false
	hud._open_settings()
	await _wait(0.3)
	await _shot("title_settings")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
