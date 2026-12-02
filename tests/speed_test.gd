extends Node
const GameData = preload("res://scripts/game_data.gd")
## 테스트용 배속(최대 64배) 점검: 64배로 흘려도 1배와 결과가 같은지, 세상 시계가 거꾸로 가지 않는지.
## 명령줄: godot --headless --path . res://tests/speed_test.tscn

var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _setup(gs, clock: float) -> Vector2i:
	## 밭 하나에 순무를 심고, 요리, 에너지를 같은 상태로 맞춰요
	gs.reset_game()
	gs.tutorial_over = true
	gs.test_weather = "sunny"
	gs.total_seconds = clock
	var p := Vector2i(-1, -1)
	for q in gs.tiles:
		var t: Dictionary = gs.tiles[q]
		if t.ground == "soil" or (t.ground == "grass" and t.obstacle == ""):
			if p == Vector2i(-1, -1):
				p = q
	var t: Dictionary = gs.tiles[p]
	t.ground = "soil"
	t.obstacle = ""
	t.crop = "turnip"
	t.elapsed = 0.0
	t.grown = 0.0
	t.good = 0.0
	t.moisture = 60.0
	t.nutrient = 50.0
	t.tilled = true
	gs.energy = 10
	gs.energy_timer = 0.0
	gs.cooking = {"recipe": "turnip_soup", "left": 900.0}
	return p


func _run(gs, step: float, total: float) -> Dictionary:
	var p := _setup(gs, 3000.0)
	var done := 0.0
	while done < total - 0.0001:
		var s := minf(step, total - done)
		gs._advance(s, gs.total_seconds + s)
		done += s
	var t: Dictionary = gs.tiles[p]
	return {"elapsed": t.elapsed, "moist": t.moisture, "good": t.good, "energy": gs.energy,
		"cook": gs.cooking.left, "day": gs.day_index(), "clock": gs.total_seconds}


func _ready() -> void:
	var gs = GameState
	gs.set_process(false)
	var total := float(OS.get_environment("SPEED_TOTAL")) if OS.get_environment("SPEED_TOTAL") != "" else 150.0
	var one: Dictionary = _run(gs, 1.0 / 60.0, total)        # 1배, 60fps
	var fast: Dictionary = _run(gs, 64.0 / 60.0, total)      # 64배, 60fps
	var lag: Dictionary = _run(gs, 64.0 * 0.25, total)       # 64배에 폰이 0.25초 멈칫
	print("  1x  ", one)
	print("  64x ", fast)
	print("  lag ", lag)
	for r in [fast, lag]:
		check(absf(r.elapsed - one.elapsed) < 0.5, "작물 성장 같음 (%.1f vs %.1f)" % [r.elapsed, one.elapsed])
		check(absf(r.moist - one.moist) < 1.0, "흙 수분 같음 (%.1f vs %.1f)" % [r.moist, one.moist])
		check(absf(r.good - one.good) < 2.0, "좋은 조건 시간 같음")
		check(absf(r.energy - one.energy) <= 1, "에너지 충전 같음 (%d vs %d)" % [r.energy, one.energy])
		check(absf(r.cook - one.cook) < 0.5, "요리 남은 시간 같음")
		check(r.day == one.day, "날짜 같음")

	# 배속 중 한 프레임이 길어져도 소가 밭을 몰래 다 갈아 두지 않아요 (자리를 비웠을 때만)
	_setup(gs, 3000.0)
	gs.research_done["ox"] = true
	gs.ox_owned = true
	var hard := Vector2i(-1, -1)
	for q in gs.tiles:
		var t: Dictionary = gs.tiles[q]
		if t.ground == "soil" and t.crop == "":
			hard = q
			break
	if hard == Vector2i(-1, -1):
		for q in gs.tiles:
			if gs.tiles[q].ground == "grass" and gs.tiles[q].obstacle == "":
				hard = q
				gs.tiles[q].ground = "soil"
				gs.tiles[q].crop = ""
				break
	gs.tiles[hard].tilled = false
	gs._advance(20.0, gs.total_seconds + 20.0)
	check(gs.has_ox() and not gs.tiles[hard].tilled, "배속 한 프레임으로 소가 밭을 갈지 않음")
	gs._advance(20.0, gs.total_seconds + 20.0, true)
	check(gs.tiles[hard].tilled, "자리를 비운 동안엔 소가 밭을 갈아 둠")

	# 실제 _process 로 64배 흘리기: 세상 시계가 64배로 가고, 저장 후 다시 불러도 거꾸로 가지 않아요
	gs.reset_game()
	gs.tutorial_over = true
	check(gs.time_offset == 0.0, "새 게임은 진짜 세상 시계")
	gs.time_scale = 64.0
	gs.set_process(true)
	var w0: float = gs.world_seconds()
	var t0 := Time.get_ticks_msec()
	await get_tree().create_timer(3.0).timeout
	var real := (Time.get_ticks_msec() - t0) / 1000.0
	var w1: float = gs.world_seconds()
	var ratio := (w1 - w0) / real
	check(ratio > 55.0 and ratio < 66.0, "세상 시계가 약 64배로 흘러감 (%.1f배)" % ratio)
	check(absf(gs.total_seconds - w1) < 3.0, "게임 시계가 세상 시계를 따라감")
	gs.set_process(false)
	gs.save_game()
	var off: float = gs.time_offset
	gs.time_offset = 0.0
	gs.load_game()
	check(absf(gs.time_offset - off) < 0.01, "앞당긴 시간이 저장되어 다시 켜도 이어짐")
	check(gs.world_seconds() >= w1 - 1.0, "다시 불러도 시간이 거꾸로 가지 않음")
	var real_world := Time.get_unix_time_from_system() - GameData.WORLD_EPOCH_UNIX
	check(absf(gs.world_seconds() - gs.time_offset - real_world) < 1.0, "공유 세상 시계(기준 시각) 자체는 그대로")
	gs.reset_game()
	check(gs.time_offset == 0.0 and absf(gs.world_seconds() - real_world) < 2.0, "새 게임은 다시 진짜 세상 시계")

	# 테스트 버튼
	var lv: int = gs.level
	var c: int = gs.coins
	gs.dev_level_up()
	check(gs.level == lv + 1, "레벨 +1 버튼")
	gs.energy = 0
	gs.dev_fill()
	check(gs.energy == gs.max_energy() and gs.coins >= c + GameData.DEV_COINS, "에너지·코인 채우기 버튼")
	for i in 30:
		gs.dev_level_up()
	check(gs.level == GameData.MAX_LEVEL, "레벨 +1 은 최고 레벨에서 멈춤")
	gs.reset_game()

	print("speed_test: %s" % ("ALL OK" if _fails == 0 else "%d FAIL" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
