extends Node
## 연구 완료 알림 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_lab_notice.tscn

const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[5])
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs._set_building("kitchen", gs.building_spot("kitchen"))
	gs._set_building("lab", gs.building_spot("lab"))
	gs.story_seen = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.0)
	# 찌기 연구가 끝나요 → 창은 안 뜨고 날씨 밑 알림 + 연구소 느낌표
	gs.research_now = {"id": "steam", "left": 0.0}
	gs._finish_research()
	await _wait(1.2)
	print("story visible after finish: ", hud._story.visible, " notice: ", hud._lab_notice.visible)
	await _shot("1_notice_lab_on_screen")
	# 연구소가 화면 밖으로 가게 해달이를 멀리 옮겨요
	var player = main.find_child("Player", true, false)
	if player:
		player.grid_pos += Vector2(14, 6)
		player.position = load("res://scripts/iso.gd").to_screen(player.grid_pos)
		player.camera.reset_smoothing()
	await _wait(0.8)
	await _shot("2_edge_arrow")
	hud._lab_notice.pressed.emit()
	await _wait(0.6)
	print("story visible after tap: ", hud._story.visible)
	await _shot("3_owl_explains")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
