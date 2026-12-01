extends Node
## 와사비·아스파라거스 그림 스크린샷 (개발용): 두 줄에 1~4단계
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
	var start := Vector2i(-1, -1)
	var best := 1e9
	for p in gs.tiles:
		var ok := true
		for j in 2:
			for i in 4:
				if not gs.can_place_field(p + Vector2i(i, j)):
					ok = false
		var d := Vector2(p).distance_to(player.grid_pos)
		if ok and d < best and d > 1.5:
			best = d
			start = p
	var fr := [0.02, 0.4, 0.75, 1.01]
	for j in 2:
		var cid: String = ["wasabi", "asparagus"][j]
		for i in 4:
			var t: Dictionary = gs.tiles[start + Vector2i(i, j)]
			t.ground = "soil"
			t.crop = cid
			t.moisture = 60.0
			t.elapsed = GameData.CROPS[cid].grow_seconds * fr[i]
			t.grown = 100.0 * fr[i]
			t.good = 100.0
	await _wait(0.8)
	await _shot("long_crops")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
