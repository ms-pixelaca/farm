extends Control
## 연못 낚시 창 (2026-12-01 사용자 요청). hud.gd 가 만들어서 UI 뿌리에 붙여요.
## 1) '던지기' -> 찌를 보며 기다려요  2) 찌가 쏙 잠기면 화면 아무 곳이나 톡
## 3) 바늘이 좌우로 오가는 막대에서 초록 칸에 오면 톡 -> 낚았어요!
## 그림은 모두 코드로 그려요 (물고기 아이콘만 assets/art/item_<물고기>.png).

const GameData = preload("res://scripts/game_data.gd")
const INK := Color(0.29, 0.18, 0.13)
const PANEL_W := 720.0
const PANEL_H := 280.0
const GOT_H := 214.0          # 낚은 결과 창은 낮게 (빈 곳 없이)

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
	_panel = Panel.new()
	var sb: StyleBoxFlat = hud._round_style(Color("#fff4dc"), Color("#7a4c30"), 5, 28)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_title = hud._ink_label("연못 낚시", 30)
	_title.position = Vector2(26, 14)
	_panel.add_child(_title)
	_hint = hud._ink_label("", 22)
	_hint.position = Vector2(26, 56)
	_hint.size = Vector2(PANEL_W - 52, 60)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_hint)
	_draw_box = Control.new()
	_draw_box.position = Vector2(20, 92)
	_draw_box.size = Vector2(PANEL_W - 40, 120)
	_draw_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_box.draw.connect(_draw_game)
	_panel.add_child(_draw_box)
	_row = HBoxContainer.new()
	_row.position = Vector2(26, 104)
	_row.add_theme_constant_override("separation", 6)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_row)
	_res_icon = TextureRect.new()
	_res_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_res_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 낚은 물고기 그림은 글 왼쪽, '처음 낚았어요' 줄 옆에 (사용자 2026-12-02: 오른쪽 아래에 떨어져 있어 빈 곳이 많았어요)
	_res_icon.size = Vector2(118, 118)
	_res_icon.position = Vector2(24, 60)
	_res_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_res_icon.pivot_offset = Vector2(59, 59)
	_panel.add_child(_res_icon)
	_btn_cast = _button("던지기 (에너지 %d)" % GameData.FISH_COST, Color("#5fb04a"))
	_btn_cast.pressed.connect(_cast)
	_btn_stop = _button("그만하기", Color("#e8d4b0"))
	_btn_stop.pressed.connect(close)
	_panel.add_child(_btn_cast)
	_panel.add_child(_btn_stop)
	_btn_cast.add_to_group("tour_fish_cast")


func _button(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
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


func _layout() -> void:
	var vp: Vector2 = get_parent().size if get_parent() is Control else get_viewport_rect().size
	var w := minf(PANEL_W, vp.x - 20.0)
	var ph := _panel_h()
	var k := minf(1.0, minf(w / PANEL_W, (vp.y * 0.62) / PANEL_H))
	_panel.size = Vector2(PANEL_W, ph)
	_panel.scale = Vector2(k, k)
	var sh := Vector2(sin(t * 70.0) * 6.0 * (_shake / 0.3), 0.0) if _shake > 0.0 else Vector2.ZERO
	_panel.position = Vector2((vp.x - PANEL_W * k) * 0.5, vp.y - ph * k - 10.0) + sh


func _panel_h() -> float:
	return GOT_H if phase == "got" else PANEL_H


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
	_btn_cast.size = Vector2(300, 58)
	_btn_cast.position = Vector2(PANEL_W - 300 - 180 - 30, _panel_h() - 72)
	_btn_stop.size = Vector2(170, 58)
	_btn_stop.position = Vector2(PANEL_W - 170 - 24, _panel_h() - 72)
	_title.add_theme_color_override("font_color", INK)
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
	if phase == "got":
		_hint.position.x = 152
		_hint.size.x = PANEL_W - 152 - 26
	else:
		_hint.position.x = 26
		_hint.size.x = PANEL_W - 52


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


func _draw_game() -> void:
	## 찌가 떠 있는 물 (기다림/입질), 바늘 막대 (끌어올리기)
	var ci := _draw_box
	var sz := ci.size
	if phase in ["wait", "bite"]:
		var c := Vector2(sz.x * 0.5, sz.y * 0.62)
		# 물
		ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.28))
		ci.draw_circle(Vector2.ZERO, 240.0, Color("#6fc3e8"))
		ci.draw_circle(Vector2.ZERO, 222.0, Color("#8fd4f0"))
		for k in 3:  # 퍼지는 물결
			var r := fmod(t * 0.6 + k / 3.0, 1.0)
			ci.draw_arc(Vector2.ZERO, 20.0 + r * 140.0, 0, TAU, 40, Color(1, 1, 1, 0.55 * (1.0 - r)), 3.0, true)
		ci.draw_set_transform(Vector2.ZERO)
		# 찌: 기다릴 땐 살랑살랑, 입질이면 쏙 잠겨요
		var bob := sin(t * 4.0) * 3.0
		var sink := 0.0
		if phase == "bite":
			sink = minf(1.0, t / 0.12) * 18.0 + sin(t * 40.0) * 2.0
		var b := c + Vector2(0, -18 + bob + sink)
		ci.draw_line(b + Vector2(0, -16), Vector2(sz.x * 0.5 - 40, -14.0), Color(1, 1, 1, 0.8), 2.0, true)  # 낚싯줄
		var clip := c.y - b.y  # 물 위로 보이는 높이
		if clip > -6.0:
			ci.draw_circle(b, 13.0, Color("#ffffff"))
			ci.draw_circle(b + Vector2(0, -6), 11.0, Color("#e8483c"))
			ci.draw_line(b + Vector2(0, -16), b + Vector2(0, -28), Color("#e8483c"), 4.0, true)
		ci.draw_set_transform(c + Vector2(0, 2), 0.0, Vector2(1.0, 0.36))
		ci.draw_arc(Vector2.ZERO, 22.0, 0, TAU, 32, Color(1, 1, 1, 0.8), 3.0, true)
		ci.draw_set_transform(Vector2.ZERO)
		if phase == "bite":
			var pop := 1.0 + 0.15 * sin(t * 18.0)
			ci.draw_set_transform(c + Vector2(70, -40), 0.0, Vector2(pop, pop))
			ci.draw_circle(Vector2.ZERO, 34.0, Color("#ffffff"))
			ci.draw_circle(Vector2.ZERO, 30.0, Color("#ffb52e"))
			ci.draw_rect(Rect2(-5, -20, 10, 26), Color.WHITE)
			ci.draw_circle(Vector2(0, 14), 5.5, Color.WHITE)
			ci.draw_set_transform(Vector2.ZERO)
			for k in 6:  # 물방울
				var a := k * TAU / 6.0 + 0.4
				var r := 26.0 + minf(1.0, t / 0.3) * 30.0
				ci.draw_circle(c + Vector2(cos(a) * r, sin(a) * r * 0.4 - 10.0 - minf(1.0, t / 0.3) * 14.0), 5.0, Color(1, 1, 1, maxf(0.0, 1.0 - t * 2.0)))
	elif phase == "reel":
		var bar := Rect2(40, 36, sz.x - 80, 44)
		ci.draw_rect(bar.grow(6), Color("#7a4c30"))
		ci.draw_rect(bar, Color("#f3dfb8"))
		var zx := bar.position.x + (zone_c - zone_w * 0.5) * bar.size.x
		ci.draw_rect(Rect2(zx, bar.position.y, zone_w * bar.size.x, bar.size.y), Color("#5fb04a"))
		var cx := bar.position.x + zone_c * bar.size.x
		ci.draw_rect(Rect2(cx - 4, bar.position.y, 8, bar.size.y), Color("#ffd040"))
		var nx := bar.position.x + needle * bar.size.x
		ci.draw_colored_polygon(PackedVector2Array([Vector2(nx - 14, bar.position.y - 22), Vector2(nx + 14, bar.position.y - 22), Vector2(nx, bar.position.y - 2)]), Color("#e8483c"))
		ci.draw_rect(Rect2(nx - 3, bar.position.y - 4, 6, bar.size.y + 8), Color("#4a2e20"))
		# 남은 기회
		for k in tries:
			ci.draw_circle(Vector2(bar.position.x + 12 + k * 24, bar.end.y + 22), 8.0, Color("#e8483c"))
