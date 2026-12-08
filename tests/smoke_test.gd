extends Node
const GameData = preload("res://scripts/game_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
## 자동 점검: Godot 에서 tests/smoke_test.tscn 을 실행하면 핵심 규칙이 맞는지 확인해요.
## 명령줄: godot --headless --path . res://tests/smoke_test.tscn

var _fails := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  OK   ", what)
	else:
		_fails += 1
		printerr("  FAIL ", what)


func legacy_reset(gs) -> void:
	## 새 게임을 만들되, 건물이 저절로 생기던 옛 저장처럼 (부엌, 공판장이 처음부터 있음)
	gs.reset_game()
	gs.build_by_shop = false
	gs.research_done = {"grill": true}  # 옛 저장은 굽기를 처음부터 알았어요
	for q in gs.tiles:  # 옛 저장엔 집 문에서 밭까지 길이 있었어요
		if (q.y == 3 and q.x >= 5 and q.x <= 6) or (q.x == 6 and q.y >= 3 and q.y <= 10):
			if gs.tiles[q].ground == "grass":
				gs.tiles[q].ground = "path"
	gs._place_buildings()


func _ready() -> void:
	var gs = GameState
	gs.set_process(false)
	legacy_reset(gs)
	gs.tutorial_over = true  # 안내 덤(첫 수확 순무)이 개수 확인을 흐리지 않게
	check(gs.day_index() == int(gs.world_seconds() / 60.0) and gs.farm_start_day == gs.day_index(), "새 게임은 모두가 같은 세상 날짜에서 시작")
	gs.test_weather = "cloudy"  # 날씨를 흐림으로 고정 (비가 와서 저절로 젖지 않게)
	gs.total_seconds = 0.0  # 아래 확인은 세상 시계 0일째(1년 3월 1일)를 기준으로 해요
	gs.farm_start_day = 0
	check(gs.tiles.size() == gs.MAP_W * gs.MAP_H, "지도 칸 수")
	check(gs.energy == 100, "시작 에너지 100")
	var d = gs.date_info()
	check(d.year == 1 and d.month == 3 and d.day == 1 and d.season == "spring", "1년차 봄 3월 1일 시작")

	var field := Vector2i(7, 8)
	check(gs.fields_owned() == 6 and gs.field_limit() == 6, "처음 밭 6칸, Lv1 한도 6칸")
	check(gs.needs_menu(field), "빈 밭을 누르면 선택지가 열림")
	gs.do_action(field, "plant:turnip")
	check(gs.tiles[field].crop == "turnip" and gs.energy == 96, "순무 심기 (에너지 -4)")
	gs._advance(10.0)
	check(absf(gs.tiles[field].elapsed - 10.0) < 0.01, "물을 안 줘도 정해진 시간대로 자람 (등급만 떨어짐)")
	var e_before: int = gs.energy
	gs.do_action(field, "water")
	check(gs.tiles[field].moisture > 0.0 and gs.energy == e_before - 4, "물 주기 (에너지 -4)")
	gs._advance(100.0)
	check(not gs.is_ready(gs.tiles[field]) and absf(gs.tiles[field].elapsed - 110.0) < 0.01, "봄 15도: 보통 속도")
	gs._advance(100.0)
	check(gs.is_ready(gs.tiles[field]), "2분 지나면 다 자람 (좋은 조건 %.2f)" % gs.good_ratio(gs.tiles[field]))
	gs.act_on_tile(field)
	check(gs.inventory.get("turnip", 0) == 1 and gs.tiles[field].crop == "", "수확해서 가방에 1개")
	check(not gs.tiles[field].tilled and gs.tiles[field].nutrient == 80, "수확하면 흙이 굳고 영양분 -20")
	gs.do_action(field, "plant:turnip")
	check(gs.tiles[field].crop == "", "굳은 밭에는 못 심음")
	e_before = gs.energy
	gs.do_action(field, "till")
	check(gs.tiles[field].tilled and gs.energy == e_before - 2, "밭 갈기 (에너지 -2)")

	# 새 규칙 (2026-11-30): 물이 마르거나 영양분이 부족해도 정해진 시간대로 자라요. 대신 등급이 떨어져요
	var f4 := Vector2i(8, 7)
	gs.do_action(f4, "plant:turnip")
	gs.tiles[f4].nutrient = 10
	gs.do_action(f4, "water")
	gs._advance(100.0)
	check(absf(gs.tiles[f4].elapsed - 100.0) < 0.01, "영양분 부족해도 제 속도로 자람")
	var el: float
	gs.tiles[f4].moisture = 0.3  # 거의 다 마른 흙
	gs._advance(10.0)
	el = gs.tiles[f4].elapsed
	check(gs.tiles[f4].moisture < 0.05, "흙이 바싹 마름 (%.2f)" % gs.tiles[f4].moisture)
	gs._advance(5.0)
	check(absf(gs.tiles[f4].elapsed - el - 5.0) < 0.01, "바싹 말라도 성장은 계속")
	check(gs.harvest_grade(gs.tiles[f4]) == 0, "돌보지 않으면 하 등급")

	var rock = null
	for p in gs.tiles:
		if gs.tiles[p].obstacle == "rock" and p.x < gs.FARM_W:
			rock = p
			break
	var e0: int = gs.energy
	gs.act_on_tile(rock)
	check(gs.tiles[rock].obstacle == "" and gs.tiles[rock].ground == "grass" and gs.energy == e0 - 5, "바위 치우기 (에너지 -5, 풀밭이 됨)")

	# 상점과 밭 놓기
	var seed_c0: int = gs.coins  # 씨앗 값만큼 줄어 있어요
	check(seed_c0 < 50 and not gs.buy("field") and gs.coins == seed_c0, "Lv1 밭 6칸이 다 차서 못 삼")
	var tp: int = gs.sell_price("turnip")
	gs.sell("turnip", 999)
	check(gs.coins == seed_c0 + tp and gs.inventory.turnip == 0, "순무 팔기 +%d 코인" % tp)
	check(not gs.buy("fertilizer") and gs.coins == seed_c0 + tp, "Lv1 에는 비료를 못 삼")
	gs.inventory["fertilizer"] = 1  # 비료 주기 시험용
	gs.coins = 48
	gs.do_action(f4, "fertilize")
	check(gs.tiles[f4].nutrient == 60 and gs.inventory.fertilizer == 0, "비료 주기 영양분 +50")

	var f2 := Vector2i(8, 8)
	gs.do_action(f2, "plant:potato")
	check(gs.tiles[f2].crop == "", "Lv1 에서는 감자 못 심음")
	gs.add_xp(100)
	check(gs.coins == 48 + 40 + 60, "레벨업 코인 선물 (Lv2 40 + Lv3 60)")
	gs.coins = 48
	check(gs.level == 3 and gs.max_energy() == 106 and gs.energy == 106, "레벨업: 최대 에너지 증가, 가득 채움")
	check(gs.field_limit() == 6, "Lv3 밭 한도 6칸 (Lv6까지 6칸, 그 뒤 레벨마다 1칸)")
	gs.bought_fields = 6  # 밭 놓기 시험용으로 한도를 12칸으로 (Lv20 에 코인으로 산 밭처럼)
	check(gs.buy("field") and gs.coins == 48 and gs.start_placing_field(), "밭은 무료로 받기")
	gs.tiles[Vector2i(6, 5)].ground = "path"  # 새 게임엔 길이 없어요. 깔아 둔 길이라 치고
	check(not gs.place_field(Vector2i(6, 5)), "길에는 밭을 못 놓음")
	gs.tiles[Vector2i(6, 5)].ground = "grass"
	var spot := Vector2i(12, 4)
	if gs.tiles[spot].ground != "grass":
		spot = Vector2i(12, 3)  # 닭장이 그 자리에 생겼으면 옆 칸
	gs.tiles[spot].obstacle = ""
	check(gs.place_field(spot) and gs.tiles[spot].ground == "soil" and not gs.tiles[spot].tilled and gs.placing_field, "풀밭에 밭 놓기 (갈아야 함, 한도까지 계속 놓기)")
	gs.placing_field = false
	var bag_before: int = gs.inventory.field
	gs.pick_up_field(spot)
	check(gs.tiles[spot].ground == "grass" and gs.inventory.field == bag_before + 1, "밭 거두기 -> 가방")
	gs.inventory.field = 1
	# 연속 놓기: 한 번 시작하면 한도까지 계속, 한도에서 저절로 끝
	var saved_fields: Dictionary = gs.inventory.duplicate()
	gs.inventory.field = 0
	check(gs.start_placing_field() and gs.fields_left() == gs.field_limit() - gs.fields_owned() + 1, "밭 놓기 시작 (무료 밭 저절로 받기)")
	var placed: Array = []
	for q in gs.tiles.keys():
		if gs.placing_field and gs.can_place_field(q):
			gs.place_field(q)
			placed.append(q)
	check(not gs.placing_field and gs.fields_owned() == gs.field_limit(), "한도까지 연속으로 놓고 저절로 끝 (%d칸)" % placed.size())
	for q in placed:
		gs.tiles[q].ground = "grass"
		gs.tiles[q].tilled = false
	gs.inventory = saved_fields

	gs.do_action(f2, "plant:potato")
	check(gs.tiles[f2].crop == "potato", "Lv2 이상이면 감자 심음")
	var f3 := Vector2i(9, 8)
	gs.do_action(f3, "plant:pumpkin")
	check(gs.tiles[f3].crop == "", "봄에는 호박 못 심음")

	# 야외 부엌: 바로 되는 요리와 화덕에서 오래 끓이는 요리
	check(gs.tiles[gs.KITCHEN_TILE].ground == "kitchen" and gs.is_blocked(gs.KITCHEN_TILE), "집 앞 야외 부엌")
	check(gs.tiles[gs.MARKET_TILE].ground == "market" and gs.is_blocked(gs.MARKET_TILE), "공판장")
	# 건물은 2x2칸
	for kind in ["kitchen", "market"]:
		var ok2 := true
		for q in gs.building_cells(gs.building_tile(kind)):
			ok2 = ok2 and gs.tiles[q].ground == kind and gs.is_blocked(q)
		check(ok2, "%s 는 2x2칸을 차지" % kind)
	check(not gs.can_place_building(gs.building_tile("kitchen") + Vector2i(1, 1), "market"), "다른 건물과 겹치게는 못 놓음")
	# 옛 저장(1칸 건물, 옆 칸에 다른 건물이 붙어 있음)도 2x2로 넓히고 겹치지 않게 옮겨요
	var kt: Vector2i = gs.building_tile("kitchen")
	var mt: Vector2i = gs.building_tile("market")
	for q in gs.building_cells(kt) + gs.building_cells(mt):
		gs.tiles[q].ground = "grass"
	# 둘레에 다른 건물이 없는 넓은 풀밭을 찾아요 (지도가 바뀌어도 같은 시험)
	var old_spot := Vector2i(-1, -1)
	for yy in range(2, 15):
		for xx in range(2, 14):
			var ok3 := true
			for dy in range(-2, 5):
				for dx in range(-2, 6):
					var tq = gs.tiles.get(Vector2i(xx + dx, yy + dy))
					if tq == null or tq.ground != "grass" or Vector2i(xx + dx, yy + dy) in gs.keep_clear_tiles():
						ok3 = false
			if ok3 and old_spot.x < 0:
				old_spot = Vector2i(xx, yy)
	for dy in range(-2, 5):
		for dx in range(-2, 6):
			gs.tiles[old_spot + Vector2i(dx, dy)].obstacle = ""
	gs.tiles[old_spot].ground = "kitchen"
	gs.tiles[old_spot + Vector2i(1, 0)].ground = "market"
	gs._place_buildings()
	var seen := {}
	var overlap := false
	for kind in ["kitchen", "market"]:
		for q in gs.building_cells(gs.building_tile(kind)):
			if seen.has(q) or gs.tiles[q].ground != kind:
				overlap = true
			seen[q] = true
	check(old_spot.x >= 0 and not overlap and gs.building_tile("kitchen") == old_spot, "옛 1칸 건물을 2x2로 넓히고, 겹치는 건물은 옆으로 옮김")
	check(gs.move_building("kitchen", kt) and gs.building_tile("kitchen") == kt, "꾸미기로 2x2 건물 옮기기")
	gs.move_building("market", mt)
	gs.inventory["turnip"] = 4
	gs.research_done["boil"] = true
	gs.level = maxi(gs.level, 4)  # 끓이기 요리는 Lv4 (2026-12-03)
	check(gs.cook("roast_turnip") and gs.inventory.roast_turnip == 1, "구운 순무는 바로 완성")
	check(gs.cook_seconds("turnip_soup") == 300.0 and gs.cook_seconds("roast_turnip") == 0.0, "처음 만드는 요리는 5분 (안내 요리는 예외)")
	check(gs.cook("turnip_soup") and gs.cooking.recipe == "turnip_soup" and gs.inventory.turnip == 0, "순무 수프는 화덕에 올림")
	check(gs.cook_seconds("turnip_soup") == 30.0, "한 번 만들어 본 요리는 30초")
	gs.inventory["turnip"] = 3
	check(not gs.cook("turnip_soup"), "화덕이 차 있으면 다른 오래 걸리는 요리 못 함")
	gs._advance(30.0)
	gs.act_on_tile(gs.KITCHEN_TILE)
	check(gs.inventory.get("turnip_soup", 0) == 0, "덜 끓으면 못 꺼냄")
	gs._advance(271.0)
	gs.act_on_tile(gs.KITCHEN_TILE)
	check(gs.inventory.get("turnip_soup", 0) == 1 and gs.cooking.recipe == "", "다 끓으면 화덕을 눌러 꺼냄")
	gs.energy = 10
	gs.eat("roast_turnip")
	gs.eat("turnip_soup")
	check(gs.energy == 10 + 8 + 35, "먹기: 구운 순무 +8, 순무 수프 +35")
	gs.energy = gs.max_energy()
	gs.inventory["turnip_soup"] = 1
	gs.eat("turnip_soup")
	check(gs.energy == gs.max_energy() + 35, "가득 차 있어도 음식은 넘치게 먹어요")
	gs.energy = gs.food_cap()
	gs.inventory["turnip_soup"] = 1
	gs.eat("turnip_soup")
	check(gs.energy == gs.food_cap() and gs.inventory.turnip_soup == 1, "최대치 1.5배면 배불러서 못 먹어요")
	gs.inventory["turnip_soup"] = 0

	gs.energy = 0
	gs.energy_timer = 0.0
	gs._advance(65.0)
	check(gs.energy == int(65.0 / (3600.0 / gs.max_energy())), "에너지는 약 60분이면 꽉 참 (%d)" % gs.energy)

	gs.total_seconds = 90 * 60.0
	d = gs.date_info()
	check(d.month == 6 and d.day == 1 and d.season == "summer", "90분 뒤 여름 6월 1일")
	gs.energy = 50
	gs.do_action(f3, "plant:pumpkin")
	check(gs.tiles[f3].crop == "pumpkin", "여름에는 호박 심음")
	gs.do_action(f2, "water")
	el = gs.tiles[f2].elapsed
	gs.tiles[f2].moisture = 50.0
	gs._advance(10.0)
	check(gs.temperature() >= 18 and gs.temperature() <= 30 and gs.temp_ok("potato") and true, "6월 %d도 감자는 괜찮음" % gs.temperature())
	gs.total_seconds = 300 * 60.0  # 1월 1일
	gs.tiles[f3].moisture = 40.0
	gs.tiles[f2].moisture = 50.0
	check(gs.temperature() < 8 and gs.temp_ok("potato") and not gs.temp_ok("pumpkin"), "1월 %d도: 감자는 괜찮고 호박은 추움" % gs.temperature())
	check(not gs.condition_good(gs.tiles[f3]) and gs.growth_speed(gs.tiles[f3]) == gs.growth_speed(gs.tiles[f2]), "추우면 등급만 떨어지고 속도는 같음")
	gs.total_seconds = 270 * 60.0
	# 저레벨 빈 시기 없음: 순무/감자는 사계절, 호박 4~11월, 배추 12~3월
	for m in range(1, 13):
		var lows := 0
		for id in ["pumpkin", "cabbage"]:
			if m in GameData.crop_months(id):
				lows += 1
		check(lows == 1 and m in GameData.crop_months("turnip") and m in GameData.crop_months("potato"), "%d월: 순무, 감자 + 호박/배추 중 하나" % m)
	check(gs.date_info().month == 12 and gs.in_season("cabbage") and not gs.in_season("pumpkin") and gs.in_season("turnip"), "12월: 배추 O, 호박 X, 순무 O")
	check(GameData.crop_months_text("pumpkin") == "4~11월" and GameData.crop_months_text("cabbage") == "12~3월" and GameData.crop_months_text("turnip") == "사계절", "심는 달 글")
	var old_req: int = gs.turtle_request
	var old_lv: int = gs.level
	var old_pumpkin: int = gs.inventory.get("pumpkin", 0)
	gs.level = 4
	gs.inventory["pumpkin"] = 0
	gs.turtle_request = 4  # 호박 2개 부탁
	check(gs.current_request().needs.has("potato_stew"), "겨울엔 호박 부탁을 잠깐 건너뜀")
	gs.inventory["pumpkin"] = 2
	check(gs.current_request().needs.has("pumpkin"), "호박이 가방에 있으면 겨울에도 호박 부탁")
	gs.turtle_request = old_req
	gs.level = old_lv
	gs.inventory["pumpkin"] = old_pumpkin
	gs.total_seconds = 300 * 60.0
	d = gs.date_info()
	check(d.year == 2 and d.month == 1, "300일 뒤 2년차 1월")

	gs.save_game()
	var saved_level: int = gs.level
	gs.level = 1
	gs.tiles[f3].crop = ""
	check(gs.load_game() and gs.level == saved_level and gs.tiles[f3].crop == "pumpkin", "저장/불러오기")

	gs.tiles[f2].moisture = 60.0
	gs.tiles[f2].elapsed = 0.0
	el = 0.0
	gs._last_tick_unix = Time.get_unix_time_from_system() - 600.0
	gs._process(0.0)
	check(absf(gs.total_seconds - gs.world_seconds()) < 2.0, "켜면 세상 시계(모두 같은 시간)로 맞춰짐")
	check(gs.tiles[f2].elapsed > el + 1.0, "꺼둔 10분 동안 작물이 자람")
	check(gs.date_info().farm_year == 1 + (gs.day_index() - gs.farm_start_day) / 360, "몇 년차는 내 농장 시작일 기준")

	# 옛 저장(사람마다 따로 센 시간) 불러오기: 세상 시계로 바꾸고, 지낸 날수는 몇 년차로 이어 가요
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH))
	old.erase("farm_start_day")
	old.total_seconds = 400 * 60.0
	old.saved_at = Time.get_unix_time_from_system()
	var fw := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	fw.store_string(JSON.stringify(old))
	fw.close()
	check(gs.load_game() and absf(gs.total_seconds - gs.world_seconds()) < 2.0 and gs.date_info().farm_year == 2, "옛 저장: 세상 시계로 이어지고 2년차 유지")

	# 확장 땅: 처음엔 잠겨 있고, Lv.4 가 돼도 이야기 '숲 너머' 를 시작해야 열려요
	legacy_reset(gs)
	var east := Vector2i(gs.FARM_W + 2, 8)
	check(gs.tiles[east].ground == "locked" and gs.is_blocked(east), "확장 땅은 처음에 잠김")
	gs.add_xp(gs.GameData.LEVEL_XP[9])
	check(gs.level >= 10 and gs.tiles[east].ground == "locked" and not gs.expansion_open(), "Lv.10 만으로는 안 열림")
	var ec: int = gs.expand_chapter()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.story_chapter = ec
	gs.story_seen = false
	gs.story_mark_seen()
	check(gs.tiles[east].ground != "locked" and not gs.is_blocked(gs.GATE_TILES[0]), "이야기 '숲 너머' 를 시작하면 확장 땅과 숲길이 열림")
	check(not gs.story_ready(), "새 땅엔 치울 게 많아서 바로 끝나지 않음")
	# 이미 다 치운 땅: 치울 게 모자라면 이야기 목표는 다 한 걸로 쳐요 (막히지 않게)
	for p in gs.tiles:
		gs.tiles[p].obstacle = ""
	check(gs.story_ready(), "치울 게 없으면 '숲 너머' 목표 완료")
	# 옛 저장: 이야기가 이미 지났는데 땅이 닫혀 있으면 불러올 때 열림
	legacy_reset(gs)
	gs.level = 6
	gs.story_chapter = ec + 1
	gs.save_game()
	check(gs.load_game() and gs.expansion_open(), "옛 저장: 이야기가 지났으면 새 땅이 열림")
	legacy_reset(gs)
	gs.level = 6
	gs.story_chapter = 0
	gs.save_game()
	check(gs.load_game() and not gs.expansion_open(), "이야기 전이면 레벨 6이어도 닫혀 있음")
	# 치울 게 없으면 하루 할 일에 '치우기' 가 안 나와요
	for p in gs.tiles:
		gs.tiles[p].obstacle = ""
	gs.quest_date = ""
	gs.refresh_daily()
	check(not gs.quests.any(func(q): return q.id == "clear"), "치울 게 없으면 '치우기' 할 일 없음")

	# 거북 할아버지 부탁
	legacy_reset(gs)
	check(not gs.is_blocked(gs.TURTLE_HOME), "거북 할아버지 출발 자리는 비어 있음")
	check(not gs.can_deliver(), "순무가 없으면 못 건네줌")
	gs.inventory["turnip"] = 4
	var c0: int = gs.coins
	check(gs.deliver_request() and gs.coins == c0 + 60 and gs.inventory.turnip == 1 and gs.turtle_request == 1, "순무 3개 건네고 60 코인")
	check(gs.current_request().needs.has("turnip") and gs.current_request().needs.turnip == 5, "다음 부탁은 순무 5개")

	# 코덱스 보고 2번: 젖은 밭에 심어서 물 주기를 건너뛰면, 나중에 흙이 말라도 물 주기 안내로 되돌아가지 않아요
	gs.reset_game()
	gs.intro_seen = true
	var wet_tile: Vector2i = gs.tutorial_target()
	gs.tiles[wet_tile].moisture = 60.0
	gs.do_action(wet_tile, "plant:turnip")
	var wet2: Vector2i = gs.tutorial_target()  # 문질러 심기 단계: 한 칸 더
	gs.tiles[wet2].moisture = 60.0
	gs.do_action(wet2, "plant:turnip")
	check(gs.tutorial_step().id == "harvest", "젖은 밭에 심으면 물 주기 건너뜀")
	gs.tiles[wet_tile].moisture = 0.0
	gs.tiles[wet2].moisture = 0.0
	check(gs.tutorial_step().id == "harvest", "흙이 말라도 물 주기 안내로 되돌아가지 않음")

	# 코덱스 보고 3번: 호박을 다 건네서 호박 부탁이 제철 밖이 돼도, 들어준 부탁 번호가 그대로 적혀요
	gs.reset_game()
	gs.tutorial_over = true
	gs.level = 3
	gs.total_seconds = 270.0 * 60.0 + 5.0  # 12월
	gs.turtle_request = 4
	gs.inventory = {"pumpkin": 2}
	check(gs.current_request().needs.has("pumpkin") and not gs.in_season("pumpkin"), "12월, 비축한 호박으로 호박 부탁")
	check(gs.deliver_request() and int(gs.request_after.idx) == 4 and gs.turtle_request == 5, "호박 부탁 번호가 그대로 적힘 (다음 부탁 안 건너뜀)")

	# 처음 하는 사람 안내 (2026-12-03 흐름: 집과 밭만 → 심기 → 물 → 수확. 요리는 Lv3 체험 '첫 요리')
	gs.reset_game()
	gs.intro_seen = true
	var none := true
	for kind in gs.GameData.BUILDINGS:
		none = none and not gs.has_building(kind)
	check(none and gs.build_by_shop, "새 게임은 집과 밭뿐, 건물 없음")
	check(not gs.researched("grill") and gs.can_build("kitchen") != "", "새 게임은 굽기도 부엌도 없음 (Lv3)")
	check(gs.tutorial_step().id == "plant" and gs.tutorial_target() != Vector2i(-1, -1), "안내 1단계: 씨 뿌리기, 화살표 칸 있음")
	var tf: Vector2i = gs.tutorial_target()
	gs.do_action(tf, "plant:turnip")
	check(gs.tutorial_step().id == "plant_more" and gs.tutorial_target() != tf, "안내 1-2단계: 문질러 심기, 빈 밭을 가리킴")
	gs.do_action(gs.tutorial_target(), "plant:turnip")
	check(gs.tutorial_step().id == "water" and gs.tutorial_target() == tf, "안내 2단계: 물 주기, 심은 칸을 가리킴")
	gs.do_action(tf, "water")
	check(gs.tutorial_step().id == "harvest", "안내 3단계: 수확")
	check(gs.can_build("market") != "" and gs.can_build("lab") != "", "Lv1 에는 공판장, 연구소를 못 지음")
	gs._advance(61.0)
	check(gs.is_ready(gs.tiles[tf]), "안내 중엔 순무가 2배 빨리 (1분)")
	var c2: int = gs.coins
	gs.act_on_tile(tf)
	check(gs.tutorial_over and gs.coins == c2 + 80, "첫 수확하면 안내 완료: 80 코인")
	# 레벨 2: 연구소/공판장은 상점에서 짓기
	gs.tips_done = {"daily": true, "edit": true}
	gs.add_xp(gs.GameData.LEVEL_XP[1])
	check(gs.level == 2 and not gs.has_building("lab"), "Lv2 가 돼도 연구소는 저절로 안 생김")
	check(gs.trials.has("lab") and gs.trials.lab.new and gs.trial_step("lab") == "build" and gs.trials.has("market"), "Lv2: 할 일에 '연구소 짓기'·'첫 판매' 체험 (연구소 짓기부터)")
	gs.trial_go("lab")
	check(gs.current_tip().get("target", "") == "shop" and gs.current_tip().get("build", "") == "lab", "'해 보기': 상점에서 연구소 짓기를 가리킴")
	gs.coins = 500
	gs.start_placing_building("lab")
	gs.place_building(gs.building_spot("lab"))
	check(gs.has_building("lab") and gs.trial_step("lab") == "meet" and gs.tip_target() == gs.building_tile("lab") and not gs.owl_met, "연구소를 지으면 부엉이 박사 만나기 단계, 연구소를 가리킴")
	gs.owl_met = true
	gs.trial_event("lab", "meet")
	check(gs.trials.lab.done and gs.trial_done_who == "owl" and gs.trial_done_text.contains("굽기"), "연구소 체험 완료: Lv3 에 굽기를 가르쳐 준다는 박사 말")
	check(gs.can_research("grill") != "" and gs.can_research("boil") != "", "Lv2 에는 굽기·끓이기 연구 못 함")
	# 레벨 3: 첫 요리 체험 (굽기 연구 → 부엌 짓기 → 구운 순무 → 먹기)
	gs.add_xp(gs.GameData.LEVEL_XP[2] - gs.xp)
	check(gs.level == 3 and gs.trials.has("cook") and gs.trial_step("cook") == "research", "Lv3: '첫 요리' 체험 (굽기 연구부터)")
	var lc: int = gs.coins
	check(gs.start_research("grill") and gs.researched("grill") and gs.coins == lc, "첫 연구 굽기는 박사가 공짜로 바로 끝내 줌")
	check(gs.trial_step("cook") == "build" and gs.can_research("boil") != "", "다음은 부엌 짓기. 끓이기는 Lv4")
	gs.inventory["turnip"] = 0
	gs.start_placing_building("kitchen")
	check(gs.place_building(gs.building_spot("kitchen")) and gs.trial_step("cook") == "cook" and gs.inventory.get("turnip", 0) == 1, "부엌을 지으면 요리 단계, 순무가 없으면 할아버지가 1개")
	check(gs.cook("roast_turnip") and gs.trial_step("cook") == "eat", "구운 순무는 처음이어도 바로 → 먹기 단계")
	gs.energy = 10
	var cook_c: int = gs.coins
	gs.eat("roast_turnip")
	check(gs.trials.cook.done and gs.coins == cook_c + int(GameData.trial_info("cook").reward.coins) and gs.trial_done_who == "chef", "먹으면 첫 요리 체험 완료 (셰프 마무리 말)")
	gs.save_game()
	gs.load_game()
	check(gs.build_by_shop and gs.has_building("lab") and gs.has_building("kitchen") and not gs.has_building("market") and gs.researched("grill"), "새 방식과 지은 건물, 굽기 연구가 저장됨")
	gs.research_done = {}
	gs.save_game()
	gs.load_game()
	check(not gs.researched("grill"), "굽기를 안 배운 저장은 불러와도 굽기를 모름")
	gs.research_done = {"grill": true}
	gs.add_xp(gs.GameData.LEVEL_XP[4])
	check(not gs.has_building("coop") and not gs.has_building("barn"), "새 방식에선 닭장/축사도 상점에서")

	# 병해충 (Lv5, 2026-12-03 사용자): 벌레 체험, 쫓기, 오래 두면 한 등급 아래
	check(gs.level >= 5 and gs.trials.has("pest"), "Lv5: '벌레 쫓기' 체험")
	gs.trials.pest = {"step": 0, "done": false, "new": false}
	var pf: Vector2i = gs._find_tile(func(t): return t.ground == "soil" and t.crop == "")
	gs.tiles[pf].tilled = true
	gs.coins += 100
	gs.energy = 100
	gs.do_action(pf, "plant:turnip")
	check(gs.trial_step("pest") == "shoo", "작물을 심으면 벌레 쫓기 단계")
	gs._advance(0.5)
	check(gs.has_bug(gs.tiles[pf]), "체험 중엔 자라는 작물에 벌레가 바로 붙음")
	gs.trial_go("pest")
	check(gs.current_tip().get("target", "") == "pest" and gs.tip_target() == pf, "'해 보기': 벌레 붙은 밭을 가리킴")
	check(not gs.needs_menu(pf), "벌레 붙은 밭을 누르면 상태 창 대신 쫓으러 감")
	var pe: int = gs.energy
	gs.act_on_tile(pf)
	check(not gs.has_bug(gs.tiles[pf]) and gs.energy == pe - GameData.PEST_COST and gs.trials.pest.done, "눌러서 벌레를 쫓음 (에너지 1), 체험 완료")
	gs.tiles[pf].bug = 0.0
	gs.tiles[pf].bug_harm = false
	gs._grow_pest(gs.tiles[pf], 1.0, 0.0)
	check(not gs.has_bug(gs.tiles[pf]) and gs.tiles[pf].bug == 0.0, "배율 0 이면 벌레 안 붙음")
	gs.tiles[pf].bug = -1.0
	gs._grow_pest(gs.tiles[pf], 99999.0, 100.0)
	check(not gs.has_bug(gs.tiles[pf]), "한 번 쫓은 작물엔 다시 안 붙음")
	gs.tiles[pf].bug = 0.01
	gs._grow_pest(gs.tiles[pf], GameData.PEST_HARM_SECONDS, 1.0)
	var g0: int = gs.harvest_grade(gs.tiles[pf])
	gs.tiles[pf].bug_harm = false
	var g1: int = gs.harvest_grade(gs.tiles[pf])
	check(g0 == maxi(0, g1 - 1), "벌레를 10분 넘게 두면 수확 등급 한 칸 아래")
	gs.test_weather = "rain"
	var m_rain: float = gs.pest_chance_mult(10)
	gs.test_weather = "sunny"
	gs.research_done["ladybug"] = true
	check(m_rain == 2.0 and gs.pest_chance_mult(10) == 0.5, "비 온 뒤 2배, 무당벌레 연구 절반")
	gs.test_weather = ""

	# 날씨
	legacy_reset(gs)
	var rain_day := -1
	var snow_in_summer := false
	var counts := {}
	gs.test_weather = ""
	for dd in range(1, 360):
		var w: String = gs.weather_of_day(dd)
		counts[w] = counts.get(w, 0) + 1
		if w == "rain" and rain_day < 0:
			rain_day = dd
		var m: int = ((dd + 60) % 360) / 30 + 1
		if w == "snow" and m >= 6 and m <= 8:
			snow_in_summer = true
	check(rain_day > 0 and counts.get("snow", 0) > 0 and not snow_in_summer, "비와 눈이 오고, 여름엔 눈이 안 옴 %s" % str(counts))
	check(gs.weather_of_day(rain_day) == gs.weather_of_day(rain_day), "같은 날은 같은 날씨")
	gs.test_weather = ""
	gs.total_seconds = rain_day * 60.0 + 1.0
	var wf := Vector2i(7, 7)
	gs.tiles[wf].moisture = 0.0
	gs._advance(30.0)
	check(gs.tiles[wf].moisture >= 25.0, "비 오는 날은 밭이 차츰 젖음 (%d)" % int(gs.tiles[wf].moisture))
	# 장마: 6월 21일 ~ 7월 25일은 비가 거의 매일
	var mon_rain := 0
	var mon_days := 0
	for dd in range(0, 720):
		if gs.is_monsoon_day(dd):
			mon_days += 1
			if gs.weather_of_day(dd) == "rain":
				mon_rain += 1
	check(mon_days == 70 and mon_rain > 35, "장마: 2년에 70일, 그중 비 %d일" % mon_rain)
	# 달마다 기온: 1월은 춥고 8월은 더움 (모든 날)
	var jan_max := -99
	var aug_min := 99
	for dd in range(0, 360):
		var md: Vector2i = gs.month_day_of(dd)
		if md.x == 1:
			jan_max = maxi(jan_max, gs.temperature_of_day(dd))
		if md.x == 8:
			aug_min = mini(aug_min, gs.temperature_of_day(dd))
	check(jan_max <= 3 and aug_min >= 22, "1월 최고 %d도, 8월 최저 %d도" % [jan_max, aug_min])
	# 제철: 겨울엔 수박 X, 딸기는 11~5월
	check(not (1 in GameData.crop_months("watermelon")) and 1 in GameData.crop_months("strawberry") and not (8 in GameData.crop_months("strawberry")), "겨울 수박 없음, 딸기 11~5월")
	check(GameData.crop_months_text("carrot") == "3~4월, 9~11월" and GameData.crop_months_text("strawberry") == "11~5월", "떨어진 달 글: %s" % GameData.crop_months_text("carrot"))
	# 심는 달이면 대체로 온도가 맞아요: 각 작물의 심는 달 평균 기온이 좋아하는 온도에서 5도 넘게 벗어나지 않게
	for id in GameData.CROP_ORDER:
		var bad := []
		for m in GameData.crop_months(id):
			var mtemp: int = GameData.MONTH_TEMP[m - 1]
			var r: Array = GameData.CROPS[id].temp
			if mtemp < r[0] - 5 or mtemp > r[1] + 5:
				bad.append(m)
		check(bad.is_empty(), "%s 심는 달 기온이 맞음 %s" % [GameData.CROPS[id].name, str(bad)])
	# 수분: 고온건조 작물(수박)은 과습에 느리고, 벼는 흠뻑 젖어도 괜찮아요
	var tw := {"crop": "watermelon", "moisture": 95.0, "nutrient": 100, "elapsed": 0.0}
	var tr := {"crop": "rice", "moisture": 95.0, "nutrient": 100, "elapsed": 0.0}
	var t8 := 8 * 30 * 60 + 60 * 5  # 아무 날 (온도는 아래에서 따로)
	var tut_was: bool = gs.tutorial_over
	gs.tutorial_over = true
	check(gs.moisture_state(tw) == "wet" and not gs.condition_good(tw, 28) and gs.condition_good(tr, 28), "수박은 과습에 약하고 벼는 괜찮음")
	tw.moisture = 10.0
	check(gs.moisture_state(tw) == "dry" and gs.growth_speed(tw, 28) == 1.0, "조금 말라도 속도는 그대로")
	tw.moisture = 40.0
	check(gs.condition_good(tw, 28) and not gs.condition_good(tw, 10), "온도·물·영양분 다 좋음 / 추우면 아님")
	var _t8 = t8
	gs.tutorial_over = tut_was
	# 물 주기는 +40: 이미 촉촉한 건조 작물에 또 주면 과습
	gs.test_weather = "cloudy"
	var wt := Vector2i(7, 7)
	gs.tiles[wt].tilled = true
	gs.tiles[wt].crop = "watermelon"
	gs.tiles[wt].elapsed = 0.0
	gs.tiles[wt].moisture = 40.0
	check(not gs.brush_ok(wt, "water"), "한 번에 물 주기는 촉촉한 수박 밭을 건너뜀")
	gs.energy = 50
	gs.water(wt)
	check(gs.tiles[wt].moisture == 80.0 and gs.moisture_state(gs.tiles[wt]) == "wet", "직접 또 주면 과습")
	gs.tiles[wt].moisture = 10.0
	check(gs.brush_ok(wt, "water"), "마른 수박 밭은 물 주기")
	# 등급: 좋은 조건 비율로 상/중/하, 공판장 값도 달라요
	gs.tiles[wt].grown = 100.0
	gs.tiles[wt].good = 90.0
	check(gs.harvest_grade(gs.tiles[wt]) == 2, "90%% 좋으면 상")
	gs.tiles[wt].good = 50.0
	check(gs.harvest_grade(gs.tiles[wt]) == 1, "50%% 좋으면 중")
	gs.tiles[wt].good = 10.0
	check(gs.harvest_grade(gs.tiles[wt]) == 0, "10%% 좋으면 하")
	gs.tiles[wt].good = 90.0
	gs.tiles[wt].elapsed = GameData.CROPS.watermelon.grow_seconds
	var wm_before: int = gs.inventory.get("watermelon", 0)
	gs.grades.erase("watermelon")
	gs.inventory["watermelon"] = 0
	gs.harvest(wt)
	check(gs.inventory.watermelon == 1 and gs.grade_counts("watermelon") == [0, 0, 1], "상 등급 수박 수확")
	gs.inventory["watermelon"] = 3  # 등급 없이 들어온 2개는 중
	check(gs.grade_counts("watermelon") == [0, 2, 1], "등급 없이 들어온 건 중")
	gs.inventory["watermelon"] = 2  # 요리/부탁에 쓰면 낮은 등급부터 빠져요
	check(gs.grade_counts("watermelon") == [0, 1, 1], "쓰면 낮은 등급부터 빠짐")
	check(gs.sell_price("watermelon", 2) > gs.sell_price("watermelon", 1) and gs.sell_price("watermelon", 1) > gs.sell_price("watermelon", 0), "상 > 중 > 하 값")
	var wm_coins: int = gs.coins
	var hi_price: int = gs.sell_price("watermelon", 2)
	gs.sell("watermelon", 5, 2)
	check(gs.coins == wm_coins + hi_price and gs.inventory.watermelon == 1 and gs.grade_counts("watermelon") == [0, 1, 0], "상 등급만 골라 팔기")
	gs.inventory["watermelon"] = wm_before
	gs.grades.erase("watermelon")
	gs.tiles[wt].tilled = true
	gs.test_weather = ""

	# 레벨 해금표
	var u2: Array = gs.GameData.level_unlocks(2)
	check("감자 씨앗" in u2 and "상점에서 비료 사기" in u2 and "밭 6칸까지" in u2, "Lv2 해금표 %s" % str(u2))
	var u4: Array = gs.GameData.level_unlocks(4)
	check("연구: 끓이기" in u4 and "요리: 순무 수프" in u4, "Lv4 해금표: 끓이기 (2026-12-03) %s" % str(u4))
	check("연구: 굽기" in gs.GameData.level_unlocks(3) and "요리: 구운 순무" in gs.GameData.level_unlocks(3), "Lv3 해금표: 굽기, 구운 순무")
	check(not "동쪽 숲길 너머 새 땅" in gs.GameData.level_unlocks(4), "새 땅은 레벨업 창이 아니라 이야기로 열림")
	legacy_reset(gs)
	gs.coins = 100
	check(not gs.buy("fertilizer"), "Lv1 에는 비료를 못 삼")
	for k in 6:
		gs.turtle_request = k
		check(gs.current_request().level <= 1, "Lv1 에는 Lv1 부탁만 (%d)" % k)
	var base_price: float = gs.base_sell_price("pumpkin")
	gs.add_xp(gs.GameData.LEVEL_XP[4])
	check(gs.level == 5 and is_equal_approx(gs.base_sell_price("pumpkin"), GameData.CROPS.pumpkin.sell * 1.2) and is_equal_approx(base_price, GameData.CROPS.pumpkin.sell), "Lv5 단골: 호박 기본 값 +20%")
	check(gs.sell_price("pumpkin") == int(round(GameData.CROPS.pumpkin.sell * 1.2 * gs.market_mult("pumpkin", gs.day_index()))), "판매가 = 기본 값 x 오늘 시세")

	# 공판장 시세: 하루마다 바뀌고, 같은 날은 같은 값, 정해진 범위 안
	var mults := {}
	var mlo := 9.0
	var mhi := 0.0
	var msum := 0.0
	for dd in range(1, 361):
		var m: float = gs.market_mult("pumpkin", dd)
		mults[snappedf(m, 0.001)] = true
		mlo = minf(mlo, m)
		mhi = maxf(mhi, m)
		msum += m
	check(mults.size() > 200 and mlo >= gs.GameData.MARKET_MIN and mhi <= gs.GameData.MARKET_MAX, "시세가 날마다 다르고 범위 안 (%.2f~%.2f)" % [mlo, mhi])
	check(absf(msum / 360.0 - 1.0) < 0.08, "1년 평균 시세는 기본 값 근처 (%.3f)" % (msum / 360.0))
	check(gs.market_mult("pumpkin", 37) == gs.market_mult("pumpkin", 37) and gs.market_mult("pumpkin", 37) != gs.market_mult("corn", 37), "같은 날은 같은 값, 품목마다 다름")
	var cd: Dictionary = gs.market_candle("pumpkin", 40)
	check(cd.h >= maxf(cd.o, cd.c) and cd.l <= minf(cd.o, cd.c) and is_equal_approx(cd.o, gs.market_close("pumpkin", 39)), "일봉: 시가 = 어제 종가, 고가/저가 범위")
	check(gs.buy("fertilizer"), "Lv5 에는 비료를 삼")

	# 밭 가는 소: Lv.10 부터 굳은 밭을 갈아 줘요
	legacy_reset(gs)
	var hf := Vector2i(7, 7)
	gs.tiles[hf].tilled = false
	check(gs.ox_job(Vector2(5, 5)).x == -999, "Lv1 에는 소가 없음")
	gs.add_xp(gs.GameData.LEVEL_XP[gs.GameData.OX_LEVEL - 1])
	check(not gs.has_ox(), "Lv10 이 돼도 연구 전에는 소가 안 와요")
	gs.coins = 1000
	check(gs.can_research("ox") != "", "소 쟁기질은 튼튼한 괭이를 먼저 배워야 해요 (갈래 나무)")
	gs.research_done["sturdy_hoe"] = true
	check(gs.has_building("lab") and gs.start_research("ox") and gs.research_now.id == "ox", "연구소에서 소 쟁기질 연구 시작")
	check(not gs.start_research("bake"), "연구는 한 번에 하나")
	gs._advance(130.0)
	gs.tiles[hf].tilled = false
	check(gs.researched("ox") and not gs.has_ox(), "연구만 끝나면 소는 아직 안 와요 (상점에서 사요)")
	var c_ox: int = gs.coins
	check(gs.buy_ox() and gs.coins == c_ox - GameData.OX_PRICE and not gs.buy_ox(), "상점에서 쟁기 소 사기 (한 번만)")
	check(gs.has_ox() and gs.ox_job(Vector2(7.5, 7.5)) == hf, "소가 굳은 밭을 찾음")
	var e_ox: int = gs.energy
	gs.ox_till(hf)
	check(gs.tiles[hf].tilled and gs.energy == e_ox, "소가 밭을 갈아 줌 (에너지 안 듦)")
	gs.tiles[hf].tilled = false
	gs._advance(60.0, -1.0, true)
	check(gs.tiles[hf].tilled, "앱을 꺼 둔 사이에도 소가 밭을 갈아 둠")

	# 건물 옮기기
	legacy_reset(gs)
	var k0: Vector2i = gs.building_tile("kitchen")
	var bspot := Vector2i(-999, -999)
	for p in gs.tiles:
		if gs.can_place_building(p) and Vector2(p).distance_to(Vector2(k0)) < 5.0:
			bspot = p
			break
	check(bspot.x != -999 and gs.move_building("kitchen", bspot), "부엌 옮기기")
	check(gs.tiles[k0].ground == "grass" and gs.tiles[bspot].ground == "kitchen" and gs.building_tile("kitchen") == bspot, "옮긴 자리에 부엌")
	gs.flip_building("market")
	check(gs.building_flip.get("market", false), "공판장 방향 바꾸기")
	gs.save_game()
	gs.load_game()
	check(gs.building_tile("kitchen") == bspot and gs.building_flip.get("market", false), "옮긴 자리와 방향이 저장됨")

	# 닭과 젖소
	check(not gs.has_building("coop") and not gs.buy_animal("chicken"), "Lv1 에는 닭장이 없음")
	gs.add_xp(gs.GameData.LEVEL_XP[2])
	check(gs.level < 5 and not gs.has_building("coop") and not gs.fishing_open(), "Lv%d 에는" % gs.level + " 아직 닭장도 낚시도 없음 (농사 먼저)")
	gs.add_xp(gs.GameData.LEVEL_XP[4] - gs.GameData.LEVEL_XP[2])
	gs.coins = 1000
	check(gs.has_building("coop") and gs.buy_animal("chicken") and gs.coins == 950, "Lv5 닭장, 닭 사기 -50")
	var hen: Dictionary = gs.animals[0]
	check(hen.name == "닭1" and hen.gender in ["f", "m"] and GameData.PERSONALITIES.has(hen.personality) and hen.breed == "basic", "새 닭은 이름 닭1, 성별, 성격, 품종이 있음")
	check(hen.genes.has("color") and hen.genes.color.size() == 2, "숨은 유전자 두 개 (교배 대비)")
	hen.personality = "playful"  # 아래 시간/에너지 확인은 영향 없는 성격으로
	var e_feed: int = gs.energy
	check(gs.feed_animals("coop") == 1 and gs.energy == e_feed - 1, "닭 먹이 주기 (에너지 1)")
	gs._advance(301.0)
	check(gs.animals[0].state == "ready", "5분 뒤 달걀")
	check(gs.collect_animals("coop") == 1 and gs.inventory.get("egg", 0) == 1, "달걀 거두기")
	gs.cooked["fried_egg"] = true
	check(gs.cook("fried_egg") and gs.inventory.get("fried_egg", 0) == 1, "달걀 프라이")
	gs.inventory["egg"] = 2
	var egg_price: int = gs.sell_price("egg")
	gs.sell("egg", 2)
	check(gs.coins == 950 + 2 * egg_price, "달걀 팔기 (오늘 시세 %d 코인)" % egg_price)
	gs.add_xp(gs.GameData.LEVEL_XP[5] - gs.xp)
	check(gs.level == 6 and gs.has_building("barn") and gs.buy_animal("cow"), "Lv6 축사, 젖소 사기")
	gs.save_game()
	gs.load_game()
	check(gs.animals.size() == 2 and gs.animals[1].kind == "cow", "동물이 저장됨")
	check(gs.animals[0].name == "닭1" and gs.animals[1].name == "젖소1" and int(gs.animals[1].id) == 2, "동물 이름과 번호가 저장됨")
	check(not gs.rename_animal(1, "   ") and not gs.rename_animal(1, "아주아주긴이름입니다"), "빈 이름, 너무 긴 이름은 안 됨")
	check(gs.rename_animal(1, "꼬꼬") and gs.animal_by_id(1).name == "꼬꼬", "이름 바꾸기")
	gs.buy_animal("chicken")
	check(gs.animals[2].name == "닭1" and int(gs.animals[2].id) == 3, "이름 바꾼 뒤 새 닭은 빈 번호 닭1")
	gs.animals[2].personality = "diligent"
	var e_one: int = gs.energy
	check(gs.feed_animal(3) and gs.energy == e_one - 1 and absf(gs.animals[2].left - 255.0) < 0.01, "한 마리만 먹이 주기, 부지런한 닭은 15% 빨리")
	check(gs.animals[0].state == "hungry", "다른 닭은 그대로 배고픔")
	gs.animals[0].personality = "glutton"
	check(gs.animal_feed_cost(gs.animals[0]) == 2, "먹보는 먹이 에너지 +1")
	gs.save_game()
	gs.load_game()
	check(gs.animal_by_id(1).name == "꼬꼬" and gs.animals[2].personality == "diligent", "바꾼 이름과 성격이 저장됨")
	# 옛 저장 (이름, 성격, 성별이 없던 동물)
	var old_animals_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.SAVE_PATH))
	old_animals_save.animals = [{"kind": "chicken", "state": "ready", "left": 0.0}, {"kind": "chicken", "state": "hungry", "left": 0.0}, {"kind": "cow", "state": "growing", "left": 30.0}]
	old_animals_save.erase("next_animal_id")
	var f := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old_animals_save))
	f.close()
	gs.load_game()
	var names: Array = gs.animals.map(func(x): return x.name)
	check(names == ["닭1", "닭2", "젖소1"] and gs.animals[0].state == "ready" and gs.animals[2].left == 30.0, "옛 저장 동물에 이름 자동 (닭1, 닭2, 젖소1), 상태는 그대로")
	check(gs.animals.all(func(x): return x.gender in ["f", "m"] and GameData.PERSONALITIES.has(x.personality)) and gs.next_animal_id == 4, "옛 저장 동물에 성별, 성격, 번호 자동")

	# 교배, 희귀종, 좋은 품종, 떠나보내기
	gs.animals = []
	gs.breeding = []
	gs.level = 9
	gs.coins = 5000
	check(gs.can_buy_animal("chicken", "brown") != "" and gs.can_buy_animal("cow", "jersey") != "" and gs.can_buy_animal("chicken", "golden") != "", "좋은 품종과 희귀종은 상점에서 못 삼")
	gs.coins = 4900
	gs.buy_animal("chicken")
	gs.animals[0].breed = "brown"
	gs.coins = 4800
	gs.buy_animal("chicken")
	var pb := {"breed": "basic"}
	var pbr := {"breed": "brown"}
	check(gs.baby_breed("chicken", pb, pb, 0.05, 0) == "brown" and gs.baby_breed("chicken", pb, pb, 0.5, 0) == "basic", "보통끼리 20% 확률로 갈색 토종닭")
	check(gs.baby_breed("chicken", pb, pbr, 0.05, 0) == "basic" and gs.baby_breed("chicken", pbr, pb, 0.5, 0) == "brown", "Lv9 엔 청계로 못 올라감 (Lv13), 아니면 엄마나 아빠 품종")
	gs.level = 15
	check(gs.baby_breed("chicken", pb, pbr, 0.05, 0) == "silky" and gs.baby_breed("cow", {"breed": "jersey"}, {"breed": "jersey"}, 0.05, 0) == "highland", "Lv15 에 토종닭이 있으면 청계, 저지끼리는 고원 젖소")
	check(gs.baby_breed("chicken", {"breed": "silky"}, {"breed": "golden"}, 0.05, 0) == "silky" and gs.baby_breed("chicken", {"breed": "silky"}, {"breed": "golden"}, 0.5, 1) == "basic", "제일 좋은 품종은 더 안 올라가고, 희귀종 부모는 보통으로 침")
	gs.level = 9
	var mom: Dictionary = gs.animals[0]
	var dad: Dictionary = gs.animals[1]
	mom.gender = "f"
	dad.gender = "m"
	mom.personality = "playful"
	check(absf(gs.animal_seconds(mom) - 300.0 * 0.85) < 0.01, "좋음 등급은 15% 빨리")
	check(gs.can_breed(int(mom.id), int(mom.id)) != "", "자기 자신과는 안 됨")
	mom.genes = {"color": ["r", "r"], "pattern": ["n", "n"]}
	dad.genes = {"color": ["r", "r"], "pattern": ["n", "n"]}
	check(absf(gs.rare_odds(int(mom.id), int(dad.id)) - 1.0) < 0.01, "둘 다 색 rr 이면 희귀 확률 100%")
	var born := [0]
	gs.animal_born.connect(func(_id): born[0] += 1)
	check(gs.start_breeding(int(dad.id), int(mom.id)) and gs.coins == 4750 - 40 and gs.breeding.size() == 1, "짝 지어 주기 (40 코인)")
	check(gs.can_breed(int(mom.id), int(dad.id)) != "", "벌써 아기 기다리면 또 못 함")
	gs.save_game()
	gs.load_game()
	check(gs.breeding.size() == 1 and int(gs.breeding[0].mom) == int(gs.animals[0].id), "교배 중인 것이 저장됨")
	gs._advance(601.0)
	check(gs.animals.size() == 3 and born[0] == 1 and gs.breeding.is_empty(), "10분 뒤 병아리 탄생")
	var baby: Dictionary = gs.animals[2]
	check(baby.breed == "golden" and gs.is_rare(baby) and baby.state == "baby" and baby.gen == 1 and baby.parents.size() == 2, "색 rr 아기는 황금 닭 (희귀종)")
	check(float(gs.animals[0].rest) > 0.0 and gs.can_breed(int(gs.animals[0].id), int(gs.animals[1].id)) != "", "엄마 아빠는 쉬는 중")
	gs.feed_animals("coop")
	check(baby.state == "baby", "아기는 먹이를 안 먹음")
	gs._advance(601.0)
	check(baby.state == "hungry", "아기가 다 큼")
	gs.animals[0].genes = {"color": ["n", "n"], "pattern": ["n", "n"]}
	gs.animals[0].rest = 0.0
	gs.animals[1].rest = 0.0
	check(gs.rare_odds(int(gs.animals[0].id), int(gs.animals[1].id)) == 0.0, "한쪽이 희귀 기운 없으면 희귀 확률 0")
	gs.start_breeding(int(gs.animals[0].id), int(gs.animals[1].id))
	gs._advance(601.0)
	check(gs.animals[3].breed in ["brown", "basic"], "보통 아기는 엄마나 아빠 품종")
	var rel0: int = gs.coins
	check(gs.release_animal(int(baby.id)) and gs.coins == rel0 + 600, "희귀종 떠나보내면 600 코인")
	# 집 크기와 밖에 내보내기 (닭장 하나에 4, 축사 하나에 2, 밖에는 닭 4·젖소 4)
	check(GameData.ANIMALS.chicken.max == 4 and GameData.ANIMALS.cow.max == 2, "닭장 하나에 닭 4, 축사 하나에 젖소 2마리")
	gs.coins = 5000
	var cmax: int = gs.animal_max("chicken")
	gs.build_by_shop = true
	check(gs.can_build("coop") == "" and gs.start_placing_building("coop") and gs.placing_building == "coop#2", "닭장을 하나 더 짓기 (coop#2)")
	var sp2: Vector2i = gs.building_spot("coop#2")
	check(sp2.x >= 0 and gs.place_building(sp2, true) and gs.building_count("coop") == 2 and gs.animal_max("chicken") == cmax + 4, "닭장 2개면 닭 4마리 더")
	check(gs.is_blocked(sp2) and GameData.bname("coop#2") == "닭장 2", "둘째 닭장도 길을 막고 이름은 닭장 2")
	check(gs.animals_in("coop#2").is_empty(), "새 닭장은 처음엔 비어 있음")
	gs.opened_building = "coop#2"
	var c2_before: int = gs.animals_in("coop#2").size()
	gs.build_by_shop = false
	while gs.animal_space("chicken") > 0:
		gs.buy_animal("chicken")
	check(gs.roaming_count("coop") == 4, "밖에는 닭 4마리까지만")
	var inside: Dictionary = gs.animals.filter(func(x): return x.kind == "chicken" and not x.out)[0]
	check(not gs.set_animal_out(int(inside.id), true), "밖이 꽉 차면 못 내보냄")
	var outside: Dictionary = gs.animals.filter(func(x): return x.kind == "chicken" and x.out)[0]
	check(gs.set_animal_out(int(outside.id), false) and gs.set_animal_out(int(inside.id), true) and inside.out and not outside.out, "골라서 바꿔 내보내기")
	gs.save_game()
	gs.load_game()
	check(not gs.animal_by_id(int(outside.id)).out and gs.building_count("coop") == 2 and gs.has_building("coop#2"), "밖/안과 둘째 닭장이 저장됨")
	# 건물마다 사는 동물이 따로 (2026-12-02)
	var hens_all: int = gs.animals_of("chicken").size()
	check(gs.animals_in("coop").size() <= 4 and gs.animals_in("coop#2").size() <= 4 and gs.animals_in("coop").size() + gs.animals_in("coop#2").size() == hens_all, "닭은 닭장 1, 2에 나뉘어 살고 저장돼요")
	check(c2_before == 0 and gs.animals_in("coop#2").size() > 0, "닭장 2를 열고 산 닭은 닭장 2로")
	var mover: Dictionary = gs.animals_in("coop")[0]
	check(not gs.move_animal(int(mover.id), "coop#2"), "꽉 찬 닭장으로는 못 옮김")
	gs.release_animal(int(gs.animals_in("coop#2")[0].id))
	check(gs.move_animal(int(mover.id), "coop#2") and str(gs.animal_by_id(int(mover.id)).bld) == "coop#2", "다른 닭장으로 옮기기")
	check(not gs.move_animal(int(mover.id), "barn"), "축사로는 못 옮김")

	# 쟁기 소 품종
	gs.ox_owned = true
	gs.research_done["ox"] = true
	gs.level = 13
	gs.coins = 1000
	check(not gs.buy_ox_breed("golden") and gs.buy_ox_breed("strong") and gs.ox_breed == "strong" and gs.coins == 300, "Lv13 튼튼한 일소로 바꾸기")
	gs.save_game()
	gs.load_game()
	check(gs.ox_breed == "strong", "소 품종이 저장됨")

	# 꾸미기 물건
	var dspot := Vector2i(-1, -1)
	for y in range(12, 4, -1):
		for x in range(2, 16):
			if gs.can_place_field(Vector2i(x, y)) and gs.can_place_field(Vector2i(x + 1, y)) and Vector2i(x, y) != gs.PLAYER_START:
				dspot = Vector2i(x, y)
				break
		if dspot.x >= 0:
			break
	gs.coins = 100
	check(gs.buy_deco("deco_fence") and gs.coins == 90 and gs.inventory.get("deco_fence", 0) == 1, "울타리 사기 -10")
	check(gs.start_placing_deco("deco_fence") and gs.place_deco(dspot) and gs.is_deco(gs.tiles[dspot]), "울타리 놓기")
	check(gs.is_blocked(dspot) and gs.placing_deco == "", "울타리는 길을 막고, 다 놓으면 놓기 끝")
	check(gs.move_deco(dspot, dspot + Vector2i(1, 0)) and not gs.is_deco(gs.tiles[dspot]), "꾸미기에서 울타리 옮기기")
	gs.save_game()
	gs.load_game()
	check(gs.tiles[dspot + Vector2i(1, 0)].obstacle == "deco_fence", "울타리가 저장됨")
	gs.store_deco(dspot + Vector2i(1, 0))
	check(gs.inventory.get("deco_fence", 0) == 1 and not gs.is_blocked(dspot + Vector2i(1, 0)), "울타리를 가방에 넣기")

	# 새 작물 요리
	check(gs.cook("corn_soup") == false, "Lv5 에는 옥수수 수프를 못 만듦")
	gs.add_xp(gs.GameData.LEVEL_XP[5])
	gs.inventory["corn"] = 2
	gs.inventory["milk"] = 1
	gs.cooking = {"recipe": "", "left": 0.0}
	gs.research_done["boil"] = true
	check(gs.cook("corn_soup") and gs.cooking.recipe == "corn_soup" and gs.inventory.corn == 0, "Lv6 옥수수 수프 화덕에 올리기")
	gs._advance(301.0)
	gs.collect_cooking()
	check(gs.inventory.get("corn_soup", 0) == 1, "옥수수 수프 완성")
	for id in gs.GameData.RECIPE_ORDER:
		for item in gs.GameData.RECIPES[id].needs:
			check(gs.GameData.item_name(item) != item, "요리 재료 이름 있음: %s" % item)

	# 새 기능 안내
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.tips_done = {}
	check(gs.current_tip().is_empty() or gs.current_tip().id != "daily", "할 일 안내는 기능 안내 대신 화면 안내로")
	check(GameData.UI_TOUR.map(func(t): return t.target).filter(func(t): return t != "") == ["level", "energy", "coin"], "처음 화면 안내는 레벨, 에너지, 코인만")
	for k in ["shop", "field", "edit", "daily", "bag", "date"]:
		check(GameData.CONTEXT_TOURS.has(k), "필요할 때 나오는 안내 있음: " + k)
	var news2 := GameData.levelup_news(2)
	check(news2.crops.has("potato") and GameData.levelup_news(4).dishes.size() > 0, "레벨업 창: 2레벨 새 작물 감자, 4레벨 새 요리")
	gs.tip_mark("daily")
	gs.tip_mark("edit")
	gs.tip_mark("fertilizer")
	gs.tip_mark("lab")
	for tid in ["fishing", "coop", "build_lab", "lab", "barn", "buy_ox"]:
		check(GameData.FEATURE_TIPS.all(func(t): return t.id != tid), "기능 안내 대신 할 일의 체험 퀘스트로: " + tid)
	gs.trials = {}
	gs.trials_check()
	check(gs.trials.has("coop") and gs.trial_step("coop") != "build", "닭장이 이미 있으면 '첫 달걀' 체험은 짓기를 건너뜀")
	gs.trials.coop = {"step": 1, "done": false, "new": false}
	gs.help_goal = "trial:coop"
	check(gs.tip_target() == gs.building_tile("coop"), "'첫 달걀' 체험이 닭장을 가리킴")
	gs.help_goal = ""
	var tip_s: String = gs.current_tip().get("id", "")
	gs.tip_mark(tip_s)
	gs.save_game()
	gs.load_game()
	check(gs.tips_done.get(tip_s, false) and gs.current_tip().get("id", "") != tip_s and gs.trials.has("coop"), "안내 진행이 저장됨")
	check(gs.expansion_open() or gs.current_tip().get("id", "") != "expand", "새 땅이 안 열렸으면 숲길 안내도 안 나옴")
	gs.open_expansion()
	check(gs.current_tip().id == "expand", "새 땅이 열리면 숲길 안내")

	# 하루 할 일과 출석
	gs.today_override = "2026-11-28"
	gs.quest_date = ""
	gs.refresh_daily()
	check(gs.quests.size() == 3, "하루 할 일 3개")
	check(not gs.quests.any(func(q): return q.id == "egg") or gs.animal_count("chicken") > 0, "닭이 없으면 달걀 할 일은 안 나와요")
	check(gs.josa("닭장", "이가") == "닭장이" and gs.josa("축사", "이가") == "축사가", "조사 붙이기")
	for goal in ["sell", "egg", "milk", "cook", "eat", "research", "born", "cook_corn_soup", "request"]:
		var hh: Dictionary = gs.goal_help(goal)
		check(not hh.is_empty() and str(hh.text) != "" and str(hh.text).find("%") < 0, "할 일 도움말: " + goal)
	var first_ids := str(gs.quests.map(func(q): return q.id))
	gs.quest_date = ""
	gs.refresh_daily()
	check(str(gs.quests.map(func(q): return q.id)) == first_ids, "같은 날은 같은 할 일")
	var q0: Dictionary = gs.quests[0]
	check(not gs.claim_quest(0), "다 안 하면 보상 못 받음")
	gs.quest_event(q0.id, 999)
	var c_before: int = gs.coins
	check(gs.claim_quest(0) and gs.coins == c_before + gs.quest_reward(q0).coins, "할 일 보상 받기")
	check(not gs.claim_quest(0), "보상은 한 번만")
	for i in [1, 2]:
		gs.quest_event(gs.quests[i].id, 999)
		gs.claim_quest(i)
	var f_before: int = gs.inventory.get("fertilizer", 0)
	check(gs.claim_bonus() and gs.inventory.get("fertilizer", 0) == f_before + 1, "3개 다 하면 선물 상자")
	gs.attend_count = 0
	gs.attend_date = ""
	c_before = gs.coins
	check(gs.claim_attendance() and gs.coins == c_before + 20 and not gs.claim_attendance(), "출석 1일째, 하루 한 번")
	gs.save_game()
	gs.load_game()
	check(gs.quests[0].claimed and gs.attend_count == 1 and not gs.attend_ready(), "할 일과 출석이 저장됨")
	gs.today_override = "2026-11-29"
	gs.refresh_daily()
	check(gs.attend_ready() and not gs.quests[0].claimed and not gs.quest_bonus_claimed, "다음 날 새 할 일과 출석")
	gs.today_override = ""

	# 해달 이야기
	gs.story_chapter = 0
	gs.story_seen = false
	gs.story_have = 0
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.story_called = false
	check(not gs.story_scene_pending() and gs.story_wait_call(), "1장은 할아버지에게 말을 걸어야 시작")
	gs.help_goal = ""
	gs.tips_done.erase("story_call")
	var tip1: Dictionary = gs.current_tip()
	check(tip1.get("id", "") == "story_call" or tip1.get("id", "").begins_with("care_"), "할 일: 거북 할아버지에게 말 걸기 안내: " + str(tip1.get("id", "")))
	gs.story_called = true
	check(gs.story_scene_pending() and not gs.story_wait_call(), "말을 걸면 이야기 1장 장면")
	gs.quest_event("harvest_turnip", 3)
	check(gs.story_have == 0, "장면을 보기 전에는 세지 않음")
	for q in gs.tiles:  # 심어 둔 밭이 없게
		if gs.tiles[q].ground == "soil":
			gs.tiles[q].crop = ""
	gs.story_mark_seen()
	check(gs.story_current().goal == "plant" and not gs.story_ready(), "1장 첫 단계: 순무 씨앗 심기")
	gs.quest_event("harvest_turnip", 3)
	check(gs.story_have == 0, "심기 단계에선 수확을 세지 않음")
	gs.quest_event("plant", 3)
	check(gs.story_step == 1 and gs.story_current().goal == "clear", "다 심으면 저절로 다음 단계: 장애물 치우기")
	gs.quest_event("clear", 3)
	check(gs.story_step == 2 and gs.story_current().goal == "harvest_turnip" and not gs.story_current().get("step", false), "다 치우면 마지막 단계: 순무 수확")
	gs.quest_event("harvest_turnip", 3)
	gs.quest_event("harvest_potato", 9)
	check(gs.story_progress() == 3 and not gs.story_ready(), "다른 작물은 세지 않음")
	gs.quest_event("harvest_turnip", 9)
	var sc: int = gs.coins
	check(gs.story_ready() and gs.daily_alert() and gs.claim_story() and gs.coins == sc + 80, "1장 보상")
	check(gs.story_chapter == 1 and not gs.story_seen, "2장으로 넘어감")
	gs.story_chapter = 9
	gs.level = 10
	gs.story_mark_seen()
	gs.coins = 2500
	check(not gs.story_ready(), "10장: 코인만으로는 안 끝남 (건물 업그레이드)")
	gs.quest_event("upgrade")
	check(gs.story_ready(), "10장: 업그레이드 1번")
	var wells: int = gs.inventory.get("deco_well", 0)
	check(gs.claim_story() and gs.inventory.get("deco_well", 0) == wells + 1, "10장 보상에 우물")
	check(not gs.story_available(), "11장은 Lv.11 부터")
	gs.level = 12
	gs.story_mark_seen()
	gs.quest_event("harvest_tomato", 10)
	check(gs.claim_story() and gs.story_chapter == 11, "11장 토마토")
	gs.story_mark_seen()
	gs.research_now = {"id": "", "left": 0.0}
	gs.coins = 5000
	gs.research_done.erase("sturdy_hoe")
	gs.start_research("sturdy_hoe")
	gs._advance(91.0)
	check(gs.story_ready(), "12장: 연구 1번")
	gs.story_chapter = GameData.STORY.size() - 1
	gs.level = 20
	gs.story_mark_seen()
	gs.building_upgrades = {}
	check(not gs.story_ready(), "20장: 업그레이드를 다 해야 끝남")
	gs.building_upgrades = {"kitchen": 1, "coop": 3, "barn": 3}
	var mills: int = gs.inventory.get("deco_windmill", 0)
	check(gs.claim_story() and gs.inventory.get("deco_windmill", 0) == mills + 1 and gs.story_current().is_empty(), "20장 보상에 풍차, 이야기 끝")
	gs.save_game()
	gs.load_game()
	check(gs.story_chapter == GameData.STORY.size(), "이야기 진행이 저장됨")
	check(gs.building_upgrades.get("coop", 0) == 3, "건물 업그레이드가 저장됨")
	gs.building_upgrades = {}

	# 계절 축제: 4월은 봄 축제
	gs.level = 5
	gs.total_seconds = 0.0
	var d0: Dictionary = gs.date_info()
	var days_to_april := int(((4 - d0.month + 12) % 12) * GameData.DAYS_PER_MONTH - (d0.day - 1))
	gs.total_seconds = days_to_april * 60.0 + 5.0
	check(gs.date_info().month == 4 and gs.festival_season() == "spring", "4월에 벚꽃 축제")
	gs.inventory["turnip"] = 12
	check(gs.festival_give("turnip", 999) and gs.festival_points == 12 and gs.inventory.turnip == 0, "축제에 순무 내기")
	check(not gs.festival_give("potato", 1), "축제에 없는 물건은 못 냄")
	check(gs.festival_tier_ready() and gs.claim_festival() and not gs.festival_tier_ready(), "축제 1단계 보상")
	gs.festival_points = 60
	gs.claim_festival()
	var cherries: int = gs.inventory.get("deco_cherry", 0)
	check(gs.claim_festival() and gs.inventory.get("deco_cherry", 0) == cherries + 1, "축제 마지막 보상은 벚나무")
	gs.total_seconds += 30 * 60.0
	check(gs.festival_season() == "", "5월에는 축제 없음")
	gs.total_seconds += 60 * 60.0
	check(gs.festival_season() == "summer" and not gs.festival_tier_ready() and gs.festival_points == 0, "여름 축제는 점수가 처음부터")

	# 너구리 상인
	gs.total_seconds = GameData.RACCOON_CYCLE * 4 + 10.0
	check(gs.raccoon_here(), "너구리가 옴")
	gs.coins = 1000
	var re0: int = gs.energy
	check(gs.raccoon_buy(1) and gs.energy == re0 + 30, "기운 사탕")
	gs.raccoon_buy(1)
	check(not gs.raccoon_buy(1), "기운 사탕은 2개까지")
	var want: String = gs.raccoon_wants()
	gs.inventory[want] = 9
	var rc: int = gs.coins
	check(gs.raccoon_sell(999) and gs.inventory[want] == 4 and gs.coins == rc + 5 * gs.raccoon_price(want), "찾는 물건 5개를 두 배 값에")
	check(gs.raccoon_price(want) == int(round(gs.sell_price(want) * 2.0)), "두 배 값")
	check(gs.raccoon_buy(2) and gs.inventory.get("deco_windmill", 0) >= 1, "풍차 사기")
	gs.total_seconds = GameData.RACCOON_CYCLE * 4 + GameData.RACCOON_STAY + 10.0
	check(not gs.raccoon_here() and not gs.raccoon_buy(0), "너구리가 떠나면 못 삼")
	gs.total_seconds = GameData.RACCOON_CYCLE * 5 + 10.0
	check(gs.raccoon_sold_count("energy_candy") == 0 and gs.raccoon_buy_left() == GameData.RACCOON_BUY_LIMIT, "다음 방문엔 다시 채워짐")
	gs.level = 2
	check(not gs.raccoon_here(), "Lv.3 전에는 안 옴")

	# 요리 기술과 마음대로 요리
	gs.research_done = {"grill": true, "boil": true}
	gs.skills_seen = {}
	gs.research_now = {"id": "", "left": 0.0}
	gs.level = 3  # 통감자구이(숨은 레시피)는 Lv3
	gs.inventory["potato"] = 3
	gs.inventory["watermelon"] = 2
	check(gs.knows_skill("boil") and not gs.knows_skill("steam"), "끓이기는 배웠고 찌기는 몰라요")
	check(gs.can_cook("steamed_potato") != "", "찌기를 모르면 찐 감자 못 함")
	check(gs.can_free_cook("steam", "potato") != "", "모르는 기술로는 마음대로 요리 못 함")
	gs.energy = 10
	var wd: Dictionary = gs.free_dish("grill", "watermelon")
	check(wd.name == "수박 구이" and wd.recipe == "" and wd.energy > 0, "수박 구이")
	var wres: Dictionary = gs.free_cook("grill", "watermelon")
	check(not wres.is_empty() and gs.energy == 10 + int(wd.energy) and gs.inventory.watermelon == 1, "마음대로 요리는 바로 먹어요")
	gs.energy = gs.food_cap()
	check(gs.can_free_cook("grill", "watermelon") != "", "배부르면 못 먹어요")
	check(gs.can_cook("baked_potato") != "", "숨은 레시피는 찾기 전엔 못 만듦")
	var xp0: int = gs.xp
	var bres: Dictionary = gs.free_cook("grill", "potato")
	check(bres.get("new", false) and gs.discovered.get("baked_potato", false) and gs.inventory.get("baked_potato", 0) == 1 and gs.xp > xp0, "굽기 + 감자 = 통감자구이 발견")
	check(gs.can_cook("baked_potato") == "" and gs.cook("baked_potato"), "찾은 레시피는 목록에서 만들 수 있음")
	gs.inventory["egg"] = 1
	gs.level = 3
	check(gs.skill_scene_pending() == "boil", "새 기술 장면이 기다림")
	gs.skill_mark_seen("boil")
	check(gs.skill_scene_pending() == "", "연구 전에는 찌기 장면 없음")
	gs.coins = 500
	gs.level = 4  # 찌기 연구는 Lv4
	gs.start_research("steam")
	gs._advance(61.0)
	check(gs.skill_scene_pending() == "steam", "찌기 연구를 마치면 장면")
	gs.level = 5  # 달걀찜은 닭장이 열리는 Lv5 부터
	check(gs.cook("free:steam:egg") and gs.discovered.get("steamed_egg", false), "free: 로 요리하면 찜 발견")
	gs.save_game()
	gs.load_game()
	check(gs.discovered.get("baked_potato", false) and gs.skills_seen.get("boil", false) and gs.researched("steam"), "발견한 레시피, 연구가 저장됨")

	# 연구 효과
	gs.level = 20
	gs.research_done = {"grill": true}
	var f0 := Vector2i(7, 7)
	gs.tiles[f0].crop = ""
	gs.tiles[f0].tilled = false
	gs.energy = 50
	gs.till(f0)
	check(gs.energy == 48, "괭이: 에너지 2")
	for id in ["sturdy_hoe", "wide_cannon", "big_basket", "big_homes", "otter_stamina", "rich_fertilizer", "sprinkler"]:
		gs.research_done[id] = true
	gs.tiles[f0].tilled = false
	gs.till(f0)
	check(gs.energy == 47, "튼튼한 괭이: 에너지 1")
	for p in [f0, f0 + Vector2i(1, 0)]:
		gs.tiles[p].moisture = 0.0
	gs.water(f0)
	check(gs.tiles[f0 + Vector2i(1, 0)].moisture > 0.0, "넓은 물대포: 옆 밭도 젖음")
	check(gs.animal_max("chicken") == 4 * gs.building_count("coop") and gs.fertilizer_amount() == 80, "넓은 닭장 연구는 업그레이드만 열고, 좋은 비료")
	check(gs.max_energy() == GameData.BASE_MAX_ENERGY + 19 * GameData.MAX_ENERGY_PER_LEVEL + 30, "해달 체력 단련")
	gs.coins = 500
	check(gs.buy_deco("deco_sprinkler"), "스프링클러 사기")
	var sp := Vector2i(12, 7)
	gs.tiles[sp].obstacle = "deco_sprinkler"
	gs.tiles[sp + Vector2i(1, 1)].ground = "soil"
	gs.tiles[sp + Vector2i(1, 1)].moisture = 0.0
	gs._sprinkler_timer = 0.0
	gs._advance(1.0)
	check(gs.tiles[sp + Vector2i(1, 1)].moisture > 0.0, "스프링클러가 둘레 밭에 물을 줌")
	# 꺼 둔 시간을 한꺼번에 흘려도 스프링클러가 계속 물을 줘요 (코덱스 보고 5번)
	var spt: Dictionary = gs.tiles[sp + Vector2i(1, 1)]
	spt.crop = "corn"
	spt.elapsed = 0.0
	spt.moisture = 0.0
	spt.grown = 0.0
	spt.good = 0.0
	gs.test_weather = "sunny"
	var t_off := Time.get_ticks_msec()
	gs._advance(1200.0)
	gs.test_weather = ""
	check(spt.moisture > 20.0, "꺼 둔 20분 동안 스프링클러가 계속 물을 줌 (수분 %d)" % int(spt.moisture))
	print("  오프라인 20분 계산: %d ms" % (Time.get_ticks_msec() - t_off))
	t_off = Time.get_ticks_msec()
	gs._advance(GameData.MAX_OFFLINE_SECONDS)
	print("  오프라인 7일 계산: %d ms" % (Time.get_ticks_msec() - t_off))
	spt.crop = ""
	check(GameData.LEVEL_XP.size() == 20 and GameData.FIELD_LIMIT.size() == 20 and GameData.STORY.size() == 20, "레벨 20까지")
	for id in GameData.CROP_ORDER:
		check(ResourceLoader.exists("res://assets/art/crop_%s.png" % id) and ResourceLoader.exists("res://assets/art/item_%s.png" % id), "그림 %s" % id)
	for id in GameData.RECIPE_ORDER:
		check(ResourceLoader.exists("res://assets/art/item_%s.png" % id) and GameData.SKILLS.has(GameData.RECIPES[id].skill), "요리 %s" % id)

	legacy_reset(gs)
	gs.set_process(true)

	# 흙길 깔기 / 없애기 (꾸미기 모드)
	gs.reset_game()
	gs.coins = 10
	var start_path := Vector2i(6, 5)
	var no_path := true
	for q in gs.tiles:
		if gs.tiles[q].ground == "path":
			no_path = false
	check(no_path and gs.tiles[start_path].ground == "grass" and gs.tiles[start_path].obstacle == "", "새 게임은 길 없이 시작 (예전 길 자리는 빈 풀밭)")
	gs.tiles[start_path].ground = "path"  # 옛 저장의 길처럼
	gs.start_path_mode("remove")
	check(gs.edit_mode and gs.path_mode == "remove", "길 없애기 시작하면 꾸미기 모드")
	check(gs.paint_path(start_path) and gs.tiles[start_path].ground == "grass" and gs.coins == 10, "있던 길도 없애면 풀밭 (무료)")
	check(not gs.paint_path(Vector2i(7, 7)), "밭은 길 없애기로 안 바뀜")
	for g in gs.GATE_TILES:
		gs.tiles[g].ground = "path"
		check(not gs.can_remove_path(g), "동쪽 숲길은 못 없앰")
	gs.start_path_mode("lay")
	check(gs.paint_path(start_path) and gs.tiles[start_path].ground == "path" and gs.coins == 10 - GameData.PATH_PRICE, "풀밭에 흙길 깔기 (코인 내기)")
	check(not gs.paint_path(start_path), "이미 길인 칸엔 또 안 깔림")
	check(not gs.paint_path(Vector2i(3, 3)), "집 자리엔 안 깔림")
	gs.coins = 0
	var g2 := Vector2i(6, 12)
	gs.tiles[g2].obstacle = ""
	gs.tiles[g2].ground = "grass"
	check(not gs.paint_path(g2) and gs.tiles[g2].ground == "grass", "코인 없으면 못 깔기")
	gs.start_path_mode("lay")
	check(gs.path_mode == "", "같은 버튼 다시 누르면 꺼짐")
	gs.edit_mode = false

	# ----- 이웃과 친해지기 -----
	var ND = preload("res://scripts/npc_data.gd")
	gs.friends = {}
	gs.recent = {}
	check(gs.hearts("turtle") == 0 and gs.can_gift("turtle"), "처음엔 하트 0, 선물 가능")
	var chat1: Array = gs.npc_chat("turtle")
	check(chat1.size() > 0 and gs.friend("turtle").pts == ND.TALK_PTS, "그날 처음 말 걸면 하트 점수 +%d" % ND.TALK_PTS)
	var chat2: Array = gs.npc_chat("turtle")
	check(chat2.size() == 1 and gs.friend("turtle").pts == ND.TALK_PTS, "같은 날 또 말 걸면 짧은 말, 점수 그대로")
	gs.inventory["turnip_soup"] = 1
	var react: Array = gs.give_gift("turtle", "turnip_soup")
	check(react.size() == 1 and str(react[0][1]).find("순무 수프") >= 0 and gs.friend("turtle").pts == ND.TALK_PTS + ND.GIFT_PTS.love, "좋아하는 선물: 이름이 든 반응, 점수 많이")
	gs.inventory["turnip"] = 3
	check(gs.give_gift("turtle", "turnip").is_empty() and gs.inventory.turnip == 3, "선물은 하루 한 번")
	check(gs.gift_taste("raccoon", "turnip") == "dislike" and gs.gift_taste("owl", "blueberry_jam") == "love", "이웃마다 취향이 달라요")
	gs.friend("turtle").pts = 19
	check(gs.heart_event_pending("turtle").is_empty(), "하트 2개 전엔 하트 이야기 없음")
	gs.friend("turtle").pts = 20
	var soup0: int = gs.inventory.get("turnip_soup", 0)
	check(not gs.heart_event_pending("turtle").is_empty(), "하트 2개: 하트 이야기")
	check(gs.heart_event_done("turtle") != "" and gs.inventory.turnip_soup == soup0 + 1 and gs.heart_event_pending("turtle").is_empty(), "하트 이야기 선물 받고 끝")
	gs.friend("owl").pts = 60
	var rcost: int = int(gs.research_info("boil").cost)
	check(gs.research_cost("boil") == int(round(rcost * 0.9)), "박사 하트 6: 연구비 10% 할인")
	gs.friends = {}
	gs.note_recent("harvest", "pumpkin")
	var heard: Array = gs.npc_chat("chef")
	check(str(heard[0][1]).find("호박") >= 0, "최근 처음 거둔 작물 이야기")
	for npc in ND.NPC_ORDER:
		check(ND.HEART_EVENTS[npc].size() == 5 and ND.CHATS[npc].size() >= 8 and ND.AGAIN.has(npc), "%s 대사 다 있음" % npc)
		for k in ["love", "like", "dislike"]:
			for id in ND.NPCS[npc][k + "s"]:
				check(GameData.CROPS.has(id) or GameData.RECIPES.has(id) or GameData.PRODUCTS.has(id), "%s %s: %s 는 있는 물건" % [npc, k, id])
	for r in GameData.TURTLE_REQUESTS:
		check(r.has("after"), "부탁 뒷이야기: " + str(r.needs.keys()))
	# 비버 목수, 다람쥐 꼬마
	var lv_was: int = gs.level
	var ch_was: int = gs.story_chapter
	gs.level = 13
	gs.story_chapter = 12
	gs.tutorial_over = true
	check(gs.beaver_here() == gs.has_building("lab") and gs.beaver_tile() != gs.squirrel_tile(), "비버와 다람쥐가 농장에 와요")
	check(gs.npc_chat("beaver").size() >= 1 and gs.npc_chat("squirrel").size() >= 1, "비버, 다람쥐와 이야기")
	gs.friend("beaver").pts = 60
	check(gs.deco_price("deco_lamp") == int(round(GameData.DECOS.deco_lamp.price * 0.9)), "비버 하트 6: 꾸미기 10% 할인")
	gs.level = lv_was
	gs.story_chapter = ch_was
	for ch in GameData.STORY:
		for line in ch.scene:
			check(GameData.SPEAKER_NAMES.has(str(line[0]).get_slice(":", 0)), "이야기 %d장 말하는 이 %s" % [ch.level, line[0]])
	# 해달 표정: 대사에 붙인 표정은 모두 정해진 것이고, 그림도 있어요
	for face in GameData.OTTER_FACES:
		check(ResourceLoader.exists("res://assets/art/portrait_otter_%s.png" % face), "해달 표정 그림 %s" % face)
	for face_src in ["res://scripts/game_data.gd", "res://scripts/npc_data.gd", "res://scripts/hud.gd"]:
		var face_text := FileAccess.get_file_as_string(face_src)
		var face_rx := RegEx.create_from_string('"otter:([a-z]+)"')
		for face_hit in face_rx.search_all(face_text):
			check(face_hit.get_string(1) in GameData.OTTER_FACES, "해달 표정 이름 %s" % face_hit.get_string(1))

	# 코덱스 보고 4번: 저장이 망가져도 바로 전 저장에서 이어 가요
	gs.reset_game()
	gs.level = 7
	gs.save_game()
	gs.level = 8
	gs.save_game()  # 이제 save.json 은 레벨 8, save.bak.json 은 레벨 7
	check(FileAccess.file_exists(gs.SAVE_BAK_PATH) and not FileAccess.file_exists(gs.SAVE_TMP_PATH), "저장하면 바로 전 저장이 남고 임시 파일은 없음")
	var bf := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	bf.store_string('{"version": 5, "level": 8, "ti')  # 쓰는 도중에 꺼진 것처럼 잘린 파일
	bf.close()
	gs.level = 1
	check(gs.load_game() and gs.level == 7, "save.json 이 망가지면 바로 전 저장(레벨 7)에서 불러옴")
	var bf2 := FileAccess.open(gs.SAVE_BAK_PATH, FileAccess.WRITE)
	bf2.store_string("broken")
	bf2.close()
	var bf3 := FileAccess.open(gs.SAVE_PATH, FileAccess.WRITE)
	bf3.store_string("broken")
	bf3.close()
	check(not gs.load_game() and gs.has_any_save(), "둘 다 망가지면 못 불러옴")
	gs.keep_broken_save()
	var kept := Array(DirAccess.get_files_at("user://")).filter(func(n): return n.begins_with("save.broken_"))
	check(kept.size() >= 1, "망가진 저장은 새 게임 전에 따로 남겨 둠")
	for n in Array(DirAccess.get_files_at("user://")):
		if n.contains(".broken_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + n))
	# ----- 연못 낚시 (2026-12-01) -----
	gs.reset_game()
	gs.tutorial_over = true
	gs.test_weather = "sunny"
	gs.total_seconds = 100.0  # 1년 봄, 낮
	var pond: Vector2i = gs.pond_tile()
	check(gs.tiles[pond].ground == "water" and gs.is_blocked(pond), "연못은 물 칸이고 걸어 들어갈 수 없음")
	gs.level = 2
	gs.act_on_tile(pond)
	check(gs.fishing.phase == "", "Lv2 에는 낚시를 못 함")
	gs.level = 6
	gs.act_on_tile(pond)
	check(gs.fishing.phase == "", "Lv6 에도 낚시는 아직 (농사 먼저, 2026-12-02)")
	gs.level = 7
	gs.act_on_tile(pond)
	check(gs.fishing.phase == "ready" and gs.fishing.tile == pond, "Lv7 부터 연못을 누르면 낚시 시작")
	var now: Array = gs.fish_now()
	check("crucian" in now and "minnow" in now and not "smelt" in now and not "catfish" in now, "봄 낮: 붕어·피라미는 있고 빙어(겨울)·메기(밤)는 없음")
	gs.total_seconds = 600.0  # 밤
	check("catfish" in gs.fish_now() and not "minnow" in gs.fish_now(), "밤에는 메기가 나오고 피라미(낮)는 없음")
	gs.test_weather = "rain"
	var w_rain: float = gs.fish_weight("loach")
	gs.test_weather = "sunny"
	check(w_rain > gs.fish_weight("loach") * 3.0, "비 오는 날 미꾸라지가 훨씬 잘 물어요")
	var rolled := {}
	for i in 200:
		rolled[gs.fish_roll(i / 200.0)] = true
	check(rolled.has("crucian") and rolled.has("catfish") and not rolled.has("minnow") and not rolled.has("smelt"), "고르는 물고기는 지금 사는 것 중에서만")
	gs.energy = 10
	var got: String = gs.fish_cast()
	check(got != "" and gs.energy == 10 - GameData.FISH_COST, "던지면 에너지 -%d" % GameData.FISH_COST)
	gs.energy = 2
	check(gs.fish_cast() == "", "에너지가 모자라면 못 던짐")
	var r: Dictionary = gs.fish_catch("catfish", 50)
	check(r.first and gs.inventory.get("catfish", 0) == 1 and gs.book_has("fish", "catfish") and int(gs.book_entry("fish", "catfish").g) == 50, "낚으면 가방, 도감(가장 큰 크기)")
	r = gs.fish_catch("catfish", 62)
	check(r.record and not r.first and int(gs.book_entry("fish", "catfish").g) == 62, "더 크면 최고 기록")
	gs.fish_catch("shell_bond", 0)
	check(gs.inventory.get("shell_bond", 0) == 0 and gs.book_has("fish", "shell_bond"), "꽝(조개 투자 증서)은 도감에만")
	check("catfish" in gs.market_items(), "낚은 물고기는 공판장 시세에 나와요")
	var coins0: int = gs.coins
	gs.sell("catfish", 1)
	check(gs.coins > coins0 and gs.inventory.get("catfish", 0) == 1, "물고기를 팔 수 있음")
	check(GameData.RECIPES.catfish_stew.needs.has("catfish") and GameState.book_ids("fish").size() == GameData.FISH_ORDER.size(), "물고기 요리와 도감 물고기 탭")
	for id in GameData.FISH_ORDER:
		check(ResourceLoader.exists("res://assets/art/item_%s.png" % id), "%s 그림" % id)
	gs.stop_fishing()
	# ----- 서쪽 바닷가 (2026-12-02) -----
	check(gs.tiles[Vector2i(6, gs.SEA_ROW)].ground == "sea" and gs.tiles[Vector2i(6, 18)].ground == "sand" and gs.tiles[Vector2i(6, gs.SEA_ROW + 1)].ground == "deep_sea", "모래사장, 얕은 바다, 깊은 바다")
	check(not gs.is_blocked(Vector2i(6, 18)) and gs.is_blocked(Vector2i(6, gs.SEA_ROW)), "모래사장은 걸을 수 있고 바다는 못 들어감")
	check(gs.tiles[Vector2i(gs.STREAM_X, 14)].ground == "water" and gs.tiles[Vector2i(3, 10)].ground == "grass" and gs.tiles[Vector2i(gs.STREAM_X, gs.BACK_STREAM_FROM)].ground == "water", "웅덩이 없이 폭포에서 바다까지 일자 개울")
	gs.total_seconds = 100.0
	gs.test_weather = "sunny"
	gs.act_on_tile(Vector2i(6, gs.SEA_ROW))
	check(gs.fishing.phase == "ready" and gs.fishing.where == "sea", "얕은 바다를 누르면 바다 낚시")
	var sea_now: Array = gs.fish_now()
	check("goby" in sea_now and "clam" in sea_now and not "crucian" in sea_now, "바다에선 바다 물고기만 (봄 낮: 망둥어, 바지락)")
	gs.stop_fishing()
	gs.act_on_tile(Vector2i(6, gs.SEA_ROW + 1))
	check(gs.fishing.phase == "", "깊은 바다는 아직 못 나감")
	check(GameData.FISH.eel.where.has("sea") and GameData.FISH.eel.where.has("fresh"), "뱀장어는 양쪽에 살아요")
	# 옛 저장: 바닷가 줄이 없던 지도에 붙여 줘요
	var old_tiles: Dictionary = gs.tiles.duplicate()
	for q in old_tiles:
		if q.y >= gs.LAND_H:
			gs.tiles.erase(q)
		elif q.y == gs.LAND_H - 1 and q.x > 0 and q.x < gs.MAP_W - 1:
			gs.tiles[q].ground = "forest"
	gs._shape_waterside()
	check(gs.tiles.size() == gs.MAP_W * gs.MAP_H and gs.tiles[Vector2i(6, gs.LAND_H - 1)].ground == "sand", "옛 저장에도 바닷가가 생겨요")
	for id in GameData.FISH_ORDER:
		check(ResourceLoader.exists("res://assets/art/item_%s.png" % id), "%s 그림" % id)
	# ----- 체험 퀘스트: 첫 낚시 (2026-12-03 사용자) -----
	gs.reset_game()
	gs.tutorial_over = true
	gs.intro_seen = true
	gs.test_weather = "sunny"
	gs.total_seconds = 100.0
	gs.level = 2
	gs.xp = GameData.LEVEL_XP[1]
	gs.story_chapter = 1  # 1장(할아버지 말 걸기·돌보기 안내)은 다른 점검에서
	check(gs.current_tip().id == "fertilizer", "Lv2: 비료 안내")
	gs.xp = GameData.LEVEL_XP[5]  # Lv6, 연구소 안내는 남겨 둔 채
	gs.level = 6
	gs.trials_check()
	check(not gs.trials.has("fishing") and gs.trials.has("coop") and gs.trials.has("barn"), "Lv6 에는 닭장·축사 체험은 있고 첫 낚시 체험은 없음")
	var tip6: Dictionary = gs.current_tip()
	check(tip6.id != "fertilizer" and int(tip6.level) >= 3, "남겨 둔 Lv2 안내보다 뒤에 열린 안내가 먼저: " + str(tip6.id))
	gs.add_xp(GameData.LEVEL_XP[6] - gs.xp)
	check(gs.level == 7 and gs.trials.fishing.new and gs.trial_step("fishing") == "go", "Lv7 이 되면 할 일에 첫 낚시 체험 + 새 알림")
	check(gs.daily_alert(), "새 체험이 생기면 할 일 버튼에 빨간 점")
	gs.trial_later("fishing")
	check(not gs.trials.fishing.new and "fishing" in gs.trials_open(), "'나중에'는 알림만 닫고 퀘스트는 남음")
	gs.trial_go("fishing")
	var th: Dictionary = gs.current_tip()
	check(th.get("target", "") == "pond" and gs.tip_target() == gs.pond_tile() and str(th.text).contains("낚싯대"), "'해 보기': 할아버지가 개울을 가리킴")
	gs.act_on_tile(gs.pond_tile())
	check(gs.trial_step("fishing") == "cast", "개울에 가면 '찌 던지기' 단계")
	gs.energy = 50
	gs.fish_cast()
	check(gs.trial_step("fishing") == "catch" and gs.energy == 50 - GameData.FISH_COST, "던지기만으로는 끝나지 않음 (물고기를 잡아야)")
	gs.fish_free_cast = true  # 놓쳤을 때 낚시 창이 켜 줘요
	gs.fish_cast()
	check(gs.energy == 50 - GameData.FISH_COST and not gs.fish_free_cast, "첫 체험 중 놓치면 다시 던질 때 에너지를 안 씀")
	gs.fish_catch("shell_bond", 0)
	check(gs.trial_step("fishing") == "catch" and gs.book_has("fish", "shell_bond"), "조개 투자 증서는 도감에만, 첫 물고기 목표는 남음")
	gs.fish_catch("crucian", 20)
	check(gs.trial_step("fishing") == "book" and gs.current_tip().get("target", "") == "book", "물고기를 잡으면 '도감 보기' 단계, 도감 버튼을 가리킴")
	gs.tip_mark(gs.current_tip().id)
	check(gs.help_goal == "" and gs.trial_step("fishing") == "book", "'알겠어요'를 눌러도 체험은 끝나지 않음")
	gs.save_game()
	gs.load_game()
	check(gs.trial_step("fishing") == "book" and gs.trials.fishing.step == 3, "체험 진행이 저장됨")
	var coins_t: int = gs.coins
	gs.trial_event("fishing", "book")
	check(gs.trials.fishing.done and not "fishing" in gs.trials_open() and gs.coins == coins_t + int(GameData.trial_info("fishing").reward.coins), "도감에서 기록을 보면 체험 완료 + 보상")
	check(gs.trial_done_text != "", "완료하면 할아버지 마무리 말")
	# 이미 낚아 본 옛 저장은 도감 보기만 남아요
	gs.trials = {}
	gs.trials_check()
	check(gs.trial_step("fishing") == "book", "먼저 해 본 행동은 완료로 인정 (낚아 봤으면 도감 보기만)")
	# ----- 체험 퀘스트: 닭장, 축사, 판매, 스프링클러, 쟁기 소, 도감 (2026-12-03 사용자) -----
	gs.reset_game()
	gs.tutorial_over = true
	gs.intro_seen = true
	gs.coins = 99999
	gs.energy = 100
	gs.add_xp(GameData.LEVEL_XP[9])  # Lv10
	for id in ["lab", "market", "coop", "barn", "fishing", "sprinkler", "ox"]:
		check(gs.trials.has(id) and gs.trials[id].new, "Lv10: 체험 있음 " + id)
	check(not gs.trials.has("book"), "도감 칸이 없으면 '첫 도감 등록' 체험은 아직")
	for home in ["coop", "barn"]:
		gs.start_placing_building(home)
		gs.place_building(gs.building_spot(home))
		check(gs.trial_step(home) == "buy", home + ": 지으면 데려오기 단계")
		var kind := "chicken" if home == "coop" else "cow"
		gs.buy_animal(kind)
		check(gs.trial_step(home) == "feed", home + ": 데려오면 먹이 단계")
		gs.feed_animals(home)
		check(gs.trial_step(home) == "collect", home + ": 먹이 주면 받기 단계")
		gs.quest_event("egg" if home == "coop" else "milk")
		check(gs.trials[home].done, home + ": 달걀/우유를 받으면 완료")
	gs.start_placing_building("market")
	gs.place_building(gs.building_spot("market"))
	gs.inventory["turnip"] = 1
	gs.sell("turnip", 1)
	check(gs.trials.market.done, "공판장에서 작물 하나 팔면 '첫 판매' 완료")
	gs.research_now = {"id": "sprinkler", "left": 0.0}
	gs._finish_research()
	check(gs.trial_step("sprinkler") == "place", "스프링클러 연구가 끝나면 놓기 단계")
	gs.help_goal = "trial:sprinkler"
	check(gs.current_tip().get("shop_tab", "") == "deco", "스프링클러 놓기: 상점 꾸미기 칸을 열어 줌")
	gs.help_goal = ""
	var spk := Vector2i(-1, -1)
	for q in gs.tiles:
		if gs.can_place_field(q) and not q in gs.keep_clear_tiles():
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nb = gs.tiles.get(q + dd)
				if nb != null and nb.ground == "soil" and nb.obstacle == "":
					spk = q
		if spk.x >= 0:
			break
	gs.inventory["deco_sprinkler"] = 1
	gs.placing_deco = "deco_sprinkler"
	check(spk.x >= 0 and gs.place_deco(spk) and gs.trial_step("sprinkler") == "watch", "밭 옆에 놓으면 물 보기 단계")
	for ts in gs._sprinkled_soil():
		ts.crop = "turnip"
		ts.moisture = 0.0
	gs._sprinkler_timer = 0.0
	gs._run_sprinklers(1.0, gs._sprinkled_soil())
	check(gs.trials.sprinkler.done, "스프링클러가 작물 밭에 물을 주면 완료")
	gs.research_now = {"id": "ox", "left": 0.0}
	gs._finish_research()
	gs.buy_ox()
	check(gs.trial_step("ox") == "till", "쟁기 소를 데려오면 밭 가는 것 보기 단계")
	for q in gs.tiles:
		var tq = gs.tiles[q]
		if tq.ground == "soil" and tq.crop == "" and tq.obstacle == "":
			tq.tilled = false
			gs.ox_till(q)
			break
	check(gs.trials.ox.done, "소가 밭을 한 칸 갈면 완료")
	gs.book_add("crop", "turnip")
	check(gs.trials.has("book") and gs.trial_step("book") == "open", "처음 도감에 칸이 채워지면 '첫 도감 등록' 체험")
	gs.trial_event("book", "open")
	check(gs.trials.book.done, "도감에서 칸을 보면 완료")
	# 옛 저장: 이미 다 해 봤으면 조용히 끝
	var cc: int = gs.coins
	gs.trials = {}
	gs.trials_check()
	check(gs.trials.coop.done and gs.trials.ox.done and gs.trials.sprinkler.done and gs.coins == cc, "옛 저장: 이미 해 본 체험은 보상 없이 조용히 완료")
	# ----- 농사 깊이: 돌려짓기, 거대 작물, 품평회 (2026-12-02) -----
	gs.reset_game()
	gs.tutorial_over = true
	gs.level = 5
	gs.energy = 999
	gs.coins = 1000
	var gq := Vector2i(-1, -1)
	for q in gs.tiles:
		var okq := true
		for o in gs.GIANT_OFFS:
			var tq = gs.tiles.get(q + o)
			if tq == null or tq.ground != "grass" or tq.obstacle != "":
				okq = false
		if okq:
			gq = q
			break
	check(gq.x >= 0, "2x2 빈 풀밭 찾기")
	for o in gs.GIANT_OFFS:
		var tg: Dictionary = gs.tiles[gq + o]
		tg.ground = "soil"
		tg.tilled = true
		tg.nutrient = 100
	# 거대 작물
	for o in gs.GIANT_OFFS:
		var tg: Dictionary = gs.tiles[gq + o]
		tg.tilled = true
		tg.nutrient = 100
		tg.crop = "turnip"
		tg.elapsed = GameData.CROPS.turnip.grow_seconds
		tg.grown = 100.0
		tg.good = 100.0
		tg.gchk = false
	check(gs.giant_candidate(gq), "상 등급 순무 네 칸은 거대 작물 후보")
	gs._roll_giants(0.99)
	check(int(gs.tiles[gq].giant) == 0 and gs.tiles[gq].gchk, "운이 없으면 안 합쳐지고, 다시 굴리지 않음")
	for o in gs.GIANT_OFFS:
		gs.tiles[gq + o].gchk = false
	gs._roll_giants(0.0)
	check(int(gs.tiles[gq].giant) == 1 and int(gs.tiles[gq + Vector2i(1, 1)].giant) == 4 and gs.giant_anchor(gq + Vector2i(1, 1)) == gq, "거대 순무가 됨")
	var tn0: int = gs.inventory.get("turnip", 0)
	var xp_g0: int = gs.xp
	gs.harvest(gq + Vector2i(1, 0))
	check(gs.inventory.get("turnip", 0) == tn0 + GameData.GIANT_YIELD and gs.grade_counts("turnip")[2] >= GameData.GIANT_YIELD and int(gs.giants.get("turnip", 0)) == 1, "거대 순무 수확: 상 등급 10개 + 거대 순무")
	check(gs.xp == xp_g0 + GameData.CROPS.turnip.xp * 4, "거대 작물 경험치는 네 칸 합친 값")
	check(gs.GIANT_OFFS.all(func(o): return gs.tiles[gq + o].crop == "" and int(gs.tiles[gq + o].giant) == 0), "네 칸이 모두 비워짐")
	# 품평회: 축제 달로 시간 맞추기
	var fest_day := -1
	for dd in 400:
		var md := gs.month_day_of(dd)
		if md.x % 3 == 1:
			fest_day = dd
			break
	gs.total_seconds = fest_day * GameData.SECONDS_PER_DAY + 1.0
	check(gs.festival_season() != "", "축제 달")
	gs.inventory["potato"] = 1
	gs.grades["potato"] = [0, 1, 0]
	var cc0: int = gs.coins
	check(gs.contest_entry_rank("potato", false) == 1 and gs.contest_enter("potato") and gs.contest_best == 1 and gs.coins == cc0 + 80, "중 등급 감자: 동상")
	check(not gs.contest_enter("turnip") or gs.contest_best == 2, "상 등급 순무: 은상")
	var cc1: int = gs.coins
	check(gs.contest_enter("turnip", true) and gs.contest_best == 3 and gs.coins == cc1 + 500 and not gs.giants.has("turnip"), "거대 순무: 금상")
	check(not gs.contest_enter("turnip"), "금상을 받으면 더 못 냄")
	# 해금 늦추기
	check(GameData.BUILDING_INFO.coop.level == 5 and GameData.BUILDING_INFO.barn.level == 6 and GameData.FISH_LEVEL == 7, "닭장 Lv5, 축사 Lv6, 낚시 Lv7")
	# 플레이 평가 고침 (2026-12-03): 밭 다시 놓기, 비 온 날 안내, 부엌 전 간식
	gs.reset_game()
	gs.tutorial_over = true
	var fp := Vector2i(-1, -1)
	for p in gs.tiles:
		if gs.can_place_field(p):
			fp = p
			break
	gs.inventory["field"] = 1
	check(gs.place_field(fp) and int(gs.tiles[fp].nutrient) == 100, "새 밭은 영양분 100")
	gs.tiles[fp].nutrient = 60
	gs.pick_up_field(fp)
	var fp2 := Vector2i(-1, -1)
	for p in gs.tiles:
		if p != fp and gs.can_place_field(p):
			fp2 = p
			break
	check(gs.place_field(fp2) and int(gs.tiles[fp2].nutrient) == 60, "거뒀다 다시 놓은 밭은 영양분 그대로 (60)")
	gs.tiles[fp2].nutrient = 40
	gs.pick_up_field(fp2)
	gs.save_game()
	gs.load_game()
	check(gs.bag_field_soil == [40], "가방 속 밭 영양분은 저장돼요")
	check(gs.place_field(fp) and int(gs.tiles[fp].nutrient) == 40, "같은 자리에 다시 놓아도 영양분 그대로")
	gs.reset_game()
	gs.tutorial_done = {"plant": true}
	var rp := Vector2i(-1, -1)
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil":
			rp = p
			break
	gs.tiles[rp].crop = "turnip"
	gs.tiles[rp].moisture = 50.0
	check(gs.tutorial_step().get("id", "") == "harvest" and gs.tutorial_done.get("water_by_rain", false), "비로 물 주기를 건너뛰면 할아버지가 비 이야기를 해요")
	check(NpcData.TUTORIAL_TALK.has("harvest_rain"), "비 온 날 대사 있음")
	gs.reset_game()
	gs.tutorial_over = true
	gs.energy = 0
	check(not gs.try_spend(4) and gs.snack_given and gs.snack_pending and gs.inventory.get(GameData.SNACK_ITEM, 0) == GameData.SNACK_COUNT, "부엌 전 에너지가 바닥나면 할아버지 간식")
	gs.snack_pending = false
	check(not gs.try_spend(4) and gs.inventory.get(GameData.SNACK_ITEM, 0) == GameData.SNACK_COUNT and not gs.snack_pending, "간식은 한 번만")
	gs.eat(GameData.SNACK_ITEM)
	check(gs.energy == GameData.RECIPES[GameData.SNACK_ITEM].energy or gs.energy > 0, "간식을 먹으면 에너지가 차요")
	gs.reset_game()
	gs.save_game()

	print("FAILS: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
