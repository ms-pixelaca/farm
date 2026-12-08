extends Node
## 1장 시작 흐름 점검 (2026-12-08 사용자):
## 안내를 건너뛰면 할 일에 '거북 할아버지에게 말 걸기' → 말을 걸면 1장 장면 → 씨앗 심기 → 장애물 치우기 → 순무 수확.
## 1장 동안 목마르거나 잡초가 나면 할아버지가 바로 알려 줘요.
## godot --headless res://tests/story_call_test.tscn
var fails := 0
const GameData = preload("res://scripts/game_data.gd")


func check(cond: bool, what: String) -> void:
	print("  OK   " if cond else "  FAIL ", what)
	if not cond:
		var hud = get_node_or_null("Main/HUD")
		if hud == null: hud = get_child(0).get_node("HUD")
		print("       guide=", hud._guide.visible, " tip=", hud._guide_tip, " text=", hud._guide_text.text.left(40), " cur=", GameState.current_tip().get("id", ""), " lvup=", hud._levelup.visible, " care=", GameState.care_call(), " ct=", GameState.care_target())
	if not cond:
		fails += 1


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.finish_tutorial(false)  # 안내 건너뛰기
	gs.test_weather = "sunny"
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.5)
	check(not hud._story.visible, "건너뛴 뒤 1장이 저절로 뜨지 않음")
	check(gs.story_wait_call() and hud._guide.visible and hud._guide_tip == "story_call", "할아버지: 나한테 와서 말을 걸어 주게")
	hud._open_daily()
	await _wait(0.3)
	check(_texts(hud._daily_box).contains("거북 할아버지에게 가서 말 걸기"), "할 일 창: 거북 할아버지에게 가서 말 걸기")
	hud._daily_layer.visible = false
	hud._guide_skip.pressed.emit()  # 알겠어요
	await _wait(0.3)
	check(not hud._guide.visible and gs.story_wait_call(), "알겠어요: 상자만 닫히고 할 일은 남음")
	# 할아버지에게 말 걸기
	gs.talking_npc = "turtle"
	hud.open_npc("turtle")
	await _wait(0.2)
	check(hud._story.visible and hud._story_title.text.contains("1장"), "말을 걸면 이야기 1장 시작")
	while hud._story.visible:
		hud._next_story_page()
		await _wait(0.05)
	check(gs.story_seen and gs.talking_npc == "" and not hud._talk_layer.visible, "1장을 다 보면 할아버지는 다시 걸어 다님")
	check(gs.story_current().goal == "plant", "첫 목표: 순무 씨앗 심기 (%s)" % gs.story_goal_text())
	await _wait(0.5)
	check(hud._guide.visible and hud._guide_text.text.replace("\u2060", "").contains("씨앗"), "할아버지: 씨앗부터 심어 보게")
	# 순무 3칸 심기
	var planted := 0
	for p in gs.tiles:
		if planted < 3 and gs.tiles[p].ground == "soil" and gs.tiles[p].crop == "":
			gs.plant(p, "turnip")
			planted += 1
	check(gs.story_current().goal == "clear", "다 심으면: %s" % gs.story_goal_text())
	await _wait(0.5)
	check(hud._guide_tip == "care_water", "갓 심은 마른 밭: 할아버지가 물부터 주라고")
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil" and gs.tiles[p].crop != "":
			gs.tiles[p].moisture = 80.0
	await _wait(0.5)
	check(hud._guide.visible and hud._guide_text.text.replace("\u2060", "").contains("그루터기"), "할아버지: 자라는 동안 잡초나 그루터기 치우기")
	# 목마름이 뜨면 바로 알려 줘요
	var crop_tile := Vector2i(-1, -1)
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil" and gs.tiles[p].crop != "":
			crop_tile = p
	gs.tiles[crop_tile].moisture = 0.0
	await _wait(0.5)
	check(gs.care_call() == "water" and hud._guide_tip == "care_water", "목마르면 할아버지: 물을 주게")
	check(gs.care_target() == crop_tile, "화살표는 목마른 밭")
	hud._open_daily()
	await _wait(0.3)
	check(_texts(hud._daily_box).contains("목마른 순무에 물 주기"), "할 일 창: 지금 급해요 목마른 순무에 물 주기")
	hud._daily_layer.visible = false
	gs.tiles[crop_tile].moisture = 80.0
	gs.tiles[crop_tile].weed = 1.0
	await _wait(0.5)
	check(gs.care_call() == "weed" and hud._guide_tip == "care_weed", "잡초가 나면 할아버지: 뽑아 주게")
	gs.pull_weed(crop_tile)
	await _wait(0.5)
	check(gs.care_call() == "" and hud._guide_tip != "care_weed", "다 돌보면 안내 끝")
	print("FAILS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)


func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += n.text
	for c in n.get_children():
		out += _texts(c)
	return out


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
