extends Node
## 초반 손맛 그림 확인: 목마름·잡초 말풍선, 제철 최상 반짝임, 비료 막대, 내일 예보
## xvfb-run godot --rendering-driver opengl3 res://tests/shot_care.tscn (SHOT_DIR 에 저장)
const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.test_weather = "sunny"
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_seen = true
	gs.inventory["fertilizer"] = 3
	var soils := []
	for q in gs.tiles:
		if gs.tiles[q].ground == "soil":
			soils.append(q)
	soils.sort()
	var kinds := ["thirst", "weed", "peak", "over", "fert", "ok"]
	for i in mini(soils.size(), kinds.size()):
		var t: Dictionary = gs.tiles[soils[i]]
		t.crop = "turnip"
		t.tilled = true
		t.moisture = 60.0
		t.elapsed = 60.0
		match kinds[i]:
			"thirst":
				t.moisture = 20.0
			"weed":
				t.weed = 5.0
			"peak":
				t.elapsed = 120.0
				t.ripe = 0.0
			"over":
				t.elapsed = 120.0
				t.ripe = GameData.OVERRIPE_SECONDS + 10.0
			"fert":
				t.nutrient = 20
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	if soils.size() > 4:
		gs.fertilize(soils[4])
	await get_tree().create_timer(0.9).timeout
	if dir != "":
		get_viewport().get_texture().get_image().save_png(dir + "/care.png")
	print("done soils=", soils.size(), " date=", main.get_node("HUD")._date_label.text)
	get_tree().quit()
