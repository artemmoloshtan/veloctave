class_name Sfx
extends Node
## Sound effects, version 2. All synthesized for the game by tools/make_sfx.py (audio/sfx/*.ogg).
##
## Engine (after the WipEout Omega approach): six loops rendered at 0, 25, 50, 75, 100 and
## 125 % of top speed. The two nearest the current engine speed play together with an
## equal-power crossfade, both bent to one continuous pitch curve, so the sound changes
## character with speed rather than one loop being stretched. The engine speed spools with
## inertia (faster up than down). Live processing on the Engine bus follows the pod's state:
##   low-pass   closes when you lift off the throttle, opens fully on boost
##   distortion rises with throttle and speed, more on boost
##   EQ         the low end thins out in the air (no ground effect) and fills in on the deck
## engine_strain (the growl under load with a fast tremolo) fades in while accelerating.
## Above half of top speed the pitch climbs slowly and the loops turn from growl to a smooth jet
## roar; the strain layer and the grit fade out there.
## Other loops: wind (body) and air (top-speed hiss), afterburner roar while boosting or on a
## pad, the airbrakes' air rush (with a "pff" as they open), and the R03-B field hum on the side
## you are close to.
##
## Space: one-shots and the engine go through the SfxSpace bus, whose reverb and slapback echo
## follow the surroundings: short and bright among the Megacity towers, longer and darker
## between the Frontier fins. UI sounds stay dry. The Sfx bus has a compressor and a limiter.
##
## Opponents have their own engines as 3D sounds with Doppler, so they sweep past. Passing
## close to towers, fins and landmarks gives a fly-by whoosh on that side, deeper for big ones.
## Impacts, scrapes, landings, edge zaps and passes pick one of several variants with a small
## random pitch spread.

const DIR := "res://audio/sfx/"
const TOP_SPEED := 92.0
## Single-file one-shots and their base levels in dB.
const LEVEL := {"beep": -8.0, "launch": -10.0, "boost": 0.0, "pad": -1.0,
	"field_zap_l": -8.0, "field_zap_r": -8.0, "scrape_l": -9.0, "scrape_r": -9.0, "hit": -3.0,
	"crash": -2.0, "land": -11.0, "land_hard": -6.0, "charge": -7.0,
	"pass_l": -12.0, "pass_r": -12.0, "flyby_l_1": -17.0, "flyby_r_1": -17.0,
	"flyby_l_2": -16.0, "flyby_r_2": -16.0, "flyby_l_3": -15.0, "flyby_r_3": -15.0,
	"ui_move": -8.0, "ui_select": -7.0, "ui_back": -8.0, "brake_on": -12.0}
## Sounds that come in numbered variants (key_1 .. key_n).
const VARIANTS := {"field_zap_l": 2, "field_zap_r": 2, "scrape_l": 3, "scrape_r": 3, "hit": 3,
	"land": 3, "land_hard": 2, "pass_l": 2, "pass_r": 2}
## Random pitch spread (as a ratio) for sounds that repeat a lot.
const PITCH_SPREAD := {"field_zap_l": 1.05, "field_zap_r": 1.05, "scrape_l": 1.08, "scrape_r": 1.08,
	"hit": 1.05, "land": 1.06, "land_hard": 1.04, "pass_l": 1.04, "pass_r": 1.04, "flyby_l_1": 1.08,
	"flyby_r_1": 1.08, "flyby_l_2": 1.07, "flyby_r_2": 1.07, "flyby_l_3": 1.05, "flyby_r_3": 1.05,
	"beep": 1.0, "ui_move": 1.03, "brake_on": 1.05}
const DRY := ["ui_move", "ui_select", "ui_back"]
const ENGINE_DB := -7.0
## Mix: music about -18 LUFS and the effects bed about -21 LUFS at the default volumes, so the
## sum stays near -16 LUFS with room for hits and boosts before the limiters.
const MIX_TRIM_DB := -6.0

var players := {}
var _cool := {}
var engine_on := false
var rev := 0.0          # W held on the grid: revs the engines in place
var _rev_s := 0.0

# Engine layers.
var _layer_v: Array = []
var _layer_f0: Array = []
var _layers: Array[AudioStreamPlayer] = []
var _base_f := 61.735
var _octaves := 1.35
var _knee := 0.5
var _octaves_hi := 0.45
var _brake_was := false
var _strain_f0 := 140.0
var _rival_f0 := 140.0
var _n := 0.0           # engine speed, 0 hover .. 1 top speed (spooled)
var _thr := 0.0         # smoothed throttle
var _boost_s := 0.0
## Boost ignition: the engine dips for a moment so the boost sound punches through it.
var _kick := 0.0
var _air_s := 0.0
var _top := 0.0         # 0 below ~60 % of top speed .. 1 at top speed (engine up, wind down)
var _prev_speed := 0.0
var _accel_s := 0.0

var strain: AudioStreamPlayer
var wind: AudioStreamPlayer
var air: AudioStreamPlayer
var roar: AudioStreamPlayer
var brake: AudioStreamPlayer
var hum_l: AudioStreamPlayer
var hum_r: AudioStreamPlayer

# Bus effects driven at run time.
var _lpf: AudioEffectLowPassFilter
var _dist: AudioEffectDistortion
var _eq: AudioEffectEQ6
var _verb: AudioEffectReverb
var _delay: AudioEffectDelay
var _space := 0.0

# Opponents and fly-bys.
var _rivals := {}       # node -> AudioStreamPlayer3D
var _rival_stream: AudioStream
var flybys: Array = []
var _fly_i := 0
var _last_s := -INF


func _ready() -> void:
	_setup_buses()
	var cfg := _engine_cfg()
	for i in _layer_v.size():
		_layers.append(_loop("engine_v%d" % i, -80.0, "Engine"))
	strain = _loop("engine_strain", -80.0, "Engine")
	roar = _loop("roar_loop", -80.0, "SfxSpace")
	wind = _loop("wind_loop", -80.0, "Sfx")
	air = _loop("air_loop", -80.0, "Sfx")
	brake = _loop("brake_loop", -80.0, "SfxSpace")
	hum_l = _loop("field_hum_l", -80.0, "SfxSpace")
	hum_r = _loop("field_hum_r", -80.0, "SfxSpace")
	_rival_stream = _looped(_load("rival_engine"))
	for key in LEVEL.keys():
		var streams: Array = []
		if VARIANTS.has(key):
			for k in int(VARIANTS[key]):
				var st := _load("%s_%d" % [key, k + 1])
				if st:
					streams.append(st)
		else:
			var st1 := _load(key)
			if st1:
				streams.append(st1)
		if streams.is_empty():
			continue
		var stream: AudioStream = streams[0]
		var spread := float(PITCH_SPREAD.get(key, 1.0))
		if streams.size() > 1 or spread > 1.0:
			var rnd := AudioStreamRandomizer.new()
			rnd.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS if streams.size() > 2 else AudioStreamRandomizer.PLAYBACK_RANDOM
			for st2 in streams:
				rnd.add_stream(-1, st2)
			rnd.random_pitch = spread
			rnd.random_volume_offset_db = 1.0 if streams.size() > 1 else 0.0
			stream = rnd
		# Two voices per sound so a quick repeat doesn't cut the first one off.
		var voices := []
		for v in 2:
			var p := AudioStreamPlayer.new()
			p.stream = stream
			p.bus = "Sfx" if key in DRY else "SfxSpace"
			p.volume_db = float(LEVEL[key])
			add_child(p)
			voices.append(p)
		players[key] = voices
	if cfg.is_empty():
		push_warning("engine_layers.json missing: engine sound off")


func _engine_cfg() -> Dictionary:
	var path := DIR + "engine_layers.json"
	if not FileAccess.file_exists(path):
		return {}
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	if cfg == null:
		return {}
	_layer_v = cfg.get("v", [])
	_layer_f0 = cfg.get("f0", [])
	_base_f = float(cfg.get("base", _base_f))
	_octaves = float(cfg.get("octaves", _octaves))
	_knee = float(cfg.get("knee", 10.0))
	_octaves_hi = float(cfg.get("octaves_hi", _octaves))
	_strain_f0 = float(cfg.get("strain_f0", _strain_f0))
	_rival_f0 = float(cfg.get("rival_f0", _rival_f0))
	return cfg


func _setup_buses() -> void:
	# The song is mastered loud; with the effects on top the sum can pass 0 dBFS. A hard limiter
	# on Master keeps the output from clipping.
	var master := AudioServer.get_bus_index("Master")
	var has_limiter := false
	for k in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, k) is AudioEffectHardLimiter:
			has_limiter = true
	if not has_limiter:
		var ml := AudioEffectHardLimiter.new()
		ml.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, ml)
	var sfx := _bus("Sfx", "Master")
	if AudioServer.get_bus_effect_count(sfx) == 0:
		# Gentle glue on the peaks, then a hard ceiling.
		var comp := AudioEffectCompressor.new()
		comp.threshold = -10.0
		comp.ratio = 2.0
		comp.gain = 2.0
		comp.attack_us = 3000.0
		comp.release_ms = 200.0
		AudioServer.add_bus_effect(sfx, comp)
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.8
		AudioServer.add_bus_effect(sfx, lim)
	var space := _bus("SfxSpace", "Sfx")
	if AudioServer.get_bus_effect_count(space) == 0:
		_verb = AudioEffectReverb.new()
		_verb.room_size = 0.55
		_verb.damping = 0.4
		_verb.spread = 0.85
		_verb.hipass = 0.2
		_verb.dry = 1.0
		_verb.wet = 0.12
		_verb.predelay_msec = 30.0
		AudioServer.add_bus_effect(space, _verb)
		_delay = AudioEffectDelay.new()
		_delay.dry = 1.0
		_delay.tap1_active = true
		_delay.tap1_delay_ms = 85.0
		_delay.tap1_level_db = -16.0
		_delay.tap1_pan = -0.4
		_delay.tap2_active = true
		_delay.tap2_delay_ms = 120.0
		_delay.tap2_level_db = -19.0
		_delay.tap2_pan = 0.4
		_delay.feedback_active = false
		AudioServer.add_bus_effect(space, _delay)
	else:
		_verb = AudioServer.get_bus_effect(space, 0) as AudioEffectReverb
		_delay = AudioServer.get_bus_effect(space, 1) as AudioEffectDelay
	var eng := _bus("Engine", "SfxSpace")
	if AudioServer.get_bus_effect_count(eng) == 0:
		_eq = AudioEffectEQ6.new()
		AudioServer.add_bus_effect(eng, _eq)
		_dist = AudioEffectDistortion.new()
		_dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		_dist.pre_gain = 0.0
		_dist.post_gain = 0.0
		_dist.keep_hf_hz = 16000.0
		_dist.drive = 0.1
		AudioServer.add_bus_effect(eng, _dist)
		_lpf = AudioEffectLowPassFilter.new()
		_lpf.cutoff_hz = 20000.0
		_lpf.resonance = 0.6
		AudioServer.add_bus_effect(eng, _lpf)
	else:
		_eq = AudioServer.get_bus_effect(eng, 0) as AudioEffectEQ6
		_dist = AudioServer.get_bus_effect(eng, 1) as AudioEffectDistortion
		_lpf = AudioServer.get_bus_effect(eng, 2) as AudioEffectLowPassFilter


func _bus(bus_name: String, send: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, send)
	return i


func _load(key: String) -> AudioStream:
	var path := DIR + key + ".ogg"
	if not ResourceLoader.exists(path):
		push_warning("missing sound " + path)
		return null
	return load(path)


func _looped(st: AudioStream) -> AudioStream:
	var ogg := st as AudioStreamOggVorbis
	if ogg:
		ogg = ogg.duplicate()
		ogg.loop = true
		return ogg
	return st


func _loop(key: String, vol: float, bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _looped(_load(key))
	p.bus = bus_name
	p.volume_db = vol
	add_child(p)
	return p


func _continuous() -> Array:
	var out: Array = _layers.duplicate()
	out.append_array([strain, wind, air, roar, brake, hum_l, hum_r])
	return out


func play(key: String, gain_db := 0.0) -> void:
	if key == "scrape":
		key = "scrape_l"
	if key.begins_with("scrape") or key.begins_with("field_zap"):
		if float(_cool.get(key, 0.0)) > 0.0:
			return
		_cool[key] = 0.12 if key.begins_with("scrape") else 0.2
	var voices: Array = players.get(key, [])
	if voices.is_empty():
		return
	if key == "boost" or key == "pad":
		_kick = 1.0
	var p: AudioStreamPlayer = voices[0] if not (voices[0] as AudioStreamPlayer).playing else voices[1]
	p.volume_db = float(LEVEL.get(key, -8.0)) + gain_db
	p.play()


## A sound on one side of the pod: side < 0 left, > 0 right.
func play_side(key: String, side: float, gain_db := 0.0) -> void:
	play(key + ("_l" if side < 0.0 else "_r"), gain_db)


func set_engine(on: bool) -> void:
	engine_on = on
	for p in _continuous():
		var q := p as AudioStreamPlayer
		if q == null or q.stream == null:
			continue
		if on and not q.playing:
			q.volume_db = -80.0
			q.play()
		elif not on:
			q.stop()
	for r in _rivals.values():
		var p3 := r as AudioStreamPlayer3D
		if on and not p3.playing:
			p3.play()
		elif not on:
			p3.stop()
	if on:
		_n = 0.0
		_prev_speed = 0.0


func set_engine_paused(paused: bool) -> void:
	for q in _continuous():
		if q:
			(q as AudioStreamPlayer).stream_paused = paused
	for r in _rivals.values():
		(r as AudioStreamPlayer3D).stream_paused = paused


static func _to(cur: float, want: float, rate: float, dt: float) -> float:
	return lerpf(cur, want, 1.0 - exp(-dt * rate))


## Engine pitch: climbs quickly while accelerating, slowly above the knee (no high whine).
func _freq(n: float) -> float:
	return _base_f * pow(2.0, _octaves * minf(n, _knee) + _octaves_hi * maxf(0.0, n - _knee))


func update_engine(speed: float, throttle: float, boosting: bool, airborne: bool, dt: float,
		braking := 0.0, clear_l := 9.0, clear_r := 9.0) -> void:
	if not engine_on or dt <= 0.0:
		return
	_rev_s = _to(_rev_s, rev, 7.0 if rev > _rev_s else 3.0, dt)
	_thr = _to(_thr, maxf(throttle, _rev_s), 10.0, dt)
	_boost_s = _to(_boost_s, 1.0 if boosting else 0.0, 12.0 if boosting else 3.0, dt)
	_kick = maxf(_kick - dt * 1.3, 0.0)
	_air_s = _to(_air_s, 1.0 if airborne else 0.0, 6.0, dt)
	var accel := (speed - _prev_speed) / dt
	_prev_speed = speed
	_accel_s = _to(_accel_s, clampf(accel / 14.0, 0.0, 1.0), 6.0, dt)
	var sp := clampf(speed / TOP_SPEED, 0.0, 1.2)
	# Engine speed: road speed, revs on the grid, a lift on boost and when unloaded in the air,
	# a small drop when coasting. Spools up faster than it winds down.
	var want := maxf(sp, _rev_s * 0.8) + 0.1 * _boost_s + 0.05 * _air_s - 0.06 * (1.0 - _thr) * minf(sp * 3.0, 1.0)
	want = clampf(want, 0.0, 1.25)
	_n = _to(_n, want, 3.2 if want > _n else 1.5, dt)
	# At top speed the engine carries the sound and the wind steps back.
	_top = smoothstep(0.65, 1.0, sp)
	_mix_layers(_n)
	var f := _freq(_n)
	if strain:
		strain.pitch_scale = clampf(f / _strain_f0, 0.4, 2.5)
		# The strain is part of the acceleration sound; it bows out at high speed.
		# On the grid the wind-up drives it too, so the countdown sounds like the engines building.
		var load := clampf(maxf(_accel_s * _thr * 1.3, _rev_s * 0.95), 0.0, 1.0) * (1.0 - smoothstep(0.5, 0.8, lerpf(_n, sp, _rev_s)))
		strain.volume_db = _to(strain.volume_db, lerpf(-70.0, -9.0, load), 8.0, dt)
	# Engine bus: lift-off muffles, throttle and boost add grit, flight thins the low end.
	if _lpf:
		var open := clampf(_thr + _boost_s, 0.0, 1.0)
		_lpf.cutoff_hz = lerpf(1500.0 + 3000.0 * _n, 20000.0, open * open)
	if _dist:
		# Grit while accelerating, clean at cruising speed (no rasp), a little on boost.
		_dist.drive = clampf(0.05 + 0.3 * _thr * minf(_n, 0.5) * (1.0 - smoothstep(0.5, 0.85, _n)) + 0.12 * _boost_s, 0.0, 0.5)
	if _eq:
		_eq.set_band_gain_db(0, lerpf(1.5, -9.0, _air_s))
		_eq.set_band_gain_db(1, lerpf(2.0, -6.0, _air_s))
		_eq.set_band_gain_db(4, 1.5 * _boost_s)
	# Wind is a quiet bed under the engine (10 dB lower than before), never the main sound.
	wind.volume_db = _to(wind.volume_db, lerpf(-58.0, -25.0, clampf(sp, 0.0, 1.0)) - 8.0 * _top + 1.5 * _air_s, 4.0, dt)
	wind.pitch_scale = 0.8 + sp * 0.4
	air.volume_db = _to(air.volume_db, lerpf(-66.0, -26.0, smoothstep(0.45, 1.1, sp)) - 8.0 * _top + 1.0 * _boost_s, 4.0, dt)
	air.pitch_scale = 0.85 + sp * 0.25
	roar.volume_db = _to(roar.volume_db, -7.0 if boosting else -70.0, 10.0 if boosting else 3.0, dt)
	roar.pitch_scale = 0.9 + sp * 0.2
	var bk := braking * clampf(speed / 30.0, 0.0, 1.0)
	brake.volume_db = _to(brake.volume_db, lerpf(-70.0, -13.0, sqrt(bk)), 8.0, dt)
	brake.pitch_scale = 0.85 + sp * 0.25
	# A soft pneumatic "pff" as the airbrakes open.
	var brake_now := braking > 0.3 and speed > 20.0
	if brake_now and not _brake_was:
		play("brake_on")
	_brake_was = brake_now
	for pair in [[hum_l, clear_l], [hum_r, clear_r]]:
		var near := 1.0 - smoothstep(0.0, 2.2, float(pair[1]))
		var h: AudioStreamPlayer = pair[0]
		h.volume_db = _to(h.volume_db, lerpf(-70.0, -12.0, near), 10.0, dt)
		h.pitch_scale = 0.97 + near * 0.06


## Equal-power crossfade between the two layers either side of n, both at one pitch.
func _mix_layers(n: float) -> void:
	var count := _layers.size()
	if count == 0:
		return
	var f := _freq(n)
	var k := 0
	while k < count - 2 and n > float(_layer_v[k + 1]):
		k += 1
	var a := clampf((n - float(_layer_v[k])) / maxf(float(_layer_v[k + 1]) - float(_layer_v[k]), 0.001), 0.0, 1.0)
	var lift := 2.0 * _thr + 1.0 * _boost_s + 3.0 * _top - 6.0 * _kick * _kick
	for i in count:
		var w := 0.0
		if i == k:
			w = cos(a * PI * 0.5)
		elif i == k + 1:
			w = sin(a * PI * 0.5)
		var p := _layers[i]
		p.volume_db = ENGINE_DB + lift + linear_to_db(maxf(w, 0.0001)) if w > 0.001 else -80.0
		p.pitch_scale = clampf(f / float(_layer_f0[i]), 0.4, 2.5)


## The surroundings: 0 Megacity canyon .. 1 Alien Frontier.
func set_space(frontier: float) -> void:
	_space = _to(_space, frontier, 1.5, get_physics_process_delta_time())
	if _verb:
		_verb.room_size = lerpf(0.5, 0.78, _space)
		_verb.damping = lerpf(0.35, 0.62, _space)
		_verb.wet = lerpf(0.14, 0.1, _space)
		_verb.predelay_msec = lerpf(28.0, 70.0, _space)
	if _delay:
		_delay.tap1_delay_ms = lerpf(85.0, 190.0, _space)
		_delay.tap2_delay_ms = lerpf(120.0, 260.0, _space)
		_delay.tap1_level_db = lerpf(-15.0, -20.0, _space)
		_delay.tap2_level_db = lerpf(-18.0, -24.0, _space)


# ---------------------------------------------------------------------------- opponents

## Give an opponent its own engine, positioned in 3D with Doppler.
func add_rival(node: Node3D) -> void:
	if _rival_stream == null or _rivals.has(node):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _rival_stream
	p.bus = "SfxSpace"
	p.unit_size = 9.0
	p.max_distance = 450.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	p.panning_strength = 1.0
	p.volume_db = -80.0
	node.add_child(p)
	_rivals[node] = p
	if engine_on:
		p.play()


## speed in m/s; fade 0 (hidden) .. 1.
func update_rival(node: Node3D, speed: float, fade: float, dt: float) -> void:
	var p: AudioStreamPlayer3D = _rivals.get(node)
	if p == null:
		return
	var n := clampf(speed / TOP_SPEED, 0.0, 1.2)
	p.pitch_scale = clampf(_freq(n) / _rival_f0, 0.4, 2.5)
	var want := -4.0 + linear_to_db(maxf(fade, 0.0001)) if fade > 0.01 else -80.0
	p.volume_db = _to(p.volume_db, want, 6.0, dt)


# ---------------------------------------------------------------------------- fly-bys

const FLYBY_REACH := 40.0

## [s, side, clearance, size] entries from WorldFx, sorted by s.
func set_flybys(list: Array) -> void:
	flybys = list
	_fly_i = 0
	_last_s = -INF


func update_flybys(s: float, x: float, speed: float) -> void:
	if flybys.is_empty() or not engine_on:
		return
	if s < _last_s - 30.0 or _fly_i >= flybys.size() and s < _last_s:
		_fly_i = _bsearch(s)
	_last_s = s
	# The whoosh peaks a little after it starts, so trigger slightly ahead.
	var lead := speed * 0.12
	while _fly_i < flybys.size() and float(flybys[_fly_i][0]) - lead <= s:
		var e: Array = flybys[_fly_i]
		_fly_i += 1
		if float(e[0]) - lead < s - 25.0 or speed < 25.0:
			continue
		var side := float(e[1])
		# Distance from the pod, not the road edge: the pod may be on the far side of the deck.
		var clear := float(e[2]) + maxf(0.0, side * (-x))
		var g := pow(clampf(1.0 - clear / FLYBY_REACH, 0.0, 1.0), 1.6) * clampf(speed / TOP_SPEED, 0.0, 1.1)
		if g < 0.12:
			continue
		var cool_key := "fly_l" if side < 0.0 else "fly_r"
		if float(_cool.get(cool_key, 0.0)) > 0.0:
			continue
		_cool[cool_key] = 0.11
		play("flyby_%s_%d" % ["l" if side < 0.0 else "r", int(e[3]) + 1], linear_to_db(g))


func _bsearch(s: float) -> int:
	var lo := 0
	var hi := flybys.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float(flybys[mid][0]) < s:
			lo = mid + 1
		else:
			hi = mid
	return lo


func _process(delta: float) -> void:
	for k in _cool.keys():
		_cool[k] = maxf(0.0, float(_cool[k]) - delta)
