extends Node
## 도감 점검: 수확·요리·동물 등록, 저장/불러오기, 옛 저장 채우기, 보물 상자
## 실행: godot --headless --path . res://tests/book_test.tscn

const GameData = preload("res://scripts/game_data.gd")
var fails := 0
var found := []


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
	gs.book_found.connect(func(tab, id): found.append("%s:%s" % [tab, id]))
	check(gs.book_total() == 0, "새 게임 도감은 비어 있음")
	check(gs.book_ids("crop").size() == GameData.CROP_ORDER.size() and gs.book_ids("animal").size() == 15, "탭별 칸 수")
	# 수확
	var p: Vector2i = Vector2i(-999, -999)
	for k in gs.tiles:
		if gs.tiles[k].ground == "soil":
			p = k
			break
	var t: Dictionary = gs.tiles[p]
	t.crop = "turnip"
	t.elapsed = 9999.0
	t.grown = 100.0
	t.good = 100.0
	gs.energy = 100
	gs.harvest(p)
	check(gs.book_has("crop", "turnip") and "crop:turnip" in found, "처음 수확하면 등록 + 알림")
	check(int(gs.book_entry("crop", "turnip").g) == gs.last_harvest_grade, "가장 좋은 등급 기록")
	# 요리 (바로 되는 구운 순무)
	gs.inventory["turnip"] = 5
	gs.level = maxi(gs.level, 3)  # 부엌과 굽기는 Lv3 (2026-12-03)
	gs.research_done["grill"] = true
	gs.cook("roast_turnip")
	check(gs.book_has("dish", "roast_turnip"), "요리를 만들면 등록")
	# 이웃, 동물
	gs.turtle_met = true
	gs.book_sync(false)
	check(gs.book_has("npc", "turtle") and "npc:turtle" in found, "거북 할아버지 첫인사 뒤 등록")
	gs.animals.append(gs.new_animal("chicken", [], "golden"))
	gs.book_sync(false)
	check(gs.book_has("animal", "chicken:golden"), "황금 닭이 오면 등록")
	# 저장/불러오기
	gs.save_game()
	var before: int = gs.book_total()
	gs.load_game()
	check(gs.book_total() == before and gs.book_has("animal", "chicken:golden"), "저장/불러오기 그대로")
	# 옛 저장: book 없이 firsts/cooked/동물/소 만 있는 저장
	var data = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	data.erase("book")
	data.erase("book_claimed")
	data["firsts"] = {"turnip": true, "pumpkin": true, "rare_choco": true}
	data["cooked"] = {"roast_turnip": true, "kimchi": true}
	data["grades"] = {"pumpkin": [0, 1, 2]}
	data["inventory"]["pumpkin"] = 3
	data["ox_owned"] = true
	data["ox_breed"] = "strong"
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	found.clear()
	gs.load_game()
	check(gs.book_has("crop", "pumpkin") and int(gs.book_entry("crop", "pumpkin").g) == 2, "옛 저장: 호박 + 상 등급 채움")
	check(gs.book_has("dish", "kimchi") and gs.book_has("animal", "cow:choco"), "옛 저장: 김치, 초코 젖소 채움")
	check(gs.book_has("animal", "ox:basic") and gs.book_has("animal", "ox:strong"), "옛 저장: 쟁기 소 두 품종 채움")
	check(found.is_empty(), "옛 저장 채우기는 조용히 (알림 없음)")
	# 보물 상자
	var c0: int = gs.coins
	for id in gs.book_ids("crop").slice(0, 7):
		gs.book_add("crop", id, 1, 1, true)
	check(gs.book_can_claim("crop") and gs.book_alert(), "작물 7칸이면 첫 상자")
	check(gs.book_claim("crop") and gs.coins == c0 + 150 and not gs.book_claim("crop"), "상자는 한 번만, 150 코인")
	print("FAILS: %d" % fails)
	get_tree().quit()
