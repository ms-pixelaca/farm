extends Node
## 자동 점검: Godot 에서 tests/smoke_test.tscn 을 실행하면 핵심 규칙이 맞는지 확인해요.
## 명령줄: godot --headless --path . res://tests/smoke_test.tscn

var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	var gs = GameState
	gs.set_process(false)
	gs.reset_game()
	check(gs.tiles.size() == gs.MAP_W * gs.MAP_H, "지도 칸 수")
	check(gs.energy == 100, "시작 에너지 100")
	var d = gs.date_info()
	check(d.year == 1 and d.month == 3 and d.day == 1 and d.season == "spring", "1년차 봄 3월 1일 시작")

	var field := Vector2i(7, 8)
	gs.act_on_tile(field)
	check(gs.tiles[field].crop == "turnip" and gs.energy == 99, "순무 심기 (에너지 -1)")
	gs._advance(200.0)
	check(gs.tiles[field].elapsed == 0.0, "물 안 주면 안 자람")
	var e_before: int = gs.energy
	gs.act_on_tile(field)
	check(gs.tiles[field].watered and gs.energy == e_before - 1, "물 주기 (에너지 -1)")
	gs._advance(119.0)
	check(not gs.is_ready(gs.tiles[field]), "2분 전에는 덜 자람")
	gs._advance(5000.0)
	check(gs.is_ready(gs.tiles[field]), "다 자란 뒤 오래 지나도 기다림")
	gs.act_on_tile(field)
	check(gs.inventory.get("turnip", 0) == 1 and gs.tiles[field].crop == "", "수확해서 가방에 1개")

	var rock = null
	for p in gs.tiles:
		if gs.tiles[p].obstacle == "rock" and p.x < gs.FARM_W:
			rock = p
			break
	var e0: int = gs.energy
	gs.act_on_tile(rock)
	check(gs.tiles[rock].obstacle == "" and gs.tiles[rock].ground == "grass" and gs.energy == e0 - 5, "바위 치우기 (에너지 -5, 풀밭이 됨)")

	gs.selected_seed = "potato"
	var f2 := Vector2i(8, 8)
	gs.act_on_tile(f2)
	check(gs.tiles[f2].crop == "", "Lv1 에서는 감자 못 심음")
	gs.add_xp(100)
	check(gs.level == 3 and gs.max_energy() == 120 and gs.energy == 120, "레벨업: 최대 에너지 증가, 가득 채움")
	gs.act_on_tile(f2)
	check(gs.tiles[f2].crop == "potato", "Lv2 이상이면 감자 심음")
	gs.selected_seed = "pumpkin"
	var f3 := Vector2i(9, 8)
	gs.act_on_tile(f3)
	check(gs.tiles[f3].crop == "", "봄에는 호박 못 심음")

	gs.inventory["turnip"] = 3
	gs.energy = 10
	gs.cook("turnip_soup")
	check(gs.energy == 40 and gs.inventory["turnip"] == 0, "순무 수프: 순무 3개로 에너지 +30")

	gs.energy = 0
	gs.energy_timer = 0.0
	gs._advance(65.0)
	check(gs.energy == 2, "30초마다 에너지 1 충전")

	gs.total_seconds = 90 * 60.0
	d = gs.date_info()
	check(d.month == 6 and d.day == 1 and d.season == "summer", "90분 뒤 여름 6월 1일")
	gs.energy = 50
	gs.act_on_tile(f3)
	check(gs.tiles[f3].crop == "pumpkin", "여름에는 호박 심음")
	gs.total_seconds = 300 * 60.0
	d = gs.date_info()
	check(d.year == 2 and d.month == 1, "300일 뒤 2년차 1월")

	gs.save_game()
	var saved_level: int = gs.level
	gs.level = 1
	gs.tiles[f3].crop = ""
	check(gs.load_game() and gs.level == saved_level and gs.tiles[f3].crop == "pumpkin", "저장/불러오기")

	var before: float = gs.total_seconds
	gs._last_tick_unix = Time.get_unix_time_from_system() - 600.0
	gs._process(0.0)
	check(absf(gs.total_seconds - before - 600.0) < 2.0, "꺼둔 10분이 반영됨")

	# 확장 땅: 처음엔 잠겨 있고, Lv.4 가 되면 열려요
	gs.reset_game()
	var east := Vector2i(gs.FARM_W + 2, 8)
	check(gs.tiles[east].ground == "locked" and gs.is_blocked(east), "확장 땅은 처음에 잠김")
	gs.add_xp(200)
	check(gs.level >= 4 and gs.tiles[east].ground != "locked" and not gs.is_blocked(gs.GATE_TILES[0]), "Lv.4 에 확장 땅과 숲길이 열림")

	gs.reset_game()
	gs.set_process(true)
	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
