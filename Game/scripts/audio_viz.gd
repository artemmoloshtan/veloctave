class_name AudioViz
extends Node
## Window lights as an audio visualiser. A spectrum analyser on the Music bus splits the song
## into 16 bands (40 Hz to 12 kHz, log spaced). Each band's level around its own running average
## goes to the shader globals audio_bands_0..3 (four bands each); the tower glass
## (scenery.gdshaderinc) draws one equaliser per facade from them.
## They work like a studio level meter: up with the hit (about 50 ms behind the sound), then a
## gentle fall, so the beat reads. What keeps them calm is the scale (a hit moves them part of the
## way, not all of it), a dead zone for small changes, and that all bands share part of the
## movement. Smoothing them more evenly looks calmer still, but then they trail the music by 0.2 s
## and the beat is gone.
const BANDS := 16
const F_LO := 40.0
const F_HI := 12000.0
const RANGE_DB := 22.0      # dB above the band's running average for a full bar
const OFFSET := 0.16        # bar share at exactly the average
const AVG_TIME := 2.0       # seconds the running average looks back
const GATE_DB := -72.0      # below this a band counts as silent
const MAX_MEAN := 0.45      # cap on the average bar height
const ATTACK := 0.03        # seconds to rise
const RELEASE := 0.22       # seconds to fall
const RISE := 3.5           # most a bar climbs in a second (1 = its full height)
const DEAD := 0.03          # rises smaller than this are ignored
const SHARE := 0.1          # part a band takes over from each neighbour
const TOGETHER := 0.2       # part of the movement all bands share
var analyzer: AudioEffectSpectrumAnalyzerInstance
var _bus := -1
var _avg := PackedFloat32Array()
var _primed := false
var _want := PackedFloat32Array()
var _lvl := PackedFloat32Array()
var _db := PackedFloat32Array()
var _edges := PackedFloat32Array()


func _init() -> void:
	_avg.resize(BANDS); _avg.fill(-30.0)
	_lvl.resize(BANDS); _lvl.fill(0.0)
	_want.resize(BANDS); _want.fill(0.0)
	_db.resize(BANDS); _db.fill(-140.0)
	_edges.resize(BANDS + 1)
	for i in BANDS + 1:
		_edges[i] = F_LO * pow(F_HI / F_LO, float(i) / BANDS)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _attach() -> void:
	_bus = AudioServer.get_bus_index("Music")
	if _bus < 0:
		return
	var fx := AudioEffectSpectrumAnalyzer.new()
	fx.buffer_length = 0.1
	fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_2048
	AudioServer.add_bus_effect(_bus, fx)
	analyzer = AudioServer.get_bus_effect_instance(_bus, AudioServer.get_bus_effect_count(_bus) - 1) as AudioEffectSpectrumAnalyzerInstance


func _process(dt: float) -> void:
	if analyzer == null:
		_attach()
		if analyzer == null:
			return
	for i in BANDS:
		var m := analyzer.get_magnitude_for_frequency_range(_edges[i], _edges[i + 1])
		_db[i] = linear_to_db(maxf(maxf(m.x, m.y), 1e-7))
	advance(_db, dt, AudioServer.is_bus_mute(_bus))


## One step of the bars from the bands' levels in dB (also fed directly by the test tools).
func advance(dbs: PackedFloat32Array, dt: float, muted := false) -> void:
	for i in BANDS:
		var db := dbs[i]
		if not _primed and db > GATE_DB:
			_avg[i] = db
		# A sustained jump (the song starting, a drop) pulls the average up within a second, so
		# the bars never stay at the top.
		var tc := AVG_TIME if db - _avg[i] < RANGE_DB else 1.0
		_avg[i] += (db - _avg[i]) * (1.0 - exp(-dt / tc))
		var want := 0.0
		if not muted and db > GATE_DB:
			want = clampf((db - _avg[i]) / RANGE_DB + OFFSET, 0.0, 1.0)
		_want[i] = want
	# Never more than about 45 % of the bars on average, so the city never lights up whole.
	var mean := 0.0
	for i in BANDS:
		mean += _want[i]
	mean /= BANDS
	for i in BANDS:
		_want[i] = lerpf(_want[i], mean, TOGETHER)
	var cap := 1.0 if mean <= MAX_MEAN else MAX_MEAN / mean
	var sum := 0.0
	for i in BANDS:
		var want := lerpf(_want[i], (_want[maxi(i - 1, 0)] + _want[mini(i + 1, BANDS - 1)]) * 0.5, SHARE * 2.0) * cap
		var gap := want - _lvl[i]
		if gap > DEAD:
			_lvl[i] += minf(RISE * dt, gap * (1.0 - exp(-dt / ATTACK)))
		elif gap < 0.0:
			_lvl[i] += gap * (1.0 - exp(-dt / RELEASE))
		sum += _lvl[i]
	_primed = _primed or sum > 0.0
	for q in 4:
		RenderingServer.global_shader_parameter_set("audio_bands_%d" % q,
			Vector4(_lvl[q * 4], _lvl[q * 4 + 1], _lvl[q * 4 + 2], _lvl[q * 4 + 3]))
	RenderingServer.global_shader_parameter_set("audio_level", sum / BANDS)
