extends Node
## 부엌 요리 목록 (기술 탭, 재료 개수, 에너지 뱃지) 확인: xvfb-run godot --rendering-driver opengl3 res://tests/shot_kitchen.tscn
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
	gs.add_xp(GameData.LEVEL_XP[8])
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
	for sk in ["boil", "steam", "bake"]:
		gs.research_done[sk] = true
		gs.skills_seen[sk] = true
	gs.owl_met = true
	gs.inventory = {"turnip": 4, "potato": 1, "pumpkin": 1, "egg": 2, "milk": 1, "pumpkin_porridge": 2, "roast_turnip": 3}
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.0)
	hud._story.visible = false
	hud._intro.visible = false
	hud._levelup.visible = false
	hud._kitchen_layer.visible = true
	await _wait(0.6)
	check(hud._cook_tab_btns["boil"].visible, "끓이기 탭 보임")
	check(not hud._cook_tab_btns["mix"].visible, "안 배운 섞기 탭 숨김")
	check(hud._recipe_list.get_child(0) == hud._cook_ui[_first_ok(gs)].card, "만들 수 있는 요리가 맨 위")
	await _shot("1_all")
	hud._set_cook_skill_tab("boil")
	await _wait(0.4)
	check(not hud._cook_ui["roast_turnip"].card.visible, "끓이기 탭엔 구운 순무 없음")
	await _shot("2_boil")
	hud._set_free_tab(true)
	await _wait(0.4)
	check(not hud._cook_tabs_box.visible, "마음대로 요리에선 기술 탭 숨김")
	await _shot("3_free")
	get_tree().quit()


func _first_ok(gs) -> String:
	for id in GameData.RECIPE_ORDER:
		if gs.can_cook(id) == "":
			return id
	return ""


func check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
