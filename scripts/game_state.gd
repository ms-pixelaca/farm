extends Node
## 게임 전체 상태(시간, 에너지, 경험치, 밭, 가방)를 들고 있는 "두뇌"예요.
## project.godot 에서 자동 로드(Autoload)로 등록돼 있어서 어디서든 GameState 로 부를 수 있어요.

signal message(text: String)
signal tile_event(tile: Vector2i, kind: String, text: String)  # 효과용: clear/plant/water/harvest
signal leveled_up(level: int, unlock_text: String)
signal day_changed(day: int)  # 하루가 지나면 (날씨, 계절 알림용)
signal open_tile_menu(tile: Vector2i)
signal item_gained(tile: Vector2i, item: String, count: int)  # 가방에 들어온 물건 (화면에서 가방으로 날아가요)
signal free_cooked(result: Dictionary)  # 마음대로 요리가 끝났을 때 (화면에 결과 카드)
signal open_animal(id: int)  # 동물 하나를 누르면 그 동물 창
signal book_found(tab: String, id: String)  # 도감에 처음 등록됐을 때 (화면에 "도감에 새로 등록!")
signal giant_made(anchor: Vector2i)  # 거대 작물이 생겼을 때
signal animal_born(id: int)  # 교배로 아기가 태어났을 때 (희귀종이면 화면에서 크게 축하)
signal open_place(kind: String)  # "kitchen"(야외 부엌), "market"(공판장), "turtle"(거북 할아버지와 대화) 창 열기  # 빈 밭이나 자라는 작물을 누르면 선택지/상태 창을 열어요

const GameData = preload("res://scripts/game_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
const SAVE_PATH := "user://save.json"
const SAVE_TMP_PATH := "user://save.tmp.json"  # 다 쓴 뒤 save.json 으로 바꿔 끼워요
const SAVE_BAK_PATH := "user://save.bak.json"  # 바로 전 저장 (save.json 이 망가지면 이걸 읽어요)
const SAVE_VERSION := 5  # 지도가 바뀌면 숫자를 올려서 옛 저장을 무시
const AUTOSAVE_SECONDS := 10.0

const MAP_W := 30
const FARM_W := 18          # 0~17 이 처음 농장, 18~ 은 확장 땅 (구름에 덮여 있음)
const EXPAND_LEVEL: int = GameData.EXPAND_LEVEL  # 이 레벨이 되면 확장 땅이 열려요 (game_data.gd 해금표)
const GATE_TILES := [Vector2i(17, 8), Vector2i(17, 9), Vector2i(17, 7), Vector2i(17, 10)]  # 확장 땅으로 가는 숲길 (4칸 넓이. 첫 칸으로 열렸는지 봐요)
const TREE_PUSH_COST := 100   # 숲길 옆 큰 나무를 거북 할아버지가 트랙터로 밀어 주는 데 드는 에너지 (2026-12-02 사용자: 100)
const TREE_PUSH_XP := 8
const TREE_PUSH_TIME := 3.6   # 트랙터 장면 길이 (초)
const MAP_H := 23           # 0~17 은 땅, 17~19 서쪽 모래사장, 20 얕은 바다, 21~ 깊은 바다 (2026-12-02 사용자: 서쪽엔 바다)
const LAND_H := 18          # 예전 지도 세로 칸 수 (바닷가를 붙이기 전). 17 줄은 예전엔 숲 테두리였고 이제 모래사장
const BEACH_ROWS := [17, 18, 19]
const SEA_ROW := 20         # 얕은 바다: 낚시할 수 있어요
const STREAM_X := 1         # 연못에서 바다로 흐르는 개울 (서쪽 끝 한 줄)
const STREAM_FROM := 10
# 집 뒤 계곡 (2026-12-02 사용자): 연못(2x2 웅덩이)은 없애고, 뒤편 숲의 폭포에서 바다까지 개울이 일자로 쭉 흘러요
const BACK_STREAM_FROM := 4   # 개울: STREAM_X 줄의 4칸부터 바다까지 (폭포 바로 앞에서 시작)
const WATERFALL_TILE := Vector2i(0, 4)  # 개울 왼쪽 위 숲 (사용자가 동그라미로 고른 자리). 물이 개울 첫 칸으로 떨어져요
# 예전에 물이던 칸 (옛 저장에서 풀밭/숲으로 되돌려요): 2x2 연못, 잠깐 있던 집 뒤 꺾인 개울과 폭포 자리
const OLD_WET_TILES := [Vector2i(2, 9), Vector2i(3, 9), Vector2i(2, 10), Vector2i(3, 10),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(6, 0),
		Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]
const HOUSE_RECT := Rect2i(2, 2, 3, 3)
const FIELD_RECT := Rect2i(7, 7, 3, 2)  # 처음 주는 밭 6칸
const PLAYER_START := Vector2i(5, 5)
const KITCHEN_TILE := Vector2i(3, 6)   # 집 앞 야외 부엌(화덕)
const MARKET_TILE := Vector2i(7, 11)   # 공판장 추천 자리 (2x2칸: 7~8, 11~12). 예전 (4,10) 은 연못을 가렸어요 (2026-12-02)
const TURTLE_HOME := Vector2i(5, 12)   # 거북 할아버지가 처음 서 있는 곳 (여기서 돌아다녀요)

var total_seconds := 0.0   # 세상 시계(초): 기준 시각(GameData.WORLD_EPOCH_UNIX)부터 흐른 현실 시간. 모든 플레이어가 같아요
var farm_start_day := 0    # 이 농장을 시작한 날 (세상 시계 기준 날짜). "몇 년차"를 셀 때 써요
var time_offset := 0.0     # 테스트용 배속으로 앞당긴 시간(초). 내 기기 저장에만 남고(앱을 다시 켜도 이어져요), 출시판(DEV_SPEED_ENABLED=false)에서는 늘 0
var energy := GameData.BASE_MAX_ENERGY
var energy_timer := 0.0
var xp := 0
var level := 1
var inventory := {}        # 예: {"turnip": 3, "field": 1, "fertilizer": 2}
var coins := GameData.START_COINS
var placing_field := false # 가방의 밭을 풀밭에 놓는 중
var opened_building := ""     # 마지막으로 누른 건물 id (저장 안 함)
var test_weather := ""        # 자동 점검에서만: 날씨를 고정해요
var giants := {}             # 거대 작물 {작물: 개수} (품평회에 내요)
var contest_best := 0        # 이번 축제 품평회에서 받은 가장 높은 상 (0 없음, 1 동, 2 은, 3 금)
var grades := {}             # 작물 등급별 개수: {작물: [하, 중, 상]}. grade_counts() 로 읽어요
var last_harvest_grade := 1
var fert_from := 0             # 방금 비료 주기 전 영양분 (막대가 차오르는 효과용, 저장 안 함)
var brush := ""             # 한 번에 여러 칸: 고른 행동 ("plant:turnip", "water", "till", "fertilize"). 밭을 누르거나 쭉 끌면 해달이 차례로 해요
var seed_preview := ""      # 씨앗 정보 카드를 보는 중인 작물 (뿌릴 수 있는 밭을 반짝여요, 저장 안 해요)
var placing_deco := ""      # 가방의 꾸미기 물건을 풀밭에 놓는 중 ("deco_fence" 등)
var moving_deco := Vector2i(-1, -1)  # 꾸미기에서 고른 장식이 있는 칸
var path_mode := ""         # 꾸미기: "lay" 흙길 깔기, "remove" 길 없애기 (누르거나 쭉 끌어요)
var edit_mode := false       # 꾸미기: 건물을 눌러서 옮기거나 방향을 바꿔요
var moving_building := ""    # 꾸미기에서 고른 건물 ("kitchen", "market", "coop", "barn")
var placing_building := ""   # 상점에서 고른 건물을 지을 풀밭을 고르는 중 (코인은 지을 때 내요)
var placing_at := Vector2i(-1, -1)  # 지을 건물 미리보기 자리 (2x2 맨 위 칸). 끌어서 옮기고 '여기에 짓기'
var build_by_shop := true    # 새 방식: 건물은 상점에서 사서 지어요. 옛 저장은 false (레벨이 되면 저절로 생기던 방식 그대로)
var owl_met := false         # 연구소에서 부엉이 박사와 첫인사를 했는지
var building_flip := {}      # 건물별 좌우 반전 (true 면 왼쪽을 봐요)
var animals := []            # [{"id", "kind", "name", "gender" "f"|"m", "personality", "breed", "genes", "parents", "gen", "state": "hungry"|"growing"|"ready"|"baby", "left": 초, "rest": 교배 뒤 쉬는 초}]
var breeding := []           # 교배 중: [{"kind", "mom", "dad", "left": 초}]
var ox_breed := "basic"      # 농장에 있는 쟁기 소 품종 (GameData.OX_BREEDS)
var next_animal_id := 1      # 새 동물에게 줄 번호 (이름이 같아도 번호로 구별해요)
var _bpos := {}              # 건물 위치 (칸) 기억
var turtle_tile := TURTLE_HOME  # 거북 할아버지가 지금 있는 칸 (turtle.gd 가 알려 줘요)
var turtle_met := false    # 거북 할아버지와 처음 인사했는지
var turtle_request := 0    # 몇 번째 부탁인지
var friends := {}           # 이웃과 친한 정도 {"turtle": {"pts": 0, "talk": 날짜, "gift": 날짜, "scene": 본 하트 이야기 수, "heard": 들은 소식}}
var tutorial_talked := {}   # 처음 안내에서 대화를 나눈 단계 {"plant": true}
var chef_met := false       # 펠 셰프와 인사했는지
var snack_given := false    # 부엌이 생기기 전 에너지가 처음 바닥났을 때 할아버지 간식을 받았는지
var snack_pending := false  # 방금 간식을 받았어요 (hud 가 할아버지 대화를 보여 주고 끄요, 저장 안 함)
var recent := {}            # 해달이 최근에 한 일 {"kind": "harvest", "item": "pumpkin", "day": 12} (이웃이 이야기해요)
var firsts := {}            # 처음 거둔 작물 {"pumpkin": true}
var request_after := {"idx": -1, "day": -1}  # 마지막으로 들어준 부탁 (다음 날 뒷이야기)
var cooking := {"recipe": "", "left": 0.0}  # 화덕에서 끓는 요리. left 0 이 되면 꺼낼 수 있어요
var cooking2 := {"recipe": "", "left": 0.0}  # 두 번째 화덕 (부엌 업그레이드 '화덕 하나 더')
var building_upgrades := {}  # 건물 업그레이드 단계 {"kitchen": 1, "coop": 2} (GameData.UPGRADES)
var bought_fields := 0       # Lv20 부터 코인으로 더 산 밭 칸 수 (한도가 그만큼 늘어요)
var bag_field_soil: Array = [] # 거둬서 가방에 넣은 밭의 영양분 (다시 놓으면 그대로 돌아와요. 밭을 옮겨 영양분을 채우는 꼼수 막기)
var time_scale := 1.0      # 테스트용 배속 (설정의 1~64배, F9 는 60배). 저장하지 않아서 다시 켜면 1배
var tiles := {}            # Vector2i -> 칸 정보 Dictionary
var intro_seen := false    # 처음 이야기 소개를 봤는지
var tutorial_done := {}    # 끝낸 안내 단계 {"plant": true, ...}
var tutorial_over := false # 안내를 다 마쳤거나 건너뛰었는지
const STORY_ORDER := 2     # 이야기 순서 판 (2: 숲 너머를 Lv10 으로 옮긴 순서, 2026-12-03)
var story_chapter := 0     # 지금 이야기 장 (GameData.STORY 의 번호). 끝까지 가면 STORY.size()
var story_seen := false    # 지금 장의 장면을 봤는지 (봐야 목표를 세기 시작해요)
var story_called := false  # 1장: 거북 할아버지에게 말을 걸었는지 (걸어야 1장이 시작돼요, 2026-12-08 사용자)
var story_have := 0        # 지금 장 목표를 얼마나 했는지
var story_step := 0        # 지금 장의 작은 단계 (1장: 심기 → 장애물 치우기 → 수확)
var skills_seen := {}       # 연구를 마치고 장면을 봤는지 {"steam": true}
var research_done := {}  # 마친 연구 (요리 기술 포함). 굽기도 Lv3 에 연구소에서 배워요 (2026-12-03 사용자)
var research_now := {"id": "", "left": 0.0}  # 연구소에서 지금 하는 연구
var _sprinkler_timer := 0.0
var cooked := {}            # 한 번이라도 만들어 본 요리 {"turnip_soup": true} (처음 만드는 요리는 5분)
var book := {}              # 도감 {"crop": {"pumpkin": {"n": 거둔 수, "g": 가장 좋은 등급, "new": 아직 안 봤는지}}, "dish": {...}, "animal": {"chicken:golden": ...}, "npc": {...}}
var book_claimed := {}      # 도감 탭별로 받은 보물 상자 수 {"crop": 1}
var book_free := {}         # 맛본 엉뚱한 자유 요리 {"steam:watermelon": true}
var _book_timer := 0.0
var discovered := {}        # 마음대로 요리로 찾은 숨은 레시피 {"steamed_egg": true}
var festival_id := ""      # 점수를 모으고 있는 축제 ("<년>-<월>"). 새 축제가 열리면 점수가 처음부터
var festival_points := 0
var festival_claimed := 0  # 받은 보상 단계 수
var raccoon_visit := -1    # 너구리가 몇 번째로 온 건지 (바뀌면 살 수 있는 개수가 다시 채워져요)
var raccoon_sold := {}     # 이번에 너구리에게서 산 개수 {"energy_candy": 1}
var raccoon_bought := 0    # 이번에 너구리가 사 간 찾는 물건 개수
var tips_done := {}        # 끝낸 새 기능 안내 {"coop": true, ...}
var tips_shown := {}       # 안내가 열린 순번 {id: n} (나중에 열린 안내가 먼저 나와요)
var trials := {}           # 체험 퀘스트 {"fishing": {"step": 0, "done": false, "new": true}} (GameData.TRIALS)
var trial_done_who := "turtle"
var trial_done_text := ""  # 방금 끝낸 체험 퀘스트의 할아버지 마무리 말 (hud 가 보여 주고 비워요)
var fish_free_cast := false # 첫 낚시 체험 중 놓치면 다음 한 번은 에너지 없이 던져요 (저장 안 함)
var tours_seen := {}       # 본 상황 안내 {"shop": true, ...} (GameData.CONTEXT_TOURS)
var help_goal := ""        # 할 일 창에서 '어떻게?'를 누른 목표 (할아버지가 방법을 알려 줘요, 저장 안 함)
var last_built := ""       # 방금 지은 건물 (꾸미기 안내에서 이름을 불러요, 저장 안 함)
var quest_date := ""       # 하루 퀘스트를 만든 현실 날짜 "2026-11-28"
var quests := []           # [{"id": "harvest", "need": 5, "have": 0, "claimed": false}]
var quest_bonus_claimed := false
var attend_count := 0      # 출석 보상을 받은 날 수 (모두 합쳐서)
var attend_date := ""      # 마지막으로 출석 보상을 받은 현실 날짜
var today_override := ""   # 시험용: 비어 있지 않으면 이 날짜를 오늘로 써요

var _last_tick_unix := 0.0
var _autosave_timer := 0.0


func _ready() -> void:
	if not load_game():
		if has_any_save():
			keep_broken_save()  # 망가진 저장은 지우지 않고 따로 남겨요
		new_game()
		_last_tick_unix = Time.get_unix_time_from_system()


func _process(_delta: float) -> void:
	_update_tree_push(_delta)
	_book_timer += _delta
	if _book_timer >= 1.0:
		_book_timer = 0.0
		book_sync(false)
	# 현실 시계를 기준으로 시간을 흘려요. 앱이 잠깐 멈췄다 돌아와도(폰 백그라운드) 그만큼 흘러요.
	var now := Time.get_unix_time_from_system()
	var gap: float = maxf(0.0, now - _last_tick_unix)
	var real_dt: float = minf(gap, GameData.MAX_OFFLINE_SECONDS)  # 작물, 에너지는 최대 7일치만 흘러요
	_last_tick_unix = now
	if real_dt > 5.0:
		_advance(real_dt, world_seconds(), true)  # 꺼둔/멈춘 시간은 빨리 감기 배율을 곱하지 않아요
		if gap >= 60.0:
			message.emit("자리를 비운 동안 %d일이 지났어요" % int(gap / GameData.SECONDS_PER_DAY))
	else:
		var k := time_scale if GameData.DEV_SPEED_ENABLED else 1.0
		var step := real_dt * k
		time_offset += step - real_dt  # 배속은 내 기기의 시계만 앞당겨요 (테스트용, 저장 안 함)
		_advance(step, world_seconds())

	refresh_daily()
	_autosave_timer += real_dt
	if _autosave_timer >= AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


# ---------------- 시간 ----------------

func world_seconds() -> float:
	## 지금 세상 시계 (모든 플레이어가 같아요)
	return maxf(0.0, Time.get_unix_time_from_system() - GameData.WORLD_EPOCH_UNIX + time_offset)


func _advance(seconds: float, clock := -1.0, away := false) -> void:
	## seconds 만큼 작물, 에너지, 요리를 흘려요. clock 을 주면 세상 시계를 그 값으로 맞춰요.
	## away = 앱을 꺼 뒀거나 멈췄던 시간 (배속 중 한 프레임이 길어진 것과 구분해요)
	var day_before := day_index()
	if clock >= 0.0:
		total_seconds = clock
	else:
		total_seconds += seconds
	if day_index() != day_before:
		day_changed.emit(day_index())

	# 에너지 자동 충전
	var max_e := max_energy()
	if energy >= max_e:
		energy_timer = 0.0
	else:
		energy_timer += seconds
		var per := energy_regen_seconds()
		var gained := int(energy_timer / per)
		if gained > 0:
			energy = min(max_e, energy + gained)
			energy_timer -= gained * per

	if cooking.recipe != "":
		var was: float = cooking.left
		cooking.left = max(0.0, cooking.left - seconds)
		if was > 0.0 and cooking.left <= 0.0:
			Sfx.play("cook_done")  # 띵! 다 익었어요

	if cooking2.recipe != "":
		var was2: float = cooking2.left
		cooking2.left = max(0.0, cooking2.left - seconds)
		if was2 > 0.0 and cooking2.left <= 0.0:
			Sfx.play("cook_done")

	if research_now.id != "":
		research_now.left = maxf(0.0, research_now.left - seconds)
		if research_now.left <= 0.0:
			_finish_research()

	for a in animals:
		if a.state == "growing":
			a.left -= seconds
			if a.left <= 0.0:
				a.state = "ready"
				a.left = 0.0
		elif a.state == "baby":
			a.left -= seconds
			if a.left <= 0.0:
				a.state = "hungry"  # 다 컸어요. 이제 먹이를 주면 달걀/우유를 만들어요
				a.left = 0.0
		if float(a.get("rest", 0.0)) > 0.0:
			a.rest = maxf(0.0, float(a.rest) - seconds)
	_advance_breeding(seconds)

	# 앱을 꺼 둔 사이(긴 시간)에는 소가 굳은 밭을 전부 갈아 둬요
	# (64배속이면 한 프레임도 10초가 넘을 수 있어서, 진짜 자리를 비운 때만)
	if away and seconds >= 10.0:
		ox_catch_up()

	# 작물 성장: 정해진 시간이면 꼭 다 자라요. 온도, 흙 수분, 영양분이 좋았던 비율로 등급이 정해져요.
	# 날짜가 바뀌면 날씨와 기온도 바뀌니까 (오래 꺼 둔 뒤에도) 하루씩 잘라서 흘려요.
	# [임시 결정] 다 자란 작물은 시들지 않고 수확할 때까지 기다려요.
	_grow_fields(total_seconds - seconds, seconds, not away)
	_pest_trial_bug()
	if _ripened:
		_ripened = false
		_roll_giants()


var _ripened := false  # 이번에 다 자란 작물이 있나요 (거대 작물 확인용)


func _grow_fields(start: float, seconds: float, live := true) -> void:
	## 오래 꺼 뒀다 켜도 빨리 끝나게 (2026-12-01): 하루(현실 1분)보다 잘게 자르지 않고,
	## 스프링클러가 닿는 밭은 처음에 한 번만 찾아 둬요. 하루에 마르는 양(5 안팎)이
	## 스프링클러가 다시 물을 주는 여유(10)보다 작아서, 하루 단위로 물을 줘도 결과가 같아요.
	var clock := start
	var left := seconds
	var chunk_min := maxf(2.0, seconds / 3000.0)  # 아주 오래 꺼 뒀어도 너무 잘게 자르지 않게
	var soil := tiles.values().filter(func(t): return t.ground == "soil")  # 밭만 (풀밭까지 매번 돌면 느려요)
	var sprinkled := _sprinkled_soil()
	var growing := soil.filter(func(t): return t.crop != "" and not is_ready(t))
	var ripe_list := soil.filter(func(t): return t.crop != "" and is_ready(t))  # 다 익은 뒤 지난 시간 (제철 최상, 너무 익음)
	var speed := 1.0 if tutorial_over else GameData.TUTORIAL_GROW_SPEED
	var care_on := tutorial_over  # 목마름·잡초는 처음 안내가 끝난 뒤부터
	while left > 0.0:
		var d := int(clock / GameData.SECONDS_PER_DAY)
		var to_next := (d + 1) * GameData.SECONDS_PER_DAY - clock
		var step := minf(left, maxf(minf(chunk_min, to_next), 0.01))
		var temp := temperature_of_day(d)
		var rate := moisture_rate(d) / GameData.SECONDS_PER_DAY  # 1초에 바뀌는 수분
		var pest_on := pests_open()
		var pest_mult := pest_chance_mult(d) if pest_on else 0.0
		_run_sprinklers(step, sprinkled)  # 꺼 둔 동안에도 조각마다 스프링클러가 물을 줘요
		var dm := rate * step
		for t in soil:
			t.moisture = clampf(t.moisture + dm, 0.0, 100.0)
		for t in ripe_list:
			t.ripe = float(t.get("ripe", 0.0)) + step
		var done := false
		for t in growing:
			var grow: float = GameData.CROPS[t.crop].grow_seconds
			if t.elapsed >= grow:
				done = true
				continue
			t.elapsed = minf(grow, t.elapsed + step * speed)
			if t.elapsed >= grow:
				_ripened = true
				t.ripe = 0.0
				t.thirst = 0.0
				ripe_list.append(t)
			elif care_on:
				_grow_care(t, step, grow, live)
			t.grown = float(t.get("grown", 0.0)) + step
			if condition_good(t, temp):
				t.good = float(t.get("good", 0.0)) + step
			if pest_on:
				_grow_pest(t, step, pest_mult)
		if done:
			growing = growing.filter(func(t): return t.crop != "" and not is_ready(t))
		clock += step
		left -= step


func day_index() -> int:
	return int(total_seconds / GameData.SECONDS_PER_DAY)


func date_info() -> Dictionary:
	var d := day_index()
	var day_of_year := d % 360
	var month := (GameData.START_MONTH - 1 + day_of_year / GameData.DAYS_PER_MONTH) % 12 + 1
	var start_offset := (GameData.START_MONTH - 1) * GameData.DAYS_PER_MONTH
	return {
		"year": 1 + (d + start_offset) / 360,
		"month": month,
		"day": day_of_year % GameData.DAYS_PER_MONTH + 1,
		"season": GameData.season_of_month(month),
		"farm_year": 1 + maxi(0, d - farm_start_day) / 360,  # 내 농장 몇 년차
	}


func in_season(crop_id: String) -> bool:
	## 이번 달에 이 작물을 심을 수 있나요?
	return date_info().month in GameData.crop_months(crop_id)


func current_season() -> String:
	return date_info().season


func month_day_of(d: int) -> Vector2i:
	## 세상 날짜 d 가 몇 월 며칠인지 (x = 월, y = 일)
	var start_offset := (GameData.START_MONTH - 1) * GameData.DAYS_PER_MONTH
	var doy := (d + start_offset) % 360
	return Vector2i(doy / GameData.DAYS_PER_MONTH + 1, doy % GameData.DAYS_PER_MONTH + 1)


func is_monsoon_day(d: int) -> bool:
	## 장마 기간인가요? (6월 하순 ~ 7월 하순)
	var md := month_day_of(d)
	var k := md.x * 100 + md.y
	var a: Array = GameData.MONSOON
	return k >= a[0][0] * 100 + a[0][1] and k <= a[1][0] * 100 + a[1][1]


func is_monsoon() -> bool:
	return is_monsoon_day(day_index())


func weather_of_day(d: int) -> String:
	## 그날의 날씨. 같은 날은 언제 봐도 같은 날씨예요 (날짜로 정해져요)
	if test_weather != "":
		return test_weather  # 자동 점검용
	var rng := RandomNumberGenerator.new()
	rng.seed = d * 7919 + 2026
	var r := rng.randf()
	var season := GameData.season_of_month(month_day_of(d).x)
	var ch: Array = GameData.WEATHER_CHANCE[season]
	if is_monsoon_day(d):
		ch = [GameData.MONSOON_RAIN_CHANCE, 0.2]
	if r < ch[0]:
		if season == "winter":
			return "snow"
		if level <= GameData.EARLY_DRY_LEVEL and not is_monsoon_day(d) and rng.randf() >= GameData.EARLY_RAIN_KEEP:
			return "cloudy"  # 초반(Lv.1~4)엔 비가 덜 와요 (장마는 그대로): 물 주는 재미. 같은 날 같은 씨앗이라 늘 같게 정해져요
		return "rain"
	if r < ch[0] + ch[1]:
		return "cloudy"
	return "sunny"


func current_weather() -> String:
	return weather_of_day(day_index())


func temperature_of_day(d: int) -> int:
	## 그날의 기온: 달마다 다르고, 날마다 ±3도, 맑으면 조금 덥고 비/눈이면 조금 서늘해요
	var rng := RandomNumberGenerator.new()
	rng.seed = d * 104729 + 77
	var t: int = GameData.MONTH_TEMP[month_day_of(d).x - 1] + rng.randi_range(-3, 3)
	match weather_of_day(d):
		"sunny":
			t += 2
		"rain", "snow":
			t -= 2
	return t


func temperature() -> int:
	return temperature_of_day(day_index())


func moisture_rate(d: int) -> float:
	## 그날 흙 수분이 하루 동안 바뀌는 양 (+ 젖음, - 마름)
	var w := weather_of_day(d)
	if w == "rain":
		return GameData.MONSOON_RAIN_PER_DAY if is_monsoon_day(d) else GameData.RAIN_PER_DAY
	if w == "snow":
		return GameData.SNOW_PER_DAY
	var dry: float = GameData.DRY_PER_DAY_BASE + maxf(0.0, temperature_of_day(d)) * GameData.DRY_PER_DAY_TEMP
	return -dry * (1.25 if w == "sunny" else 0.75)


func water_type(crop_id: String) -> Array:
	## [좋아하는 수분 최소, 최대, 너무 젖었을 때 속도, 이름]
	return GameData.WATER_TYPES[GameData.CROPS[crop_id].water]


func temp_state(crop_id: String, temp := 999) -> String:
	## "ok", "cold", "hot" (온실 연구를 하면 늘 ok)
	if temp == 999:
		temp = temperature()
	var r: Array = GameData.CROPS[crop_id].temp
	if researched("greenhouse") or (temp >= r[0] and temp <= r[1]):
		return "ok"
	return "cold" if temp < r[0] else "hot"


func temp_ok(crop_id: String, temp := 999) -> bool:
	return temp_state(crop_id, temp) == "ok"


func moisture_state(t: Dictionary) -> String:
	## "dry0" (바싹 마름, 멈춤), "dry", "ok", "wet" (과습)
	if t.moisture <= 0.0:
		return "dry0"
	if t.crop == "":
		return "dry" if t.moisture < 20.0 else ("wet" if t.moisture > 90.0 else "ok")
	var w := water_type(t.crop)
	if t.moisture < w[0]:
		return "dry"
	if t.moisture > w[1]:
		return "wet"
	return "ok"


func condition_good(t: Dictionary, temp := 999) -> bool:
	## 온도, 물, 영양분이 모두 좋은가요? (등급을 셀 때 써요)
	return temp_ok(t.crop, temp) and moisture_state(t) == "ok" and t.nutrient >= GameData.NUTRIENT_GOOD \
			and float(t.get("thirst", 0.0)) <= GameData.CARE_GRACE and float(t.get("weed", 0.0)) <= GameData.CARE_GRACE


func growth_speed(t: Dictionary, _temp := 999) -> float:
	## 작물은 조건과 상관없이 정해진 시간이면 꼭 다 자라요 (사용자 결정 2026-11-30).
	## 온도, 물, 영양분을 잘 챙기면 등급(상/중/하)이 좋아지고, 못 챙기면 하 등급이 돼요.
	if t.crop != "" and not tutorial_over:
		return GameData.TUTORIAL_GROW_SPEED  # 처음 안내 중: 요리를 배우는 동안 순무가 다 자라게
	return 1.0


func good_ratio(t: Dictionary) -> float:
	## 심은 뒤 지금까지 온도·물·영양분이 다 좋았던 비율 (0~1)
	var g: float = float(t.get("grown", 0.0))
	return 1.0 if g <= 0.0 else clampf(float(t.get("good", 0.0)) / g, 0.0, 1.0)


# ---------------- 손으로 돌보기 (2026-12-04 사용자: 목마름, 잡초, 제철 최상) ----------------

func thirst_line(crop_id: String) -> float:
	## 이 아래로 마르면 목말라해요. 물 한 번(+40)에 너무 젖지 않게 좋아하는 범위 안에서 정해요
	var w := water_type(crop_id)
	return maxf(float(w[0]), minf(GameData.THIRST_LINE, float(w[1]) - GameData.WATER_ADD))


func is_thirsty(t) -> bool:
	return t != null and tutorial_over and t.ground == "soil" and t.crop != "" and not is_ready(t) \
			and int(t.get("giant", 0)) == 0 and t.moisture < thirst_line(t.crop)


func has_weed(t) -> bool:
	return t != null and t.ground == "soil" and t.crop != "" and not is_ready(t) and float(t.get("weed", 0.0)) > 0.0


func _grow_care(t: Dictionary, step: float, grow: float, live: bool) -> void:
	## 자라는 동안: 목마른 시간과 잡초가 난 시간을 세요. 잡초는 켜 둔 동안에만, 한 작물에 한 번 올라와요
	if is_thirsty(t):
		t.thirst = float(t.get("thirst", 0.0)) + step
	else:
		t.thirst = 0.0
	var w := float(t.get("weed", 0.0))
	if w > 0.0:
		t.weed = w + step
	elif w == 0.0 and live:
		var prog: float = t.elapsed / grow
		if prog >= 0.2 and prog <= 0.9:
			var chance := 1.0 - pow(1.0 - GameData.WEED_CHANCE, step / (grow * 0.7))
			if randf() < chance:
				t.weed = 0.01


func pull_weed(p: Vector2i) -> void:
	var t = tiles.get(p)
	if not has_weed(t):
		return
	if not try_spend(GameData.WEED_COST):
		return
	var quick := float(t.weed) <= GameData.CARE_GRACE
	t.weed = -1.0  # 이번 작물은 끝
	tile_event.emit(p, "clear", ("잡초 쏙! +%d XP" if quick else "+%d XP") % GameData.WEED_XP)
	add_xp(GameData.WEED_XP)


func peak_seconds(crop_id: String) -> float:
	return clampf(float(GameData.CROPS[crop_id].grow_seconds) * GameData.PEAK_RATIO, GameData.PEAK_MIN, GameData.PEAK_MAX)


func ripe_state(t) -> String:
	## 다 익은 작물: "peak" 제철 최상(반짝), "over" 너무 익음, "ripe" 그냥 다 익음, "" 아직
	if t == null or t.crop == "" or not is_ready(t) or int(t.get("giant", 0)) > 0:
		return ""
	var r := float(t.get("ripe", 0.0))
	if r < peak_seconds(t.crop):
		return "peak"
	if r >= GameData.OVERRIPE_SECONDS:
		return "over"
	return "ripe"


func final_grade(t: Dictionary) -> int:
	## 거둘 때 등급: 키운 등급에 제철 최상 +1, 너무 익음 -1
	var g := harvest_grade(t)
	match ripe_state(t):
		"peak":
			g = mini(2, g + 1)
		"over":
			g = maxi(0, g - 1)
	return g


func water_need(t: Dictionary) -> bool:
	## 물이 필요한 칸인가요? (한 번에 물 주기 붓, 스프링클러, 넓은 물대포는 이런 칸만 줘요)
	if t.crop != "" and is_ready(t):
		return false
	if t.crop == "":
		return t.moisture < 30.0
	var w := water_type(t.crop)
	return t.moisture < maxf(float(w[0]) + 10.0, thirst_line(t.crop)) and t.moisture + GameData.WATER_ADD <= float(w[1])


func time_left(t: Dictionary) -> float:
	## 다 자랄 때까지 남은 현실 시간(초)
	if t.crop == "":
		return 0.0
	return (GameData.CROPS[t.crop].grow_seconds - t.elapsed) / growth_speed(t)


# ---------------- 에너지, 경험치 ----------------

func max_energy() -> int:
	return GameData.BASE_MAX_ENERGY + (level - 1) * GameData.MAX_ENERGY_PER_LEVEL + (30 if researched("otter_stamina") else 0)


func energy_regen_seconds() -> float:
	## 에너지 1 이 차는 데 걸리는 현실 시간(초). 최대치가 클수록 빨라서 늘 약 60분이면 꽉 차요
	return GameData.ENERGY_FULL_SECONDS / float(max_energy())


func food_cap() -> int:
	## 음식으로 채울 수 있는 한도. 최대 에너지를 넘어 1.5배까지 (큰일 하기 전에 든든히 먹어 둬요)
	return int(max_energy() * GameData.FOOD_OVERFILL)


func try_spend(cost: int) -> bool:
	if energy < cost:
		Sfx.play("nope")
		if _give_snack():
			return false
		message.emit("에너지가 부족해요 (%d 필요). 요리를 하거나 조금 쉬어요." % cost)
		return false
	energy -= cost
	return true


func _give_snack() -> bool:
	## 부엌이 생기기 전(요리를 못 할 때) 에너지가 처음 바닥나면 거북 할아버지가 구운 순무를 나눠 줘요 (한 번만)
	## (플레이 평가 2026-12-03: 에너지가 모자란데 요리는 Lv3 에야 열려서 기다리는 수밖에 없었어요)
	if snack_given or not tutorial_over or has_building("kitchen"):
		return false
	snack_given = true
	snack_pending = true
	inventory[GameData.SNACK_ITEM] = inventory.get(GameData.SNACK_ITEM, 0) + GameData.SNACK_COUNT
	message.emit("에너지가 바닥났어요! 거북 할아버지가 %s %d개를 줬어요" % [GameData.RECIPES[GameData.SNACK_ITEM].name, GameData.SNACK_COUNT])
	save_game()
	return true


func add_xp(amount: int) -> void:
	xp += amount
	while level < GameData.MAX_LEVEL and xp >= GameData.LEVEL_XP[level]:
		level += 1
		energy = maxi(energy, max_energy())  # 레벨업 보상 (음식으로 넘치게 채운 건 그대로): 에너지 가득 + 최대치 증가 + 코인
		coins += level * GameData.LEVELUP_COINS
		var list: Array = GameData.level_unlocks(level)
		list.pop_back()  # 최대 에너지는 레벨업 창이 따로 보여 줘요
		var unlock := "새로 열림: " + ", ".join(list)
		if not build_by_shop:
			_unlock_buildings()
		note_recent("level", "")
		leveled_up.emit(level, unlock)
	trials_check()


func xp_progress() -> Vector2:
	## x = 이번 레벨에서 모은 경험치, y = 다음 레벨까지 필요한 양. 최고 레벨이면 y = 0
	if level >= GameData.MAX_LEVEL:
		return Vector2(1, 0)
	var start: int = GameData.LEVEL_XP[level - 1]
	return Vector2(xp - start, GameData.LEVEL_XP[level] - start)


# ---------------- 밭과 행동 ----------------

func get_tile(p: Vector2i):
	return tiles.get(p)


func can_swim(p: Vector2i) -> bool:
	## 해달은 개울과 얕은 바다에서 헤엄칠 수 있어요 (2026-12-02 사용자). 깊은 바다는 아직 못 가요
	var t = tiles.get(p)
	return t != null and t.ground in ["water", "sea"] and t.obstacle == ""


func is_blocked(p: Vector2i) -> bool:
	var t = tiles.get(p)
	if t == null:
		return true
	return t.ground in ["forest", "water", "sea", "deep_sea", "house", "locked"] or GameData.is_bld(t.ground) or t.obstacle != ""


func npc_can_stand(p: Vector2i, strict: bool) -> bool:
	## 거북 할아버지 같은 이웃이 설 수 있는 칸: 건물·숲·물·장애물·밭이 아니고 아직 안 열린 땅도 아닌 곳.
	## strict 이면 밭 바로 옆 칸도 피해요 (몸이 밭을 가려서 밭 대신 이웃이 눌리지 않게)
	var t = tiles.get(p)
	if t == null or is_blocked(p) or t.ground == "soil":
		return false
	if strict:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var n = tiles.get(p + Vector2i(dx, dy))
				if n != null and n.ground == "soil":
					return false
	return true


func tile_hidden(p: Vector2i) -> bool:
	## 이 칸에 서면 바로 앞(화면 아래쪽)의 건물이나 집 그림에 몸이 가려지는지
	for dx in 3:
		for dy in 3:
			if dx + dy == 0 or dx + dy > 3:
				continue
			var n = tiles.get(p + Vector2i(dx, dy))
			if n != null and (GameData.is_bld(n.ground) or n.ground == "house"):
				return true
	return false


func is_ready(t: Dictionary) -> bool:
	return t.crop != "" and t.elapsed >= GameData.CROPS[t.crop].grow_seconds


func act_on_tile(p: Vector2i) -> void:
	## 칸을 누르면 상황에 맞는 행동을 해요: 장애물은 치우기, 다 자란 작물은 수확, 그 밖의 밭은 선택지 열기
	var t = tiles.get(p)
	if t == null:
		return
	if t.ground == "kitchen":
		if cooking_ready():
			collect_cooking()
		else:
			open_place.emit("kitchen")
		return
	if GameData.bkind(t.ground) in ["market", "coop", "barn", "lab"]:
		opened_building = t.ground  # "barn#2" 처럼 몇 번째 건물인지 (닭장/축사 창에서 그 건물 동물을 먼저 보여 줘요)
		open_place.emit(GameData.bkind(t.ground))
		return
	if t.ground in ["water", "sea"]:
		start_fishing(p)
		return
	if t.ground == "deep_sea":
		message.emit("깊은 바다일세. 배가 생기면 언젠가 나가 볼 수 있을 걸세. 지금은 얕은 바닷가에서 낚시해 보게")
		return
	if t.ground == "locked":
		message.emit("구름 너머 새 땅은 이야기 '%s' 를 시작하면 열려요 (Lv.%d 부터)" % [GameData.STORY[expand_chapter()].title, EXPAND_LEVEL])
		return
	if is_deco(t):
		message.emit("%s 는 '꾸미기'에서 옮기거나 가방에 넣을 수 있어요" % GameData.item_name(t.obstacle))
		return
	if t.obstacle != "":
		var ob: Dictionary = GameData.OBSTACLES[t.obstacle]
		if try_spend(ob.cost):
			message.emit("%s 치움 (에너지 -%d)" % [ob.name, ob.cost])
			t.obstacle = ""
			tile_event.emit(p, "clear", "+%d XP" % ob.xp)
			tutorial_mark("clear")
			quest_event("clear")
			add_xp(ob.xp)
		return
	if t.ground != "soil":
		return
	if has_bug(t):
		shoo_bug(p)
		return
	if has_weed(t):
		pull_weed(p)
		return
	if is_ready(t):
		harvest(p)
	else:
		# 빈 밭은 선택지(씨 뿌리기, 밭 갈기...), 자라는 작물은 상태 창을 열어요
		open_tile_menu.emit(p)


# ---------------- 연못 낚시 ----------------
# 연못을 누르면 해달이 연못가로 걸어가 낚시 창(hud 의 fishing.gd)을 열어요.
# 던질 때 에너지를 내고, 무는 물고기는 그때 정해요 (계절, 낮/밤, 비). 낚으면 가방, 도감, 경험치.

var fishing := {"tile": Vector2i(-1, -1), "phase": "", "t": 0.0, "where": "fresh"}  # 낚시 중인 연못 칸과 단계 ("" 안 함, ready, wait, bite, reel, got, miss). 농장 그림이 찌를 그려요 (저장 안 함)


func fishing_open() -> bool:
	return level >= GameData.FISH_LEVEL


func start_fishing(p: Vector2i) -> void:
	if not fishing_open():
		Sfx.play("nope")
		message.emit("Lv.%d 이 되면 거북 할아버지가 낚싯대를 줘요" % GameData.FISH_LEVEL)
		return
	fishing = {"tile": p, "phase": "ready", "t": 0.0, "where": "sea" if tiles[p].ground == "sea" else "fresh"}
	trial_event("fishing", "go")
	open_place.emit("fish")


func stop_fishing() -> void:
	fishing = {"tile": Vector2i(-1, -1), "phase": "", "t": 0.0, "where": "fresh"}


func fish_time() -> String:
	## 지금이 물고기에게 낮인지 밤인지 (노을부터 새벽까지 밤)
	return "night" if fposmod(total_seconds, 720.0) >= 480.0 else "day"


func fish_ok_now(id: String) -> bool:
	var f: Dictionary = GameData.FISH[id]
	if not str(fishing.get("where", "fresh")) in f.get("where", ["fresh"]):
		return false  # 개울·연못은 민물고기, 바다는 바다 물고기
	if not current_season() in f.seasons:
		return false
	return f.time == "any" or f.time == fish_time()


func fish_weight(id: String) -> float:
	if not fish_ok_now(id):
		return 0.0
	var f: Dictionary = GameData.FISH[id]
	var w := float(f.w)
	if f.has("rain"):
		w *= float(f.rain) if current_weather() == "rain" else 1.0
	if f.get("junk", false) and fishing.get("where", "fresh") == "sea":
		w *= 2.0  # 증서는 바다에서 더 자주 떠밀려 와요
	return w


func fish_now() -> Array:
	## 지금 연못에서 낚일 수 있는 것 (꽝은 빼고)
	var out := []
	for id in GameData.FISH_ORDER:
		if not GameData.FISH[id].get("junk", false) and fish_weight(id) > 0.0:
			out.append(id)
	return out


func fish_roll(r: float) -> String:
	## r (0~1) 로 무는 물고기를 골라요
	var total := 0.0
	for id in GameData.FISH_ORDER:
		total += fish_weight(id)
	var x := r * total
	for id in GameData.FISH_ORDER:
		x -= fish_weight(id)
		if x < 0.0 and fish_weight(id) > 0.0:
			return id
	return "crucian"


func fish_cast() -> String:
	## 찌를 던져요: 에너지를 내고 무는 물고기를 정해요. 에너지가 없으면 ""
	if fish_free_cast:
		fish_free_cast = false  # 첫 낚시 체험: 놓친 뒤 한 번은 에너지 없이
	elif not try_spend(GameData.FISH_COST):
		return ""
	trial_event("fishing", "cast")  # 던지기만으로는 체험이 끝나지 않아요 (물고기를 잡고 도감까지)
	Sfx.play("water", -4.0)
	return fish_roll(randf())


func fish_size(id: String, skill: float) -> int:
	## 크기 cm. skill 0~1: 초록 칸 한가운데에 맞힐수록 큰 놈이 잡혀요
	var sz: Array = GameData.FISH[id].size
	var k := clampf(randf() * 0.6 + skill * 0.4, 0.0, 1.0)
	return int(round(lerpf(float(sz[0]), float(sz[1]), k)))


func fish_catch(id: String, size_cm: int) -> Dictionary:
	## 낚았어요. {"first": 처음인지, "record": 가장 큰 기록인지}
	var f: Dictionary = GameData.FISH[id]
	var e := book_entry("fish", id)
	var first := e.is_empty()
	var record := not first and size_cm > int(e.get("g", 0))
	book_add("fish", id, 1, size_cm)
	if not f.get("junk", false):
		inventory[id] = inventory.get(id, 0) + 1
		item_gained.emit(fishing.tile, id, 1)
	add_xp(int(f.xp))
	quest_event("fish")
	if first and not f.get("junk", false):
		note_recent("fish", id)
	if not f.get("junk", false):
		fish_free_cast = false
		trial_event("fishing", "catch")  # 조개 투자 증서는 도감에만, 첫 물고기 목표는 남아요
	Sfx.play("coin" if f.get("junk", false) else "harvest")
	save_game()
	return {"first": first, "record": record}


func pond_tile() -> Vector2i:
	## 민물 낚시 안내가 가리키는 개울 칸 (예전 연못 자리 옆)
	return Vector2i(STREAM_X, 9)


func sea_tile() -> Vector2i:
	## 모래사장 가운데 앞 얕은 바다 (안내 화살표, 테스트)
	return Vector2i(6, SEA_ROW)


func needs_menu(p: Vector2i) -> bool:
	## 이 칸을 누르면 걸어가지 않고 바로 선택지/상태 창을 여나요?
	var t = tiles.get(p)
	return t != null and t.ground == "soil" and t.obstacle == "" and not is_ready(t) and not has_bug(t) and not has_weed(t)


func brush_ok(p: Vector2i, action: String) -> bool:
	## 한 번에 여러 칸: 이 칸에 이 행동을 할 수 있나요? (안 되는 칸은 건너뛰어요)
	var t = tiles.get(p)
	if t == null or t.ground != "soil" or t.obstacle != "":
		return false
	if action.begins_with("plant:"):
		return t.crop == ""
	match action:
		"water":
			return water_need(t)
		"till":
			return t.crop == "" and not t.tilled
		"fertilize":
			return t.nutrient < 100 and inventory.get("fertilizer", 0) > 0
		"harvest":
			return t.crop != "" and is_ready(t)
		"weed":
			return has_weed(t)
	return false


func brush_name(action: String) -> String:
	if action.begins_with("plant:"):
		return "%s 심기" % GameData.CROPS[action.substr(6)].name
	return {"water": "물 주기", "till": "밭 갈기", "fertilize": "비료 주기", "harvest": "수확", "weed": "잡초 뽑기"}.get(action, "")


func do_action(p: Vector2i, action: String) -> void:
	## 선택지에서 고른 행동. action: "" (알아서), "till", "water", "fertilize", "pickup", "plant:<작물>"
	if action == "":
		act_on_tile(p)
	elif action == "till":
		till(p)
	elif action == "water":
		water(p)
	elif action == "fertilize":
		fertilize(p)
	elif action == "pickup":
		pick_up_field(p)
	elif action == "push_tree":
		push_tree(p)
	elif action == "shoo":
		shoo_bug(p)
	elif action == "weed":
		pull_weed(p)
	elif action.begins_with("plant:"):
		var tt = tiles.get(p)
		if tt != null and tt.ground == "soil" and tt.crop == "" and not tt.tilled and brush != "":
			till(p)  # 한 번에 심기: 굳은 밭은 갈고 바로 심어요
		plant(p, action.substr(6))
	elif action == "harvest":
		var th = tiles.get(p)
		if th != null and th.ground == "soil" and is_ready(th):
			harvest(p)


# ---------------- 병해충 (2026-12-03 사용자: 가볍게) ----------------
# 자라는 작물에 가끔 벌레가 붙어요 (bug > 0: 붙은 지 몇 초, -1: 이번 작물은 이미 쫓음).
# 작물은 안 죽고, 오래 두면 bug_harm 이 켜져서 수확 등급이 한 칸 내려가요.

func pests_open() -> bool:
	return level >= GameData.PEST_LEVEL and tutorial_over


func pest_chance_mult(d: int) -> float:
	## 그날 벌레가 붙는 배율: 비 온 날과 그다음 날 2배, 무당벌레 연구 0.5배
	var m := 1.0
	if weather_of_day(d) == "rain" or weather_of_day(d - 1) == "rain":
		m *= GameData.PEST_RAIN_MULT
	if researched("ladybug"):
		m *= GameData.PEST_LADYBUG_MULT
	return m


func has_bug(t) -> bool:
	return t != null and t.ground == "soil" and t.crop != "" and float(t.get("bug", 0.0)) > 0.0


func _grow_pest(t: Dictionary, step: float, mult: float) -> void:
	var b := float(t.get("bug", 0.0))
	if b < 0.0:
		return  # 이번 작물은 이미 한 번 쫓았어요
	if b > 0.0:
		t.bug = b + step
		if t.bug >= GameData.PEST_HARM_SECONDS:
			t.bug_harm = true
		return
	if int(t.get("giant", 0)) > 0:
		return
	var chance := 1.0 - pow(1.0 - GameData.PEST_CHANCE_PER_HOUR, step / 3600.0)
	if randf() < chance * mult:
		t.bug = 0.01


func shoo_bug(p: Vector2i) -> void:
	var t = tiles.get(p)
	if not has_bug(t):
		return
	if not try_spend(GameData.PEST_COST):
		return
	t.bug = -1.0
	Sfx.play("click")
	message.emit("벌레를 쫓았어요!" if not t.get("bug_harm", false) else "벌레를 쫓았어요. 너무 오래 둬서 이번 수확은 한 등급 떨어져요")
	tile_event.emit(p, "clear", "+%d XP" % GameData.PEST_XP)
	trial_event("pest", "shoo")
	add_xp(GameData.PEST_XP)


func _pest_trial_bug() -> void:
	## 벌레 쫓기 체험 중인데 벌레가 없으면 자라는 작물 하나에 붙여요 (기다리지 않게)
	if trial_step("pest") != "shoo":
		return
	if _find_tile(func(t): return has_bug(t)).x >= 0:
		return
	var p := _find_tile(func(t): return t.ground == "soil" and t.crop != "" and not is_ready(t) and int(t.get("giant", 0)) == 0, true)
	if p.x >= 0:
		tiles[p].bug = 0.01


func harvest(p: Vector2i) -> void:
	var t: Dictionary = tiles[p]
	var crop: Dictionary = GameData.CROPS[t.crop]
	if int(t.get("giant", 0)) > 0:
		_harvest_giant(p)
		return
	if not try_spend(harvest_cost()):
		return
	var cid: String = t.crop
	var before: int = inventory.get(cid, 0)
	var base_grade := harvest_grade(t)
	var rs := ripe_state(t)
	var grade := final_grade(t)
	grade_counts(cid)  # 등급 수를 가방과 맞춰 두고
	inventory[cid] = before + 1
	grades[cid][grade] += 1
	if not firsts.get(cid, false):
		firsts[cid] = true
		if cid != "turnip":
			note_recent("harvest", cid)
	if researched("lucky_harvest") and randf() < 0.25:
		inventory[cid] += 1
		message.emit("풍년! %s 하나 더" % crop.name)
	var gain_xp: int = int(round(crop.xp * 1.1)) if hearts("squirrel") >= 6 else int(crop.xp)  # 다람쥐 꼬마 하트 6: 조수
	var note := ""
	if rs == "peak":
		if base_grade >= 2:
			gain_xp = int(round(gain_xp * GameData.PEAK_XP_MULT))
			note = " · 제철 최상! 경험치 더"
		else:
			note = " · 제철 최상! 한 등급 올라갔어요"
	elif rs == "over":
		note = " · 너무 익어서 한 등급 내려갔어요"
	message.emit("%s 수확! %s 등급 (+%d 경험치)%s" % [crop.name, GameData.GRADE_NAMES[grade], gain_xp, note])
	last_harvest_grade = grade
	t.crop = ""
	t.weed = 0.0
	t.thirst = 0.0
	t.ripe = 0.0
	t.elapsed = 0.0
	t.grown = 0.0
	t.good = 0.0
	t.bug = 0.0
	t.bug_harm = false
	t.tilled = false  # 수확하면 흙이 굳어서 다시 갈아야 해요
	t.nutrient = max(0, t.nutrient - crop.nutrient_use)
	_after_harvest(t, cid)
	tile_event.emit(p, "harvest", "+%d XP" % gain_xp)
	item_gained.emit(p, cid, inventory[cid] - before)
	tutorial_mark("harvest")
	var got: int = maxi(1, inventory[cid] - before)  # 풍년 보너스로 더 받은 것도 수확 개수에 쳐요
	quest_event("harvest", got)
	quest_event("harvest_" + cid, got)
	book_add("crop", cid, got, grade)
	add_xp(gain_xp)


func _after_harvest(t: Dictionary, cid: String) -> void:
	## 거둔 뒤: 거대 작물 표시를 지워요 (last/streak/rot 칸은 저장 모양 때문에 남겨 둬요. 돌려짓기는 2026-12-03 사용자가 뺌)
	t.last = cid
	t.giant = 0
	t.gchk = false


# ---------------- 거대 작물 ----------------
# 같은 작물 2x2 네 칸이 모두 다 자라고 상 등급이면, 가끔 하나로 합쳐져요 (한 번만 굴려요)

const GIANT_OFFS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]


func giant_anchor(p: Vector2i) -> Vector2i:
	var t = tiles.get(p)
	if t == null or int(t.get("giant", 0)) <= 0:
		return Vector2i(-9999, -9999)
	return p - GIANT_OFFS[int(t.giant) - 1]


func giant_candidate(a: Vector2i) -> bool:
	## a 를 맨 위 칸으로 하는 네 칸이 거대 작물이 될 수 있나요?
	var t0 = tiles.get(a)
	if t0 == null or t0.ground != "soil" or t0.crop == "":
		return false
	for o in GIANT_OFFS:
		var t = tiles.get(a + o)
		if t == null or t.ground != "soil" or t.crop != t0.crop or not is_ready(t) or int(t.get("giant", 0)) > 0 or harvest_grade(t) < 2:
			return false
	return true


func _roll_giants(roll := -1.0) -> void:
	if level < GameData.GIANT_LEVEL or not tutorial_over:
		return
	for p in tiles.keys():
		var t: Dictionary = tiles[p]
		if t.ground != "soil" or t.crop == "" or t.get("gchk", false) or not is_ready(t):
			continue
		t.gchk = true
		for o in GIANT_OFFS:
			var a: Vector2i = p - o
			if not giant_candidate(a):
				continue
			for o2 in GIANT_OFFS:
				tiles[a + o2].gchk = true
			if (randf() if roll < 0.0 else roll) < GameData.GIANT_CHANCE:
				make_giant(a)
			break


func make_giant(a: Vector2i) -> void:
	for i in GIANT_OFFS.size():
		tiles[a + GIANT_OFFS[i]].giant = i + 1
	var cname: String = GameData.CROPS[tiles[a].crop].name
	Sfx.play("levelup")
	message.emit("우와! 네 칸이 합쳐져 거대 %s 가 됐어요!" % cname)
	tile_event.emit(a + Vector2i(1, 1), "harvest", "거대 %s!" % cname)
	giant_made.emit(a)


func _harvest_giant(p: Vector2i) -> void:
	var a := giant_anchor(p)
	var t: Dictionary = tiles[a]
	var cid: String = t.crop
	var crop: Dictionary = GameData.CROPS[cid]
	if not try_spend(harvest_cost() * 2):
		return
	var n: int = GameData.GIANT_YIELD
	grade_counts(cid)
	inventory[cid] = inventory.get(cid, 0) + n
	grades[cid][2] += n
	giants[cid] = int(giants.get(cid, 0)) + 1
	for o in GIANT_OFFS:
		var tt: Dictionary = tiles[a + o]
		tt.crop = ""
		tt.elapsed = 0.0
		tt.grown = 0.0
		tt.good = 0.0
		tt.weed = 0.0
		tt.thirst = 0.0
		tt.ripe = 0.0
		tt.tilled = false
		tt.nutrient = max(0, tt.nutrient - int(crop.nutrient_use))
		_after_harvest(tt, cid)
	last_harvest_grade = 2
	var xp: int = int(crop.xp) * GameData.GIANT_XP
	message.emit("거대 %s 수확! 상 등급 %s %d개와 품평회에 낼 거대 %s (+%d 경험치)" % [crop.name, crop.name, n, crop.name, xp])
	Sfx.play("levelup")
	tile_event.emit(a + Vector2i(1, 1), "harvest", "+%d XP" % xp)
	item_gained.emit(a + Vector2i(1, 1), cid, n)
	quest_event("harvest", n)
	quest_event("harvest_" + cid, n)
	book_add("crop", cid, n, 2)
	book["crop"][cid]["giant"] = int(book["crop"][cid].get("giant", 0)) + 1
	add_xp(xp)


func till(p: Vector2i) -> void:
	var t = tiles.get(p)
	if t == null or t.ground != "soil" or t.crop != "":
		return
	if t.tilled:
		message.emit("이미 갈아 둔 밭이에요. 씨를 뿌려요")
		return
	if try_spend(till_cost()):
		t.tilled = true
		tile_event.emit(p, "clear", "+1 XP")
		Sfx.play("clear")
		add_xp(1)


func water(p: Vector2i) -> void:
	var t = tiles.get(p)
	if t == null or t.ground != "soil":
		return
	if t.moisture >= GameData.WATER_MAX_TO_POUR:
		message.emit("흙이 이미 흠뻑 젖었어요")
		return
	if try_spend(GameData.WATER_COST):
		var thirsty := is_thirsty(t)
		var on_time := thirsty and float(t.get("thirst", 0.0)) <= GameData.CARE_GRACE
		t.moisture = minf(100.0, t.moisture + GameData.WATER_ADD)
		if not is_thirsty(t):
			t.thirst = 0.0
		if t.crop != "" and moisture_state(t) == "wet":
			message.emit("물이 너무 많아요! %s 는 촉촉함 %d 까지 좋아해요" % [GameData.CROPS[t.crop].name, water_type(t.crop)[1]])
		if researched("wide_cannon"):  # 넓은 물대포: 위아래 양옆 밭도 (물이 필요한 칸만)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n = tiles.get(p + d)
				if n != null and n.ground == "soil" and water_need(n):
					n.moisture = minf(100.0, n.moisture + GameData.WATER_ADD)
					tile_event.emit(p + d, "water", "")
		tile_event.emit(p, "water", ("제때 물! +%d XP" if on_time else "+%d XP") % GameData.WATER_XP)
		tutorial_mark("water")
		quest_event("water")
		add_xp(GameData.WATER_XP)


func fertilize(p: Vector2i) -> void:
	var t = tiles.get(p)
	if t == null or t.ground != "soil":
		return
	if inventory.get("fertilizer", 0) <= 0:
		Sfx.play("nope")
		message.emit("비료가 없어요. 상점에서 살 수 있어요")
		return
	if t.nutrient >= 100:
		message.emit("영양분이 이미 가득해요")
		return
	inventory.fertilizer -= 1
	fert_from = t.nutrient  # 농장 그림이 영양분 막대가 차오르는 걸 보여 줘요
	t.nutrient = min(100, t.nutrient + fertilizer_amount())
	tile_event.emit(p, "fert", "영양분 +%d" % fertilizer_amount())
	tip_mark("fertilizer")
	Sfx.play("plant")


func plant(p: Vector2i, crop_id: String) -> void:
	var t = tiles.get(p)
	if t == null or t.ground != "soil" or t.crop != "":
		return
	var crop: Dictionary = GameData.CROPS[crop_id]
	if level < crop.unlock_level:
		Sfx.play("nope")
		message.emit("%s 씨앗은 Lv.%d 부터 심을 수 있어요" % [crop.name, crop.unlock_level])
		return
	if not in_season(crop_id):
		Sfx.play("nope")
		message.emit("%s 는 %s 에만 심을 수 있어요" % [crop.name, GameData.crop_months_text(crop_id)])
		return
	if not t.tilled:
		Sfx.play("nope")
		message.emit("먼저 밭을 갈아야 씨를 뿌릴 수 있어요")
		return
	var price := GameData.seed_price(crop_id)
	if coins < price:
		Sfx.play("nope")
		message.emit("코인이 모자라요 (%s 씨앗 %d코인)" % [crop.name, price])
		return
	if try_spend(crop.plant_cost):
		coins -= price
		t.crop = crop_id
		t.elapsed = 0.0
		t.giant = 0
		t.gchk = false
		t.bug = 0.0
		t.bug_harm = false
		t.weed = 0.0
		t.thirst = 0.0
		t.ripe = 0.0
		message.emit("%s 심음! 물을 주면 자라요" % crop.name)
		tile_event.emit(p, "plant", "+1 XP")
		if tutorial_done.get("plant", false):
			tutorial_mark("plant_more")  # 두 번째로 심은 칸부터: 문질러 심기 안내 끝
		tutorial_mark("plant")
		trial_event("pest", "plant")
		quest_event("plant")
		add_xp(1)


# ---------------- 밭 사고 놓기, 상점 ----------------

func field_limit() -> int:
	return GameData.FIELD_LIMIT[level - 1] + bought_fields


func extra_field_price() -> int:
	## Lv20 부터 코인으로 사는 밭 한 칸 값 (살수록 비싸져요)
	return GameData.EXTRA_FIELD_PRICE + GameData.EXTRA_FIELD_STEP * bought_fields


func can_buy_extra_field() -> String:
	if level < GameData.EXTRA_FIELD_LEVEL:
		return "Lv.%d 부터 코인으로 밭을 더 살 수 있어요" % GameData.EXTRA_FIELD_LEVEL
	if bought_fields >= GameData.EXTRA_FIELD_MAX:
		return "더 살 수 있는 밭이 없어요"
	if fields_owned() < field_limit():
		return "아직 놓을 수 있는 밭이 남았어요"
	if coins < extra_field_price():
		return "코인이 부족해요 (%d 필요)" % extra_field_price()
	return ""


func buy_extra_field() -> bool:
	var why := can_buy_extra_field()
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	coins -= extra_field_price()
	bought_fields += 1
	inventory["field"] = inventory.get("field", 0) + 1
	Sfx.play("buy")
	message.emit("밭 한 칸을 샀어요! 풀밭에 놓아요 (이제 %d칸)" % field_limit())
	save_game()
	return true


func fields_owned() -> int:
	## 놓아 둔 밭 + 가방 속 밭
	var n: int = inventory.get("field", 0)
	for t in tiles.values():
		if t.ground == "soil":
			n += 1
	return n


func buy(item: String) -> bool:
	var price: int = GameData.FIELD_PRICE if item == "field" else GameData.FERTILIZER_PRICE
	if item == "field" and fields_owned() >= field_limit():
		Sfx.play("nope")
		var next := ""
		if level < GameData.MAX_LEVEL:
			next = " Lv.%d 이 되면 %d칸까지 늘어나요" % [level + 1, GameData.FIELD_LIMIT[level]]
		message.emit("지금은 밭을 %d칸까지 가질 수 있어요.%s" % [field_limit(), next])
		return false
	if item == "fertilizer" and level < GameData.FERTILIZER_LEVEL:
		Sfx.play("nope")
		message.emit("비료는 Lv.%d 부터 살 수 있어요" % GameData.FERTILIZER_LEVEL)
		return false
	if price > 0 and coins < price:
		Sfx.play("nope")
		message.emit("코인이 부족해요 (%d 필요). 작물을 팔아 봐요" % price)
		return false
	coins -= price
	inventory[item] = inventory.get(item, 0) + 1
	Sfx.play("buy")
	return true


func sell(crop_id: String, count: int, grade := -1) -> void:
	## grade: 0 하, 1 중, 2 상. -1 이면 등급 없는 물건 (또는 낮은 등급부터)
	var have: int = inventory.get(crop_id, 0)
	if grade >= 0 and GameData.CROPS.has(crop_id):
		have = grade_counts(crop_id)[grade]
	count = mini(count, have)
	if count <= 0:
		Sfx.play("nope")
		message.emit("팔 %s 가 없어요" % GameData.item_name(crop_id))
		return
	var got: int = 0
	var gname := ""
	if grade >= 0 and GameData.CROPS.has(crop_id):
		grades[crop_id][grade] -= count
		got = count * sell_price(crop_id, grade)
		gname = GameData.GRADE_NAMES[grade] + " "
	else:
		got = count * sell_price(crop_id)
	inventory[crop_id] = inventory.get(crop_id, 0) - count
	coins += got
	Sfx.play("coin")
	message.emit("%s%s %d개를 팔았어요 (+%d 코인)" % [gname, GameData.item_name(crop_id), count, got])
	tutorial_mark("sell")
	trial_event("market", "sell")  # 첫 판매 체험 (공판장에서 판 것만)
	quest_event("sell", count)


func sell_price(crop_id: String, grade := 1) -> int:
	## 공판장에서 1개 팔 때 받는 코인: 기본 값 x 오늘 시세 x 등급 (단골 레벨이면 더 비싸게)
	return maxi(1, int(round(market_close(crop_id, day_index()) * GameData.GRADE_MULT[grade])))


# ---------------- 작물 등급 (상/중/하) ----------------
# 가방에는 작물 수(inventory)만 있고, 등급별 수는 grades 에 따로 적어요.
# 요리, 부탁, 선물, 너구리에 쓰면 가방 수만 줄어드는데, 그때는 "하"부터 빠진 걸로 쳐요 (좋은 건 남겨 팔게).
# 등급 없이 들어온 작물 (선물, 옛 저장 등)은 "중"으로 쳐요.

func grade_counts(crop_id: String) -> Array:
	## [하, 중, 상] 개수. 가방 수와 맞춰서 돌려줘요
	var total: int = inventory.get(crop_id, 0)
	var g: Array = grades.get(crop_id, [0, 0, 0])
	var sum: int = g[0] + g[1] + g[2]
	var i := 0
	while sum > total and i < 3:
		var cut: int = mini(g[i], sum - total)
		g[i] -= cut
		sum -= cut
		i += 1
	if sum < total:
		g[1] += total - sum
	grades[crop_id] = g
	return g


func harvest_grade(t: Dictionary) -> int:
	## 키우는 동안 온도·물·영양분이 알맞았던 비율로 등급: 상 2, 중 1, 하 0
	var r := good_ratio(t)
	var g := 0
	if r >= GameData.GRADE_HIGH_RATIO:
		g = 2
	elif r >= GameData.GRADE_MID_RATIO:
		g = 1
	if t.get("bug_harm", false):
		g = maxi(0, g - 1)  # 벌레를 오래 둔 작물: 한 등급 아래
	return g


func base_sell_price(crop_id: String) -> float:
	## 시세가 1.0 일 때 값 (단골 보너스 포함)
	var price: float = GameData.CROPS[crop_id].sell if GameData.CROPS.has(crop_id) else GameData.PRODUCTS[crop_id].sell
	if level >= GameData.REGULAR_LEVEL:
		price *= 1.0 + GameData.REGULAR_BONUS
	if hearts("turtle") >= 6:
		price *= 1.05  # 거북 할아버지 하트 6
	return price


# ---------------- 공판장 시세 ----------------
# 게임 하루(현실 1분)마다 품목마다 값이 오르내려요. 날짜와 품목으로 정해지니
# 같은 날은 언제 봐도 같은 값이고, 저장할 것도 없어요.

func _mkt_rand(id: String, k: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + ":" + str(k))
	return rng.randf()


func market_mult(id: String, d: int) -> float:
	## 그날 시세 배율 (1.0 = 기본 값). 느린 물결 + 며칠짜리 흐름 + 그날 흔들림
	if d <= 0:
		return 1.0  # 첫날은 기본 값
	var s: int = absi(hash(id))
	var slow: float = sin((d + s % 97) * TAU / float(GameData.MARKET_WAVE_DAYS + s % 11)) * GameData.MARKET_SWING[0]
	var k: int = floori(d / float(GameData.MARKET_TREND_DAYS))
	var f: float = (d - k * GameData.MARKET_TREND_DAYS) / float(GameData.MARKET_TREND_DAYS)
	f = f * f * (3.0 - 2.0 * f)
	var trend: float = (lerpf(_mkt_rand(id, k), _mkt_rand(id, k + 1), f) - 0.5) * 2.0 * GameData.MARKET_SWING[1]
	var jitter: float = (_mkt_rand(id, 100000 + d) - 0.5) * 2.0 * GameData.MARKET_SWING[2]
	return clampf(1.0 + slow + trend + jitter, GameData.MARKET_MIN, GameData.MARKET_MAX)


func market_close(id: String, d: int) -> float:
	return base_sell_price(id) * market_mult(id, d)


func market_candle(id: String, d: int) -> Dictionary:
	## 일봉 하나: 시가(어제 종가), 고가, 저가, 종가(그날 파는 값)
	var c: float = market_close(id, d)
	var o: float = market_close(id, d - 1) if d > 0 else c
	var hi: float = maxf(o, c) * (1.0 + _mkt_rand(id, 200000 + d) * 0.05)
	var lo: float = minf(o, c) * (1.0 - _mkt_rand(id, 300000 + d) * 0.05)
	return {"o": o, "h": hi, "l": lo, "c": c}


func market_change(id: String) -> float:
	## 어제보다 몇 % 올랐는지 (-0.1 = 10% 내림)
	var d := day_index()
	if d <= 0:
		return 0.0
	return market_mult(id, d) / market_mult(id, d - 1) - 1.0


func market_items() -> Array:
	## 시세를 볼 수 있는 품목: 풀린 작물과 풀린 동물 생산품
	var out := []
	for id in GameData.CROP_ORDER:
		if level >= GameData.CROPS[id].unlock_level:
			out.append(id)
	for a in GameData.ANIMALS.values():
		if level >= a.unlock_level and not out.has(a.product):
			out.append(a.product)
	for id in GameData.FISH_ORDER:  # 물고기는 한 번이라도 낚았거나 가방에 있으면
		if GameData.PRODUCTS.has(id) and (book_has("fish", id) or inventory.get(id, 0) > 0):
			out.append(id)
	return out


# ---------------- 꾸미기 물건 ----------------

func is_deco(t) -> bool:
	return t != null and str(t.obstacle).begins_with("deco_")


func buy_deco(id: String) -> bool:
	var d: Dictionary = GameData.DECOS[id]
	if level < d.level:
		Sfx.play("nope")
		message.emit("%s 는 Lv.%d 부터 살 수 있어요" % [d.name, d.level])
		return false
	if d.has("research") and not researched(d.research):
		Sfx.play("nope")
		message.emit("연구소에서 '%s' 를 먼저 연구해요" % research_info(d.research).name)
		return false
	if coins < deco_price(id):
		Sfx.play("nope")
		message.emit("코인이 부족해요 (%d 필요)" % deco_price(id))
		return false
	coins -= deco_price(id)
	inventory[id] = inventory.get(id, 0) + 1
	if d.has("research"):
		tips_done["buy_" + str(d.research)] = true  # '사 보게' 안내는 끝
	Sfx.play("buy")
	return true


func start_placing_deco(id: String) -> bool:
	if inventory.get(id, 0) <= 0:
		message.emit("가방에 %s 가 없어요. 상점에서 사요" % GameData.item_name(id))
		return false
	placing_field = false
	placing_deco = id
	return true


func place_deco(p: Vector2i) -> bool:
	if not can_place_field(p) or p in keep_clear_tiles():
		Sfx.play("nope")
		message.emit("꾸미기 물건은 빈 풀밭에만 놓을 수 있어요")
		return false
	tiles[p].obstacle = placing_deco
	if sprinkler_radius(placing_deco) > 0:
		trial_event("sprinkler", "place")
	inventory[placing_deco] -= 1
	if inventory[placing_deco] <= 0:
		placing_deco = ""
	tile_event.emit(p, "place", "")
	return true


func keep_clear_tiles() -> Array:
	## 집 앞처럼 비워 둬야 하는 칸 (막히면 안 돼요)
	return [PLAYER_START]


func move_deco(from: Vector2i, to: Vector2i) -> bool:
	var t = tiles.get(from)
	if not is_deco(t) or not can_place_field(to) or to in keep_clear_tiles():
		Sfx.play("nope")
		return false
	tiles[to].obstacle = t.obstacle
	t.obstacle = ""
	moving_deco = to
	tile_event.emit(to, "place", "")
	return true


func store_deco(p: Vector2i) -> void:
	## 놓아 둔 장식을 가방에 넣어요
	var t = tiles.get(p)
	if not is_deco(t):
		return
	inventory[t.obstacle] = inventory.get(t.obstacle, 0) + 1
	message.emit("%s 를 가방에 넣었어요" % GameData.item_name(t.obstacle))
	t.obstacle = ""
	moving_deco = Vector2i(-1, -1)
	Sfx.play("click")


# ---------------- 흙길 깔기 / 없애기 (꾸미기 모드) ----------------

func start_path_mode(mode: String) -> void:
	## 꾸미기 모드에서 길 깔기("lay") 또는 길 없애기("remove")를 시작해요. 같은 걸 다시 누르면 꺼져요
	placing_field = false
	placing_deco = ""
	placing_building = ""
	brush = ""
	moving_deco = Vector2i(-1, -1)
	moving_building = ""
	edit_mode = true
	path_mode = "" if path_mode == mode else mode


func can_lay_path(p: Vector2i) -> bool:
	## 장애물 없는 풀밭에만 길을 깔아요
	var t = tiles.get(p)
	return t != null and t.ground == "grass" and t.obstacle == ""


func can_remove_path(p: Vector2i) -> bool:
	## 길은 모두 없앨 수 있어요 (처음부터 있던 길도). 동쪽 땅으로 가는 숲길만 빼고
	var t = tiles.get(p)
	return t != null and t.ground == "path" and t.obstacle == "" and not p in GATE_TILES


func path_ok(p: Vector2i) -> bool:
	if path_mode == "lay":
		return can_lay_path(p)
	if path_mode == "remove":
		return can_remove_path(p)
	return false


func paint_path(p: Vector2i) -> bool:
	## 누르거나 끌고 지나간 칸에 길을 깔거나 없애요
	if path_mode == "lay":
		if not can_lay_path(p):
			return false
		if coins < GameData.PATH_PRICE:
			Sfx.play("nope")
			message.emit("코인이 부족해요 (흙길 1칸 %d 코인)" % GameData.PATH_PRICE)
			return false
		coins -= GameData.PATH_PRICE
		tiles[p].ground = "path"
		tile_event.emit(p, "place", "")
		Sfx.play("click", -8.0)
		return true
	if path_mode == "remove":
		if not can_remove_path(p):
			return false
		tiles[p].ground = "grass"
		tile_event.emit(p, "place", "")
		Sfx.play("click", -8.0)
		return true
	return false


func fields_left() -> int:
	## 지금 더 놓을 수 있는 밭 칸 수 (가방 속 밭 + 한도까지 더 받을 수 있는 무료 밭)
	var free := maxi(0, field_limit() - fields_owned()) if GameData.FIELD_PRICE <= 0 else 0
	return inventory.get("field", 0) + free


func _refill_field() -> bool:
	## 밭이 무료면, 놓는 동안 가방이 비어도 한도까지 저절로 한 칸씩 더 받아요
	if GameData.FIELD_PRICE > 0 or fields_owned() >= field_limit():
		return false
	inventory["field"] = inventory.get("field", 0) + 1
	return true


func start_placing_field() -> bool:
	if inventory.get("field", 0) <= 0 and not _refill_field():
		message.emit("가방에 밭이 없어요. 상점에서 사요")
		return false
	placing_field = true
	placing_deco = ""
	return true


func can_place_field(p: Vector2i) -> bool:
	var t = tiles.get(p)
	return t != null and t.ground == "grass" and t.obstacle == ""


func place_field(p: Vector2i) -> bool:
	if not can_place_field(p):
		Sfx.play("nope")
		message.emit("밭은 장애물이 없는 풀밭에만 놓을 수 있어요")
		return false
	var t: Dictionary = tiles[p]
	t.ground = "soil"
	t.tilled = false
	# 거뒀던 밭이면 그때 영양분 그대로, 새 밭이면 100
	t.nutrient = int(bag_field_soil.pop_back()) if not bag_field_soil.is_empty() else 100
	t.moisture = 0.0
	inventory.field -= 1
	if inventory.field <= 0 and not _refill_field():
		# 한도까지 다 놓았어요
		placing_field = false
		var next := ""
		if level < GameData.MAX_LEVEL:
			next = " Lv.%d 이 되면 %d칸까지 늘어나요" % [level + 1, GameData.FIELD_LIMIT[level]]
		message.emit("밭을 %d칸 모두 놓았어요!%s" % [field_limit(), next])
	tile_event.emit(p, "place", "")
	return true


func pick_up_field(p: Vector2i) -> void:
	var t = tiles.get(p)
	if t == null or t.ground != "soil":
		return
	if t.crop != "":
		message.emit("작물이 자라는 밭은 거둘 수 없어요")
		return
	t.ground = "grass"
	t.tilled = false
	t.moisture = 0.0
	bag_field_soil.append(int(t.nutrient))
	t.nutrient = 100  # 풀밭으로 돌아간 자리는 새 땅
	inventory["field"] = inventory.get("field", 0) + 1
	message.emit("밭을 가방에 넣었어요")
	Sfx.play("click")


# ---------------- 처음 하는 사람 안내 ----------------

func tutorial_step() -> Dictionary:
	## 지금 보여 줄 안내 단계. 다 끝났으면 빈 Dictionary
	if tutorial_over:
		return {}
	for step in GameData.TUTORIAL:
		if step.id == "plant_more" and not tutorial_done.get("plant_more", false) \
				and (tutorial_done.get("water", false) or tutorial_done.get("harvest", false) \
					or _find_tile(func(t): return t.ground == "soil" and t.crop == "").x < 0):
			# 더 심을 밭이 없거나 (옛 저장에서) 이미 다음 단계로 갔으면 건너뛰어요
			tutorial_done["plant_more"] = true
			continue
		if step.id == "water" and tutorial_done.get("plant", false) and not tutorial_done.get("water", false) \
				and (_find_tile(func(t): return t.crop != "" and t.moisture <= 0.0 and not is_ready(t)).x < 0 \
					or tutorial_done.get("harvest", false)):
			# 비가 와서(또는 젖은 밭에 심어서) 심은 밭이 다 젖었으면 물 주기는 건너뛰고 끝낸 것으로 적어 둬요.
			# 그래야 나중에 흙이 말라도 물 주기 안내로 되돌아가지 않아요.
			tutorial_done["water"] = true
			if not tutorial_done.get("harvest", false):
				tutorial_done["water_by_rain"] = true  # 할아버지가 "비가 물을 줬구먼" 하고 말해요
			continue
		if not tutorial_done.get(step.id, false):
			return step
	return {}


func tutorial_mark(id: String) -> void:
	if tutorial_over or tutorial_done.get(id, false):
		return
	tutorial_done[id] = true
	if tutorial_step().is_empty():
		finish_tutorial(true)


func finish_tutorial(reward: bool) -> void:
	tutorial_over = true
	trials_check.call_deferred()  # 안내 중 채운 도감 칸: '첫 도감 등록' 체험
	turtle_met = true  # 안내에서 이미 인사했으니 첫 인사는 건너뛰어요
	if reward:
		coins += GameData.TUTORIAL_REWARD
		message.emit("안내 완료! 거북 할아버지가 %d 코인을 줬어요" % GameData.TUTORIAL_REWARD)
	save_game()


func current_tip() -> Dictionary:
	## 지금 보여 줄 새 기능 안내. 처음 안내를 마친 뒤에만, 레벨이 된 것 중 하나씩
	if not tutorial_over or not intro_seen:
		return {}
	if help_goal != "":
		var asked := goal_help(help_goal)
		if not asked.is_empty():
			return asked  # 할 일 창에서 '어떻게?'를 눌렀어요
		help_goal = ""
	# 1장: 순무가 목마르거나 잡초가 나면 바로 알려 줘요. 다 돌보면 다음에 또 알려 줄 수 있게 지워요
	var care := care_call()
	for k in GameData.CARE_CALLS:
		if k != care:
			tips_done.erase("care_" + k)
	if care != "" and not tips_done.get("care_" + care, false):
		return {"id": "care_" + care, "target": "", "text": GameData.CARE_CALLS[care].text}
	if story_wait_call() and not tips_done.get("story_call", false):
		return goal_help("talk_turtle")  # 할 일: 거북 할아버지에게 말 걸기 (1장 시작)
	var say := story_say()
	if not say.is_empty():
		return say
	# 가장 늦게 열린 안내부터 (같이 열린 것끼리는 목록 순서)
	# (2026-12-03 플레이 테스트: 남겨 둔 Lv2 연구소 안내가 뒤에 열린 기능을 가렸어요)
	var open_now := []
	for tip in GameData.FEATURE_TIPS:
		if level >= tip.level and not tips_done.get(tip.id, false):
			if tip.target in GameData.BUILDINGS and not has_building(tip.target):
				continue  # 아직 안 지은 건물 안내는 지은 다음에
			if tip.has("research") and not researched(tip.research):
				continue  # 연구를 마친 뒤에 '사 보게' 안내
			if tip.id == "expand" and not expansion_open():
				continue  # 새 땅은 이야기 '숲 너머' 에서 열려요
			if tip.id == "buy_ox" and ox_owned:
				tips_done[tip.id] = true
				continue
			if tip.has("build") and has_building(tip.build):
				tips_done[tip.id] = true  # 이미 지었으면 '지어 보게' 안내는 끝
				continue
			open_now.append(tip)
	var fresh := open_now.filter(func(t): return not tips_shown.has(t.id))
	fresh.reverse()  # 같이 열린 것 중 목록 앞쪽이 가장 큰 순번
	for t in fresh:
		tips_shown[t.id] = tips_shown.size() + 1
	var best := {}
	for t in open_now:
		if best.is_empty() or int(tips_shown[t.id]) > int(tips_shown[best.id]):
			best = t
	if not best.is_empty():
		return best
	# 이야기 목표에 건물이나 동물이 필요한데 없으면, 할아버지가 먼저 알려 줘요 (단계마다 한 번)
	var c := story_current()
	if story_seen and not c.is_empty() and not story_ready():
		var h := goal_help(str(c.goal))
		if h.get("auto", false) and not tips_done.get(h.id, false):
			return h
	return {}


func goal_help(goal: String) -> Dictionary:
	## 할 일/이야기 목표를 하려면 무엇을 어디서 해야 하는지. 거북 할아버지 말 + 가리킬 곳(target).
	## auto: 건물이나 동물이 없어서 못 하는 상태 (이야기 목표면 먼저 알려 줘요)
	if goal.begins_with("trial:"):
		return _trial_help(goal.substr(6))
	match goal:
		"sell":
			if not has_building("market"):
				return _help_build("market", "작물을 팔려면 공판장이 있어야지.")
			return {"id": "help_sell", "target": "market", "text": "공판장은 화살표가 가리키는 건물일세. 눌러서 '팔기'에서 작물을 고르면 된다네. 값은 날마다 바뀌지."}
		"egg", "milk":
			var kind := "chicken" if goal == "egg" else "cow"
			var home := "coop" if goal == "egg" else "barn"
			var an: String = GameData.ANIMALS[kind].name
			if not has_building(home):
				return _help_build(home, "%s %s부터 있어야지." % ["달걀을 주우려면" if goal == "egg" else "우유를 짜려면", GameData.BUILDING_NAMES[home]])
			if animal_count(kind) == 0:
				return {"id": "help_buy_" + kind, "auto": true, "target": home, "text": "%s 텅 비었구먼! 화살표가 가리키는 %s 눌러 %s 데려오게. 먹이를 주면 %s 준다네." % [josa(GameData.BUILDING_NAMES[home], "이가"), josa(GameData.BUILDING_NAMES[home], "을를"), josa(an, "을를"), "달걀을" if goal == "egg" else "우유를"]}
			return {"id": "help_feed_" + kind, "target": home, "text": "%s 눌러 %s에게 먹이를 주게. 배부르면 조금 뒤에 %s 준다네. 다 되면 눌러서 %s." % [josa(GameData.BUILDING_NAMES[home], "을를"), an, "달걀을" if goal == "egg" else "우유를", "달걀을 줍게" if goal == "egg" else "우유를 짜게"]}
		"born":
			# 짝 지을 수 있는 집을 먼저 찾고, 없으면 무엇이 모자란지 알려 줘요 (2026-12-01)
			var why := ""
			var why_home := ""
			for kind in ["chicken", "cow"]:
				var home: String = GameData.ANIMALS[kind].home
				if not has_building(home) or not breeding_unlocked(kind):
					continue
				var an: String = GameData.ANIMALS[kind].name
				var list := animals_of(kind)
				var f := list.any(func(x): return x.gender == "f")
				var m := list.any(func(x): return x.gender == "m")
				if f and m and animal_space(kind) > 0:
					return {"id": "help_born", "target": home, "text": "%s 눌러 암컷과 수컷을 골라 '짝 지어 주기'를 하게. 조금 지나면 아기가 태어난다네." % josa(GameData.BUILDING_NAMES[home], "을를")}
				if why != "":
					continue
				why_home = home
				if not (f and m):
					var other := "수컷" if f else "암컷"
					var bn: String = GameData.BUILDING_NAMES[home]
					why = "%s 짝을 지으려면 암컷과 수컷이 다 있어야 한다네. 지금은 %s만 있구먼. %s 눌러 %s 한 마리 더 데려오게. 이번엔 %s으로 올 걸세." % [an, "암컷" if f else "수컷", josa(bn, "을를"), josa(an, "을를"), other]
					if animal_space(kind) <= 0:
						why = "%s 짝을 지으려면 암컷과 수컷이 다 있어야 한다네. 지금은 %s만 있구먼. %s 꽉 찼으니 한 마리를 이웃 농장에 보내고 새로 데려오게. 이번엔 %s으로 올 걸세." % [an, "암컷" if f else "수컷", josa(bn, "이가"), other]
					if list.is_empty():
						why = "%s 텅 비었구먼! %s 눌러 %s 두 마리 데려오게. 암컷과 수컷이 있어야 짝을 짓는다네." % [josa(GameData.BUILDING_NAMES[home], "이가"), josa(GameData.BUILDING_NAMES[home], "을를"), josa(an, "을를")]
				else:
					why = "%s 꽉 차서 아기가 들어갈 자리가 없다네. 상점에서 %s 하나 더 짓거나, 한 마리를 이웃 농장에 보내 자리를 비워 주게." % [josa(GameData.BUILDING_NAMES[home], "이가"), josa(GameData.BUILDING_NAMES[home], "을를")]
			if why != "":
				return {"id": "help_born_" + why_home, "auto": true, "target": why_home, "text": why}
			for home in ["coop", "barn"]:
				if has_building(home):
					return {"id": "help_born", "target": home, "text": "%s 눌러 암컷과 수컷을 골라 '짝 지어 주기'를 하게. 조금 지나면 아기가 태어난다네." % josa(GameData.BUILDING_NAMES[home], "을를")}
			return _help_build("coop", "아기 동물을 보려면 동물부터 키워야지.")
		"cook", "eat":
			if not has_building("kitchen"):
				return _help_build("kitchen", "요리를 하려면 부엌이 있어야지.")
			return {"id": "help_" + goal, "target": "kitchen", "text": "화살표가 가리키는 부엌을 눌러 요리를 하게. 다 된 요리는 부엌 창이나 가방에서 눌러 먹으면 된다네."}
		"research":
			if not has_building("lab"):
				return _help_build("lab", "연구를 하려면 연구소가 있어야지.")
			return {"id": "help_research", "target": "lab", "text": "화살표가 가리키는 연구소를 눌러 부엉이 박사에게 연구를 맡기게."}
		"fish":
			return {"id": "help_fish", "target": "pond", "text": "연못이나 개울, 서쪽 바닷가의 얕은 바다를 눌러 낚싯대를 던지게. 찌가 쏙 잠기면 톡, 바늘이 초록 칸에 오면 또 톡! 밤에만 나오는 녀석도 있다네."}
		"talk_turtle":
			return {"id": "story_call", "target": "", "text": "아 참, 해달이! 따로 할 얘기가 있다네. 머리 위에 '!'가 뜬 나한테 와서 말을 걸어 주게."}
		"request":
			return {"id": "help_request", "target": "", "text": "나한테 말을 걸면 부탁을 알려 주지. 나는 늘 농장 어딘가를 걷고 있다네."}
		"upgrade", "upgrade_all":
			var nxt := ""
			for kind in GameData.UPGRADE_ORDER:
				var u := next_upgrade(kind)
				if not u.is_empty() and has_building(kind):
					nxt = "%s(Lv.%d, %d 코인)" % [u.name, int(u.level), int(u.price)] if nxt == "" else nxt
			return {"id": "help_" + goal, "target": "shop", "text": "오른쪽 위 '상점'의 '건물' 칸 아래에 '업그레이드'가 있다네. 부엌에 화덕을 하나 더 놓거나 닭장, 축사를 넓힐 수 있지.%s" % ("" if nxt == "" else " 다음은 " + nxt + "일세.")}
	if goal.begins_with("cook_"):
		var rid := goal.substr(5)
		if not GameData.RECIPES.has(rid):
			return {}
		var r: Dictionary = GameData.RECIPES[rid]
		if not has_building("kitchen"):
			return _help_build("kitchen", "요리를 하려면 부엌이 있어야지.")
		var sk := str(r.get("skill", ""))
		if sk != "" and not knows_skill(sk):
			if not has_building("lab"):
				return _help_build("lab", "%s 만들려면 '%s'%s 배워야 하는데, 연구소부터 있어야지." % [josa(r.name, "을를"), GameData.SKILLS[sk].name, josa(GameData.SKILLS[sk].name, "을를").right(1)])
			return {"id": "help_skill_" + sk, "auto": true, "target": "lab", "text": "%s 만들려면 연구소에서 '%s'%s 먼저 배워야 하네. 화살표가 가리키는 연구소를 눌러 보게." % [josa(r.name, "을를"), GameData.SKILLS[sk].name, josa(GameData.SKILLS[sk].name, "을를").right(1)]}
		var needs := []
		for k in r.needs:
			needs.append("%s %d개" % [GameData.item_name(k), int(r.needs[k])])
		return {"id": "help_cook_" + rid, "target": "kitchen", "text": "부엌을 눌러 %s 만들게. 재료는 %s일세." % [josa(r.name, "을를"), ", ".join(needs)]}
	return {}


func _help_build(kind: String, lead: String) -> Dictionary:
	## 건물이 없을 때: 레벨이 되면 상점을, 아직이면 언제 되는지
	var info: Dictionary = GameData.BUILDING_INFO[kind]
	if level < int(info.level):
		return {"id": "help_wait_" + kind, "target": "", "text": "%s %s Lv.%d이 되면 상점에서 지을 수 있다네. 조금만 더 힘내 보게." % [lead, josa(GameData.BUILDING_NAMES[kind], "은는"), int(info.level)]}
	return {"id": "help_build_" + kind, "auto": true, "target": "shop", "build": kind, "text": "%s 오른쪽 위 '상점'의 '건물' 칸에서 '%s' 건물을 사서 빈 풀밭에 지어 보게." % [lead, GameData.BUILDING_NAMES[kind]]}


static func josa(word: String, pair: String) -> String:
	## 받침에 맞는 조사를 붙여요. pair: "이가", "을를", "은는", "으로" 등 (받침 있을 때, 없을 때)
	var c := word.unicode_at(word.length() - 1) if word != "" else 0
	var has_final := c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0
	return word + (pair.substr(0, 1) if has_final else pair.substr(1, 1))


func animal_count(kind: String) -> int:
	var n := 0
	for a in animals:
		if a.kind == kind:
			n += 1
	return n


func tip_mark(id: String) -> void:
	if help_goal != "" and goal_help(help_goal).get("id", "") == id:
		help_goal = ""
	if tips_done.get(id, false):
		return
	tips_done[id] = true
	save_game()


# ---------------- 체험 퀘스트 (2026-12-03 사용자) ----------------

func trials_check() -> void:
	## 레벨이 된 체험 퀘스트를 '할 일'에 넣어요 (한 번씩만). 이미 해 본 행동은 완료로 쳐요
	if not tutorial_over:
		return
	for t in GameData.TRIALS:
		if trials.has(t.id) and not trials[t.id].done and int(trials[t.id].step) >= t.steps.size():
			trials[t.id].done = true  # 단계가 줄어든 체험 (연구소 짓기 2026-12-03): 이미 다 했으면 끝
			trials[t.id].new = false
		if level < int(t.level) or trials.has(t.id):
			continue
		if t.id == "book" and book_total() == 0:
			continue  # 첫 도감 등록: 칸이 하나라도 채워져야
		var done := _trial_prefill(t.id)
		if done >= t.steps.size():
			trials[t.id] = {"step": done, "done": true, "new": false}  # 옛 저장: 다 해 봤으면 조용히 끝
		else:
			trials[t.id] = {"step": done, "done": false, "new": true}


func _trial_prefill(id: String) -> int:
	## 이미 해 본 단계 수 (먼저 해 본 행동도 인정해요)
	match id:
		"book":
			return 1 if tours_seen.get("book", false) else 0
		"lab":
			if owl_met and has_building("lab"):
				return 2
			return 1 if has_building("lab") else 0
		"cook":
			if not cooked.is_empty():
				return 4  # 옛 저장: 이미 요리해 봤으면 끝
			if has_building("kitchen"):
				return 2 if researched("grill") else 0
			return 1 if researched("grill") else 0
		"pest":
			return 1 if _find_tile(func(t): return t.ground == "soil" and t.crop != "" and not is_ready(t)).x >= 0 else 0
		"market":
			return 1 if has_building("market") else 0
		"coop", "barn":
			var kind := "chicken" if id == "coop" else "cow"
			var prod := "egg" if id == "coop" else "milk"
			if animal_count(kind) > 0 or int(inventory.get(prod, 0)) > 0:
				return 4  # 옛 저장: 동물을 이미 키우고 있으면 다 해 본 걸로 (Lv 이 되기 전엔 데려올 수 없어요)
			return 1 if has_building(id) else 0
		"fishing":
			for f in GameData.FISH_ORDER:
				if not GameData.FISH[f].get("junk", false) and book_has("fish", f):
					return 3  # 이미 낚아 봤으면 도감 보기만 남아요
		"sprinkler":
			if not _sprinkler_tiles().is_empty():
				return 3
			return 1 if researched("sprinkler") else 0
		"ox":
			if ox_owned:
				return 3
			return 1 if researched("ox") else 0
	return 0


func trial_step(id: String) -> String:
	## 지금 해야 할 단계 id ("" = 없거나 끝남)
	var t = trials.get(id)
	if t == null or t.done:
		return ""
	var steps: Array = GameData.trial_info(id).steps
	return str(steps[t.step].id) if t.step < steps.size() else ""


func trial_event(id: String, step_id: String) -> void:
	## 그 단계를 했어요. 뒤 단계를 먼저 했으면 앞 단계도 한 걸로 쳐요
	var t = trials.get(id)
	if t == null or t.done:
		return
	var steps: Array = GameData.trial_info(id).steps
	var idx := -1
	for i in steps.size():
		if steps[i].id == step_id:
			idx = i
	if idx < t.step:
		return
	t.step = idx + 1
	if id == "cook" and trial_step("cook") == "cook" and int(inventory.get("turnip", 0)) == 0 and cooking.recipe == "":
		# 첫 요리 선물: 순무가 하나도 없으면 할아버지가 하나 줘요
		inventory["turnip"] = GameData.TUTORIAL_GIFT_TURNIPS
		message.emit("거북 할아버지가 순무 %d개를 줬어요. 부엌에서 구워 봐요" % GameData.TUTORIAL_GIFT_TURNIPS)
	if t.step >= steps.size():
		_trial_finish(id)
	save_game()


func _trial_finish(id: String) -> void:
	var info := GameData.trial_info(id)
	var t: Dictionary = trials[id]
	t.done = true
	t.new = false
	fish_free_cast = false
	if help_goal == "trial:" + id:
		help_goal = ""
	_give(info.reward)
	message.emit("체험 완료! %s (%s)" % [info.title, GameData.reward_text(info.reward)])
	trial_done_text = str(info.get("done", ""))
	trial_done_who = str(info.get("done_who", info.get("who", "turtle")))


func trials_open() -> Array:
	## 아직 안 끝낸 체험 퀘스트 id (열린 순서)
	var out := []
	for t in GameData.TRIALS:
		if trials.has(t.id) and not trials[t.id].done:
			out.append(t.id)
	return out


func trial_new() -> String:
	## 아직 알림을 안 본 체험 퀘스트 (작은 알림으로 알려요)
	for id in trials_open():
		if trials[id].new:
			return id
	return ""


func trial_later(id: String) -> void:
	## '나중에': 알림만 닫아요. 퀘스트는 할 일에 그대로
	if trials.has(id):
		trials[id].new = false
		save_game()


func trial_go(id: String) -> void:
	## '해 보기': 거북 할아버지가 지금 단계의 갈 곳을 짚어 줘요
	if trials.has(id):
		trials[id].new = false
		help_goal = "trial:" + id
		save_game()


func _trial_help(id: String) -> Dictionary:
	var sid := trial_step(id)
	if sid == "":
		return {}
	var info := GameData.trial_info(id)
	var t: Dictionary = trials[id]
	var s: Dictionary = info.steps[t.step]
	var text: String = s.text
	if t.step == 0:
		text = str(info.intro) + " " + text
	if sid == "eat" and energy >= food_cap():
		text += "\n(배가 불러서 못 먹어요. 일을 좀 하고 와요)"
	var out := {"id": "trial_%s_%d" % [id, t.step], "target": s.target, "text": text}
	if s.has("build"):
		out["build"] = s.build  # 상점을 열면 건물 칸부터
	if s.has("shop_tab"):
		out["shop_tab"] = s.shop_tab
	return out


func tip_target() -> Vector2i:
	var tip := current_tip()
	if tip.is_empty():
		return Vector2i(-1, -1)
	match tip.target:
		"coop", "barn", "market", "lab", "kitchen":
			return building_tile(tip.target)
		"gate":
			return GATE_TILES[0]
		"pond":
			return pond_tile()
		"sea":
			return sea_tile()
		"pest":
			return _find_tile(func(t): return has_bug(t))
	return Vector2i(-1, -1)


func tutorial_target() -> Vector2i:
	## 안내 화살표가 가리킬 칸. 없으면 (-1, -1)
	if placing_building != "":
		return placing_at if placing_at.x >= 0 else building_spot(placing_building)  # 지을 건물 미리보기
	var step := tutorial_step()
	if step.is_empty():
		return tip_target()
	match step.id:
		"plant":
			return _find_tile(func(t): return t.ground == "soil" and t.crop == "" and t.tilled)
		"plant_more":
			var pm := _find_tile(func(t): return t.ground == "soil" and t.crop == "" and t.tilled)  # 갈아 둔 밭 먼저
			return pm if pm.x >= 0 else _find_tile(func(t): return t.ground == "soil" and t.crop == "")
		"water":
			return _find_tile(func(t): return t.crop != "" and t.moisture <= 0.0 and not is_ready(t))
		"clear":
			return _find_tile(func(t): return t.obstacle == "weed", true)
		"harvest":
			return _find_tile(func(t): return t.crop != "")
		"sell":
			return building_tile("market") if has_building("market") else Vector2i(-1, -1)
	return Vector2i(-1, -1)


func tutorial_ok(id: String) -> void:
	## 말만 하는 단계에서 "알겠어요" 를 눌렀어요
	tutorial_mark(id)
	save_game()


func _find_tile(cond: Callable, nearest_home := false) -> Vector2i:
	## 조건에 맞는 칸 찾기. nearest_home 이면 집에서 가장 가까운 칸
	var best := Vector2i(-1, -1)
	var best_d := 1e9
	for p in tiles:
		var t: Dictionary = tiles[p]
		if p.x >= FARM_W or not cond.call(t):
			continue
		var d: float = Vector2(p).distance_to(Vector2(PLAYER_START)) if nearest_home else float(p.y * 100 + p.x)
		if is_ready(t):
			d -= 10000.0  # 다 자란 작물을 먼저 가리켜요
		if d < best_d:
			best_d = d
			best = p
	return best


# ---------------- 거북 할아버지 부탁 ----------------

func current_request() -> Dictionary:
	return GameData.TURTLE_REQUESTS[_request_index()]


func _request_index() -> int:
	## 지금 레벨로 할 수 있는 다음 부탁 (레벨이 모자란 부탁은 건너뛰어요)
	var n: int = GameData.TURTLE_REQUESTS.size()
	for k in n:
		var i := (turtle_request + k) % n
		if GameData.TURTLE_REQUESTS[i].level <= level and _request_doable(GameData.TURTLE_REQUESTS[i]):
			return i
	# 모두 제철이 아니면 레벨만 보고 골라요
	for k in n:
		var i := (turtle_request + k) % n
		if GameData.TURTLE_REQUESTS[i].level <= level:
			return i
	return 0


func _request_doable(r: Dictionary) -> bool:
	## 부탁에 필요한 작물이 지금 제철이 아니고 가방에도 없으면 그 부탁은 잠깐 건너뛰어요
	## (예: 겨울에 호박 부탁). 요리는 재료 작물까지 봐요
	for item in r.needs:
		var have: int = inventory.get(item, 0)
		if have >= r.needs[item]:
			continue
		if not _item_growable(item, r.needs[item] - have):
			return false
	return true


func _item_growable(item: String, count: int) -> bool:
	if GameData.CROPS.has(item):
		return in_season(item) and _long_crop_ok(item)
	if GameData.RECIPES.has(item):
		var needs: Dictionary = GameData.RECIPES[item].needs
		for ing in needs:
			if GameData.CROPS.has(ing) and inventory.get(ing, 0) < needs[ing] * count and (not in_season(ing) or not _long_crop_ok(ing)):
				return false
	return true


func _long_crop_ok(crop_id: String) -> bool:
	## 자기 전에 심는 작물(6~8시간)은 밭에 심어 두었을 때만 부탁에 나와요. 안 심었으면 그 부탁은 건너뛰어요 (2026-12-01)
	if not GameData.CROPS[crop_id].get("long", false):
		return true
	for t in tiles.values():
		if t.ground == "soil" and t.crop == crop_id:
			return true
	return false


func can_deliver() -> bool:
	var r := current_request()
	for item in r.needs:
		if inventory.get(item, 0) < r.needs[item]:
			return false
	return true


func deliver_request() -> bool:
	if not can_deliver():
		Sfx.play("nope")
		message.emit("아직 부탁한 물건이 모자라요")
		return false
	# 번호를 재료를 빼기 전에 정해 둬요. 재료를 빼고 나서 다시 세면 (예: 호박이 다 떨어져서
	# 호박 부탁을 건너뛰게 되면) 다른 부탁 번호로 적히고 다음 부탁도 한 칸 건너뛰었어요.
	var idx := _request_index()
	var r: Dictionary = GameData.TURTLE_REQUESTS[idx]
	for item in r.needs:
		inventory[item] -= r.needs[item]
	coins += r.coins
	request_after = {"idx": idx, "day": day_index()}
	turtle_request = idx + 1
	add_friend("turtle", NpcData.REQUEST_PTS)
	Sfx.play("reward")
	message.emit("거북 할아버지: 고맙네! (+%d 코인, +%d 경험치)" % [r.coins, r.xp])
	tile_event.emit(turtle_tile, "harvest", "+%d XP" % r.xp)
	add_xp(r.xp)
	quest_event("request")
	return true


# ---------------- 이웃과 친해지기 ----------------

func friend(npc: String) -> Dictionary:
	if not friends.has(npc):
		friends[npc] = {"pts": 0, "talk": -1, "gift": -1, "scene": 0, "heard": ""}
	return friends[npc]


func hearts(npc: String) -> int:
	return mini(NpcData.MAX_HEARTS, int(friend(npc).pts) / NpcData.HEART_PTS)


func add_friend(npc: String, pts: int) -> void:
	var f := friend(npc)
	f.pts = clampi(int(f.pts) + pts, 0, NpcData.MAX_HEARTS * NpcData.HEART_PTS)


func npc_met(npc: String) -> bool:
	match npc:
		"turtle":
			return turtle_met
		"chef":
			return chef_met
		"owl":
			return owl_met
		"raccoon":
			return raccoon_visit >= 0
	return false


func note_recent(kind: String, item: String) -> void:
	recent = {"kind": kind, "item": item, "day": day_index()}


func is_night() -> bool:
	## 하늘이 어두운 때 (weather_fx.gd 의 12분 낮밤과 같아요: 8분 낮, 1분 노을, 2분 밤, 1분 새벽)
	var t := fposmod(total_seconds, 720.0)
	return t >= 540.0 and t < 660.0


func is_evening() -> bool:
	var t := fposmod(total_seconds, 720.0)
	return t >= 480.0 and t < 540.0


func _chat_ok(when: Dictionary, npc: String) -> bool:
	for k in when:
		match k:
			"weather":
				if current_weather() != when.weather:
					return false
			"season":
				if current_season() != when.season:
					return false
			"night":
				if is_night() != bool(when.night):
					return false
			"evening":
				if is_evening() != bool(when.evening):
					return false
			"min_heart":
				if hearts(npc) < int(when.min_heart):
					return false
			"min_level":
				if level < int(when.min_level):
					return false
			"building":
				if not has_building(str(when.building)):
					return false
	return true


func _fill(lines: Array, item: String) -> Array:
	## 대사 속 {item} 을 물건 이름으로 바꿔요
	var out := []
	for l in lines:
		var c: Array = l.duplicate()
		c[1] = str(c[1]).replace("{item}", GameData.item_name(item))
		out.append(c)
	return out


func npc_chat(npc: String) -> Array:
	## 말 걸기: 그날 처음이면 하트가 조금 오르고, 날씨/계절/낮밤/최근 일에 맞는 이야기를 해요
	var f := friend(npc)
	var d := day_index()
	if int(f.talk) == d:
		var again: Array = NpcData.AGAIN[npc]
		return [again[randi() % again.size()]]
	f.talk = d
	add_friend(npc, NpcData.TALK_PTS)
	# 1) 어제 들어준 부탁 뒷이야기 (거북 할아버지)
	if npc == "turtle" and int(request_after.idx) >= 0 and d > int(request_after.day) and d - int(request_after.day) <= 5:
		var r: Dictionary = GameData.TURTLE_REQUESTS[int(request_after.idx)]
		request_after = {"idx": -1, "day": -1}
		if r.has("after"):
			return [["turtle", r.after]]
	# 2) 최근에 해달이 한 일 (3일 안, 그 이웃이 아직 이야기하지 않은 것)
	if not recent.is_empty() and d - int(recent.day) <= 3:
		var key := "%s:%s:%d" % [recent.kind, recent.item, recent.day]
		if f.heard != key and NpcData.RECENT.has(recent.kind):
			f.heard = key
			return _fill(NpcData.RECENT[recent.kind][npc], str(recent.item))
	# 3) 조건에 맞는 수다. 조건이 붙은 이야기를 더 자주 골라요
	var special := []
	var plain := []
	for c in NpcData.CHATS[npc]:
		var when: Dictionary = c.get("when", {})
		if not _chat_ok(when, npc):
			continue
		if when.is_empty():
			plain.append(c.lines)
		else:
			special.append(c.lines)
	var rng := RandomNumberGenerator.new()
	rng.seed = d * 131 + npc.hash()
	if not special.is_empty() and (plain.is_empty() or rng.randf() < 0.65):
		return special[rng.randi() % special.size()]
	return plain[rng.randi() % plain.size()]


func can_gift(npc: String) -> bool:
	return int(friend(npc).gift) != day_index()


func gift_taste(npc: String, item: String) -> String:
	var n: Dictionary = NpcData.NPCS[npc]
	if item in n.loves:
		return "love"
	if item in n.likes:
		return "like"
	if item in n.dislikes:
		return "dislike"
	return "neutral"


func give_gift(npc: String, item: String) -> Array:
	## 선물하기 (하루 한 번). 반응 대사를 돌려줘요
	if not can_gift(npc) or int(inventory.get(item, 0)) <= 0:
		return []
	inventory[item] -= 1
	friend(npc).gift = day_index()
	var taste := gift_taste(npc, item)
	add_friend(npc, int(NpcData.GIFT_PTS[taste]))
	Sfx.play("reward" if taste in ["love", "like"] else "click")
	var pool: Array = NpcData.NPCS[npc].react[taste]
	var line: String = pool[randi() % pool.size()]
	quest_event("gift")
	save_game()
	var face: String = NpcData.NPCS[npc].get("dislike_face", "sad") if taste == "dislike" else str(NpcData.GIFT_FACES.get(taste, ""))
	return _fill([[npc + (":" + face if face != "" else ""), line]], item)


func heart_event_pending(npc: String) -> Dictionary:
	## 아직 안 본 하트 이야기 중 하트가 된 것
	var evs: Array = NpcData.HEART_EVENTS[npc]
	var i := int(friend(npc).scene)
	if i < evs.size() and hearts(npc) >= int(evs[i].hearts):
		return evs[i]
	return {}


func heart_event_done(npc: String) -> String:
	## 하트 이야기를 다 봤어요: 선물을 주고 알림 문장을 돌려줘요
	var ev := heart_event_pending(npc)
	if ev.is_empty():
		return ""
	friend(npc).scene = int(friend(npc).scene) + 1
	var got := ""
	if ev.has("reward"):
		var r: Dictionary = ev.reward
		if r.has("item"):
			inventory[r.item] = int(inventory.get(r.item, 0)) + int(r.get("count", 1))
			got = "%s %d개를 받았어요" % [GameData.item_name(r.item), int(r.get("count", 1))]
		else:
			_give(r)
			if r.has("coins"):
				got = "%d 코인을 받았어요" % int(r.coins)
			elif r.has("energy"):
				got = "에너지 +%d" % int(r.energy)
		Sfx.play("reward")
	elif ev.has("perk"):
		got = "이제부터: " + str(ev.perk)
		Sfx.play("reward")
	save_game()
	return got


# ---------------- 하루 퀘스트와 출석 ----------------

func today() -> String:
	if today_override != "":
		return today_override
	return Time.get_date_string_from_system()  # 휴대폰의 현지 날짜


func refresh_daily() -> void:
	## 날짜가 바뀌었으면 새 퀘스트 3개를 만들어요
	var d := today()
	if d == quest_date:
		return
	quest_date = d
	quest_bonus_claimed = false
	quests = []
	var pool := []
	var tier := 0 if level < 4 else (1 if level < 7 else 2)
	for q in GameData.DAILY_QUESTS:
		if level >= q.level and (not q.has("building") or has_building(q.building)) and (not q.has("animal") or animal_count(q.animal) > 0):
			if _goal_impossible(str(q.id), 0, int(q.counts[tier])):
				continue  # 치울 게 없으면 '치우기' 할 일은 안 나와요
			pool.append(q)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(d)
	while quests.size() < GameData.DAILY_COUNT and not pool.is_empty():
		var q: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		quests.append({"id": q.id, "need": int(q.counts[tier]), "have": 0, "claimed": false})


func _quest_info(id: String) -> Dictionary:
	for q in GameData.DAILY_QUESTS:
		if q.id == id:
			return q
	return {}


func quest_text(q: Dictionary) -> String:
	return _quest_info(q.id).text % q.need


func quest_reward(q: Dictionary) -> Dictionary:
	var info := _quest_info(q.id)
	return {"coins": int(info.coins) * int(q.need), "xp": int(info.xp) * int(q.need)}


func quest_event(id: String, n := 1) -> void:
	_story_event(id, n)
	match id:  # 체험 퀘스트
		"egg":
			trial_event("coop", "collect")
		"milk":
			trial_event("barn", "collect")
	for q in quests:
		if q.id == id and q.have < q.need:
			q.have = mini(q.need, q.have + n)
			if q.have >= q.need:
				message.emit("오늘의 할 일 완료: %s! 보상을 받아요" % quest_text(q))


func claim_quest(i: int) -> bool:
	if i < 0 or i >= quests.size():
		return false
	var q: Dictionary = quests[i]
	if q.claimed or q.have < q.need:
		return false
	q.claimed = true
	var r := quest_reward(q)
	_give(r)
	message.emit("보상: %s" % GameData.reward_text(r))
	return true


func bonus_ready() -> bool:
	return not quest_bonus_claimed and not quests.is_empty() and quests.all(func(q): return q.claimed)


func claim_bonus() -> bool:
	if not bonus_ready():
		return false
	quest_bonus_claimed = true
	_give(GameData.DAILY_BONUS)
	message.emit("오늘의 할 일을 다 했어요! %s" % GameData.reward_text(GameData.DAILY_BONUS))
	return true


func attend_ready() -> bool:
	return attend_date != today()


func attend_day() -> int:
	## 오늘(또는 다음에) 받을 출석 칸 (0~6)
	return attend_count % GameData.ATTEND_REWARDS.size()


func claim_attendance() -> bool:
	if not attend_ready():
		return false
	var r: Dictionary = GameData.ATTEND_REWARDS[attend_day()]
	attend_count += 1
	attend_date = today()
	_give(r)
	message.emit("출석 %d일째 보상: %s" % [(attend_count - 1) % GameData.ATTEND_REWARDS.size() + 1, GameData.reward_text(r)])
	save_game()
	return true


func daily_alert() -> bool:
	## 받을 보상이 있으면 true (버튼에 빨간 점)
	return story_ready() or attend_ready() or bonus_ready() or quests.any(func(q): return not q.claimed and q.have >= q.need) or trial_new() != ""


# ---------------- 해달 이야기 ----------------

func story_current() -> Dictionary:
	## 지금 장 (다 끝났으면 빈 사전). 작은 단계가 남았으면 그 단계의 목표로 바꿔서 줘요 (step: true)
	if story_chapter >= GameData.STORY.size():
		return {}
	var c: Dictionary = GameData.STORY[story_chapter]
	var steps: Array = c.get("steps", [])
	if story_step < steps.size():
		c = c.duplicate()
		c.merge(steps[story_step], true)
		c.step = true
	return c


func _story_step_check() -> void:
	## 작은 단계를 다 했으면 다음 단계로 (보상은 장 끝에 한 번)
	while story_seen:
		var c := story_current()
		if c.is_empty() or not c.get("step", false) or story_progress() < int(c.need):
			return
		story_step += 1
		story_have = 0
		message.emit("이야기 목표 완료! 다음: %s" % story_goal_text())


func story_say() -> Dictionary:
	## 지금 단계를 시작할 때 할아버지 한마디 (한 번, 알겠어요 누르면 끝)
	var c := story_current()
	if not story_seen or c.is_empty() or story_ready() or str(c.get("say", "")) == "":
		return {}
	var id := "story_say_%d_%d" % [story_chapter, story_step]
	if tips_done.get(id, false):
		return {}
	return {"id": id, "target": "", "text": c.say}


func care_call() -> String:
	## 1장 동안 지금 급한 돌보기: "water"(목마름), "weed"(잡초), 없으면 ""
	if story_chapter != 0 or not tutorial_over:
		return ""
	var weed := false
	for p in tiles:
		var t = tiles[p]
		if t.ground != "soil" or t.crop == "":
			continue
		if is_thirsty(t):
			return "water"
		weed = weed or has_weed(t)
	return "weed" if weed else ""


func care_target() -> Vector2i:
	## 돌보기 화살표가 가리킬 밭
	var kind := care_call()
	for p in tiles:
		var t = tiles[p]
		if (kind == "water" and is_thirsty(t)) or (kind == "weed" and has_weed(t)):
			return p
	return Vector2i(-1, -1)


func story_available() -> bool:
	## 지금 장을 시작할 수 있는지 (레벨이 되고, 처음 안내가 끝났을 때)
	var c := story_current()
	return not c.is_empty() and intro_seen and tutorial_over and level >= int(c.level)


func story_scene_pending() -> bool:
	## 아직 안 본 장면이 있으면 true (화면이 장면을 띄워요)
	return story_available() and not story_seen and not story_wait_call()


func story_wait_call() -> bool:
	## 1장은 저절로 뜨지 않고, 거북 할아버지에게 가서 말을 걸면 시작돼요 (2026-12-08 사용자)
	return story_chapter == 0 and story_available() and not story_seen and not story_called


func story_mark_seen() -> void:
	if not story_available() or story_seen:
		return
	story_seen = true
	story_have = 0
	story_step = 0
	_story_step_check()  # 벌써 해 둔 단계(이미 심어 둔 밭 등)는 넘어가요
	if str(story_current().get("opens", "")) == "east":
		open_expansion()  # 새 땅은 레벨만으로는 안 열리고, 이야기가 여기까지 와야 열려요 (사용자 2026-11-30)
	save_game()


func expand_chapter() -> int:
	## 동쪽 새 땅을 여는 이야기 장 번호
	for i in GameData.STORY.size():
		if str(GameData.STORY[i].get("opens", "")) == "east":
			return i
	return 0


func expansion_open() -> bool:
	return tiles.has(GATE_TILES[0]) and tiles[GATE_TILES[0]].ground != "forest"


func obstacles_left() -> int:
	## 아직 치울 수 있는 잡초, 그루터기, 바위 수 (구름 속 땅은 빼고). 장애물은 다시 생기지 않아요
	var n := 0
	for p in tiles:
		var t = tiles[p]
		if t.ground != "locked" and GameData.OBSTACLES.has(t.obstacle):
			n += 1
	return n


func _goal_impossible(goal: String, have: int, need: int) -> bool:
	## 이미 다 해 버려서 더는 할 수 없는 목표면 true (그러면 다 한 걸로 쳐요, 막히지 않게)
	match goal:
		"clear":
			return have + obstacles_left() < need
		"research":
			for r in GameData.RESEARCH:
				if not research_done.get(r.id, false):
					return false
			return true
		"upgrade":
			return upgrades_total() >= upgrades_max()
	return false


func story_progress() -> int:
	var c := story_current()
	if c.is_empty():
		return 0
	if c.goal == "coins":
		return mini(int(c.need), coins)
	if c.goal == "upgrade_all":
		return mini(int(c.need), upgrades_total())
	if c.goal == "plant":
		# 심어 둔 밭도 쳐요 (말 걸기 전에 미리 심었어도 막히지 않게)
		var n := 0
		for p in tiles:
			if tiles[p].ground == "soil" and tiles[p].crop != "":
				n += 1
		return mini(int(c.need), maxi(story_have, n))
	if story_seen and story_have < int(c.need) and _goal_impossible(str(c.goal), story_have, int(c.need)):
		return int(c.need)
	return story_have


func story_goal_text() -> String:
	var c := story_current()
	if c.is_empty():
		return GameData.STORY_DONE_TEXT
	return c.goal_text % int(c.need)


func story_ready() -> bool:
	## 목표를 이뤄서 보상을 받을 수 있으면 true
	var c := story_current()
	return story_seen and not c.is_empty() and not c.get("step", false) and story_progress() >= int(c.need)


func _story_event(id: String, n: int) -> void:
	var c := story_current()
	if c.is_empty() or not story_seen or c.goal != id or story_have >= int(c.need):
		return
	story_have = mini(int(c.need), story_have + n)
	if c.get("step", false):
		_story_step_check()
	elif story_have >= int(c.need):
		message.emit("이야기 목표 완료: %s! '할 일'에서 보상을 받아요" % c.title)


func claim_story() -> bool:
	if not story_ready():
		return false
	var c := story_current()
	var r: Dictionary = c.reward
	_give_items(r)
	message.emit("이야기 '%s' 보상: %s" % [c.title, GameData.reward_text(r)])
	story_chapter += 1
	story_seen = false
	story_have = 0
	story_step = 0
	_skip_done_east()
	save_game()
	return true


func _skip_done_east() -> void:
	## 옛 저장에서 숲 너머를 이미 해서 땅이 열려 있으면, 9장 뒤로 옮긴 숲 너머는 건너뛰어요
	if story_chapter == expand_chapter() and not story_seen and expansion_open():
		story_chapter += 1


# ---------------- 계절 축제 ----------------

func festival_season() -> String:
	## 지금 열린 축제의 계절 (안 열렸으면 "")
	var d := date_info()
	if d.month % 3 != 1 or level < GameData.FESTIVAL_LEVEL:
		return ""
	return d.season


func festival_info() -> Dictionary:
	var s := festival_season()
	return GameData.FESTIVALS[s] if s != "" else {}


func _festival_sync() -> void:
	## 새 축제가 열리면 점수를 처음부터 모아요
	var s := festival_season()
	if s == "":
		return
	var d := date_info()
	var id := "%d-%d" % [d.year, d.month]
	if id != festival_id:
		festival_id = id
		festival_points = 0
		festival_claimed = 0
		contest_best = 0


func festival_give(item: String, count := 1) -> bool:
	_festival_sync()
	var f := festival_info()
	if f.is_empty() or not f.items.has(item):
		return false
	count = mini(count, inventory.get(item, 0))
	if count <= 0:
		Sfx.play("nope")
		message.emit("낼 %s 가 없어요" % GameData.item_name(item))
		return false
	inventory[item] -= count
	var got: int = int(f.items[item]) * count
	festival_points += got
	Sfx.play("coin")
	message.emit("%s 에 %s %d개를 냈어요 (+%d점)" % [f.name, GameData.item_name(item), count, got])
	save_game()
	return true


func festival_tier_ready() -> bool:
	_festival_sync()
	if festival_season() == "" or festival_claimed >= GameData.FESTIVAL_TIERS.size():
		return false
	return festival_points >= int(GameData.FESTIVAL_TIERS[festival_claimed].points)


func festival_tier_reward(i: int) -> Dictionary:
	var tier: Dictionary = GameData.FESTIVAL_TIERS[i]
	var r: Dictionary = tier.reward.duplicate()
	if tier.get("deco", false):
		var s := festival_season()
		if s != "":
			r[GameData.FESTIVAL_DECO[s]] = 1
	return r


func claim_festival() -> bool:
	if not festival_tier_ready():
		return false
	var r := festival_tier_reward(festival_claimed)
	festival_claimed += 1
	_give_items(r)
	message.emit("%s 보상: %s" % [festival_info().name, GameData.reward_text(r)])
	save_game()
	return true


# ---------------- 작물 품평회 (축제 때) ----------------
# 낸 작물로 상을 받아요: 중 등급 동상, 상 등급 은상, 거대 작물 금상. 축제마다 더 높은 상을 받을 때만 상품을 줘요

func contest_entry_rank(crop_id: String, giant: bool) -> int:
	## 이 작물을 내면 받을 상 (1 동, 2 은, 3 금, 0 못 냄)
	if giant:
		return 3 if int(giants.get(crop_id, 0)) > 0 else 0
	var g := grade_counts(crop_id)
	if g[2] > 0:
		return 2
	if g[1] > 0:
		return 1
	return 0


func contest_enter(crop_id: String, giant := false) -> bool:
	_festival_sync()
	if festival_season() == "":
		return false
	var rank := contest_entry_rank(crop_id, giant)
	if rank == 0:
		Sfx.play("nope")
		message.emit("품평회에는 중 등급 이상만 낼 수 있어요" if not giant else "거대 작물이 없어요")
		return false
	if rank <= contest_best:
		Sfx.play("nope")
		message.emit("이번 축제에서는 벌써 %s을 받았어요. 더 좋은 작물을 내 보세요" % GameData.CONTEST_RANKS[contest_best - 1])
		return false
	var cname: String = GameData.CROPS[crop_id].name
	if giant:
		giants[crop_id] = int(giants[crop_id]) - 1
		if giants[crop_id] <= 0:
			giants.erase(crop_id)
	else:
		grades[crop_id][rank] -= 1
		inventory[crop_id] = int(inventory.get(crop_id, 0)) - 1
	var prize := {}
	for i in range(contest_best, rank):  # 건너뛴 상의 상품도 같이 줘요
		for k in GameData.CONTEST_PRIZES[i]:
			prize[k] = int(prize.get(k, 0)) + int(GameData.CONTEST_PRIZES[i][k])
	contest_best = rank
	_give_items(prize)
	Sfx.play("levelup")
	message.emit("품평회 %s! %s%s (%s)" % [GameData.CONTEST_RANKS[rank - 1], "거대 " if giant else ("상 등급 " if rank == 2 else "중 등급 "), cname, GameData.reward_text(prize)])
	quest_event("contest")
	save_game()
	return true


# ---------------- 너구리 상인 ----------------

func raccoon_here() -> bool:
	if level < GameData.RACCOON_LEVEL or not tutorial_over or not has_building("market"):
		return false
	return fmod(total_seconds, GameData.RACCOON_CYCLE) < GameData.RACCOON_STAY


func raccoon_left() -> float:
	## 너구리가 떠나기까지 남은 초
	return maxf(0.0, GameData.RACCOON_STAY - fmod(total_seconds, GameData.RACCOON_CYCLE))


var ox_owned := false        # 상점에서 쟁기 소를 샀는지 (연구만 해서는 안 와요)
var talking_npc := ""       # 지금 대화 창이 열린 이웃 (그림이 말하는 모습이 돼요)


func chef_here() -> bool:
	## 펠 셰프는 부엌을 짓고 인사한 뒤부터 부엌 옆에 있어요
	return chef_met and has_building("kitchen")


func chef_tile() -> Vector2i:
	## 부엌 오른쪽 아래 빈 풀밭이나 길 (밭이 아닌 곳)
	var k := building_tile("kitchen")
	for off in [Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 2), Vector2i(0, 2), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(2, 2), Vector2i(1, -1)]:
		var p: Vector2i = k + off
		var t = tiles.get(p)
		if t != null and t.ground in ["grass", "path"] and t.obstacle == "" and p != turtle_tile and not tile_hidden(p):
			return p
	return npc_spot_near(k + Vector2i(1, 1), [])


func deco_price(id: String) -> int:
	var p := int(GameData.DECOS[id].price)
	return int(round(p * 0.9)) if hearts("beaver") >= 6 else p  # 비버 목수 하트 6


# ---------------- 비버 목수, 다람쥐 꼬마 (Lv12~) ----------------
# 비버는 12장(비버 목수)을 본 뒤부터 연구소 옆에, 다람쥐는 13장 뒤부터 낮에만 집 앞에 있어요.

func beaver_here() -> bool:
	return tutorial_over and level >= 12 and story_chapter >= 11 and has_building("lab")


func squirrel_here() -> bool:
	return tutorial_over and level >= 13 and story_chapter >= 12 and not is_night()


func _free_spot(base: Vector2i, offs: Array, avoid: Array) -> Vector2i:
	for off in offs:
		var p: Vector2i = base + off
		var t = tiles.get(p)
		if t != null and t.ground in ["grass", "path"] and t.obstacle == "" and t.crop == "" and p != turtle_tile and not p in avoid and not tile_hidden(p):
			return p
	return npc_spot_near(base + offs[0], avoid)


func npc_spot_near(c: Vector2i, avoid: Array) -> Vector2i:
	## 정해 둔 자리가 모두 막혔을 때: c 에서 가까운 빈 풀밭·길 칸 (건물 뒤에 가려지지 않는 곳)
	for r in range(1, 10):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p := c + Vector2i(dx, dy)
				if npc_can_stand(p, false) and p != turtle_tile and not p in avoid and not tile_hidden(p):
					return p
	return c


func beaver_tile() -> Vector2i:
	## 연구소 앞 빈 풀밭이나 길
	return _free_spot(building_tile("lab"), [Vector2i(2, 1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, 2), Vector2i(-1, 0), Vector2i(2, 2)],
			[chef_tile() if chef_here() else Vector2i(-999, -999), raccoon_tile() if raccoon_here() else Vector2i(-999, -999)])


func squirrel_tile() -> Vector2i:
	## 집 앞 빈 풀밭이나 길
	var h: Vector2i = HOUSE_RECT.position
	return _free_spot(h, [Vector2i(HOUSE_RECT.size.x, HOUSE_RECT.size.y - 1), Vector2i(HOUSE_RECT.size.x, 0), Vector2i(-1, HOUSE_RECT.size.y - 1),
			Vector2i(HOUSE_RECT.size.x + 1, 1), Vector2i(0, HOUSE_RECT.size.y), Vector2i(-1, 0)], [PLAYER_START, beaver_tile() if beaver_here() else Vector2i(-999, -999)])


func raccoon_tile() -> Vector2i:
	## 공판장 옆 빈 풀밭이나 길 (거북 할아버지 자리는 피해요)
	var m := building_tile("market")
	for off in [Vector2i(2, 1), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(2, 2), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 2)]:
		var p: Vector2i = m + off
		var t = tiles.get(p)
		if t != null and t.ground in ["grass", "path"] and t.obstacle == "" and t.crop == "" and p != turtle_tile and not tile_hidden(p):
			return p
	return npc_spot_near(m + Vector2i(1, 1), [])


func _raccoon_sync() -> void:
	var v := int(total_seconds / GameData.RACCOON_CYCLE)
	if v != raccoon_visit:
		raccoon_visit = v
		raccoon_sold = {}
		raccoon_bought = 0


func raccoon_wants() -> String:
	## 이번에 너구리가 찾는 물건 (풀린 작물과 동물 생산품 가운데 하나)
	var pool := []
	for id in GameData.CROP_ORDER:
		if level >= GameData.CROPS[id].unlock_level:
			pool.append(id)
	for a in GameData.ANIMALS.values():
		if level >= a.unlock_level:
			pool.append(a.product)
	var v := int(total_seconds / GameData.RACCOON_CYCLE)
	return pool[(v * 7 + 3) % pool.size()]


func raccoon_price(item: String) -> int:
	var rate: float = GameData.RACCOON_BUY_RATE * (1.1 if hearts("raccoon") >= 6 else 1.0)  # 너구리 하트 6
	return int(round(sell_price(item) * rate))


func raccoon_sold_count(id: String) -> int:
	_raccoon_sync()
	return int(raccoon_sold.get(id, 0))


func raccoon_buy_left() -> int:
	_raccoon_sync()
	return GameData.RACCOON_BUY_LIMIT - raccoon_bought


func raccoon_buy(i: int) -> bool:
	## 너구리에게서 물건 사기
	_raccoon_sync()
	if not raccoon_here():
		return false
	var it: Dictionary = GameData.RACCOON_SELLS[i]
	if raccoon_sold_count(it.id) >= int(it.limit):
		Sfx.play("nope")
		message.emit("너구리: 그건 다 팔렸어요! 다음에 또 가져올게요")
		return false
	if GameData.DECOS.has(it.id) and level < int(GameData.DECOS[it.id].level):
		Sfx.play("nope")
		message.emit("너구리: 그건 Lv.%d 부터 팔 수 있어요" % GameData.DECOS[it.id].level)
		return false
	if coins < int(it.price):
		Sfx.play("nope")
		message.emit("코인이 부족해요 (%d 필요)" % it.price)
		return false
	coins -= int(it.price)
	raccoon_sold[it.id] = raccoon_sold_count(it.id) + 1
	_give_items(it.give)
	message.emit("너구리: 고마워요! %s 를 드렸어요" % it.name)
	save_game()
	return true


func raccoon_sell(count := 1) -> bool:
	## 너구리가 찾는 물건을 두 배 값에 팔기
	_raccoon_sync()
	if not raccoon_here():
		return false
	var item := raccoon_wants()
	count = mini(count, mini(inventory.get(item, 0), raccoon_buy_left()))
	if count <= 0:
		Sfx.play("nope")
		message.emit("팔 %s 가 없어요" % GameData.item_name(item) if raccoon_buy_left() > 0 else "너구리: 이번엔 충분히 샀어요!")
		return false
	inventory[item] -= count
	raccoon_bought += count
	var got := count * raccoon_price(item)
	coins += got
	Sfx.play("coin")
	message.emit("너구리에게 %s %d개를 팔았어요 (+%d 코인)" % [GameData.item_name(item), count, got])
	quest_event("sell", count)
	save_game()
	return true


func _give_items(r: Dictionary) -> void:
	## _give 에 더해 장식도 가방에 넣어요
	_give(r)
	for k in r:
		if GameData.DECOS.has(k):
			inventory[k] = inventory.get(k, 0) + int(r[k])


func _give(r: Dictionary) -> void:
	coins += int(r.get("coins", 0))
	if r.has("fertilizer"):
		inventory["fertilizer"] = inventory.get("fertilizer", 0) + int(r.fertilizer)
	if r.has("energy"):
		var cap := maxi(food_cap(), max_energy() + int(r.energy))
		energy = maxi(energy, mini(cap, energy + int(r.energy)))  # 가득 차 있어도 넘쳐서 받아요
	Sfx.play("reward")
	if r.has("xp"):
		add_xp(int(r.xp))


# ---------------- 요리 ----------------

func knows_skill(id: String) -> bool:
	return researched(id)


# ---------------- 스프링클러 ----------------

func sprinkler_radius(id: String) -> int:
	return 2 if id == "deco_sprinkler2" else (1 if id == "deco_sprinkler" else 0)


func _sprinkler_tiles() -> Array:
	## [[칸, 반지름], ...] 스프링클러가 놓인 칸
	var out := []
	for p in tiles:
		var r := sprinkler_radius(str(tiles[p].obstacle))
		if r > 0:
			out.append([p, r])
	return out


func _sprinkled_soil() -> Array:
	## 스프링클러 물이 닿는 밭 (겹쳐도 한 번만)
	var seen := {}
	for e in _sprinkler_tiles():
		var p: Vector2i = e[0]
		var r: int = e[1]
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q: Vector2i = p + Vector2i(dx, dy)
				var t = tiles.get(q)
				if t != null and t.ground == "soil":
					seen[q] = t
	return seen.values()


func _run_sprinklers(seconds: float, soil: Array) -> void:
	## 스프링클러 둘레의 마른 밭에 5초마다 물을 줘요 (반쯤 마르면 다시)
	## 꺼 둔 시간을 한꺼번에 흘릴 때도 조각마다 부르니까 그동안 계속 물을 줘요
	if soil.is_empty():
		_sprinkler_timer = 0.0
		return
	_sprinkler_timer -= seconds
	if _sprinkler_timer > 0.0:
		return
	_sprinkler_timer = 5.0
	for t in soil:
		if water_need(t):  # 작물에 맞게 알아서 (과습은 안 만들어요)
			t.moisture = minf(100.0, t.moisture + GameData.WATER_ADD)
			if t.crop != "" and trial_step("sprinkler") == "watch":
				trial_event("sprinkler", "watch")


# ---------------- 연구소 ----------------

func researched(id: String) -> bool:
	return research_done.get(id, false)


func research_info(id: String) -> Dictionary:
	for r in GameData.RESEARCH:
		if r.id == id:
			return r
	return {}


func till_cost() -> int:
	return 1 if researched("sturdy_hoe") else GameData.TILL_COST


func fertilizer_amount() -> int:
	return 80 if researched("rich_fertilizer") else GameData.FERTILIZER_AMOUNT


func animal_max(kind: String) -> int:
	var home: String = GameData.ANIMALS[kind].home
	return (int(GameData.ANIMALS[kind].max) + upgrade_bonus(home)) * building_count(home)


# ---------------- 건물 업그레이드 ----------------

func upgrade_level(kind: String) -> int:
	return int(building_upgrades.get(kind, 0))


func next_upgrade(kind: String) -> Dictionary:
	## 다음에 살 업그레이드 (다 했으면 빈 사전)
	var list: Array = GameData.UPGRADES.get(kind, [])
	var i := upgrade_level(kind)
	return list[i] if i < list.size() else {}


func upgrades_total() -> int:
	var n := 0
	for k in GameData.UPGRADE_ORDER:
		n += upgrade_level(k)
	return n


func upgrades_max() -> int:
	var n := 0
	for k in GameData.UPGRADE_ORDER:
		n += GameData.UPGRADES[k].size()
	return n


func upgrade_bonus(home: String) -> int:
	## 닭장/축사 넓히기로 늘어난, 건물 하나에 더 들어가는 마리 수
	var n := 0
	var list: Array = GameData.UPGRADES.get(home, [])
	for i in mini(upgrade_level(home), list.size()):
		n += int(list[i].get("add", 0))
	return n


func can_upgrade(kind: String) -> String:
	var u := next_upgrade(kind)
	if u.is_empty():
		return "끝까지 업그레이드했어요"
	if not has_building(kind):
		return "%s 먼저 지어요" % josa(GameData.BUILDING_NAMES[kind], "을를")
	if level < int(u.level):
		return "Lv.%d 부터 할 수 있어요" % int(u.level)
	if u.has("research") and not researched(str(u.research)):
		return "연구소에서 '%s' 먼저 연구해요" % research_name(str(u.research))
	if coins < int(u.price):
		return "코인이 부족해요 (%d 필요)" % int(u.price)
	return ""


func buy_upgrade(kind: String) -> bool:
	var why := can_upgrade(kind)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	var u := next_upgrade(kind)
	coins -= int(u.price)
	building_upgrades[kind] = upgrade_level(kind) + 1
	Sfx.play("build")
	tile_event.emit(building_tile(kind), "harvest", u.name)
	message.emit("%s 완료! %s" % [u.name, u.desc])
	quest_event("upgrade")
	save_game()
	return true


func stoves() -> int:
	## 부엌 화덕 수
	return 1 + upgrade_level("kitchen")


func cooking_ready() -> bool:
	return (cooking.recipe != "" and cooking.left <= 0.0) or (cooking2.recipe != "" and cooking2.left <= 0.0)


func free_stove() -> int:
	## 빈 화덕 번호 (1, 2). 없으면 0
	if cooking.recipe == "":
		return 1
	if stoves() >= 2 and cooking2.recipe == "":
		return 2
	return 0


func building_count(base: String) -> int:
	## 이 종류 건물이 몇 개 있나요 (닭장, 축사는 여러 개 지을 수 있어요)
	var n := 0
	for k in _bpos:
		if GameData.bkind(k) == base:
			n += 1
	return n


func next_building_id(base: String) -> String:
	## 새로 지을 건물 이름: 처음은 "coop", 그다음 "coop#2", "coop#3"...
	if not _bpos.has(base):
		return base
	var n := 2
	while _bpos.has("%s#%d" % [base, n]):
		n += 1
	return "%s#%d" % [base, n]


# ---------------- 건물마다 따로 사는 동물 (2026-12-02 사용자) ----------------
# 동물마다 사는 건물(bld: "barn", "barn#2" ...)이 있어요. 새로 지은 건물은 비어 있고, 동물 창에서 옮길 수 있어요

func home_buildings(home: String) -> Array:
	## 이 종류 건물 id 목록 (지은 순서: "coop", "coop#2", ...)
	var ids: Array = []
	for k in _bpos:
		if GameData.bkind(k) == home:
			ids.append(k)
	ids.sort_custom(func(a, b): return (int(a.get_slice("#", 1)) if a.contains("#") else 1) < (int(b.get_slice("#", 1)) if b.contains("#") else 1))
	return ids


func building_number(bld: String) -> int:
	return int(bld.get_slice("#", 1)) if bld.contains("#") else 1


func building_cap(home: String) -> int:
	## 건물 하나에 들어가는 동물 수
	for kind in GameData.ANIMALS:
		if GameData.ANIMALS[kind].home == home:
			return int(GameData.ANIMALS[kind].max) + upgrade_bonus(home)
	return 0


func animals_in(bld: String) -> Array:
	return animals.filter(func(a): return str(a.get("bld", "")) == bld)


func free_building(home: String, prefer := "") -> String:
	## 자리가 남은 건물 (prefer 가 비어 있으면 그걸 먼저). 없으면 ""
	if prefer != "" and GameData.bkind(prefer) == home and _bpos.has(prefer) and animals_in(prefer).size() < building_cap(home):
		return prefer
	for b in home_buildings(home):
		if animals_in(b).size() < building_cap(home):
			return b
	return ""


func _assign_buildings() -> void:
	## 사는 건물이 없거나 없어진 동물은 자리가 남은 건물에 (옛 저장은 앞 건물부터 채워요)
	for a in animals:
		var home: String = GameData.ANIMALS[a.kind].home
		var b := str(a.get("bld", ""))
		if b != "" and _bpos.has(b) and GameData.bkind(b) == home:
			continue
		a.bld = ""
		var f := free_building(home)
		if f == "":
			var all := home_buildings(home)
			f = all[0] if not all.is_empty() else ""
		a.bld = f


func move_animal(id: int, to: String) -> bool:
	## 같은 종류의 다른 건물로 옮겨요
	var a := animal_by_id(id)
	if a.is_empty() or not _bpos.has(to) or GameData.bkind(to) != GameData.ANIMALS[a.kind].home or str(a.get("bld", "")) == to:
		return false
	var home: String = GameData.ANIMALS[a.kind].home
	if animals_in(to).size() >= building_cap(home):
		Sfx.play("nope")
		message.emit("%s %d 에는 자리가 없어요" % [GameData.BUILDING_NAMES[home], building_number(to)])
		return false
	a.bld = to
	Sfx.play("click")
	message.emit("%s 를 %s %d 로 옮겼어요" % [a.name, GameData.BUILDING_NAMES[home], building_number(to)])
	save_game()
	return true


# ---------------- 밖에 내보내기 (방사) ----------------
# 닭장은 4마리, 축사는 2마리까지만 밖에 나와 돌아다녀요. 나머지는 집 안에 있어요 (생산은 똑같이 해요)

func roaming_count(home: String, except_id := -1) -> int:
	var n := 0
	for a in animals:
		if GameData.ANIMALS[a.kind].home == home and a.get("out", false) and int(a.id) != except_id:
			n += 1
	return n


func set_animal_out(id: int, out: bool) -> bool:
	var a := animal_by_id(id)
	if a.is_empty():
		return false
	var home: String = GameData.ANIMALS[a.kind].home
	if out and roaming_count(home, id) >= int(GameData.ROAM_MAX[home]):
		Sfx.play("nope")
		message.emit("밖에는 %d마리까지만 나와요. 다른 동물을 먼저 집에 들여요" % GameData.ROAM_MAX[home])
		return false
	a.out = out
	a.kept_in = not out  # 직접 들인 동물은 자리가 비어도 알아서 안 나와요
	Sfx.play(a.kind, -6.0)
	message.emit(("%s 가 밖으로 나갔어요!" if out else "%s 가 집 안으로 들어갔어요") % a.name)
	return true


func _fill_roamers() -> void:
	## 밖 자리가 비면 집 안 동물이 알아서 나와요 (새로 들인 동물, 옛 저장)
	for a in animals:
		if not a.has("out"):
			a.out = false
	for a in animals:
		var home: String = GameData.ANIMALS[a.kind].home
		if not a.out and not a.get("kept_in", false) and roaming_count(home) < int(GameData.ROAM_MAX[home]):
			a.out = true


func dish_energy(recipe_id: String) -> int:
	var e := float(GameData.RECIPES[recipe_id].energy)
	if researched("master_chef"):
		e *= 1.25
	if hearts("chef") >= 6:
		e *= 1.1  # 펠 셰프 하트 6
	return int(round(e))


func research_cost(id: String) -> int:
	var c := int(research_info(id).get("cost", 0))
	return int(round(c * 0.9)) if hearts("owl") >= 6 else c  # 부엉이 박사 하트 6


func can_research(id: String) -> String:
	## 연구할 수 있으면 "", 아니면 이유
	var r := research_info(id)
	if r.is_empty():
		return "없는 연구예요"
	if researched(id):
		return "이미 배웠어요"
	if not has_building("lab"):
		return "상점에서 연구소를 먼저 지어요 (Lv.%d)" % GameData.BUILDING_INFO.lab.level
	if level < int(r.level):
		return "Lv.%d 부터 연구할 수 있어요" % r.level
	var miss := research_missing(id)
	if miss != "":
		return "먼저 '%s'를 배워야 해요" % research_info(miss).name
	if research_now.id != "":
		return "지금은 %s 를 연구하고 있어요" % research_info(research_now.id).name
	if coins < research_cost(id):
		return "코인이 부족해요 (%d 필요)" % research_cost(id)
	return ""


func start_research(id: String) -> bool:
	var why := can_research(id)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	var r := research_info(id)
	coins -= research_cost(id)
	research_now = {"id": id, "left": float(r.seconds)}
	Sfx.play("coin")
	message.emit("부엉이 박사가 %s 를 연구하기 시작했어요" % r.name)
	tip_mark("lab")
	tip_mark(id)
	if trial_step("cook") == "research" and research_done.is_empty():
		# 첫 연구(굽기): 박사가 처음 한 번은 공짜로 금방 끝내 줘요 (2026-12-03 사용자)
		coins += research_cost(id)
		research_now.left = 0.0
		message.emit("부엉이 박사: 처음이니 내가 도와주지, 부엉! %s 연구 끝!" % r.name)
	if float(r.seconds) <= 0.0 or float(research_now.left) <= 0.0:
		_finish_research()
	save_game()
	return true


func _finish_research() -> void:
	var id: String = research_now.id
	if id == "":
		return
	research_done[id] = true
	research_now = {"id": "", "left": 0.0}
	if id in ["sprinkler", "ox"]:
		trial_event(id, "research")
	if id == "grill":
		trial_event("cook", "research")
	quest_event("research")
	Sfx.play("chime")
	# 큰 창 대신 날씨 밑 '연구가 다 되었어요' 알림과 연구소 위 느낌표로 알려요 (hud._update_lab_notice)
	tile_event.emit(building_tile("lab"), "harvest", research_info(id).name)


func research_missing(id: String) -> String:
	## 갈래 나무에서 아직 안 배운 앞 연구 ("" = 다 배움)
	for need in GameData.RESEARCH_NEEDS.get(id, []):
		if not researched(need):
			return need
	return ""


func research_open(id: String) -> bool:
	## 레벨도 되고 앞 연구도 다 배워서 지금 연구할 수 있는 자리인지 (코인, 다른 연구 중인지는 안 봐요)
	return not researched(id) and level >= int(research_info(id).get("level", 99)) and research_missing(id) == ""


func research_ready_count() -> int:
	## 지금 레벨에서 연구할 수 있는데 아직 안 한 연구 수 (연구소 위 느낌표)
	var n := 0
	for r in GameData.RESEARCH:
		if research_open(r.id) and research_now.id != r.id:
			n += 1
	return n


func recipe_known(recipe_id: String) -> bool:
	## 목록에 보이는 레시피인지 (숨은 레시피는 찾아야 보여요)
	return not GameData.RECIPES[recipe_id].get("secret", false) or discovered.get(recipe_id, false)


func skill_scene_pending() -> String:
	## 연구를 마쳤는데 아직 장면을 안 본 것 ("" = 없음). 굽기는 처음부터 알아요
	if not intro_seen or not tutorial_over:
		return ""
	for r in GameData.RESEARCH:
		if r.id != "grill" and researched(r.id) and not skills_seen.get(r.id, false):
			return r.id
	return ""


func skill_mark_seen(id: String) -> void:
	skills_seen[id] = true
	save_game()


# ---------------- 마음대로 요리: 아는 기술 + 재료 1개 ----------------

func free_ingredients() -> Array:
	return GameData.CROP_ORDER + GameData.PRODUCT_ORDER


func free_match(skill: String, item: String) -> String:
	## 이 기술 + 재료가 바로 되는 레시피와 같으면 그 레시피 (아니면 "")
	for id in GameData.RECIPE_ORDER:
		var r: Dictionary = GameData.RECIPES[id]
		if r.skill == skill and r.seconds <= 0.0 and r.needs.size() == 1 and int(r.needs.get(item, 0)) == 1:
			return id
	return ""


func free_dish(skill: String, item: String) -> Dictionary:
	## {"name": "수박 찜", "energy": 45, "recipe": ""}. recipe 가 있으면 진짜 레시피 요리가 나와요
	var rid := free_match(skill, item)
	if rid != "" and level >= int(GameData.RECIPES[rid].unlock_level):
		var r: Dictionary = GameData.RECIPES[rid]
		var shown: bool = recipe_known(rid)
		return {"name": r.name if shown else "???", "energy": int(r.energy), "recipe": rid}
	var sk: Dictionary = GameData.SKILLS[skill]
	var price: float = GameData.CROPS[item].sell if GameData.CROPS.has(item) else GameData.PRODUCTS[item].sell
	return {"name": "%s %s" % [GameData.item_name(item), sk.suffix], "energy": int(round(3 + price * float(sk.mult))), "recipe": ""}


func can_free_cook(skill: String, item: String) -> String:
	if not GameData.SKILLS.has(skill) or not knows_skill(skill):
		return "아직 그 기술을 몰라요"
	if inventory.get(item, 0) <= 0:
		return "%s 가 없어요" % GameData.item_name(item)
	if free_dish(skill, item).recipe == "" and energy >= food_cap():
		return "배가 불러서 더는 못 먹겠어요"
	return ""


func free_cook(skill: String, item: String) -> Dictionary:
	## 마음대로 요리. 레시피와 맞으면 그 요리를 가방에, 아니면 그 자리에서 먹어요. 결과를 돌려줘요 (실패하면 빈 사전)
	var why := can_free_cook(skill, item)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return {}
	var d := free_dish(skill, item)
	inventory[item] -= 1
	Sfx.play("cook")
	quest_event("cook")
	if d.recipe != "":
		var rid: String = d.recipe
		var r: Dictionary = GameData.RECIPES[rid]
		inventory[rid] = inventory.get(rid, 0) + 1
		cooked[rid] = true
		book_add("dish", rid)
		quest_event("cook_" + rid)
		d.name = r.name
		if r.get("secret", false) and not discovered.get(rid, false):
			discovered[rid] = true
			d["new"] = true
			message.emit("새 레시피 발견! %s (경험치 +%d)" % [r.name, r.xp + 10])
			add_xp(r.xp + 10)
		else:
			message.emit("%s 완성! 가방에 넣었어요" % r.name)
			add_xp(r.xp)
		return d
	energy = maxi(energy, mini(food_cap(), energy + int(d.energy)))
	book_free["%s:%s" % [skill, item]] = true
	quest_event("eat")
	d["talk"] = GameData.FREE_COOK_TALK[randi() % GameData.FREE_COOK_TALK.size()]
	message.emit("%s 냠냠! 에너지 +%d" % [d.name, d.energy])
	return d


func can_cook(recipe_id: String) -> String:
	## 요리할 수 있으면 "", 아니면 안 되는 이유. "free:<기술>:<재료>" 는 마음대로 요리
	if recipe_id.begins_with("free:"):
		var parts := recipe_id.split(":")
		return can_free_cook(parts[1], parts[2])
	var r: Dictionary = GameData.RECIPES[recipe_id]
	if not recipe_known(recipe_id):
		return "아직 모르는 레시피예요"
	if level < r.unlock_level:
		return "Lv.%d 부터 만들 수 있어요" % r.unlock_level
	if not knows_skill(r.skill):
		return "%s 를 배워야 해요 (Lv.%d)" % [GameData.SKILLS[r.skill].name, GameData.SKILLS[r.skill].level]
	for item in r.needs:
		if inventory.get(item, 0) < r.needs[item]:
			return "%s %d개가 필요해요" % [GameData.item_name(item), r.needs[item]]
	if cook_seconds(recipe_id) > 0.0 and free_stove() == 0:
		if stoves() >= 2:
			return "화덕 두 개가 다 차 있어요"
		return "화덕에서 %s 가 끓고 있어요" % GameData.RECIPES[cooking.recipe].name
	return ""


func cook(recipe_id: String) -> bool:
	if recipe_id.begins_with("free:"):
		var parts := recipe_id.split(":")
		var res := free_cook(parts[1], parts[2])
		if not res.is_empty():
			free_cooked.emit(res)
		return not res.is_empty()
	var r: Dictionary = GameData.RECIPES[recipe_id]
	var why := can_cook(recipe_id)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	for item in r.needs:
		inventory[item] -= r.needs[item]
	var secs := cook_seconds(recipe_id)
	var first: bool = not cooked.get(recipe_id, false)
	cooked[recipe_id] = true
	if first and recipe_id != "roast_turnip":
		note_recent("cook", recipe_id)
	Sfx.play("cook")
	trial_event("cook", "cook")
	quest_event("cook")
	quest_event("cook_" + recipe_id)
	if secs <= 0.0:
		inventory[recipe_id] = inventory.get(recipe_id, 0) + 1
		book_add("dish", recipe_id)
		message.emit("%s 완성! 가방에 넣었어요" % r.name)
		add_xp(r.xp)
	else:
		if free_stove() == 2:
			cooking2 = {"recipe": recipe_id, "left": secs}
		else:
			cooking = {"recipe": recipe_id, "left": secs}
		if first and secs >= GameData.FIRST_COOK_SECONDS:
			message.emit("처음 만드는 %s! 이리저리 궁리하느라 %d분 걸려요. 다음부턴 금방이에요" % [r.name, int(secs / 60.0)])
		else:
			message.emit("%s 를 화덕에 올렸어요. %d초 뒤에 꺼내요" % [r.name, int(secs)])
	return true


func cook_seconds(recipe_id: String) -> float:
	## 이 요리를 지금 만들면 걸리는 시간. 0 = 바로 완성
	var r: Dictionary = GameData.RECIPES[recipe_id]
	if not cooked.get(recipe_id, false) and not recipe_id in GameData.FIRST_COOK_FREE:
		return GameData.FIRST_COOK_SECONDS  # 처음 만드는 요리: 5분
	return GameData.COOK_SECONDS if float(r.seconds) > 0.0 else 0.0


func collect_cooking() -> void:
	## 다 익은 화덕 요리를 꺼내요 (화덕이 두 개면 둘 다)
	for k in 2:
		var ck: Dictionary = cooking if k == 0 else cooking2
		if ck.recipe == "" or ck.left > 0.0:
			continue
		var id: String = ck.recipe
		var r: Dictionary = GameData.RECIPES[id]
		inventory[id] = inventory.get(id, 0) + 1
		if k == 0:
			cooking = {"recipe": "", "left": 0.0}
		else:
			cooking2 = {"recipe": "", "left": 0.0}
		message.emit("%s 완성! 가방에 넣었어요" % r.name)
		book_add("dish", id)
		tile_event.emit(building_tile("kitchen"), "harvest", "+%d XP" % r.xp)
		add_xp(r.xp)


func eat(recipe_id: String) -> void:
	var r: Dictionary = GameData.RECIPES[recipe_id]
	if inventory.get(recipe_id, 0) <= 0:
		return
	if energy >= food_cap():
		Sfx.play("nope")
		message.emit("배가 불러서 더는 못 먹겠어요")
		return
	inventory[recipe_id] -= 1
	var gain := dish_energy(recipe_id)
	var before := energy
	energy = maxi(energy, mini(food_cap(), energy + gain))
	if energy - before < gain:
		# 음식으로 채울 수 있는 한도(최대 에너지의 1.5배)에서 잘렸으면 실제로 찬 만큼만 알려 줘요
		message.emit("%s 냠냠! 에너지 +%d (배가 불러서 %d 까지만 찼어요)" % [r.name, energy - before, food_cap()])
	else:
		message.emit("%s 냠냠! 에너지 +%d" % [r.name, gain])
	trial_event("cook", "eat")
	quest_event("eat")
	Sfx.play("eat")


func open_expansion() -> void:
	## 확장 땅을 열어요: 구름이 걷히고 숲 사이에 길이 생겨요.
	var opened := false
	for p in tiles:
		if tiles[p].ground == "locked":
			tiles[p].ground = "grass"
			opened = true
	for g in GATE_TILES:
		if tiles.has(g) and tiles[g].ground == "forest":
			tiles[g].ground = "path"
			opened = true
	if opened:
		message.emit("동쪽 숲길이 열렸어요! 새 땅을 개척해 봐요")


# ---------------- 숲길 큰 나무 치우기 (거북 할아버지 트랙터) ----------------

var tree_push := {"tile": Vector2i(-1, -1), "t": 0.0}  # 지금 밀고 있는 나무와 지난 시간 (저장 안 함)


func tree_pushable(p: Vector2i) -> bool:
	## 서쪽 농장과 동쪽 새 땅 사이 숲줄의 큰 나무: 동쪽 땅이 열린 뒤에 치울 수 있어요 (맨 위아래 테두리는 빼고)
	var t = tiles.get(p)
	return t != null and t.ground == "forest" and p.x == FARM_W - 1 and p.y >= 1 and p.y <= LAND_H - 2 and expansion_open()


func tree_pushing() -> bool:
	return tree_push.tile.x >= 0


func push_tree(p: Vector2i) -> void:
	if not tree_pushable(p):
		return
	if tree_pushing():
		message.emit("할아버지가 아직 다른 나무를 밀고 있어요")
		return
	if not try_spend(TREE_PUSH_COST):
		return
	tree_push = {"tile": p, "t": 0.0}
	message.emit("거북 할아버지, 트랙터 출동! (에너지 -%d)" % TREE_PUSH_COST)
	Sfx.play("clear")


func _update_tree_push(delta: float) -> void:
	if not tree_pushing():
		return
	tree_push.t += delta
	if tree_push.t < TREE_PUSH_TIME:
		return
	var p: Vector2i = tree_push.tile
	tree_push = {"tile": Vector2i(-1, -1), "t": 0.0}
	if tiles.has(p) and tiles[p].ground == "forest":
		tiles[p].ground = "grass"
		tile_event.emit(p, "clear", "+%d XP" % TREE_PUSH_XP)
		Sfx.play("clear")
		message.emit("큰 나무를 치웠어요! 길이 넓어졌어요")
		add_xp(TREE_PUSH_XP)


# ---------------- 밭 가는 소 ----------------

func ox_info() -> Dictionary:
	return GameData.OX_BREEDS.get(ox_breed, GameData.OX_BREEDS.basic)


func ox_price(breed: String) -> int:
	return int(GameData.OX_BREEDS[breed].price)


func buy_ox_breed(breed: String) -> bool:
	## 더 좋은 쟁기 소로 바꾸기 (농장엔 한 마리). 처음 소는 buy_ox
	if not ox_owned:
		if breed == "basic":
			return buy_ox()
		Sfx.play("nope")
		message.emit("먼저 쟁기 소를 데려와요")
		return false
	var info: Dictionary = GameData.OX_BREEDS[breed]
	if GameData.OX_BREED_ORDER.find(breed) <= GameData.OX_BREED_ORDER.find(ox_breed):
		message.emit("지금 소가 더 좋거나 같아요")
		return false
	if level < int(info.level):
		Sfx.play("nope")
		message.emit("%s 는 Lv.%d 부터 데려와요" % [info.name, info.level])
		return false
	if coins < int(info.price):
		Sfx.play("nope")
		message.emit("코인이 부족해요 (%d 필요)" % info.price)
		return false
	coins -= int(info.price)
	var old_name: String = ox_info().name
	ox_breed = breed
	Sfx.play("reward")
	message.emit("%s 가 왔어요! %s 는 이웃 농장에서 편히 쉬어요. %s" % [info.name, old_name, info.desc])
	quest_event("ox_upgrade")
	save_game()
	return true


func has_ox() -> bool:
	return researched("ox") and ox_owned


func buy_ox() -> bool:
	## 상점에서 쟁기 소 데려오기 (연구소에서 '소 쟁기질'을 먼저 배워요)
	if ox_owned:
		message.emit("쟁기 소는 이미 농장에 있어요")
		return false
	if not researched("ox"):
		Sfx.play("nope")
		message.emit("연구소에서 '소 쟁기질'을 먼저 연구해요")
		return false
	if coins < GameData.OX_PRICE:
		Sfx.play("nope")
		message.emit("코인이 부족해요 (%d 필요)" % GameData.OX_PRICE)
		return false
	coins -= GameData.OX_PRICE
	ox_owned = true
	trial_event("ox", "buy")
	tips_done["buy_ox"] = true
	Sfx.play("reward")
	message.emit("쟁기 소가 농장에 왔어요! 수확해서 굳은 밭을 알아서 갈아 줘요")
	save_game()
	return true


func ox_job(from: Vector2) -> Vector2i:
	## 소가 갈 다음 밭: 수확해서 굳은 빈 밭 중 가장 가까운 곳. 없으면 (-999, -999)
	var best := Vector2i(-999, -999)
	var bd := 1e9
	if not has_ox():
		return best
	for p in tiles:
		var t: Dictionary = tiles[p]
		if t.ground == "soil" and t.crop == "" and not t.tilled:
			var d := from.distance_to(Vector2(p) + Vector2(0.5, 0.5))
			if d < bd:
				bd = d
				best = p
	return best


func ox_till(p: Vector2i) -> void:
	## 소가 밭을 갈아요 (에너지 안 들어요)
	var t = tiles.get(p)
	if t == null or t.ground != "soil" or t.crop != "" or t.tilled:
		return
	t.tilled = true
	var nu := int(ox_info().nutrient)
	if nu > 0:
		t.nutrient = mini(100, int(t.nutrient) + nu)
	tile_event.emit(p, "clear", "음매~")
	Sfx.play("clear")
	trial_event("ox", "till")


func dev_level_up() -> void:
	## 테스트 버튼: 다음 레벨까지 경험치를 채워요 (레벨업 창, 보상, 해금은 평소와 같아요)
	if level < GameData.MAX_LEVEL:
		add_xp(GameData.LEVEL_XP[level] - xp)


func dev_fill() -> void:
	## 테스트 버튼: 에너지 가득 + 코인 더하기
	energy = maxi(energy, max_energy())
	energy_timer = 0.0
	coins += GameData.DEV_COINS


func ox_catch_up() -> void:
	if not has_ox():
		return
	for t in tiles.values():
		if t.ground == "soil" and t.crop == "" and not t.tilled:
			t.tilled = true


# ---------------- 새 게임 ----------------

func new_game() -> void:
	time_offset = 0.0  # 새 게임은 진짜 세상 시계에서 시작 (배속으로 앞당긴 시간은 버려요)
	total_seconds = world_seconds()
	farm_start_day = day_index()
	level = 1
	xp = 0
	energy = max_energy()
	energy_timer = 0.0
	inventory = {}
	coins = GameData.START_COINS
	placing_field = false
	placing_deco = ""
	moving_deco = Vector2i(-1, -1)
	cooking = {"recipe": "", "left": 0.0}
	cooking2 = {"recipe": "", "left": 0.0}
	building_upgrades = {}
	bought_fields = 0
	bag_field_soil = []
	animals = []
	next_animal_id = 1
	building_flip = {}
	edit_mode = false
	moving_building = ""
	turtle_met = false
	turtle_request = 0
	friends = {}
	ox_owned = false
	ox_breed = "basic"
	breeding = []
	tutorial_talked = {}
	chef_met = false
	snack_given = false
	snack_pending = false
	recent = {}
	firsts = {}
	book = {}
	book_claimed = {}
	book_free = {}
	request_after = {"idx": -1, "day": -1}
	tiles = {}
	intro_seen = false
	tutorial_done = {}
	tips_done = {}
	tips_shown = {}
	trials = {}
	trial_done_text = ""
	fish_free_cast = false
	tours_seen = {}
	last_built = ""
	story_chapter = 0
	story_seen = false
	story_called = false
	story_step = 0
	story_have = 0
	skills_seen = {}
	research_done = {}
	research_now = {"id": "", "left": 0.0}
	discovered = {}
	cooked = {}
	festival_id = ""
	festival_points = 0
	festival_claimed = 0
	contest_best = 0
	giants = {}
	raccoon_visit = -1
	raccoon_sold = {}
	raccoon_bought = 0
	quest_date = ""
	quests = []
	quest_bonus_claimed = false
	attend_count = 0
	attend_date = ""
	tutorial_over = false
	build_by_shop = true
	owl_met = false
	placing_building = ""
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026  # 항상 같은 지도가 나오도록 고정
	for y in MAP_H:
		for x in MAP_W:
			var p := Vector2i(x, y)
			var ground := "grass"
			if y >= LAND_H - 1:
				tiles[p] = _new_tile(coast_ground(p), "")  # 서쪽 바닷가 (모래사장, 바다)
				continue
			if x == 0 or y == 0 or x == MAP_W - 1 or y == LAND_H - 1 or x == FARM_W - 1:
				ground = "forest"  # 테두리와 확장 땅 사이는 숲 (지나갈 수 없음)
			elif x >= FARM_W:
				ground = "locked"  # 확장 땅: 레벨이 오르면 열려요
			elif HOUSE_RECT.has_point(p):
				ground = "house"
			elif FIELD_RECT.has_point(p):
				ground = "soil"
			elif (y == 3 and x >= 5 and x <= 6) or (x == 6 and y >= 3 and y <= 10):
				ground = "grass"  # 예전엔 집 문에서 밭까지 길. 이제 새 게임은 길 없이 시작 (사용자 요청 2026-11-30). 장애물 없는 풀밭
			elif x == STREAM_X and y >= BACK_STREAM_FROM:
				ground = "water"
			var obstacle := ""
			var was_path := (y == 3 and x >= 5 and x <= 6) or (x == 6 and y >= 3 and y <= 10)
			if (ground == "grass" and not was_path) or ground == "locked":
				# 확장 땅은 장애물이 빽빽, 아래쪽과 오른쪽은 많고, 집 주변은 조금만
				var wild := y >= 12 or (x >= 13 and y >= 6)
				var chance := 0.05
				if ground == "locked":
					chance = 0.6
				elif wild:
					chance = 0.45
				if rng.randf() < chance:
					var r := rng.randf()
					obstacle = "weed" if r < 0.6 else ("stump" if r < 0.85 else "rock")
			tiles[p] = _new_tile(ground, obstacle)
			tiles[p].tilled = ground == "soil"  # 처음 밭은 갈아 둔 상태
	_place_buildings()
	save_game()


func _place_buildings() -> void:
	## 야외 부엌과 공판장 자리. 이미 있으면(옮겨 둔 자리) 그대로 둬요. 옛 저장 파일에도 넣어 줘요
	_shape_waterside()
	_bpos = {}
	_fix_building_sizes()
	if build_by_shop:
		# 새 방식: 건물은 상점에서 사서 지어요. 추천 자리(집 앞, 길 끝)만 깨끗이 치워 둬요
		if tiles.has(TURTLE_HOME) and tiles[TURTLE_HOME].ground == "grass":
			tiles[TURTLE_HOME].obstacle = ""
		for kind in ["kitchen", "market"]:
			if not _bpos.has(kind):
				for q in building_cells(BUILDING_HOME[kind]):
					var tq = tiles.get(q)
					if tq != null and tq.ground == "grass" and not is_deco(tq):
						tq.obstacle = ""
		return
	for pair in [[KITCHEN_TILE, "kitchen"], [MARKET_TILE, "market"]]:
		if not _bpos.has(pair[1]):
			if tiles.has(TURTLE_HOME) and tiles[TURTLE_HOME].ground == "grass":
				tiles[TURTLE_HOME].obstacle = ""
			var at: Vector2i = pair[0]
			for q in building_cells(at):
				var tq = tiles.get(q)
				if tq != null and tq.ground == "grass":
					tq.obstacle = ""
			if can_place_building(at):
				_set_building(pair[1], at)
			else:
				_add_building(pair[1], at, false)
	_unlock_buildings()


func coast_ground(p: Vector2i) -> String:
	## 바닷가 줄(17줄부터)의 땅: 모래사장, 개울 끝, 얕은 바다, 깊은 바다
	if p.y >= SEA_ROW + 1:
		return "deep_sea"
	if p.y == SEA_ROW:
		return "sea"
	if p.x == STREAM_X:
		return "water"  # 개울이 모래사장을 지나 바다로
	if p.x == 0 or p.x >= FARM_W - 1:
		return "forest"
	return "sand"


func _shape_waterside() -> void:
	## 연못(2x2), 바다로 흐르는 개울, 서쪽 바닷가. 옛 저장에도 넣어 줘요: 빈 풀밭(잡초 등 포함)만 바꾸고 밭·건물·장식은 그대로 둬요
	for y in range(LAND_H - 1, MAP_H):
		for x in MAP_W:
			var p := Vector2i(x, y)
			var t = tiles.get(p)
			if t == null:
				tiles[p] = _new_tile(coast_ground(p), "")
			elif y == LAND_H - 1 and t.ground == "forest":
				t.ground = coast_ground(p)  # 예전 아래쪽 숲 테두리 -> 모래사장
	for p in OLD_WET_TILES:
		var t0 = tiles.get(p)
		if t0 != null and t0.ground == "water":
			t0.ground = "forest" if p.y == 0 else "grass"
	var wet: Array = []
	for y in range(BACK_STREAM_FROM, LAND_H - 1):
		wet.append(Vector2i(STREAM_X, y))
	for p in wet:
		var t = tiles.get(p)
		if t != null and t.ground in ["grass", "forest"] and not is_deco(t):
			t.ground = "water"
			t.obstacle = ""


func _fix_building_sizes() -> void:
	## 건물은 2x2칸을 차지해요. 옛 저장(1칸 건물)이면 2x2로 넓히고, 자리가 모자라면 가까운 빈 풀밭으로 옮겨요
	var cells := {}  # 건물 -> 그 건물이 차지한 칸들
	for p in tiles:
		var g: String = tiles[p].ground
		if GameData.is_bld(g):
			if not cells.has(g):
				cells[g] = []
			cells[g].append(p)
	var redo := {}  # 다시 놓을 건물 -> 원래 칸
	for kind in cells:
		var list: Array = cells[kind]
		var a: Vector2i = list[0]
		for p in list:
			a = Vector2i(mini(a.x, p.x), mini(a.y, p.y))
		var whole := list.size() == 4
		for q in building_cells(a):
			if not q in list:
				whole = false
		if whole:
			_bpos[kind] = a
			continue
		# 옛 1칸 건물: 먼저 모두 비우고, 2x2로 다시 놓아요
		for p in list:
			tiles[p].ground = "grass"
			tiles[p].obstacle = ""
		redo[kind] = a
	for kind in redo:
		var a: Vector2i = redo[kind]
		var placed := false
		for off in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			if can_place_building(a + off):
				_set_building(kind, a + off)
				placed = true
				break
		if not placed:
			_add_building(kind, a, false)


func building_cells(a: Vector2i) -> Array:
	## a 를 맨 위(뒤) 칸으로 하는 2x2 칸들
	return [a, a + Vector2i(1, 0), a + Vector2i(0, 1), a + Vector2i(1, 1)]


func _set_building(kind: String, a: Vector2i) -> void:
	for q in building_cells(a):
		tiles[q].ground = kind
		tiles[q].obstacle = ""
		tiles[q].crop = ""
	_bpos[kind] = a


func building_tile(kind: String) -> Vector2i:
	## 건물이 차지한 2x2칸 중 맨 위(뒤) 칸. 없으면 (-999, -999)
	return _bpos.get(kind, Vector2i(-999, -999))


func building_center(kind: String) -> Vector2:
	## 건물 2x2칸의 한가운데 (격자 좌표)
	return Vector2(building_tile(kind)) + Vector2(1, 1)


func has_building(kind: String) -> bool:
	return _bpos.has(kind)


# 건물마다 추천하는 자리 (상점에서 사면 화살표가 여기를 가리켜요. 막혀 있으면 가장 가까운 빈 곳)
const BUILDING_HOME := {
	"kitchen": KITCHEN_TILE, "market": MARKET_TILE, "lab": HOUSE_RECT.position + Vector2i(4, 0),
	"coop": FIELD_RECT.position + Vector2i(FIELD_RECT.size.x + 2, -3), "barn": FIELD_RECT.position + Vector2i(FIELD_RECT.size.x + 2, 0),
}


func building_spot(kind: String, near := Vector2i(-1, -1)) -> Vector2i:
	## 이 건물을 지을 추천 자리 (2x2 의 맨 위 칸). 없으면 (-1, -1)
	## near 를 주면 그 칸(예: 화면 가운데)에서 가장 가까운 자리
	if near.x < 0:
		near = BUILDING_HOME[GameData.bkind(kind)]
	if can_place_building(near):
		return near
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for p in tiles:
		if p.x < FARM_W and can_place_building(p):
			var d := Vector2(p).distance_to(Vector2(near))
			if d < bd:
				bd = d
				best = p
	return best


func can_build(kind: String) -> String:
	## 상점에서 이 건물을 지을 수 있으면 "", 아니면 이유
	var info: Dictionary = GameData.BUILDING_INFO[GameData.bkind(kind)]
	if has_building(kind) and not GameData.bkind(kind) in GameData.MULTI_BUILDINGS:
		return "이미 지었어요"
	if level < int(info.level):
		return "Lv.%d 부터 지을 수 있어요" % info.level
	if coins < int(info.price):
		return "코인이 부족해요 (%d 필요)" % info.price
	return ""


func start_placing_building(kind: String) -> bool:
	## 상점에서 건물을 골랐어요: 지을 풀밭을 고르게 해요 (코인은 지을 때 내요)
	var why := can_build(kind)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	placing_field = false
	placing_deco = ""
	brush = ""
	edit_mode = false
	placing_building = next_building_id(GameData.bkind(kind))  # 닭장, 축사는 더 지으면 "coop#2"
	placing_at = Vector2i(-1, -1)  # 화면(farm.gd)이 화면 가운데 가까운 빈자리에 미리보기를 띄워요
	message.emit("%s 을(를) 끌어서 자리를 고르고 '여기에 짓기'를 눌러요" % GameData.bname(placing_building))
	return true


func place_building(p: Vector2i, exact := false) -> bool:
	## 누른 칸 둘레에 2x2 풀밭이 비어 있으면 지어요 (exact: p 를 맨 위 칸으로 딱 그 자리에)
	var kind := placing_building
	if kind == "":
		return false
	var why := can_build(kind)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		placing_building = ""
		return false
	var at := Vector2i(-999, -999)
	var spot := building_spot(GameData.bkind(kind))
	if exact:
		spot = p if can_place_building(p) else Vector2i(-1, -1)
		if spot.x < 0:
			Sfx.play("nope")
			message.emit("여기엔 못 지어요. 빈 풀밭 2x2칸으로 끌어 주세요 (다른 건물과는 한 칸 띄워요)")
			return false
	if spot.x >= 0 and p in building_cells(spot):
		at = spot  # 추천 자리(초록 칸) 어디를 눌러도 그 자리에
	for off in ([] if at.x != -999 else [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]):
		if can_place_building(p + off):
			at = p + off
			break
	if at.x == -999:
		Sfx.play("nope")
		message.emit("건물은 빈 풀밭 2x2칸에 지어요 (다른 건물과는 한 칸 띄워요)")
		return false
	coins -= int(GameData.BUILDING_INFO[GameData.bkind(kind)].price)
	_set_building(kind, at)
	placing_building = ""
	placing_at = Vector2i(-1, -1)
	Sfx.play("build")
	for q in building_cells(at):
		tile_event.emit(q, "place", "")
	message.emit("%s 을(를) 지었어요!" % GameData.bname(kind))
	last_built = kind
	tip_mark("build_" + GameData.bkind(kind))
	var bk := GameData.bkind(kind)
	if bk in ["lab", "market", "coop", "barn"]:
		trial_event(bk, "build")
	if bk == "kitchen":
		trial_event("cook", "build")
	save_game()
	return true


func _unlock_buildings() -> void:
	## (옛 저장만) 레벨이 되면 연구소, 닭장, 축사가 생겨요 (빈 풀밭에)
	if level >= GameData.LAB_LEVEL and not has_building("lab"):
		_add_building("lab", HOUSE_RECT.position + Vector2i(4, 0))
	if level >= GameData.COOP_LEVEL and not has_building("coop"):
		_add_building("coop", FIELD_RECT.position + Vector2i(FIELD_RECT.size.x + 2, -3))
	if level >= GameData.BARN_LEVEL and not has_building("barn"):
		_add_building("barn", FIELD_RECT.position + Vector2i(FIELD_RECT.size.x + 2, 0))


func _add_building(kind: String, near: Vector2i, announce := true) -> void:
	var best := Vector2i(-999, -999)
	var bd := 1e9
	for p in tiles:
		if can_place_building(p):
			var d := Vector2(p).distance_to(Vector2(near))
			if d < bd:
				bd = d
				best = p
	if best.x == -999:
		return
	_set_building(kind, best)
	if announce:
		message.emit("%s 이(가) 생겼어요!" % GameData.bname(kind))


func building_block_reason(p: Vector2i, kind := "") -> String:
	## 여기에 못 짓는 까닭 (지을 수 있으면 ""). 건물 짓기 막대에 보여 줘요
	var why := ""
	for q in building_cells(p):
		var t = tiles.get(q)
		if t == null or t.ground in ["forest", "locked", "water", "sea", "deep_sea", "sand"]:
			return "여기엔 땅이 모자라요. 풀밭 2x2칸으로 끌어 주세요"
		if q in keep_clear_tiles():
			return "집 앞 자리는 비워 둬요"
		if t.ground == kind and kind != "":
			continue
		if t.ground == "path":
			why = "흙길 위에는 못 지어요. 길을 걷거나 옆으로 옮겨요"
		elif t.ground == "soil":
			why = "밭 위에는 못 지어요"
		elif GameData.is_bld(t.ground) or t.ground == "house":
			why = "다른 건물과 겹쳐요"
		elif t.obstacle != "":
			why = "잡초, 돌, 장식을 먼저 치워요" if not is_deco(t) else "장식을 먼저 옮겨요"
	if why != "":
		return why
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			var t2 = tiles.get(p + Vector2i(dx, dy))
			if t2 != null and GameData.is_bld(t2.ground) and t2.ground != kind:
				return "다른 건물과 한 칸 띄워야 해요 (사이로 다닐 길)"
	return ""


func can_place_building(p: Vector2i, kind := "") -> bool:
	## p 를 맨 위 칸으로 2x2칸이 모두 빈 풀밭이면 놓을 수 있어요 (kind 를 주면 그 건물이 있던 칸도 빈 걸로 봐요)
	## 건물끼리 붙지 않게, 둘레 한 줄에 다른 건물이 있어도 안 돼요 (사이로 지나갈 길)
	for q in building_cells(p):
		var t = tiles.get(q)
		if t == null or q in keep_clear_tiles():
			return false
		if t.ground == kind and kind != "":
			continue
		if t.ground != "grass" or t.obstacle != "":
			return false
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			var t2 = tiles.get(p + Vector2i(dx, dy))
			if t2 != null and GameData.is_bld(t2.ground) and t2.ground != kind:
				return false
	return true


func move_building(kind: String, p: Vector2i) -> bool:
	## 꾸미기: 건물을 다른 풀밭으로 옮겨요
	if not has_building(kind) or not can_place_building(p, kind):
		Sfx.play("nope")
		message.emit("건물은 장애물이 없는 2x2칸 풀밭에, 다른 건물과 한 칸 띄워서 놓을 수 있어요")
		return false
	for q in building_cells(building_tile(kind)):
		tiles[q].ground = "grass"
	_set_building(kind, p)
	tile_event.emit(p, "place", "")
	return true


func flip_building(kind: String) -> void:
	building_flip[kind] = not building_flip.get(kind, false)
	Sfx.play("click")


func turtle_post() -> Vector2i:
	## 안내(튜토리얼)나 화면 설명 중에 거북 할아버지가 가만히 서 있는 곳: 집 문 옆
	for p in [Vector2i(5, 3), Vector2i(6, 4), Vector2i(5, 2), Vector2i(6, 3), Vector2i(6, 5)]:
		var t = get_tile(p)
		if t != null and not is_blocked(p) and t.ground != "soil" and t.ground != "locked":
			return p
	return turtle_home()


func turtle_home() -> Vector2i:
	## 거북 할아버지는 공판장 앞을 돌아다녀요
	return building_tile("market") + Vector2i(1, 2) if has_building("market") else TURTLE_HOME


# ---------------- 동물 ----------------

func animals_of(kind: String) -> Array:
	return animals.filter(func(a): return a.kind == kind)


func animal_by_id(id: int) -> Dictionary:
	for a in animals:
		if int(a.id) == id:
			return a
	return {}


func animal_trait(a: Dictionary) -> Dictionary:
	return GameData.PERSONALITIES.get(a.get("personality", ""), GameData.PERSONALITIES.playful)


func gender_name(a: Dictionary) -> String:
	return GameData.GENDER_NAMES[a.kind][a.gender]


func breed_info(a: Dictionary) -> Dictionary:
	var breeds: Dictionary = GameData.ANIMAL_BREEDS[a.kind]
	return breeds.get(a.get("breed", "basic"), breeds.basic)


func breed_name(a: Dictionary) -> String:
	return breed_info(a).name


func animal_grade(a: Dictionary) -> Dictionary:
	return GameData.BREED_GRADES[int(breed_info(a).grade)]


func is_rare(a: Dictionary) -> bool:
	return int(breed_info(a).rare) > 0


func rare_genes(a: Dictionary) -> Array:
	## 희귀 유전자를 품은 유전자 이름들 (하나라도 "r" 이면). 창에 "희귀 기운"으로 보여요
	var out := []
	for g in GameData.ANIMAL_GENES:
		if "r" in a.genes.get(g, []):
			out.append(g)
	return out


func default_animal_name(kind: String) -> String:
	## "닭1", "닭2"... 아직 아무도 안 쓴 가장 작은 번호
	var used := {}
	for a in animals:
		used[a.get("name", "")] = true
	var n := 1
	while used.has("%s%d" % [GameData.ANIMALS[kind].name, n]):
		n += 1
	return "%s%d" % [GameData.ANIMALS[kind].name, n]


func new_animal(kind: String, parents: Array = [], breed := "basic") -> Dictionary:
	## 새 동물 한 마리. 성별, 성격, 숨은 유전자는 무작위 (교배로 태어난 아기는 _hatch 가 다시 정해요)
	var genes := {}
	var chance := float(GameData.ANIMAL_BREEDS[kind].get(breed, {}).get("gene", GameData.RARE_GENE_CHANCE))
	for g in GameData.ANIMAL_GENES:
		genes[g] = ["r" if randf() < chance else "n", "n"]
	var a := {
		"id": next_animal_id, "kind": kind, "name": default_animal_name(kind),
		"gender": "f" if randf() < 0.5 else "m",
		"personality": GameData.PERSONALITY_ORDER[randi() % GameData.PERSONALITY_ORDER.size()],
		"breed": breed, "genes": genes, "parents": parents, "gen": 0,
		"state": "hungry", "left": 0.0, "rest": 0.0, "out": false, "kept_in": false, "bld": "",
	}
	next_animal_id += 1
	return a


func rename_animal(id: int, new_name: String) -> bool:
	var a := animal_by_id(id)
	var nm := new_name.strip_edges()
	if a.is_empty():
		return false
	if nm == "":
		message.emit("이름을 적어 주세요")
		return false
	if nm.length() > GameData.ANIMAL_NAME_MAX:
		message.emit("이름은 %d글자까지 돼요" % GameData.ANIMAL_NAME_MAX)
		return false
	if nm == a.name:
		return true
	a.name = nm
	message.emit("이제 이름은 %s 예요!" % nm)
	Sfx.play(a.kind, -4.0)
	return true


func _load_animal(d: Dictionary) -> Dictionary:
	## 저장된 동물 하나 읽기. 옛 저장(이름, 성별, 성격이 없던 때)은 새로 정해 줘요
	var kind := str(d.kind)
	var a := new_animal(kind)  # 기본값 (번호, 이름, 성별, 성격, 유전자)
	if d.has("id"):
		next_animal_id -= 1
		a.id = int(d.id)
	if str(d.get("name", "")) != "":
		a.name = str(d.name)
	if str(d.get("gender", "")) in ["f", "m"]:
		a.gender = str(d.gender)
	if GameData.PERSONALITIES.has(str(d.get("personality", ""))):
		a.personality = str(d.personality)
	if GameData.ANIMAL_BREEDS[kind].has(str(d.get("breed", ""))):
		a.breed = str(d.breed)
	var g = d.get("genes", {})
	if typeof(g) == TYPE_DICTIONARY:
		for k in GameData.ANIMAL_GENES:
			if typeof(g.get(k)) == TYPE_ARRAY and g[k].size() == 2:
				a.genes[k] = [str(g[k][0]), str(g[k][1])]
	var par = d.get("parents", [])
	a.parents = par.map(func(x): return int(x)) if typeof(par) == TYPE_ARRAY else []
	a.gen = int(d.get("gen", 0))
	a.state = str(d.get("state", "hungry"))
	if not a.state in ["hungry", "growing", "ready", "baby"]:
		a.state = "hungry"
	a.left = float(d.get("left", 0.0))
	a.rest = float(d.get("rest", 0.0))
	a.out = bool(d.get("out", false))
	a.kept_in = bool(d.get("kept_in", false))
	a.bld = str(d.get("bld", ""))  # 사는 건물 (없으면 불러온 뒤 _assign_buildings 가 정해요)
	return a


func animal_space(kind: String) -> int:
	## 집에 남은 자리 (교배 중인 아기 자리도 빼요)
	var n := animals_of(kind).size() + breeding.filter(func(b): return b.kind == kind).size()
	return animal_max(kind) - n


func normal_breeds(kind: String) -> Array:
	## 희귀종이 아닌 품종, 나쁜 것부터 (보통 → 좋음 → 아주 좋음)
	return GameData.BREED_ORDER[kind].filter(func(br): return int(GameData.ANIMAL_BREEDS[kind][br].rare) == 0)


func baby_breed(kind: String, mom: Dictionary, dad: Dictionary, roll: float, pick: int) -> String:
	## 희귀종이 아닌 아기의 품종. 희귀종 부모는 보통 품종으로 쳐요.
	## BREED_UP_CHANCE 확률로 엄마 아빠 중 좋은 쪽보다 한 단계 위, 아니면 엄마나 아빠 품종
	var order := normal_breeds(kind)
	var pool := []
	var best := 0
	for p in [mom, dad]:
		if p.is_empty():
			continue
		var i: int = maxi(0, order.find(p.breed))
		pool.append(order[i])
		best = maxi(best, i)
	if pool.is_empty():
		return "basic"
	if roll < GameData.BREED_UP_CHANCE and best + 1 < order.size():
		var up: String = order[best + 1]
		if level >= int(GameData.ANIMAL_BREEDS[kind][up].get("level", 1)):
			return up
	return pool[pick % pool.size()]


func breed_price(kind: String, breed: String) -> int:
	return int(GameData.ANIMAL_BREEDS[kind][breed].get("price", GameData.ANIMALS[kind].price))


func can_buy_animal(kind: String, breed := "basic") -> String:
	## 살 수 있으면 "", 아니면 까닭
	var info: Dictionary = GameData.ANIMALS[kind]
	var bi: Dictionary = GameData.ANIMAL_BREEDS[kind].get(breed, {})
	if bi.is_empty() or int(bi.rare) > 0:
		return "희귀종은 교배로만 태어나요"
	if breed != "basic":
		return "%s 는 짝 지어 주기로만 태어나요" % bi.name
	var lv: int = maxi(int(info.unlock_level), int(bi.get("level", 1)))
	if level < lv:
		return "%s 는 Lv.%d 부터 데려와요" % [bi.name, lv]
	if not has_building(info.home):
		return "%s 을(를) 먼저 지어요" % GameData.BUILDING_NAMES[info.home]
	if animal_space(kind) <= 0:
		return "%s에 자리가 없어요 (%d마리까지). 상점에서 하나 더 지어요" % [GameData.BUILDING_NAMES[info.home], animal_max(kind)]
	if coins < breed_price(kind, breed):
		return "코인이 부족해요 (%d 필요)" % breed_price(kind, breed)
	return ""


func buy_animal(kind: String, breed := "basic") -> bool:
	var info: Dictionary = GameData.ANIMALS[kind]
	var why := can_buy_animal(kind, breed)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	coins -= breed_price(kind, breed)
	var a := new_animal(kind, [], breed)
	# 짝을 지을 수 있게: 이미 있는 같은 동물이 모두 한 성별이면 새로 오는 동물은 다른 성별 (2026-12-01)
	var have := animals_of(kind)
	if not have.is_empty() and have.all(func(x): return x.gender == have[0].gender):
		a.gender = "m" if have[0].gender == "f" else "f"
	a.bld = free_building(info.home, opened_building)  # 지금 연 건물에 자리가 있으면 거기로
	animals.append(a)
	_fill_roamers()
	message.emit("%s(%s, %s, %s)를 데려왔어요! 먹이를 주면 %s 을(를) 줘요" % [a.name, breed_name(a), gender_name(a),
			GameData.PERSONALITIES[a.personality].name, GameData.PRODUCTS[info.product].name])
	Sfx.play("chicken" if kind == "chicken" else "cow")
	if breed != "basic":
		quest_event("buy_breed")
	trial_event(info.home, "buy")
	return true


func release_price(a: Dictionary) -> int:
	var bi := breed_info(a)
	if int(bi.rare) > 0:
		return int(GameData.RARE_RELEASE.get(int(bi.rare), 600))
	return int(round(breed_price(a.kind, a.breed) * GameData.ANIMAL_RELEASE_RATE))


func release_animal(id: int) -> bool:
	## 이웃 농장으로 떠나보내기 (자리를 비워 교배하거나 더 좋은 품종을 들일 때). 산 값의 반을 받아요
	var a := animal_by_id(id)
	if a.is_empty():
		return false
	if breeding.any(func(b): return int(b.mom) == id or int(b.dad) == id):
		Sfx.play("nope")
		message.emit("%s 는 아기를 기다리는 중이에요" % a.name)
		return false
	var got := release_price(a)
	coins += got
	animals.erase(a)
	_fill_roamers()
	Sfx.play("coin")
	message.emit("%s 를 이웃 농장에 보냈어요. 잘 지내! (+%d 코인)" % [a.name, got])
	save_game()
	return true


# ---------------- 교배 ----------------
# 같은 동물의 암컷과 수컷을 짝지어 주면 BREEDING.seconds 뒤에 아기가 태어나요.
# 아기는 엄마, 아빠의 유전자를 하나씩 받아요. 희귀 유전자 "r" 이 두 개 모이면 희귀종!

func breeding_unlocked(kind: String) -> bool:
	return level >= int(GameData.BREEDING[kind].level)


func can_breed(mom_id: int, dad_id: int) -> String:
	## 짝지을 수 있으면 "", 아니면 까닭
	var m := animal_by_id(mom_id)
	var d := animal_by_id(dad_id)
	if m.is_empty() or d.is_empty() or m.kind != d.kind:
		return "같은 동물끼리 짝지어요"
	var bd: Dictionary = GameData.BREEDING[m.kind]
	if not breeding_unlocked(m.kind):
		return "%s 교배는 Lv.%d 부터 돼요" % [GameData.ANIMALS[m.kind].name, bd.level]
	if m.gender == d.gender:
		return "암컷과 수컷을 짝지어요"
	for x in [m, d]:
		if x.state == "baby":
			return "%s 는 아직 아기예요" % x.name
		if float(x.get("rest", 0.0)) > 0.0:
			return "%s 는 쉬는 중이에요 (%d분)" % [x.name, int(ceil(float(x.rest) / 60.0))]
		if breeding.any(func(b): return int(b.mom) == int(x.id) or int(b.dad) == int(x.id)):
			return "%s 는 벌써 아기를 기다려요" % x.name
	if animal_space(m.kind) <= 0:
		return "%s에 아기 자리가 없어요. 한 마리를 떠나보내거나 상점에서 하나 더 지어요" % GameData.BUILDING_NAMES[GameData.ANIMALS[m.kind].home]
	if coins < int(bd.price):
		return "코인이 부족해요 (%d 필요)" % bd.price
	return ""


func rare_odds(mom_id: int, dad_id: int) -> float:
	## 아기가 희귀종일 확률 (0~1). 창에 미리 보여 줘요
	var m := animal_by_id(mom_id)
	var d := animal_by_id(dad_id)
	if m.is_empty() or d.is_empty():
		return 0.0
	var none := 1.0
	for g in GameData.ANIMAL_GENES:
		var pm := float(m.genes[g].count("r")) / 2.0
		var pd := float(d.genes[g].count("r")) / 2.0
		none *= 1.0 - pm * pd
	return 1.0 - none


func start_breeding(a_id: int, b_id: int) -> bool:
	var a := animal_by_id(a_id)
	var b := animal_by_id(b_id)
	var why := can_breed(a_id, b_id)
	if why != "":
		Sfx.play("nope")
		message.emit(why)
		return false
	var mom := a if a.gender == "f" else b
	var dad := b if a.gender == "f" else a
	var bd: Dictionary = GameData.BREEDING[mom.kind]
	coins -= int(bd.price)
	breeding.append({"kind": mom.kind, "mom": int(mom.id), "dad": int(dad.id), "left": float(bd.seconds)})
	Sfx.play(mom.kind)
	tile_event.emit(building_tile(GameData.ANIMALS[mom.kind].home), "plant", "♥")
	message.emit("%s 와 %s 가 짝이 됐어요! %d분 뒤 %s 가 태어나요" % [mom.name, dad.name, int(bd.seconds / 60.0), bd.baby])
	quest_event("breed_start")
	save_game()
	return true


func _advance_breeding(seconds: float) -> void:
	for b in breeding.duplicate():
		b.left = float(b.left) - seconds
		if b.left <= 0.0:
			breeding.erase(b)
			_hatch(b)


func _hatch(b: Dictionary) -> void:
	## 아기가 태어나요: 유전자는 엄마, 아빠에게서 하나씩
	var kind: String = b.kind
	var mom := animal_by_id(int(b.mom))
	var dad := animal_by_id(int(b.dad))
	var bd: Dictionary = GameData.BREEDING[kind]
	var genes := {}
	var rr := []
	for g in GameData.ANIMAL_GENES:
		var gm: Array = mom.genes[g] if not mom.is_empty() else ["n", "n"]
		var gd: Array = dad.genes[g] if not dad.is_empty() else ["n", "n"]
		genes[g] = [gm[randi() % 2], gd[randi() % 2]]
		if genes[g][0] == "r" and genes[g][1] == "r":
			rr.append(g)
	var breed := "basic"
	if rr.size() == 2:
		breed = GameData.RARE_BY_GENES[kind].both
	elif rr.size() == 1:
		breed = GameData.RARE_BY_GENES[kind][rr[0]]
	else:
		breed = baby_breed(kind, mom, dad, randf(), randi())
	var baby := new_animal(kind, [int(b.mom), int(b.dad)], breed)
	baby.genes = genes
	var parents := [mom, dad].filter(func(p): return not p.is_empty())
	if not parents.is_empty() and randf() < GameData.PERSONALITY_INHERIT:
		baby.personality = parents[randi() % parents.size()].personality
	var gen := 0
	for p in parents:
		gen = maxi(gen, int(p.gen))
	baby.gen = gen + 1
	baby.state = "baby"
	baby.left = float(bd.grow)
	var mom_bld := str(mom.get("bld", "")) if not mom.is_empty() else ""
	baby.bld = free_building(GameData.ANIMALS[kind].home, mom_bld)
	if baby.bld == "":
		baby.bld = mom_bld
	animals.append(baby)
	_fill_roamers()
	for p in parents:
		p.rest = GameData.BREED_REST
	var bi: Dictionary = GameData.ANIMAL_BREEDS[kind][breed]
	if int(bi.rare) > 0:
		Sfx.play("reward")
		message.emit("세상에! 희귀종 %s 가 태어났어요! 이름은 %s" % [bi.name, baby.name])
		quest_event("rare_born")
		firsts["rare_" + breed] = true
	else:
		Sfx.play(kind)
		message.emit("%s 가 태어났어요! 이름은 %s (%s)" % [bd.baby, baby.name, bi.name])
	quest_event("born")
	animal_born.emit(int(baby.id))


func feed_animals(home: String, bld := "") -> int:
	## 이 건물의 배고픈 동물에게 먹이를 줘요 (bld 를 주면 그 건물 동물만). 먹인 수를 돌려줘요
	var n := 0
	for a in animals:
		if GameData.ANIMALS[a.kind].home != home or a.state != "hungry" or (bld != "" and str(a.get("bld", "")) != bld):
			continue
		if not _feed_one(a):
			break
		n += 1
	if n > 0:
		tip_mark(home)  # 닭장/축사 안내 끝
		trial_event(home, "feed")
		Sfx.play("chicken" if home == "coop" else "cow")
		tile_event.emit(building_tile(home), "plant", "냠냠")
		message.emit("%d마리에게 먹이를 줬어요" % n)
	elif not animals.any(func(a): return GameData.ANIMALS[a.kind].home == home and a.state == "hungry" and (bld == "" or str(a.get("bld", "")) == bld)):
		message.emit("배고픈 동물이 없어요")
	return n


func feed_animal(id: int) -> bool:
	## 동물 하나에게만 먹이를 줘요
	var a := animal_by_id(id)
	if a.is_empty() or a.state != "hungry":
		return false
	if not _feed_one(a):
		return false
	var home: String = GameData.ANIMALS[a.kind].home
	tip_mark(home)
	trial_event(home, "feed")
	Sfx.play(a.kind)
	tile_event.emit(building_tile(home), "plant", "냠냠")
	message.emit("%s 에게 먹이를 줬어요" % a.name)
	return true


func animal_feed_cost(a: Dictionary) -> int:
	if researched("auto_feeder"):
		return 0
	return int(GameData.ANIMALS[a.kind].feed_cost) + int(animal_trait(a).feed)


func animal_seconds(a: Dictionary) -> float:
	## 달걀/우유 하나 만드는 데 걸리는 시간 (성격에 따라 조금 달라요)
	return float(GameData.ANIMALS[a.kind].seconds) * float(animal_trait(a).time) * float(animal_grade(a).time)


func _feed_one(a: Dictionary) -> bool:
	if not try_spend(animal_feed_cost(a)):
		return false
	a.state = "growing"
	a.left = animal_seconds(a)
	return true


func _collect_one(a: Dictionary) -> Array:
	## 다 된 동물 하나에게서 거둬요. [개수, 경험치]
	var info: Dictionary = GameData.ANIMALS[a.kind]
	var t := animal_trait(a)
	var gr := animal_grade(a)
	var count := 2 if randf() < float(t.double) + float(gr.double) else 1
	inventory[info.product] = inventory.get(info.product, 0) + count
	item_gained.emit(building_tile(info.home), info.product, count)
	for k in count:
		quest_event(info.product)
	a.state = "hungry"
	return [count, int(round(info.xp * float(t.xp) * float(gr.xp)))]


func collect_animal(id: int) -> int:
	## 동물 하나에게서만 거둬요
	var a := animal_by_id(id)
	if a.is_empty() or a.state != "ready":
		return 0
	var home: String = GameData.ANIMALS[a.kind].home
	var got := _collect_one(a)
	Sfx.play(a.kind, -8.0)
	tile_event.emit(building_tile(home), "harvest", "+%d XP" % got[1])
	message.emit("%s 가 %s %d개를 줬어요!" % [a.name, GameData.PRODUCTS[GameData.ANIMALS[a.kind].product].name, got[0]])
	add_xp(got[1])
	return got[0]


func collect_animals(home: String, bld := "") -> int:
	## 다 된 달걀/우유를 거둬요 (bld 를 주면 그 건물 동물만)
	var n := 0
	var xp_sum := 0
	for a in animals:
		var info: Dictionary = GameData.ANIMALS[a.kind]
		if info.home != home or a.state != "ready" or (bld != "" and str(a.get("bld", "")) != bld):
			continue
		var got := _collect_one(a)
		xp_sum += got[1]
		n += got[0]
	if n > 0:
		Sfx.play("chicken" if home == "coop" else "cow", -8.0)
		tile_event.emit(building_tile(home), "harvest", "+%d XP" % xp_sum)
		message.emit(("달걀 %d개를 주웠어요! 가방에 넣었어요" if home == "coop" else "우유 %d개를 짰어요! 가방에 넣었어요") % n)
		add_xp(xp_sum)
	else:
		message.emit("아직 주울 달걀이 없어요" if home == "coop" else "아직 짤 우유가 없어요")
	return n


func _new_tile(ground: String, obstacle: String) -> Dictionary:
	# last/streak: 이 밭에서 마지막에 거둔 작물과 연달아 거둔 횟수 (돌려짓기)
	# last/streak/rot: 예전 돌려짓기 칸 (지금은 안 써요, 저장 모양 유지). giant: 거대 작물 네 칸 중 몇째 (0 아님, 1~4). gchk: 거대 작물 확인 끝
	return {"ground": ground, "obstacle": obstacle, "crop": "", "elapsed": 0.0,
			"moisture": 0.0, "tilled": false, "nutrient": 100, "grown": 0.0, "good": 0.0,
			"last": "", "streak": 0, "rot": "", "giant": 0, "gchk": false, "bug": 0.0, "bug_harm": false,
			"weed": 0.0, "thirst": 0.0, "ripe": 0.0}


# ---------------- 저장/불러오기 ----------------

func save_game() -> void:
	var tile_list := []
	for p in tiles:
		var t: Dictionary = tiles[p]
		tile_list.append([p.x, p.y, t.ground, t.obstacle, t.crop, t.elapsed, t.moisture, t.tilled, t.nutrient, t.grown, t.good,
				t.last, t.streak, t.rot, t.giant, t.gchk, t.get("weed", 0.0), t.get("thirst", 0.0), t.get("ripe", 0.0)])
	var data := {
		"version": SAVE_VERSION,
		"moisture_v2": true,
		"grades": grades,
		"saved_at": Time.get_unix_time_from_system(),
		"dev_time_offset": time_offset,
		"total_seconds": total_seconds,
		"farm_start_day": farm_start_day,
		"energy": energy,
		"energy_timer": energy_timer,
		"xp": xp,
		"level": level,
		"inventory": inventory,
		"coins": coins,
		"cooking": cooking,
		"cooking2": cooking2,
		"building_upgrades": building_upgrades,
		"bought_fields": bought_fields,
		"bag_field_soil": bag_field_soil,
		"animals": animals,
		"next_animal_id": next_animal_id,
		"building_flip": building_flip,
		"turtle_met": turtle_met,
		"turtle_request": turtle_request,
		"friends": friends,
		"ox_owned": ox_owned,
		"ox_breed": ox_breed,
		"breeding": breeding,
		"tutorial_talked": tutorial_talked,
		"chef_met": chef_met,
		"snack_given": snack_given,
		"recent": recent,
		"firsts": firsts,
		"request_after": request_after,
		"intro_seen": intro_seen,
		"tutorial_done": tutorial_done,
		"tutorial_over": tutorial_over,
		"build_by_shop": build_by_shop,
		"owl_met": owl_met,
		"tips_done": tips_done,
		"trials": trials,
		"tips_shown": tips_shown,
		"tours_seen": tours_seen,
		"story_chapter": story_chapter,
		"story_seen": story_seen,
		"story_called": story_called,
		"story_step": story_step,
		"story_order": STORY_ORDER,
		"story_have": story_have,
		"skills_seen": skills_seen,
		"research_done": research_done,
		"research_now": research_now,
		"discovered": discovered,
		"cooked": cooked,
		"book": book,
		"book_claimed": book_claimed,
		"book_free": book_free,
		"festival_id": festival_id,
		"festival_points": festival_points,
		"festival_claimed": festival_claimed,
		"contest_best": contest_best,
		"giants": giants,
		"raccoon_visit": raccoon_visit,
		"raccoon_sold": raccoon_sold,
		"raccoon_bought": raccoon_bought,
		"quest_date": quest_date,
		"quests": quests,
		"quest_bonus_claimed": quest_bonus_claimed,
		"attend_count": attend_count,
		"attend_date": attend_date,
		"tiles": tile_list,
	}
	_write_save(JSON.stringify(data))


func _save_abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


func _write_save(text: String) -> void:
	## 저장은 임시 파일에 먼저 다 쓰고 나서 바꿔 끼워요. 쓰는 도중에 앱이 꺼져도
	## 원래 저장은 멀쩡하고, 바로 전 저장은 save.bak.json 으로 하나 남겨 둬요.
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or typeof(JSON.parse_string(FileAccess.get_file_as_string(SAVE_TMP_PATH))) != TYPE_DICTIONARY:
		return  # 임시 파일이 제대로 안 써졌으면 원래 저장을 건드리지 않아요
	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(SAVE_BAK_PATH):
			DirAccess.remove_absolute(_save_abs(SAVE_BAK_PATH))
		DirAccess.rename_absolute(_save_abs(SAVE_PATH), _save_abs(SAVE_BAK_PATH))
	DirAccess.rename_absolute(_save_abs(SAVE_TMP_PATH), _save_abs(SAVE_PATH))


func _read_save(path: String) -> Variant:
	## 읽을 수 있고 버전이 맞는 저장이면 Dictionary, 아니면 null
	if not FileAccess.file_exists(path):
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != SAVE_VERSION or not data.has("saved_at"):
		return null
	return data


func has_any_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_TMP_PATH) or FileAccess.file_exists(SAVE_BAK_PATH)


func keep_broken_save() -> void:
	## 저장을 하나도 못 읽었을 때, 새 게임이 덮어쓰기 전에 원래 파일을 따로 남겨 둬요 (나중에 살릴 수 있게)
	for path in [SAVE_PATH, SAVE_BAK_PATH]:
		if FileAccess.file_exists(path):
			var stamp := str(int(Time.get_unix_time_from_system()))
			DirAccess.copy_absolute(_save_abs(path), _save_abs(path.replace(".json", ".broken_%s.json" % stamp)))


func load_game() -> bool:
	# 원래 저장 → 바꿔 끼우기 직전에 꺼진 임시 저장 → 바로 전 저장 순서로 읽어 봐요
	var data = null
	var from := ""
	for path in [SAVE_PATH, SAVE_TMP_PATH, SAVE_BAK_PATH]:
		data = _read_save(path)
		if data != null:
			from = path
			break
	if data == null:
		return false
	if from != SAVE_PATH:
		push_warning("저장 파일이 망가져서 %s 에서 불러왔어요" % from)
	# 세상 시계는 저장된 값이 아니라 저장한 순간의 현실 시각으로 맞춰요.
	# (옛 저장은 사람마다 따로 센 시간이라 버려요. 작물 성장, 꺼둔 시간 반영은 따로 저장돼서 그대로예요)
	# 테스트용 배속으로 앞당긴 시간은 이어 가요 (시간이 거꾸로 가지 않게). 출시판은 늘 진짜 시계예요
	time_offset = maxf(0.0, float(data.get("dev_time_offset", 0.0))) if GameData.DEV_SPEED_ENABLED else 0.0
	total_seconds = maxf(0.0, float(data.saved_at) - GameData.WORLD_EPOCH_UNIX + time_offset)
	if data.has("farm_start_day"):
		farm_start_day = int(data.farm_start_day)
	else:
		# 옛 저장: 지금까지 농사지은 날수만큼 거슬러 올라가서 "몇 년차"를 이어 가요
		farm_start_day = day_index() - int(float(data.total_seconds) / GameData.SECONDS_PER_DAY)
	energy = int(data.energy)
	energy_timer = float(data.energy_timer)
	xp = int(data.xp)
	level = int(data.level)
	coins = int(data.get("coins", GameData.START_COINS))
	placing_field = false
	placing_deco = ""
	moving_deco = Vector2i(-1, -1)
	intro_seen = bool(data.get("intro_seen", false))
	tutorial_done = {}
	var td = data.get("tutorial_done", {})
	for k in td:
		tutorial_done[k] = bool(td[k])
	tutorial_over = bool(data.get("tutorial_over", false))
	build_by_shop = bool(data.get("build_by_shop", false))  # 이 값이 없는 옛 저장은 예전 방식 그대로
	placing_building = ""
	tips_done = {}
	var tdn = data.get("tips_done", {})
	for k in tdn:
		tips_done[k] = bool(tdn[k])
	tips_shown = {}
	var tsh = data.get("tips_shown", {})
	if typeof(tsh) == TYPE_DICTIONARY:
		for k in tsh:
			tips_shown[str(k)] = int(tsh[k])
	trials = {}
	var trd = data.get("trials", {})
	if typeof(trd) == TYPE_DICTIONARY:
		for k in trd:
			var v = trd[k]
			if typeof(v) == TYPE_DICTIONARY and not GameData.trial_info(str(k)).is_empty():
				trials[str(k)] = {"step": int(v.get("step", 0)), "done": bool(v.get("done", false)), "new": bool(v.get("new", false))}
	fish_free_cast = false
	story_chapter = clampi(int(data.get("story_chapter", 0)), 0, GameData.STORY.size())
	story_seen = bool(data.get("story_seen", false))
	story_called = bool(data.get("story_called", false))
	story_have = int(data.get("story_have", 0))
	# 옛 저장(단계 없던 때)에서 이미 장을 하던 중이면 마지막 목표(원래 목표) 그대로
	story_step = int(data.get("story_step", 99 if story_seen else 0))
	if story_chapter < GameData.STORY.size():
		story_step = mini(story_step, GameData.STORY[story_chapter].get("steps", []).size())
	if int(data.get("story_order", 1)) < STORY_ORDER:
		# 옛 순서 (숲 너머가 4장): 숲 너머가 9장 뒤로 갔어요. 달걀~김장(옛 5~9장)은 한 칸씩 앞으로
		if story_chapter == 3:
			story_seen = false  # 숲 너머를 하던 중: 그 장은 Lv10 에 다시 와요 (땅이 이미 열렸으면 그때 건너뛰어요)
			story_have = 0
		elif story_chapter >= 4 and story_chapter <= 8:
			story_chapter -= 1
	skills_seen = {}
	for k in data.get("skills_seen", {}):
		skills_seen[k] = bool(data.skills_seen[k])
	research_done = {}  # 옛 저장에는 처음부터 알던 굽기가 이미 들어 있어요
	if data.has("research_done"):
		for k in data.research_done:
			if not research_info(str(k)).is_empty():  # 없앤 연구(황금 괭이 등)는 버려요
				research_done[k] = bool(data.research_done[k])
	else:
		# 연구소가 없던 예전 저장: 그 레벨까지 저절로 생기던 것(요리 기술, 소)은 배운 걸로 해요
		for r in GameData.RESEARCH:
			if level >= int(r.level) and (r.has("skill") or r.id == "ox"):
				research_done[r.id] = true
				skills_seen[r.id] = true
	var rn = data.get("research_now", {})
	research_now = {"id": str(rn.get("id", "")), "left": float(rn.get("left", 0.0))}
	if research_now.id != "" and research_info(research_now.id).is_empty():
		research_now = {"id": "", "left": 0.0}
	discovered = {}
	for k in data.get("discovered", {}):
		if GameData.RECIPES.has(k):
			discovered[k] = true
	cooked = {}
	if data.has("cooked"):
		for k in data.cooked:
			if GameData.RECIPES.has(k):
				cooked[k] = true
	festival_id = str(data.get("festival_id", ""))
	festival_points = int(data.get("festival_points", 0))
	festival_claimed = int(data.get("festival_claimed", 0))
	contest_best = int(data.get("contest_best", 0))
	giants = {}
	var gi = data.get("giants", {})
	for k in gi:
		if GameData.CROPS.has(str(k)):
			giants[str(k)] = int(gi[k])
	raccoon_visit = int(data.get("raccoon_visit", -1))
	raccoon_sold = {}
	var rs = data.get("raccoon_sold", {})
	for k in rs:
		raccoon_sold[k] = int(rs[k])
	raccoon_bought = int(data.get("raccoon_bought", 0))
	quest_date = str(data.get("quest_date", ""))
	quests = []
	for q in data.get("quests", []):
		if _quest_info(str(q.get("id", ""))).is_empty():
			continue
		quests.append({"id": str(q.id), "need": int(q.get("need", 1)), "have": int(q.get("have", 0)),
				"claimed": bool(q.get("claimed", false))})
	quest_bonus_claimed = bool(data.get("quest_bonus_claimed", false))
	attend_count = int(data.get("attend_count", 0))
	attend_date = str(data.get("attend_date", ""))
	inventory = {}
	for k in data.inventory:
		inventory[k] = int(data.inventory[k])
	grades = {}
	var gd = data.get("grades", {})
	for k in gd:
		grades[k] = [int(gd[k][0]), int(gd[k][1]), int(gd[k][2])]
	if not data.has("cooked"):
		# 옛 저장: 가방에 있거나 화덕에 있거나 찾아낸 요리는 만들어 본 걸로 쳐요
		for k in GameData.RECIPES:
			if int(inventory.get(k, 0)) > 0 or discovered.get(k, false) or str(data.get("cooking", {}).get("recipe", "")) == k or str(data.get("cooking2", {}).get("recipe", "")) == k:
				cooked[k] = true
	tiles = {}
	for row in data.tiles:
		var t := _new_tile(str(row[2]), str(row[3]))
		t.crop = str(row[4])
		t.elapsed = float(row[5])
		t.moisture = float(row[6])
		if not data.has("moisture_v2"):
			t.moisture = 60.0 if t.moisture > 0.0 else 0.0  # 옛 저장: 남은 초 -> 0~100 수분
		if row.size() > 10:
			t.grown = float(row[9])
			t.good = float(row[10])
		t.tilled = bool(row[7])
		t.nutrient = int(row[8])
		if row.size() > 15:
			t.last = str(row[11])
			t.streak = int(row[12])
			t.rot = str(row[13])
			t.giant = int(row[14])
			t.gchk = bool(row[15])
		if row.size() > 18:
			t.weed = float(row[16])
			t.thirst = float(row[17])
			t.ripe = float(row[18])
		tiles[Vector2i(int(row[0]), int(row[1]))] = t
	edit_mode = false
	moving_building = ""
	building_flip = {}
	var bf = data.get("building_flip", {})
	for k in bf:
		building_flip[k] = bool(bf[k])
	animals = []
	next_animal_id = int(data.get("next_animal_id", 1))
	for a in data.get("animals", []):
		if GameData.ANIMALS.has(str(a.get("kind", ""))):
			animals.append(_load_animal(a))
	for a in animals:  # 번호가 겹치지 않게
		next_animal_id = maxi(next_animal_id, int(a.id) + 1)
	_fill_roamers()  # 옛 저장: 집마다 앞에서부터 4마리(축사 2마리)가 밖에 나와요
	_place_buildings()
	_assign_buildings()
	owl_met = bool(data.get("owl_met", research_done.size() > 1 or research_now.id != ""))
	turtle_met = bool(data.get("turtle_met", false))
	tours_seen = {}
	if data.has("tours_seen"):
		var ts = data.get("tours_seen", {})
		if ts is Dictionary:
			for k in ts:
				tours_seen[str(k)] = true
	elif turtle_met:
		for k in GameData.CONTEXT_TOURS:
			tours_seen[k] = true  # 옛 저장: 화면 안내를 이미 다 봤어요
	turtle_request = int(data.get("turtle_request", 0))
	friends = {}
	var fr = data.get("friends", {})
	for k in fr:
		if NpcData.NPCS.has(k):
			var v: Dictionary = fr[k]
			friends[k] = {"pts": int(v.get("pts", 0)), "talk": int(v.get("talk", -1)), "gift": int(v.get("gift", -1)),
					"scene": int(v.get("scene", 0)), "heard": str(v.get("heard", ""))}
	# 옛 저장: 이미 소 쟁기질을 배웠으면 소는 그대로 있어요
	ox_owned = bool(data.get("ox_owned", research_done.get("ox", false)))
	ox_breed = str(data.get("ox_breed", "basic"))
	if not GameData.OX_BREEDS.has(ox_breed):
		ox_breed = "basic"
	breeding = []
	for b in data.get("breeding", []):
		if typeof(b) == TYPE_DICTIONARY and GameData.BREEDING.has(str(b.get("kind", ""))):
			breeding.append({"kind": str(b.kind), "mom": int(b.get("mom", -1)), "dad": int(b.get("dad", -1)), "left": float(b.get("left", 0.0))})
	if ox_owned:
		tips_done["buy_ox"] = true
	if not data.has("ox_owned") and research_done.get("sprinkler", false):
		tips_done["buy_sprinkler"] = true  # 옛 저장은 이미 써 봤을 거예요
	tutorial_talked = {}
	for k in data.get("tutorial_talked", {}):
		tutorial_talked[k] = true
	# 옛 저장: 이미 부엌이 있으면 셰프는 부엌을 처음 열 때 인사해요
	chef_met = bool(data.get("chef_met", false))
	snack_given = bool(data.get("snack_given", false))
	snack_pending = false
	var rc = data.get("recent", {})
	recent = {} if rc.is_empty() else {"kind": str(rc.get("kind", "")), "item": str(rc.get("item", "")), "day": int(rc.get("day", 0))}
	firsts = {}
	book = {}
	book_claimed = {}
	book_free = {}
	for k in data.get("firsts", {}):
		firsts[k] = true
	var ra = data.get("request_after", {})
	request_after = {"idx": int(ra.get("idx", -1)), "day": int(ra.get("day", -1))}
	if int(request_after.idx) >= GameData.TURTLE_REQUESTS.size():
		request_after = {"idx": -1, "day": -1}
	var ck = data.get("cooking", {})
	cooking = {"recipe": str(ck.get("recipe", "")), "left": float(ck.get("left", 0.0))}
	var ck2 = data.get("cooking2", {})
	cooking2 = {"recipe": str(ck2.get("recipe", "")), "left": float(ck2.get("left", 0.0))}
	building_upgrades = {}
	var bu = data.get("building_upgrades", {})
	for k in bu:
		building_upgrades[str(k)] = int(bu[k])
	bought_fields = int(data.get("bought_fields", 0))
	bag_field_soil = []
	for v in data.get("bag_field_soil", []):
		bag_field_soil.append(int(v))
	while bag_field_soil.size() > int(inventory.get("field", 0)):
		bag_field_soil.pop_front()
	_load_book(data)  # 도감 (옛 저장은 이미 한 것으로 채워요)
	# 꺼둔 동안 흐른 시간은 다음 _process 에서 한 번에 반영돼요.
	_last_tick_unix = float(data.saved_at)
	# 이야기가 이미 '숲 너머' 까지 왔는데 땅이 닫혀 있으면 열어 줘요. 이미 열린 땅은 그대로예요
	var ec := expand_chapter()
	if not expansion_open() and (story_chapter > ec or (story_chapter == ec and story_seen)):
		open_expansion()
	elif expansion_open():
		_skip_done_east()
		for g in GATE_TILES:  # 예전에 2칸으로 열린 숲길을 4칸으로 넓혀요
			if tiles.has(g) and tiles[g].ground == "forest":
				tiles[g].ground = "path"
	return true


func reset_game() -> void:
	new_game()
	_last_tick_unix = Time.get_unix_time_from_system()
	message.emit("새 게임을 시작했어요")


func research_name(id: String) -> String:
	for r in GameData.RESEARCH:
		if r.id == id:
			return str(r.name)
	return id


# ---------------- 도감 ----------------
# 작물은 처음 거두면, 요리는 처음 만들면, 동물은 농장에 오면, 이웃은 처음 만나면 등록돼요.

func book_ids(tab: String) -> Array:
	match tab:
		"crop":
			return GameData.CROP_ORDER.duplicate()
		"dish":
			return GameData.RECIPE_ORDER.duplicate()
		"animal":
			var ids := []
			for kind in ["chicken", "cow"]:
				for b in GameData.BREED_ORDER[kind]:
					ids.append("%s:%s" % [kind, b])
			for b in GameData.OX_BREED_ORDER:
				ids.append("ox:" + b)
			return ids
		"fish":
			return GameData.FISH_ORDER.duplicate()
		"npc":
			return NpcData.NPC_ORDER.duplicate()
	return []


func book_has(tab: String, id: String) -> bool:
	return book.get(tab, {}).has(id)


func book_entry(tab: String, id: String) -> Dictionary:
	return book.get(tab, {}).get(id, {})


func book_count(tab: String) -> int:
	var n := 0
	for id in book_ids(tab):
		if book_has(tab, id):
			n += 1
	return n


func book_total() -> int:
	var n := 0
	for tab in GameData.BOOK_TABS:
		n += book_count(tab)
	return n


func book_add(tab: String, id: String, count := 1, grade := -1, silent := false) -> void:
	## 도감에 더해요. 처음이면 book_found 를 알려요 (silent 면 조용히: 옛 저장 채우기)
	if not book.has(tab):
		book[tab] = {}
	var e: Dictionary = book[tab].get(id, {})
	var first := e.is_empty()
	if first:
		e = {"n": 0, "g": -1, "new": not silent}
		book[tab][id] = e
	e.n = int(e.n) + count
	e.g = maxi(int(e.g), grade)
	if first and not silent:
		book_found.emit(tab, id)
		trials_check()  # 첫 도감 등록 체험


func book_seen(tab: String, id: String) -> void:
	## 도감에서 그 칸을 봤어요 (NEW 표시를 지워요)
	var e := book_entry(tab, id)
	if not e.is_empty():
		e.new = false


func book_new_count(tab: String) -> int:
	var n := 0
	for id in book.get(tab, {}):
		if book[tab][id].get("new", false):
			n += 1
	return n


func book_goals(tab: String) -> Array:
	## 보물 상자를 받는 칸 수: 1/3, 2/3, 전부
	var total := book_ids(tab).size()
	return [int(ceil(total / 3.0)), int(ceil(total * 2 / 3.0)), total]


func book_can_claim(tab: String) -> bool:
	var k := int(book_claimed.get(tab, 0))
	return k < 3 and book_count(tab) >= book_goals(tab)[k]


func book_alert() -> bool:
	## 받을 보물 상자가 있으면 도감 버튼에 빨간 점
	for tab in GameData.BOOK_TABS:
		if book_can_claim(tab):
			return true
	return false


func book_claim(tab: String) -> bool:
	if not book_can_claim(tab):
		return false
	var k := int(book_claimed.get(tab, 0))
	var r: Dictionary = GameData.BOOK_REWARDS[tab][k]
	coins += int(r.get("coins", 0))
	if r.has("fertilizer"):
		inventory["fertilizer"] = inventory.get("fertilizer", 0) + int(r.fertilizer)
	book_claimed[tab] = k + 1
	Sfx.play("reward")
	var parts := ["코인 %d" % int(r.get("coins", 0))]
	if r.has("fertilizer"):
		parts.append("비료 %d" % int(r.fertilizer))
	message.emit("도감 %s 보물 상자! %s" % [GameData.BOOK_TAB_NAMES[tab], ", ".join(parts)])
	save_game()
	return true


func book_sync(silent: bool) -> void:
	## 동물, 쟁기 소, 이웃은 지금 상태를 보고 채워요. silent 면 작물과 요리도 옛 기록으로 채워요
	for a in animals:
		if GameData.ANIMAL_BREEDS.has(a.kind) and not book_has("animal", "%s:%s" % [a.kind, a.breed]):
			book_add("animal", "%s:%s" % [a.kind, a.breed], 1, -1, silent)
	if ox_owned:
		if not book_has("animal", "ox:basic"):
			book_add("animal", "ox:basic", 1, -1, silent)
		if not book_has("animal", "ox:" + ox_breed):
			book_add("animal", "ox:" + ox_breed, 1, -1, silent)
	for npc in NpcData.NPC_ORDER:
		if not book_has("npc", npc) and book_npc_met(npc):
			book_add("npc", npc, 1, -1, silent)
	if not silent:
		return
	for k in firsts:
		if str(k).begins_with("rare_"):
			var breed := str(k).substr(5)
			for kind in ["chicken", "cow"]:
				if GameData.ANIMAL_BREEDS[kind].has(breed) and not book_has("animal", "%s:%s" % [kind, breed]):
					book_add("animal", "%s:%s" % [kind, breed], 1, -1, true)
	for cid in GameData.CROP_ORDER:
		var have: int = inventory.get(cid, 0)
		if book_has("crop", cid) or not (firsts.get(cid, false) or have > 0):
			continue
		var best := 1
		var g: Array = grades.get(cid, [])
		for i in range(g.size() - 1, -1, -1):
			if int(g[i]) > 0:
				best = i
				break
		book_add("crop", cid, maxi(1, have), best, true)
	for rid in GameData.RECIPE_ORDER:
		if book_has("dish", rid):
			continue
		if cooked.get(rid, false) or discovered.get(rid, false) or inventory.get(rid, 0) > 0:
			book_add("dish", rid, maxi(1, inventory.get(rid, 0)), -1, true)


func book_npc_met(npc: String) -> bool:
	## 도감에 넣을 만큼 만났는지: 첫인사를 했거나, 말 걸기/선물/장사를 한 적이 있어요
	if npc in ["turtle", "chef", "owl"]:
		return npc_met(npc)
	var f: Dictionary = friends.get(npc, {})
	return int(f.get("talk", -1)) >= 0 or int(f.get("pts", 0)) > 0 or int(f.get("gift", -1)) >= 0 or int(f.get("scene", 0)) > 0


func book_meet(npc: String) -> void:
	## 이웃 창을 처음 열었을 때 (너구리 가게, 비버, 다람쥐)
	if not book_has("npc", npc) and npc in NpcData.NPC_ORDER:
		book_add("npc", npc)


func _load_book(data: Dictionary) -> void:
	book = {}
	var b = data.get("book", {})
	if typeof(b) == TYPE_DICTIONARY:
		for tab in b:
			if not str(tab) in GameData.BOOK_TABS or typeof(b[tab]) != TYPE_DICTIONARY:
				continue
			book[str(tab)] = {}
			for id in b[tab]:
				var e = b[tab][id]
				if typeof(e) == TYPE_DICTIONARY:
					book[str(tab)][str(id)] = {"n": int(e.get("n", 1)), "g": int(e.get("g", -1)), "new": bool(e.get("new", false))}
	book_claimed = {}
	var bc = data.get("book_claimed", {})
	if typeof(bc) == TYPE_DICTIONARY:
		for tab in bc:
			book_claimed[str(tab)] = clampi(int(bc[tab]), 0, 3)
	book_free = {}
	for k in data.get("book_free", {}):
		book_free[str(k)] = true
	trials_check()  # 옛 저장: 이미 Lv7 이 넘었으면 첫 낚시 체험이 생겨요 (해 본 건 완료로)
	book_sync(true)  # 옛 저장: 이미 거둔 작물, 만든 요리, 있는 동물, 만난 이웃을 채워요


func harvest_cost() -> int:
	## 수확 에너지: 큰 수확 바구니 연구 뒤엔 절반
	return GameData.HARVEST_COST / 2 if researched("big_basket") else GameData.HARVEST_COST
