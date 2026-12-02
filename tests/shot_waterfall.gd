extends Node
## 집 뒤 개울과 폭포 스크린샷 (개발용)
var dir := OS.get_environment("SHOT_DIR")
const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.test_weather = "sunny"
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	gs.story_seen = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var player = main.get_node("Player")
	await _wait(6.0)  # "도감에 새로 등록" 알림이 사라질 때까지
	gs.total_seconds -= fposmod(gs.total_seconds, 720.0) - 200.0  # 한낮으로
	for spot in [Vector2i(3, 6), Vector2i(4, 9)]:
		player.grid_pos = spot
		player.position = Iso.tile_center(spot)
		player.camera.reset_smoothing()
		await _wait(0.6)
		await _shot("waterfall_%d_%d" % [spot.x, spot.y])
	# 개울에서 배영
	player.grid_pos = Vector2(gs.STREAM_X, 7) + Vector2(0.5, 0.5)
	player.position = Iso.to_screen(player.grid_pos)
	player.camera.reset_smoothing()
	await _wait(0.6)
	await _shot("swim_stream")
	player.stick = Vector2(0, 1)  # 아래로 헤엄 (발장구)
	await _wait(0.5)
	await _shot("swim_move")
	player.stick = Vector2.ZERO
	# 바다에서
	player.grid_pos = Vector2(8, gs.SEA_ROW) + Vector2(0.5, 0.5)
	player.position = Iso.to_screen(player.grid_pos)
	player.camera.reset_smoothing()
	await _wait(0.6)
	await _shot("swim_sea")
	player.grid_pos = Vector2(5, 5) + Vector2(0.5, 0.5)
	player.position = Iso.to_screen(player.grid_pos)
	player.camera.zoom = Vector2(0.45, 0.45)
	await _wait(0.6)
	await _shot("waterfall_wide")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
