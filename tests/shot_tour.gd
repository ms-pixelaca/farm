extends Node
## 화면 안내 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_tour.tscn

const GameData = preload("res://scripts/game_data.gd")

var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	for id in ["plant", "water", "energy", "cook", "eat", "harvest", "cook_slow", "collect"]:
		gs.tutorial_talked[id] = true  # 사진에 대화창이 겹치지 않게
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.0)
	hud.start_tour()
	await _wait(0.5)
	await _shot("1_open_level")
	hud._tour_next_page(); hud._tour_next_page(); hud._tour_next_page()
	await _wait(0.3)
	await _shot("2_open_end")
	hud._end_tour()
	gs.turtle_met = true
	for id in ["plant", "water", "energy"]:
		gs.tutorial_done[id] = true
		gs.tutorial_talked[id] = true
	gs.tutorial_talked["build"] = true
	await _wait(0.8)
	await _shot("3_shop_tour")
	hud._end_tour()
	# 안내를 다 마친 뒤 레벨 2
	gs.finish_tutorial(false)
	gs.story_seen = true
	gs.tours_seen.erase("shop")
	gs.tours_seen["daily"] = true
	gs.tours_seen["date"] = true
	gs.add_xp(GameData.LEVEL_XP[1] - gs.xp)
	hud._talk_layer.visible = false
	await _wait(0.6)
	await _shot("4_levelup")
	hud._levelup.visible = false
	hud._guide_done_time = 0.0
	while not hud._tour_layer.visible:
		await _wait(0.3)
	await _wait(0.3)
	await _shot("5_field_tour")
	hud._tour_next_page()
	await _wait(0.3)
	await _shot("6_field_then_shop")
	hud._end_tour()
	hud._tour_rest = 0.0
	gs.last_built = "barn"
	await _wait(3.2)
	await _shot("7_edit_tour")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
