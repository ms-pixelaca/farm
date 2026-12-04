extends Node
const GameData = preload("res://scripts/game_data.gd")
## 초반 농사 손맛 점검 (2026-12-04): 초반 비 줄이기, 목마름, 잡초, 제철 최상
## 명령줄: godot --headless --path . res://tests/care_test.tscn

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
	gs.new_game()
	gs.tutorial_over = true
	# 1. 초반 비
	var rain_lv1 := 0
	var rain_lv5 := 0
	for lv in [1, 5]:
		gs.level = lv
		for d in 360:
			if gs.weather_of_day(d) == "rain" and not gs.is_monsoon_day(d):
				if lv == 1:
					rain_lv1 += 1
				else:
					rain_lv5 += 1
	check(rain_lv1 < rain_lv5 * 0.5 and rain_lv1 > 0, "초반엔 비가 덜 와요 (Lv1 %d일, Lv5 %d일)" % [rain_lv1, rain_lv5])
	gs.level = 1
	check(gs.weather_of_day(10) == gs.weather_of_day(10), "같은 날은 늘 같은 날씨")

	# 2. 목마름
	gs.test_weather = "sunny"
	gs.energy = 100
	gs.coins = 100
	var p := Vector2i(-1, -1)
	for q in gs.tiles:
		if gs.tiles[q].ground == "grass" and gs.tiles[q].obstacle == "":
			p = q
			break
	var t: Dictionary = gs.tiles[p]
	t.ground = "soil"
	t.tilled = true
	t.nutrient = 100
	gs.plant(p, "turnip")
	check(t.crop == "turnip", "순무 심음")
	gs.water(p)
	check(not gs.is_thirsty(t), "물 준 뒤엔 안 목말라요 (수분 %d)" % int(t.moisture))
	t.moisture = 30.0
	check(gs.is_thirsty(t), "수분 30 이면 목말라요 (기준 %d)" % int(gs.thirst_line("turnip")))
	check(gs.water_need(t), "목마른 작물은 물 주기 붓·스프링클러 대상")
	gs._grow_fields(gs.total_seconds, 10.0)
	check(gs.condition_good(t), "목마른 지 10초: 아직 손해 없음")
	gs._grow_fields(gs.total_seconds, 30.0)
	check(not gs.condition_good(t), "목마른 지 40초: 등급에 손해")
	gs.water(p)
	check(float(t.thirst) == 0.0 and not gs.is_thirsty(t), "물 주면 목마름 풀림")

	# 3. 잡초
	t.weed = 0.01
	check(gs.has_weed(t) and not gs.needs_menu(p), "잡초 남: 누르면 바로 뽑기")
	check(gs.brush_ok(p, "weed"), "쓸어서 뽑기 가능")
	var e0: int = gs.energy
	gs.act_on_tile(p)
	check(not gs.has_weed(t) and gs.energy == e0 - GameData.WEED_COST, "잡초 뽑기 에너지 %d" % GameData.WEED_COST)
	var sprouted := 0
	for i in 200:
		var tt := {"ground": "soil", "crop": "turnip", "elapsed": 60.0, "moisture": 60.0, "nutrient": 100, "giant": 0, "weed": 0.0}
		gs._grow_care(tt, 84.0, 120.0, true)
		if float(tt.weed) > 0.0:
			sprouted += 1
	check(sprouted > 50 and sprouted < 130, "작물 하나에 잡초 확률 약 %d%% (%d/200)" % [int(GameData.WEED_CHANCE * 100), sprouted])
	var off := {"ground": "soil", "crop": "turnip", "elapsed": 60.0, "moisture": 60.0, "nutrient": 100, "giant": 0, "weed": 0.0}
	gs._grow_care(off, 9999.0, 120.0, false)
	check(float(off.weed) == 0.0, "꺼 둔 동안엔 잡초가 안 나요")

	# 4. 제철 최상
	t.elapsed = 120.0
	t.grown = 100.0
	t.good = 50.0  # 50% → 중
	t.ripe = 0.0
	check(gs.harvest_grade(t) == 1 and gs.ripe_state(t) == "peak" and gs.final_grade(t) == 2, "제철 최상: 중 → 상")
	t.ripe = 100.0
	check(gs.ripe_state(t) == "ripe" and gs.final_grade(t) == 1, "반짝임 끝나면 원래 등급")
	t.ripe = GameData.OVERRIPE_SECONDS + 1.0
	check(gs.ripe_state(t) == "over" and gs.final_grade(t) == 0, "너무 익으면 한 등급 아래")
	t.ripe = 0.0
	gs._grow_fields(gs.total_seconds, 5.0)
	check(float(t.ripe) >= 5.0, "다 익은 뒤 지난 시간을 세요")
	t.ripe = 10.0
	t.weed = 3.0
	gs.save_game()
	t.ripe = 0.0
	gs.load_game()
	var t2: Dictionary = gs.tiles[p]
	check(absf(float(t2.ripe) - 10.0) < 1.0, "저장해도 익은 시간 남음 (%.1f)" % float(t2.ripe))
	var g0: int = gs.inventory.get("turnip", 0)
	gs.energy = 100
	gs.harvest(p)
	check(gs.inventory.get("turnip", 0) == g0 + 1 and float(t2.get("ripe", 0.0)) == 0.0 and t2.crop == "", "수확하면 비워져요")
	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
