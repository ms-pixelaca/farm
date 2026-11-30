extends Node
## 할 일 도움말 스크린샷 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot_help.tscn

const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.add_xp(GameData.LEVEL_XP[2])
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs._set_building("kitchen", gs.building_spot("kitchen"))
	gs._set_building("coop", gs.building_spot("coop"))
	gs.story_chapter = 2
	gs.story_seen = true
	gs.quest_date = ""
	gs.refresh_daily()
	gs.quests[0] = {"id": "sell", "need": 5, "have": 0, "claimed": false}
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.5)
	await _shot("1_auto_coop")
	gs.tip_mark(gs.current_tip().id)
	hud._open_daily()
	await _wait(0.6)
	await _shot("2_daily_help_buttons")
	hud._daily_layer.visible = false
	gs.help_goal = "sell"
	await _wait(0.8)
	await _shot("3_sell_help")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
