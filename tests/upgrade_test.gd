extends Node
## 2026-12-01 새 기능 점검: 건물 업그레이드, 화덕 2개, 동물 성별 고르게, Lv20 밭 사기, 오래 자라는 작물 부탁
## 실행: godot --headless --path . res://tests/upgrade_test.tscn

const GameData = preload("res://scripts/game_data.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("  OK   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _ready() -> void:
	var gs = GameState
	gs.set_process(false)
	gs.reset_game()
	gs.tutorial_over = true
	gs.intro_seen = true
	gs.build_by_shop = false
	gs.add_xp(GameData.LEVEL_XP[7])  # Lv8
	gs._place_buildings()
	gs._unlock_buildings()
	gs.coins = 100000
	# 화덕 2개
	gs.research_done["boil"] = true
	gs.cooked = {"turnip_soup": true, "potato_stew": true}
	gs.inventory = {"turnip": 20, "potato": 20}
	check(gs.cook("turnip_soup") and gs.can_cook("potato_stew") != "", "화덕 1개: 두 번째 오래 걸리는 요리는 못 올림")
	check(gs.buy_upgrade("kitchen") and gs.stoves() == 2, "부엌 업그레이드: 화덕 2개")
	check(gs.cook("potato_stew") and gs.cooking2.recipe == "potato_stew", "두 번째 화덕에 올림")
	check(gs.can_cook("turnip_soup") == "화덕 두 개가 다 차 있어요", "화덕 둘 다 차면 못 올림")
	gs._advance(31.0)
	gs.collect_cooking()
	check(gs.inventory.get("turnip_soup", 0) == 1 and gs.inventory.get("potato_stew", 0) == 1 and gs.cooking2.recipe == "", "둘 다 꺼냄")
	# 닭장 넓히기
	check(gs.can_upgrade("coop") != "", "닭장 넓히기는 Lv13 부터")
	gs.add_xp(GameData.LEVEL_XP[12] - gs.xp)
	check(gs.level == 13 and gs.can_upgrade("coop").begins_with("연구소"), "Lv13: 연구 '넓은 닭장과 축사' 먼저")
	gs.research_done["big_homes"] = true
	var before: int = gs.animal_max("chicken")
	check(gs.buy_upgrade("coop") and gs.animal_max("chicken") == before + 2 * gs.building_count("coop"), "닭장 넓히기: 닭장마다 +2")
	check(not gs.buy_upgrade("coop"), "2단계는 Lv15 부터")
	check(gs.can_upgrade("barn") != "", "축사 넓히기는 Lv14 부터")
	# 성별 고르게
	gs.animals = []
	for i in 6:
		gs.buy_animal("chicken")
	var f: int = gs.animals.filter(func(a): return a.gender == "f").size()
	check(f > 0 and f < 6, "닭 6마리 중 암수가 다 있음 (암컷 %d)" % f)
	for a in gs.animals:
		a.gender = "f"
	gs.release_animal(int(gs.animals[0].id))
	gs.buy_animal("chicken")
	check(gs.animals[gs.animals.size() - 1].gender == "m", "다 암컷이면 새 닭은 수컷")
	# 저장
	gs.save_game()
	gs.load_game()
	check(gs.upgrade_level("coop") == 1 and gs.stoves() == 2, "업그레이드 저장/불러오기")
	# 밭 수
	check(GameData.FIELD_LIMIT[5] == 6 and GameData.FIELD_LIMIT[6] == 7 and GameData.FIELD_LIMIT[19] == 20, "밭 한도 Lv6 6칸, Lv7 7칸, Lv20 20칸")
	check(gs.can_buy_extra_field() != "", "Lv20 전엔 밭을 못 삼")
	gs.add_xp(GameData.LEVEL_XP[19])
	while gs.fields_owned() < gs.field_limit():
		gs.inventory["field"] = gs.inventory.get("field", 0) + 1
	var c0: int = gs.coins
	check(gs.buy_extra_field() and gs.field_limit() == 21 and c0 - gs.coins == 5000, "Lv20: 밭 한 칸 5000 코인")
	gs.inventory["field"] = gs.inventory.get("field", 0)
	c0 = gs.coins
	check(gs.buy_extra_field() and c0 - gs.coins == 7500, "두 번째는 7500 코인")
	# 오래 자라는 작물 부탁 (보양죽 재료 호박은 4~11월 작물이라, 진짜 날짜에 따라 결과가 달라지지 않게 5월로 맞춰요)
	gs.total_seconds = 60.0 * 60.0 + 30.0  # 1년 5월 1일
	gs.inventory["ginseng"] = 0
	gs.inventory["ginseng_porridge"] = 0
	var idx := 0
	for i in GameData.TURTLE_REQUESTS.size():
		if GameData.TURTLE_REQUESTS[i].needs.has("ginseng_porridge"):
			idx = i
	gs.turtle_request = idx
	check(gs._request_index() != idx, "인삼을 안 심었으면 인삼 보양죽 부탁은 건너뜀")
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil":
			gs.tiles[p].crop = "ginseng"
			break
	check(gs._request_index() == idx, "인삼을 심어 두면 그 부탁이 나옴")
	print("FAILS: %d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
