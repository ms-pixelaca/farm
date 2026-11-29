extends Control
## 공판장 시세보기: 품목 하나의 일봉(캔들) 차트
## 빨강 = 오른 날(종가 > 시가), 파랑 = 내린 날. 노란 선은 5일 평균.

const GameData = preload("res://scripts/game_data.gd")
const INK := Color(0.29, 0.18, 0.13)
const UP := Color("#e8483c")
const DOWN := Color("#3a78d8")
const GRID := Color(0.48, 0.30, 0.19, 0.14)
const MA_COLOR := Color("#f0a020")

var item := ""
var _font: Font
var _last_day := -1
var _last_level := -1


func _ready() -> void:
	_font = load("res://assets/fonts/Jua-Regular.ttf")
	resized.connect(queue_redraw)


func set_item(id: String) -> void:
	item = id
	queue_redraw()


func _process(_dt: float) -> void:
	## 하루가 지나거나 레벨이 올라 값이 바뀌면 다시 그려요
	if not is_visible_in_tree():
		return
	var d: int = GameState.day_index()
	if d != _last_day or GameState.level != _last_level:
		_last_day = d
		_last_level = GameState.level
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fffaf0"))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.48, 0.30, 0.19, 0.35), false, 2.0)
	if item == "":
		return
	var today: int = GameState.day_index()
	var n: int = GameData.MARKET_CHART_DAYS
	var first: int = today - n + 1
	var candles := []
	for i in n:
		var d := first + i
		candles.append(GameState.market_candle(item, d) if d >= 0 else {})
	var hi := -1.0
	var lo := 1e9
	for c in candles:
		if c.is_empty():
			continue
		hi = maxf(hi, c.h)
		lo = minf(lo, c.l)
	if hi < 0.0:
		return
	var pad: float = maxf((hi - lo) * 0.12, 1.0)
	hi += pad
	lo = maxf(0.0, lo - pad)

	# 그림 칸: 오른쪽은 값 눈금, 아래는 날짜
	var left := 14.0
	var right := size.x - 70.0
	var top := 14.0
	var bottom := size.y - 34.0
	var ch := bottom - top
	var y_of := func(v: float) -> float: return bottom - (v - lo) / (hi - lo) * ch

	# 가로 눈금 5줄
	for k in 5:
		var v: float = lo + (hi - lo) * (k + 0.5) / 5.0
		var y: float = y_of.call(v)
		draw_line(Vector2(left, y), Vector2(right, y), GRID, 1.0)
		draw_string(_font, Vector2(right + 8, y + 7), "%d" % int(round(v)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, 0.6))

	var step := (right - left) / float(n)
	var body_w := maxf(3.0, step * 0.62)
	# 날짜 (5일마다)
	for i in n:
		var d := first + i
		if d < 0 or (today - d) % 5 != 0:
			continue
		var x := left + step * (i + 0.5)
		draw_line(Vector2(x, top), Vector2(x, bottom), GRID, 1.0)
		var t := "오늘" if d == today else _date_text(d)
		var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(_font, Vector2(x - w / 2.0, bottom + 24), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, 0.65 if d != today else 1.0))

	# 캔들
	for i in n:
		var c: Dictionary = candles[i]
		if c.is_empty():
			continue
		var x := left + step * (i + 0.5)
		var col := UP if c.c >= c.o else DOWN
		draw_line(Vector2(x, y_of.call(c.h)), Vector2(x, y_of.call(c.l)), col, 2.0)
		var y1: float = y_of.call(maxf(c.o, c.c))
		var y2: float = y_of.call(minf(c.o, c.c))
		draw_rect(Rect2(x - body_w / 2.0, y1, body_w, maxf(2.0, y2 - y1)), col)

	# 5일 평균선
	var pts := PackedVector2Array()
	for i in n:
		if first + i - 4 < 0:
			continue
		var sum := 0.0
		for j in 5:
			sum += GameState.market_close(item, first + i - j)
		pts.append(Vector2(left + step * (i + 0.5), y_of.call(sum / 5.0)))
	if pts.size() >= 2:
		draw_polyline(pts, MA_COLOR, 2.5, true)

	# 오늘 값: 점선 + 오른쪽 꼬리표
	var now: float = candles[n - 1].c
	var ny: float = y_of.call(now)
	var col_now := UP if candles[n - 1].c >= candles[n - 1].o else DOWN
	var x0 := left
	while x0 < right:
		draw_line(Vector2(x0, ny), Vector2(minf(x0 + 6, right), ny), Color(col_now, 0.7), 1.5)
		x0 += 12
	var tag := "%d" % int(round(now))
	draw_rect(Rect2(right + 2, ny - 13, 64, 26), col_now)
	draw_string(_font, Vector2(right + 8, ny + 7), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


func _date_text(d: int) -> String:
	## GameState.date_info 와 같은 셈
	var doy := d % 360
	var month := (GameData.START_MONTH - 1 + doy / GameData.DAYS_PER_MONTH) % 12 + 1
	return "%d/%d" % [month, doy % GameData.DAYS_PER_MONTH + 1]
