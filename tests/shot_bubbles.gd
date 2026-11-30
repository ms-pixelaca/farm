extends Node
## 닭장/축사/연구소 말풍선 높이 확인: xvfb-run godot --rendering-driver opengl3 res://tests/shot_bubbles.tscn
## 결과는 환경변수 SHOT_DIR 폴더에 저장해요.

const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[6])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_chapter = 6
	gs.story_seen = true
	gs.animals = []
	for kind in ["chicken", "chicken", "chicken", "cow", "cow"]:
		var a: Dictionary = gs.new_animal(kind, [])
		a.state = "ready"
		gs.animals.append(a)
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(1.0)
	hud._story.visible = false
	gs.research_done = {}
	for b in ["coop", "barn", "lab"]:
		player.grid_pos = Vector2(gs.building_tile(b)) + Vector2(0.0, 1.0)
		player.position = Iso.to_screen(player.grid_pos)
		player._set_zoom(1.4)
		await _wait(1.5)
		await _shot("1_" + b)
	hud._open_home("coop")
	await _wait(0.6)
	await _shot("2_coop")
	hud._open_home("barn")
	await _wait(0.6)
	await _shot("3_barn")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
