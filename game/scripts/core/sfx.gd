extends Node
## Sound. Every effect and the background tune are made from simple waves in code when the game starts,
## so there are no audio files and no licences. Silent on a server (no audio device).
## Call Sfx.play("name"). Names: click tick pickup part right wrong fanfare gate pop chat hint hand step join.

const RATE := 16000
var enabled := false
var muted := false
var _sounds: Dictionary = {}
var _players: Array = []
var _next := 0
var _music: AudioStreamPlayer
var _music_wanted := false


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--server")
	if not enabled:
		return
	_build_effects()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -17.0
	add_child(_music)
	_build_music.call_deferred()


func play(sound: String, pitch := 1.0) -> void:
	if not enabled or muted or not _sounds.has(sound):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch
	p.play()


func start_music() -> void:
	_music_wanted = true
	if enabled and _music.stream != null and not muted and not _music.playing:
		_music.play()


func set_muted(value: bool) -> void:
	muted = value
	if not enabled:
		return
	if muted:
		_music.stop()
	elif _music_wanted and _music.stream != null:
		_music.play()


# ---------------------------------------------------------------- synthesis

## notes: [frequency, start seconds, length, volume, shape]. shape: sine, tri, square, noise.
func _make(notes: Array, total: float) -> AudioStreamWAV:
	var n := int(total * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for note in notes:
		_add_note(buf, note[0], note[1], note[2], note[3], note[4] if note.size() > 4 else "sine")
	return _to_stream(buf)


func _add_note(buf: PackedFloat32Array, freq: float, start: float, length: float, vol: float, shape: String) -> void:
	var first := int(start * RATE)
	var count := mini(int(length * RATE), buf.size() - first)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq) + 7
	for i in count:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.006) * exp(-4.0 * t / length)
		var ph := fmod(t * freq, 1.0)
		var v := 0.0
		match shape:
			"sine":
				v = sin(TAU * ph)
			"tri":
				v = 4.0 * absf(ph - 0.5) - 1.0
			"square":
				v = 0.5 if ph < 0.5 else -0.5
			"noise":
				v = rng.randf_range(-1.0, 1.0)
		buf[first + i] += v * env * vol


func _to_stream(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s


func _build_effects() -> void:
	_sounds["click"] = _make([[880, 0, 0.06, 0.4, "sine"]], 0.08)
	_sounds["tick"] = _make([[660, 0, 0.07, 0.35, "tri"]], 0.09)
	_sounds["pickup"] = _make([[988, 0, 0.12, 0.35, "sine"], [1319, 0.07, 0.16, 0.35, "sine"]], 0.25)
	_sounds["part"] = _make([[659, 0, 0.12, 0.3], [830, 0.08, 0.12, 0.3], [988, 0.16, 0.12, 0.3], [1319, 0.24, 0.25, 0.35]], 0.55)
	_sounds["right"] = _make([[523, 0, 0.14, 0.35, "tri"], [659, 0.1, 0.14, 0.35, "tri"], [784, 0.2, 0.3, 0.4, "tri"]], 0.55)
	_sounds["wrong"] = _make([[196, 0, 0.18, 0.25, "square"], [156, 0.15, 0.3, 0.25, "square"]], 0.5)
	_sounds["fanfare"] = _make([[523, 0, 0.2, 0.3, "tri"], [659, 0.14, 0.2, 0.3, "tri"], [784, 0.28, 0.2, 0.3, "tri"], [1047, 0.42, 0.7, 0.4, "tri"], [523, 0.42, 0.7, 0.2, "sine"], [1319, 0.6, 0.6, 0.2, "sine"]], 1.2)
	_sounds["gate"] = _make([[262, 0, 0.3, 0.3, "sine"], [330, 0.12, 0.3, 0.3, "sine"], [392, 0.24, 0.3, 0.3, "sine"], [523, 0.36, 0.6, 0.35, "sine"], [1047, 0.4, 0.5, 0.12, "sine"]], 1.0)
	_sounds["pop"] = _make([[700, 0, 0.06, 0.35], [950, 0.05, 0.09, 0.35]], 0.18)
	_sounds["chat"] = _make([[740, 0, 0.05, 0.25, "tri"], [880, 0.05, 0.07, 0.25, "tri"]], 0.15)
	_sounds["hint"] = _make([[784, 0, 0.12, 0.3], [988, 0.1, 0.25, 0.3]], 0.4)
	_sounds["hand"] = _make([[440, 0, 0.08, 0.3, "tri"], [554, 0.07, 0.12, 0.3, "tri"]], 0.22)
	_sounds["step"] = _make([[180, 0, 0.05, 0.12, "noise"]], 0.06)
	_sounds["join"] = _make([[523, 0, 0.1, 0.25], [659, 0.08, 0.16, 0.25]], 0.28)


## A calm looping tune: slow arpeggios over four chords (Am F C G), about 15 seconds.
func _build_music() -> void:
	var chords := [[220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [261.6, 329.6, 392.0], [196.0, 246.9, 293.7]]
	var beat := 0.5
	var total := chords.size() * 8 * beat
	var buf := PackedFloat32Array()
	buf.resize(int(total * RATE))
	for c in chords.size():
		var t0: float = c * 8 * beat
		_add_note(buf, chords[c][0] / 2.0, t0, 8 * beat, 0.30, "sine")
		for k in 8:
			var f: float = chords[c][[0, 1, 2, 1, 2, 1, 0, 1][k]] * 2.0
			_add_note(buf, f, t0 + k * beat, beat * 1.8, 0.22, "tri")
	var s := _to_stream(buf)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = buf.size()
	_music.stream = s
	if _music_wanted and not muted:
		_music.play()
