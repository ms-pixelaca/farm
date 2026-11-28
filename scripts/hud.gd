extends CanvasLayer
## 가로 화면 UI: 왼쪽 위 레벨/에너지, 가운데 위 날짜, 오른쪽 둥근 버튼, 아래 씨앗 고르기.
## 처음 배우기 쉽게 코드로 만들었어요. 나중에 에디터에서 다시 꾸며도 돼요.

const GameData = preload("res://scripts/game_data.gd")
const FONT_PATH := "res://assets/fonts/Jua-Regular.ttf"
const INK := Color(0.29, 0.18, 0.13)

var _date_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _energy_label: Label
var _energy_bar: ProgressBar
var _bag_layer: Control
var _bag_counts := {}
var _toast: Label
var _toast_time := 0.0
var _seed_buttons := {}
var _speed_button: Button
var _reset_button: Button
var _reset_armed_time := 0.0
var _levelup: Control
var _levelup_title: Label
var _levelup_text: Label
var _levelup_time := 0.0
var _intro: Control
var _intro_text: Label
var _intro_button: Button
var _intro_page := 0

const INTRO_PAGES := [
	"바다에서 잘나가던 투자자 해달.\n조개 주식, 진주 펀드... 모든 게 순조로웠어요.",
	"그런데 어느 날 큰 파도가 덮쳤고\n전 재산이 거품처럼 사라졌어요.",
	"빈손으로 육지에 올라온 해달.\n작은 농장 하나에서 인생 2막을 시작해요!",
]


func _ready() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 빈 곳 터치는 농장으로 전달
	root.theme = _make_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ----- 왼쪽 위: 레벨, 에너지 -----
	var stats := VBoxContainer.new()
	stats.position = Vector2(16, 14)
	stats.add_theme_constant_override("separation", 6)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stats)
	var lv := _stat_row(stats, "res://assets/art/icon_level.png", Color("#5fb4f5"))
	_level_label = lv[0]
	_xp_bar = lv[1]
	var en := _stat_row(stats, "res://assets/art/icon_energy.png", Color("#ffc93c"))
	_energy_label = en[0]
	_energy_bar = en[1]

	# ----- 가운데 위: 날짜 -----
	var date_pill := _pill(root, Color(1, 1, 1, 0.9))
	date_pill.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	date_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	date_pill.position.y = 14
	_date_label = Label.new()
	_date_label.add_theme_color_override("font_color", INK)
	_date_label.add_theme_constant_override("outline_size", 0)
	date_pill.add_child(_date_label)

	# ----- 알림 메시지 -----
	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-400, 76)
	_toast.size = Vector2(800, 50)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 28)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast)

	# ----- 오른쪽: 둥근 버튼들 -----
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	var cook := _round_button(side, "res://assets/art/icon_cook.png", "순무 수프")
	cook.pressed.connect(func(): GameState.cook("turnip_soup"))
	_speed_button = _round_button(side, "res://assets/art/icon_speed.png", "보통 속도")
	_speed_button.pressed.connect(_toggle_speed)
	_reset_button = _round_button(side, "res://assets/art/icon_reset.png", "처음부터")
	_reset_button.pressed.connect(_on_reset)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.grow_vertical = Control.GROW_DIRECTION_BOTH
	side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 14)

	# ----- 아래 가운데: 씨앗 고르기 -----
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 12)
	seed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(seed_row)
	for id in GameData.CROP_ORDER:
		var b := _seed_button(seed_row, id)
		b.pressed.connect(func(): GameState.selected_seed = id)
		_seed_buttons[id] = b
	seed_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	seed_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	seed_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)

	# ----- 오른쪽 아래: 가방 버튼 -----
	var bag_btn := _round_button(root, "res://assets/art/icon_bag.png", "가방")
	bag_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bag_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bag_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	bag_btn.pressed.connect(func(): _set_bag_open(not _bag_layer.visible))

	_build_bag_window(root)

	_build_levelup(root)
	_build_intro(root)
	GameState.leveled_up.connect(_on_leveled_up)
	GameState.message.connect(show_message)
	show_message("칸을 누르거나, 방향키 + 스페이스로 농사를 지어요")


func _process(delta: float) -> void:
	var d := GameState.date_info()
	_date_label.text = "%d년차 · %s · %d월 %d일" % [d.year, GameData.SEASON_NAMES[d.season], d.month, d.day]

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

	if _bag_layer.visible:
		for id in _bag_counts:
			_bag_counts[id].text = "x%d" % GameState.inventory.get(id, 0)

	var season := GameState.current_season()
	for id in _seed_buttons:
		var crop: Dictionary = GameData.CROPS[id]
		var b: Button = _seed_buttons[id]
		b.button_pressed = GameState.selected_seed == id
		if GameState.level < crop.unlock_level:
			b.text = "Lv.%d 해금" % crop.unlock_level
			b.modulate = Color(1, 1, 1, 0.55)
		else:
			b.text = "%s · 에너지 %d" % [crop.name, crop.plant_cost]
			b.modulate = Color(1, 1, 1, 1.0 if season in crop.seasons else 0.65)

	_speed_button.text = "빨리감기 x60" if GameState.time_scale > 1.0 else "보통 속도"

	if _reset_armed_time > 0.0:
		_reset_armed_time -= delta
		if _reset_armed_time <= 0.0:
			_reset_button.text = "처음부터"

	if _levelup_time > 0.0:
		_levelup_time -= delta
		if _levelup_time <= 0.0:
			_levelup.visible = false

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

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	# 작물 칸 + 앞으로 늘어날 빈칸 (총 8칸)
	for i in 8:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(124, 124)
		slot.add_theme_stylebox_override("panel", _round_style(Color("#f3dfb8"), Color("#c49a68"), 3, 18))
		grid.add_child(slot)
		if i < GameData.CROP_ORDER.size():
			var id: String = GameData.CROP_ORDER[i]
			var icon := TextureRect.new()
			icon.texture = load("res://assets/art/item_%s.png" % id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			slot.add_child(icon)
			var count := Label.new()
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			slot.add_child(count)
			_bag_counts[id] = count
	var hint := Label.new()
	hint.text = "순무 3개로 순무 수프를 만들 수 있어요"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", INK)
	hint.add_theme_constant_override("outline_size", 0)
	box.add_child(hint)

	win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win.grow_vertical = Control.GROW_DIRECTION_BOTH
	win.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _build_levelup(root: Control) -> void:
	## 레벨업 축하 창: 가운데에 크게 떴다가 2.5초 뒤 사라져요. 누르면 바로 닫혀요.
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
	_levelup_text = Label.new()
	_levelup_text.add_theme_color_override("font_color", INK)
	_levelup_text.add_theme_constant_override("outline_size", 0)
	_levelup_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup_text.custom_minimum_size.x = 440
	_levelup_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_levelup_text)
	_levelup.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_levelup.visible = false)
	_levelup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_levelup.grow_vertical = Control.GROW_DIRECTION_BOTH
	_levelup.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_levelup.visible = false


func _on_leveled_up(level: int, unlock_text: String) -> void:
	_levelup_title.text = "레벨 업! Lv.%d" % level
	var max_e := GameState.max_energy()
	_levelup_text.text = "%s\n최대 에너지 %d, 에너지 가득!" % [unlock_text, max_e]
	_levelup.visible = true
	_levelup_time = 2.8
	_levelup.pivot_offset = _levelup.size * 0.5
	_levelup.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(_levelup, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_intro(root: Control) -> void:
	## 처음 시작할 때 해달 이야기 (3장). 한 번 보면 다시 안 나와요.
	_intro = ColorRect.new()
	_intro.color = Color(0.1, 0.16, 0.22, 0.88)
	root.add_child(_intro)
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	_intro.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var otter := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/art/otter_idle_front.png")
	atlas.region = Rect2(0, 0, 320, 320)
	otter.texture = atlas
	otter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	otter.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	otter.custom_minimum_size = Vector2(240, 240)
	box.add_child(otter)
	_intro_text = Label.new()
	_intro_text.add_theme_font_size_override("font_size", 32)
	_intro_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_intro_text)
	_intro_button = Button.new()
	_intro_button.focus_mode = Control.FOCUS_NONE
	_intro_button.custom_minimum_size = Vector2(260, 76)
	_intro_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_intro_button.add_theme_font_size_override("font_size", 28)
	var bs := _round_style(Color("#7cc650"), Color.WHITE, 5, 38)
	for st in ["normal", "hover", "pressed"]:
		_intro_button.add_theme_stylebox_override(st, bs)
	_intro_button.pressed.connect(_next_intro_page)
	box.add_child(_intro_button)
	_intro.visible = not GameState.intro_seen
	_intro_page = 0
	_show_intro_page()


func _show_intro_page() -> void:
	_intro_text.text = INTRO_PAGES[_intro_page]
	_intro_button.text = "시작하기!" if _intro_page == INTRO_PAGES.size() - 1 else "다음"


func _next_intro_page() -> void:
	Sfx.play("click")
	_intro_page += 1
	if _intro_page >= INTRO_PAGES.size():
		_intro.visible = false
		GameState.intro_seen = true
		GameState.save_game()
	else:
		_show_intro_page()


func show_intro() -> void:
	_intro_page = 0
	_show_intro_page()
	_intro.visible = true


func _set_bag_open(open: bool) -> void:
	_bag_layer.visible = open


func show_message(text: String) -> void:
	_toast.text = text
	_toast_time = 3.0
	_toast.modulate.a = 1.0


func _toggle_speed() -> void:
	# 테스트용: 시간이 60배 빨리 흘러요 (1초 = 1일). 계절과 성장 확인에 편해요.
	GameState.time_scale = 1.0 if GameState.time_scale > 1.0 else 60.0


func _on_reset() -> void:
	if _reset_armed_time > 0.0:
		_reset_armed_time = 0.0
		_reset_button.text = "처음부터"
		GameState.reset_game()
		show_intro()
	else:
		_reset_armed_time = 2.0
		_reset_button.text = "한 번 더!"


# ---------- 작은 도우미들 ----------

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


func _seed_button(parent: Control, id: String) -> Button:
	var b := Button.new()
	b.icon = load("res://assets/art/item_%s.png" % id)
	b.expand_icon = true
	b.toggle_mode = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 64)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(170, 104)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.play("click"))
	var normal := _round_style(Color(0.18, 0.12, 0.08, 0.55), Color(1, 1, 1, 0.85), 3, 22)
	var picked := _round_style(Color(1.0, 0.72, 0.25, 0.95), Color.WHITE, 5, 22)
	for sb in [normal, picked]:
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", picked)
	b.add_theme_stylebox_override("hover_pressed", picked)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	parent.add_child(b)
	return b
