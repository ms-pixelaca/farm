extends Node
## 연못 낚시 스크린샷 (개발용): 연못을 누르고 걸어가서 낚시 창의 단계마다 찍어요. 도감 물고기 탭도.
## xvfb-run godot --rendering-driver opengl3 res://tests/shot_fish.tscn  (SHOT_DIR 폴더에 저장)
var dir := OS.get_environment("SHOT_DIR")
const GameData = preload("res://scripts/game_data.gd")
const Iso = preload("res://scripts/iso.gd")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[GameData.FISH_LEVEL - 1])
	gs._place_buildings()
	gs.test_weather = "sunny"
	for k in GameData.FEATURE_TIPS:
		if k.id != "fishing":
			gs.tips_done[k.get("id", "")] = true
	gs.story_seen = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.book_add("fish", "crucian", 3, 21, true)
	gs.book_add("fish", "carp", 1, 64, true)
	gs.book_add("fish", "shell_bond", 1, 0, true)
	gs.energy = 80
	# 연못이 잘 보이게 공판장을 다른 풀밭으로 옮겨요 (기본 자리는 연못을 가려요)
	for p in [Vector2i(11, 11), Vector2i(12, 12), Vector2i(10, 13), Vector2i(13, 10)]:
		for q in gs.building_cells(p):
			if gs.tiles.has(q) and gs.tiles[q].ground == "grass":
				gs.tiles[q].obstacle = ""
		if gs.move_building("market", p):
			break
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(1.0)
	gs.time_offset += fposmod(200.0 - fposmod(gs.total_seconds, 720.0), 720.0)  # 낮
	# 할아버지 낚싯대 안내 (연못에 화살표)
	await _wait(0.6)
	await _shot("fish_tip")
	gs.tip_mark("fishing")
	# 연못을 누른 것처럼: 걸어가서 낚시 창
	player.go_and_act(gs.pond_tile())
	for i in 60:
		await _wait(0.1)
		if hud._fishing.visible:
			break
	await _wait(0.4)
	await _shot("fish_ready")
	# 창을 연 채 밤이 되면 안내와 목록이 바뀌어야 해요 (2026-12-01 플레이 테스트)
	var h0: String = hud._fishing._hint.text
	var to_night: float = fposmod(600.0 - fposmod(gs.total_seconds, 720.0), 720.0)
	gs.time_offset += to_night
	await _wait(0.3)
	print("RESULT night refresh ", "OK" if hud._fishing._hint.text != h0 and hud._fishing._hint.text.contains("밤") else "FAIL", " | ", hud._fishing._hint.text)
	gs.time_offset -= to_night
	await _wait(0.3)
	var f = hud._fishing
	f._cast()
	f.wait_for = 99.0
	await _wait(0.5)
	await _shot("fish_wait")
	f.t = 0.0
	f.wait_for = 0.05
	f.bite_window = 99.0
	await _wait(0.25)
	await _shot("fish_bite")
	f._tap()
	f.speed = 0.0
	f.needle = 0.3
	await _wait(0.3)
	await _shot("fish_reel")
	f.fish = "catfish"
	f._catch(0.95)
	await _wait(0.6)
	await _shot("fish_got")
	f._miss("아깝다! 큰 녀석이 도망갔어요")
	await _wait(0.3)
	await _shot("fish_miss")
	f.close()
	gs.time_offset += 400.0  # 밤
	gs.act_on_tile(gs.pond_tile())
	await _wait(0.5)
	await _shot("fish_night_ready")
	f.close()
	hud._open_book()
	hud._book_tab = "fish"
	hud._book_sel = "catfish"
	hud._fill_book()
	await _wait(0.4)
	await _shot("fish_book")
	hud._book_layer.visible = false
	# 서쪽 바닷가: 걸어가서 바다 낚시
	gs.time_offset += fposmod(200.0 - fposmod(gs.total_seconds, 720.0), 720.0)
	player.go_and_act(gs.sea_tile())
	for i in 120:
		await _wait(0.1)
		if hud._fishing.visible:
			break
	await _wait(0.6)
	await _shot("sea_ready")
	f._cast()
	f.wait_for = 0.05
	f.bite_window = 99.0
	await _wait(0.3)
	await _shot("sea_bite")
	f.fish = "crab"
	f._tap()
	f._catch(0.7)
	await _wait(0.6)
	await _shot("sea_got")
	f.close()
	await _wait(0.5)
	player._set_zoom(0.55)
	player.grid_pos = Vector2(5.5, 14.5)
	await _wait(1.0)
	await _shot("coast_overview")
	player._set_zoom(1.0)
	Sfx.set_ui_size(2)
	hud.set_ui_size(2)
	gs.act_on_tile(gs.pond_tile())
	await _wait(0.4)
	f._cast()
	f.wait_for = 99.0
	f.t = 0.0
	f.wait_for = 0.05
	f.bite_window = 99.0
	await _wait(0.2)
	f._tap()
	f.speed = 0.0
	f.needle = 0.5
	await _wait(0.3)
	await _shot("fish_reel_big")
	Sfx.set_ui_size(1)
	gs.reset_game()
	gs.save_game()
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
