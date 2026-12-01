extends Node
## 수확 등급 뱃지 스크린샷 (개발용): 붓으로 세 칸을 한 번에 수확해요 (상/중/하)
var dir := OS.get_environment("SHOT_DIR")
const Iso = preload("res://scripts/iso.gd")
const GameData = preload("res://scripts/game_data.gd")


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
	var farm = main.get_node("Farm")
	var player = main.get_node("Player")
	await _wait(1.0)
	gs.total_seconds -= fposmod(gs.total_seconds, 720.0) - 200.0  # 한낮으로
	# 해달 근처 빈 풀밭 3칸 줄에 다 자란 배추를 상/중/하로 놓아요
	var start := Vector2i(-1, -1)
	var best := 1e9
	for p in gs.tiles:
		var ok := true
		for i in 3:
			if not gs.can_place_field(p + Vector2i(i, 0)):
				ok = false
		var d := Vector2(p).distance_to(player.grid_pos)
		if ok and d < best and d > 1.5:
			best = d
			start = p
	var goods := [1.0, 0.5, 0.1]
	for i in 3:
		var p := start + Vector2i(i, 0)
		var t: Dictionary = gs.tiles[p]
		t.ground = "soil"
		t.crop = "turnip"
		t.elapsed = GameData.CROPS["turnip"].grow_seconds + 1.0
		t.grown = 100.0
		t.good = goods[i] * 100.0
	await _wait(0.5)
	for i in 3:  # 붓으로 쭉 긋는 것처럼 잇달아 수확
		gs.harvest(start + Vector2i(i, 0))
		await _wait(0.12)
	await _wait(0.55)
	await _shot("grade_badges")
	await _wait(0.5)
	await _shot("grade_badges_later")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
