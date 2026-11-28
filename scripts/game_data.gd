extends RefCounted
## 게임 밸런스 숫자를 한곳에 모아 둔 파일이에요.
## 여기 숫자만 바꿔도 게임이 바로 달라져요. [임시] 표시는 기획서에서 아직 정하지 않아 임시로 넣은 값이에요.

# ---------- 시간 ----------
const SECONDS_PER_DAY := 60.0      # 현실 1분 = 게임 1일
const DAYS_PER_MONTH := 30         # 한 달은 30일
const START_MONTH := 3             # 새 게임은 봄(3월 1일)부터 시작
const SEASON_NAMES := {"spring": "봄", "summer": "여름", "autumn": "가을", "winter": "겨울"}
const MAX_OFFLINE_SECONDS := 60.0 * 60.0 * 24.0 * 7.0  # [임시] 앱을 꺼둔 시간은 최대 7일까지만 반영

# ---------- 에너지 ----------
const BASE_MAX_ENERGY := 100
const MAX_ENERGY_PER_LEVEL := 10   # [임시] 레벨이 오를 때마다 최대치 +10
const ENERGY_REGEN_SECONDS := 30.0 # [임시] 현실 30초마다 에너지 1 충전
const WATER_COST := 1              # [임시] 물 주기
const TILL_COST := 2               # [임시] 밭 갈기
const HARVEST_COST := 1            # [임시] 수확
const WATER_XP := 1

# ---------- 장애물 (기획서: 잡초 1, 그루터기 3, 바위 5) ----------
const OBSTACLES := {
	"weed": {"name": "잡초", "cost": 1, "xp": 1},
	"stump": {"name": "그루터기", "cost": 3, "xp": 3},
	"rock": {"name": "바위", "cost": 5, "xp": 5},
}

# ---------- 작물 [임시: 종류, 시간, 에너지 모두 임시값] ----------
# grow_seconds 는 현실 시간(초). 물을 한 번 주면 그때부터 자라요.
const CROPS := {
	"turnip": {
		"name": "순무", "grow_seconds": 120.0, "seasons": ["spring", "autumn"],
		"plant_cost": 1, "xp": 6, "unlock_level": 1,
		"temp": [5, 20], "nutrient_use": 20, "sell": 8,
	},
	"potato": {
		"name": "감자", "grow_seconds": 300.0, "seasons": ["spring", "summer"],
		"plant_cost": 3, "xp": 15, "unlock_level": 2,
		"temp": [10, 28], "nutrient_use": 30, "sell": 20,
	},
	"pumpkin": {
		"name": "호박", "grow_seconds": 900.0, "seasons": ["summer", "autumn"],
		"plant_cost": 5, "xp": 40, "unlock_level": 3,
		"temp": [15, 32], "nutrient_use": 40, "sell": 50,
	},
	# Lv6~10 작물: 오래 자라는 대신 경험치와 코인을 많이 줘요. 심어 두고 딴 일을 하다 와도 돼요
	"corn": {
		"name": "옥수수", "grow_seconds": 1200.0, "seasons": ["spring", "summer", "autumn"],
		"plant_cost": 2, "xp": 55, "unlock_level": 6,
		"temp": [10, 32], "nutrient_use": 30, "sell": 70,
	},
	"strawberry": {
		"name": "딸기", "grow_seconds": 1500.0, "seasons": ["spring", "autumn", "winter"],
		"plant_cost": 2, "xp": 70, "unlock_level": 7,
		"temp": [0, 24], "nutrient_use": 30, "sell": 90,
	},
	"watermelon": {
		"name": "수박", "grow_seconds": 1800.0, "seasons": ["spring", "summer", "autumn"],
		"plant_cost": 2, "xp": 85, "unlock_level": 8,
		"temp": [15, 35], "nutrient_use": 40, "sell": 120,
	},
	"cabbage": {
		"name": "배추", "grow_seconds": 1800.0, "seasons": ["spring", "autumn", "winter"],
		"plant_cost": 2, "xp": 100, "unlock_level": 9,
		"temp": [0, 22], "nutrient_use": 40, "sell": 140,
	},
	"ginseng": {
		"name": "인삼", "grow_seconds": 1800.0, "seasons": ["spring", "summer", "autumn", "winter"],
		"plant_cost": 2, "xp": 120, "unlock_level": 10,
		"temp": [0, 30], "nutrient_use": 40, "sell": 200,
	},
}
const CROP_ORDER := ["turnip", "potato", "pumpkin", "corn", "strawberry", "watermelon", "cabbage", "ginseng"]
# temp: 잘 자라는 온도(°C). nutrient_use: 수확할 때 밭에서 빠지는 영양분. sell: 상점에 팔 때 코인

# ---------- 작물 상태 [임시] ----------
const SEASON_TEMP := {"spring": 15, "summer": 28, "autumn": 16, "winter": 2}  # 계절별 기온
const WATER_LASTS := 1800.0        # 물을 한 번 주면 현실 30분 동안 촉촉해요. 마르면 성장이 멈춰요 (심어 두고 딴 일 해도 되게)
const TEMP_BAD_SPEED := 0.5        # 온도가 안 맞으면 절반 속도로 자라요
const NUTRIENT_LOW := 30           # 영양분이 이보다 적으면
const NUTRIENT_LOW_SPEED := 0.6    # 이 속도로 자라요
const FERTILIZER_AMOUNT := 50      # 비료 하나로 영양분 +50

# ---------- 날씨 [임시] ----------
# 하루마다 날씨가 정해져요. 비 오는 날은 밭이 저절로 젖어요.
const WEATHER_CHANCE := {  # 계절별 [비(겨울은 눈) 확률, 흐림 확률]
	"spring": [0.25, 0.2], "summer": [0.35, 0.15], "autumn": [0.2, 0.25], "winter": [0.4, 0.25],
}
const WEATHER_NAMES := {"sunny": "맑음", "cloudy": "흐림", "rain": "비", "snow": "눈"}

# ---------- 코인과 상점 [임시] ----------
const START_COINS := 50
const FIELD_PRICE := 20            # 밭 1칸
const FERTILIZER_PRICE := 10
const FIELD_LIMIT := [6, 9, 12, 16, 20, 22, 24, 26, 28, 30]  # 레벨별 가질 수 있는 밭 수 (Lv1 부터)

# ---------- 레벨 [임시] ----------
# LEVEL_XP[i] = (i+1) 레벨이 되기 위해 필요한 누적 경험치
# 목표: 부지런히 하면 Lv5 까지 약 10분, 그 뒤로는 레벨당 약 30분 (tests/balance_sim.tscn 으로 재요)
const LEVEL_XP := [0, 40, 110, 220, 420, 770, 2020, 3720, 5970, 8560]
const MAX_LEVEL := 10
# 레벨마다 열리는 것 (해금표). 씨앗과 요리는 CROPS / RECIPES 의 unlock_level 을 보고,
# 밭 수는 FIELD_LIMIT, 최대 에너지는 BASE_MAX_ENERGY + MAX_ENERGY_PER_LEVEL 로 자동으로 계산해요.
# 그 밖에 따로 열리는 것:
const FERTILIZER_LEVEL := 2        # 상점에서 비료를 살 수 있어요
const EXPAND_LEVEL := 4            # 동쪽 숲길 너머 새 땅이 열려요
const OX_LEVEL := 5                # 밭 가는 소: 수확해서 굳은 밭을 알아서 갈아 줘요
const OX_TILL_SECONDS := 1.5       # 소가 밭 한 칸을 가는 시간
const REGULAR_LEVEL := 5           # 공판장 단골: 작물을 더 비싸게 팔아요
const REGULAR_BONUS := 0.2         # +20%


static func level_unlocks(lv: int) -> Array:
	## 이 레벨이 되면 새로 열리는 것들 (글 목록). 해금표 창과 레벨업 창이 같이 써요
	var out := []
	for id in CROP_ORDER:
		if CROPS[id].unlock_level == lv:
			out.append("%s 씨앗" % CROPS[id].name)
	for id in SKILL_ORDER:
		if SKILLS[id].level == lv:
			out.append("요리 기술: %s" % SKILLS[id].name)
	for id in RECIPE_ORDER:
		if RECIPES[id].unlock_level == lv and not RECIPES[id].get("secret", false):
			out.append("요리: %s" % RECIPES[id].name)
	if lv == FERTILIZER_LEVEL:
		out.append("상점에서 비료 사기")
	if lv == COOP_LEVEL:
		out.append("닭장과 닭 (달걀)")
	if lv == BARN_LEVEL:
		out.append("축사와 젖소 (우유)")
	if lv == EXPAND_LEVEL:
		out.append("동쪽 숲길 너머 새 땅")
	if lv == OX_LEVEL:
		out.append("밭 가는 소 (수확한 밭을 알아서 갈아 줘요)")
	if lv == REGULAR_LEVEL:
		out.append("공판장 단골: 작물 판매가 +%d%%" % int(REGULAR_BONUS * 100))
	out.append("밭 %d칸까지" % FIELD_LIMIT[lv - 1])
	out.append("최대 에너지 %d" % (BASE_MAX_ENERGY + (lv - 1) * MAX_ENERGY_PER_LEVEL))
	return out


# ---------- 요리 [임시] ----------
# 야외 부엌(화덕)에서 만들어요. seconds 0 = 바로 완성. 오래 걸리는 요리일수록 에너지를 많이 채워요.
# 다 된 요리는 가방에 들어가고, 부엌 창이나 가방에서 먹으면 에너지가 차요.
const RECIPES := {
	"roast_turnip": {"name": "구운 순무", "skill": "grill", "needs": {"turnip": 1}, "seconds": 0.0, "energy": 8, "xp": 1, "unlock_level": 1, "color": "#f0e0f0"},
	"turnip_soup": {"name": "순무 수프", "skill": "boil", "needs": {"turnip": 3}, "seconds": 60.0, "energy": 35, "xp": 5, "unlock_level": 2, "color": "#f4f0d8"},
	"steamed_potato": {"name": "찐 감자", "skill": "steam", "needs": {"potato": 1}, "seconds": 0.0, "energy": 12, "xp": 2, "unlock_level": 3, "color": "#f0d890"},
	"potato_stew": {"name": "감자 스튜", "skill": "boil", "needs": {"potato": 2, "turnip": 1}, "seconds": 180.0, "energy": 60, "xp": 10, "unlock_level": 2, "color": "#d89050"},
	"pumpkin_porridge": {"name": "호박죽", "skill": "boil", "needs": {"pumpkin": 1}, "seconds": 300.0, "energy": 80, "xp": 15, "unlock_level": 3, "color": "#ffb030"},
	"fried_egg": {"name": "달걀 프라이", "skill": "grill", "needs": {"egg": 1}, "seconds": 0.0, "energy": 15, "xp": 3, "unlock_level": 3, "color": "#fff4c0"},
	"potato_gratin": {"name": "감자 그라탕", "skill": "bake", "needs": {"potato": 2, "milk": 1}, "seconds": 120.0, "energy": 70, "xp": 12, "unlock_level": 5, "color": "#f8d890"},
	"pumpkin_pudding": {"name": "호박 푸딩", "skill": "steam", "needs": {"pumpkin": 1, "egg": 1, "milk": 1}, "seconds": 240.0, "energy": 110, "xp": 20, "unlock_level": 5, "color": "#ffc060"},
	# Lv6~10 작물 요리 [임시]
	"grilled_corn": {"name": "군옥수수", "skill": "grill", "needs": {"corn": 1}, "seconds": 0.0, "energy": 25, "xp": 4, "unlock_level": 6, "color": "#ffd040"},
	"corn_soup": {"name": "옥수수 수프", "skill": "boil", "needs": {"corn": 2, "milk": 1}, "seconds": 180.0, "energy": 90, "xp": 18, "unlock_level": 6, "color": "#ffe080"},
	"strawberry_milk": {"name": "딸기 우유", "skill": "mix", "needs": {"strawberry": 1, "milk": 1}, "seconds": 0.0, "energy": 35, "xp": 6, "unlock_level": 7, "color": "#ffc0d0"},
	"strawberry_cake": {"name": "딸기 케이크", "skill": "bake", "needs": {"strawberry": 2, "egg": 2, "milk": 1}, "seconds": 300.0, "energy": 140, "xp": 28, "unlock_level": 7, "color": "#fff0f0"},
	"watermelon_punch": {"name": "수박 화채", "skill": "mix", "needs": {"watermelon": 1, "milk": 1}, "seconds": 60.0, "energy": 80, "xp": 14, "unlock_level": 8, "color": "#ff8080"},
	"kimchi": {"name": "김치", "skill": "mix", "needs": {"cabbage": 2, "turnip": 1}, "seconds": 240.0, "energy": 110, "xp": 22, "unlock_level": 9, "color": "#e85a30"},
	# 숨은 레시피: 마음대로 요리에서 우연히 찾으면 목록에 생겨요
	"baked_potato": {"name": "통감자구이", "skill": "grill", "needs": {"potato": 1}, "seconds": 0.0, "energy": 14, "xp": 3, "unlock_level": 2, "color": "#e0a860", "secret": true},
	"steamed_egg": {"name": "달걀찜", "skill": "steam", "needs": {"egg": 1}, "seconds": 0.0, "energy": 18, "xp": 3, "unlock_level": 3, "color": "#ffe8a0", "secret": true},
	"steamed_pumpkin": {"name": "단호박찜", "skill": "steam", "needs": {"pumpkin": 1}, "seconds": 0.0, "energy": 40, "xp": 6, "unlock_level": 3, "color": "#ffa030", "secret": true},
	"ginseng_porridge": {"name": "인삼 보양죽", "skill": "boil", "needs": {"ginseng": 1, "pumpkin": 1, "egg": 1}, "seconds": 360.0, "energy": 180, "xp": 40, "unlock_level": 10, "color": "#f4ead0"},
}
const RECIPE_ORDER := ["roast_turnip", "turnip_soup", "steamed_potato", "potato_stew", "pumpkin_porridge", "fried_egg", "potato_gratin", "pumpkin_pudding",
		"grilled_corn", "corn_soup", "strawberry_milk", "strawberry_cake", "watermelon_punch", "kimchi", "ginseng_porridge",
		"baked_potato", "steamed_egg", "steamed_pumpkin"]

# ---------- 요리 기술 ----------
# 바다에서 온 해달은 요리를 몰라요. 레벨이 오르면 기술을 하나씩 배워요. 레시피는 그 기술을 알아야 만들 수 있어요.
# 마음대로 요리: 아는 기술 + 재료 1개로 아무거나 만들어 바로 먹어요 ("수박 찜"). 에너지는 재료 값 x mult 로 적게.
const SKILLS := {
	"grill": {"name": "굽기", "level": 1, "suffix": "구이", "mult": 0.30, "learn": [
		["otter", "바다에선 다 날로 먹었는데... 불에 구우면 냄새가 이렇게 좋구나!"],
		["turtle", "허허, 굽기부터 배웠으니 반은 요리사일세."]]},
	"boil": {"name": "끓이기", "level": 2, "suffix": "탕", "mult": 0.35, "learn": [
		["turtle", "냄비에 물을 붓고 끓이면 국이 된다네. 바닷물은 말고!"],
		["otter", "아, 바닷물 넣으려고 했는데... 끓이기, 배웠어요!"]]},
	"steam": {"name": "찌기", "level": 3, "suffix": "찜", "mult": 0.35, "learn": [
		["turtle", "찜통에 올려 김으로 익히는 걸세. 촉촉하게 익는다네."],
		["otter", "김으로 익힌다니... 사우나 같은 거네요? 뭐든 쪄 볼래요!"]]},
	"bake": {"name": "오븐 굽기", "level": 5, "suffix": "오븐구이", "mult": 0.40, "learn": [
		["otter", "부엌에 오븐이 생겼어요! 빵도 케이크도 만들 수 있대요."],
		["turtle", "오븐은 기다림의 요리일세. 투자처럼 말이야. 허허."]]},
	"mix": {"name": "섞기", "level": 7, "suffix": "무침", "mult": 0.30, "learn": [
		["turtle", "이것저것 잘 섞으면 새 맛이 난다네. 김치도 화채도 섞기에서 나오지."],
		["otter", "섞는 건 자신 있어요. 포트폴리오도 섞었었거든요... 다 망했지만."]]},
}
const SKILL_ORDER := ["grill", "boil", "steam", "bake", "mix"]
const FREE_COOK_TALK := [
	"...물컹해. 근데 나쁘지 않은데?",
	"이게 무슨 맛이지? 일단 배는 불러.",
	"할아버지한테는 비밀로 해야겠다.",
	"요리책에는 없겠지만... 내 입엔 맞아!",
	"음... 다음엔 레시피대로 해 볼까.",
]


# ---------- 동물 [임시] ----------
# 닭장(Lv3)과 축사(Lv5)는 레벨이 되면 농장에 생겨요. 동물은 그 건물 창에서 사요.
# 배고픈 동물에게 먹이를 주면(에너지) seconds 뒤에 달걀/우유를 줘요. 거두면 경험치.
const ANIMALS := {
	"chicken": {"name": "닭", "home": "coop", "price": 50, "max": 4, "product": "egg", "seconds": 300.0, "feed_cost": 1, "xp": 4, "unlock_level": 3},
	"cow": {"name": "젖소", "home": "barn", "price": 150, "max": 2, "product": "milk", "seconds": 600.0, "feed_cost": 2, "xp": 10, "unlock_level": 5},
}
const PRODUCTS := {"egg": {"name": "달걀", "sell": 15}, "milk": {"name": "우유", "sell": 35}}
const PRODUCT_ORDER := ["egg", "milk"]

# ---------- 건물 ----------
# 1칸 건물. 꾸미기(옮기기)로 자리와 좌우 방향을 바꿀 수 있어요.
const BUILDINGS := ["kitchen", "market", "coop", "barn"]
const BUILDING_NAMES := {"kitchen": "야외 부엌", "market": "공판장", "coop": "닭장", "barn": "축사"}
const COOP_LEVEL := 3
const BARN_LEVEL := 5


# ---------- 거북이 할아버지 (공판장 주인 NPC) [임시] ----------
const TURTLE_NAME := "거북 할아버지"
const TURTLE_HELLO := [
	"허허, 바다에서 올라온 해달 아닌가. 소문 들었다네.",
	"나는 이 공판장을 백 년째 지키는 거북이라네. 천천히 가도 끝까지 가면 되는 법이지.",
	"가끔 부탁을 할 테니 들어주면 섭섭지 않게 쳐 주겠네. 작물은 언제든 공판장에 팔아도 좋고.",
]
# 차례대로 부탁해요. 끝까지 가면 처음부터 다시 (보상은 그대로). level 보다 낮으면 그 부탁은 건너뛰어요
const TURTLE_REQUESTS := [
	{"level": 1, "needs": {"turnip": 3}, "coins": 30, "xp": 10, "talk": "순무 3개만 가져다주겠나? 국 끓일 때 넣으면 그만이거든."},
	{"level": 1, "needs": {"turnip": 5}, "coins": 50, "xp": 15, "talk": "손주들이 놀러 온다네. 순무 5개면 넉넉하겠어."},
	{"level": 2, "needs": {"turnip_soup": 1}, "coins": 60, "xp": 20, "talk": "요즘 입맛이 없구먼. 따끈한 순무 수프 한 그릇이 생각나네."},
	{"level": 2, "needs": {"potato": 3}, "coins": 80, "xp": 20, "talk": "감자 3개 부탁하네. 찐 감자는 등딱지까지 따뜻해지거든."},
	{"level": 3, "needs": {"pumpkin": 2}, "coins": 150, "xp": 30, "talk": "가을 잔치에 쓸 호박 2개가 필요하다네."},
	{"level": 2, "needs": {"potato_stew": 1}, "coins": 120, "xp": 30, "talk": "감자 스튜를 먹어 본 지가 오래야. 한 그릇 끓여 주겠나?"},
	{"level": 6, "needs": {"corn_soup": 1}, "coins": 250, "xp": 40, "talk": "옥수수 수프가 그렇게 달고 고소하다던데. 한 그릇 맛보고 싶구먼."},
	{"level": 7, "needs": {"strawberry_cake": 1}, "coins": 350, "xp": 50, "talk": "손녀 생일이라네. 딸기 케이크를 하나 부탁해도 되겠나?"},
	{"level": 9, "needs": {"kimchi": 1}, "coins": 450, "xp": 70, "talk": "김장철이 왔구먼. 자네 배추로 담근 김치 맛 좀 보세."},
	{"level": 10, "needs": {"ginseng_porridge": 1}, "coins": 600, "xp": 90, "talk": "요즘 등딱지가 시리다네. 인삼 보양죽 한 그릇이면 백 년은 더 살겠어."},
]


# ---------- 처음 하는 사람 안내 (거북 할아버지가 알려 줘요) ----------
# 순서대로 보여 주지만, 먼저 해 버린 단계는 건너뛰어요.
const TUTORIAL := [
	{"id": "plant", "text": "자, 먼저 밭을 눌러 보게. '씨 뿌리기'를 고르고 순무 씨앗을 심는 걸세."},
	{"id": "water", "text": "씨앗은 물을 먹어야 자란다네. 심은 곳을 누르고 '물 주기'를 해 보게."},
	{"id": "clear", "text": "순무가 크는 동안 잡초를 하나 치워 보게. 누르기만 하면 된다네. 경험치도 준다네."},
	{"id": "harvest", "text": "순무 위에 말풍선이 뜨면 다 자란 걸세. 눌러서 수확하게!"},
	{"id": "cook", "text": "집 앞 화덕을 눌러 보게. 순무로 '구운 순무'를 만들어 보는 걸세."},
	{"id": "eat", "text": "만든 요리를 먹으면 에너지가 찬다네. 부엌 창이나 가방에서 눌러 먹어 보게."},
	{"id": "sell", "text": "남는 작물은 공판장에 팔아 코인을 버는 걸세. 코인으로 상점에서 밭과 비료를 살 수 있지."},
]
const TUTORIAL_DONE_TEXT := "허허, 이제 혼자서도 잘하겠구먼! 가끔 나를 찾아오게. 부탁할 일이 있을 걸세."
const TUTORIAL_REWARD := 30  # 안내를 다 마치면 주는 코인

# ---------- 새 기능 안내 (처음 안내를 마친 뒤, 그 레벨이 되면 하나씩) ----------
# target: 화살표가 가리킬 곳. 해 보면 저절로 끝나고, "알겠네" 를 눌러도 끝나요.
const FEATURE_TIPS := [
	{"id": "daily", "level": 1, "target": "", "text": "오른쪽 '할 일' 버튼을 눌러 보게. 날마다 할 일 3개와 출석 선물이 기다린다네."},
	{"id": "edit", "level": 1, "target": "", "text": "'꾸미기' 버튼을 누르면 부엌이나 공판장을 원하는 자리로 옮기고 방향도 바꿀 수 있다네."},
	{"id": "fertilizer", "level": 2, "target": "", "text": "이제 상점에서 비료를 살 수 있네. 작물을 거둘수록 흙의 영양분이 줄어드니, 밭을 누르고 '비료 주기'를 해 보게."},
	{"id": "coop", "level": 3, "target": "coop", "text": "밭 옆에 닭장이 생겼다네! 닭장을 눌러 닭을 데려오고 모이를 주면 달걀을 낳지."},
	{"id": "expand", "level": 4, "target": "gate", "text": "동쪽 숲길이 열렸다네. 길 너머 새 땅을 치우면 밭을 더 넓게 쓸 수 있지."},
	{"id": "barn", "level": 5, "target": "barn", "text": "축사가 생겼다네! 축사를 눌러 젖소를 데려오게. 먹이를 주면 우유를 준다네."},
	{"id": "ox", "level": 5, "target": "", "text": "밭 가는 소도 왔다네. 수확해서 굳은 밭을 알아서 갈아 주니, 에너지를 아낄 수 있지."},
	{"id": "regular", "level": 5, "target": "market", "text": "이제 공판장 단골일세. 작물을 팔면 값을 20% 더 쳐 준다네."},
	{"id": "big_crops", "level": 6, "target": "", "text": "이제부터 열리는 작물은 20~30분이 걸린다네. 심고 물을 준 뒤 다른 일을 하다 오게. 물은 30분 동안 마르지 않지."},
]


static func item_name(id: String) -> String:
	if CROPS.has(id):
		return CROPS[id].name
	if PRODUCTS.has(id):
		return PRODUCTS[id].name
	if RECIPES.has(id):
		return RECIPES[id].name
	if DECOS.has(id):
		return DECOS[id].name
	return id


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
const DAILY_QUESTS := [
	{"id": "harvest", "text": "작물 %d개 수확하기", "counts": [5, 10, 15], "coins": 4, "xp": 2, "level": 1},
	{"id": "water", "text": "밭에 물 %d번 주기", "counts": [4, 8, 12], "coins": 3, "xp": 1, "level": 1},
	{"id": "clear", "text": "잡초나 돌 %d개 치우기", "counts": [3, 5, 6], "coins": 5, "xp": 2, "level": 1},
	{"id": "cook", "text": "요리 %d번 하기", "counts": [2, 3, 4], "coins": 10, "xp": 4, "level": 1},
	{"id": "sell", "text": "공판장에 %d개 팔기", "counts": [5, 10, 15], "coins": 3, "xp": 1, "level": 1},
	{"id": "eat", "text": "요리 %d번 먹기", "counts": [1, 2, 3], "coins": 8, "xp": 3, "level": 1},
	{"id": "plant", "text": "씨앗 %d개 심기", "counts": [5, 10, 15], "coins": 3, "xp": 1, "level": 1},
	{"id": "request", "text": "거북 할아버지 부탁 %d번 들어주기", "counts": [1, 1, 2], "coins": 25, "xp": 8, "level": 2},
	{"id": "egg", "text": "달걀 %d개 거두기", "counts": [2, 4, 6], "coins": 6, "xp": 2, "level": 3},
	{"id": "milk", "text": "우유 %d개 거두기", "counts": [1, 2, 3], "coins": 12, "xp": 4, "level": 5},
]
const DAILY_COUNT := 3
const DAILY_BONUS := {"coins": 50, "fertilizer": 1}  # 3개를 다 하면 받는 상자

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
		"reward": {"coins": 30}, "scene": [
		["otter", "통장 잔고 0원... 그래도 흙냄새는 생각보다 좋네."],
		["turtle", "허허, 처음엔 다 그렇다네. 순무부터 키워 보게. 순무는 거짓말을 안 하거든."],
		["otter", "주식은 거짓말을 했지만... 좋아요, 순무를 믿어 볼게요!"]]},
	{"level": 2, "title": "첫 장부", "goal": "sell", "need": 10, "goal_text": "공판장에 작물 %d개 팔기",
		"reward": {"coins": 40, "fertilizer": 2}, "scene": [
		["otter", "투자자 시절 버릇이 남았나 봐요. 수입, 지출... 장부를 쓰고 있어요."],
		["turtle", "좋은 버릇일세. 공판장에 내다 팔면서 장부를 채워 보게."]]},
	{"level": 3, "title": "달걀 한 바구니", "goal": "egg", "need": 3, "goal_text": "달걀 %d개 거두기",
		"reward": {"coins": 60}, "scene": [
		["turtle", "닭을 들여 보는 건 어떤가? 매일 조금씩 쌓이는 게 진짜 수익이라네."],
		["otter", "배당주 같은 거네요! ...아, 닭한테 그런 말 하면 안 되나."]]},
	{"level": 4, "title": "숲 너머", "goal": "clear", "need": 10, "goal_text": "잡초, 돌, 그루터기 %d개 치우기",
		"reward": {"coins": 80}, "scene": [
		["otter", "동쪽 숲길이 열렸어요! 땅이 넓어지니 마음도 넓어지는 것 같아요."],
		["turtle", "새 땅은 손이 많이 간다네. 하나씩 치우다 보면 금방이지."]]},
	{"level": 5, "title": "든든한 동료", "goal": "cook", "need": 5, "goal_text": "요리 %d번 하기",
		"reward": {"coins": 100}, "scene": [
		["otter", "소가 밭을 갈아 주니 손이 남아요. 요리를 더 해 볼까?"],
		["turtle", "배가 든든해야 일도 즐겁지. 화덕을 자주 쓰게나."]]},
	{"level": 6, "title": "갈매기의 편지", "goal": "cook_corn_soup", "need": 1, "goal_text": "옥수수 수프 %d번 만들기",
		"reward": {"coins": 150}, "scene": [
		["seagull", "해달! 나야, 갈매기. 요즘 '파도 코인'이 뜬대. 다시 바다로 와서 한탕 하자고!"],
		["otter", "...한때라면 바로 달려갔겠지. 근데 지금은 옥수수가 익어 가는 중이라."],
		["otter", "답장 대신 옥수수 수프를 끓여 보내야겠다."]]},
	{"level": 7, "title": "할아버지의 부탁", "goal": "request", "need": 2, "goal_text": "거북 할아버지 부탁 %d번 들어주기",
		"reward": {"coins": 200}, "scene": [
		["turtle", "자네 덕에 공판장이 북적이네. 요즘은 손주들도 자네 얘기를 한다네."],
		["otter", "제가요? 투자 실패한 해달 말고, 농부 해달로요?"],
		["turtle", "허허, 그럼. 몇 가지 더 부탁해도 되겠나?"]]},
	{"level": 8, "title": "한여름의 수확", "goal": "harvest", "need": 40, "goal_text": "작물 %d개 수확하기",
		"reward": {"coins": 250, "fertilizer": 3}, "scene": [
		["otter", "수박이 이렇게 무거운 줄 몰랐어요. 기분 좋은 무게예요."],
		["turtle", "부지런히 거두게. 여름 해는 길다네."]]},
	{"level": 9, "title": "김장하는 날", "goal": "cook_kimchi", "need": 2, "goal_text": "김치 %d번 담그기",
		"reward": {"coins": 300}, "scene": [
		["turtle", "겨울이 오기 전에 김치를 담가야지. 혼자 먹는 김치보다 나눠 먹는 김치가 맛있다네."],
		["otter", "바다에선 늘 혼자였는데... 이번엔 이웃들과 나눠 볼게요."]]},
	{"level": 10, "title": "인생 2막", "goal": "coins", "need": 2000, "goal_text": "코인 %d개 모으기",
		"reward": {"coins": 500, "deco_well": 1}, "scene": [
		["seagull", "해달! 소문 들었어. 육지에서 제일 멋진 농장을 한다며? 파도 코인은... 망했어."],
		["otter", "하하, 그럴 줄 알았어. 언제든 놀러 와. 밥은 내가 살게."],
		["turtle", "이제 자네는 진짜 농부일세. 마지막으로, 든든한 곳간을 채워 보게나."]]},
]
const STORY_DONE_TEXT := "해달의 인생 2막은 계속돼요. 앞으로도 즐거운 농장 생활!"
const SPEAKER_NAMES := {"otter": "해달", "turtle": "거북 할아버지", "seagull": "갈매기의 편지", "raccoon": "너구리 상인"}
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
	# 상점에서는 못 사요: 축제 보상과 너구리 상인만 (shop: false)
	"deco_cherry": {"name": "벚나무", "price": 0, "level": 1, "shop": false},
	"deco_parasol": {"name": "비치 파라솔", "price": 0, "level": 1, "shop": false},
	"deco_lantern": {"name": "호박 등불", "price": 0, "level": 1, "shop": false},
	"deco_snowman": {"name": "눈사람", "price": 0, "level": 1, "shop": false},
	"deco_windmill": {"name": "작은 풍차", "price": 300, "level": 5, "shop": false},
}
const DECO_ORDER := ["deco_fence", "deco_flowers", "deco_lamp", "deco_bench", "deco_scarecrow", "deco_well"]
const DECO_SPECIAL := ["deco_cherry", "deco_parasol", "deco_lantern", "deco_snowman", "deco_windmill"]


static func all_decos() -> Array:
	return DECO_ORDER + DECO_SPECIAL


# ---------- 계절 축제 ----------
# 계절의 가운데 달(4, 7, 10, 1월) 한 달 동안 열려요 (현실 30분). Lv.3 부터.
# items: 축제에 내면 받는 점수 (1개당). 점수를 모으면 단계별 보상, 마지막 단계는 축제에서만 주는 장식.
const FESTIVAL_LEVEL := 3
const FESTIVALS := {
	"spring": {"name": "벚꽃 축제", "color": "#ff9ab8",
		"items": {"turnip": 1, "strawberry": 3, "roast_turnip": 2, "turnip_soup": 5, "strawberry_cake": 12, "egg": 2}},
	"summer": {"name": "수박 축제", "color": "#ff6a5a",
		"items": {"potato": 1, "corn": 2, "watermelon": 4, "fried_egg": 3, "grilled_corn": 6, "watermelon_punch": 12}},
	"autumn": {"name": "풍년 축제", "color": "#f0a030",
		"items": {"potato": 1, "pumpkin": 2, "pumpkin_porridge": 6, "potato_stew": 6, "corn_soup": 10, "ginseng": 5}},
	"winter": {"name": "눈꽃 축제", "color": "#8ac8f0",
		"items": {"turnip": 1, "milk": 3, "cabbage": 2, "turnip_soup": 5, "kimchi": 12, "ginseng_porridge": 14}},
}
const FESTIVAL_TIERS := [
	{"points": 10, "reward": {"coins": 60, "fertilizer": 1}},
	{"points": 25, "reward": {"coins": 120, "xp": 20}},
	{"points": 50, "reward": {"coins": 200}, "deco": true},  # 계절 장식 1개 더
]
const FESTIVAL_DECO := {"spring": "deco_cherry", "summer": "deco_parasol", "autumn": "deco_lantern", "winter": "deco_snowman"}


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
