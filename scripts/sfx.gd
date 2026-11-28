extends Node
## 효과음 재생기 (자동 로드: Sfx). Sfx.play("harvest") 처럼 써요.
## 소리 파일은 assets/sfx/<이름>.wav 예요.

const NAMES := ["plant", "water", "clear", "harvest", "levelup", "click", "cook", "nope"]
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for n in NAMES:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 6:  # 소리가 겹쳐도 끊기지 않도록 여러 개
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	GameState.tile_event.connect(func(_t, kind, _x): play(kind))
	GameState.leveled_up.connect(func(_l, _u): play("levelup"))


func play(name: String, volume_db := -4.0) -> void:
	if not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()
