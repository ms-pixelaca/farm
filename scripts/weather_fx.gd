extends Control
## 화면 전체에 비나 눈이 내리는 효과. 흐리거나 비 오는 날은 화면을 살짝 어둡게 해요.
## hud.gd 가 UI 맨 아래에 깔아 줘요 (버튼보다 뒤).

var _drops := []   # 빗방울/눈송이: [x, y, 속도, 크기]
var _dim := 0.0    # 어둡기 (부드럽게 바뀌어요)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 140:
		_drops.append([randf(), randf(), randf_range(0.7, 1.3), randf_range(0.6, 1.2)])


func _process(delta: float) -> void:
	var w := GameState.current_weather()
	var target_dim: float = {"cloudy": 0.12, "rain": 0.22, "snow": 0.06}.get(w, 0.0)
	_dim = move_toward(_dim, target_dim, delta * 0.3)
	if w == "rain" or w == "snow":
		var fall := 1.6 if w == "rain" else 0.18
		for d in _drops:
			d[1] += delta * fall * d[2]
			if w == "snow":
				d[0] += sin(Time.get_ticks_msec() * 0.001 + d[3] * 10.0) * delta * 0.02
			if d[1] > 1.05:
				d[1] = -0.05
				d[0] = randf()
	queue_redraw()


func _draw() -> void:
	var sz := size
	if _dim > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.15, 0.2, 0.3, _dim))
	var w := GameState.current_weather()
	if w == "rain":
		for d in _drops:
			var p := Vector2(d[0] * sz.x, d[1] * sz.y)
			draw_line(p, p + Vector2(-6, 22) * d[3], Color(0.85, 0.92, 1.0, 0.75), 2.5, true)
	elif w == "snow":
		for d in _drops:
			var p := Vector2(d[0] * sz.x, d[1] * sz.y)
			draw_circle(p, 3.0 + d[3] * 3.0, Color(1, 1, 1, 0.85))
