class_name GameUI
extends CanvasLayer
## Interface R03 (design doc, section 5 "Dimension · Interface R03"): main menu, race briefing,
## hangar, settings, controls, credits, countdown, race HUD, pause and results.
##
## Everything is laid out in the mockup's 1600 × 900 design space and scaled to the window.
## Left-hand elements stay anchored left, right-hand elements right, so wider screens only
## add space in the middle. Screens are drawn in code (no scene files) so the layout can be
## compared number for number with the mockup.
##
## Input: mouse and keyboard (arrows / Enter / Esc / H).

signal action(name: String)
signal setting_changed(key: String, value: Variant)
signal ui_sound(kind: String)

# Palette from the mockup.
const WHITE := Color("#fafaff")
const DIM := Color("#c7cfe2")
const AMBER := Color("#ffb358")
const CYAN := Color("#72f5fc")
const NAVY := Color("#101222")
const BG := Color("#070d1d")
const OPP := Color("#ff815e")
const RED := Color("#ff6a5c")
const BLUE := Color(0.4, 0.6, 1.0)

var track: Track
var level: Dictionary
var settings: GameSettings

var f_disp: Font     # Barlow Condensed Bold Italic: titles and big numbers
var f_mono: Font     # Courier Prime Bold: labels, key hints, values
var f_body: Font     # Barlow Regular: sentences and setting names
var f_head: Font     # Barlow SemiBold: header titles
var _fv := {}

var root: Control
var hud: HudView
var screen: ScreenView
var fade: ColorRect
var debug_label: Label
var tex := {}
var panels := {}          # name -> Control, kept for tests (visible = that screen is open)

var hud_data: Dictionary = {}
var hud_hidden := false   # H in the race: a clean view for screenshots
var notice := ""
var notice_sub := ""
var notice_col := WHITE
var notice_t := 0.0
var toast_text := ""
var toast_col := WHITE
var toast_t := 0.0
var flash_t := 0.0
var wrong_t := 0.0
var countdown := -1.0
var countdown_total := 3.0
var grid_pos := 4
var using_pad := false
var show_map := true
var steady_lights := false
var zones: Array = []          # [[from_s, name], ...] for the progress label
var route := PackedVector2Array()
var route_box := Rect2()
var _route_min := Vector2.ZERO
var _route_scale := 1.0
var mode := "race"
var hangar_spin := 0.0     # turntable angle in the hangar (radians)
var hangar_rival := 0      # which opponent the rivals tab shows


static func fmt_time(t: float) -> String:
	if t < 0.0:
		return "--:--.--"
	var m := int(t / 60.0)
	return "%02d:%05.2f" % [m, t - m * 60.0]


static func fmt_delta(dt: float) -> String:
	var sgn := "+" if dt >= 0.0 else "−"
	var a := absf(dt)
	if a >= 60.0:
		return sgn + fmt_time(a)
	return "%s%.2f" % [sgn, a]


static func _ordinal(p: int) -> String:
	match p:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
	return "%dth" % p


func setup(t: Track, lvl: Dictionary, st: GameSettings) -> void:
	track = t
	level = lvl
	settings = st
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_assets()
	_prepare_route()
	_prepare_zones()
	_prepare_brief_map()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	hud = HudView.new()
	hud.ui = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	root.add_child(hud)
	debug_label = Label.new()
	debug_label.add_theme_font_override("font", f_mono)
	debug_label.add_theme_font_size_override("font_size", 15)
	debug_label.add_theme_color_override("font_color", WHITE)
	debug_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	debug_label.add_theme_constant_override("outline_size", 5)
	debug_label.position = Vector2(64, 250)
	debug_label.visible = false
	hud.add_child(debug_label)
	screen = ScreenView.new()
	screen.ui = self
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.visible = false
	root.add_child(screen)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	for n in ["menu", "briefing", "guide", "hangar", "pause", "settings", "controls", "credits", "results"]:
		var c := Control.new()
		c.name = "panel_" + n
		c.visible = false
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(c)
		panels[n] = c


func _load_assets() -> void:
	f_disp = _font("res://ui/fonts/BarlowCondensed-BoldItalic.woff2")
	f_mono = _font("res://ui/fonts/CourierPrime-Bold.woff2")
	f_body = _font("res://ui/fonts/Barlow-Regular.woff2")
	f_head = _font("res://ui/fonts/Barlow-SemiBold.woff2")


func _font(path: String) -> Font:
	var f: Font = load(path) if ResourceLoader.exists(path) else null
	if f == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Arial Narrow", "Arial", "Helvetica"])
		return sf
	# Glyphs the Latin subset lacks (½, ⅛, arrows) come from the system font.
	var fb := SystemFont.new()
	(f as FontFile).fallbacks = [fb]
	return f


## Font with extra letter spacing (the mockup's tracked monospace labels).
func spaced(f: Font, px: int) -> Font:
	if px == 0:
		return f
	var key := "%d_%d" % [f.get_instance_id(), px]
	if not _fv.has(key):
		var v := FontVariation.new()
		v.base_font = f
		v.spacing_glyph = px
		_fv[key] = v
	return _fv[key]


func _prepare_route() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var raw := PackedVector2Array()
	var i := track.index_for_s(0.0)
	var fin := track.index_for_s(track.finish_s)
	while i <= fin:
		var p := Vector2(track.pts[i].x, track.pts[i].z)
		raw.append(p)
		lo = lo.min(p)
		hi = hi.max(p)
		i += 12
	# Fit into the mockup's map box (lower left), keeping the course's proportions.
	var box := Rect2(64, 676, 232, 104)
	var ext := hi - lo
	_route_scale = minf(box.size.x / maxf(ext.x, 1.0), box.size.y / maxf(ext.y, 1.0))
	_route_min = lo
	var used := ext * _route_scale
	route_box = Rect2(box.position + Vector2(0.0, box.size.y - used.y), used)
	for p in raw:
		route.append(map_point(Vector3(p.x, 0.0, p.y)))


## The briefing's track map: the real course seen from above at an angle, with its climbs and
## drops raised (x5) and lines down to its shadow, in mockup units inside BRIEF_BOX.
const BRIEF_BOX := Rect2(905, 205, 560, 330)
var brief_pts := PackedVector2Array()
var brief_base := PackedVector2Array()
var brief_city := PackedByteArray()
var brief_s := PackedFloat32Array()


func _prepare_brief_map() -> void:
	var raw: Array[Vector3] = []
	var s := 0.0
	while s <= track.finish_s:
		raw.append(track.frame_at_s(s).pos)
		brief_s.append(s)
		var zn := ""
		for z in zones:
			if s >= float(z[0]):
				zn = z[1]
		brief_city.append(1 if zn == "CITY" else 0)
		s += 30.0
	# Loops would draw as tall spikes (they climb straight up and come back): the map shows
	# them as a straight run from where the loop starts to where it ends.
	for f in track.features_of("loop"):
		var i0 := maxi(int(floor(float(f["s0"]) / 30.0)) - 1, 0)
		var i1 := mini(int(ceil(float(f["s1"]) / 30.0)) + 1, raw.size() - 1)
		for i in range(i0 + 1, i1):
			raw[i] = raw[i0].lerp(raw[i1], float(i - i0) / float(i1 - i0))
	var mean := Vector2.ZERO
	var lo_y := INF
	for p in raw:
		mean += Vector2(p.x, p.z)
		lo_y = minf(lo_y, p.y)
	mean /= float(raw.size())
	# Turn the course to whichever heading fills the panel best (tested every 5 degrees).
	var best_k := -1.0
	var best_pts := PackedVector2Array()
	var best_base := PackedVector2Array()
	for step in 36:
		var ang := deg_to_rad(step * 5.0)
		var ax := Vector2(cos(ang), sin(ang))
		var ay := Vector2(-ax.y, ax.x)
		var tp := PackedVector2Array()
		var tb := PackedVector2Array()
		for p in raw:
			var d := Vector2(p.x, p.z) - mean
			var u := d.dot(ax)
			var v := d.dot(ay)
			tp.append(Vector2(u, v * 0.55 - (p.y - lo_y) * 6.0))
			tb.append(Vector2(u, v * 0.55))
		if tp[0].x > tp[tp.size() - 1].x:
			continue     # keep the start on the left
		var l2 := Vector2(INF, INF)
		var h2 := Vector2(-INF, -INF)
		for q in tp + tb:
			l2 = l2.min(q)
			h2 = h2.max(q)
		var kk := minf(BRIEF_BOX.size.x / maxf(h2.x - l2.x, 1.0), BRIEF_BOX.size.y / maxf(h2.y - l2.y, 1.0))
		if kk > best_k:
			best_k = kk
			best_pts = tp
			best_base = tb
	var pts := best_pts
	var base := best_base
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts + base:
		lo = lo.min(p)
		hi = hi.max(p)
	var k := minf(BRIEF_BOX.size.x / maxf(hi.x - lo.x, 1.0), BRIEF_BOX.size.y / maxf(hi.y - lo.y, 1.0))
	var off := BRIEF_BOX.position + (BRIEF_BOX.size - (hi - lo) * k) * 0.5
	for i in pts.size():
		brief_pts.append(off + (pts[i] - lo) * k)
		brief_base.append(off + (base[i] - lo) * k)


func brief_point(s_at: float) -> Vector2:
	var i := clampi(roundi(s_at / 30.0), 0, brief_pts.size() - 1)
	return brief_pts[i]


func map_point(w: Vector3) -> Vector2:
	return route_box.position + (Vector2(w.x, w.z) - _route_min) * _route_scale


func _prepare_zones() -> void:
	var names := {"towers": "CITY", "fins": "OUTLANDS"}
	for z in level.get("environment_test", {}).get("zones", []):
		zones.append([float(z["from"]), names.get(String(z["kind"]), String(z["kind"]).to_upper())])
	zones.sort_custom(func(a, b): return float(a[0]) < float(b[0]))


func zone_at(s: float) -> String:
	if s > track.finish_s - 700.0:
		return "FINAL STRETCH"
	var zn := "DIMENSION"
	for z in zones:
		if s >= float(z[0]) - 150.0:
			zn = z[1]
	return zn


func route_names() -> String:
	var out: Array[String] = []
	for z in zones:
		if out.is_empty() or out[out.size() - 1] != z[1]:
			out.append(z[1])
	return "   /   ".join(out)


# ------------------------------------------------------------------ public API used by main

func show_hud(m: String) -> void:
	mode = m
	hide_panels()
	hud.visible = true
	notice = ""
	toast_text = ""
	wrong_t = 0.0


func update_hud(d: Dictionary, dt: float) -> void:
	hud_data = d
	using_pad = bool(d.get("pad", false))
	notice_t = maxf(0.0, notice_t - dt)
	toast_t = maxf(0.0, toast_t - dt)
	flash_t = maxf(0.0, flash_t - dt)
	wrong_t = wrong_t + dt if bool(d.get("wrong_way", false)) else 0.0
	if hud.visible:
		hud.queue_redraw()
	if screen.visible:
		screen.queue_redraw()


func toast(text: String, color: Color = WHITE, dur: float = 1.4) -> void:
	toast_text = text
	toast_col = color
	toast_t = dur


## Big centred message (GO, FINISH). Countdown digits go to the countdown overlay instead.
func show_center(text: String, dur: float = 0.0) -> void:
	if text.is_valid_int():
		countdown = float(text)
		return
	countdown = -1.0
	notice = text
	notice_sub = ""
	notice_col = WHITE
	notice_t = dur if dur > 0.0 else 1.0


func show_countdown(remaining: float, grid: int) -> void:
	countdown = remaining
	grid_pos = grid
	hud.queue_redraw()


func checkpoint(n: int, delta: float) -> void:
	notice = "CHECKPOINT %02d" % n
	notice_sub = "" if is_nan(delta) else fmt_delta(delta) + " S"
	notice_col = WHITE
	notice_t = 2.2


func flash_energy() -> void:
	flash_t = 0.5


func set_fade(a: float) -> void:
	fade.color.a = a


func set_debug(text: String) -> void:
	debug_label.text = text


func apply_settings(v: Dictionary) -> void:
	show_map = bool(v["show_minimap"])
	steady_lights = bool(v["steady_lights"])
	debug_label.visible = bool(v["show_debug"])
	if screen.visible:
		screen.queue_redraw()


func hide_panels() -> void:
	screen.close()
	for k in panels.keys():
		(panels[k] as Control).visible = false
	_update_3d()


func show_menu(_best_race: float, _best_trial: float) -> void:
	hud.visible = false
	fade.color.a = 0.0
	countdown = -1.0
	open("menu")


func show_pause() -> void:
	open("pause")


func show_results(d: Dictionary) -> void:
	screen.results = d
	hud.visible = false
	open("results")


func is_submenu_open() -> bool:
	return screen.visible and screen.current in ["pause", "settings", "controls"]


func _back() -> void:
	ui_sound.emit("ui_back")
	screen.back()


func open(screen_name: String, src: String = "") -> void:
	screen.open(screen_name, src)
	for k in panels.keys():
		(panels[k] as Control).visible = k == screen_name
	_update_3d()


## Opaque screens hide the 3D world completely, so it isn't rendered behind them.
func _update_3d() -> void:
	hud.queue_redraw()
	var opaque := screen.visible and screen.current in ["briefing", "guide", "settings", "controls", "credits", "licences"]
	get_viewport().disable_3d = opaque


func _ready() -> void:
	action.connect(_on_own_action)


func _on_own_action(a: String) -> void:
	match a:
		"settings":
			open("settings", screen.current if screen.visible else "menu")
		"controls":
			open("controls", screen.current if screen.visible else "menu")


# ------------------------------------------------------------------ drawing helpers
# Shared by the HUD and the screens. `c` is the Control being drawn; positions are in mockup units.

func S(c: Control) -> float:
	return c.size.y / 900.0


## Mockup x to pixels. anchor: 0 = left, 1 = right, 0.5 = centre.
func X(c: Control, x: float, anchor: float = 0.0) -> float:
	var s := S(c)
	return lerpf(x * s, c.size.x - (1600.0 - x) * s, anchor)


func Y(c: Control, y: float) -> float:
	return y * S(c)


func P(c: Control, x: float, y: float, anchor: float = 0.0) -> Vector2:
	return Vector2(X(c, x, anchor), Y(c, y))


func text(c: Control, f: Font, t: String, x: float, y: float, size: float, col: Color, anchor: float = 0.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT, spacing: float = 0.0, shadow: bool = false) -> float:
	var s := S(c)
	var fs := maxi(1, roundi(size * s))
	var font := spaced(f, roundi(spacing * s))
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var px := X(c, x, anchor)
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		px -= w
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		px -= w * 0.5
	var pos := Vector2(px, Y(c, y))
	if shadow:
		c.draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, roundi(5.0 * s)), Color(0.02, 0.03, 0.08, 0.5 * col.a))
		c.draw_string(font, pos + Vector2(0, 2.0 * s), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6 * col.a))
	c.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return w / s


func text_w(c: Control, f: Font, t: String, size: float, spacing: float = 0.0) -> float:
	var s := S(c)
	return spaced(f, roundi(spacing * s)).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, roundi(size * s))).x / s


func rect(c: Control, x: float, y: float, w: float, h: float, col: Color, anchor: float = 0.0) -> void:
	var s := S(c)
	c.draw_rect(Rect2(X(c, x, anchor), Y(c, y), w * s, h * s), col)


func poly(c: Control, pts: Array, col: Color, anchor: float = 0.0) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(P(c, p[0], p[1], anchor))
	c.draw_colored_polygon(out, col)


## Header: three slanted bars, a tracked title and a meta label at the top right.
func header(c: Control, title: String, meta: String) -> void:
	poly(c, [[78, 75], [96, 49], [109, 49], [91, 75]], WHITE)
	poly(c, [[95, 75], [113, 49], [126, 49], [108, 75]], WHITE)
	poly(c, [[112, 75], [130, 49], [143, 49], [125, 75]], AMBER)
	text(c, f_head, title, 163, 69, 18, WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 3.8)
	# The upper-right label (meta) is no longer drawn: the screens show only their title.


## A key cap and its label. Returns the x after the label.
func key_hint(c: Control, key: String, label: String, x: float, y: float, anchor: float = 0.0, shadow := false) -> float:
	var kw := maxf(35.0, text_w(c, f_mono, key, 17) + 26.0)
	if shadow:
		rect(c, x, y, kw, 32, Color(0.02, 0.03, 0.08, 0.45), anchor)
	rect(c, x, y, kw, 32, Color(WHITE, 0.21), anchor)
	text(c, f_mono, key, x + kw * 0.5, y + 23, 17, WHITE, anchor, HORIZONTAL_ALIGNMENT_CENTER)
	var lw := text(c, f_mono, label, x + kw + 13, y + 23, 15, WHITE, anchor, HORIZONTAL_ALIGNMENT_LEFT, 2.0, shadow)
	return x + kw + 13 + lw


func key_hint_w(c: Control, key: String, label: String) -> float:
	return maxf(35.0, text_w(c, f_mono, key, 17) + 26.0) + 13 + text_w(c, f_mono, label, 15, 2.0)


## On-screen key labels are always the keyboard's (the game is presented as keyboard-only).
func pad_or(key: String, _pad: String) -> String:
	return key


# ------------------------------------------------------------------ views

## The race HUD (design doc: position and gap upper left, time upper right, course progress
## across the top, map and hull lower left, speed and two charge segments lower right).
class HudView:
	extends Control
	var ui: GameUI

	func _draw() -> void:
		var d := ui.hud_data
		if d.is_empty() or ui.screen.visible or ui.hud_hidden:
			return
		var u := ui
		var race := String(d.get("mode", "race")) == "race"
		# --- upper left: position and gap
		if race:
			u.text(self, u.f_mono, "POSITION", 60, 64, 17, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
			var pos := str(int(d["position"]))
			var w := u.text(self, u.f_disp, pos, 56, 155, 97, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.3, true)
			u.text(self, u.f_disp, "/ %d" % int(d["field"]), 56 + w + 14, 150, 39, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -0.9, true)
			var gap := float(d.get("gap", NAN))
			if not is_nan(gap):
				u.text(self, u.f_mono, GameUI.fmt_delta(gap) + " S", 64, 186, 16, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		else:
			u.text(self, u.f_mono, "TIME TRIAL", 60, 64, 17, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
			var best := float(d.get("best", -1.0))
			u.text(self, u.f_mono, "BEST", 60, 100, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
			u.text(self, u.f_disp, GameUI.fmt_time(best), 56, 150, 46, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.1, true)
			var gg := float(d.get("ghost_gap", NAN))
			if not is_nan(gg):
				u.text(self, u.f_mono, "HOLO  " + GameUI.fmt_delta(gg) + " S", 64, 186, 16, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		# --- upper right: race time and pause hint
		u.text(self, u.f_mono, "RACE TIME", 1540, 64, 17, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0, true)
		u.text(self, u.f_disp, GameUI.fmt_time(float(d["time"])), 1540, 130, 61, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, -1.46, true)
		# --- top: course progress
		_draw_progress(d)
		# --- centre: kept clear; only a wrong-way warning can appear there
		_draw_notices(d)
		# --- lower left: hull
		var hull := float(d.get("hull", 100.0))
		u.text(self, u.f_mono, "HULL", 62, 842, 15, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		u.rect(self, 129, 832, 128, 4, Color(GameUI.NAVY, 0.6))
		var hc := GameUI.WHITE if hull > 40.0 else GameUI.RED
		u.rect(self, 129, 832, 128.0 * clampf(hull / 100.0, 0.0, 1.0), 4, hc)
		u.text(self, u.f_mono, "%d" % roundi(hull), 274, 842, 15, hc, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		# --- lower right: speed, charges, boost
		_draw_speed(d)

	func _draw_progress(d: Dictionary) -> void:
		# Course progress: the bar is split at the checkpoints into segments with small gaps.
		# Passed road fills white up to the amber marker; the fill stops at each gap, so it
		# never runs over the segment ends or past the marker.
		var u := ui
		var total := u.track.finish_s
		var ps := clampf(float(d["player_s"]), 0.0, total)
		var x0 := 480.0
		var w := 640.0
		var y0 := 92.0
		var h := 7.0
		u.text(self, u.f_mono, u.zone_at(ps), x0, 70, 16, GameUI.WHITE, 0.5, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		u.text(self, u.f_mono, "%.1f / %.1f KM" % [ps / 1000.0, total / 1000.0], x0 + w, 70, 16, GameUI.WHITE, 0.5, HORIZONTAL_ALIGNMENT_RIGHT, 2.0, true)
		var cuts: Array = [0.0]
		for cp in u.level.get("checkpoints", []):
			cuts.append(clampf(float(cp) / total, 0.0, 1.0))
		cuts.append(1.0)
		var x := x0 + w * ps / total
		var gap := 4.0
		for i in cuts.size() - 1:
			var a := x0 + w * float(cuts[i]) + (gap * 0.5 if i > 0 else 0.0)
			var b := x0 + w * float(cuts[i + 1]) - (gap * 0.5 if i < cuts.size() - 2 else 0.0)
			if b - a < 1.0:
				continue
			u.rect(self, a, y0, b - a, h, Color(GameUI.NAVY, 0.6), 0.5)
			u.rect(self, a, y0, b - a, h, Color(GameUI.WHITE, 0.22), 0.5)
			var f := clampf(x, a, b)
			if f > a:
				u.rect(self, a, y0, f - a, h, Color(GameUI.WHITE, 0.92), 0.5)
		# Your best run's hologram in time trial: a small cyan tick under the bar.
		var gs := float(d.get("ghost_s", -INF))
		if gs > -1e9:
			var gx := x0 + w * clampf(gs / total, 0.0, 1.0)
			u.rect(self, gx - 1.5, y0 + h + 3, 3, 7, GameUI.CYAN, 0.5)
		# You: an amber tick through the bar.
		u.rect(self, x - 1.5, y0 - 5, 3, h + 10, GameUI.AMBER, 0.5)

	func _draw_notices(_d: Dictionary) -> void:
		# No text pop-ups (checkpoint splits, finish distance, toasts, GO) during the race.
		var u := ui
		if u.wrong_t > 0.8 and fmod(u.wrong_t, 0.6) < 0.4:
			u.text(self, u.f_disp, "WRONG WAY", 800, 222, 46, GameUI.RED, 0.5, HORIZONTAL_ALIGNMENT_CENTER, -1.0, true)

	func _draw_speed(d: Dictionary) -> void:
		# Speedometer after a classic racing dash, in the game's type and colours. One block with
		# shared edges: three digit cells (unlit leading zeros as outlines) and a label column on
		# the first row; under them the slanted speed ticks, the two boost charges and the boost
		# state, all starting at the left edge of the first digit cell and ending at R.
		var u := ui
		var s := u.S(self)
		var kmh := clampi(roundi(absf(float(d["speed"])) * 3.6), 0, 999)
		var digits := "%03d" % kmh
		var lead := 0
		while lead < 2 and digits[lead] == "0":
			lead += 1
		var fs := 104.0
		var dw := u.text_w(self, u.f_disp, "0", fs, -1.0)
		var R := 1535.0                     # right edge of the whole block
		var right := 1446.0                 # right edge of the digits
		var L := right - dw * 3.0           # left edge of the block
		var base := 752.0                   # digit baseline
		var lit_str := digits.substr(lead)
		u.text(self, u.f_disp, lit_str, right, base, fs, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, -1.0, true)
		var font := u.spaced(u.f_disp, roundi(-1.0 * s))
		for k in lead:
			draw_string_outline(font, u.P(self, L + dw * k, base, 1.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(fs * s), maxi(1, roundi(2.0 * s)), Color(GameUI.DIM, 0.35))
		# Label column: KM/H level with the top of the digits, AIR on their baseline.
		var lx := right + 14.0
		u.text(self, u.f_mono, "KM/H", lx, base - 62.0, 16, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		var lights := [["BOOST", bool(d.get("boost", false)), GameUI.AMBER],
			["AIR", bool(d.get("air", false)), GameUI.WHITE]]
		for k in lights.size():
			var on: bool = lights[k][1]
			var col: Color = lights[k][2] if on else Color(GameUI.DIM, 0.3)
			u.text(self, u.f_mono, lights[k][0], lx, base - 31.0 + k * 31.0, 14, col, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, on)
		# Speed ticks: 42 slanted ticks from 0 to 420 km/h, the last stretch (boost-only speeds,
		# above 350 km/h) in amber. The first tick's foot sits on L, the last tick's top on R.
		var n := 42
		var ty := base + 16.0
		var th := 18.0
		var sl := 5.0
		var pitch := (R - L - sl) / n
		var tw := pitch * 0.52
		var frac := clampf(float(kmh) / 420.0, 0.0, 1.0)
		var lit := frac * n
		var zone := int(n * 350.0 / 420.0)
		for k in n:
			var xa := L + k * pitch
			var amber := k >= zone
			var on := float(k) < lit
			var col: Color
			if on:
				col = GameUI.AMBER if amber else GameUI.WHITE
			else:
				col = Color(GameUI.AMBER, 0.28) if amber else Color(GameUI.DIM, 0.22)
			u.poly(self, [[xa + sl, ty], [xa + sl + tw, ty], [xa + tw, ty + th], [xa, ty + th]], col, 1.0)
		# Two charge segments across the same width. A full one is cyan; a filling one shows its share.
		var charges := float(d.get("charges", 0.0))
		var boosting := bool(d.get("boost", false))
		var pulse := 1.0
		if charges >= 1.0 and not u.steady_lights and not boosting:
			pulse = 0.72 + 0.28 * exp(-float(d.get("beat_phase", 0.0)) * 4.0)
		pulse = maxf(pulse, 1.0 if u.flash_t > 0.0 else 0.0)
		var cy := ty + th + 12.0
		var ch := 10.0
		var csl := sl * ch / th
		var cgap := 10.0
		var cw := (R - L - csl - cgap) * 0.5
		for i in 2:
			var x0 := L + i * (cw + cgap)
			u.poly(self, [[x0 + csl, cy], [x0 + csl + cw, cy], [x0 + cw, cy + ch], [x0, cy + ch]], Color(GameUI.NAVY, 0.55), 1.0)
			var f := clampf(charges - i, 0.0, 1.0)
			if f > 0.0:
				var col := GameUI.AMBER if boosting else GameUI.CYAN
				var a := pulse if f >= 1.0 else 0.55
				u.poly(self, [[x0 + csl, cy], [x0 + csl + cw * f, cy], [x0 + cw * f, cy + ch], [x0, cy + ch]], Color(col, a), 1.0)
		var label := "BOOST" if boosting else ("READY" if charges >= 1.0 else "CHARGING")
		var lcol := GameUI.AMBER if boosting else (GameUI.CYAN if charges >= 1.0 else GameUI.DIM)
		u.text(self, u.f_mono, label, L, 842, 16, lcol, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)


## Full-screen menus. One Control draws whichever screen is open and turns the mouse,
## keyboard into focus moves and actions.
class ScreenView:
	extends Control
	var ui: GameUI
	var current := ""
	var from := ""
	var items: Array = []        # {id, kind, rect (mockup units), anchor, ...}
	var focus := 0
	var tab := 0
	var results: Dictionary = {}
	var _drag := ""
	var _brief_tab := 0
	var _hangar_tab := 0
	var _settings_tab := 0
	var _t := 0.0

	const MENU_ITEMS := [["race_brief", "RACE"], ["hangar", "HANGAR"], ["settings", "SETTINGS"], ["credits", "CREDITS"], ["quit", "QUIT"]]
	const PAUSE_ITEMS := [["resume", "RESUME"], ["restart", "RESTART"], ["settings", "SETTINGS"], ["menu", "MAIN MENU"]]
	const SETTING_TABS := ["DISPLAY", "GRAPHICS", "SOUND", "CONTROLS"]
	const SETTING_ROWS := [
		[
			["reduced_motion", "Reduced motion", "toggle", "Calmer camera: no shake, less roll and pull-back."],
			["steady_lights", "Steady lights", "toggle", "No pulsing on the boost indicator and the beat lamps."],
			["widen", "Camera widening", "toggle", "The view widens a little at high speed."],
		],
		[
			["fullscreen", "Fullscreen", "toggle", "The F key also switches."],
			["render_scale", "Render scale", "slider", "Draws the 3D scene at a lower resolution; the interface stays sharp.", 0.5, 1.0, 0.05],
			["shadows", "Shadows", "toggle", "Sun shadows near the road."],
			["scenery_detail", "Scenery detail", "toggle", "Off drops the closest detail on towers and fins."],
			["wisps", "Volumetric clouds", "toggle", "The billowing cloud sea. Off uses a flat, cheaper sea."],
			["reflections", "Reflections", "toggle", "The city mirrored in the tower glass. Off saves six small renders every 600 m."],
			["motion_blur", "Motion blur", "toggle", "Radial blur at the edges of the screen at speed and on boost."],
			["perf_overlay", "Performance overlay", "toggle", "Frame time, GPU time and draw calls. P switches it anywhere."],
		],
		[
			["music_volume", "Music", "slider", "Dimension by Creo.", 0.0, 1.0, 0.05],
			["sfx_volume", "Effects", "slider", "Engines, impacts and cues.", 0.0, 1.0, 0.05],
			["ducking", "Soften music on impact", "toggle", "A hard hit briefly filters the music. It clears as you recover."],
			["audio_offset_ms", "Audio offset", "slider", "Shift the music if the beat lamps feel early or late. [ and ] in the race.", -150.0, 150.0, 5.0],
		],
		[
			["auto_accelerate", "Auto accelerate", "toggle", "On: the pod always accelerates and S brakes. Off: hold W (or RT) to accelerate."],
			["open_controls", "Control layout", "action", "Every key used while racing."],
		],
	]

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP

	var _idle := 0.0
	var _dragging := false

	func _process(dt: float) -> void:
		if visible:
			_t += dt
			if current == "hangar":
				_turn_pod(dt)
			if current == "licences":
				_lic_layout()
			queue_redraw()

	## Hangar turntable: arrows / left stick / right stick turn the pod; after a few seconds
	## without input it turns slowly by itself.
	func _turn_pod(dt: float) -> void:
		var axis := Input.get_axis("ui_left", "ui_right")
		for pad in Input.get_connected_joypads():
			var rx := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X)
			if absf(rx) > 0.2:
				axis += rx
		if absf(axis) > 0.05 or _dragging:
			_idle = 0.0
			ui.hangar_spin += clampf(axis, -1.5, 1.5) * dt * 2.0
		else:
			_idle += dt
			if _idle > 3.0:
				ui.hangar_spin += dt * 0.22 * clampf((_idle - 3.0), 0.0, 1.0)

	func close() -> void:
		visible = false
		current = ""
		_lic_show(false)

	func open(screen_name: String, src: String = "") -> void:
		var name_ := screen_name
		if name_ == "settings" and src != "settings" and current != "settings":
			_settings_tab = 0
		if src != "":
			from = src
		elif name_ in ["menu"]:
			from = ""
		if name_ == "hangar" and current != "hangar":
			ui.hangar_spin = 0.0
			_idle = 0.0
			_dragging = false
		current = name_
		visible = true
		_lic_show(name_ == "licences")
		focus = 0
		_t = 0.0
		_build_items()
		if name_ == "results":
			focus = 0 if items.size() < 2 else _index_of("restart")
		grab_focus()
		queue_redraw()

	func back() -> void:
		match current:
			"briefing", "hangar", "credits":
				ui.open("menu")
			"licences":
				ui.open("credits")
			"guide":
				ui.open("briefing")
			"settings", "controls":
				if from == "pause":
					ui.open("pause")
				elif from == "results":
					ui.open("results")
				elif from == "settings":
					ui.open("settings", "menu")
				else:
					ui.open("menu")
			"pause":
				ui.action.emit("resume")
			"results":
				ui.action.emit("menu")

	func _index_of(id: String) -> int:
		for i in items.size():
			if items[i]["id"] == id:
				return i
		return 0

	# ---------------------------------------------------------- items

	func _build_items() -> void:
		items.clear()
		match current:
			"menu":
				for i in MENU_ITEMS.size():
					items.append({"id": MENU_ITEMS[i][0], "kind": "row", "rect": Rect2(64, 436 + i * 71, 387, 63), "label": MENU_ITEMS[i][1]})
			"pause":
				for i in PAUSE_ITEMS.size():
					items.append({"id": PAUSE_ITEMS[i][0], "kind": "row", "rect": Rect2(64, 395 + i * 71, 387, 63), "label": PAUSE_ITEMS[i][1]})
			"briefing":
				items.append({"id": "start", "kind": "primary", "rect": Rect2(1215, 787, 307, 68), "anchor": 1.0, "label": "START RACE"})
				items.append({"id": "tab0", "kind": "tab", "rect": Rect2(80, 405, 190, 46), "label": "RACE"})
				items.append({"id": "tab1", "kind": "tab", "rect": Rect2(273, 405, 220, 46), "label": "TIME TRIAL"})
			"hangar":
				items.append({"id": "tab0", "kind": "tab", "rect": Rect2(80, 325, 170, 50), "label": "PLAYER"})
				items.append({"id": "tab1", "kind": "tab", "rect": Rect2(273, 325, 170, 50), "label": "RIVALS"})
			"settings":
				for i in SETTING_TABS.size():
					items.append({"id": "tab%d" % i, "kind": "tab", "rect": Rect2(80 + i * 190, 315, 170, 50), "label": SETTING_TABS[i]})
				if _settings_tab < SETTING_ROWS.size():
					var rows: Array = SETTING_ROWS[_settings_tab]
					for i in rows.size():
						# 56 apart: seven rows end at y 773, clear of the hints at 822.
						items.append({"id": rows[i][0], "kind": rows[i][2], "rect": Rect2(72, 385 + i * 56, 690, 52), "row": rows[i]})
				items.append({"id": "done", "kind": "primary", "rect": Rect2(1290, 787, 229, 68), "anchor": 1.0, "label": "DONE"})
			"guide":
				items.append({"id": "start", "kind": "primary", "rect": Rect2(1215, 787, 307, 68), "anchor": 1.0, "label": "START RACE"})
				items.append({"id": "back_btn", "kind": "none", "rect": Rect2(80, 822, 120, 32)})
			"controls", "credits", "licences":
				items.append({"id": "back_btn", "kind": "none", "rect": Rect2(80, 822, 120, 32)})
				if current == "credits":
					items.append({"id": "open_licences", "kind": "link", "rect": Rect2(80, 742, 190, 36), "label": "LICENCES"})
					items.append({"id": "link_github", "kind": "link", "rect": Rect2(290, 742, 150, 36), "label": "GITHUB"})
					items.append({"id": "link_creo", "kind": "link", "rect": Rect2(480, 742, 130, 36), "label": "CREO"})
					items.append({"id": "link_ccby", "kind": "link", "rect": Rect2(650, 742, 190, 36), "label": "CC BY 4.0"})
			"results":
				items.append({"id": "restart", "kind": "primary", "rect": Rect2(1210, 787, 307, 68), "anchor": 1.0, "label": "RACE AGAIN"})
				items.append({"id": "menu", "kind": "none", "rect": Rect2(80, 822, 200, 32)})
		if current == "briefing":
			focus = 0

	func _activate(i: int) -> void:
		if i < 0 or i >= items.size():
			return
		ui.ui_sound.emit("ui_select")
		var it: Dictionary = items[i]
		var id: String = it["id"]
		match current:
			"menu":
				match id:
					"race_brief": ui.open("briefing")
					"hangar": ui.open("hangar")
					"settings": ui.open("settings", "menu")
					"credits": ui.open("credits")
					"quit": ui.action.emit("quit")
			"pause":
				if id == "settings":
					ui.open("settings", "pause")
				else:
					ui.action.emit(id)
			"briefing":
				if id.begins_with("tab"):
					_brief_tab = int(id.substr(3))
				else:
					# Every race: the pilot guide (controls and how the race works) comes first.
					ui.open("guide", "briefing")
					return
			"guide":
				if id == "start":
					ui.action.emit("trial" if _brief_tab == 1 else "race")
				else:
					back()
			"hangar":
				_hangar_tab = int(id.substr(3))
			"settings":
				if id.begins_with("tab"):
					var t := int(id.substr(3))
					_settings_tab = t
					_build_items()
					focus = _index_of(id)
				elif id == "done":
					back()
				elif id == "open_controls":
					ui.open("controls", "settings")
					return
				elif it["kind"] == "toggle":
					ui.setting_changed.emit(id, not bool(ui.settings.get_v(id)))
				elif it["kind"] == "slider":
					_nudge(it, 1)
			"credits":
				if id == "link_github":
					OS.shell_open("https://github.com/artemmoloshtan")
				elif id == "link_creo":
					OS.shell_open("https://creo.bandcamp.com/track/dimension")
				elif id == "link_ccby":
					OS.shell_open("https://creativecommons.org/licenses/by/4.0/")
				elif id == "open_licences":
					ui.open("licences")
					return
				else:
					back()
			"licences":
				back()
			"controls":
				back()
			"results":
				ui.action.emit(id)
		queue_redraw()

	func _nudge(it: Dictionary, dir: int) -> void:
		var row: Array = it["row"]
		var v := float(ui.settings.get_v(row[0]))
		v = clampf(v + dir * float(row[6]), float(row[4]), float(row[5]))
		ui.setting_changed.emit(row[0], int(v) if row[0] == "audio_offset_ms" else v)

	func _set_slider_from_mouse(it: Dictionary, mx: float) -> void:
		var row: Array = it["row"]
		var r: Rect2 = it["rect"]
		var x0 := ui.X(self, r.position.x + 330)
		var w := 230.0 * ui.S(self)
		var k := clampf((mx - x0) / w, 0.0, 1.0)
		var v := lerpf(float(row[4]), float(row[5]), k)
		v = snappedf(v, float(row[6]))
		ui.setting_changed.emit(row[0], int(v) if row[0] == "audio_offset_ms" else v)

	func _item_rect_px(it: Dictionary) -> Rect2:
		var r: Rect2 = it["rect"]
		var a := float(it.get("anchor", 0.0))
		var s := ui.S(self)
		return Rect2(ui.X(self, r.position.x, a), ui.Y(self, r.position.y), r.size.x * s, r.size.y * s)

	func _item_at(p: Vector2) -> int:
		for i in items.size():
			if _item_rect_px(items[i]).has_point(p):
				return i
		return -1

	# ---------------------------------------------------------- input

	func _gui_input(e: InputEvent) -> void:
		if current == "hangar" and e is InputEventMouseMotion and _dragging:
			ui.hangar_spin += (e as InputEventMouseMotion).relative.x * 0.008
			_idle = 0.0
			accept_event()
			return
		if current == "hangar" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if not e.pressed:
				_dragging = false
			elif _hangar_tab == 1 and _rival_row_at(e.position) >= 0:
				ui.hangar_rival = _rival_row_at(e.position)
				accept_event()
				return
			elif _item_at(e.position) < 0 and e.position.y < ui.Y(self, 800):
				_dragging = true
				accept_event()
				return
		if e is InputEventMouseMotion:
			var i := _item_at(e.position)
			# A pointing hand over everything that can be clicked.
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i >= 0 and items[i]["kind"] != "none" else Control.CURSOR_ARROW
			if i >= 0 and items[i]["kind"] != "none":
				focus = i
			if _drag != "" and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
				_set_slider_from_mouse(items[_index_of(_drag)], e.position.x)
			queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := _item_at(e.position)
			if i < 0:
				# Clicks on the key hints at the bottom left act as Esc.
				if e.position.y > ui.Y(self, 815) and e.position.x < ui.X(self, 330):
					back()
				return
			focus = i
			if items[i]["kind"] == "slider":
				_drag = items[i]["id"]
				_set_slider_from_mouse(items[i], e.position.x)
			else:
				_activate(i)
			accept_event()
		elif e is InputEventMouseButton and not e.pressed:
			_drag = ""

	func _input(e: InputEvent) -> void:
		if not visible or not e.is_pressed() or e.is_echo() and not (e.is_action("ui_left") or e.is_action("ui_right") or e.is_action("ui_up") or e.is_action("ui_down")):
			return
		var handled := true
		var tab_key: bool = (e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_TAB) \
			or (e is InputEventJoypadButton and (e.button_index == JOY_BUTTON_LEFT_SHOULDER or e.button_index == JOY_BUTTON_RIGHT_SHOULDER))
		if current == "hangar" and tab_key:
			_activate(_index_of("tab%d" % (1 - _hangar_tab)))
		elif current == "hangar" and (e.is_action("ui_left") or e.is_action("ui_right")):
			handled = true    # turning is read continuously in _process
		elif e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_H and current in ["menu", "pause"]:
			ui.open("controls", current)
		elif e.is_action_pressed("ui_cancel", true) or e.is_action_pressed("pause"):
			back()
		elif e.is_action_pressed("ui_down", true):
			_move(1)
		elif e.is_action_pressed("ui_up", true):
			_move(-1)
		elif e.is_action_pressed("ui_left", true):
			_side(-1)
		elif e.is_action_pressed("ui_right", true):
			_side(1)
		elif e.is_action_pressed("ui_accept"):
			_activate(focus)
		else:
			handled = false
		if handled:
			get_viewport().set_input_as_handled()
			queue_redraw()

	func _move(dir: int) -> void:
		if current == "licences" and lic_box:
			lic_box.get_v_scroll_bar().value += dir * 120.0 * ui.S(self)
			return
		if current == "hangar":
			if _hangar_tab == 1:
				var n_r: int = ui.level.get("opponents", {}).get("list", []).size()
				ui.hangar_rival = posmod(ui.hangar_rival + dir, maxi(n_r, 1))
			return
		var n := items.size()
		if n == 0:
			return
		ui.ui_sound.emit("ui_move")
		for k in n:
			focus = posmod(focus + dir, n)
			if items[focus]["kind"] != "none":
				return

	func _side(dir: int) -> void:
		if items.is_empty():
			return
		var it: Dictionary = items[focus]
		ui.ui_sound.emit("ui_move")
		match it["kind"]:
			"slider":
				_nudge(it, dir)
			"toggle":
				ui.setting_changed.emit(it["id"], not bool(ui.settings.get_v(it["id"])))
			"tab":
				var tabs := items.filter(func(x): return x["kind"] == "tab")
				var idx := tabs.find(it)
				var nxt: Dictionary = tabs[posmod(idx + dir, tabs.size())]
				focus = items.find(nxt)
				_activate(focus)
			_:
				if current in ["briefing", "hangar"]:
					var t := "tab%d" % (1 if dir > 0 else 0)
					_activate(_index_of(t))

	# ---------------------------------------------------------- drawing

	func _draw() -> void:
		match current:
			"menu": _draw_menu()
			"briefing": _draw_briefing()
			"hangar": _draw_hangar()
			"pause": _draw_pause()
			"settings": _draw_settings()
			"controls": _draw_controls()
			"guide": _draw_guide()
			"credits": _draw_credits()
			"licences": _draw_licences()
			"results": _draw_results()

	func _cover(t: Texture2D, mod: Color = Color.WHITE) -> void:
		if t == null:
			draw_rect(Rect2(Vector2.ZERO, size), GameUI.NAVY)
			return
		var ts := t.get_size()
		var k := maxf(size.x / ts.x, size.y / ts.y)
		var sz := ts * k
		draw_texture_rect(t, Rect2((size - sz) * 0.5, sz), false, mod)

	func _left_shade(width: float, a: float) -> void:
		# Dark gradient from the left so text stays readable over a bright scene.
		var s := ui.S(self)
		var cols := PackedColorArray([Color(GameUI.NAVY, a), Color(GameUI.NAVY, 0.0), Color(GameUI.NAVY, 0.0), Color(GameUI.NAVY, a)])
		var w := width * s
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]), cols)

	func _top_shade(h: float, a: float) -> void:
		var y := h * ui.S(self)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, y), Vector2(0, y)]),
			PackedColorArray([Color(GameUI.NAVY, a), Color(GameUI.NAVY, a), Color(GameUI.NAVY, 0.0), Color(GameUI.NAVY, 0.0)]))

	func _row_button(it: Dictionary, focused: bool) -> void:
		var r: Rect2 = it["rect"]
		var x := r.position.x
		var y := r.position.y
		var pts := [[x + 18, y], [x + 387, y], [x + 369, y + 63], [x, y + 63]]
		# The label starts just inside the slanted left edge, the same inset as the primary
		# buttons' labels.
		if focused:
			ui.poly(self, pts, GameUI.AMBER)
			ui.text(self, ui.f_disp, it["label"], x + 40, y + 44, 35, GameUI.NAVY, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -0.84)
			ui.text(self, ui.f_disp, "›", x + 328, y + 44, 42, GameUI.NAVY)
		else:
			ui.poly(self, pts, Color(GameUI.NAVY, 0.44))
			ui.text(self, ui.f_disp, it["label"], x + 40, y + 44, 35, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -0.84)

	func _primary(it: Dictionary, focused: bool) -> void:
		var r: Rect2 = it["rect"]
		var x := r.position.x
		var y := r.position.y
		var w := r.size.x
		var col := GameUI.AMBER if focused else Color(GameUI.AMBER, 0.82)
		ui.poly(self, [[x + 18, y], [x + w, y], [x + w - 18, y + 68], [x, y + 68]], col, 1.0)
		if focused:
			var s := ui.S(self)
			var pts := PackedVector2Array([ui.P(self, x + 18, y, 1.0), ui.P(self, x + w, y, 1.0), ui.P(self, x + w - 18, y + 68, 1.0), ui.P(self, x, y + 68, 1.0), ui.P(self, x + 18, y, 1.0)])
			draw_polyline(pts, Color(GameUI.WHITE, 0.55 + 0.25 * sin(_t * 4.0)), 2.0 * s)
		ui.text(self, ui.f_disp, it["label"], x + 33, y + 46, 32, GameUI.NAVY, 1.0, HORIZONTAL_ALIGNMENT_LEFT, -0.77)
		ui.text(self, ui.f_disp, "›", x + w - 56, y + 46, 38, GameUI.NAVY, 1.0)

	func _bottom_hints(pairs: Array) -> void:
		var x := 80.0
		for p in pairs:
			x = ui.key_hint(self, p[0], p[1], x, 822) + 54.0

	func _tab(it: Dictionary, active: bool, focused: bool) -> void:
		var r: Rect2 = it["rect"]
		var col := GameUI.AMBER if active else (GameUI.WHITE if focused else GameUI.DIM)
		var w := ui.text(self, ui.f_mono, it["label"], r.position.x, r.position.y + 27, 19 if current == "settings" else 17, col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		if active:
			ui.rect(self, r.position.x, r.position.y + 46, maxf(w + 10, 153), 3, GameUI.AMBER)
		elif focused:
			ui.rect(self, r.position.x, r.position.y + 46, w + 10, 2, Color(GameUI.WHITE, 0.5))

	func _draw_menu() -> void:
		# The live scene shows through: the pod idling on the track at sunset.
		_left_shade(820, 0.78)
		_top_shade(140, 0.45)
		ui.header(self, "MAIN MENU", "PILOT   /   01")
		# vel + octave: velocity and the octave, so the second half takes the amber. Always lower case.
		var vw := ui.text(self, ui.f_disp, "vel", 72, 366, 158, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.8)
		ui.text(self, ui.f_disp, "octave", 72 + vw, 366, 158, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.8)
		for i in items.size():
			_row_button(items[i], i == focus)
		_bottom_hints([[ui.pad_or("UP/DN", "D-PAD"), "NAVIGATE"], [ui.pad_or("ENTER", "A"), "SELECT"]])
		var w := ui.key_hint_w(self, "H", "CONTROLS")
		ui.key_hint(self, "H", "CONTROLS", 1500 - w, 822, 1.0)

	func _draw_briefing() -> void:
		var s := ui.S(self)
		_plain_background()
		ui.header(self, "RACE BRIEFING", "C01   /   GRAPHITE")
		var trial := _brief_tab == 1
		ui.text(self, ui.f_disp, "DIMENSION", 74, 325, 114, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.7, true)
		_waveform_icon(84, 359)
		ui.text(self, ui.f_mono, "CREO   /   115 BPM", 155, 378, 17, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
		for i in 2:
			var it: Dictionary = items[1 + i]
			_tab_button(it, _brief_tab == i, focus == 1 + i)
		var best := ui.settings.best_time("trial" if trial else "race")
		var rivals := str(ui.level.get("opponents", {}).get("list", []).size()).pad_zeros(2)
		var cps_n := str(ui.level.get("checkpoints", []).size()).pad_zeros(2)
		var stats := [["DISTANCE", "%.1f KM" % (ui.track.finish_s / 1000.0)], ["RIVALS" if not trial else "CHECKPOINTS", rivals if not trial else cps_n], ["BEST TIME", GameUI.fmt_time(best) if best >= 0.0 else "NONE YET"]]
		var xs := [80, 310, 448]
		for i in 3:
			ui.text(self, ui.f_mono, stats[i][0], xs[i], 496, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0, true)
			ui.text(self, ui.f_disp, stats[i][1], xs[i], 554, 49, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.18, true)
		ui.rect(self, 80, 640, 634, 1, Color(GameUI.WHITE, 0.32))
		var lines := ["Three hologram rivals start ahead of you: Rookie, Pro and Ace.", "Clean driving above 250 km/h earns boost. You can hold two."]
		if trial:
			lines = ["Your best run drives alongside you as a hologram.", "The gap to it shows in the top left."]
		ui.text(self, ui.f_body, lines[0], 80, 684, 20, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		ui.text(self, ui.f_body, lines[1], 80, 716, 20, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 0.0, true)
		_brief_map()
		ui.key_hint(self, ui.pad_or("ESC", "B"), "MENU", 80, 822, 0.0, true)
		_primary(items[0], focus == 0)

	## The course map on the right of the briefing, on a dark glass panel over the skyline.
	func _brief_map() -> void:
		var s := ui.S(self)
		var bx := GameUI.BRIEF_BOX
		var panel := Rect2(bx.position - Vector2(45, 85), bx.size + Vector2(90, 175))
		ui.rect(self, panel.position.x, panel.position.y, panel.size.x, panel.size.y, Color(GameUI.BG, 0.72), 1.0)
		var pr := Rect2(ui.P(self, panel.position.x, panel.position.y, 1.0), panel.size * s)
		draw_rect(pr, Color(GameUI.CYAN, 0.22), false, 1.0 * s)
		ui.text(self, ui.f_mono, "ROUTE", panel.position.x + 30, panel.position.y + 42, 17, GameUI.CYAN, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		ui.text(self, ui.f_mono, "%.1f KM" % (ui.track.finish_s / 1000.0), panel.end.x - 30, panel.position.y + 42, 17, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0)
		var pts := ui.brief_pts
		var base := ui.brief_base
		var n := pts.size()
		if n < 2:
			return
		var P := func(v: Vector2) -> Vector2: return ui.P(self, v.x, v.y, 1.0)
		# Shadow on the ground and the curtain down to it.
		for i in range(0, n, 3):
			draw_line(P.call(pts[i]), P.call(base[i]), Color(GameUI.CYAN, 0.11), 1.0 * s)
		for i in n - 1:
			draw_line(P.call(base[i]), P.call(base[i + 1]), Color(GameUI.CYAN, 0.16), 1.2 * s)
		# The route: a soft glow, then the line, amber through the city, cyan in the outlands.
		for pass_i in 2:
			for i in n - 1:
				var col := GameUI.AMBER if ui.brief_city[i] == 1 else GameUI.CYAN
				var w := 9.0 if pass_i == 0 else 3.0
				draw_line(P.call(pts[i]), P.call(pts[i + 1]), Color(col, 0.2 if pass_i == 0 else 1.0), w * s)
		# Checkpoints, start and finish.
		var cps: Array = ui.level.get("checkpoints", [])
		for k in cps.size():
			var c: Vector2 = P.call(ui.brief_point(float(cps[k])))
			draw_circle(c, 5.0 * s, GameUI.BG)
			draw_arc(c, 5.0 * s, 0.0, TAU, 20, GameUI.WHITE, 1.6 * s)
		for pair in [[0.0, "START"], [ui.track.finish_s, "FINISH"]]:
			var c: Vector2 = P.call(ui.brief_point(float(pair[0])))
			draw_circle(c, 8.0 * s, GameUI.AMBER)
			draw_arc(c, 14.0 * s, 0.0, TAU, 28, Color(GameUI.AMBER, 0.6), 1.5 * s)
			var mp: Vector2 = ui.brief_point(float(pair[0]))
			var lw := ui.text_w(self, ui.f_mono, pair[1], 15, 2.0) + 18.0
			var ly := mp.y + 26.0 if mp.y < bx.get_center().y else mp.y - 48.0
			var lx := clampf(mp.x - lw * 0.5, panel.position.x + 10.0, panel.end.x - lw - 10.0)
			ui.rect(self, lx, ly, lw, 26, Color(GameUI.BG, 0.9), 1.0)
			ui.text(self, ui.f_mono, pair[1], lx + 9, ly + 19, 15, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		# Legend.
		var ly2 := panel.end.y - 26.0
		var lx2 := panel.position.x + 30.0
		ui.rect(self, lx2, ly2 - 11, 22, 4, GameUI.AMBER, 1.0)
		var w1 := ui.text(self, ui.f_mono, "CITY", lx2 + 32, ly2, 14, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		var lx3 := lx2 + 32 + w1 + 34
		ui.rect(self, lx3, ly2 - 11, 22, 4, GameUI.CYAN, 1.0)
		var w2 := ui.text(self, ui.f_mono, "OUTLANDS", lx3 + 32, ly2, 14, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		var lx4 := lx3 + 32 + w2 + 34
		draw_arc(ui.P(self, lx4 + 6, ly2 - 9, 1.0), 5.0 * s, 0.0, TAU, 20, GameUI.WHITE, 1.6 * s)
		ui.text(self, ui.f_mono, "%d CHECKPOINTS" % cps.size(), lx4 + 22, ly2, 14, GameUI.WHITE, 1.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)

	## A tab drawn as a real button: a box, amber when selected, a bright edge under the pointer.
	func _tab_button(it: Dictionary, active: bool, focused: bool) -> void:
		var r: Rect2 = it["rect"]
		var s := ui.S(self)
		var bg := GameUI.AMBER if active else Color(GameUI.BG, 0.78)
		ui.rect(self, r.position.x, r.position.y, r.size.x, r.size.y, bg)
		var edge := GameUI.WHITE if focused else Color(GameUI.WHITE, 0.0 if active else 0.28)
		draw_rect(Rect2(ui.P(self, r.position.x, r.position.y), r.size * s), edge, false, (2.0 if focused else 1.0) * s)
		var col := GameUI.NAVY if active else GameUI.WHITE
		ui.text(self, ui.f_mono, it["label"], r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 6, 17, col, 0.0, HORIZONTAL_ALIGNMENT_CENTER, 2.0)

	func _bottom_shade(h: float, a: float) -> void:
		var y := size.y - h * ui.S(self)
		draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, size.y), Vector2(0, size.y)]),
			PackedColorArray([Color(GameUI.NAVY, 0.0), Color(GameUI.NAVY, 0.0), Color(GameUI.NAVY, a), Color(GameUI.NAVY, a)]))

	func _waveform_icon(x: float, y: float) -> void:
		var hs := [8, 13, 22, 10, 14, 24, 17, 9, 12, 5]
		for i in hs.size():
			var h := float(hs[i])
			ui.rect(self, x + i * 5, y + 12 - h * 0.5, 2.7, h, GameUI.CYAN)

	func _draw_hangar() -> void:
		# The camera has moved in on the pod (main.gd); this page lays the stats over it.
		_left_shade(760, 0.82)
		_top_shade(140, 0.45)
		ui.header(self, "HANGAR", "TWIN TURBINE   /   C01")
		for i in 2:
			_tab(items[i], _hangar_tab == i, focus == i)
		var hc: Dictionary = ui.level.get("handling", {})
		if _hangar_tab == 0:
			ui.text(self, ui.f_disp, "GRAPHITE", 75, 285, 91, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.18)
			var top := roundi(float(hc.get("top_speed", 92.0)) * 3.6)
			_stat_grid([["LENGTH", "4.74 M"], ["WIDTH", "2.10 M"], ["HEIGHT", "0.83 M"],
				["TOP SPEED", "%d KM/H" % top], ["BOOST", "2 CHARGES"], ["HULL", "100"]])
		else:
			var lst: Array = ui.level.get("opponents", {}).get("list", [])
			var base: Dictionary = ui.level.get("rival", {})
			var o: Dictionary = lst[clampi(ui.hangar_rival, 0, lst.size() - 1)] if lst.size() > 0 else {}
			ui.text(self, ui.f_disp, String(o.get("name", "")).to_upper(), 75, 285, 91, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.18)
			_stat_grid([["TOP SPEED", "%d KM/H" % roundi(float(o.get("cruise_speed", base.get("cruise_speed", 89.5))) * 3.6)],
				["GRIP", "%d" % roundi(float(o.get("grip", base.get("grip", 110.0))))],
				["ACCEL", "%.1f" % float(o.get("accel", base.get("accel", 5.0)))],
				["LINE", "±%.2f M" % float(o.get("line_error", 0.0))],
				["START", "+%d M" % roundi(float(o.get("start_gap", 40.0)))],
				["FORM", "HOLOGRAM"]])
			for k in lst.size():
				var e: Dictionary = lst[k]
				var cc: Array = e.get("color", [1, 1, 1])
				var col := Color(float(cc[0]), float(cc[1]), float(cc[2]))
				var y := 640 + k * 40
				var sel := k == ui.hangar_rival
				ui.rect(self, 80, y - 26, 300, 34, Color(GameUI.AMBER, 0.16) if sel else Color(GameUI.NAVY, 0.5))
				ui.rect(self, 80, y - 26, 4, 34, col)
				ui.text(self, ui.f_disp, String(e.get("name", "")).to_upper(), 98, y - 1, 26, GameUI.WHITE if sel else GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -0.6)
		var hints := [[ui.pad_or("ESC", "B"), "BACK"], [ui.pad_or("◀ ▶", "R STICK"), "TURN"], [ui.pad_or("TAB", "LB/RB"), "SWITCH"]]
		if _hangar_tab == 1:
			hints.append([ui.pad_or("▲ ▼", "D-PAD"), "PILOT"])
		_bottom_hints(hints)
		ui.text(self, ui.f_mono, "DRAG TO TURN", 1521, 845, 14, GameUI.DIM, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0)

	func _rival_row_at(p: Vector2) -> int:
		var n: int = ui.level.get("opponents", {}).get("list", []).size()
		for k in n:
			var r := Rect2(ui.P(self, 80, 614 + k * 40), Vector2(300, 34) * ui.S(self))
			if r.has_point(p):
				return k
		return -1

	func _stat_grid(stats: Array) -> void:
		for i in stats.size():
			var x := 80 + (i % 3) * 205
			var y := 430 + (i / 3) * 104
			ui.text(self, ui.f_mono, stats[i][0], x, y, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			ui.text(self, ui.f_disp, stats[i][1], x, y + 52, 42, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.0)

	func _draw_pause() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(GameUI.NAVY, 0.25))
		_left_shade(900, 0.82)
		_top_shade(130, 0.5)
		ui.header(self, "DIMENSION", "")
		ui.text(self, ui.f_disp, "PAUSED", 75, 318, 105, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.5)
		for i in items.size():
			_row_button(items[i], i == focus)
		_bottom_hints([[ui.pad_or("ESC", "MENU"), "RESUME"]])
		var w := ui.key_hint_w(self, "H", "CONTROLS")
		ui.key_hint(self, "H", "CONTROLS", 1500 - w, 822, 1.0)

	func _plain_background() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), GameUI.BG)

	## Text wrapped to a width (mockup units); baseline of the first line at y.
	func _wrapped(t: String, x: float, y: float, width: float, font_size: float, col: Color, anchor := 0.0) -> void:
		var s := ui.S(self)
		var fs := maxi(1, roundi(font_size * s))
		var pos := ui.P(self, x, y, anchor)
		draw_multiline_string(ui.f_body, pos, t, HORIZONTAL_ALIGNMENT_LEFT, width * s, fs, -1, col)

	func _draw_settings() -> void:
		_plain_background()
		ui.header(self, "PREFERENCES", "PILOT   /   01")
		ui.text(self, ui.f_disp, "SETTINGS", 75, 259, 93, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.23)
		var desc := ""
		for i in items.size():
			var it: Dictionary = items[i]
			var f := i == focus
			match it["kind"]:
				"tab":
					_tab(it, int(String(it["id"]).substr(3)) == _settings_tab, f)
				"action":
					var r: Rect2 = it["rect"]
					var row: Array = it["row"]
					if f:
						ui.rect(self, r.position.x, r.position.y, r.size.x, r.size.y, Color(GameUI.AMBER, 0.12))
						ui.rect(self, r.position.x, r.position.y, 4, r.size.y, GameUI.AMBER)
						desc = row[3]
					ui.text(self, ui.f_body, row[1], 84, r.position.y + 35, 25, GameUI.WHITE)
					ui.text(self, ui.f_disp, "›", 750, r.position.y + 38, 34, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_RIGHT)
				"toggle", "slider":
					var r: Rect2 = it["rect"]
					var row: Array = it["row"]
					var idx := items.filter(func(x): return x["kind"] in ["toggle", "slider", "action"]).find(it)
					ui.rect(self, r.position.x, r.position.y, r.size.x, r.size.y, Color(GameUI.WHITE, 0.04 if idx % 2 == 0 else 0.0))
					if f:
						ui.rect(self, r.position.x, r.position.y, r.size.x, r.size.y, Color(GameUI.AMBER, 0.12))
						ui.rect(self, r.position.x, r.position.y, 4, r.size.y, GameUI.AMBER)
						desc = row[3]
					ui.text(self, ui.f_body, row[1], 84, r.position.y + 35, 25, GameUI.WHITE)
					var v: Variant = ui.settings.get_v(row[0])
					if it["kind"] == "toggle":
						ui.text(self, ui.f_mono, "ON" if bool(v) else "OFF", 750, r.position.y + 34, 21, GameUI.AMBER if bool(v) else GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0)
					else:
						var lo := float(row[4])
						var hi := float(row[5])
						var k := (float(v) - lo) / (hi - lo)
						var sy := r.position.y + r.size.y * 0.5 - 2.0
						ui.rect(self, 402, sy, 230, 4, Color(GameUI.DIM, 0.4))
						if row[0] == "audio_offset_ms":
							var mid := 402 + 115.0
							var px := 402 + 230.0 * k
							ui.rect(self, minf(mid, px), sy, absf(px - mid), 4, GameUI.AMBER)
							ui.rect(self, mid - 1, sy - 6, 2, 16, Color(GameUI.WHITE, 0.6))
						else:
							ui.rect(self, 402, sy, 230.0 * k, 4, GameUI.AMBER)
						draw_circle(ui.P(self, 402 + 230.0 * k, sy + 2), 8.0 * ui.S(self), GameUI.AMBER)
						var vt := ("%+d MS" % int(v)) if row[0] == "audio_offset_ms" else ("%d%%" % roundi(float(v) * 100.0))
						ui.text(self, ui.f_mono, vt, 750, r.position.y + 34, 21, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0)
				"primary":
					_primary(it, f)
		# What the focused setting does, in its own panel on the right (never over the list).
		var focus_row: Array = items[focus].get("row", []) if focus < items.size() else []
		if desc != "" and focus_row.size() > 1:
			# Right-hand panel, but never closer than 60 units to the list (16:10 screens are narrower).
			var vw := size.x / ui.S(self)
			var px := maxf(810.0, vw - 700.0)
			var pw := minf(560.0, vw - px - 60.0)
			ui.text(self, ui.f_mono, "ABOUT", px, 410, 16, GameUI.CYAN, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			ui.text(self, ui.f_disp, String(focus_row[1]).to_upper(), px, 466, 46, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.0)
			_wrapped(desc, px, 512, pw, 23, GameUI.DIM)
		_bottom_hints([[ui.pad_or("ESC", "B"), "BACK"], [ui.pad_or("◀ ▶", "◀ ▶"), "CHANGE"]])

	## Every key used while racing (keyboard only).
	const RACE_KEYS := [["Steer", "A / D   OR   LEFT / RIGHT"], ["Accelerate", "W   OR   UP"],
		["Brake", "S   OR   DOWN"], ["Boost", "SPACE"], ["Skip the countdown", "ENTER"], ["Pause", "ESC"],
		["Restart the race", "R"], ["Music on / off", "M"], ["Performance overlay", "P"],
		["Audio offset  - / +", "[   /   ]"],
		["Fullscreen", "F"], ["Hide the HUD", "H"]]

	## anchor 1.0 keeps a table on the right edge at any window shape (16:10 Mac screens too).
	func _key_table(title: String, rows: Array, x: float, y: float, w: float, key_x: float, row_h: float = 38.0, anchor: float = 0.0) -> void:
		ui.text(self, ui.f_mono, title, x + 9, y - 18, 17, GameUI.CYAN, anchor, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		for i in rows.size():
			var ry := y + i * row_h
			ui.rect(self, x, ry, w, row_h - 1, Color(GameUI.WHITE, 0.042 if i % 2 == 0 else 0.0), anchor)
			ui.text(self, ui.f_body, rows[i][0], x + 10, ry + row_h * 0.66, 21, GameUI.WHITE, anchor)
			ui.text(self, ui.f_mono, rows[i][1], x + key_x, ry + row_h * 0.66, 17, GameUI.AMBER, anchor, HORIZONTAL_ALIGNMENT_LEFT, 1.5)

	func _draw_controls() -> void:
		_plain_background()
		var from_settings := from == "settings"
		ui.header(self, "PREFERENCES" if from_settings else "PILOT GUIDE", "PILOT   /   01")
		ui.text(self, ui.f_disp, "CONTROLS", 75, 236, 94, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.26)
		_key_table("RACING", RACE_KEYS, 72, 312, 740, 380, 36.0)
		_wrapped("The pod accelerates by itself. To hold W instead, turn off Auto accelerate in Settings > Controls.", 470, 196, 520, 20, GameUI.DIM)
		_bottom_hints([["ESC", "BACK"]])

	## Shown once, before the first race: how the race works, and the keys.
	const GUIDE := [
		["THE POD", "The pod accelerates by itself. Every corner can be taken flat out on a clean line: wide in, clip the inside, wide out."],
		["BOOST", "You start with two boosts and can hold two at most. Four seconds of clean driving above 250 km/h earns one back."],
		["SPEED PADS", "Cyan chevron pads on the road give a short burst of speed."],
		["EDGE FIELDS", "The track edges are energy fields. Brushing one pushes you back. A hard hit costs speed and hull. The hull repairs itself over time, and if you wreck you are put back on the track."],
		["TRACK", "Magenta edges mark magnetic road that holds you through loops and corkscrews. Take jumps at speed and land straight."],
		["THE RACE", "Three hologram rivals start ahead of you: Rookie, Pro and Ace. They cannot hit you."],
	]

	func _draw_guide() -> void:
		_plain_background()
		ui.header(self, "PILOT GUIDE", "FIRST RACE")
		ui.text(self, ui.f_disp, "BEFORE YOU RACE", 75, 200, 72, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.7)
		var y := 252.0
		var s := ui.S(self)
		# Table hugs the right edge; on narrower screens (16:10, 4:3) it and the text column shrink so nothing overlaps.
		var vw := size.x / s
		var tw := 628.0
		if vw - 72.0 - tw < 721.0:
			tw = maxf(560.0, vw - 72.0 - 721.0)
		var tx := vw - 72.0 - tw
		var cw := minf(640.0, tx - 81.0 - 40.0)
		for g in GUIDE:
			ui.text(self, ui.f_mono, g[0], 81, y, 16, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			_wrapped(g[1], 81, y + 27, cw, 19, GameUI.WHITE)
			# Each block is as tall as its wrapped text.
			var h := ui.f_body.get_multiline_string_size(g[1], HORIZONTAL_ALIGNMENT_LEFT, cw * s, maxi(1, roundi(19.0 * s))).y / s
			y += 27.0 + h + 9.0
		_key_table("CONTROLS", RACE_KEYS, tx, 262, tw, tw * 0.478, 36.0)
		ui.text(self, ui.f_body, "Press H in the menus to see the keys again.", tx, 760, 19, GameUI.DIM)
		_bottom_hints([["ESC", "BACK"]])
		_primary(items[0], focus == 0)

	func _draw_credits() -> void:
		_plain_background()
		ui.header(self, "CREDITS", "")
		ui.text(self, ui.f_mono, "A GAME BY", 80, 190, 17, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		ui.text(self, ui.f_disp, "artemmoloshtan", 75, 296, 104, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -2.4)
		ui.text(self, ui.f_body, "Game design, track, 3D models and art", 80, 340, 22, GameUI.DIM)
		var blocks := [
			[80, 412, "MUSIC", ["Dimension by Creo", "Creative Commons Attribution 4.0", "Trimmed, looped and filtered for the race"]],
			[460, 412, "SOUND", ["Menu music and sound effects", "made for veloctave"]],
			[840, 412, "FONTS", ["Barlow by Jeremy Tribby", "Courier Prime by Alan Dague-Greene", "SIL Open Font License 1.1"]],
			[80, 580, "ENGINE", ["Godot Engine, MIT License", "© 2014-present Godot Engine contributors", "© 2007-2014 Juan Linietsky, Ariel Manzur"]],
			[460, 580, "3D MODELLING", ["Blender, GNU GPL", "© Blender Foundation", "blender.org"]],
			[840, 580, "AI TOOLS", ["Claude by Anthropic", "ChatGPT by OpenAI"]],
		]
		for b in blocks:
			ui.text(self, ui.f_mono, b[2], b[0], b[1], 15, GameUI.CYAN, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			var lines: Array = b[3]
			for k in lines.size():
				# AI TOOLS lists two tools of equal standing, so both lines get the title style.
				var main: bool = k == 0 or b[2] == "AI TOOLS"
				ui.text(self, ui.f_body, lines[k], b[0], b[1] + 34 + k * 29, 21 if main else 18, GameUI.WHITE if main else GameUI.DIM)
		for i in items.size():
			var it: Dictionary = items[i]
			if it["kind"] != "link":
				continue
			var r: Rect2 = it["rect"]
			var col := GameUI.WHITE if i == focus else GameUI.CYAN
			var w := ui.text(self, ui.f_mono, it["label"], r.position.x, r.position.y + 26, 17, col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			var a := ui.P(self, r.position.x + w + 12, r.position.y + 26)
			var s := ui.S(self)
			if String(it["id"]).begins_with("link_"):
				# Opens in the browser: an arrow out of the box.
				draw_line(a, a + Vector2(12, -12) * s, col, 2.0 * s)
				draw_line(a + Vector2(3, -12) * s, a + Vector2(12, -12) * s, col, 2.0 * s)
				draw_line(a + Vector2(12, -12) * s, a + Vector2(12, -3) * s, col, 2.0 * s)
			else:
				draw_line(a + Vector2(2, -14) * s, a + Vector2(9, -7) * s, col, 2.0 * s)
				draw_line(a + Vector2(9, -7) * s, a + Vector2(2, 0) * s, col, 2.0 * s)
		_bottom_hints([[ui.pad_or("ESC", "B"), "BACK"], [ui.pad_or("ENTER", "A"), "OPEN"]])
		ui.text(self, ui.f_mono, "VERSION " + str(ProjectSettings.get_setting("application/config/version", "1.0")), 1521, 845, 14, GameUI.DIM, 1.0, HORIZONTAL_ALIGNMENT_RIGHT, 2.0)

	# ---- licences: every notice the shipped game has to carry, in a scrolling text box
	var lic_box: RichTextLabel

	func _lic_show(on: bool) -> void:
		if on and lic_box == null:
			lic_box = RichTextLabel.new()
			lic_box.scroll_active = true
			lic_box.selection_enabled = true
			lic_box.focus_mode = Control.FOCUS_NONE
			lic_box.add_theme_font_override("normal_font", ui.f_body)
			lic_box.add_theme_font_override("mono_font", ui.f_mono)
			lic_box.add_theme_color_override("default_color", GameUI.DIM)
			add_child(lic_box)
			_licence_text()
		if lic_box:
			lic_box.visible = on
			if on:
				lic_box.scroll_to_line(0)
				_lic_layout()

	func _lic_layout() -> void:
		var s := ui.S(self)
		lic_box.position = Vector2(ui.X(self, 80), ui.Y(self, 236))
		lic_box.size = Vector2(minf(size.x - ui.X(self, 80) * 2.0, 1100.0 * s), ui.Y(self, 790) - ui.Y(self, 236))
		lic_box.add_theme_font_size_override("normal_font_size", maxi(1, roundi(17.0 * s)))
		lic_box.add_theme_font_size_override("mono_font_size", maxi(1, roundi(16.0 * s)))

	func _licence_text() -> void:
		var b := lic_box
		b.clear()
		var head := func(t: String) -> void:
			b.push_mono()
			b.push_color(GameUI.AMBER)
			b.add_text(t + "\n\n")
			b.pop()
			b.pop()
		head.call("VELOCTAVE")
		b.add_text("A game by artemmoloshtan (https://github.com/artemmoloshtan). Copyright (c) 2026 artemmoloshtan.\n\n")
		head.call("3D MODELLING")
		b.add_text("Models made in Blender (blender.org), free software under the GNU GPL, © Blender Foundation. Work made with Blender belongs to its author and carries no Blender licence.\n\n")
		head.call("AI TOOLS")
		b.add_text("Made with the help of Claude by Anthropic and ChatGPT by OpenAI.\n\n")
		head.call("MUSIC")
		b.add_text("Dimension by Creo (https://creo.bandcamp.com/track/dimension), licensed under the Creative Commons Attribution 4.0 International licence (https://creativecommons.org/licenses/by/4.0/). Changes: trimmed and looped for the race, mixed with the game's sound and filtered during play.\n\n")
		head.call("FONTS")
		b.add_text("Barlow by Jeremy Tribby and Courier Prime by Alan Dague-Greene, under the SIL Open Font License 1.1:\n\n")
		for f in ["res://ui/fonts/OFL_Barlow.txt", "res://ui/fonts/OFL_CourierPrime.txt"]:
			if FileAccess.file_exists(f):
				b.add_text(FileAccess.get_file_as_string(f).strip_edges() + "\n\n")
		head.call("GODOT ENGINE")
		b.add_text("This game uses Godot Engine, available under the following licence:\n\n" + Engine.get_license_text().strip_edges() + "\n\n")
		head.call("THIRD-PARTY COMPONENTS OF GODOT ENGINE")
		for info in Engine.get_copyright_info():
			b.push_color(GameUI.WHITE)
			b.add_text(String(info["name"]) + "\n")
			b.pop()
			for part in info["parts"]:
				for c in part["copyright"]:
					b.add_text("    © " + String(c) + "\n")
				b.add_text("    Licence: " + String(part["license"]) + "\n")
			b.add_text("\n")
		head.call("LICENCE TEXTS")
		var li := Engine.get_license_info()
		for k in li.keys():
			b.push_color(GameUI.WHITE)
			b.add_text(String(k) + "\n\n")
			b.pop()
			b.add_text(String(li[k]).strip_edges() + "\n\n")

	func _draw_licences() -> void:
		_plain_background()
		ui.header(self, "CREDITS", "")
		ui.text(self, ui.f_disp, "LICENCES", 75, 200, 72, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.7)
		_bottom_hints([[ui.pad_or("ESC", "B"), "BACK"], [ui.pad_or("UP/DN", "D-PAD"), "SCROLL"]])

	func _draw_results() -> void:
		var d := results
		_left_shade(1000, 0.85)
		_top_shade(130, 0.6)
		ui.header(self, "RESULTS", "")
		ui.text(self, ui.f_mono, "DIMENSION   /   %.1f KM" % (ui.track.finish_s / 1000.0), 80, 190, 17, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		var race := String(d.get("mode", "race")) == "race"
		var field: Array = d.get("field", [])
		var place := 1
		for i in field.size():
			if field[i]["you"]:
				place = i + 1
		if race:
			var w := ui.text(self, ui.f_disp, GameUI._ordinal(place).to_upper(), 75, 337, 147, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.5)
			ui.text(self, ui.f_disp, "PLACE", 75 + w + 22, 337, 147, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.5)
		else:
			var w2 := ui.text(self, ui.f_disp, "TIME", 75, 337, 147, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.5)
			ui.text(self, ui.f_disp, "TRIAL", 75 + w2 + 22, 337, 147, GameUI.AMBER, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -3.5)
		var t := float(d.get("time", -1.0))
		var prev := float(d.get("prev_best", -1.0))
		ui.text(self, ui.f_mono, "RACE TIME", 80, 422, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		ui.text(self, ui.f_disp, GameUI.fmt_time(t), 80, 480, 49, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.18)
		var best_label := "BEST"
		var best_text := GameUI.fmt_time(float(d.get("best", -1.0)))
		if prev < 0.0 and t >= 0.0:
			best_label = "FIRST FINISH"
			best_text = "NEW BEST"
		elif t >= 0.0 and prev >= 0.0:
			best_label = "BEST IMPROVED" if t < prev else "FROM BEST"
			best_text = GameUI.fmt_delta(t - prev) + " S"
		ui.text(self, ui.f_mono, best_label, 354, 422, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
		ui.text(self, ui.f_disp, best_text, 354, 480, 49, GameUI.CYAN if (prev >= 0.0 and t < prev) or prev < 0.0 else GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -1.18)
		if race:
			for i in field.size():
				var e: Dictionary = field[i]
				var y := 530 + i * 64
				var you := bool(e["you"])
				ui.rect(self, 80, y, 642, 58, Color(GameUI.NAVY, 0.75))
				if you:
					ui.rect(self, 80, y, 642, 58, Color(GameUI.AMBER, 0.19))
					ui.rect(self, 80, y, 4, 58, GameUI.AMBER)
				else:
					ui.rect(self, 80, y, 4, 58, Color(e["color"], 0.9))
				var nm := "YOU" if you else "%s   /   HOLOGRAM" % String(e["name"]).to_upper()
				ui.text(self, ui.f_head, "%02d    %s" % [i + 1, nm], 111, y + 37, 21, GameUI.WHITE)
				var et := float(e["time"])
				var val := ""
				if you:
					val = GameUI.fmt_time(et)
				elif et < 0.0:
					val = "RACING"
				elif t >= 0.0:
					val = GameUI.fmt_delta(et - t)
				else:
					val = GameUI.fmt_time(et)
				ui.text(self, ui.f_disp, val, 700, y + 41, 34, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_RIGHT, -0.8)
		else:
			var splits: Array = d.get("splits", [])
			var bs: Array = d.get("best_splits", [])
			ui.text(self, ui.f_mono, "CHECKPOINTS", 80, 545, 15, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
			for i in splits.size():
				var col := i % 5
				var rowi := i / 5
				var x := 80 + col * 130
				var y := 590 + rowi * 56
				ui.text(self, ui.f_mono, "%02d" % (i + 1), x, y, 14, GameUI.DIM, 0.0, HORIZONTAL_ALIGNMENT_LEFT, 2.0)
				var tx := GameUI.fmt_time(float(splits[i]))
				if bs.size() > i and not bool(d.get("record", false)):
					tx = GameUI.fmt_delta(float(splits[i]) - float(bs[i]))
				ui.text(self, ui.f_disp, tx, x, y + 32, 28, GameUI.WHITE, 0.0, HORIZONTAL_ALIGNMENT_LEFT, -0.6)
		_bottom_hints([[ui.pad_or("ESC", "B"), "MAIN MENU"]])
		_primary(items[0], focus == 0)
