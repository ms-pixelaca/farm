extends Node
## 거북 할아버지가 건물·밭 사이에 갇혀도 빠져나오는지 보는 시험 + 스크린샷
## xvfb-run godot --rendering-driver opengl3 tests/shot_turtle.tscn  (SHOT_DIR 폴더에 저장)

const Iso = preload("res://scripts/iso.gd")
const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")
var fails := 0


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.add_xp(GameData.LEVEL_XP[6])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_seen = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var turtle = main.get_node("Turtle")
	var player = main.get_node("Player")
	await _wait(0.5)
	var home: Vector2i = gs.turtle_home()
	# 1) 둘레 8칸이 모두 밭인 칸에 가두기
	var cage := home + Vector2i(0, 3)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var t = gs.get_tile(cage + Vector2i(dx, dy))
			t.obstacle = ""
			t.crop = ""
			t.ground = "grass" if dx == 0 and dy == 0 else "soil"
	turtle.grid_pos = Vector2(cage) + Vector2(0.5, 0.5)
	turtle._path = []
	turtle._rest = 0.1
	await _wait(1.5)
	print("hold=", turtle.hold)
	_check("밭에 갇힘", turtle, cage)
	# 2) 할아버지가 선 자리에 건물 짓기
	var under: Vector2i = Iso.tile_of(turtle.grid_pos)
	gs._set_building("coop", under - Vector2i(1, 1))
	await _wait(1.5)
	_check("발밑에 건물", turtle, under)
	# 3) 건물 바로 뒤(가려지는 칸)에서 쉬지 않기
	var hid := 0
	for i in 40:
		await _wait(0.5)
		if turtle._rest > 0.0 and gs.tile_hidden(Iso.tile_of(turtle.grid_pos)):
			hid += 1
	print("가려진 칸에서 쉰 횟수: ", hid)
	if hid > 0:
		fails += 1
	player.grid_pos = turtle.grid_pos + Vector2(2, 2)
	player.position = Iso.to_screen(player.grid_pos)
	await _wait(1.0)
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/turtle_free.png" % dir)
	print("RESULT fails=", fails)
	get_tree().quit(fails)


func _check(name: String, turtle, bad: Vector2i) -> void:
	var p: Vector2i = Iso.tile_of(turtle.grid_pos)
	var ok: bool = p != bad and GameState.npc_can_stand(p, false) and turtle._flood(p, false, p, 3).size() >= 3
	print(name, ": ", "OK " if ok else "FAIL ", p)
	if not ok:
		fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
