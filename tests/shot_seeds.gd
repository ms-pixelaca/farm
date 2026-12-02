extends Node
## 씨앗 고르기 막대 스크린샷 (개발용): Lv15, 5월, 지금 심기 탭 / 씨앗 고름 / 여름 탭 / 글씨 아주 크게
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
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(1.0)
	gs.level = 15
	gs.coins = 1500
	# 5월로 (한 달 = 30일 = 30분)
	var m: int = gs.date_info().month
	gs.total_seconds += fposmod(5 - m, 12) * GameData.DAYS_PER_MONTH * GameData.SECONDS_PER_DAY
	gs.total_seconds -= fposmod(gs.total_seconds, 720.0) - 200.0  # 한낮으로
	print("date ", gs.date_info())
	# 해달 근처 빈 풀밭에 갈아 둔 밭 4칸
	var start := Vector2i(-1, -1)
	var best := 1e9
	for p in gs.tiles:
		var ok := true
		for i in 4:
			if not gs.can_place_field(p + Vector2i(i, 0)):
				ok = false
		var d := Vector2(p).distance_to(player.grid_pos)
		if ok and d < best and d > 1.5:
			best = d
			start = p
	for i in 4:
		var t: Dictionary = gs.tiles[start + Vector2i(i, 0)]
		t.ground = "soil"
		t.tilled = true
		t.crop = ""
	await _wait(0.4)
	hud._menu_tile = start
	hud._seed_tab = "now"
	hud._show_menu_mode("seeds")
	await _wait(0.3)
	await _shot("seeds_now")
	hud._on_menu_pick("plant:strawberry", false)
	await _wait(0.3)
	await _shot("seeds_pick")
	hud._seed_tab = "summer"
	hud._seed_pick = ""
	hud._show_menu_mode("seeds")
	await _wait(0.3)
	await _shot("seeds_summer")
	hud._seed_tab = "winter"
	hud._show_menu_mode("seeds")
	await _wait(0.3)
	await _shot("seeds_winter")
	hud.set_ui_size(Sfx.UI_SCALES.size() - 1)
	gs.level = 20
	hud._seed_tab = "now"
	hud._show_menu_mode("seeds")
	await _wait(0.4)
	await _shot("seeds_big_text")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
