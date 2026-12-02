extends Node
## 농사 깊이 화면 점검 (2026-12-02): 거대 작물 그리기, 돌려짓기 상태 창, 연작 뱃지, 품평회 창, 닭장 2개 창
## xvfb-run -a godot --rendering-driver opengl3 --path . res://tests/farm_depth_ui.tscn (SHOT_DIR 를 주면 화면을 찍어요)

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


func _shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.tutorial_over = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	for t in GameData.FEATURE_TIPS:
		gs.tips_done[t.id] = true
	gs.level = 8
	gs.coins = 99999
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	hud._title.visible = false
	await _wait(0.4)
	# 집 앞 밭 근처에 2x2 밭을 만들어 거대 순무
	var player: Node2D = main.get_node("Player")
	var gq := Vector2i(-1, -1)
	var best := 1e9
	for q in gs.tiles:
		var ok := true
		for o in gs.GIANT_OFFS:
			var tq = gs.tiles.get(q + o)
			if tq == null or tq.ground != "grass" or tq.obstacle != "":
				ok = false
		var d: float = Iso.tile_center(q).distance_to(player.position) if player else 0.0
		if ok and d < best:
			best = d
			gq = q
	check(gq.x >= 0, "2x2 풀밭")
	for o in gs.GIANT_OFFS:
		var tg: Dictionary = gs.tiles[gq + o]
		tg.ground = "soil"
		tg.tilled = true
		tg.crop = "turnip"
		tg.elapsed = GameData.CROPS.turnip.grow_seconds
		tg.grown = 100.0
		tg.good = 100.0
	gs.make_giant(gq)
	await _wait(0.3)
	await _shot("giant")
	# 돌려짓기 상태 창 (자라는 감자, 지난번 순무)
	var rt: Dictionary = gs.tiles[gq + Vector2i(3, 0)] if gs.tiles.has(gq + Vector2i(3, 0)) else gs.tiles[gq]
	var rp: Vector2i = gq + Vector2i(3, 0)
	if not gs.tiles.has(rp) or gs.tiles[rp].ground != "grass":
		rp = gq + Vector2i(0, 3)
	rt = gs.tiles[rp]
	rt.ground = "soil"
	rt.tilled = true
	rt.last = "turnip"
	gs.plant(rp, "potato")
	check(rt.rot == "rot", "돌려짓기로 심음")
	hud._menu_tile = rp
	hud._show_menu_mode("crop")
	await _wait(0.2)
	check(hud._status.has("panel"), "작물 상태 창이 열림")
	await _shot("rotation_status")
	# 빈 밭 씨앗 막대: 지난번 감자면 감자에 '연작'
	rt.crop = ""
	rt.last = "potato"
	hud._seed_tab = "now"
	hud._show_menu_mode("seeds")
	await _wait(0.2)
	check(hud._seed_panel != null, "씨앗 막대")
	hud._show_menu_mode("none")
	# 품평회
	var today: int = gs.day_index()
	for dd in range(today, today + 400):
		if gs.month_day_of(dd).x % 3 == 1:
			gs.time_offset += dd * GameData.SECONDS_PER_DAY + 1.0 - gs.world_seconds()
			break
	await _wait(0.2)
	gs.giants["turnip"] = 1
	gs.inventory["potato"] = 3
	gs.grades["potato"] = [0, 1, 2]
	hud._open_festival()
	await _wait(0.3)
	check(hud._fest_layer.visible, "축제 창 (품평회)")
	await _shot("contest")
	gs.contest_enter("turnip", true)
	await _wait(0.6)
	hud._fest_layer.visible = false
	# 닭장 2개: 둘째 닭장은 비어 있고 옮기기 버튼
	gs.build_by_shop = true
	gs.start_placing_building("coop")
	gs.place_building(gs.building_spot("coop"), true)
	gs.start_placing_building("coop")
	gs.place_building(gs.building_spot("coop#2"), true)
	check(gs.building_count("coop") == 2, "닭장 2개")
	gs.opened_building = "coop"
	gs.buy_animal("chicken")
	gs.buy_animal("chicken")
	hud._open_home("coop", "coop#2")
	await _wait(0.2)
	check(hud._home_bld == "coop#2" and hud._home_title.text.contains("2"), "닭장 2 창")
	await _shot("coop2_empty")
	hud._home_layer.visible = false
	var hen: Dictionary = gs.animals_in("coop")[0]
	hud._open_animal(int(hen.id))
	await _wait(0.2)
	check(hud._an.move.visible and hud._an.move.text.contains("닭장 2"), "닭 창에 '닭장 2 로 옮기기'")
	hud._an.move.pressed.emit()
	await _wait(0.2)
	check(str(gs.animal_by_id(int(hen.id)).bld) == "coop#2", "옮기기 버튼으로 닭장 2 로")
	await _shot("animal_move")
	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
