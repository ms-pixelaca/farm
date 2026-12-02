extends Node
## 화면 배치 점검 (개발용): godot --headless tests/ui_check.tscn
## - 글씨 크기마다 오른쪽 위 버튼들이 가방 버튼과 겹치지 않나요?
## - 화면 안내 중 조이스틱 자리를 눌러도 안내가 다음으로 넘어가나요?

const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")

var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	for id in ["plant", "water", "energy", "build", "cook", "eat", "harvest", "cook_slow", "collect"]:
		gs.tutorial_talked[id] = true  # 대화창이 끼어들지 않게
	var size_was: int = Sfx.ui_size
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	hud._title.visible = false
	await _wait(0.5)
	for idx in Sfx.UI_SCALES.size():
		hud.set_ui_size(idx)
		await _wait(0.2)
		var settings: Rect2 = hud._tour_targets["settings"].get_global_rect()
		var bag: Rect2 = hud._bag_btn.get_global_rect()
		check(not settings.intersects(bag), "글씨 크기 %d: 설정 버튼과 가방 버튼이 안 겹침 (%s / %s)" % [idx, settings, bag])
	# Lv20 씨앗 메뉴: 글씨 '아주 크게'에서도 씨앗 버튼이 모두 화면 안에 있나요? (코덱스 Lv11~20 보고 1번)
	gs.level = 20
	gs.tutorial_over = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	hud.set_ui_size(Sfx.UI_SCALES.size() - 1)
	await _wait(0.2)
	var soil := []
	for q in gs.tiles:
		if gs.tiles[q].ground == "soil":
			soil.append(q)
	soil.sort_custom(func(a, b): return Iso.tile_center(a).x < Iso.tile_center(b).x)
	for q in [soil[0], soil[soil.size() / 2], soil[soil.size() - 1]]:
		hud._menu_tile = q
		hud._seed_tab = "now"
		hud._show_menu_mode("seeds")
		await _wait(0.15)
		var vis: Rect2 = Rect2(Vector2.ZERO, hud._root.size)
		var p: Control = hud._seed_panel
		var inside: bool = p != null and vis.encloses(Rect2(hud._menu_anchor.position + p.position, p.size))
		# 탭을 다 돌면 Lv20 작물 20개가 모두 나와요
		var seen := {}
		for tab in ["now", "spring", "summer", "autumn", "winter"]:
			hud._seed_tab = tab
			hud._show_menu_mode("seeds")
			await _wait(0.05)
			for b in get_tree().get_nodes_in_group("seed_slot"):
				if not b.is_queued_for_deletion():
					seen[str(b.get_signal_connection_list("pressed")[0].callable.get_bound_arguments()[0])] = true
		if OS.get_environment("SHOT_DIR") != "" and q == soil[soil.size() - 1]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/seed_menu_big_text.png")
		check(seen.size() >= 20 and inside, "Lv20 씨앗 %d개가 탭에 다 있고 막대가 화면 안 (밭 %s)" % [seen.size(), q])
		hud._close_tile_menu()
	gs.level = 1
	hud.set_ui_size(size_was)
	await _wait(0.2)

	for n in ["_talk_layer", "_levelup", "_story"]:
		hud.get(n).visible = false
	hud.start_tour()
	await _wait(0.3)
	var page_before: int = hud._tour_page
	var stick: Control = hud._stick
	var c: Vector2 = stick.get_global_transform_with_canvas() * (stick.size * 0.5)
	# 휴대폰에서 0번 손가락은 가짜 마우스로도 와요. 둘 다 보내요
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = c
	touch.pressed = true
	Input.parse_input_event(touch)
	var mb := InputEventMouseButton.new()
	mb.device = InputEvent.DEVICE_ID_EMULATION
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.position = c
	mb.global_position = c
	Input.parse_input_event(mb)
	await _wait(0.05)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	mb = mb.duplicate()
	mb.pressed = false
	Input.parse_input_event(mb)
	await _wait(0.2)
	check(hud._tour_page != page_before or not hud._tour_layer.visible, "안내 중 조이스틱 자리를 눌러도 다음으로 넘어감")
	print("  조이스틱 보임: %s, 잠김: %s, 누른 곳 %s" % [stick.is_visible_in_tree(), stick.locked, c])
	check(stick._finger == -1, "안내 중엔 조이스틱이 손가락을 잡지 않음")

	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
