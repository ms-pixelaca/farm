extends Node2D
## 쿼터뷰 농장을 그리고, 화면을 터치(클릭)한 칸을 해달에게 알려 주는 스크립트예요.
## 바닥을 먼저 깔고, 그 위에 물건(작물, 장애물, 나무, 집, 해달)을 "화면 아래쪽에 있을수록 앞에" 순서로 그려요.

const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")

var _brush_miss_ms := -10000  # 도구 쓰는 중 잘못 누름 알림을 너무 자주 띄우지 않게
var cursor_tile := Vector2i(-1, -1)
var menu_tile := Vector2i(-1, -1)   # 선택지/상태 창이 열린 칸 (hud.gd 가 정해요)
var _tex := {}
var _time := 0.0
var _animal_call_wait := 5.0  # 닭장·축사 근처에 있으면 가끔 꼬꼬댁, 음메
var _season := "spring"  # 지금 계절 (매 프레임 GameState 에서 읽어요)
var _outer_decor := {}  # 농장 바깥 칸 -> "tree" / "bush" / "weed" / "rock" / "stump"

const OUTER := 8
const SWAY := {"weed_small": 0.09, "weed_flower": 0.09, "weed": 0.09, "bush": 0.04, "round_tree": 0.025, "pine": 0.02, "tree": 0.025,
		"deco_flowers": 0.05, "deco_cherry": 0.025}  # 바람에 흔들리는 정도 (기울기)  # 농장 바깥으로 몇 칸까지 풍경을 그릴지

var _fert_tex: Texture2D = preload("res://assets/art/item_fertilizer.png")
var _fx := []    # 효과: {"kind", "pos", "t", "text"}
var _font: Font = preload("res://assets/fonts/Jua-Regular.ttf")
var _move_icon: Texture2D = preload("res://assets/art/icon_move.png")  # 꾸미기 모드 표시

@onready var player = get_node("../Player")
@onready var turtle = get_node("../Turtle")
@onready var ox = get_node("../Ox")
@onready var animals = get_node("../Animals")


func _ready() -> void:
	for name in ["tile_grass", "tile_grass2", "tile_soil", "tile_soil_wet", "tile_soil_hard", "tile_path", "tile_water",
			"house", "kitchen", "market", "pine", "round_tree", "bush", "weed_small", "weed_flower", "stump", "rock", "rock_big", "bubble", "drop", "icon_bug",
			"crop_turnip", "crop_potato", "crop_pumpkin", "item_turnip", "item_potato", "item_pumpkin",
			"otter_idle_front", "otter_idle_back", "otter_walk_front", "otter_walk_side", "otter_walk_back", "otter_hoe_front", "otter_water_front", "otter_plant_front", "turtle_idle", "turtle_walk", "turtle_talk", "ox_idle", "coop", "barn", "lab", "chicken_idle", "cow_idle", "chicken_walk", "cow_walk", "ox_walk", "ox_plow", "otter_cook_front", "otter_fish_front", "item_egg", "item_milk", "icon_seed", "raccoon_idle", "chef_idle", "chef_talk", "beaver_idle", "squirrel_idle", "beaver_talk", "squirrel_talk"]:
		_tex[name] = load("res://assets/art/%s.png" % name)
	for id in GameData.all_decos():
		_tex[id] = load("res://assets/art/%s.png" % id)
	# 품종 그림이 따로 있으면 (예: chicken_golden_idle.png) 그 그림을 써요. 없으면 기본 그림에 색을 입혀요
	for kind in GameData.ANIMAL_BREEDS:
		for br in GameData.ANIMAL_BREEDS[kind]:
			for pose in ["_idle", "_walk"]:
				var path := "res://assets/art/%s_%s%s.png" % [kind, br, pose]
				if br != "basic" and ResourceLoader.exists(path):
					_tex[kind + "_" + br + pose] = load(path)
	for opt in ["tractor", "otter_cheer_front", "otter_swim", "waterfall"]:  # 아직 그림이 없으면 임시 그림으로 그려요
		if ResourceLoader.exists("res://assets/art/%s.png" % opt):
			_tex[opt] = load("res://assets/art/%s.png" % opt)
	for ob in GameData.OX_BREEDS:
		for pose in ["_idle", "_walk", "_plow"]:
			var path := "res://assets/art/ox_%s%s.png" % [ob, pose]
			if ob != "basic" and ResourceLoader.exists(path):
				_tex["ox_" + ob + pose] = load(path)
	for id in GameData.CROP_ORDER:
		_tex["crop_" + id] = load("res://assets/art/crop_%s.png" % id)
		_tex["item_" + id] = load("res://assets/art/item_%s.png" % id)
	_make_outer_decor()
	_make_waterfall_flow()
	GameState.tile_event.connect(_on_tile_event)
	GameState.item_gained.connect(_on_item_gained)


func _on_tile_event(tile: Vector2i, kind: String, text: String) -> void:
	var pos := Iso.tile_center(tile)
	var t = GameState.get_tile(tile)
	if t != null and GameData.is_bld(t.ground):
		pos = Iso.to_screen(GameState.building_center(t.ground))  # 2x2 건물은 한가운데에서
	var f := {"kind": kind, "pos": pos, "t": 0.0, "text": text, "seed": randi()}
	if kind == "fert" and t != null:
		f.n0 = GameState.fert_from  # 영양분 막대가 여기서부터
		f.n1 = int(t.nutrient)      # 여기까지 차올라요
		f.life = 1.8
	_fx.append(f)


const GRADE_LIFE := 1.8  # 수확 등급 뱃지가 떠 있는 시간
const POP_TIME := 0.42   # 수확한 작물이 땅에서 튀어 오르는 시간 (그다음 hud.gd 가 가방으로 날려 보내요)


func _on_item_gained(tile: Vector2i, item: String, _count: int) -> void:
	var t = GameState.get_tile(tile)
	if t == null or t.ground != "soil":
		return
	var tex: Texture2D = load("res://assets/art/item_%s.png" % item)
	if tex != null:
		# 등급(상/중/하) 뱃지도 같이 띄워요. harvest() 가 item_gained 직전에 last_harvest_grade 를 정해 둬요
		_fx.append({"kind": "pop", "pos": Iso.tile_center(tile), "t": 0.0, "text": "", "seed": randi(), "tex": tex, "grade": GameState.last_harvest_grade, "life": GRADE_LIFE})


func _make_outer_decor() -> void:
	# 농장 바깥 숲과 들판: 가까울수록 나무가 빽빽하고, 멀어질수록 듬성듬성
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in range(-OUTER, GameState.MAP_H + OUTER):
		for x in range(-OUTER, GameState.MAP_W + OUTER):
			var p := Vector2i(x, y)
			if GameState.tiles.has(p) or y >= GameState.SEA_ROW:
				continue  # 바다 쪽 바깥은 나무 없이 바다
			var dist := maxi(maxi(-x, x - GameState.MAP_W + 1), maxi(-y, y - GameState.MAP_H + 1))
			var r := rng.randf()
			var tree_chance := 0.75 if dist <= 2 else 0.4
			if r < tree_chance:
				var k := rng.randf()
				_outer_decor[p] = "pine" if k < 0.55 else ("round_tree" if k < 0.85 else "bush")
			elif r < tree_chance + 0.12:
				_outer_decor[p] = ["weed_small", "weed_flower", "rock", "rock_big", "stump", "bush"][rng.randi() % 6]


func _animal_calls(delta: float) -> void:
	## 해달이 가까이 가면 동물들이 가끔 울어요. 가까울수록 크게 (배경 음악에는 동물 소리를 안 넣어요)
	_animal_call_wait -= delta
	if _animal_call_wait > 0.0:
		return
	_animal_call_wait = randf_range(5.0, 12.0)
	var near := []
	for i in mini(animals.walkers.size(), GameState.animals.size()):
		if not GameState.animals[i].get("out", true):
			continue
		var d: float = animals.screen_pos(i).distance_to(player.position)
		if d < 700.0:
			near.append([i, d])
	if near.is_empty():
		return
	var pick: Array = near.pick_random()
	var vol: float = lerpf(-8.0, -22.0, pick[1] / 700.0)
	Sfx.play(animals.walkers[pick[0]].kind, vol)


func _process(delta: float) -> void:
	_time += delta
	_season = GameState.current_season()
	_animal_calls(delta)
	for f in _fx:
		f.t += delta
	_fx = _fx.filter(func(f): return f.t < f.get("life", 1.2))
	if GameState.placing_building != "" and GameState.placing_at.x < 0:
		# 상점에서 건물을 고르면 바로 화면 가운데(가까운 빈 풀밭)에 미리보기를 띄워요
		var mid := Iso.to_grid(_world(get_viewport().get_visible_rect().size * 0.5))
		var near := Iso.tile_of(mid - Vector2(0.5, 0.5))
		var spot := GameState.building_spot(GameState.placing_building, near)
		GameState.placing_at = spot if spot.x >= 0 else near
	queue_redraw()


# ---------- 누르기와 끌기 ----------
# 손가락을 떼는 순간에 "탭"인지 "끌기"인지 정해요. 조금이라도(DRAG_START 이상) 움직이면 끌기예요.
# 끌기: 땅을 끌면 해달이 손가락을 따라 걸어가요.
#       꾸미기에서 건물/장식을 끌면 반투명하게 따라오고, 놓을 수 없는 곳이면 빨갛게 보여요. 떼면 거기에 놓아요.
#       가방에서 꺼낸 장식/밭을 놓는 중에 끌면 미리 보기를 보면서 떼는 곳에 놓아요.
const DRAG_START := 18.0
var _press := false          # 지도를 누르고 있는지
var _press_pos := Vector2.ZERO   # 누른 화면 위치
var _dragging := false
var drag_obj := ""           # 끄는 물건: 건물 이름, 장식 id, "field" ("" = 해달 걷기)
var _drag_from := Vector2i(-1, -1)  # 옮기는 장식이 원래 있던 칸
var _drag_off := Vector2i.ZERO      # 건물을 끌 때: 누른 칸 - 건물 맨 위 칸 (잡은 자리 그대로 따라와요)

# 건물 그림 크기 (그림 원본 대비). 2x2칸(가로 256px) 안에 알맞게 들어가도록 건물마다 맞춰요
const BUILDING_SCALE := {"kitchen": 0.85, "market": 0.85, "coop": 0.95, "barn": 0.72, "lab": 0.85}
var drag_tile := Vector2i(-1, -1)   # 지금 손가락 아래 칸
var drag_ok := false
var _last_brush := Vector2.ZERO  # 쭉 끌기: 지난번 손가락 위치 (월드)
var _ghost_grab := Vector2.ZERO  # 지을 건물 미리보기를 잡은 곳 (건물 가운데에서 떨어진 격자 거리)


func _unhandled_input(event: InputEvent) -> void:
	# 터치는 마우스 클릭으로 자동 변환돼요 (project.godot: emulate_mouse_from_touch)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if player.pinching():
			return
		_press = true
		_dragging = false
		_press_pos = event.position
		drag_obj = ""
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _press:
		return
	if player.pinching():
		_cancel_drag()
		return
	if event is InputEventMouseMotion:
		if not _dragging and event.position.distance_to(_press_pos) > DRAG_START:
			_start_drag()
		if _dragging:
			_update_drag(_world(event.position))
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press = false
		if _dragging:
			_update_drag(_world(event.position))
			_end_drag()
		else:
			_tap(_world(_press_pos))


func _world(screen: Vector2) -> Vector2:
	## 화면 위치 -> 월드 위치 (카메라 반영)
	return get_viewport().get_canvas_transform().affine_inverse() * screen


func _cancel_drag() -> void:
	_press = false
	_dragging = false
	drag_obj = ""
	player.drag_goal = Vector2.INF


const PAINT_OBJS := ["brush", "harvest", "weed", "water", "path", "field_paint"]  # 쭉 끌면 지나가는 칸마다 하는 것들


func _start_drag() -> void:
	_dragging = true
	drag_obj = ""
	# 누른 곳(처음 위치)의 칸
	var t0 := Iso.tile_of(Iso.to_grid(_world(_press_pos)))
	var bt := _bubble_tile(_world(_press_pos))
	if bt.x > -999:
		t0 = bt  # 말풍선에서 끌기 시작해도 쭉 수확
	var tt = GameState.get_tile(t0)
	if GameState.edit_mode and GameState.path_mode != "":
		drag_obj = "path"  # 꾸미기: 쭉 끌어서 길을 깔거나 없애요
	elif GameState.brush != "" and not GameState.edit_mode:
		drag_obj = "brush"
	elif (GameState.has_weed(tt) or GameState.is_thirsty(tt)) and not GameState.edit_mode \
			and GameState.placing_deco == "" and not GameState.placing_field and GameState.placing_building == "":
		drag_obj = "weed" if GameState.has_weed(tt) else "water"  # 잡초·목마른 작물에서 끌기 시작하면 지나가는 칸마다 쭉
	elif tt != null and tt.ground == "soil" and tt.crop != "" and GameState.is_ready(tt) and not GameState.edit_mode \
			and GameState.placing_deco == "" and not GameState.placing_field and GameState.placing_building == "":
		drag_obj = "harvest"  # 다 자란 작물에서 끌기 시작하면 지나가는 다 자란 작물을 모두 수확
	elif GameState.placing_building != "":
		drag_obj = GameState.placing_building  # 상점에서 산 건물: 미리보기를 끌어서 자리를 골라요 (짓기는 '여기에 짓기')
		var a := GameState.placing_at
		var g0 := Iso.to_grid(_world(_press_pos))
		_ghost_grab = Vector2.ZERO
		if a.x >= 0 and t0 in GameState.building_cells(a):
			_ghost_grab = g0 - (Vector2(a) + Vector2(1, 1))  # 잡은 자리 그대로 따라와요
	elif GameState.placing_deco != "":
		drag_obj = GameState.placing_deco
	elif GameState.placing_field:
		drag_obj = "field_paint"  # 밭 놓는 중: 쭉 끌면 지나가는 풀밭마다 밭을 깔아요
	elif GameState.edit_mode and tt != null:
		if GameData.is_bld(tt.ground):
			drag_obj = tt.ground
			_drag_off = t0 - GameState.building_tile(tt.ground)
			GameState.moving_building = tt.ground
			GameState.moving_deco = Vector2i(-1, -1)
		elif GameState.is_deco(tt):
			drag_obj = tt.obstacle
			_drag_from = t0
			GameState.moving_deco = t0
			GameState.moving_building = ""
	if drag_obj != "":
		Sfx.play("click")
	_last_brush = _world(_press_pos)
	if drag_obj in PAINT_OBJS:
		_brush_at(_last_brush)


func _brush_action() -> String:
	return GameState.brush if drag_obj == "brush" else drag_obj  # harvest, weed, water


func _brush_at(world: Vector2) -> void:
	var t := Iso.tile_of(Iso.to_grid(world))
	if drag_obj == "path":
		GameState.paint_path(t)
		return
	if drag_obj == "field_paint":
		if GameState.placing_field and GameState.can_place_field(t):
			GameState.place_field(t)
			Sfx.play("place", -6.0)
		return
	if drag_obj in ["harvest", "weed", "water"]:
		var bt := _bubble_tile(world)
		if bt.x > -999:
			t = bt  # 말풍선 위를 지나가도 수확
	if GameState.brush_ok(t, _brush_action()):
		player.queue_act(t, _brush_action())


func _update_drag(mouse: Vector2) -> void:
	if drag_obj in PAINT_OBJS:
		# 손가락이 빨리 지나가도 칸을 놓치지 않게 촘촘히 확인해요
		var steps := int(ceil(_last_brush.distance_to(mouse) / 16.0))
		for i in range(1, steps + 1):
			_brush_at(_last_brush.lerp(mouse, float(i) / steps))
		_last_brush = mouse
		return
	if drag_obj == "":
		player.drag_goal = Iso.to_grid(mouse)
		return
	drag_tile = Iso.tile_of(Iso.to_grid(mouse))
	if GameState.placing_building != "":
		# 건물 가운데가 손가락 아래로 따라와요
		drag_tile = Iso.tile_of(Iso.to_grid(mouse) - _ghost_grab - Vector2(0.5, 0.5))
		GameState.placing_at = drag_tile
	elif GameData.is_bld(drag_obj):
		drag_tile -= _drag_off
	if drag_obj == "field":
		drag_ok = GameState.can_place_field(drag_tile)
	elif GameData.is_bld(drag_obj):
		drag_ok = drag_tile == GameState.building_tile(drag_obj) or GameState.can_place_building(drag_tile, drag_obj)
	else:
		drag_ok = drag_tile == _drag_from or (GameState.can_place_field(drag_tile) and not drag_tile in GameState.keep_clear_tiles())


func _end_drag() -> void:
	_dragging = false
	player.drag_goal = Vector2.INF
	var obj := drag_obj
	drag_obj = ""
	if obj == "" or obj in PAINT_OBJS:
		return
	if obj == "field":
		GameState.place_field(drag_tile)
	elif GameState.placing_building != "":
		pass  # 놓은 자리에 미리보기가 남아요. '여기에 짓기'를 눌러야 지어요
	elif GameState.placing_deco != "":
		GameState.place_deco(drag_tile)
	elif GameData.is_bld(obj):
		if drag_tile != GameState.building_tile(obj):
			GameState.move_building(obj, drag_tile)
	elif drag_tile != _drag_from:
		GameState.move_deco(_drag_from, drag_tile)


func _draw_drag_ghost() -> void:
	## 끄는 물건을 손가락 아래 칸에 반투명하게 그려요. 못 놓는 곳이면 빨갛게
	if GameState.placing_building != "" and GameState.placing_at.x >= 0:
		# 상점에서 산 건물: 끄는 동안이 아니어도 늘 미리보기가 보여요
		var kind := GameState.placing_building
		var keep := drag_obj
		drag_obj = kind
		_draw_ghost_at(GameState.placing_at, GameState.can_place_building(GameState.placing_at, kind))
		drag_obj = keep
		return
	if _dragging and drag_obj != "" and not drag_obj in PAINT_OBJS:
		_draw_ghost_at(drag_tile, drag_ok and GameState.get_tile(drag_tile) != null)


func _draw_ghost_at(p: Vector2i, ok: bool) -> void:
	var ground_col := Color(0.5, 1.0, 0.5, 0.45) if ok else Color(1.0, 0.25, 0.2, 0.5)
	if GameData.is_bld(drag_obj):
		# 건물은 2x2칸을 차지해요
		for q in GameState.building_cells(p):
			_draw_diamond(q, ground_col, true)
		var tex_b: Texture2D = _tex.get(drag_obj)
		if tex_b != null:
			_draw_building_tex(drag_obj, Iso.to_screen(Vector2(p) + Vector2(1, 1)), Color(1, 1, 1, 0.6) if ok else Color(1.0, 0.35, 0.3, 0.6))
		return
	_draw_diamond(p, ground_col, true)
	var c := Iso.tile_center(p)
	var col := Color(1, 1, 1, 0.6) if ok else Color(1.0, 0.35, 0.3, 0.6)
	if drag_obj == "field":
		return
	var tex: Texture2D = _tex.get(drag_obj)
	if tex == null:
		return
	var size := tex.get_size() * 0.5
	draw_texture_rect(tex, Rect2(c - Vector2(size.x * 0.5, size.y - 24), size), false, col)


func _npc_hit(mouse: Vector2, body: Vector2) -> bool:
	## 이웃을 눌렀나요? 몸통 가운데 작은 동그라미만 쳐요.
	## 밭 위를 눌렀으면 더 가운데를 눌러야 해요 (밭 누르기가 먼저)
	var t = GameState.get_tile(Iso.tile_of(Iso.to_grid(mouse)))
	var r := 28.0 if t != null and t.ground == "soil" else 44.0
	return mouse.distance_to(body) < r


func _tap(mouse: Vector2) -> void:
	# 도구(씨 뿌리기, 물 주기...)를 고른 동안엔 이웃은 안 눌리고 밭만 눌려요
	var npc_ok := not GameState.placing_field and GameState.placing_deco == "" and GameState.placing_building == "" \
			and not GameState.edit_mode and GameState.brush == ""
	# 거북 할아버지를 누르면 다가가서 말을 걸어요
	if npc_ok and not GameState.tree_pushing() and _npc_hit(mouse, turtle.position + Vector2(0, -55)):
		get_viewport().set_input_as_handled()
		player.go_talk(turtle)
		return
	# 너구리 상인을 누르면 바로 사고파는 창
	if npc_ok and GameState.raccoon_here() and _npc_hit(mouse, Iso.tile_center(GameState.raccoon_tile()) + Vector2(0, -55)):
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		GameState.open_place.emit("raccoon")
		return
	# 비버 목수, 다람쥐 꼬마를 누르면 이야기
	if npc_ok and GameState.beaver_here() and _npc_hit(mouse, Iso.tile_center(GameState.beaver_tile()) + Vector2(0, -60)):
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		GameState.open_place.emit("beaver")
		return
	if npc_ok and GameState.squirrel_here() and _npc_hit(mouse, Iso.tile_center(GameState.squirrel_tile()) + Vector2(0, -50)):
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		GameState.open_place.emit("squirrel")
		return
	# 펠 셰프를 누르면 이야기
	if npc_ok and GameState.chef_here() and _npc_hit(mouse, Iso.tile_center(GameState.chef_tile()) + Vector2(0, -60)):
		get_viewport().set_input_as_handled()
		Sfx.play("click")
		GameState.open_place.emit("chef")
		return
	var tile := Iso.tile_of(Iso.to_grid(mouse))
	# 다 자란 작물 위 말풍선을 눌러도 그 밭을 수확해요
	var bt := _bubble_tile(mouse)
	if bt.x > -999 and not GameState.edit_mode and GameState.placing_deco == "" and not GameState.placing_field and GameState.placing_building == "":
		get_viewport().set_input_as_handled()
		if GameState.has_bug(GameState.get_tile(bt)):
			player.go_and_act(bt, "shoo")  # 벌레 말풍선: 걸어가서 쫓아요
			Sfx.play("click", -10.0)
			return
		if GameState.brush == "" and GameState.has_weed(GameState.get_tile(bt)):
			player.go_and_act(bt, "weed")  # 잡초 말풍선: 걸어가서 뽑아요
			Sfx.play("click", -10.0)
			return
		if GameState.brush == "" and GameState.is_thirsty(GameState.get_tile(bt)):
			player.go_and_act(bt, "water")  # 목마른 작물 말풍선: 걸어가서 물을 줘요
			Sfx.play("click", -10.0)
			return
		if GameState.brush == "":
			player.go_and_act(bt, "harvest")
			Sfx.play("click", -10.0)
			return
		tile = bt
	if GameState.get_tile(tile) == null:
		return
	get_viewport().set_input_as_handled()
	if GameState.brush != "" and not GameState.edit_mode:
		if GameState.brush_ok(tile, GameState.brush):
			player.queue_act(tile, GameState.brush)  # 한 번에 여러 칸: 누른 칸을 줄에 넣어요
			Sfx.play("click", -10.0)
			return
		# 할 수 없는 칸(풀밭, 길, 다른 밭)을 잘못 눌러도 심기는 그대로 이어져요. 끝내기는 '다 했어요'로만
		Sfx.play("nope", -8.0)
		var now := Time.get_ticks_msec()
		if now - _brush_miss_ms > 2500:
			_brush_miss_ms = now
			GameState.message.emit("여기는 안 돼요. 그만하려면 '다 했어요'를 눌러요")
		return
	if GameState.edit_mode and GameState.path_mode != "":
		if not GameState.paint_path(tile):
			Sfx.play("nope")
		return
	if GameState.edit_mode:
		# 꾸미기: 건물이나 장식을 누르면 고르고, 고른 상태에서 풀밭을 누르면 옮겨요
		var g: String = GameState.tiles[tile].ground
		if GameData.is_bld(g):
			GameState.moving_building = g
			GameState.moving_deco = Vector2i(-1, -1)
			Sfx.play("click")
		elif GameState.is_deco(GameState.tiles[tile]):
			GameState.moving_deco = tile
			GameState.moving_building = ""
			Sfx.play("click")
		elif GameState.moving_building != "":
			GameState.move_building(GameState.moving_building, tile)
		elif GameState.moving_deco.x >= 0:
			GameState.move_deco(GameState.moving_deco, tile)
		return
	if GameState.placing_building != "":
		# 상점에서 산 건물: 미리보기를 누르면 그 자리에 짓고, 다른 곳을 누르면 미리보기가 그리로 옮겨 가요
		var a := GameState.placing_at
		if a.x >= 0 and tile in GameState.building_cells(a):
			GameState.place_building(a, true)
		else:
			GameState.placing_at = Iso.tile_of(Iso.to_grid(mouse) - Vector2(0.5, 0.5))
			Sfx.play("click", -8.0)
		return
	if GameState.placing_deco != "":
		GameState.place_deco(tile)  # 장식 놓는 중: 누른 풀밭에 바로 놓아요
		return
	# 닭, 젖소를 누르면 그 동물 창을 열어요 (이름, 성격, 성별)
	for i in range(mini(animals.walkers.size(), GameState.animals.size()) - 1, -1, -1):
		if not GameState.animals[i].get("out", true):
			continue
		if mouse.distance_to(animals.screen_pos(i) + Vector2(0, -30)) < 44.0:
			Sfx.play(animals.walkers[i].kind, -6.0)
			GameState.open_animal.emit(int(GameState.animals[i].id))
			return
	if GameState.placing_field:
		GameState.place_field(tile)  # 밭 놓는 중: 누른 풀밭에 바로 놓아요
	elif GameState.needs_menu(tile) or GameState.tree_pushable(tile):
		GameState.open_tile_menu.emit(tile)  # 빈 밭/자라는 작물: 선택지나 상태 창
	else:
		player.go_and_act(tile)


const BUBBLE_UP := 85.0     # 작물 말풍선 가운데가 칸 가운데에서 위로 떨어진 거리
const BUBBLE_R := 44.0      # 말풍선을 누른 걸로 치는 반지름


func _bubble_tile(world: Vector2) -> Vector2i:
	## 누른 곳에 다 자란 작물 말풍선이 있으면 그 밭 칸. 없으면 (-1000, -1000)
	var best := Vector2i(-1000, -1000)
	var best_d := BUBBLE_R
	var g := Iso.tile_of(Iso.to_grid(world + Vector2(0, BUBBLE_UP)))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var p := g + Vector2i(dx, dy)
			var t = GameState.get_tile(p)
			if t == null or t.ground != "soil" or t.crop == "" or not (GameState.is_ready(t) or GameState.has_bug(t) \
					or GameState.has_weed(t) or GameState.is_thirsty(t)):
				continue
			var d := world.distance_to(Iso.tile_center(p) - Vector2(0, BUBBLE_UP))
			if d < best_d:
				best_d = d
				best = p
	return best


func _visible_rect() -> Rect2:
	## 지금 화면에 보이는 영역 (월드 좌표). 큰 나무가 잘리지 않게 넉넉하게 키워요
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var vr := get_viewport().get_visible_rect()
	return Rect2(inv * vr.position, Vector2.ZERO).expand(inv * vr.end).grow(260.0)


func _on_screen(p: Vector2i, view: Rect2) -> bool:
	return view.has_point(Iso.tile_center(p))


func _draw() -> void:
	# 폰에서 가볍게: 화면에 보이는 칸만 그려요
	var view := _visible_rect()
	# 1) 바닥: 뒤(위쪽)부터 앞(아래쪽) 순서로. 농장 바깥 OUTER 칸까지 들판을 깔아요.
	for y in range(-OUTER, GameState.MAP_H + OUTER):
		for x in range(-OUTER, GameState.MAP_W + OUTER):
			var p := Vector2i(x, y)
			if not _on_screen(p, view):
				continue
			if GameState.tiles.has(p):
				_draw_ground(p)
			elif y >= GameState.SEA_ROW:
				_draw_water_face(p, "deep_sea", true)  # 지도 밖으로 이어지는 바다
			else:
				_draw_grass(_tex.tile_grass, p)

	# 2) 선택한 칸 테두리. 밭을 놓는 중이면 놓을 수 있는 풀밭을 초록색으로 보여 줘요
	if GameState.edit_mode:
		# 꾸미기 모드: 바닥에 격자선, 옮길 수 있는 건물/장식 바닥은 반짝이는 주황 테두리
		var glow := 0.55 + 0.35 * sin(_time * 5.0)
		for p in GameState.tiles:
			var g0: String = GameState.tiles[p].ground
			if g0 != "forest" and g0 != "locked" and _on_screen(p, view):
				_draw_diamond(p, Color(1, 1, 1, 0.45), false, 2.0)
		for p in GameState.tiles:
			var gg: String = GameState.tiles[p].ground
			if GameData.is_bld(gg):
				var on: bool = gg == GameState.moving_building
				_draw_diamond(p, Color(1, 0.85, 0.3, 0.5 + 0.3 * sin(_time * 6.0)) if on else Color(1, 1, 1, 0.3), true)
				_draw_diamond(p, Color(1.0, 0.6, 0.15, glow), false, 4.0)
			elif GameState.is_deco(GameState.tiles[p]):
				var on2: bool = p == GameState.moving_deco
				_draw_diamond(p, Color(1, 0.85, 0.3, 0.5 + 0.3 * sin(_time * 6.0)) if on2 else Color(1, 1, 1, 0.25), true)
				_draw_diamond(p, Color(1.0, 0.6, 0.15, glow), false, 4.0)
			elif GameState.path_mode != "" and GameState.path_ok(p) and _on_screen(p, view):
				# 길 깔기/없애기: 할 수 있는 칸을 살짝 밝게 (없애기는 붉게)
				var pc := Color(1, 1, 0.85, 0.2) if GameState.path_mode == "lay" else Color(1, 0.4, 0.3, 0.38)
				pc.a += 0.08 * sin(_time * 4.0)
				_draw_diamond(p, pc, true)
			elif GameState.moving_building != "" and GameState.can_place_building(p, GameState.moving_building) and Iso.tile_center(p).distance_to(player.position) < 1100.0:
				_draw_diamond(p, Color(1, 1, 0.85, 0.15), true)
			elif GameState.moving_deco.x >= 0 and GameState.can_place_field(p) and Iso.tile_center(p).distance_to(player.position) < 1100.0:
				_draw_diamond(p, Color(1, 1, 0.85, 0.15), true)
	if GameState.seed_preview != "" and not GameState.edit_mode:
		# 씨앗을 고르는 중: 뿌릴 수 있는 밭을 초록 테두리로 반짝반짝
		var sg := 0.55 + 0.35 * sin(_time * 5.0)
		for p in GameState.tiles:
			if _on_screen(p, view) and GameState.brush_ok(p, "plant:" + GameState.seed_preview):
				_draw_diamond(p, Color(0.6, 1.0, 0.4, 0.3 + 0.1 * sin(_time * 4.0)), true)
				_draw_diamond(p, Color(0.7, 1.0, 0.35, sg), false, 7.0)
	elif GameState.brush != "" and not GameState.edit_mode:
		# 한 번에 여러 칸: 할 수 있는 칸은 살짝 밝게, 줄 선 칸은 노란 테두리
		for p in GameState.tiles:
			if GameState.tiles[p].ground == "soil" and _on_screen(p, view):
				if player.queued(p):
					_draw_diamond(p, Color(1, 0.85, 0.3, 0.45), true)
				elif GameState.brush_ok(p, GameState.brush):
					_draw_diamond(p, Color(1, 1, 0.85, 0.18 + 0.08 * sin(_time * 4.0)), true)
	elif not player.queue.is_empty():
		for q in player.queue:
			_draw_diamond(q[0], Color(1, 0.85, 0.3, 0.45), true)
	if GameState.placing_building != "":
		# 건물을 지을 수 있는 2x2 자리는 살짝 밝게, 추천 자리는 반짝반짝
		for p in GameState.tiles:
			if _on_screen(p, view) and GameState.can_place_building(p):
				_draw_diamond(p, Color(1, 1, 0.85, 0.14), true)
	if GameState.placing_field or GameState.placing_deco != "":
		for p in GameState.tiles:
			if GameState.can_place_field(p) and Iso.tile_center(p).distance_to(player.position) < 900.0:
				_draw_diamond(p, Color(1, 1, 0.85, 0.22 + 0.1 * sin(_time * 4.0)), true)
	var sel := menu_tile if GameState.get_tile(menu_tile) != null else cursor_tile
	if GameState.get_tile(sel) != null:
		_draw_diamond(sel, Color(1, 1, 0.75, 0.6 + 0.3 * sin(_time * 6.0)), false)

	# 3) 물건들: 화면 y 가 작은 것(뒤)부터
	var items := []
	for p in GameState.tiles:
		var t: Dictionary = GameState.tiles[p]
		if GameData.is_bld(t.ground):
			# 2x2 건물은 맨 위 칸에서 한 번만, 한가운데 기준으로 앞뒤를 정해요
			if p == GameState.building_tile(t.ground) and _on_screen(p + Vector2i(1, 1), view):
				items.append([Iso.to_screen(GameState.building_center(t.ground)).y + 16.0, p])
		elif p == GameState.WATERFALL_TILE:
			if _on_screen(p, view):
				items.append([Iso.tile_center(p).y + 20.0, p])  # 폭포는 바로 앞 개울 칸 기준
		elif t.crop != "" and int(t.get("giant", 0)) > 0:
			# 거대 작물: 네 칸 중 맨 위 칸에서 한 번만, 네 칸 한가운데 기준으로 앞뒤를 정해요
			if int(t.giant) == 1 and _on_screen(p + Vector2i(1, 1), view):
				items.append([(Iso.tile_center(p).y + Iso.tile_center(p + Vector2i(1, 1)).y) * 0.5 + 1.0, p])
		elif (t.obstacle != "" or t.crop != "" or t.ground == "forest") and _on_screen(p, view):
			items.append([Iso.tile_center(p).y, p])
	for p in _outer_decor:
		if _on_screen(p, view):
			items.append([Iso.tile_center(p).y, p])
	items.append([Iso.tile_center(GameState.HOUSE_RECT.get_center()).y + 1.0, "house"])
	items.append([player.position.y, "player"])
	if GameState.tree_pushing():
		items.append([Iso.tile_center(GameState.tree_push.tile).y + 40.0, "tractor"])  # 할아버지는 트랙터에 타고 있어요
	else:
		items.append([turtle.position.y, "turtle"])
	if GameState.raccoon_here():
		items.append([Iso.tile_center(GameState.raccoon_tile()).y, "raccoon"])
	if GameState.chef_here():
		items.append([Iso.tile_center(GameState.chef_tile()).y, "chef"])
	if GameState.beaver_here():
		items.append([Iso.tile_center(GameState.beaver_tile()).y, "beaver"])
	if GameState.squirrel_here():
		items.append([Iso.tile_center(GameState.squirrel_tile()).y, "squirrel"])
	if ox.visible:
		items.append([ox.position.y, "ox"])
	for i in animals.walkers.size():
		if i < GameState.animals.size() and not GameState.animals[i].get("out", true):
			continue  # 집 안에 있는 동물은 안 보여요
		items.append([animals.screen_pos(i).y, i])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		match it[1]:
			"house":
				var hc := Iso.to_screen(Vector2(GameState.HOUSE_RECT.position) + Vector2(GameState.HOUSE_RECT.size) * 0.5)
				draw_texture_rect(_tex.house, Rect2(hc - Vector2(192, 272), Vector2(384, 384)), false)
			"player":
				_draw_player()
			"turtle":
				_draw_turtle()
			"raccoon":
				_draw_raccoon()
			"chef":
				_draw_chef()
			"beaver", "squirrel":
				_draw_neighbor(it[1])
			"ox":
				_draw_ox()
			"tractor":
				_draw_tractor()
			_:
				if it[1] is int:
					_draw_animal(it[1])
				else:
					_draw_tile_object(it[1])

	# 4) 아직 열리지 않은 땅 위의 구름
	for p in GameState.tiles:
		if GameState.tiles[p].ground == "locked" and _on_screen(p, view):
			_draw_cloud(p)

	# 5) 처음 하는 사람 안내: 할 일을 가리키는 통통 튀는 화살표
	if GameState.intro_seen:
		var tt := GameState.tutorial_target()
		if tt.x < 0:
			tt = GameState.care_target()  # 1장: 목마르거나 잡초 난 밭
		if tt.x >= 0:
			_draw_guide_arrow(tt)

	# 5-2) 다 된 연구가 있는데 연구소가 화면 밖이면 화면 가장자리에 연구소 쪽 화살표
	_draw_lab_edge_arrow()

	# 6) 행동 효과와 떠오르는 글자
	for f in _fx:
		_draw_fx(f)

	# 7) 끌고 있는 물건 미리 보기 (맨 위에)
	_draw_drag_ghost()


func _draw_guide_arrow(p: Vector2i) -> void:
	var t: Dictionary = GameState.tiles[p]
	var high := 150.0 if t.crop != "" else 90.0
	var base := Iso.tile_center(p)
	if GameData.is_bld(t.ground):
		high = 210.0 * _bk(t.ground) * 0.5 + 60.0
		base = Iso.to_screen(GameState.building_center(t.ground))
	var c := base + Vector2(0, -high + sin(_time * 5.0) * 10.0)
	var pts := PackedVector2Array([c + Vector2(-16, -40), c + Vector2(16, -40), c + Vector2(16, -14),
			c + Vector2(30, -14), c + Vector2(0, 16), c + Vector2(-30, -14), c + Vector2(-16, -14)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.25))
	draw_polyline(outline, Color(0.29, 0.18, 0.13), 4.0, true)
	# 바닥에 반짝이는 테두리 (건물이면 2x2칸 모두)
	var cells: Array = GameState.building_cells(GameState.building_tile(t.ground)) if GameData.is_bld(t.ground) else [p]
	for q in cells:
		_draw_diamond(q, Color(1.0, 0.9, 0.3, 0.5 + 0.4 * sin(_time * 6.0)), false)


func _draw_lab_edge_arrow() -> void:
	if GameState.skill_scene_pending() == "" or not GameState.owl_met or not GameState.has_building("lab"):
		return
	var target := Iso.to_screen(GameState.building_center("lab")) + Vector2(0, -90)
	var xf := get_viewport().get_canvas_transform()
	var vr := get_viewport().get_visible_rect()
	var sp := xf * target  # 화면 좌표
	# 화면 위 글자판·오른쪽 버튼·아래 조이스틱을 피해 안쪽에 그려요 (1600x900 기준 → 화면 높이에 맞춰)
	var u := vr.size.y / 900.0
	var inner := Rect2(vr.position + Vector2(110, 240) * u, vr.size - Vector2(110 + 210, 240 + 90) * u)
	if inner.grow(90.0 * u).has_point(sp):
		return  # 화면에 잘 보이면 연구소 위 느낌표로 충분해요
	# 가운데에서 연구소 쪽으로 가다가 화면 가장자리(안쪽)에서 멈춰요
	var mid2 := inner.get_center()
	var dir := (sp - mid2).normalized()
	var tx := INF
	var ty := INF
	if absf(dir.x) > 0.001:
		tx = ((inner.end.x if dir.x > 0 else inner.position.x) - mid2.x) / dir.x
	if absf(dir.y) > 0.001:
		ty = ((inner.end.y if dir.y > 0 else inner.position.y) - mid2.y) / dir.y
	var edge := mid2 + dir * minf(tx, ty) - dir * absf(sin(_time * 5.0)) * 10.0
	var inv := xf.affine_inverse()
	var k := u * 1.2 / xf.get_scale().x  # 화면 크기 그대로 보이게
	var c := inv * edge
	draw_set_transform(c, dir.angle(), Vector2(k, k))
	var pts := PackedVector2Array([Vector2(34, 0), Vector2(0, -28), Vector2(0, -13), Vector2(-28, -13),
			Vector2(-28, 13), Vector2(0, 13), Vector2(0, 28)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_colored_polygon(pts, Color(1.0, 0.76, 0.18))
	draw_polyline(outline, Color(0.29, 0.18, 0.13), 4.0, true)
	draw_set_transform(c, 0.0, Vector2(k, k))
	# 화살표 뒤에 연구소 그림을 작게
	var back := -dir * 62.0
	draw_circle(back, 34, Color(1, 1, 1, 0.95))
	draw_arc(back, 34, 0, TAU, 32, Color(1.0, 0.71, 0.18), 4.0, true)
	var lt: Texture2D = _tex["lab"]
	var ls := lt.get_size() * (54.0 / maxf(lt.get_width(), lt.get_height()))
	draw_texture_rect(lt, Rect2(back - ls / 2.0, ls), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_diamond(p: Vector2i, col: Color, filled: bool, width := 4.0) -> void:
	var c := Iso.tile_center(p)
	var pts := PackedVector2Array([c + Vector2(0, -30), c + Vector2(60, 0), c + Vector2(0, 30),
			c + Vector2(-60, 0), c + Vector2(0, -30)])
	if filled:
		draw_colored_polygon(pts.slice(0, 4), col)
	else:
		draw_polyline(pts, col, width, true)


func _edit_bob(p: Vector2i) -> float:
	## 꾸미기 모드: 옮길 수 있는 물건이 통통 들썩여요 (고른 물건은 더 크게)
	if not GameState.edit_mode:
		return 0.0
	var t: Dictionary = GameState.tiles[p]
	var picked: bool = t.ground == GameState.moving_building if GameData.is_bld(t.ground) else p == GameState.moving_deco
	var amp := 9.0 if picked else 4.0
	return -absf(sin(_time * (6.0 if picked else 3.5) + p.x * 0.7 + p.y * 0.4)) * amp


func _draw_move_badge(top: Vector2) -> void:
	## 꾸미기 모드: 옮길 수 있는 물건 위에 작은 '옮기기' 표시
	var r := 22.0
	draw_circle(top, r + 3.0, Color.WHITE)
	draw_circle(top, r, Color("#ff9d2e"))
	if _move_icon != null:
		draw_texture_rect(_move_icon, Rect2(top - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), false)


func _draw_cloud(p: Vector2i) -> void:
	var c := Iso.tile_center(p) + Vector2(0, -30)
	var drift := sin(_time * 0.8 + p.x * 0.7 + p.y * 1.3) * 6.0
	var h := (p.x * 13 + p.y * 7) % 5
	for i in 4:
		var off := Vector2((i - 1.5) * 34 + drift, sin(i * 2.1 + h) * 10 - (12 if i % 2 else 0))
		draw_circle(c + off, 44.0 + h * 2, Color(1, 1, 1, 0.82))
	draw_circle(c + Vector2(drift * 0.5, -26), 40.0, Color(1, 1, 1, 0.9))


func _draw_fx(f: Dictionary) -> void:
	var t: float = f.t
	var a: float = clamp(1.0 - t / 1.2, 0.0, 1.0)
	var c: Vector2 = f.pos
	var rng := RandomNumberGenerator.new()
	rng.seed = f.seed
	match f.kind:
		"clear", "place":  # 흙먼지가 퍼져요
			for i in 9:
				var ang := rng.randf() * TAU
				var d := 20.0 + t * 90.0 * rng.randf_range(0.6, 1.0)
				var pos := c + Vector2(cos(ang) * d, sin(ang) * d * 0.5 - t * 30.0 - 20.0)
				draw_circle(pos, (10.0 + t * 14.0) * rng.randf_range(0.7, 1.2), Color(0.85, 0.75, 0.6, 0.6 * a))
		"pop":  # 수확: 작물이 흙을 튀기며 쑥 뽑혀 올라와요
			for i in 8:  # 흙 부스러기와 잎사귀
				var vx := rng.randf_range(-110, 110)
				var vy := rng.randf_range(-220, -120)
				var pos := c + Vector2(vx * t, vy * t + 420.0 * t * t)
				if i % 3 == 0:
					draw_circle(pos, 5.0, Color(0.42, 0.66, 0.25, a))
				else:
					draw_circle(pos, 4.5 + rng.randf() * 3.0, Color(0.5, 0.33, 0.18, 0.9 * a))
			if t < POP_TIME:
				var k := t / POP_TIME
				var rise := 1.0 - pow(1.0 - k, 3.0)  # 처음엔 빠르게, 위에서 천천히
				var sq := Vector2(1.0 - 0.3 * (1.0 - k), 1.0 + 0.35 * (1.0 - k)) if k < 0.5 else Vector2(1.0 + 0.12 * sin((k - 0.5) * TAU), 1.0 - 0.12 * sin((k - 0.5) * TAU))
				var s := 64.0
				var at := c + Vector2(0, -10.0 - rise * 110.0)
				draw_set_transform(at, sin(k * PI) * 0.35 * (1.0 if f.seed % 2 else -1.0), sq)
				draw_texture_rect(f.tex, Rect2(Vector2(-s * 0.5, -s * 0.5), Vector2(s, s)), false)
				draw_set_transform(Vector2.ZERO)
			# 뽑힌 자리에 반짝 고리
			if t < 0.5:
				var rr := 20.0 + t * 120.0
				draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, rr, 0, TAU, 32, Color(1.0, 0.95, 0.6, 0.8 * (1.0 - t * 2.0)), 4.0, true)
				draw_set_transform(Vector2.ZERO)
			if f.has("grade"):
				_draw_grade_badge(c, t, f.grade)
		"fert":  # 비료: 포대를 기울여 알갱이를 솔솔 뿌리고, 흙이 초록빛으로 반짝여요
			var bag_t := clampf(t / 0.7, 0.0, 1.0)
			if t < 0.8:
				var tilt := -0.9 * sin(minf(bag_t * 1.6, 1.0) * PI * 0.5)
				var bag_pos := c + Vector2(26, -70 + 6.0 * sin(t * 30.0))
				draw_set_transform(bag_pos, tilt, Vector2.ONE)
				draw_texture_rect(_fert_tex, Rect2(Vector2(-26, -26), Vector2(52, 52)), false, Color(1, 1, 1, clampf((0.8 - t) * 6.0, 0.0, 1.0)))
				draw_set_transform(Vector2.ZERO)
			for i in 16:  # 알갱이가 포대 입구에서 흙으로 떨어져요
				var start := rng.randf() * 0.55
				var lt := t - start
				if lt < 0.0 or lt > 0.5:
					continue
				var x0 := c.x + 4.0 + rng.randf_range(-6, 6)
				var land_x := c.x + rng.randf_range(-44, 44)
				var k := lt / 0.5
				var pos := Vector2(lerpf(x0, land_x, k), c.y - 80.0 + k * k * 80.0 + rng.randf_range(-6, 10) * k)
				var col := Color(0.55, 0.38, 0.2, a) if i % 3 else Color(0.5, 0.75, 0.3, a)
				draw_circle(pos, 3.5, col)
			if f.has("n1"):  # 영양분 막대가 눈에 보이게 쭉 차올라요
				var gk := clampf((t - 0.35) / 0.6, 0.0, 1.0)
				gk = 1.0 - (1.0 - gk) * (1.0 - gk)
				var ga := clampf((1.8 - t) * 3.0, 0.0, 1.0)
				var gv := lerpf(float(f.n0), float(f.n1), gk) / 100.0
				var gr := Rect2(c + Vector2(-46, -150), Vector2(92, 16))
				draw_rect(gr.grow(3.0), Color(0.29, 0.18, 0.13, 0.9 * ga))
				draw_rect(gr, Color(0.95, 0.9, 0.8, ga))
				draw_rect(Rect2(gr.position, Vector2(gr.size.x * gv, gr.size.y)), Color(0.45, 0.78, 0.28, ga))
				draw_line(gr.position + Vector2(gr.size.x * GameData.NUTRIENT_GOOD / 100.0, 0),
						gr.position + Vector2(gr.size.x * GameData.NUTRIENT_GOOD / 100.0, gr.size.y), Color(0.29, 0.18, 0.13, 0.6 * ga), 2.0)
			if t > 0.4:  # 흙에 영양분이 스며드는 초록 고리
				var k2 := (t - 0.4) / 0.8
				draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, 18.0 + k2 * 60.0, 0, TAU, 32, Color(0.55, 0.9, 0.35, 0.8 * (1.0 - k2)), 5.0, true)
				draw_set_transform(Vector2.ZERO)
		"water":  # 물방울이 튀어요
			for i in 7:
				var vx := rng.randf_range(-70, 70)
				var vy := rng.randf_range(-160, -90)
				var pos := c + Vector2(vx * t, vy * t + 260.0 * t * t - 20.0)
				draw_circle(pos, 6.0, Color(0.45, 0.75, 1.0, a))
		_:  # 심기, 수확: 반짝이가 올라가요
			for i in 8:
				var ang := rng.randf() * TAU
				var d := 18.0 + t * 70.0
				var pos := c + Vector2(cos(ang) * d, sin(ang) * d * 0.6 - t * 60.0 - 40.0)
				var r := 6.0 * (1.0 - t * 0.5)
				var col := Color(1.0, 0.92, 0.4, a)
				draw_line(pos - Vector2(r, 0), pos + Vector2(r, 0), col, 3.0, true)
				draw_line(pos - Vector2(0, r), pos + Vector2(0, r), col, 3.0, true)
	if f.text != "":
		var tp := c + Vector2(-80, -110 - t * 50.0)
		draw_string_outline(_font, tp, f.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 30, 8, Color(0.29, 0.18, 0.13, a))
		draw_string(_font, tp, f.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 30, Color(1.0, 0.95, 0.5, a))


const GRADE_COLORS := [Color(0.62, 0.62, 0.6), Color(0.45, 0.72, 0.32), Color(1.0, 0.74, 0.12)]  # 하 회색, 중 초록, 상 금색


func _draw_grade_badge(c: Vector2, t: float, grade: int) -> void:
	## 수확한 자리 위에 동그란 등급 뱃지 "상/중/하" 가 톡 튀어나와 잠깐 떠 있다가 사라져요
	var appear := clampf((t - 0.12) / 0.25, 0.0, 1.0)
	if appear <= 0.0:
		return
	var a := clampf((GRADE_LIFE - t) / 0.4, 0.0, 1.0)
	var pop := 1.0 + 0.35 * sin(appear * PI)  # 커졌다가 제자리
	var r := 25.0 * appear * pop
	var at := c + Vector2(52, -140 - t * 14.0)
	var col: Color = GRADE_COLORS[grade]
	var dark := Color(0.29, 0.18, 0.13, a)
	if grade == 2:  # 상: 뒤에 반짝이는 빛살
		for i in 8:
			var ang := i * TAU / 8.0 + t * 1.5
			var d0 := r + 4.0
			var d1 := r + 14.0 + 4.0 * sin(t * 10.0 + i)
			draw_line(at + Vector2(cos(ang), sin(ang)) * d0, at + Vector2(cos(ang), sin(ang)) * d1, Color(1.0, 0.92, 0.4, a), 4.0, true)
	draw_circle(at + Vector2(0, 3), r + 4.0, Color(0, 0, 0, 0.18 * a))
	draw_circle(at, r + 4.0, dark)
	draw_circle(at, r, Color(col.r, col.g, col.b, a))
	draw_circle(at + Vector2(-r * 0.3, -r * 0.35), r * 0.28, Color(1, 1, 1, 0.35 * a))  # 반들반들 하이라이트
	var fs := int(34 * appear * pop)
	if fs >= 8:
		var tp := at + Vector2(-40, fs * 0.36)
		draw_string_outline(_font, tp, GameData.GRADE_NAMES[grade], HORIZONTAL_ALIGNMENT_CENTER, 80, fs, 6, dark)
		draw_string(_font, tp, GameData.GRADE_NAMES[grade], HORIZONTAL_ALIGNMENT_CENTER, 80, fs, Color(1, 1, 1, a))


func _draw_ground(p: Vector2i) -> void:
	var t: Dictionary = GameState.tiles[p]
	var tex: Texture2D
	match t.ground:
		"soil":
			if not t.tilled:
				# 수확 뒤 굳은 흙 (다시 갈아야 해요). 흙길과 헷갈리지 않게 조금 더 붉고 어둡게
				_draw_tile_tex(_tex.tile_soil_hard, p, Color(0.9, 0.78, 0.7))
				return
			else:
				# 흙 수분: 마르면 밝은 흙, 젖으면 짙은 흙, 너무 젖으면(과습) 푸르스름하게
				var ms := GameState.moisture_state(t)
				if ms == "wet":
					_draw_tile_tex(_tex.tile_soil_wet, p, Color(0.78, 0.86, 1.05))
					return
				tex = _tex.tile_soil_wet if t.moisture >= 15.0 else _tex.tile_soil
		"path":
			tex = _tex.tile_path
		"water", "sea", "deep_sea":
			# 이웃 물칸과 이어지게 코드로 그려요 (예전 tile_water 는 칸마다 풀 테두리가 있어 웅덩이처럼 보였어요)
			if t.ground == "water":
				_draw_grass(_tex.tile_grass, p)
			else:
				_draw_tile_tex(_tex.tile_path, p, SAND_TINT)
			_draw_water_face(p, t.ground, false)
			return
		"sand":
			_draw_tile_tex(_tex.tile_path, p, SAND_TINT)
			var c := Iso.tile_center(p)
			var k := (p.x * 7 + p.y * 11) % 5
			if k == 0:  # 조개껍데기 몇 개
				draw_circle(c + Vector2(-14, 4), 4.0, Color("#fff4f0"))
				draw_circle(c + Vector2(-14, 4), 2.0, Color("#f0b0a0"))
			elif k == 2:
				draw_circle(c + Vector2(18, -6), 3.5, Color("#ffffff"))
			return
		_:
			tex = _tex.tile_grass if (p.x * 7 + p.y * 13) % 3 else _tex.tile_grass2
			_draw_grass(tex, p)
			return
	_draw_tile_tex(tex, p)


const SAND_TINT := Color(1.3, 1.22, 0.95)
const WATER_COLORS := {"water": [Color("#4fb6e6"), Color("#8fd8f6")], "sea": [Color("#38a8d8"), Color("#7fd0f0")], "deep_sea": [Color("#2a7fc0"), Color("#4fa0d8")]}


func _is_wet(p: Vector2i) -> bool:
	if not GameState.tiles.has(p):
		return p.y >= GameState.SEA_ROW
	return GameState.tiles[p].ground in ["water", "sea", "deep_sea"]


func _draw_water_face(p: Vector2i, kind: String, outer: bool) -> void:
	## 물 윗면: 둑(땅과 닿은 쪽)만 조금 안으로 들이고, 이웃 물칸과는 이어 그려요. 물결이 반짝반짝
	var c := Iso.tile_center(p)
	var corners := [c + Vector2(0, -32), c + Vector2(64, 0), c + Vector2(0, 32), c + Vector2(-64, 0)]  # 위, 오른쪽, 아래, 왼쪽
	var inner := []
	for q in corners:
		inner.append(c + (q - c) * 0.8)
	var col: Array = WATER_COLORS[kind]
	if outer:
		draw_colored_polygon(PackedVector2Array(corners), col[0])
	else:
		draw_colored_polygon(PackedVector2Array(inner), col[0])
		# 변마다 이웃이 물이면 그 변까지 채워요: 위-오른쪽 변 = y-1, 오른쪽-아래 = x+1, 아래-왼쪽 = y+1, 왼쪽-위 = x-1
		var nb := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for i in 4:
			if _is_wet(p + nb[i]):
				var j := (i + 1) % 4
				draw_colored_polygon(PackedVector2Array([corners[i], corners[j], inner[j], inner[i]]), col[0])
	# 반짝이는 물결
	var ph := _time * 1.6 + (p.x * 1.7 + p.y * 2.3)
	var off := Vector2(sin(ph) * 10.0, cos(ph * 0.8) * 4.0)
	draw_line(c + off + Vector2(-18, -4), c + off + Vector2(4, -4), Color(col[1], 0.8), 3.0, true)
	draw_line(c - off + Vector2(6, 8), c - off + Vector2(22, 8), Color(col[1], 0.6), 3.0, true)
	if kind == "sea" and not outer:
		# 모래사장 쪽 하얀 파도
		var wv := 0.5 + 0.5 * sin(_time * 2.0 + p.x * 0.9)
		if not _is_wet(p + Vector2i(0, -1)):
			draw_line(corners[0].lerp(corners[1], 0.05) + Vector2(0, 4 + wv * 4), corners[1].lerp(corners[0], 0.05) + Vector2(-6, 4 + wv * 4), Color(1, 1, 1, 0.85), 4.0, true)


const WF_CROP := Rect2i(250, 96, 210, 528)  # 폭포 그림(640x640)에서 물줄기가 있는 곳
const WF_FRAMES := 12                       # 물이 흐르는 그림 장 수 (반 크기라 가벼워요)
const WF_STEP := 4                          # 한 장마다 아래로 밀리는 거리 (반 크기 픽셀)
const WF_FLOW_SPEED := 1.6                  # 1초에 몇 바퀴
var _wf_frames: Array[Texture2D] = []


func _make_waterfall_flow() -> void:
	## 새 그림 없이 폭포 그림의 물 부분만 조금씩 아래로 밀어 둔 그림을 미리 만들어요 (불러올 때 한 번)
	if not _tex.has("waterfall"):
		return
	var src: Image = (_tex.waterfall as Texture2D).get_image()
	if src == null:
		return
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var crop := src.get_region(WF_CROP)
	crop.resize(WF_CROP.size.x >> 1, WF_CROP.size.y >> 1, Image.INTERPOLATE_BILINEAR)
	var w := crop.get_width()
	var h := crop.get_height()
	var water := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var dry := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		# 줄마다 하늘색(파랑이 빨강보다 진함)이나 아주 하얀(물거품) 점의 왼쪽 끝~오른쪽 끝을 물로 봐요 (물줄기 속 무늬도 빠짐없이)
		var x0 := w
		var x1 := -1
		for x in w:
			var c := crop.get_pixel(x, y)
			if c.a > 0.8 and ((c.b > c.r + 0.12 and c.b >= c.g) or (c.r > 0.88 and c.g > 0.88 and c.b > 0.88)):
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
		for x in w:
			if x >= x0 and x <= x1:
				water.set_pixel(x, y, Color.WHITE)
			else:
				dry.set_pixel(x, y, Color.WHITE)
	var empty := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for k in WF_FRAMES:
		var off := k * WF_STEP
		var f := Image.create(w, h, false, Image.FORMAT_RGBA8)
		f.blit_rect_mask(crop, water, Rect2i(0, 0, w, h - off), Vector2i(0, off))  # 물만 아래로 밀어 붙이고
		f.blit_rect_mask(empty, dry, Rect2i(0, 0, w, h), Vector2i.ZERO)          # 물이 아닌 곳(바위·이끼)은 지워요
		_wf_frames.append(ImageTexture.create_from_image(f))


func _draw_wf_frame(tex: Texture2D, r: Rect2, col: Color) -> void:
	## 흐르는 물 그림을 위(물마루)와 아래(물보라)는 흐리게 겹쳐서 원래 그림과 자연스럽게 이어요
	var ys := [0.0, 0.2, 0.8, 1.0]
	var al := [0.0, 1.0, 1.0, 0.0]
	for i in 3:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		var c0 := Color(col, col.a * al[i])
		var c1 := Color(col, col.a * al[i + 1])
		draw_polygon(PackedVector2Array([r.position + Vector2(0, r.size.y * y0), r.position + Vector2(r.size.x, r.size.y * y0),
				r.position + Vector2(r.size.x, r.size.y * y1), r.position + Vector2(0, r.size.y * y1)]),
				PackedColorArray([c0, c0, c1, c1]),
				PackedVector2Array([Vector2(0, y0), Vector2(1, y0), Vector2(1, y1), Vector2(0, y1)]), tex)


func _draw_waterfall(c: Vector2) -> void:
	## 집 뒤 숲에서 떨어지는 작은 폭포 (코드 그림, 그림 파일 없음 [임시]): 이끼 낀 바위 절벽 + 흐르는 물줄기 + 물보라
	if _tex.has("waterfall"):
		# 그림(640x640, 2배): 바닥 가운데(물이 떨어지는 곳)를 칸 중심에. 물보라만 코드로 움직여요
		var wt: Texture2D = _tex.waterfall
		var wsz := wt.get_size() * 0.62
		# 개울(오른쪽 아래로 흘러요)을 바라보게 살짝 비스듬히: 오른쪽이 위로 올라가요
		draw_set_transform_matrix(Transform2D(Vector2(1, -0.42), Vector2(0, 1), c))
		var wtint := _season_tint("pine") if _season == "winter" else Color.WHITE
		var worg := Vector2(-wsz.x * 0.5, -(wsz.y - 16))
		draw_texture_rect(wt, Rect2(worg, wsz), false, wtint)
		if not _wf_frames.is_empty():
			# 물줄기만 아래로 흘러요: 미리 만든 밀린 그림 두 장을 번갈아 겹쳐서 이음매가 안 보이게
			var ws := wsz.x / wt.get_size().x
			var wr := Rect2(worg + Vector2(WF_CROP.position) * ws, Vector2(WF_CROP.size) * ws)
			var n := _wf_frames.size()
			var fa := fposmod(_time * WF_FLOW_SPEED, 1.0)
			var fb := fposmod(fa + 0.5, 1.0)
			var wa := 1.0 - absf(2.0 * fa - 1.0)  # 가운데일 때 가장 진하고, 처음/끝(되감기는 때)은 0
			var lo := fa if wa < 0.5 else fb
			var hi := fb if wa < 0.5 else fa
			_draw_wf_frame(_wf_frames[mini(int(hi * n), n - 1)], wr, wtint)
			_draw_wf_frame(_wf_frames[mini(int(lo * n), n - 1)], wr, Color(wtint, minf(wa, 1.0 - wa)))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 7:
			var fa := i * 0.9 + _time * 2.2
			var frad := 30.0 + 10.0 * sin(_time * 3.0 + i)
			draw_circle(c + Vector2(cos(fa) * frad, sin(fa) * frad * 0.35 - 6), 8.0 + 3.0 * sin(_time * 4.0 + i * 1.7), Color(1, 1, 1, 0.75))
		return
	draw_set_transform(c, 0.0, Vector2(1.5, 1.5))  # 숲 나무보다 높게 보이도록 크게
	c = Vector2.ZERO
	var winter := _season == "winter"
	var moss := Color("#6fae4a") if _season != "autumn" else Color("#b09040")
	if winter:
		moss = Color("#e8f2f8")
	# 뒤 절벽: 바위 덩어리를 겹쳐요 (뒤에서 앞으로)
	var rocks := [[Vector2(-78, -96), 46.0], [Vector2(78, -96), 46.0], [Vector2(-46, -150), 50.0], [Vector2(46, -150), 50.0],
			[Vector2(0, -186), 44.0], [Vector2(-92, -40), 36.0], [Vector2(92, -40), 36.0], [Vector2(-58, -58), 40.0], [Vector2(58, -58), 40.0]]
	for r in rocks:
		var rp: Vector2 = c + r[0]
		var rr: float = r[1]
		_ellipse(rp + Vector2(0, 6), rr * 1.05, rr * 0.8, Color("#5d5a66"))
		_ellipse(rp, rr, rr * 0.78, Color("#8c8896"))
		_ellipse(rp + Vector2(-rr * 0.25, -rr * 0.3), rr * 0.5, rr * 0.3, Color("#a9a5b2"))
		_ellipse(rp + Vector2(0, -rr * 0.55), rr * 0.75, rr * 0.28, moss)
	# 물줄기: 위가 좁고 아래가 넓어요. 하얀 줄이 아래로 흘러요
	var top := c + Vector2(0, -196)
	var bot := c + Vector2(0, -8)
	var col := Color("#8fd8f6") if not winter else Color("#cfeefa")
	draw_colored_polygon(PackedVector2Array([top + Vector2(-16, 0), top + Vector2(16, 0), bot + Vector2(30, 0), bot + Vector2(-30, 0)]), col)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-8, 0), top + Vector2(8, 0), bot + Vector2(14, 0), bot + Vector2(-14, 0)]), Color("#c4ecfb"))
	for i in 6:
		var f := fposmod(_time * 0.9 + i / 6.0, 1.0)
		var y := lerpf(top.y, bot.y - 10, f)
		var w := lerpf(12.0, 26.0, f)
		var xo := sin(i * 2.3) * w * 0.5
		draw_line(Vector2(c.x + xo, y), Vector2(c.x + xo, y + 22), Color(1, 1, 1, 0.75 * (1.0 - f * 0.4)), 3.0, true)
	# 위 물마루와 아래 물보라
	_ellipse(top + Vector2(0, 2), 22, 7, Color(1, 1, 1, 0.8))
	for i in 7:
		var a := i * 0.9 + _time * 2.2
		var rad := 26.0 + 8.0 * sin(_time * 3.0 + i)
		var pp := bot + Vector2(cos(a) * rad, sin(a) * rad * 0.35 + 2)
		draw_circle(pp, 7.0 + 3.0 * sin(_time * 4.0 + i * 1.7), Color(1, 1, 1, 0.8))
	_ellipse(bot + Vector2(0, -6), 40, 12, Color(1, 1, 1, 0.25 + 0.1 * sin(_time * 2.0)))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _draw_grass(tex: Texture2D, p: Vector2i) -> void:
	## 잔디는 계절마다 색이 달라요. 겨울에는 눈이 덮여요
	match _season:
		"summer":
			_draw_tile_tex(tex, p, Color(0.85, 1.0, 0.8))
		"autumn":
			_draw_tile_tex(tex, p, Color(1.15, 0.92, 0.55))
		"winter":
			_draw_tile_tex(tex, p, Color(0.85, 0.92, 0.95))
			var c := Iso.tile_center(p)
			var k := ((p.x * 13 + p.y * 7) % 5) * 0.03
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -32), c + Vector2(64, 0), c + Vector2(0, 32), c + Vector2(-64, 0)]),
					Color(0.97, 0.99, 1.0, 0.82 - k))
		_:
			_draw_tile_tex(tex, p)


func _season_tint(name: String) -> Color:
	## 나무, 덤불, 풀의 계절 색
	if not (name in ["pine", "round_tree", "bush", "weed_small", "weed_flower"]):
		return Color.WHITE
	match _season:
		"summer":
			return Color(0.85, 1.0, 0.82)
		"autumn":
			return Color(1.2, 0.85, 0.5) if name != "pine" else Color(1.0, 0.95, 0.8)
		"winter":
			return Color(0.8, 0.9, 0.95)
	return Color.WHITE


func _draw_tile_tex(tex: Texture2D, p: Vector2i, tint := Color.WHITE) -> void:
	# Codex 그림은 2배 크기라서 절반으로 그려요
	var size := tex.get_size() * (0.5 if tex.get_width() > 200 else 1.0)
	draw_texture_rect(tex, Rect2(Iso.to_screen(Vector2(p)) - Vector2(64, 0), size), false, tint)


func _draw_tile_object(p: Vector2i) -> void:
	var c := Iso.tile_center(p)
	if not GameState.tiles.has(p):
		_draw_prop(_outer_decor[p], c)
		return
	var t: Dictionary = GameState.tiles[p]
	if GameData.is_bld(t.ground):
		c = Iso.to_screen(GameState.building_center(t.ground))  # 2x2칸 한가운데
		if GameState.edit_mode:
			c.y += _edit_bob(p)
			_draw_tile_object_inner(p, t, c)
			_draw_move_badge(c + Vector2(0, -(210.0 * _bk(t.ground) * 0.5 + 40.0)))
			return
	elif GameState.edit_mode and GameState.is_deco(t):
		c.y += _edit_bob(p)
		_draw_tile_object_inner(p, t, c)
		if p == GameState.moving_deco:
			_draw_move_badge(c + Vector2(0, -100))  # 장식은 많아서 고른 것만 표시
		return
	_draw_tile_object_inner(p, t, c)


func _draw_tile_object_inner(p: Vector2i, t: Dictionary, c: Vector2) -> void:
	if p == GameState.WATERFALL_TILE:
		_draw_waterfall(c + Vector2(32, 16))  # 숲 칸과 개울 칸 사이 변 가운데로 물이 떨어져요
		return
	if t.ground == "forest":
		# 테두리 숲: 침엽수, 둥근 나무, 덤불을 섞어서
		var k := (p.x * 5 + p.y * 3) % 7
		var tree_name := "bush" if k == 0 else ("round_tree" if k % 3 == 0 else "pine")
		if p == GameState.tree_push.tile:
			_draw_pushed_tree(tree_name, c)
			return
		_draw_prop(tree_name, c)
		return
	if t.ground == "kitchen":
		_draw_kitchen(c)
		return
	if GameData.bkind(t.ground) in ["coop", "barn"]:
		_draw_building(t.ground, c)
		if t.ground in ["coop", "barn"]:  # 말풍선은 첫 건물 위에만
			_draw_home_bubble(t.ground, c)
		return
	if t.ground == "lab":
		_draw_building("lab", c)
		_draw_lab_bubble(c)
		return
	if t.ground == "market":
		_draw_building("market", c)
		var k := _bk("market")
		var sign := c + Vector2(2 - 60, -107 * k)
		draw_string(_font, sign, "공판장", HORIZONTAL_ALIGNMENT_CENTER, 120, 24, Color(0.36, 0.2, 0.1))
		var fest := GameState.festival_info()
		if not fest.is_empty():
			_draw_bunting(c + Vector2(-90, -150) * k, c + Vector2(90, -150) * k, Color(fest.color))
		return
	if t.obstacle != "":
		var name: String = t.obstacle
		if name.begins_with("deco_"):
			_draw_prop(name, c)
			return
		if name == "weed":
			name = "weed_flower" if (p.x + p.y * 3) % 3 == 0 else "weed_small"
		_draw_prop(name, c)
		return
	if int(t.get("giant", 0)) > 0:
		_draw_giant(p, t)
		return
	var grow: float = GameData.CROPS[t.crop].grow_seconds
	var progress: float = t.elapsed / grow
	var stage := 0  # 0 씨앗, 1 새싹, 2 자라는 중, 3 다 자람
	if progress >= 1.0:
		stage = 3
	elif progress >= 0.5:
		stage = 2
	elif progress > 0.0:
		stage = 1
	# 흙에 심긴 느낌: 작물 밑에 옅은 그림자를 깔고, 조금 아래에 그려요
	draw_set_transform(c + Vector2(0, 6), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 38.0, Color(0.22, 0.12, 0.05, 0.35))
	draw_set_transform(Vector2.ZERO)
	c += Vector2(0, 8)
	var sheet: Texture2D = _tex["crop_" + t.crop]
	if sheet.get_height() > 200:
		# Codex 그림: 5단계(마지막은 시든 모습), 칸 폭 256(2배), 밑동은 칸 바닥에서 40(2배) 위
		var fh := float(sheet.get_height())
		# 바람에 살랑살랑 (새싹부터, 밑동 기준)
		var wind := 0.0 if stage == 0 else 0.035 * sin(_time * 1.6 + c.x * 0.013 + c.y * 0.021)
		draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE, wind, c + Vector2(0, 20)))
		draw_texture_rect_region(sheet, Rect2(Vector2(-64, -fh * 0.5), Vector2(128, fh * 0.5)),
				Rect2(stage * 256, 0, 256, fh))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		# 임시 그림: 4단계, 칸 96, 밑동 (48,80)
		draw_texture_rect_region(sheet, Rect2(c - Vector2(48, 80), Vector2(96, 96)),
				Rect2(stage * 96, 0, 96, 96))
	var bob := sin(_time * 3.0 + p.x) * 4.0
	if GameState.has_weed(t):
		# 작물 옆에 올라온 잡초 (살랑살랑)
		var sway := sin(_time * 2.4 + p.y) * 0.12
		draw_set_transform(c + Vector2(30, 14), sway, Vector2(0.5, 0.5))
		draw_texture_rect(_tex.weed_small, Rect2(Vector2(-48, -80), Vector2(96, 96)), false)
		draw_set_transform(Vector2.ZERO)
	if GameState.has_bug(t):
		# 벌레 말풍선 (눌러서 쫓아요). 다 자란 작물이면 작물 말풍선 대신
		var b := c + Vector2(-34, -132 + bob)
		var wig := sin(_time * 9.0 + p.y) * 0.08
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
		draw_set_transform(b + Vector2(34, 30), wig, Vector2.ONE)
		draw_texture_rect(_tex.icon_bug, Rect2(Vector2(-27, -27), Vector2(54, 54)), false)
		draw_set_transform(Vector2.ZERO)
	elif GameState.has_weed(t):
		# 잡초 말풍선 (누르거나 쓸어서 뽑아요)
		var b := c + Vector2(-34, -132 + bob)
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
		draw_texture_rect(_tex.weed_small, Rect2(b + Vector2(8, -2), Vector2(52, 52)), false)
	elif GameState.is_thirsty(t):
		# 목말라요: 잎이 살짝 처지고 물방울 말풍선이 흔들려요 (빨리 주면 등급에 손해 없음)
		var b := c + Vector2(-34, -132 + bob)
		var late := float(t.get("thirst", 0.0)) > GameData.CARE_GRACE
		var wig := sin(_time * (10.0 if late else 5.0) + p.y) * (0.12 if late else 0.06)
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
		draw_set_transform(b + Vector2(34, 28), wig, Vector2.ONE)
		draw_texture_rect(_tex.drop, Rect2(Vector2(-18, -21), Vector2(36, 42)), false)
		draw_set_transform(Vector2.ZERO)
	elif stage == 3:
		# 다 자란 작물 위 말풍선. 제철 최상이면 금빛으로 반짝, 너무 익으면 흐릿하게
		var b := c + Vector2(-34, -132 + bob)
		var rs := GameState.ripe_state(t)
		if rs == "peak":
			var glow := 0.55 + 0.25 * sin(_time * 5.0 + p.x)
			draw_circle(b + Vector2(34, 32), 44.0, Color(1.0, 0.86, 0.3, 0.35 * glow))
			for i in 4:
				var ph := fmod(_time * 0.8 + i * 0.25 + p.x * 0.13, 1.0)
				var sp := c + Vector2(cos(i * 1.9 + p.y) * 40.0, -20.0 - sin(i * 1.3) * 30.0 - ph * 40.0)
				var r := 7.0 * (1.0 - ph) + 2.0
				var col := Color(1.0, 0.95, 0.45, 0.95 * (1.0 - ph))
				draw_line(sp - Vector2(r, 0), sp + Vector2(r, 0), col, 3.0, true)
				draw_line(sp - Vector2(0, r), sp + Vector2(0, r), col, 3.0, true)
		var tint := Color(0.75, 0.7, 0.62) if rs == "over" else Color.WHITE
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false, tint)
		draw_texture_rect(_tex["item_" + t.crop], Rect2(b + Vector2(6, 2), Vector2(56, 56)), false, tint)
	else:
		match GameState.moisture_state(t):
			"dry0":
				# 바싹 말라 멈춤: 물방울
				draw_texture_rect(_tex.drop, Rect2(c + Vector2(-16, -66 + bob), Vector2(32, 38)), false)
			"dry":
				# 조금 마름: 작고 흐린 물방울 (자세한 상태는 작물을 누르면 나와요)
				draw_texture_rect(_tex.drop, Rect2(c + Vector2(-11, -58 + bob), Vector2(22, 26)), false, Color(1, 1, 1, 0.7))


func _draw_giant(a: Vector2i, t: Dictionary) -> void:
	## 거대 작물: 2x2 네 칸 한가운데에 다 자란 그림을 크게 (그림이 따로 없어서 크게 키워 그려요)
	var c := (Iso.tile_center(a) + Iso.tile_center(a + Vector2i(1, 1))) * 0.5
	draw_set_transform(c + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 96.0, Color(0.22, 0.12, 0.05, 0.35))
	draw_set_transform(Vector2.ZERO)
	var k := 2.3
	var sheet: Texture2D = _tex["crop_" + t.crop]
	var squash := 1.0 + 0.025 * sin(_time * 2.2)
	if sheet.get_height() > 200:
		var fh := float(sheet.get_height())
		draw_set_transform_matrix(Transform2D(0.0, Vector2(squash, 2.0 - squash), 0.0, c + Vector2(0, 20 * k)))
		draw_texture_rect_region(sheet, Rect2(Vector2(-64 * k, -fh * 0.5 * k), Vector2(128 * k, fh * 0.5 * k)),
				Rect2(3 * 256, 0, 256, fh))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		draw_texture_rect_region(sheet, Rect2(c - Vector2(48, 80) * k + Vector2(0, 8), Vector2(96, 96) * k), Rect2(3 * 96, 0, 96, 96))
	# 반짝반짝
	for i in 5:
		var ph := fmod(_time * 0.7 + i * 0.37, 1.0)
		var sp := c + Vector2(cos(i * 2.4) * 90.0, -60.0 - sin(i * 1.7) * 70.0 - ph * 30.0)
		draw_circle(sp, 5.0 * (1.0 - ph) + 1.0, Color(1, 0.95, 0.5, 0.9 * (1.0 - ph)))
	var bob := sin(_time * 3.0 + a.x) * 4.0
	var b := c + Vector2(-34, -260 + bob)
	draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
	draw_texture_rect(_tex["item_" + t.crop], Rect2(b + Vector2(6, 2), Vector2(56, 56)), false)


func _draw_kitchen(c: Vector2) -> void:
	_draw_building("kitchen", c)
	# 화덕이 두 개면 다 된 쪽을 먼저, 아니면 끓는 쪽을 보여 줘요
	var ck: Dictionary = GameState.cooking
	var ck2: Dictionary = GameState.cooking2
	if ck2.recipe != "" and (ck.recipe == "" or (ck2.left <= 0.0 and ck.left > 0.0)):
		ck = ck2
	if ck.recipe == "":
		return
	var pot := c + Vector2(7 if GameState.building_flip.get("kitchen", false) else -7, -84) * _bk("kitchen")
	if ck.left > 0.0:
		# 끓는 중: 김이 모락모락
		for i in 3:
			var k := fmod(_time * 0.6 + i / 3.0, 1.0)
			var pos := pot + Vector2(sin(k * 6.0 + i) * 10.0 + (i - 1) * 14.0, -k * 70.0)
			draw_circle(pos, 8.0 + k * 10.0, Color(1, 1, 1, 0.6 * (1.0 - k)))
		# 남은 시간 막대
		var total: float = GameData.RECIPES[ck.recipe].seconds
		var r := Rect2(pot + Vector2(-44, -40), Vector2(88, 14))
		draw_rect(r, Color(0.18, 0.12, 0.08, 0.6))
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * (1.0 - ck.left / total), r.size.y - 4)), Color("#ffc93c"))
	else:
		# 다 됐어요: 말풍선에 요리 그림
		var bob := sin(_time * 3.0) * 4.0
		var b := pot + Vector2(-34, -84 + bob)
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
		var icon: Texture2D = load("res://assets/art/item_%s.png" % ck.recipe)
		draw_texture_rect(icon, Rect2(b + Vector2(8, 4), Vector2(52, 52)), false)


func _draw_bunting(a: Vector2, b: Vector2, col: Color) -> void:
	## 축제 깃발 줄: 살짝 처진 줄에 삼각 깃발이 흔들려요
	var n := 9
	var pts := PackedVector2Array()
	for i in n + 1:
		var k := float(i) / n
		pts.append(a.lerp(b, k) + Vector2(0, sin(k * PI) * 22.0))
	draw_polyline(pts, Color(0.36, 0.22, 0.12), 2.5, true)
	var cols := [col, Color("#fff4c0"), Color("#7cc650"), Color("#5fb4f5")]
	for i in n:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var mid := (p0 + p1) * 0.5 + Vector2(sin(_time * 3.0 + i) * 2.0, 20)
		draw_colored_polygon(PackedVector2Array([p0, p1, mid]), cols[i % cols.size()])


func _bk(name: String) -> float:
	## 예전 1칸 크기(그림 절반) 대비 몇 배로 그리는지. 말풍선, 간판 위치도 이만큼 늘려요
	return BUILDING_SCALE.get(GameData.bkind(name), 0.85) / 0.5


var _roof_cache := {}


func _roof_y(name: String, c: Vector2) -> float:
	## 건물 그림에서 지붕 꼭대기(투명하지 않은 맨 위)의 화면 y. 말풍선을 지붕 바로 위에 띄울 때 써요
	if not _roof_cache.has(name):
		var top := 0.0
		var img: Image = (_tex[GameData.bkind(name)] as Texture2D).get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			top = float(img.get_used_rect().position.y)
		_roof_cache[name] = top
	var tex: Texture2D = _tex[GameData.bkind(name)]
	var sc: float = BUILDING_SCALE.get(GameData.bkind(name), 0.85)
	return c.y - (tex.get_size().y * sc - 68.0 * sc) + float(_roof_cache[name]) * sc


func _draw_building(name: String, c: Vector2) -> void:
	## 2x2칸 건물 (c = 2x2칸 한가운데)
	_draw_building_tex(name, c, Color.WHITE)


func _draw_building_tex(name: String, c: Vector2, col: Color) -> void:
	## 그림 바닥이 2x2칸 한가운데보다 조금 아래에 오도록 (예전 1칸일 때 34px 을 크기만큼 늘려서)
	var tex: Texture2D = _tex[GameData.bkind(name)]
	var sc: float = BUILDING_SCALE.get(GameData.bkind(name), 0.85)
	var size := tex.get_size() * sc
	var foot := 68.0 * sc
	if GameState.building_flip.get(name, false):
		# 꾸미기에서 방향을 바꾼 건물은 좌우 반전
		draw_set_transform(c, 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -(size.y - foot)), size), false, col)
		draw_set_transform(Vector2.ZERO)
		return
	draw_texture_rect(tex, Rect2(c - Vector2(size.x * 0.5, size.y - foot), size), false, col)


func _draw_prop(name: String, c: Vector2, scale := 1.0) -> void:
	## 장애물, 나무 같은 물건. Codex 그림(2배)은 프레임 아래쪽 기준점이 칸 중심 조금 아래에 오도록 그려요.
	var tex: Texture2D = _tex[name]
	var size := tex.get_size() * 0.5 * scale
	# 프레임 바닥에서 12px 위가 물건의 밑동 -> 칸 중심보다 12px 아래에 오게
	var sway: float = SWAY.get(name, 0.0)
	if sway > 0.0:
		# 바람: 밑동은 그대로, 위쪽만 살랑살랑 (자리마다 박자가 달라요)
		var base := c + Vector2(0, 24 * scale)
		var wind := sin(_time * 1.6 + c.x * 0.013 + c.y * 0.021) + 0.4 * sin(_time * 2.9 + c.x * 0.03)
		var rain := 1.8 if GameState.current_weather() == "rain" else 1.0
		draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE, wind * sway * rain, base))
		draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, _season_tint(name))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	draw_texture_rect(tex, Rect2(c - Vector2(size.x * 0.5, size.y - 24 * scale), size), false, _season_tint(name))


func _draw_raccoon() -> void:
	## 너구리 상인: 공판장 옆에 보따리를 메고 서 있어요. 머리 위에 코인 말풍선
	var c := Iso.tile_center(GameState.raccoon_tile())
	var tex: Texture2D = _tex.raccoon_idle
	var frames := int(tex.get_width() / 320)
	var frame := int(_time * 2.0) % frames
	draw_texture_rect_region(tex, Rect2(c + Vector2(-80, -148), Vector2(160, 160)), Rect2(frame * 320, 0, 320, 320))
	var bob := sin(_time * 3.0) * 4.0
	var b := c + Vector2(-30, -186 + bob)
	draw_texture_rect(_tex.bubble, Rect2(b, Vector2(60, 70)), false)
	draw_texture_rect(load("res://assets/art/icon_coin.png"), Rect2(b + Vector2(10, 6), Vector2(40, 40)), false)


func _draw_neighbor(who: String) -> void:
	## 비버 목수, 다람쥐 꼬마 (그림: beaver_idle/talk.png, squirrel_idle/talk.png, 320 프레임). 대화 중이면 talk 그림
	var tile: Vector2i = GameState.beaver_tile() if who == "beaver" else GameState.squirrel_tile()
	var c := Iso.tile_center(tile)
	var talking: bool = GameState.talking_npc == who
	var tex: Texture2D = _tex[who + ("_talk" if talking else "_idle")]
	var frame := int(_time * (4.0 if talking else 1.5)) % maxi(1, int(tex.get_width() / 320))
	var hop := absf(sin(_time * 5.0)) * 6.0 if who == "squirrel" and GameState.talking_npc != "squirrel" and fmod(_time, 4.0) < 1.0 else 0.0
	var sz := 160.0 if who == "beaver" else 130.0
	draw_texture_rect_region(tex, Rect2(c + Vector2(-sz * 0.5, -sz * 0.925 - hop), Vector2(sz, sz)), Rect2(frame * 320, 0, 320, 320))


func _draw_chef() -> void:
	## 펠 셰프: 부엌 옆에 서 있어요. 대화 중이면 부리를 벌리고 날개를 들어요
	var c := Iso.tile_center(GameState.chef_tile())
	var talking: bool = GameState.talking_npc == "chef"
	var tex: Texture2D = _tex.chef_talk if talking else _tex.chef_idle
	var frame := int(_time * (4.0 if talking else 1.5)) % int(tex.get_width() / 320)
	draw_texture_rect_region(tex, Rect2(c + Vector2(-85, -160), Vector2(170, 170)), Rect2(frame * 320, 0, 320, 320))


func _draw_turtle() -> void:
	## 거북 할아버지: 해달과 같은 크기 프레임(320, 2배). 머리 위에 부탁한 물건 말풍선
	var c: Vector2 = turtle.position
	# 그림은 왼쪽 아래를 보고 있어요. 오른쪽으로 갈 때만 좌우 반전
	var tex: Texture2D = _tex.turtle_idle
	var fps := 1.5
	if turtle.walking:
		tex = _tex.turtle_walk
		fps = 6.0
	elif turtle.talking:
		tex = _tex.turtle_talk
		fps = 4.0
	var frames := int(tex.get_width() / 320)
	var frame := int(_time * fps) % frames
	draw_set_transform(c, 0.0, Vector2(1 if turtle.flip else -1, 1))
	draw_texture_rect_region(tex, Rect2(Vector2(-80, -148), Vector2(160, 160)), Rect2(frame * 320, 0, 320, 320))
	draw_set_transform(Vector2.ZERO)
	var bob := sin(_time * 3.0) * 4.0
	var b := c + Vector2(-34, -200 + bob)
	if not GameState.turtle_met or GameState.story_wait_call():  # 첫 인사, 또는 1장 시작 전 '말 걸기'
		draw_circle(b + Vector2(34, 34), 26, Color(1.0, 0.82, 0.25))
		draw_arc(b + Vector2(34, 34), 26, 0, TAU, 32, Color(0.29, 0.18, 0.13), 3.0, true)
		draw_string(_font, b + Vector2(4, 50), "!", HORIZONTAL_ALIGNMENT_CENTER, 60, 40, Color.WHITE)
		return
	var req: Dictionary = GameState.current_request()
	var item: String = req.needs.keys()[0]
	draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
	draw_texture_rect(load("res://assets/art/item_%s.png" % item), Rect2(b + Vector2(8, 4), Vector2(52, 52)), false)
	if GameState.can_deliver():
		# 건네줄 수 있으면 초록 동그라미
		draw_circle(b + Vector2(62, 6), 13, Color(0.45, 0.8, 0.3))
		draw_arc(b + Vector2(62, 6), 13, 0, TAU, 24, Color.WHITE, 3.0, true)


func _draw_animal(i: int) -> void:
	## 닭, 젖소 (임시 그림은 왼쪽을 봐요). 배고프면 머리 위에 모이 말풍선
	var w: Dictionary = animals.walkers[i]
	var c: Vector2 = animals.screen_pos(i)
	var pose := "_walk" if w.walking else "_idle"
	var a0: Dictionary = GameState.animals[i] if i < GameState.animals.size() else {}
	var br: String = a0.get("breed", "basic")
	var own: bool = _tex.has(w.kind + "_" + br + pose)
	var tex: Texture2D = _tex[w.kind + "_" + br + pose] if own else _tex[w.kind + pose]
	var tint := Color.WHITE
	if not own:
		var ts: String = GameData.ANIMAL_BREEDS[w.kind].get(br, {}).get("tint", "#ffffff")
		tint = Color.from_hsv(fmod(_time * 0.2 + i * 0.1, 1.0), 0.35, 1.0) if ts == "rainbow" else Color(ts)
	var frames := int(tex.get_width() / 320)
	var frame := int(_time * (6.0 if w.walking else 1.2) + i) % frames
	var hop := absf(sin(_time * 10.0 + i)) * 1.5 if w.walking else 0.0
	if w.walking and float(w.trait.get("walk", 1.0)) > 1.4:
		hop = absf(sin(_time * 12.0 + i)) * 9.0  # 장난꾸러기는 깡충깡충
	var sc := 0.6 if a0.get("state", "") == "baby" else 1.0  # 아기는 작게
	draw_set_transform(c + Vector2(0, -hop), 0.0, Vector2(-sc if w.flip else sc, sc))
	draw_texture_rect_region(tex, Rect2(Vector2(-80, -148), Vector2(160, 160)), Rect2(frame * 320, 0, 320, 320), tint)
	draw_set_transform(Vector2.ZERO)
	if i >= GameState.animals.size():
		return
	var a: Dictionary = GameState.animals[i]
	var top := (58.0 if w.kind == "chicken" else 92.0) * sc
	# 희귀종은 반짝반짝
	if int(GameData.ANIMAL_BREEDS[w.kind].get(br, {}).get("rare", 0)) > 0:
		for k in 3:
			var ph := _time * 1.7 + k * 2.1 + i
			var sp := c + Vector2(cos(ph) * 34.0, -top * 0.6 + sin(ph * 1.3) * 22.0)
			var r := 4.0 + 3.0 * absf(sin(ph * 2.0))
			draw_line(sp - Vector2(r, 0), sp + Vector2(r, 0), Color(1, 0.95, 0.5, 0.9), 2.0)
			draw_line(sp - Vector2(0, r), sp + Vector2(0, r), Color(1, 0.95, 0.5, 0.9), 2.0)
	# 달걀/우유 말풍선은 닭장/축사 위에만 띄워요. 동물 위에는 배고플 때만
	var b := c + Vector2(-24, -top - 52 + sin(_time * 3.0 + i) * 3.0)
	if a.state == "hungry":
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(48, 56)), false, Color(1, 1, 1, 0.85))
		draw_texture_rect(_tex.icon_seed, Rect2(b + Vector2(7, 4), Vector2(34, 34)), false)


func _draw_lab_bubble(c: Vector2) -> void:
	## 연구소 위: 연구 중이면 플라스크와 남은 시간, 새 연구가 있으면 느낌표
	var b := Vector2(c.x - 34, _roof_y("lab", c) - 66 + sin(_time * 3.0) * 4.0)
	var rn: Dictionary = GameState.research_now
	if GameState.skill_scene_pending() != "":
		# 다 된 연구: 금빛 느낌표가 통통 튀어요 (누르면 부엉이 박사 설명)
		var g := b + Vector2(34, 34 - absf(sin(_time * 5.0)) * 10.0)
		draw_circle(g, 32, Color(1, 1, 1, 0.35 + 0.25 * sin(_time * 6.0)))
		draw_circle(g, 27, Color(1.0, 0.76, 0.18))
		draw_arc(g, 27, 0, TAU, 32, Color(0.29, 0.18, 0.13), 3.0, true)
		draw_string(_font, g + Vector2(-30, 16), "!", HORIZONTAL_ALIGNMENT_CENTER, 60, 42, Color.WHITE)
	elif rn.id != "":
		draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
		var left := int(ceil(rn.left))
		draw_string(_font, b + Vector2(0, 42), "%d:%02d" % [left / 60, left % 60], HORIZONTAL_ALIGNMENT_CENTER, 68, 20, Color(0.36, 0.2, 0.1))
	elif GameState.research_ready_count() > 0:
		draw_circle(b + Vector2(34, 34), 26, Color(0.55, 0.75, 1.0))
		draw_arc(b + Vector2(34, 34), 26, 0, TAU, 32, Color(0.29, 0.18, 0.13), 3.0, true)
		draw_string(_font, b + Vector2(4, 50), "!", HORIZONTAL_ALIGNMENT_CENTER, 60, 40, Color.WHITE)


func _draw_home_bubble(home: String, c: Vector2) -> void:
	## 닭장/축사 위: 거둘 게 있으면 반짝 말풍선
	var n := 0
	var product := ""
	for a in GameState.animals:
		var info: Dictionary = GameData.ANIMALS[a.kind]
		if info.home == home and a.state == "ready":
			n += 1
			product = info.product
	if n == 0:
		return
	var b := Vector2(c.x - 34, _roof_y(home, c) - 66 + sin(_time * 3.0) * 4.0)
	draw_texture_rect(_tex.bubble, Rect2(b, Vector2(68, 78)), false)
	draw_texture_rect(_tex["item_" + product], Rect2(b + Vector2(8, 4), Vector2(52, 52)), false)
	draw_string(_font, b + Vector2(44, 70), "%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.36, 0.2, 0.1))


func _draw_ox() -> void:
	## 밭 가는 소 (그림은 왼쪽을 봐요). 걸을 때 뒤뚱, 밭을 갈 때는 흙먼지
	var c: Vector2 = ox.position
	var ob: String = GameState.ox_breed
	var otint := Color.WHITE if _tex.has("ox_" + ob + "_idle") else Color(GameData.OX_BREEDS[ob].tint)
	var tex: Texture2D = _tex.get("ox_" + ob + "_idle", _tex.ox_idle)
	var frames := int(tex.get_width() / 320)
	var frame := int(_time * 1.5) % frames
	var sway := 0.0
	var hop := 0.0
	if ox.walking:
		tex = _tex.get("ox_" + ob + "_walk", _tex.ox_walk)
		frame = int(_time * 6.0) % int(tex.get_width() / 320)
		sway = sin(_time * 6.0) * 0.02
	elif ox.tilling > 0.0:
		# 쟁기질 그림: 프레임이 480 으로 넓어요 (쟁기가 뒤로 나와서). 발은 같은 자리 (160, 296)
		var pt: Texture2D = _tex.get("ox_" + ob + "_plow", _tex.ox_plow)
		var pf := int(_time * 8.0) % int(pt.get_width() / 480)
		for k in 4:
			var a := _time * 3.0 + k * 1.7
			var r := fmod(_time * 30.0 + k * 9.0, 28.0)
			var back := Vector2(-50 if ox.flip else 50, 0)  # 쟁기 쪽에서 흙이 튀어요
			draw_circle(c + back + Vector2(cos(a) * r, -4 - absf(sin(a)) * r * 0.5), 6.0 - r * 0.15, Color(0.55, 0.38, 0.22, 0.6))
		draw_set_transform(c, 0.0, Vector2(-1 if ox.flip else 1, 1))
		draw_texture_rect_region(pt, Rect2(Vector2(-80, -148), Vector2(240, 160)), Rect2(pf * 480, 0, 480, 320), otint)
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(c + Vector2(0, -hop), sway, Vector2(-1 if ox.flip else 1, 1))
	draw_texture_rect_region(tex, Rect2(Vector2(-80, -148), Vector2(160, 160)), Rect2(frame * 320, 0, 320, 320), otint)
	draw_set_transform(Vector2.ZERO)


# ---------- 큰 나무 치우기: 거북 할아버지 트랙터 장면 ----------
# 0 ~ 1.1초: 트랙터가 부릉부릉 다가와요 / 1.1 ~ 2.7초: 영차영차 밀어요 (나무가 흔들리며 기울어요)
# 2.7 ~ 3.6초: 나무가 쿵 넘어가며 사라지고, 트랙터는 뒤로 빠져요

const PUSH_ARRIVE := 1.1
const PUSH_FALL := 2.7


func _push_dir() -> Vector2:
	## 트랙터가 나무로 다가오는 쪽 (화면 방향, 나무에서 트랙터 쪽). 숲줄을 가로질러 해달 반대편에서 와요
	var p: Vector2i = GameState.tree_push.tile
	var side := 1 if player.grid_pos.x < p.x + 0.5 else -1
	return Iso.to_screen(Vector2(side, 0)).normalized()


func _draw_pushed_tree(name: String, c: Vector2) -> void:
	var t: float = GameState.tree_push.t
	var away := -_push_dir()
	var lean := 0.0
	var alpha := 1.0
	var shake := 0.0
	if t > PUSH_ARRIVE:
		var k := clampf((t - PUSH_ARRIVE) / (PUSH_FALL - PUSH_ARRIVE), 0.0, 1.0)
		lean = 0.22 * k
		shake = sin(_time * 40.0) * 0.03
	if t > PUSH_FALL:
		var f := clampf((t - PUSH_FALL) / (GameState.TREE_PUSH_TIME - PUSH_FALL), 0.0, 1.0)
		lean = 0.22 + 1.2 * f * f  # 쿵! 넘어가요
		alpha = 1.0 - f
	var rot := (lean + shake) * (1.0 if away.x >= 0.0 else -1.0)
	var tex: Texture2D = _tex[name]
	var size := tex.get_size() * 0.5
	var base := c + Vector2(0, 24)
	draw_set_transform_matrix(Transform2D(rot, base))
	draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, _season_tint(name) * Color(1, 1, 1, alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if t > PUSH_FALL:
		# 넘어진 자리에 먼지 구름
		var f2 := (t - PUSH_FALL) / (GameState.TREE_PUSH_TIME - PUSH_FALL)
		for i in 8:
			var a := i * TAU / 8.0
			var r := 20.0 + f2 * 70.0
			draw_circle(base + Vector2(cos(a) * r, sin(a) * r * 0.45 - 10.0), 16.0 * (1.0 - f2 * 0.6), Color(0.85, 0.78, 0.65, 0.7 * (1.0 - f2)))


func _draw_tractor() -> void:
	var t: float = GameState.tree_push.t
	var tree_c := Iso.tile_center(GameState.tree_push.tile) + Vector2(0, 10)
	var dir := _push_dir()
	var touch := tree_c + dir * 95.0
	var pos := touch
	var alpha := 1.0
	var rumble := sin(_time * 50.0) * 1.5
	if t < PUSH_ARRIVE:
		var k := t / PUSH_ARRIVE
		pos = (tree_c + dir * 260.0).lerp(touch, 1.0 - (1.0 - k) * (1.0 - k))
		alpha = clampf(t * 4.0, 0.0, 1.0)
	elif t < PUSH_FALL:
		pos = touch + (-dir) * 6.0 * sin((t - PUSH_ARRIVE) * 9.0)  # 영차영차
		rumble *= 2.5
	else:
		var f := (t - PUSH_FALL) / (GameState.TREE_PUSH_TIME - PUSH_FALL)
		pos = touch.lerp(touch + dir * 120.0, f)
		alpha = 1.0 - f
	var face_left := dir.x > 0.0  # 트랙터가 오른쪽에서 오면 왼쪽(나무 쪽)을 봐요
	pos.y += rumble
	if _tex.has("tractor"):
		# 진짜 그림: 480x480 프레임(왼쪽을 봄), 바퀴 아래 가운데가 (240, 470). 연기도 그림에 있어요
		var tt: Texture2D = _tex.tractor
		var fr := int(_time * 8.0) % maxi(1, int(tt.get_width() / 480))
		draw_set_transform(pos, 0.0, Vector2(1 if face_left else -1, 1))
		draw_texture_rect_region(tt, Rect2(Vector2(-120, -235), Vector2(240, 240)), Rect2(fr * 480, 0, 480, 480), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		_draw_tractor_placeholder(pos, face_left, alpha)
		# 배기구 연기
		for i in 4:
			var ph := fmod(_time * 1.6 + i * 0.25, 1.0)
			var back := 46.0 if face_left else -46.0
			draw_circle(pos + Vector2(back + (back * 0.3) * ph, -118.0 - ph * 60.0), 7.0 + ph * 10.0, Color(0.9, 0.9, 0.9, (1.0 - ph) * 0.6 * alpha))
	# 말풍선 글자: 할아버지 "영차~!", 해달 "힘내요, 할아버지!"
	if t > 0.4 and t < PUSH_FALL + 0.4:
		_shout(pos + Vector2(70, -250), "영차~ 영차~!", alpha)
	if t > 0.8 and player.cheering():
		_shout(player.position + Vector2(-70, -180 - player.hop), "힘내요, 할아버지!", 1.0)


func _shout(at: Vector2, text: String, alpha: float) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 28.0
	var r := Rect2(at - Vector2(w * 0.5, 22), Vector2(w, 40))
	draw_rect(r, Color(1, 1, 1, 0.92 * alpha))
	draw_rect(r, Color(0.48, 0.3, 0.19, alpha), false, 3.0)
	draw_string(_font, Vector2(r.position.x + 14, r.position.y + 29), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.29, 0.18, 0.13, alpha))


func _draw_tractor_placeholder(pos: Vector2, face_left: bool, alpha: float) -> void:
	## 임시 트랙터: 빨간 몸통, 큰 뒷바퀴, 앞에 노란 미는 판. 거북 할아버지가 운전석에 앉아 있어요
	var sx := 1.0 if face_left else -1.0
	const S := 1.35  # 조금 크게
	var col := func(c: Color) -> Color: return Color(c.r, c.g, c.b, c.a * alpha)
	draw_set_transform(pos, 0.0, Vector2(sx, 1) * S)
	# 그림자
	draw_set_transform(pos + Vector2(0, 4), 0.0, Vector2(sx, 0.35) * S)
	draw_circle(Vector2.ZERO, 80.0, col.call(Color(0, 0, 0, 0.18)))
	draw_set_transform(pos, 0.0, Vector2(sx, 1) * S)
	# 앞 미는 판
	draw_rect(Rect2(-92, -58, 14, 56), col.call(Color("#f2c230")))
	draw_rect(Rect2(-92, -58, 14, 56), col.call(Color("#7a4c30")), false, 3.0)
	draw_rect(Rect2(-80, -34, 14, 8), col.call(Color("#555555")))
	# 엔진 덮개 + 몸통
	draw_rect(Rect2(-68, -64, 70, 40), col.call(Color("#e0483a")))
	draw_rect(Rect2(-68, -64, 70, 40), col.call(Color("#7a2a20")), false, 3.0)
	draw_rect(Rect2(-6, -78, 56, 54), col.call(Color("#e0483a")))
	draw_rect(Rect2(-6, -78, 56, 54), col.call(Color("#7a2a20")), false, 3.0)
	draw_rect(Rect2(-60, -58, 10, 10), col.call(Color("#fff1b0")))  # 앞등
	# 배기구
	draw_rect(Rect2(40, -118, 8, 42), col.call(Color("#555555")))
	# 거북 할아버지 (운전석)
	var tex: Texture2D = _tex.turtle_idle
	var frames := int(tex.get_width() / 320)
	var frame := int(_time * 1.5) % frames
	draw_set_transform(pos + Vector2(sx * 22.0, -52.0) * S, 0.0, Vector2(-sx * 0.72, 0.72) * S)
	draw_texture_rect_region(tex, Rect2(Vector2(-80, -148), Vector2(160, 160)), Rect2(frame * 320, 0, 320, 320), Color(1, 1, 1, alpha))
	draw_set_transform(pos, 0.0, Vector2(sx, 1) * S)
	# 운전석 앞 가림판 (거북 배를 살짝 가려서 앉은 것처럼)
	draw_rect(Rect2(-6, -50, 56, 26), col.call(Color("#e0483a")))
	draw_rect(Rect2(-6, -50, 56, 26), col.call(Color("#7a2a20")), false, 3.0)
	# 바퀴: 앞은 작게, 뒤는 크게 (돌아가는 바퀴살)
	var spin := _time * 8.0
	for w in [[Vector2(-48, -16), 18.0], [Vector2(30, -26), 30.0]]:
		var wc: Vector2 = w[0]
		var wr: float = w[1]
		draw_circle(wc, wr, col.call(Color("#2b2b2b")))
		draw_circle(wc, wr * 0.55, col.call(Color("#f2c230")))
		for k in 3:
			var a := spin + k * TAU / 3.0
			draw_line(wc, wc + Vector2(cos(a), sin(a)) * wr * 0.5, col.call(Color("#7a4c30")), 3.0)
	draw_set_transform(Vector2.ZERO)


func _draw_player() -> void:
	if player.swimming():
		_draw_player_swim()
		return
	# 해달 시트: 프레임 320x320(2배) -> 화면에 160x160, 발 위치 (80,148)
	# 아직 그림이 없는 동작(요리)은 서 있는 그림으로 대신해요
	var tex: Texture2D = _tex.get("otter_" + player.anim, _tex.otter_idle_front)
	if player.anim == "cheer_front" and not _tex.has("otter_cheer_front"):
		tex = _tex.otter_idle_front  # 응원 그림이 오기 전에는 서서 폴짝
	var frames := int(tex.get_width() / 320)
	var frame: int = player.anim_frame % frames
	var src := Rect2(frame * 320, 0, 320, 320)
	var hop: float = player.hop
	draw_set_transform(player.position + Vector2(0, -hop), 0.0, Vector2(-1 if player.flip else 1, 1))
	draw_texture_rect_region(tex, Rect2(Vector2(-80, -148), Vector2(160, 160)), src)
	draw_set_transform(Vector2.ZERO)
	if player.is_spraying():
		_draw_water_jet()
	if GameState.fishing.phase != "":
		_draw_fishing_rod()


func _draw_player_swim() -> void:
	## 물속: 해달답게 배영으로 동동, 배 위에 조개 하나 (2026-12-02 사용자)
	## 그림(otter_swim, 320x320 프레임)이 오면 그걸 쓰고, 그 전엔 서 있는 그림을 눕혀서 그려요 [임시]
	var pos: Vector2 = player.position
	var bob := sin(_time * 2.6) * 3.0
	var moving: bool = player.anim.begins_with("walk")
	var side := -1.0 if player.flip else 1.0
	var wcol: Color = WATER_COLORS["sea" if GameState.tiles.get(Iso.tile_of(player.grid_pos), {}).get("ground", "") == "sea" else "water"][0]
	# 몸 둘레 물결
	draw_set_transform(pos + Vector2(0, 6), 0.0, Vector2(1.0, 0.4))
	for i in 2:
		var ring := fmod(_time * 0.7 + i * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 46.0 + ring * 30.0, 0, TAU, 32, Color(1, 1, 1, 0.55 * (1.0 - ring)), 3.0, true)
	draw_set_transform(Vector2.ZERO)
	if _tex.has("otter_swim"):
		var st: Texture2D = _tex.otter_swim
		var frames := int(st.get_width() / 320)
		var fr := int(_time * 4.0) % maxi(1, frames)
		draw_set_transform(pos + Vector2(0, bob), 0.0, Vector2(side, 1))
		draw_texture_rect_region(st, Rect2(Vector2(-80, -112), Vector2(160, 160)), Rect2(fr * 320, 0, 320, 320))
		draw_set_transform(Vector2.ZERO)
		_ellipse(pos + Vector2(0, 30 + bob * 0.5), 66, 13, Color(wcol, 0.6))  # 몸 아래쪽이 물에 살짝 잠겨요
	else:
		# 서 있는 그림을 옆으로 눕혀요: 머리는 가는 쪽, 배는 하늘로
		var tex: Texture2D = _tex.otter_idle_front
		var rot := -PI * 0.5 * side + sin(_time * 1.8) * 0.06
		draw_set_transform(pos + Vector2(0, -6 + bob), rot, Vector2(0.9, 0.9))
		draw_texture_rect_region(tex, Rect2(Vector2(-80, -100), Vector2(160, 160)), Rect2(0, 0, 320, 320))
		draw_set_transform(Vector2.ZERO)
		# 물에 잠긴 아래쪽: 반투명 물 덮개
		_ellipse(pos + Vector2(0, 14 + bob * 0.5), 78, 18, Color(wcol, 0.75))
		# 배 위의 조개 (부채꼴 조개껍데기)
		var cp := pos + Vector2(4 * side, -14 + bob)
		var shell := PackedVector2Array([cp + Vector2(0, 8)])
		for i in 9:
			var a := PI + PI * i / 8.0
			shell.append(cp + Vector2(cos(a) * 15.0, sin(a) * 12.0))
		draw_colored_polygon(shell, Color("#f6d2b8"))
		for i in 5:
			var a2 := PI + PI * (i + 0.5) / 5.0
			draw_line(cp + Vector2(0, 6), cp + Vector2(cos(a2) * 13.0, sin(a2) * 10.0), Color("#d89a80"), 2.0, true)
		draw_polyline(shell, Color("#b87860"), 2.0, true)
	# 헤엄칠 때 발장구 물보라
	if moving:
		for i in 3:
			var k := fmod(_time * 3.0 + i / 3.0, 1.0)
			draw_circle(pos + Vector2(-side * (54 + k * 18), 2 - k * 10 + i * 3), 5.0 * (1.0 - k), Color(1, 1, 1, 0.8))


func _draw_fishing_rod() -> void:
	## 낚시 중: 해달 앞발의 낚싯대와 연못에 뜬 찌 (입질이면 쏙 잠겨요)
	var side := -1.0 if player.flip else 1.0
	var tip: Vector2
	if player.anim == "fish_front":
		# 그림 속 낚싯대 끝 (프레임마다 조금씩 달라요)
		var tips := [Vector2(60, -90), Vector2(62, -86), Vector2(64, -88), Vector2(76, -110)]
		var o: Vector2 = tips[player.anim_frame % 4]
		tip = player.position + Vector2(o.x * side, o.y - player.hop)
	else:
		var paw: Vector2 = player.position + Vector2(24 * side, -62 - player.hop)
		tip = paw + Vector2(70 * side, -78)
		draw_line(paw, tip, Color("#6a4028"), 5.0, true)
		draw_line(paw, paw + (tip - paw) * 0.3, Color("#3a2418"), 7.0, true)
	var ph: String = GameState.fishing.phase
	if ph in ["ready", "got", "miss"]:
		draw_line(tip, tip + Vector2(0, 40), Color(1, 1, 1, 0.8), 2.0, true)  # 줄만 늘어져 있어요
		return
	var b: Vector2 = Iso.tile_center(GameState.fishing.tile) + Vector2(0, -6)
	var sink := 0.0
	if ph == "bite":
		sink = 9.0 + sin(_time * 40.0) * 2.0
	elif ph == "reel":
		b += Vector2(sin(_time * 9.0) * 14.0, 0)
		sink = 6.0
	else:
		b.y += sin(_time * 4.0) * 2.0
	var mid := (tip + b) * 0.5 + Vector2(0, 30)
	var pts := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		pts.append(tip.lerp(mid, k).lerp(mid.lerp(b, k), k))
	draw_polyline(pts, Color(1, 1, 1, 0.85), 2.0, true)
	draw_set_transform(b + Vector2(0, 4), 0.0, Vector2(1.0, 0.45))
	var ring := fmod(_time * 1.5, 1.0)
	draw_arc(Vector2.ZERO, 10.0 + ring * 22.0, 0, TAU, 28, Color(1, 1, 1, 0.8 * (1.0 - ring)), 2.5, true)
	draw_set_transform(Vector2.ZERO)
	if sink < 8.0:
		draw_circle(b + Vector2(0, sink), 7.0, Color.WHITE)
		draw_circle(b + Vector2(0, sink - 4), 6.0, Color("#e8483c"))
	else:
		draw_circle(b + Vector2(0, 3), 4.0, Color("#e8483c"))


func _draw_water_jet() -> void:
	## 해달 입에서 밭까지 포물선으로 날아가는 물줄기 (물대포!)
	var mouth: Vector2 = player.position + Vector2(-28 if player.flip else 28, -60 - player.hop)
	var goal: Vector2 = player.water_target + Vector2(0, 4)
	var top := (mouth + goal) * 0.5 + Vector2(0, -90)  # 포물선 꼭대기
	var pts := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		pts.append(mouth.lerp(top, t).lerp(top.lerp(goal, t), t))
	# 굵은 물줄기: 진한 테두리 -> 밝은 물 -> 하이라이트
	var wob := sin(_time * 30.0) * 1.5
	draw_polyline(pts, Color(0.2, 0.5, 0.85, 0.95), 20.0 + wob, true)
	draw_polyline(pts, Color(0.55, 0.85, 1.0, 1.0), 14.0 + wob, true)
	draw_polyline(pts, Color(0.92, 0.98, 1.0, 0.9), 4.0, true)
	# 물줄기를 따라 흘러가는 물방울
	for i in 10:
		var t := fmod(i / 10.0 + _time * 2.5, 1.0)
		var p := mouth.lerp(top, t).lerp(top.lerp(goal, t), t) + Vector2(sin(i * 2.3) * 9.0, cos(i * 1.7) * 7.0)
		draw_circle(p, 6.0, Color(0.2, 0.5, 0.85, 0.9))
		draw_circle(p, 4.5, Color(0.75, 0.93, 1.0, 1.0))
	# 밭에 닿는 곳: 물보라와 퍼지는 물결
	for k in 7:
		var a := _time * 8.0 + k * 0.9
		var sp := goal + Vector2(cos(a) * 26.0, -absf(sin(a * 1.3)) * 30.0)
		draw_circle(sp, 6.0, Color(0.2, 0.5, 0.85, 0.9))
		draw_circle(sp, 4.5, Color(0.8, 0.95, 1.0, 1.0))
	var ring := fmod(_time * 2.0, 1.0)
	draw_set_transform(goal, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, 14.0 + ring * 30.0, 0, TAU, 32, Color(0.85, 0.95, 1.0, 1.0 - ring), 4.0, true)
	draw_set_transform(Vector2.ZERO)
