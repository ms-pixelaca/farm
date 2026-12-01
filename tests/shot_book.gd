extends Node
## 도감 스크린샷 (개발용): 몇 가지를 찾은 상태로 탭마다 찍고, 처음 등록 알림과 할아버지 안내도 찍어요
var dir := OS.get_environment("SHOT_DIR")
const GameData = preload("res://scripts/game_data.gd")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.level = 12
	gs.test_weather = "sunny"
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	gs.story_seen = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	# 찾은 것들 (조용히)
	var crops := {"turnip": 2, "potato": 1, "pumpkin": 0, "cabbage": 1, "corn": 2, "strawberry": 1, "tomato": 0}
	for c in crops:
		gs.book_add("crop", c, 3, crops[c], true)
	for d in ["roast_turnip", "turnip_skewer", "turnip_soup", "steamed_potato", "potato_stew", "fried_egg", "baked_potato", "kimchi"]:
		gs.book_add("dish", d, 2, -1, true)
	gs.book_free["steam:watermelon"] = true
	for a in ["chicken:basic", "chicken:golden", "cow:basic", "ox:basic"]:
		gs.book_add("animal", a, 1, -1, true)
	gs.book_sync(true)
	gs.book_entry("crop", "strawberry").new = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.2)
	gs.total_seconds -= fposmod(gs.total_seconds, 720.0) - 200.0
	# 처음 등록 알림
	gs.book_add("crop", "carrot", 1, 2)
	await _wait(0.6)
	await _shot("book_banner")
	await _wait(3.2)
	hud.start_context_tour(["book"])
	await _wait(0.4)
	await _shot("book_tour")
	hud._tour_layer.visible = false
	hud._open_book()
	await _wait(0.4)
	await _shot("book_crop")
	for tab in ["dish", "animal", "npc"]:
		hud._book_tab = tab
		hud._book_sel = ""
		hud._fill_book()
		await _wait(0.3)
		await _shot("book_" + tab)
	hud._book_tab = "dish"
	hud._book_sel = "steamed_egg"
	hud._fill_book()
	await _wait(0.3)
	await _shot("book_dish_secret")
	Sfx.set_ui_size(2)
	hud.set_ui_size(2)
	hud._book_tab = "crop"
	hud._book_sel = ""
	hud._fill_book()
	await _wait(0.4)
	await _shot("book_crop_big")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
