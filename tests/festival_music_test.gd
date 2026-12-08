extends Node
## 축제 창을 열면 축제 곡이 나오고, 닫으면 농장 곡으로 돌아오는지 + 보통 비는 잔잔한 빗소리 (2026-12-08)
## xvfb-run -a godot --rendering-driver opengl3 --path . res://tests/festival_music_test.tscn (peak 가 0 이면 소리가 멈춘 것)

const GameData = preload("res://scripts/game_data.gd")


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


var _cap: AudioEffectCapture


func _peak() -> float:
	var n := _cap.get_frames_available()
	var buf := _cap.get_buffer(n)
	var mx := 0.0
	for f in buf:
		mx = maxf(mx, maxf(absf(f.x), absf(f.y)))
	return mx


func _dump(tag: String) -> void:
	var s = Sfx
	print(tag, " frames=", _cap.get_frames_available(), " peak=%.4f" % _peak())
	var info := []
	for m in s._music:
		info.append("[%s playing=%s db=%.1f pos=%.2f]" % [m.stream.resource_path.get_file() if m.stream else "null", m.playing, m.volume_db, m.get_playback_position()])
	print(tag, " track=", s._track, " scene=", s.scene_music, " now=", s._music_now, " ", " ".join(info), " music_on=", s.music_on, " paused=", get_tree().paused,
		" bus_mute=", AudioServer.is_bus_mute(0), " bus_db=", AudioServer.get_bus_volume_db(0))


func _ready() -> void:
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 2.0
	AudioServer.add_bus_effect(0, _cap)
	var gs = GameState
	gs.reset_game()
	gs.intro_seen = true
	gs.turtle_met = true
	gs.tutorial_over = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	for t in GameData.FEATURE_TIPS:
		gs.tips_done[t.id] = true
	gs.level = 8
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	hud._title.visible = false
	var today: int = gs.day_index()
	for dd in range(today, today + 400):
		if gs.month_day_of(dd).x == 4:
			gs.time_offset += dd * GameData.SECONDS_PER_DAY + 1.0 - gs.world_seconds()
			break
	await _wait(3.0)
	_dump("before")
	hud._fest_btn.pressed.emit()
	for i in 6:
		await _wait(0.5)
		_dump("open%d" % i)
	hud._fest_layer.visible = false
	for i in 6:
		await _wait(0.5)
		_dump("closed%d" % i)
	gs.test_weather = "rain"
	await _wait(1.0)
	print("rain kind=", Sfx._rain_kind, " playing=", Sfx._rain.playing, " db=", Sfx._rain.volume_db, " monsoon=", gs.is_monsoon())
	get_tree().quit()
