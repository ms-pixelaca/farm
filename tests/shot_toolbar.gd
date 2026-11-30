extends Node
## 심는 중 도구 막대와 아래 가운데 안내 상자 확인: xvfb-run godot --rendering-driver opengl3 res://tests/shot_toolbar.tscn
## 결과는 환경변수 SHOT_DIR 폴더에 저장해요.

const GameData = preload("res://scripts/game_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.add_xp(GameData.LEVEL_XP[6])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_chapter = 99
	gs.story_seen = true
	# 처음 안내 중 '먹기' 단계 (펠 셰프 안내)
	gs.tutorial_over = false
	for st in GameData.TUTORIAL:
		gs.tutorial_done[st.id] = st.id != "eat"
		gs.tutorial_talked[st.id] = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.0)
	hud._story.visible = false
	hud._intro.visible = false
	hud._levelup.visible = false
	gs.brush = "plant:strawberry"
	await _wait(0.8)
	check(not hud._guide.visible, "심는 중엔 안내 상자 숨김")
	check(hud._place_bar.visible, "도구 막대 보임")
	await _shot("1_planting")
	gs.brush = ""
	await _wait(0.8)
	check(hud._guide.visible, "다 하면 안내 상자 다시 보임")
	await _shot("2_guide_after")
	# 처음 안내 '심기' 단계: 심는 법 안내는 심는 중에도 보여요
	gs.tutorial_done["plant"] = false
	gs.brush = "plant:turnip"
	await _wait(0.8)
	check(hud._guide.visible, "심기 안내는 심는 중에도 보임")
	await _shot("3_plant_tutorial")
	get_tree().quit()


func check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
