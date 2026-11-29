extends Node
## 효과음과 배경 음악 (자동 로드: Sfx). Sfx.play("harvest") 처럼 써요.
## 효과음은 assets/sfx/<이름>.wav, 음악은 assets/music/bgm_<계절>.ogg 예요.
## 켜고 끄기, 크기는 user://settings.cfg 에 따로 저장해요 (새 게임을 해도 그대로).

const NAMES := ["plant", "water", "clear", "harvest", "levelup", "click", "cook", "nope", "coin", "reward", "chicken", "cow", "eat", "buy", "place", "pop", "page", "chime"]
const SETTINGS_PATH := "user://settings.cfg"
const MUSIC_DB := -14.0  # 음악은 효과음보다 작게
const FADE_SECONDS := 2.0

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
var _season := ""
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
	GameState.tile_event.connect(func(_t, kind, _x): play(kind))
	GameState.leveled_up.connect(func(_l, _u): play("levelup"))


func play(name: String, volume_db := -4.0) -> void:
	if not sfx_on or not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()


func _process(delta: float) -> void:
	var season := GameState.current_season()
	if season != _season:
		_switch_music(season)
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


func _switch_music(season: String) -> void:
	var path := "res://assets/music/bgm_%s.ogg" % season
	if not ResourceLoader.exists(path):
		return
	_season = season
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
