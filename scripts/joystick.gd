extends Control
## 화면 왼쪽 아래 떠다니는(플로팅) 조이스틱. 이 구역 아무 데나 손가락을 대고 밀면 그 자리에 조이스틱이 나타나요.
## 안 쓸 때는 기본 자리에 흐릿한 동그라미만 보여요 (2026-12-10 사용자: 조이스틱이 커서 시야를 가려요).
## 구역 안을 톡 누르기만 하면(밀지 않으면) 밭을 누른 것처럼 그대로 전해 줘요.
##
## 터치 처리 (처음 보는 사람용 설명):
## - 폰에서는 손가락마다 번호(index)가 있어요. 조이스틱을 누른 손가락 번호를 기억하고 그 손가락만 따라가요.
## - Godot 은 첫 번째 손가락(0번)을 마우스 클릭으로도 바꿔서 보내 줘요 (project.godot: emulate_mouse_from_touch).
##   조이스틱이 0번 손가락을 쥐고 있으면 그 가짜 마우스는 여기서 막아서, 밭이 눌린 걸로 착각하지 않게 해요.
## - 조이스틱을 쥔 채 다른 손가락으로 누르면 그 손가락은 마우스로 바뀌지 않아서, 여기서 마우스 클릭을 만들어 보내요.
## - 컴퓨터에서는 마우스로 끌어도 돼요.

const BASE_R := 70.0      # 바깥 판 반지름
const KNOB_R := 30.0      # 손잡이 반지름
const DEAD := 0.12        # 이보다 조금 밀면 안 움직여요
const MOUSE := -2         # 마우스로 쥐고 있을 때의 손가락 번호
const START := 14.0       # 이만큼 밀어야 조이스틱이 나타나요 (덜 밀고 떼면 톡 누른 것)
const IDLE_A := 0.35      # 안 쓸 때 흐릿하게
const SENT := 77          # 여기서 만들어 보낸 마우스 이벤트 표시 (다시 잡지 않게)

var player: Node = null
var locked := false       # 화면 안내 중: 보이기만 하고 누른 것은 안내 화면이 받아요 (아무 곳이나 눌러 다음)
var rest := Vector2.ZERO  # 안 쓸 때 동그라미가 있는 자리 (구역 안 위치). hud 가 정해요
var _finger := -1         # 조이스틱을 쥔 손가락 번호 (-1 = 안 쥠)
var _pending := false     # 눌렀지만 아직 안 밀었어요 (톡 누르기일 수도)
var _press := Vector2.ZERO   # 누른 화면 위치
var _center := Vector2.ZERO  # 조이스틱 가운데 (구역 안 위치)
var _knob := Vector2.ZERO # 손잡이 위치 (가운데 기준)
var _glow := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # 터치는 _input 에서 직접 받아요
	custom_minimum_size = Vector2(BASE_R * 2 + 40, BASE_R * 2 + 40)
	size = custom_minimum_size
	rest = size * 0.5
	_center = rest


func _local(screen: Vector2) -> Vector2:
	## 화면 픽셀 위치 -> 구역 안의 위치 (UI 를 키워도 맞게)
	return get_global_transform_with_canvas().affine_inverse() * screen


func _hit(screen: Vector2) -> bool:
	## 구역 안이거나, 흐릿한 동그라미 위
	if not is_visible_in_tree():
		return false
	var l := _local(screen)
	return Rect2(Vector2.ZERO, size).has_point(l) or l.distance_to(rest) <= BASE_R + 24.0


func _input(event: InputEvent) -> void:
	if locked:
		if _finger != -1:
			_release()
		return
	if event.device == SENT:
		return  # 톡 누르기를 밭으로 넘겨준 것
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and _hit(event.position):
			_grab(event.index, event.position)
			get_viewport().set_input_as_handled()
		elif event.index == _finger:
			if not event.pressed:
				_let_go(event.position)
			get_viewport().set_input_as_handled()
		elif _finger >= 0 and event.index != 0:
			_forward_touch(event)
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			_drag(event.position)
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
				_grab(MOUSE, event.position)
				get_viewport().set_input_as_handled()
			elif not event.pressed and _finger == MOUSE:
				_let_go(event.position)
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and _finger == MOUSE:
			_drag(event.position)
			get_viewport().set_input_as_handled()


func _grab(finger: int, screen: Vector2) -> void:
	_finger = finger
	_press = screen
	var l := _local(screen)
	if l.distance_to(rest) <= BASE_R:
		# 흐릿한 동그라미 위를 누르면 원래 조이스틱처럼 바로 써요
		_pending = false
		_center = rest
		_move_knob(screen)
	else:
		_pending = true  # 밀면 이 자리에 조이스틱이 나타나요


func _drag(screen: Vector2) -> void:
	if _pending:
		if screen.distance_to(_press) < START * get_global_transform_with_canvas().get_scale().x:
			return
		_pending = false
		_center = _local(_press)
	_move_knob(screen)


func _let_go(screen: Vector2) -> void:
	var tap := _pending
	_release()
	if tap:
		_send_tap(screen)


func _send_tap(screen: Vector2) -> void:
	## 밀지 않고 뗐어요: 그 자리를 마우스로 톡 누른 것으로 보내요 (밭 누르기, 걸어가기)
	for down in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.device = SENT
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		mb.position = _press
		mb.global_position = _press
		get_viewport().push_input(mb, true)  # 받은 위치 그대로 (화면 크기 맞춤을 두 번 하지 않게)


func _forward_touch(ev: InputEventScreenTouch) -> void:
	## 조이스틱을 쥔 채 다른 손가락으로 누르고 뗀 것을 마우스 클릭으로 바꿔서 보내요
	var mb := InputEventMouseButton.new()
	mb.device = SENT
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = ev.pressed
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if ev.pressed else 0
	mb.position = ev.position
	mb.global_position = ev.position
	get_viewport().push_input(mb, true)  # 받은 위치 그대로 (화면 크기 맞춤을 두 번 하지 않게)


func _forward_drag(ev: InputEventScreenDrag) -> void:
	var mm := InputEventMouseMotion.new()
	mm.device = SENT
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = ev.position
	mm.global_position = ev.position
	mm.relative = ev.relative
	get_viewport().push_input(mm, true)  # 받은 위치 그대로 (화면 크기 맞춤을 두 번 하지 않게)


func _move_knob(screen: Vector2) -> void:
	_knob = (_local(screen) - _center).limit_length(BASE_R)
	var v := _knob / BASE_R
	if v.length() < DEAD:
		v = Vector2.ZERO
	if player != null:
		player.stick = v
	queue_redraw()


func _release() -> void:
	_finger = -1
	_pending = false
	_knob = Vector2.ZERO
	_center = rest
	if player != null:
		player.stick = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _finger != -1:
		_release()  # 창이 열려서 숨으면 손을 뗀 걸로 쳐요


func _process(delta: float) -> void:
	var target := 1.0 if _finger != -1 and not _pending else 0.0
	if absf(_glow - target) > 0.01:
		_glow = move_toward(_glow, target, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	var c := _center
	var a := IDLE_A + (0.9 - IDLE_A) * _glow  # 안 쓸 땐 흐릿, 쥐면 또렷하게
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
	var ka := 0.4 + 0.6 * _glow
	draw_circle(k + Vector2(0, 4), KNOB_R, Color(0.15, 0.09, 0.05, 0.3 * ka))
	draw_circle(k, KNOB_R, Color(0.36, 0.24, 0.16, 0.92 * ka))
	draw_arc(k, KNOB_R - 2, 0, TAU, 40, Color(1, 0.95, 0.85, 0.9 * ka), 3.0, true)
	draw_circle(k, KNOB_R * 0.36, Color(1.0, 0.79, 0.24, ka))
	draw_circle(k + Vector2(-3, -3), KNOB_R * 0.14, Color(1, 1, 1, 0.7 * ka))
