extends Node
## 효과음과 음악
var P := {}; var pool: Array[AudioStreamPlayer3D] = []; var pi := 0; var flat: Array[AudioStreamPlayer] = []; var fi := 0
var night: AudioStreamPlayer; var river: AudioStreamPlayer; var fight: AudioStreamPlayer; var kt := 3.0; var kn := 5; var hot := false; var mood := ""; var tracks := {}; var crowd: AudioStreamPlayer
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 18: var a := AudioStreamPlayer3D.new(); a.unit_size = 5; a.max_distance = 60; add_child(a); pool.append(a)
	for i in 8: var a := AudioStreamPlayer.new(); add_child(a); flat.append(a)
	night = loop("night", -9); river = loop("river", -60); fight = loop("fight", -60); crowd = loop("crowd", -60)
	for n in ["theme", "ending", "duel"]: tracks[n] = loop(n, -60)
func st(n: String) -> AudioStream:
	if not P.has(n): P[n] = load("res://snd/%s.wav" % n)
	return P[n]
func loop(n: String, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new(); var s: AudioStreamWAV = st(n).duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate); a.stream = s; a.volume_db = db; add_child(a); a.play(); return a
func at(n: String, p: Vector3, db := 0.0, vary := .06) -> void:
	var a := pool[pi]; pi = (pi + 1) % pool.size(); a.stream = st(n); a.global_position = p; a.volume_db = db; a.pitch_scale = randf_range(1 - vary, 1 + vary); a.play()
func ui(n: String, db := 0.0, pitch := 1.0) -> void:
	var a := flat[fi]; fi = (fi + 1) % flat.size(); a.stream = st(n); a.volume_db = db; a.pitch_scale = pitch; a.play()
func koto(i: int, db := -9.0) -> void: ui("koto%02d" % clampi(i, 0, 11), db)
func fanfare() -> void:
	for i in [3, 5, 7, 10]: koto(i, -4); await get_tree().create_timer(.13, true, false, true).timeout
func _process(d: float) -> void:
	fight.volume_db = move_toward(fight.volume_db, -7.0 if hot and mood == "" else -60.0, d * (90 if hot else 22))
	for n in tracks:
		var on: bool = n == mood
		tracks[n].volume_db = move_toward(tracks[n].volume_db, -5.0 if on else -60.0, d * (40 if on else 16))
	night.volume_db = lerpf(night.volume_db, -16.0 if mood != "" else -9.0, minf(1, d))
	if G.player: river.volume_db = lerpf(river.volume_db, -8.0 - clampf(absf(G.player.global_position.x + 60) - 28, 0, 40) * 1.1, minf(1, d * 2))
	kt -= d
	if kt < 0 and not hot and mood == "": kn = clampi(kn + randi_range(-2, 2), 0, 11); koto(kn, -13); kt = .4 if randf() < .3 else randf_range(1.4, 4.2)

## 장면 음악. 처음부터 다시 튼다
func scene(n: String) -> void:
	if n != mood and tracks.has(n): tracks[n].play()
	mood = n
