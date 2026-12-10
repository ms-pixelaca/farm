extends RefCounted
## 게임 밸런스 숫자를 한곳에 모아 둔 파일이에요.
## 여기 숫자만 바꿔도 게임이 바로 달라져요. [임시] 표시는 기획서에서 아직 정하지 않아 임시로 넣은 값이에요.

# ---------- 시간 ----------
const SECONDS_PER_DAY := 60.0      # 현실 1분 = 게임 1일
const DAYS_PER_MONTH := 30         # 한 달은 30일
const START_MONTH := 3             # 세상 시계의 0일째가 1년 봄 3월 1일
# 모든 플레이어가 같은 시간을 써요: 이 기준 시각(2026-11-29 0시 UTC)부터 지난 현실 시간으로 날짜를 셈해요.
# 그래서 어느 폰에서 언제 시작하든 날짜, 계절, 날씨, 시세, 낮밤, 너구리 방문이 모두 같아요.
# 숫자를 바꾸면 모든 사람의 날짜가 한꺼번에 바뀌니 출시 뒤에는 바꾸지 마세요.
const WORLD_EPOCH_UNIX := 1795910400.0
const SEASON_NAMES := {"spring": "봄", "summer": "여름", "autumn": "가을", "winter": "겨울"}
# 테스트용 배속 (설정 화면의 1~64배 버튼)과 테스트 버튼(레벨 +1, 에너지/코인 채우기).
# 출시할 때는 false 로 바꾸면 버튼이 모두 사라지고 늘 1배예요 (앞당긴 시간도 무시하고 진짜 세상 시계로).
# 모든 플레이어가 같은 시간을 쓰게 되면 배속은 내 기기에서만 혼자 시험하는 용도예요.
const DEV_SPEED_ENABLED := true
const DEV_SPEEDS := [1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0]
const DEV_COINS := 10000  # 테스트 버튼으로 더하는 코인
const MAX_OFFLINE_SECONDS := 60.0 * 60.0 * 24.0 * 7.0  # [임시] 앱을 꺼둔 시간은 최대 7일까지만 반영

# ---------- 에너지 ----------
const BASE_MAX_ENERGY := 100
const MAX_ENERGY_PER_LEVEL := 3    # 레벨이 오를 때마다 최대치 +3 (사용자 결정 2026-11-30: 에너지가 모자라야 요리할 이유가 생겨요)
const ENERGY_FULL_SECONDS := 3600.0 # 빈 에너지가 꽉 차는 데 약 60분 (어느 레벨이든 같아요, 사용자 결정 2026-11-30: 40분 → 60분)
const FOOD_OVERFILL := 1.5         # 음식은 최대 에너지의 1.5배까지 채울 수 있어요 (자연 충전은 최대치까지만)
const WATER_COST := 4              # 물 주기 (2026-12-01 사용자 결정: 심기·물·수확 모두 4)
const TILL_COST := 2               # [임시] 밭 갈기
const HARVEST_COST := 4            # 수확 (2026-12-01 사용자 결정 4, 큰 수확 바구니 연구 뒤엔 절반)
const WATER_XP := 1

# ---------- 장애물 (기획서: 잡초 1, 그루터기 3, 바위 5) ----------
const OBSTACLES := {
	"weed": {"name": "잡초", "cost": 1, "xp": 1},
	"stump": {"name": "그루터기", "cost": 3, "xp": 3},
	"rock": {"name": "바위", "cost": 5, "xp": 5},
}

# ---------- 작물 [임시: 종류, 시간] ----------
# plant_cost(심기 에너지)는 사용자 결정 2026-12-01: 모든 작물 4 (전엔 순무1 ~ Lv16~20 5)
# grow_seconds 는 현실 시간(초). 물을 한 번 주면 그때부터 자라요.
# 심는 시기: "months" 가 있으면 그 달에만, 없으면 "seasons" 의 계절에만 심어요.
# 저레벨에 빈 시기가 없게: 순무, 감자는 사계절. 호박은 4~11월, 배추는 12~3월.
# 나머지는 실제 한국 제철에 맞춰요 (겨울 수박은 없어요). 딸기는 하우스 딸기라 11~5월, 추위에 강해요.
const CROPS := {
	"turnip": {
		"name": "순무", "grow_seconds": 120.0, "seasons": ["spring", "summer", "autumn", "winter"],
		"plant_cost": 4, "xp": 6, "unlock_level": 1,
		"temp": [-5, 35], "water": "easy", "nutrient_use": 20, "sell": 8,
	},
	"potato": {
		"name": "감자", "grow_seconds": 180.0, "seasons": ["spring", "summer", "autumn", "winter"],
		"plant_cost": 4, "xp": 15, "unlock_level": 2,
		"temp": [-5, 35], "water": "easy2", "nutrient_use": 30, "sell": 20,
	},
	"pumpkin": {
		"name": "호박", "grow_seconds": 900.0, "months": [4, 5, 6, 7, 8, 9, 10, 11],
		"plant_cost": 4, "xp": 80, "unlock_level": 3,
		"temp": [8, 35], "water": "dryish", "nutrient_use": 40, "sell": 105,
	},
	# 2026-12-01 사용자 결정: 감자(자주 거두면 분당 코인 6.7, 경험치 5)보다 Lv3 작물이 더 이득이게 호박·배추를 올리고,
	# 그 위 작물도 레벨이 높을수록 분당 코인·경험치가 조금씩 더 좋게 맞췄어요 (호박 7.0/5.2 에서 작물마다 +0.1)
	# 배추: 호박과 짝이에요. 호박이 안 되는 12~3월에 심어요
	"cabbage": {
		"name": "배추", "grow_seconds": 900.0, "months": [12, 1, 2, 3],
		"plant_cost": 4, "xp": 80, "unlock_level": 3,
		"temp": [-5, 22], "water": "wetish_ok", "nutrient_use": 40, "sell": 105,
	},
	# Lv6~10 작물: 오래 자라는 대신 경험치와 코인을 많이 줘요. 심어 두고 딴 일을 하다 와도 돼요
	"corn": {
		"name": "옥수수", "grow_seconds": 1200.0, "months": [6, 7, 8],
		"plant_cost": 4, "xp": 105, "unlock_level": 6,
		"temp": [15, 33], "water": "normal_weak", "nutrient_use": 30, "sell": 140,
	},
	"strawberry": {
		"name": "딸기", "grow_seconds": 1500.0, "months": [11, 12, 1, 2, 3, 4, 5],
		"plant_cost": 4, "xp": 135, "unlock_level": 7,
		"temp": [-8, 25], "water": "wetish", "nutrient_use": 30, "sell": 180,
	},
	"watermelon": {
		"name": "수박", "grow_seconds": 1800.0, "months": [5, 6, 7],
		"plant_cost": 4, "xp": 165, "unlock_level": 8,
		"temp": [20, 35], "water": "dry_vweak", "nutrient_use": 40, "sell": 220,
	},
	# Lv11~20 작물 [임시]: 40분~1시간. 15부터는 레벨이 천천히 올라요
	"tomato": {"name": "토마토", "grow_seconds": 2400.0, "months": [5, 6, 7],
		"plant_cost": 4, "xp": 230, "unlock_level": 11, "temp": [15, 30], "water": "dryish_weak", "nutrient_use": 40, "sell": 300},
	"carrot": {"name": "당근", "grow_seconds": 2400.0, "months": [3, 4, 9, 10, 11],
		"plant_cost": 4, "xp": 230, "unlock_level": 12, "temp": [3, 25], "water": "normal", "nutrient_use": 40, "sell": 305},
	"sweet_potato": {"name": "고구마", "grow_seconds": 2400.0, "months": [8, 9],
		"plant_cost": 4, "xp": 235, "unlock_level": 13, "temp": [18, 35], "water": "dry_vweak", "nutrient_use": 40, "sell": 310},
	"pepper": {"name": "고추", "grow_seconds": 2700.0, "months": [7, 8, 9],
		"plant_cost": 4, "xp": 270, "unlock_level": 14, "temp": [18, 35], "water": "dryish_weak", "nutrient_use": 45, "sell": 350},
	"rice": {"name": "벼", "grow_seconds": 2700.0, "months": [7, 8, 9],
		"plant_cost": 4, "xp": 275, "unlock_level": 15, "temp": [18, 35], "water": "paddy", "nutrient_use": 45, "sell": 355},
	"blueberry": {"name": "블루베리", "grow_seconds": 3000.0, "months": [5, 6, 7],
		"plant_cost": 4, "xp": 310, "unlock_level": 16, "temp": [5, 30], "water": "wetish", "nutrient_use": 45, "sell": 400},
	"melon": {"name": "멜론", "grow_seconds": 3300.0, "months": [6, 7],
		"plant_cost": 4, "xp": 345, "unlock_level": 17, "temp": [20, 35], "water": "dry_vweak", "nutrient_use": 50, "sell": 445},
	"sunflower": {"name": "해바라기", "grow_seconds": 3300.0, "months": [6, 7, 8],
		"plant_cost": 4, "xp": 350, "unlock_level": 18, "temp": [15, 35], "water": "dry_ok", "nutrient_use": 50, "sell": 450},
	"grape": {"name": "포도", "grow_seconds": 3600.0, "months": [8, 9],
		"plant_cost": 4, "xp": 390, "unlock_level": 19, "temp": [15, 32], "water": "dry_weak", "nutrient_use": 50, "sell": 500},
	"peach": {"name": "복숭아", "grow_seconds": 3600.0, "months": [6, 7, 8],
		"plant_cost": 4, "xp": 395, "unlock_level": 20, "temp": [10, 32], "water": "dryish_vweak", "nutrient_use": 50, "sell": 505},
	# 자기 전에 심는 작물 (사용자 요청 2026-12-01): 6~8시간. 1년(6시간)이 넘게 자라니 사계절 아무 때나 심고,
	# 온도는 넓게 받아요. long: 봇과 안내가 "오래 자리를 비울 때" 작물로 알아봐요. 값은 [임시]
	"wasabi": {"name": "와사비", "grow_seconds": 21600.0, "seasons": ["spring", "summer", "autumn", "winter"], "long": true,
		"plant_cost": 4, "xp": 1100, "unlock_level": 10, "temp": [-10, 40], "water": "easy", "nutrient_use": 50, "sell": 1500},
	"asparagus": {"name": "아스파라거스", "grow_seconds": 25200.0, "seasons": ["spring", "summer", "autumn", "winter"], "long": true,
		"plant_cost": 4, "xp": 1500, "unlock_level": 15, "temp": [-10, 40], "water": "easy", "nutrient_use": 50, "sell": 2100},
	# 인삼: 원래 Lv10 30분 작물이었는데 사용자 요청으로 Lv20 의 8시간 작물로 바꿨어요
	"ginseng": {"name": "인삼", "grow_seconds": 28800.0, "seasons": ["spring", "summer", "autumn", "winter"], "long": true,
		"plant_cost": 4, "xp": 2000, "unlock_level": 20, "temp": [-10, 40], "water": "easy", "nutrient_use": 50, "sell": 3000},
}
const CROP_ORDER := ["turnip", "potato", "pumpkin", "cabbage", "corn", "strawberry", "watermelon",
		"tomato", "carrot", "sweet_potato", "pepper", "rice", "blueberry", "melon", "sunflower", "grape", "peach",
		"wasabi", "asparagus", "ginseng"]
# water: 좋아하는 흙 수분 (아래 WATER_TYPES).
# temp: 잘 자라는 온도(°C). nutrient_use: 수확할 때 밭에서 빠지는 영양분. sell: 상점에 팔 때 코인

# ---------- 작물 상태 [임시] ----------
# 작물은 정해진 시간이면 꼭 다 자라요 (사용자 결정 2026-11-30). 온도, 물, 영양분을 잘 챙기면 등급이 좋아요.
# 아래 *_SPEED 숫자들은 예전 규칙(조건이 나쁘면 느려짐)에 쓰던 값이라 지금은 쓰지 않아요.
# 온도와 물은 "알맞은 범위"가 좋고 (너무 많아도 나빠요), 영양분은 많을수록 좋아요.
# 달마다 기온 (1월~12월). 날마다 ±3도 오르내리고, 맑으면 +2, 비/눈이면 -2
const MONTH_TEMP := [-2, 1, 7, 13, 18, 23, 26, 27, 22, 15, 8, 1]
const TEMP_NEAR := 5               # 알맞은 온도에서 5도 안쪽으로 벗어나면
const TEMP_NEAR_SPEED := 0.6       # 이 속도로, 더 벗어나면
const TEMP_FAR_SPEED := 0.3        # 이 속도로 자라요 (연구소 '온실'을 하면 온도 걱정 없음)
# 흙 수분: 0~100. 물을 주면 +40, 비가 오면 쭉쭉 차올라요. 맑고 더운 날일수록 빨리 말라요
const WATER_ADD := 40.0            # 물 한 번에 +40 (많이 주면 과습이 될 수 있어요)
const WATER_MAX_TO_POUR := 90.0    # 이보다 젖어 있으면 물을 못 줘요
const DRY_PER_DAY_BASE := 1.5      # 하루에 마르는 양 = 1.5 + 기온 x 0.15 (맑음 x1.25, 흐림 x0.75)
const DRY_PER_DAY_TEMP := 0.15
const RAIN_PER_DAY := 60.0         # 비 오는 날 하루에 차오르는 양
const MONSOON_RAIN_PER_DAY := 80.0 # 장마 비
const SNOW_PER_DAY := 6.0          # 눈은 조금씩 녹아 스며요
const DRY_SPEED := 0.5             # 좋아하는 수분보다 마르면 이 속도 
# 물 성향: [좋아하는 수분 최소, 최대, 너무 젖었을 때 속도, 이름]
const WATER_TYPES := {
	"easy": [3, 100, 1.0, "아무래도 괜찮아요"],          # 순무: 초보용
	"easy2": [5, 92, 0.85, "보통 (아주 질척하면 조금 싫어해요)"],  # 감자: 초보용
	"dry": [15, 55, 0.5, "건조한 걸 좋아해요"],
	"dry_ok": [15, 55, 0.7, "건조한 걸 좋아해요 (가뭄에 강해요)"],
	"dry_weak": [15, 55, 0.5, "건조한 걸 좋아해요 (장마에 약해요)"],
	"dry_vweak": [15, 55, 0.3, "고온건조를 좋아해요 (장마에 아주 약해요)"],
	"dryish": [20, 65, 0.5, "조금 건조한 걸 좋아해요"],
	"dryish_weak": [20, 65, 0.5, "조금 건조한 걸 좋아해요 (과습에 약해요)"],
	"dryish_vweak": [20, 65, 0.3, "조금 건조한 걸 좋아해요 (과습에 아주 약해요)"],
	"normal": [25, 80, 0.7, "보통"],
	"normal_weak": [25, 80, 0.5, "보통 (과습에 약해요)"],
	"wetish": [40, 95, 0.7, "촉촉한 걸 좋아해요"],
	"wetish_ok": [40, 100, 1.0, "촉촉한 걸 좋아해요"],
	"paddy": [60, 100, 1.0, "물을 아주 좋아해요 (논)"],
}
# 장마: 6월 21일 ~ 7월 25일은 비가 거의 매일 와요
const MONSOON := [[6, 21], [7, 25]]
const MONSOON_RAIN_CHANCE := 0.7
# 작물 등급: 자라는 동안 온도·물·영양분이 다 좋았던 비율로 정해요
const GRADE_HIGH_RATIO := 0.75     # 75% 넘으면 상
const GRADE_MID_RATIO := 0.4       # 40% 넘으면 중, 아니면 하
const GRADE_NAMES := ["하", "중", "상"]
const GRADE_MULT := [0.7, 1.0, 1.4]  # 공판장 값: 하 x0.7, 중 x1, 상 x1.4
const NUTRIENT_GOOD := 60          # 영양분이 이만큼 있어야 "좋은 조건"
const NUTRIENT_MID_SPEED := 0.85   # 영양분이 30~60이면 이 속도
const NUTRIENT_LOW := 30           # 영양분이 이보다 적으면
const NUTRIENT_LOW_SPEED := 0.6    # 이 속도로 자라요
const FERTILIZER_AMOUNT := 50      # 비료 하나로 영양분 +50

# ---------- 날씨 [임시] ----------
# 하루마다 날씨가 정해져요. 비 오는 날은 밭이 차츰 젖어요.
const WEATHER_CHANCE := {  # 계절별 [비(겨울은 눈) 확률, 흐림 확률]
	"spring": [0.25, 0.2], "summer": [0.35, 0.15], "autumn": [0.2, 0.25], "winter": [0.4, 0.25],
}
const WEATHER_NAMES := {"sunny": "맑음", "cloudy": "흐림", "rain": "비", "snow": "눈"}

# ---------- 초반 농사 손맛 (2026-12-04 사용자: 1·2·3·4 고름) [임시] ----------
# 1. 초반엔 비가 덜 와요. 같은 날짜 씨앗으로 정하니 같은 레벨이면 누구나 같은 날씨예요
const EARLY_DRY_LEVEL := 4           # 이 레벨까지
const EARLY_RAIN_KEEP := 0.3         # 원래 비 오는 날 중 이만큼만 비, 나머지는 흐림 (장마는 그대로)
# 2. 목마름: 흙 수분이 이 아래로 내려가면 작물이 목말라해요 (좋아하는 범위에 맞게 낮아지기도 해요)
const THIRST_LINE := 35.0
const CARE_GRACE := 30.0             # 목마름·잡초를 이 시간(초) 안에 챙기면 등급에 손해가 없어요
# 3. 잡초: 켜 둔 동안 자라는 작물에 가끔 올라와요 (꺼 둔 동안은 안 나요). 누르거나 쓸어서 뽑아요
const WEED_CHANCE := 0.4             # 작물 하나 키우는 동안 잡초가 올라올 확률
const WEED_COST := 1                 # 뽑기 에너지 (장애물 잡초와 같아요)
const WEED_XP := 1
# 4. 제철 최상: 다 익은 뒤 잠깐 반짝일 때 거두면 등급 +1 (이미 상이면 경험치 1.5배). 너무 늦으면 등급 -1
const PEAK_RATIO := 0.5              # 자라는 시간의 절반 동안 반짝여요
const PEAK_MIN := 60.0               # 적어도 1분
const PEAK_MAX := 1800.0             # 길어도 30분
const PEAK_XP_MULT := 1.5
const OVERRIPE_SECONDS := 43200.0    # 다 익고 12시간 지나면 너무 익어서 한 등급 아래 (자고 일어나 거둬도 괜찮게)

# ---------- 코인과 상점 [임시] ----------
const START_COINS := 50
const FIELD_PRICE := 0             # 밭 1칸: 무료 (사용자 요청 2026-11-29). 레벨별 칸 수 한도(FIELD_LIMIT)만 있어요
const LEVELUP_COINS := 20          # [임시] 레벨이 오르면 (새 레벨 x 20) 코인 선물. Lv2 40, Lv3 60, Lv5 100...
const FERTILIZER_PRICE := 10
const OX_PRICE := 200  # [임시] 쟁기 소 값 (연구소에서 '소 쟁기질'을 배운 뒤 상점에서 사요). 더 좋은 소는 OX_BREEDS
const PATH_PRICE := 2              # 흙길 1칸 [임시] (사용자 요청 2026-11-29: 길을 사서 깔고, 있던 길도 없애기). 없애기는 무료
# 2026-12-01 사용자 결정: Lv1~6 은 6칸, 그 뒤로 레벨마다 1칸씩 (Lv7 7칸 ... Lv20 20칸).
# 옛 저장에서 이미 더 많이 놓은 밭은 그대로 두고, 한도보다 많으면 새로 놓지만 못해요.
const FIELD_LIMIT := [6, 6, 6, 6, 6, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]  # 레벨별 가질 수 있는 밭 수 (Lv1 부터)

# ---------- 레벨 [임시] ----------
# LEVEL_XP[i] = (i+1) 레벨이 되기 위해 필요한 누적 경험치
# 목표: 부지런히 하면 Lv5 까지 약 10분, 그 뒤로는 레벨당 약 30분 (tests/balance_sim.tscn 으로 재요)
# Lv11~15 는 레벨당 약 40분, Lv16~20 은 약 1시간 [임시]
# 2026-12-01 사용자 결정: 코덱스 봇(30분마다 접속, 요리·연구 안 함)에서 Lv6~10, Lv17~20 이 2~5배 늘어져서
# 필요 경험치를 다시 맞췄어요. 같은 날 작물 값·경험치도 올려서, 그걸 넣은 봇 기준으로 위 목표 시간에 맞춤 (요리를 하는 사람은 더 빨라요)
const LEVEL_XP := [0, 40, 110, 220, 420, 770, 1020, 1330, 1820, 2440,
		3320, 5110, 7360, 9400, 10450, 13950, 18340, 25440, 30860, 35430]
const MAX_LEVEL := 20
# 레벨마다 열리는 것 (해금표). 씨앗과 요리는 CROPS / RECIPES 의 unlock_level 을 보고,
# 밭 수는 FIELD_LIMIT, 최대 에너지는 BASE_MAX_ENERGY + MAX_ENERGY_PER_LEVEL 로 자동으로 계산해요.
# 그 밖에 따로 열리는 것:
const FERTILIZER_LEVEL := 2        # 상점에서 비료를 살 수 있어요
const EXPAND_LEVEL := 10           # 이 레벨부터 이야기 '숲 너머' 가 나오고, 그 이야기를 시작하면 동쪽 새 땅이 열려요
const OX_LEVEL := 10               # 밭 가는 소: 연구소에서 연구하면 수확해서 굳은 밭을 알아서 갈아 줘요
const LAB_LEVEL := 2               # 연구소가 생겨요
const OX_TILL_SECONDS := 3.0       # 소가 밭 한 칸을 가는 시간 (2026-12-01 사용자: 보통 3초, 튼튼한 일소 2초, 황금 1초)
const REGULAR_LEVEL := 5           # 공판장 단골: 작물을 더 비싸게 팔아요
const REGULAR_BONUS := 0.2         # +20%
# [임시] 공판장 시세: 게임 하루마다 값이 바뀌어요 (평균은 기본 값 그대로)
const MARKET_SWING := [0.15, 0.15, 0.05]   # 느린 물결, 며칠짜리 흐름, 그날 흔들림의 크기
const MARKET_WAVE_DAYS := 23               # 느린 물결 한 바퀴 (품목마다 조금씩 달라요)
const MARKET_TREND_DAYS := 5               # 흐름이 바뀌는 간격
const MARKET_MIN := 0.65
const MARKET_MAX := 1.4
const MARKET_CHART_DAYS := 30              # 시세 차트에 보이는 날 수


static func levelup_news(lv: int) -> Dictionary:
	## 레벨업 창에 보여 줄 것만 (사용자 요청 2026-11-30): 새 작물, 새 연구, 새 요리.
	## 건물, 비료, 밭 수 같은 건 거북 할아버지가 필요할 때 알려 줘요. 전체 목록은 level_unlocks (해금표 창)
	var crops := []
	for id in CROP_ORDER:
		if CROPS[id].unlock_level == lv:
			crops.append(id)
	var research := []
	for r in RESEARCH:
		if r.level == lv and r.level > 1:
			research.append(r)
	var dishes := []
	for id in RECIPE_ORDER:
		if RECIPES[id].unlock_level == lv and not RECIPES[id].get("secret", false):
			dishes.append(id)
	return {"crops": crops, "research": research, "dishes": dishes}


static func level_unlocks(lv: int) -> Array:
	## 이 레벨이 되면 새로 열리는 것들 (글 목록). 해금표 창과 레벨업 창이 같이 써요
	var out := []
	for id in CROP_ORDER:
		if CROPS[id].unlock_level == lv:
			out.append("%s 씨앗" % CROPS[id].name)
	if lv == FISH_LEVEL:
		out.append("연못 낚시 (거북 할아버지의 낚싯대)")
	for kind in BUILDINGS:
		if BUILDING_INFO[kind].level == lv:
			out.append("상점에서 %s 짓기 (%d 코인)" % [BUILDING_NAMES[kind], BUILDING_INFO[kind].price])
	for r in RESEARCH:
		if r.level == lv and r.level > 1:
			out.append("연구: %s" % r.name)
	for kind in UPGRADE_ORDER:
		for u in UPGRADES[kind]:
			if int(u.level) == lv:
				out.append("업그레이드: %s (%d 코인%s)" % [u.name, int(u.price), ", 연구 필요" if u.has("research") else ""])
	if lv == EXTRA_FIELD_LEVEL:
		out.append("상점에서 밭을 코인으로 더 사기")
	for id in RECIPE_ORDER:
		if RECIPES[id].unlock_level == lv and not RECIPES[id].get("secret", false):
			out.append("요리: %s" % RECIPES[id].name)
	if lv == FERTILIZER_LEVEL:
		out.append("상점에서 비료 사기")
	for kind in BREEDING:
		if int(BREEDING[kind].level) == lv:
			out.append("%s 교배 (짝 지어 주기)" % ANIMALS[kind].name)
	for kind in ANIMAL_BREEDS:
		for br in ANIMAL_BREEDS[kind]:
			var bi: Dictionary = ANIMAL_BREEDS[kind][br]
			if br != "basic" and int(bi.rare) == 0 and int(bi.level) == lv:
				out.append("교배로 %s 태어날 수 있어요" % bi.name)
	for ob in OX_BREEDS:
		if ob != "basic" and int(OX_BREEDS[ob].level) == lv:
			out.append("상점: %s" % OX_BREEDS[ob].name)
	if lv == REGULAR_LEVEL:
		out.append("공판장 단골: 작물 판매가 +%d%%" % int(REGULAR_BONUS * 100))
	out.append("밭 %d칸까지" % FIELD_LIMIT[lv - 1])
	out.append("최대 에너지 %d" % (BASE_MAX_ENERGY + (lv - 1) * MAX_ENERGY_PER_LEVEL))
	return out


# ---------- 요리 [임시] ----------
# 야외 부엌(화덕)에서 만들어요. seconds 0 = 바로 완성. 오래 걸리는 요리일수록 에너지를 많이 채워요.
# 다 된 요리는 가방에 들어가고, 부엌 창이나 가방에서 먹으면 에너지가 차요.
# 요리 시간 (사용자 요청 2026-11-29): 화덕 요리는 모두 30초로 통일. 단, 그 요리를 처음 만들 때는 5분 (새 요리를 연구하는 느낌).
# 아래 RECIPES 의 seconds 는 이제 "0 이면 바로 완성, 0보다 크면 화덕 요리" 라는 표시로만 써요.
# 바로 되는 요리도 처음 만들 때는 화덕에서 5분이 걸려요. 처음 안내에 나오는 요리(FIRST_COOK_FREE)는 처음이어도 평소 시간.
const COOK_SECONDS := 30.0
const FIRST_COOK_SECONDS := 300.0
const FIRST_COOK_FREE := ["roast_turnip", "turnip_skewer"]
const RECIPES := {
	"roast_turnip": {"name": "구운 순무", "skill": "grill", "needs": {"turnip": 1}, "seconds": 0.0, "energy": 8, "xp": 1, "unlock_level": 3, "color": "#f0e0f0"},
	# 순무 꼬치: 처음 안내에서 '오래 걸리는 요리'를 배우는 요리 (그림은 임시로 dish_grill 을 씀)
	"turnip_skewer": {"name": "순무 꼬치", "skill": "grill", "needs": {"turnip": 2}, "seconds": 30.0, "energy": 25, "xp": 3, "unlock_level": 3, "color": "#f0c8a0"},
	"turnip_soup": {"name": "순무 수프", "skill": "boil", "needs": {"turnip": 3}, "seconds": 60.0, "energy": 35, "xp": 5, "unlock_level": 4, "color": "#f4f0d8"},
	"steamed_potato": {"name": "찐 감자", "skill": "steam", "needs": {"potato": 1}, "seconds": 0.0, "energy": 12, "xp": 2, "unlock_level": 4, "color": "#f0d890"},
	"potato_stew": {"name": "감자 스튜", "skill": "boil", "needs": {"potato": 2, "turnip": 1}, "seconds": 180.0, "energy": 60, "xp": 10, "unlock_level": 4, "color": "#d89050"},
	"pumpkin_porridge": {"name": "호박죽", "skill": "boil", "needs": {"pumpkin": 1}, "seconds": 300.0, "energy": 80, "xp": 15, "unlock_level": 4, "color": "#ffb030"},
	"fried_egg": {"name": "달걀 프라이", "skill": "grill", "needs": {"egg": 1}, "seconds": 0.0, "energy": 15, "xp": 3, "unlock_level": 5, "color": "#fff4c0"},
	"potato_gratin": {"name": "감자 그라탕", "skill": "bake", "needs": {"potato": 2, "milk": 1}, "seconds": 120.0, "energy": 70, "xp": 12, "unlock_level": 6, "color": "#f8d890"},
	"pumpkin_pudding": {"name": "호박 푸딩", "skill": "steam", "needs": {"pumpkin": 1, "egg": 1, "milk": 1}, "seconds": 240.0, "energy": 110, "xp": 20, "unlock_level": 6, "color": "#ffc060"},
	# Lv6~10 작물 요리 [임시]
	"grilled_corn": {"name": "군옥수수", "skill": "grill", "needs": {"corn": 1}, "seconds": 0.0, "energy": 25, "xp": 4, "unlock_level": 6, "color": "#ffd040"},
	"corn_soup": {"name": "옥수수 수프", "skill": "boil", "needs": {"corn": 2, "milk": 1}, "seconds": 180.0, "energy": 90, "xp": 18, "unlock_level": 6, "color": "#ffe080"},
	"strawberry_milk": {"name": "딸기 우유", "skill": "mix", "needs": {"strawberry": 1, "milk": 1}, "seconds": 0.0, "energy": 35, "xp": 6, "unlock_level": 7, "color": "#ffc0d0"},
	"strawberry_cake": {"name": "딸기 케이크", "skill": "bake", "needs": {"strawberry": 2, "egg": 2, "milk": 1}, "seconds": 300.0, "energy": 140, "xp": 28, "unlock_level": 7, "color": "#fff0f0"},
	"watermelon_punch": {"name": "수박 화채", "skill": "mix", "needs": {"watermelon": 1, "milk": 1}, "seconds": 60.0, "energy": 80, "xp": 14, "unlock_level": 8, "color": "#ff8080"},
	"kimchi": {"name": "김치", "skill": "mix", "needs": {"cabbage": 2, "turnip": 1}, "seconds": 240.0, "energy": 110, "xp": 22, "unlock_level": 9, "color": "#e85a30"},
	# 물고기 요리 (연못 낚시, 2026-12-01) [임시]
	"grilled_fish": {"name": "붕어구이", "skill": "grill", "needs": {"crucian": 1}, "seconds": 0.0, "energy": 18, "xp": 3, "unlock_level": 7, "color": "#d8a060"},
	"catfish_stew": {"name": "메기 매운탕", "skill": "boil", "needs": {"catfish": 1, "potato": 1, "turnip": 1}, "seconds": 120.0, "energy": 85, "xp": 16, "unlock_level": 7, "color": "#e0603a"},
	"grilled_eel": {"name": "장어구이", "skill": "grill", "needs": {"eel": 1}, "seconds": 0.0, "energy": 110, "xp": 22, "unlock_level": 7, "color": "#8a4a20"},
	"grilled_mackerel": {"name": "고등어구이", "skill": "grill", "needs": {"mackerel": 1}, "seconds": 0.0, "energy": 40, "xp": 7, "unlock_level": 3, "color": "#7090b0"},
	"crab_stew": {"name": "꽃게탕", "skill": "boil", "needs": {"crab": 1, "potato": 1, "turnip": 1}, "seconds": 120.0, "energy": 90, "xp": 16, "unlock_level": 3, "color": "#e86a40"},
	"smelt_fry": {"name": "빙어 볶음", "skill": "fry", "needs": {"smelt": 2}, "seconds": 0.0, "energy": 50, "xp": 10, "unlock_level": 11, "color": "#e8d8a0"},
	# 숨은 레시피: 마음대로 요리에서 우연히 찾으면 목록에 생겨요
	"baked_potato": {"name": "통감자구이", "skill": "grill", "needs": {"potato": 1}, "seconds": 0.0, "energy": 14, "xp": 3, "unlock_level": 3, "color": "#e0a860", "secret": true},
	"steamed_egg": {"name": "달걀찜", "skill": "steam", "needs": {"egg": 1}, "seconds": 0.0, "energy": 18, "xp": 3, "unlock_level": 5, "color": "#ffe8a0", "secret": true},
	"steamed_pumpkin": {"name": "단호박찜", "skill": "steam", "needs": {"pumpkin": 1}, "seconds": 0.0, "energy": 40, "xp": 6, "unlock_level": 4, "color": "#ffa030", "secret": true},
	# Lv11~20 요리 [임시]
	"tomato_soup": {"name": "토마토 수프", "skill": "boil", "needs": {"tomato": 2}, "seconds": 120.0, "energy": 120, "xp": 30, "unlock_level": 11, "color": "#e84a3a"},
	"veggie_stir_fry": {"name": "채소 볶음", "skill": "fry", "needs": {"carrot": 1, "cabbage": 1}, "seconds": 0.0, "energy": 90, "xp": 20, "unlock_level": 12, "color": "#a8d860"},
	"roast_sweet_potato": {"name": "군고구마", "skill": "grill", "needs": {"sweet_potato": 1}, "seconds": 0.0, "energy": 70, "xp": 14, "unlock_level": 13, "color": "#a05aa0"},
	"spicy_stir_fry": {"name": "고추 볶음", "skill": "fry", "needs": {"pepper": 1, "potato": 2}, "seconds": 0.0, "energy": 95, "xp": 22, "unlock_level": 14, "color": "#e84020"},
	"fried_rice": {"name": "볶음밥", "skill": "fry", "needs": {"rice": 1, "egg": 1, "carrot": 1}, "seconds": 60.0, "energy": 160, "xp": 36, "unlock_level": 15, "color": "#f8d070"},
	"yogurt": {"name": "요거트", "skill": "ferment", "needs": {"milk": 2}, "seconds": 300.0, "energy": 110, "xp": 26, "unlock_level": 15, "color": "#fbf8f0"},
	"gochujang": {"name": "고추장", "skill": "ferment", "needs": {"pepper": 2, "rice": 1}, "seconds": 480.0, "energy": 200, "xp": 50, "unlock_level": 15, "color": "#c02818"},
	"blueberry_jam": {"name": "블루베리 잼", "skill": "boil", "needs": {"blueberry": 2}, "seconds": 240.0, "energy": 170, "xp": 40, "unlock_level": 16, "color": "#4a3a9a"},
	"melon_bingsu": {"name": "멜론 빙수", "skill": "mix", "needs": {"melon": 1, "milk": 1}, "seconds": 0.0, "energy": 150, "xp": 34, "unlock_level": 17, "color": "#b8f0a0"},
	"roasted_seeds": {"name": "볶은 해바라기씨", "skill": "fry", "needs": {"sunflower": 1}, "seconds": 0.0, "energy": 100, "xp": 24, "unlock_level": 18, "color": "#7a5a3a"},
	"grape_ade": {"name": "포도 에이드", "skill": "mix", "needs": {"grape": 2}, "seconds": 0.0, "energy": 190, "xp": 44, "unlock_level": 19, "color": "#9a4ac0"},
	"peach_pie": {"name": "복숭아 파이", "skill": "bake", "needs": {"peach": 1, "egg": 1, "milk": 1}, "seconds": 600.0, "energy": 320, "xp": 80, "unlock_level": 20, "color": "#ffb090"},
	"ginseng_porridge": {"name": "인삼 보양죽", "skill": "boil", "needs": {"ginseng": 1, "pumpkin": 1, "egg": 1}, "seconds": 360.0, "energy": 180, "xp": 40, "unlock_level": 20, "color": "#f4ead0"},
}
const RECIPE_ORDER := ["roast_turnip", "turnip_skewer", "turnip_soup", "steamed_potato", "potato_stew", "pumpkin_porridge", "fried_egg", "potato_gratin", "pumpkin_pudding",
		"grilled_corn", "corn_soup", "strawberry_milk", "strawberry_cake", "watermelon_punch", "kimchi", "ginseng_porridge",
		"tomato_soup", "veggie_stir_fry", "roast_sweet_potato", "spicy_stir_fry", "fried_rice", "yogurt", "gochujang",
		"blueberry_jam", "melon_bingsu", "roasted_seeds", "grape_ade", "peach_pie",
		"grilled_fish", "catfish_stew", "grilled_eel", "smelt_fry", "grilled_mackerel", "crab_stew",
		"baked_potato", "steamed_egg", "steamed_pumpkin"]

# ---------- 요리 기술 ----------
# 바다에서 온 해달은 요리를 몰라요. 레벨이 오르면 기술을 하나씩 배워요. 레시피는 그 기술을 알아야 만들 수 있어요.
# 마음대로 요리: 아는 기술 + 재료 1개로 아무거나 만들어 바로 먹어요 ("수박 찜"). 에너지는 재료 값 x mult 로 적게.
const SKILLS := {
	"grill": {"name": "굽기", "level": 3, "suffix": "구이", "mult": 0.30, "learn": [
		["otter:happy", "바다에선 다 날로 먹었는데... 불에 구우면 냄새가 이렇게 좋구나!"],
		["turtle:happy", "허허, 굽기부터 배웠으니 반은 요리사일세."]]},
	"boil": {"name": "끓이기", "level": 4, "suffix": "탕", "mult": 0.35, "learn": [
		["turtle", "냄비에 물을 붓고 끓이면 국이 된다네. 바닷물은 말고!"],
		["otter:awkward", "아, 바닷물 넣으려고 했는데... 끓이기, 배웠어요!"]]},
	"steam": {"name": "찌기", "level": 4, "suffix": "찜", "mult": 0.35, "learn": [
		["turtle", "찜통에 올려 김으로 익히는 걸세. 촉촉하게 익는다네."],
		["otter:surprised", "김으로 익힌다니... 사우나 같은 거네요? 뭐든 쪄 볼래요!"]]},
	"bake": {"name": "오븐 굽기", "level": 5, "suffix": "오븐구이", "mult": 0.40, "learn": [
		["otter:happy", "부엌에 오븐이 생겼어요! 빵도 케이크도 만들 수 있대요."],
		["turtle:happy", "오븐은 기다림의 요리일세. 투자처럼 말이야. 허허."]]},
	"mix": {"name": "섞기", "level": 7, "suffix": "무침", "mult": 0.30, "learn": [
		["turtle", "이것저것 잘 섞으면 새 맛이 난다네. 김치도 화채도 섞기에서 나오지."],
		["otter:awkward", "섞는 건 자신 있어요. 포트폴리오도 섞었었거든요... 다 망했지만."]]},
	"fry": {"name": "볶기", "level": 11, "suffix": "볶음", "mult": 0.35, "learn": [
		["owl", "센 불에 기름을 두르고 재빨리 뒤적이는 걸세. 손목이 중요하지, 부엉."],
		["otter:happy", "물속에서 단련한 이 앞발! 볶기라면 자신 있어요!"]]},
	"ferment": {"name": "발효", "level": 15, "suffix": "절임", "mult": 0.45, "learn": [
		["owl", "발효는 시간이 만드는 맛일세. 기다릴 줄 알아야 하지, 부엉."],
		["otter:awkward", "기다리는 건 이제 잘해요. 장기 투자처럼... 아니, 농사처럼요!"]]},
}
const SKILL_ORDER := ["grill", "boil", "steam", "bake", "mix", "fry", "ferment"]

# ---------- 연구소 [임시] ----------
# 레벨이 되면 연구할 수 있어요. 코인을 내고 시간이 지나면 배워요 (한 번에 하나, 앱을 꺼도 진행).
# 요리 기술(skill)도 여기서 배워요. 굽기는 처음부터 알아요.
# cat: cook 요리, farm 농사, animal 동물, life 생활
# 연구비 (사용자 결정 2026-12-01: 코인 쓸 곳): Lv2~10 연구는 1.25배, Lv11~20 연구는 2배로 올렸어요 [임시]
const RESEARCH := [
	{"id": "grill", "cat": "cook", "level": 3, "cost": 30, "seconds": 30.0, "name": "굽기", "desc": "재료를 불에 구워요", "skill": "grill"},
	{"id": "boil", "cat": "cook", "level": 4, "cost": 50, "seconds": 30.0, "name": "끓이기", "desc": "냄비에 끓여 수프와 스튜를 만들어요", "skill": "boil"},
	{"id": "steam", "cat": "cook", "level": 4, "cost": 80, "seconds": 60.0, "name": "찌기", "desc": "찜통으로 촉촉하게 익혀요", "skill": "steam"},
	{"id": "sturdy_hoe", "cat": "farm", "level": 4, "cost": 100, "seconds": 90.0, "name": "튼튼한 괭이", "desc": "밭 갈기 에너지 2 → 1"},
	{"id": "ox", "cat": "farm", "level": 10, "cost": 190, "seconds": 120.0, "name": "소 쟁기질", "desc": "소가 수확한 밭을 알아서 갈아 줘요"},
	{"id": "bake", "cat": "cook", "level": 5, "cost": 190, "seconds": 120.0, "name": "오븐 굽기", "desc": "오븐으로 그라탕과 케이크를 구워요", "skill": "bake"},
	{"id": "wide_cannon", "cat": "farm", "level": 6, "cost": 250, "seconds": 180.0, "name": "넓은 물대포", "desc": "물을 주면 위아래 양옆 밭도 같이 젖어요"},
	{"id": "mix", "cat": "cook", "level": 7, "cost": 310, "seconds": 180.0, "name": "섞기", "desc": "섞고 버무려 화채와 김치를 만들어요", "skill": "mix"},
	{"id": "sprinkler", "cat": "farm", "level": 10, "cost": 380, "seconds": 240.0, "name": "스프링클러", "desc": "상점에서 스프링클러를 살 수 있어요 (둘레 8칸에 물)"},
	{"id": "ladybug", "cat": "farm", "level": 8, "cost": 380, "seconds": 240.0, "name": "무당벌레 친구", "desc": "무당벌레가 해충을 잡아 먹어서 벌레가 절반만 생겨요"},  # [임시] 2026-12-03
	{"id": "rich_fertilizer", "cat": "farm", "level": 9, "cost": 380, "seconds": 240.0, "name": "좋은 비료", "desc": "비료 효과 +50 → +80"},
	{"id": "auto_feeder", "cat": "animal", "level": 10, "cost": 500, "seconds": 300.0, "name": "자동 먹이통", "desc": "동물 먹이 주기에 에너지가 안 들어요"},
	{"id": "fry", "cat": "cook", "level": 11, "cost": 800, "seconds": 300.0, "name": "볶기", "desc": "센 불에 볶아 볶음 요리를 만들어요", "skill": "fry"},
	{"id": "big_basket", "cat": "farm", "level": 12, "cost": 1000, "seconds": 300.0, "name": "큰 수확 바구니", "desc": "수확 에너지가 절반으로 줄어요"},
	{"id": "big_homes", "cat": "animal", "level": 13, "cost": 1200, "seconds": 360.0, "name": "넓은 닭장과 축사", "desc": "닭장·축사 넓히기를 열어요 (상점에서 코인으로 지어요)"},
	{"id": "sprinkler2", "cat": "farm", "level": 14, "cost": 1400, "seconds": 420.0, "name": "고급 스프링클러", "desc": "둘레 24칸에 물을 주는 큰 스프링클러"},
	{"id": "ferment", "cat": "cook", "level": 15, "cost": 1600, "seconds": 480.0, "name": "발효", "desc": "요거트와 고추장을 담가요", "skill": "ferment"},
	{"id": "greenhouse", "cat": "farm", "level": 16, "cost": 1800, "seconds": 600.0, "name": "비닐하우스 비법", "desc": "기온이 안 맞아도 늘 알맞은 온도로 쳐서, 추위·더위 때문에 등급이 떨어지지 않아요"},
	{"id": "otter_stamina", "cat": "life", "level": 17, "cost": 2000, "seconds": 600.0, "name": "해달 체력 단련", "desc": "최대 에너지 +30"},
	# 황금 괭이(Lv18)는 뺐어요 (2026-12-02 사용자: 쟁기 소가 다 갈아 주니 필요 없음)
	{"id": "lucky_harvest", "cat": "farm", "level": 19, "cost": 3000, "seconds": 720.0, "name": "풍년 비법", "desc": "수확할 때 4번에 1번 하나 더"},
	{"id": "master_chef", "cat": "cook", "level": 20, "cost": 4000, "seconds": 900.0, "name": "요리 명인", "desc": "모든 요리 에너지 +25%"},
]
const RESEARCH_CAT_NAMES := {"cook": "요리", "farm": "농사", "animal": "동물", "life": "생활"}
# 연구 갈래 나무 (사용자 요청 2026-12-01): 탭마다 갈래로 나뉘고 (갈래 이름은 안 붙여요), 앞 연구를 배워야 다음 연구가 열려요.
# 레벨, 비용, 시간은 위 RESEARCH 그대로. 이미 배운 연구는 앞 연구를 안 배웠어도 그대로 남아요.
const RESEARCH_NEEDS := {
	# 요리: 굽기에서 세 갈래, 요리 명인에서 다시 만나요
	"bake": ["grill"], "fry": ["bake"],
	"boil": ["grill"], "steam": ["boil"],
	"mix": ["grill"], "ferment": ["mix"],
	"master_chef": ["fry", "steam", "ferment"],
	# 농사: 네 갈래
	"ox": ["sturdy_hoe"],
	"sprinkler": ["wide_cannon"], "sprinkler2": ["sprinkler"],
	"big_basket": ["rich_fertilizer"], "greenhouse": ["big_basket"], "lucky_harvest": ["greenhouse"],
	"big_homes": ["auto_feeder"], "otter_stamina": ["big_homes"],
}
# 나무에서 자리: [칸(왼쪽부터), 줄(위부터)]
const RESEARCH_POS := {
	"grill": [1, 0], "bake": [0, 1], "fry": [0, 2], "boil": [1, 1], "steam": [1, 2], "mix": [2, 1], "ferment": [2, 2],
	"master_chef": [1, 3],
	"sturdy_hoe": [0, 0], "ox": [0, 1],
	"wide_cannon": [1, 0], "sprinkler": [1, 1], "sprinkler2": [1, 2],
	"rich_fertilizer": [2, 0], "big_basket": [2, 1], "greenhouse": [2, 2], "lucky_harvest": [2, 3],
	"ladybug": [3, 0],
	"auto_feeder": [4, 0], "big_homes": [4, 1], "otter_stamina": [4, 2],
}
# 동그라미 안 그림 [임시]: 연구마다 따로 그리기 전까지 있는 그림을 빌려 써요
const RESEARCH_ICONS := {
	"grill": "dish_grill", "bake": "dish_bake", "fry": "dish_fry", "boil": "dish_boil", "steam": "dish_steam",
	"mix": "dish_mix", "ferment": "dish_ferment", "master_chef": "item_peach_pie",
	"sturdy_hoe": "icon_hoe", "ox": "item_ox",
	"wide_cannon": "icon_water", "sprinkler": "deco_sprinkler", "sprinkler2": "deco_sprinkler2",
	"ladybug": "icon_ladybug", "rich_fertilizer": "icon_fertilizer", "big_basket": "icon_pickup", "greenhouse": "icon_temperature", "lucky_harvest": "item_corn",
	"auto_feeder": "item_egg", "big_homes": "item_milk", "otter_stamina": "icon_energy",
}
const RESEARCH_TALK := {  # 요리가 아닌 연구를 마쳤을 때 장면 (부엉이 박사)
	"sturdy_hoe": [["owl", "손잡이를 바꾸고 날을 갈았네. 이제 힘을 덜 들이고 밭을 갈 걸세, 부엉."]],
	"ox": [["owl", "부엉! 연구가 끝났네. 소에게 쟁기를 채우는 법을 알아냈다네."], ["otter:surprised", "소요? 소가 밭을 갈아요?"],
		["owl", "그렇다네. 쟁기를 찬 소는 수확해서 굳은 밭을 찾아가 알아서 갈아 준다네. 자네 에너지는 하나도 안 들지."],
		["otter:happy", "우와! 그럼 소는 어디서 데려와요?"],
		["owl", "이웃 마을 목장에 순한 소가 한 마리 있다네. 상점에서 '쟁기 소'를 사면 바로 데려다줄 걸세, 부엉."]],
	"wide_cannon": [["owl", "자네 입 물대포를 연구해 봤네. 입을 조금 더 크게 벌리면 옆 칸까지 닿는다네, 부엉."], ["otter:surprised", "입... 입을 더 크게요? 해 볼게요!"]],
	"sprinkler": [["owl", "드디어 스프링클러를 만들었네! 둘레 밭에 알아서 물을 준다네."], ["otter:happy", "물대포는 이제 쉬어도 되겠다! 어떻게 써요?"],
		["owl", "상점의 '꾸미기 물건'에서 스프링클러를 사서 밭 사이 풀밭에 놓게. 둘레 여덟 칸에 물을 뿌린다네, 부엉."]],
	"rich_fertilizer": [["owl", "낙엽과 조개껍데기를 섞었더니 아주 좋은 비료가 됐네."]],
	"auto_feeder": [["owl", "먹이통을 달아 주었네. 이제 동물 먹이 주기가 훨씬 수월할 걸세."]],
	"big_basket": [["owl", "큰 바구니를 짜 주었네. 이제 수확해도 덜 지칠 걸세, 부엉."]],
	"big_homes": [["owl", "닭장과 축사를 넓히는 법을 알아냈네. 상점 '건물'에서 코인으로 넓혀 보게."]],
	"sprinkler2": [["owl", "고급 스프링클러일세. 훨씬 멀리까지 물을 뿌린다네."]],
	"greenhouse": [["owl", "비닐을 씌우는 비법일세. 춥든 덥든 작물이 늘 알맞은 온도에서 자라니 품질이 좋아질 거야."]],
	"otter_stamina": [["owl", "아침마다 헤엄치기, 낮잠 자기... 해달 맞춤 운동법일세, 부엉."], ["otter:happy", "헤엄은 자신 있어요! 기운이 넘쳐요!"]],
	"lucky_harvest": [["owl", "흙과 대화하는 법을 알려 주지. 가끔 작물이 하나 더 열린다네, 부엉."]],
	"master_chef": [["owl", "이제 자네는 요리 명인일세. 바다에서 온 해달이 이렇게 될 줄이야!"], ["otter:cry", "요리를 하나도 모르던 제가... 다 박사님 덕분이에요!"]],
}
const FREE_COOK_TALK := [
	"...물컹해. 근데 나쁘지 않은데?",
	"이게 무슨 맛이지? 일단 배는 불러.",
	"할아버지한테는 비밀로 해야겠다.",
	"요리책에는 없겠지만... 내 입엔 맞아!",
	"음... 다음엔 레시피대로 해 볼까.",
]


# ---------- 동물 [임시] ----------
# 닭장(Lv5)과 축사(Lv6)는 레벨이 되면 농장에 생겨요. 동물은 그 건물 창에서 사요.
# 배고픈 동물에게 먹이를 주면(에너지) seconds 뒤에 달걀/우유를 줘요. 거두면 경험치.
const ANIMALS := {
	"chicken": {"name": "닭", "home": "coop", "price": 50, "max": 4, "product": "egg", "seconds": 300.0, "feed_cost": 1, "xp": 4, "unlock_level": 5},
	"cow": {"name": "젖소", "home": "barn", "price": 150, "max": 2, "product": "milk", "seconds": 600.0, "feed_cost": 2, "xp": 10, "unlock_level": 6},
}
# 집 크기 (사용자 요청 2026-11-30): 닭장 하나에 닭 4마리, 축사 하나에 젖소 2마리 (ANIMALS 의 max).
# 닭장과 축사는 상점에서 몇 개든 더 지을 수 있어요 (더 지은 건물은 칸에 "coop#2" 처럼 번호가 붙어요).
const MULTI_BUILDINGS := ["coop", "barn"]
# 밖에 나와 돌아다니는 동물 수 (사용자 요청): 농장 전체에서 닭 4마리, 젖소 4마리. 나머지는 집 안에서 쉬어요 (생산은 똑같이 해요)
const ROAM_MAX := {"coop": 4, "barn": 4}


static func bkind(g: String) -> String:
	## "coop#2" -> "coop" (건물 종류)
	return g.get_slice("#", 0)


static func is_bld(g: String) -> bool:
	return bkind(g) in BUILDINGS


static func bname(g: String) -> String:
	## 건물 이름. 더 지은 건물은 "닭장 2"
	var n: String = BUILDING_NAMES.get(bkind(g), g)
	return n + (" " + g.get_slice("#", 1) if g.contains("#") else "")


# 물고기도 달걀·우유처럼 가방에 들어가고 공판장에서 팔고 요리에 써요. 그래서 PRODUCTS 에 같이 있어요 (자세한 건 FISH)
const PRODUCTS := {"egg": {"name": "달걀", "sell": 15}, "milk": {"name": "우유", "sell": 35},
	"crucian": {"name": "붕어", "sell": 12}, "minnow": {"name": "피라미", "sell": 8}, "snail": {"name": "다슬기", "sell": 10},
	"loach": {"name": "미꾸라지", "sell": 18}, "crayfish": {"name": "가재", "sell": 25}, "smelt": {"name": "빙어", "sell": 15},
	"carp": {"name": "잉어", "sell": 35}, "catfish": {"name": "메기", "sell": 40}, "trout": {"name": "송어", "sell": 45},
	"mandarin": {"name": "쏘가리", "sell": 90}, "eel": {"name": "뱀장어", "sell": 120}, "golden_carp": {"name": "황금 잉어", "sell": 500},
	"goby": {"name": "망둥어", "sell": 10}, "clam": {"name": "바지락", "sell": 12}, "mullet": {"name": "숭어", "sell": 30},
	"crab": {"name": "꽃게", "sell": 40}, "flounder": {"name": "도다리", "sell": 55}, "mackerel": {"name": "고등어", "sell": 35},
	"shad": {"name": "전어", "sell": 45}, "octopus": {"name": "문어", "sell": 110}, "red_seabream": {"name": "참돔", "sell": 450}}
const PRODUCT_ORDER := ["egg", "milk", "crucian", "minnow", "snail", "loach", "crayfish", "smelt", "carp", "catfish", "trout", "mandarin", "eel", "golden_carp",
	"goby", "clam", "mullet", "crab", "flounder", "mackerel", "shad", "octopus", "red_seabream"]


# ---------- 연못 낚시 (2026-12-01 사용자 요청) [숫자는 임시] ----------
# 연못을 누르면 해달이 연못가에서 낚싯대를 던져요. 찌가 쏙 잠기면 톡, 움직이는 바늘이 초록 칸에 오면 톡.
# 한 번 던질 때 에너지 FISH_COST (놓쳐도 들어가요). 어떤 물고기가 무는지는 계절, 낮/밤, 비에 따라 달라요.
# seasons: 나오는 계절. time: "day" 낮(게임 12분 주기의 처음 8분), "night" 노을~새벽(나머지 4분), "any" 언제나
# where: 사는 곳 "fresh" 개울·연못, "sea" 서쪽 얕은 바다 (2026-12-02 사용자: 바닷가 낚시). 없으면 fresh
# w: 무는 비율, rain: 비 오는 날 w 에 곱하는 수, size: 크기 cm [작은, 큰], diff: 0 쉬움 ~ 1 어려움 (초록 칸이 좁고 바늘이 빨라요)
const FISH_LEVEL := 7          # 거북 할아버지가 낚싯대를 줘요
const FISH_COST := 4           # 던질 때마다 에너지 (심기·물 주기·수확과 같아요)
const FISH := {
	"crucian": {"seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 30, "size": [10, 28], "diff": 0.1, "xp": 2,
		"desc": "연못 어디에나 사는 붕어. 처음 낚시하는 해달도 잘 낚아요."},
	"minnow": {"seasons": ["spring", "summer"], "time": "day", "w": 25, "size": [6, 13], "diff": 0.2, "xp": 1,
		"desc": "햇살 아래 반짝반짝 떼 지어 다니는 작은 물고기."},
	"snail": {"seasons": ["spring", "summer", "autumn"], "time": "any", "w": 12, "rain": 1.5, "size": [2, 4], "diff": 0.0, "xp": 1,
		"desc": "돌에 붙어 사는 다슬기. 바다의 고둥 친척이라 해달이 반가워해요."},
	"loach": {"seasons": ["spring", "summer", "autumn"], "time": "any", "w": 5, "rain": 5.0, "size": [8, 18], "diff": 0.35, "xp": 3,
		"desc": "비 오는 날 신이 나서 올라오는 미꾸라지. 미끌미끌!"},
	"crayfish": {"seasons": ["spring", "summer"], "time": "night", "w": 20, "size": [5, 12], "diff": 0.3, "xp": 3,
		"desc": "밤에 돌 밑에서 기어 나오는 가재. 집게 조심!"},
	"smelt": {"seasons": ["winter"], "time": "any", "w": 35, "size": [8, 15], "diff": 0.2, "xp": 2,
		"desc": "추운 겨울에만 잡히는 투명한 빙어."},
	"carp": {"seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 12, "size": [30, 80], "diff": 0.45, "xp": 5,
		"desc": "힘이 센 잉어. 연못의 터줏대감이에요."},
	"catfish": {"seasons": ["spring", "summer", "autumn"], "time": "night", "w": 18, "rain": 1.5, "size": [30, 75], "diff": 0.5, "xp": 6,
		"desc": "수염이 멋진 메기. 어두워지면 먹이를 찾아 나와요."},
	"trout": {"seasons": ["autumn", "winter"], "time": "any", "w": 15, "size": [25, 55], "diff": 0.45, "xp": 6,
		"desc": "차가운 물을 좋아하는 송어. 날씨가 쌀쌀해지면 나와요."},
	"mandarin": {"seasons": ["summer", "autumn"], "time": "day", "w": 7, "size": [20, 50], "diff": 0.7, "xp": 12,
		"desc": "얼룩무늬가 멋진 쏘가리. 날쌔서 잡기 어려워요."},
	"eel": {"where": ["fresh", "sea"], "seasons": ["summer", "autumn"], "time": "night", "w": 6, "rain": 2.0, "size": [40, 90], "diff": 0.75, "xp": 15,
		"desc": "여름밤에 나오는 뱀장어. 기운이 펄펄 나는 보양식 재료!"},
	"golden_carp": {"seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 1.2, "size": [50, 100], "diff": 0.9, "xp": 40,
		"desc": "연못의 전설, 황금 잉어. 낚으면 행운이 온대요!"},
	# 꽝: 가방에는 안 들어가고 도감에만 남아요. 해달이 바다에서 날린 그 투자...
	# ----- 바다 물고기 (모래사장 앞 얕은 바다) -----
	"goby": {"where": ["sea"], "seasons": ["spring", "summer", "autumn"], "time": "any", "w": 30, "size": [8, 20], "diff": 0.1, "xp": 2,
		"desc": "갯벌을 폴짝폴짝 뛰어다니는 망둥어. 눈이 동그래요."},
	"clam": {"where": ["sea"], "seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 22, "size": [3, 6], "diff": 0.0, "xp": 1,
		"desc": "모래 속에 숨은 바지락. 해달이 바다에서 제일 좋아하던 간식!"},
	"mullet": {"where": ["sea"], "seasons": ["spring", "summer", "autumn", "winter"], "time": "day", "w": 18, "size": [30, 70], "diff": 0.4, "xp": 5,
		"desc": "물 위로 펄쩍 뛰어오르는 숭어. 힘이 아주 세요."},
	"crab": {"where": ["sea"], "seasons": ["spring", "autumn"], "time": "any", "w": 14, "rain": 1.5, "size": [10, 22], "diff": 0.35, "xp": 4,
		"desc": "봄과 가을에 살이 오르는 꽃게. 집게를 번쩍!"},
	"flounder": {"where": ["sea"], "seasons": ["spring"], "time": "any", "w": 14, "size": [20, 40], "diff": 0.45, "xp": 6,
		"desc": "봄 바다의 납작한 도다리. 두 눈이 한쪽에 모여 있어요."},
	"mackerel": {"where": ["sea"], "seasons": ["summer", "autumn"], "time": "day", "w": 20, "size": [25, 45], "diff": 0.4, "xp": 5,
		"desc": "등이 파랗게 반짝이는 고등어. 떼 지어 몰려와요."},
	"shad": {"where": ["sea"], "seasons": ["autumn"], "time": "any", "w": 16, "size": [15, 30], "diff": 0.45, "xp": 6,
		"desc": "가을 전어 굽는 냄새에 집 나간 해달도 돌아온대요."},
	"octopus": {"where": ["sea"], "seasons": ["spring", "summer", "autumn", "winter"], "time": "night", "w": 9, "size": [30, 90], "diff": 0.7, "xp": 12,
		"desc": "밤바다의 문어. 낚싯줄을 다리로 꼭 붙잡고 안 놔줘요."},
	"red_seabream": {"where": ["sea"], "seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 1.2, "size": [40, 90], "diff": 0.9, "xp": 40,
		"desc": "바다의 귀한 손님, 붉은 참돔. 바다 친구들이 부러워할 거예요!"},
	"shell_bond": {"where": ["fresh", "sea"], "seasons": ["spring", "summer", "autumn", "winter"], "time": "any", "w": 3, "size": [0, 0], "diff": 0.0, "xp": 1, "junk": true,
		"name": "조개 투자 증서",
		"desc": "해순이가 권한 '황금 조개 펀드' 증서. 왜 연못에서 나오는 거지... 휴지 조각이 됐어요."},
}
const FISH_ORDER := ["crucian", "minnow", "snail", "loach", "crayfish", "smelt", "carp", "catfish", "trout", "mandarin", "eel", "golden_carp",
	"goby", "clam", "mullet", "crab", "flounder", "mackerel", "shad", "octopus", "red_seabream", "shell_bond"]
const FISH_WHERE_NAMES := {"fresh": "개울·연못", "sea": "바닷가"}
const FISH_TIME_NAMES := {"day": "낮", "night": "밤", "any": "언제나"}
const FISH_WAIT := [1.4, 4.0]       # 찌를 던지고 물 때까지 기다리는 초 (아무렇게나 이 사이)
const FISH_BITE_WINDOW := [1.1, 0.6]  # 찌가 잠긴 뒤 눌러야 하는 초 (쉬운 물고기, 어려운 물고기)
const FISH_ZONE := [0.38, 0.13]     # 초록 칸 넓이 (막대 전체가 1)
const FISH_SPEED := [0.7, 1.7]      # 바늘이 막대를 한 번 오가는 빠르기 (초당 번)

# ---------- 동물 하나하나 (이름, 성별, 성격, 품종) ----------
# 새로 데려온 동물은 "닭1", "닭2"처럼 이름이 붙고, 창에서 이름을 바꿀 수 있어요.
# 수컷도 똑같이 달걀/우유를 줘요 (내 결정: 교배 때문에 수컷을 들여도 손해가 없게).
const ANIMAL_NAME_MAX := 8   # 이름 글자 수 한도
const GENDER_NAMES := {"chicken": {"f": "암탉", "m": "수탉"}, "cow": {"f": "암소", "m": "수소"}}  # 젖소 수컷은 수소 (사용자 2026-11-30: 황소는 맞지 않아요)
const GENDER_COLORS := {"f": Color("#e5608a"), "m": Color("#3f86d6")}

# 성격 [임시 숫자]: walk 걷는 빠르기, rest 쉬는 시간, range 돌아다니는 넓이 (배),
# time 달걀/우유 만드는 시간 (배), xp 경험치 (배), feed 먹이 에너지 더, double 2개 줄 확률
const PERSONALITIES := {
	"relaxed": {"name": "느긋해요", "desc": "천천히 걷고 자주 쉬어요. 만드는 데 조금 오래 걸리지만 경험치를 더 줘요",
		"walk": 0.6, "rest": 1.8, "range": 1.0, "time": 1.15, "xp": 1.5, "feed": 0, "double": 0.0},
	"glutton": {"name": "먹보", "desc": "먹이를 조금 더 먹어요 (에너지 +1). 대신 가끔 두 개를 줘요",
		"walk": 0.9, "rest": 1.0, "range": 1.0, "time": 1.0, "xp": 1.0, "feed": 1, "double": 0.3},
	"diligent": {"name": "부지런해요", "desc": "쉬지 않고 일해요. 달걀/우유를 더 빨리 만들어요",
		"walk": 1.1, "rest": 0.7, "range": 1.0, "time": 0.85, "xp": 1.0, "feed": 0, "double": 0.0},
	"curious": {"name": "호기심쟁이", "desc": "멀리까지 돌아다녀요. 가끔 뭔가 하나 더 찾아와요",
		"walk": 1.2, "rest": 0.8, "range": 1.6, "time": 1.0, "xp": 1.0, "feed": 0, "double": 0.1},
	"shy": {"name": "수줍어요", "desc": "집 가까이에만 있어요. 아껴 주면 경험치를 조금 더 줘요",
		"walk": 0.8, "rest": 1.3, "range": 0.5, "time": 1.0, "xp": 1.25, "feed": 0, "double": 0.0},
	"playful": {"name": "장난꾸러기", "desc": "깡충깡충 뛰어다녀요. 보기만 해도 기분이 좋아요",
		"walk": 1.6, "rest": 0.5, "range": 1.2, "time": 1.0, "xp": 1.0, "feed": 0, "double": 0.0},
}
const PERSONALITY_ORDER := ["relaxed", "glutton", "diligent", "curious", "shy", "playful"]

# 품종 [임시 숫자]. 두 가지 방법으로 더 좋은 품종을 얻어요 (사용자 요청)
#  1) 교배로 한 단계씩 좋은 품종 (BREED_UP_CHANCE, level: 그 품종이 태어날 수 있는 레벨, price: 떠나보낼 때 값의 기준). 상점은 basic 만
#  2) 교배로 희귀 품종 (rare 1 이상이면 희귀)
#  grade: 등급 1~4. BREED_GRADES 의 빠르기/두 개 줄 확률/경험치가 붙어요.
#  tint: 그림 색 (그 품종 그림이 따로 없을 때 기본 그림에 입히는 색). gene: 숨은 희귀 유전자를 가질 확률
#  그림 파일 assets/art/<동물>_<품종>_idle.png, _walk.png 가 있으면 그 그림을 써요 (codex-batch17-breeds.md).
const ANIMAL_BREEDS := {
	"chicken": {
		"basic": {"name": "보통 닭", "rare": 0, "grade": 1, "level": 3, "price": 50, "tint": "#ffffff", "gene": 0.1},
		"brown": {"name": "갈색 토종닭", "rare": 0, "grade": 2, "level": 8, "price": 200, "tint": "#e0a878", "gene": 0.15,
			"desc": "튼튼한 토종닭. 달걀을 더 빨리 낳아요"},
		"silky": {"name": "청계", "rare": 0, "grade": 3, "level": 13, "price": 450, "tint": "#a8b4d8", "gene": 0.3,
			"desc": "푸른 달걀을 낳는 귀한 닭. 희귀 유전자도 잘 품고 있어요"},
		"golden": {"name": "황금 닭", "rare": 1, "grade": 3, "tint": "#ffd040", "desc": "색 희귀 유전자 두 개가 만나 태어난 반짝이는 닭"},
		"starry": {"name": "별무늬 닭", "rare": 1, "grade": 3, "tint": "#c8a8ff", "desc": "무늬 희귀 유전자 두 개가 만나 깃털에 별이 생긴 닭"},
		"rainbow": {"name": "무지개 닭", "rare": 2, "grade": 4, "tint": "rainbow", "desc": "색과 무늬 희귀 유전자를 모두 가진 전설의 닭"},
	},
	"cow": {
		"basic": {"name": "얼룩 젖소", "rare": 0, "grade": 1, "level": 5, "price": 150, "tint": "#ffffff", "gene": 0.1},
		"jersey": {"name": "저지 젖소", "rare": 0, "grade": 2, "level": 10, "price": 450, "tint": "#d8a070", "gene": 0.15,
			"desc": "진한 우유를 주는 갈색 젖소. 우유를 더 빨리 만들어요"},
		"highland": {"name": "고원 젖소", "rare": 0, "grade": 3, "level": 15, "price": 900, "tint": "#c87850", "gene": 0.3,
			"desc": "털이 복슬복슬한 산골 젖소. 희귀 유전자도 잘 품고 있어요"},
		"choco": {"name": "초코 젖소", "rare": 1, "grade": 3, "tint": "#8a5a3a", "desc": "색 희귀 유전자 두 개가 만나 태어난 초콜릿빛 젖소"},
		"heart": {"name": "하트무늬 젖소", "rare": 1, "grade": 3, "tint": "#ffb0c8", "desc": "무늬 희귀 유전자 두 개가 만나 몸에 하트가 생긴 젖소"},
		"cloud": {"name": "구름 젖소", "rare": 2, "grade": 4, "tint": "rainbow", "desc": "색과 무늬 희귀 유전자를 모두 가진 전설의 젖소"},
	},
}
const BREED_ORDER := {"chicken": ["basic", "brown", "silky", "golden", "starry", "rainbow"],
		"cow": ["basic", "jersey", "highland", "choco", "heart", "cloud"]}
# 아기의 유전자가 "r" 두 개면 희귀종: color 둘 → 색 희귀종, pattern 둘 → 무늬 희귀종, 둘 다 → 전설 품종
const RARE_BY_GENES := {
	"chicken": {"color": "golden", "pattern": "starry", "both": "rainbow"},
	"cow": {"color": "choco", "pattern": "heart", "both": "cloud"},
}
# 등급: time 만드는 시간 (배), double 두 개 줄 확률 더하기, xp 경험치 (배), sell 떠나보낼 때 받는 코인
const BREED_GRADES := {
	1: {"name": "보통", "time": 1.0, "double": 0.0, "xp": 1.0, "star": ""},
	2: {"name": "좋음", "time": 0.85, "double": 0.1, "xp": 1.1, "star": "★"},
	3: {"name": "아주 좋음", "time": 0.7, "double": 0.2, "xp": 1.25, "star": "★★"},
	4: {"name": "전설", "time": 0.6, "double": 0.35, "xp": 1.5, "star": "★★★"},
}
# 유전자: 엄마, 아빠에게서 하나씩 받아요. "n" 보통, "r" 숨은 희귀 유전자.
# 희귀 유전자를 하나 가진 동물은 창에 "희귀 기운"이 보여요. 둘 다 가진 엄마 아빠면 아기가 희귀종일 확률 1/4.
const ANIMAL_GENES := ["color", "pattern"]
const GENE_NAMES := {"color": "색", "pattern": "무늬"}
const RARE_GENE_CHANCE := 0.1   # 품종에 gene 이 없을 때 쓰는 확률 [임시]

# ---------- 교배 [임시 숫자] ----------
# 같은 동물의 암컷과 수컷을 짝지어 주면 시간이 지나 아기가 태어나요. 집에 빈자리가 있어야 해요.
# 아기는 작게 태어나서 grow 초 동안 자란 뒤부터 달걀/우유를 만들어요.
# 성격은 엄마나 아빠를 닮거나(70%) 새로 생겨요. 품종은 엄마나 아빠 중 하나 (희귀종 부모는 보통 품종으로 쳐요).
const BREEDING := {
	"chicken": {"level": 6, "price": 40, "seconds": 600.0, "grow": 600.0, "baby": "병아리", "wait": "알 품는 중"},
	"cow": {"level": 9, "price": 120, "seconds": 1200.0, "grow": 1200.0, "baby": "송아지", "wait": "아기 기다리는 중"},
}
# 좋은 품종은 상점에서 안 팔아요 (사용자 요청). 짝 지어 주면 이 확률로 엄마 아빠 중 좋은 쪽보다 한 단계 위 품종이 태어나요.
# 그 품종의 level 보다 레벨이 낮으면 한 단계 위로는 안 올라가요. (보통 → 갈색 토종닭 → 청계, 얼룩 → 저지 → 고원)
const BREED_UP_CHANCE := 0.2
const BREED_REST := 1800.0    # 짝짓기 뒤 엄마 아빠가 쉬는 시간 (현실 초)
const PERSONALITY_INHERIT := 0.7
const ANIMAL_RELEASE_RATE := 0.5  # 떠나보내면 산 값의 반을 받아요. 희귀종은 RARE_RELEASE 코인
const RARE_RELEASE := {1: 600, 2: 1500}

# ---------- 쟁기 소 품종 [임시] ----------
# 레벨이 오르면 더 좋은 소로 바꿀 수 있어요 (농장엔 한 마리). speed 걷는 빠르기, till 밭 가는 시간(배),
# nutrient 밭을 갈 때 흙에 더해 주는 영양분
const OX_BREEDS := {
	"basic": {"name": "쟁기 소", "level": 10, "price": 200, "speed": 1.0, "till": 1.0, "nutrient": 0, "tint": "#ffffff",
		"desc": "수확한 밭을 알아서 갈아 줘요"},
	"strong": {"name": "튼튼한 일소", "level": 13, "price": 700, "speed": 1.6, "till": 0.6667, "nutrient": 0, "tint": "#c8885a",
		"desc": "걸음도 쟁기질도 빨라요 (한 칸 2초)"},
	"golden": {"name": "황금 쟁기 소", "level": 17, "price": 1800, "speed": 2.2, "till": 0.3334, "nutrient": 10, "tint": "#ffd860",
		"desc": "아주 빠르고 (한 칸 1초), 갈면서 흙에 영양분 +10"},
}
const OX_BREED_ORDER := ["basic", "strong", "golden"]

# ---------- 건물 ----------
# 2x2칸 건물. 처음엔 집과 밭만 있고, 레벨이 되면 상점에서 사서 원하는 풀밭에 지어요. [임시] 레벨과 가격
# 꾸미기(옮기기)로 자리와 좌우 방향을 바꿀 수 있어요.
# (예전 저장 파일은 건물이 저절로 생기던 방식 그대로예요)
const BUILDINGS := ["kitchen", "market", "coop", "barn", "lab"]
const BUILDING_NAMES := {"kitchen": "야외 부엌", "market": "공판장", "coop": "닭장", "barn": "축사", "lab": "연구소"}
const BUILDING_ORDER := ["kitchen", "lab", "market", "coop", "barn"]  # 상점에 나오는 순서
const BUILDING_INFO := {
	"kitchen": {"level": 3, "price": 20, "desc": "요리를 해요"},
	"lab": {"level": 2, "price": 40, "desc": "부엉이 박사와 기술을 배워요"},
	"market": {"level": 2, "price": 40, "desc": "작물을 팔아요"},
	"coop": {"level": 5, "price": 120, "desc": "닭을 키워 달걀을 얻어요"},
	"barn": {"level": 6, "price": 250, "desc": "젖소를 키워 우유를 얻어요"},
}
# ---------- 건물 업그레이드 (사용자 결정 2026-12-01: 남는 코인을 쓸 곳) [임시 값] ----------
# 부엌: 화덕을 하나 더 놓아 오래 걸리는 요리를 두 개 같이 올려요.
# 닭장/축사 넓히기: 단계마다 닭장(축사) 하나에 들어가는 마리 수가 늘어요 (지어 둔 닭장 모두).
const UPGRADES := {
	"kitchen": [
		{"level": 8, "price": 2000, "name": "화덕 하나 더", "desc": "오래 걸리는 요리를 두 개 같이 올려요"},
	],
	"coop": [
		{"level": 13, "price": 3000, "research": "big_homes", "name": "닭장 넓히기 1단계", "desc": "닭장마다 닭 2마리 더", "add": 2},
		{"level": 15, "price": 8000, "research": "big_homes", "name": "닭장 넓히기 2단계", "desc": "닭장마다 닭 2마리 더", "add": 2},
		{"level": 17, "price": 20000, "research": "big_homes", "name": "닭장 넓히기 3단계", "desc": "닭장마다 닭 2마리 더", "add": 2},
	],
	"barn": [
		{"level": 14, "price": 5000, "research": "big_homes", "name": "축사 넓히기 1단계", "desc": "축사마다 젖소 1마리 더", "add": 1},
		{"level": 16, "price": 12000, "research": "big_homes", "name": "축사 넓히기 2단계", "desc": "축사마다 젖소 1마리 더", "add": 1},
		{"level": 19, "price": 35000, "research": "big_homes", "name": "축사 넓히기 3단계", "desc": "축사마다 젖소 2마리 더", "add": 2},
	],
}
const UPGRADE_ORDER := ["kitchen", "coop", "barn"]
# Lv20 부터는 밭을 코인으로 더 사요 (사용자 결정 2026-12-01). 살수록 비싸져요: k번째 = 기본 + 오름 x (k-1)
const EXTRA_FIELD_LEVEL := 20
const EXTRA_FIELD_PRICE := 5000
const EXTRA_FIELD_STEP := 2500
const EXTRA_FIELD_MAX := 25

const COOP_LEVEL := 5
const BARN_LEVEL := 6


# ---------- 거북이 할아버지 (옆집 농사 고수, 공판장 주인 NPC) [임시] ----------
const TURTLE_NAME := "거북 할아버지"
const TURTLE_HELLO := [
	"어서 오게, 해달이. 옆집 낡은 집을 샀다지? 나는 바로 옆집 사는 거북일세.",
	"오래 비어 있던 집이라 잡초가 무성하지. 그래도 흙은 좋다네. 내가 이 동네에서 농사만 팔십 년을 지었거든.",
	"조개값은 오르기도 내리기도 하지만, 흙은 정성을 들인 만큼 꼭 돌려준다네. 서두르지 말게.",
	"이웃끼리 돕고 살아야지. 처음 일은 내가 옆에서 하나씩 알려 주겠네. 먼저 화면부터 같이 보세!",
]
# 차례대로 부탁해요. 끝까지 가면 처음부터 다시 (보상은 그대로). level 보다 낮으면 그 부탁은 건너뛰어요
const TURTLE_REQUESTS := [
	{"level": 1, "needs": {"turnip": 3}, "coins": 60, "xp": 10, "talk": "순무 3개만 가져다주겠나? 국 끓일 때 넣으면 그만이거든.", "after": "어제 그 순무로 국을 끓였다네. 오랜만에 속이 뜨끈하더구먼. 자네 순무는 단맛이 다르더군."},
	{"level": 1, "needs": {"turnip": 5}, "coins": 90, "xp": 15, "talk": "손주들이 놀러 온다네. 순무 5개면 넉넉하겠어.", "after": "손주들이 순무를 서로 먹겠다고 싸우지 뭔가. 허허, 다음엔 더 많이 부탁해야겠어."},
	{"level": 4, "needs": {"turnip_soup": 1}, "coins": 110, "xp": 20, "talk": "요즘 입맛이 없구먼. 따끈한 순무 수프 한 그릇이 생각나네.", "after": "순무 수프 덕에 입맛이 돌아왔다네. 오늘 아침엔 밥을 두 그릇이나 먹었지 뭔가."},
	{"level": 2, "needs": {"potato": 3}, "coins": 130, "xp": 20, "talk": "감자 3개 부탁하네. 찐 감자는 등딱지까지 따뜻해지거든.", "after": "찐 감자를 먹고 등딱지를 햇볕에 말렸더니, 이게 바로 행복이더구먼."},
	{"level": 3, "needs": {"pumpkin": 2}, "coins": 220, "xp": 30, "talk": "가을 잔치에 쓸 호박 2개가 필요하다네.", "after": "가을 잔치에서 자네 호박이 제일 크다고 다들 놀랐다네. 누가 키웠냐고 묻길래 자네 이름을 댔지."},
	{"level": 4, "needs": {"potato_stew": 1}, "coins": 180, "xp": 30, "talk": "감자 스튜를 먹어 본 지가 오래야. 한 그릇 끓여 주겠나?", "after": "감자 스튜를 먹다가 옛 생각이 나서 좀 울었다네. 늙으면 눈물이 많아져. 고맙네."},
	{"level": 6, "needs": {"corn_soup": 1}, "coins": 250, "xp": 40, "talk": "옥수수 수프가 그렇게 달고 고소하다던데. 한 그릇 맛보고 싶구먼.", "after": "옥수수 수프가 소문대로 달고 고소하더군. 이 나이에 새 맛을 알게 되다니."},
	{"level": 7, "needs": {"strawberry_cake": 1}, "coins": 350, "xp": 50, "talk": "손녀 생일이라네. 딸기 케이크를 하나 부탁해도 되겠나?", "after": "손녀가 케이크를 보고 폴짝폴짝 뛰었다네. 해달 아저씨한테 고맙다고 전해 달라더군."},
	{"level": 9, "needs": {"kimchi": 1}, "coins": 450, "xp": 70, "talk": "김장철이 왔구먼. 자네 배추로 담근 김치 맛 좀 보세.", "after": "자네 김치로 겨울 걱정 끝일세. 바닷가 이웃들한테도 조금씩 나눠 줬다네."},
	{"level": 20, "needs": {"ginseng_porridge": 1}, "coins": 3000, "xp": 400, "talk": "요즘 등딱지가 시리다네. 인삼 보양죽 한 그릇이면 백 년은 더 살겠어.", "after": "인삼죽을 먹었더니 등딱지가 반질반질해졌어. 백 년은 몰라도 십 년은 더 살겠구먼, 허허."},
	{"level": 11, "needs": {"tomato_soup": 1}, "coins": 700, "xp": 110, "talk": "빨간 토마토로 끓인 수프라... 이 늙은이도 한번 먹어 보세.", "after": "토마토 수프라는 거, 처음엔 빨개서 매운 줄 알았는데 새콤하니 좋더군."},
	{"level": 13, "needs": {"sweet_potato": 5}, "coins": 900, "xp": 140, "talk": "다람쥐 꼬마가 고구마를 그렇게 좋아한다지 뭔가. 5개만 주겠나?", "after": "다람쥐 꼬마가 고구마를 볼에 잔뜩 넣고 가는 걸 봤다네. 볼이 이만했지, 허허."},
	{"level": 15, "needs": {"fried_rice": 1}, "coins": 1100, "xp": 180, "talk": "볶음밥이라는 걸 들어 봤나? 쌀알이 톡톡 튄다더군.", "after": "볶음밥 쌀알이 정말 톡톡 튀더군. 이가 시원찮아도 먹기 좋았다네."},
	{"level": 17, "needs": {"melon_bingsu": 1}, "coins": 1400, "xp": 220, "talk": "올여름은 유난히 덥구먼. 시원한 멜론 빙수 한 그릇 부탁하네.", "after": "멜론 빙수 덕에 올여름을 무사히 났다네. 머리가 띵했지만 말이야."},
	{"level": 19, "needs": {"grape_ade": 1}, "coins": 1700, "xp": 260, "talk": "포도 에이드... 젊은 것들이 마시는 거라지만 궁금하구먼.", "after": "포도 에이드를 마셨더니 젊어지는 기분이더군. 젊은 것들이 왜 마시는지 알겠어."},
	{"level": 20, "needs": {"peach_pie": 1}, "coins": 2200, "xp": 320, "talk": "내 생일일세. 복숭아 파이가 있다면 더 바랄 게 없겠네.", "after": "내 생일상에 복숭아 파이가 올라가니 다들 부러워하더군. 이렇게 좋은 생일은 처음이었다네."},
]


# ---------- 처음 하는 사람 안내 (거북 할아버지가 알려 줘요) ----------
# 순서대로 보여 주지만, 먼저 해 버린 단계는 건너뛰어요.
# ok: true 인 단계는 말만 하고 "알겠어요" 를 누르면 넘어가요. ui: 그동안 반짝일 화면 버튼 (energy, shop, bag...)
# 흐름: 심기 → 물 → (빨리 자라는) 순무 수확. 요리는 Lv3 체험 퀘스트 '첫 요리'에서 배워요
# (2026-12-03 사용자: 일하다 에너지가 모자란 걸 겪어 봐야 요리가 왜 필요한지 알아요)
const TUTORIAL := [
	{"id": "plant", "text": "먼저 반짝이는 밭을 눌러 '씨 뿌리기'에서 순무를 고르고 '뿌리기'를 누르게. 그 밭은 바로 심어진다네."},
	# 2026-12-08 사용자: 첫 심기 안내가 길어서 둘로 나눴어요 (한 칸 심기 → 문질러 한꺼번에 심기)
	{"id": "plant_more", "text": "잘했네! 이번엔 손가락을 떼지 말고 다른 밭들 위로 쓱 문질러 보게. 한꺼번에 심어진다네. 굳은 밭도 알아서 갈아 준다네."},
	{"id": "water", "text": "흙이 촉촉해야 좋은 작물이 된다네. 물을 거르면 다 자라긴 해도 품질이 떨어지지. 심은 밭을 누르고 '물 주기'를 고른 뒤, 다른 밭도 쓱 문질러 주게."},
	{"id": "harvest", "text": "순무가 다 자라면 말풍선이 뜬다네. 말풍선을 누르거나, 다 자란 순무 위를 쓱 문질러 한꺼번에 수확하게. 기다리는 동안 잡초를 뽑아도 좋지."},
]
# 첫 인사 뒤 화면 안내: 거북 할아버지가 화면의 막대와 버튼을 하나씩 짚어 줘요.
# target 은 hud.gd 가 아는 이름 (level, energy, coin, date, shop, edit, daily, settings, bag).
# 그 밖의 이름은 "tour_이름" 그룹에 든 노드를 찾아요 (예: 조이스틱 노드를 "tour_joystick" 그룹에 넣으면 나와요).
# 찾을 수 없는 target 단계는 건너뛰어요. target 이 "" 이면 강조 없이 말만.
# {regen} 은 에너지가 1 차는 초로 바뀌어요.
# 처음에는 꼭 필요한 것(레벨, 에너지, 코인)만 알려 줘요 (사용자 요청 2026-11-30).
# 상점, 꾸미기, 할 일, 가방, 날씨는 필요해질 때 CONTEXT_TOURS 로 하나씩 알려 줘요.
const UI_TOUR := [
	{"target": "level", "text": "왼쪽 위 파란 막대는 레벨일세. 농사짓고 요리하고 부탁을 들어주면 경험치가 차고, 가득 차면 레벨이 오른다네. 레벨이 오르면 새 작물과 건물이 열리지."},
	{"target": "energy", "text": "노란 번개는 에너지일세. 씨 뿌리기, 물 주기, 잡초 치우기처럼 일을 할 때마다 조금씩 줄어든다네. 다 떨어지면 일을 못 하니 잘 살피게."},
	{"target": "coin", "text": "그 아래 금화는 코인일세. 작물을 팔거나 부탁을 들어주면 생기고, 이것저것 살 때 쓴다네."},
	{"target": "", "text": "나머지는 그때그때 알려 주겠네. 자, 밭으로 가서 순무부터 심어 보세! 무엇을 할지는 왼쪽 아래에서 내가 하나씩 알려 주지."},
]

# 필요할 때 한 번씩 나오는 화면 안내. 거북 할아버지가 상황에 맞는 말로 시작해요.
# 언제 나오는지는 hud.gd _context_tour_now() 에서 정해요. 본 것은 GameState.tours_seen 에 저장.
# {fields} 는 지금 가질 수 있는 밭 수, {building} 은 방금 지은 건물 이름, {weather} 는 "비가" 나 "눈이".
const CONTEXT_TOURS := {
	# 처음 안내에서 부엌을 지을 때 (또는 밭이 늘었을 때 아직 안 봤으면 같이)
	"shop": [
		{"target": "shop", "text": "건물은 여기 '상점'에서 산다네. 오른쪽 맨 위 버튼일세."},
		{"target": "shop", "text": "상점에는 건물, 밭, 동물, 꾸미기 칸이 있다네. 레벨이 오르면 살 수 있는 것이 늘어나지. 산 건물과 밭은 빈 풀밭에 놓으면 된다네."},
	],
	# 레벨이 올라 밭을 더 가질 수 있게 됐을 때
	"field": [
		{"target": "shop", "text": "밭이 모자라지는 않나? 6개 해 가지고 부자가 될 수 있겠냐? 허허. 레벨이 올라서 이제 밭을 {fields}개까지 가질 수 있다네. 상점의 '밭' 칸에서 공짜로 받아 가게."},
	],
	# 처음 안내가 끝난 뒤 건물을 새로 지었을 때
	"edit": [
		{"target": "edit", "text": "{building} 위치를 변경하고 싶나? 여기 '꾸미기'를 누르면 건물과 장식을 손가락으로 끌어서 옮기고, 방향도 바꿀 수 있다네."},
	],
	# 처음 안내가 끝난 뒤 받을 보상이 생겼을 때 (빨간 점)
	"daily": [
		{"target": "daily", "text": "어이 해달이, '할 일'에 빨간 점이 떴구먼! 여기엔 오늘의 할 일 3개와 출석 선물, 이야기 목표가 있다네. 빨간 점이 뜨면 받을 보상이 있다는 뜻이니 꼭 눌러 보게."},
	],
	# 처음 안내가 끝난 뒤 도감에 처음 무언가가 등록됐을 때
	"book": [
		{"target": "book", "text": "허허, 방금 도감에 새 칸이 채워졌구먼! 여기 '도감'에는 거둔 작물, 만든 요리, 만난 동물과 이웃이 하나씩 모인다네. 모을수록 보물 상자를 받을 수 있지."},
	],
	# 처음 안내에서 요리를 먹을 때
	"bag": [
		{"target": "bag", "text": "다 된 요리는 여기 가방에 들어간다네. 거둔 작물과 장식도 다 여기 있지. 요리를 누르면 바로 먹을 수 있네."},
	],
	# 처음 안내가 끝난 뒤 처음 비나 눈이 올 때
	"date": [
		{"target": "date", "text": "오늘은 {weather} 오는구먼! 가운데 위에 날짜와 날씨가 나온다네. 여기선 1분이 하루, 30일이 한 달이지. 비 오는 날엔 밭에 물을 안 줘도 된다네."},
	],
}

# 설정에서 '화면 안내 다시 보기'를 누르면 모두 보여 줘요
const UI_TOUR_REPLAY := [
	{"target": "level", "text": "왼쪽 위 파란 막대는 레벨일세. 농사짓고 요리하고 부탁을 들어주면 경험치가 차고, 가득 차면 레벨이 오른다네. 레벨이 오르면 새 작물이 열리고, 새 건물을 지을 수 있지. 막대를 누르면 무엇이 열리는지 볼 수 있네."},
	{"target": "energy", "text": "노란 번개는 에너지일세. 씨 뿌리기, 물 주기, 잡초 치우기처럼 일을 할 때마다 조금씩 줄어든다네. 다 떨어지면 일을 못 하니 잘 살피게."},
	{"target": "coin", "text": "그 아래 금화는 코인일세. 작물을 공판장에 팔거나 부탁을 들어주면 생기고, 상점에서 건물이나 밭, 장식을 살 때 쓴다네. 공판장 값은 날마다 바뀌니 잘 보고 팔게."},
	{"target": "date", "text": "가운데 위에는 날짜와 날씨가 나온다네. 여기선 1분이 하루, 30일이 한 달이지. 비가 오는 날엔 밭에 물을 안 줘도 된다네."},
	{"target": "joystick", "text": "왼쪽 아래를 손가락으로 누른 채 밀어 보게. 누른 자리에 조이스틱이 나타나서 해달이가 그쪽으로 걸어간다네. 톡 누르기만 하면 밭을 누른 것과 같지."},
	{"target": "shop", "text": "이제 오른쪽 버튼들을 보세. 상점에서는 건물과 밭, 비료, 장식을 산다네. 산 건물과 밭은 풀밭에 놓으면 되지. 지금은 집과 밭뿐이지만, 하나씩 늘려 가세."},
	{"target": "edit", "text": "꾸미기를 누르면 지은 건물과 장식을 손가락으로 끌어서 옮길 수 있다네. 농장을 마음대로 꾸며 보게."},
	{"target": "daily", "text": "할 일에는 오늘의 할 일과 출석 보상, 이야기 목표가 있다네. 빨간 점이 뜨면 받을 보상이 있다는 뜻이지."},
	{"target": "book", "text": "'메뉴'를 누르면 도감과 설정이 나온다네. 도감에는 거둔 작물, 만든 요리, 데려온 동물, 만난 이웃이 모인다네. 아직 못 찾은 칸은 까만 그림자로 보이지. 많이 모으면 보물 상자를 준다네."},
	{"target": "settings", "text": "설정에서는 음악과 효과음을 켜고 끌 수 있다네. 이 안내도 거기서 다시 볼 수 있지."},
	{"target": "bag", "text": "오른쪽 아래 가방에는 거둔 작물과 요리, 장식이 들어간다네. 요리는 가방에서 눌러 바로 먹을 수도 있지."},
	{"target": "", "text": "꿀팁 하나 알려 주지. 밭일은 한 칸씩 누르지 않아도 된다네. 밭을 눌러 '밭 갈기'나 '씨 뿌리기'를 한 번 고른 다음, 다른 밭들을 손가락으로 쓱 문지르게. 지나간 밭이 한꺼번에 갈리고 심어진다네. 물 주기와 수확도 똑같이 쓱 문지르면 되지."},
	{"target": "", "text": "자, 이제 밭으로 가 보세! 순무부터 심어 보자고. 무엇을 할지는 왼쪽 아래에서 내가 하나씩 알려 주겠네."},
]
const UI_TOUR_REPLAY_END := "화면 안내는 여기까지일세. 궁금하면 언제든 '메뉴'의 설정에서 다시 보게."

const TUTORIAL_DONE_TEXT := "허허, 이제 혼자서도 잘하겠구먼! 레벨이 오르면 상점에서 연구소나 공판장 같은 건물을 더 지을 수 있다네. 가끔 나를 찾아오게. 부탁할 일이 있을 걸세."
const TUTORIAL_REWARD := 80  # 안내를 다 마치면 주는 코인
const SNACK_ITEM := "roast_turnip"  # 부엌 전 에너지가 처음 바닥나면 할아버지가 주는 간식 [임시]
const SNACK_COUNT := 3              # 구운 순무 3개 = 에너지 24 [임시]
const TUTORIAL_GIFT_TURNIPS := 1  # 첫 요리 체험에서 순무가 없으면 할아버지가 하나 줘요
const TUTORIAL_GROW_SPEED := 2.0  # 처음 안내 중에는 작물이 이만큼 빨리 자라요 (첫 순무 1분)

# ---------- 부엉이 박사 첫 만남 (연구소를 처음 누르면) ----------
const OWL_HELLO := [
	["owl", "부엉! 손님이구먼. 나는 이 연구소를 맡은 부엉이 박사일세. 새 연구소를 지어 줘서 고맙네."],
	["otter:happy", "안녕하세요! 해달이에요. 바다에서 막 올라왔어요. 연구소에서는 뭘 하는 거예요?"],
	["owl", "농사와 요리를 더 잘하는 방법을 궁리하는 곳이지. 자네가 코인을 조금 내면, 내가 시간을 들여 새 기술을 알아낸다네."],
	["owl", "예를 들어 '굽기'를 배우면 부엌에서 요리를 할 수 있고, 나중엔 소에게 쟁기를 채우거나 스프링클러도 만들 수 있지."],
	["otter:happy", "와, 투자 같은 거네요? 이번엔 진짜 돌려받는 투자요!"],
	["owl:happy", "허허, 연구는 배신하지 않는다네. 레벨이 오를수록 배울 게 늘어나지. 첫 연구는 '굽기'일세. 레벨 3이 되면 시작할 수 있다네, 부엉."],
]

# ---------- 새 기능 안내 (처음 안내를 마친 뒤, 그 레벨이 되면 하나씩) ----------
# target: 화살표가 가리킬 곳. 해 보면 저절로 끝나고, "알겠어요" 를 눌러도 끝나요.
const FEATURE_TIPS := [
	# 할 일, 꾸미기 안내는 CONTEXT_TOURS 로 옮겼어요 (필요할 때 화면을 짚어 줘요)
	{"id": "fertilizer", "level": 2, "target": "", "text": "이제 상점에서 비료를 살 수 있네. 작물을 거둘수록 흙의 영양분이 줄어드니, 밭을 누르고 '비료 주기'를 해 보게."},
	# 낚시(Lv7)는 할 일의 체험 퀘스트(TRIALS)로 옮겼어요 (2026-12-03 사용자)
	{"id": "expand", "level": 10, "target": "gate", "text": "동쪽 숲길이 열렸다네. 길 너머 새 땅을 치우면 밭을 더 넓게 쓸 수 있지."},
	# 연구소·공판장·닭장·축사·스프링클러·쟁기 소 안내는 체험 퀘스트(TRIALS)로 옮겼어요 (2026-12-03 사용자)
	{"id": "regular", "level": 5, "target": "market", "text": "이제 공판장 단골일세. 작물을 팔면 값을 20% 더 쳐 준다네."},
	{"id": "long_crops", "level": 10, "target": "", "text": "와사비 씨앗이 생겼구먼! 와사비는 다 자라는 데 6시간이나 걸린다네. 대신 값이 아주 좋지. 잠자러 가기 전이나 오래 자리를 비울 때 심어 두게. 나중엔 아스파라거스와 인삼도 열린다네."},
	{"id": "giant", "level": 5, "target": "", "text": "재미난 얘기 하나 해 주지. 같은 작물을 네모나게 네 칸(2x2) 심고 상 등급으로 잘 키우면, 가끔 넷이 합쳐져 '거대 작물'이 된다네! 축제 품평회에 내면 금상감이지."},
	{"id": "big_crops", "level": 6, "target": "", "text": "이제부터 열리는 작물은 20~30분이 걸린다네. 심고 물을 준 뒤 다른 일을 하다 오게. 물은 30분 동안 마르지 않지."},
]


# ---------- 체험 퀘스트 (2026-12-03 사용자) ----------
# 새 기능이 열리면 '할 일'에 한 번짜리 체험 퀘스트가 생겨요. 작은 알림으로 알려 주고, '해 보기'를 누르면
# 거북 할아버지가 단계마다 갈 곳이나 누를 버튼을 짚어 줘요. '나중에'는 알림만 닫고 퀘스트는 남아요.
# steps: 순서대로. 뒤 단계를 먼저 하면 앞 단계도 한 걸로 쳐요. target: 가리킬 곳 (pond, book, shop, 건물...)
const TRIALS := [
	{"id": "book", "level": 1, "title": "첫 도감 등록", "who": "turtle", "reward": {"coins": 30},
		"intro": "허허, 방금 도감에 새 칸이 채워졌구먼!",
		"steps": [
			{"id": "open", "name": "도감에서 새 칸 보기", "target": "book", "text": "오른쪽 '메뉴'를 누르고 '도감'을 눌러 보게. 거둔 작물, 만든 요리, 만난 동물과 이웃이 하나씩 모인다네. 모을수록 보물 상자를 받을 수 있지."},
		],
		"done": "아직 못 찾은 칸은 까만 그림자로 보인다네. 하나씩 채워 보게."},
	{"id": "lab", "level": 2, "title": "연구소 짓기", "who": "turtle", "reward": {"coins": 40},
		"intro": "레벨 2가 됐구먼! 내 친구 부엉이 박사가 이 마을에서 연구를 하고 싶어 한다네.",
		"steps": [
			{"id": "build", "name": "상점에서 연구소 짓기", "target": "shop", "build": "lab", "text": "오른쪽 위 '상점'의 '건물' 칸에서 '연구소'를 사서 빈 풀밭에 지어 주게."},
			{"id": "meet", "name": "부엉이 박사 만나기", "target": "lab", "text": "연구소가 생겼구먼! 연구소를 눌러 부엉이 박사와 인사를 나눠 보게."},
		],
		"done_who": "owl", "done": "레벨 3이 되면 첫 연구로 '굽기'를 가르쳐 주지, 부엉! 그때 다시 들르게."},
	{"id": "market", "level": 2, "title": "첫 판매", "who": "turtle", "reward": {"coins": 40},
		"intro": "남는 작물이 쌓이면 팔아야지.",
		"steps": [
			{"id": "build", "name": "상점에서 공판장 짓기", "target": "shop", "build": "market", "text": "오른쪽 위 '상점'의 '건물' 칸에서 '공판장'을 사서 빈 풀밭에 지어 보게."},
			{"id": "sell", "name": "작물 한 개 팔기", "target": "market", "text": "공판장을 눌러 '팔기'에서 작물 하나를 팔아 보게. 값은 날마다 바뀌니 '시세보기'도 한번 보게나."},
		],
		"done": "잘했네! 값이 오를 때 팔면 코인을 더 번다네."},
	# 첫 요리 (2026-12-03 사용자: 부엌과 굽기는 Lv3. 일하다 에너지가 모자란 걸 겪은 뒤에 요리를 배워요)
	{"id": "cook", "level": 3, "title": "첫 요리", "who": "turtle", "reward": {"coins": 60},
		"intro": "일하다 보면 기운이 금방 떨어지지? 가만히 쉬어도 조금씩 차지만, 맛있는 걸 먹으면 훨씬 빨리 찬다네. 이제 요리를 배울 때일세.",
		"steps": [
			{"id": "research", "name": "연구소에서 굽기 배우기", "target": "lab", "text": "연구소에서 '굽기'를 골라 보게. 처음 한 번은 부엉이 박사가 공짜로, 금방 끝내 준다네."},
			{"id": "build", "name": "상점에서 야외 부엌 짓기", "target": "shop", "build": "kitchen", "text": "요리를 하려면 부엌이 있어야겠지. '상점'의 '건물' 칸에서 '야외 부엌'을 사서 빈 풀밭에 지어 보게."},
			{"id": "cook", "name": "구운 순무 만들기", "target": "kitchen", "text": "부엌을 눌러 '구운 순무'를 만들어 보게. 순무 하나면 되고, 굽기는 금방이라네."},
			{"id": "eat", "name": "요리 먹기", "target": "bag", "text": "다 된 요리는 부엌 창이나 가방에서 눌러 먹을 수 있다네. 먹어서 기운을 채워 보게."},
		],
		"done_who": "chef", "done": "어때, 기운이 나지? 금방 되는 요리는 기운을 조금, 오래 걸리는 요리는 기운을 많이 채워 줘. 모르는 건 언제든 부엌에서 나를 불러!"},
	# 병해충 (2026-12-03 사용자: 가볍게, Lv5). 작물은 안 죽고, 오래 두면 한 등급 내려가요
	{"id": "pest", "level": 5, "title": "벌레 쫓기", "who": "turtle", "reward": {"coins": 80},  # 보상 [임시]
		"intro": "날이 풀리니 밭에 벌레가 꼬이기 시작했구먼.",
		"steps": [
			{"id": "plant", "name": "작물 심어 두기", "target": "", "text": "벌레는 자라는 작물에 붙는다네. 밭에 작물을 심어 두게."},
			{"id": "shoo", "name": "작물에 붙은 벌레 쫓기", "target": "pest", "text": "저기 작물 위에 벌레 말풍선이 떴구먼! 눌러서 쫓아 주게. 벌레는 작물을 죽이진 않지만, 오래 두면 품질이 한 등급 떨어진다네."},
		],
		"done": "잘했네! 비 온 뒤엔 벌레가 더 잘 꼬인다네. 나중에 연구소에서 '무당벌레 친구'를 연구하면 벌레가 훨씬 덜 생기지."},
	{"id": "coop", "level": 5, "title": "첫 달걀", "who": "turtle", "reward": {"coins": 100},
		"intro": "이제 닭을 키울 수 있다네. 닭을 키우면 달걀을 얻지.",
		"steps": [
			{"id": "build", "name": "상점에서 닭장 짓기", "target": "shop", "build": "coop", "text": "오른쪽 위 '상점'의 '건물' 칸에서 '닭장'을 사서 빈 풀밭에 지어 보게."},
			{"id": "buy", "name": "닭 데려오기", "target": "coop", "text": "닭장을 눌러 닭을 데려오게."},
			{"id": "feed", "name": "모이 주기", "target": "coop", "text": "닭장을 눌러 '먹이 주기'를 해 보게. 배부른 닭이 조금 있으면 달걀을 낳는다네."},
			{"id": "collect", "name": "달걀 하나 줍기", "target": "coop", "text": "달걀이 나오면 닭장을 눌러 주워 보게. 다른 일을 하다 와도 된다네."},
		],
		"done": "첫 달걀이구먼! 닭은 배가 고프면 다시 모이를 줘야 한다네."},
	{"id": "barn", "level": 6, "title": "첫 우유", "who": "turtle", "reward": {"coins": 120},
		"intro": "이제 젖소를 키울 수 있다네. 젖소를 키우면 우유를 얻지.",
		"steps": [
			{"id": "build", "name": "상점에서 축사 짓기", "target": "shop", "build": "barn", "text": "오른쪽 위 '상점'의 '건물' 칸에서 '축사'를 사서 빈 풀밭에 지어 보게."},
			{"id": "buy", "name": "젖소 데려오기", "target": "barn", "text": "축사를 눌러 젖소를 데려오게."},
			{"id": "feed", "name": "먹이 주기", "target": "barn", "text": "축사를 눌러 '먹이 주기'를 해 보게. 배부른 젖소가 조금 있으면 우유를 준다네."},
			{"id": "collect", "name": "우유 한 번 받기", "target": "barn", "text": "우유가 나오면 축사를 눌러 받아 보게. 다른 일을 하다 와도 된다네."},
		],
		"done": "고소한 우유구먼! 우유는 요리에도 쓰인다네."},
	{"id": "fishing", "level": 7, "title": "첫 낚시", "who": "turtle", "reward": {"coins": 100},  # 보상 [임시]
		"intro": "해달이, 내가 쓰던 낚싯대일세. 집 옆 개울에서 한 마리 낚아 보겠나?",
		"steps": [
			{"id": "go", "name": "개울 가기", "target": "pond", "text": "화살표가 가리키는 개울을 눌러 보게. 물가로 걸어가면 낚시를 시작한다네."},
			{"id": "cast", "name": "찌 던지기", "target": "pond", "text": "개울을 누르고 '던지기'를 눌러 찌를 던져 보게."},
			{"id": "catch", "name": "물고기 한 마리 잡기", "target": "pond", "text": "찌가 쏙 잠기면 톡! 바늘이 초록 칸에 오면 한 번 더 톡! 이번엔 놓쳐도 에너지 없이 다시 던질 수 있다네."},
			{"id": "book", "name": "도감에서 기록 보기", "target": "book", "text": "잘 낚았구먼! 오른쪽 '메뉴'를 누르고 '도감'을 눌러 보게. '물고기' 칸에 방금 낚은 녀석의 크기가 적혀 있을 걸세."},
		],
		"done": "이제 어엿한 낚시꾼일세! 서쪽 바닷가 얕은 바다에선 바다 물고기도 낚인다네. 계절과 밤낮, 비에 따라 무는 녀석이 다르지."},
	{"id": "sprinkler", "level": 10, "title": "스프링클러", "who": "turtle", "reward": {"coins": 150},
		"intro": "물 주기가 힘들지 않나?",
		"steps": [
			{"id": "research", "name": "스프링클러 연구하기", "target": "lab", "text": "연구소에서 '스프링클러'를 연구하게. 시간이 좀 걸리니 미리 시작해 두게나."},
			{"id": "place", "name": "상점에서 사서 밭 옆에 놓기", "target": "shop", "shop_tab": "deco", "text": "박사님 연구가 끝났구먼! '상점'의 꾸미기 칸에서 스프링클러를 사서 밭 사이 풀밭에 놓아 보게."},
			{"id": "watch", "name": "자동으로 물 들어가는 것 보기", "target": "", "text": "스프링클러 둘레 밭에 작물을 심어 두고 잠깐 기다려 보게. 흙이 마르면 알아서 물을 준다네."},
		],
		"done": "봤지? 이제 둘레 밭은 물 걱정 없다네."},
	{"id": "ox", "level": 10, "title": "쟁기 소", "who": "turtle", "reward": {"coins": 200},
		"intro": "수확한 뒤 굳은 밭을 일일이 갈기 힘들지?",
		"steps": [
			{"id": "research", "name": "소 쟁기질 연구하기", "target": "lab", "text": "연구소에서 '소 쟁기질'을 연구하게. 시간이 좀 걸리니 미리 시작해 두게나."},
			{"id": "buy", "name": "상점에서 쟁기 소 데려오기", "target": "shop", "shop_tab": "animal", "text": "박사님 연구가 끝났구먼! 오른쪽 '상점'의 '동물' 탭에서 '쟁기 소'를 데려오게."},
			{"id": "till", "name": "소가 밭 한 칸 가는 것 보기", "target": "", "text": "작물을 거두면 밭이 굳는다네. 수확하고 잠깐 기다리면 소가 와서 갈아 줄 걸세."},
		],
		"done": "음매~ 이제 굳은 밭은 소가 알아서 갈아 준다네."},
]


static func trial_info(id: String) -> Dictionary:
	for t in TRIALS:
		if t.id == id:
			return t
	return {}


static func item_name(id: String) -> String:
	if CROPS.has(id):
		return CROPS[id].name
	if PRODUCTS.has(id):
		return PRODUCTS[id].name
	if FISH.has(id) and FISH[id].has("name"):
		return FISH[id].name
	if RECIPES.has(id):
		return RECIPES[id].name
	if DECOS.has(id):
		return DECOS[id].name
	return id


# ---------- 도감 (2026-12-01 사용자 요청) ----------
# 탭마다 처음 거두거나 만들거나 만나면 한 칸씩 채워져요. 1/3, 2/3, 전부 모으면 보물 상자 [임시 보상]
const BOOK_TABS := ["crop", "dish", "animal", "fish", "npc"]
const BOOK_TAB_NAMES := {"crop": "작물", "dish": "요리", "animal": "동물", "fish": "물고기", "npc": "이웃"}
const BOOK_REWARDS := {
	"crop": [{"coins": 150, "fertilizer": 2}, {"coins": 500, "fertilizer": 4}, {"coins": 1500, "fertilizer": 8}],
	"dish": [{"coins": 150, "fertilizer": 2}, {"coins": 500, "fertilizer": 4}, {"coins": 1500, "fertilizer": 8}],
	"animal": [{"coins": 200, "fertilizer": 2}, {"coins": 600, "fertilizer": 4}, {"coins": 2000, "fertilizer": 8}],
	"fish": [{"coins": 150, "fertilizer": 2}, {"coins": 500, "fertilizer": 4}, {"coins": 1500, "fertilizer": 8}],
	"npc": [{"coins": 100, "fertilizer": 1}, {"coins": 300, "fertilizer": 2}, {"coins": 800, "fertilizer": 5}],
}


const SEASON_MONTHS := {"spring": [3, 4, 5], "summer": [6, 7, 8], "autumn": [9, 10, 11], "winter": [12, 1, 2]}


# 씨앗 값 (사용자 결정 2026-12-02: 씨앗도 코인을 내요). 판매가의 20% 쯤 [임시]
const SEED_PRICE_RATE := 0.2


static func seed_price(id: String) -> int:
	return maxi(1, int(round(CROPS[id].sell * SEED_PRICE_RATE)))


static func crop_months(id: String) -> Array:
	## 이 작물을 심을 수 있는 달 목록
	var c: Dictionary = CROPS[id]
	if c.has("months"):
		return c.months
	var out := []
	for s in c.seasons:
		out.append_array(SEASON_MONTHS[s])
	return out


static func crop_months_text(id: String) -> String:
	## "사계절", "4~11월", "12~3월", "봄, 가을" 같은 글
	var ms := crop_months(id)
	if ms.size() >= 12:
		return "사계절"
	var c: Dictionary = CROPS[id]
	if not c.has("months"):
		var names := []
		for s in c.seasons:
			names.append(SEASON_NAMES[s])
		return ", ".join(names)
	# 이어진 달은 "처음~끝월" (12월에서 1월로 넘어가도 이어진 걸로 봐요). 떨어져 있으면 "3~4월, 9~11월"
	var parts := []
	var first: int = ms[0]
	var prev: int = ms[0]
	for i in range(1, ms.size() + 1):
		var m: int = ms[i] if i < ms.size() else -1
		if m == prev % 12 + 1:
			prev = m
			continue
		parts.append("%d월" % first if first == prev else "%d~%d월" % [first, prev])
		first = m
		prev = m
	return ", ".join(parts)


static func water_feel(id: String) -> String:
	## 씨앗 카드에 쓰는 쉬운 물 성향 ("물을 싫어해요 (장마에 약해요)")
	var w: String = CROPS[id].water
	var t: String
	if w.begins_with("easy"):
		t = "물은 많아도 적어도 괜찮아요" if w == "easy" else "물은 보통이 좋아요"
	elif w.begins_with("dryish"):
		t = "물을 조금 싫어해요"
	elif w.begins_with("dry"):
		t = "물을 싫어해요"
	elif w.begins_with("wet"):
		t = "물을 좋아해요"
	elif w == "paddy":
		t = "물을 아주 좋아해요"
	else:
		t = "물은 보통이 좋아요"
	var name: String = WATER_TYPES[w][3]
	var k := name.find("(")
	if k >= 0:
		t += " " + name.substr(k)
	return t


static func grow_days_text(id: String) -> String:
	## 현실 1분 = 게임 1일
	var d: float = CROPS[id].grow_seconds / 60.0
	return "%d일" % int(round(d)) if absf(d - round(d)) < 0.01 else "%.1f일" % d


static func season_of_month(month: int) -> String:
	if month >= 3 and month <= 5:
		return "spring"
	if month >= 6 and month <= 8:
		return "summer"
	if month >= 9 and month <= 11:
		return "autumn"
	return "winter"


# ---------- 하루 퀘스트와 출석 보상 [임시] ----------
# 현실 날짜가 바뀌면 (자정) 새 퀘스트 3개가 나와요. 같은 날에는 모두 같은 퀘스트예요.
# counts: 레벨 1, 4, 7 부터 쓰는 목표 수. coins/xp 는 목표 1개당 보상
# building/animal: 그 건물과 동물이 있어야 나와요 (닭이 없는데 달걀 거두기가 나오지 않게)
const DAILY_QUESTS := [
	{"id": "harvest", "text": "작물 %d개 수확하기", "counts": [5, 10, 15], "coins": 8, "xp": 2, "level": 1},
	{"id": "water", "text": "밭에 물 %d번 주기", "counts": [4, 8, 12], "coins": 6, "xp": 1, "level": 1},
	{"id": "clear", "text": "잡초나 돌 %d개 치우기", "counts": [3, 5, 6], "coins": 10, "xp": 2, "level": 1},
	{"id": "cook", "text": "요리 %d번 하기", "counts": [2, 3, 4], "coins": 20, "xp": 4, "level": 1, "building": "kitchen"},
	{"id": "sell", "text": "공판장에 %d개 팔기", "counts": [5, 10, 15], "coins": 6, "xp": 1, "level": 1, "building": "market"},
	{"id": "eat", "text": "요리 %d번 먹기", "counts": [1, 2, 3], "coins": 16, "xp": 3, "level": 1, "building": "kitchen"},
	{"id": "plant", "text": "씨앗 %d개 심기", "counts": [5, 10, 15], "coins": 6, "xp": 1, "level": 1},
	{"id": "request", "text": "거북 할아버지 부탁 %d번 들어주기", "counts": [1, 1, 2], "coins": 50, "xp": 8, "level": 2},
	{"id": "fish", "text": "물고기 %d마리 낚기", "counts": [2, 3, 4], "coins": 12, "xp": 2, "level": 7},
	{"id": "egg", "text": "달걀 %d개 줍기", "counts": [2, 4, 6], "coins": 12, "xp": 2, "level": 5, "building": "coop", "animal": "chicken"},
	{"id": "milk", "text": "우유 %d개 짜기", "counts": [1, 2, 3], "coins": 24, "xp": 4, "level": 6, "building": "barn", "animal": "cow"},
]
const DAILY_COUNT := 3
const DAILY_BONUS := {"coins": 80, "fertilizer": 1}  # 3개를 다 하면 받는 상자

# 출석: 하루에 한 번 받아요. 7일을 다 받으면 다시 1일째부터. 빠진 날이 있어도 이어서 받아요.
const ATTEND_REWARDS := [
	{"coins": 20},
	{"coins": 30},
	{"fertilizer": 2},
	{"coins": 50},
	{"energy": 50},
	{"coins": 80},
	{"coins": 150, "fertilizer": 3},
]


# ---------- 해달 이야기 (챕터) ----------
# 레벨이 되면 짧은 장면을 보여 주고, 목표를 이루면 보상을 받고 다음 장으로 가요.
# goal: quest_event 와 같은 이름 ("harvest", "harvest_turnip", "sell", "cook", "cook_kimchi", "egg", "clear", "request", ...)
#       "coins" 는 그만큼 코인을 모으면 돼요 (쓰지는 않아요).
# scene: [말하는 이, 대사]. 말하는 이: otter(해달), turtle(거북 할아버지), seagull(갈매기 편지), raccoon(너구리)
const STORY := [
	{"level": 1, "title": "빈손의 시작", "goal": "harvest_turnip", "need": 5, "goal_text": "순무 %d개 수확하기",
		"say": "순무가 다 자랐으면 거두어 보게. 순무 다섯 개면 첫 장부가 제법 두툼해질 걸세.",
		# 2026-12-08 사용자: 처음엔 '가져오기'가 아니라 씨앗부터. 자라는 동안엔 장애물 치우기. 단계는 저절로 넘어가요
		"steps": [
			{"goal": "plant", "need": 3, "goal_text": "밭에 순무 씨앗 %d개 심기",
				"say": "자, 밭을 눌러 순무 씨앗부터 심어 보게. 씨앗 하나에 2코인이라네."},
			{"goal": "clear", "need": 3, "goal_text": "순무가 자라는 동안 잡초나 그루터기 %d개 치우기",
				"say": "순무가 자라는 동안 손 놓고 있을 순 없지! 마당의 잡초나 나무 그루터기를 눌러 치워 보게. 땅이 넓어진다네."}],
		"reward": {"coins": 80}, "scene": [
		["otter:cry", "통장 잔고 0원... 그래도 흙냄새는 생각보다 좋네."],
		["turtle:happy", "허허, 처음엔 다 그렇다네. 순무부터 키워 보게. 순무는 거짓말을 안 하거든."],
		["otter:angry", "주식은 거짓말을 했지만... 좋아요, 순무를 믿어 볼게요!"]]},
	{"level": 2, "title": "첫 장부", "goal": "sell", "need": 10, "goal_text": "공판장에 작물 %d개 팔기",
		"reward": {"coins": 100, "fertilizer": 2}, "scene": [
		["otter", "투자자 시절 버릇이 남았나 봐요. 수입, 지출... 장부를 쓰고 있어요."],
		["turtle", "좋은 버릇일세. 공판장에 내다 팔면서 장부를 채워 보게."]]},
	{"level": 3, "title": "감자 밭", "goal": "harvest_potato", "need": 10, "goal_text": "감자 %d개 수확하기",
		"reward": {"coins": 120, "fertilizer": 2}, "scene": [
		["turtle", "순무만 키우기엔 밭이 아깝지. 감자도 심어 보게. 감자는 든든해서 요리에도 두루 쓰인다네."],
		["otter:surprised", "포트폴리오 다변화네요! ...아, 이젠 그런 말 안 쓰기로 했는데."],
		["turtle:happy", "허허, 그 말은 잘 모르겠지만 감자는 확실히 맛있다네."]]},
	{"level": 5, "title": "달걀 한 바구니", "goal": "egg", "need": 3, "goal_text": "달걀 %d개 줍기",
		"reward": {"coins": 150}, "scene": [
		["turtle", "밭이 제법 자리를 잡았구먼. 이제 닭을 들여 보는 건 어떤가? 매일 조금씩 쌓이는 게 진짜 수익이라네."],
		["otter:awkward", "배당주 같은 거네요! ...아, 닭한테 그런 말 하면 안 되나."]]},
	{"level": 6, "title": "갈매기의 편지", "goal": "cook_corn_soup", "need": 1, "goal_text": "옥수수 수프 %d번 만들기",
		"reward": {"coins": 150}, "scene": [
		["seagull", "해달! 나야, 갈매기. 요즘 '파도 코인'이 뜬대. 다시 바다로 와서 한탕 하자고!"],
		["otter", "...한때라면 바로 달려갔겠지. 근데 지금은 옥수수가 익어 가는 중이라."],
		["otter:happy", "답장 대신 옥수수 수프를 끓여 보내야겠다."]]},
	{"level": 7, "title": "할아버지의 부탁", "goal": "request", "need": 2, "goal_text": "거북 할아버지 부탁 %d번 들어주기",
		"reward": {"coins": 200}, "scene": [
		["turtle", "자네 덕에 공판장이 북적이네. 요즘은 손주들도 자네 얘기를 한다네."],
		["otter:surprised", "제가요? 투자 실패한 해달 말고, 농부 해달로요?"],
		["turtle:happy", "허허, 그럼. 몇 가지 더 부탁해도 되겠나?"]]},
	{"level": 8, "title": "한여름의 수확", "goal": "harvest", "need": 40, "goal_text": "작물 %d개 수확하기",
		"reward": {"coins": 250, "fertilizer": 3}, "scene": [
		["otter:happy", "수박이 이렇게 무거운 줄 몰랐어요. 기분 좋은 무게예요."],
		["turtle", "부지런히 거두게. 여름 해는 길다네."]]},
	{"level": 9, "title": "김장하는 날", "goal": "cook_kimchi", "need": 2, "goal_text": "김치 %d번 담그기",
		"reward": {"coins": 300}, "scene": [
		["turtle", "겨울이 오기 전에 김치를 담가야지. 혼자 먹는 김치보다 나눠 먹는 김치가 맛있다네."],
		["otter", "바다에선 늘 혼자였는데... 이번엔 이웃들과 나눠 볼게요."]]},
	# 동쪽 땅은 Lv10 (2026-12-03 사용자: 4장에서 9장 뒤로 옮김. 옛 저장은 game_state STORY_ORDER 로 맞춰요)
	{"level": 10, "title": "숲 너머", "opens": "east", "goal": "clear", "need": 10, "goal_text": "잡초, 돌, 그루터기 %d개 치우기",
		"reward": {"coins": 150}, "scene": [
		["otter:happy", "동쪽 숲길이 열렸어요! 땅이 넓어지니 마음도 넓어지는 것 같아요."],
		["turtle", "새 땅은 손이 많이 간다네. 하나씩 치우다 보면 금방이지."]]},
	{"level": 10, "title": "인생 2막", "goal": "upgrade", "need": 1, "goal_text": "건물 업그레이드 %d번 하기 (상점 '건물')",
		"reward": {"coins": 500, "deco_well": 1}, "scene": [
		["seagull:sad", "해달! 소문 들었어. 육지에서 제일 멋진 농장을 한다며? 그리고... 파도 코인은 망했어."],
		["otter:happy", "하하, 그럴 줄 알았어. 괜찮아?"],
		["seagull", "깃털 몇 개 빠진 셈 치지 뭐. 근데 너, 예전처럼 한탕 생각은 안 나?", [
			["가끔은 나지", [["otter:awkward", "솔직히 가끔은 나. 차트 보던 손이 근질근질하거든."],
					["otter", "그럴 땐 밭에 나가서 잡초를 뽑아. 잡초는 뽑는 만큼 줄어들거든."]]],
			["이젠 괜찮아", [["otter:happy", "이젠 괜찮아. 순무는 매일 조금씩 크고, 그게 더 짜릿하더라."]]]]],
		["seagull", "...너 많이 변했다. 좋은 쪽으로."],
		["turtle:happy", "허허, 이제 자네는 진짜 농부일세. 오늘부터는 내가 가르칠 게 아니라 같이 고민할 일이 많겠구먼."],
		["turtle", "이제 농장을 키울 때일세. 상점에서 부엌이든 닭장이든 하나 넓혀 보게나. 곳간이 넓어야 이웃도 챙길 수 있는 법이라네."]]},
	{"level": 11, "title": "빨간 열매", "goal": "harvest_tomato", "need": 10, "goal_text": "토마토 %d개 수확하기",
		"reward": {"coins": 600, "fertilizer": 3}, "scene": [
		["owl:happy", "부엉! 연구소 창밖으로 보니 자네 밭이 참 훌륭하더군. 토마토라는 걸 키워 볼 텐가?"],
		["otter:surprised", "토마토요? 빨갛고 동그란 게... 꼭 성게알 같네요!"],
		["owl", "...전혀 다르다네. 토마토는 햇볕을 좋아하고 발이 젖는 걸 싫어하지. 물은 조금 아껴 주게."],
		["otter:angry", "물을 아끼라니, 해달한테 제일 어려운 숙제네요."],
		["owl", "그리고 잘 익은 토마토는 연구소로 하나 보내 주게. 순전히 학술적인 이유일세. 부엉."]]},
	{"level": 12, "title": "비버 목수", "goal": "research", "need": 1, "goal_text": "연구소에서 연구 %d번 마치기",
		"reward": {"coins": 700, "fertilizer": 5}, "scene": [
		["beaver", "안녕하슈! 강 건너에서 온 비버 목수유. 연구소 지붕이 샌다고 박사님이 불렀슈."],
		["owl", "비가 오면 책이 다 젖는다네. 내 연구 노트가 수프가 될 뻔했지, 부엉."],
		["beaver", "나무만 있으면 뭐든 뚝딱이쥬. 지붕 고치고 나면 이 마을에 좀 머물러 볼까 하는디..."],
		["otter:happy", "환영해요! 저도 바다에서 왔어요. 여긴 다들 좋은 이웃이에요."],
		["beaver", "바다에서유? 허, 물 친구구먼! 연구소 옆에 있을 테니께 언제든 말 걸어유."],
		["owl", "비버 군 덕분에 연구가 빨라질 걸세. 새 연구를 하나 맡겨 보게나."]]},
	{"level": 13, "title": "다람쥐 꼬마", "goal": "cook_roast_sweet_potato", "need": 3, "goal_text": "군고구마 %d번 굽기",
		"reward": {"coins": 800}, "scene": [
		["squirrel", "해달 아저씨! 군고구마 냄새 났어요! 저도 먹고 싶어요!"],
		["otter:angry", "아저씨...? 아직 젊은데... 그래, 넌 누구니?"],
		["squirrel", "도토리예요! 아, 이름이 아니라 도토리를 찾고 있었어요. 묻어 둔 데를 또 까먹었거든요."],
		["otter:awkward", "하하, 나도 예전에 묻어 둔 돈을 다 잃어버린 적 있어. 조개 속에."],
		["squirrel", "에? 조개 속에요? 아저씨 이상해요!"],
		["otter:happy", "그치? 대신 고구마는 묻어 두면 꼭 다시 찾아. 잎이 자라서 여기 있다고 알려 주거든. 구워 줄게!"],
		["squirrel", "도토리 말고 맛있는 거 먹는 건 처음이에요! 내일도 와도 돼요?"]]},
	{"level": 14, "title": "매운맛 도전", "goal": "harvest_pepper", "need": 15, "goal_text": "고추 %d개 수확하기",
		"reward": {"coins": 900, "fertilizer": 3}, "scene": [
		["beaver", "고추를 말리면 겨우내 먹을 수 있슈. 내가 지붕에 고추 말릴 덕을 짜 줄 테니께."],
		["otter:surprised", "매운 건 처음인데... 바다엔 매운 게 없었거든요."],
		["squirrel", "저 매운 거 못 먹어요! 혀가 불나요!"],
		["chef", "걱정 마. 매운맛은 조금씩 친해지는 거야. 고추 몇 개면 요리 맛이 확 살아나지."],
		["otter:happy", "좋아요, 도전! 대신 꼬마 거는 안 맵게 할게."]]},
	{"level": 15, "title": "논에 물 대기", "goal": "harvest_rice", "need": 20, "goal_text": "벼 %d개 수확하기",
		"reward": {"coins": 1000}, "scene": [
		["turtle", "벼농사는 물이 반이라네. 물이라면 자네 전문 아닌가?"],
		["otter:happy", "물대포라면 맡겨 주세요! 스프링클러도 있고요!"],
		["beaver", "논두렁은 내가 쌓아 주겄슈. 물 가두는 건 비버가 세상에서 제일 잘하는 일이유."],
		["owl", "쌀이 있으면 발효도 할 수 있지. 연구소에 들르게, 부엉."],
		["turtle:happy", "허허, 자네 혼자 하던 농사가 이제 마을 농사가 됐구먼."]]},
	{"level": 16, "title": "갈매기의 방문", "goal": "born", "need": 2, "goal_text": "아기 동물 %d마리 태어나게 하기",
		"reward": {"coins": 1200, "energy": 50}, "scene": [
		["seagull", "해달! 이번엔 편지 말고 직접 왔어! 바다 꼬맹이들도 데려왔다고."],
		["otter:surprised", "꼬맹이들? 무슨 일로?"],
		["seagull", "네가 닭이랑 소를 키운다니까 다들 아기 동물을 보고 싶대. 바다엔 병아리가 없잖아."],
		["squirrel", "저도요! 저도 병아리 보고 싶어요!"],
		["otter", "좋아, 닭장이랑 축사에서 짝을 지어 주면 아기가 태어나. 희귀 기운이 있는 애들끼리면 특별한 아기가 나올지도 몰라."],
		["seagull", "와... 너 진짜 농장주 다 됐구나."]]},
	{"level": 17, "title": "여름밤 멜론", "goal": "harvest_melon", "need": 15, "goal_text": "멜론 %d개 수확하기",
		"reward": {"coins": 1400}, "scene": [
		["squirrel", "아저씨, 멜론은 수박보다 달아요? 수박보다 비싸요?"],
		["otter", "음... 둘 다 맛있고, 멜론이 조금 더 비싸. 투자 공부 시켜 줄까?"],
		["turtle:sad", "허허, 그 얘긴 하지 말게나."],
		["otter:awkward", "하하, 농담이에요. 꼬마야, 대신 이거 하나만 기억해."],
		["otter", "제일 좋은 투자는 밭에 물 주는 거야. 오늘 준 물은 꼭 열매가 돼서 돌아와."],
		["squirrel", "...그럼 저도 밭 하나 해 볼래요! 도토리 말고 멜론 심을래요!"]]},
	{"level": 18, "title": "해바라기 언덕", "goal": "harvest", "need": 150, "goal_text": "작물 %d개 수확하기",
		"reward": {"coins": 1600, "fertilizer": 5}, "scene": [
		["beaver", "해달 씨, 나 사실 꿈이 하나 있슈. 바다 마을이랑 이 마을을 잇는 나무 다리를 놓는 거."],
		["otter:surprised", "다리요? 그럼 바다 친구들이 언제든 놀러 올 수 있겠네요!"],
		["beaver", "근디 다리 놓을 나무 값이 만만치 않아서... 농장이 북적이면 마을에 사람이 모이고, 그럼 힘을 모을 수 있겄쥬."],
		["otter:happy", "해바라기가 다 해를 보고 있어요. 저도 앞만 보고 가 볼게요. 우리 같이 해 봐요!"]]},
	{"level": 19, "title": "포도 수확제", "goal": "cook_grape_ade", "need": 5, "goal_text": "포도 에이드 %d잔 만들기",
		"reward": {"coins": 1800}, "scene": [
		["raccoon:happy", "해달 씨! 포도 에이드 팔면 대박이에요. 저랑 손잡을래요? 헤헤."],
		["otter:happy", "이번엔 그냥 동네 잔치에 나눠 줄래. 다리 놓는 데 힘 보태 준 이웃들한테."],
		["raccoon", "...그것도 나쁘지 않네요. 사실 저도 다리 나무 값에 조금 보탰어요. 비밀이에요!"],
		["squirrel", "저도 도토리 백 개 냈어요! 아, 도토리는 안 받는대요..."],
		["chef", "잔치 음식은 내가 맡을게. 해달, 너는 에이드만 맛있게 만들어!"]]},
	{"level": 20, "title": "바다와 육지 사이", "goal": "upgrade_all", "need": 7, "goal_text": "건물 업그레이드 끝까지 하기 (%d단계)",
		"reward": {"coins": 5000, "deco_windmill": 1}, "scene": [
		["beaver", "해달 씨! 다리 뼈대가 다 섰슈. 해달 씨 농장 공사 하면서 남는 나무로 마지막 판자를 깔면 바다까지 이어져유!"],
		["seagull", "해달, 바다 마을에 네 농장 소문이 다 퍼졌어. 다리가 놓이면... 이제 돌아올 거야?"],
		["otter", "음...", [
			["아직이야", [["otter", "아직이야. 최고의 농장주가 되면, 그때 당당하게 돌아갈 거야."]]],
			["오가며 살래", [["otter:happy", "다리가 생기면 바다에도 가고, 밭에도 오고. 둘 다 내 집이니까."]]]]],
		["turtle:happy", "허허, 처음 왔을 때 젖은 털로 서 있던 해달이가 이렇게 컸구먼. 자네는 이 마을의 자랑일세."],
		["squirrel", "아저씨가 바다 가도 제 밭은 제가 지킬게요!"],
		["owl", "마지막 연구 과제를 주지. 이 농장을 마을에서 가장 풍요롭게 만들어 보게, 부엉."]]},
]
# 1장 동안 순무가 목마르거나 잡초가 나면 할아버지가 바로 알려 줘요 (2026-12-08 사용자)
const CARE_CALLS := {
	"water": {"title": "목마른 순무에 물 주기", "text": "순무가 목말라 보이는구먼! 물방울이 뜬 밭에 물을 주게. 제때 주면 좋은 순무가 된다네."},
	"weed": {"title": "밭에 난 잡초 뽑기", "text": "이런, 밭에 잡초가 났구먼! 잡초를 눌러 뽑아 주게. 그냥 두면 순무가 영양을 뺏긴다네."},
}

const STORY_DONE_TEXT := "바다와 육지를 잇는 다리가 놓였어요! 해달의 인생 2막은 계속돼요. 앞으로도 즐거운 농장 생활!"
const SPEAKER_NAMES := {"otter": "해달", "chef": "펠 셰프", "turtle": "거북 할아버지", "seagull": "갈매기", "raccoon": "너구리 상인",
		"owl": "부엉이 박사", "beaver": "비버 목수", "squirrel": "다람쥐 꼬마"}
## 해달 대화 표정. 대사 줄 첫 칸에 "otter:happy" 처럼 붙여 써요 (그냥 "otter" 는 neutral)
## 그림: assets/art/portrait_otter_<표정>.png
const OTTER_FACES := ["neutral", "happy", "cry", "angry", "surprised", "awkward"]
## 이웃 표정: 대사 첫 칸에 "turtle:happy" 처럼 붙여요. 그림은 assets/art/portrait_<이름>_<표정>.png
## (그림이 없으면 기본 초상화). 표정 없이 쓰면 기본 초상화예요.
const NPC_FACES := ["happy", "sad", "surprised", "angry"]
const RACCOON_TALK := [
	"헤헤, 좋은 물건 있어요! 도시에서 막 떼 온 거라니까요.",
	"오늘은 특별히 찾는 게 있어요. 두 배로 쳐 드릴게요!",
	"해달 씨, 소문 들었어요. 육지 농사 솜씨가 보통이 아니라던데요?",
	"코인은 돌고 도는 거예요. 저처럼요! 헤헤.",
]


# ---------- 꾸미기 물건 [임시] ----------
# 상점에서 사서 풀밭에 놓아요. 칸 정보에서는 obstacle 자리에 "deco_..." 로 들어가요 (그래서 길을 막아요).
const DECOS := {
	"deco_fence": {"name": "나무 울타리", "price": 10, "level": 1},
	"deco_flowers": {"name": "꽃밭", "price": 20, "level": 1},
	"deco_lamp": {"name": "가로등", "price": 40, "level": 2},
	"deco_bench": {"name": "나무 벤치", "price": 50, "level": 3},
	"deco_scarecrow": {"name": "허수아비", "price": 80, "level": 4},
	"deco_well": {"name": "우물", "price": 150, "level": 6},
	# 연구하면 살 수 있어요. 놓으면 둘레 밭에 알아서 물을 줘요
	"deco_sprinkler": {"name": "스프링클러", "price": 120, "level": 8, "research": "sprinkler"},
	"deco_sprinkler2": {"name": "고급 스프링클러", "price": 300, "level": 14, "research": "sprinkler2"},
	# 상점에서는 못 사요: 축제 보상과 너구리 상인만 (shop: false)
	"deco_cherry": {"name": "벚나무", "price": 0, "level": 1, "shop": false},
	"deco_parasol": {"name": "비치 파라솔", "price": 0, "level": 1, "shop": false},
	"deco_lantern": {"name": "호박 등불", "price": 0, "level": 1, "shop": false},
	"deco_snowman": {"name": "눈사람", "price": 0, "level": 1, "shop": false},
	"deco_windmill": {"name": "작은 풍차", "price": 300, "level": 5, "shop": false},
}
const DECO_ORDER := ["deco_fence", "deco_flowers", "deco_lamp", "deco_bench", "deco_scarecrow", "deco_well", "deco_sprinkler", "deco_sprinkler2"]
const DECO_SPECIAL := ["deco_cherry", "deco_parasol", "deco_lantern", "deco_snowman", "deco_windmill"]


static func all_decos() -> Array:
	return DECO_ORDER + DECO_SPECIAL


# ---------- 계절 축제 ----------
# 계절의 가운데 달(4, 7, 10, 1월) 한 달 동안 열려요 (현실 30분). Lv.3 부터. 작물 품평회도 같이 열려요.
# items: 축제에 내면 받는 점수 (1개당). 점수를 모으면 단계별 보상, 마지막 단계는 축제에서만 주는 장식.
const FESTIVAL_LEVEL := 3
const FESTIVALS := {
	"spring": {"name": "벚꽃 축제", "color": "#ff9ab8",
		"items": {"turnip": 1, "strawberry": 3, "roast_turnip": 2, "turnip_soup": 5, "strawberry_cake": 12, "egg": 2}},
	"summer": {"name": "수박 축제", "color": "#ff6a5a",
		"items": {"potato": 1, "corn": 2, "watermelon": 4, "fried_egg": 3, "grilled_corn": 6, "watermelon_punch": 12}},
	"autumn": {"name": "풍년 축제", "color": "#f0a030",
		"items": {"potato": 1, "pumpkin": 2, "pumpkin_porridge": 6, "potato_stew": 6, "corn_soup": 10, "ginseng": 20}},
	"winter": {"name": "눈꽃 축제", "color": "#8ac8f0",
		"items": {"turnip": 1, "milk": 3, "cabbage": 2, "turnip_soup": 5, "kimchi": 12, "ginseng_porridge": 25}},
}
const FESTIVAL_TIERS := [
	{"points": 10, "reward": {"coins": 60, "fertilizer": 1}},
	{"points": 25, "reward": {"coins": 120, "xp": 20}},
	{"points": 50, "reward": {"coins": 200}, "deco": true},  # 계절 장식 1개 더
]
const FESTIVAL_DECO := {"spring": "deco_cherry", "summer": "deco_parasol", "autumn": "deco_lantern", "winter": "deco_snowman"}

# ---------- 농사 깊이 (2026-12-02 사용자: 농사 비중이 낮은 느낌) [숫자는 임시] ----------
# 거대 작물: 같은 작물 2x2 네 칸이 모두 상 등급으로 다 자라면 가끔 하나로 합쳐져요
const GIANT_LEVEL := 5
const GIANT_CHANCE := 0.3
const GIANT_YIELD := 10                 # 거대 작물 하나에서 나오는 작물 (상 등급). 네 칸 따로면 4개
const GIANT_XP := 4                     # 경험치 몇 배 (네 칸 합친 값, 2026-12-03 사용자)
# 병해충 (2026-12-03 사용자: 가볍게). 자라는 작물에 가끔 벌레가 붙어요. 눌러서 쫓으면 끝.
# 작물은 절대 안 죽고, 벌레가 PEST_HARM_SECONDS 동안 붙어 있으면 수확 등급이 한 칸 내려가요. 한 번 심을 때 한 번만 붙어요.
const PEST_LEVEL := 5                  # [임시]
const PEST_CHANCE_PER_HOUR := 0.25     # [임시] 자라는 작물 하나에 한 시간 동안 벌레가 붙을 확률 (6시간 작물은 열에 여덟쯤)
const PEST_RAIN_MULT := 2.0            # [임시] 비 온 날과 그다음 날은 두 배
const PEST_LADYBUG_MULT := 0.5         # [임시] 연구 '무당벌레 친구'
const PEST_HARM_SECONDS := 600.0       # [임시] 벌레를 10분 넘게 두면 한 등급 내려가요
const PEST_COST := 1                   # [임시] 벌레 쫓기 에너지
const PEST_XP := 1                     # [임시]
# 작물 품평회 (계절 축제 때): 낸 작물의 등급으로 상을 받아요. 축제마다 한 번씩, 더 높은 상을 받으면 그 상만큼 더
const CONTEST_RANKS := ["동상", "은상", "금상"]   # 중 등급, 상 등급, 거대 작물
const CONTEST_PRIZES := [
	{"coins": 80, "fertilizer": 1},
	{"coins": 200, "fertilizer": 3},
	{"coins": 500, "fertilizer": 5, "xp": 60},
]


# ---------- 너구리 상인 ----------
# Lv.3 부터, 현실 15분마다 5분 동안 공판장 옆에 와요. 특별한 물건을 팔고, 찾는 물건은 두 배 값에 사 줘요.
const RACCOON_LEVEL := 3
const RACCOON_CYCLE := 900.0
const RACCOON_STAY := 300.0
const RACCOON_SELLS := [
	{"id": "fertilizer_pack", "name": "비료 꾸러미 (비료 3)", "price": 60, "limit": 2, "give": {"fertilizer": 3}},
	{"id": "energy_candy", "name": "기운 사탕 (에너지 +30)", "price": 45, "limit": 2, "give": {"energy": 30}},
	{"id": "deco_windmill", "name": "작은 풍차 (특별 장식)", "price": 300, "limit": 1, "give": {"deco_windmill": 1}},
]
const RACCOON_BUY_LIMIT := 5   # 한 번 올 때 찾는 물건을 몇 개까지 사 주는지
const RACCOON_BUY_RATE := 2.0  # 공판장 값의 몇 배


static func reward_text(r: Dictionary) -> String:
	var parts := []
	if r.has("coins"):
		parts.append("코인 %d" % r.coins)
	if r.has("xp"):
		parts.append("경험치 %d" % r.xp)
	if r.has("fertilizer"):
		parts.append("비료 %d" % r.fertilizer)
	if r.has("energy"):
		parts.append("에너지 %d" % r.energy)
	for k in r:
		if DECOS.has(k):
			parts.append("%s %d" % [DECOS[k].name, r[k]])
	return " + ".join(parts)
