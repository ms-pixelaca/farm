extends Node
## 17·18차 그림 확인용 스크린샷: xvfb-run godot --rendering-driver opengl3 res://tests/shot_breeds.tscn
## 결과는 환경변수 SHOT_DIR 폴더에 저장해요.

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
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_chapter = 15
	gs.story_seen = true
	gs.coins = 3000
	gs.ox_owned = true
	gs.research_done["ox"] = true
	gs.ox_breed = "golden"
	gs.skills_seen["ox"] = true
	gs.animals = []
	for br in ["brown", "silky", "golden", "starry", "rainbow"]:
		var a: Dictionary = gs.new_animal("chicken", [], br)
		a.state = "growing"
		gs.animals.append(a)
	for br in ["jersey", "highland", "choco", "heart", "cloud"]:
		var a: Dictionary = gs.new_animal("cow", [], br)
		a.state = "growing"
		gs.animals.append(a)
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	var ox = main.get_node("Ox")
	await _wait(1.0)
	player.grid_pos = Vector2(gs.building_tile("coop")) + Vector2(1.0, 4.5)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(2.0)
	hud._story.visible = false
	player._set_zoom(1.6)
	await _wait(0.3)
	await _shot("1_chickens")
	player.grid_pos = Vector2(gs.building_tile("barn")) + Vector2(1.0, 4.5)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.5)
	await _shot("2_cows")
	ox.position = player.position + Vector2(-120, 30)
	ox.walking = false
	ox.tilling = 100.0
	await _wait(0.4)
	await _shot("3_ox_plow")
	gs.talking_npc = "beaver"
	player.grid_pos = Vector2(gs.beaver_tile()) + Vector2(2.0, 2.0)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.0)
	await _shot("4_beaver_talk")
	gs.talking_npc = "squirrel"
	player.grid_pos = Vector2(gs.squirrel_tile()) + Vector2(2.0, 2.0)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.0)
	await _shot("5_squirrel_talk")
	gs.talking_npc = ""
	hud.play_talk([["chef", "새 초상화예요. 틀 없이 상반신만 나와요."]], "펠 셰프")
	await _wait(0.5)
	await _shot("6_chef_portrait")
	for f in ["neutral", "happy", "cry", "angry", "surprised", "awkward"]:
		hud.play_talk([["otter:" + f, "표정: " + f]], "해달 표정")
		await _wait(0.3)
		await _shot("7_otter_" + f)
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
