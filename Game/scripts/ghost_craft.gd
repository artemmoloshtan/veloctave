class_name GhostCraft
extends Node3D
## Records the player's run at 20 Hz and replays the best time-trial run as a ghost.

const PATH := "user://ghost_trial.bin"
const RATE := 0.05

var rec_t := PackedFloat32Array()
var rec_p := PackedVector3Array()
var rec_q := PackedFloat32Array()
var rec_s := PackedFloat32Array()
var play_s := PackedFloat32Array()
var current_s := -INF
var play_t := PackedFloat32Array()
var play_p := PackedVector3Array()
var play_q := PackedFloat32Array()
var _next := 0.0
var visual: Node3D


func setup() -> void:
	# Your best run, projected as a pale amber hologram of the same pod.
	visual = CraftModel.hologram(Color(1.0, 0.78, 0.5))
	CraftModel.set_hologram_param(visual, "intensity", 0.8)
	add_child(visual)
	visible = false
	load_best()


func start_recording() -> void:
	rec_t.clear(); rec_p.clear(); rec_q.clear(); rec_s.clear()
	_next = 0.0


func record(t: float, xf: Transform3D, s: float) -> void:
	if t < _next:
		return
	_next = t + RATE
	rec_t.append(t)
	rec_s.append(s)
	rec_p.append(xf.origin)
	var q := xf.basis.get_rotation_quaternion()
	rec_q.append_array([q.x, q.y, q.z, q.w])


func save_recording() -> void:
	play_t = rec_t.duplicate(); play_p = rec_p.duplicate(); play_q = rec_q.duplicate(); play_s = rec_s.duplicate()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_var({"t": play_t, "p": play_p, "q": play_q, "s": play_s})


func load_best() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	var d = f.get_var()
	if d is Dictionary and d.has("t"):
		play_t = d["t"]; play_p = d["p"]; play_q = d["q"]; play_s = d.get("s", PackedFloat32Array())


func has_ghost() -> bool:
	return play_t.size() > 2


func playback(t: float) -> void:
	current_s = -INF
	if not has_ghost():
		visible = false
		return
	var i := clampi(play_t.bsearch(t) - 1, 0, play_t.size() - 2)
	if t > play_t[play_t.size() - 1]:
		visible = false
		return
	var u := clampf((t - play_t[i]) / maxf(play_t[i + 1] - play_t[i], 0.001), 0.0, 1.0)
	var q0 := Quaternion(play_q[i * 4], play_q[i * 4 + 1], play_q[i * 4 + 2], play_q[i * 4 + 3])
	var q1 := Quaternion(play_q[i * 4 + 4], play_q[i * 4 + 5], play_q[i * 4 + 6], play_q[i * 4 + 7])
	global_transform = Transform3D(Basis(q0.slerp(q1, u)), play_p[i].lerp(play_p[i + 1], u))
	visible = true
	if play_s.size() == play_t.size():
		current_s = lerpf(play_s[i], play_s[i + 1], u)


