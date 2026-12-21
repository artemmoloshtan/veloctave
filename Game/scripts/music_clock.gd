class_name MusicClock
extends Node
## Owns the song. Musical events come from the audio playback clock,
## corrected for mix timing and output latency (Godot "sync with audio" method).
## Race physics never reads this clock to move anything.

signal beat(index: int)
signal cue(event: String, beat: int)

var bpm := 115.0
var beats_per_bar := 4
var first_downbeat := 0.0
var calibration := 0.0          # user offset in seconds ([ and ] keys)
var beat_len := 60.0 / 115.0
var cues: Array = []
var fired := {}

var player: AudioStreamPlayer
var stream_len := 0.0
var virtual_time := false       # used by headless tests; advances with delta
var playing := false
var paused := false

var time := 0.0                 # seconds since song start, unwrapped across loops
var beat_f := -1.0
var _vt := 0.0
var _last_pos := 0.0
var _loops := 0
var _last_beat := -1
var _wall_t := 0.0
var _stall := 0.0

# Impact ducking
var ducking_enabled := true
var duck := 0.0
var lowpass: AudioEffectLowPassFilter
var music_bus := -1
var muted := false
var fade := 0.0                  # 0 = full volume, 1 = silent
var fading := false
var trim_db := 0.0


func setup(music_cfg: Dictionary, cue_list: Array) -> void:
	bpm = float(music_cfg.get("bpm", 115.0))
	beats_per_bar = int(music_cfg.get("beats_per_bar", 4))
	first_downbeat = float(music_cfg.get("first_downbeat_seconds", 0.0))
	beat_len = 60.0 / bpm
	# The song is mastered very loud (about -5.5 LUFS); gain_db brings it to the game's level.
	trim_db = float(music_cfg.get("gain_db", 0.0))
	cues = cue_list
	_setup_bus()
	player = AudioStreamPlayer.new()
	player.name = "Music"
	player.bus = "Music"
	var stream: AudioStream = load(String(music_cfg["file"]))
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = bool(music_cfg.get("loop", true))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = bool(music_cfg.get("loop", true))
	elif stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	player.stream = stream
	stream_len = stream.get_length()
	add_child(player)


func _setup_bus() -> void:
	music_bus = AudioServer.get_bus_index("Music")
	if music_bus == -1:
		AudioServer.add_bus()
		music_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_bus, "Music")
		AudioServer.set_bus_send(music_bus, "Master")
	lowpass = AudioEffectLowPassFilter.new()
	lowpass.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(music_bus, lowpass)


func reset() -> void:
	if player:
		player.stop()
		player.stream_paused = false
	playing = false
	paused = false
	fired.clear()
	time = 0.0
	beat_f = (0.0 - first_downbeat - calibration) / beat_len
	_vt = 0.0
	_last_pos = 0.0
	_loops = 0
	_last_beat = -1
	_wall_t = 0.0
	_stall = 0.0
	duck = 0.0
	fade = 0.0
	fading = false
	_apply_mix()


func start() -> void:
	reset()
	playing = true
	if player and not virtual_time:
		player.play(0.0)


## Countdown build-up: the song's opening plays quietly through a closed low-pass that opens
## as the lights fill (set_preroll_level 0..1). On GO, start() restarts the song from its first
## beat at full volume, so the race clock and every beat cue stay exactly where they were.
func preroll(from_t: float) -> void:
	reset()
	if player and not virtual_time:
		player.play(from_t)
	set_preroll_level(0.0)


func set_preroll_level(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if lowpass:
		lowpass.cutoff_hz = 320.0 * pow(6000.0 / 320.0, k)
	if player:
		player.volume_db = linear_to_db(lerpf(0.03, 0.5, k * k)) + trim_db


## Title-screen preview: play from a point in the song, quieter, no race clock.
func preview(from_t: float) -> void:
	reset()
	if player and not virtual_time:
		player.play(from_t)
		player.volume_db = -9.0 + trim_db
	playing = false


func set_paused(p: bool) -> void:
	paused = p
	if player:
		player.stream_paused = p


func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(music_bus, m)


func start_fade() -> void:
	fading = true


func trigger_duck() -> void:
	if ducking_enabled:
		duck = 1.0


func update(dt: float) -> void:
	if not playing or paused:
		return
	var t: float
	if virtual_time:
		_vt += dt
		t = _vt
	else:
		var pos := player.get_playback_position()
		if pos < _last_pos - 1.0:
			_loops += 1          # the song wrapped around
		_last_pos = pos
		t = pos + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() + _loops * stream_len
		# If no audio device is mixing, fall back to wall time so the race still works.
		_wall_t += dt
		if t <= time + 0.000001:
			_stall += dt
		else:
			_stall = 0.0
		if _stall > 0.5:
			t = _wall_t
	time = maxf(t, time)   # monotonic
	beat_f = (time - first_downbeat - calibration) / beat_len
	var b := floori(beat_f)
	while _last_beat < b:
		_last_beat += 1
		beat.emit(_last_beat)
	for c in cues:
		var key := "%s@%d" % [c["event"], int(c["beat"])]
		if not fired.has(key) and beat_f >= float(c["beat"]):
			fired[key] = true
			cue.emit(String(c["event"]), int(c["beat"]))
	# Ducking recovers over one beat; the finish fade takes one bar.
	duck = maxf(0.0, duck - dt / beat_len)
	if fading:
		fade = minf(1.0, fade + dt / (beat_len * beats_per_bar))
	_apply_mix()


func _apply_mix() -> void:
	if lowpass:
		lowpass.cutoff_hz = 20000.0 * pow(2500.0 / 20000.0, duck)
	if player:
		var vol := -3.0 * duck
		if fade > 0.0:
			vol += linear_to_db(maxf(1.0 - fade, 0.0001))
		player.volume_db = vol + trim_db


func phase() -> float:
	return beat_f - floorf(beat_f)


func beat_time(b: float) -> float:
	return first_downbeat + calibration + b * beat_len


## Signed seconds from the nearest beat for a given song time.
func offset_from_beat(t: float) -> float:
	var b := (t - first_downbeat - calibration) / beat_len
	return (b - roundf(b)) * beat_len


func bar_beat_text() -> String:
	if beat_f < 0.0:
		return "--"
	var b := floori(beat_f)
	return "%d.%d" % [b / beats_per_bar + 1, b % beats_per_bar + 1]


func fired_event(event: String) -> bool:
	for k in fired.keys():
		if String(k).begins_with(event + "@"):
			return true
	return false
