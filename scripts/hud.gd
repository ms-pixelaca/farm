extends CanvasLayer
## 가로 화면 UI: 왼쪽 위 레벨/에너지/코인, 가운데 위 날짜, 오른쪽 둥근 버튼, 오른쪽 아래 가방.
## 밭을 누르면 뜨는 선택지와 작물 상태 창, 상점 창도 여기서 만들어요.
## 처음 배우기 쉽게 코드로 만들었어요. 나중에 에디터에서 다시 꾸며도 돼요.

const GameData = preload("res://scripts/game_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")
const Iso = preload("res://scripts/iso.gd")
const FONT_PATH := "res://assets/fonts/Jua-Regular.ttf"
const INK := Color(0.29, 0.18, 0.13)

var _date_label: Label
var _weather_icon: TextureRect
var _lab_notice: Button          # 날씨 밑 '연구가 다 되었어요' 알림
var _trial_notice: PanelContainer  # 날씨 밑 '새 체험: 첫 낚시  해 보기 / 나중에' 알림 (2026-12-03 사용자)
var _trial_notice_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _energy_label: Label
var _energy_bar: ProgressBar
var _bag_layer: Control
var _stick: Control      # 왼쪽 아래 조이스틱
var _bag_counts := {}
var _bag_grades := {}     # 작물 칸의 등급별 개수 글자
var _bag_btn: Button
var _coin_row: Control
var _goal_btn: Button
var _last_coins := -1
var _last_energy := -1
var _open_count := 0    # 지금 열린 창 수 (늘어나면 "뽀옹")
var _bag_slots := {}      # 가방 칸: 가진 것만 보여요
var _bag_empty: Label
var _toast: Label
var _toast_time := 0.0
var _coin_label: Label
var _shop_layer: Control
var _kitchen_layer: Control
var _kitchen_rows := {}
var _free_skill := "grill"   # 마음대로 요리에서 고른 기술
var _free_item := ""          # 고른 재료
var _free_box: VBoxContainer  # 마음대로 요리 판 (기술, 재료, 미리 보기)
var _recipe_scroll: Control
var _free_tab := false
var _tab_recipe: Button
var _tab_free: Button
var _cook_skill_tab := "all"  # 레시피 요리에서 고른 기술 탭 ("all" = 전체)
var _cook_tabs_box: HBoxContainer
var _cook_tab_btns := {}
var _cook_ui := {}            # 요리 id -> 줄 하나의 부품들
var _recipe_list: VBoxContainer
var _cook_order_sig := ""
const COOK_TAB_NAMES := {"all": "전체", "grill": "굽기", "boil": "끓이기", "steam": "찌기", "bake": "오븐", "mix": "섞기", "fry": "볶기", "ferment": "발효"}
var _result_layer: Control    # 마음대로 요리 결과 카드
var _result_box: VBoxContainer
var _lab_layer: Control      # 연구소 창
var _lab_box: VBoxContainer
var _lab_cook_tab := false   # 연구소 탭: false 농사, true 요리
var _lab_sel := ""           # 연구소 나무에서 고른 연구
var _lab_pan := {}           # 탭별 나무 위치 (끌어서 옮긴 곳 기억)
var _lab_canvas: Control     # 나무 판 (끌면 움직여요)
var _lab_drag := {}          # 끄는 중 {from, moved}
var _story_skill := ""        # 지금 보여 주는 장면이 요리 기술 장면이면 그 기술
var _market_layer: Control
# 공판장 창 (팔기 / 시세보기 탭)
var _mk_chart_tab := false
var _mk_tab_sell: Button
var _mk_tab_chart: Button
var _mk_sell_page: Control
var _mk_chart_page: Control
var _mk_grid: GridContainer
var _mk_empty: Label
var _mk_detail: VBoxContainer
var _mk_icon: TextureRect
var _mk_name: Label
var _mk_have: Label
var _mk_price: RichTextLabel
var _mk_count: Label
var _mk_total: Label
var _mk_list: VBoxContainer
var _mk_chart: Control
var _mk_chart_head: RichTextLabel
var _mk_chart_info: Label
var _mk_go_sell: Button
var _mk_item := ""        # 팔기 탭에서 고른 품목
var _mk_qty := 1          # 팔 개수
var _mk_chart_item := ""  # 시세보기에서 고른 품목
var _mk_sig := ""         # 목록을 다시 만들지 정하는 표시
var _talk_layer: Control
var _talk_text: Label
var _talk_buttons: HBoxContainer
var _talk_npc := "turtle"     # 지금 대화하는 이웃
var _talk_face: TextureRect
var _talk_name: Label
var _talk_hearts: HeartRow
var _talk_gifts: ScrollContainer
var _talk_gift_box: HFlowContainer
var _guide: Control
var _guide_text: Label
var _guide_done_time := 0.0
var _end_wait := 0.0       # 첫 수확 뒤 마무리 인사까지 기다린 시간 (수확 뱃지와 +XP 를 먼저 보게)
var _story_rest := 0.0     # 대화가 끝난 뒤 이야기 장면을 바로 잇지 않고 쉬는 시간
const END_TALK_DELAY := 2.5
var _place_done: Button      # 놓기 막대의 '다 했어요/그만두기' 버튼
var _place_build: Button     # 놓기 막대의 '여기에 짓기' 버튼 (상점에서 산 건물)
var _guide_ok := ""          # 지금 안내가 "알겠어요" 로 넘기는 단계면 그 id
var _guide_pulse: Control    # 안내 중 반짝이는 화면 버튼
var _guide_skip: Button
var _tutorial_running := false  # 처음 안내가 화면에 나오는 중이었는지 (끝나면 마지막 인사)
var _guide_tip := ""          # 지금 보여 주는 새 기능 안내 id
# 상점 탭 [id, 이름]. 새 탭은 여기에 더하고 _build_shop_window 에 쪽을 채워요
const SHOP_TABS := [["building", "건물"], ["field", "밭"], ["animal", "동물"], ["deco", "꾸미기"]]
var _shop_tab := "building"
var _shop_tab_buttons := {}
var _shop_pages := {}
var _shop_scroll: ScrollContainer
var _shop_rows := {}       # 상점 글자들 (열려 있을 때 매 프레임 갱신)
var _place_bar: Control
var _place_label: Label
var _guide_name: Label     # 안내 상자 이름 (거북 할아버지, 펠 셰프)
var _place_title: Label     # 놓기 막대 큰 글씨 (딸기 심는 중)
var _place_icon: TextureRect
var _menu_layer: Control   # 밭 선택지 / 작물 상태 창
var _menu_anchor: Control  # 칸 위치를 따라다니는 상자
var _menu_tile := Vector2i(-1, -1)
var _menu_scale := 1.0      # 씨앗 동그라미 크기 (화면이 좁으면 줄여요)
var _menu_half_w := 260.0   # 메뉴 폭의 절반 (화면 밖으로 안 나가게)
var _menu_rows := 1         # 씨앗 동그라미 줄 수
var _menu_mode := ""       # "field", "seeds", "crop"
var _status := {}          # 상태 창 글자와 막대
var _seed_pick := ""       # 씨앗 고르기에서 누른 작물 (정보 카드가 떠요)
var _seed_card: Control
var _seed_tab := "now"      # 씨앗 막대 탭: "now"(지금 심기), "spring", "summer", "autumn", "winter"
var _seed_panel: Control
var _seed_scroll: ScrollContainer
var _seed_scroll_x := -1    # 다시 그릴 때 옆으로 넘긴 자리를 지켜요
var _levelup: Control
var _levels_layer: Control   # 레벨 해금표 창
var _home_layer: Control     # 닭장/축사 창
var _home_box: VBoxContainer
var _home_title: Label
var _home_kind := ""
var _home_bld := ""   # 지금 열린 닭장/축사 id ("coop#2" 등)
var _home_refresh := 0.0
var _animal_layer: Control   # 동물 하나 창 (이름, 성별, 성격)
var _an := {}                # 동물 창 글자, 버튼들
var _an_id := -1             # 지금 보는 동물 번호
var _mate_layer: Control     # 짝 고르기 창
var _mate_box: VBoxContainer
var _mate_title: Label
var _mate_id := -1          # 짝 고르기 창의 동물
var _mate_refresh := 0.0
var _release_armed := false  # 떠나보내기를 한 번 눌렀나요 (두 번 눌러야 보내요)
var _edit_bar: PanelContainer   # 꾸미기(건물 옮기기) 막대
var _root: Control              # 모든 UI 의 뿌리. 폰에서 글씨가 작지 않게 이 층 전체를 _ui_scale 배로 키워요
var _fx_layer: CanvasLayer      # 비, 눈, 밤 불빛 (키우지 않아요, UI 뒤)
var _top_layer: CanvasLayer     # 처음 이야기 (키우지 않아요, 맨 앞)
var _ui_scale := 1.0
var _side_buttons := []         # 오른쪽 위 둥근 버튼들 (글씨를 크게 하면 가방과 안 겹치게 줄여요)
var _side_box: VBoxContainer
var _menu_btn: Button              # 오른쪽 '메뉴' 버튼 (도감·설정이 들어 있어요)
var _menu_pop: PanelContainer      # 메뉴를 누르면 펼쳐지는 상자
var _menu_items := []              # 메뉴 상자 안 버튼들 (도감, 설정)
var _menu_dot: Control             # 메뉴 버튼 빨간 점 (도감에 받을 보물 상자가 있으면)
var _main_hud: Control          # 평소 화면 UI (레벨, 에너지, 날짜, 오른쪽 버튼, 가방). 꾸미기 모드에선 숨겨요
var _edit_banner: PanelContainer  # 꾸미기 모드: 화면 위 큰 이름표
var _edit_frame: Panel          # 꾸미기 모드: 화면 가장자리 색 테두리
var _edit_hint: Label
var _edit_flip: Button
var _edit_store: Button
var _edit_path_lay: Button
var _edit_path_remove: Button
var _levels_box: VBoxContainer
var _levels_scroll: ScrollContainer
var _levelup_title: Label
var _levelup_text: Label
var _levelup_news: VBoxContainer  # 새로 열린 작물 / 연구 / 요리
var _title: Control          # 타이틀 화면 (게임을 켜면 맨 먼저)
var _title_logo: Control
var _title_otter: TextureRect
var _title_tap: Label         # '화면을 터치해서 게임 시작' (깜빡깜빡)
var _title_shown_at := 0     # 타이틀이 열린 시각 (열리자마자 실수로 눌리지 않게)
var _title_confirm: Control  # 새 게임 확인 상자 (설정의 '새 게임'에서 열려요)
var _title_on_start := false
var _title_logo_scale := 1.0  # 배경 그림이 있으면 로고를 조금 작게 (그림 속 인물을 가리지 않게)
var _settings_story_btns: Array = []  # 설정의 '다시 보기' 버튼들 (타이틀에서는 숨겨요)
var _intro: Control
var _intro_text: Label
var _intro_hint: Label
var _intro_page := 0
var _intro_type: Tween
var _intro_stage: Control
var _fest_btn: Button        # 축제 중일 때만 보이는 왼쪽 버튼
var _fest_dot: Control
var _fest_layer: Control
var _fest_box: VBoxContainer
var _raccoon_layer: Control
var _raccoon_box: VBoxContainer
var _story: Control          # 이야기 장면 (레벨이 되면 한 번 나와요)
var _story_title: Label
var _story_face: TextureRect
var _story_name: Label
var _story_text: Label
var _story_button: Button
var _story_page := 0
var _story_lines: Array = []
var _guide_face: TextureRect
var _guide_fit_text := ""    # 안내 상자 크기를 마지막으로 맞춘 글
var _guide_fit_vp := Vector2.ZERO
var _story_cb := Callable()    # 대화(play_talk)가 끝나면 부를 함수
var _story_choices: HBoxContainer  # 해달 대답 고르기 버튼들
var _reset_key_time := -10000
var _settings_layer: Control # 설정 창 (소리 켜고 끄기)
var _speed_btns: Array = []  # 설정의 테스트용 배속 버튼들
var _size_btns: Array = []   # 설정의 글씨 크기 버튼들
var _music_btn: Button
var _sfx_btn: Button
var _daily_layer: Control    # 하루 할 일 + 출석 창
var _daily_box: VBoxContainer
var _daily_dot: Control      # 받을 보상이 있으면 버튼에 빨간 점
var _tour_layer: Control     # 화면 안내 (거북 할아버지가 버튼을 하나씩 짚어 줘요)
var _tour_dim: TourDim
var _tour_box: PanelContainer
var _tour_text: Label
var _tour_count: Label
var _tour_next: Button
var _tour_skip: Button
var _tour_steps: Array = []   # 이번에 보여 줄 단계 (찾을 수 없는 버튼은 빼고)
var _tour_page := 0
var _tour_kind := ""         # "open" 첫 안내, "replay" 설정에서 다시 보기, "context" 필요할 때 나오는 안내
var _tour_vars := {}         # 상황 안내 글에 넣을 말 ({fields}, {building}, {weather})
var _built_wait := 0.0       # 건물을 지은 뒤 조금 있다가 꾸미기 안내
var _tour_rest := 0.0        # 상황 안내가 끝난 뒤 다음 안내까지 쉬는 시간 (줄줄이 나오지 않게)
var _fishing: Control        # 연못 낚시 창 (scripts/fishing.gd)
var _book_layer: Control     # 도감 창
var _book_tab := "crop"
var _book_sel := ""           # 도감에서 고른 칸
var _book_tab_btns := {}
var _book_grid: GridContainer
var _book_scroll: ScrollContainer
var _book_detail: VBoxContainer
var _book_reward: HBoxContainer
var _book_head: Label
var _book_foot: Label
var _book_dot: Control        # 도감 버튼 빨간 점 (받을 보물 상자)
var _book_banner: PanelContainer  # "도감에 새로 등록!" 알림
var _book_banner_t := 0.0
var _book_queue: Array = []   # 한꺼번에 여러 개 등록되면 차례로 보여 줘요
var _tour_targets := {}       # 이름 -> 강조할 Control

const INTRO_SCENES := [  # 프롤로그 《해달의 첫 밭》. 사진 n 장 = assets/art/intro/intro_n.png, "photo": 0 이면 사진은 그대로 두고 글만
	{"photo": 1, "text": "바닷속 평범한 직장인 해달이.\n여자친구 해순이와의 미래를 꿈꾸며 열심히 살았어요.", "sfx": "page"},
	{"photo": 2, "text": "그런데 해순이가 돈 많고 멋진 상어에게 떠나 버렸어요.\n\"두고 봐. 반드시 부자가 될 거야!\"", "sfx": "nope"},
	{"photo": 3, "text": "그날부터 해달이는 퇴근 후 매일 투자 공부를 했어요.\n경제 뉴스, 차트 분석... 부자가 될 날을 꿈꾸며.", "sfx": "page"},
	{"photo": 4, "text": "어느 날부터 조개 가격이 무섭게 오르기 시작했어요.\n\"이번이 인생을 바꿀 마지막 기회야!\"", "sfx": "chime"},
	{"photo": 5, "text": "해달이는 전 재산에 대출까지 받아 조개를 사들였어요.\n부자가 된 모습을 상상하며 무척 행복했지요.", "sfx": "coin"},
	{"photo": 6, "text": "하지만 조개 가격은 끝없이 떨어졌어요.\n남은 건 평생 갚아야 할 빚뿐이었어요.", "sfx": "nope", "fx": "crash"},
	{"photo": 7, "text": "소문은 바닷속에 퍼졌고, 해달이는 회사도 그만뒀어요.\n여자친구도, 돈도, 직장도 모두 잃었어요.", "sfx": "page"},
	{"photo": 8, "text": "그러던 어느 날 들려온 소식. \"육지에서 농사로 큰돈을 번 동물들이 있대!\"\n더 잃을 것도 없던 해달이는 육지로 떠났어요.", "sfx": "water"},
	{"photo": 10, "text": "해달이는 남은 돈을 영끌해서\n시골의 낡은 집 하나와 땅 몇 평을 얻었어요.", "sfx": "coin"},  # intro_10.png 이 없으면 앞 사진을 그대로 둬요
	{"photo": 9, "text": "옆집에는 농사 고수 거북 할아버지가 살고 있었어요.\n\"농사는 정성을 들인 만큼 반드시 결실을 맺는 법이지.\"", "sfx": "levelup", "now": true},
	{"photo": 0, "text": "과연 해달이는 최고의 농장주가 되어\n바다로 다시 돌아갈 수 있을까요?", "sfx": "chime"},
]


func _ready() -> void:
	# UI 크기: 이 CanvasLayer 를 통째로 키우고, 뿌리 Control 은 (화면 크기 / 배율) 로 맞춰요.
	# 그래서 안쪽 UI 는 지금까지처럼 1280x720 기준 숫자로 만들면 돼요.
	layer = 2
	# 목록(스크롤) 안의 버튼 위에서 손가락으로 끌어도 목록이 밀리게 해요
	get_tree().node_added.connect(func(n): _scroll_fix.call_deferred(n))
	# 실제 게임으로 켰을 때만 타이틀 화면 (시험용 스크린샷 장면에서는 바로 농장)
	_title_on_start = get_tree().current_scene == get_parent()
	var root := Control.new()
	_root = root
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 빈 곳 터치는 농장으로 전달
	root.theme = _make_theme()
	add_child(root)

	# 비, 눈 효과 (모든 UI 보다 뒤). 화면 그대로의 크기라서 따로 키우지 않는 층에 둬요
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 1
	add_child(_fx_layer)
	var weather := Control.new()
	weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather.set_script(load("res://scripts/weather_fx.gd"))
	_fx_layer.add_child(weather)
	weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top_layer = CanvasLayer.new()
	_top_layer.layer = 3
	add_child(_top_layer)

	# 평소 화면 UI 는 모두 이 안에 넣어요 (꾸미기 모드에서 한 번에 숨기려고)
	_main_hud = Control.new()
	_main_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_main_hud)
	_main_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ----- 왼쪽 위: 레벨, 에너지 -----
	var stats := VBoxContainer.new()
	stats.position = Vector2(16, 14)
	stats.add_theme_constant_override("separation", 6)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_hud.add_child(stats)
	var lv := _stat_row(stats, "res://assets/art/icon_level.png", Color("#5fb4f5"))
	_level_label = lv[0]
	_xp_bar = lv[1]
	_tour_targets["level"] = _xp_bar.get_parent()
	# 레벨 막대를 누르면 해금표 창
	var lv_btn := Button.new()
	lv_btn.flat = true
	lv_btn.position = Vector2(16, 14)
	lv_btn.size = Vector2(300, 56)
	lv_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	lv_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	lv_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	lv_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	lv_btn.pressed.connect(func():
		Sfx.play("click")
		_open_levels())
	_main_hud.add_child(lv_btn)
	var en := _stat_row(stats, "res://assets/art/icon_energy.png", Color("#ffc93c"))
	_energy_label = en[0]
	_energy_bar = en[1]
	_tour_targets["energy"] = _energy_bar.get_parent()
	var coin_row := HBoxContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_theme_constant_override("separation", 6)
	stats.add_child(coin_row)
	var coin_icon := TextureRect.new()
	coin_icon.texture = load("res://assets/art/icon_coin.png")
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.custom_minimum_size = Vector2(52, 52)
	coin_row.add_child(coin_icon)
	_coin_label = Label.new()
	_coin_label.add_theme_font_size_override("font_size", 26)
	coin_row.add_child(_coin_label)
	_coin_row = coin_row
	_tour_targets["coin"] = coin_row

	# ----- 왼쪽: 지금 목표 (이야기 목표와 진행). 누르면 할 일 창 -----
	_goal_btn = Button.new()
	_goal_btn.focus_mode = Control.FOCUS_NONE
	_goal_btn.position = Vector2(16, 196)
	_goal_btn.custom_minimum_size = Vector2(0, 50)
	_goal_btn.icon = load("res://assets/art/icon_quest.png")
	_goal_btn.expand_icon = false
	_goal_btn.add_theme_constant_override("icon_max_width", 36)
	_goal_btn.add_theme_font_size_override("font_size", 20)
	_goal_btn.add_theme_color_override("font_color", INK)
	_goal_btn.add_theme_color_override("font_hover_color", INK)
	_goal_btn.add_theme_color_override("font_pressed_color", INK)
	_goal_btn.add_theme_constant_override("outline_size", 0)
	var gsb := _round_style(Color(1.0, 0.96, 0.86, 0.92), Color("#c49a68"), 3, 25)
	gsb.content_margin_left = 10
	gsb.content_margin_right = 16
	for st in ["normal", "hover", "pressed"]:
		_goal_btn.add_theme_stylebox_override(st, gsb)
	_goal_btn.pressed.connect(func():
		Sfx.play("click")
		_open_daily())
	_main_hud.add_child(_goal_btn)
	_goal_btn.visible = false

	# ----- 왼쪽: 축제 버튼 (축제 중일 때만) -----
	_fest_btn = Button.new()
	_fest_btn.focus_mode = Control.FOCUS_NONE
	_fest_btn.position = Vector2(16, 256)
	_fest_btn.custom_minimum_size = Vector2(0, 52)
	_fest_btn.add_theme_font_size_override("font_size", 22)
	var fsb := _round_style(Color("#ff9ab8"), Color.WHITE, 4, 26)
	fsb.content_margin_left = 18
	fsb.content_margin_right = 18
	for st in ["normal", "hover", "pressed"]:
		_fest_btn.add_theme_stylebox_override(st, fsb)
	_fest_btn.pressed.connect(func():
		Sfx.play("click")
		_open_festival())
	_main_hud.add_child(_fest_btn)
	_fest_dot = Panel.new()
	_fest_dot.add_theme_stylebox_override("panel", _round_style(Color("#ff4a3a"), Color.WHITE, 3, 13))
	_fest_dot.size = Vector2(26, 26)
	_fest_dot.position = Vector2(-8, -8)
	_fest_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fest_btn.add_child(_fest_dot)
	_fest_btn.visible = false

	# ----- 가운데 위: 날짜 -----
	var date_pill := _pill(_main_hud, Color(1, 1, 1, 0.9))
	date_pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	date_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	date_pill.position.y = 14
	_tour_targets["date"] = date_pill
	var date_row := HBoxContainer.new()
	date_row.add_theme_constant_override("separation", 6)
	date_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	date_pill.add_child(date_row)
	_weather_icon = TextureRect.new()
	_weather_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weather_icon.custom_minimum_size = Vector2(36, 36)
	date_row.add_child(_weather_icon)
	_date_label = Label.new()
	_date_label.add_theme_color_override("font_color", INK)
	_date_label.add_theme_constant_override("outline_size", 0)
	date_row.add_child(_date_label)

	# ----- 날씨 밑: 연구 완료 알림 (누르면 연구소로) -----
	_lab_notice = Button.new()
	_lab_notice.focus_mode = Control.FOCUS_NONE
	_lab_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_lab_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lab_notice.position.y = 72
	_lab_notice.custom_minimum_size = Vector2(0, 50)
	_lab_notice.add_theme_font_size_override("font_size", 24)
	_lab_notice.add_theme_color_override("font_color", INK)
	_lab_notice.add_theme_color_override("font_hover_color", INK)
	_lab_notice.add_theme_color_override("font_pressed_color", INK)
	_lab_notice.add_theme_constant_override("icon_max_width", 40)
	_lab_notice.add_theme_constant_override("outline_size", 0)
	_lab_notice.add_theme_constant_override("h_separation", 10)
	_lab_notice.icon = _story_face_texture("owl")
	var lnb := _round_style(Color("#fff3c4"), Color("#ffb52e"), 3, 25)
	lnb.content_margin_left = 14
	lnb.content_margin_right = 20
	for st in ["normal", "hover", "pressed"]:
		_lab_notice.add_theme_stylebox_override(st, lnb)
	_lab_notice.pressed.connect(func():
		Sfx.play("click")
		_close_tile_menu()
		_open_lab())
	_main_hud.add_child(_lab_notice)
	_lab_notice.visible = false

	# ----- 날씨 밑: 새 체험 퀘스트 알림 (메인 이야기 중에도 작게 알려 줘요) -----
	_trial_notice = PanelContainer.new()
	var tnb := _round_style(Color("#eaf6dc"), Color("#7cc650"), 3, 25)
	tnb.content_margin_left = 12
	tnb.content_margin_right = 10
	tnb.content_margin_top = 4
	tnb.content_margin_bottom = 4
	_trial_notice.add_theme_stylebox_override("panel", tnb)
	_trial_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_trial_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_trial_notice.position.y = 72
	var tnr := HBoxContainer.new()
	tnr.add_theme_constant_override("separation", 10)
	_trial_notice.add_child(tnr)
	var tnf := TextureRect.new()
	tnf.texture = _story_face_texture("turtle")
	tnf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tnf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tnf.custom_minimum_size = Vector2(44, 44)
	tnr.add_child(tnf)
	_trial_notice_label = _ink_label("", 22)
	_trial_notice_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tnr.add_child(_trial_notice_label)
	var tn_go := _shop_button("해 보기")
	tn_go.custom_minimum_size = Vector2(96, 44)
	tn_go.pressed.connect(func():
		var id := GameState.trial_new()
		_close_tile_menu()
		GameState.trial_go(id))
	tnr.add_child(tn_go)
	var tn_later := _shop_button("나중에")
	tn_later.custom_minimum_size = Vector2(90, 44)
	var tlst := _round_style(Color("#e8d4b0"), Color.WHITE, 3, 26)
	tn_later.add_theme_stylebox_override("normal", tlst)
	tn_later.add_theme_stylebox_override("hover", tlst)
	tn_later.add_theme_color_override("font_color", INK)
	tn_later.add_theme_color_override("font_hover_color", INK)
	tn_later.add_theme_color_override("font_pressed_color", INK)
	tn_later.add_theme_constant_override("outline_size", 0)
	tn_later.pressed.connect(func():
		GameState.trial_later(GameState.trial_new())
		show_message("'할 일'에 남겨 뒀어요. 언제든 해 봐요"))
	tnr.add_child(tn_later)
	_main_hud.add_child(_trial_notice)
	_trial_notice.visible = false

	# ----- 알림 메시지 -----
	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-400, 76)
	_toast.size = Vector2(800, 50)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 28)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.z_index = 100  # 창(짝 고르기, 닭장 등)이 열려 있어도 알림 글이 맨 위에 보이게
	root.add_child(_toast)

	# ----- 오른쪽: 둥근 버튼들 -----
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_hud.add_child(side)
	var shop := _round_button(side, "res://assets/art/icon_shop.png", "상점")
	shop.pressed.connect(func(): _set_shop_open(true))
	var edit := _round_button(side, "res://assets/art/icon_move.png", "꾸미기")
	edit.pressed.connect(func():
		_close_tile_menu()
		GameState.placing_field = false
		GameState.edit_mode = not GameState.edit_mode
		GameState.tip_mark("edit")
		if GameState.tutorial_over:
			GameState.tours_seen["edit"] = true  # 이미 써 봤으면 안내는 안 해도 돼요
		GameState.placing_deco = ""
		GameState.placing_building = ""
		GameState.path_mode = ""
		GameState.moving_deco = Vector2i(-1, -1)
		GameState.moving_building = "")
	var daily := _round_button(side, "res://assets/art/icon_quest.png", "할 일")
	daily.pressed.connect(_open_daily)
	_daily_dot = Panel.new()
	_daily_dot.add_theme_stylebox_override("panel", _round_style(Color("#ff4a3a"), Color.WHITE, 3, 13))
	_daily_dot.size = Vector2(22, 22)
	_daily_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	daily.add_child(_daily_dot)
	# 도감·설정은 '메뉴' 하나로 묶었어요 (2026-12-10 사용자: 오른쪽 버튼이 화면을 많이 가려요)
	var menu_btn := _round_button(side, "res://assets/art/icon_menu.png", "메뉴")
	_menu_btn = menu_btn
	menu_btn.pressed.connect(func(): _set_menu_open(not _menu_pop.visible))
	_menu_dot = Panel.new()
	_menu_dot.add_theme_stylebox_override("panel", _round_style(Color("#ff4a3a"), Color.WHITE, 3, 11))
	_menu_dot.size = Vector2(22, 22)
	_menu_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_btn.add_child(_menu_dot)
	_menu_dot.visible = false
	# 메뉴를 누르면 왼쪽으로 펼쳐지는 작은 상자: 도감, 설정
	_menu_pop = PanelContainer.new()
	var msb := _round_style(Color(1.0, 0.96, 0.86, 0.95), Color("#7a4c30"), 3, 22)
	msb.set_content_margin_all(6)
	_menu_pop.add_theme_stylebox_override("panel", msb)
	_main_hud.add_child(_menu_pop)
	_menu_pop.visible = false
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 4)
	_menu_pop.add_child(mrow)
	var book_btn := _round_button(mrow, "res://assets/art/icon_book.png", "도감")
	book_btn.pressed.connect(func():
		_set_menu_open(false)
		_open_book())
	_book_dot = Panel.new()
	_book_dot.add_theme_stylebox_override("panel", _round_style(Color("#ff4a3a"), Color.WHITE, 3, 11))
	_book_dot.size = Vector2(22, 22)
	_book_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book_btn.add_child(_book_dot)
	_book_dot.visible = false
	var settings := _round_button(mrow, "res://assets/art/icon_settings.png", "설정")
	settings.pressed.connect(func():
		_set_menu_open(false)
		_open_settings())
	_menu_items = [book_btn, settings]
	_side_buttons = [shop, edit, daily, menu_btn]
	_side_box = side
	_tour_targets["shop"] = shop
	_tour_targets["edit"] = edit
	_tour_targets["daily"] = daily
	_tour_targets["book"] = book_btn
	_tour_targets["settings"] = settings
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.grow_vertical = Control.GROW_DIRECTION_BOTH
	# 위쪽 오른쪽부터 쌓아요 (UI 를 키워도 아래 가방 버튼과 겹치지 않게)
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)

	# ----- 오른쪽 아래: 가방 버튼 -----
	var bag_btn := _round_button(_main_hud, "res://assets/art/icon_bag.png", "가방")
	_bag_btn = bag_btn
	_tour_targets["bag"] = bag_btn
	bag_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bag_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bag_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	bag_btn.pressed.connect(func(): _set_bag_open(not _bag_layer.visible))

	# ----- 왼쪽 아래: 가상 조이스틱 (밀어서 걷기). 눌러서 걷기도 그대로 돼요 -----
	_stick = Control.new()
	_stick.set_script(load("res://scripts/joystick.gd"))
	_stick.player = get_node_or_null("../Player")
	_stick.add_to_group("tour_joystick")  # 화면 안내에서 조이스틱을 반짝 강조해요
	root.add_child(_stick)

	_build_bag_window(root)
	_build_shop_window(root)
	_build_kitchen_window(root)
	_build_market_window(root)
	_build_levels_window(root)
	_build_book_window(root)
	_build_daily_window(root)
	_build_settings_window(root)
	_build_festival_window(root)
	_build_result_window(root)
	_build_lab_window(root)
	_build_raccoon_window(root)
	_build_talk_window(root)
	_fishing = Control.new()
	_fishing.set_script(load("res://scripts/fishing.gd"))
	root.add_child(_fishing)
	_fishing.setup(self)
	_build_guide(root)
	GameState.open_place.connect(func(kind):
		_close_tile_menu()
		Sfx.play("click")
		if kind == "kitchen":
			if not GameState.chef_met and GameState.tutorial_over:
				# 처음 안내를 건너뛰었거나 옛 저장: 부엌을 처음 열면 펠 셰프가 인사해요
				play_talk(NpcData.CHEF_HELLO, "", func():
					GameState.chef_met = true
					GameState.save_game()
					_kitchen_layer.visible = true)
			else:
				_kitchen_layer.visible = true
		elif kind == "turtle":
			_open_turtle()
		elif kind in ["coop", "barn"]:
			_open_home(kind)
		elif kind == "raccoon":
			_open_raccoon()
		elif kind in ["chef", "beaver", "squirrel"]:
			open_npc(kind)
		elif kind == "lab":
			_open_lab()
		elif kind == "fish":
			_fishing.open()
		else:
			_open_market())
	_build_place_bar(root)
	_build_edit_bar(root)
	_build_home_window(root)
	_build_animal_window(root)
	_build_mate_window(root)
	GameState.animal_born.connect(_on_animal_born)
	GameState.open_animal.connect(func(id):
		_close_tile_menu()
		Sfx.play("click")
		_open_animal(id))
	_build_tile_menu(root)
	GameState.open_tile_menu.connect(_open_tile_menu)

	_build_levelup(root)
	_build_story(root)
	_build_intro(root)
	# 처음 이야기는 사진이 커서 키우지 않는 맨 앞 층으로 옮겨요
	_intro.theme = root.theme
	_intro.reparent(_top_layer, false)
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_tour(root)
	_build_title(root)
	_ui_scale = Sfx.ui_scale()
	_apply_ui_scale()
	get_viewport().size_changed.connect(_apply_ui_scale)
	GameState.leveled_up.connect(_on_leveled_up)
	GameState.item_gained.connect(_on_item_gained)
	GameState.message.connect(show_message)
	GameState.day_changed.connect(_on_day_changed)
	if GameState.tutorial_over:
		show_message("밭을 누르면 할 일을 고를 수 있어요")


func _input(event: InputEvent) -> void:
	# 메뉴 상자가 열린 채 다른 곳을 누르면 닫아요 (누른 것은 그대로 전해져요)
	if _menu_pop != null and _menu_pop.visible and event is InputEventMouseButton and event.pressed and not _tour_layer.visible:
		var p := _to_ui(event.position)
		if not _menu_pop.get_global_rect().has_point(p) and not _menu_btn.get_global_rect().has_point(p):
			_menu_pop.visible = false


func _process(delta: float) -> void:
	# 화면에 맞는 배경 음악 (곡 파일이 있을 때만 바뀌어요)
	Sfx.scene_music = "prologue" if _intro.visible else "title" if _title.visible else "festival" if _fest_layer.visible else ""
	var d := GameState.date_info()
	var w := GameState.current_weather()
	if _weather_icon.get_meta("w", "") != w:
		_weather_icon.set_meta("w", w)
		_weather_icon.texture = load("res://assets/art/weather_%s.png" % w)
	_date_label.text = "%d년차 · %s · %d월 %d일 · %s %d°C" % [d.farm_year, GameData.SEASON_NAMES[d.season], d.month, d.day,
			GameData.WEATHER_NAMES[GameState.current_weather()], GameState.temperature()]
	if GameState.is_monsoon():
		_date_label.text += " · 장마"
	_date_label.text += " · 내일 %s" % GameData.WEATHER_NAMES[GameState.weather_of_day(GameState.day_index() + 1)]  # 예보: 물 줄까, 비 기다릴까
	if GameState.time_scale > 1.0 and GameData.DEV_SPEED_ENABLED:
		_date_label.text += " · %d배속" % int(GameState.time_scale)

	_update_lab_notice()

	var xpp := GameState.xp_progress()
	if xpp.y == 0:
		_level_label.text = "Lv.%d  MAX" % GameState.level
		_xp_bar.value = 1.0
	else:
		_level_label.text = "Lv.%d   %d/%d" % [GameState.level, xpp.x, xpp.y]
		_xp_bar.value = xpp.x / xpp.y

	var max_e := GameState.max_energy()
	_energy_label.text = "%d/%d" % [GameState.energy, max_e]
	_energy_bar.value = float(GameState.energy) / max_e
	_energy_label.modulate = Color("#ffe066") if GameState.energy > max_e else Color.WHITE  # 음식으로 넘치게 채우면 글씨가 노랗게

	if _bag_layer.visible:
		_update_bag()

	_coin_label.text = "%d" % GameState.coins
	if _last_coins >= 0 and GameState.coins > _last_coins:
		_bounce(_coin_row)
	_last_coins = GameState.coins
	if _last_energy >= 0 and GameState.energy > _last_energy + 1:
		_bounce(_energy_bar)  # 요리를 먹으면 통통 (1씩 차는 건 빼고)
	_last_energy = GameState.energy
	_update_goal()
	_check_window_pop()
	if _shop_layer.visible or _market_layer.visible:
		_update_shop()
	if _kitchen_layer.visible:
		_update_kitchen()
	_edit_bar.visible = GameState.edit_mode
	_edit_banner.visible = GameState.edit_mode
	_edit_frame.visible = GameState.edit_mode
	_main_hud.visible = not GameState.edit_mode and not _title.visible
	if _edit_bar.visible:
		# 테두리와 이름표가 천천히 숨 쉬듯 반짝
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		_edit_frame.modulate.a = 0.65 + 0.35 * pulse
		_edit_banner.scale = Vector2.ONE * (1.0 + 0.02 * pulse)
		_edit_banner.pivot_offset = _edit_banner.size * 0.5
		var mb := GameState.moving_building
		var md := GameState.moving_deco
		if GameState.path_mode == "lay":
			_edit_hint.text = "흙길 깔기 · 풀밭을 누르거나 쭉 끌어요 (1칸 %d 코인, 가진 코인 %d)" % [GameData.PATH_PRICE, GameState.coins]
		elif GameState.path_mode == "remove":
			_edit_hint.text = "길 없애기 · 길을 누르거나 쭉 끌면 풀밭이 돼요"
		elif mb != "":
			_edit_hint.text = "%s 고름 · 끌어서 옮기거나 방향을 바꿔요" % GameData.bname(mb)
		elif md.x >= 0 and GameState.is_deco(GameState.get_tile(md)):
			_edit_hint.text = "%s 고름 · 끌어서 옮기거나 가방에 넣어요" % GameData.item_name(GameState.tiles[md].obstacle)
		else:
			_edit_hint.text = "반짝이는 건물이나 장식을 끌어서 옮겨요"
		_edit_flip.visible = mb != ""
		_edit_path_lay.text = "✓ 길 깔기" if GameState.path_mode == "lay" else "길 깔기"
		_edit_path_remove.text = "✓ 길 없애기" if GameState.path_mode == "remove" else "길 없애기"
		_edit_path_lay.modulate = Color(1.25, 1.15, 0.7) if GameState.path_mode == "lay" else Color.WHITE
		_edit_path_remove.modulate = Color(1.25, 1.15, 0.7) if GameState.path_mode == "remove" else Color.WHITE
		_edit_store.visible = mb == "" and md.x >= 0 and GameState.is_deco(GameState.get_tile(md))
	else:
		GameState.path_mode = ""
	if _home_layer.visible:
		_home_refresh -= delta
		if _home_refresh <= 0.0:
			_fill_home()
	if _animal_layer.visible:
		_update_animal()
	if _mate_layer.visible:
		_mate_refresh -= delta
		if _mate_refresh <= 0.0:
			_mate_refresh = 0.25
			_refresh_mate_rows()  # 남은 시간이 흘러가게 글자만 바꿔요 (누르는 중인 버튼은 그대로)
	if GameState.edit_mode or GameState.placing_field or GameState.placing_deco != "" or GameState.placing_building != "":
		GameState.brush = ""
	_place_bar.visible = GameState.placing_field or GameState.placing_deco != "" or GameState.brush != "" or GameState.placing_building != ""
	_place_done.text = "그만두기" if GameState.placing_building != "" else "다 했어요"
	_place_build.visible = GameState.placing_building != ""
	if GameState.placing_building != "":
		var ok := GameState.can_place_building(GameState.placing_at)
		_place_build.disabled = not ok
		_place_title.text = "%s 짓는 중" % GameData.bname(GameState.placing_building)
		_place_label.text = "끌어서 자리를 골라요 (%d 코인)" % GameData.BUILDING_INFO[GameData.bkind(GameState.placing_building)].price \
				if ok else (GameState.building_block_reason(GameState.placing_at) if GameState.building_block_reason(GameState.placing_at) != "" else "여기엔 못 지어요. 빈 풀밭 2x2칸으로 끌어 주세요")
	elif GameState.brush != "":
		_place_title.text = "%s 중" % GameState.brush_name(GameState.brush)
		_place_label.text = "다른 밭을 누르거나 쭉 끌어요"
	elif GameState.placing_deco != "":
		_place_title.text = "%s 놓는 중" % GameData.item_name(GameState.placing_deco)
		_place_label.text = "끌거나 눌러서 놓아요 (남은 %d개)" % GameState.inventory.get(GameState.placing_deco, 0)
	elif _place_bar.visible:
		_place_title.text = "밭 놓는 중"
		_place_label.text = "풀밭을 누르거나 쭉 끌어요 (더 놓을 수 있는 밭 %d칸)" % GameState.fields_left()
	if _place_bar.visible:
		var ip := _place_icon_path()
		if _place_icon.get_meta("path", "") != ip:
			_place_icon.set_meta("path", ip)
			_place_icon.texture = load(ip)
	_update_tile_menu()
	_update_guide(delta)
	_update_stick()
	_update_guide_lift()
	_fit_windows()
	_update_title()
	var turtle = get_node_or_null("../Turtle")
	if turtle != null:
		# 처음 안내, 화면 설명, 이야기 중에는 거북 할아버지가 집 문 옆에 가만히 서 있어요
		turtle.hold = not GameState.tutorial_over or _tour_layer.visible or _intro.visible or _title.visible or _story.visible
	if _tour_layer.visible:
		_place_tour()
	_maybe_show_story()
	_update_festival()
	if _lab_layer.visible and _lab_sig() != _lab_layer.get_meta("sig", ""):
		_fill_lab()
	if _raccoon_layer.visible:
		if not GameState.raccoon_here():
			_raccoon_layer.visible = false
			show_message("너구리 상인이 떠났어요. 또 올게요!")
		elif _raccoon_sig() != _raccoon_layer.get_meta("sig", ""):
			_fill_raccoon()
	_daily_dot.visible = GameState.daily_alert()
	_book_dot.visible = GameState.book_alert()
	_menu_dot.visible = _book_dot.visible and not _menu_pop.visible
	_update_book_banner(delta)
	if _daily_layer.visible and _daily_sig() != _daily_layer.get_meta("sig", ""):
		_fill_daily()  # 진행이 바뀌었을 때만 다시 그려요


	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clamp(_toast_time, 0.0, 1.0)


func _build_bag_window(root: Control) -> void:
	## 가방(인벤토리) 창. 뒤쪽 어두운 곳을 누르거나 X 를 누르면 닫혀요.
	_bag_layer = Control.new()
	root.add_child(_bag_layer)
	_bag_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bag_layer.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	_bag_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_set_bag_open(false))

	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(24)
	win.add_theme_stylebox_override("panel", sb)
	_bag_layer.add_child(win)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	win.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "가방"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(56, 56)
	var cs := _round_style(Color("#ff7a6a"), Color.WHITE, 4, 28)
	for st in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(st, cs)
	close.pressed.connect(func(): _set_bag_open(false))
	head.add_child(close)

	# 물건이 많아서 8칸씩, 위아래로 밀어서 봐요
	var bag_scroll := ScrollContainer.new()
	bag_scroll.custom_minimum_size = Vector2(8 * 106, 430)
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(bag_scroll)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	bag_scroll.add_child(grid)
	# 작물, 밭, 비료, 장식, 요리 (칸 수는 8의 배수로 맞춰요)
	var bag_items: Array = GameData.CROP_ORDER + GameData.PRODUCT_ORDER + ["field", "fertilizer"] + GameData.all_decos() + GameData.RECIPE_ORDER
	for i in bag_items.size():
		var slot := PanelContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_PASS  # 칸 위에서 끌어도 목록이 밀려요
		slot.custom_minimum_size = Vector2(96, 96)
		slot.add_theme_stylebox_override("panel", _round_style(Color("#f3dfb8"), Color("#c49a68"), 3, 18))
		grid.add_child(slot)
		if i < bag_items.size():
			var id: String = bag_items[i]
			var icon := TextureRect.new()
			icon.texture = load("res://assets/art/%s.png" % (id if GameData.DECOS.has(id) else "item_" + id))
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			slot.add_child(icon)
			var count := Label.new()
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			slot.add_child(count)
			_bag_counts[id] = count
			_bag_slots[id] = slot
			if GameData.CROPS.has(id):
				var gl := Label.new()  # 등급별 개수 (상/중/하)
				gl.add_theme_font_size_override("font_size", 14)
				gl.add_theme_color_override("font_color", INK)
				gl.add_theme_constant_override("outline_size", 0)
				var gsb := _round_style(Color(1, 1, 1, 0.9), Color("#c49a68"), 1, 8)
				gsb.content_margin_left = 4
				gsb.content_margin_right = 4
				gl.add_theme_stylebox_override("normal", gsb)
				gl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				gl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(gl)
				_bag_grades[id] = gl
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if id == "field":
				# 가방 속 밭을 누르면 놓기 시작
				_on_slot_tap(slot, func():
					if GameState.start_placing_field():
						_set_bag_open(false))
			elif GameData.DECOS.has(id):
				# 가방 속 장식을 누르면 놓기 시작
				_on_slot_tap(slot, func():
					if GameState.start_placing_deco(id):
						_set_bag_open(false))
			elif GameData.RECIPES.has(id):
				# 가방 속 요리를 누르면 먹어요
				_on_slot_tap(slot, func(): GameState.eat(id))
	_bag_empty = Label.new()
	_bag_empty.text = "가방이 비었어요. 수확하거나 상점에서 사 보세요"
	_bag_empty.add_theme_font_size_override("font_size", 24)
	_bag_empty.add_theme_color_override("font_color", INK)
	_bag_empty.add_theme_constant_override("outline_size", 0)
	_bag_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_bag_empty)
	box.move_child(_bag_empty, bag_scroll.get_index())
	var hint := Label.new()
	hint.text = "밭이나 장식을 누르면 꺼내서 놓아요. 요리를 누르면 먹어요. 작물 왼쪽 위는 등급(상/중/하)별 개수, 요리·부탁엔 하부터 써요"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", INK)
	hint.add_theme_constant_override("outline_size", 0)
	box.add_child(hint)

	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BOTH
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _update_bag() -> void:
	## 가진 것만 보여요 (0개는 숨겨요)
	var any := false
	for id in _bag_counts:
		var n: int = GameState.inventory.get(id, 0)
		_bag_counts[id].text = "x%d" % n
		_bag_slots[id].visible = n > 0
		if _bag_grades.has(id) and n > 0:
			var g: Array = GameState.grade_counts(id)
			var lines := []
			for k in [2, 1, 0]:
				if g[k] > 0:
					lines.append("%s%d" % [GameData.GRADE_NAMES[k], g[k]])
			if int(GameState.giants.get(id, 0)) > 0:
				lines.push_front("거대%d" % int(GameState.giants[id]))
			_bag_grades[id].text = " ".join(lines)
		any = any or n > 0
	_bag_empty.visible = not any


func _scroll_fix(n: Node) -> void:
	## 스크롤 목록 안에서 터치를 막는 칸(버튼, 카드)은 끌기를 목록으로 넘겨요.
	## 버튼은 끌다가 떼면 눌리지 않아요 (살짝 탭할 때만 눌려요)
	if not is_instance_valid(n) or not (n is Control) or n is ScrollBar or n is ScrollContainer:
		return
	var c := n as Control
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or c.has_meta("keep_stop"):
		return
	var p := c.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p == null:
		return
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	if c is BaseButton:
		var b := c as BaseButton
		b.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					b.set_meta("down", e.global_position)
				else:
					b.remove_meta("down")
			elif e is InputEventMouseMotion and b.has_meta("down"):
				if (b.get_meta("down") as Vector2).distance_to(e.global_position) >= 16.0:
					b.remove_meta("down")
					if not b.disabled:  # 눌림 취소
						b.disabled = true
						b.disabled = false)


func _on_slot_tap(slot: Control, fn: Callable) -> void:
	## 누르고 거의 안 움직이고 떼면 "탭". 끌면 목록만 밀리고 아무 일도 안 해요
	slot.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				slot.set_meta("down", e.global_position)
			elif slot.has_meta("down"):
				var d: Vector2 = slot.get_meta("down")
				slot.remove_meta("down")
				if d.distance_to(e.global_position) < 16.0:
					fn.call()
		elif e is InputEventMouseMotion and slot.has_meta("down"):
			if (slot.get_meta("down") as Vector2).distance_to(e.global_position) >= 16.0:
				slot.remove_meta("down"))


func _build_levelup(root: Control) -> void:
	## 레벨업 축하 창: 가운데에 크게 떠요. 무엇이 열렸는지 천천히 읽도록 '확인' 버튼을 눌러야 닫혀요.
	_levelup = PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#ffc83c"), 8, 36)
	sb.set_content_margin_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 12
	_levelup.add_theme_stylebox_override("panel", sb)
	root.add_child(_levelup)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_levelup.add_child(box)
	var star := TextureRect.new()
	star.texture = load("res://assets/art/icon_level.png")
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(110, 110)
	box.add_child(star)
	_levelup_title = Label.new()
	_levelup_title.add_theme_font_size_override("font_size", 48)
	_levelup_title.add_theme_color_override("font_color", Color("#ffb020"))
	_levelup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_levelup_title)
	_levelup_news = VBoxContainer.new()
	_levelup_news.add_theme_constant_override("separation", 8)
	_levelup_news.custom_minimum_size.x = 480
	box.add_child(_levelup_news)
	_levelup_text = Label.new()
	_levelup_text.add_theme_font_size_override("font_size", 18)
	_levelup_text.add_theme_color_override("font_color", Color("#a08a70"))
	_levelup_text.add_theme_constant_override("outline_size", 0)
	_levelup_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_levelup_text)
	var ok := _shop_button("확인")
	ok.custom_minimum_size = Vector2(220, 60)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): _levelup.visible = false)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	box.add_child(gap)
	box.add_child(ok)
	_levelup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_levelup.grow_vertical = Control.GROW_DIRECTION_BOTH
	_levelup.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_levelup.visible = false


func _update_goal() -> void:
	## 왼쪽 목표 줄: 지금 이야기 목표와 진행. 처음 안내 중에는 숨겨요
	var show := GameState.tutorial_over and GameState.intro_seen and not _intro.visible and not _title.visible
	var c := GameState.story_current()
	var text := ""
	if show and not c.is_empty():
		if GameState.story_ready():
			text = "이야기 보상 받기!"
		elif GameState.story_seen:
			text = "%s  %d/%d" % [GameState.story_goal_text(), GameState.story_progress(), int(c.need)]
		elif GameState.level < int(c.level):
			text = "다음 이야기: Lv.%d" % int(c.level)
	_goal_btn.visible = text != ""
	if _goal_btn.text != text:
		_goal_btn.text = text
		_goal_btn.size = Vector2.ZERO  # 글자에 맞게 다시 줄여요
		if GameState.story_ready():
			_bounce(_goal_btn)


func _bounce(c: Control) -> void:
	## 통통 튀는 작은 효과 (값이 늘었을 때)
	if c.has_meta("bouncing"):
		return
	c.set_meta("bouncing", true)
	c.pivot_offset = c.size * 0.5
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2(1.18, 1.18), 0.08)
	tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): c.remove_meta("bouncing"))


func _check_window_pop() -> void:
	## 창이 새로 열리면 "뽀옹" 소리
	var n := 0
	for l in [_bag_layer, _shop_layer, _kitchen_layer, _market_layer, _daily_layer, _settings_layer, _home_layer, _animal_layer, _mate_layer,
			_levels_layer, _book_layer, _lab_layer, _fest_layer, _raccoon_layer, _talk_layer, _result_layer]:
		if l.visible:
			n += 1
	if n > _open_count:
		Sfx.play("pop", -6.0)
	_open_count = n


func _on_item_gained(tile: Vector2i, item: String, count: int) -> void:
	## 거둔 물건 그림이 밭에서 가방 버튼으로 날아가요
	var tex: Texture2D = load("res://assets/art/item_%s.png" % item)
	if tex == null:
		return
	var world := Iso.tile_center(tile) + Vector2(0, -50)
	var delay := 0.0
	var tt = GameState.get_tile(tile)
	if tt != null and tt.ground == "soil":
		# 밭에서 수확: 작물이 땅에서 튀어 오른 꼭대기(farm.gd 의 "pop")에서 가방으로 날아가요
		world = Iso.tile_center(tile) + Vector2(0, -120)
		delay = 0.42
	var start: Vector2 = _to_ui(get_viewport().get_canvas_transform() * world)
	var end: Vector2 = _bag_btn.global_position + _bag_btn.size * 0.5
	for k in count:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size = Vector2(64, 64)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = start - ic.size * 0.5 + Vector2(k * 24, 0)
		_bag_btn.get_parent().add_child(ic)
		var mid := ic.position + Vector2(0, -30 if delay > 0.0 else -80)
		var tw := create_tween()
		if delay > 0.0:
			ic.visible = false
			tw.tween_interval(delay + k * 0.12)
			tw.tween_callback(func(): ic.visible = true)
		else:
			tw.tween_interval(k * 0.12)
		tw.tween_property(ic, "position", mid, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ic, "position", end - ic.size * 0.5, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ic, "scale", Vector2(0.55, 0.55), 0.45)
		tw.tween_callback(func():
			ic.queue_free()
			_bounce(_bag_btn))


func _confetti() -> void:
	## 레벨 업 축하 꽃가루
	var cp := CPUParticles2D.new()
	cp.one_shot = true
	cp.amount = 90
	cp.lifetime = 2.6
	cp.explosiveness = 0.85
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var vw := _root.size
	cp.position = Vector2(vw.x * 0.5, -20)
	cp.emission_rect_extents = Vector2(vw.x * 0.45, 10)
	cp.direction = Vector2(0, 1)
	cp.spread = 25.0
	cp.initial_velocity_min = 120.0
	cp.initial_velocity_max = 320.0
	cp.gravity = Vector2(0, 260)
	cp.angular_velocity_min = -360.0
	cp.angular_velocity_max = 360.0
	cp.scale_amount_min = 6.0
	cp.scale_amount_max = 11.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	grad.colors = PackedColorArray([Color("#ff6a6a"), Color("#ffd040"), Color("#7ad06a"), Color("#5fb4f5"), Color("#ff9ad8")])
	cp.color_initial_ramp = grad
	_bag_btn.get_parent().add_child(cp)
	cp.emitting = true
	get_tree().create_timer(3.5).timeout.connect(cp.queue_free)


func _on_leveled_up(level: int, _unlock_text: String) -> void:
	_confetti()
	_levelup_title.text = "레벨 업! Lv.%d" % level
	var max_e := GameState.max_energy()
	_fill_levelup_news(level)
	_levelup_text.text = "에너지 가득! (최대 %d)   코인 +%d" % [max_e, level * GameData.LEVELUP_COINS]
	_levelup.visible = true
	_levelup.reset_size()
	_levelup.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	# 글씨 '아주 크게'에서 새로 열린 것이 많으면 창이 화면보다 커져요. 그땐 다 보이게 조금 줄여요 (2026-12-01)
	var need := _levelup.get_combined_minimum_size()
	var avail := _root.size - Vector2(20, 20)
	var k := minf(1.0, minf(avail.x / maxf(1.0, need.x), avail.y / maxf(1.0, need.y)))
	_levelup.pivot_offset = need * 0.5
	_levelup.scale = Vector2(0.6, 0.6) * k
	var tw := create_tween()
	tw.tween_property(_levelup, "scale", Vector2(k, k), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fill_levelup_news(level: int) -> void:
	## 새로 열린 작물, 연구, 요리만 그림과 이름으로 (씨앗, 건물, 밭 수 같은 말은 빼요)
	for c in _levelup_news.get_children():
		c.queue_free()
	var news := GameData.levelup_news(level)
	var groups := [
		["새로 열린 작물", news.crops.map(func(id): return ["res://assets/art/item_%s.png" % id, GameData.CROPS[id].name])],
		["새로 열린 연구", news.research.map(func(r): return ["res://assets/art/dish_%s.png" % r.get("skill", ""), r.name])],
		["새로 열린 요리", news.dishes.map(func(id): return ["res://assets/art/item_%s.png" % id, GameData.RECIPES[id].name])],
	]
	for g in groups:
		if g[1].is_empty():
			continue
		var head := Label.new()
		head.text = g[0]
		head.add_theme_font_size_override("font_size", 20)
		head.add_theme_color_override("font_color", Color("#a07050"))
		head.add_theme_constant_override("outline_size", 0)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_levelup_news.add_child(head)
		var row := HFlowContainer.new()
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", 18)
		_levelup_news.add_child(row)
		for it in g[1]:
			var chip := HBoxContainer.new()
			chip.add_theme_constant_override("separation", 6)
			row.add_child(chip)
			if ResourceLoader.exists(it[0]):
				var icon := TextureRect.new()
				icon.texture = load(it[0])
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(52, 52)
				chip.add_child(icon)
			var name_l := _ink_label(str(it[1]), 24)
			name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			chip.add_child(name_l)
	if _levelup_news.get_child_count() == 0:
		var l := _ink_label("농장이 한 뼘 더 자랐어요!", 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_levelup_news.add_child(l)


func _build_intro(root: Control) -> void:
	## 처음 시작할 때 해달 이야기: 옛날 사진을 한 장씩 꺼내 보는 회상.
	## 사진(폴라로이드)이 책상 위에 툭 놓이고, 앞 사진들은 밑에 쌓여요. 옛날 사진은 바랜 색, 마지막 "지금" 사진만 또렷해요.
	## 자막은 한 글자씩. 화면을 누르면 글자를 한 번에, 한 번 더 누르면 다음 사진. 오른쪽 위 '건너뛰기'.
	_intro = ColorRect.new()
	(_intro as ColorRect).color = Color("#3b2a20")  # 나무 책상
	root.add_child(_intro)
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_stage = Control.new()
	_intro_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(_intro_stage)
	_intro_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 가장자리를 어둡게 (옛 기억 느낌)
	var vignette := TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.05, 1.05)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.55)])
	g.gradient = gr
	vignette.texture = g
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_text = Label.new()
	_intro_text.add_theme_font_size_override("font_size", 29)
	_intro_text.add_theme_constant_override("outline_size", 10)
	_intro_text.add_theme_color_override("font_outline_color", Color("#2a1a10"))
	_intro_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(_intro_text)
	_intro_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_intro_text.offset_top = -130
	_intro_text.offset_bottom = -20
	_intro_text.offset_left = 60
	_intro_text.offset_right = -60
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_hint = Label.new()
	_intro_hint.add_theme_font_size_override("font_size", 20)
	_intro_hint.modulate = Color(1, 1, 1, 0.6)
	_intro_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(_intro_hint)
	_intro_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_intro_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_intro_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var skip := Button.new()
	skip.text = "건너뛰기"
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 22)
	var ss := _round_style(Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.7), 2, 22)
	ss.content_margin_left = 18
	ss.content_margin_right = 18
	for st in ["normal", "hover", "pressed"]:
		skip.add_theme_stylebox_override(st, ss)
	skip.pressed.connect(_end_intro)
	_intro.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_intro.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_intro_tap())
	_intro.visible = false
	if not GameState.intro_seen and not _title_on_start:
		show_intro.call_deferred()


func show_intro() -> void:
	_intro_page = -1
	for c in _intro_stage.get_children():
		c.queue_free()
	_intro.modulate.a = 1.0
	_intro.visible = true
	_next_intro_page()


func _intro_tap() -> void:
	if _intro_text.visible_ratio < 1.0:
		if _intro_type != null:
			_intro_type.kill()
		_intro_text.visible_ratio = 1.0  # 글자를 한 번에
		return
	Sfx.play("click")
	_next_intro_page()


func _intro_photo(tex: Texture2D, now: bool) -> Control:
	## 폴라로이드 사진 한 장 (흰 테두리, 아래가 조금 더 두꺼워요, 그림자)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fbf6ea") if not now else Color.WHITE
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 22
	sb.content_margin_bottom = 64
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(6, 10)
	sb.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", sb)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clip := Control.new()
	clip.clip_contents = true
	var big := now
	clip.custom_minimum_size = Vector2(880, 495) if big else Vector2(800, 450)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size = clip.custom_minimum_size
	pic.pivot_offset = pic.size * 0.5
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not now:
		pic.modulate = Color(1.0, 0.9, 0.74)  # 바랜 옛날 사진
	clip.add_child(pic)
	frame.set_meta("pic", pic)
	return frame


func _next_intro_page() -> void:
	_intro_page += 1
	if _intro_page >= INTRO_SCENES.size():
		_end_intro()
		return
	var sc: Dictionary = INTRO_SCENES[_intro_page]
	var now: bool = sc.get("now", false)
	if int(sc.photo) == 0 or not ResourceLoader.exists("res://assets/art/intro/intro_%d.png" % int(sc.photo)):
		# 사진은 그대로, 글만 바꿔요 (마지막 물음, 아직 그림이 없는 장면)
		_intro_set_text(sc)
		return
	# 앞 사진들은 살짝 어둡게 밑으로
	for c in _intro_stage.get_children():
		create_tween().tween_property(c, "modulate", Color(0.6, 0.6, 0.6, 1.0), 0.5)
	var photo := _intro_photo(load("res://assets/art/intro/intro_%d.png" % int(sc.photo)), now)
	_intro_stage.add_child(photo)
	photo.reset_size()
	var area := _intro_stage.size
	var center := Vector2(area.x * 0.5, area.y * 0.44)
	var jitter := Vector2(randf_range(-40, 40), randf_range(-14, 14)) if not now else Vector2.ZERO
	photo.pivot_offset = photo.size * 0.5
	photo.position = center - photo.size * 0.5 + jitter
	var rot := deg_to_rad(randf_range(-5.0, 5.0)) if not now else 0.0
	# 위에서 툭 떨어져 놓여요
	photo.rotation = rot + deg_to_rad(randf_range(-8, 8))
	photo.scale = Vector2(1.25, 1.25)
	photo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(photo, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(photo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(photo, "rotation", rot, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 사진 속 그림은 천천히 다가와요
	var pic: TextureRect = photo.get_meta("pic")
	var kb := create_tween()
	kb.tween_property(pic, "scale", Vector2.ONE * 1.08, 9.0).set_trans(Tween.TRANS_SINE)
	_intro_set_text(sc)
	if sc.get("fx", "") == "crash":
		# 큰 파도: 사진이 흔들려요
		var sh := create_tween()
		sh.tween_interval(0.45)
		for k in 8:
			sh.tween_property(_intro_stage, "position", Vector2(randf_range(-14, 14), randf_range(-8, 8)), 0.05)
		sh.tween_property(_intro_stage, "position", Vector2.ZERO, 0.08)
	if now:
		# 마지막 "지금": 책상이 밝아지고 옛 사진들은 흐려져요
		create_tween().tween_property(_intro, "color", Color("#6a8a4a"), 1.0)
		for c in _intro_stage.get_children():
			if c != photo:
				create_tween().tween_property(c, "modulate:a", 0.25, 1.0)


func _intro_set_text(sc: Dictionary) -> void:
	## 글자는 한 글자씩
	_intro_text.text = sc.text
	_intro_text.visible_ratio = 0.0
	_intro_type = create_tween()
	_intro_type.tween_property(_intro_text, "visible_ratio", 1.0, 0.04 * sc.text.length()).set_delay(0.4)
	_intro_hint.text = "화면을 누르면 시작! ▶" if _intro_page == INTRO_SCENES.size() - 1 else "화면을 누르면 다음 ▶"
	Sfx.play(sc.get("sfx", "page"), -4.0)


func _end_intro() -> void:
	var tw := create_tween()
	tw.tween_property(_intro, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func():
		_intro.visible = false
		_intro.modulate.a = 1.0
		(_intro as ColorRect).color = Color("#3b2a20"))
	if not GameState.intro_seen:
		GameState.intro_seen = true
		GameState.save_game()
		if not GameState.turtle_met:
			# 마지막 사진(할아버지가 열쇠를 건네는 장면)에서 바로 이어서 첫 인사
			tw.tween_interval(0.4)
			tw.tween_callback(_open_turtle)  # 첫 인사 대화


# ---------- 타이틀 화면 ----------

const TITLE_BG := "res://assets/art/title_bg.png"      # 배경 그림 (있으면 사용, 없으면 뒤의 농장이 그대로 보여요)
const TITLE_LOGO := "res://assets/art/title_logo.png"  # 로고 그림 (있으면 사용, 없으면 글씨 로고)


func _build_title(root: Control) -> void:
	## 게임을 켜면 맨 먼저 나오는 화면: 로고, 이어하기 / 새 게임 / 설정. 타이틀 곡(bgm_title)이 흘러요.
	## 배경 그림이 아직 없으면 지금 내 농장이 뒤에 살짝 비쳐 보여요.
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_STOP  # 뒤의 농장은 눌리지 않게
	root.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var has_bg := ResourceLoader.exists(TITLE_BG)
	if has_bg:
		var bg := TextureRect.new()
		bg.texture = load(TITLE_BG)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 위는 하늘빛, 아래는 따뜻한 빛으로 살짝 덮어서 글씨와 버튼이 잘 보이게
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.62, 1.0])
	if has_bg:
		g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(0.24, 0.14, 0.08, 0.0), Color(0.24, 0.14, 0.08, 0.45)])
	else:
		g.colors = PackedColorArray([Color(0.62, 0.85, 1.0, 0.72), Color(0.95, 0.97, 1.0, 0.28), Color(0.3, 0.18, 0.1, 0.12), Color(0.24, 0.14, 0.08, 0.62)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ----- 로고 -----
	_title_logo = Control.new()
	_title_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(_title_logo)
	_title_logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title_logo.offset_left = -400
	_title_logo.offset_right = 400
	_title_logo.offset_top = 40
	_title_logo.offset_bottom = 300
	_title_logo.pivot_offset = Vector2(400, 130)
	if ResourceLoader.exists(TITLE_LOGO):
		var logo := TextureRect.new()
		logo.texture = load(TITLE_LOGO)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_logo.add_child(logo)
		logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		# 글씨 로고: 두꺼운 갈색 테두리 + 아래로 그림자, 글자마다 색을 다르게
		var colors := ["#ffd35a", "#ffb04a", "#8fdc5c", "#6cc8f5"]
		var word := "해달 농장"
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 2)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_logo.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		row.offset_bottom = 190
		var ci := 0
		for i in word.length():
			var ch := word[i]
			var l := Label.new()
			l.text = ch
			l.add_theme_font_size_override("font_size", 136)
			l.add_theme_constant_override("outline_size", 34)
			l.add_theme_color_override("font_outline_color", Color("#6b3d22"))
			l.add_theme_color_override("font_shadow_color", Color(0.25, 0.12, 0.05, 0.55))
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.add_theme_constant_override("shadow_offset_y", 10)
			l.add_theme_constant_override("shadow_outline_size", 34)
			if ch == " ":
				l.custom_minimum_size.x = 36
			else:
				l.add_theme_color_override("font_color", Color(colors[ci % colors.size()]))
				l.pivot_offset = Vector2(60, 120)
				l.rotation = deg_to_rad([-5.0, 4.0, -3.0, 5.0][ci % 4])
				ci += 1
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(l)
		# 부제 리본
		var rib := PanelContainer.new()
		var rs := _round_style(Color("#ff8a5c"), Color.WHITE, 4, 26)
		rs.content_margin_left = 30
		rs.content_margin_right = 30
		rs.content_margin_top = 6
		rs.content_margin_bottom = 8
		rs.shadow_color = Color(0.3, 0.15, 0.05, 0.35)
		rs.shadow_offset = Vector2(0, 5)
		rs.shadow_size = 2
		rib.add_theme_stylebox_override("panel", rs)
		rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sub := Label.new()
		sub.text = "바다를 떠난 해달이의 인생 2막 농사"
		sub.add_theme_font_size_override("font_size", 28)
		sub.add_theme_constant_override("outline_size", 8)
		sub.add_theme_color_override("font_outline_color", Color("#a0452a"))
		rib.add_child(sub)
		_title_logo.add_child(rib)
		rib.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
		rib.grow_horizontal = Control.GROW_DIRECTION_BOTH
		rib.offset_top = 196
		rib.offset_bottom = 196

	# ----- 신나는 해달 (배경 그림이 없을 때만) -----
	_title_otter = TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/art/otter_cheer_front.png")
	at.region = Rect2(0, 0, 320, 320)
	_title_otter.texture = at
	_title_otter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_otter.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_otter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_otter.visible = not has_bg
	_title.add_child(_title_otter)
	_title_otter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_title_otter.offset_left = -330
	_title_otter.offset_top = -330
	_title_otter.offset_right = -30
	_title_otter.offset_bottom = -30

	# ----- 터치해서 시작 -----
	_title_tap = Label.new()
	_title_tap.text = "화면을 터치해서 게임 시작"
	_title_tap.add_theme_font_size_override("font_size", 36)
	_title_tap.add_theme_constant_override("outline_size", 12)
	_title_tap.add_theme_color_override("font_outline_color", Color("#6b3d22"))
	_title_tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_tap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(_title_tap)
	_title_tap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_title_tap.offset_top = -110
	_title_tap.offset_bottom = -50
	_title.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT \
				and Time.get_ticks_msec() - _title_shown_at > 700:
			_title_start(not GameState.intro_seen))

	var ver := Label.new()
	ver.text = "해달 농장 %s" % ProjectSettings.get_setting("application/config/version", "")
	ver.add_theme_font_size_override("font_size", 18)
	ver.modulate = Color(1, 1, 1, 0.75)
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(ver)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN

	if has_bg:
		# 배경 그림: 위 가운데 하늘에 로고
		_title_logo_scale = 0.78
		_title_logo.offset_top = 18
		_title_tap.anchor_right = 0.8  # 글씨는 흙길 위 (오른쪽 해달이와 할아버지를 가리지 않게)
	_build_title_confirm(root)
	_title.visible = false
	if _title_on_start:
		show_title()


func _build_title_confirm(root: Control) -> void:
	## 새 게임 확인 (설정의 '새 게임'): 지금 농장이 지워지니까 한 번 더 물어봐요
	_title_confirm = Control.new()
	root.add_child(_title_confirm)
	_title_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.4)
	_title_confirm.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(28)
	win.add_theme_stylebox_override("panel", sb)
	_title_confirm.add_child(win)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	win.add_child(box)
	var head := Label.new()
	head.text = "새 게임"
	head.add_theme_font_size_override("font_size", 32)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var msg := _ink_label("새로 시작하면 지금 농장이 모두 지워져요.\n정말 처음부터 할까요?", 26)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(msg)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var yes := _shop_button("처음부터")
	yes.custom_minimum_size.x = 180
	yes.add_theme_stylebox_override("normal", _round_style(Color("#ff8a5c"), Color.WHITE, 3, 26))
	yes.add_theme_stylebox_override("hover", _round_style(Color("#ff8a5c"), Color.WHITE, 3, 26))
	yes.pressed.connect(func():
		_title_confirm.visible = false
		GameState.reset_game()
		Sfx.play("chime", -4.0)
		show_intro())
	row.add_child(yes)
	var no := _shop_button("그만두기")
	no.custom_minimum_size.x = 180
	no.pressed.connect(func(): _title_confirm.visible = false)
	row.add_child(no)
	win.custom_minimum_size.x = 560
	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BOTH
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_title_confirm.visible = false


func show_title() -> void:
	## 타이틀 화면 열기: 로고와 '화면을 터치해서 게임 시작'. 누르면 이어서 (처음이면 프롤로그부터)
	_title.modulate.a = 1.0
	_title.visible = true
	_title_shown_at = Time.get_ticks_msec()
	# 로고는 통 튀어나와요
	_title_logo.scale = Vector2.ONE * _title_logo_scale * 0.6
	_title_logo.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_title_logo, "scale", Vector2.ONE * _title_logo_scale, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title_logo, "modulate:a", 1.0, 0.4)


func _update_title() -> void:
	## 로고가 둥실둥실, 해달이가 신나게 (매 프레임)
	if not _title.visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	_title_logo.position.y = (18.0 if _title_logo_scale < 1.0 else 40.0) + sin(t * 1.6) * 6.0
	# 시작 글씨는 천천히 깜빡깜빡 (열리고 잠깐 뒤부터)
	var since := (Time.get_ticks_msec() - _title_shown_at) * 0.001
	_title_tap.modulate.a = 0.0 if since < 0.6 else 0.65 + 0.35 * cos((since - 0.6) * 3.0)
	if _title_otter.visible:
		(_title_otter.texture as AtlasTexture).region.position.x = 320 * (int(t * 6.0) % 4)


func _title_start(fresh: bool) -> void:
	## 타이틀을 닫고 게임으로. 새 게임이면 처음 이야기(프롤로그)부터
	if fresh:
		Sfx.play("chime", -4.0)
		show_intro()
		_title.visible = false
		return
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		_title.visible = false
		_title.modulate.a = 1.0)


# ---------- 계절 축제 ----------

func _build_festival_window(root: Control) -> void:
	var p := _popup(root, "계절 축제", 900)
	_fest_layer = p[0]
	_fest_box = VBoxContainer.new()
	_fest_box.add_theme_constant_override("separation", 8)
	p[1].add_child(_fest_box)


func _update_festival() -> void:
	var f := GameState.festival_info()
	_fest_btn.visible = not f.is_empty()
	if f.is_empty():
		_fest_layer.visible = false
		return
	GameState.festival_tier_ready()  # 새 축제면 점수를 처음부터
	_fest_btn.text = "%s 중! %d점" % [f.name, GameState.festival_points]
	_fest_dot.visible = GameState.festival_tier_ready()
	if _fest_layer.visible and _fest_sig() != _fest_layer.get_meta("sig", ""):
		_fill_festival()


func _open_festival() -> void:
	GameState.festival_tier_ready()
	_fill_festival()
	_fest_layer.visible = true


func _fest_sig() -> String:
	var inv := []
	var f := GameState.festival_info()
	for id in f.get("items", {}):
		inv.append(GameState.inventory.get(id, 0))
	return "%s|%d|%d|%s|%d|%s|%s" % [GameState.festival_id, GameState.festival_points, GameState.festival_claimed, str(inv),
			GameState.contest_best, str(GameState.giants), str(GameState.grades)]


func _fill_festival() -> void:
	_fest_layer.set_meta("sig", _fest_sig())
	for c in _fest_box.get_children():
		c.queue_free()
	var f := GameState.festival_info()
	if f.is_empty():
		return
	var d := GameState.date_info()
	_fest_box.add_child(_ink_label("%s (%d월 한 달 동안) · 지금 %d점" % [f.name, d.month, GameState.festival_points], 26))
	_fest_box.add_child(_ink_label("축제에 작물과 요리를 내면 점수를 받아요. 점수를 모아 선물을 받아요!", 18))
	# ----- 보상 단계 -----
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override("separation", 10)
	_fest_box.add_child(tiers)
	for i in GameData.FESTIVAL_TIERS.size():
		var tier: Dictionary = GameData.FESTIVAL_TIERS[i]
		var got := i < GameState.festival_claimed
		var ready := i == GameState.festival_claimed and GameState.festival_points >= int(tier.points)
		var cell := PanelContainer.new()
		var bg := Color("#ffe7a8") if ready else (Color("#dff0d0") if got else Color("#f3ead6"))
		var sb := _round_style(bg, Color("#ffb020") if ready else Color(0, 0, 0, 0), 3, 14)
		sb.set_content_margin_all(8)
		cell.add_theme_stylebox_override("panel", sb)
		cell.custom_minimum_size = Vector2(270, 0)
		tiers.add_child(cell)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(v)
		var r := GameState.festival_tier_reward(i)
		v.add_child(_ink_label("%d점%s" % [tier.points, "  ✓" if got else ""], 22))
		var rl := _ink_label(GameData.reward_text(r), 17)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(rl)
		for k in r:
			if GameData.DECOS.has(k):
				var icon := TextureRect.new()
				icon.texture = load("res://assets/art/%s.png" % k)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(64, 64)
				v.add_child(icon)
		if ready:
			var b := _shop_button("받기")
			b.pressed.connect(func():
				GameState.claim_festival()
				_fill_festival())
			v.add_child(b)
	_fill_contest()
	# ----- 낼 수 있는 물건 -----
	_shop_section(_fest_box, "축제에 내기 (1개당 점수)")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	_fest_box.add_child(grid)
	for id in f.items:
		var row := _shop_row(grid, "item_" + id, "fest_" + id)
		row.line.custom_minimum_size.x = 400
		_shop_rows["fest_" + id].text = "%s %d점 (가진 것 %d)" % [GameData.item_name(id), f.items[id], GameState.inventory.get(id, 0)]
		row.button.text = "1개"
		var item: String = id
		row.button.pressed.connect(func(): GameState.festival_give(item, 1))
		var all := _shop_button("모두")
		all.pressed.connect(func(): GameState.festival_give(item, 999))
		row.line.add_child(all)


func _fill_contest() -> void:
	## 작물 품평회: 중 등급 동상, 상 등급 은상, 거대 작물 금상 (2026-12-02 농사 비중 높이기)
	var best := GameState.contest_best
	_shop_section(_fest_box, "작물 품평회" + ("  · 받은 상: %s" % GameData.CONTEST_RANKS[best - 1] if best > 0 else ""))
	var how := _ink_label("작물 하나를 내면 등급으로 상을 받아요. 중 등급 동상, 상 등급 은상, 거대 작물은 금상! 더 높은 상을 받으면 그 상품도 받아요.", 17)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fest_box.add_child(how)
	var prizes := []
	for i in GameData.CONTEST_RANKS.size():
		prizes.append("%s %s%s" % [GameData.CONTEST_RANKS[i], GameData.reward_text(GameData.CONTEST_PRIZES[i]), " ✓" if i < best else ""])
	var pl := _ink_label(" · ".join(prizes), 16)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.modulate.a = 0.8
	_fest_box.add_child(pl)
	if best >= GameData.CONTEST_RANKS.size():
		_fest_box.add_child(_ink_label("이번 축제 금상을 받았어요! 다음 축제에서 또 만나요", 18))
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	_fest_box.add_child(grid)
	var shown := 0
	for id in GameData.CROP_ORDER:
		for giant in [true, false]:
			var rank := GameState.contest_entry_rank(id, giant)
			if rank <= best:
				continue
			var key := "contest_%s_%s" % [id, giant]
			var row := _shop_row(grid, "item_" + id, key)
			row.line.custom_minimum_size.x = 400
			var what := "거대 %s" % GameData.CROPS[id].name if giant else "%s 등급 %s" % [GameData.GRADE_NAMES[rank], GameData.CROPS[id].name]
			_shop_rows[key].text = "%s → %s" % [what, GameData.CONTEST_RANKS[rank - 1]]
			row.button.text = "내기"
			var cid: String = id
			var g: bool = giant
			row.button.pressed.connect(func(): GameState.contest_enter(cid, g))
			shown += 1
			break  # 한 작물은 가장 좋은 것 하나만
	if shown == 0:
		var none := _ink_label("낼 수 있는 작물이 없어요. 밭을 잘 돌봐 중 등급 이상을 거둬 보세요", 17)
		none.modulate.a = 0.75
		_fest_box.add_child(none)


# ---------- 너구리 상인 ----------

func _build_raccoon_window(root: Control) -> void:
	var p := _popup(root, "너구리 상인", 880)
	_raccoon_layer = p[0]
	_raccoon_box = VBoxContainer.new()
	_raccoon_box.add_theme_constant_override("separation", 8)
	p[1].add_child(_raccoon_box)


func _open_raccoon() -> void:
	if not GameState.raccoon_here():
		return
	_fill_raccoon()
	_raccoon_layer.visible = true
	GameState.book_meet("raccoon")


func _raccoon_sig() -> String:
	var want := GameState.raccoon_wants()
	return "%d|%s|%d|%d|%d" % [GameState.raccoon_visit, str(GameState.raccoon_sold), GameState.raccoon_bought,
			GameState.inventory.get(want, 0), int(GameState.raccoon_left())]


func _fill_raccoon() -> void:
	_raccoon_layer.set_meta("sig", _raccoon_sig())
	for c in _raccoon_box.get_children():
		c.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_raccoon_box.add_child(top)
	var face := TextureRect.new()
	face.texture = load("res://assets/art/portrait_raccoon.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(110, 110)
	top.add_child(face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(col)
	var talk := _ink_label(GameData.RACCOON_TALK[GameState.raccoon_visit % GameData.RACCOON_TALK.size()], 22)
	talk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(talk)
	var left := int(GameState.raccoon_left())
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 14)
	col.add_child(rrow)
	rrow.add_child(_ink_label("코인 %d · 떠나기까지 %d분 %02d초" % [GameState.coins, left / 60, left % 60], 18))
	var rac_b := _shop_button("너구리와 이야기")
	rac_b.custom_minimum_size.x = 200
	rac_b.pressed.connect(func():
		_raccoon_layer.visible = false
		open_npc("raccoon"))
	rrow.add_child(rac_b)
	# ----- 사기 -----
	_shop_section(_raccoon_box, "너구리의 특별한 물건 (이번 방문에 살 수 있는 개수가 정해져 있어요)")
	for i in GameData.RACCOON_SELLS.size():
		var it: Dictionary = GameData.RACCOON_SELLS[i]
		var icon_name: String = it.id if GameData.DECOS.has(it.id) else ("item_fertilizer" if it.id == "fertilizer_pack" else "icon_energy")
		var row := _shop_row(_raccoon_box, icon_name, "rac_" + it.id)
		var left_n := int(it.limit) - GameState.raccoon_sold_count(it.id)
		var lock := ""
		if GameData.DECOS.has(it.id) and GameState.level < int(GameData.DECOS[it.id].level):
			lock = " · Lv.%d 부터" % GameData.DECOS[it.id].level
		_shop_rows["rac_" + it.id].text = "%s · 남은 %d개%s" % [it.name, left_n, lock]
		row.button.text = "%d 코인" % it.price if left_n > 0 else "다 팔림"
		row.button.disabled = left_n <= 0
		var idx := i
		row.button.pressed.connect(func(): GameState.raccoon_buy(idx))
	# ----- 팔기 -----
	var want := GameState.raccoon_wants()
	_shop_section(_raccoon_box, "오늘 찾는 물건 (공판장의 두 배 값!)")
	var row := _shop_row(_raccoon_box, "item_" + want, "rac_want")
	_shop_rows["rac_want"].text = "%s 1개 %d 코인 · 가진 것 %d · 앞으로 %d개 더 사요" % [GameData.item_name(want),
			GameState.raccoon_price(want), GameState.inventory.get(want, 0), GameState.raccoon_buy_left()]
	row.button.text = "1개 팔기"
	row.button.disabled = GameState.raccoon_buy_left() <= 0
	row.button.pressed.connect(func(): GameState.raccoon_sell(1))
	var all := _shop_button("모두")
	all.disabled = GameState.raccoon_buy_left() <= 0
	all.pressed.connect(func(): GameState.raccoon_sell(999))
	row.line.add_child(all)


# ---------- 해달 이야기 장면 ----------

func _build_story(root: Control) -> void:
	## 아래쪽 대화 상자: 말하는 이 얼굴 + 이름 + 대사. 누르면 다음 대사
	_story = ColorRect.new()
	_story.color = Color(0.08, 0.12, 0.18, 0.6)
	root.add_child(_story)
	_story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_story_title = Label.new()
	_story_title.add_theme_font_size_override("font_size", 40)
	_story_title.add_theme_color_override("font_outline_color", Color("#3a2a1a"))
	_story_title.add_theme_constant_override("outline_size", 10)
	_story_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story.add_child(_story_title)
	_story_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 60)
	_story_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var panel := PanelContainer.new()
	var sb := _round_style(Color(1.0, 0.96, 0.86, 0.97), Color("#5a9a48"), 5, 26)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(880, 230)
	_story.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	_story_face = TextureRect.new()
	_story_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_story_face.custom_minimum_size = Vector2(180, 180)
	row.add_child(_story_face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	_story_name = _ink_label("", 26)
	_story_name.add_theme_color_override("font_color", Color("#4a8a38"))
	col.add_child(_story_name)
	_story_text = _ink_label("", 26)
	_story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_story_text)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_END
	brow.add_theme_constant_override("separation", 12)
	col.add_child(brow)
	_story_choices = HBoxContainer.new()
	_story_choices.add_theme_constant_override("separation", 12)
	brow.add_child(_story_choices)
	_story_button = _shop_button("다음")
	_story_button.pressed.connect(_next_story_page)
	brow.add_child(_story_button)
	_story.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not _story_choices.visible:
			_next_story_page())
	_story.visible = false


func _story_face_texture(who: String) -> Texture2D:
	## 말하는 이에 표정을 붙여 쓸 수 있어요: "otter:happy", "owl:surprised" (GameData.OTTER_FACES, NPC_FACES)
	## 표정 그림(portrait_<이름>_<표정>.png)이 아직 없으면 그 이웃의 기본 초상화를 써요.
	var name := who.get_slice(":", 0)
	var face := who.get_slice(":", 1) if who.contains(":") else ""
	if name == "otter":
		var path := "res://assets/art/portrait_otter_%s.png" % (face if face != "" else "neutral")
		if not ResourceLoader.exists(path):
			path = "res://assets/art/portrait_otter_neutral.png"
		return load(path)
	if face != "":
		var fpath := "res://assets/art/portrait_%s_%s.png" % [name, face]
		if ResourceLoader.exists(fpath):
			return load(fpath)
	if name == "turtle":
		return load("res://assets/art/turtle_portrait.png")
	return load("res://assets/art/portrait_%s.png" % name)


func play_talk(lines: Array, title: String, on_done := Callable()) -> void:
	## 여러 줄 대화를 보여 줘요. 줄의 세 번째 칸에 대답 고르기가 있으면 버튼이 나와요. 끝나면 on_done
	_story_skill = "@talk"
	_story_cb = on_done
	_story_lines = lines.duplicate()
	_story_page = 0
	_story_title.text = title
	_show_story_page()
	_story.visible = true


func _pick_choice(more: Array) -> void:
	## 고른 대답에 이어지는 대사를 끼워 넣고 넘어가요
	_story_lines = _story_lines.slice(0, _story_page + 1) + more + _story_lines.slice(_story_page + 1)
	_next_story_page()


func _maybe_show_story() -> void:
	# 연구 완료 장면은 저절로 띄우지 않아요. 연구소(또는 날씨 밑 알림)를 누르면 부엉이 박사가 설명해요
	_story_rest = maxf(0.0, _story_rest - get_process_delta_time())
	if _story.visible or not GameState.story_scene_pending() or _story_rest > 0.0 or _tutorial_running:
		return  # _tutorial_running: 첫 수확 뒤 할아버지 마무리 인사가 먼저예요
	if _guide_done_time > 0.0:
		return  # 안내를 막 마쳤으면 할아버지 마지막 인사를 먼저 읽게 해요
	if _intro.visible or _title.visible or _tour_layer.visible or _levelup.visible or _fest_layer.visible or _raccoon_layer.visible or _talk_layer.visible or _shop_layer.visible or _kitchen_layer.visible \
			or _market_layer.visible or _bag_layer.visible or _daily_layer.visible or _settings_layer.visible \
			or _home_layer.visible or _animal_layer.visible or _mate_layer.visible or _levels_layer.visible or _book_layer.visible or _fishing.visible or GameState.edit_mode or GameState.placing_field \
			or GameState.placing_deco != "" or GameState.placing_building != "" or _result_layer.visible or _lab_layer.visible:
		return
	show_story()


func show_skill_scene(id: String) -> void:
	_story_skill = id
	var r := GameState.research_info(id)
	if GameData.SKILLS.has(id):
		_story_lines = GameData.SKILLS[id].learn
		_story_title.text = "새 요리 기술: %s" % r.name
	else:
		_story_lines = GameData.RESEARCH_TALK.get(id, [["owl", "연구를 마쳤네! %s, 이제 쓸 수 있다네." % r.name]])
		_story_title.text = "연구 완료: %s" % r.name
	_story_page = 0
	_show_story_page()
	_story.visible = true


func show_story() -> void:
	## 지금 장의 장면을 처음부터 보여 줘요 (할 일 창에서 다시 볼 수도 있어요)
	var c := GameState.story_current()
	if c.is_empty():
		return
	_story_skill = ""
	_story_lines = c.scene
	_story_page = 0
	_story_title.text = "이야기 %d장 · %s" % [GameState.story_chapter + 1, c.title]
	_show_story_page()
	_story.visible = true


func _show_story_page() -> void:
	var line: Array = _story_lines[_story_page]
	var who := str(line[0])
	var prev_who := str(_story_lines[_story_page - 1][0]) if _story_page > 0 else ""
	_story_face.texture = _story_face_texture(who)
	_story_name.text = GameData.SPEAKER_NAMES.get(who.get_slice(":", 0), "")
	if who.contains(":") and who != prev_who:
		_pop_story_face()
	_story_text.text = line[1]
	Sfx.talk(who)
	for c in _story_choices.get_children():
		_story_choices.remove_child(c)
		c.queue_free()
	var asks: Array = line[2] if line.size() > 2 else []
	_story_choices.visible = not asks.is_empty()
	_story_button.visible = asks.is_empty()
	for a in asks:
		var b := _shop_button(str(a[0]))
		b.custom_minimum_size.x = 200
		var more: Array = a[1]
		b.pressed.connect(func(): _pick_choice(more))
		_story_choices.add_child(b)
	var last := _story_page == _story_lines.size() - 1
	if _story_skill == "@talk":
		_story_button.text = "좋아요" if last else "다음"
		return
	_story_button.text = ("연구소 들어가기" if _story_skill == "@owl" else ("좋아요!" if _story_skill != "" else "목표 확인!")) if last else "다음"


func _pop_story_face() -> void:
	## 표정이 바뀌면 얼굴이 살짝 통통 튀어요
	_story_face.pivot_offset = _story_face.size / 2.0
	_story_face.scale = Vector2(0.88, 1.1)
	var tw := create_tween()
	tw.tween_property(_story_face, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _next_story_page() -> void:
	Sfx.play("click")
	_story_page += 1
	if _story_page >= _story_lines.size():
		_story.visible = false
		if _story_skill == "@talk":
			_story_skill = ""
			var cb := _story_cb
			_story_cb = Callable()
			if cb.is_valid():
				cb.call()
			return
		if _story_skill == "@owl":
			_story_skill = ""
			GameState.owl_met = true
			GameState.tip_mark("lab")
			GameState.trial_event("lab", "meet")
			GameState.save_game()
			_open_lab()
			return
		if _story_skill != "":
			var rid := _story_skill
			GameState.skill_mark_seen(rid)
			_story_skill = ""
			if GameData.SKILLS.has(rid):
				var sk: Dictionary = GameData.SKILLS[rid]
				show_message("%s 를 배웠어요! 부엌의 '마음대로 요리'에서 아무 재료나 %s 해 봐요" % [sk.name, sk.name])
			else:
				show_message("연구 완료: %s" % GameState.research_info(rid).desc)
			return
		var first := not GameState.story_seen
		GameState.story_mark_seen()
		if GameState.talking_npc == "turtle" and not _talk_layer.visible:
			_close_talk()  # 할아버지에게 말을 걸어 1장을 봤어요: 할아버지는 다시 걸어 다녀요
		if first:
			show_message("이야기 목표: %s ('할 일'에서 볼 수 있어요)" % GameState.story_goal_text())
	else:
		_show_story_page()


# ---------- 상점 ----------

func _build_shop_window(root: Control) -> void:
	_shop_layer = Control.new()
	root.add_child(_shop_layer)
	_shop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shop_layer.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	_shop_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_set_shop_open(false))
	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(22)
	win.add_theme_stylebox_override("panel", sb)
	_shop_layer.add_child(win)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	win.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "상점"
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var coins := Label.new()
	coins.add_theme_font_size_override("font_size", 24)
	coins.add_theme_color_override("font_color", Color("#f0a020"))
	head.add_child(coins)
	_shop_rows["coins"] = coins
	var close := _close_button()
	close.pressed.connect(func(): _set_shop_open(false))
	head.add_child(close)

	# ----- 탭: 건물 / 밭 / 동물 / 꾸미기 (공판장, 연구소와 같은 탭 모양) -----
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(816, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_shop_scroll = scroll
	var pages_box := VBoxContainer.new()
	pages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages_box)
	for t in SHOP_TABS:
		var tb := _shop_button(t[1])
		tb.custom_minimum_size.x = 150
		var tid: String = t[0]
		tb.pressed.connect(func(): _set_shop_tab(tid))
		tabs.add_child(tb)
		_shop_tab_buttons[tid] = tb
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 8)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages_box.add_child(page)
		_shop_pages[tid] = page

	# 건물
	var bpage: VBoxContainer = _shop_pages["building"]
	_shop_section(bpage, "레벨이 되면 사서 원하는 풀밭에 지어요")
	var bgrid := GridContainer.new()
	bgrid.columns = 2
	bgrid.add_theme_constant_override("h_separation", 18)
	bgrid.add_theme_constant_override("v_separation", 6)
	bpage.add_child(bgrid)
	for kind in GameData.BUILDING_ORDER:
		var brow := _shop_row(bgrid, kind, "bld_" + kind)
		brow.line.custom_minimum_size.x = 390
		brow.button.pressed.connect(func():
			if GameState.start_placing_building(kind):
				_set_shop_open(false))
		_shop_rows["btn_bld_" + kind] = brow.button
		if kind == "kitchen":
			_tour_targets["shop_kitchen"] = brow.line

	# 건물 업그레이드 (사용자 결정 2026-12-01: 부엌 화덕 하나 더, 닭장/축사 넓히기)
	_shop_section(bpage, "업그레이드: 지은 건물을 더 좋게 만들어요")
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 18)
	ugrid.add_theme_constant_override("v_separation", 6)
	bpage.add_child(ugrid)
	for kind in GameData.UPGRADE_ORDER:
		var urow := _shop_row(ugrid, kind, "upg_" + kind)
		urow.line.custom_minimum_size.x = 390
		urow.button.pressed.connect(func(): GameState.buy_upgrade(kind))
		_shop_rows["btn_upg_" + kind] = urow.button

	# 밭 (밭 칸, 비료)
	var fpage: VBoxContainer = _shop_pages["field"]
	_shop_section(fpage, "밭은 레벨이 오를수록 더 많이 가질 수 있어요")
	var buy_field := _shop_row(fpage, "item_field", "field")
	buy_field.button.text = "놓기" if GameData.FIELD_PRICE <= 0 else "%d 코인" % GameData.FIELD_PRICE
	buy_field.button.pressed.connect(func():
		# 무료 밭: 한 번 누르면 한도까지 계속 놓을 수 있어요 (가방에 밭이 있으면 그것부터)
		if GameState.inventory.get("field", 0) > 0 or GameState.buy("field"):
			_set_shop_open(false)
			GameState.start_placing_field())
	var buy_xf := _shop_row(fpage, "item_field", "extra_field")
	buy_xf.button.pressed.connect(func():
		if GameState.buy_extra_field():
			_set_shop_open(false)
			GameState.start_placing_field())
	_shop_rows["btn_extra_field"] = buy_xf.button
	var buy_fert := _shop_row(fpage, "item_fertilizer", "fertilizer")
	buy_fert.button.text = "%d 코인" % GameData.FERTILIZER_PRICE
	buy_fert.button.pressed.connect(func(): GameState.buy("fertilizer"))

	# 동물: GameData.ANIMALS 에 품종을 더하면 여기에 저절로 줄이 생겨요
	var apage: VBoxContainer = _shop_pages["animal"]
	_shop_section(apage, "데려온 동물은 닭장과 축사에서 살아요. 먹이 주기, 달걀 줍기, 우유 짜기는 그 건물을 눌러요")
	var buy_ox := _shop_row(apage, "item_ox", "ox")
	buy_ox.button.pressed.connect(func():
		if GameState.buy_ox():
			_set_shop_open(false))
	_shop_rows["btn_ox"] = buy_ox.button
	# 더 좋은 쟁기 소 (레벨이 오르면)
	for ob in GameData.OX_BREED_ORDER:
		if ob == "basic":
			continue
		var orow := _shop_row(apage, "item_ox", "ox_" + ob)
		var otint := Color(GameData.OX_BREEDS[ob].tint)
		orow.line.get_child(0).modulate = otint
		orow.button.pressed.connect(func():
			if GameState.buy_ox_breed(ob):
				_set_shop_open(false))
		_shop_rows["btn_ox_" + ob] = orow.button
	# 닭, 젖소: 품종마다 한 줄 (희귀종은 교배로만)
	_shop_section(apage, "상점엔 보통 닭과 얼룩 젖소만 있어요. 더 좋은 품종과 희귀종은 짝 지어 주기로만 태어나요")
	for kind in GameData.ANIMALS:
		for br in ["basic"]:  # 좋은 품종과 희귀종은 교배로만 (사용자 요청)
			var key: String = "ani_" + kind + ("" if br == "basic" else "_" + br)
			var arow := _shop_row(apage, "item_" + GameData.ANIMALS[kind].product, key)
			_set_animal_icon(arow.line.get_child(0), kind, br)
			arow.button.pressed.connect(func(): GameState.buy_animal(kind, br))
			_shop_rows["btn_" + key] = arow.button

	# 꾸미기 (흙길, 장식)
	var dpage: VBoxContainer = _shop_pages["deco"]
	_shop_section(dpage, "사면 바로 놓아요. 옮기기는 '꾸미기' 버튼")
	var buy_path := _shop_row(dpage, "tile_path", "path")
	buy_path.button.text = "깔기"
	buy_path.button.pressed.connect(func():
		_set_shop_open(false)
		_close_tile_menu()
		if GameState.path_mode != "lay":
			GameState.start_path_mode("lay"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	dpage.add_child(grid)
	for id in GameData.DECO_ORDER:
		var row := _shop_row(grid, id, id)
		row.line.custom_minimum_size.x = 390
		row.button.text = "%d 코인" % GameState.deco_price(id)
		row.button.pressed.connect(func():
			if GameState.buy_deco(id):
				_set_shop_open(false)
				GameState.start_placing_deco(id))
		_shop_rows["btn_" + id] = row.button
	_set_shop_tab("building")

	win.custom_minimum_size.x = 860
	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BOTH
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _set_shop_tab(tab: String) -> void:
	_shop_tab = tab
	for t in _shop_pages:
		_shop_pages[t].visible = t == tab
	for t in _shop_tab_buttons:
		var b: Button = _shop_tab_buttons[t]
		var st := _round_style(Color("#7cc650") if t == tab else Color("#c8b89a"), Color.WHITE, 3, 26)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	if _shop_scroll:
		_shop_scroll.scroll_vertical = 0


func _tour_wants_building() -> bool:
	## 꿀팁이 '상점에서 건물 짓기'를 말하고 있나요?
	var tip: Dictionary = GameState.current_tip()
	return tip.has("build") and not GameState.has_building(tip.build)


func _breed_tex_path(kind: String, breed: String) -> String:
	## 품종 그림이 있으면 그 그림, 없으면 기본 그림 (색만 입혀요)
	var own := "res://assets/art/%s_%s_idle.png" % [kind, breed]
	return own if breed != "basic" and ResourceLoader.exists(own) else "res://assets/art/%s_idle.png" % kind


func _breed_tint(kind: String, breed: String) -> Color:
	if breed != "basic" and ResourceLoader.exists("res://assets/art/%s_%s_idle.png" % [kind, breed]):
		return Color.WHITE
	if not GameData.ANIMAL_BREEDS.has(kind):
		return Color(GameData.OX_BREEDS.get(breed, {}).get("tint", "#ffffff")) if kind == "ox" else Color.WHITE
	var t: String = GameData.ANIMAL_BREEDS[kind].get(breed, {}).get("tint", "#ffffff")
	if t == "rainbow":
		return Color.from_hsv(fmod(Time.get_ticks_msec() * 0.0002, 1.0), 0.35, 1.0)
	return Color(t)


func _set_animal_icon(icon: TextureRect, kind: String, breed := "basic") -> void:
	## 동물 그림(가로로 여러 장 이어진 그림)의 첫 장만 잘라 보여 줘요. 그림이 없는 새 품종은 생산물 그림 그대로
	var path := _breed_tex_path(kind, breed)
	icon.modulate = _breed_tint(kind, breed)
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var h := tex.get_height()
	var frame := Rect2i(0, 0, mini(h, tex.get_width()), h)
	var img := tex.get_image()
	if img and img.is_compressed():
		img.decompress()
	if img:
		var used := img.get_region(frame).get_used_rect()  # 빈 둘레는 잘라 크게 보이게
		if used.size.x > 0:
			frame = Rect2i(used.position, used.size)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(frame)
	icon.texture = at


func _shop_section(box: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color("#a07050"))
	l.add_theme_constant_override("outline_size", 0)
	box.add_child(l)


func _shop_row(box: Control, icon_name: String, key: String) -> Dictionary:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	box.add_child(line)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/%s.png" % icon_name)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(56, 56)
	line.add_child(icon)
	var label := Label.new()
	label.add_theme_color_override("font_color", INK)
	label.add_theme_constant_override("outline_size", 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	_shop_rows[key] = label
	var b := _shop_button("")
	line.add_child(b)
	return {"line": line, "button": b}


func _shop_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(104, 52)
	b.add_theme_font_size_override("font_size", 20)
	var st := _round_style(Color("#7cc650"), Color.WHITE, 3, 26)
	var st2 := _round_style(Color("#5ea838"), Color.WHITE, 3, 26)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st2)
	b.pressed.connect(func(): Sfx.play("click"))
	return b


func _update_shop() -> void:
	_shop_rows.coins.text = "코인 %d  " % GameState.coins
	_shop_rows.field.text = "밭 (무료, 한 번에 여러 칸)\n가진 밭 %d / %d칸" % [GameState.fields_owned(), GameState.field_limit()]
	_shop_rows.path.text = "흙길 (1칸 %d 코인)\n꾸미기에서 쭉 끌어서 깔고 없애요" % GameData.PATH_PRICE
	_shop_rows.fertilizer.text = "비료 (영양분 +%d)\n가방에 %d개" % [GameState.fertilizer_amount(), GameState.inventory.get("fertilizer", 0)]
	if GameState.level < GameData.FERTILIZER_LEVEL:
		_shop_rows.fertilizer.text = "비료 (영양분 +%d)\nLv.%d 해금" % [GameData.FERTILIZER_AMOUNT, GameData.FERTILIZER_LEVEL]
	for ob in GameData.OX_BREED_ORDER:
		if ob == "basic":
			continue
		var oi: Dictionary = GameData.OX_BREEDS[ob]
		var have_better: bool = GameData.OX_BREED_ORDER.find(GameState.ox_breed) >= GameData.OX_BREED_ORDER.find(ob)
		var ost: String
		if GameState.ox_owned and GameState.ox_breed == ob:
			ost = "농장에서 일하고 있어요"
		elif GameState.level < int(oi.level):
			ost = "Lv.%d 해금 · %s" % [oi.level, oi.desc]
		elif not GameState.ox_owned:
			ost = "먼저 쟁기 소를 데려와요"
		else:
			ost = "%s (지금 소와 바꿔요)" % oi.desc
		_shop_rows["ox_" + ob].text = "%s\n%s" % [oi.name, ost]
		var obb: Button = _shop_rows["btn_ox_" + ob]
		obb.text = ("데려옴" if GameState.ox_breed == ob else "-") if have_better and GameState.ox_owned else "%d 코인" % oi.price
		obb.disabled = have_better and GameState.ox_owned
		obb.modulate.a = 1.0 if GameState.ox_owned and not have_better and GameState.level >= int(oi.level) else 0.5
	var ox_b: Button = _shop_rows.btn_ox
	var ox_lv: int = int(GameState.research_info("ox").level)
	if GameState.ox_owned:
		_shop_rows.ox.text = "쟁기 소\n%s" % ("농장에서 밭을 갈고 있어요" if GameState.ox_breed == "basic" else "더 좋은 소로 바꿨어요")
	elif GameState.researched("ox"):
		_shop_rows.ox.text = "쟁기 소\n수확한 밭을 알아서 갈아 줘요"
	elif GameState.level < ox_lv:
		_shop_rows.ox.text = "쟁기 소\nLv.%d 해금 · 연구소에서 연구" % ox_lv
	else:
		_shop_rows.ox.text = "쟁기 소\n연구소에서 '소 쟁기질'을 먼저 연구해요"
	ox_b.text = "데려옴" if GameState.ox_owned else "%d 코인" % GameData.OX_PRICE
	ox_b.disabled = GameState.ox_owned
	ox_b.modulate.a = 1.0 if GameState.researched("ox") and not GameState.ox_owned else 0.5
	# 소 쟁기질 연구를 마치고 아직 안 샀으면 반짝여요
	var ox_hot: bool = GameState.researched("ox") and not GameState.ox_owned
	ox_b.modulate = Color(1, 1, 1, ox_b.modulate.a).lerp(Color(1.5, 1.35, 0.6, 1), (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)) if ox_hot else 0.0)
	for kind in GameData.BUILDING_ORDER:
		var bi: Dictionary = GameData.BUILDING_INFO[kind]
		var b: Button = _shop_rows["btn_bld_" + kind]
		var multi: bool = kind in GameData.MULTI_BUILDINGS
		var built := GameState.has_building(kind) and not multi
		var state: String = "지었어요" if built else ("Lv.%d 해금" % bi.level if GameState.level < int(bi.level) else bi.desc)
		if multi and GameState.has_building(kind):
			var an: Dictionary = GameData.ANIMALS["chicken" if kind == "coop" else "cow"]
			state = "%d개 있어요 · 하나 더 지으면 %s %d마리 더" % [GameState.building_count(kind), an.name, int(an.max) + GameState.upgrade_bonus(kind)]
		_shop_rows["bld_" + kind].text = "%s\n%s" % [GameData.BUILDING_NAMES[kind], state]
		b.text = "완료" if built else "%d 코인" % bi.price
		b.disabled = built
		b.modulate.a = 1.0 if GameState.can_build(kind) == "" else 0.5
		# 체험 퀘스트가 짓기를 가리키면 그 건물 줄을 반짝여요
		var hot: bool = kind == str(GameState.current_tip().get("build", ""))
		b.modulate = Color(1, 1, 1, b.modulate.a).lerp(Color(1.5, 1.35, 0.6, 1), (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)) if hot else 0.0)
	for kind in GameData.UPGRADE_ORDER:
		var u: Dictionary = GameState.next_upgrade(kind)
		var ub: Button = _shop_rows["btn_upg_" + kind]
		var total: int = GameData.UPGRADES[kind].size()
		if u.is_empty():
			var last: Dictionary = GameData.UPGRADES[kind][total - 1]
			_shop_rows["upg_" + kind].text = "%s\n끝까지 했어요" % str(last.name).replace(" 3단계", "").replace(" 2단계", "").replace(" 1단계", "")
			ub.text = "완료"
			ub.disabled = true
			ub.modulate.a = 1.0
			continue
		var ust: String = u.desc
		if not GameState.has_building(kind):
			ust = "%s 먼저 지어요" % GameState.josa(GameData.BUILDING_NAMES[kind], "을를")
		elif GameState.level < int(u.level):
			ust = "Lv.%d 해금 · %s" % [int(u.level), u.desc]
		elif u.has("research") and not GameState.researched(str(u.research)):
			ust = "연구 '%s' 필요" % GameState.research_name(str(u.research))
		_shop_rows["upg_" + kind].text = "%s%s\n%s" % [u.name, "" if total == 1 else " (%d/%d)" % [GameState.upgrade_level(kind) + 1, total], ust]
		ub.text = "%d 코인" % int(u.price)
		ub.disabled = false
		ub.modulate.a = 1.0 if GameState.can_upgrade(kind) == "" else 0.5
	var xf_why: String = GameState.can_buy_extra_field()
	if GameState.level < GameData.EXTRA_FIELD_LEVEL:
		_shop_rows.extra_field.text = "밭 더 사기 (코인)\nLv.%d 해금 · 레벨 한도보다 밭을 더 가져요" % GameData.EXTRA_FIELD_LEVEL
	elif GameState.bought_fields >= GameData.EXTRA_FIELD_MAX:
		_shop_rows.extra_field.text = "밭 더 사기\n더 살 수 있는 밭이 없어요"
	else:
		_shop_rows.extra_field.text = "밭 더 사기 (코인, 살수록 비싸져요)\n산 밭 %d / %d칸" % [GameState.bought_fields, GameData.EXTRA_FIELD_MAX]
	_shop_rows.btn_extra_field.text = "%d 코인" % GameState.extra_field_price()
	_shop_rows.btn_extra_field.modulate.a = 1.0 if xf_why == "" else 0.5
	for id in GameData.DECO_ORDER:
		var d: Dictionary = GameData.DECOS[id]
		var have: int = GameState.inventory.get(id, 0)
		var need_r: bool = d.has("research") and not GameState.researched(d.research)
		var state: String = ("Lv.%d 해금" % d.level) if GameState.level < d.level else ("연구소에서 연구" if need_r else "가방에 %d개" % have)
		_shop_rows[id].text = "%s\n%s" % [d.name, state]
		_shop_rows["btn_" + id].text = "%d 코인" % GameState.deco_price(id)
		_shop_rows["btn_" + id].modulate.a = 1.0 if GameState.level >= d.level and not need_r else 0.5
	for kind in GameData.ANIMALS:
		var a: Dictionary = GameData.ANIMALS[kind]
		var n: int = GameState.animals_of(kind).size()
		var mx: int = GameState.animal_max(kind)
		var home_name: String = GameData.BUILDING_NAMES[a.home]
		for br in ["basic"]:
			var bi: Dictionary = GameData.ANIMAL_BREEDS[kind][br]
			var key: String = "ani_" + kind + ("" if br == "basic" else "_" + br)
			var lv: int = maxi(int(a.unlock_level), int(bi.level))
			var gr: Dictionary = GameData.BREED_GRADES[int(bi.grade)]
			var state: String
			if GameState.level < lv:
				state = "Lv.%d 해금%s" % [lv, (" · " + bi.desc) if bi.has("desc") else ""]
			elif not GameState.has_building(a.home):
				state = "%s을(를) 먼저 지어요" % home_name
			elif br != "basic":
				state = "%s · %s에 %d / %d마리" % [bi.desc, home_name, n, mx]
			else:
				state = "%s에 %d / %d마리 · %s을(를) 줘요" % [home_name, n, mx, GameData.PRODUCTS[a.product].name]
			_shop_rows[key].text = "%s %s\n%s" % [bi.name, gr.star, state]
			_shop_rows[key].get_parent().get_child(0).modulate = _breed_tint(kind, br)
			var ab: Button = _shop_rows["btn_" + key]
			ab.disabled = false
			ab.text = "가득" if GameState.animal_space(kind) <= 0 and GameState.has_building(a.home) else "%d 코인" % GameState.breed_price(kind, br)
			ab.modulate.a = 1.0 if GameState.can_buy_animal(kind, br) == "" else 0.5
	_shop_rows.market_coins.text = "코인 %d  " % GameState.coins
	if _market_layer.visible:
		_update_market()


func _popup(root: Control, title_text: String, width: float) -> Array:
	## 가운데 창 + 뒤 어두운 판. [layer, 내용 상자, 머리줄] 을 돌려줘요
	var layer := Control.new()
	root.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			layer.visible = false)
	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(22)
	win.add_theme_stylebox_override("panel", sb)
	layer.add_child(win)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	win.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _close_button()
	close.pressed.connect(func(): layer.visible = false)
	head.add_child(close)
	win.custom_minimum_size.x = width
	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BOTH
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return [layer, box, head]


func _build_levels_window(root: Control) -> void:
	## 레벨 해금표: 레벨마다 무엇이 열리는지. 왼쪽 위 레벨 막대를 누르면 열려요
	var p := _popup(root, "레벨 해금표", 820)
	_levels_layer = p[0]
	var scroll := ScrollContainer.new()
	_levels_scroll = scroll
	scroll.custom_minimum_size = Vector2(800, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p[1].add_child(scroll)
	_levels_box = VBoxContainer.new()
	_levels_box.add_theme_constant_override("separation", 6)
	_levels_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_levels_box)


func _open_levels() -> void:
	for c in _levels_box.get_children():
		c.queue_free()
	var lv: int = GameState.level
	var head := Label.new()
	head.add_theme_color_override("font_color", INK)
	head.add_theme_constant_override("outline_size", 0)
	head.add_theme_font_size_override("font_size", 22)
	if lv >= GameData.MAX_LEVEL:
		head.text = "최고 레벨이에요! 모든 것이 열렸어요"
	else:
		head.text = "지금 Lv.%d · 다음 레벨까지 경험치 %d 남았어요" % [lv, GameData.LEVEL_XP[lv] - GameState.xp]
	_levels_box.add_child(head)
	for n in range(1, GameData.MAX_LEVEL + 1):
		var row := PanelContainer.new()
		var bg := Color("#ffe7a8") if n == lv else (Color("#f3ead6") if n < lv else Color("#ece6dc"))
		var sb := _round_style(bg, Color("#ffb020") if n == lv else Color(0, 0, 0, 0), 3, 16)
		sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)
		_levels_box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		row.add_child(h)
		var tag := Label.new()
		tag.custom_minimum_size.x = 130
		tag.add_theme_font_size_override("font_size", 26)
		tag.add_theme_constant_override("outline_size", 0)
		tag.add_theme_color_override("font_color", Color("#e08a00") if n == lv else (Color("#5a9a48") if n < lv else Color("#9a8a78")))
		var mark := "  (지금)" if n == lv else ("  ✓" if n < lv else "")
		tag.text = "Lv.%d%s\n" % [n, mark] + ("시작" if n == 1 else "경험치 %d" % GameData.LEVEL_XP[n - 1])
		tag.add_theme_font_size_override("font_size", 22)
		h.add_child(tag)
		var text := Label.new()
		text.text = " · ".join(GameData.level_unlocks(n))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_font_size_override("font_size", 21)
		text.add_theme_constant_override("outline_size", 0)
		text.add_theme_color_override("font_color", INK if n <= lv else Color("#8a7a6a"))
		h.add_child(text)
		if n == lv:
			_levels_scroll.ensure_control_visible.call_deferred(row)
	_levels_layer.visible = true


func _build_settings_window(root: Control) -> void:
	## 설정: 배경 음악, 효과음 켜고 끄기
	var p := _popup(root, "설정", 520)
	_settings_layer = p[0]
	var box: VBoxContainer = p[1]
	for kind in ["music", "sfx"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		box.add_child(row)
		var l := _ink_label("배경 음악" if kind == "music" else "효과음", 26)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := _shop_button("")
		b.custom_minimum_size.x = 130
		row.add_child(b)
		if kind == "music":
			_music_btn = b
			b.pressed.connect(func():
				Sfx.set_music(not Sfx.music_on)
				_refresh_settings())
		else:
			_sfx_btn = b
			b.pressed.connect(func():
				Sfx.set_sfx(not Sfx.sfx_on)
				_refresh_settings())
	# 글씨 크기: UI 전체(글씨, 버튼, 창)를 키워요. 폰은 '크게'가 기본
	var zrow := HBoxContainer.new()
	zrow.add_theme_constant_override("separation", 8)
	box.add_child(zrow)
	var zl := _ink_label("글씨 크기", 26)
	zl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zrow.add_child(zl)
	for i in Sfx.UI_SIZE_NAMES.size():
		var zb := _shop_button(Sfx.UI_SIZE_NAMES[i])
		zb.custom_minimum_size.x = 104
		zb.set_meta("ui_size", i)
		zrow.add_child(zb)
		_size_btns.append(zb)
		zb.pressed.connect(func():
			set_ui_size(i)
			_refresh_settings())
	if GameData.DEV_SPEED_ENABLED:
		# 테스트용 배속: 작물, 요리, 연구, 동물, 에너지 충전, 날짜가 모두 이만큼 빨리 흘러요
		box.add_child(_ink_label("배속 (테스트용)", 26))
		var srow := GridContainer.new()
		srow.columns = 4
		srow.add_theme_constant_override("h_separation", 8)
		srow.add_theme_constant_override("v_separation", 8)
		box.add_child(srow)
		for sp in GameData.DEV_SPEEDS:
			var sb := _shop_button("%d배" % int(sp))
			sb.custom_minimum_size.x = 110
			sb.set_meta("speed", sp)
			srow.add_child(sb)
			_speed_btns.append(sb)
			sb.pressed.connect(func():
				GameState.time_scale = sp
				show_message("배속 %d배" % int(sp) if sp > 1.0 else "배속 꺼짐 (1배)")
				_refresh_settings())
		# 테스트 버튼: 폰에서 Lv20 까지 빨리 가 보려고 (출시판에서는 사라져요)
		box.add_child(_ink_label("테스트 버튼", 26))
		var trow := HBoxContainer.new()
		trow.add_theme_constant_override("separation", 8)
		box.add_child(trow)
		for kind in ["level", "fill"]:
			var tb := _shop_button("레벨 +1" if kind == "level" else "에너지·코인 채우기")
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			trow.add_child(tb)
			tb.pressed.connect(func():
				if kind == "level":
					if GameState.level >= GameData.MAX_LEVEL:
						show_message("이미 최고 레벨이에요")
					else:
						_settings_layer.visible = false  # 레벨업 창이 보이게
						GameState.dev_level_up()
				else:
					GameState.dev_fill()
					show_message("에너지 가득, 코인 +%d" % GameData.DEV_COINS))
	var replay := _shop_button("처음 이야기 다시 보기")
	replay.pressed.connect(func():
		_settings_layer.visible = false
		show_intro())
	box.add_child(replay)
	var tour := _shop_button("화면 안내 다시 보기")
	tour.pressed.connect(func():
		_settings_layer.visible = false
		start_tour(true))
	box.add_child(tour)
	var newg := _shop_button("새 게임 (처음부터)")
	newg.add_theme_stylebox_override("normal", _round_style(Color("#ff8a5c"), Color.WHITE, 3, 26))
	newg.add_theme_stylebox_override("hover", _round_style(Color("#ff8a5c"), Color.WHITE, 3, 26))
	newg.pressed.connect(func():
		_settings_layer.visible = false
		_title_confirm.visible = true
		_title_confirm.move_to_front())
	box.add_child(newg)
	_settings_story_btns = [replay, tour, newg]
	var ver := _ink_label("해달 농장 %s" % ProjectSettings.get_setting("application/config/version", ""), 18)
	ver.add_theme_color_override("font_color", Color("#a08a70"))
	box.add_child(ver)


func _open_settings() -> void:
	_refresh_settings()
	for b in _settings_story_btns:
		b.visible = not _title.visible  # 타이틀 화면에서는 '다시 보기'를 숨겨요
	_settings_layer.visible = true
	_settings_layer.move_to_front()  # 타이틀 화면 위로


func _refresh_settings() -> void:
	for pair in [[_music_btn, Sfx.music_on], [_sfx_btn, Sfx.sfx_on]]:
		var b: Button = pair[0]
		var on: bool = pair[1]
		b.text = "켜짐" if on else "꺼짐"
		var st := _round_style(Color("#7cc650") if on else Color("#b8aa98"), Color.WHITE, 3, 26)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	for zb in _size_btns:
		var zon: bool = zb.get_meta("ui_size") == Sfx.ui_size
		var zst := _round_style(Color("#7cc650") if zon else Color("#b8aa98"), Color.WHITE, 3, 26)
		zb.add_theme_stylebox_override("normal", zst)
		zb.add_theme_stylebox_override("hover", zst)
	for sb in _speed_btns:
		var on: bool = is_equal_approx(GameState.time_scale, sb.get_meta("speed"))
		var st2 := _round_style(Color("#7cc650") if on else Color("#b8aa98"), Color.WHITE, 3, 26)
		sb.add_theme_stylebox_override("normal", st2)
		sb.add_theme_stylebox_override("hover", st2)


func _build_daily_window(root: Control) -> void:
	## 하루 할 일 3개 + 7일 출석 보상. 현실 날짜가 바뀌면 새로 나와요
	var p := _popup(root, "오늘의 할 일", 860)
	_daily_layer = p[0]
	_daily_box = VBoxContainer.new()
	_daily_box.add_theme_constant_override("separation", 10)
	p[1].add_child(_daily_box)


func _open_daily() -> void:
	GameState.tip_mark("daily")
	if GameState.tutorial_over:
		GameState.tours_seen["daily"] = true
	GameState.refresh_daily()
	_fill_daily()
	_daily_layer.visible = true


func _daily_sig() -> String:
	return "%s|%s|%s|%d|%d|%s|%d" % [GameState.quest_date, str(GameState.quests), GameState.quest_bonus_claimed, GameState.attend_count,
			GameState.story_chapter, GameState.story_seen, GameState.story_progress()] + str(GameState.trials)


func _fill_daily() -> void:
	_daily_layer.set_meta("sig", _daily_sig())
	for c in _daily_box.get_children():
		c.queue_free()
	_fill_story_row()
	_fill_trial_rows()
	# ----- 출석 -----
	_daily_box.add_child(_ink_label("출석 보상 (하루에 한 번)", 24))
	var cells := HBoxContainer.new()
	cells.add_theme_constant_override("separation", 8)
	_daily_box.add_child(cells)
	var ready := GameState.attend_ready()
	var pos := GameState.attend_day()  # 다음에 받을 칸
	var last := (GameState.attend_count - 1) % GameData.ATTEND_REWARDS.size()  # 마지막으로 받은 칸
	for i in GameData.ATTEND_REWARDS.size():
		var got := i < pos if ready else (GameState.attend_count > 0 and i <= last)
		var is_today := ready and i == pos
		var cell := PanelContainer.new()
		var bg := Color("#ffe7a8") if is_today else (Color("#dff0d0") if got else Color("#f3ead6"))
		var sb := _round_style(bg, Color("#ffb020") if is_today else Color(0, 0, 0, 0), 3, 14)
		sb.set_content_margin_all(6)
		cell.add_theme_stylebox_override("panel", sb)
		cell.custom_minimum_size = Vector2(108, 92)
		cells.add_child(cell)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(v)
		var day := _ink_label("%d일째%s" % [i + 1, "  ✓" if got else ""], 20)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(day)
		var rw := _ink_label(GameData.reward_text(GameData.ATTEND_REWARDS[i]).replace(" + ", "\n"), 17)
		rw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rw)
	if ready:
		var b := _shop_button("출석 보상 받기")
		b.pressed.connect(func():
			GameState.claim_attendance()
			_fill_daily())
		_daily_box.add_child(b)
	# ----- 하루 할 일 -----
	_daily_box.add_child(_ink_label("오늘의 할 일 (자정에 새로 나와요)", 24))
	for i in GameState.quests.size():
		var q: Dictionary = GameState.quests[i]
		var row := PanelContainer.new()
		var sb := _round_style(Color("#dff0d0") if q.claimed else Color("#f3ead6"), Color(0, 0, 0, 0), 0, 16)
		sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)
		_daily_box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(left)
		left.add_child(_ink_label(GameState.quest_text(q), 22))
		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 10)
		left.add_child(bar_row)
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.0
		bar.show_percentage = false
		bar.value = float(q.have) / q.need
		bar.custom_minimum_size = Vector2(300, 20)
		bar.add_theme_stylebox_override("background", _round_style(Color(0.18, 0.12, 0.08, 0.25), Color(0, 0, 0, 0), 0, 10))
		bar.add_theme_stylebox_override("fill", _round_style(Color("#7cc650"), Color(0, 0, 0, 0), 0, 10))
		bar_row.add_child(bar)
		bar_row.add_child(_ink_label("%d/%d · 보상 %s" % [q.have, q.need, GameData.reward_text(GameState.quest_reward(q))], 18))
		if q.claimed:
			h.add_child(_ink_label("받았어요 ✓", 22))
		elif q.have >= q.need:
			var b := _shop_button("보상 받기")
			var idx := i
			b.pressed.connect(func():
				GameState.claim_quest(idx)
				_fill_daily())
			h.add_child(b)
		else:
			_add_help_button(h, str(q.id))
	var bonus_row := HBoxContainer.new()
	bonus_row.add_theme_constant_override("separation", 12)
	_daily_box.add_child(bonus_row)
	var bl := _ink_label("3개를 다 하면 선물 상자: %s" % GameData.reward_text(GameData.DAILY_BONUS), 20)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus_row.add_child(bl)
	if GameState.quest_bonus_claimed:
		bonus_row.add_child(_ink_label("받았어요 ✓", 22))
	elif GameState.bonus_ready():
		var b := _shop_button("선물 받기")
		b.pressed.connect(func():
			GameState.claim_bonus()
			_fill_daily())
		bonus_row.add_child(b)


func _fill_story_row() -> void:
	## 할 일 창 맨 위: 지금 이야기 장과 목표
	var c := GameState.story_current()
	var row := PanelContainer.new()
	var ready := GameState.story_ready()
	var sb := _round_style(Color("#ffe7a8") if ready else Color("#e8f0f8"), Color("#ffb020") if ready else Color(0, 0, 0, 0), 3, 16)
	sb.set_content_margin_all(10)
	row.add_theme_stylebox_override("panel", sb)
	_daily_box.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)
	var face := TextureRect.new()
	face.texture = _story_face_texture("otter")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(70, 70)
	h.add_child(face)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	if c.is_empty():
		left.add_child(_ink_label("해달 이야기 · 끝", 22))
		left.add_child(_ink_label(GameData.STORY_DONE_TEXT, 18))
		return
	var num := GameState.story_chapter + 1
	if not GameState.story_available():
		left.add_child(_ink_label("해달 이야기 %d장 · %s" % [num, c.title], 22))
		left.add_child(_ink_label("Lv.%d 이 되면 이어져요" % c.level, 18))
		return
	if GameState.story_wait_call():
		# 1장은 할아버지에게 말을 걸어야 시작돼요
		left.add_child(_ink_label("해달 이야기 %d장 · %s" % [num, c.title], 22))
		left.add_child(_ink_label("거북 할아버지에게 가서 말 걸기", 18))
		_add_help_button(h, "talk_turtle")
		return
	if not GameState.story_seen:
		left.add_child(_ink_label("해달 이야기 %d장 · %s" % [num, c.title], 22))
		left.add_child(_ink_label("새 이야기가 있어요!", 18))
		var b := _shop_button("이야기 보기")
		b.pressed.connect(func():
			_daily_layer.visible = false
			show_story())
		h.add_child(b)
		return
	left.add_child(_ink_label("해달 이야기 %d장 · %s: %s" % [num, c.title, GameState.story_goal_text()], 22))
	var care := GameState.care_call()
	if care != "":
		# 1장: 순무가 목마르거나 잡초가 났어요. 먼저 돌봐 달라고 빨간 글씨로
		var cl := _ink_label("지금 급해요: %s" % GameData.CARE_CALLS[care].title, 18)
		cl.add_theme_color_override("font_color", Color("#d04030"))
		left.add_child(cl)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 10)
	left.add_child(bar_row)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.value = float(GameState.story_progress()) / int(c.need)
	bar.custom_minimum_size = Vector2(300, 20)
	bar.add_theme_stylebox_override("background", _round_style(Color(0.18, 0.12, 0.08, 0.25), Color(0, 0, 0, 0), 0, 10))
	bar.add_theme_stylebox_override("fill", _round_style(Color("#5aa0e0"), Color(0, 0, 0, 0), 0, 10))
	bar_row.add_child(bar)
	bar_row.add_child(_ink_label("%d/%d · 보상 %s" % [GameState.story_progress(), c.need, GameData.reward_text(c.reward)], 18))
	if ready:
		var b := _shop_button("보상 받기")
		b.pressed.connect(func():
			GameState.claim_story()
			_fill_daily())
		h.add_child(b)
	else:
		_add_help_button(h, str(c.goal))
		var again := _shop_button("다시 보기")
		again.pressed.connect(func():
			_daily_layer.visible = false
			show_story())
		h.add_child(again)


func _fill_trial_rows() -> void:
	## 체험 퀘스트: 새 기능이 열리면 한 번씩. 단계 표시 + '해 보기'(할아버지가 갈 곳을 짚어 줘요)
	for id in GameState.trials_open():
		var info := GameData.trial_info(id)
		var t: Dictionary = GameState.trials[id]
		var row := PanelContainer.new()
		var sb := _round_style(Color("#eaf6dc"), Color("#7cc650") if t.new else Color(0, 0, 0, 0), 3, 16)
		sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)
		_daily_box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		var face := TextureRect.new()
		face.texture = _story_face_texture(str(info.get("who", "turtle")))
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(70, 70)
		h.add_child(face)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(left)
		left.add_child(_ink_label("체험 · %s%s  (보상 %s)" % [info.title, "  NEW" if t.new else "", GameData.reward_text(info.reward)], 22))
		var parts := []
		for i in info.steps.size():
			var nm: String = info.steps[i].name
			parts.append(("✓ " + nm) if i < t.step else (("▶ " + nm) if i == t.step else nm))
		var st := _ink_label(" → ".join(parts), 18)
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.custom_minimum_size = Vector2(480, 0)
		left.add_child(st)
		var b := _shop_button("해 보기")
		b.add_theme_stylebox_override("normal", _round_style(Color("#5aa0e0"), Color.WHITE, 3, 18))
		b.add_theme_stylebox_override("hover", _round_style(Color("#6ab0f0"), Color.WHITE, 3, 18))
		var tid: String = id
		b.pressed.connect(func():
			GameState.trial_go(tid)
			_daily_layer.visible = false
			_focus_help())
		h.add_child(b)
		_tap_row(h, b)


func _add_help_button(h: Control, goal: String) -> void:
	## '어떻게?': 누르면 창을 닫고 거북 할아버지가 어디서 무엇을 하면 되는지 짚어 줘요
	if GameState.goal_help(goal).is_empty():
		return
	var b := _shop_button("어떻게?")
	b.add_theme_stylebox_override("normal", _round_style(Color("#5aa0e0"), Color.WHITE, 3, 18))
	b.add_theme_stylebox_override("hover", _round_style(Color("#6ab0f0"), Color.WHITE, 3, 18))
	b.pressed.connect(func():
		GameState.help_goal = goal
		_daily_layer.visible = false
		_focus_help())
	h.add_child(b)
	_tap_row(h, b)


func _tap_row(h: Control, b: Button) -> void:
	## 할 일 줄 아무 데나 눌러도 그 줄의 '어떻게?'/'해 보기'를 누른 것과 같아요 (2026-12-10 사용자)
	var row := h.get_parent() as Control
	if row == null:
		return
	row.mouse_filter = Control.MOUSE_FILTER_PASS  # 끌어서 창 넘기기(스크롤)는 그대로 돼요
	row.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				row.set_meta("press", e.global_position)
			elif row.has_meta("press") and e.global_position.distance_to(row.get_meta("press")) < 16.0:
				row.remove_meta("press")
				Sfx.play("click")
				b.pressed.emit())


func _focus_help() -> void:
	## 할 일에서 고른 목표의 갈 곳(부엌, 공판장...)으로 화면을 잠깐 옮겨요. 화살표는 farm.gd 가 그 위에 그려요
	var p := GameState.tip_target()
	if p.x < 0 or not GameState.tiles.has(p):
		return
	var t: Dictionary = GameState.tiles[p]
	var world := Iso.tile_center(p)
	if GameData.is_bld(t.ground):
		world = Iso.to_screen(GameState.building_center(t.ground)) + Vector2(0, -60)
	var pl := get_node_or_null("../Player")
	if pl != null:
		pl.peek_at(world)


func _on_cook(id: String) -> void:
	## 요리 버튼: 창을 닫고 해달이 화덕 앞에서 뚝딱뚝딱 만들어요
	if GameState.can_cook(id) != "":
		GameState.cook(id)  # 안 되는 이유 알림
		return
	_kitchen_layer.visible = false
	get_node("../Player").start_cook(id)


func _build_market_window(root: Control) -> void:
	## 공판장: '팔기' 탭(가방에 있는 것만, 개수 골라 팔기)과 '시세보기' 탭(일봉 차트)
	var p := _popup(root, "공판장", 1080)
	_market_layer = p[0]
	var coins := Label.new()
	coins.add_theme_font_size_override("font_size", 24)
	coins.add_theme_color_override("font_color", Color("#f0a020"))
	p[2].add_child(coins)
	p[2].move_child(coins, 1)
	_shop_rows["market_coins"] = coins
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	p[1].add_child(tabs)
	_mk_tab_sell = _shop_button("팔기")
	_mk_tab_sell.custom_minimum_size.x = 160
	_mk_tab_sell.pressed.connect(func(): _set_market_tab(false))
	tabs.add_child(_mk_tab_sell)
	_mk_tab_chart = _shop_button("시세보기")
	_mk_tab_chart.custom_minimum_size.x = 160
	_mk_tab_chart.pressed.connect(func(): _set_market_tab(true))
	tabs.add_child(_mk_tab_chart)
	var hint := _ink_label("  값은 하루(1분)마다 바뀌어요", 18)
	hint.modulate.a = 0.6
	tabs.add_child(hint)

	# ----- 팔기 탭 -----
	_mk_sell_page = HBoxContainer.new()
	_mk_sell_page.add_theme_constant_override("separation", 18)
	p[1].add_child(_mk_sell_page)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_mk_sell_page.add_child(sc)
	_mk_grid = GridContainer.new()
	_mk_grid.columns = 3
	_mk_grid.add_theme_constant_override("h_separation", 10)
	_mk_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(_mk_grid)
	_mk_empty = _ink_label("가방에 팔 물건이 없어요.\n작물을 키워 수확하거나\n닭장, 축사에서 달걀과 우유를 모아 와요", 24)
	_mk_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mk_empty.custom_minimum_size = Vector2(1036, 470)
	_mk_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mk_sell_page.add_child(_mk_empty)

	var panel := PanelContainer.new()
	var psb := _round_style(Color("#fbe9c4"), Color("#e0c08a"), 3, 22)
	psb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", psb)
	panel.custom_minimum_size = Vector2(410, 470)
	_mk_sell_page.add_child(panel)
	_mk_detail = VBoxContainer.new()
	_mk_detail.add_theme_constant_override("separation", 10)
	panel.add_child(_mk_detail)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_mk_detail.add_child(top)
	_mk_icon = TextureRect.new()
	_mk_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mk_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mk_icon.custom_minimum_size = Vector2(88, 88)
	top.add_child(_mk_icon)
	var tv := VBoxContainer.new()
	top.add_child(tv)
	_mk_name = _ink_label("", 30)
	tv.add_child(_mk_name)
	_mk_have = _ink_label("", 20)
	tv.add_child(_mk_have)
	_mk_price = RichTextLabel.new()
	_mk_price.bbcode_enabled = true
	_mk_price.fit_content = true
	_mk_price.scroll_active = false
	_mk_price.add_theme_font_size_override("normal_font_size", 22)
	_mk_price.add_theme_color_override("default_color", INK)
	_mk_detail.add_child(_mk_price)
	_shop_section(_mk_detail, "몇 개 팔까요?")
	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 12)
	_mk_detail.add_child(qrow)
	var minus := _shop_button("-")
	minus.custom_minimum_size = Vector2(64, 60)
	minus.add_theme_font_size_override("font_size", 32)
	minus.pressed.connect(func(): _market_add(-1))
	qrow.add_child(minus)
	var qbox := PanelContainer.new()
	var qsb := _round_style(Color.WHITE, Color("#e0c08a"), 3, 18)
	qbox.add_theme_stylebox_override("panel", qsb)
	qbox.custom_minimum_size = Vector2(130, 60)
	qrow.add_child(qbox)
	_mk_count = _ink_label("1", 34)
	_mk_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mk_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qbox.add_child(_mk_count)
	var plus := _shop_button("+")
	plus.custom_minimum_size = Vector2(64, 60)
	plus.add_theme_font_size_override("font_size", 32)
	plus.pressed.connect(func(): _market_add(1))
	qrow.add_child(plus)
	var quick := HBoxContainer.new()
	quick.alignment = BoxContainer.ALIGNMENT_CENTER
	quick.add_theme_constant_override("separation", 8)
	_mk_detail.add_child(quick)
	for q in [["+10", 10], ["절반", -2], ["전부", -1]]:
		var qb := _shop_button(q[0])
		qb.custom_minimum_size = Vector2(96, 46)
		var st := _round_style(Color("#c8b89a"), Color.WHITE, 3, 23)
		qb.add_theme_stylebox_override("normal", st)
		qb.add_theme_stylebox_override("hover", st)
		var v: int = q[1]
		qb.pressed.connect(func(): _market_quick(v))
		quick.add_child(qb)
	_mk_total = _ink_label("", 26)
	_mk_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mk_detail.add_child(_mk_total)
	var sell := _shop_button("팔기")
	sell.custom_minimum_size = Vector2(0, 64)
	sell.add_theme_font_size_override("font_size", 30)
	var ss := _round_style(Color("#ff9a3c"), Color.WHITE, 4, 32)
	var ss2 := _round_style(Color("#e57e20"), Color.WHITE, 4, 32)
	sell.add_theme_stylebox_override("normal", ss)
	sell.add_theme_stylebox_override("hover", ss)
	sell.add_theme_stylebox_override("pressed", ss2)
	sell.pressed.connect(_market_sell)
	_mk_detail.add_child(sell)

	# ----- 시세보기 탭 -----
	_mk_chart_page = HBoxContainer.new()
	_mk_chart_page.add_theme_constant_override("separation", 14)
	p[1].add_child(_mk_chart_page)
	var lsc := ScrollContainer.new()
	lsc.custom_minimum_size = Vector2(290, 470)
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_mk_chart_page.add_child(lsc)
	_mk_list = VBoxContainer.new()
	_mk_list.add_theme_constant_override("separation", 6)
	_mk_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(_mk_list)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mk_chart_page.add_child(rv)
	_mk_chart_head = RichTextLabel.new()
	_mk_chart_head.bbcode_enabled = true
	_mk_chart_head.fit_content = true
	_mk_chart_head.scroll_active = false
	_mk_chart_head.add_theme_font_size_override("normal_font_size", 24)
	_mk_chart_head.add_theme_color_override("default_color", INK)
	rv.add_child(_mk_chart_head)
	_mk_chart = Control.new()
	_mk_chart.set_script(load("res://scripts/price_chart.gd"))
	_mk_chart.custom_minimum_size = Vector2(740, 340)
	rv.add_child(_mk_chart)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	rv.add_child(foot)
	_mk_chart_info = _ink_label("", 18)
	_mk_chart_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_mk_chart_info)
	_mk_go_sell = _shop_button("팔러 가기")
	_mk_go_sell.custom_minimum_size.x = 140
	_mk_go_sell.pressed.connect(func():
		_mk_item = _mk_chart_item
		for key in _sellable_items():  # 작물이면 가장 좋은 등급부터
			if _mkg_split(key)[0] == _mk_chart_item:
				_mk_item = key
				break
		_mk_qty = 1
		_set_market_tab(false))
	foot.add_child(_mk_go_sell)
	_set_market_tab(false)


func _open_market() -> void:
	_market_layer.visible = true
	_set_market_tab(false)


func _set_market_tab(chart: bool) -> void:
	_mk_chart_tab = chart
	_mk_sell_page.visible = not chart
	_mk_chart_page.visible = chart
	for b in [_mk_tab_sell, _mk_tab_chart]:
		var sel: bool = (b == _mk_tab_chart) == chart
		var st := _round_style(Color("#7cc650") if sel else Color("#c8b89a"), Color.WHITE, 3, 26)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	_mk_sig = ""
	if chart:
		var items: Array = GameState.market_items()
		if not items.has(_mk_chart_item) and not items.is_empty():
			_mk_chart_item = items[0]
	_update_market()


func _change_bb(ch: float) -> String:
	## 어제보다: 빨강 ▲ 오름, 파랑 ▼ 내림
	if absf(ch) < 0.005:
		return "[color=#8a7a6a]- 0%[/color]"
	if ch > 0.0:
		return "[color=#e8483c]▲ %.1f%%[/color]" % (ch * 100.0)
	return "[color=#3a78d8]▼ %.1f%%[/color]" % (-ch * 100.0)


func _sellable_items() -> Array:
	## 팔 수 있는 것. 작물은 등급마다 따로: "turnip#2" (상), "turnip#1" (중), "turnip#0" (하)
	var out := []
	for id in GameData.CROP_ORDER + GameData.PRODUCT_ORDER:
		if GameState.inventory.get(id, 0) <= 0:
			continue
		if GameData.CROPS.has(id):
			var g: Array = GameState.grade_counts(id)
			for k in [2, 1, 0]:
				if g[k] > 0:
					out.append("%s#%d" % [id, k])
		else:
			out.append(id)
	return out


func _mkg_split(key: String) -> Array:
	## "turnip#2" -> ["turnip", 2], "egg" -> ["egg", -1]
	var i := key.find("#")
	if i < 0:
		return [key, -1]
	return [key.substr(0, i), int(key.substr(i + 1))]


func _mkg_have(key: String) -> int:
	var k := _mkg_split(key)
	if k[1] < 0:
		return GameState.inventory.get(k[0], 0)
	return GameState.grade_counts(k[0])[k[1]]


func _mkg_price(key: String) -> int:
	var k := _mkg_split(key)
	return GameState.sell_price(k[0], 1 if k[1] < 0 else k[1])


func _mkg_label(key: String) -> String:
	var k := _mkg_split(key)
	if k[1] < 0:
		return GameData.item_name(k[0])
	return "%s (%s)" % [GameData.item_name(k[0]), GameData.GRADE_NAMES[k[1]]]


func _update_market() -> void:
	## 열려 있는 동안 매 프레임: 목록은 바뀔 때만 다시 만들고, 글자는 그때그때
	var day: int = GameState.day_index()
	if _mk_chart_tab:
		var sig := "c%d|%d|%s" % [day, GameState.level, _mk_chart_item]
		if sig != _mk_sig:
			_mk_sig = sig
			_fill_market_chart()
		return
	var items := _sellable_items()
	var parts := []
	for id in items:
		parts.append("%s:%d" % [id, _mkg_have(id)])
	var sig2 := "s%d|%d|%s|%s" % [day, GameState.level, _mk_item, ",".join(parts)]
	if sig2 == _mk_sig:
		return
	_mk_sig = sig2
	if not items.has(_mk_item):
		_mk_item = items[0] if not items.is_empty() else ""
		_mk_qty = 1
	_mk_empty.visible = items.is_empty()
	_mk_grid.get_parent().visible = not items.is_empty()
	_mk_detail.get_parent().visible = not items.is_empty()
	for c in _mk_grid.get_children():
		c.queue_free()
	for id in items:
		_mk_grid.add_child(_market_card(id))
	_refresh_market_detail()


func _market_card(key: String) -> Button:
	## 팔기 탭의 품목 칸: 그림, 이름(작물은 등급), 가진 개수, 오늘 값과 어제보다 몇 %
	var id: String = _mkg_split(key)[0]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, 104)
	var sel: bool = key == _mk_item
	var st := _round_style(Color("#fff0c8") if sel else Color.WHITE, Color("#ffb020") if sel else Color("#e8d8b8"), 4 if sel else 2, 18)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st)
	b.pressed.connect(func():
		Sfx.play("click")
		_mk_item = key
		_mk_qty = 1
		_mk_sig = "")
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/item_%s.png" % id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(64, 64)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var nm := _ink_label("%s x%d" % [_mkg_label(key), _mkg_have(key)], 20)
	v.add_child(nm)
	var pr := RichTextLabel.new()
	pr.bbcode_enabled = true
	pr.fit_content = true
	pr.scroll_active = false
	pr.autowrap_mode = TextServer.AUTOWRAP_OFF
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.custom_minimum_size.x = 110
	pr.add_theme_font_size_override("normal_font_size", 17)
	pr.add_theme_color_override("default_color", INK)
	pr.text = "%d코인\n%s" % [_mkg_price(key), _change_bb(GameState.market_change(id))]
	v.add_child(pr)
	return b


func _refresh_market_detail() -> void:
	if _mk_item == "":
		return
	var have: int = _mkg_have(_mk_item)
	_mk_qty = clampi(_mk_qty, 1, maxi(1, have))
	var price: int = _mkg_price(_mk_item)
	var k := _mkg_split(_mk_item)
	_mk_icon.texture = load("res://assets/art/item_%s.png" % k[0])
	_mk_name.text = _mkg_label(_mk_item)
	_mk_have.text = "가방에 %d개" % have
	var gtxt := ""
	if k[1] >= 0:
		gtxt = "\n[font_size=18]%s 등급: 시세 x%.1f  (상 x%.1f · 중 x1 · 하 x%.1f)[/font_size]" % [
				GameData.GRADE_NAMES[k[1]], GameData.GRADE_MULT[k[1]], GameData.GRADE_MULT[2], GameData.GRADE_MULT[0]]
	_mk_price.text = "오늘 시세  개당 [b]%d[/b] 코인\n어제보다 %s%s" % [price, _change_bb(GameState.market_change(k[0])), gtxt]
	_mk_count.text = "%d" % _mk_qty
	_mk_total.text = "받을 코인  %d" % (_mk_qty * price)


func _market_add(d: int) -> void:
	_mk_qty += d
	_refresh_market_detail()


func _market_quick(v: int) -> void:
	var have: int = _mkg_have(_mk_item)
	if v == -1:
		_mk_qty = have
	elif v == -2:
		_mk_qty = maxi(1, have / 2)
	else:
		_mk_qty = v if _mk_qty == 1 else _mk_qty + v
	_refresh_market_detail()


func _market_sell() -> void:
	if _mk_item == "":
		return
	var k := _mkg_split(_mk_item)
	GameState.sell(k[0], _mk_qty, k[1])
	_mk_qty = 1
	_mk_sig = ""


func _fill_market_chart() -> void:
	for c in _mk_list.get_children():
		c.queue_free()
	for id in GameState.market_items():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(270, 58)
		var sel: bool = id == _mk_chart_item
		var st := _round_style(Color("#fff0c8") if sel else Color.WHITE, Color("#ffb020") if sel else Color("#e8d8b8"), 3 if sel else 2, 14)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		b.pressed.connect(func():
			Sfx.play("click")
			_mk_chart_item = id
			_mk_sig = "")
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 6)
		b.add_child(h)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 6
		var icon := TextureRect.new()
		icon.texture = load("res://assets/art/item_%s.png" % id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(46, 46)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(icon)
		var nm := _ink_label(GameData.item_name(id), 19)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var pr := RichTextLabel.new()
		pr.bbcode_enabled = true
		pr.fit_content = true
		pr.scroll_active = false
		pr.autowrap_mode = TextServer.AUTOWRAP_OFF
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.custom_minimum_size.x = 104
		pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pr.add_theme_font_size_override("normal_font_size", 16)
		pr.add_theme_color_override("default_color", INK)
		pr.text = "%d코인\n%s" % [GameState.sell_price(id), _change_bb(GameState.market_change(id))]
		h.add_child(pr)
		_mk_list.add_child(b)
	var id := _mk_chart_item
	_mk_chart.set_item(id)
	if id == "":
		return
	_mk_chart_head.text = "%s   오늘 [b]%d[/b] 코인   %s" % [GameData.item_name(id), GameState.sell_price(id), _change_bb(GameState.market_change(id))]
	var today: int = GameState.day_index()
	var c: Dictionary = GameState.market_candle(id, today)
	var hi := 0.0
	var lo := 1e9
	for d in range(maxi(0, today - GameData.MARKET_CHART_DAYS + 1), today + 1):
		var cl: float = GameState.market_close(id, d)
		hi = maxf(hi, cl)
		lo = minf(lo, cl)
	_mk_chart_info.text = "오늘  시가 %d · 고가 %d · 저가 %d · 종가 %d\n30일  최고 %d · 최저 %d   (빨강 오름, 파랑 내림, 노란 선 5일 평균)" % [
		roundi(c.o), roundi(c.h), roundi(c.l), roundi(c.c), roundi(hi), roundi(lo)]
	var have: int = GameState.inventory.get(id, 0)
	_mk_go_sell.visible = have > 0


# ---------- 처음 하는 사람 안내 ----------

const STICK_R := 70.0  # joystick.gd BASE_R 와 같게


func _update_stick() -> void:
	## 창이 열려 있으면 조이스틱을 숨기고, 안내 상자가 있으면 그 위로 올려요
	var vp := _root.size
	_stick.visible = not (_intro.visible or _title.visible or _levelup.visible or _story.visible or _result_layer.visible or _lab_layer.visible or _fest_layer.visible \
			or _raccoon_layer.visible or _talk_layer.visible or _shop_layer.visible or _kitchen_layer.visible or _market_layer.visible \
			or _bag_layer.visible or _daily_layer.visible or _settings_layer.visible or _home_layer.visible or _animal_layer.visible or _mate_layer.visible or _levels_layer.visible or _book_layer.visible or _fishing.visible)
	_stick.locked = _tour_layer.visible  # 안내 중엔 조이스틱을 눌러도 안내가 넘어가게
	var bottom := vp.y - 10.0
	# 떠다니는 조이스틱 구역: 왼쪽 아래. 흐릿한 동그라미는 엄지가 닿기 편한 화면 가로 1/4 쯤에 둬요
	var rx := maxf(14.0 + STICK_R, vp.x * 0.24)
	var zone := Vector2(rx + STICK_R + 40.0, STICK_R * 2.0 + 110.0)
	if _stick.size != zone:
		_stick.custom_minimum_size = zone
		_stick.size = zone
	_stick.rest = Vector2(rx, zone.y - STICK_R - 20.0)
	var sx := 0.0
	if _guide.visible:
		# 안내 상자는 조이스틱과 오른쪽 버튼 사이 아래에 둬요. 자리가 모자랄 때만 조이스틱을 위로 올려요
		var left := sx + _stick.size.x + 10.0
		var right := vp.x - 128.0
		# 화면이 좁으면 글 폭을 줄여서(줄은 늘고) 사이에 들어가게 해요
		var extra: float = _guide.size.x - _guide_text.size.x
		var tw: float = clampf(right - left - extra, 420.0, 620.0)
		if absf(_guide_text.custom_minimum_size.x - tw) > 2.0 or _guide_fit_text != _guide_text.text or _guide_fit_vp != vp \
				or not _guide.size.is_equal_approx(_guide.get_combined_minimum_size()):
			# 글 폭이나 글이 바뀌면 상자 크기를 새로 맞춰요 (앞 안내가 길었으면 상자가 큰 채로 남아 아래가 비고 옆으로 밀렸어요)
			_guide_fit_text = _guide_text.text
			_guide_fit_vp = vp
			_guide_text.custom_minimum_size.x = tw
			_guide.size = Vector2.ZERO
			_guide.reset_size()
		var w := _guide.size.x
		var gx := (left + right - w) * 0.5 if w <= right - left else (vp.x - w) * 0.5
		_guide.position = Vector2(maxf(8.0, gx), vp.y - _guide.size.y - 12.0)  # 늘 화면 아래에 붙여요
		if gx < sx + _stick.size.x:
			bottom = _guide.position.y - 4.0
	_stick.position = Vector2(sx, bottom - _stick.size.y)


func _update_guide_lift() -> void:
	## 처음 안내(심기·물·수확) 중 아래 안내 상자가 가리키는 밭을 덮으면 화면을 내려서 밭이 상자 위로 보이게 해요
	## (플레이 평가 2026-12-03: 첫 안내창이 아래쪽 밭을 가렸어요)
	var player = get_node_or_null("../Player")
	if player == null:
		return
	var lift := 0.0
	if _guide.visible and _tutorial_running and GameState.placing_building == "":
		var tt := GameState.tutorial_target()
		if tt.x >= 0:
			var zoom: float = player.camera.zoom.y
			var screen: Vector2 = _to_ui(get_viewport().get_canvas_transform() * Iso.tile_center(tt))
			# 지금 내려간 만큼을 빼고 원래 자리를 구해요
			var y0: float = screen.y + player.lift_applied * zoom / _ui_scale
			var guide_top: float = _guide.position.y
			var need: float = y0 + 90.0 - guide_top  # 밭과 작물 말풍선까지 보이게 조금 여유
			if need > 0.0:
				lift = need * _ui_scale / zoom
	player.guide_lift = lift


func _build_guide(root: Control) -> void:
	## 화면 아래 가운데 안내 상자: 큰 얼굴 + 이름 + 지금 할 일 + 건너뛰기 (이웃과 대화하는 상자와 같은 모양)
	_guide = PanelContainer.new()
	var sb := _round_style(Color(1.0, 0.957, 0.863, 0.97), Color("#7a4c30"), 4, 24)
	sb.content_margin_left = 14
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 6
	_guide.add_theme_stylebox_override("panel", sb)
	root.add_child(_guide)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_guide.add_child(row)
	var face := TextureRect.new()
	face.texture = load("res://assets/art/turtle_portrait.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(108, 108)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	_guide_face = face
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_guide_name = Label.new()
	_guide_name.add_theme_font_size_override("font_size", 22)
	_guide_name.add_theme_color_override("font_color", Color("#5a9a48"))
	_guide_name.add_theme_constant_override("outline_size", 0)
	col.add_child(_guide_name)
	_guide_text = _ink_label("", 23)
	_guide_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_text.custom_minimum_size = Vector2(550, 0)
	col.add_child(_guide_text)
	var skip := Button.new()
	skip.text = "안내 건너뛰기"
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.add_theme_font_size_override("font_size", 19)
	skip.add_theme_color_override("font_color", Color("#a07050"))
	skip.add_theme_color_override("font_hover_color", Color("#7a4c30"))
	skip.add_theme_constant_override("outline_size", 0)
	skip.pressed.connect(func():
		if _guide_tip != "":
			GameState.tip_mark(_guide_tip)
		elif _guide_ok != "":
			Sfx.play("click")
			GameState.tutorial_ok(_guide_ok)
		else:
			GameState.finish_tutorial(false))
	_guide_skip = skip
	col.add_child(skip)
	_guide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_guide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_guide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)

	_guide.visible = false


func _keep_words(text: String) -> String:
	## 한글 낱말 가운데서 줄이 끊기지 않게 글자 사이에 '붙여 쓰기' 표시(보이지 않음)를 넣어요
	var out := ""
	for i in text.length():
		var c := text[i]
		out += c
		if i + 1 < text.length() and c != " " and c != "\n" and text[i + 1] != " " and text[i + 1] != "\n":
			out += "\u2060"
	return out


func _set_guide_who(who: String) -> void:
	_guide_face.texture = _story_face_texture(who)
	_guide_name.text = GameData.SPEAKER_NAMES.get(who.get_slice(":", 0), "")


func _update_guide(delta: float) -> void:
	var busy := GameState.edit_mode or GameState.placing_field or GameState.placing_deco != "" or _intro.visible or _title.visible or _levelup.visible or _tour_layer.visible or _story.visible or _result_layer.visible or _lab_layer.visible or _fest_layer.visible or _raccoon_layer.visible or _talk_layer.visible or _shop_layer.visible or _kitchen_layer.visible \
			or _market_layer.visible or _bag_layer.visible or _daily_layer.visible or _settings_layer.visible or _home_layer.visible or _animal_layer.visible or _mate_layer.visible or _levels_layer.visible or _book_layer.visible or _fishing.visible
	var step := GameState.tutorial_step()
	# 심기·물 주기 같은 도구를 쓰거나 건물을 놓는 중에는 다른 안내를 미뤄 둬요 (다 하고 나면 떠요)
	var tool_busy := GameState.brush != "" or GameState.placing_building != ""
	var tool_step: bool = not step.is_empty() and (step.id in ["plant", "plant_more", "water", "harvest"] or (step.id == "build" and GameState.placing_building != ""))
	_maybe_context_tour(busy or tool_busy, step, delta)
	if step.is_empty():
		if _tutorial_running and GameState.tutorial_done.get("harvest", false) and _end_wait < END_TALK_DELAY:
			# 첫 수확 순간(등급 뱃지, +XP)을 먼저 보고 나서 인사해요 (플레이 평가 2026-12-03: 수확 화면을 덮었어요)
			_end_wait += delta
			_guide.visible = false
			return
		if _tutorial_running:
			# 방금 다 끝냈어요: 할아버지와 셰프가 마지막 인사를 해요 (건너뛰었으면 짧게)
			_tutorial_running = false
			_set_guide_who("turtle")
			if GameState.tutorial_done.get("harvest", false) and not _story.visible:
				# 인사가 끝나면 잠깐 쉬었다가 이야기 1장과 다른 안내가 하나씩 나와요 (겹치지 않게)
				play_talk(NpcData.TUTORIAL_END, "", func():
					_story_rest = 4.0
					_tour_rest = maxf(_tour_rest, 8.0))
			else:
				_guide_text.text = _keep_words(GameData.TUTORIAL_DONE_TEXT)
				_guide_done_time = 6.0
		if GameState.snack_pending and not busy:
			# 부엌 전 에너지가 처음 바닥났어요: 할아버지가 구운 순무를 나눠 주고, 가방에서 먹는 법을 짚어 줘요
			GameState.snack_pending = false
			GameState.brush = ""
			get_node("../Player").queue.clear()
			play_talk(NpcData.SNACK_TALK, "", func():
				if not GameState.tours_seen.has("bag"):
					start_context_tour(["bag"]))
			return
		if GameState.trial_done_text != "" and not busy and not tool_busy:
			# 체험 퀘스트를 마쳤어요: 할아버지 마무리 한마디
			_set_guide_who(GameState.trial_done_who)
			_guide_text.text = _keep_words(GameState.trial_done_text)
			GameState.trial_done_text = ""
			_guide_done_time = 7.0
		if _guide_done_time > 0.0:
			_guide_done_time -= delta
			_guide_tip = ""
			_guide_skip.visible = false
			_guide.visible = not busy and not tool_busy
			return
		# 새 기능 안내: 레벨이 되면 하나씩 보여 줘요
		var tip := GameState.current_tip()
		_guide_tip = "" if tip.is_empty() else tip.id
		_guide_ok = ""
		if not tip.is_empty():
			_set_guide_who("turtle")
			_guide_text.text = _keep_words(tip.text)
			_guide_skip.text = "알겠어요"
			_guide_skip.visible = true
		_guide.visible = not tip.is_empty() and not busy and not tool_busy and not _levelup.visible
		_pulse_ui("" if tip.is_empty() or not _guide.visible else str(tip.target))
		return
	_tutorial_running = true
	var tt_talk: Dictionary = NpcData.TUTORIAL_TALK.get(step.id, {})
	if step.id == "harvest" and GameState.tutorial_done.get("water_by_rain", false):
		tt_talk = NpcData.TUTORIAL_TALK.harvest_rain  # 물 주기를 비가 대신했어요
	_set_guide_who(str(tt_talk.get("who", "turtle")))
	if not busy and not tool_busy and not tt_talk.is_empty() and not GameState.tutorial_talked.get(step.id, false):
		# 이 단계를 시작하기 전에 대화부터 나눠요 (한 번만)
		GameState.tutorial_talked[step.id] = true
		if step.id == "cook":
			GameState.chef_met = true  # 부엌을 짓자마자 펠 셰프가 날아와요
		GameState.save_game()
		_guide.visible = false
		play_talk(tt_talk.lines, "")
		return
	_guide_tip = ""
	_guide_ok = step.id if step.get("ok", false) else ""
	_guide_skip.text = "알겠어요" if _guide_ok != "" else "안내 건너뛰기"
	_guide_skip.visible = true
	var text: String = step.text.replace("{regen}", str(int(round(GameState.energy_regen_seconds()))))
	if step.id == "harvest":
		var tt := GameState.tutorial_target()
		if tt.x >= 0 and not GameState.is_ready(GameState.tiles[tt]):
			var left := int(ceil(GameState.time_left(GameState.tiles[tt])))
			text += "\n(다 자라기까지 %d분 %d초. 물이 마르면 다시 줘야 해요)" % [left / 60, left % 60]
	elif step.id == "eat" and GameState.energy >= GameState.food_cap():
		text += "\n(배가 불러서 못 먹어요. 일을 좀 하고 와요)"
	elif step.id == "build" and GameState.placing_building != "":
		text = "좋아! 부엌을 손가락으로 끌어서 마음에 드는 풀밭에 놓고, '여기에 짓기'를 누르게."
	elif step.id == "cook_slow" and GameState.cooking.recipe == "" and GameState.inventory.get("turnip", 0) < 2:
		text += "\n(순무가 2개 필요해요. 모자라면 밭에서 더 키워요)"
	elif step.id == "collect" and GameState.cooking.recipe != "" and GameState.cooking.left > 0.0:
		text += "\n(다 익기까지 %d초)" % int(ceil(GameState.cooking.left))
	elif step.id == "sell" and GameState.inventory.get("turnip", 0) + GameState.inventory.get("potato", 0) + GameState.inventory.get("pumpkin", 0) == 0:
		text += "\n(팔 작물이 없으면 하나 더 키워서 와요)"
	_guide_text.text = _keep_words(text)
	_guide.visible = (not busy and (not tool_busy or tool_step)) or (step.id == "build" and GameState.placing_building != "")
	_pulse_ui(str(step.get("ui", "")) if _guide.visible and GameState.placing_building == "" else "")


func _maybe_context_tour(busy: bool, step: Dictionary, delta: float) -> void:
	## 필요해진 순간에 거북 할아버지가 화면을 짚어 줘요 (한 번씩만)
	if GameState.last_built != "" and GameState.tutorial_over:
		_built_wait += delta
	if busy or GameState.placing_building != "" or not GameState.intro_seen:
		# 창이나 대화가 닫히자마자 다른 안내가 덮치지 않게 잠깐 쉬어요 (플레이 평가 2026-12-03: 첫 수확 대화 위로 '할 일' 안내)
		_tour_rest = maxf(_tour_rest, 2.0)
		return
	_tour_rest = maxf(0.0, _tour_rest - delta)
	var seen: Dictionary = GameState.tours_seen
	if not step.is_empty():
		# 처음 안내 중: 할아버지(셰프) 이야기가 끝난 다음에
		var talked: bool = not NpcData.TUTORIAL_TALK.has(step.id) or GameState.tutorial_talked.get(step.id, false)
		if not talked:
			return
		if step.id == "build" and not seen.has("shop"):
			start_context_tour(["shop"])
		elif step.id == "eat" and not seen.has("bag"):
			start_context_tour(["bag"])
		return
	if not GameState.tutorial_over or _guide_done_time > 0.0 or _tour_rest > 0.0:
		return
	if GameState.level >= 2 and GameState.field_limit() > GameData.FIELD_LIMIT[0] and not seen.has("field"):
		var ids := ["field"]
		if not seen.has("shop"):
			ids.append("shop")
		start_context_tour(ids, {"fields": GameState.field_limit()})
	elif str(GameState.current_tip().get("build", "")) != "" and not seen.has("shop"):
		start_context_tour(["shop"])  # 체험 퀘스트가 처음으로 상점에서 건물을 지으라고 할 때 (연구소, Lv2)
	elif GameState.trial_step("cook") == "eat" and not seen.has("bag"):
		start_context_tour(["bag"])  # 첫 요리 체험: 먹기
	elif GameState.last_built != "" and _built_wait > 2.5 and not seen.has("edit"):
		start_context_tour(["edit"], {"building": GameData.bname(GameState.last_built)})
	elif GameState.daily_alert() and not seen.has("daily"):
		start_context_tour(["daily"])  # 첫 도감 등록 안내는 체험 퀘스트로 옮겼어요 (2026-12-03)
	elif GameState.current_weather() in ["rain", "snow"] and not seen.has("date"):
		start_context_tour(["date"], {"weather": "눈이" if GameState.current_weather() == "snow" else "비가"})


func _pulse_ui(target: String) -> void:
	## 안내가 가리키는 화면 버튼을 노랗게 깜빡여요 (상점, 에너지 막대...)
	var c: Control = _tour_targets.get(target)
	if c != null and c in _menu_items and not _menu_pop.visible:
		c = _menu_btn  # 도감·설정은 메뉴 안에 있어요: 메뉴가 닫혀 있으면 메뉴 버튼을 깜빡여요
	if _guide_pulse != null and _guide_pulse != c:
		_guide_pulse.modulate = Color.WHITE
	_guide_pulse = c
	if c != null:
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		c.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.4, 0.6), k)


# ---------- 이웃과 대화 (거북 할아버지, 펠 셰프, 부엉이 박사, 너구리 상인) ----------

class HeartRow extends Control:
	## 하트 10개 줄 (찬 하트는 분홍)
	var filled := 0

	func _init() -> void:
		custom_minimum_size = Vector2(300, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 10:
			var c := Vector2(14 + i * 29, 15)
			var r := 11.0
			var col := Color("#f0587a") if i < filled else Color("#e6d3bd")
			draw_circle(c + Vector2(-r * 0.48, -r * 0.2), r * 0.56, col)
			draw_circle(c + Vector2(r * 0.48, -r * 0.2), r * 0.56, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, 0), c + Vector2(r * 1.02, 0), c + Vector2(0, r * 0.98)]), col)


func _build_talk_window(root: Control) -> void:
	## 화면 아래 대화 상자: 왼쪽 얼굴, 이름과 하트, 대사(또는 선물 고르기), 버튼들
	_talk_layer = Control.new()
	root.add_child(_talk_layer)
	_talk_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_talk_layer.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.2)
	_talk_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		# 창 바깥 아무 데나 누르면 닫혀요
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_close_talk())
	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(18)
	win.add_theme_stylebox_override("panel", sb)
	_talk_layer.add_child(win)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	win.add_child(row)
	_talk_face = TextureRect.new()
	_talk_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_talk_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_talk_face.custom_minimum_size = Vector2(150, 130)
	row.add_child(_talk_face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	col.add_child(head)
	_talk_name = Label.new()
	_talk_name.add_theme_font_size_override("font_size", 26)
	_talk_name.add_theme_color_override("font_color", Color("#5a9a48"))
	_talk_name.add_theme_constant_override("outline_size", 0)
	head.add_child(_talk_name)
	_talk_hearts = HeartRow.new()
	_talk_hearts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_talk_hearts)
	_talk_text = _ink_label("", 22)
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.custom_minimum_size = Vector2(700, 64)
	col.add_child(_talk_text)
	# 선물 고르기: 가방의 작물, 달걀/우유, 요리
	_talk_gifts = ScrollContainer.new()
	_talk_gifts.custom_minimum_size = Vector2(700, 200)
	_talk_gifts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_talk_gifts.visible = false
	col.add_child(_talk_gifts)
	_talk_gift_box = HFlowContainer.new()
	_talk_gift_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talk_gift_box.add_theme_constant_override("h_separation", 8)
	_talk_gift_box.add_theme_constant_override("v_separation", 8)
	_talk_gifts.add_child(_talk_gift_box)
	_talk_buttons = HBoxContainer.new()
	_talk_buttons.add_theme_constant_override("separation", 10)
	_talk_buttons.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(_talk_buttons)
	win.custom_minimum_size.x = 980
	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BEGIN
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)


func _talk_button(text: String, on_press: Callable, dimmed := false) -> void:
	var b := _shop_button(text)
	b.custom_minimum_size.x = 132
	if dimmed:
		b.modulate.a = 0.5
	b.pressed.connect(on_press)
	_talk_buttons.add_child(b)


func _clear_talk_buttons() -> void:
	for c in _talk_buttons.get_children():
		_talk_buttons.remove_child(c)
		c.queue_free()


func _open_turtle() -> void:
	open_npc("turtle")


func open_npc(npc: String) -> void:
	## 이웃에게 말 걸기. 처음이면 인사, 하트 이야기가 있으면 그것부터, 아니면 대화 메뉴
	_talk_npc = npc
	GameState.talking_npc = npc
	_talk_layer.visible = false
	if not npc in ["turtle", "chef", "owl"]:
		GameState.book_meet(npc)  # 거북·셰프·부엉이는 첫인사가 끝나면 등록돼요
	if npc == "turtle" and not GameState.turtle_met:
		play_talk(NpcData.TURTLE_HELLO, "", func():
			GameState.turtle_met = true
			GameState.save_game()
			if not GameState.tutorial_over:
				get_node("../Turtle").end_talk()
				start_tour()  # 첫 인사가 끝나면 화면 안내, 그다음 밭 안내로
			else:
				_show_npc_menu())
		return
	if npc == "turtle" and GameState.story_wait_call():
		# 할 일 '거북 할아버지에게 말 걸기': 말을 걸면 이야기 1장이 시작돼요 (2026-12-08 사용자)
		GameState.story_called = true
		GameState.tip_mark("story_call")
		GameState.save_game()
		show_story()
		return
	if npc == "chef" and not GameState.chef_met:
		play_talk(NpcData.CHEF_HELLO, "", func():
			GameState.chef_met = true
			GameState.save_game()
			_show_npc_menu())
		return
	var ev := GameState.heart_event_pending(npc)
	if not ev.is_empty():
		play_talk(ev.lines, "%s와 더 친해졌어요 · 하트 %d" % [NpcData.NPCS[npc].name, int(ev.hearts)], func():
			var got := GameState.heart_event_done(npc)
			if got != "":
				show_message(got)
			_show_npc_menu())
		return
	_show_npc_menu()


func _show_npc_menu() -> void:
	var npc := _talk_npc
	var n: Dictionary = NpcData.NPCS[npc]
	_talk_layer.visible = true
	_talk_face.texture = _story_face_texture(npc)
	_talk_name.text = n.name
	_talk_hearts.filled = GameState.hearts(npc)
	_talk_hearts.queue_redraw()
	_talk_gifts.visible = false
	_talk_text.visible = true
	var gift_note := "오늘 선물을 줄 수 있어요." if GameState.can_gift(npc) else "오늘은 선물을 줬어요. 내일 또 줄 수 있어요."
	var next := ""
	var evs: Array = NpcData.HEART_EVENTS[npc]
	var si := int(GameState.friend(npc).scene)
	if si < evs.size():
		next = " 하트 %d개가 되면 이야기가 있어요." % int(evs[si].hearts)
	_talk_text.text = "%s\n%s%s" % [n.about, gift_note, next]
	_clear_talk_buttons()
	_talk_button("이야기하기", _npc_chat)
	_talk_button("선물하기", _npc_gift_pick, not GameState.can_gift(npc))
	match npc:
		"turtle":
			_talk_button("부탁 듣기", _show_request)
			_talk_button("공판장", _turtle_to_market)
		"owl":
			_talk_button("연구소", func():
				_close_talk()
				_open_lab())
		"raccoon":
			if GameState.raccoon_here():
				_talk_button("물건 보기", func():
					_close_talk()
					_open_raccoon())
		"chef":
			_talk_button("부엌", func():
				_close_talk()
				_kitchen_layer.visible = true)
		"beaver":
			_talk_button("꾸미기 상점", func():
				_close_talk()
				_set_shop_open(true)
				_set_shop_tab("deco"))
	_talk_button("닫기", _close_talk)


func _npc_chat() -> void:
	var npc := _talk_npc
	var lines := GameState.npc_chat(npc)
	GameState.save_game()
	_talk_layer.visible = false
	play_talk(lines, "", func(): open_npc(npc))


func _npc_gift_pick() -> void:
	var npc := _talk_npc
	if not GameState.can_gift(npc):
		show_message("선물은 하루에 한 번만 줄 수 있어요")
		return
	for c in _talk_gift_box.get_children():
		c.queue_free()
	var count := 0
	for id in GameData.CROP_ORDER + GameData.PRODUCT_ORDER + GameData.RECIPE_ORDER:
		var have := int(GameState.inventory.get(id, 0))
		if have <= 0:
			continue
		count += 1
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.icon = load("res://assets/art/item_%s.png" % id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(160, 64)
		b.text = "%s %d" % [GameData.item_name(id), have]
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_constant_override("icon_max_width", 48)
		var st := _round_style(Color("#f3dfb8"), Color("#c49a68"), 3, 16)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", _round_style(Color("#ffe9bf"), Color("#c49a68"), 3, 16))
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.add_theme_constant_override("outline_size", 0)
		var item: String = id
		b.pressed.connect(func(): _give_gift(item))
		_talk_gift_box.add_child(b)
	_talk_text.text = "무엇을 줄까요? (하루에 한 번. 좋아하는 걸 주면 하트가 많이 올라요)" if count > 0 else "가방에 줄 만한 작물이나 요리가 없어요. 밭에서 거두거나 요리해 와요."
	_talk_gifts.visible = count > 0
	_clear_talk_buttons()
	_talk_button("뒤로", _show_npc_menu)


func _give_gift(item: String) -> void:
	var npc := _talk_npc
	var lines := GameState.give_gift(npc, item)
	if lines.is_empty():
		return
	_talk_layer.visible = false
	play_talk(lines, "", func(): open_npc(npc))


func _show_request() -> void:
	## 거북 할아버지 부탁: 사연을 듣고, 물건이 있으면 건네요
	var r: Dictionary = GameState.current_request()
	_talk_layer.visible = false
	var reply: String = NpcData.REQUEST_REPLY[randi() % NpcData.REQUEST_REPLY.size()]
	play_talk([["turtle", r.talk], ["otter:happy", reply]], "", _show_request_box)


func _show_request_box() -> void:
	var r: Dictionary = GameState.current_request()
	_show_npc_menu()
	var parts := []
	for item in r.needs:
		parts.append("%s %d개 (가진 것 %d)" % [GameData.item_name(item), r.needs[item], GameState.inventory.get(item, 0)])
	_talk_text.text = "부탁: %s\n보상: %d 코인, 경험치 %d, 하트 조금" % [", ".join(parts), r.coins, r.xp]
	_clear_talk_buttons()
	_talk_button("건네주기", _on_deliver, not GameState.can_deliver())
	_talk_button("뒤로", _show_npc_menu)


func _on_deliver() -> void:
	if not GameState.deliver_request():
		return
	_talk_layer.visible = false
	var thanks: Array = NpcData.REQUEST_THANKS[randi() % NpcData.REQUEST_THANKS.size()]
	play_talk([thanks], "", func(): open_npc("turtle"))


func _turtle_to_market() -> void:
	_close_talk()
	_open_market()


func _close_talk() -> void:
	_talk_layer.visible = false
	GameState.talking_npc = ""
	get_node("../Turtle").end_talk()


func _build_kitchen_window(root: Control) -> void:
	## 야외 부엌: 왼쪽은 요리 목록, 오른쪽은 만들어 둔 요리 (먹기)
	var p := _popup(root, "야외 부엌", 1000)
	_kitchen_layer = p[0]
	var box: VBoxContainer = p[1]
	var chef_b := _shop_button("펠 셰프와 이야기")
	chef_b.icon = _story_face_texture("chef")
	chef_b.expand_icon = true
	chef_b.add_theme_constant_override("icon_max_width", 40)
	chef_b.custom_minimum_size.x = 230
	chef_b.pressed.connect(func():
		_kitchen_layer.visible = false
		open_npc("chef"))
	p[2].add_child(chef_b)
	p[2].move_child(chef_b, 1)
	var pot := _ink_label("", 20)
	box.add_child(pot)
	_kitchen_rows["pot"] = pot
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	box.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.6
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	left.add_child(tabs)
	_tab_recipe = _shop_button("레시피 요리")
	_tab_recipe.custom_minimum_size.x = 180
	_tab_recipe.pressed.connect(func(): _set_free_tab(false))
	tabs.add_child(_tab_recipe)
	_tab_free = _shop_button("마음대로 요리")
	_tab_free.custom_minimum_size.x = 180
	_tab_free.pressed.connect(func(): _set_free_tab(true))
	tabs.add_child(_tab_free)
	# 기술별 탭: 전체 + 배운 기술만 보여요
	_cook_tabs_box = HBoxContainer.new()
	_cook_tabs_box.add_theme_constant_override("separation", 6)
	left.add_child(_cook_tabs_box)
	for sk_id in ["all"] + GameData.SKILL_ORDER:
		var tb := _shop_button(COOK_TAB_NAMES.get(sk_id, sk_id))
		tb.custom_minimum_size = Vector2(64, 42)
		tb.add_theme_font_size_override("font_size", 18)
		tb.pressed.connect(func(): _set_cook_skill_tab(sk_id))
		_cook_tabs_box.add_child(tb)
		_cook_tab_btns[sk_id] = tb
	_shop_section(right, "먹기")
	# 요리가 많아서 목록은 위아래로 밀어서 봐요
	var lists := []
	for col in [left, right]:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size.y = 470 if col == right else 396
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(sc)
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 6)
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(inner)
		lists.append(inner)
		if col == left:
			_recipe_scroll = sc
	_free_box = VBoxContainer.new()
	_free_box.add_theme_constant_override("separation", 8)
	_free_box.custom_minimum_size.y = 444
	_free_box.visible = false
	left.add_child(_free_box)
	left = lists[0]
	right = lists[1]
	var none := _ink_label("아직 만든 요리가 없어요", 20)
	right.add_child(none)
	_kitchen_rows["eat_none"] = none
	_recipe_list = left
	for id in GameData.RECIPE_ORDER:
		_cook_row(left, id)
		var eat := _shop_row(right, "item_" + id, "eat_" + id)
		eat.button.text = "먹기"
		eat.button.pressed.connect(func(): GameState.eat(id))
		_kitchen_rows["eat_btn_" + id] = eat.button
		_kitchen_rows["eat_line_" + id] = eat.line
	_set_free_tab(false)
	_set_cook_skill_tab("all")


func _cook_row(box: Control, id: String) -> void:
	## 레시피 한 줄: 그림 | 이름 + 재료(그림, 가진 개수/필요 개수) + 시간 + 안 되는 이유 | 에너지 | 요리 버튼
	var r: Dictionary = GameData.RECIPES[id]
	var card := PanelContainer.new()
	var cst := _round_style(Color("#fff8ea"), Color("#ecd9b4"), 2, 16)
	cst.content_margin_left = 8
	cst.content_margin_right = 10
	cst.content_margin_top = 4
	cst.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", cst)
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # 끌어서 목록 밀기 되게
	box.add_child(card)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	card.add_child(line)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/item_%s.png" % id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(60, 60)
	line.add_child(icon)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(mid)
	var name_l := _ink_label(r.name, 22)
	mid.add_child(name_l)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	mid.add_child(chips)
	var chip_labels := {}
	for item in r.needs:
		var ic := TextureRect.new()
		ic.texture = load("res://assets/art/item_%s.png" % item)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(30, 30)
		ic.tooltip_text = GameData.item_name(item)
		chips.add_child(ic)
		var cl := _ink_label("", 18)
		chips.add_child(cl)
		chip_labels[item] = cl
		var gap := Control.new()
		gap.custom_minimum_size.x = 6
		chips.add_child(gap)
	var time_l := _ink_label("", 17)
	time_l.modulate.a = 0.65
	chips.add_child(time_l)
	var why_l := _ink_label("", 16)
	why_l.add_theme_color_override("font_color", Color("#c0503a"))
	mid.add_child(why_l)
	# 에너지 뱃지
	var badge := PanelContainer.new()
	var bst := _round_style(Color("#ffe9a8"), Color("#f0c850"), 2, 14)
	bst.content_margin_left = 6
	bst.content_margin_right = 10
	badge.add_theme_stylebox_override("panel", bst)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(badge)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 2)
	badge.add_child(bh)
	var ei := TextureRect.new()
	ei.texture = load("res://assets/art/icon_energy.png")
	ei.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ei.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ei.custom_minimum_size = Vector2(26, 26)
	bh.add_child(ei)
	var el := _ink_label("+%d" % r.energy, 20)
	el.add_theme_color_override("font_color", Color("#b06a00"))
	bh.add_child(el)
	var b := _shop_button("요리")
	b.custom_minimum_size = Vector2(96, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): _on_cook(id))
	line.add_child(b)
	_kitchen_rows["cook_btn_" + id] = b
	_kitchen_rows["cook_line_" + id] = card
	_cook_ui[id] = {"card": card, "chips": chip_labels, "time": time_l, "why": why_l, "btn": b, "name": name_l}


func _set_cook_skill_tab(sk_id: String) -> void:
	_cook_skill_tab = sk_id
	for k in _cook_tab_btns:
		var sel: bool = k == sk_id
		var st := _round_style(Color("#f0a040") if sel else Color("#e4d6ba"), Color.WHITE, 3, 20)
		_cook_tab_btns[k].add_theme_stylebox_override("normal", st)
		_cook_tab_btns[k].add_theme_stylebox_override("hover", st)
		_cook_tab_btns[k].add_theme_color_override("font_color", Color.WHITE if sel else INK)
		_cook_tab_btns[k].add_theme_color_override("font_hover_color", Color.WHITE if sel else INK)
		_cook_tab_btns[k].add_theme_constant_override("outline_size", 6 if sel else 0)
		_cook_tab_btns[k].add_theme_color_override("font_outline_color", Color("#c07020"))
	if _recipe_scroll:
		_recipe_scroll.scroll_vertical = 0
	if _kitchen_layer and _kitchen_layer.visible:
		_update_kitchen()


func _update_kitchen() -> void:
	var pots := []
	for k in GameState.stoves():
		var ck: Dictionary = GameState.cooking if k == 0 else GameState.cooking2
		var nm := "화덕" if GameState.stoves() == 1 else "화덕%d" % (k + 1)
		if ck.recipe == "":
			pots.append("%s: 비어 있어요%s" % [nm, ". 오래 걸리는 요리는 화덕에 올려 두고 나중에 꺼내요" if GameState.stoves() == 1 else ""])
		elif ck.left > 0.0:
			var left := int(ceil(ck.left))
			pots.append("%s: %s 끓는 중... %d분 %d초 남음" % [nm, GameData.RECIPES[ck.recipe].name, left / 60, left % 60])
		else:
			pots.append("%s: %s 완성! 화덕을 누르면 꺼내요" % [nm, GameData.RECIPES[ck.recipe].name])
	_kitchen_rows.pot.text = "   ".join(pots)
	var any_food := false
	var groups := [[], [], []]  # 지금 만들 수 있음 / 재료·화덕 기다림 / 아직 잠김
	var tab_has := {}
	for id in GameData.RECIPE_ORDER:
		var r: Dictionary = GameData.RECIPES[id]
		var ui: Dictionary = _cook_ui[id]
		var secs := GameState.cook_seconds(id)
		ui.time.text = "· " + ("바로 완성" if secs <= 0.0 else ("처음 %d분" % int(secs / 60.0) if secs >= GameData.FIRST_COOK_SECONDS else "%d초" % int(secs)))
		for item in r.needs:
			var have_i: int = GameState.inventory.get(item, 0)
			var need_i: int = r.needs[item]
			ui.chips[item].text = "%d/%d" % [have_i, need_i]
			ui.chips[item].add_theme_color_override("font_color", Color("#3f9a2e") if have_i >= need_i else Color("#c0503a"))
		var why := GameState.can_cook(id)
		var sk: Dictionary = GameData.SKILLS[r.skill]
		var locked := false
		if not GameState.knows_skill(r.skill):
			why = "%s 배우면 만들 수 있어요 (Lv.%d 연구소)" % [sk.name, sk.level]
			locked = true
		elif GameState.level < r.unlock_level:
			why = "Lv.%d 에 열려요" % r.unlock_level
			locked = true
		else:
			var short := []
			for item in r.needs:
				var lack: int = r.needs[item] - GameState.inventory.get(item, 0)
				if lack > 0:
					short.append("%s %d개" % [GameData.item_name(item), lack])
			if not short.is_empty():
				why = ", ".join(short) + " 더 있어야 해요"
		ui.why.text = why
		ui.why.visible = why != ""
		var ok := why == ""
		var bst := _round_style(Color("#7cc650") if ok else Color("#cfc6b4"), Color.WHITE, 3, 26)
		ui.btn.add_theme_stylebox_override("normal", bst)
		ui.btn.add_theme_stylebox_override("hover", bst)
		ui.btn.modulate.a = 1.0
		ui.card.modulate.a = 1.0 if not locked else 0.6
		var have: int = GameState.inventory.get(id, 0)
		_shop_rows["eat_" + id].text = "%s x%d\n에너지 +%d" % [r.name, have, r.energy]
		_kitchen_rows["eat_btn_" + id].modulate.a = 1.0 if have > 0 else 0.5
		_kitchen_rows["eat_line_" + id].visible = have > 0  # 가진 요리만 보여요
		any_food = any_food or have > 0
		# 아직 먼 요리는 숨겨요 (다음 레벨 것까지만 보여요)
		var shown: bool = r.unlock_level <= GameState.level + 1 and GameState.recipe_known(id)
		if shown and GameState.knows_skill(r.skill):
			tab_has[r.skill] = true
		var in_tab: bool = _cook_skill_tab == "all" or r.skill == _cook_skill_tab
		ui.card.visible = shown and in_tab
		groups[0 if ok else (2 if locked else 1)].append(id)
	# 기술 탭: 배운 기술 중 요리가 있는 것만
	for k in _cook_tab_btns:
		_cook_tab_btns[k].visible = k == "all" or tab_has.get(k, false)
	if _cook_skill_tab != "all" and not tab_has.get(_cook_skill_tab, false):
		_set_cook_skill_tab("all")
		return
	# 만들 수 있는 요리가 위로 (순서가 바뀔 때만 옮겨요)
	var order: Array = groups[0] + groups[1] + groups[2]
	var sig := ",".join(order)
	if sig != _cook_order_sig:
		_cook_order_sig = sig
		for i in order.size():
			_recipe_list.move_child(_cook_ui[order[i]].card, i)
	_kitchen_rows.eat_none.visible = not any_food
	if _free_tab and _free_sig() != _free_box.get_meta("sig", ""):
		_fill_free()


# ---------- 연구소 ----------

func _build_lab_window(root: Control) -> void:
	var p := _popup(root, "연구소", 1000)
	_lab_layer = p[0]
	_lab_box = VBoxContainer.new()
	_lab_box.add_theme_constant_override("separation", 8)
	p[1].add_child(_lab_box)


func _open_lab() -> void:
	if not GameState.owl_met:
		# 처음 연구소에 오면 부엉이 박사와 인사부터 해요
		_story_skill = "@owl"
		_story_lines = GameData.OWL_HELLO
		_story_page = 0
		_story_title.text = "연구소 · 부엉이 박사와 첫 만남"
		_show_story_page()
		_story.visible = true
		return
	var sk := GameState.skill_scene_pending()
	if sk != "":
		# 다 된 연구가 있으면 부엉이 박사 설명부터 들어요
		_lab_layer.visible = false
		show_skill_scene(sk)
		return
	# 연구 중인 탭, 아니면 지금 연구할 수 있는 게 있는 탭으로 열어요
	var rn_id: String = GameState.research_now.id
	if rn_id != "":
		_lab_cook_tab = _lab_is_cook(GameState.research_info(rn_id))
	elif _lab_ready_count(_lab_cook_tab) == 0 and _lab_ready_count(not _lab_cook_tab) > 0:
		_lab_cook_tab = not _lab_cook_tab
	_lab_sel = ""   # 열 때마다 지금 할 만한 연구를 골라 가운데에 보여 줘요
	_lab_pan = {}
	_fill_lab()
	_lab_layer.visible = true


func _lab_is_cook(r: Dictionary) -> bool:
	## 요리 탭: 요리 기술. 농사 탭: 농사, 동물, 생활
	return r.get("cat", "") == "cook"


func _lab_ready_count(cook: bool) -> int:
	## 그 탭에서 지금 연구할 수 있는데 아직 안 한 연구 수 (탭 위 숫자). 앞 연구를 안 배웠으면 안 세요
	var n := 0
	for r in GameData.RESEARCH:
		if _lab_is_cook(r) == cook and GameState.research_open(r.id) and GameState.research_now.id != r.id:
			n += 1
	return n


func _set_lab_tab(cook: bool) -> void:
	if cook != _lab_cook_tab:
		_lab_sel = ""
	_lab_cook_tab = cook
	_fill_lab()


func _lab_sig() -> String:
	return "%s|%d|%s|%s|%d|%d|%s" % [_lab_cook_tab, GameState.level, str(GameState.research_done), GameState.research_now.id,
			int(ceil(GameState.research_now.left)), GameState.coins / 50, _lab_sel]


# 갈래 나무 크기 (UI 단위)
const LAB_COL_W := 160.0
const LAB_ROW_H := 150.0
const LAB_BAND := 20.0      # 뿌리(굽기)와 갈래 사이 조금 더 띄워요
const LAB_CIRCLE := 84.0
const LAB_VIEW := Vector2(680, 330)


func _lab_tab_ids() -> Array:
	var ids := []
	for r in GameData.RESEARCH:
		if _lab_is_cook(r) == _lab_cook_tab and GameData.RESEARCH_POS.has(r.id):
			ids.append(r.id)
	return ids


func _lab_band_row() -> int:
	## 갈래 이름 띠가 들어가는 줄: 요리는 굽기(뿌리) 아래, 농사는 맨 위
	return 1 if _lab_cook_tab else 0


func _lab_node_center(id: String) -> Vector2:
	var pos: Array = GameData.RESEARCH_POS[id]
	var row: int = pos[1]
	var y := 12.0 + row * LAB_ROW_H + (LAB_BAND if row >= _lab_band_row() else 0.0) + LAB_CIRCLE * 0.5
	return Vector2(20.0 + pos[0] * LAB_COL_W + LAB_COL_W * 0.5, y)


func _lab_canvas_size(ids: Array) -> Vector2:
	var cols := 0
	var rows := 0
	for id in ids:
		cols = maxi(cols, GameData.RESEARCH_POS[id][0] + 1)
		rows = maxi(rows, GameData.RESEARCH_POS[id][1] + 1)
	return Vector2(40.0 + cols * LAB_COL_W, 12.0 + rows * LAB_ROW_H + LAB_BAND + 10.0)


func _lab_state(id: String) -> String:
	## done 배움, now 연구 중, open 지금 연구 가능, level 레벨 모자람, need 앞 연구 필요
	if GameState.researched(id):
		return "done"
	if GameState.research_now.id == id:
		return "now"
	if GameState.level < int(GameState.research_info(id).level):
		return "level"
	if GameState.research_missing(id) != "":
		return "need"
	return "open"


func _lab_branch_color(id: String) -> Color:
	## 갈래에 이름이나 분류는 안 붙여요 (사용자 2026-12-01). 뿌리와 끝(요리 명인)만 금색
	if id in ["grill", "master_chef"]:
		return Color("#f2b33d")
	return Color("#7cc650")


func _lab_pick_default(ids: Array) -> String:
	## 처음 고를 연구: 연구 중 > 지금 할 수 있는 것 (레벨 낮은 순) > 다음에 열릴 것 > 첫 칸
	if GameState.research_now.id in ids:
		return GameState.research_now.id
	for st in ["open", "need", "level"]:
		for id in ids:
			if _lab_state(id) == st:
				return id
	return ids[0] if not ids.is_empty() else ""


func _fill_lab() -> void:
	for c in _lab_box.get_children():
		c.queue_free()
	var ids := _lab_tab_ids()
	if _lab_sel == "" or not _lab_sel in ids:
		_lab_sel = _lab_pick_default(ids)
	_lab_layer.set_meta("sig", _lab_sig())
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_lab_box.add_child(top)
	var face := TextureRect.new()
	face.texture = _story_face_texture("owl")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(64, 64)
	top.add_child(face)
	var rn: Dictionary = GameState.research_now
	var talk := "부엉, 어서 오게. 앞 연구를 배우면 다음 연구가 열린다네. 한 번에 하나씩만 할 수 있지."
	if rn.id != "":
		var left := int(ceil(rn.left))
		talk = "지금 '%s' 연구 중일세. %d분 %02d초 남았네. 앱을 꺼 둬도 연구는 계속된다네, 부엉." % [GameState.research_info(rn.id).name, left / 60, left % 60]
	var tl := _ink_label(talk, 18)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(tl)
	var owl_b := _shop_button("박사님과 이야기")
	owl_b.custom_minimum_size = Vector2(190, 52)
	owl_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	owl_b.pressed.connect(func():
		_lab_layer.visible = false
		open_npc("owl"))
	top.add_child(owl_b)
	# 농사 / 요리 탭 (공판장 탭과 같은 모양)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	_lab_box.add_child(tabs)
	for cook in [false, true]:
		var n := _lab_ready_count(cook)
		var label: String = ("요리" if cook else "농사") + (" (%d)" % n if n > 0 else "")
		var tb := _shop_button(label)
		tb.custom_minimum_size.x = 150
		var sel: bool = cook == _lab_cook_tab
		var st := _round_style(Color("#7cc650") if sel else Color("#c8b89a"), Color.WHITE, 3, 26)
		tb.add_theme_stylebox_override("normal", st)
		tb.add_theme_stylebox_override("hover", st)
		var c: bool = cook
		tb.pressed.connect(func(): _set_lab_tab(c))
		tabs.add_child(tb)
	var busy_other: bool = rn.id != "" and _lab_is_cook(GameState.research_info(rn.id)) != _lab_cook_tab
	var tab_hint := "  끌어서 나무를 움직여요"
	if busy_other:
		tab_hint = "  '%s' 탭에서 연구 중이에요" % ("요리" if not _lab_cook_tab else "농사")
	var th := _ink_label(tab_hint, 18)
	th.modulate.a = 0.6
	th.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(th)
	tabs.add_child(_ink_label("코인 %d" % GameState.coins, 20))
	# 왼쪽 갈래 나무 + 오른쪽 고른 연구 설명
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_lab_box.add_child(body)
	body.add_child(_lab_tree_view(ids))
	body.add_child(_lab_detail(_lab_sel))


func _lab_tree_view(ids: Array) -> Control:
	## 끌어서 움직이는 나무 판 (폰에서도 PC 에서도 똑같이 끌려요)
	var view := Panel.new()
	view.custom_minimum_size = LAB_VIEW
	view.clip_contents = true
	var vsb := _round_style(Color("#f3ead6"), Color("#d9c7a3"), 3, 20)
	view.add_theme_stylebox_override("panel", vsb)
	var canvas := Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csize := _lab_canvas_size(ids)
	canvas.size = csize
	view.add_child(canvas)
	_lab_canvas = canvas
	# 칸 수가 적으면 가운데로
	var min_off := Vector2(minf(0.0, LAB_VIEW.x - csize.x), minf(0.0, LAB_VIEW.y - csize.y))
	var max_off := Vector2(maxf(0.0, (LAB_VIEW.x - csize.x) * 0.5), 0.0)
	view.set_meta("min", min_off)
	view.set_meta("max", max_off)
	var key := "cook" if _lab_cook_tab else "farm"
	if not _lab_pan.has(key):
		# 처음 열면 고른 연구가 보이게
		var cpos := _lab_node_center(_lab_sel) if _lab_sel != "" else Vector2.ZERO
		# 가로는 가운데, 세로는 맨 위부터 (고른 연구가 아래에 있으면 그게 보이게)
		_lab_pan[key] = Vector2(LAB_VIEW.x * 0.5 - cpos.x, minf(0.0, LAB_VIEW.y - (cpos.y + LAB_CIRCLE * 0.5 + 60.0)))
	canvas.position = (_lab_pan[key] as Vector2).clamp(min_off, max_off)
	_lab_pan[key] = canvas.position
	# 이음선 (뒤에)
	for id in ids:
		for need in GameData.RESEARCH_NEEDS.get(id, []):
			if not GameData.RESEARCH_POS.has(need) or not need in ids:
				continue
			var a := _lab_node_center(need) + Vector2(0, LAB_CIRCLE * 0.5 + 50.0)  # 이름 글씨 밑에서 시작
			var b := _lab_node_center(id) - Vector2(0, LAB_CIRCLE * 0.5)
			var mid_y := a.y + 8.0 if a.x != b.x else (a.y + b.y) * 0.5
			var both_done: bool = GameState.researched(need) and GameState.researched(id)
			var lit: bool = GameState.researched(need)
			for pass_i in 2:
				var ln := Line2D.new()
				ln.points = PackedVector2Array([a, Vector2(a.x, mid_y), Vector2(b.x, mid_y), b]) if a.x != b.x else PackedVector2Array([a, b])
				ln.width = 14.0 if pass_i == 0 else 8.0
				ln.joint_mode = Line2D.LINE_JOINT_ROUND
				ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
				ln.end_cap_mode = Line2D.LINE_CAP_ROUND
				if pass_i == 0:
					ln.default_color = Color.WHITE
				elif both_done:
					ln.default_color = _lab_branch_color(id)
				elif lit:
					ln.default_color = _lab_branch_color(id).lerp(Color("#d9c7a3"), 0.55)
				else:
					ln.default_color = Color("#cdbb98")
				canvas.add_child(ln)
	# 연구 동그라미
	for id in ids:
		canvas.add_child(_lab_node(id))
	view.gui_input.connect(func(e): _lab_view_input(view, e, key))
	return view


func _lab_node(id: String) -> Control:
	var r := GameState.research_info(id)
	var st := _lab_state(id)
	var col := _lab_branch_color(id)
	var c := _lab_node_center(id)
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = Vector2(LAB_COL_W, LAB_CIRCLE + 56)
	node.position = c - Vector2(LAB_COL_W * 0.5, LAB_CIRCLE * 0.5)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Color.WHITE if st in ["done", "now", "open"] else Color("#e6dccb")
	var border := col if st in ["done", "now", "open"] else Color("#b9a98a")
	var rsb := _round_style(bg, border, 7, int(LAB_CIRCLE * 0.5))
	if id == _lab_sel:
		rsb.shadow_color = Color("#ffcf3a")
		rsb.shadow_size = 10
	ring.add_theme_stylebox_override("panel", rsb)
	ring.size = Vector2(LAB_CIRCLE, LAB_CIRCLE)
	ring.position = Vector2((LAB_COL_W - LAB_CIRCLE) * 0.5, 0)
	node.add_child(ring)
	var ic := TextureRect.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.texture = load("res://assets/art/%s.png" % GameData.RESEARCH_ICONS.get(id, "icon_level"))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size = Vector2(LAB_CIRCLE - 22, LAB_CIRCLE - 22)
	ic.position = Vector2(11, 11)
	if st in ["level", "need"]:
		ic.modulate = Color(0.55, 0.55, 0.55, 0.65)
	ring.add_child(ic)
	# 오른쪽 아래 작은 뱃지: 배움 ✓ / 연구 중 / 할 수 있음 !
	var badge_txt: String = {"done": "✓", "now": "…", "open": "!"}.get(st, "")
	if badge_txt != "":
		var bd := Label.new()
		bd.text = badge_txt
		bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bd.add_theme_font_size_override("font_size", 20)
		var bsb := _round_style({"done": Color("#7cc650"), "now": Color("#f2b33d"), "open": Color("#f0663f")}[st], Color.WHITE, 3, 15)
		bd.add_theme_stylebox_override("normal", bsb)
		bd.size = Vector2(30, 30)
		bd.position = Vector2(LAB_CIRCLE - 26, LAB_CIRCLE - 28)
		ring.add_child(bd)
	var nl := _ink_label(r.name, 18)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.size = Vector2(LAB_COL_W, 24)
	nl.position = Vector2(0, LAB_CIRCLE + 2)
	nl.clip_text = true
	node.add_child(nl)
	var sub := ""
	match st:
		"done": sub = "배웠어요"
		"now":
			var left := int(ceil(GameState.research_now.left))
			sub = "연구 중 %d:%02d" % [left / 60, left % 60]
		"level": sub = "Lv.%d" % r.level
		"need": sub = "Lv.%d · 앞 연구 먼저" % r.level if GameState.level < int(r.level) else "앞 연구 먼저"
		"open": sub = "%d 코인" % GameState.research_cost(id) if GameState.research_cost(id) > 0 else "바로"
	var sl := _ink_label(sub, 15)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.size = Vector2(LAB_COL_W, 20)
	sl.position = Vector2(0, LAB_CIRCLE + 26)
	sl.modulate.a = 0.7
	node.add_child(sl)
	return node


func _lab_view_input(view: Control, e: InputEvent, key: String) -> void:
	## 끌면 나무가 움직이고, 살짝 누르면 그 연구를 골라요
	if _lab_canvas == null:
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				_lab_pan_by(view, Vector2(0, 60 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -60), key)
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_lab_drag = {"from": mb.position, "moved": false}
		elif not _lab_drag.is_empty():
			if not _lab_drag.moved:
				_lab_tap(mb.position - _lab_canvas.position)
			_lab_drag = {}
	elif e is InputEventMouseMotion and not _lab_drag.is_empty():
		var mm := e as InputEventMouseMotion
		if not _lab_drag.moved and mm.position.distance_to(_lab_drag.from) < 10.0:
			return
		_lab_drag.moved = true
		_lab_pan_by(view, mm.relative, key)


func _lab_pan_by(view: Control, d: Vector2, key: String) -> void:
	var p: Vector2 = (_lab_canvas.position + d).clamp(view.get_meta("min"), view.get_meta("max"))
	_lab_canvas.position = p
	_lab_pan[key] = p


func _lab_tap(at: Vector2) -> void:
	for id in _lab_tab_ids():
		var c := _lab_node_center(id)
		if Rect2(c - Vector2(LAB_COL_W * 0.45, LAB_CIRCLE * 0.5 + 6), Vector2(LAB_COL_W * 0.9, LAB_CIRCLE + 56)).has_point(at):
			if id != _lab_sel:
				Sfx.play("click")
				_lab_sel = id
				_fill_lab()
			return


func _lab_detail(id: String) -> Control:
	## 오른쪽: 고른 연구 설명과 '연구하기'
	var panel := PanelContainer.new()
	var psb := _round_style(Color.WHITE, Color("#d9c7a3"), 3, 20)
	psb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", psb)
	panel.custom_minimum_size = Vector2(250, LAB_VIEW.y)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	if id == "":
		return panel
	var r := GameState.research_info(id)
	var st := _lab_state(id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/art/%s.png" % GameData.RESEARCH_ICONS.get(id, "icon_level"))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(56, 56)
	head.add_child(ic)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	var nl := _ink_label(r.name, 24)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(nl)
	if r.cat in ["animal", "life"]:
		hv.add_child(_ink_label(GameData.RESEARCH_CAT_NAMES[r.cat], 15))
	var dl := _ink_label(r.desc, 18)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size.x = 220
	v.add_child(dl)
	var needs: Array = GameData.RESEARCH_NEEDS.get(id, [])
	if not needs.is_empty():
		var parts := []
		for nd in needs:
			parts.append(GameState.research_info(nd).name + (" ✓" if GameState.researched(nd) else ""))
		var nl2 := _ink_label("먼저 배울 것: " + ", ".join(parts), 16)
		nl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl2.custom_minimum_size.x = 220
		nl2.modulate.a = 0.8
		v.add_child(nl2)
	if st != "done" and st != "now":
		var cost := GameState.research_cost(id)
		var info := "Lv.%d · %s · %s" % [r.level, ("%d 코인" % cost) if cost > 0 else "무료",
				("%d분" % int(ceil(r.seconds / 60.0))) if r.seconds > 0 else "바로"]
		var il := _ink_label(info, 17)
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		il.custom_minimum_size.x = 220
		v.add_child(il)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	match st:
		"done":
			v.add_child(_ink_label("배웠어요 ✓", 22))
		"now":
			var left := int(ceil(GameState.research_now.left))
			v.add_child(_ink_label("연구 중 %d:%02d" % [left / 60, left % 60], 22))
		_:
			var why := GameState.can_research(id)
			if st != "open":
				var wl := _ink_label(why, 16)
				wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				wl.custom_minimum_size.x = 220
				wl.add_theme_color_override("font_color", Color("#c0392b"))
				v.add_child(wl)
			else:
				var b := _shop_button("연구하기")
				b.custom_minimum_size = Vector2(200, 56)
				b.modulate.a = 1.0 if why == "" else 0.5
				b.pressed.connect(func(): GameState.start_research(id))
				v.add_child(b)
	return panel


# ---------- 마음대로 요리 ----------

func _set_free_tab(on: bool) -> void:
	_free_tab = on
	_recipe_scroll.visible = not on
	_cook_tabs_box.visible = not on
	_free_box.visible = on
	for b in [_tab_recipe, _tab_free]:
		var sel: bool = (b == _tab_free) == on
		var st := _round_style(Color("#7cc650") if sel else Color("#c8b89a"), Color.WHITE, 3, 26)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	if on:
		_fill_free()


func _free_sig() -> String:
	var inv := []
	for id in GameState.free_ingredients():
		inv.append(GameState.inventory.get(id, 0))
	return "%s|%s|%d|%s|%s|%s" % [_free_skill, _free_item, GameState.level, str(inv), GameState.energy >= GameState.food_cap(),
			str(GameState.discovered)]


func _dish_picture(skill: String, item: String, size: float) -> Control:
	## 기술 그릇 그림 위에 재료 아이콘을 얹은 그림 (요리마다 그림을 따로 안 그려도 돼요)
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bowl := TextureRect.new()
	bowl.texture = load("res://assets/art/dish_%s.png" % skill)
	bowl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bowl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bowl.size = Vector2(size, size)
	c.add_child(bowl)
	if item != "":
		var ic := TextureRect.new()
		ic.texture = load("res://assets/art/item_%s.png" % item)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size = Vector2(size * 0.5, size * 0.5)
		ic.position = Vector2(size * 0.25, size * 0.12)
		c.add_child(ic)
	return c


func _fill_free() -> void:
	_free_box.set_meta("sig", _free_sig())
	for c in _free_box.get_children():
		c.queue_free()
	if not GameState.knows_skill(_free_skill):
		_free_skill = "grill"
	_free_box.add_child(_ink_label("아는 기술 하나와 재료 하나로 아무거나 만들어 바로 먹어요. 레시피보다 에너지는 적어요", 17))
	# ----- 기술 -----
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_free_box.add_child(row)
	for id in GameData.SKILL_ORDER:
		var sk: Dictionary = GameData.SKILLS[id]
		var known := GameState.knows_skill(id)
		var b := _shop_button(sk.name if known else ("Lv.%d" % sk.level if GameState.level < int(sk.level) else "연구소"))
		b.custom_minimum_size.x = 100
		var sel: bool = id == _free_skill
		var st := _round_style(Color("#ffb020") if sel else (Color("#7cc650") if known else Color("#c8b89a")), Color.WHITE, 3, 26)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.disabled = not known
		var sid: String = id
		b.pressed.connect(func():
			_free_skill = sid
			_fill_free())
		row.add_child(b)
	# ----- 재료 -----
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_free_box.add_child(grid)
	var any := false
	for id in GameState.free_ingredients():
		var have: int = GameState.inventory.get(id, 0)
		if have <= 0:
			continue
		any = true
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.icon = load("res://assets/art/item_%s.png" % id)
		b.expand_icon = true
		b.text = "x%d" % have
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", INK)
		b.custom_minimum_size = Vector2(86, 86)
		var st := _round_style(Color("#ffe7a8") if id == _free_item else Color("#f3ead6"), Color("#ffb020") if id == _free_item else Color(0, 0, 0, 0), 3, 14)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, st)
		var iid: String = id
		b.pressed.connect(func():
			Sfx.play("click")
			_free_item = iid
			_fill_free())
		grid.add_child(b)
	if not any:
		_free_box.add_child(_ink_label("재료가 없어요. 작물을 거두거나 달걀, 우유를 모아 와요", 18))
		return
	if GameState.inventory.get(_free_item, 0) <= 0:
		_free_item = ""
	# ----- 미리 보기 -----
	var prev := HBoxContainer.new()
	prev.add_theme_constant_override("separation", 14)
	_free_box.add_child(prev)
	if _free_item == "":
		prev.add_child(_dish_picture(_free_skill, "", 96))
		prev.add_child(_ink_label("재료를 골라요", 22))
		return
	var d := GameState.free_dish(_free_skill, _free_item)
	prev.add_child(_dish_picture(_free_skill, _free_item, 96))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev.add_child(col)
	col.add_child(_ink_label(d.name, 24))
	col.add_child(_ink_label("레시피 요리가 될 것 같아요! (가방에 넣어요)" if d.recipe != "" else "바로 먹어요 · 에너지 +%d" % d.energy, 18))
	var go := _shop_button("만들기" if d.recipe != "" else "만들어 먹기")
	go.custom_minimum_size.x = 150
	var sk2 := _free_skill
	var it2 := _free_item
	go.pressed.connect(func(): _on_cook("free:%s:%s" % [sk2, it2]))
	prev.add_child(go)


func _build_result_window(root: Control) -> void:
	var p := _popup(root, "마음대로 요리", 560)
	_result_layer = p[0]
	_result_box = VBoxContainer.new()
	_result_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_box.add_theme_constant_override("separation", 10)
	p[1].add_child(_result_box)
	GameState.free_cooked.connect(_show_free_result)


func _show_free_result(d: Dictionary) -> void:
	for c in _result_box.get_children():
		c.queue_free()
	var pic: Control
	if d.recipe != "":
		var t := TextureRect.new()
		t.texture = load("res://assets/art/item_%s.png" % d.recipe)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(150, 150)
		pic = t
	else:
		pic = _dish_picture(_free_skill, _free_item, 150)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_result_box.add_child(pic)
	var title := _ink_label(("새 레시피 발견! " if d.get("new", false) else "") + d.name, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_box.add_child(title)
	var info := "가방에 넣었어요. 이제 레시피 목록에서도 만들 수 있어요" if d.get("new", false) \
			else ("가방에 넣었어요" if d.recipe != "" else "에너지 +%d" % d.energy)
	var il := _ink_label(info, 20)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_box.add_child(il)
	if d.has("talk"):
		var tl := _ink_label("해달: \"%s\"" % d.talk, 22)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_result_box.add_child(tl)
	var ok := _shop_button("좋아!")
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): _result_layer.visible = false)
	_result_box.add_child(ok)
	_result_layer.visible = true


func _set_shop_open(open: bool) -> void:
	_close_tile_menu()
	if open:
		# 안내가 건물 짓기를 가리키면 건물 탭부터 열어요
		var step: Dictionary = GameState.tutorial_step()
		if step.get("id", "") == "build" or step.get("ui", "") == "shop" or _tour_wants_building():
			_set_shop_tab("building")
		elif GameState.current_tip().get("shop_tab", "") != "":
			_set_shop_tab(str(GameState.current_tip().shop_tab))  # 체험 퀘스트: 쟁기 소(동물), 스프링클러(꾸미기)
		else:
			_set_shop_tab(_shop_tab)
	_shop_layer.visible = open


func _build_edit_bar(root: Control) -> void:
	## 꾸미기 모드: 누가 봐도 알 수 있게
	##  - 화면 가장자리에 주황색 테두리
	##  - 화면 위에 큰 '꾸미기 모드' 이름표와 지금 할 일
	##  - 평소 UI(에너지, 버튼들)는 숨기고, 아래에 큰 '완료' 버튼
	_edit_frame = Panel.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(1, 0.7, 0.2, 0.06)
	fsb.border_color = Color("#ff9d2e")
	fsb.set_border_width_all(12)
	fsb.set_corner_radius_all(28)
	_edit_frame.add_theme_stylebox_override("panel", fsb)
	_edit_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_edit_frame)
	_edit_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit_frame.visible = false

	# 위: 큰 이름표
	_edit_banner = PanelContainer.new()
	var bsb := _round_style(Color("#ff9d2e"), Color.WHITE, 5, 34)
	bsb.content_margin_left = 22
	bsb.content_margin_right = 30
	bsb.content_margin_top = 6
	bsb.content_margin_bottom = 8
	bsb.shadow_color = Color(0, 0, 0, 0.25)
	bsb.shadow_size = 6
	bsb.shadow_offset = Vector2(0, 4)
	_edit_banner.add_theme_stylebox_override("panel", bsb)
	_edit_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_edit_banner)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 12)
	brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit_banner.add_child(brow)
	var bicon := TextureRect.new()
	bicon.texture = load("res://assets/art/icon_move.png")
	bicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bicon.custom_minimum_size = Vector2(68, 68)
	brow.add_child(bicon)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 0)
	bcol.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_child(bcol)
	var btitle := Label.new()
	btitle.text = "꾸미기 모드"
	btitle.add_theme_font_size_override("font_size", 40)
	btitle.add_theme_color_override("font_color", Color.WHITE)
	btitle.add_theme_color_override("font_outline_color", Color("#8a4a10"))
	btitle.add_theme_constant_override("outline_size", 10)
	bcol.add_child(btitle)
	_edit_hint = Label.new()
	_edit_hint.add_theme_font_size_override("font_size", 20)
	_edit_hint.add_theme_color_override("font_color", Color("#fff6dc"))
	_edit_hint.add_theme_color_override("font_outline_color", Color("#8a4a10"))
	_edit_hint.add_theme_constant_override("outline_size", 6)
	bcol.add_child(_edit_hint)
	_edit_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_edit_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 22)
	_edit_banner.visible = false

	# 아래: 고른 물건 버튼들 + 큰 완료 버튼
	_edit_bar = PanelContainer.new()
	_edit_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_edit_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_edit_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_edit_bar.add_child(row)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit_flip = _shop_button("방향 바꾸기")
	_edit_flip.custom_minimum_size = Vector2(150, 64)
	_edit_flip.pressed.connect(func():
		if GameState.moving_building != "":
			GameState.flip_building(GameState.moving_building))
	row.add_child(_edit_flip)
	_edit_path_lay = _shop_button("길 깔기")
	_edit_path_lay.custom_minimum_size = Vector2(150, 64)
	_edit_path_lay.pressed.connect(func(): GameState.start_path_mode("lay"))
	row.add_child(_edit_path_lay)
	_edit_path_remove = _shop_button("길 없애기")
	_edit_path_remove.custom_minimum_size = Vector2(150, 64)
	_edit_path_remove.pressed.connect(func(): GameState.start_path_mode("remove"))
	row.add_child(_edit_path_remove)
	_edit_store = _shop_button("가방에 넣기")
	_edit_store.custom_minimum_size = Vector2(150, 64)
	_edit_store.pressed.connect(func(): GameState.store_deco(GameState.moving_deco))
	row.add_child(_edit_store)
	var done := _shop_button("✓ 완료")
	done.custom_minimum_size = Vector2(220, 72)
	done.add_theme_font_size_override("font_size", 28)
	var dn := _round_style(Color("#ff9d2e"), Color.WHITE, 4, 36)
	var dp := _round_style(Color("#e07d10"), Color.WHITE, 4, 36)
	done.add_theme_stylebox_override("normal", dn)
	done.add_theme_stylebox_override("hover", dn)
	done.add_theme_stylebox_override("pressed", dp)
	done.pressed.connect(func():
		GameState.edit_mode = false
		GameState.moving_deco = Vector2i(-1, -1)
		GameState.moving_building = "")
	row.add_child(done)
	_edit_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_edit_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_edit_bar.visible = false


func _build_home_window(root: Control) -> void:
	## 닭장/축사 창: 동물 수, 먹이 주기, 거두기, 동물 사기
	var p := _popup(root, "닭장", 640)
	_home_layer = p[0]
	_home_title = p[2].get_child(0)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(610, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p[1].add_child(sc)
	_home_box = VBoxContainer.new()
	_home_box.add_theme_constant_override("separation", 10)
	_home_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_home_box)


func _open_home(kind: String, bld := "") -> void:
	_home_kind = kind
	if bld == "" or GameData.bkind(bld) != kind:
		bld = GameState.opened_building
	var all: Array = GameState.home_buildings(kind)
	if not all.has(bld):
		bld = all[0] if not all.is_empty() else ""
	_home_bld = bld
	_home_title.text = GameData.BUILDING_NAMES[kind] + ((" %d" % GameState.building_number(bld)) if all.size() > 1 else "")
	_fill_home()
	_home_layer.visible = true


func _fill_home() -> void:
	_home_refresh = 0.5
	for c in _home_box.get_children():
		_home_box.remove_child(c)
		c.queue_free()
	var home := _home_kind
	var hungry := 0
	var n_ready := 0
	var feed_cost := 0
	for kind in GameData.ANIMALS:
		var info: Dictionary = GameData.ANIMALS[kind]
		if info.home != home:
			continue
		var list: Array = GameState.animals_in(_home_bld).filter(func(x): return x.kind == kind)
		var h := 0
		var r := 0
		var soon := 1e9
		for a in list:
			if a.state == "hungry":
				h += 1
			elif a.state == "ready":
				r += 1
			else:
				soon = minf(soon, a.left)
		hungry += h
		n_ready += r
		for a in list:
			if a.state == "hungry":
				feed_cost += GameState.animal_feed_cost(a)
		var cap: int = GameState.building_cap(home)
		var line := _label("%s %d/%d마리 · 밖 %d/%d · 배고파요 %d · 다 됐어요 %d%s" % [info.name, list.size(), cap,
				GameState.roaming_count(home), GameData.ROAM_MAX[home], h, r,
				(" · 다음 %s %d분 뒤" % [GameData.PRODUCTS[info.product].name, int(ceil(soon / 60.0))]) if soon < 1e8 else ""])
		_home_box.add_child(line)
		# 건물마다 사는 동물이 따로예요 (사용자 2026-12-02). 새 건물은 비어 있고, 동물 창에서 옮길 수 있어요
		if GameState.building_count(home) > 1:
			var all_n: int = GameState.animals_of(kind).size()
			var tip := _label("%s 모두 합쳐 %d/%d마리 · 동물을 눌러 '다른 %s로 옮기기'를 할 수 있어요" % [GameData.BUILDING_NAMES[home], all_n, GameState.animal_max(kind), GameData.BUILDING_NAMES[home]])
			tip.add_theme_font_size_override("font_size", 17)
			tip.add_theme_color_override("font_color", Color(0.45, 0.33, 0.25))
			_home_box.add_child(tip)
		# 한 마리씩: 누르면 그 동물 창 (이름 바꾸기, 성격, 성별)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		_home_box.add_child(grid)
		for a in list:
			grid.add_child(_animal_row(a))
		if list.is_empty():
			var empty := _label("아직 비어 있어요. 아래에서 %s을(를) 데려오거나 다른 %s에서 옮겨 와요" % [info.name, GameData.BUILDING_NAMES[home]])
			empty.add_theme_font_size_override("font_size", 17)
			empty.modulate.a = 0.75
			_home_box.add_child(empty)
		if GameState.animals_of(kind).size() > GameState.animal_max(kind):
			var over := _label("자리보다 %d마리 많아요. 상점에서 %s을(를) 하나 더 짓기 전엔 더 들일 수 없어요" % [GameState.animals_of(kind).size() - GameState.animal_max(kind), GameData.BUILDING_NAMES[home]])
			over.add_theme_color_override("font_color", Color("#c0602a"))
			over.add_theme_font_size_override("font_size", 18)
			_home_box.add_child(over)
		# 교배 중인 아기
		var bd: Dictionary = GameData.BREEDING[kind]
		for b in GameState.breeding:
			if b.kind != kind:
				continue
			var m := GameState.animal_by_id(int(b.mom))
			var d := GameState.animal_by_id(int(b.dad))
			var lf := int(ceil(float(b.left)))
			var bl := _label("♥ %s × %s · %s %d:%02d" % [m.get("name", "?"), d.get("name", "?"), bd.wait, lf / 60, lf % 60])
			bl.add_theme_color_override("font_color", Color("#d0507a"))
			_home_box.add_child(bl)
		if GameState.breeding_unlocked(kind):
			var hint := _label("암컷과 수컷을 눌러 '짝 지어 주기'를 하면 %s 가 태어나요. 희귀 기운이 있는 둘이 만나면 희귀종이 나올 수도!" % bd.baby)
			hint.add_theme_font_size_override("font_size", 18)
			hint.add_theme_color_override("font_color", Color(0.45, 0.33, 0.25))
			_home_box.add_child(hint)
		else:
			var hint := _label("Lv.%d 부터 %s 교배를 할 수 있어요" % [bd.level, info.name])
			hint.add_theme_font_size_override("font_size", 18)
			hint.add_theme_color_override("font_color", Color(0.45, 0.33, 0.25))
			_home_box.add_child(hint)
		# 데려오기: 지금 레벨에 살 수 있는 품종마다 버튼
		var buys := HFlowContainer.new()
		buys.add_theme_constant_override("h_separation", 8)
		buys.add_theme_constant_override("v_separation", 8)
		_home_box.add_child(buys)
		for br in GameData.BREED_ORDER[kind]:
			var bi: Dictionary = GameData.ANIMAL_BREEDS[kind][br]
			if br != "basic":
				continue
			var buy := _shop_button("%s (%d 코인)" % [bi.name, GameState.breed_price(kind, br)])
			buy.custom_minimum_size.x = 240
			buy.modulate.a = 1.0 if GameState.can_buy_animal(kind, br) == "" else 0.5
			buy.pressed.connect(func():
				GameState.opened_building = _home_bld  # 이 건물에 들어와요 (자리 없으면 다른 건물)
				GameState.buy_animal(kind, br)
				_fill_home())
			buys.add_child(buy)
	if home == "barn" and GameState.has_ox():
		_home_box.add_child(_label("%s 도 여기서 살아요. 굳은 밭을 알아서 갈아 줘요" % GameState.ox_info().name))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_home_box.add_child(row)
	var feed := _shop_button("먹이 주기 (에너지 %d)" % feed_cost)
	feed.custom_minimum_size.x = 260
	feed.modulate.a = 1.0 if hungry > 0 else 0.5
	feed.pressed.connect(func():
		GameState.feed_animals(home, _home_bld)
		_fill_home())
	row.add_child(feed)
	var collect_btn := _shop_button(("달걀 줍기 (%d)" if home == "coop" else "우유 짜기 (%d)") % n_ready)
	collect_btn.custom_minimum_size.x = 200
	collect_btn.modulate.a = 1.0 if n_ready > 0 else 0.5
	collect_btn.pressed.connect(func():
		GameState.collect_animals(home, _home_bld)
		_fill_home())
	row.add_child(collect_btn)


func _animal_face(kind: String, size: float, breed := "basic") -> TextureRect:
	## 동물 그림 한 장 (서 있는 그림의 첫 칸). 품종 그림이 없으면 색을 입혀요
	var at := AtlasTexture.new()
	at.atlas = load(_breed_tex_path(kind, breed))
	at.region = Rect2(100, 182, 120, 120) if kind == "chicken" else Rect2(40, 96, 240, 210)  # 그림이 있는 부분만
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size, size)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate = _breed_tint(kind, breed)
	return tr


func _animal_state_text(a: Dictionary) -> String:
	var product: String = GameData.PRODUCTS[GameData.ANIMALS[a.kind].product].name
	if a.state == "baby":
		var bl := int(ceil(a.left))
		return "아기 · 다 크기까지 %d:%02d" % [bl / 60, bl % 60]
	if a.state == "hungry":
		return "배고파요"
	if a.state == "ready":
		return "%s 다 됐어요!" % product
	var left := int(ceil(a.left))
	return "%s 만드는 중 %d:%02d" % [product, left / 60, left % 60]


func _animal_row_text(a: Dictionary) -> String:
	var state_col := "#3c9a2e" if a.state == "ready" else ("#d0702a" if a.state == "hungry" else "#7a6a5a")
	# 희귀 기운(숨은 희귀 유전자 하나)도 목록에서 바로 보여요: ✧색 = 색 희귀종, ✧무늬 = 무늬 희귀종 쪽
	var rg: Array = [] if GameState.is_rare(a) else GameState.rare_genes(a)
	var rare_txt := "" if rg.is_empty() else " [color=#b070d0]✧%s[/color]" % "·".join(rg.map(func(g): return GameData.GENE_NAMES[g]))
	var where := "" if a.get("out", true) else "[color=#8a7a6a]집 안 · [/color]"
	return "[color=#%s]%s[/color] · %s%s\n%s[color=%s]%s[/color]" % [GameData.GENDER_COLORS[a.gender].to_html(false), GameState.gender_name(a),
			GameData.PERSONALITIES[a.personality].name, rare_txt, where, state_col, _animal_state_text(a)]


func _refresh_mate_rows() -> void:
	## 짝 고르기 창: 동물 줄의 상태(만드는 중 3:48 같은 남은 시간)와 짝짓기 버튼을 그 자리에서 고쳐요
	for line in _mate_box.get_children():
		if line.get_child_count() < 2 or not line.get_child(0).has_meta("sub"):
			continue
		var row: Button = line.get_child(0)
		var b := GameState.animal_by_id(int(row.get_meta("id")))
		if b.is_empty():
			continue
		var t := _animal_row_text(b)
		var sub: RichTextLabel = row.get_meta("sub")
		if sub.text != t:
			sub.text = t
		var why := GameState.can_breed(_mate_id, int(b.id))
		var col: VBoxContainer = line.get_child(1)
		col.get_child(1).modulate.a = 1.0 if why == "" else 0.5
		if col.get_child_count() > 2:
			col.get_child(2).text = why


func _animal_row(a: Dictionary) -> Button:
	## 닭장/축사 창의 한 줄: 그림, 이름, 성별·성격, 상태
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(290, 74)
	var st := _round_style(Color("#ffffff"), Color("#d9b48a"), 3, 18)
	var st2 := _round_style(Color("#ffeac2"), Color("#c08c58"), 3, 18)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st2)
	b.add_theme_stylebox_override("pressed", st2)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.add_child(_animal_face(a.kind, 64, a.breed))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var nm := Label.new()
	nm.text = a.name + (" " + GameState.animal_grade(a).star if GameState.animal_grade(a).star != "" else "") + (" ✦" if GameState.is_rare(a) else "")
	nm.add_theme_font_size_override("font_size", 22)
	nm.add_theme_color_override("font_color", INK)
	nm.add_theme_constant_override("outline_size", 0)
	col.add_child(nm)
	var sub := RichTextLabel.new()
	sub.bbcode_enabled = true
	sub.fit_content = true
	sub.scroll_active = false
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	sub.custom_minimum_size = Vector2(210, 0)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("normal_font_size", 17)
	sub.add_theme_color_override("default_color", Color(0.45, 0.33, 0.25))
	sub.text = _animal_row_text(a)
	b.set_meta("sub", sub)
	b.set_meta("id", int(a.id))
	col.add_child(sub)
	var id := int(a.id)
	b.pressed.connect(func():
		Sfx.play("click")
		_open_animal(id))
	return b


func _build_animal_window(root: Control) -> void:
	## 동물 하나 창: 그림, 이름(바꾸기), 성별, 성격, 품종, 상태, 이 동물만 먹이/거두기
	var p := _popup(root, "닭", 620)
	_animal_layer = p[0]
	_an.title = p[2].get_child(0)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	p[1].add_child(body)
	var pic_bg := PanelContainer.new()
	pic_bg.add_theme_stylebox_override("panel", _round_style(Color("#d8efb8"), Color("#a5cf7a"), 3, 24))
	body.add_child(pic_bg)
	_an.pic_box = pic_bg
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(info)
	_an.info = RichTextLabel.new()
	_an.info.bbcode_enabled = true
	_an.info.fit_content = true
	_an.info.scroll_active = false
	_an.info.custom_minimum_size = Vector2(380, 0)
	_an.info.add_theme_font_size_override("normal_font_size", 21)
	_an.info.add_theme_color_override("default_color", INK)
	info.add_child(_an.info)
	_an.desc = _label("")
	_an.desc.custom_minimum_size.x = 380
	_an.desc.add_theme_font_size_override("font_size", 18)
	_an.desc.add_theme_color_override("font_color", Color(0.45, 0.33, 0.25))
	info.add_child(_an.desc)
	_an.state = _label("")
	_an.state.custom_minimum_size.x = 380
	info.add_child(_an.state)
	# 이름 바꾸기 줄 (처음엔 숨김)
	var edit_row := HBoxContainer.new()
	edit_row.add_theme_constant_override("separation", 8)
	edit_row.visible = false
	p[1].add_child(edit_row)
	_an.edit_row = edit_row
	var le := LineEdit.new()
	le.max_length = GameData.ANIMAL_NAME_MAX
	le.placeholder_text = "새 이름 (%d글자까지)" % GameData.ANIMAL_NAME_MAX
	le.custom_minimum_size = Vector2(330, 56)
	le.add_theme_font_size_override("font_size", 24)
	le.add_theme_color_override("font_color", INK)
	le.add_theme_color_override("font_placeholder_color", Color(0.6, 0.5, 0.42))
	le.add_theme_color_override("caret_color", INK)
	var les := _round_style(Color.WHITE, Color("#c08c58"), 3, 16)
	les.content_margin_left = 14
	le.add_theme_stylebox_override("normal", les)
	le.add_theme_stylebox_override("focus", les)
	edit_row.add_child(le)
	_an.edit = le
	var ok := _shop_button("좋아요")
	ok.custom_minimum_size.x = 120
	ok.pressed.connect(_confirm_rename)
	le.text_submitted.connect(func(_t): _confirm_rename())
	edit_row.add_child(ok)
	var cancel := _shop_button("그만")
	cancel.custom_minimum_size.x = 100
	cancel.pressed.connect(func():
		_an.edit.release_focus()
		_an.edit_row.visible = false
		_an.buttons.visible = true
		_an.buttons2.visible = true
		_an.buttons3.visible = true)
	edit_row.add_child(cancel)
	# 아래 버튼들
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p[1].add_child(row)
	_an.buttons = row
	var rename := _shop_button("이름 바꾸기")
	rename.custom_minimum_size.x = 160
	rename.pressed.connect(func():
		var a := GameState.animal_by_id(_an_id)
		_an.edit.text = a.get("name", "")
		_an.edit_row.visible = true
		_an.buttons.visible = false
		_an.buttons2.visible = false
		_an.buttons3.visible = false
		_an.edit.grab_focus()
		_an.edit.select_all())
	row.add_child(rename)
	_an.feed = _shop_button("먹이 주기")
	_an.feed.custom_minimum_size.x = 180
	_an.feed.pressed.connect(func(): GameState.feed_animal(_an_id))
	row.add_child(_an.feed)
	_an.collect = _shop_button("거두기")
	_an.collect.custom_minimum_size.x = 150
	_an.collect.pressed.connect(func(): GameState.collect_animal(_an_id))
	row.add_child(_an.collect)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	p[1].add_child(row2)
	_an.buttons2 = row2
	_an.mate = _shop_button("짝 지어 주기")
	_an.mate.custom_minimum_size.x = 160
	_an.mate.pressed.connect(func():
		var ma := GameState.animal_by_id(_an_id)
		if not ma.is_empty() and not GameState.breeding_unlocked(ma.kind):
			Sfx.play("nope")
			GameState.message.emit("%s 짝 지어 주기는 Lv.%d 부터 돼요" % [GameData.ANIMALS[ma.kind].name, GameData.BREEDING[ma.kind].level])
			return
		_open_mate(_an_id))
	row2.add_child(_an.mate)
	_an.release = _shop_button("떠나보내기")
	_an.release.custom_minimum_size.x = 150
	_an.release.add_theme_stylebox_override("normal", _round_style(Color("#c8a080"), Color.WHITE, 3, 26))
	_an.release.pressed.connect(func():
		if not _release_armed:
			_release_armed = true
			return
		_release_armed = false
		if GameState.release_animal(_an_id):
			_animal_layer.visible = false)
	row2.add_child(_an.release)
	_an.roam = _shop_button("밖에 내보내기")
	_an.roam.custom_minimum_size.x = 170
	_an.roam.pressed.connect(func():
		var a := GameState.animal_by_id(_an_id)
		if not a.is_empty():
			GameState.set_animal_out(_an_id, not a.get("out", true)))
	row2.add_child(_an.roam)
	_an.home = _shop_button("닭장 보기")
	_an.home.custom_minimum_size.x = 130
	_an.home.pressed.connect(func():
		var a := GameState.animal_by_id(_an_id)
		_animal_layer.visible = false
		if not a.is_empty():
			_open_home(GameData.ANIMALS[a.kind].home, str(a.get("bld", ""))))
	row.add_child(_an.home)
	# 같은 종류 다른 건물로 옮기기 (건물이 2개 이상일 때만 보여요)
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 10)
	p[1].add_child(row3)
	_an.buttons3 = row3
	_an.move = _shop_button("다른 닭장으로 옮기기")
	_an.move.custom_minimum_size.x = 300
	_an.move.pressed.connect(func():
		var a := GameState.animal_by_id(_an_id)
		if a.is_empty():
			return
		var to := _next_building_for(a)
		if to == "":
			Sfx.play("nope")
			GameState.message.emit("다른 %s에 빈자리가 없어요" % GameData.BUILDING_NAMES[GameData.ANIMALS[a.kind].home])
			return
		if GameState.move_animal(_an_id, to):
			_update_animal())
	row3.add_child(_an.move)


func _open_animal(id: int) -> void:
	var a := GameState.animal_by_id(id)
	if a.is_empty():
		return
	_an_id = id
	_home_layer.visible = false
	for c in _an.pic_box.get_children():
		c.queue_free()
	_an.pic_box.add_child(_animal_face(a.kind, 170, a.breed))
	_release_armed = false
	_an.edit_row.visible = false
	_an.buttons.visible = true
	_an.buttons2.visible = true
	_an.buttons3.visible = true
	_an.home.text = GameData.BUILDING_NAMES[GameData.ANIMALS[a.kind].home] + " 보기"
	_animal_layer.visible = true
	_update_animal()


func _next_building_for(a: Dictionary) -> String:
	## 이 동물이 사는 건물 다음 순서에서 자리가 남은 같은 종류 건물 (없으면 "")
	var home: String = GameData.ANIMALS[a.kind].home
	var all: Array = GameState.home_buildings(home)
	var cur := all.find(str(a.get("bld", "")))
	for i in range(1, all.size() + 1):
		var b: String = all[(cur + i) % all.size()]
		if b != str(a.get("bld", "")) and GameState.animals_in(b).size() < GameState.building_cap(home):
			return b
	return ""


func _confirm_rename() -> void:
	if GameState.rename_animal(_an_id, _an.edit.text):
		_an.edit.release_focus()
		_an.edit_row.visible = false
		_an.buttons.visible = true
		_an.buttons2.visible = true
		_an.buttons3.visible = true
		_update_animal()


func _update_animal() -> void:
	var a := GameState.animal_by_id(_an_id)
	if a.is_empty():
		_animal_layer.visible = false
		return
	_an.title.text = a.name
	var tr: Dictionary = GameData.PERSONALITIES[a.personality]
	var gr: Dictionary = GameState.animal_grade(a)
	var info_text := "[color=#%s]%s[/color] · %s%s\n성격: %s · 등급: %s %s" % [GameData.GENDER_COLORS[a.gender].to_html(false),
			GameState.gender_name(a), "[color=#c08000]✦ 희귀종 [/color]" if GameState.is_rare(a) else "", GameState.breed_name(a), tr.name, gr.name, gr.star]
	var rg: Array = GameState.rare_genes(a)
	if not rg.is_empty() and not GameState.is_rare(a):
		info_text += "\n[color=#b070d0]✧ 희귀 기운: %s[/color]" % ", ".join(rg.map(func(g): return GameData.GENE_NAMES[g]))
		info_text += "\n[color=#9a7ab0][font_size=17]같은 기운끼리 만나면 %s[/font_size][/color]" % ", ".join(rg.map(func(g): return GameData.ANIMAL_BREEDS[a.kind][GameData.RARE_BY_GENES[a.kind][g]].name))
	if int(a.gen) > 0:
		info_text += "\n%d대손" % (int(a.gen) + 1)
	if _an.info.text != info_text:
		_an.info.text = info_text
	_an.desc.text = tr.desc + ("\n" + GameState.breed_info(a).desc if GameState.breed_info(a).has("desc") else "")
	_an.state.text = "지금: " + _animal_state_text(a)
	var cost := GameState.animal_feed_cost(a)
	_an.feed.text = "먹이 주기 (에너지 %d)" % cost
	_an.feed.modulate.a = 1.0 if a.state == "hungry" else 0.5
	_an.collect.text = "달걀 줍기" if a.kind == "chicken" else "우유 짜기"
	_an.collect.modulate.a = 1.0 if a.state == "ready" else 0.5
	var home_b: String = GameData.ANIMALS[a.kind].home
	_an.move.visible = GameState.building_count(home_b) > 1
	if _an.move.visible:
		var to := _next_building_for(a)
		_an.move.text = ("%s %d 로 옮기기" % [GameData.BUILDING_NAMES[home_b], GameState.building_number(to)]) if to != "" else "다른 %s에 빈자리 없음" % GameData.BUILDING_NAMES[home_b]
		_an.move.modulate.a = 1.0 if to != "" else 0.5
		_an.home.text = "%s %d 보기" % [GameData.BUILDING_NAMES[home_b], GameState.building_number(str(a.get("bld", "")))]
	var is_out: bool = a.get("out", true)
	_an.roam.text = "집에 들이기" if is_out else "밖에 내보내기"
	var home2: String = GameData.ANIMALS[a.kind].home
	_an.roam.modulate.a = 1.0 if is_out or GameState.roaming_count(home2) < int(GameData.ROAM_MAX[home2]) else 0.5
	# 레벨이 안 돼도 버튼은 보여 줘요 (흐리게, 누르면 몇 레벨부터인지 알려 줘요)
	var mate_open: bool = GameState.breeding_unlocked(a.kind)
	_an.mate.visible = true
	_an.mate.text = "짝 지어 주기" if mate_open else "짝 지어 주기 (Lv.%d)" % GameData.BREEDING[a.kind].level
	_an.mate.modulate.a = 1.0 if mate_open and a.state != "baby" and float(a.get("rest", 0.0)) <= 0.0 else 0.5
	_an.release.text = ("정말요? (+%d 코인)" % GameState.release_price(a)) if _release_armed else "떠나보내기"
	if float(a.get("rest", 0.0)) > 0.0 and a.state != "baby":
		_an.state.text += "\n짝짓기 뒤 쉬는 중 (%d분)" % int(ceil(float(a.rest) / 60.0))


func _build_mate_window(root: Control) -> void:
	## 짝 고르기: 고른 동물과 반대 성별 동물 목록. 누르면 바로 짝을 지어요
	var p := _popup(root, "누구와 짝을 지어 줄까요?", 660)
	_mate_layer = p[0]
	_mate_title = p[2].get_child(0)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(630, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p[1].add_child(sc)
	_mate_box = VBoxContainer.new()
	_mate_box.add_theme_constant_override("separation", 8)
	_mate_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_mate_box)


func _open_mate(id: int) -> void:
	var a := GameState.animal_by_id(id)
	if a.is_empty():
		return
	if a.state == "baby":
		GameState.message.emit("%s 는 아직 아기예요" % a.name)
		return
	_mate_id = id
	_mate_refresh = 0.5
	for c in _mate_box.get_children():
		_mate_box.remove_child(c)
		c.queue_free()
	var bd: Dictionary = GameData.BREEDING[a.kind]
	_mate_title.text = "%s 의 짝 고르기" % a.name
	var head := _label("짝짓기 %d 코인 · %d분 뒤 %s 탄생. 아기는 엄마 아빠의 유전자를 하나씩 받아요." % [bd.price, int(bd.seconds / 60.0), bd.baby])
	head.add_theme_font_size_override("font_size", 19)
	_mate_box.add_child(head)
	var other := "m" if a.gender == "f" else "f"
	var n := 0
	for b in GameState.animals_of(a.kind):
		if b.gender != other:
			continue
		n += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		_mate_box.add_child(line)
		var row := _animal_row(b)
		row.custom_minimum_size.x = 330
		for cn in row.pressed.get_connections():
			row.pressed.disconnect(cn.callable)
		line.add_child(row)
		var why := GameState.can_breed(id, int(b.id))
		var odds := GameState.rare_odds(id, int(b.id))
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(col)
		var ol := _ink_label("희귀종 확률 %d%%" % int(round(odds * 100.0)) if odds > 0.0 else "희귀 기운 없음", 18)
		ol.add_theme_color_override("font_color", Color("#b070d0") if odds > 0.0 else Color(0.55, 0.45, 0.38))
		col.add_child(ol)
		var go := _shop_button("짝 지어 주기 ♥")
		go.custom_minimum_size.x = 220
		go.modulate.a = 1.0 if why == "" else 0.5
		var bid := int(b.id)
		go.pressed.connect(func():
			if GameState.start_breeding(id, bid):
				_mate_layer.visible = false
				_animal_layer.visible = false)
		row.pressed.connect(func(): go.emit_signal("pressed"))
		col.add_child(go)
		var wl := _ink_label(why, 16)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size.x = 220
		col.add_child(wl)
	if n == 0:
		_mate_box.add_child(_label("짝이 될 %s 이(가) 없어요. 상점에서 %s 을(를) 데려와요." % [GameData.GENDER_NAMES[a.kind][other], GameData.GENDER_NAMES[a.kind][other]]))
	_mate_layer.visible = true


func _on_animal_born(id: int) -> void:
	var a := GameState.animal_by_id(id)
	if a.is_empty():
		return
	if GameState.is_rare(a):
		_confetti()
		_open_animal(id)


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_font_size_override("font_size", 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 580
	return l


func _build_place_bar(root: Control) -> void:
	## 심기/물 주기/밭 놓기 같은 '도구 쓰는 중' 표시: 화면 위 가운데, 대화 상자와 다르게 생긴 도구 막대
	_place_bar = PanelContainer.new()
	var sb := _round_style(Color("#fffaf0"), Color("#e8a23a"), 4, 36)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	_place_bar.add_theme_stylebox_override("panel", sb)
	_place_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_place_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_place_bar.add_child(row)
	# 지금 쓰는 도구 그림 (동그란 노란 바탕)
	var badge := PanelContainer.new()
	var bsb := _round_style(Color("#ffd970"), Color("#e8a23a"), 3, 30)
	bsb.set_content_margin_all(4)
	badge.add_theme_stylebox_override("panel", bsb)
	row.add_child(badge)
	_place_icon = TextureRect.new()
	_place_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place_icon.custom_minimum_size = Vector2(48, 48)
	badge.add_child(_place_icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	_place_title = Label.new()
	_place_title.add_theme_font_size_override("font_size", 24)
	_place_title.add_theme_color_override("font_color", Color("#c0601a"))
	_place_title.add_theme_constant_override("outline_size", 0)
	col.add_child(_place_title)
	_place_label = Label.new()
	_place_label.add_theme_font_size_override("font_size", 18)
	_place_label.add_theme_color_override("font_color", Color("#6b4a30"))
	_place_label.add_theme_constant_override("outline_size", 0)
	col.add_child(_place_label)
	var done := _shop_button("다 했어요")
	done.custom_minimum_size.x = 140
	done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_place_done = done
	done.pressed.connect(func():
		GameState.brush = ""
		GameState.placing_field = false
		GameState.placing_building = ""
		GameState.placing_deco = "")
	row.add_child(done)
	var build := _shop_button("여기에 짓기")
	build.custom_minimum_size.x = 160
	build.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_place_build = build
	build.pressed.connect(func():
		GameState.place_building(GameState.placing_at, true))
	build.visible = false
	row.add_child(build)
	# 화면 위 가운데 (날짜 줄과 알림 글 아래): 아래쪽 안내 상자, 조이스틱, 가방 버튼과 안 겹쳐요
	_place_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_place_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 0)
	_place_bar.offset_top = 128
	_place_bar.visible = false


func _place_icon_path() -> String:
	## 놓기 막대 왼쪽 그림: 심는 작물, 물뿌리개, 괭이...
	var b := GameState.brush
	var path := "res://assets/art/icon_move.png"
	if b.begins_with("plant:"):
		path = "res://assets/art/item_%s.png" % b.substr(6)
		if not ResourceLoader.exists(path):
			path = "res://assets/art/icon_seed.png"
	elif b != "":
		path = {"water": "res://assets/art/icon_water.png", "till": "res://assets/art/icon_hoe.png",
				"fertilize": "res://assets/art/icon_fertilizer.png", "harvest": "res://assets/art/icon_pickup.png"}.get(b, path)
	elif GameState.placing_field:
		path = "res://assets/art/item_field.png"
	elif GameState.placing_deco != "":
		var dp := "res://assets/art/%s.png" % GameState.placing_deco
		if ResourceLoader.exists(dp):
			path = dp
	return path


# ---------- 밭을 누르면 뜨는 선택지 / 작물 상태 창 ----------

func _build_tile_menu(root: Control) -> void:
	_menu_layer = Control.new()
	root.add_child(_menu_layer)
	_menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_layer.visible = false
	# 빈 곳을 누르면 닫혀요 (그 칸으로 걸어가지는 않아요)
	_menu_layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_tile_menu())
	_menu_anchor = Control.new()
	_menu_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_layer.add_child(_menu_anchor)


func _open_tile_menu(tile: Vector2i) -> void:
	var t = GameState.get_tile(tile)
	if t == null:
		return
	_menu_tile = tile
	Sfx.play("click")
	if t.ground == "forest":
		_show_menu_mode("tree")
		return
	_show_menu_mode("crop" if t.crop != "" else "field")


func _show_menu_mode(mode: String) -> void:
	_menu_mode = mode
	for c in _menu_anchor.get_children():
		c.queue_free()
	_status = {}
	_seed_card = null
	_seed_panel = null
	_seed_scroll = null
	if mode != "seeds":
		_seed_pick = ""
	GameState.seed_preview = _seed_pick
	var t: Dictionary = GameState.get_tile(_menu_tile)
	var items := []  # [아이콘, 글자, 흐리게?, 행동]
	match mode:
		"field":
			var fert: int = GameState.inventory.get("fertilizer", 0)
			items = [
				["icon_seed", "씨 뿌리기", not t.tilled, "seeds"],
				["icon_hoe", "밭 갈기", t.tilled, "till"],
				["icon_fertilizer", "비료 (%d)" % fert, fert <= 0 or t.nutrient >= 100, "fertilize"],
				["icon_pickup", "거두기", false, "pickup"],
			]
			var info := "갈아 둔 밭" if t.tilled else "흙이 굳었어요. 먼저 갈아요"
			_menu_caption("%s · 영양분 %d%%" % [info, t.nutrient], Vector2(0, -258))
		"seeds":
			# 씨앗은 칸 위 동그라미 대신 화면 아래 막대에 (지금 심기 / 봄 / 여름 / 가을 / 겨울 탭)
			_build_seed_panel()
			if _seed_pick != "":
				_build_seed_card(_seed_pick)
			return
		"crop":
			_build_status_panel(t)
			return
		"tree":
			var busy: bool = GameState.tree_pushing()
			items = [["round_tree", "치우기 · 에너지 %d" % GameState.TREE_PUSH_COST, busy or GameState.energy < GameState.TREE_PUSH_COST, "push_tree"]]
			if not busy and GameState.energy < GameState.TREE_PUSH_COST:
				_menu_caption("에너지가 %d 있어야 해요 (지금 %d)" % [GameState.TREE_PUSH_COST, GameState.energy], Vector2(0, -258))
			else:
				_menu_caption("큰 나무: 거북 할아버지가 트랙터로 밀어 줘요", Vector2(0, -258))
	var n := items.size()
	_menu_scale = 1.0
	_menu_rows = 1
	_menu_half_w = 260.0
	if n <= 5:
		for i in n:
			var k := i - (n - 1) * 0.5
			var pos := Vector2(k * 124, -170 + k * k * 14)  # 칸 위에 둥글게 펼쳐요
			_menu_bubble(items[i], pos)
	else:
		# 많으면 두 줄로 (위 줄이 조금 더 많게). 화면 폭(오른쪽 버튼 줄 빼고)에 안 들어가면
		# (씨앗이 많거나 글씨를 '아주 크게' 했을 때) 세 줄로 바꾸고, 그래도 넓으면 동그라미를 조금 줄여요
		var avail := _root.size.x - 24.0 - 140.0
		var rows := 2
		if int(ceil(n / 2.0)) * 118.0 + 40.0 > avail:
			rows = 3
		var per := int(ceil(float(n) / rows))
		var need_w := per * 118.0 + 40.0
		var sc := clampf(avail / need_w, 0.6, 1.0)
		var compact := rows > 2 or sc < 1.0  # 이름과 달을 두 줄로 써서 옆 글자와 안 겹치게
		var row_h := 150.0 if compact else 128.0
		_menu_scale = sc
		_menu_rows = rows
		_menu_half_w = need_w * sc * 0.5
		for i in n:
			var row_i := i / per
			var cnt := mini(per, n - row_i * per)
			var k := (i - row_i * per) - (cnt - 1) * 0.5
			var it: Array = items[i].duplicate()
			if compact:
				it[1] = str(it[1]).replace(" · ", "\n")
			_menu_bubble(it, Vector2(k * 118 * sc, -162.0 * sc - (rows - 1 - row_i) * row_h * sc), sc)


func _menu_caption(text: String, pos: Vector2) -> void:
	var pill := PanelContainer.new()
	var sb := _round_style(Color(1, 1, 1, 0.92), Color("#7a4c30"), 3, 20)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)
	pill.add_child(l)
	_menu_anchor.add_child(pill)
	pill.reset_size()
	pill.position = pos - Vector2(pill.size.x * 0.5, 0)


func _menu_bubble(item: Array, pos: Vector2, sc := 1.0) -> void:
	var b := Button.new()
	b.icon = load("res://assets/art/%s.png" % item[0])
	b.expand_icon = true
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(92, 92) * sc
	b.position = pos - Vector2(46, 46) * sc
	b.add_theme_constant_override("icon_max_width", int(72 * sc))
	var st := _round_style(Color(1, 1, 1, 0.95), Color("#7a4c30"), 4, 46)
	st.set_content_margin_all(8)
	st.shadow_color = Color(0, 0, 0, 0.2)
	st.shadow_size = 6
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	if item[2]:
		b.modulate = Color(1, 1, 1, 0.5)
	b.pressed.connect(_on_menu_pick.bind(item[3], item[2]))
	_menu_anchor.add_child(b)
	var l := Label.new()
	l.text = item[1]
	var two_lines := str(item[1]).contains("\n")
	l.add_theme_font_size_override("font_size", 17 if two_lines else 19)
	l.add_theme_constant_override("line_spacing", -4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(150 * sc, 46 if two_lines else 28)
	l.position = pos + Vector2(-75 * sc, 44 * sc)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if item[2]:
		l.modulate = Color(1, 1, 1, 0.7)
	_menu_anchor.add_child(l)
	if item.size() > 4 and item[4]:
		# 고른 씨앗: 초록 테두리로 크게
		var pst := _round_style(Color(0.93, 1, 0.88, 1), Color("#3a9a2a"), 7, 50)
		pst.set_content_margin_all(8)
		pst.shadow_color = Color(0.2, 0.6, 0.1, 0.35)
		pst.shadow_size = 10
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, pst)
		b.size = Vector2(104, 104) * sc
		b.position = pos - Vector2(52, 52) * sc


func _on_menu_pick(action: String, dimmed: bool) -> void:
	Sfx.play("click")
	if action == "seeds":
		if dimmed:
			GameState.plant(_menu_tile, "turnip")  # 안 되는 이유를 알려 줘요 (갈지 않은 밭)
			return
		_seed_tab = "now"
		_seed_scroll_x = 0
		_show_menu_mode("seeds")
		return
	if action == "back":
		_show_menu_mode("field")
		return
	if _menu_mode == "seeds" and action.begins_with("plant:"):
		# 씨앗을 누르면 바로 심지 않고 정보 카드를 보여 줘요. 한 번 더 누르거나 '뿌리기'로 심어요
		var sid := action.substr(6)
		if GameState.level < GameData.CROPS[sid].unlock_level:
			GameState.do_action(_menu_tile, action)  # 잠긴 씨앗: 안 되는 이유만
			return
		if sid != _seed_pick:
			_seed_pick = sid
			if _seed_scroll:
				_seed_scroll_x = _seed_scroll.scroll_horizontal
			_show_menu_mode("seeds")
			return
		if dimmed:
			GameState.do_action(_menu_tile, action)
			return
	var tile := _menu_tile
	_close_tile_menu()
	if dimmed:
		GameState.do_action(tile, action)  # 걸어가지 않고 안 되는 이유만 알려 줘요
	else:
		if action.begins_with("plant:"):
			# '뿌리기'를 누르면 그 밭은 바로 심어져요. 해달이는 걸어가서 씨 뿌리는 동작만 해요
			# (플레이 평가 2026-12-03: 뿌리기를 눌렀는데 아직 안 심어져서 밭을 또 눌렀어요)
			GameState.do_action(tile, action)
			var pt = GameState.get_tile(tile)
			if pt == null or pt.crop == "":
				return  # 못 심었어요 (에너지·코인 부족 등). 이유는 알림으로 나와요
		get_node("../Player").go_and_act(tile, action)
		if action.begins_with("plant:") or action in ["water", "till", "fertilize"]:
			GameState.brush = action  # 이어서 다른 밭을 누르거나 쭉 끌면 같은 일을 해요



# ---------- 씨앗 고르기 막대 (화면 아래) ----------
# 작물이 20개까지 늘어서 칸 위에 동그라미로 펼치면 화면을 다 가렸어요 (사용자 2026-12-02).
# 이제 화면 아래 막대에 '지금 심기' 탭이 먼저 열리고, 봄/여름/가을/겨울 탭으로 다른 계절 작물을 미리 봐요.

const SEED_TABS := [["now", "지금 심기"], ["spring", "봄"], ["summer", "여름"], ["autumn", "가을"], ["winter", "겨울"]]


func _seed_tab_ids(tab: String) -> Array:
	## 탭에 보일 작물: 해금된 것 + 다음에 열릴 것 하나 (흐리게)
	var out := []
	var all_year := []
	var next_locked := ""
	for id in GameData.CROP_ORDER:
		var c: Dictionary = GameData.CROPS[id]
		var ms: Array = GameData.crop_months(id)
		var fits: bool
		if tab == "now":
			fits = GameState.in_season(id)
		else:
			fits = false
			for m in GameData.SEASON_MONTHS[tab]:
				if m in ms:
					fits = true
		if not fits:
			continue
		if GameState.level < c.unlock_level:
			if next_locked == "":
				next_locked = id
			continue
		# 계절 탭에서는 그 계절 작물을 앞에, 사계절 작물은 뒤에 둬요
		if tab != "now" and ms.size() >= 12:
			all_year.append(id)
		else:
			out.append(id)
	out.append_array(all_year)
	if next_locked != "":
		out.append(next_locked)
	return out


func _build_seed_panel() -> void:
	var panel := PanelContainer.new()
	var sb := _round_style(Color(1.0, 0.97, 0.89, 0.97), Color("#7a4c30"), 4, 22)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_anchor.add_child(panel)
	_seed_panel = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	# 위 줄: 탭 + 뒤로
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var cur_season: String = GameState.date_info().season
	for t in SEED_TABS:
		var tid: String = t[0]
		var text: String = t[1]
		if tid == cur_season:
			text += " (지금)"
		var tb := _shop_button(text)
		tb.custom_minimum_size = Vector2(118 if tid == "now" else 84, 46)
		tb.add_theme_font_size_override("font_size", 19)
		var st := _round_style(Color("#7cc650") if tid == _seed_tab else Color("#c8b89a"), Color.WHITE, 3, 23)
		tb.add_theme_stylebox_override("normal", st)
		tb.add_theme_stylebox_override("hover", st)
		tb.pressed.connect(func():
			if _seed_tab != tid:
				_seed_tab = tid
				_seed_scroll_x = 0
				_show_menu_mode("seeds"))
		top.add_child(tb)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var hint := _ink_label("", 16)
	hint.modulate.a = 0.75
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _seed_tab != "now":
		hint.text = "%s에 심을 수 있는 작물" % GameData.SEASON_NAMES[_seed_tab]
	top.add_child(hint)
	var back := _shop_button("뒤로")
	back.icon = load("res://assets/art/icon_back.png")
	back.expand_icon = true
	back.add_theme_constant_override("icon_max_width", 28)
	back.custom_minimum_size = Vector2(104, 46)
	back.add_theme_font_size_override("font_size", 19)
	var bst := _round_style(Color("#e8964a"), Color.WHITE, 3, 23)
	back.add_theme_stylebox_override("normal", bst)
	back.add_theme_stylebox_override("hover", bst)
	back.pressed.connect(_on_menu_pick.bind("back", false))
	top.add_child(back)

	# 아래 줄: 씨앗들 (많으면 옆으로 넘겨요)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 136
	box.add_child(scroll)
	_seed_scroll = scroll
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	scroll.add_child(row)
	var ids := _seed_tab_ids(_seed_tab)
	for id in ids:
		row.add_child(_seed_slot(id))
	if ids.is_empty():
		row.add_child(_ink_label("이 계절에 심을 수 있는 작물이 아직 없어요", 20))


func _seed_slot(id: String) -> Control:
	## 씨앗 하나: 동그라미 그림 + 이름 + (에너지 / 심는 달 / 해금 레벨)
	var c: Dictionary = GameData.CROPS[id]
	var locked: bool = GameState.level < c.unlock_level
	var fits: bool = GameState.in_season(id)
	var ok := not locked and fits
	var picked := id == _seed_pick
	var slot := VBoxContainer.new()
	slot.add_theme_constant_override("separation", 0)
	slot.custom_minimum_size.x = 90
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(90, 82)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	slot.add_child(holder)
	var b := Button.new()
	b.icon = load("res://assets/art/item_%s.png" % id)
	b.expand_icon = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # 끌면 막대가 옆으로 넘어가요
	var bs := 78.0
	b.size = Vector2(bs, bs)
	b.position = Vector2((90 - bs) * 0.5, 2)
	b.add_theme_constant_override("icon_max_width", 58)
	var st := _round_style(Color(1, 1, 1, 0.95), Color("#7a4c30"), 4, 39)
	if picked:
		st = _round_style(Color(0.93, 1, 0.88, 1), Color("#3a9a2a"), 6, 39)
		st.shadow_color = Color(0.2, 0.6, 0.1, 0.35)
		st.shadow_size = 8
	st.set_content_margin_all(7)
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	if not ok:
		b.modulate = Color(1, 1, 1, 0.45)
	b.pressed.connect(_on_menu_pick.bind("plant:" + id, not ok))
	b.add_to_group("seed_slot")
	holder.add_child(b)
	if c.get("long", false) and not locked:
		# 오래 자라는 작물: 달 뱃지 + 시간
		var badge := Label.new()
		badge.text = "%d시간" % int(round(c.grow_seconds / 3600.0))
		badge.add_theme_font_size_override("font_size", 14)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_constant_override("outline_size", 0)
		var bsb := _round_style(Color("#5a5fb8"), Color.WHITE, 2, 10)
		bsb.content_margin_left = 6
		bsb.content_margin_right = 6
		badge.add_theme_stylebox_override("normal", bsb)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(50, -2)
		holder.add_child(badge)
	var nm: String = "Lv.%d 해금" % c.unlock_level if locked else c.name
	var name_l := _ink_label(nm, 18 if nm.length() <= 5 else 15)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(name_l)
	var sub := ""
	if locked:
		sub = c.name
	elif fits:
		sub = "%d코인" % GameData.seed_price(id)
	else:
		sub = GameData.crop_months_text(id)
	var sub_l := _ink_label(sub, 15 if sub.length() <= 7 else 13)
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.modulate = Color(0.2, 0.55, 0.15) if ok else Color(1, 1, 1, 0.65)
	if ok and GameState.coins < GameData.seed_price(id):
		sub_l.modulate = Color(0.85, 0.2, 0.15)  # 코인이 모자라요
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(sub_l)
	if not ok:
		name_l.modulate.a = 0.6
	return slot


func _place_seed_panel(vp: Vector2) -> void:
	## 막대는 화면 아래 (오른쪽 버튼 줄은 비워요). 씨앗 카드는 막대 위 오른쪽에
	var p: Control = _seed_panel
	var a := _menu_anchor.position
	var left := 8.0
	var right := vp.x - 148.0
	p.custom_minimum_size.x = right - left
	p.reset_size()
	p.position = Vector2(left, vp.y - p.size.y - 8) - a
	if _seed_scroll_x > 0 and _seed_scroll and _seed_scroll.get_h_scroll_bar().max_value > 0:
		_seed_scroll.scroll_horizontal = _seed_scroll_x
		_seed_scroll_x = -1
	if _seed_card != null:
		var card: Control = _seed_card
		card.reset_size()
		var gp := Vector2(right - card.size.x, vp.y - p.size.y - 16 - card.size.y)
		gp.y = maxf(8.0, gp.y)
		card.position = gp - a


# ---------- 씨앗 정보 카드 ----------

func _build_seed_card(id: String) -> void:
	## 씨앗을 누르면 뜨는 카드: 잘 자라는 온도, 물, 자라는 날, 심는 달 + 뿌리기 버튼
	var c: Dictionary = GameData.CROPS[id]
	var ok: bool = GameState.in_season(id)
	var card := PanelContainer.new()
	var sb := _round_style(Color("#fff7e4"), Color("#7a4c30"), 4, 22)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 8
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_anchor.add_child(card)
	_seed_card = card
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/art/item_%s.png" % id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.custom_minimum_size = Vector2(44, 44)
	head.add_child(ic)
	head.add_child(_ink_label("%s 씨앗" % c.name, 26))
	var wt: Array = GameState.water_type(id)
	_seed_line(box, "icon_temperature", "%d~%d도에서 잘 자라요" % [c.temp[0], c.temp[1]], "")
	_seed_line(box, "icon_water", GameData.water_feel(id), "수분 %d~%d 정도가 좋아요" % [wt[0], wt[1]])
	_seed_line(box, "icon_seed", "자라는 데 %s 걸려요" % GameData.grow_days_text(id), "")
	if c.has("months"):
		_seed_line(box, "icon_quest", "%s에 심어요" % GameData.crop_months_text(id), "" if ok else "지금은 심을 수 없는 달이에요")
	else:
		_seed_line(box, "icon_quest", "언제든 심을 수 있어요", "")
	var btn := _shop_button("뿌리기 (%d코인 · 에너지 %d)" % [GameData.seed_price(id), c.plant_cost])
	btn.icon = load("res://assets/art/icon_seed.png")
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", 34)
	btn.custom_minimum_size = Vector2(0, 54)
	if not ok:
		btn.modulate.a = 0.5
	btn.pressed.connect(_on_menu_pick.bind("plant:" + id, not ok))
	btn.add_to_group("tour_seed_plant")
	box.add_child(btn)
	var hint := _ink_label("초록색 밭을 누르거나 쭉 끌어도 뿌려요" if ok else "", 15)
	hint.modulate.a = 0.7
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.visible = ok
	box.add_child(hint)


func _seed_line(box: Control, icon: String, text: String, sub: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/art/%s.png" % icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(30, 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	row.add_child(col)
	col.add_child(_ink_label(text, 20))
	if sub != "":
		var l := _ink_label(sub, 16)
		l.modulate.a = 0.7
		col.add_child(l)


func _build_status_panel(t: Dictionary) -> void:
	## 자라는 작물의 상태 창: 온도, 물, 영양분을 아이콘 + 알맞은 범위 막대로 + 물 주기, 비료 주기 버튼
	var c: Dictionary = GameData.CROPS[t.crop]
	var win := PanelContainer.new()
	var sb := _round_style(Color("#fff7e4"), Color("#7a4c30"), 4, 24)
	sb.set_content_margin_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 8
	win.add_theme_stylebox_override("panel", sb)
	_menu_anchor.add_child(win)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	win.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/item_%s.png" % t.crop)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(52, 52)
	head.add_child(icon)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	title.add_child(_ink_label(c.name, 26))
	_status["time"] = _ink_label("", 17)
	_status.time.modulate.a = 0.8
	title.add_child(_status.time)
	# 예상 등급: 오른쪽에 동그란 도장
	var gp := PanelContainer.new()
	gp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(gp)
	var gl := _ink_label("", 19)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(gl)
	_status["grade_pill"] = gp
	_status["grade"] = gl

	_status["temp"] = _status_row(box, "icon_temperature", "온도")
	_status["water"] = _status_row(box, "icon_water", "물")
	_status["food"] = _status_row(box, "icon_nutrient", "영양분")
	var tr: Array = c.temp
	_status.temp.gauge.set_meta("lo", _temp_frac(tr[0]))
	_status.temp.gauge.set_meta("hi", _temp_frac(tr[1]))
	var wt: Array = GameState.water_type(t.crop)
	_status.water.gauge.set_meta("lo", wt[0] / 100.0)
	_status.water.gauge.set_meta("hi", wt[1] / 100.0)
	_status.food.gauge.set_meta("lo", GameData.NUTRIENT_GOOD / 100.0)
	_status.food.gauge.set_meta("hi", 1.0)
	_status["tip"] = _ink_label("", 15)
	_status.tip.modulate.a = 0.7
	_status.tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status.tip)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(btns)
	var w := _shop_button("물 주기")
	w.icon = load("res://assets/art/icon_water.png")
	w.expand_icon = true
	w.custom_minimum_size = Vector2(170, 52)
	w.add_theme_constant_override("icon_max_width", 36)
	w.pressed.connect(func():
		var tt: Dictionary = GameState.get_tile(_menu_tile)
		_on_menu_pick("water", tt.moisture >= GameData.WATER_MAX_TO_POUR))
	btns.add_child(w)
	_status["water_btn"] = w
	var f := _shop_button("비료 주기")
	f.icon = load("res://assets/art/icon_fertilizer.png")
	f.expand_icon = true
	f.custom_minimum_size = Vector2(170, 52)
	f.add_theme_constant_override("icon_max_width", 36)
	f.pressed.connect(func():
		var dim: bool = GameState.inventory.get("fertilizer", 0) <= 0
		_on_menu_pick("fertilize", dim))
	btns.add_child(f)
	_status["fert_btn"] = f
	_status["panel"] = win
	_update_status()


func _temp_frac(temp: float) -> float:
	## 온도 막대: -10°C ~ 40°C
	return clampf((temp + 10.0) / 50.0, 0.0, 1.0)


func _status_row(box: Control, icon: String, title: String) -> Dictionary:
	## 한 줄: [아이콘] 이름 ........ [알맞아요] / 아래에 알맞은 범위(초록)와 지금 위치(동그라미)를 보여 주는 막대
	var card := PanelContainer.new()
	var csb := _round_style(Color(1, 1, 1, 0.7), Color(0.48, 0.3, 0.19, 0.25), 2, 14)
	csb.content_margin_left = 10
	csb.content_margin_right = 12
	csb.content_margin_top = 5
	csb.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", csb)
	box.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/art/%s.png" % icon)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(32, 32)
	row.add_child(ic)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 0)
	name_box.custom_minimum_size.x = 84
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_box)
	name_box.add_child(_ink_label(title, 20))
	var sub := _ink_label("", 15)
	sub.modulate.a = 0.75
	name_box.add_child(sub)
	var gauge := Control.new()
	gauge.custom_minimum_size = Vector2(190, 24)
	gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.set_meta("lo", 0.0)
	gauge.set_meta("hi", 1.0)
	gauge.set_meta("val", 0.0)
	gauge.set_meta("col", Color("#3a8a2a"))
	gauge.draw.connect(_draw_gauge.bind(gauge))
	row.add_child(gauge)
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pill)
	var pl := Label.new()
	pl.add_theme_font_size_override("font_size", 18)
	pl.add_theme_color_override("font_color", Color.WHITE)
	pl.add_theme_constant_override("outline_size", 0)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.custom_minimum_size.x = 132
	pill.add_child(pl)
	return {"gauge": gauge, "pill": pill, "pill_label": pl, "text": sub}


func _draw_gauge(g: Control) -> void:
	var w := g.size.x
	var h := 12.0
	var y := (g.size.y - h) * 0.5
	var track := _round_style(Color(0.48, 0.3, 0.19, 0.16), Color(0, 0, 0, 0), 0, 6)
	track.draw(g.get_canvas_item(), Rect2(0, y, w, h))
	var lo: float = g.get_meta("lo")
	var hi: float = g.get_meta("hi")
	var zone := _round_style(Color(0.45, 0.8, 0.3, 0.75), Color(0, 0, 0, 0), 0, 6)
	zone.draw(g.get_canvas_item(), Rect2(w * lo, y, maxf(w * (hi - lo), 6.0), h))
	var x := clampf(w * float(g.get_meta("val")), 9.0, w - 9.0)
	var col: Color = g.get_meta("col")
	g.draw_circle(Vector2(x, g.size.y * 0.5), 10.0, Color.WHITE)
	g.draw_circle(Vector2(x, g.size.y * 0.5), 7.0, col)
	g.draw_arc(Vector2(x, g.size.y * 0.5), 10.0, 0, TAU, 24, INK, 2.0, true)


func _set_status_row(r: Dictionary, val: float, state: String, good: int, sub: String) -> void:
	## good: 2 알맞아요(초록), 1 조금(주황), 0 나빠요(빨강), -1 너무 젖음(파랑)
	var col: Color = {2: Color("#3a9a2a"), 1: Color("#e0902a"), 0: Color("#d04a3a"), -1: Color("#3a78d8")}[good]
	r.gauge.set_meta("val", val)
	r.gauge.set_meta("col", col)
	r.gauge.queue_redraw()
	r.pill_label.text = state
	var psb := _round_style(col, Color(0, 0, 0, 0), 0, 14)
	psb.content_margin_left = 12
	psb.content_margin_right = 12
	psb.content_margin_top = 2
	psb.content_margin_bottom = 2
	r.pill.add_theme_stylebox_override("panel", psb)
	r.text.text = sub


func _update_status() -> void:
	var t = GameState.get_tile(_menu_tile)
	if t == null or t.crop == "" or GameState.is_ready(t):
		_close_tile_menu()
		return
	var c: Dictionary = GameData.CROPS[t.crop]
	var left := int(ceil(GameState.time_left(t)))
	_status.time.text = "다 자라기까지 %d분 %d초" % [left / 60, left % 60]
	var g := GameState.harvest_grade(t)
	var gcol: Color = [Color("#d04a3a"), Color("#e0902a"), Color("#3a9a2a")][g]
	_status.grade.text = "%s 등급으로\n예상돼요" % GameData.GRADE_NAMES[g]
	_status.grade.add_theme_color_override("font_color", gcol)
	var gsb := _round_style(Color(1, 1, 1, 0.9), gcol, 3, 16)
	gsb.content_margin_left = 12
	gsb.content_margin_right = 12
	gsb.content_margin_top = 4
	gsb.content_margin_bottom = 4
	_status.grade_pill.add_theme_stylebox_override("panel", gsb)

	var temp := GameState.temperature()
	var r: Array = c.temp
	var tsub := "%d°C" % temp
	match GameState.temp_state(t.crop):
		"ok":
			_set_status_row(_status.temp, _temp_frac(temp), "알맞아요", 2, tsub)
		var ts:
			_set_status_row(_status.temp, _temp_frac(temp), "너무 추워요" if ts == "cold" else "너무 더워요", 0, tsub)

	var m: float = t.moisture
	var wt: Array = GameState.water_type(t.crop)
	var wsub := "수분 %d" % int(m)
	match GameState.moisture_state(t):
		"dry0":
			_set_status_row(_status.water, 0.0, "바싹 말랐어요", 0, wsub)
		"dry":
			_set_status_row(_status.water, m / 100.0, "목말라요", 1, wsub)
		"wet":
			_set_status_row(_status.water, m / 100.0, "너무 젖었어요", -1, wsub)
		_:
			if GameState.is_thirsty(t):
				_set_status_row(_status.water, m / 100.0, "목말라요", 1, wsub)
			else:
				_set_status_row(_status.water, m / 100.0, "알맞아요", 2, wsub)

	var nsub := "%d%%" % t.nutrient
	if t.nutrient < GameData.NUTRIENT_LOW:
		_set_status_row(_status.food, t.nutrient / 100.0, "부족해요", 0, nsub)
	elif t.nutrient < GameData.NUTRIENT_GOOD:
		_set_status_row(_status.food, t.nutrient / 100.0, "조금 모자라요", 1, nsub)
	else:
		_set_status_row(_status.food, t.nutrient / 100.0, "넉넉해요", 2, nsub)
	_status.tip.text = "동그라미가 초록 칸 안에 있으면 등급이 올라가요" if g < 2 else "아주 잘 크고 있어요!"
	if GameState.has_weed(t):
		_status.tip.text = "잡초가 났어요! 얼른 뽑아 주면 등급에 손해가 없어요"
	elif GameState.is_thirsty(t):
		_status.tip.text = "목말라해요! 얼른 물을 주면 등급에 손해가 없어요"
	_status.water_btn.modulate.a = 1.0 if GameState.water_need(t) else 0.5
	_status.fert_btn.modulate.a = 1.0 if GameState.inventory.get("fertilizer", 0) > 0 and t.nutrient < 100 else 0.5
	_status.fert_btn.text = "비료 (%d)" % GameState.inventory.get("fertilizer", 0)


func _ink_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)
	return l


func _update_tile_menu() -> void:
	var farm = get_node("../Farm")
	if _menu_tile.x < 0 or GameState.get_tile(_menu_tile) == null:
		_menu_layer.visible = false
		farm.menu_tile = Vector2i(-1, -1)
		return
	_menu_layer.visible = true
	farm.menu_tile = _menu_tile
	# 칸의 화면 위치를 따라가요 (카메라가 움직여도)
	var world := Iso.tile_center(_menu_tile)
	var screen: Vector2 = _to_ui(get_viewport().get_canvas_transform() * world)
	var vp := _root.size
	var top := 350.0  # 칸 메뉴 위 설명 글(-258)이 날짜 막대와 겹치지 않게
	var right := 8.0
	var hw := maxf(_menu_half_w, 120.0)
	_menu_anchor.position = Vector2(clampf(screen.x, hw + 8.0, maxf(hw + 8.0, vp.x - hw - right)), clampf(screen.y, top, maxf(top, vp.y - 40)))
	if _menu_mode == "crop" and _status.has("panel"):
		_update_status()
		if _status.has("panel"):
			var p: Control = _status.panel
			p.reset_size()
			var pp := Vector2(-p.size.x * 0.5, -p.size.y - 70)
			if _menu_anchor.position.y + pp.y < 8:
				pp.y = 60.0  # 위에 자리가 없으면 칸 아래로
			var gx := clampf(_menu_anchor.position.x + pp.x, 8, vp.x - p.size.x - 8)
			var gy := clampf(_menu_anchor.position.y + pp.y, 8, vp.y - p.size.y - 8)
			p.position = Vector2(gx, gy) - _menu_anchor.position
	elif _menu_mode == "seeds" and _seed_panel != null:
		_place_seed_panel(vp)
	elif _menu_mode == "field":
		var t: Dictionary = GameState.get_tile(_menu_tile)
		if t.ground != "soil" or t.crop != "":
			_close_tile_menu()


func _close_tile_menu() -> void:
	_menu_tile = Vector2i(-1, -1)
	_menu_mode = ""
	_status = {}
	_seed_pick = ""
	_seed_card = null
	_seed_panel = null
	_seed_scroll = null
	GameState.seed_preview = ""
	for c in _menu_anchor.get_children():
		c.queue_free()
	_menu_layer.visible = false


func _close_button() -> Button:
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(56, 56)
	var cs := _round_style(Color("#ff7a6a"), Color.WHITE, 4, 28)
	for st in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(st, cs)
	return close


func _set_bag_open(open: bool) -> void:
	_bag_layer.visible = open
	if open:
		_update_bag()


func _on_day_changed(day: int) -> void:
	## 계절이 바뀌거나 비, 눈이 오기 시작하면 알려 줘요
	var d := GameState.date_info()
	var w := GameState.current_weather()
	if d.day == 1 and d.month in [3, 6, 9, 12]:
		var hint := {"spring": "4월부터 호박을 심을 수 있어요", "summer": "옥수수, 수박이 잘 자라요",
				"autumn": "11월이 지나면 호박 대신 배추를 심어요", "winter": "12~3월은 배추를 심을 때예요. 순무, 감자는 사계절 내내 돼요"}
		show_message("%s이 왔어요! %s" % [GameData.SEASON_NAMES[d.season], hint[d.season]])
	elif w == "rain" and GameState.weather_of_day(day - 1) != "rain":
		show_message("비가 와요! 밭이 저절로 촉촉해져요")
	elif w == "snow" and GameState.weather_of_day(day - 1) != "snow":
		show_message("눈이 와요!")


func _update_lab_notice() -> void:
	## 다 됐는데 아직 설명을 안 들은 연구가 있으면 날씨 밑에 알림을 띄워요
	var sk := GameState.skill_scene_pending()
	var show := sk != "" and GameState.owl_met and not _menu_layer.visible  # 칸 메뉴가 열려 있으면 잠깐 숨겨요 (글이 겹쳐서)
	if show:
		var t := "%s 연구가 다 되었어요!  눌러서 보기" % GameState.research_info(sk).name
		if _lab_notice.text != t:
			_lab_notice.text = t
		if not _lab_notice.visible:
			_lab_notice.visible = true
			_lab_notice.pivot_offset = _lab_notice.size / 2.0
			_lab_notice.scale = Vector2(0.6, 0.6)
			create_tween().tween_property(_lab_notice, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_lab_notice.modulate.a = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 250.0)
	else:
		_lab_notice.visible = false
	# 새 체험 퀘스트 알림 (연구 알림이 있으면 그 밑에)
	var tid := GameState.trial_new()
	var tshow := tid != "" and not (_levelup.visible or _story.visible or _intro.visible or _title.visible or _talk_layer.visible or _tour_layer.visible or _fishing.visible or _result_layer.visible or _menu_layer.visible)  # 칸 메뉴가 열려 있으면 잠깐 숨겨요
	if tshow:
		var tt := "새 체험 · %s" % GameData.trial_info(tid).title
		if _trial_notice_label.text != tt:
			_trial_notice_label.text = tt
		_trial_notice.position.y = 130.0 if _lab_notice.visible else 72.0
		if not _trial_notice.visible:
			_trial_notice.visible = true
			_trial_notice.reset_size()
			_trial_notice.pivot_offset = _trial_notice.size / 2.0
			_trial_notice.scale = Vector2(0.6, 0.6)
			create_tween().tween_property(_trial_notice, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_trial_notice.visible = false
	# 알림이 있으면 짧은 글 알림은 그 밑으로 내려요
	var notices := int(_lab_notice.visible) + int(_trial_notice.visible)
	_toast.position.y = (76 + 64 * notices + (10 if notices > 0 else 0)) if _main_hud.visible else 76


func show_message(text: String) -> void:
	_toast.text = text
	_toast_time = 3.0
	_toast.modulate.a = 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	# 개발용 숨은 키 (PC 에서만): F9 = 시간 60배 빨리감기 켜고 끄기, F10 두 번 = 새 게임
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F9:
		GameState.time_scale = 1.0 if GameState.time_scale > 1.0 else 60.0
		_refresh_settings()
		show_message("개발용 빨리감기 %s" % ("켜짐 (x60)" if GameState.time_scale > 1.0 else "꺼짐"))
	elif event.keycode == KEY_F10:
		var now := Time.get_ticks_msec()
		if now - _reset_key_time < 1500:
			GameState.reset_game()
			show_intro()
		else:
			show_message("새 게임을 하려면 F10 을 한 번 더 눌러요")
		_reset_key_time = now


# ---------- 작은 도우미들 ----------

# ---------- UI 크기 (설정의 '글씨 크기') ----------

func _apply_ui_scale() -> void:
	## 화면 크기가 바뀌거나 설정에서 글씨 크기를 바꾸면 불러요
	scale = Vector2(_ui_scale, _ui_scale)
	_root.position = Vector2.ZERO
	_root.size = get_viewport().get_visible_rect().size / _ui_scale
	_fit_side_buttons()


const SIDE_W := 100.0     # 오른쪽 둥근 버튼 크기 (2026-12-10: 120x108 에서 줄였어요)
const SIDE_H := 90.0
const SIDE_MIN_H := 70.0
const BAG_BOTTOM := 22.0  # 가방 버튼 아래 여백


func _fit_side_buttons() -> void:
	## 오른쪽 위 버튼들과 아래 가방 버튼 크기를 맞춰요.
	## 글씨를 '아주 크게' 하면 화면이 좁아지니 남는 높이에 맞게 버튼을 조금 더 줄여요
	if _side_buttons.is_empty() or _bag_btn == null:
		return
	var n := _side_buttons.size()
	var sep := 4.0
	var room: float = _root.size.y - 14.0 - BAG_BOTTOM - SIDE_H - 8.0  # 위 여백, 아래 여백, 가방, 틈
	var h: float = clampf((room - sep * (n - 1)) / n, SIDE_MIN_H, SIDE_H)
	for b in _side_buttons + _menu_items:
		_size_round_button(b, h)
	_size_round_button(_bag_btn, SIDE_H)
	_bag_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_bag_btn.offset_top -= BAG_BOTTOM - 14.0
	_bag_btn.offset_bottom = -BAG_BOTTOM
	for dot in [_daily_dot, _menu_dot, _book_dot]:
		if dot != null:
			dot.position = Vector2(SIDE_W - 30.0, 0)
	if _side_box:
		_side_box.reset_size()
		_side_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	if _menu_pop != null and _menu_pop.visible:
		_place_menu_pop()


func _size_round_button(b: Button, h: float) -> void:
	## 그림은 위, 글씨는 아래. 글씨(약 24px)가 잘리지 않게 그림 크기를 높이에 맞춰요
	b.custom_minimum_size = Vector2(SIDE_W, h)
	b.add_theme_constant_override("icon_max_width", int(clampf(h - 30.0, 40.0, 62.0)))
	b.add_theme_font_size_override("font_size", 17)
	b.size = b.custom_minimum_size


func _set_menu_open(on: bool) -> void:
	## 오른쪽 '메뉴' 버튼: 도감·설정 버튼 상자를 왼쪽으로 펼쳐요
	if _menu_pop == null:
		return
	_menu_pop.visible = on
	if on:
		_place_menu_pop()


func _place_menu_pop() -> void:
	## 메뉴 버튼 바로 왼쪽, 같은 높이에 둬요
	_menu_pop.reset_size()
	var r := _menu_btn.get_global_rect()
	var base := _main_hud.get_global_rect().position
	var ps := _menu_pop.get_combined_minimum_size()
	_menu_pop.size = ps
	var y := clampf(r.get_center().y - ps.y * 0.5, 8.0, _root.size.y - ps.y - 8.0)
	_menu_pop.position = Vector2(r.position.x - ps.x - 6.0, y) - base


func set_ui_size(idx: int) -> void:
	Sfx.set_ui_size(idx)
	_ui_scale = Sfx.ui_scale()
	_apply_ui_scale()
	if _tour_layer.visible:
		_place_tour()


func _to_ui(screen: Vector2) -> Vector2:
	## 화면 픽셀 위치 -> UI 안의 위치
	return screen / _ui_scale


func _fit_windows() -> void:
	## 창이 커진 UI 에 다 안 들어가면 그 창만 살짝 줄여요 (가운데 기준)
	var avail := _root.size - Vector2(20, 20)
	for layer_node in _root.get_children():
		var lay := layer_node as Control
		if lay == null or not lay.visible or lay == _main_hud:
			continue
		for w in lay.get_children():
			var win := w as PanelContainer
			if win == null or not win.visible or win.size.x <= 0.0:
				continue
			var k := minf(1.0, minf(avail.x / win.size.x, avail.y / win.size.y))
			win.pivot_offset = win.size * 0.5
			if not is_equal_approx(win.scale.x, k):
				win.scale = Vector2(k, k)


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = load(FONT_PATH)
	th.default_font_size = 22
	for type in ["Label", "Button"]:
		th.set_color("font_outline_color", type, INK)
		th.set_constant("outline_size", type, 6)
		th.set_color("font_color", type, Color.WHITE)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(state, "Button", Color.WHITE)
	return th


func _round_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb


func _pill(parent: Control, bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _round_style(bg, Color(1, 1, 1, 0.0), 0, 24)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _stat_row(parent: Control, icon_path: String, color: Color) -> Array:
	## 둥근 아이콘 + 알약 모양 막대 + 글자. [Label, ProgressBar] 를 돌려줘요.
	var row := Control.new()
	row.custom_minimum_size = Vector2(300, 56)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.position = Vector2(34, 12)
	bar.size = Vector2(260, 32)
	bar.add_theme_stylebox_override("background", _round_style(Color(0.18, 0.12, 0.08, 0.6), Color(1, 1, 1, 0.9), 3, 16))
	bar.add_theme_stylebox_override("fill", _round_style(color, Color(1, 1, 1, 0.9), 3, 16))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var label := Label.new()
	label.position = Vector2(64, 12)
	label.size = Vector2(226, 32)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var icon := TextureRect.new()
	icon.texture = load(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(56, 56)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	return [label, bar]


func _round_button(parent: Control, icon_path: String, text: String) -> Button:
	var b := Button.new()
	b.icon = load(icon_path)
	b.text = text
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 76)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(120, 108)
	b.focus_mode = Control.FOCUS_NONE  # 스페이스 키가 버튼을 누르지 않도록
	b.pressed.connect(func(): Sfx.play("click"))
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, empty)
	parent.add_child(b)
	return b


# ---------- 화면 안내 ----------
# 거북 할아버지가 레벨, 에너지, 코인, 오른쪽 버튼, 가방을 하나씩 짚어 줘요.
# 화면을 어둡게 덮고, 설명하는 곳만 구멍을 뚫어 노란 테두리와 화살표로 보여 줘요.

class TourDim extends Control:
	## 화면을 어둡게 덮고 hole 자리만 밝게 남겨요. 테두리는 깜빡, 화살표는 콩콩
	var hole := Rect2()
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var dim := Color(0.08, 0.05, 0.03, 0.66)
		if hole.size == Vector2.ZERO:
			draw_rect(Rect2(Vector2.ZERO, size), dim)
			return
		var h := hole
		draw_rect(Rect2(0, 0, size.x, h.position.y), dim)
		draw_rect(Rect2(0, h.end.y, size.x, size.y - h.end.y), dim)
		draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), dim)
		draw_rect(Rect2(h.end.x, h.position.y, size.x - h.end.x, h.size.y), dim)
		var pulse := 0.5 + 0.5 * sin(t * 5.0)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = Color(1.0, 0.86, 0.25, 0.7 + 0.3 * pulse)
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(14)
		sb.set_expand_margin_all(2.0 + 4.0 * pulse)
		draw_style_box(sb, h)
		# 화살표: 구멍이 왼쪽에 있으면 오른쪽에서, 오른쪽에 있으면 왼쪽에서, 가운데면 아래에서 가리켜요
		var c := h.get_center()
		var dir := Vector2.UP  # 화살표 끝이 향하는 쪽
		var tip := Vector2(c.x, h.end.y + 14)
		if c.x < size.x * 0.3:
			dir = Vector2.LEFT
			tip = Vector2(h.end.x + 14, c.y)
		elif c.x > size.x * 0.7:
			dir = Vector2.RIGHT
			tip = Vector2(h.position.x - 14, c.y)
		elif c.y > size.y * 0.5:
			dir = Vector2.DOWN
			tip = Vector2(c.x, h.position.y - 14)
		tip -= dir * (8.0 + 8.0 * sin(t * 6.0))
		var back := -dir
		var side := Vector2(-dir.y, dir.x)
		var head := PackedVector2Array([tip, tip + back * 34 + side * 26, tip + back * 34 - side * 26])
		var base := tip + back * 30
		var tail := tip + back * 72
		var ink := Color(0.29, 0.18, 0.13)
		var gold := Color(1.0, 0.86, 0.25)
		draw_line(base, tail, ink, 30.0)
		draw_colored_polygon(PackedVector2Array([tip + dir * 7, tip + back * 38 + side * 33, tip + back * 38 - side * 33]), ink)
		draw_line(base, tail, gold, 20.0)
		draw_colored_polygon(head, gold)


func _build_tour(root: Control) -> void:
	_tour_layer = Control.new()
	_tour_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tour_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tour_layer)
	_tour_dim = TourDim.new()
	_tour_dim.mouse_filter = Control.MOUSE_FILTER_STOP  # 안내 중에는 농장을 못 눌러요
	_tour_layer.add_child(_tour_dim)
	_tour_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tour_dim.gui_input.connect(func(ev: InputEvent):
		# 빈 곳을 눌러도 다음으로 넘어가요 (휴대폰에서 편하게)
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_tour_next_page())
	_tour_box = PanelContainer.new()
	var sb := _round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	sb.set_content_margin_all(16)
	_tour_box.add_theme_stylebox_override("panel", sb)
	_tour_layer.add_child(_tour_box)
	_tour_box.gui_input.connect(func(ev: InputEvent):
		# 안내 상자 안(버튼 말고)을 눌러도 다음으로 넘어가요
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_tour_next_page())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_tour_box.add_child(row)
	var face := TextureRect.new()
	face.texture = load("res://assets/art/turtle_portrait.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(110, 100)
	row.add_child(face)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var name_l := Label.new()
	name_l.text = GameData.TURTLE_NAME
	name_l.add_theme_font_size_override("font_size", 22)
	name_l.add_theme_color_override("font_color", Color("#5a9a48"))
	name_l.add_theme_constant_override("outline_size", 0)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	_tour_count = _ink_label("", 16)
	_tour_count.add_theme_color_override("font_color", Color("#a08a70"))
	head.add_child(_tour_count)
	_tour_text = _ink_label("", 22)
	_tour_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tour_text.custom_minimum_size = Vector2(560, 84)
	col.add_child(_tour_text)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(btns)
	_tour_skip = Button.new()
	_tour_skip.text = "건너뛰기"
	_tour_skip.flat = true
	_tour_skip.focus_mode = Control.FOCUS_NONE
	_tour_skip.add_theme_font_size_override("font_size", 16)
	_tour_skip.add_theme_color_override("font_color", Color("#a07050"))
	_tour_skip.add_theme_color_override("font_hover_color", Color("#7a4c30"))
	_tour_skip.add_theme_constant_override("outline_size", 0)
	_tour_skip.pressed.connect(_end_tour)
	btns.add_child(_tour_skip)
	_tour_next = _shop_button("다음")
	_tour_next.custom_minimum_size.x = 150
	_tour_next.pressed.connect(_tour_next_page)
	btns.add_child(_tour_next)
	_tour_box.custom_minimum_size.x = 740
	_tour_layer.visible = false


func _tour_target(id: String) -> Control:
	## 단계가 가리키는 Control. 없거나 안 보이면 null
	if id == "":
		return null
	var c: Control = _tour_targets.get(id, null)
	if c == null:
		c = get_tree().get_first_node_in_group("tour_" + id) as Control
	if c != null and c.get_parent() != null and c.get_parent().get_parent() == _menu_pop:
		return c if _menu_btn.is_visible_in_tree() else null  # 도감·설정: 메뉴 상자를 펼쳐서 보여 줘요 (_show_tour_page)
	if c == null or not c.is_visible_in_tree():
		return null
	return c


func start_tour(replay := false) -> void:
	## 화면 안내 시작. 첫 인사 뒤(레벨, 에너지, 코인만), 또는 설정에서 다시 보기(전부)
	_tour_kind = "replay" if replay else "open"
	_tour_vars = {}
	_run_tour(GameData.UI_TOUR_REPLAY if replay else GameData.UI_TOUR)


func start_context_tour(ids: Array, vars := {}) -> void:
	## 필요할 때 한 번씩 나오는 안내 (상점, 꾸미기, 할 일...). 본 것으로 저장해요
	var steps: Array = []
	for id in ids:
		steps.append_array(GameData.CONTEXT_TOURS[id])
		GameState.tours_seen[id] = true
	GameState.save_game()
	_tour_kind = "context"
	_tour_vars = vars
	_run_tour(steps)


func _run_tour(src: Array) -> void:
	_tour_steps = []
	for step in src:
		if step.target == "" or _tour_target(step.target) != null:
			_tour_steps.append(step)
	if _tour_steps.is_empty():
		return
	_tour_page = 0
	_close_tile_menu()
	GameState.brush = ""
	_tour_layer.visible = true
	_show_tour_page()


func _show_tour_page() -> void:
	var step: Dictionary = _tour_steps[_tour_page]
	var last := _tour_page == _tour_steps.size() - 1
	var text: String = step.text.replace("{regen}", str(int(round(GameState.energy_regen_seconds()))))
	for k in _tour_vars:
		text = text.replace("{%s}" % k, str(_tour_vars[k]))
	if last and _tour_kind == "replay" and step.target == "":
		text = GameData.UI_TOUR_REPLAY_END  # 설정에서 다시 볼 때는 밭으로 가자는 말 대신
	_tour_text.text = text
	_tour_count.text = "%d / %d" % [_tour_page + 1, _tour_steps.size()] if _tour_steps.size() > 1 else ""
	var done_text := "알겠어요"
	if _tour_kind == "replay":
		done_text = "닫기"
	elif _tour_kind == "open" and not GameState.tutorial_over:
		done_text = "밭으로 가기"
	_tour_next.text = done_text if last else "다음"
	_tour_skip.visible = not last
	var tc := _tour_target(str(step.target))
	_set_menu_open(tc != null and tc in _menu_items)  # 도감·설정을 가리킬 때만 메뉴를 펼쳐 둬요
	Sfx.play("page", -6.0)
	_place_tour()


func _place_tour() -> void:
	## 구멍 위치를 맞추고, 말상자는 가리키는 곳과 겹치지 않게 위나 아래에 둬요
	var step: Dictionary = _tour_steps[_tour_page]
	var target := _tour_target(step.target)
	var hole := Rect2()
	if target != null:
		var r := target.get_global_rect()
		hole = Rect2(r.position - _tour_dim.global_position, r.size).grow(6)
	if _tour_dim.hole != hole:
		_tour_dim.hole = hole
	var vs := _tour_layer.size
	var bs := _tour_box.get_combined_minimum_size()
	var x := (vs.x - bs.x) * 0.5
	var y := vs.y - bs.y - 20
	if hole.size != Vector2.ZERO and hole.get_center().y > vs.y * 0.55:
		y = 90  # 가방처럼 아래쪽을 가리킬 때는 말상자를 위로
	elif hole.size == Vector2.ZERO:
		y = (vs.y - bs.y) * 0.5
	_tour_box.size = bs
	_tour_box.position = Vector2(x, y)


func _tour_next_page() -> void:
	if not _tour_layer.visible:
		return
	_tour_page += 1
	if _tour_page >= _tour_steps.size():
		_end_tour()
		return
	_show_tour_page()


func _end_tour() -> void:
	_tour_layer.visible = false
	_set_menu_open(false)
	if _tour_kind == "context":
		_tour_rest = 12.0


# ---------- 도감 ----------
# 탭(작물/요리/동물/이웃) + 왼쪽 칸 목록 + 오른쪽 설명 + 아래 보물 상자. 못 찾은 칸은 까만 그림자와 ???

func _build_book_window(root: Control) -> void:
	var p := _popup(root, "도감", 1080)
	_book_layer = p[0]
	var box: VBoxContainer = p[1]
	_book_head = p[2].get_child(0)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	for tab in GameData.BOOK_TABS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(170, 54)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func():
			Sfx.play("click")
			if tab == _book_tab:
				return  # 이미 보고 있는 탭: 고른 칸 그대로 (2026-12-01 플레이 테스트)
			_book_tab = tab
			_book_sel = ""
			_fill_book())
		tabs.add_child(b)
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", _round_style(Color("#ff4a3a"), Color.WHITE, 3, 11))
		dot.position = Vector2(152, -6)
		dot.size = Vector2(22, 22)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dot)
		_book_tab_btns[tab] = [b, dot]
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	box.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	body.add_child(left)
	_book_scroll = ScrollContainer.new()
	_book_scroll.custom_minimum_size = Vector2(6 * 110 + 4, 372)
	_book_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_book_scroll)
	_book_grid = GridContainer.new()
	_book_grid.columns = 6
	_book_grid.add_theme_constant_override("h_separation", 8)
	_book_grid.add_theme_constant_override("v_separation", 8)
	_book_scroll.add_child(_book_grid)
	_book_foot = _ink_label("", 18)
	left.add_child(_book_foot)
	var det := PanelContainer.new()
	var dsb := _round_style(Color("#fffaf0"), Color("#c49a68"), 3, 20)
	dsb.set_content_margin_all(14)
	det.add_theme_stylebox_override("panel", dsb)
	det.custom_minimum_size = Vector2(340, 400)
	body.add_child(det)
	_book_detail = VBoxContainer.new()
	_book_detail.add_theme_constant_override("separation", 6)
	det.add_child(_book_detail)
	_book_reward = HBoxContainer.new()
	_book_reward.add_theme_constant_override("separation", 10)
	box.add_child(_book_reward)
	# 처음 등록 알림 (농장 화면 오른쪽 위, 버튼 옆)
	_book_banner = PanelContainer.new()
	var bsb := _round_style(Color("#fff4dc"), Color("#ffb52e"), 4, 22)
	bsb.content_margin_left = 12
	bsb.content_margin_right = 18
	bsb.content_margin_top = 6
	bsb.content_margin_bottom = 6
	_book_banner.add_theme_stylebox_override("panel", bsb)
	_book_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_banner.visible = false
	_book_banner.z_index = 90
	root.add_child(_book_banner)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_banner.add_child(bh)
	var bi := TextureRect.new()
	bi.name = "Icon"
	bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bi.custom_minimum_size = Vector2(64, 64)
	bi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(bi)
	var bt := VBoxContainer.new()
	bt.add_theme_constant_override("separation", 0)
	bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(bt)
	var l1 := _ink_label("도감에 새로 등록!", 18)
	l1.name = "Top"
	l1.add_theme_color_override("font_color", Color("#e08a00"))
	bt.add_child(l1)
	var l2 := _ink_label("", 28)
	l2.name = "Name"
	bt.add_child(l2)
	GameState.book_found.connect(func(tab, id):
		_book_queue.append([tab, id]))


func _open_book() -> void:
	_close_tile_menu()
	# 받을 상자나 NEW 가 있는 탭을 먼저 보여 줘요
	if not GameState.book_can_claim(_book_tab) and GameState.book_new_count(_book_tab) == 0:
		for tab in GameData.BOOK_TABS:
			if GameState.book_can_claim(tab) or GameState.book_new_count(tab) > 0:
				_book_tab = tab
				break
	if GameState.trial_step("fishing") == "book":
		_book_tab = "fish"  # 첫 낚시 체험: 방금 낚은 물고기 칸부터
	_book_sel = ""
	_fill_book()
	_book_layer.visible = true


func _book_icon(tab: String, id: String, icon: TextureRect) -> void:
	icon.modulate = Color.WHITE
	match tab:
		"crop", "dish", "fish":
			icon.texture = load("res://assets/art/item_%s.png" % id)
		"animal":
			_set_animal_icon(icon, id.get_slice(":", 0), id.get_slice(":", 1))
		"npc":
			icon.texture = _story_face_texture(id)


func _book_name(tab: String, id: String) -> String:
	match tab:
		"crop":
			return GameData.CROPS[id].name
		"dish":
			return GameData.RECIPES[id].name
		"animal":
			var kind := id.get_slice(":", 0)
			var breed := id.get_slice(":", 1)
			if kind == "ox":
				return GameData.OX_BREEDS[breed].name
			return GameData.ANIMAL_BREEDS[kind][breed].name
		"fish":
			return GameData.item_name(id)
		"npc":
			return NpcData.NPCS[id].name
	return id


func _book_rare(tab: String, id: String) -> bool:
	if tab == "animal" and id.get_slice(":", 0) != "ox":
		return int(GameData.ANIMAL_BREEDS[id.get_slice(":", 0)][id.get_slice(":", 1)].rare) > 0
	if tab == "dish":
		return GameData.RECIPES[id].get("secret", false)
	if tab == "fish":
		return float(GameData.FISH[id].diff) >= 0.7
	return false


func _fill_book() -> void:
	var tab := _book_tab
	var ids: Array = GameState.book_ids(tab)
	_book_head.text = "도감  %d / %d" % [GameState.book_total(), _book_all_count()]
	for t in GameData.BOOK_TABS:
		var bd: Array = _book_tab_btns[t]
		var b: Button = bd[0]
		b.text = "%s %d/%d" % [GameData.BOOK_TAB_NAMES[t], GameState.book_count(t), GameState.book_ids(t).size()]
		var on: bool = t == tab
		var sb := _round_style(Color("#ffb52e") if on else Color("#e8d4b0"), Color.WHITE if on else Color("#c49a68"), 3, 20)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		bd[1].visible = GameState.book_can_claim(t) or GameState.book_new_count(t) > 0
	for c in _book_grid.get_children():
		c.queue_free()
	if _book_sel == "" or not _book_sel in ids:
		_book_sel = ""
		for id in ids:  # NEW 가 있으면 그것부터, 아니면 찾은 첫 칸
			if GameState.book_entry(tab, id).get("new", false):
				_book_sel = id
				break
		if _book_sel == "":
			for id in ids:
				if GameState.book_has(tab, id):
					_book_sel = id
					break
		if _book_sel == "":
			_book_sel = ids[0]
	if GameState.book_has(tab, _book_sel):
		GameState.trial_event("book", "open")  # 첫 도감 등록 체험: 채워진 칸을 봤어요
	if tab == "fish" and GameState.book_has("fish", _book_sel) and not GameData.FISH[_book_sel].get("junk", false):
		GameState.trial_event("fishing", "book")  # 첫 낚시 체험: 도감에서 기록을 봤어요
	for id in ids:
		_book_grid.add_child(_book_card(tab, id))
	if tab == "dish":
		_book_foot.text = "엉뚱한 자유 요리 %d가지를 맛봤어요" % GameState.book_free.size() if not GameState.book_free.is_empty() else "부엌의 '마음대로 요리'에서 숨은 레시피를 찾아봐요"
	elif tab == "animal":
		_book_foot.text = "좋은 품종과 희귀종은 교배로 만나요"
	elif tab == "fish":
		_book_foot.text = "연못·개울은 민물고기, 서쪽 바닷가는 바다 물고기. 계절, 밤낮, 비에 따라 달라요" if GameState.fishing_open() else "Lv.%d 이 되면 연못에서 낚시를 할 수 있어요" % GameData.FISH_LEVEL
	else:
		_book_foot.text = ""
	_book_foot.visible = _book_foot.text != ""
	_fill_book_detail()
	_fill_book_reward()


func _book_all_count() -> int:
	var n := 0
	for t in GameData.BOOK_TABS:
		n += GameState.book_ids(t).size()
	return n


func _book_card(tab: String, id: String) -> Control:
	var known := GameState.book_has(tab, id)
	var e := GameState.book_entry(tab, id)
	var sel := id == _book_sel
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.custom_minimum_size = Vector2(102, 118)
	var border := Color("#ffb020") if sel else (Color("#e8b830") if known and _book_rare(tab, id) else Color("#c49a68"))
	var bg := Color("#fff0c8") if sel else (Color("#f3dfb8") if known else Color("#ddd2c0"))
	var sb := _round_style(bg, border, 5 if sel else 3, 16)
	sb.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(90, 82)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_icon(tab, id, icon)
	if not known:
		icon.modulate = Color(0.16, 0.12, 0.1, 0.6)  # 까만 그림자
	v.add_child(icon)
	var name := _ink_label(_book_name(tab, id) if known else "???", 16)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	name.custom_minimum_size.x = 92
	if not known:
		name.add_theme_color_override("font_color", Color("#8a7a6a"))
	v.add_child(name)
	if known and e.get("new", false):
		var nw := Label.new()
		nw.text = "NEW"
		nw.add_theme_font_size_override("font_size", 15)
		nw.add_theme_constant_override("outline_size", 0)
		var nsb := _round_style(Color("#ff4a3a"), Color.WHITE, 2, 9)
		nsb.content_margin_left = 5
		nsb.content_margin_right = 5
		nw.add_theme_stylebox_override("normal", nsb)
		nw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nw.size_flags_horizontal = Control.SIZE_SHRINK_END
		nw.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_child(nw)
	if known and tab == "crop" and int(e.get("g", -1)) >= 0:
		var g := int(e.g)
		var gl := Label.new()
		gl.text = GameData.GRADE_NAMES[g]
		gl.add_theme_font_size_override("font_size", 15)
		gl.add_theme_constant_override("outline_size", 0)
		var gsb := _round_style([Color("#a0a0a0"), Color("#5fb04a"), Color("#f0b020")][g], Color.WHITE, 2, 11)
		gsb.content_margin_left = 5
		gsb.content_margin_right = 5
		gl.add_theme_stylebox_override("normal", gsb)
		gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		gl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_child(gl)
	_on_slot_tap(card, func():
		Sfx.play("click")
		_book_sel = id
		GameState.book_seen(tab, id)
		_fill_book())
	return card


func _book_line(text: String, size := 19, color := INK) -> Label:
	var l := _ink_label(text, size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 310
	l.add_theme_color_override("font_color", color)
	_book_detail.add_child(l)
	return l


func _fill_book_detail() -> void:
	for c in _book_detail.get_children():
		c.queue_free()
	var tab := _book_tab
	var id := _book_sel
	if id == "":
		return
	var known := GameState.book_has(tab, id)
	var e := GameState.book_entry(tab, id)
	GameState.book_seen(tab, id)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(310, 150)
	_book_icon(tab, id, icon)
	if not known:
		icon.modulate = Color(0.16, 0.12, 0.1, 0.6)
	_book_detail.add_child(icon)
	var name := _book_line(_book_name(tab, id) if known else "???", 30)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gray := Color("#8a7a6a")
	match tab:
		"crop":
			var c: Dictionary = GameData.CROPS[id]
			if known:
				_book_line("제철: %s · 자라는 데 %s" % [GameData.crop_months_text(id), GameData.grow_days_text(id)])
				_book_line("지금까지 %d개 거뒀어요" % int(e.n))
				if int(e.g) >= 0:
					_book_line("가장 좋은 등급: %s" % GameData.GRADE_NAMES[int(e.g)], 19, [gray, Color("#3f8a30"), Color("#d08a00")][int(e.g)])
				if int(e.get("giant", 0)) > 0:
					_book_line("거대 %s %d번 거뒀어요!" % [c.name, int(e.giant)], 19, Color("#d08a00"))
			else:
				_book_line("아직 거두지 못했어요", 19, gray)
				_book_line("Lv.%d 부터 심을 수 있어요" % int(c.unlock_level) if GameState.level < int(c.unlock_level) else "씨를 뿌려 처음 거두면 등록돼요", 19, gray)
		"dish":
			var r: Dictionary = GameData.RECIPES[id]
			if known:
				var needs := []
				for item in r.needs:
					needs.append("%s %d" % [GameData.item_name(item), r.needs[item]])
				_book_line("%s · %s" % [GameData.SKILLS[r.skill].name, ", ".join(needs)])
				_book_line("에너지 +%d" % int(r.energy))
				_book_line("지금까지 %d번 만들었어요" % int(e.n))
				if r.get("secret", false):
					_book_line("마음대로 요리에서 찾은 숨은 레시피예요", 18, Color("#d08a00"))
			elif r.get("secret", false):
				_book_line("숨은 레시피예요", 19, gray)
				_book_line("부엌의 '마음대로 요리'에서 %s 기술로 이것저것 만들어 봐요" % GameData.SKILLS[r.skill].name, 19, gray)
			else:
				_book_line("아직 만들어 보지 못했어요", 19, gray)
				_book_line("Lv.%d · %s 기술로 만들어요" % [int(r.unlock_level), GameData.SKILLS[r.skill].name], 19, gray)
		"animal":
			var kind := id.get_slice(":", 0)
			var breed := id.get_slice(":", 1)
			if kind == "ox":
				var o: Dictionary = GameData.OX_BREEDS[breed]
				if known:
					_book_line(str(o.desc))
				else:
					_book_line("아직 만나지 못했어요", 19, gray)
					_book_line("Lv.%d 부터 상점에서 데려와요" % int(o.level) + (" (연구소 '소 쟁기질' 먼저)" if breed == "basic" else ""), 19, gray)
			else:
				var b: Dictionary = GameData.ANIMAL_BREEDS[kind][breed]
				var gi: Dictionary = GameData.BREED_GRADES[int(b.grade)]
				if known:
					_book_line("%s %s · %s" % [GameData.ANIMALS[kind].name, gi.star, gi.name] if gi.star != "" else "%s · %s" % [GameData.ANIMALS[kind].name, gi.name])
					if int(b.rare) > 0:
						_book_line("희귀종!", 20, Color("#d08a00"))
					if b.has("desc"):
						_book_line(str(b.desc))
					_book_line("먹이를 주면 %s을(를) 줘요" % GameData.PRODUCTS[GameData.ANIMALS[kind].product].name, 18)
				else:
					_book_line("아직 만나지 못했어요", 19, gray)
					if int(b.rare) > 0:
						_book_line("숨은 희귀 유전자 두 개가 만나면 태어나요", 19, gray)
					elif breed == "basic":
						_book_line("Lv.%d 부터 상점에서 데려와요" % int(b.level), 19, gray)
					else:
						_book_line("교배하면 가끔 한 단계 좋은 품종이 태어나요 (Lv.%d 부터)" % int(b.level), 19, gray)
		"fish":
			var f: Dictionary = GameData.FISH[id]
			var seasons := []
			for se in f.seasons:
				seasons.append(GameData.SEASON_NAMES[se])
			var places := []
			for w in f.get("where", ["fresh"]):
				places.append(GameData.FISH_WHERE_NAMES[w])
			var when := " · ".join(places) + " · " + ("사계절" if seasons.size() >= 4 else ", ".join(seasons))
			when += " · " + GameData.FISH_TIME_NAMES[f.time]
			if float(f.get("rain", 1.0)) >= 2.0:
				when += " · 비 오는 날 많이"
			if known:
				_book_line(str(f.desc), 18)
				if f.get("junk", false):
					_book_line("%d번 건졌어요" % int(e.n))
				else:
					_book_line("%s" % when)
					_book_line("지금까지 %d마리 낚았어요" % int(e.n))
					_book_line("가장 큰 것: %dcm" % int(e.g), 19, Color("#d08a00"))
			else:
				_book_line("아직 낚지 못했어요", 19, gray)
				if f.get("junk", false):
					_book_line("물고기가 아닌 무언가가 가끔 걸린대요...", 19, gray)
				else:
					_book_line(when, 19, gray)
		"npc":
			var n: Dictionary = NpcData.NPCS[id]
			if known:
				_book_line(str(n.about), 18)
				var hearts := GameState.hearts(id)
				_book_line("♥".repeat(hearts) + "♡".repeat(NpcData.MAX_HEARTS - hearts), 22, Color("#e5608a"))
			else:
				_book_line("아직 만나지 못했어요", 19, gray)
				_book_line("농장 일을 하다 보면 언젠가 찾아와요", 19, gray)


func _fill_book_reward() -> void:
	for c in _book_reward.get_children():
		c.queue_free()
	var tab := _book_tab
	var have := GameState.book_count(tab)
	var goals: Array = GameState.book_goals(tab)
	var claimed := int(GameState.book_claimed.get(tab, 0))
	var bar := ProgressBar.new()
	bar.max_value = float(goals[2])
	bar.value = float(have)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(300, 30)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", _round_style(Color(0.18, 0.12, 0.08, 0.35), Color.WHITE, 2, 15))
	bar.add_theme_stylebox_override("fill", _round_style(Color("#5fb04a"), Color.WHITE, 2, 15))
	_book_reward.add_child(bar)
	var lab := _ink_label("%d / %d" % [have, goals[2]], 22)
	lab.custom_minimum_size.x = 80
	_book_reward.add_child(lab)
	for k in 3:
		var r: Dictionary = GameData.BOOK_REWARDS[tab][k]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(196, 56)
		b.add_theme_font_size_override("font_size", 19)
		var col := Color("#cfc4b4")
		if k < claimed:
			b.text = "%d칸 ✓ 받았어요" % goals[k]
			col = Color("#b8d8a8")
		elif k == claimed and have >= goals[k]:
			b.text = "%d칸 상자 받기!" % goals[k]
			col = Color("#ff9a3a")
			b.pressed.connect(func():
				if GameState.book_claim(tab):
					_confetti()
					_fill_book())
		else:
			b.text = "%d칸: %d코인" % [goals[k], int(r.coins)]
		var sb := _round_style(col, Color.WHITE, 3, 18)
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		b.disabled = not (k == claimed and have >= goals[k])
		_book_reward.add_child(b)


func _update_book_banner(delta: float) -> void:
	## 처음 등록 알림: 오른쪽 위 버튼들 왼쪽에 2.6초 (여러 개면 차례로)
	if _book_banner_t > 0.0:
		_book_banner_t -= delta
		var a := clampf(minf(_book_banner_t / 0.4, (2.6 - _book_banner_t) / 0.25), 0.0, 1.0)
		_book_banner.modulate.a = a
		if _book_banner_t <= 0.0:
			_book_banner.visible = false
		return
	if _book_queue.is_empty() or _intro.visible or _title.visible or _story.visible or _tour_layer.visible:
		return
	var it: Array = _book_queue.pop_front()
	if _book_layer.visible:  # 도감을 보고 있으면 알림 대신 바로 채워요
		_fill_book()
		return
	var icon: TextureRect = _book_banner.find_child("Icon", true, false)
	_book_icon(it[0], it[1], icon)
	(_book_banner.find_child("Name", true, false) as Label).text = "%s · %s" % [GameData.BOOK_TAB_NAMES[it[0]], _book_name(it[0], it[1])]
	_book_banner.reset_size()
	var side_x: float = _side_box.position.x if _side_box else _root.size.x - 140.0
	_book_banner.position = Vector2(side_x - _book_banner.size.x - 12.0, 140.0)
	_book_banner.visible = true
	_book_banner_t = 2.6
	Sfx.play("reward", -4.0)
