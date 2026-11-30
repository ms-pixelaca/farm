extends Node
## 밭 연속 놓기 스크린샷 (개발용)
var dir := OS.get_environment("SHOT_DIR")
const Iso = preload("res://scripts/iso.gd")
const GameData = preload("res://scripts/game_data.gd")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[2])
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	gs.story_seen = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var farm = main.get_node("Farm")
	var player = main.get_node("Player")
	await _wait(1.0)
	hud._set_shop_open(true)
	hud._set_shop_tab("field")
	await _wait(0.5)
	await _shot("1_shop_field")
	hud._set_shop_open(false)
	gs.start_placing_field()
	# 해달 근처의 빈 풀밭 줄을 찾아요
	var start := Vector2i(-1, -1)
	var best := 1e9
	for p in gs.tiles:
		var ok := true
		for i in 4:
			if not gs.can_place_field(p + Vector2i(i, 0)):
				ok = false
		var d := Vector2(p).distance_to(player.grid_pos)
		if ok and d < best and d > 2.0:
			best = d
			start = p
	print("start ", start, " player ", player.grid_pos)
	await _wait(0.6)
	await _shot("2_placing")
	# 손가락으로 쭉 긋기: 4칸 줄 두 번
	for row in 2:
		farm.drag_obj = "field_paint"
		var a := Iso.tile_center(start + Vector2i(0, row))
		var b := Iso.tile_center(start + Vector2i(3, row))
		for i in 13:
			farm._brush_at(a.lerp(b, i / 12.0))
		farm.drag_obj = ""
	await _wait(0.8)
	await _shot("3_after_drag")
	print("left ", gs.fields_left(), " placing ", gs.placing_field)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
