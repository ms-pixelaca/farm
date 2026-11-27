extends CanvasLayer
## 화면 위아래의 UI (날짜, 레벨, 에너지, 씨앗 고르기, 요리 버튼).
## 처음 배우기 쉽게 코드로 만들었어요. 나중에 에디터에서 예쁘게 다시 꾸며도 돼요.

const GameData = preload("res://scripts/game_data.gd")
const FONT_PATH := "res://assets/fonts/Galmuri11.ttf"

var _date_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _energy_label: Label
var _energy_bar: ProgressBar
var _bag_label: Label
var _toast: Label
var _toast_time := 0.0
var _seed_buttons := {}
var _speed_button: Button
var _reset_button: Button
var _reset_armed_time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 빈 곳 터치는 농장으로 전달
	root.theme = _make_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ----- 위쪽 패널 -----
	var top := _panel(root)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var top_box := VBoxContainer.new()
	top.add_child(top_box)
	_date_label = Label.new()
	top_box.add_child(_date_label)
	var lv_row := HBoxContainer.new()
	top_box.add_child(lv_row)
	_level_label = Label.new()
	_level_label.custom_minimum_size.x = 130
	lv_row.add_child(_level_label)
	_xp_bar = _bar(lv_row, Color(0.45, 0.75, 1.0))
	var en_row := HBoxContainer.new()
	top_box.add_child(en_row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/art/icon_energy.png")
	icon.custom_minimum_size = Vector2(32, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	en_row.add_child(icon)
	_energy_label = Label.new()
	_energy_label.custom_minimum_size.x = 98
	en_row.add_child(_energy_label)
	_energy_bar = _bar(en_row, Color(1.0, 0.8, 0.25))

	# ----- 알림 메시지 -----
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.position = Vector2(-330, 190)
	_toast.size = Vector2(660, 80)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.05))
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast)

	# ----- 아래쪽 패널 -----
	var bottom := _panel(root)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var bottom_box := VBoxContainer.new()
	bottom.add_child(bottom_box)
	_bag_label = Label.new()
	bottom_box.add_child(_bag_label)
	var seed_row := HBoxContainer.new()
	bottom_box.add_child(seed_row)
	for id in GameData.CROP_ORDER:
		var b := _button(seed_row, "")
		b.icon = load("res://assets/art/item_%s.png" % id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 40)
		b.toggle_mode = true
		b.pressed.connect(func(): GameState.selected_seed = id)
		_seed_buttons[id] = b
	var tool_row := HBoxContainer.new()
	bottom_box.add_child(tool_row)
	var cook := _button(tool_row, "요리: 순무 수프")
	cook.pressed.connect(func(): GameState.cook("turnip_soup"))
	_speed_button = _button(tool_row, "")
	_speed_button.pressed.connect(_toggle_speed)
	_reset_button = _button(tool_row, "처음부터")
	_reset_button.pressed.connect(_on_reset)

	GameState.message.connect(show_message)
	show_message("터치하거나 방향키 + 스페이스로 농사를 지어요")


func _process(delta: float) -> void:
	var d := GameState.date_info()
	_date_label.text = "%d년차  %s  %d월 %d일" % [d.year, GameData.SEASON_NAMES[d.season], d.month, d.day]

	var xpp := GameState.xp_progress()
	if xpp.y == 0:
		_level_label.text = "Lv.%d MAX" % GameState.level
		_xp_bar.value = 1.0
	else:
		_level_label.text = "Lv.%d" % GameState.level
		_xp_bar.value = xpp.x / xpp.y

	var max_e := GameState.max_energy()
	_energy_label.text = "%d/%d" % [GameState.energy, max_e]
	_energy_bar.value = float(GameState.energy) / max_e

	var bag := []
	for id in GameData.CROP_ORDER:
		bag.append("%s %d" % [GameData.CROPS[id].name, GameState.inventory.get(id, 0)])
	_bag_label.text = "가방: " + "   ".join(bag)

	var season := GameState.current_season()
	for id in _seed_buttons:
		var crop: Dictionary = GameData.CROPS[id]
		var b: Button = _seed_buttons[id]
		b.button_pressed = GameState.selected_seed == id
		if GameState.level < crop.unlock_level:
			b.text = "%s\nLv.%d 해금" % [crop.name, crop.unlock_level]
			b.modulate = Color(1, 1, 1, 0.45)
		else:
			b.text = "%s\n에너지 %d" % [crop.name, crop.plant_cost]
			b.modulate = Color(1, 1, 1, 1.0 if season in crop.seasons else 0.6)

	_speed_button.text = "빨리감기 x60" if GameState.time_scale > 1.0 else "보통 속도"

	if _reset_armed_time > 0.0:
		_reset_armed_time -= delta
		if _reset_armed_time <= 0.0:
			_reset_button.text = "처음부터"

	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clamp(_toast_time, 0.0, 1.0)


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
	else:
		_reset_armed_time = 2.0
		_reset_button.text = "한 번 더!"


# ---------- 작은 도우미들 ----------

func _make_theme() -> Theme:
	var th := Theme.new()
	var font: FontFile = load(FONT_PATH)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	th.default_font = font
	th.default_font_size = 24
	return th


func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.14, 0.1, 0.85)
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p


func _bar(parent: Control, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 22
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	parent.add_child(bar)
	return bar


func _button(parent: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE  # 스페이스 키가 버튼을 누르지 않도록
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 80  # 손가락으로 누르기 좋은 크기
	parent.add_child(b)
	return b
