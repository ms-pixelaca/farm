extends Control
## 화면 전체에 깔리는 환경 효과 (hud.gd 가 UI 맨 아래, 버튼보다 뒤에 깔아 줘요).
## - 낮과 밤: 게임 시간을 따라 12분에 한 바퀴 돌아요. 해 질 녘은 주황빛, 밤은 푸르고 어둡게. 밤에는 창문, 화덕, 등불이 빛나요
## - 날씨: 비(빗줄기 + 땅에 튀는 물방울), 눈, 흐린 날은 살짝 어둡게. 맑은 낮에는 구름 그림자가 지나가요
## - 계절 생물: 봄 나비와 꽃잎, 여름 나비, 여름 밤 반딧불이, 가을 낙엽
## 효과는 화면 기준으로 그리지만, 카메라가 움직이면 같이 밀려서 땅에 붙어 있는 것처럼 보여요.

const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")

const CYCLE := 720.0     # 낮과 밤 한 바퀴 (초)
var hour_override := -1.0   # 테스트용: 0 이상이면 이 시각으로 (예: 21.5)
var _drops := []   # 빗방울/눈송이: [x, y, 속도, 크기]
var _splash := []  # 땅에 튄 빗방울: [x, y, t]
var _bugs := []    # 나비/반딧불이/잎: [x, y, 위상, 색 번호, 속도]
var _clouds := []  # 구름 그림자: [x, y, 크기]
var _dim := 0.0    # 날씨 어둡기 (부드럽게 바뀌어요)
var _night := 0.0  # 밤 정도 0~1
var _dusk := 0.0   # 해 질 녘/새벽 주황빛 0~1
var _time := 0.0

const BUTTERFLY_COLORS := [Color("#ffe066"), Color("#ffffff"), Color("#ff9ad8"), Color("#9ad0ff")]
const LEAF_COLORS := [Color("#e8902a"), Color("#d8642a"), Color("#f0c040"), Color("#b8502a")]
const PETAL := Color("#ffc8dc")
const GLOW := Color(1.0, 0.82, 0.45)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 140:
		_drops.append([randf(), randf(), randf_range(0.7, 1.3), randf_range(0.6, 1.2)])
	for i in 18:
		_bugs.append([randf(), randf(), randf() * TAU, randi() % 4, randf_range(0.6, 1.4)])
	for i in 3:
		_clouds.append([randf() * 1.6 - 0.3, randf(), randf_range(260.0, 420.0)])


func _hour() -> float:
	if hour_override >= 0.0:
		return hour_override
	# 게임 시간을 따라 12분(현실)에 한 번 돌아요: 낮 8분, 해 질 녘 1분, 밤 2분, 새벽 1분
	# (게임 하루가 1분이라 달력에 맞추면 너무 깜빡거려서 따로 천천히 돌려요)
	var t := fposmod(GameState.total_seconds, CYCLE)
	if t < 480.0:
		return 7.0 + t / 480.0 * 10.0          # 7시 ~ 17시
	if t < 540.0:
		return 17.0 + (t - 480.0) / 60.0 * 3.5  # 17시 ~ 20시 반
	if t < 660.0:
		return fposmod(20.5 + (t - 540.0) / 120.0 * 8.5, 24.0)  # 밤 ~ 새벽 5시
	return 5.0 + (t - 660.0) / 60.0 * 2.0      # 5시 ~ 7시


func _day_light(h: float) -> Vector2:
	## (밤 정도, 주황빛 정도). 5~7시 새벽, 17~20시 해 질 녘, 20~5시 밤
	var night := 0.0
	var dusk := 0.0
	if h < 5.0 or h >= 20.5:
		night = 1.0
	elif h < 6.0:
		night = 6.0 - h
		dusk = h - 5.0
	elif h < 7.0:
		dusk = 7.0 - h
	elif h >= 17.0 and h < 19.0:
		dusk = (h - 17.0) / 2.0
	elif h >= 19.0:
		dusk = 1.0 - (h - 19.0) / 1.5
		night = (h - 19.0) / 1.5
	return Vector2(clampf(night, 0.0, 1.0), clampf(dusk, 0.0, 1.0))


func _cam_offset() -> Vector2:
	## 카메라가 움직인 만큼 (효과를 땅에 붙여 놓으려고)
	return get_viewport().get_canvas_transform().origin


func _process(delta: float) -> void:
	_time += delta
	var w := GameState.current_weather()
	var target_dim: float = {"cloudy": 0.12, "rain": 0.22, "snow": 0.06}.get(w, 0.0)
	_dim = move_toward(_dim, target_dim, delta * 0.3)
	var dl := _day_light(_hour())
	_night = move_toward(_night, dl.x, delta * 0.5)
	_dusk = move_toward(_dusk, dl.y, delta * 0.5)
	var sz := size
	if w == "rain" or w == "snow":
		var fall := 1.6 if w == "rain" else 0.18
		for d in _drops:
			d[1] += delta * fall * d[2]
			if w == "snow":
				d[0] += sin(_time + d[3] * 10.0) * delta * 0.02
			if d[1] > 1.05:
				if w == "rain" and randf() < 0.5:
					_splash.append([d[0] * sz.x, randf_range(0.25, 1.0) * sz.y, 0.0])
				d[1] = -0.05
				d[0] = randf()
	for s in _splash:
		s[2] += delta
	_splash = _splash.filter(func(s): return s[2] < 0.35)
	# 나비는 팔랑팔랑, 잎과 꽃잎은 흔들리며 떨어지고, 반딧불이는 천천히 떠다녀요
	var kind := _bug_kind()
	for b in _bugs:
		match kind:
			"leaf", "petal":
				b[1] += delta * 0.06 * b[4]
				b[0] += delta * (0.03 + sin(_time * 1.5 + b[2]) * 0.03)
			"firefly":
				b[0] += sin(_time * 0.5 * b[4] + b[2]) * delta * 0.02
				b[1] += cos(_time * 0.4 * b[4] + b[2] * 2.0) * delta * 0.02
			_:
				b[0] += (sin(_time * 0.7 * b[4] + b[2]) * 0.05 + 0.01) * delta
				b[1] += cos(_time * 0.9 * b[4] + b[2]) * delta * 0.04
		b[0] = fposmod(b[0], 1.0)
		b[1] = fposmod(b[1], 1.0)
	for c in _clouds:
		c[0] += delta * 0.012
		if c[0] > 1.4:
			c[0] = -0.4
			c[1] = randf()
	queue_redraw()


func _bug_kind() -> String:
	## 지금 계절, 날씨, 시각에 맞는 생물 ("" = 없음)
	var w := GameState.current_weather()
	if w == "rain" or w == "snow":
		return ""
	var s := GameState.current_season()
	if _night > 0.6:
		return "firefly" if s in ["spring", "summer"] else ""
	match s:
		"spring":
			return "butterfly"
		"summer":
			return "butterfly"
		"autumn":
			return "leaf"
	return ""


func _wrap(p: Vector2, sz: Vector2, margin := 60.0) -> Vector2:
	## 0~1 위치를 카메라에 붙인 화면 위치로 (화면 밖으로 나가면 반대편에서 나와요)
	var o := _cam_offset() * 0.9
	var full := sz + Vector2(margin, margin) * 2.0
	return Vector2(fposmod(p.x * full.x + o.x, full.x), fposmod(p.y * full.y + o.y, full.y)) - Vector2(margin, margin)


func _draw() -> void:
	var sz := size
	var w := GameState.current_weather()

	# 1) 구름 그림자 (맑은 낮)
	if w == "sunny" and _night < 0.5:
		for c in _clouds:
			var p := _wrap(Vector2(c[0], c[1]), sz, 300.0)
			for k in 3:
				var r: float = c[2] * (0.55 + k * 0.2)
				draw_set_transform(p + Vector2((k - 1) * r * 0.5, 0), 0.0, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, r, Color(0.1, 0.2, 0.15, 0.045 * (1.0 - _night)))
		draw_set_transform(Vector2.ZERO)

	# 2) 계절 생물 (낮)
	var kind := _bug_kind()
	if kind in ["butterfly", "leaf", "petal"]:
		for i in _bugs.size():
			if kind == "butterfly" and i >= 7:
				break
			var b: Array = _bugs[i]
			var p := _wrap(Vector2(b[0], b[1]), sz)
			if kind == "butterfly":
				_draw_butterfly(p, BUTTERFLY_COLORS[b[3]], _time * 9.0 * b[4] + b[2])
			else:
				var col: Color = LEAF_COLORS[b[3]] if kind == "leaf" else PETAL
				draw_set_transform(p, _time * 1.6 * b[4] + b[2], Vector2(1.0, 0.55 + 0.4 * sin(_time * 3.0 + b[2])))
				draw_circle(Vector2.ZERO, 6.0 if kind == "leaf" else 4.5, col)
				draw_set_transform(Vector2.ZERO)
	if kind == "" and GameState.current_season() == "spring" and w == "sunny":
		pass

	# 3) 날씨 어둡기 + 해 질 녘 주황빛 + 밤
	if _dim > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.15, 0.2, 0.3, _dim))
	if _dusk > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.5, 0.2, 0.16 * _dusk))
	if _night > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.07, 0.22, 0.55 * _night))
		_draw_lights(_night)

	# 4) 비와 눈
	if w == "rain":
		for d in _drops:
			var p := Vector2(d[0] * sz.x, d[1] * sz.y)
			draw_line(p, p + Vector2(-6, 22) * d[3], Color(0.85, 0.92, 1.0, 0.75), 2.5, true)
		for s in _splash:
			var k: float = s[2] / 0.35
			draw_set_transform(Vector2(s[0], s[1]), 0.0, Vector2(1.0, 0.4))
			draw_arc(Vector2.ZERO, 4.0 + k * 14.0, 0.0, TAU, 16, Color(0.85, 0.92, 1.0, 0.6 * (1.0 - k)), 2.0, true)
			draw_set_transform(Vector2.ZERO)
	elif w == "snow":
		for d in _drops:
			var p := Vector2(d[0] * sz.x, d[1] * sz.y)
			draw_circle(p, 3.0 + d[3] * 3.0, Color(1, 1, 1, 0.85))

	# 5) 반딧불이 (밤, 봄·여름)
	if kind == "firefly":
		for b in _bugs:
			var p := _wrap(Vector2(b[0], b[1]), sz)
			var blink := 0.5 + 0.5 * sin(_time * 2.2 * b[4] + b[2] * 3.0)
			draw_circle(p, 12.0, Color(0.85, 1.0, 0.4, 0.12 * blink * _night))
			draw_circle(p, 3.2, Color(0.95, 1.0, 0.6, 0.9 * blink * _night))


func _draw_butterfly(p: Vector2, col: Color, phase: float) -> void:
	var flap := absf(sin(phase))  # 날개가 접혔다 펴졌다
	var wing := Vector2(9.0 * (0.25 + 0.75 * flap), 7.0)
	var line := Color(0.29, 0.18, 0.13, 0.9)
	for side in [-1.0, 1.0]:
		draw_set_transform(p + Vector2(side * wing.x * 0.6, -2), 0.0, Vector2(wing.x / 7.0, 1.0))
		draw_circle(Vector2.ZERO, 7.0, col)
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, line, 1.5, true)
		draw_set_transform(p + Vector2(side * wing.x * 0.45, 5), 0.0, Vector2(wing.x / 9.0, 0.8))
		draw_circle(Vector2.ZERO, 5.0, col.darkened(0.08))
	draw_set_transform(Vector2.ZERO)
	draw_line(p + Vector2(0, -6), p + Vector2(0, 7), line, 2.5, true)


func _draw_lights(k: float) -> void:
	## 밤에 빛나는 곳: 집 창문, 화덕 불, 등불과 가로등, 연구소
	var ct := get_viewport().get_canvas_transform()
	var zoom := ct.get_scale().x
	var pts := []  # [월드 위치, 반지름, 가운데 밝은 점]
	var hc := Iso.tile_center(GameState.HOUSE_RECT.get_center())
	pts.append([hc + Vector2(-125, -80), 46.0, true])
	pts.append([hc + Vector2(-57, -47), 46.0, true])
	if GameState.has_building("kitchen"):
		# 화덕 불: 아궁이 입구(그림의 왼쪽 아래)에 은은하게만. 밝은 점은 없어요
		var fx := 50.0 if GameState.building_flip.get("kitchen", false) else -50.0
		pts.append([Iso.to_screen(GameState.building_center("kitchen")) + Vector2(fx, -22), 62.0, false])
	if GameState.has_building("lab"):
		pts.append([Iso.to_screen(GameState.building_center("lab")) + Vector2(17, -68), 70.0, true])
	for p in GameState.tiles:
		var ob: String = GameState.tiles[p].obstacle
		if ob == "deco_lantern" or ob == "deco_lamp":
			pts.append([Iso.tile_center(p) + Vector2(0, -78), 64.0, true])
	var flicker := 0.92 + 0.08 * sin(_time * 7.0)
	for it in pts:
		var sp: Vector2 = ct * it[0]
		var r: float = it[1] * zoom
		if sp.x < -r or sp.y < -r or sp.x > size.x + r or sp.y > size.y + r:
			continue
		for i in 4:
			var rr := r * (1.0 - i * 0.22)
			draw_circle(sp, rr, Color(GLOW.r, GLOW.g, GLOW.b, 0.11 * k * flicker))
		if it[2]:
			draw_circle(sp, r * 0.18, Color(1.0, 0.95, 0.7, 0.7 * k))
