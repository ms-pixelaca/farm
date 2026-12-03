extends Node
const GameData = preload("res://scripts/game_data.gd")
## 첫 심기 흐름 점검: 밭 누르기 → 씨 뿌리기 → 순무 → '뿌리기' 한 번으로 심어지나요?
func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.new_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.test_weather = "sunny"
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await get_tree().create_timer(1.0).timeout
	await _close_talk(hud)
	var tt: Vector2i = gs.tutorial_target()
	print("target ", tt, " step ", gs.tutorial_step().get("id"), " tilled ", gs.tiles[tt].tilled)
	hud._open_tile_menu(tt)
	hud._on_menu_pick("seeds", false)
	hud._on_menu_pick("plant:turnip", false)
	print("seed card ", hud._seed_card != null)
	var player = main.get_node("Player")
	print("guide lift target ", player.guide_lift, " guide_y ", hud._guide.position.y)
	hud._on_menu_pick("plant:turnip", false)  # '뿌리기' 버튼과 같은 호출
	print("right after 뿌리기: crop=", gs.tiles[tt].crop)
	for i in 30:
		await get_tree().create_timer(0.2).timeout
		if gs.tiles[tt].crop != "":
			print("PLANTED after ", (i + 1) * 0.2, "s")
			break
	print("crop=", gs.tiles[tt].crop, " brush=", gs.brush, " guide=", hud._guide.visible, " talk=", hud._talk_layer.visible)
	# 물 주기 → 다 자라게 → 수확, 그다음 화면에 무엇이 겹치는지 적어요
	await get_tree().create_timer(1.0).timeout
	print("lift ", player.guide_lift, " applied ", player.lift_applied)
	_log(hud, "before water")
	await _close_talk(hud)
	gs.do_action(tt, "water")
	await get_tree().create_timer(1.0).timeout
	_log(hud, "after water")
	await get_tree().create_timer(3.0).timeout
	_log(hud, "harvest step")
	await _close_talk(hud)
	_log(hud, "harvest step2")
	var t: Dictionary = gs.tiles[tt]
	t.elapsed = 99999.0
	t.grown = 99999.0
	await get_tree().create_timer(0.5).timeout
	gs.do_action(tt, "harvest")
	for i in 20:
		await get_tree().create_timer(0.5).timeout
		_log(hud, "after harvest %.1f" % ((i + 1) * 0.5))
		if i == 6:
			await _close_talk(hud)
	await _close_talk(hud)
	# 부엌 전 에너지 바닥 → 할아버지 간식 대화 → 가방 안내
	gs.energy = 0
	gs.brush = "water"
	gs.try_spend(4)
	await get_tree().create_timer(0.5).timeout
	_log(hud, "snack")
	await _close_talk(hud)
	await get_tree().create_timer(0.5).timeout
	_log(hud, "after snack talk")
	print("bag=", gs.inventory.get("roast_turnip", 0), " brush=", gs.brush)
	get_tree().quit()


func _close_talk(hud) -> void:
	var n := 0
	while hud._story.visible and n < 40:
		print("  talk: ", str(hud._story_lines[hud._story_page]).left(40))
		hud._next_story_page()
		n += 1
		await get_tree().create_timer(0.1).timeout


func _log(hud, tag: String) -> void:
	print(tag, " | talk=", hud._talk_layer.visible, " guide=", hud._guide.visible, " tour=", hud._tour_layer.visible,
		" lvup=", hud._levelup.visible, " trial=", hud._trial_notice.visible, " story=", hud._story.visible,
		" lv=", GameState.level, " tut_over=", GameState.tutorial_over, " guide_text=", hud._guide_text.text.left(30),
		" tour_text=", hud._tour_text.text.left(30) if hud._tour_layer.visible else "")
