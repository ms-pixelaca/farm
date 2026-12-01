extends Node
## 연구소 갈래 나무 확인: xvfb-run godot --rendering-driver opengl3 res://tests/shot_lab.tscn
## 결과는 환경변수 SHOT_DIR 폴더에 저장해요. SHOT_UI=0/1/2 로 글씨 크기

const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.add_xp(GameData.LEVEL_XP[11])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_chapter = 99
	gs.story_seen = true
	gs.tutorial_over = true
	for st in GameData.TUTORIAL:
		gs.tutorial_done[st.id] = true
		gs.tutorial_talked[st.id] = true
	for sk in ["boil", "steam", "bake", "sturdy_hoe", "ox", "wide_cannon", "sprinkler", "auto_feeder"]:
		gs.research_done[sk] = true
		gs.skills_seen[sk] = true
	gs.owl_met = true
	gs.coins = 900
	# 앞 연구 규칙
	check(gs.can_research("ferment") != "", "발효는 섞기 먼저 (레벨도 모자람)")
	check(gs.research_missing("master_chef") != "", "요리 명인은 세 갈래 끝을 다 배워야")
	check(gs.can_research("big_basket").begins_with("먼저"), "큰 수확 바구니는 좋은 비료 먼저")
	check(gs.can_research("mix") == "", "섞기는 바로 할 수 있음")
	gs.save_game()
	var ui := OS.get_environment("SHOT_UI")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	if ui != "":
		hud.set_ui_size(int(ui))
	await _wait(1.0)
	hud._story.visible = false
	hud._intro.visible = false
	hud._levelup.visible = false
	hud._lab_cook_tab = true
	hud._open_lab()
	await _wait(0.6)
	await _shot("lab_cook_%s" % ui)
	hud._set_lab_tab(false)
	await _wait(0.4)
	await _shot("lab_farm_%s" % ui)
	# 끌기: 나무가 움직여요
	var before: Vector2 = hud._lab_canvas.position
	hud._lab_pan_by(hud._lab_canvas.get_parent(), Vector2(-200, -200), "farm")
	check(hud._lab_canvas.position != before, "끌면 나무가 움직임")
	hud._lab_sel = "lucky_harvest"
	hud._fill_lab()
	await _wait(0.4)
	await _shot("lab_farm_locked_%s" % ui)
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
