class_name AudioViz
extends Node
## Window lights as an audio visualiser. A spectrum analyser on the Music bus splits the song
## into 16 bands (40 Hz to 12 kHz, log spaced). Each band's level above its own running
## average (so bars jump on hits and sink between them, whatever the mix does) goes to the
## shader globals audio_bands_0..3 (four bands each). Tuned on Dimension: the bars stand at
## about a fifth of their height on average and reach the top on the big hits. The tower glass
## (scenery.gdshaderinc) draws one equaliser per facade from them.

const BANDS := 16
const F_LO := 40.0
const F_HI := 12000.0
const RANGE_DB := 10.0      # dB above the band's running average for a full bar
const OFFSET := 0.05        # bar share at exactly the average
const AVG_TIME := 1.5       # seconds the running average looks back
const GATE_DB := -72.0      # below this a band counts as silent
const MAX_MEAN := 0.45      # cap on the average bar height

var analyzer: AudioEffectSpectrumAnalyzerInstance
var _bus := -1
var _avg := PackedFloat32Array()
var _primed := false
var _want := PackedFloat32Array()
var _lvl := PackedFloat32Array()
var _edges := PackedFloat32Array()


func _ready() -> void:
	_avg.resize(BANDS); _avg.fill(-30.0)
	_lvl.resize(BANDS); _lvl.fill(0.0)
	_want.resize(BANDS); _want.fill(0.0)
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
	var muted := AudioServer.is_bus_mute(_bus)
	var sum := 0.0
	for i in BANDS:
		var m := analyzer.get_magnitude_for_frequency_range(_edges[i], _edges[i + 1])
		var db := linear_to_db(maxf(maxf(m.x, m.y), 1e-7))
		if not _primed and db > GATE_DB:
			_avg[i] = db
		# A sustained jump (the song starting, a drop) pulls the average up within a quarter
		# second, so the bars never sit at the top; single hits still stand out.
		var tc := AVG_TIME if db - _avg[i] < RANGE_DB else 0.25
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
	var cap := 1.0 if mean <= MAX_MEAN else MAX_MEAN / mean
	for i in BANDS:
		var want := _want[i] * cap
		# Fast up, slower down, like a meter.
		var rate := 30.0 if want > _lvl[i] else 7.0
		_lvl[i] = lerpf(_lvl[i], want, 1.0 - exp(-dt * rate))
		sum += _lvl[i]
	_primed = _primed or sum > 0.0
	for q in 4:
		RenderingServer.global_shader_parameter_set("audio_bands_%d" % q,
			Vector4(_lvl[q * 4], _lvl[q * 4 + 1], _lvl[q * 4 + 2], _lvl[q * 4 + 3]))
	RenderingServer.global_shader_parameter_set("audio_level", sum / BANDS)
