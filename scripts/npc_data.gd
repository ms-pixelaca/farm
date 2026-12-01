extends RefCounted
## 이웃(NPC)과 친해지기: 성격, 좋아하는 선물, 그날그날 수다, 하트 이야기, 처음 안내 대화.
## 대사 한 줄은 ["말하는 이", "대사"]. 말하는 이: otter, turtle, owl, raccoon, chef, beaver, squirrel, seagull
## 세 번째 칸에 [["대답", [이어지는 대사들]], ...] 을 넣으면 해달이 대답을 골라요.
## {item} 은 물건 이름, {crop} 은 작물 이름으로 바뀌어요.

const HEART_PTS := 10   # 하트 하나 = 10점
const MAX_HEARTS := 10
const TALK_PTS := 2     # 그날 처음 말 걸면
const REQUEST_PTS := 5  # 부탁을 들어주면 (거북 할아버지)
const GIFT_PTS := {"love": 8, "like": 5, "neutral": 2, "dislike": -3}
## 선물 반응 표정 (GameData.NPC_FACES). 싫어하는 선물은 이웃마다 "dislike_face" 로 바꿀 수 있어요 (기본 sad)
const GIFT_FACES := {"love": "happy", "like": "happy"}

const NPC_ORDER := ["turtle", "chef", "owl", "raccoon", "beaver", "squirrel"]

const NPCS := {
	"turtle": {
		"name": "거북 할아버지",
		"about": "해달이네 옆집에 사는 백 살 넘은 거북. 이 동네 농사 고수이고 공판장 주인이에요. 느긋하지만 속이 깊어요.",
		"loves": ["turnip_soup", "potato_stew", "pumpkin_porridge", "ginseng_porridge", "kimchi"],
		"likes": ["turnip", "potato", "pumpkin", "cabbage", "steamed_potato", "corn_soup", "tomato_soup", "steamed_pumpkin"],
		"dislikes": ["melon_bingsu", "watermelon_punch", "pepper", "spicy_stir_fry"],
		"react": {
			"love": ["허허! {item} 아닌가! 이건 등딱지까지 따뜻해지는 맛이지. 정말 고맙네.",
					"{item}... 돌아가신 할멈이 자주 해 주던 거라네. 오늘은 마음까지 배부르구먼."],
			"like": ["오, {item}! 정성이 느껴지는구먼. 잘 먹겠네.", "{item}라. 고맙네, 해달이."],
			"neutral": ["{item}를 주는 건가? 허허, 마음만으로도 고맙구먼."],
			"dislike": ["{item}... 미안하네, 이 늙은이는 차갑거나 매운 건 이가 시려서 말이야.",],
		},
	},
	"chef": {
		"name": "펠 셰프",
		"about": "바다를 떠돌며 요리하던 펠리컨 요리사. 정이 많지만 맛에는 깐깐해요. 부엌을 지으면 냄새를 맡고 찾아와요.",
		"loves": ["potato_gratin", "pumpkin_pudding", "strawberry_cake", "peach_pie", "fried_rice"],
		"likes": ["egg", "milk", "tomato", "carrot", "pepper", "roast_turnip", "turnip_skewer", "baked_potato", "steamed_egg", "veggie_stir_fry"],
		"dislikes": ["rice", "sunflower"],
		"dislike_face": "angry",
		"react": {
			"love": ["이건... {item}?! 해달, 너 언제 이렇게 늘었어? 내 주머니에 고이 넣어 둘게!",
					"{item}! 냄새부터 합격이야. 역시 내 제자!"],
			"like": ["{item}, 좋은 재료야. 뭘 만들지 벌써 신나는걸!", "오, {item}! 이걸로 오늘 저녁은 해결이다."],
			"neutral": ["{item}? 음, 고마워. 어디에 쓸지 고민 좀 해 볼게."],
			"dislike": ["{item}을 날로 주면 어떡해! 요리사한테 손질 안 된 재료는... 숙제야, 숙제."],
		},
	},
	"owl": {
		"name": "부엉이 박사",
		"about": "연구소를 맡은 책벌레 부엉이. 밤에 눈이 반짝이고 낮엔 졸려요. 신기한 것을 보면 못 참아요.",
		"loves": ["blueberry_jam", "roasted_seeds", "yogurt", "gochujang", "corn_soup"],
		"likes": ["corn", "sunflower", "blueberry", "carrot", "grilled_corn", "steamed_egg", "fried_egg", "strawberry_milk"],
		"dislikes": ["pepper", "spicy_stir_fry"],
		"react": {
			"love": ["부엉! {item}! 이건 연구할 가치가 있는 맛일세. 아니, 그냥 먹겠네. 맛있으니까!",
					"{item}라니, 내 연구 노트에 별 다섯 개를 적어 두겠네, 부엉."],
			"like": ["흠, {item}. 흥미로운 재료로구먼. 고맙네.", "{item}! 밤샘 연구할 때 딱이겠어."],
			"neutral": ["{item}... 음, 잘 받겠네. 어디 보자, 이걸 어디에 기록하지."],
			"dislike": ["부, 부엉... {item}은 내 깃털이 곤두선다네. 매운 건 영 못 먹겠어."],
		},
	},
	"raccoon": {
		"name": "너구리 상인",
		"about": "보따리를 메고 떠도는 수다쟁이 장사꾼. 셈이 빠르지만 정도 많아요. 돈 이야기를 하면 눈이 반짝여요.",
		"loves": ["grape_ade", "melon", "peach", "strawberry_cake", "melon_bingsu", "ginseng"],
		"likes": ["strawberry", "watermelon", "grape", "blueberry", "sweet_potato", "roast_sweet_potato", "watermelon_punch"],
		"dislikes": ["turnip", "potato", "cabbage", "kimchi"],
		"react": {
			"love": ["헉, {item}?! 이거 시장에 내놓으면... 아, 아니에요! 제가 먹을 거예요. 헤헤, 고마워요!",
					"{item}! 해달 씨, 장사꾼한테 이런 걸 공짜로 주면 반칙이에요. 감동이잖아요."],
			"like": ["오, {item}! 해달 씨 보는 눈 있네요.", "{item}이라... 값도 좋고 맛도 좋고. 고마워요!"],
			"neutral": ["{item}요? 음, 고마워요. 보따리 구석에 넣어 둘게요."],
			"dislike": ["{item}... 해달 씨, 저 이건 매일 먹어서 질렸어요. 마음만 받을게요, 헤헤."],
		},
	},
	"beaver": {
		"name": "비버 목수",
		"about": "강 건너에서 온 사투리 쓰는 목수. 손이 빠르고 듬직해요. 바다 마을까지 다리를 놓는 게 꿈이에요. (Lv12, 연구소 옆)",
		"loves": ["fried_rice", "veggie_stir_fry", "roast_sweet_potato", "potato_gratin"],
		"likes": ["carrot", "sweet_potato", "corn", "cabbage", "grilled_corn", "baked_potato", "steamed_potato", "potato_stew"],
		"dislikes": ["strawberry_milk", "melon_bingsu", "watermelon_punch"],
		"react": {
			"love": ["워메, {item}이유? 일하고 먹으면 딱이것슈. 고맙구먼유!",
					"{item}! 이거 먹으면 기둥 열 개는 더 세우겄슈. 해달 씨 최고유!"],
			"like": ["{item}, 든든하구먼유. 잘 먹을게유.", "오, {item}! 새참으로 딱이유."],
			"neutral": ["{item}이유? 고맙구먼유. 연장통 옆에 둬야겄슈."],
			"dislike": ["{item}은... 이가 시려서 못 먹겄슈. 앞니가 생명이라."],
		},
	},
	"squirrel": {
		"name": "다람쥐 꼬마",
		"about": "숲에 사는 호기심 많은 꼬마 다람쥐. 도토리를 묻어 두고 자꾸 까먹어요. 해달을 '아저씨'라 불러요. (Lv13, 낮에만 집 앞)",
		"loves": ["roasted_seeds", "strawberry_cake", "roast_sweet_potato", "pumpkin_pudding", "blueberry_jam"],
		"likes": ["sunflower", "strawberry", "blueberry", "corn", "sweet_potato", "grilled_corn", "strawberry_milk", "fried_egg"],
		"dislikes": ["pepper", "spicy_stir_fry", "gochujang", "kimchi"],
		"dislike_face": "angry",
		"react": {
			"love": ["우와아! {item}! 아저씨 최고! 볼 주머니에 넣어 갈래요!",
					"{item} 진짜 저 주는 거예요? 엄마한테 자랑할래요!"],
			"like": ["{item}! 고마워요, 아저씨!", "헤헤, {item} 좋아요. 반은 묻어 둘래요."],
			"neutral": ["{item}...? 이거 먹는 거예요? 고마워요!"],
			"dislike": ["으앙, {item}은 혀가 불나요! 아저씨 나빠요... 그래도 마음은 고마워요."],
		},
	},
}

# ---------- 그날그날 수다 ----------
# when: weather(rain/snow/sunny/cloudy), season(spring/summer/autumn/winter), night(true), evening(true),
#       min_heart, min_level, building(지은 건물). 조건이 많이 맞는 대사가 먼저 나와요.
const CHATS := {
	"turtle": [
		{"lines": [["turtle", "오늘도 밭에 나왔구먼. 흙 냄새가 좋지 않나?"], ["otter:happy", "바다 냄새랑은 또 다르네요. 고소해요!"]]},
		{"lines": [["turtle", "서두르지 말게. 작물도 사람도 다 저마다 클 때가 있다네."]]},
		{"lines": [["turtle", "이 나이가 되니 아침에 해 뜨는 것만 봐도 고맙구먼."], ["otter", "할아버지는 몇 살이세요?"], ["turtle:happy", "허허, 백 살부터는 세지 않기로 했다네."]]},
		{"lines": [["turtle:sad", "공판장 값이 떨어졌다고 너무 속상해 말게. 내일은 또 오를 수도 있지."], ["otter:cry", "조개값 떨어질 때가 생각나서요..."], ["turtle", "그땐 바다에 다 걸었으니 그렇지. 지금은 밭이 여러 개 아닌가."]]},
		{"when": {"weather": "rain"}, "lines": [["turtle", "비 오는 날엔 등딱지가 쑤신다네. 그래도 밭에 물 안 줘도 되니 좋지 않나."], ["otter:happy", "오늘은 물대포 쉬는 날!"]]},
		{"when": {"weather": "rain"}, "lines": [["turtle", "빗소리 들어 보게. 작물들이 꿀꺽꿀꺽 마시는 소리 같지 않나?"]]},
		{"when": {"weather": "snow"}, "lines": [["turtle:happy", "눈이 오는구먼. 이런 날엔 따끈한 국물이 최고지."], ["otter:happy", "저 바다에선 눈 오는 날에도 헤엄쳤어요!"], ["turtle:happy", "허허, 젊으니 좋구먼."]]},
		{"when": {"weather": "sunny", "season": "summer"}, "lines": [["turtle", "볕이 따갑구먼. 해달이 자네도 물 좀 자주 마시게. 작물만 챙기지 말고."]]},
		{"when": {"season": "spring"}, "lines": [["turtle", "봄일세. 땅이 부드러워지고 새싹이 고개를 드는 때지. 뭘 심어도 기분이 좋구먼."]]},
		{"when": {"season": "autumn"}, "lines": [["turtle", "가을은 거두는 계절이라네. 한 해 들인 정성이 다 돌아오는 때지."]]},
		{"when": {"season": "winter"}, "lines": [["turtle", "겨울엔 쉬어 가도 괜찮다네. 땅도 쉬어야 봄에 힘을 내지."]]},
		{"when": {"night": true}, "lines": [["turtle", "이 밤에 아직 안 자는가? 나는 바닷가에 누워 별을 세던 참이었네."], ["otter", "몇 개까지 세셨어요?"], ["turtle", "...세다 잠들어서 늘 처음부터라네."]]},
		{"when": {"evening": true}, "lines": [["turtle", "노을이 지는구먼. 하루 수고했네, 해달이."]]},
		{"when": {"min_heart": 3}, "lines": [["turtle", "자네가 오고 나서 이 동네가 북적북적해졌어. 나도 덩달아 신이 난다네."]]},
		{"when": {"min_heart": 5}, "lines": [["turtle", "손주들이 자네 이야기를 하더군. '밭 갈이하는 해달 아저씨'라고."], ["otter:awkward", "헤헤, 아저씨라니..."]]},
		{"when": {"building": "coop"}, "lines": [["turtle", "닭들이 아침마다 꼬꼬댁 하는 소리가 우리 집까지 들린다네. 덕분에 일찍 일어나지."]]},
		{"when": {"min_level": 10}, "lines": [["turtle", "처음 왔을 때 잡초밭이던 게 엊그제 같은데... 이제 제법 농장 티가 나는구먼."]]},
	],
	"chef": [
		{"lines": [["chef", "요리는 손보다 코가 먼저야. 냄새가 '이제 됐다' 하고 말해 주거든."]]},
		{"lines": [["chef", "내 부리 주머니? 냄비 둘, 국자 하나, 비상 멸치 한 줌. 요리사의 기본이지."], ["otter:surprised", "멸치는 왜요?"], ["chef", "배고플 때 먹으려고. 요리사도 배는 고파!"]]},
		{"lines": [["chef", "같은 순무라도 굽고, 찌고, 끓이면 맛이 다 달라. 재료한테 여러 번 말을 걸어 봐."]]},
		{"lines": [["chef", "실패한 요리도 버리지 마. 왜 실패했는지 맛보면 다음엔 안 틀려."], ["otter:cry", "투자도 그랬으면 좋았을 텐데..."], ["chef:surprised", "응? 무슨 소리야?"], ["otter:awkward", "아, 아니에요!"]]},
		{"when": {"weather": "rain"}, "lines": [["chef", "비 오는 날엔 부침개... 아니, 여긴 밀가루가 없지. 대신 뜨끈한 수프 어때?"]]},
		{"when": {"weather": "snow"}, "lines": [["chef", "눈 오는 날 화덕 옆이 제일 좋은 자리야. 해달, 너도 이리 와서 몸 좀 녹여."]]},
		{"when": {"season": "summer"}, "lines": [["chef", "여름엔 불 앞이 너무 더워. 시원한 화채나 빙수가 당기지. 수박 있으면 가져와 봐."]]},
		{"when": {"season": "autumn"}, "lines": [["chef", "가을은 요리사의 계절이야! 호박, 고구마, 옥수수... 주머니가 터질 것 같아."]]},
		{"when": {"night": true}, "lines": [["chef", "밤에 몰래 먹는 군것질은 두 배로 맛있지. 박사님한텐 비밀이야."]]},
		{"when": {"min_heart": 3}, "lines": [["chef", "너 칼질이 많이 늘었더라. 처음엔 순무를 굴리기만 하더니."], ["otter:awkward", "순무가 동그래서 자꾸 도망가요!"]]},
		{"when": {"min_heart": 5}, "lines": [["chef", "언젠가 너랑 바다 마을에 작은 식당을 차려도 재밌겠다. 농장 재료로만 만드는 식당!"]]},
	],
	"owl": [
		{"lines": [["owl", "부엉. 오늘은 흙 속 지렁이의 수를 세어 보았다네. 자네 밭엔 아주 많더군. 좋은 흙이라는 뜻이지."]]},
		{"lines": [["owl", "연구란 말이지, 열 번 틀리고 한 번 맞히는 일일세. 그 한 번이 아주 짜릿하다네."]]},
		{"lines": [["owl:happy", "자네, 해달이 돌을 써서 조개를 깬다는 거 아나? 아주 훌륭한 도구 사용일세."], ["otter:happy", "헤헤, 그건 자신 있어요!"], ["owl", "그 솜씨로 괭이질도 잘하는 걸세, 부엉."]]},
		{"when": {"night": false}, "lines": [["owl:sad", "후아암... 미안하네. 낮엔 눈꺼풀이 천근만근이라... 부엉..."]]},
		{"when": {"night": true}, "lines": [["owl", "부엉! 밤이 내 시간일세. 별이 맑은 날엔 연구도 잘 된다네."], ["otter:happy", "박사님 눈이 반짝반짝해요!"]]},
		{"when": {"weather": "rain"}, "lines": [["owl", "비가 오면 흙 속 양분이 고루 퍼진다네. 그래서 비 온 다음 날 작물이 쑥 크는 걸세."]]},
		{"when": {"weather": "snow"}, "lines": [["owl", "눈송이는 모두 육각형이라네. 하나도 똑같은 게 없지. 자네 작물들처럼 말이야."]]},
		{"when": {"season": "spring"}, "lines": [["owl", "봄에는 씨앗이 기온을 재고 있다가 '지금이다!' 하고 싹을 틔운다네. 영리하지 않나?"]]},
		{"when": {"season": "winter"}, "lines": [["owl", "겨울엔 대부분 작물이 쉬어 간다네. 나중에 비닐 씌우는 법을 연구하면 겨울에도 키울 수 있지."]]},
		{"when": {"min_heart": 3}, "lines": [["owl", "자네가 가져오는 작물로 표본 상자를 만들고 있네. 벌써 꽤 모였다네."]]},
		{"when": {"min_heart": 5}, "lines": [["owl", "사실... 나도 젊을 땐 엉뚱한 연구로 다 날린 적이 있지. '달까지 나는 도토리'라고..."], ["otter:surprised", "날았어요?"], ["owl", "...안 날았다네."]]},
	],
	"raccoon": [
		{"lines": [["raccoon", "해달 씨! 오늘 좋은 물건 들어왔어요. 아, 안 사도 괜찮아요. 구경은 공짜!"]]},
		{"lines": [["raccoon", "장사의 기본은 사는 사람 얼굴 보는 거예요. 해달 씨 얼굴은... 오늘 좀 피곤해 보이네요?"]]},
		{"lines": [["raccoon:sad", "저도 옛날에 '반짝 조개' 사업 했다가 쫄딱 망했었어요."], ["otter:surprised", "에엣? 저도 조개로 망했는데!"], ["raccoon:happy", "역시! 우리 망한 사람 동호회 해요. 헤헤."]]},
		{"when": {"weather": "rain"}, "lines": [["raccoon", "비 오는 날은 장사가 안 돼요. 보따리가 젖으면 큰일이거든요. 잠깐 처마 좀 빌릴게요."]]},
		{"when": {"weather": "sunny"}, "lines": [["raccoon", "날 좋다! 이런 날엔 손님들 지갑도 활짝 열린다고요."]]},
		{"when": {"season": "summer"}, "lines": [["raccoon", "여름엔 수박이랑 멜론이 금값이에요. 해달 씨 밭에 좀 심어 보는 거 어때요? 제가 사 갈게요."]]},
		{"when": {"season": "winter"}, "lines": [["raccoon:happy", "겨울엔 꼬리털이 두꺼워져서 보따리 메기가 편해요. 목도리 대신이죠, 헤헤."]]},
		{"when": {"night": true}, "lines": [["raccoon", "너구리는 원래 밤에 더 바빠요. 쉿, 비밀 장부 정리하는 중이에요."]]},
		{"when": {"min_heart": 3}, "lines": [["raccoon", "해달 씨한테만 말하는 건데, 다음 달엔 축제 장식이 잘 팔릴 거예요."]]},
		{"when": {"min_heart": 5}, "lines": [["raccoon", "솔직히 처음엔 해달 씨를 봉... 아니, 손님으로만 봤어요. 지금은 친구예요. 진짜로요."]]},
	],
	"beaver": [
		{"lines": [["beaver", "나무는 결대로 깎아야 혀유. 억지로 깎으면 쩍 갈라지쥬. 사는 것도 그렇구먼유."]]},
		{"lines": [["beaver", "해달 씨 집 지붕 좀 봤는디, 다음에 손 좀 봐 드릴게유. 공짜유, 공짜."], ["otter:happy", "정말요? 고마워요!"], ["beaver", "대신 감자 스튜 한 그릇이면 되유."]]},
		{"lines": [["beaver", "이 앞니로 나무 한 그루 쓰러뜨리는 데 하룻밤이면 되유. 근디 요샌 톱을 써유. 이가 아까워서."]]},
		{"lines": [["beaver", "고향 강에 댐을 지었었는디, 큰물에 한 번에 쓸려 갔슈."], ["otter:cry", "저도 조개 투자로 한 번에 다 잃었어요..."], ["beaver", "허, 우리 둘 다 물에 쓸려 왔구먼유. 그래도 다시 지으면 되쥬."]]},
		{"when": {"weather": "rain"}, "lines": [["beaver", "비 오는 날은 연장 손질하는 날이유. 젖은 나무는 깎는 게 아니유."]]},
		{"when": {"weather": "snow"}, "lines": [["beaver", "눈 쌓이면 지붕이 무거워져유. 해달 씨 집 지붕은 내가 매일 보고 있으니께 걱정 마유."]]},
		{"when": {"season": "summer"}, "lines": [["beaver", "여름엔 강에서 한 번 첨벙 하고 일하면 시원하쥬. 해달 씨도 같이 가유?"], ["otter:happy", "수영이라면 자신 있어요!"]]},
		{"when": {"season": "autumn"}, "lines": [["beaver", "가을엔 나무가 단단해져서 깎는 맛이 있슈. 다리 놓을 나무도 이때 골라 둬야 혀유."]]},
		{"when": {"night": true}, "lines": [["beaver", "밤엔 망치질하면 박사님이 시끄럽다 해유. 아, 박사님은 밤에 일하시쥬. 그래서 낮에 하유."]]},
		{"when": {"min_heart": 3}, "lines": [["beaver", "해달 씨 농장은 손이 많이 간 티가 나유. 목수 눈엔 그런 게 다 보이쥬."]]},
		{"when": {"min_heart": 5}, "lines": [["beaver", "다리가 놓이면 첫 번째로 건너는 건 해달 씨였으면 좋겄슈. 바다 쪽에서 오는 첫 손님은 갈매기 양반이고."]]},
	],
	"squirrel": [
		{"lines": [["squirrel", "아저씨, 해달은 왜 배 위에 돌을 올려요?"], ["otter", "조개 깨 먹으려고. 근데 지금은 괭이를 더 많이 들지."], ["squirrel", "괭이도 배 위에 올려요?"]]},
		{"lines": [["squirrel", "도토리 세 개를 묻었는데 두 개만 찾았어요. 하나는 내년에 나무가 될까요?"], ["otter:happy", "그럼! 그게 숲이 크는 방법이래."]]},
		{"lines": [["squirrel", "아저씨네 닭이 저 쳐다봤어요! 저 먹으려는 거 아니죠?"], ["otter:happy", "하하, 닭은 모이만 먹어."]]},
		{"lines": [["squirrel", "커서 뭐 될지 정했어요! 농부요! 아니다, 요리사요! 아니다, 둘 다요!"]]},
		{"when": {"weather": "rain"}, "lines": [["squirrel", "비 오면 꼬리를 우산처럼 써요! 봐요, 하나도 안 젖... 아, 다 젖었다."]]},
		{"when": {"weather": "snow"}, "lines": [["squirrel", "눈사람 만들었어요! 도토리 눈을 붙였는데, 제가 먹어 버려서 눈이 없어요."]]},
		{"when": {"season": "spring"}, "lines": [["squirrel", "봄이에요! 숲에서 새싹 맛있는 거 찾았어요. 아저씨 밭 거는 안 먹었어요. 진짜예요!"]]},
		{"when": {"season": "autumn"}, "lines": [["squirrel", "가을은 제일 바빠요! 도토리 모으고, 묻고, 까먹고!"]]},
		{"when": {"evening": true}, "lines": [["squirrel", "노을 졌어요. 엄마가 해 지면 집에 오랬어요. 아저씨 내일 봐요!"]]},
		{"when": {"min_heart": 3}, "lines": [["squirrel", "아저씨 따라서 화분에 해바라기 씨 심었어요! 매일 물 줘요."]]},
		{"when": {"min_heart": 5}, "lines": [["squirrel", "아저씨는 바다에서 왔는데 왜 이렇게 농사를 잘해요?"], ["otter", "잘하는 게 아니라 매일 하는 거야. 매일 하면 잘하게 돼."]]},
	],
}

# 그날 두 번째부터 말을 걸면 (짧게)
const AGAIN := {
	"turtle": [["turtle:happy", "허허, 또 왔는가. 나는 여기서 바닷바람 쐬고 있겠네."], ["turtle", "오늘 할 일은 다 했나? 무리하지 말게."]],
	"chef": [["chef:surprised", "또 왔어? 배고파서 온 거지? 다 알아."], ["chef", "불 조절 잊지 마! 센 불, 중간 불, 약한 불."]],
	"owl": [["owl", "부엉... 지금 계산 중이라... 조금 있다가 이야기하세."], ["owl", "또 궁금한 게 있나? 좋은 자세일세."]],
	"raccoon": [["raccoon:happy", "헤헤, 또 왔어요? 혹시 뭐 살 거 생겼어요?"], ["raccoon", "저 바빠요, 바빠! ...사실 안 바빠요."]],
	"beaver": [["beaver", "또 왔슈? 지금 대패질 중이라... 이따 봐유."], ["beaver", "필요한 거 있으면 말만 혀유. 뚝딱이유."]],
	"squirrel": [["squirrel:happy", "아저씨 또 왔어요? 헤헤, 저도 또 왔어요!"], ["squirrel", "지금 도토리 숨기는 중이에요. 보지 마요!"]],
}

# 해달이 최근에 한 일 이야기 ({item} 은 처음 거둔 작물이나 처음 만든 요리)
const RECENT := {
	"harvest": {
		"turtle": [["turtle:happy", "{item}을 처음 거뒀다지? 바다에서 온 친구가 {item}을 키우다니, 허허. 자랑스럽구먼."]],
		"chef": [["chef", "{item} 거뒀다며? 그걸로 뭘 만들 수 있는지 같이 생각해 보자!"]],
		"owl": [["owl:happy", "{item}을 처음 거뒀다고? 축하하네! 표본으로 하나만... 아니, 농담일세, 부엉."]],
		"raccoon": [["raccoon:happy", "{item} 거뒀다면서요? 요즘 시세가... 아, 축하부터 할게요. 축하해요!"]],
		"beaver": [["beaver:happy", "{item} 처음 거뒀다믄서유? 잘했구먼유. 창고 선반 하나 더 짜야겄슈."]],
		"squirrel": [["squirrel", "아저씨 {item} 거뒀어요? 저도 하나만 보여 주세요! 만져만 볼게요!"]],
	},
	"cook": {
		"turtle": [["turtle", "{item}을 만들었다는 소문이 온 동네에 퍼졌다네. 냄새가 우리 집까지 났거든."]],
		"chef": [["chef", "{item} 처음 만든 거 봤어! 간이 딱 맞았어. 내가 가르친 보람이 있네."]],
		"owl": [["owl", "{item}이라... 재료가 열을 만나 바뀌는 과정, 참 과학적이지 않나?"]],
		"raccoon": [["raccoon", "{item}! 그거 팔면 꽤 받겠는데요? ...한 입만 줘요."]],
		"beaver": [["beaver", "{item} 냄새가 연구소까지 났슈. 박사님이 창문 열고 킁킁거리던디유."]],
		"squirrel": [["squirrel", "{item} 만들었어요? 냄새 따라왔어요! 킁킁!"]],
	},
	"fish": {
		"turtle": [["turtle:happy", "연못에서 {item} 낚았다지? 내 낚싯대가 아직 쓸 만하구먼. 허허."]],
		"chef": [["chef:happy", "{item} 낚았다며? 싱싱할 때 부엌으로 가져와. 맛있게 굽는 법 알려 줄게!"]],
		"owl": [["owl", "{item} 말인가? 그 연못에 그런 녀석이 살다니, 관찰 일지에 적어 둬야겠군. 부엉."]],
		"raccoon": [["raccoon:happy", "{item} 낚았어요? 그거 공판장보다 제가... 아, 아니에요. 축하해요!"]],
		"beaver": [["beaver", "{item} 낚았다믄서유? 연못가에 낚시 의자 하나 짜 드릴까유?"]],
		"squirrel": [["squirrel", "아저씨 {item} 잡았어요? 저도 낚시 데려가 주세요! 조용히 있을게요!"]],
	},
	"level": {
		"turtle": [["turtle:happy", "레벨이 올랐다지? 축하하네! 이제 어엿한 농부로구먼."]],
		"chef": [["chef", "요즘 일이 잘 풀리나 봐? 얼굴이 반질반질해."]],
		"owl": [["owl", "새 레벨일세! 연구할 거리도 늘었을 거야. 연구소에 들르게."]],
		"raccoon": [["raccoon:happy", "레벨 올랐어요? 그럼 제 물건도 더 살 수 있겠네요! 헤헤."]],
		"beaver": [["beaver:happy", "또 한 계단 올라갔구먼유. 계단도 내가 짜 드릴까유? 허허."]],
		"squirrel": [["squirrel", "아저씨 레벨 올랐어요? 저는 키가 1센티 컸어요!"]],
	},
}

# ---------- 하트 이야기 (하트 2, 4, 6, 8, 10개가 되면 한 번) ----------
# reward: coins, item + count, perk(특별한 혜택 설명). perk 는 game_state 가 확인해요.
const HEART_EVENTS := {
	"turtle": [
		{"hearts": 2, "reward": {"item": "turnip_soup", "count": 1}, "lines": [
			["turtle", "해달이, 잠깐 앉았다 가게. 이 늙은이 이야기 좀 들어 주겠나?"],
			["otter:happy", "네! 무슨 이야기요?"],
			["turtle", "자네가 처음 왔을 때 말일세. 젖은 털에 빈손으로 서 있던 모습이 아직도 눈에 선하다네."],
			["otter:awkward", "헤헤... 그땐 정말 아무것도 없었어요."],
			["turtle:happy", "지금은 밭도 있고, 이웃도 있지 않나. 자, 이건 내가 끓인 순무 수프일세. 맛은 보장 못 하네, 허허."]]},
		{"hearts": 4, "reward": {"coins": 200}, "lines": [
			["turtle", "사실 나도 젊을 때 큰 배를 몰았다네. 먼 섬까지 물건을 실어 나르는 장사였지."],
			["otter:surprised", "우와, 선장님이셨어요?"],
			["turtle", "폭풍 한 번에 배도 짐도 다 잃었다네. 몇 년을 바닷가에 멍하니 앉아만 있었지."],
			["turtle", "그러다 누가 순무 씨 한 줌을 쥐여 주더군. '심어 봐요, 흙은 배신 안 해요'라고."],
			["otter:cry", "...그래서 저한테도 그렇게 말씀하신 거군요."],
			["turtle", "그래서 자네를 보면 옛날 내가 생각난다네. 이건 그때 모은 비상금일세. 밭에 보태게."]]},
		{"hearts": 6, "perk": "공판장에서 작물을 팔 때 5% 더 받아요", "lines": [
			["turtle", "공판장 식구들한테 말해 두었네. '그 해달이 가져오는 건 좀 더 쳐 주게'라고."],
			["otter:surprised", "그래도 돼요?"],
			["turtle:happy", "허허, 자네 작물이 실하니 하는 말일세. 내 체면도 좀 세워 주게."]]},
		{"hearts": 8, "reward": {"item": "deco_bench", "count": 1}, "lines": [
			["turtle", "요즘 자꾸 자네 농장 쪽으로 발걸음이 가는구먼."],
			["turtle", "앉아서 쉴 곳이 있으면 좋겠다 싶어서 벤치를 하나 짰다네. 둘이 앉아 노을 보기 딱 좋을 걸세."],
			["otter:happy", "할아버지 자리로 비워 둘게요!"]]},
		{"hearts": 10, "reward": {"item": "deco_well", "count": 1}, "lines": [
			["turtle", "해달이. 자네는 이제 이 마을의 식구일세."],
			["turtle", "언젠가 바다로 돌아가더라도... 여기 자네 자리가 있다는 걸 잊지 말게."],
			["otter:cry", "할아버지... 저 아직 아무 데도 안 가요. 최고의 농장주가 될 때까지요!"],
			["turtle:happy", "허허, 그 말 들으려고 오래 살았나 보구먼. 이건 우리 집 앞 우물을 본떠 만든 거라네. 자네 농장에 두게."]]},
	],
	"chef": [
		{"hearts": 2, "reward": {"item": "egg", "count": 3}, "lines": [
			["chef", "해달, 비밀 하나 알려 줄까? 나 원래 바다 마을 큰 식당 주방장이었어."],
			["otter:surprised", "우와, 진짜요? 그런데 왜 여기 왔어요?"],
			["chef", "손님들이 다 '빨리, 빨리'만 찾더라고. 맛을 볼 틈도 없이. 그래서 그냥 날아왔지."],
			["chef", "여긴 다들 천천히 먹어서 좋아. 자, 이 달걀로 뭐든 해 봐. 숙제야!"]]},
		{"hearts": 4, "reward": {"coins": 150}, "lines": [
			["chef", "너 요리할 때 혀 내미는 버릇 있는 거 알아?"],
			["otter:surprised", "에? 진짜요?!"],
			["chef:happy", "하하! 집중하는 얼굴이라 보기 좋아. 그 마음 잊지 마. 이건 열심히 한 상이야."]]},
		{"hearts": 6, "perk": "요리를 먹으면 에너지가 10% 더 차요", "lines": [
			["chef", "오늘은 진짜 비법을 알려 줄게. 다 된 요리에 마지막으로 '맛있어져라' 하고 말해 줘."],
			["otter:surprised", "...그게 비법이에요?"],
			["chef", "웃지 마! 진짜야. 마음을 담아서 먹으면 힘이 더 나는 법이라고."]]},
		{"hearts": 8, "reward": {"item": "deco_lamp", "count": 1}, "lines": [
			["chef", "밤에 부엌이 어두워서 몇 번 넘어졌지 뭐야. 등을 하나 달면 어때? 내가 하나 구해 왔어."],
			["otter:awkward", "셰프님 넘어진 거 봤어요. 주머니에서 냄비가 쏟아지던데..."],
			["chef", "...그건 잊어 줘."]]},
		{"hearts": 10, "reward": {"coins": 500}, "lines": [
			["chef", "해달. 이제 너한테 가르칠 게 별로 없어."],
			["otter:awkward", "에이, 아직 멀었어요."],
			["chef", "아니야. 요리는 기술보다 먹을 사람 생각하는 마음이 먼저인데, 넌 처음부터 그게 있었거든."],
			["chef", "언젠가 바다 마을에 우리 둘이 식당 차리자. 간판은 '해달과 펠리컨'. 이건 그날을 위한 저금이야."]]},
	],
	"owl": [
		{"hearts": 2, "reward": {"item": "fertilizer", "count": 3}, "lines": [
			["owl", "부엉, 자네 밭의 흙을 조금 가져가 살펴봤다네. 아주 건강하더군."],
			["otter:surprised", "제 흙을요? 언제요?"],
			["owl:sad", "밤에... 아, 허락을 먼저 받았어야 했나? 미안하네. 사과의 뜻으로 비료를 좀 주지."]]},
		{"hearts": 4, "reward": {"coins": 150}, "lines": [
			["owl", "내가 왜 이 시골에 연구소를 차렸는지 아나?"],
			["otter", "음... 조용해서요?"],
			["owl", "도시 학회에서 내 연구가 '쓸모없다'는 소리를 들었다네. 흙이랑 작물 같은 건 아무도 관심이 없었지."],
			["owl", "그런데 자네는 내 연구를 매일 쓰고 있지 않나. 그게 얼마나 기쁜지 모른다네, 부엉."]]},
		{"hearts": 6, "perk": "연구비가 10% 싸져요", "lines": [
			["owl:happy", "자네는 내 최고의 공동 연구자일세. 앞으로 연구비는 조금 깎아 주겠네."],
			["otter:happy", "와, 감사합니다!"],
			["owl", "대신 보고서는 꼬박꼬박 내게. 농담일세, 부엉."]]},
		{"hearts": 8, "reward": {"item": "deco_scarecrow", "count": 1}, "lines": [
			["owl", "까마귀들이 자네 밭을 노린다는 정보가 있네. 내가 설계한 허수아비일세."],
			["otter:awkward", "이 허수아비... 박사님이랑 닮았는데요?"],
			["owl", "...가장 무서운 얼굴을 골랐을 뿐일세."]]},
		{"hearts": 10, "reward": {"coins": 500}, "lines": [
			["owl", "부엉. 연구 노트 마지막 장에 자네 이름을 적었다네."],
			["otter:surprised", "제 이름을요?"],
			["owl", "'흙을 믿은 해달'. 내가 찾던 답은 연구소가 아니라 자네 밭에 있었다네. 고맙네, 친구."]]},
	],
	"raccoon": [
		{"hearts": 2, "reward": {"energy": 30}, "lines": [
			["raccoon", "해달 씨, 이거 그냥 가져요. 기운 사탕. 팔다 남은 거 아니에요. ...진짜예요!"],
			["otter:happy", "고마워요! 근데 왜요?"],
			["raccoon:happy", "단골은 챙겨야죠. 장사의 기본이에요, 헤헤."]]},
		{"hearts": 4, "reward": {"coins": 150}, "lines": [
			["raccoon", "있잖아요, 저 사실 집이 없어요. 보따리가 집이에요."],
			["otter", "힘들지 않아요?"],
			["raccoon", "가끔요. 그래도 여기 오면 해달 씨가 반겨 주니까, 여기가 좀 집 같아요."],
			["raccoon", "에이, 분위기 이상해졌다! 자, 이건 지난번에 많이 사 준 덕에 번 돈 나눠 드리는 거예요."]]},
		{"hearts": 6, "perk": "너구리가 찾는 물건을 10% 더 비싸게 사 가요", "lines": [
			["raccoon", "해달 씨 물건은 앞으로 좀 더 쳐 드릴게요. 친구 할인... 아니, 친구 할증!"],
			["otter:surprised", "그럼 너구리 씨는 손해 아니에요?"],
			["raccoon:happy", "다른 데서 더 받아 낼 거예요. 헤헤, 농담이에요. 반쯤만."]]},
		{"hearts": 8, "reward": {"item": "deco_windmill", "count": 1}, "lines": [
			["raccoon", "이 풍차, 제일 아끼던 물건이에요. 어릴 때 엄마가 만들어 준 거랑 닮아서 못 팔았어요."],
			["raccoon", "해달 씨 농장에 두면 바람 불 때마다 저 생각 나겠죠?"],
			["otter:happy", "소중히 둘게요. 약속해요."]]},
		{"hearts": 10, "reward": {"coins": 800}, "lines": [
			["raccoon", "해달 씨, 저 결심했어요. 이 근처에 작은 가게를 차릴래요. 떠돌이 장사는 이제 그만!"],
			["otter:happy", "정말요? 그럼 매일 볼 수 있겠네요!"],
			["raccoon:happy", "첫 투자자는 해달 씨로 할게요. ...아, 투자 말만 들어도 무섭죠? 이건 그냥 선물이에요. 헤헤."]]},
	],
	"beaver": [
		{"hearts": 2, "reward": {"item": "fertilizer", "count": 3}, "lines": [
			["beaver", "해달 씨, 밭 가장자리 흙이 자꾸 무너지길래 나무로 턱을 대 놨슈."],
			["otter:surprised", "어쩐지! 요즘 물이 안 새더라고요."],
			["beaver", "남은 톱밥은 거름에 섞으면 좋슈. 여기, 톱밥 거름이유."]]},
		{"hearts": 4, "reward": {"coins": 200}, "lines": [
			["beaver", "고향 강에 우리 식구들이 다 같이 지은 댐이 있었슈. 큰물 한 번에 다 쓸려 갔지유."],
			["otter", "그래서 고향을 떠나셨어요?"],
			["beaver", "다시 지을 엄두가 안 나서유. 근디 해달 씨 보니께, 다 잃고도 다시 시작하는 게 되는구나 싶더라고유."],
			["beaver", "이건 그동안 모은 일당이유. 해달 씨 밭에 보태유. 우리 같이 다시 지어 봐유."]]},
		{"hearts": 6, "perk": "꾸미기 물건이 10% 싸져요", "lines": [
			["beaver", "꾸미기 물건은 이제 내가 손질해서 넘겨 줄 테니께, 값을 좀 깎아 드릴게유."],
			["otter", "목수님 남는 게 있어요?"],
			["beaver", "해달 씨 농장이 예뻐지면 내 간판이쥬. 그게 남는 거유."]]},
		{"hearts": 8, "reward": {"item": "deco_fence", "count": 6}, "lines": [
			["beaver", "닭들이 자꾸 밭으로 마실을 가길래 울타리를 넉넉히 짰슈."],
			["otter:surprised", "와, 이렇게 많이요?"],
			["beaver", "남으면 다람쥐 꼬마 놀이터라도 만들어 줘유. 걔가 요새 해달 씨 밭을 제 밭인 줄 알더구먼유."]]},
		{"hearts": 10, "reward": {"coins": 600}, "lines": [
			["beaver:happy", "해달 씨, 다리 설계도가 다 됐슈. 첫 장에 뭐라고 썼는지 알아유?"],
			["otter", "뭐라고 썼어요?"],
			["beaver", "'해달 다리'. 바다랑 육지 둘 다 아는 친구 이름이 딱이쥬."],
			["otter:awkward", "제 이름이요? 부끄러워요...!"],
			["beaver:happy", "허허, 이건 다리 값에 보태라고 내가 아껴 둔 돈이유. 같이 놓는 다리니께."]]},
	],
	"squirrel": [
		{"hearts": 2, "reward": {"item": "fertilizer", "count": 2}, "lines": [
			["squirrel", "아저씨, 이거요! 도토리 껍질 모은 거예요. 밭에 뿌리면 좋대요. 박사님이 그랬어요!"],
			["otter:surprised", "고마워! 근데 껍질만 있고 알맹이는?"],
			["squirrel:happy", "...알맹이는 제가 먹었어요. 헤헤."]]},
		{"hearts": 4, "reward": {"coins": 100}, "lines": [
			["squirrel", "아저씨, 비밀 하나 말해 줄까요? 저는 묻어 둔 도토리를 반도 못 찾아요."],
			["otter:happy", "괜찮아, 그게 나무가 된대."],
			["squirrel", "근데요, 아저씨 밭은 하나도 안 잊어버리잖아요. 물도 주고 거름도 주고. 저도 안 잊어버리는 걸 키우고 싶어요."],
			["squirrel", "이거 제 도토리 저금통이에요. 아저씨한테 씨앗 값 내는 거예요!"]]},
		{"hearts": 6, "perk": "작물을 거둘 때 경험치가 10% 더 들어와요", "lines": [
			["squirrel", "오늘부터 제가 아저씨 조수예요! 수확할 때 옆에서 바구니 들어 줄게요."],
			["otter:happy", "하하, 든든한 조수네."],
			["squirrel", "조수 월급은 군고구마 하나면 돼요!"]]},
		{"hearts": 8, "reward": {"item": "deco_flowers", "count": 2}, "lines": [
			["squirrel", "아저씨 집 앞에 꽃 심었어요! 제가 처음으로 끝까지 안 잊고 물 준 거예요!"],
			["otter:happy", "와... 정말 예쁘다. 매일 물 줬어?"],
			["squirrel", "네! 아저씨처럼 매일매일요. 이거 아저씨 농장에 옮겨 심어 줘요."]]},
		{"hearts": 10, "reward": {"coins": 500}, "lines": [
			["squirrel", "아저씨, 저 커서 아저씨 같은 농부 될래요."],
			["otter:awkward", "...나 같은? 나도 처음엔 아무것도 못 했는데."],
			["squirrel", "그래서요! 아무것도 못 해도 되는 거잖아요. 매일 하면 되니까."],
			["otter:cry", "(거북 할아버지가 나한테 해 준 말을... 이제 내가 이 꼬마한테 하고 있구나.)"],
			["squirrel", "이건 제 도토리 저금통 전부예요! 아저씨 다리 놓을 때 써요!"]]},
	],
}

# ---------- 처음 안내 대화 (각 단계가 시작될 때 한 번) ----------
# who: 안내 상자에 나오는 얼굴. lines: 단계 시작 전에 나누는 대화
const TUTORIAL_TALK := {
	"plant": {"who": "turtle", "lines": [
		["turtle", "자, 첫 농사를 지어 보세. 해달이, 혹시 순무가 뭔지 아나?", [
			["처음 들어요", [["otter:surprised", "바다엔 그런 거 없었어요. 먹는 거예요?"],
					["turtle:happy", "허허, 먹는 거고말고. 동글동글한 하얀 뿌리채소일세. 땅속에서 통통하게 자라지."]]],
			["무처럼 생긴 거죠?", [["otter", "무랑 비슷하게 생긴 거 아니에요?"],
					["turtle", "오, 제법이구먼! 무의 작은 사촌쯤 된다네. 동글동글하고 하얗지."]]]]],
		["turtle", "순무는 빨리 자라고 투정도 없어서 첫 농사로 딱이라네. 날로 먹으면 아삭하고, 구우면 달큰해지지."],
		["otter:happy", "금방 자란다니 좋아요! 어떻게 심어요?"],
		["turtle", "저 반짝이는 밭을 눌러 '씨 뿌리기'에서 순무를 고르게. 그리고 손을 떼지 말고 옆 밭들까지 쓱 문지르면 한 번에 심어진다네."]]},
	"water": {"who": "turtle", "lines": [
		["turtle", "잘 심었구먼! 그런데 씨앗이 무얼 먹고 자라는지 아나?", [
			["햇빛이요?", [["otter", "햇빛 아닐까요?"], ["turtle", "그것도 맞네. 하지만 햇빛만으론 안 되지. 목이 마르거든."]]],
			["물이요!", [["otter:happy", "물이요! 저도 물 없으면 못 살아요."], ["turtle:happy", "허허, 역시 해달이로구먼. 맞네, 물일세."]]]]],
		["turtle", "씨앗은 물을 머금어야 싹을 틔운다네. 흙이 마르면 자라긴 해도 비실비실 볼품없는 놈이 나온다네."],
		["otter:happy", "물이라면 자신 있어요! 입으로 쏘는 거요!"],
		["turtle:happy", "...허허, 그것 참 편하구먼. 심은 밭을 눌러 '물 주기'를 고르고, 다른 밭도 쓱 문질러 주게."]]},
	"energy": {"who": "turtle", "lines": [
		["otter:awkward", "후아... 조금 힘드네요."],
		["turtle", "그렇지? 일을 하면 기운이 빠지는 법이라네. 왼쪽 위 노란 번개가 자네 기운일세."],
		["otter:surprised", "번개가 줄었어요! 어떻게 다시 채워요?"],
		["turtle", "가만히 쉬어도 조금씩 찬다네. 하지만 맛있는 걸 먹으면 훨씬 빨리 차지. 그래서 농부는 요리도 할 줄 알아야 한다네."]]},
	"build": {"who": "turtle", "lines": [
		["turtle", "그런데 자네, 요리는 해 봤나?", [
			["조개는 까 봤어요", [["otter:awkward", "바다에선... 조개를 배에 올려놓고 돌로 깨 먹은 게 다예요."],
					["turtle:happy", "허허, 그건 요리가 아니라 식사구먼."]]],
			["한 번도요", [["otter:cry", "한 번도 안 해 봤어요. 불도 무서워요."],
					["turtle:happy", "누구나 처음은 있는 법일세. 걱정 말게."]]]]],
		["turtle:happy", "요리를 하려면 먼저 부엌이 있어야겠지. 부엌을 지으면... 아마 냄새를 맡고 누가 찾아올 걸세. 허허."],
		["turtle", "부엌은 상점에서 사서 짓는다네. 상점이 어디 있는지 알려 주지."]]},
	"cook": {"who": "chef", "lines": [
		["chef", "킁킁! 새 부엌 냄새! 여기 부엌 지은 게 누구야?"],
		["otter:surprised", "저, 저요! 누구세요?"],
		["chef", "나는 펠 셰프! 바다를 떠돌며 요리하는 펠리컨이야. 이 부리 주머니엔 냄비랑 국자가 들어 있지."],
		["otter:happy", "저도 바다에서 왔어요! 해달이에요."],
		["chef", "오, 바다 친구! 그럼 내가 요리를 가르쳐 줄게. 해달, 너 요리가 뭔지 알아?", [
			["먹을 걸 만드는 거요", [["otter", "음... 먹을 걸 만드는 거요?"], ["chef", "반만 맞았어!"]]],
			["불로 익히는 거요", [["otter", "불로 익히는 거 아니에요?"], ["chef", "그것도 반만 맞았어!"]]]]],
		["chef", "요리란 재료한테 불이랑 물로 말을 걸어서, 숨은 맛을 꺼내 주는 거야."],
		["chef", "순무도 날로 먹으면 알싸하지만, 구우면 달아져. 똑같은 순무인데 말이야!"],
		["otter:surprised", "순무가 달아진다고요? 못 믿겠어요."],
		["chef", "그럼 직접 해 봐! 할아버지가 준 순무로 부엌에서 '구운 순무'를 만들어. 굽기는 금방이야."]]},
	"eat": {"who": "chef", "lines": [
		["chef", "봐, 노릇노릇하지? 이제 맛을 봐. 요리의 마지막 단계는 먹는 거야!"],
		["otter:happy", "냠... 진짜 달아요! 바다에선 이런 맛 몰랐어요."],
		["chef", "그치? 부엌 창이나 가방에서 요리를 누르면 먹을 수 있어. 금방 되는 요리는 기운을 조금 채워 줘."]]},
	"harvest": {"who": "turtle", "lines": [
		["turtle", "해달이! 밭 좀 보게. 그새 순무가 다 자랐구먼!"],
		["otter:happy", "우와, 진짜 동글동글해요! 제가 키운 거예요!"],
		["turtle:happy", "허허, 첫 수확은 평생 잊지 못한다네. 말풍선을 누르거나, 다 자란 순무 위를 쓱 문질러 거두게."]]},
	"cook_slow": {"who": "chef", "lines": [
		["chef", "순무를 거뒀구나! 이번엔 조금 더 어려운 요리야."],
		["chef", "급하게 한 요리는 기운을 조금 주고, 오래 정성 들인 요리는 기운을 많이 줘. 꼭 사람 마음 같지?"],
		["otter:happy", "그럼 오래 걸리는 걸 해 볼래요!"],
		["chef", "좋아! 순무 2개로 '순무 꼬치'를 만들어 봐. 화덕에 올려 두면 알아서 익으니까 그동안 다른 일 해도 돼."]]},
	"collect": {"who": "chef", "lines": [
		["chef", "꼬치가 익는 동안 기다리는 것도 요리야. 화덕 위에 반짝이가 뜨면 다 된 거야."],
		["otter", "반짝이가 뜨면 꺼내면 되는 거죠?"],
		["chef", "맞아! 부엌을 눌러 꺼내서, 먹어 두면 든든할 거야."]]},
}

# 안내를 다 마쳤을 때
const TUTORIAL_END := [
	["turtle:happy", "허허, 이제 혼자서도 잘하겠구먼!"],
	["chef", "요리도 이제 시작이야. 모르는 건 언제든 부엌에서 나를 불러!"],
	["turtle", "가끔 나한테도 말을 걸어 주게. 이 늙은이는 수다 떠는 게 낙이라네. 부탁할 일도 있을 테고."],
	["otter:happy", "네! 자주 놀러 갈게요!"],
]

# 부엌을 처음 열었을 때 (처음 안내를 건너뛰었거나 옛 저장이면)
const CHEF_HELLO := [
	["chef", "킁킁! 맛있는 냄새를 따라왔더니 여기네. 안녕, 나는 펠 셰프! 떠돌이 펠리컨 요리사야."],
	["otter:happy", "저는 해달이에요. 바다에서 왔어요!"],
	["chef", "오, 바다 친구! 앞으로 이 부엌 옆에 머물게. 요리하다 모르는 거 있으면 불러. 부엌 창 위쪽에서 나랑 이야기할 수 있어."],
]

# 처음 만났을 때 거북 할아버지 인사 (대화)
const TURTLE_HELLO := [
	["turtle", "어서 오게. 자네가 옆집 낡은 집을 샀다는 해달이로구먼. 나는 바로 옆집 사는 거북일세."],
	["otter:awkward", "안녕하세요... 남은 돈을 다 털어서 이 집이랑 땅을 샀어요. 여기서 농사를 지어 보려고요."],
	["turtle", "오래 비어 있던 집이라 잡초가 무성하지. 그래도 흙은 좋다네. 내가 이 동네에서 농사만 팔십 년을 지었으니 믿어도 되네."],
	["otter", "농사는 한 번도 안 해 봤는데... 잘할 수 있을까요?", [
		["조금 무서워요", [["otter:cry", "사실 조금 무서워요. 바다에서도 다 잃었거든요."],
				["turtle", "괜찮네. 조개값은 오르기도 내리기도 하지만, 흙은 정성을 들인 만큼 꼭 돌려준다네."]]],
		["열심히 할게요!", [["otter:happy", "그래도 열심히 해 볼게요!"],
				["turtle:happy", "허허, 그 마음이면 됐네. 흙은 정성을 들인 만큼 꼭 돌려준다네. 서두르지만 말게."]]]]],
	["turtle", "이웃끼리 돕고 살아야지. 처음 일은 내가 옆에서 하나씩 알려 주겠네. 먼저 화면부터 같이 보세!"],
]

# 부탁을 받을 때 해달 대답
const REQUEST_REPLY := ["네, 맡겨 주세요!", "알겠어요, 금방 가져올게요!", "좋아요! 할아버지 부탁이라면요."]
# 부탁을 들어주었을 때
const REQUEST_THANKS := [
	["turtle:happy", "고맙네, 고마워! 역시 믿음직하구먼."],
	["turtle:happy", "허허, 벌써 가져왔나? 자네 덕에 오늘 저녁이 즐겁겠어."],
	["turtle", "이렇게 정성껏 챙겨 주다니. 고맙네, 해달이."],
]
