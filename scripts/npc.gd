extends Node3D
## 마을 사람
var role := "talk"
var pose := "Idle_Loop"
var model := "man"
var h: Human
var ag: NavigationAgent3D
var home := Vector3.ZERO
var hyaw := 0.0
var face := 0.0
var scare := 0.0
var tx := Vector3.ZERO
var wait := 0.0
var talk := 0.0
var li := 0
var scripted := false
var umb: Node3D
const C := [Color(.16,.21,.32), Color(.30,.20,.14), Color(.20,.26,.18), Color(.36,.12,.10), Color(.34,.30,.24), Color(.12,.13,.16), Color(.45,.36,.16)]
const CW := [Color(.62,.25,.15), Color(.42,.14,.24), Color(.22,.30,.42), Color(.55,.45,.22), Color(.36,.42,.30), Color(.60,.40,.46)]
func _ready() -> void:
	h = Human.new()
	add_child(h)
	h.setup(model)
	if not scripted:
		if model == "haru": h.tint(CW[randi() % CW.size()], CW[randi() % CW.size()] * .6)
		else: h.tint(C[randi() % C.size()], C[randi() % C.size()] * .7)
		h.scale = Vector3.ONE * randf_range(.95, 1.04)
	home = global_position
	hyaw = rotation.y
	face = hyaw
	rotation.y = 0
	h.rotation.y = face
	h.play(pose)
	h.ap.advance(randf() * 2.5)
	li = randi()
	if role == "walk":
		ag = NavigationAgent3D.new()
		ag.path_desired_distance = .7
		ag.target_desired_distance = .8
		add_child(ag)
		if model == "haru" and randf() < .7:
			umb = load("res://art/bld/umbrella.glb").instantiate()
			umb.top_level = true
			add_child(umb)
			pose = "Walk_Umbrella"
func speak() -> void:
	var L: Array = Story.LINES.get(role, Story.LINES.talk)
	li += 1
	G.game.hud.bark(self, L[li % L.size()], 3.6)
	Snd.ui("type", -2)
	talk = 3.2
func center() -> Vector3: return global_position + Vector3(0, 1.2, 0)
func _process(d: float) -> void:
	if umb:
		umb.visible = h.visible
		var x := h.hand_xf()
		umb.global_transform = Transform3D(Basis.from_euler(Vector3(.12, face, .10)), x.origin + Vector3(0, -.05, 0))
func _physics_process(d: float) -> void:
	if scripted: return
	var p = G.player
	var far: float = global_position.distance_to(p.global_position)
	h.visible = far < 70
	h.ap.active = far < 55
	if far > 85: return
	scare -= d
	talk -= d
	if G.game.chase and far < 13 and p.h.drawn and scare <= 0 and role != "keeper":
		scare = randf_range(7, 11)
		if randf() < .4: G.game.hud.bark(self, Story.LINES.scared[randi() % 3])
		var u: Vector3 = global_position - p.global_position
		tx = global_position + Vector3(u.x, 0, u.z).normalized() * 18
	if scare > 0:
		if ag:
			go_to(tx, 5.6, d)
			h.play("Sprint_Loop", .2, .8)
		else: h.play("Seiza_Loop" if role in ["talk", "guest", "rest", "vendor"] else pose, .3)
		return
	if talk > 0:
		var v: Vector3 = p.global_position - global_position
		if pose != "Sitting_Idle_Loop": face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * 5))
		h.rotation.y = face
		h.play("Idle_Talking_Loop" if pose != "Sitting_Idle_Loop" else "Sitting_Talking_Loop", .25)
		return
	if ag:
		wait -= d
		if tx == Vector3.ZERO or global_position.distance_to(tx) < 1.8:
			var o: Array = G.game.WAY.filter(func(q): return q.distance_to(global_position) > 9 and q.distance_to(global_position) < 48)
			tx = o[randi() % o.size()] if o.size() else home
			wait = randf_range(0, 6)
		if wait > 0: h.play("Umbrella_Idle_Loop" if umb else "Idle_Loop", .3)
		else:
			go_to(tx, 1.15, d)
			h.play(pose, .3, .9)
	else:
		face = lerp_angle(face, hyaw, minf(1, d * 4))
		h.rotation.y = face
		h.play(pose, .4)
func go_to(p: Vector3, sp: float, d: float) -> void:
	if ag.target_position.distance_to(p) > .6: ag.target_position = p
	if ag.is_navigation_finished():
		tx = Vector3.ZERO
		return
	var n := ag.get_next_path_position()
	var v := n - global_position
	v.y = 0
	if v.length() > .05:
		global_position += v.normalized() * sp * d
		face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * 5))
	global_position.y = move_toward(global_position.y, maxf(City.height(global_position.x, global_position.z) if absf(global_position.x + 60) > 30 else n.y - .2, n.y - .35), d * 3)
	h.rotation.y = face
