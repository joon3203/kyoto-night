extends CharacterBody3D
## 렌 — 이동, 파쿠르, 검술
enum S {MOVE, AIR, ATTACK, BLOCK, PATH, ROLL, THROW, HIT, KILL, DEAD, HANG, WALLRUN, LEAP, GRAPPLE, ZIP, SLIDE, HIDE, LOCK, SPECIAL, RIDE}
const GR := 19.0
var st: int = S.MOVE
var t := 0.0          # 남은 시간
var el := 0.0         # 상태 경과 시간
var hp := 5
var mhp := 5
var ki := 0.0
var poise := 3.0
var face := 0.0
var yaw := 0.0
var pitch := -.12
var crouch := false
var hidden := false
var light := .2
var lit := .2
var inv := 0.0
var pcd := 0.0
var ptime := 0.0
var combo := 0
var hit_done := false
var tgt = null
var buffer := 0.0
var shu := 8
var stones := 8
var smk := 2
var step := 0.0
var regen := 0.0
var speed := 0.0
var air := 0.0
var armed := 0.0
var fallv := 0.0
var ctrl := true
var shake := 0.0
var zoom := 0.0
var chain := 0.0
var cloak := 0.0
var gcd := 0.0
var carry = null
var cur := {}
var events: Array = []
var cine := {}
var roll_cam := 0.0
var dip := 0.0
# 파쿠르
var path: Array = []
var plen := 1.0
var pkind := ""
var pout := Vector3.ZERO
var lp0 := Vector3.ZERO
var lv := Vector3.ZERO
var ltgt := {}
var ldg := {}
var wn := Vector3.ZERO
var wtan := Vector3.ZERO
var wside := 1.0
var wcd := 0.0
var zr := {}
var zs := 0.0
var zv := 0.0
var gtgt := {}
var gaim := {}
var hidep := Vector3.ZERO
var dived := false
var stats := {"leap": 0, "climb": 0}
# 노드
var h: Human
var cam: Camera3D
var arm: SpringArm3D
var piv: Node3D
var cap: CapsuleShape3D
var cs: CollisionShape3D
var scarf: Array = []
var smesh: ImmediateMesh
var smi: MeshInstance3D
var rope: MeshInstance3D
var attrs: CameraAttributesPractical

var item = null
var look := "ren"
var lock = null
var counter := 0.0
var cfoe = null
var mount = null
var mine = null
var pfist := 0
var spear: Node3D
func set_look(k: String, col := Color.WHITE) -> void:
	if k == look: return
	var model: String = {"ren": "hero"}.get(k, k)
	var was := h.cur
	h.queue_free()
	h = Human.new()
	add_child(h)
	h.setup(model)
	if k in ["man", "haru"] and col != Color.WHITE: h.tint(col, col * .6)
	h.glow_layer()
	h.rotation = Vector3(0, face, 0)
	h.play(was if was != "" else "Idle_Loop", 0)
	look = k
	smi.visible = k == "ren" and h.visible
	G.game.town.on_look()
func has_sword() -> bool: return look in ["ren", "sh"]
func toggle_sword() -> void:
	if st != S.MOVE or item: return
	if h.drawn:
		h.sword(false)
		armed = 0
		Snd.at("click", global_position + Vector3.UP, -2)
	else:
		draw_sword()
		armed = 1e9
## 옷 뺏기
func strip() -> void:
	if st != S.MOVE or item or carry: return
	var b = strip_target()
	if b == null: return
	b.stripped = true
	reach(b, "Fixing_Kneeling", 1.0)
	var k: String = b.model if b.get("model") != null else "sh"
	var c: Color = b.col if b.get("col") != null else Color.WHITE
	await get_tree().create_timer(.9, false).timeout
	if st == S.DEAD: return
	FX.puff(get_parent(), global_position + Vector3(0, 1, 0), Color(.5, .5, .56, .4), 14, 1.8, .4, .6, .2)
	Snd.at("hay", global_position, -2)
	set_look(k, c)
	if b.get("model") != null: b.h.tint(Color(.75, .72, .66), Color(.7, .68, .6))
	G.game.hud.say("대원으로 변장했다" if k == "sh" else "옷을 바꿔 입었다", 1.4)
func strip_target():
	for n in G.folk:
		if is_instance_valid(n) and n.m == n.M.DOWN and not n.stripped and n.global_position.distance_to(global_position) < 1.9: return n
	for g in G.guards:
		if is_instance_valid(g) and (g.dead or g.down) and not g.gone and not g.stripped and g.kind == "sh" and g.global_position.distance_to(global_position) < 1.9: return g
	return null
func undress() -> void:
	if look == "ren": return
	set_look("ren")
	FX.puff(get_parent(), global_position + Vector3(0, 1, 0), Color(.5, .5, .56, .5), 18, 2.4, .45, .6, .2)
func reach(q, anim: String, t_: float) -> void:
	var u := flat(q.global_position - global_position)
	if u.length() > .1: face = atan2(u.x, u.z)
	go(S.THROW, t_)
	h.play(anim, .1, 1.6, true)

# ───────────────────────── 맨손, 발차기, 물건 ─────────────────────────
func npc_target(r := 2.3):
	var b = null
	var w := wish()
	var f := w.normalized() if w.length() > .3 else fdir()
	for n in G.folk:
		if not is_instance_valid(n) or n.scripted or n.is_down(): continue
		var v := flat(n.global_position - global_position)
		if absf(n.global_position.y - global_position.y) > 1.3 or v.length() > r or (v.length() > .6 and v.normalized().dot(f) < .3): continue
		r = v.length()
		b = n
	return b
func fist_target():
	var g = find_target(2.6)
	var n = npc_target(2.4)
	if n and (g == null or n.global_position.distance_to(global_position) < g.global_position.distance_to(global_position)): return n
	return g if g else n
func punch() -> void:
	tgt = fist_target()
	pfist = (pfist + 1) % 3 if el < .75 and st == S.ATTACK or st == S.MOVE and el < .35 else 0
	cur = [{"anim": "Punch_Cross", "sp": 1.7, "hit": .15, "dur": .36}, {"anim": "Melee_Hook", "sp": 1.7, "hit": .17, "dur": .40}, {"anim": "Kick", "sp": 1.5, "hit": .20, "dur": .50}][pfist].duplicate()
	cur["k"] = "fist"
	cur["reach"] = 2.0
	cur["dmg"] = 1
	hit_done = false
	go(S.ATTACK, cur.dur)
	h.play(cur.anim, .05, cur.sp, true)
	Snd.at("swing0", global_position + Vector3.UP, -7)
func fist_hit() -> void:
	if tgt == null or not is_instance_valid(tgt): return
	var u := flat(tgt.global_position - global_position)
	if u.length() > 2.0: return
	u = u.normalized()
	var hard := pfist == 2
	shake = .07 + .08 * int(hard)
	G.game.hitstop(.05 + .04 * int(hard))
	if tgt in G.folk:
		tgt.punched(u, hard)
		G.game.town.crime("punch", tgt.global_position, 1)
	else:
		Snd.at("punch%d" % int(hard), tgt.eye(), 3)
		if hard: tgt.launch(u * 5.0 + Vector3(0, 2, 0), true)
		else:
			if tgt.ai != tgt.A.ALERT: G.game.town.crime("guard", tgt.global_position, 1)
			tgt.stagger(.6)
			if tgt.ai != tgt.A.ALERT: tgt.raise(false)
		add_ki(4)
func kick() -> void:
	if item or carry or not st in [S.MOVE, S.ATTACK, S.BLOCK] or not is_on_floor(): return
	crouch = false
	h.trail_on = false
	tgt = fist_target()
	var w := wish()
	if tgt == null and w.length() > .3: face = atan2(w.x, w.z)
	cur = {"anim": "Kick", "k": "kick", "sp": 1.55, "hit": .19, "dur": .46, "reach": 2.1, "dmg": 1}
	hit_done = false
	go(S.ATTACK, cur.dur)
	h.play("Kick", .04, 1.55, true)
	Snd.at("swing1", global_position + Vector3.UP, -3)
func kick_hit() -> void:
	var c := global_position + fdir() * .9 + Vector3(0, .7, 0)
	for q in G.game.town.props.duplicate():
		if is_instance_valid(q) and not q.held and q.center().distance_to(c) < 1.15:
			var v := fdir() * 11.0
			var b = near_dir(q.center(), 13)
			if b: v = (b.global_position + Vector3(0, 1.0, 0) - q.center()).normalized() * 13.0
			q.launch(v + Vector3(0, 2.2, 0))
			Snd.at("knock", c, 4)
			shake = .1
			return
	if tgt == null or not is_instance_valid(tgt): return
	var u := flat(tgt.global_position - global_position)
	if u.length() > 2.2: return
	u = u.normalized()
	Snd.at("punch1", tgt.global_position + Vector3.UP, 5)
	FX.dust(get_parent(), tgt.global_position + Vector3(0, .9, 0), 6)
	G.game.hitstop(.08)
	shake = .18
	if tgt in G.folk:
		tgt.knock(u * 6.5 + Vector3(0, 2.2, 0), true)
		G.game.town.crime("punch", tgt.global_position, 1)
	else:
		tgt.launch(u * 8.5 + Vector3(0, 1.9, 0), true)
		add_ki(10)
## 던지는 방향 근처의 상대
func near_dir(o: Vector3, r: float):
	var b = null
	var bs := .90
	var f := aim()
	for L in [G.guards, G.folk]:
		for g in L:
			if not is_instance_valid(g) or g.get("dead") or g.get("gone") or (L == G.folk and (g.is_down() or b != null)): continue
			var v: Vector3 = g.global_position + Vector3(0, 1.1, 0) - o
			if v.length() > r: continue
			var k := v.normalized().dot(f)
			if k > bs:
				bs = k
				b = g
	return b
func lift(q) -> void:
	if item or st != S.MOVE: return
	h.sword(false)
	crouch = false
	reach(q, "PickUp_Table", .32)
	item = q
	q.grab()
	Snd.at("knock", global_position, -8)
func put_item() -> void:
	if item == null: return
	var q = item
	item = null
	q.global_position = global_position + fdir() * .9 + Vector3(0, .15, 0)
	q.rotation = Vector3.ZERO
	q.drop()
func throw_item() -> void:
	var q = item
	item = null
	var o := global_position + Vector3(0, 1.9, 0) + aim() * .6
	var b = near_dir(o, 24)
	face = atan2(aim().x, aim().z)
	go(S.THROW, .42)
	h.play("Lift_Throw", .05, 1.6, true)
	h.at_time(.18)
	Snd.at("swing2", global_position + Vector3.UP, 0)
	q.global_position = o
	var v := aim() * 14 + Vector3(0, 3.0, 0)
	if b:
		var c: Vector3 = b.global_position + Vector3(0, 1.0, 0) - o
		var T := maxf(.12, c.length() / 17.0)
		v = c / T + Vector3(0, 4.9 * T, 0)
	q.launch(v)
func item_tick() -> void:
	if item == null: return
	if not is_instance_valid(item):
		item = null
		return
	var a := h.bone_pos("hand_l")
	var b := h.bone_pos("hand_r")
	var y := .1 if item.kind != "andon" else -.75
	item.global_transform = Transform3D(Basis(Vector3.UP, face), (a + b) / 2 + Vector3(0, y, 0))

# ───────────────────────── 말 ─────────────────────────
func mount_up(b) -> void:
	if item: put_item()
	if carry: drop_body()
	if b.rider != null and b.rider != self:
		var r = b.rider
		r.launch(Vector3(cos(b.face), .5, -sin(b.face)) * 5, true)
		G.game.hud.say("끌어내렸다", .8)
	elif b.tied and not b.owned:
		G.game.town.crime("horse", global_position, 1)
	if b.runaway:
		b.runaway = false
		G.game.town.money(8)
		G.game.hud.say("말을 진정시켰다", 1.2)
	mount = b
	mine = b
	b.owned = true
	b.rider = self
	b.tied = false
	b.called = false
	h.sword(false)
	crouch = false
	cs.disabled = true
	velocity = Vector3.ZERO
	go(S.RIDE)
	Snd.at("neigh", b.center(), -6)
	h.play("Ride_Loop", .2)
func dismount(v := Vector3.ZERO) -> void:
	var b = mount
	mount = null
	cs.disabled = false
	if b == null or not is_instance_valid(b): return
	b.rider = null
	var s := Vector3(cos(b.face), 0, -sin(b.face))
	var o: Vector3 = b.global_position + Vector3(0, .1, 0)
	if v == Vector3.ZERO:
		for k in [s, -s, -b.fdir() * 1.5]:
			if G.ray(b.center(), b.center() + k * 1.1).is_empty():
				o += k * .95
				break
		global_position = o
	else: global_position = b.seat() + Vector3(0, .9, 0)
	h.rotation = Vector3(0, face, 0)
	velocity = v
	go(S.MOVE if v == Vector3.ZERO else S.AIR)
	fallv = 0
func tick_ride(d: float) -> void:
	if not is_instance_valid(mount) or mount.rider != self:
		mount = null
		cs.disabled = false
		go(S.MOVE)
		return
	var w := wish()
	var fast := Input.is_action_pressed("run") and ctrl
	var want := 0.0 if w.length() < .2 else 13.5 if fast else 6.8
	mount.drive(w, want, d)
	speed = mount.sp
	global_position = mount.seat()
	face = mount.face
	h.rotation = Vector3(mount.v.rotation.x, face, mount.v.rotation.z * 1.2)
	if t <= 0: h.play("Ride_Fast_Loop" if speed > 7 else "Ride_Loop", .2, 1.0 if speed <= 7 else speed / 9.0)
	if t <= .2 and h.trail_on: h.trail_on = false
	run_ride_ev()
	if buffer > 0 and t <= .12:
		buffer = 0
		ride_slash()
var rev := -1.0
var rside := 1.0
func ride_slash() -> void:
	undress()
	h.sword(true)
	armed = 5
	rside = signf(fdir().cross(fwd().rotated(Vector3.UP, 0.0)).y)
	var b = nearest(4.5)
	if b: rside = signf(fdir().cross(flat(b.global_position - global_position)).y)
	if rside == 0: rside = 1
	t = .62
	h.play("Ride_Slash_L" if rside > 0 else "Ride_Slash_R", .05, 1.25, true)
	h.trail_on = true
	h.trail_col = Color(.75, .86, 1.0)
	rev = .20
	Snd.at("heavy%d" % (randi() % 3), global_position + Vector3.UP, 0)
func run_ride_ev() -> void:
	if rev < 0: return
	rev -= get_physics_process_delta_time()
	if rev > 0: return
	rev = -1
	var c := global_position + Vector3(cos(face), 0, -sin(face)) * rside + fdir() * .5
	for g in G.guards:
		if g.dead or g.gone or absf(g.global_position.y - mount.global_position.y) > 1.8 or flat(g.global_position - c).length() > 2.4: continue
		if g.horse != null or g.boss or g.kind == "brute": g.launch(flat(g.global_position - global_position).normalized() * 6 + Vector3(0, 2.5, 0), true)
		else:
			G.game.town.crime("kill", g.global_position, 2)
			cut(g, "spin")
		add_ki(8)
		G.game.hitstop(.07)
		shake = .14

func _ready() -> void:
	G.player = self
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = .45
	cs = CollisionShape3D.new()
	cap = CapsuleShape3D.new()
	cap.radius = .28
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = .85
	add_child(cs)
	h = Human.new()
	add_child(h)
	h.setup("hero")
	h.glow_layer()
	piv = Node3D.new()
	piv.top_level = true
	add_child(piv)
	arm = SpringArm3D.new()
	arm.spring_length = 3.5
	arm.collision_mask = 1
	var sp := SphereShape3D.new()
	sp.radius = .18
	arm.shape = sp
	arm.margin = .05
	piv.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 64
	cam.near = .08
	cam.far = 1600
	attrs = CameraAttributesPractical.new()
	cam.attributes = attrs
	arm.add_child(cam)
	arm.add_excluded_object(get_rid())
	var fl := OmniLight3D.new()
	fl.light_color = Color(.62, .74, 1.0)
	fl.light_energy = .6
	fl.omni_range = 4.5
	fl.light_cull_mask = 2
	fl.light_specular = .3
	fl.light_volumetric_fog_energy = 0
	cam.add_child(fl)
	fl.position = Vector3(-1.2, 1.0, -1.6)
	smesh = ImmediateMesh.new()
	smi = MeshInstance3D.new()
	smi.mesh = smesh
	smi.top_level = true
	smi.layers = 3
	smi.material_override = load("res://mat/scarf.tres")
	add_child(smi)
	for i in 16: scarf.append(Vector3.ZERO)
	rope = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = .015
	cy.bottom_radius = .015
	cy.height = 1
	cy.radial_segments = 6
	rope.mesh = cy
	rope.material_override = load("res://mat/straw.tres")
	rope.top_level = true
	rope.visible = false
	add_child(rope)

func reset(p: Vector3, y: float) -> void:
	global_position = p
	velocity = Vector3.ZERO
	yaw = y
	face = y + PI
	st = S.MOVE
	crouch = false
	hidden = false
	carry = null
	if mount and is_instance_valid(mount): mount.rider = null
	mount = null
	item = null
	lock = null
	counter = 0
	if look != "ren": set_look("ren")
	cine = {}
	events = []
	mhp = 5 + G.up("hp")
	hp = mhp
	ki = 30.0 * G.up("moon")
	shu = 8 + 4 * G.up("shu")
	stones = 8
	smk = 2 + 2 * G.up("smk")
	poise = 3
	inv = 0
	armed = 0
	cloak = 0
	fallv = 0
	h.sword(false)
	h.trail_on = false
	h.play("Idle_Loop", 0)
	pitch = -.1
	ctrl = true
	cs.disabled = false
	visible = true
	h.visible = true
	smi.visible = true
	rope.visible = false
	h.rotation = Vector3(0, face, 0)
	for i in scarf.size(): scarf[i] = p + Vector3(0, 1.45, 0)
	piv.global_position = p + Vector3(0, 1.5, 0)

func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func fdir() -> Vector3: return Vector3(sin(face), 0, cos(face))
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func go(s: int, dur := 0.0) -> void:
	st = s
	t = dur
	el = 0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and G.game.state == "play":
		yaw -= e.relative.x * .0024 * G.sv.sens
		pitch = clampf(pitch - e.relative.y * .0021 * G.sv.sens, -1.2, .95)
	if not ctrl or st in [S.DEAD, S.LOCK, S.SPECIAL]: return
	if e.is_action_pressed("attack"): buffer = .30
	elif e.is_action_pressed("parry"): block()
	elif e.is_action_pressed("jump") and not e.is_echo(): jump()
	elif e.is_action_pressed("crouch"): crouch_key()
	elif e.is_action_pressed("roll"): roll()
	elif e.is_action_pressed("shuriken"): throw_shu()
	elif e.is_action_pressed("stone"): throw_stone()
	elif e.is_action_pressed("smoke"): smoke()
	elif e.is_action_pressed("grapple"): grapple()
	elif e.is_action_pressed("moon"): moon_slash()
	elif e.is_action_pressed("kick"): kick()
	elif e.is_action_pressed("strip"): strip()
	elif e.is_action_pressed("sheath"): toggle_sword()
	elif e.is_action_pressed("lock"): toggle_lock()
	elif e.is_action_pressed("call"): whistle()

func toggle_lock() -> void:
	if lock:
		lock = null
		return
	var b = null
	var bs := .4
	for g in G.guards:
		if g.dead or g.gone or g.global_position.distance_to(global_position) > 22: continue
		var k: float = (g.global_position - global_position).normalized().dot(fwd()) - g.global_position.distance_to(global_position) * .02
		if k > bs:
			bs = k
			b = g
	lock = b
func whistle() -> void:
	Snd.ui("call", -4)
	if mine == null or not is_instance_valid(mine):
		G.game.hud.toast("부를 말이 없다")
		return
	if mine.rider != null: return
	if mine.global_position.distance_to(global_position) > 55:
		var o: Array = G.game.WAY.filter(func(q): return q.distance_to(global_position) > 24 and q.distance_to(global_position) < 55 and not G.game.town.on_screen(q))
		if o.size(): mine.global_position = o[randi() % o.size()] + Vector3(0, .1, 0)
	mine.come(global_position)
func draw_sword() -> void:
	if not has_sword(): undress()
	if not h.drawn:
		Snd.at("draw", global_position + Vector3.UP, -5)
		h.sword(true)
	armed = 6
func add_ki(v: float) -> void:
	var was := ki
	ki = clampf(ki + v, 0, 100)
	if was < 100 and ki >= 100:
		Snd.ui("light", -4)
		G.game.hud.say("월광참 준비", .9)

func wish() -> Vector3:
	if not ctrl: return Vector3.ZERO
	var i := Input.get_vector("left", "right", "back", "fwd")
	var f := fwd()
	return (f * i.y + Vector3(-f.z, 0, f.x) * i.x).limit_length(1)
func running() -> bool: return ctrl and Input.is_action_pressed("run") and not crouch and carry == null and item == null

# ───────────────────────── 매 틱 ─────────────────────────
func _physics_process(d: float) -> void:
	t -= d
	el += d
	inv -= d
	pcd -= d
	buffer -= d
	armed -= d
	chain -= d
	cloak -= d
	gcd -= d
	wcd -= d
	ptime += d
	poise = minf(3, poise + d * .45)
	counter -= d
	if lock and (not is_instance_valid(lock) or lock.dead or lock.gone or lock.global_position.distance_to(global_position) > 26): lock = nearest(12) if is_instance_valid(lock) and lock.dead else null
	run_events()
	var w := wish()
	var hv := flat(velocity)
	var fl := is_on_floor()
	if buffer > 0 and (st in [S.MOVE, S.AIR, S.LEAP, S.HIDE, S.HANG, S.SLIDE, S.ZIP] or (st == S.ATTACK and hit_done and el > cur.dur * .60) or (st == S.KILL and t < .25)):
		buffer = 0
		attack()
	match st:
		S.MOVE: hv = tick_move(d, w, hv, fl)
		S.AIR: hv = tick_air(d, w, hv, fl)
		S.ATTACK: hv = tick_attack(d, hv)
		S.BLOCK:
			hv = hv.move_toward(w * 1.5, d * 20)
			var n = nearest(6)
			if n: turn_to(n.global_position, d, 10)
			if not Input.is_action_pressed("parry") and t <= 0:
				go(S.MOVE)
				pcd = .16
		S.ROLL:
			hv = fdir() * (8.2 if t > .16 else 3.6)
			if t <= 0: go(S.MOVE)
		S.THROW, S.HIT:
			hv = hv.move_toward(Vector3.ZERO if st == S.HIT else w * 3.0, d * 18)
			if t <= 0: go(S.MOVE)
		S.SLIDE: hv = tick_slide(d, hv)
		S.KILL:
			hv = Vector3.ZERO
			if t <= 0:
				h.trail_on = false
				go(S.MOVE)
		S.DEAD, S.LOCK: hv = hv.move_toward(Vector3.ZERO, d * 14)
		S.PATH: tick_path(d); cam_tick(d); return
		S.LEAP: tick_leap(d, w); cam_tick(d); return
		S.HANG: tick_hang(d, w); cam_tick(d); return
		S.WALLRUN: tick_wall(d); cam_tick(d); return
		S.GRAPPLE: tick_grapple(d); cam_tick(d); return
		S.ZIP: tick_zip(d); cam_tick(d); return
		S.HIDE: tick_hide(w); cam_tick(d); return
		S.SPECIAL: cam_tick(d); return
		S.RIDE: tick_ride(d); cam_tick(d); return
	if st in [S.PATH, S.LEAP, S.HANG, S.WALLRUN, S.GRAPPLE, S.ZIP, S.HIDE]: # 이번 틱에 바뀐 경우
		cam_tick(d)
		return
	velocity.x = hv.x
	velocity.z = hv.z
	velocity.y = -1.5 if is_on_floor() and velocity.y <= 0 else velocity.y - GR * d
	speed = hv.length()
	move_and_slide()
	if global_position.y < -12: global_position = Vector3(global_position.x, 1, global_position.z)
	h.rotation = Vector3(0, face, 0)
	var low := crouch or st == S.SLIDE
	cap.height = 1.0 if st == S.SLIDE else 1.15 if low else 1.7
	cs.position.y = cap.height / 2
	if not G.game.chase and hp < mhp:
		regen += d
		if regen > 14:
			regen = 0
			hp += 1
	cam_tick(d)

func run_events() -> void:
	while events.size() and st == S.KILL and el >= events[0][0]:
		var e: Array = events.pop_front()
		(e[1] as Callable).call()

func turn_to(p: Vector3, d: float, k: float) -> void:
	var v := p - global_position
	face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * k))

func tick_move(d: float, w: Vector3, hv: Vector3, fl: bool) -> Vector3:
	var run := running()
	var wade := global_position.y < City.BED + .4
	var v := (2.2 if crouch else 8.0 if run else 4.5) * (1 + .08 * G.up("run")) * (.6 if wade else 1.0)
	if carry: v = 2.3
	if item: v = 4.2 if Input.is_action_pressed("run") else 3.0
	if fl and w.length() > .3: step_over(w.normalized())
	hv = hv.move_toward(w * v, d * (30 if w.length() > .1 else 26))
	if w.length() > .1: face = lerp_angle(face, atan2(w.x, w.z), minf(1, d * 12))
	if fl:
		air = 0
		if w.length() > .3 and carry == null and item == null:
			hv = beam_assist(hv, d)
			if free_run(w.normalized(), run, false): return hv
	else:
		air += d
		if air > .10:
			go(S.AIR)
			fallv = 0
			h.play("NinjaJump_Idle_Loop", .25)
	anim_move(hv.length())
	steps(d, hv.length(), run, wade)
	if armed < 0 and h.drawn and not G.game.chase: h.sword(false)
	return hv

## 낮은 턱은 그냥 딛고 올라선다
func step_over(dir: Vector3) -> void:
	var p := global_position
	var r := G.ray(p + Vector3(0, .10, 0), p + Vector3(0, .10, 0) + dir * .46)
	if r.is_empty() or r.normal.y > .5: return
	var q: Vector3 = r.position + dir * .10
	var u := G.ray(Vector3(q.x, p.y + .55, q.z), Vector3(q.x, p.y + .02, q.z))
	if u.is_empty() or u.normal.y < .6: return
	if G.ray(u.position + Vector3(0, .1, 0), u.position + Vector3(0, 1.6, 0)): return
	global_position = Vector3(p.x, u.position.y + .02, p.z) + dir * .12
	dip = maxf(dip, .0)
func on_beam() -> Dictionary:
	for b in G.beams:
		var c := Geometry3D.get_closest_point_to_segment(global_position, b.a, b.b)
		if absf(c.y - global_position.y) < .45 and flat(c - global_position).length() < .75:
			return {"c": c, "d": flat(b.b - b.a).normalized()}
	return {}
func beam_assist(hv: Vector3, d: float) -> Vector3:
	var b := on_beam()
	if b.is_empty() or hv.length() < .5: return hv
	if absf(hv.normalized().dot(b.d)) < .6: return hv
	var off := flat(b.c - global_position)
	off -= b.d * off.dot(b.d)
	return b.d * hv.dot(b.d) + off * minf(9.0, 1.0 / maxf(d, .001) * .25)

func tick_air(d: float, w: Vector3, hv: Vector3, fl: bool) -> Vector3:
	hv = hv.move_toward(w * maxf(4.2, hv.length()), d * 9)
	fallv = minf(fallv, velocity.y)
	if w.length() > .1: face = lerp_angle(face, atan2(w.x, w.z), minf(1, d * 7))
	if velocity.y < -9 and h.cur != "Dive": h.play("Leap_Loop", .3)
	var grab := Input.is_action_pressed("jump") or running()
	if grab and velocity.y < 4.5 and el > .08:
		if try_zip(): return hv
		var dir := w.normalized() if w.length() > .2 else fdir()
		var L := lip(global_position, dir)
		if L.is_empty() and wcd <= 0: L = ledge(global_position, dir, 2.5, .9)
		if L:
			if running() and w.length() > .3: climb_to(L)
			else: hang_on(L)
			return hv
	if wcd <= 0 and running() and velocity.y < 5 and try_wallrun(w): return hv
	if fl and velocity.y <= .1: land(hv, w)
	return hv

func land(hv: Vector3, w: Vector3) -> void:
	air = 0
	go(S.MOVE)
	var v := -fallv
	fallv = 0
	dip = clampf(v * .012, 0, .22)
	if near_hay(global_position, 2.0) and v > 8:
		enter_hide(near_hay(global_position, 2.4))
		return
	if not crouch: G.noise(global_position, (12.0 if v > 8.5 else 5.0) * (1 - .4 * G.up("neko")))
	if v > 7.5:
		Snd.at("body", global_position, -3)
		FX.dust(get_parent(), global_position)
		if v > 19.5 and inv <= 0:
			hp = maxi(1, hp - 1)
			G.game.hud.hurt = .8
		if w.length() > .3 or crouch: # 낙법
			if w.length() > .3: face = atan2(w.x, w.z)
			go(S.ROLL, .5)
			h.play("Roll", .06, 2.4, true)
		else:
			h.play("NinjaJump_Land", .06, 1.6, true)
			velocity.x = hv.x * .3
			velocity.z = hv.z * .3
			go(S.HIT, .28)
			shake = .12
	else: Snd.at("step0", global_position, -9)

# ───────────────────────── 파쿠르 ─────────────────────────
## 앞을 읽고 알맞은 동작을 고른다
func free_run(dir: Vector3, run: bool, press: bool) -> bool:
	if crouch and not press: return false
	var p := global_position
	var look := .62 + speed * .075
	var hit := {}
	for y in [.42, .95, 1.5]:
		var r := G.ray(p + Vector3(0, y, 0), p + Vector3(0, y, 0) + dir * look)
		if r and absf(r.normal.y) < .45 and -dir.dot(flat(r.normal).normalized()) > .35:
			hit = r
			break
	if hit:
		if not (run or press): return false
		var n := flat(hit.normal).normalized()
		var top := INF
		for k in [.18, .45, .8]:
			var q: Vector3 = hit.position - n * k
			var r := G.ray(Vector3(q.x, p.y + 2.9, q.z), Vector3(q.x, p.y + .25, q.z))
			if r and r.normal.y > .5:
				top = r.position.y
				break
		var hh := top - p.y
		if hh < .40: return false
		if hh < 1.38: return vault(dir, n, hit.position, top)
		var L := ledge(p, dir, 6.8, 1.2)
		if L:
			climb_to(L)
			return true
		return false
	# 낭떠러지
	var a := p + dir * (.55 + speed * .055)
	if G.ray(a + Vector3(0, .7, 0), a - Vector3(0, 1.25, 0)): return false
	if run or press:
		var dv := dive_target(dir) if press else {}
		if dv:
			dive(dv.p)
			return true
		var q := find_leap(dir)
		if q:
			leap(q)
			return true
	if press: return false
	# 떨어질 곳이 깊으면 멈춘다
	var g := G.ray(a, a - Vector3(0, 40, 0))
	var drop: float = p.y - g.position.y if g else 40.0
	if drop > (5.5 if run else 2.2):
		velocity.x = 0
		velocity.z = 0
		hold_edge = .1
		G.game.hud.edge = .3
	return false
var hold_edge := 0.0

func vault(dir: Vector3, n: Vector3, hp_: Vector3, top: float) -> bool:
	var p := global_position
	var v := maxf(speed, 5.2)
	var D := flat(hp_ - p).length()
	var hh := top - p.y
	var far := p + dir * (D + 1.75)
	var r := G.ray(Vector3(far.x, top + 1.4, far.z), Vector3(far.x, top - 4.2, far.z))
	var over: bool = r and r.position.y < top - .3
	if over and G.ray(Vector3(p.x, top + .7, p.z), Vector3(far.x, top + .7, far.z)): over = false
	var e: Vector3
	if over: e = r.position
	else:
		var q := hp_ - n * .55
		var r2 := G.ray(Vector3(q.x, top + .6, q.z), Vector3(q.x, top - .5, q.z))
		if r2.is_empty(): return false
		if G.ray(r2.position + Vector3(0, .1, 0), r2.position + Vector3(0, 1.6, 0)): return false
		e = r2.position
	path = [p, p + Vector3(0, hh + .55, 0) + dir * D * .5, e + Vector3(0, maxf(.2, top - e.y + .5), 0) - dir * .3, e]
	plen = clampf(flat(e - p).length() / v, .30, .52)
	pkind = "vault"
	pout = dir * v
	face = atan2(dir.x, dir.z)
	go(S.PATH, plen)
	h.play("Vault" if randf() < .55 else "Vault_Side", .06, h.alen("Vault") / plen, true)
	Snd.at("swing0", p, -14)
	Snd.at("step1", p, -10)
	return true

## 벽을 찾아 처마 바깥으로 돌아 올라설 지점을 구한다
func ledge(b: Vector3, dir: Vector3, maxh: float, reach: float) -> Dictionary:
	for s in [0.0, .8, -.8, 1.7, -1.7]:
		var c: Vector3 = b + Vector3(-dir.z, 0, dir.x) * s
		if s != 0.0 and G.ray(b + Vector3(0, 1.2, 0), c + Vector3(0, 1.2, 0)): continue
		var L := ledge_at(c, dir, maxh, reach)
		if L: return L
	return {}
func ledge_at(b: Vector3, dir: Vector3, maxh: float, reach: float) -> Dictionary:
	var n := Vector3.ZERO
	for y in [.5, 1.2, 1.7]:
		var r := G.ray(b + Vector3(0, y, 0), b + Vector3(0, y, 0) + dir * reach)
		if r and absf(r.normal.y) < .35:
			n = flat(r.normal).normalized()
			break
	if n == Vector3.ZERO: return {}
	for i in 17:
		var o := i * .2
		var p := b + n * o
		if i > 0 and G.ray(b + Vector3(0, 1, 0), p + Vector3(0, 1, 0)): return {}
		if G.ray(p + Vector3(0, 1.4, 0), p + Vector3(0, maxh + .8, 0)): continue
		for k in [.45, .8, 1.15, 1.5]:
			var q = p - n * k
			var r := G.ray(q + Vector3(0, maxh + .7, 0), q + Vector3(0, .7, 0))
			if r.is_empty() or r.normal.y < .55: continue
			var top: Vector3 = r.position
			if top.y - b.y > maxh: return {}
			if G.ray(top + Vector3(0, .15, 0), top + Vector3(0, 1.7, 0)): continue
			return {"col": p, "top": top, "n": n}
		return {}
	return {}
## 공중에서 손이 닿는 모서리
func lip(b: Vector3, dir: Vector3) -> Dictionary:
	for k in [.35, .6, .9]:
		var q: Vector3 = b + dir * k
		var r := G.ray(q + Vector3(0, 2.55, 0), q + Vector3(0, 1.05, 0))
		if r and r.normal.y > .55:
			if G.ray(b + Vector3(0, 2.3, 0), r.position + Vector3(0, .25, 0)): continue
			if G.ray(r.position + Vector3(0, .15, 0), r.position + Vector3(0, 1.6, 0)): continue
			return {"col": b, "top": r.position, "n": -dir}
	return {}
func climb_to(L: Dictionary) -> void:
	var b := global_position
	var top: Vector3 = L.top
	var n: Vector3 = L.n
	var c: Vector3 = L.col
	var hh := top.y - b.y
	var ins := top - n * .25
	var r := G.ray(ins + Vector3(0, .8, 0), ins - Vector3(0, .5, 0))
	var e: Vector3 = r.position if r else top
	path = [b, Vector3(c.x, maxf(b.y, top.y - 1.55), c.z) + n * .1, Vector3(c.x, top.y + .05, c.z) + n * .05, e + Vector3(0, .04, 0)]
	plen = (.30 if running() else .38) + maxf(0, hh - 1.2) / (8.2 if running() else 6.0)
	pkind = "climb"
	pout = -n * (5.0 if running() else 1.0)
	face = atan2(-n.x, -n.z)
	velocity = Vector3.ZERO
	crouch = false
	hit_done = false
	stats.climb += 1
	go(S.PATH, plen)
	if hh > 2.2: h.play("WallUp_Loop", .06, 1.5, true)
	Snd.at("step2", b, -8)
func tick_path(d: float) -> void:
	var k := clampf(1 - t / plen, 0, 1)
	var p: Vector3
	if pkind == "vault": p = (path[0] as Vector3).bezier_interpolate(path[1], path[2], path[3], k)
	else:
		var hh: float = path[1].y - path[0].y
		var a := clampf(hh / (hh + 1.9), 0.0, .72)
		if k < a:
			p = (path[0] as Vector3).lerp(path[1], ease(k / a, .75))
			step -= d
			if step < 0:
				step = .13
				Snd.at("step%d" % (randi() % 3), p, -12)
		else:
			if not hit_done:
				hit_done = true
				h.play("ClimbUp_1m", .07, .68 / maxf(.1, plen * (1 - a)), true)
				Snd.at("tile0", path[3], -12)
			var q := (k - a) / (1 - a)
			p = (path[1] as Vector3).bezier_interpolate(path[2], path[2], path[3], q)
	global_position = p
	h.rotation = Vector3(0, face, 0)
	if t <= 0:
		global_position = path[3]
		velocity = pout
		speed = pout.length()
		fallv = 0
		air = 0
		go(S.MOVE)
		if pkind == "climb": G.noise(global_position, 3)

## 건너편 착지점 찾기. 지붕, 들보, 난간, 매달릴 모서리까지 본다
func find_leap(dir: Vector3) -> Dictionary:
	var p := global_position
	var best := {}
	var bs := -INF
	for ang in [0.0, .13, -.13, .27, -.27, .42, -.42]:
		var u := dir.rotated(Vector3.UP, ang)
		var gap := false
		var D := 1.0
		while D < 11.2:
			var q := p + u * D
			var r := G.ray(q + Vector3(0, 2.7, 0), q - Vector3(0, 6.0, 0))
			if r.is_empty() or r.position.y < p.y - 1.3: gap = true
			if r and gap and D > 1.9 and r.normal.y > .5:
				var y: float = r.position.y - p.y
				var ground: bool = absf(r.position.y - City.height(q.x, q.z)) < .25
				if y < 1.7 and (y > -3.4 or not ground) and not (ground and y < -1.6):
					var e: Vector3 = r.position
					var fr := G.ray(e + u * .45 + Vector3(0, 1.2, 0), e + u * .45 - Vector3(0, 1.4, 0)) # 조금 안쪽
					if fr and fr.normal.y > .5 and absf(fr.position.y - e.y) < .8: e = fr.position
					var mid := (p + e) / 2 + Vector3(0, 1.2 + maxf(0, y) + D * .06, 0)
					var ok := G.ray(p + Vector3(0, 1.3, 0), mid).is_empty() and G.ray(mid, e + Vector3(0, 1.0, 0)).is_empty() and G.ray(e + Vector3(0, .15, 0), e + Vector3(0, 1.55, 0)).is_empty()
					if ok:
						var s := cos(ang) * 6.0 - D * .28 - absf(y) * .35
						if s > bs:
							bs = s
							best = {"p": e, "dir": u, "hang": false}
						break
			D += .4
	if best: return best
	# 건너편 벽 모서리에 매달리기
	var r := G.ray(p + Vector3(0, .8, 0), p + Vector3(0, .8, 0) + dir * 8.5)
	if r and absf(r.normal.y) < .35:
		var c: Vector3 = r.position + flat(r.normal).normalized() * .5
		c.y = p.y - .4
		var L := ledge(c, -flat(r.normal).normalized(), 4.2, 1.0)
		if L:
			L["p"] = hang_pos(L)
			L["dir"] = dir
			L["hang"] = true
			return L
	return {}
func leap(q: Dictionary) -> void:
	ltgt = q
	lp0 = global_position
	var e: Vector3 = q.p
	var D := flat(e - lp0).length()
	var y := e.y - lp0.y
	var T := clampf(D / 9.6, .40, 1.15)
	if y > .4: T = maxf(T, .52 + y * .12)
	if y < -2: T = maxf(T, sqrt(-2 * y / GR) * .95)
	lv = flat(e - lp0) / T + Vector3(0, (y + .5 * GR * T * T) / T, 0)
	face = atan2(lv.x, lv.z)
	stats.leap += 1
	go(S.LEAP, T)
	plen = T
	h.play("Leap_Start", .05, 1.4, true)
	Snd.at("swing0", lp0, -12)
	Snd.at("step2", lp0, -7)
	crouch = false
func tick_leap(d: float, w: Vector3) -> void:
	var k := minf(el, plen)
	if el > .14 and h.cur == "Leap_Start": h.play("Leap_Loop", .12)
	global_position = lp0 + lv * k + Vector3(0, -.5 * GR * k * k, 0)
	h.rotation = Vector3(0, face, 0)
	speed = flat(lv).length()
	if el > .12 and plen - el > .1 and try_zip(): return
	if t > 0: return
	global_position = ltgt.p
	velocity = Vector3.ZERO
	if ltgt.hang:
		hang_on(ltgt)
		return
	fallv = lv.y - GR * plen
	var v := flat(lv).normalized() * minf(8.0, flat(lv).length())
	velocity = v
	dip = .1
	air = 0
	FX.dust(get_parent(), global_position)
	Snd.at("tile%d" % (randi() % 3), global_position, -6)
	G.noise(global_position, 6 * (1 - .4 * G.up("neko")))
	if fallv < -12.5 and w.length() > .2:
		go(S.ROLL, .46)
		h.play("Roll", .06, 2.6, true)
	else: go(S.MOVE)
	fallv = 0

func hang_pos(L: Dictionary) -> Vector3:
	var top: Vector3 = L.top
	var n: Vector3 = L.n
	var e := top
	for i in 14: # 실제 끝선까지 바깥으로
		var q := top + n * (i * .1)
		var r := G.ray(q + Vector3(0, .7, 0), q - Vector3(0, .8, 0))
		if r.is_empty(): break
		e = r.position
	L["lip"] = e
	return Vector3(e.x, e.y - 2.0, e.z) + n * .32
func hang_on(L: Dictionary) -> void:
	ldg = L
	global_position = hang_pos(L)
	face = atan2(-L.n.x, -L.n.z)
	velocity = Vector3.ZERO
	fallv = 0
	go(S.HANG)
	dip = .12
	h.play("Hang_Loop", .1)
	Snd.at("tile1", global_position + Vector3(0, 2, 0), -8)
func tick_hang(d: float, w: Vector3) -> void:
	h.rotation = Vector3(0, face, 0)
	speed = 0
	var n: Vector3 = ldg.n
	var tan := n.cross(Vector3.UP).normalized()
	var s := w.dot(tan)
	if absf(s) > .35 and el > .15:
		var m := tan * signf(s) * d * 1.9
		var e: Vector3 = ldg.lip + m
		var r := G.ray(e - n * .22 + Vector3(0, .7, 0), e - n * .22 - Vector3(0, .7, 0))
		if r and r.normal.y > .5 and G.ray(global_position + Vector3(0, 1, 0), global_position + Vector3(0, 1, 0) + tan * signf(s) * .5).is_empty():
			var dy: float = clampf(r.position.y - .10 - ldg.lip.y, -d * 3, d * 3)
			ldg.lip = e + Vector3(0, dy, 0)
			ldg.top = r.position
			global_position += m + Vector3(0, dy, 0)
			h.play("Shimmy_R_Loop" if tan.dot(Vector3(-cos(face), 0, sin(face))) * s > 0 else "Shimmy_L_Loop", .12, 1.3)
		else: h.play("Hang_Loop", .15)
	else: h.play("Hang_Loop", .2)
	if w.dot(-n) > .6 and el > .30: climb_to({"col": global_position + n * .05, "top": ldg.top, "n": n})

func try_wallrun(w: Vector3) -> bool:
	var v := flat(velocity)
	if v.length() < 4.5 or w.length() < .3: return false
	var u := v.normalized()
	var rt := Vector3(-u.z, 0, u.x)
	for s in [1.0, -1.0]:
		var b := global_position + Vector3(0, 1.1, 0)
		var r := G.ray(b, b + (rt * s + u * .25).normalized() * .95)
		if r.is_empty() or absf(r.normal.y) > .2: continue
		var n := flat(r.normal).normalized()
		var tn := (u - n * u.dot(n)).normalized()
		if tn.dot(u) < .55: continue
		if G.ray(b + Vector3(0, .9, 0), b + Vector3(0, .9, 0) - n * 1.1).is_empty(): continue
		wn = n
		wtan = tn
		wside = s
		global_position += -n * (flat(r.position - b).length() * absf(rt.dot(n)) - .42)
		face = atan2(tn.x, tn.z)
		velocity = tn * maxf(7.4, v.length()) + Vector3(0, clampf(velocity.y, 1.5, 3.4), 0)
		go(S.WALLRUN, 1.25)
		h.play("WallRun_R_Loop" if s > 0 else "WallRun_L_Loop", .1, 1.15)
		return true
	return false
func tick_wall(d: float) -> void:
	velocity.y -= 4.6 * d
	velocity = Vector3(wtan.x * 7.8, velocity.y, wtan.z * 7.8) - wn * .6
	move_and_slide()
	speed = 7.8
	h.rotation = Vector3(0, face, 0)
	step -= d
	if step < 0:
		step = .17
		Snd.at("step%d" % (randi() % 3), global_position, -9)
		FX.dust(get_parent(), global_position - wn * .3, 4)
	var b := global_position + Vector3(0, 1.1, 0)
	var L := lip(global_position, wtan)
	if L:
		climb_to(L)
		return
	if t <= 0 or G.ray(b, b - wn * 1.1).is_empty() or G.ray(b, b + wtan * .7) or is_on_floor() or not running():
		wcd = .45
		fallv = 0
		go(S.AIR)
		h.play("NinjaJump_Idle_Loop", .2)

func jump() -> void:
	match st:
		S.WALLRUN:
			wcd = .35
			var u := (wn * .75 + wtan * .8).normalized()
			var w := wish()
			if w.length() > .3 and w.dot(wn) > -.1: u = (u + w * .8).normalized()
			face = atan2(u.x, u.z)
			go(S.AIR)
			var q := find_leap(u)
			if q: leap(q)
			else:
				velocity = u * 8.2 + Vector3(0, 7.0, 0)
				h.play("Leap_Start", .05, 1.3, true)
			Snd.at("swing1", global_position, -10)
			return
		S.HANG:
			var w := wish()
			var n: Vector3 = ldg.n
			if w.dot(n) > .4 or (w.length() < .2 and fwd().dot(n) > .5): # 뒤로 뛰기
				face = atan2(n.x, n.z)
				global_position += n * .25
				var q := find_leap(n)
				if q: leap(q)
				else:
					go(S.AIR)
					velocity = n * 6.5 + Vector3(0, 6.6, 0)
					h.play("Leap_Start", .05, 1.3, true)
				wcd = .4
			else: climb_to({"col": global_position + n * .05, "top": ldg.top, "n": n})
			return
		S.ZIP:
			var u := flat(zr.b - zr.a).normalized()
			go(S.AIR)
			rope.visible = false
			velocity = u * minf(zv, 9.0) + Vector3(0, 5.0, 0)
			wcd = .4
			gcd = .4
			h.play("Leap_Start", .06, 1.2, true)
			return
		S.HIDE:
			leave_hide()
			return
		S.RIDE:
			mount.jump()
			return
		S.MOVE, S.BLOCK, S.SLIDE: pass
		_: return
	if not is_on_floor() or carry or item: return
	var w := wish()
	var dir := w.normalized() if w.length() > .2 else fdir()
	crouch = false
	var dv := dive_target(dir)
	if dv: # 줄과 짚더미가 함께 있으면 바라보는 쪽을 고른다
		var k := flat(dv.p - global_position).normalized().dot(dir)
		for r in G.ropes:
			if r.a.distance_to(global_position) < 4 and flat(r.b - r.a).normalized().dot(dir) > k and try_zip(): return
		dive(dv.p)
		return
	if try_zip(): return
	if free_run(dir, true, true): return
	if running() and speed > 5:
		velocity.y = 5.4
		if try_wallrun(w): return
		var q := find_leap(dir) if G.ray(global_position + dir * 2.2 + Vector3(0, .5, 0), global_position + dir * 2.2 - Vector3(0, 1.2, 0)).is_empty() else {}
		if q:
			leap(q)
			return
	velocity.y = 7.4
	global_position.y += .05
	go(S.AIR)
	fallv = 0
	h.play("Leap_Start" if speed > 5.5 else "NinjaJump_Start", .08, 1.5 if speed > 5.5 else 2.0, true)
	Snd.at("step1", global_position, -10)

func crouch_key() -> void:
	if st == S.RIDE: # 안장을 차고 뛴다
		var u := wish().normalized() if wish().length() > .3 else fdir()
		var v := u * maxf(7.0, mount.sp * .85) + Vector3(0, 8.6, 0)
		face = atan2(u.x, u.z)
		dismount(v)
		h.play("Leap_Start", .05, 1.3, true)
		return
	match st:
		S.HANG:
			wcd = .5
			go(S.AIR)
			global_position += (ldg.n as Vector3) * .1
			velocity = Vector3.ZERO
			fallv = 0
			h.play("NinjaJump_Idle_Loop", .15)
			return
		S.HIDE:
			leave_hide()
			return
		S.MOVE:
			if speed > 6.2 and is_on_floor():
				go(S.SLIDE, .72)
				h.play("Slide_Start", .06, 2.4, true)
				Snd.at("hay", global_position, -10)
				return
			if is_on_floor() and not crouch: # 끝에서 매달려 내려가기
				var w := wish()
				if w.length() > .3:
					var a := global_position + w.normalized() * .8
					var g := G.ray(a + Vector3(0, .4, 0), a - Vector3(0, 2.4, 0))
					if g.is_empty():
						var L := {"top": global_position, "n": w.normalized(), "col": a}
						hang_on(L)
						return
			crouch = not crouch
func tick_slide(d: float, hv: Vector3) -> Vector3:
	if el > .16: h.play("Slide_Loop", .1)
	if fmod(el, .08) < d: FX.dust(get_parent(), global_position, 3)
	for g in G.guards:
		if not g.dead and g.stun <= 0 and flat(g.global_position - global_position).length() < 1.1 and absf(g.global_position.y - global_position.y) < 1:
			g.stagger(1.5)
			Snd.at("body", g.global_position, 0)
			add_ki(8)
	if t <= 0:
		go(S.MOVE)
		crouch = not Input.is_action_pressed("run")
	return fdir() * lerpf(3.5, 9.4, clampf(t / .72, 0, 1))

# 줄타기
func try_zip() -> bool:
	if gcd > 0: return false
	var dir := wish().normalized() if wish().length() > .2 else fdir()
	var L := G.ropes.duplicate()
	L.sort_custom(func(a, b): return flat(a.b - a.a).normalized().dot(dir) > flat(b.b - b.a).normalized().dot(dir))
	for r in L:
		if flat(r.b - r.a).normalized().dot(dir) < -.2: break
		var c := Geometry3D.get_closest_point_to_segment(global_position + Vector3(0, 1.9, 0), r.a, r.b)
		if c.distance_to(global_position + Vector3(0, 1.9, 0)) < 1.35 and c.distance_to(r.b) > 3:
			zr = r
			zs = c.distance_to(r.a)
			zv = maxf(4.0, speed)
			go(S.ZIP)
			var u: Vector3 = r.b - r.a
			face = atan2(u.x, u.z)
			h.play("Zip_Loop", .1)
			Snd.at("hook", global_position, -6)
			return true
	return false
func tick_zip(d: float) -> void:
	var u: Vector3 = (zr.b - zr.a).normalized()
	var L: float = zr.a.distance_to(zr.b)
	zv = move_toward(zv, 14.0, d * 9)
	zs += zv * d
	speed = zv
	step -= d
	if step < 0:
		step = .5
		Snd.at("zip", global_position + Vector3(0, 2, 0), -10)
	global_position = zr.a + u * zs - Vector3(0, 1.98, 0)
	h.rotation = Vector3(0, face, 0)
	if zs > L - .6:
		gcd = .8
		velocity = flat(u).normalized() * 7.0 + Vector3(0, 2.5, 0)
		fallv = 0
		go(S.AIR)
		h.play("Leap_Loop", .15)

# 갈고리
func aim_grapple() -> Dictionary:
	if not st in [S.MOVE, S.AIR, S.HANG, S.LEAP, S.WALLRUN, S.ZIP]: return {}
	var o := cam.global_position
	var f := -cam.global_basis.z
	var chest := global_position + Vector3(0, 1.4, 0)
	for g in G.guards: # 적 끌어오기
		if g.dead or g.boss: continue
		var q: Vector3 = g.global_position + Vector3(0, 1.1, 0)
		var D := q.distance_to(chest)
		if D > 4 and D < 17 and (q - o).normalized().dot(f) > .985 and G.ray(chest, q).is_empty(): return {"g": g, "p": q}
	for off in [Vector2.ZERO, Vector2(0, .05), Vector2(0, .11), Vector2(.05, .04), Vector2(-.05, .04), Vector2(0, -.05)]:
		var v: Vector3 = (f + cam.global_basis.x * off.x + cam.global_basis.y * off.y).normalized()
		var r := G.ray(o, o + v * 30)
		if r.is_empty(): continue
		var hit: Vector3 = r.position
		var top := Vector3.INF
		if r.normal.y > .5: top = hit
		else:
			var n := flat(r.normal).normalized()
			for k in [.3, .8, 1.4]:
				var q = hit - n * k
				var r2 := G.ray(Vector3(q.x, hit.y + 5.0, q.z), Vector3(q.x, hit.y - .3, q.z))
				if r2 and r2.normal.y > .5:
					top = r2.position
					break
		if top == Vector3.INF: continue
		var D := top.distance_to(global_position)
		if D < 4.5 or D > 25 or top.y < global_position.y + .8: continue
		if G.ray(top + Vector3(0, .15, 0), top + Vector3(0, 1.6, 0)): continue
		var block := G.ray(chest, top + Vector3(0, .5, 0))
		if block and block.position.distance_to(top) > 3.0: continue
		return {"p": top}
	return {}
func grapple() -> void:
	if gcd > 0 or carry: return
	var a := aim_grapple()
	if a.is_empty():
		Snd.ui("type", -4)
		return
	gcd = 1.0
	Snd.at("hook", global_position, 2)
	if a.has("g"):
		yank(a.g)
		return
	gtgt = a
	var e: Vector3 = a.p
	var D := global_position.distance_to(e)
	lp0 = global_position
	face = atan2(e.x - lp0.x, e.z - lp0.z)
	plen = clampf(D / 19.0, .34, 1.15)
	go(S.GRAPPLE, plen + .10)
	velocity = Vector3.ZERO
	crouch = false
	h.play("Grapple_Loop", .08)
func tick_grapple(_d: float) -> void:
	var e: Vector3 = gtgt.p
	var k := clampf((el - .10) / plen, 0, 1)
	k = k * k * (3 - 2 * k) * .5 + k * .5
	var mid := (lp0 + e) / 2 + Vector3(0, 1.4 + maxf(0, e.y - lp0.y) * .22, 0)
	global_position = lp0.bezier_interpolate(lp0.lerp(mid, .6), e + Vector3(0, 1.8, 0), e, k)
	speed = 12
	h.rotation = Vector3(0, face, 0)
	draw_rope(h.hand_xf().origin, e + Vector3(0, .1, 0))
	if k > .86 and h.cur == "Grapple_Loop": h.play("NinjaJump_Land", .1, 1.7)
	if t <= 0:
		global_position = e
		rope.visible = false
		velocity = fdir() * 4.0
		fallv = 0
		air = 0
		go(S.MOVE)
		Snd.at("tile2", e, -4)
		FX.dust(get_parent(), e)
		G.noise(e, 5)
func draw_rope(a: Vector3, b: Vector3) -> void:
	rope.visible = true
	var y := b - a
	var L := maxf(.01, y.length())
	y /= L
	var x := y.cross(Vector3(.31, .9, .2)).normalized()
	rope.global_transform = Transform3D(Basis(x, y * L, x.cross(y)), (a + b) / 2)
func yank(g) -> void:
	draw_sword()
	face = atan2(g.global_position.x - global_position.x, g.global_position.z - global_position.z)
	go(S.THROW, .5)
	h.play("OverhandThrow", .05, 2.4, true)
	g.yanked(global_position + fdir() * 1.35)
	var tw := create_tween()
	tw.tween_method(func(_k): draw_rope(h.hand_xf().origin, g.global_position + Vector3(0, 1.1, 0)), 0.0, 1.0, .32)
	tw.tween_callback(func(): rope.visible = false)
	add_ki(6)

# 짚더미 다이브와 숨기
func near_hay(p: Vector3, r: float):
	for q in G.hays:
		if flat(q - p).length() < r and absf(q.y - p.y) < 2: return q
	return null
func dive_target(dir: Vector3) -> Dictionary:
	var p := global_position
	for q in G.hays:
		var v := flat(q - p)
		if p.y - q.y > 4.6 and v.length() < 10.5 and (v.length() < 3.5 or v.normalized().dot(dir) > .35):
			return {"p": q}
	return {}
func dive(e: Vector3) -> void:
	lp0 = global_position
	var y := e.y + .9 - lp0.y
	var vy := 5.2
	var T := (vy + sqrt(vy * vy - 2 * GR * .62 * y)) / (GR * .62)
	lv = flat(e - lp0) / T + Vector3(0, vy, 0)
	plen = T
	dived = true
	face = atan2(lv.x, lv.z)
	velocity = Vector3.ZERO
	go(S.LOCK, T)
	crouch = false
	h.play("Dive", .08, h.alen("Dive") / T, true)
	Snd.at("fall", lp0, 0)
	cine = {"yaw": .55, "dist": 6.5, "fov": 68, "t": T}
	var tw := create_tween()
	tw.tween_method(func(k): global_position = lp0 + lv * k + Vector3(0, -.5 * GR * .62 * k * k, 0), 0.0, T, T)
	tw.tween_callback(func(): enter_hide(e); shake = .25; G.game.on_dive())
func enter_hide(p) -> void:
	hidep = p
	hidden = true
	crouch = false
	velocity = Vector3.ZERO
	fallv = 0
	global_position = Vector3(p.x, City.height(p.x, p.z), p.z)
	go(S.HIDE)
	h.visible = false
	smi.visible = false
	Snd.at("hay", p, 2)
	FX.straw(get_parent(), p + Vector3(0, 1.1, 0))
	for g in G.guards:
		if g.alert() and g.global_position.distance_to(p) > 9: g.lost = maxf(g.lost, 5.5)
func tick_hide(w: Vector3) -> void:
	speed = 0
	lit = 0
	if el > .35 and w.length() > .5: leave_hide()
func leave_hide() -> void:
	hidden = false
	h.visible = true
	smi.visible = look == "ren"
	var w := wish()
	var u := w.normalized() if w.length() > .3 else fwd()
	for k in 8:
		var q := hidep + u.rotated(Vector3.UP, k * .8) * 1.9
		if G.ray(hidep + Vector3(0, 1.3, 0), q + Vector3(0, 1.3, 0)).is_empty():
			global_position = Vector3(q.x, City.height(q.x, q.z) + .05, q.z)
			break
	Snd.at("hay", hidep, -4)
	FX.straw(get_parent(), hidep + Vector3(0, 1.0, 0))
	for i in scarf.size(): scarf[i] = global_position + Vector3(0, 1.4, 0)
	go(S.MOVE)
	h.play("Idle_Loop", 0)

# ───────────────────────── 움직임 표시 ─────────────────────────
func anim_move(v: float) -> void:
	var g: bool = G.game.chase or armed > 0
	if item: h.play("Lift_Loop" if v < .3 else "Lift_Loop", .15)
	elif carry: h.play("Walk_Carry_Loop", .2, clampf(v / 1.7, .05, 1.6))
	elif crouch: h.play("Crouch_Idle_Loop" if v < .3 else "Crouch_Fwd_Loop", .2, 1.0 if v < .3 else v / 1.9)
	elif on_beam() and v < 6: h.play("Balance_Loop", .2, maxf(.05, v / 2.2))
	elif v < .3: h.play("Sword_Idle" if h.drawn and g else "Idle_Loop", .22)
	elif v < 2.4: h.play("Walk_Sword" if h.drawn else "Walk_Loop", .2, v / 1.7)
	elif v < 5.9: h.play("Jog_Sword" if h.drawn else "Jog_Fwd_Loop", .18, v / 4.4)
	else: h.play("Sprint_Loop", .16, v / 7.0)
func on_roof() -> bool:
	return global_position.y - City.ground(global_position.x, global_position.z) > 1.9
func steps(d: float, v: float, run: bool, wade: bool) -> void:
	step -= d * v
	if step > 0 or v < .4: return
	step = 1.05 if crouch else 1.85 if run else 1.4
	var q := (0.0 if crouch else 11.0 if run else 4.5) * maxf(.2, 1 - .4 * G.up("neko")) * (1.5 if wade else 1.0)
	var n := ("splash%d" % (randi() % 2)) if wade else ("tile%d" % (randi() % 3)) if on_roof() else ("step%d" % (randi() % 3))
	Snd.at(n, global_position, -24 if crouch else -7 if run else -13, .12)
	if q > 0: G.noise(global_position, q)

# ───────────────────────── 검술 ─────────────────────────
const ATK := {
	"a": {"anim": "Sword_Regular_A", "sp": 1.30, "hit": .14, "dur": .40, "dmg": 1, "reach": 2.6},
	"b": {"anim": "Sword_Regular_B", "sp": 1.35, "hit": .15, "dur": .42, "dmg": 1, "reach": 2.6},
	"up": {"anim": "Slash_Up", "sp": 1.55, "hit": .17, "dur": .44, "dmg": 1, "reach": 2.7},
	"spin": {"anim": "Slash_Spin", "sp": 1.30, "hit": .17, "dur": .58, "dmg": 2, "reach": 3.1, "aoe": true},
	"heavy": {"anim": "Heavy", "sp": 1.55, "hit": .36, "dur": .80, "dmg": 3, "reach": 2.8, "brk": true},
	"thrust": {"anim": "Thrust", "sp": 1.45, "hit": .18, "dur": .58, "dmg": 2, "reach": 3.0, "brk": true},
	"plunge": {"anim": "Heavy", "sp": 2.0, "hit": .28, "dur": .66, "dmg": 3, "reach": 3.0, "aoe": true, "brk": true}}
const LIGHT := ["a", "b", "up", "spin"]
func nearest(r: float):
	var b = null
	for g in G.guards:
		var D: float = g.global_position.distance_to(global_position)
		if not g.dead and D < r:
			r = D
			b = g
	return b
func find_target(maxr := 4.6):
	var b = null
	var bs := 99.0
	var w := wish()
	var f := w.normalized() if w.length() > .3 else fwd()
	for g in G.guards:
		if g.dead or g.gone: continue
		var v: Vector3 = g.global_position - global_position
		var dy := -v.y
		v.y = 0
		var L := v.length()
		var R := maxf(maxr, 5.5) if dy > 1.8 else maxr
		if L > R or dy < -1.6 or dy > 14: continue
		var dt := 1.0 if L < .8 else maxf(v.normalized().dot(f), v.normalized().dot(fdir()) * .8)
		if dt < .15: continue
		var s := L - dt * 2.0 - (1.2 if g.stun > 0 else 0.0)
		if s < bs:
			bs = s
			b = g
	return b
func stealth_target():
	var g = find_target(3.4)
	return g if g and (g.vulnerable() or global_position.y - g.global_position.y > 1.8 and not g.boss) else null
func finish_target():
	if st in [S.MOVE, S.ATTACK, S.BLOCK]:
		var g = find_target(3.6)
		if g and g.stun > 0 and g.finishable(): return g
	return null

func attack() -> void:
	if carry:
		drop_body()
		return
	if st == S.HIDE:
		var g = null
		for q in G.guards:
			if not q.dead and not q.boss and q.global_position.distance_to(hidep) < 3.0: g = q
		if g: pull_in(g)
		return
	if st == S.HANG:
		for q in G.guards:
			var v: Vector3 = q.global_position - ldg.lip
			if not q.dead and not q.boss and absf(v.y) < 1.2 and flat(v).length() < 1.9:
				q.thrown((ldg.n as Vector3) * 5.0 + Vector3(0, 3.0, 0))
				Snd.at("swing1", global_position, 0)
				G.game.hud.say("끌어내리기", .8)
				add_ki(10)
				return
		return
	if item:
		throw_item()
		return
	if not h.drawn and st in [S.MOVE, S.ATTACK] and is_on_floor() and G.game.town.free and not G.guards.any(func(g): return not g.dead and g.alert() and g.global_position.distance_to(global_position) < 9 and not (G.game.town.heat <= 1)):
		var g0 = find_target(3.4)
		if not (crouch and g0 and g0.vulnerable()):
			punch()
			return
	tgt = find_target()
	if lock and is_instance_valid(lock) and not lock.dead and lock.global_position.distance_to(global_position) < 5.5 and st != S.LEAP: tgt = lock
	var folk_t = npc_target(2.4) if tgt == null else null
	draw_sword()
	if counter > 0 and cfoe and is_instance_valid(cfoe) and not cfoe.dead and cfoe.global_position.distance_to(global_position) < 5:
		counter_cut()
		return
	if folk_t: tgt = folk_t
	var above: bool = tgt != null and global_position.y - tgt.global_position.y > 1.8 and not tgt.boss
	if tgt and not tgt in G.folk and (above or (tgt.vulnerable() and flat(tgt.global_position - global_position).length() < 3.4)):
		assassinate(above)
		return
	if st in [S.LEAP, S.AIR, S.ZIP]:
		rope.visible = false
		if st != S.AIR:
			velocity = flat(lv) * .5
			go(S.AIR)
		swing("plunge")
		velocity.y = minf(velocity.y, -8)
		return
	crouch = false
	if chain > 0 and ki >= 20:
		var c = find_target(8.0)
		if c and c.finishable() and not c.boss:
			tgt = c
			ki -= 20
			finisher("pass", true)
			return
	if tgt and not tgt in G.folk and tgt.stun > 0 and tgt.finishable():
		finisher("down" if tgt.down else ["stab", "pass", "heavy", "spin"][randi() % 4], false)
		return
	if st == S.SLIDE or (speed > 6.2 and tgt == null) or (speed > 6.2 and flat(tgt.global_position - global_position).length() > 2.4):
		if tgt == null: tgt = find_target(6.5)
		swing("thrust")
		return
	combo = (combo + 1) % 4 if t > -.45 and st == S.ATTACK or t > -.30 else 0
	swing(LIGHT[combo])
func swing(k: String) -> void:
	cur = ATK[k].duplicate()
	cur["k"] = k
	hit_done = false
	go(S.ATTACK, cur.dur)
	h.play(cur.anim, .05, cur.sp, true)
	h.trail_on = true
	h.trail_col = Color(.75, .86, 1.0) if cur.dmg < 2 else Color(1.0, .82, .60)
	Snd.at(("heavy%d" if cur.dmg > 1 else "swing%d") % (randi() % 3), global_position + Vector3.UP, -1)
func tick_attack(d: float, hv: Vector3) -> Vector3:
	var out := Vector3.ZERO
	if is_instance_valid(tgt) and tgt and not tgt.get("dead"):
		var v := flat(tgt.global_position - global_position)
		face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * 18))
		if not hit_done and v.length() > 1.45: out = v.normalized() * minf(16.0, (v.length() - 1.35) / maxf(.03, cur.hit - el))
	else: out = fdir() * (2.6 if not hit_done else 0.0)
	if cur.k == "plunge" and not is_on_floor(): el = minf(el, cur.hit - .02); t = maxf(t, cur.dur - el); out = hv
	if not hit_done and el >= cur.hit:
		hit_done = true
		strike()
	if hit_done and el > cur.hit + .13: h.trail_on = false
	if not cur.k in ["fist", "kick", "heavy", "plunge", "spin"] and el > .30 and el < .42 and Input.is_action_pressed("attack") and ctrl:
		swing("heavy")
		return out
	if t <= 0:
		h.trail_on = false
		go(S.MOVE)
		t = 0
	return out if not hit_done else hv.move_toward(Vector3.ZERO, d * 40)
func strike() -> void:
	if cur.k == "fist":
		if tgt: fist_hit()
		return
	if cur.k == "kick":
		kick_hit()
		return
	# 마을 사람은 칼등으로 친다
	for n in G.folk.duplicate():
		if is_instance_valid(n) and not n.scripted and not n.is_down():
			var fv := flat(n.global_position - global_position)
			if fv.length() < cur.reach * .8 and absf(n.global_position.y - global_position.y) < 1.3 and (fv.normalized().dot(fdir()) > .6 or cur.get("aoe", false)):
				n.punched(fv.normalized(), true)
				G.game.town.crime("punch", n.global_position, 2)
				G.game.hud.toast("칼등치기")
	if tgt in G.folk: tgt = null
	var L: Array = []
	if cur.get("aoe", false):
		for g in G.guards:
			if not g.dead and flat(g.global_position - global_position).length() < cur.reach and absf(g.global_position.y - global_position.y) < 1.6: L.append(g)
		if cur.k == "plunge":
			shake = .22
			FX.dust(get_parent(), global_position, 18)
			Snd.at("body", global_position, 3)
	else:
		if tgt == null or not is_instance_valid(tgt) or tgt.dead: tgt = find_target(3.0)
		if tgt and flat(tgt.global_position - global_position).length() < cur.reach: L.append(tgt)
	var hit := false
	for g in L:
		if g.take_hit(self, cur): hit = true
	if hit:
		add_ki(5 * L.size())
		G.game.hitstop(.05 + .02 * cur.dmg)
		shake = maxf(shake, .05 + .04 * cur.dmg)
	G.game.smash(global_position + fdir() * 1.2, 1.5)

func assassinate(above: bool) -> void:
	var g = tgt
	G.game.town.crime("kill", g.global_position, 2)
	var dv := flat(g.global_position - global_position)
	dv = dv.normalized() if dv.length() > .05 else fdir()
	var to: Vector3 = g.global_position - dv * .85
	if G.ray(g.global_position + Vector3(0, 1, 0), to + Vector3(0, 1, 0)): to = g.global_position + dv * .85 if above else global_position
	face = atan2(dv.x, dv.z)
	rope.visible = false
	velocity = Vector3.ZERO
	inv = 1.3
	g.hold(1.6)
	create_tween().tween_property(self, "global_position", to, .24 if above else .15).set_ease(Tween.EASE_IN)
	h.trail_on = true
	zoom = 1
	fallv = 0
	if above:
		go(S.KILL, .85)
		h.play("Heavy", .05, 2.3, true)
		h.at_time(.35)
		events = [[.27, func(): cut(g, "back", true)], [.40, func(): h.trail_on = false]]
		G.game.slowmo(.30, .5)
		G.game.hud.say("낙하 암살", .9)
		add_ki(20)
	else:
		go(S.KILL, .95)
		h.play("Exec_Stab", .05, 1.5, true)
		events = [[.17, func(): cut(g, "kneel", true)], [.45, func(): h.trail_on = false]]
		G.game.slowmo(.35, .4)
		G.game.hud.say("암살", .9)
		add_ki(14)
	Snd.at("swing2", global_position, 0)
func cut(g, style: String, silent := false) -> void:
	if not is_instance_valid(g) or g.dead: return
	Snd.at("cut", g.global_position + Vector3.UP, 1)
	FX.blood(get_parent(), g.global_position + Vector3(0, 1.2, 0), fdir())
	shake = .12
	g.die(silent, style)
	if not silent:
		chain = 2.4
		G.game.combo_kill()
## 받아친 직후의 반격
func counter_cut() -> void:
	var g = cfoe
	counter = 0
	tgt = g
	var u := flat(g.global_position - global_position).normalized()
	face = atan2(u.x, u.z)
	velocity = Vector3.ZERO
	inv = 1.0
	g.hold(.5)
	go(S.KILL, .66)
	h.play("Counter", .03, 1.7, true)
	h.trail_col = Color(.7, .9, 1.0)
	h.trail_on = true
	create_tween().tween_property(self, "global_position", g.global_position - u * 1.2, .10)
	cine = {"yaw": .8 * (1 if randf() < .5 else -1), "dist": 3.0, "fov": 52, "t": .45, "pitch": -.04}
	G.game.slowmo(.4, .28)
	Snd.at("heavy2", global_position + Vector3.UP, 2)
	events = [[.15, func():
		if not is_instance_valid(g): return
		g.held = 0
		G.game.hitstop(.10)
		shake = .2
		FX.slash(get_parent(), global_position + Vector3(0, 1.1, 0) - u * .4, g.global_position + Vector3(0, 1.2, 0) + u * .8)
		if g.boss: g.boss_cut()
		elif g.kind in ["sh", "spear", "bow"] or g.poise <= 2: cut(g, "spin")
		else:
			g.poise -= 2
			g.stagger(1.2)
			g.velocity = u * 6
			FX.blood(get_parent(), g.center(), u)], [.34, func(): h.trail_on = false]]
	G.game.hud.say("반격", .7)
	add_ki(10)
## 처형 연출
func finisher(kind: String, linked: bool) -> void:
	var g = tgt
	var v := flat(g.global_position - global_position)
	var u := v.normalized() if v.length() > .05 else fdir()
	if kind == "pass" and G.ray(g.global_position + Vector3(0, 1, 0), g.global_position + Vector3(0, 1, 0) + u * 2.4): kind = "stab" if not linked else "spin"
	face = atan2(u.x, u.z)
	velocity = Vector3.ZERO
	inv = 1.7
	draw_sword()
	h.trail_col = Color(1.0, .80, .62)
	if not g.down: g.hold(2.2)
	g.face = atan2(-u.x, -u.z)
	var side := 1.0 if randf() < .5 else -1.0
	match kind:
		"down":
			go(S.KILL, .95)
			h.play("Stab_Down", .05, 1.35, true)
			g.held = 1.5
			g.h.ap.speed_scale = 1
			create_tween().tween_property(self, "global_position", g.global_position - u * .8, .12)
			events = [[.27, func(): cut(g, "back"); G.game.hitstop(.1); shake = .2]]
			cine = {"yaw": .8 * side, "dist": 2.8, "fov": 50, "t": .8, "pitch": .16}
			G.game.slowmo(.4, .4)
		"pass":
			go(S.KILL, .62 if linked else 1.12)
			h.play("Exec_Pass", .04, 1.25, true)
			var e: Vector3 = g.global_position + u * 2.2
			var pre := .02 if linked else .10
			events = [
				[pre, func():
					h.trail_on = true
					Snd.at("heavy1", global_position + Vector3.UP, 2)
					FX.slash(get_parent(), global_position + Vector3(0, 1.1, 0), e + Vector3(0, 1.1, 0))
					create_tween().tween_property(self, "global_position", e, .10)],
				[pre + .22, func(): h.trail_on = false],
				[.42 if linked else .72, func(): Snd.at("click", global_position + Vector3.UP, 2); cut(g, ["spin", "kneel", "back"][randi() % 3])]]
			cine = {"yaw": 1.15 * side, "dist": 3.4, "fov": 52, "t": .5 if linked else 1.0, "pitch": -.02}
			G.game.slowmo(.35, .30 if linked else .45)
		"stab":
			go(S.KILL, 1.15)
			h.play("Exec_Stab", .05, 1.25, true)
			h.trail_on = true
			create_tween().tween_property(self, "global_position", g.global_position - u * 1.05, .12)
			events = [
				[.15, func(): Snd.at("cut", global_position + Vector3.UP, 2); FX.blood(get_parent(), g.global_position + Vector3(0, 1.2, 0), u); shake = .1; g.h.play("Hit_Chest", .04, .35, true)],
				[.62, func(): h.trail_on = false; cut(g, "kneel")]]
			cine = {"yaw": .95 * side, "dist": 2.5, "fov": 46, "t": 1.0, "pitch": .02}
			G.game.slowmo(.4, .5)
		"heavy":
			go(S.KILL, .95)
			h.play("Heavy", .05, 1.5, true)
			h.trail_on = true
			create_tween().tween_property(self, "global_position", g.global_position - u * 1.25, .2)
			events = [[.37, func(): cut(g, "back"); G.game.hitstop(.12); shake = .28], [.5, func(): h.trail_on = false]]
			cine = {"yaw": .7 * side, "dist": 3.0, "fov": 50, "t": .8, "pitch": .14}
			G.game.slowmo(.35, .55)
		_:
			go(S.KILL, .72)
			h.play("Slash_Spin", .04, 1.15, true)
			h.trail_on = true
			create_tween().tween_property(self, "global_position", g.global_position - u * 1.35, .1)
			events = [[.18, func(): cut(g, "spin"); G.game.hitstop(.08)], [.40, func(): h.trail_on = false]]
			cine = {"yaw": .6 * side, "dist": 3.2, "fov": 54, "t": .6, "pitch": -.05}
			G.game.slowmo(.35, .4)
	Snd.at("swing2", global_position + Vector3.UP, 0)
	if linked: G.game.hud.say("연참", .7)
	add_ki(6 if linked else 16)
	G.game.town.crime("kill", g.global_position, 2)

## 월광참: 달빛 아래 한 호흡에 모두를 벤다
func moon_slash() -> void:
	if ki < 100 or not st in [S.MOVE, S.ATTACK, S.BLOCK, S.AIR]: return
	var L: Array = G.guards.filter(func(g): return not g.dead and not g.gone and g.global_position.distance_to(global_position) < 13 and absf(g.global_position.y - global_position.y) < 3)
	if L.is_empty():
		G.game.hud.say("벨 상대가 없다", .8)
		return
	L.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	L = L.slice(0, 6)
	ki = 0
	go(S.SPECIAL)
	inv = 9
	velocity = Vector3.ZERO
	draw_sword()
	crouch = false
	for g in G.guards:
		if not g.dead: g.hold(9)
	G.game.dark = 1.0
	Snd.ui("moon", 2)
	Snd.ui("gong", -6)
	h.play("Iai_Ready_Loop", .12)
	cine = {"yaw": .5, "dist": 2.6, "fov": 48, "t": .8, "pitch": .05}
	await get_tree().create_timer(.62, false).timeout
	h.trail_col = Color(.65, .85, 1.0)
	for i in L.size():
		var g = L[i]
		if not is_instance_valid(g): continue
		var a := global_position
		var u := flat(g.global_position - a).normalized()
		if u == Vector3.ZERO: u = fdir()
		var e: Vector3 = g.global_position + u * 1.7
		if G.ray(g.global_position + Vector3(0, 1, 0), e + Vector3(0, 1, 0)): e = g.global_position - u * .9
		face = atan2(u.x, u.z)
		h.rotation = Vector3(0, face, 0)
		h.play("Iai_Slash", .02, 1.6, true)
		h.trail_on = true
		cine = {"yaw": .9 if i % 2 else -.9, "dist": 4.6, "fov": 60, "t": .5, "pitch": -.1}
		Snd.at("heavy%d" % (i % 3), a, 2)
		Snd.at("swing2", a, 0)
		FX.slash(get_parent(), a + Vector3(0, 1.1, 0), e + Vector3(0, 1.1, 0), Color(1.2, 1.7, 2.4), .9)
		create_tween().tween_property(self, "global_position", e, .07)
		await get_tree().create_timer(.17, false).timeout
	h.trail_on = false
	h.play("Sheathe", .1, 1.5, true)
	cine = {"yaw": 2.5, "dist": 3.0, "fov": 46, "t": 1.5, "pitch": .03}
	await get_tree().create_timer(.70, false).timeout
	Snd.ui("click", 4)
	G.game.dark = 0.0
	shake = .3
	var bossh := false
	for g in L:
		if not is_instance_valid(g) or g.dead: continue
		if g.boss:
			bossh = true
			g.held = 0
			g.boss_cut()
		else: cut(g, ["spin", "kneel", "back"][randi() % 3])
	for g in G.guards:
		if not g.dead: g.held = .5 if bossh else 0.0
	G.game.petal_burst(global_position)
	h.sword(false)
	inv = .8
	await get_tree().create_timer(.45, false).timeout
	if st == S.SPECIAL: go(S.MOVE)
func pull_in(g) -> void:
	g.hold(2)
	create_tween().tween_property(g, "global_position", hidep + Vector3(0, .3, 0), .28)
	Snd.at("hay", hidep, 2)
	await get_tree().create_timer(.3, false).timeout
	if not is_instance_valid(g): return
	Snd.at("cut", hidep, -2)
	FX.straw(get_parent(), hidep + Vector3(0, 1.1, 0))
	g.die(true, "back")
	g.stash()
	add_ki(14)
	G.game.hud.say("은신처 암살", .9)

func block() -> void:
	if pcd > 0 or not st in [S.MOVE, S.ATTACK] or carry: return
	draw_sword()
	crouch = false
	h.trail_on = false
	go(S.BLOCK, .30)
	ptime = 0
	h.play("Sword_Block", .05, 1.8, true)
	Snd.at("swing0", global_position, -14)
func roll() -> void:
	if not st in [S.MOVE, S.ATTACK, S.BLOCK, S.HIT] or not is_on_floor() or carry: return
	if st == S.HIT and t > .15: return
	var w := wish()
	if w.length() > .2: face = atan2(w.x, w.z)
	h.trail_on = false
	crouch = false
	for g in G.guards: # 간파
		if not g.dead and g.striking() and g.global_position.distance_to(global_position) < 4.6:
			G.game.slowmo(.28, .85)
			G.game.hud.say("간파", .8)
			Snd.ui("heart", -2)
			add_ki(18)
			break
	go(S.ROLL, .50)
	inv = maxf(inv, .42)
	h.play("Roll", .06, 2.4, true)
	Snd.at("step2", global_position, -6)
	G.noise(global_position, 5)
## 돌아오는 값: parry / block / miss / hit
func hurt(by, ranged := false, red := false) -> String:
	if st in [S.DEAD, S.SPECIAL, S.HIDE, S.LOCK] or inv > 0: return "miss"
	if item: put_item()
	if st == S.RIDE and randf() < .45: return "miss"
	if st in [S.PATH, S.GRAPPLE, S.LEAP, S.ZIP, S.WALLRUN]: return "miss"
	if st == S.BLOCK and not red:
		var perfect := ptime < .28 + .09 * G.up("par")
		Snd.at("clash%d" % (randi() % 3), global_position + Vector3.UP, 4 if perfect else -3)
		FX.sparks(get_parent(), h.tip_pos(.5))
		shake = .11
		if perfect:
			pcd = 0
			go(S.MOVE)
			poise = 3
			armed = 6
			add_ki(14)
			G.game.hitstop(.07)
			if not ranged:
				G.game.slowmo(.35, .30)
				if by:
					counter = .95
					cfoe = by
			return "parry"
		poise -= 1.0
		if poise < 0:
			poise = 1.2
			go(S.HIT, .7)
			h.play("Hit_Knockback", .06, 1.1, true)
			G.game.hud.say("자세가 무너졌다", .7)
		return "block"
	hp -= 1
	inv = .9
	regen = 0
	Snd.at("hurt", global_position, 3)
	shake = .3
	G.game.hud.hurt = 1.0
	h.trail_on = false
	FX.blood(get_parent(), global_position + Vector3(0, 1.2, 0), -fdir(), .6)
	if carry: drop_body()
	if hp <= 0:
		go(S.DEAD, 9)
		h.play("Death_Kneel", .1, 1.0, true)
		G.game.lose("")
		return "hit"
	if st == S.RIDE: return "hit"
	go(S.HIT, .42 if red else .34)
	h.play("Hit_Knockback" if red else "Hit_Chest", .05, 1.0, true)
	if by: velocity += flat(global_position - by.global_position).normalized() * (8 if red else 5)
	return "hit"

## 주먹에 맞음: 자세만 깎이고, 무너지면 다친다
func punched(by) -> void:
	if inv > 0 or st in [S.DEAD, S.SPECIAL, S.LOCK, S.RIDE, S.KILL]: return
	if st == S.BLOCK:
		by.acting = .9
		by.h.play("Hit_Knockback", .05, 1, true)
		Snd.at("punch0", global_position + Vector3.UP, 0)
		return
	poise -= 1.1
	Snd.at("punch0", global_position + Vector3.UP, 3)
	shake = .12
	if poise < 0:
		poise = 2
		hurt(by, true, true)
		return
	go(S.HIT, .22)
	h.play("Hit_Head", .04, 1.4, true)
func aim() -> Vector3: return -cam.global_basis.z
func throw_shu() -> void:
	if shu <= 0 or not st in [S.MOVE, S.AIR, S.LEAP, S.HANG]: return
	var v := aim()
	var c := cam.global_position
	var b = null
	var bs := .965
	var o := global_position + Vector3(0, 1.45, 0)
	for l in get_tree().get_nodes_in_group("lamp"):
		if not l.on or l.kind == "room": continue
		var q: Vector3 = l.center()
		var k := (q - c).normalized().dot(v)
		if q.distance_to(o) < 30 and k > bs:
			var r := G.ray(o, q)
			if r.is_empty() or r.position.distance_to(q) < .9:
				bs = k
				b = l
	for g in G.kegs:
		var q: Vector3 = g.center()
		var k := (q - c).normalized().dot(v)
		if q.distance_to(o) < 30 and k > bs - .01:
			bs = k + .02
			b = g
	for g in G.guards:
		if g.dead or (g.lamp and g.lamp.on and not g.alert()): continue
		var q: Vector3 = g.global_position + Vector3(0, 1.2, 0)
		var k := (q - c).normalized().dot(v)
		if q.distance_to(o) < 26 and k > bs and G.ray(o, q).is_empty():
			bs = k
			b = g
	shu -= 1
	launch("shu", v * 32 + Vector3(0, 2, 0), b)
func throw_stone() -> void:
	if stones <= 0 or not st in [S.MOVE, S.AIR]: return
	stones -= 1
	launch("stone", aim() * 15 + Vector3(0, 4, 0), null)
func launch(k: String, v: Vector3, b) -> void:
	face = atan2(aim().x, aim().z)
	if st == S.MOVE:
		go(S.THROW, .26)
		h.play("OverhandThrow", .06, 2.8, true)
		h.at_time(.35)
	Snd.at("swing0", global_position, -8)
	var p := preload("res://scripts/proj.gd").new()
	p.kind = k
	p.v = v
	p.target = b
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 1.5, 0) + aim() * .5
func smoke() -> void:
	if smk <= 0 or st == S.HIDE: return
	smk -= 1
	Snd.at("poof", global_position, 5)
	var p := global_position + Vector3(0, 1, 0)
	FX.smoke(get_parent(), p)
	G.smokes.append(p)
	get_tree().create_timer(6.5, false).timeout.connect(func(): G.smokes.erase(p))
	for g in G.guards:
		if not g.dead and g.global_position.distance_to(global_position) < 5: g.stagger(2.4)

# 시신 옮기기
func pick_body(g) -> void:
	carry = g
	g.carried = true
	crouch = false
	h.sword(false)
	Snd.at("body", global_position, -8)
func drop_body() -> void:
	if carry and is_instance_valid(carry):
		var q := near_any_hide(2.6)
		carry.carried = false
		if q:
			carry.stash()
			FX.straw(get_parent(), q + Vector3(0, 1, 0))
			Snd.at("hay", q, 0)
			G.game.hud.say("숨겼다", .8)
		else: carry.put_down(global_position + fdir() * .8)
	carry = null
func near_any_hide(r: float) -> Vector3:
	for q in G.hides:
		if flat(q - global_position).length() < r and absf(q.y - global_position.y) < 1.5: return q
	return Vector3.ZERO

func light_tick() -> void:
	var c := global_position + Vector3(0, .8 if crouch else 1.2, 0)
	var v := .06
	if G.ray(c, c + Look.MOON.normalized() * 60).is_empty(): v += .15
	for l in get_tree().get_nodes_in_group("lamp"):
		if not l.on: continue
		var q: Vector3 = l.center()
		var D := q.distance_to(c)
		var R: float = l.radius()
		if D < R and G.ray(q, c).is_empty(): v += pow(1 - D / R, 1.2) * .9
	lit = clampf(v * (.6 if cloak > 0 else 1.0), 0, 1)

# ───────────────────────── 카메라 ─────────────────────────
func cam_tick(d: float) -> void:
	var rd := d / maxf(Engine.time_scale, .05)
	rd = minf(rd, .05)
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > .18 and ctrl:
		yaw -= j.x * d * 2.8 * G.sv.sens
		pitch = clampf(pitch - j.y * d * 2.0 * G.sv.sens, -1.2, .95)
	var fr := Engine.get_physics_frames()
	if fr % 8 == 0 and st != S.HIDE: light_tick()
	if fr % 7 == 0: gaim = aim_grapple() if gcd <= 0 and ctrl else {}
	light = lerpf(light, lit, minf(1, d * 6))
	zoom = move_toward(zoom, 0, rd * 1.1)
	shake = maxf(0, shake - rd)
	dip = lerpf(dip, 0, minf(1, rd * 9))
	var hh := 1.12 if crouch or st == S.SLIDE else 1.5
	if st == S.HANG: hh = 1.9
	if st == S.RIDE: hh = 1.75
	if st == S.HIDE: hh = 1.7
	var cy := yaw
	var cp := pitch
	var dist := 3.0 if crouch else 3.7
	var fov := 65.0
	if G.game.chase: dist = 4.4
	if speed > 6.5: fov = 73.0
	if st in [S.LEAP, S.GRAPPLE, S.ZIP, S.WALLRUN]:
		dist = 4.6
		fov = 80.0
	if st == S.RIDE:
		dist = 5.2 + speed * .08
		fov = 66.0 + speed * 1.1
	if lock and is_instance_valid(lock) and not cine:
		var lv_: Vector3 = lock.global_position - global_position
		yaw = lerp_angle(yaw, atan2(-lv_.x, -lv_.z), minf(1, rd * 7))
		pitch = lerpf(pitch, clampf(atan2(lv_.y - .3, flat(lv_).length()) - .06, -.7, .5), minf(1, rd * 5))
		dist = maxf(dist, 4.2)
	if zoom > 0:
		dist = 2.4
		fov = 50.0
	var side := .42
	var fast := 5.0
	if cine:
		cine.t -= rd
		cy = face + PI + cine.yaw
		cp = cine.get("pitch", -.08)
		dist = cine.dist
		fov = cine.fov
		side = 0.0
		fast = 9.0
		if cine.t <= 0:
			cine = {}
	cam_yaw = lerp_angle(cam_yaw, cy, 1.0 if not cine and absf(angle_difference(cam_yaw, cy)) < .5 and cam_blend <= 0 else minf(1, rd * 9))
	cam_pitch = lerpf(cam_pitch, cp, 1.0 if not cine and cam_blend <= 0 else minf(1, rd * 9))
	cam_blend = .45 if cine else cam_blend - rd
	var r := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var goal := global_position + Vector3(0, hh - dip, 0) + r * side
	piv.global_position = piv.global_position.lerp(goal, 1.0 if piv.global_position.distance_to(goal) > 9 else minf(1, rd * (16 if st != S.PATH else 10)))
	roll_cam = lerpf(roll_cam, (-.16 * wside if st == S.WALLRUN else 0.0), minf(1, rd * 7))
	piv.rotation = Vector3(cam_pitch, cam_yaw, roll_cam)
	arm.spring_length = lerpf(arm.spring_length, dist, minf(1, rd * fast))
	cam.fov = lerpf(cam.fov, fov, minf(1, rd * fast))
	cam.h_offset = randf_range(-1, 1) * shake * .13
	cam.v_offset = randf_range(-1, 1) * shake * .13
var cam_yaw := 0.0
var cam_pitch := 0.0
var cam_blend := 0.0

func _process(d: float) -> void:
	item_tick()
	# 목도리 자락
	var x := h.sk.global_transform * h.sk.get_bone_global_pose(h.sk.find_bone("spine_03"))
	var fw := fdir()
	scarf[0] = x.origin + Vector3(0, .20, 0) - fw * .13
	var tm := Time.get_ticks_msec() * .001
	for i in range(1, scarf.size()):
		var p: Vector3 = scarf[i]
		var q: Vector3 = scarf[i - 1]
		p += Vector3(.5 + .5 * sin(tm * 2.1 + i * .4), -1.5 + .7 * sin(tm * 5 + i), .3 * cos(tm * 2.7 + i * .7)) * d
		var v := p - q
		if v.length() > .075: v = v.normalized() * .075
		p = q + v
		var bk := (p - global_position).dot(-fw)
		if bk < .17 and p.y > global_position.y + .3 and st in [S.MOVE, S.BLOCK, S.LOCK]: p -= fw * (.17 - bk) * .5
		scarf[i] = p
	smesh.clear_surfaces()
	smesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rt := Vector3(fw.z, 0, -fw.x)
	for i in scarf.size() - 1:
		var p: Vector3 = scarf[i]
		var q: Vector3 = scarf[i + 1]
		var u0 := i * .075
		var s0 := rt * (.042 + .016 * sin(i * .5)) + Vector3(0, .03 * sin(tm * 4 + i), 0)
		var s1 := rt * (.042 + .016 * sin((i + 1) * .5)) + Vector3(0, .03 * sin(tm * 4 + i + 1), 0)
		var n := (q - p).cross(rt).normalized()
		if n == Vector3.ZERO: n = -fw
		for v in [[p - s0, 0, u0], [p + s0, .6, u0], [q + s1, .6, u0 + .3], [p - s0, 0, u0], [q + s1, .6, u0 + .3], [q - s1, 0, u0 + .3]]:
			smesh.surface_set_normal(n)
			smesh.surface_set_uv(Vector2(v[1], v[2]))
			smesh.surface_set_tangent(Plane(rt, 1))
			smesh.surface_add_vertex(v[0])
	smesh.surface_end()
