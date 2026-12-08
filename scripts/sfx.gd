extends Node
## 효과음과 배경 음악 (자동 로드: Sfx). Sfx.play("harvest") 처럼 써요.
## 효과음은 assets/sfx/<이름>.wav, 음악은 assets/music/bgm_<이름>.ogg 예요.
## 음악 고르는 순서: 장면 곡(bgm_prologue/festival) > 밤(bgm_night) > 비(bgm_rain) > 농장 곡(bgm_farm) > 계절(bgm_<계절>, 옛 임시곡).
## 파일이 없는 곡은 건너뛰어요. 그래서 새 곡은 같은 이름으로 assets/music 에 넣기만 하면 돼요.
## 켜고 끄기, 크기는 user://settings.cfg 에 따로 저장해요 (새 게임을 해도 그대로).

const NAMES := ["plant", "water", "clear", "harvest", "levelup", "click", "cook", "nope", "coin", "reward", "chicken", "cow", "eat", "buy", "place", "pop", "page", "chime", "fert", "talk", "build", "cook_done", "bird"]
const SETTINGS_PATH := "user://settings.cfg"
const MUSIC_DB := -14.0  # 음악은 효과음보다 작게
const FADE_SECONDS := 2.0
const AMBIENT_DB := -20.0  # 새소리는 아주 작게
const RAIN_DB := -12.0  # 장마 비 (거센 소리)는 음악 위로 잘 들리게
const RAIN_SOFT_DB := -16.0  # 보통 비는 토독토독 잔잔하게 (2026-12-08 사용자)
## 말할 때 "뽀로롱" 음높이: 큰 동물은 낮게, 작은 동물은 높게
const TALK_PITCH := {"turtle": 0.72, "owl": 0.82, "beaver": 0.9, "chef": 1.0, "raccoon": 1.08, "otter": 1.15, "seagull": 1.25, "squirrel": 1.4}

## 지금 화면에 맞는 장면 곡 이름 (HUD 가 정해요). "" 이면 날씨/밤/계절 곡

var music_on := true
## UI 글씨 크기 (설정): 0 보통, 1 크게, 2 아주 크게. 폰 화면에서 읽기 좋게 '크게'가 기본
const UI_SIZE_NAMES := ["보통", "크게", "아주 크게"]
const UI_SCALES := [1.0, 1.2, 1.35]
var ui_size := 1
var sfx_on := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []  # 계절이 바뀔 때 겹쳐서 천천히 바꿔요
var _music_now := 0
var _track := ""
var scene_music := ""
var _has_track := {}
var _rain: AudioStreamPlayer
var _rain_streams := {}  # "heavy": 장마 빗소리, "soft": 토독토독 빗소리
var _rain_kind := ""
var _bird_wait := 6.0
var _fade := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for n in NAMES:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 6:  # 소리가 겹쳐도 끊기지 않도록 여러 개
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)
	_rain = AudioStreamPlayer.new()
	_rain_streams = {"heavy": _loop_wav("res://assets/sfx/rain.wav"), "soft": _loop_wav("res://assets/sfx/rain_soft.wav")}
	add_child(_rain)
	GameState.tile_event.connect(func(_t, kind, _x): play(kind))
	GameState.leveled_up.connect(func(_l, _u): play("levelup"))


func _loop_wav(path: String) -> AudioStream:
	var rs: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if rs is AudioStreamWAV:
		rs.loop_mode = AudioStreamWAV.LOOP_FORWARD
		rs.loop_begin = 0
		rs.loop_end = int(rs.get_length() * rs.mix_rate)
	return rs


func play(name: String, volume_db := -4.0, pitch := 1.0) -> void:
	if not sfx_on or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _process(delta: float) -> void:
	var track := _want_track()
	if track != _track:
		_switch_music(track)
	_ambient(delta)
	var cur := _music[_music_now]
	var old := _music[1 - _music_now]
	if _fade > 0.0:
		_fade = maxf(0.0, _fade - delta)
		var k := 1.0 - _fade / FADE_SECONDS
		cur.volume_db = lerpf(-40.0, _music_db(), k)
		old.volume_db = lerpf(_music_db(), -40.0, k)
		if _fade <= 0.0:
			old.stop()
	else:
		cur.volume_db = _music_db()
	if music_on and not cur.playing and cur.stream != null:
		cur.play()
	elif not music_on and cur.playing:
		cur.stop()


func _music_db() -> float:
	return MUSIC_DB if music_on else -80.0


func talk(who: String) -> void:
	## 대사 한 줄이 나올 때: 말하는 동물 목소리 (해설이면 종이 넘기는 소리)
	var key := who.get_slice(":", 0)
	if TALK_PITCH.has(key):
		play("talk", -9.0, TALK_PITCH[key])
	else:
		play("page", -8.0)


func _exists(name: String) -> bool:
	if not _has_track.has(name):
		_has_track[name] = ResourceLoader.exists("res://assets/music/bgm_%s.ogg" % name)
	return _has_track[name]


func _want_track() -> String:
	if scene_music != "" and _exists(scene_music):
		return scene_music
	if GameState.is_night() and _exists("night"):
		return "night"
	if GameState.current_weather() == "rain" and _exists("rain"):
		return "rain"
	if _exists("farm"):
		return "farm"  # 계절 상관없이 쓰는 큰 농장 곡
	return GameState.current_season()


func _ambient(delta: float) -> void:
	## 비 오는 날엔 빗소리 (장마는 거세게, 보통 비는 토독토독), 맑은 낮엔 가끔 새소리 (효과음 켜기/끄기를 따라요)
	var weather := GameState.current_weather()
	var want_rain := sfx_on and weather == "rain" and scene_music == ""
	var kind := "heavy" if GameState.is_monsoon() or _rain_streams.get("soft") == null else "soft"
	if kind != _rain_kind:
		_rain_kind = kind
		_rain.stop()
		_rain.stream = _rain_streams[kind]
		_rain.volume_db = RAIN_DB if kind == "heavy" else RAIN_SOFT_DB
	if want_rain and not _rain.playing:
		_rain.play()
	elif not want_rain and _rain.playing:
		_rain.stop()
	_bird_wait -= delta
	if _bird_wait <= 0.0:
		_bird_wait = randf_range(8.0, 20.0)
		if weather == "sunny" and scene_music == "" and not GameState.is_night() and GameState.current_season() != "winter":
			play("bird", AMBIENT_DB + 2.0, randf_range(0.85, 1.2))


func _switch_music(track: String) -> void:
	var path := "res://assets/music/bgm_%s.ogg" % track
	if not _exists(track):
		return
	_track = track
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	var first := _music[_music_now].stream == null
	_music_now = 1 - _music_now
	var m := _music[_music_now]
	m.stream = stream
	m.volume_db = -40.0
	if music_on:
		m.play()
	_fade = 0.01 if first else FADE_SECONDS


func set_music(on: bool) -> void:
	music_on = on
	_save_settings()


func set_sfx(on: bool) -> void:
	sfx_on = on
	_save_settings()


func ui_scale() -> float:
	return UI_SCALES[clampi(ui_size, 0, UI_SCALES.size() - 1)]


func set_ui_size(idx: int) -> void:
	ui_size = clampi(idx, 0, UI_SCALES.size() - 1)
	_save_settings()


func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		music_on = bool(cf.get_value("sound", "music", true))
		sfx_on = bool(cf.get_value("sound", "sfx", true))
		ui_size = int(cf.get_value("ui", "size", 1))


func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("sound", "music", music_on)
	cf.set_value("sound", "sfx", sfx_on)
	cf.set_value("ui", "size", ui_size)
	cf.save(SETTINGS_PATH)
