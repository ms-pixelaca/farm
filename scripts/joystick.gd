extends Control
## 화면 왼쪽 아래 가상 조이스틱. 동그란 판 안의 손잡이를 밀면 해달이 그쪽으로 걸어가요.
## 화면(밭)을 눌러서 걸어가기도 그대로 돼요. 조이스틱을 쥔 채로 다른 손가락으로 밭이나 버튼을 눌러도 돼요.
##
## 터치 처리 (처음 보는 사람용 설명):
## - 폰에서는 손가락마다 번호(index)가 있어요. 조이스틱을 누른 손가락 번호를 기억하고 그 손가락만 따라가요.
## - Godot 은 첫 번째 손가락(0번)을 마우스 클릭으로도 바꿔서 보내 줘요 (project.godot: emulate_mouse_from_touch).
##   조이스틱이 0번 손가락을 쥐고 있으면 그 가짜 마우스는 여기서 막아서, 밭이 눌린 걸로 착각하지 않게 해요.
## - 조이스틱을 쥔 채 다른 손가락으로 누르면 그 손가락은 마우스로 바뀌지 않아서, 여기서 마우스 클릭을 만들어 보내요.
## - 컴퓨터에서는 마우스로 끌어도 돼요.

const BASE_R := 78.0      # 바깥 판 반지름
const KNOB_R := 34.0      # 손잡이 반지름
const DEAD := 0.12        # 이보다 조금 밀면 안 움직여요
const MOUSE := -2         # 마우스로 쥐고 있을 때의 손가락 번호

var player: Node = null
var locked := false       # 화면 안내 중: 보이기만 하고 누른 것은 안내 화면이 받아요 (아무 곳이나 눌러 다음)
var _finger := -1         # 조이스틱을 쥔 손가락 번호 (-1 = 안 쥠)
var _knob := Vector2.ZERO # 손잡이 위치 (가운데 기준)
var _glow := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # 터치는 _input 에서 직접 받아요
	custom_minimum_size = Vector2(BASE_R * 2 + 40, BASE_R * 2 + 40)
	size = custom_minimum_size


func _local(screen: Vector2) -> Vector2:
	## 화면 픽셀 위치 -> 조이스틱 안의 위치 (UI 를 키워도 맞게)
	return get_global_transform_with_canvas().affine_inverse() * screen


func _hit(screen: Vector2) -> bool:
	## 판보다 조금 넓게 눌러도 잡혀요
	return is_visible_in_tree() and _local(screen).distance_to(size * 0.5) <= BASE_R + 24.0


func _input(event: InputEvent) -> void:
	if locked:
		if _finger != -1:
			_release()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and _hit(event.position):
			_finger = event.index
			_move_knob(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == _finger:
			if not event.pressed:
				_release()
			get_viewport().set_input_as_handled()
		elif _finger >= 0 and event.index != 0:
			_forward_touch(event)
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			_move_knob(event.position)
			get_viewport().set_input_as_handled()
		elif _finger >= 0 and event.index != 0:
			_forward_drag(event)
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			# 0번 손가락이 만든 가짜 마우스: 조이스틱을 쥔 손가락이면 막아요
			if _finger == 0 or (event is InputEventMouseButton and event.pressed and _hit(event.position) and _finger != MOUSE):
				get_viewport().set_input_as_handled()
			return
		# 컴퓨터 마우스
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _finger == -1 and _hit(event.position):
				_finger = MOUSE
				_move_knob(event.position)
				get_viewport().set_input_as_handled()
			elif not event.pressed and _finger == MOUSE:
				_release()
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and _finger == MOUSE:
			_move_knob(event.position)
			get_viewport().set_input_as_handled()


func _forward_touch(ev: InputEventScreenTouch) -> void:
	## 조이스틱을 쥔 채 다른 손가락으로 누르고 뗀 것을 마우스 클릭으로 바꿔서 보내요
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = ev.pressed
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if ev.pressed else 0
	mb.position = ev.position
	mb.global_position = ev.position
	Input.parse_input_event(mb)


func _forward_drag(ev: InputEventScreenDrag) -> void:
	var mm := InputEventMouseMotion.new()
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = ev.position
	mm.global_position = ev.position
	mm.relative = ev.relative
	Input.parse_input_event(mm)


func _move_knob(screen: Vector2) -> void:
	_knob = (_local(screen) - size * 0.5).limit_length(BASE_R)
	var v := _knob / BASE_R
	if v.length() < DEAD:
		v = Vector2.ZERO
	if player != null:
		player.stick = v
	queue_redraw()


func _release() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	if player != null:
		player.stick = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _finger != -1:
		_release()  # 창이 열려서 숨으면 손을 뗀 걸로 쳐요


func _process(delta: float) -> void:
	var target := 1.0 if _finger != -1 else 0.0
	if absf(_glow - target) > 0.01:
		_glow = move_toward(_glow, target, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var a := 0.55 + 0.35 * _glow  # 쥐면 더 또렷하게
	# 바깥 판: 반투명 크림색 + 갈색 테두리 + 안쪽 고리
	draw_circle(c + Vector2(0, 5), BASE_R, Color(0.2, 0.12, 0.06, 0.18 * a))
	draw_circle(c, BASE_R, Color(1.0, 0.97, 0.88, 0.42 * a))
	draw_arc(c, BASE_R - 2, 0, TAU, 64, Color(0.48, 0.32, 0.2, 0.75 * a), 4.0, true)
	draw_arc(c, BASE_R * 0.62, 0, TAU, 48, Color(0.48, 0.32, 0.2, 0.22 * a), 2.0, true)
	# 방향 표시 작은 세모 4개
	for i in 4:
		var dir := Vector2.RIGHT.rotated(i * PI * 0.5)
		var tip := c + dir * (BASE_R - 12)
		var side := dir.orthogonal() * 7.0
		var back := tip - dir * 10.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(0.48, 0.32, 0.2, 0.5 * a))
	# 손잡이: 진한 동그라미 + 가운데 금색 단추 (사진 속 조이스틱처럼)
	var k := c + _knob
	draw_circle(k + Vector2(0, 4), KNOB_R, Color(0.15, 0.09, 0.05, 0.3))
	draw_circle(k, KNOB_R, Color(0.36, 0.24, 0.16, 0.92))
	draw_arc(k, KNOB_R - 2, 0, TAU, 40, Color(1, 0.95, 0.85, 0.9), 3.0, true)
	draw_circle(k, KNOB_R * 0.36, Color("#ffc93c"))
	draw_circle(k + Vector2(-3, -3), KNOB_R * 0.14, Color(1, 1, 1, 0.7))
