extends Control
## 연못 낚시 창 (2026-12-01 사용자 요청). hud.gd 가 만들어서 UI 뿌리에 붙여요.
## 1) '던지기' -> 찌를 보며 기다려요  2) 찌가 쏙 잠기면 화면 아무 곳이나 톡
## 3) 바늘이 좌우로 오가는 막대에서 초록 칸에 오면 톡 -> 낚았어요!
## 2026-12-04 사용자 그림: 장소별 전체 화면 배경(개울·연못 / 바다 선착장)에 뒷모습 해달 3포즈
## (기다림 / 입질 / 끌어올리기). 찌, 낚싯줄, 바늘 막대는 코드로 그려요. tools/import_batch28.py

const GameData = preload("res://scripts/game_data.gd")
const INK := Color(0.29, 0.18, 0.13)
const PANEL_W := 720.0       # 아래 글 상자 (작게)
const OTTER_CELL := 520.0    # otter_fish_back.png 한 컷 크기
const ROD_TIPS := [Vector2(442, 112), Vector2(457, 162), Vector2(471, 47)]  # 컷 안 낚싯대 끝 (기다림, 입질, 끌기)
# 배경 그림 안에서 찌가 뜨는 곳 (그림 크기에 대한 비율)
const BOBBER_AT := {"fresh": Vector2(0.58, 0.50), "sea": Vector2(0.60, 0.47)}

var hud                      # hud.gd (둥근 상자 모양 같은 걸 빌려 써요)
var phase := "ready"         # ready, wait, bite, reel, got, miss
var fish := ""               # 이번에 무는 물고기
var t := 0.0                 # 지금 단계에서 지난 시간
var wait_for := 2.0          # 찌가 잠길 때까지 기다릴 시간
var bite_window := 1.0
var zone_c := 0.5            # 초록 칸 가운데 (0~1)
var zone_w := 0.3
var speed := 1.0             # 바늘 빠르기 (초당 왕복)
var needle := 0.0            # 바늘 위치 (0~1)
var tries := 1               # 남은 기회 (쉬운 물고기는 한 번 더)
var result := {}             # 낚은 결과 {"id", "size", "first", "record"}
var miss_text := ""
var _shake := 0.0
var _ready_sig := ""          # 목록을 만든 때의 계절·밤낮·날씨 (바뀌면 다시 만들어요)

var _bg: TextureRect          # 장소 배경 (화면 가득)
var _otter: TextureRect       # 뒷모습 해달 (왼쪽 아래)
var _otter_tex: Array = []    # 포즈 3컷
var _where := ""
var _otter_k := 1.0           # 해달 그림 배율
var _panel: Panel
var _draw_box: Control       # 찌와 막대를 그리는 곳
var _title: Label
var _hint: Label
var _btn_cast: Button
var _btn_stop: Button
var _row: HBoxContainer      # 지금 사는 물고기 아이콘 줄
var _res_icon: TextureRect


func setup(h) -> void:
	hud = h
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # 화면 아무 곳이나 눌러도 낚시 동작 (걷지 않아요)
	visible = false
	add_to_group("tour_fishing")
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var sheet: Texture2D = load("res://assets/art/otter_fish_back.png")
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(i * OTTER_CELL, 0, OTTER_CELL, OTTER_CELL)
		_otter_tex.append(at)
	_otter = TextureRect.new()
	_otter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_otter.stretch_mode = TextureRect.STRETCH_SCALE
	_otter.texture = _otter_tex[0]
	_otter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_otter)
	_draw_box = Control.new()  # 낚싯줄, 찌, 바늘 막대 (화면 가득)
	_draw_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_box.draw.connect(_draw_game)
	add_child(_draw_box)
	_panel = Panel.new()
	var sb: StyleBoxFlat = hud._round_style(Color(1.0, 0.957, 0.863, 0.93), Color("#7a4c30"), 4, 22)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_title = hud._ink_label("연못 낚시", 26)
	_title.position = Vector2(22, 12)
	_panel.add_child(_title)
	_hint = hud._ink_label("", 19)
	_hint.position = Vector2(22, 64)
	_hint.size = Vector2(PANEL_W - 44, 50)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_hint)
	_row = HBoxContainer.new()
	_row.position = Vector2(22, 122)
	_row.add_theme_constant_override("separation", 6)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_row)
	_res_icon = TextureRect.new()
	_res_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_res_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 낚은 물고기 그림은 글 왼쪽, '처음 낚았어요' 줄 옆에 (사용자 2026-12-02: 오른쪽 아래에 떨어져 있어 빈 곳이 많았어요)
	_res_icon.size = Vector2(104, 104)
	_res_icon.position = Vector2(18, 62)
	_res_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_res_icon.pivot_offset = Vector2(52, 52)
	_panel.add_child(_res_icon)
	_btn_cast = _button("던지기 (에너지 %d)" % GameData.FISH_COST, Color("#5fb04a"))
	_btn_cast.pressed.connect(_cast)
	_btn_stop = _button("그만하기", Color("#e8d4b0"), 20)  # 화면 오른쪽 위 작은 버튼
	_btn_stop.pressed.connect(close)
	_panel.add_child(_btn_cast)
	add_child(_btn_stop)
	_btn_cast.add_to_group("tour_fish_cast")


func _button(text: String, col: Color, font := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", INK if col.v > 0.8 else Color.WHITE)
	b.add_theme_color_override("font_hover_color", INK if col.v > 0.8 else Color.WHITE)
	b.add_theme_color_override("font_pressed_color", INK if col.v > 0.8 else Color.WHITE)
	var st: StyleBoxFlat = hud._round_style(col, Color.WHITE, 3, 24)
	for s in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, st)
	return b


func open() -> void:
	phase = "ready"
	t = 0.0
	result = {}
	visible = true
	_refresh()


func close() -> void:
	Sfx.play("click")
	visible = false
	GameState.stop_fishing()


func _set_phase(p: String) -> void:
	phase = p
	t = 0.0
	GameState.fishing.phase = p
	_refresh()


func _cast() -> void:
	if phase in ["wait", "bite", "reel"]:
		return
	var id: String = GameState.fish_cast()
	if id == "":
		Sfx.play("nope")
		_hint.text = "에너지가 모자라요. 요리를 먹거나 조금 쉬었다 와요"
		return
	fish = id
	var d: float = GameData.FISH[id].diff
	wait_for = randf_range(GameData.FISH_WAIT[0], GameData.FISH_WAIT[1])
	bite_window = lerpf(GameData.FISH_BITE_WINDOW[0], GameData.FISH_BITE_WINDOW[1], d)
	zone_w = lerpf(GameData.FISH_ZONE[0], GameData.FISH_ZONE[1], d)
	speed = lerpf(GameData.FISH_SPEED[0], GameData.FISH_SPEED[1], d)
	tries = 2 if d < 0.5 else 1
	_set_phase("wait")


func _gui_input(e: InputEvent) -> void:
	# 폰 터치도 마우스 누르기로 들어와요 (두 번 세지 않게 마우스만 봐요)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_tap()


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and not e.is_echo() and (e.is_action("act") or e.is_action("ui_accept")):
		get_viewport().set_input_as_handled()
		if phase in ["ready", "got", "miss"]:
			_cast()
		else:
			_tap()


func _tap() -> void:
	match phase:
		"wait":
			_miss("너무 빨랐어요! 물고기가 놀라서 도망갔어요")
		"bite":
			Sfx.play("click")
			zone_c = randf_range(zone_w * 0.5 + 0.05, 1.0 - zone_w * 0.5 - 0.05)
			needle = 0.0
			_set_phase("reel")
		"reel":
			var off := absf(needle - zone_c)
			if off <= zone_w * 0.5:
				_catch(1.0 - off / (zone_w * 0.5))
			else:
				tries -= 1
				if tries > 0:
					Sfx.play("nope", -8.0)
					_shake = 0.3
					_hint.text = "앗, 줄이 버텨요! 한 번 더!"
				else:
					_miss("아깝다! %s 도망갔어요" % _who())


func _who() -> String:
	## 놓친 물고기는 이름을 몰라요 (크기만 짐작)
	var d: float = GameData.FISH[fish].diff
	return "큰 녀석이" if d >= 0.6 else ("제법 큰 녀석이" if d >= 0.35 else "물고기가")


func _catch(skill: float) -> void:
	var size: int = GameState.fish_size(fish, skill)
	var r: Dictionary = GameState.fish_catch(fish, size)
	result = {"id": fish, "size": size, "first": r.first, "record": r.record}
	_shake = 0.0
	_set_phase("got")
	_res_icon.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(_res_icon, "scale", Vector2(1.1, 1.1), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_res_icon, "scale", Vector2.ONE, 0.12)
	if fish == "golden_carp" and hud.has_method("_confetti"):
		hud._confetti()


func _miss(text: String) -> void:
	miss_text = text
	if GameState.trial_step("fishing") in ["cast", "catch"]:
		# 첫 낚시 체험 중엔 놓쳐도 에너지 없이 한 번 더 (2026-12-03 사용자)
		GameState.fish_free_cast = true
		miss_text += "\n거북 할아버지: 괜찮네, 처음엔 다 그래. 이번엔 에너지 없이 다시 던져 보게!"
	Sfx.play("nope", -6.0)
	_set_phase("miss")


func _process(delta: float) -> void:
	if not visible:
		return
	if GameState.fishing.phase == "":
		visible = false  # 다른 곳에서 낚시를 끝냈어요
		return
	t += delta
	_shake = maxf(0.0, _shake - delta)
	if phase == "ready" and _now_sig() != _ready_sig:
		_refresh()  # 창을 연 채 밤낮, 계절, 날씨가 바뀌면 안내와 물고기 목록도 바꿔요
	match phase:
		"wait":
			if t >= wait_for:
				Sfx.play("pop", 2.0, 0.7)
				_shake = 0.25
				_set_phase("bite")
		"bite":
			if t >= bite_window:
				_miss("놓쳤어요... 찌가 잠기면 바로 눌러요")
		"reel":
			needle = pingpong(t * speed * 2.0, 1.0)
	_layout()
	_draw_box.queue_redraw()


func _vp() -> Vector2:
	return get_parent().size if get_parent() is Control else get_viewport_rect().size


func _layout() -> void:
	var vp := _vp()
	var sh := Vector2(sin(t * 70.0) * 6.0 * (_shake / 0.3), 0.0) if _shake > 0.0 else Vector2.ZERO
	# 해달: 왼쪽 아래, 화면 높이의 64%
	_otter_k = vp.y * 0.64 / OTTER_CELL
	_otter.texture = _otter_tex[_pose()]
	_otter.size = Vector2(OTTER_CELL, OTTER_CELL) * _otter_k
	_otter.position = Vector2(vp.x * 0.01, vp.y - _otter.size.y + vp.y * 0.02) + sh * 0.5
	# 글 상자: 아래, 해달 오른쪽 (좁은 화면이면 줄여요)
	var ph := _panel_h()
	var left := _otter.position.x + _otter.size.x * 0.78
	var k := minf(1.0, minf((vp.x - left - 12.0) / PANEL_W, (vp.x - 24.0) / PANEL_W))
	k = maxf(k, 0.6)
	_panel.size = Vector2(PANEL_W, ph)
	_panel.scale = Vector2(k, k)
	_panel.position = Vector2(vp.x - PANEL_W * k - 12.0, vp.y - ph * k - 12.0) + sh
	_btn_stop.size = Vector2(124, 46)
	_btn_stop.position = Vector2(vp.x - 124 - 14, 14)


func _pose() -> int:
	return 1 if phase == "bite" else (2 if phase == "reel" else 0)


func _panel_h() -> float:
	match phase:
		"ready":
			return 210.0
		"got":
			return 180.0
		"miss":
			return 156.0 if miss_text.contains("\n") else 116.0
	return 112.0


func _refresh() -> void:
	## 단계가 바뀌면 글과 버튼을 바꿔요
	for c in _row.get_children():
		c.queue_free()
	_res_icon.visible = phase == "got"
	_row.visible = phase == "ready"
	var show_btns := phase in ["ready", "got", "miss"]
	_btn_cast.visible = show_btns
	_btn_stop.visible = true
	_btn_cast.text = ("던지기" if phase == "ready" else "또 던지기") + (" (무료)" if GameState.fish_free_cast else " (에너지 %d)" % GameData.FISH_COST)
	_btn_cast.size = Vector2(250, 50)
	_btn_cast.position = Vector2(PANEL_W - 250 - 14, 10)  # 글 상자 오른쪽 위
	_title.add_theme_color_override("font_color", INK)
	var where: String = GameState.fishing.get("where", "fresh")
	if where != _where:
		_where = where
		_bg.texture = load("res://assets/art/fish_bg_sea.png" if where == "sea" else "res://assets/art/fish_bg_fresh.png")
	match phase:
		"ready":
			_ready_sig = _now_sig()
			var sea: bool = GameState.fishing.get("where", "fresh") == "sea"
			_title.text = "바다 낚시" if sea else "개울 낚시"
			var when := "%s · %s%s" % [GameData.SEASON_NAMES[GameState.current_season()], "밤" if GameState.fish_time() == "night" else "낮",
					" · 비" if GameState.current_weather() == "rain" else ""]
			_hint.text = "지금 %s 사는 물고기 (%s). 계절, 밤낮, 비에 따라 달라져요" % ["바다에" if sea else "개울과 연못에", when]
			for id in GameState.fish_now():
				_row.add_child(_fish_slot(id))
			if GameState.trial_step("fishing") in ["cast", "catch"]:
				_hint.text = "거북 할아버지: '던지기'를 눌러 보게! 찌가 쏙 잠기면 톡, 바늘이 초록 칸에 오면 또 톡!"
		"wait":
			_title.text = "찌를 보고 있어요..."
			_hint.text = "찌가 쏙 잠기면 화면을 톡! 너무 일찍 누르면 도망가요"
		"bite":
			_title.text = "지금이에요! 톡!"
			_title.add_theme_color_override("font_color", Color("#e8483c"))
			_hint.text = "화면 아무 곳이나 눌러요"
		"reel":
			_title.text = "끌어올려요!"
			_hint.text = "바늘이 초록 칸에 오면 톡! 가운데일수록 큰 놈이에요"
		"got":
			var f: Dictionary = GameData.FISH[result.id]
			_res_icon.texture = load("res://assets/art/item_%s.png" % result.id)
			if f.get("junk", false):
				_title.text = "꽝! %s..." % GameData.item_name(result.id)
				_hint.text = "해달: \"이, 이건 바다에서 날린 그 증서잖아?! 왜 여기서...\"\n도감에 남겨 둘게요 (가방에는 안 넣어요)"
			else:
				var size_text := "%dcm" % result.size
				_title.text = "%s 낚았다! %s" % [GameData.item_name(result.id), size_text]
				var lines := []
				if GameState.trial_step("fishing") == "book":
					lines.append("거북 할아버지: 잘했네! '그만하기'를 누르고 도감에서 기록을 보게")
				elif result.first:
					lines.append("처음 낚은 물고기예요! 도감에 새로 기록했어요")
				elif result.record:
					lines.append("최고 기록이에요!")
				lines.append(str(f.desc))
				_hint.text = "\n".join(lines)
		"miss":
			_title.text = "놓쳤어요"
			_hint.text = miss_text
	# 제목은 버튼과 안 겹치게
	_title.size.x = PANEL_W - (290 if show_btns else 44)
	_title.clip_text = true
	if phase == "got":
		_hint.position.x = 132
		_hint.size.x = PANEL_W - 132 - 22
	else:
		_hint.position.x = 22
		_hint.size.x = PANEL_W - 44


func _now_sig() -> String:
	return "%s|%s|%s|%s" % [GameState.current_season(), GameState.fish_time(), GameState.current_weather(), GameState.fishing.get("where", "")]


func _fish_slot(id: String) -> Control:
	## 지금 사는 물고기: 낚아 본 건 그림, 아직이면 까만 그림자
	var known: bool = GameState.book_has("fish", id)
	var box := PanelContainer.new()
	var sb: StyleBoxFlat = hud._round_style(Color("#f3dfb8") if known else Color("#ddd2c0"), Color("#c49a68"), 2, 14)
	sb.set_content_margin_all(2)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/art/item_%s.png" % id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(64, 56)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not known:
		ic.modulate = Color(0.16, 0.12, 0.1, 0.6)
	v.add_child(ic)
	var l: Label = hud._ink_label(GameData.item_name(id) if known else "???", 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 68
	l.clip_text = true
	v.add_child(l)
	return box


func _bobber_pos() -> Vector2:
	## 배경 그림(화면 가득, 잘림 있음) 안에서 찌가 뜨는 곳을 화면 좌표로
	var vp := _vp()
	var ts := Vector2(1672, 941)
	if _bg.texture:
		ts = _bg.texture.get_size()
	var c := maxf(vp.x / ts.x, vp.y / ts.y)
	var uv: Vector2 = BOBBER_AT.get(_where, BOBBER_AT.fresh)
	return (vp - ts * c) * 0.5 + uv * ts * c


func _draw_game() -> void:
	## 낚싯대 끝에서 찌까지 줄, 물 위의 찌 (기다림/입질), 바늘 막대 (끌어올리기)
	var ci := _draw_box
	var k := _vp().y / 720.0
	var tip: Vector2 = _otter.position + ROD_TIPS[_pose()] * _otter_k
	var line_col := Color(1, 1, 1, 0.9)
	if phase in ["ready", "got", "miss"]:
		ci.draw_line(tip, tip + Vector2(0, 46) * k, line_col, 2.0, true)  # 줄만 늘어져 있어요
		return
	var c := _bobber_pos()
	if phase == "reel":
		c += Vector2(sin(t * 9.0) * 22.0, 0) * k  # 물고기가 이리저리 끌어요
	# 퍼지는 물결
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.32))
	for n in 3:
		var r := fmod(t * 0.6 + n / 3.0, 1.0)
		ci.draw_arc(Vector2.ZERO, (16.0 + r * 90.0) * k, 0, TAU, 40, Color(1, 1, 1, 0.6 * (1.0 - r)), 3.0, true)
	ci.draw_set_transform(Vector2.ZERO)
	# 찌: 기다릴 땐 살랑살랑, 입질이면 쏙 잠겨요
	var bob := sin(t * 4.0) * 3.0 * k
	var sink := 0.0
	if phase == "bite":
		sink = (minf(1.0, t / 0.12) * 18.0 + sin(t * 40.0) * 2.0) * k
	elif phase == "reel":
		sink = 10.0 * k
	var b := c + Vector2(0, -14.0 * k + bob + sink)
	var top := b + Vector2(0, -22) * k
	# 낚싯줄 (살짝 처져요, 끌어올릴 땐 팽팽하게)
	var mid := (tip + top) * 0.5 + Vector2(0, (8.0 if phase == "reel" else 36.0) * k)
	var pts := PackedVector2Array()
	for n in 17:
		var q := n / 16.0
		pts.append(tip.lerp(mid, q).lerp(mid.lerp(top, q), q))
	ci.draw_polyline(pts, line_col, 2.0, true)
	if c.y - b.y > -6.0 * k:
		ci.draw_circle(b, 13.0 * k, Color("#ffffff"))
		ci.draw_circle(b + Vector2(0, -6) * k, 11.0 * k, Color("#e8483c"))
		ci.draw_line(b + Vector2(0, -16) * k, top, Color("#e8483c"), 4.0 * k, true)
	ci.draw_set_transform(c + Vector2(0, 2) * k, 0.0, Vector2(1.0, 0.36))
	ci.draw_arc(Vector2.ZERO, 22.0 * k, 0, TAU, 32, Color(1, 1, 1, 0.85), 3.0, true)
	ci.draw_set_transform(Vector2.ZERO)
	if phase == "bite":
		var pop := (1.0 + 0.15 * sin(t * 18.0)) * k
		ci.draw_set_transform(c + Vector2(70, -40) * k, 0.0, Vector2(pop, pop))
		ci.draw_circle(Vector2.ZERO, 34.0, Color("#ffffff"))
		ci.draw_circle(Vector2.ZERO, 30.0, Color("#ffb52e"))
		ci.draw_rect(Rect2(-5, -20, 10, 26), Color.WHITE)
		ci.draw_circle(Vector2(0, 14), 5.5, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
		for n in 6:  # 물방울
			var a := n * TAU / 6.0 + 0.4
			var r := (26.0 + minf(1.0, t / 0.3) * 30.0) * k
			ci.draw_circle(c + Vector2(cos(a) * r, sin(a) * r * 0.4 - (10.0 + minf(1.0, t / 0.3) * 14.0) * k), 5.0 * k, Color(1, 1, 1, maxf(0.0, 1.0 - t * 2.0)))
	elif phase == "reel":
		# 바늘 막대: 글 상자 바로 위
		var pk := _panel.scale.x
		var bar := Rect2(_panel.position + Vector2(40, -78) * pk, Vector2(PANEL_W - 80, 44) * pk)
		ci.draw_rect(bar.grow(6 * pk), Color("#7a4c30"))
		ci.draw_rect(bar, Color("#f3dfb8"))
		var zx := bar.position.x + (zone_c - zone_w * 0.5) * bar.size.x
		ci.draw_rect(Rect2(zx, bar.position.y, zone_w * bar.size.x, bar.size.y), Color("#5fb04a"))
		var cx := bar.position.x + zone_c * bar.size.x
		ci.draw_rect(Rect2(cx - 4 * pk, bar.position.y, 8 * pk, bar.size.y), Color("#ffd040"))
		var nx := bar.position.x + needle * bar.size.x
		ci.draw_colored_polygon(PackedVector2Array([Vector2(nx - 14 * pk, bar.position.y - 22 * pk), Vector2(nx + 14 * pk, bar.position.y - 22 * pk), Vector2(nx, bar.position.y - 2 * pk)]), Color("#e8483c"))
		ci.draw_rect(Rect2(nx - 3 * pk, bar.position.y - 4 * pk, 6 * pk, bar.size.y + 8 * pk), Color("#4a2e20"))
		# 남은 기회
		for n in tries:
			ci.draw_circle(Vector2(bar.end.x - 12 * pk - n * 24 * pk, bar.position.y - 20 * pk), 8.0 * pk, Color("#e8483c"))
