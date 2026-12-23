class_name Horse
extends CharacterBody3D
## 말: 매여 있거나, 달아나거나, 누군가를 태우고 있다
const S := .425
var rider = null
var owned := false
var tied := true
var face := 0.0
var sp := 0.0
var bolt_t := 0.0
var tx := Vector3.ZERO
var v: Node3D
var ap: AnimationPlayer
var cur := ""
var step := 0.0
var turn := 0.0
var air := 0.0
var runaway := false
var called := false
var ag: NavigationAgent3D
var idle := 0.0
var burning := false
static var LIBN := {}
func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = .6
	var c := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = .42
	k.height = 1.5
	c.shape = k
	c.position.y = .78
	add_child(c)
	v = load("res://art/char/horse.glb").instantiate()
	add_child(v)
	v.scale = Vector3.ONE * S
	ap = v.find_children("*", "AnimationPlayer", true, false)[0]
	for n in ap.get_animation_list():
		if n in ["Gallop", "Walk", "Idle", "Idle_2", "Eating", "Idle_Headlow"]: ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var tone: float = [1.0, .45, 1.5, .8][randi() % 4]
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		m.layers = 3
		for i in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(i)
			if mt and mt.resource_name in ["horse_main", "horse_dark", "horse_light"]:
				var q: StandardMaterial3D = mt.duplicate()
				q.albedo_color = Color(q.albedo_color.r * tone, q.albedo_color.g * tone, q.albedo_color.b * tone)
				m.set_surface_override_material(i, q)
	ag = NavigationAgent3D.new()
	ag.path_desired_distance = 1.4
	ag.target_desired_distance = 1.6
	ag.path_max_distance = 5
	add_child(ag)
	play("Idle")
	ap.advance(randf() * 3)
func play(n: String, sp_ := 1.0, bl := .22) -> void:
	if cur != n:
		cur = n
		ap.play(n, bl)
	ap.speed_scale = sp_
func fdir() -> Vector3: return Vector3(sin(face), 0, cos(face))
func center() -> Vector3: return global_position + Vector3(0, 1.1, 0)
func seat() -> Vector3:
	var b := 0.0
	if sp > 3.5: b = .07 * sin(ap.current_animation_position / maxf(.1, ap.current_animation_length) * TAU + 1.2)
	return global_position + Vector3(0, .62 + b, 0) - fdir() * .02
func bolt(from: Vector3) -> void:
	if rider != null: return
	if bolt_t <= 0: Snd.at("neigh", center(), 3)
	tied = false
	called = false
	bolt_t = randf_range(5, 8)
	var u := global_position - from
	u.y = 0
	tx = global_position + u.normalized() * 34
func come(p: Vector3) -> void:
	called = true
	tied = false
	bolt_t = 0
	tx = p
## dir 쪽으로 몬다. want=원하는 속도
func drive(dir: Vector3, want: float, d: float) -> void:
	if dir.length() > .1:
		var a := atan2(dir.x, dir.z)
		var df := angle_difference(face, a)
		var rate := lerpf(3.6, 1.7, clampf(sp / 13.0, 0, 1))
		turn = lerpf(turn, clampf(df * 2.2, -1, 1), minf(1, d * 6))
		face += clampf(df, -rate * d, rate * d)
		if absf(df) > 1.9: want = minf(want, 3.0)
	else: turn = lerpf(turn, 0, minf(1, d * 6))
	sp = move_toward(sp, want, d * (7.5 if want > sp else 11.0))
	var f := fdir()
	var fl := is_on_floor()
	if fl and sp > 4.5: # 낮은 장애물은 뛰어넘는다
		var p := global_position
		var L := 1.0 + sp * .22
		var r := G.ray(p + Vector3(0, .45, 0), p + Vector3(0, .45, 0) + f * L)
		if r and absf(r.normal.y) < .5 and G.ray(p + Vector3(0, 1.5, 0), p + Vector3(0, 1.5, 0) + f * (L + 2.4)).is_empty(): jump()
	velocity.x = f.x * sp
	velocity.z = f.z * sp
	velocity.y = -2.0 if fl and velocity.y <= 0 else velocity.y - 18 * d
	air = 0.0 if fl else air + d
	move_and_slide()
	if is_on_wall() and sp > 1:
		var n := get_wall_normal()
		if n.dot(-f) > .55: sp = move_toward(sp, 1.2, d * 40)
	if global_position.y < -12: global_position.y = 1
	var slope := 0.0
	if fl: slope = clampf(get_floor_normal().dot(f), -.4, .4)
	v.rotation = Vector3(lerp_angle(v.rotation.x, slope, minf(1, d * 6)), face, lerp_angle(v.rotation.z, -turn * .16 * clampf(sp / 10, 0, 1), minf(1, d * 6)))
	if air > .12: play("Gallop_Jump", 1.0, .1)
	elif sp > 3.6: play("Gallop", clampf(sp / 9.0, .55, 1.5))
	elif sp > .25: play("Walk", clampf(sp / 1.5, .6, 2.2))
	else:
		idle -= d
		if idle < 0:
			idle = randf_range(5, 11)
			play(["Idle", "Idle_2", "Idle_Headlow"][randi() % 3] if rider or not tied else ["Idle", "Eating", "Idle_2"][randi() % 3], 1, .4)
	step -= d * sp
	if step < 0 and fl and sp > .6:
		step = 1.9 if sp > 4 else 1.0
		Snd.at("hoof%d" % (randi() % 3), global_position, 0 if sp > 4 else -9, .12)
		if sp > 7:
			FX.hoof(get_parent(), global_position - f * .7)
			if rider == G.player: G.noise(global_position, 13)
	if sp > 6.0: trample()
func jump() -> void:
	if not is_on_floor(): return
	velocity.y = 6.6
	global_position.y += .05
	play("Gallop_Jump", 1.0, .08)
	Snd.at("swing0", global_position, -6)
var tram := {}
func trample() -> void:
	var c := global_position + fdir() * .9
	var now := Time.get_ticks_msec()
	for L in [G.guards, G.folk]:
		for g in L:
			if not is_instance_valid(g) or g == rider or g.get("dead") or g.get("gone") or g.get("horse") != null: continue
			if absf(g.global_position.y - global_position.y) > 1.4 or Vector2(g.global_position.x - c.x, g.global_position.z - c.z).length() > .95: continue
			if tram.get(g, -9999) > now - 1500: continue
			tram[g] = now
			var u: Vector3 = (g.global_position - global_position).normalized() * .5 + fdir()
			var k := u.normalized() * (sp * .75) + Vector3(0, 3.4, 0)
			Snd.at("punch1", c, 4)
			if L == G.guards: g.launch(k, rider == G.player)
			else: g.knock(k, rider == G.player)
			if rider == G.player:
				G.player.shake = .22
				G.game.hitstop(.05)
				if L == G.folk: G.game.town.crime("trample", c, 1)
			sp *= .86
	for q in G.game.town.props.duplicate():
		if is_instance_valid(q) and not q.held and q.center().distance_to(c + Vector3(0, .5, 0)) < 1.0:
			q.linear_velocity = fdir() * sp
			q.shatter()
			sp *= .9
func _physics_process(d: float) -> void:
	if rider != null: return
	var far: float = global_position.distance_to(G.player.global_position)
	v.visible = far < 110
	if far > 90 and not called and not runaway: return
	bolt_t -= d
	var want := 0.0
	var dir := Vector3.ZERO
	if called:
		tx = G.player.global_position
		if far < 3.2:
			called = false
			sp = 1.5
		want = 11.5 if far > 14 else 5.0
		dir = nav(tx)
	elif runaway:
		if tx == Vector3.ZERO or global_position.distance_to(tx) < 5:
			var o: Array = G.game.WAY.filter(func(q): return q.distance_to(global_position) > 25 and q.distance_to(global_position) < 80)
			tx = o[randi() % o.size()] if o.size() else Vector3(72, 0, 0)
		want = 10
		dir = nav(tx)
	elif bolt_t > 0:
		want = 10.5
		dir = nav(tx)
	if dir == Vector3.ZERO: want = 0
	drive(dir, want, d)
func nav(p: Vector3) -> Vector3:
	if ag.target_position.distance_to(p) > 1.5: ag.target_position = p
	if ag.is_navigation_finished(): return Vector3.ZERO
	var u := ag.get_next_path_position() - global_position
	u.y = 0
	return u.normalized()
