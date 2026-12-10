extends Node
## 메뉴 버튼·떠다니는 조이스틱·할 일 화면 옮기기 점검 (2026-12-10)
## 명령줄: godot --headless --path . res://tests/hud_menu_test.tscn

const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")
var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(0.6)

	# ----- 1. 오른쪽 버튼 -----
	check(hud._side_buttons.size() == 4, "오른쪽 버튼 4개 (상점, 꾸미기, 할 일, 메뉴)")
	var bag: Control = hud._bag_btn
	var vp: Vector2 = hud._root.size
	check(bag.get_global_rect().end.y <= vp.y - 20.0, "가방 버튼이 화면 아래에서 띄어 있어요")
	var last: Control = hud._side_buttons[-1]
	check(last.get_global_rect().end.y < bag.get_global_rect().position.y, "메뉴 버튼과 가방이 안 겹쳐요")
	check(not hud._menu_pop.visible, "메뉴는 처음엔 닫혀 있어요")
	hud._menu_btn.pressed.emit()
	await _wait(0.1)
	check(hud._menu_pop.visible, "메뉴를 누르면 펼쳐져요")
	var pr: Rect2 = hud._menu_pop.get_global_rect()
	check(pr.end.x <= hud._menu_btn.get_global_rect().position.x and pr.position.x > 0, "메뉴 상자는 메뉴 버튼 왼쪽 화면 안에")
	hud._menu_items[1].pressed.emit()
	await _wait(0.1)
	check(hud._settings_layer.visible and not hud._menu_pop.visible, "설정을 누르면 설정 창이 열리고 메뉴는 닫혀요")
	hud._settings_layer.visible = false
	# 화면 안내 다시 보기: 도감·설정 단계에서 메뉴가 펼쳐져요
	hud.start_tour(true)
	var saw_book := false
	var saw_settings := false
	for i in 20:
		if not hud._tour_layer.visible:
			break
		var tg := str(hud._tour_steps[hud._tour_page].target)
		if tg == "book":
			saw_book = hud._menu_pop.visible and hud._tour_dim.hole.size != Vector2.ZERO
		if tg == "settings":
			saw_settings = hud._menu_pop.visible
		hud._tour_next_page()
		await _wait(0.05)
	check(saw_book and saw_settings, "안내에서 도감·설정을 가리킬 때 메뉴가 펼쳐져요")
	check(not hud._menu_pop.visible, "안내가 끝나면 메뉴가 닫혀요")

	# ----- 2. 떠다니는 조이스틱 -----
	var st = hud._stick
	await _wait(0.1)
	var sc: float = hud._ui_scale
	var zone: Rect2 = st.get_global_rect()
	var rest_screen: Vector2 = (zone.position + st.rest) * sc
	var p0: Vector2 = (zone.position + Vector2(30, 40)) * sc  # 구역 안, 흐릿한 동그라미 밖
	check(p0.distance_to(rest_screen) > st.BASE_R * sc, "시험 위치는 동그라미 밖")
	var t := InputEventScreenTouch.new()
	t.index = 0; t.pressed = true; t.position = p0
	get_viewport().push_input(t, true)
	await _wait(0.05)
	check(st._pending and player.stick == Vector2.ZERO, "누르기만 하면 아직 조이스틱 안 나와요")
	var d := InputEventScreenDrag.new()
	d.index = 0; d.position = p0 + Vector2(60, 0) * sc
	get_viewport().push_input(d, true)
	await _wait(0.05)
	check(not st._pending and player.stick.x > 0.5, "밀면 누른 자리에 조이스틱이 나타나 오른쪽으로 걸어요")
	check(st._center.distance_to(Vector2(30, 40)) < 2.0, "조이스틱 가운데 = 처음 누른 자리")
	t = InputEventScreenTouch.new()
	t.index = 0; t.pressed = false; t.position = d.position
	get_viewport().push_input(t, true)
	await _wait(0.05)
	check(player.stick == Vector2.ZERO and st._center == st.rest, "떼면 멈추고 기본 자리로 돌아가요")

	# 톡 누르기만 하면 밭을 누른 것으로 전해져요
	var farm = main.get_node("Farm")
	farm._press_pos = Vector2(-1, -1)
	var p1: Vector2 = p0 + Vector2(20, 10) * sc
	for down in [true, false]:
		t = InputEventScreenTouch.new()
		t.index = 0; t.pressed = down; t.position = p1
		get_viewport().push_input(t, true)
		await _wait(0.05)
	check(farm._press_pos.distance_to(p1) < 1.0 and not farm._press, "구역을 톡 누르면 밭 누르기로 전해져요")
	check(st._finger == -1 and player.stick == Vector2.ZERO, "톡 누른 뒤 조이스틱은 그대로 쉬어요")

	# ----- 4. 할 일 → 화면을 건물로 -----
	gs.level = 5
	gs.build_by_shop = false
	gs._place_buildings()
	check(gs.has_building("kitchen"), "시험용 부엌")
	gs.help_goal = "cook"
	hud._focus_help()
	var goal: Vector2 = Iso.to_screen(gs.building_center("kitchen")) + Vector2(0, -60)
	await _wait(1.5)
	var cam: Camera2D = player.camera
	check((player.position + cam.offset).distance_to(goal) < 120.0, "할 일 '어떻게?' 누르면 화면이 부엌으로 가요")
	check(gs.tutorial_target() == gs.building_tile("kitchen"), "부엌 위에 화살표")
	await _wait(3.0)
	check(cam.offset.length() < 60.0, "잠시 뒤 해달에게 돌아와요")

	print("실패 %d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
