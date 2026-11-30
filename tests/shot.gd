extends Node
## 스크린샷 찍기 (개발용): xvfb-run godot --rendering-driver opengl3 tests/shot.tscn
## 결과는 user://shots/ 대신 환경변수 SHOT_DIR 폴더에 저장해요.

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
	gs.add_xp(GameData.LEVEL_XP[15])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	gs.story_chapter = 15
	gs.story_seen = true
	gs.coins = 3000
	gs.ox_owned = true
	gs.research_done["ox"] = true
	gs.ox_breed = "strong"
	gs.skills_seen["ox"] = true
	gs.animals = []
	var specs := [["chicken", "golden", "f"], ["chicken", "rainbow", "m"], ["chicken", "brown", "f"], ["chicken", "starry", "m"],
			["cow", "heart", "f"], ["cow", "jersey", "m"]]
	for sp in specs:
		var a: Dictionary = gs.new_animal(sp[0], [], sp[1])
		a.gender = sp[2]
		a.state = "hungry"
		gs.animals.append(a)
	gs.animals[2].genes = {"color": ["r", "n"], "pattern": ["n", "n"]}
	gs.animals[1].genes = {"color": ["r", "r"], "pattern": ["r", "r"]}
	var baby: Dictionary = gs.new_animal("chicken", [1, 2], "brown")
	baby.state = "baby"
	baby.left = 400.0
	baby.gen = 1
	gs.animals.append(baby)
	gs.breeding = [{"kind": "cow", "mom": int(gs.animals[4].id), "dad": int(gs.animals[5].id), "left": 830.0}]
	gs.friend("beaver").pts = 34
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(1.0)
	player.grid_pos = Vector2(gs.building_tile("coop")) + Vector2(0.5, 4.0)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.5)
	await _shot("1_farm_animals")
	player.grid_pos = Vector2(gs.building_tile("lab")) + Vector2(2.5, 3.5)
	player.position = Iso.to_screen(player.grid_pos)
	gs.story_chapter = 15
	await _wait(1.5)
	await _shot("2_farm_beaver")
	player.grid_pos = Vector2(gs.HOUSE_RECT.position) + Vector2(5.0, 4.0)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.5)
	await _shot("3_farm_squirrel")
	hud._open_animal(int(gs.animals[1].id))
	await _wait(0.5)
	await _shot("4_animal_rainbow")
	hud._animal_layer.visible = false
	hud._open_mate(int(gs.animals[2].id))
	await _wait(0.5)
	await _shot("5_mate")
	hud._mate_layer.visible = false
	hud._open_home("coop")
	await _wait(0.6)
	await _shot("6_coop")
	hud._home_layer.visible = false
	hud._set_shop_open(true)
	hud._set_shop_tab("animal")
	await _wait(0.5)
	await _shot("7_shop_animal")
	hud._shop_scroll.scroll_vertical = 400
	await _wait(0.3)
	await _shot("8_shop_animal2")
	hud._set_shop_open(false)
	hud.show_story()
	await _wait(0.5)
	await _shot("9_story16")
	hud._story.visible = false
	hud.open_npc("beaver")
	await _wait(0.6)
	await _shot("10_beaver_talk")
	get_tree().quit()


const Iso = preload("res://scripts/iso.gd")
const GameData = preload("res://scripts/game_data.gd")


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
