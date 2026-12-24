extends Node
## Music playlist and sound effects. Lives outside the scenes, so music never restarts
## when the game goes from the menu to the apartment and back.

const TRACKS: Array[String] = ["home", "window", "evening"]

var _music: AudioStreamPlayer
var _track := 0
var _pool: Array[AudioStreamPlayer] = []
var _loops := {}
var _cache := {}
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_music.finished.connect(func() -> void: _wait = 2.5)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_pool.append(p)
	_play_track(0)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_play_track(_track + 1)


func _play_track(i: int) -> void:
	_track = i % TRACKS.size()
	_music.stream = load("res://assets/music/%s.ogg" % TRACKS[_track])
	_music.play()


func music_position() -> float:
	return _music.get_playback_position()


func _stream(n: String) -> AudioStream:
	if not _cache.has(n):
		_cache[n] = load("res://assets/sfx/%s.wav" % n)
	return _cache[n]


func play(n: String, volume := 1.0, pitch_spread := 0.0) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = _stream(n)
			p.volume_db = linear_to_db(maxf(volume, 0.0001))
			p.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
			p.play()
			return


## Looping sounds are keyed: the same key never plays twice.  volume 0 stops it softly.
func loop(key: String, n: String, volume: float) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p == null:
		if volume <= 0.0:
			return
		p = AudioStreamPlayer.new()
		p.bus = "Sfx"
		var s: AudioStreamWAV = _stream(n).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[key] = p
	if p.has_meta("target") and is_equal_approx(p.get_meta("target"), volume):
		return
	p.set_meta("target", volume)
	if p.has_meta("tween"):
		(p.get_meta("tween") as Tween).kill()
	var t := create_tween()
	p.set_meta("tween", t)
	t.tween_property(p, "volume_db", linear_to_db(maxf(volume, 0.001)), 0.5)
	if volume <= 0.0:
		_loops.erase(key)
		t.tween_callback(p.queue_free)


func stop_loops() -> void:
	for k: String in _loops.keys():
		loop(k, "", 0.0)
