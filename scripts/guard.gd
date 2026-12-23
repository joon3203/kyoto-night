extends CharacterBody3D
## 적: 대원(sh) 조장(cap) 창잡이(spear) 활잡이(bow) 거한(brute) 소마(soma)
enum A {PATROL, SUS, ALERT, FLEE, DOWN}
const MV := {
	"a": {"anim": "Sword_Regular_A", "strike": .10, "wind": .60, "reach": 2.5, "lunge": 4.0},
	"b": {"anim": "Sword_Regular_B", "strike": .11, "wind": .60, "reach": 2.5, "lunge": 4.0},
	"up": {"anim": "Slash_Up", "strike": .14, "wind": .62, "reach": 2.6, "lunge": 4.0},
	"spin": {"anim": "Slash_Spin", "strike": .10, "wind": .72, "reach": 3.0, "lunge": 3.5},
	"thrust": {"anim": "Thrust", "strike": .17, "wind": .82, "reach": 3.2, "lunge": 9.0, "red": true},
	"heavy": {"anim": "Heavy", "strike": .43, "wind": 1.0, "reach": 3.0, "lunge": 5.5, "red": true},
	"iai": {"anim": "Iai_Slash", "ready": "Iai_Ready_Loop", "strike": .0, "wind": .85, "reach": 3.0, "lunge": 26.0},
	"spear": {"anim": "Spear_Thrust", "strike": .30, "wind": .78, "reach": 4.1, "lunge": 5.0},
	"spearr": {"anim": "Spear_Thrust", "strike": .30, "wind": .95, "reach": 4.6, "lunge": 9.0, "red": true},
	"sweep": {"anim": "Spear_Sweep", "strike": .33, "wind": .80, "reach": 3.5, "lunge": 3.0}}
const CF := {
	"sh": {"model": "sh", "poise": 1, "near": 2.3, "sp": 5.4},
	"cap": {"model": "cap", "poise": 3, "near": 2.4, "sp": 5.6},
	"spear": {"model": "spear", "poise": 1, "near": 3.5, "sp": 5.0},
	"bow": {"model": "bow", "poise": 1, "near": 12.0, "sp": 4.6},
	"brute": {"model": "cap", "poise": 5, "near": 2.6, "sp": 4.4},
	"soma": {"model": "soma", "poise": 5, "near": 2.6, "sp": 6.4}}
const BARK := {
	"sus": ["누구냐?", "방금 무슨 소리였지?", "거기, 나와라.", "쥐새끼인가…"],
	"alert": ["밀사다! 잡아라!", "저기 있다!", "호각을 불어라!", "놓치지 마!"],
	"lost": ["어디로 갔지?", "흩어져서 찾아라.", "분명 이쪽이었는데."],
	"body": ["이봐! 정신 차려!", "당했다… 가까이 있다!"],
	"flee": ["괴, 괴물이다!", "난 못 해…!", "살려 줘!"],
	"idle": ["춥군. 빨리 교대나 했으면.", "오늘 밤은 조용하구먼.", "조장님은 또 혼자 순찰이시라며.", "야식은 소바가 낫지.", "등불 자꾸 꺼지는 게 바람 탓이 맞긴 해?"]}
var kind := "sh"
var ai: int = A.PATROL
var met := 0.0
var dead := false
var gone := false
var carried := false
var face := 0.0
var poise := 1.0
var pmax := 1.0
var stun := 0.0
var held := 0.0
var lost := 0.0
var stt := 0.0
var tx := Vector3.ZERO
var seen := false
var think := 0.0
var found := false
var acting := 0.0
var cd := 1.0
var thr := 3.0
# 공격
var seq: Array = []
var mv := {}
var wind := -1.0
var rec := 0.0
var glinted := false
var windt := .6
# 순찰
var leader = null
var idx := 0
var way: Array = []
var wi := 0
var fixed := false
var home := Vector3.ZERO
var hface := 0.0
var wait := 0.0
var boss := false
var hpb := 1
var hpm := 1
var step := 0.0
var bark_t := 0.0
var fly := Vector3.ZERO
var side := 1.0
var calm := false # 이야기 장면에서 멈춰 있을 때
var h: Human
var ag: NavigationAgent3D
var lamp: Node3D
var want_lamp := false
var burning := false
var temp := false
var fierce := false
var fier_t := 0.0
var horse = null
var flung := 0.0
var down := false
var top := 0.0
var fell := false
var rcd := 1.5
var stripped := false
func fierce_to(t: float) -> void:
	fierce = true
	fier_t = t
## 힘껏 날려 보낸다. 벽에 부딪히면 무너지고, 높은 곳에서 떨어지면 죽는다
func launch(v: Vector3, mine := false) -> void:
	if dead or calm: return
	unhorse()
	if boss:
		poise -= 2
		if poise <= 0:
			poise = 0
			stagger(1.5)
		else: stagger(.5)
		velocity = Vector3(v.x, 0, v.z) * .6
		return
	var k := .6 if kind == "brute" else 1.0
	stop_attack()
	drop_lamp()
	flung = 1.5
	fell = false
	top = global_position.y
	stun = 2.7
	down = true
	face = atan2(-v.x, -v.z)
	global_position.y += .06
	velocity = v * k
	h.play("Death_Back", .05, 1.5, true)
	poise = 0
	if mine: G.game.town.crime("guard", global_position, 1)
	if ai != A.ALERT: raise(false)
func ride(b) -> void:
	horse = b
	b.rider = self
	b.tied = false
	collision_mask = 0
	h.play("Ride_Loop")
	h.sword(true)
func unhorse() -> void:
	if horse == null: return
	var b = horse
	horse = null
	collision_mask = 1 | 4
	if is_instance_valid(b):
		b.rider = null
		b.bolt(global_position)
		global_position += Vector3(cos(b.face), 0, -sin(b.face)) * .9
	h.rotation = Vector3(0, face, 0)
func burn_tick(_d: float) -> void:
	if dead: return
	unhorse()
	if stun < .3:
		stun = .8
		h.play("Hit_Knockback", .1, 1.4, true)
		stop_attack()
	if randf() < .009:
		burning = false
		die(false, "spin")
func ride_ai(d: float) -> void:
	var p = G.player
	if not is_instance_valid(horse):
		horse = null
		return
	look_tick(d)
	rcd -= d
	var to: Vector3 = p.global_position - global_position
	to.y = 0
	var L := to.length()
	if seen or L < 30: tx = p.global_position
	else: lost += d
	if seen: lost = 0
	if lost > 10 and ai == A.ALERT:
		ai = A.SUS
		stt = 20
	var dir: Vector3 = to.normalized() if L < 9 and seen else (horse.nav(tx) as Vector3)
	if rcd > 1.1 and L < 13: dir = horse.fdir() # 스쳐 지나가 다시 돌아온다
	var want := 10.5 if ai == A.ALERT else 5.0
	if p.st == p.S.RIDE and L < 12: want = clampf(p.mount.sp + (L - 2.0) * 1.3, 4, 13.5)
	horse.drive(dir, want, d)
	global_position = horse.seat()
	face = horse.face
	h.rotation = Vector3(horse.v.rotation.x, face, horse.v.rotation.z)
	if acting <= 0: h.play("Ride_Fast_Loop" if horse.sp > 7 else "Ride_Loop", .2, 1.0 if horse.sp <= 7 else horse.sp / 9.0)
	if ai == A.ALERT and rcd <= 0 and L < 5.2 and absf(p.global_position.y - horse.global_position.y) < 2.0:
		rcd = 2.6
		acting = .9
		var side_ := signf(horse.fdir().cross(to).y)
		G.game.glint(self, false)
		h.play("Ride_Slash_L" if side_ > 0 else "Ride_Slash_R", .06, .85, true)
		h.trail_on = true
		get_tree().create_timer(.34, false).timeout.connect(func():
			h.trail_on = false
			if dead or horse == null or p.global_position.distance_to(global_position) > 3.1: return
			if p.hurt(self, false, false) == "parry":
				G.game.hud.say("낙마", .8)
				launch((global_position - p.global_position).normalized() * 5 + Vector3(0, 2, 0)))

func _ready() -> void:
	var c: Dictionary = CF[kind]
	collision_layer = 4
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = .5
	var cc := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = .3
	k.height = 1.7
	cc.shape = k
	cc.position.y = .86
	add_child(cc)
	h = Human.new()
	add_child(h)
	h.setup(c.model)
	h.rotation.y = face
	if kind == "brute":
		h.scale = Vector3.ONE * 1.17
		h.trail_col = Color(1, .5, .35)
	ag = NavigationAgent3D.new()
	ag.path_desired_distance = .7
	ag.target_desired_distance = .6
	ag.path_max_distance = 3
	add_child(ag)
	pmax = c.poise + (3 if boss and kind != "soma" else 0)
	poise = pmax
	if kind == "soma": hpb = 4
	elif boss: hpb = 3
	hpm = hpb
	side = 1.0 if randf() < .5 else -1.0
	if want_lamp:
		lamp = preload("res://scripts/lamp.gd").new()
		lamp.kind = "hand"
		lamp.top_level = true
		add_child(lamp)
		var m: Node3D = load("res://art/bld/tsuri.glb").instantiate()
		lamp.add_child(m)
		lamp.mesh = m
	home = global_position
	hface = face
	h.ap.advance(randf() * 2)
	bark_t = randf_range(4, 30)

func alert() -> bool: return ai == A.ALERT
func vulnerable() -> bool: return horse == null and not dead and not gone and not boss and not calm and ai in [A.PATROL, A.SUS, A.FLEE] and met < .97
func finishable() -> bool: return not dead and not gone and not boss and horse == null
func striking() -> bool: return wind >= 0 and wind > windt * .45
func attacking() -> bool: return wind >= 0 or rec > 0 or seq.size() > 0
func center() -> Vector3: return global_position + Vector3(0, 1.2, 0)
func eye() -> Vector3: return global_position + Vector3(0, 1.62, 0)
func say(k: String) -> void:
	if G.player.global_position.distance_to(global_position) < 24: G.game.hud.bark(self, BARK[k][randi() % BARK[k].size()])
func stop_attack() -> void:
	wind = -1
	rec = 0
	seq = []
	h.trail_on = false
func hold(s: float) -> void:
	held = s
	velocity = Vector3.ZERO
	stop_attack()
	if s > 0 and s < 5: h.play("Hit_Chest", .1, .4, true)
	else: h.ap.speed_scale = .05
func stagger(s: float) -> void:
	if dead: return
	if horse != null:
		launch(Vector3(randf_range(-2, 2), 2.5, randf_range(-2, 2)))
		return
	down = false
	if kind == "brute" and s < 1.7 and poise > 1:
		poise -= 1
		return
	stun = s
	stop_attack()
	h.play("Hit_Knockback", .06, 1.0, true)
func struck() -> void:
	if ai == A.ALERT: stagger(1.1)
	else:
		stagger(.7)
		suspect(G.player.global_position, 7)
		met = maxf(met, .6)
func yanked(to: Vector3) -> void:
	unhorse()
	stop_attack()
	drop_lamp()
	stun = 2.1
	h.play("Hit_Knockback", .05, .8, true)
	var a := global_position
	var tw := create_tween()
	tw.tween_method(func(k): global_position = a.lerp(to, k) + Vector3(0, sin(k * PI) * .8, 0), 0.0, 1.0, .32)
	if ai != A.ALERT: raise(false)
	poise = 0
func thrown(v: Vector3) -> void:
	velocity = v
	stop_attack()
	die(false, "back")
	velocity = v
func hear(p: Vector3, r: float) -> void:
	if dead or calm or ai in [A.ALERT, A.FLEE, A.DOWN] or held > 0 or stun > 0: return
	if global_position.distance_to(p) < r:
		suspect(p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 6)
		met = maxf(met, .35)
func suspect(p: Vector3, s: float) -> void:
	if ai == A.PATROL:
		Snd.at("hm", eye(), 2)
		say("sus")
	ai = A.SUS
	stt = s
	tx = p
func raise(call: bool) -> void:
	if dead or calm or ai in [A.ALERT, A.DOWN]: return
	ai = A.ALERT
	met = 1
	lost = 0
	tx = G.player.global_position
	cd = randf_range(.4, 1.3)
	drop_lamp()
	h.sword(true)
	Snd.at("draw", global_position, -2)
	if not G.game.chase:
		G.game.spotted()
		say("alert")
	if call:
		Snd.at("whistle", eye(), 6)
		for g in G.guards:
			if g != self and not g.dead and g.global_position.distance_to(global_position) < (30 if not g.fixed else 16): g.raise(false)
func drop_lamp() -> void:
	if lamp == null or not is_instance_valid(lamp): return
	var l := lamp
	lamp = null
	var p := l.global_position
	var r := G.ray(p, p + Vector3(0, -5, 0))
	var q: Vector3 = r.position + Vector3(0, .3, 0) if r else p
	l.reparent(get_parent())
	var t := l.create_tween()
	t.tween_property(l, "global_position", q, .3).set_ease(Tween.EASE_IN)
	t.tween_interval(randf_range(14, 24))
	t.tween_callback(func(): l.set_on(false))
func die(silent := false, style := "") -> void:
	if dead: return
	unhorse()
	dead = true
	held = 0
	stun = 0
	stop_attack()
	velocity.x *= .5
	velocity.z *= .5
	collision_layer = 0
	collision_mask = 1
	drop_lamp()
	var a: String = {"back": "Death_Back", "kneel": "Death_Kneel", "spin": "Death_Spin"}.get(style, "Death01")
	if not down: h.play(a, .08, 1.15, true)
	G.game.kills += 1
	get_tree().create_timer(.8, false).timeout.connect(func(): if is_instance_valid(self) and not gone: FX.decal(get_parent(), global_position, "blood", randf_range(1.1, 1.7)))
	Snd.at("body", global_position, 0)
	if not silent:
		G.noise(global_position, 11)
		var n := 0
		for g in G.guards:
			if g.dead and g.global_position.distance_to(global_position) < 14: n += 1
		if n >= 3:
			for g in G.guards:
				if not g.dead and g.alert() and g.kind == "sh" and not g.boss and randf() < .22: g.flee()
	for g in G.guards:
		if g.leader == self:
			g.leader = null
			g.pick()
	G.game.on_kill(self)
func flee() -> void:
	ai = A.FLEE
	stop_attack()
	say("flee")
	var u := flat(global_position - G.player.global_position).normalized()
	tx = global_position + u * 40
	var bd := INF
	for q in G.game.WAY:
		var D: float = q.distance_to(tx)
		if D < bd:
			bd = D
			tx = q if q.distance_to(global_position) > 14 else tx
	stt = 9
func stash() -> void:
	gone = true
	found = true
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
func put_down(p: Vector3) -> void:
	var r := G.ray(p + Vector3(0, 1.2, 0), p - Vector3(0, 4, 0))
	global_position = r.position if r else p
	h.position = Vector3.ZERO
	h.rotation = Vector3(0, face, 0)
	found = false
	Snd.at("body", global_position, -4)
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)

## 맞았을 때. 제대로 들어갔으면 true
func take_hit(by, c: Dictionary) -> bool:
	if dead or ai == A.DOWN or calm: return false
	var dmg: float = c.dmg + (.5 * G.up("edge"))
	if ai != A.ALERT: raise(true)
	if G.game.town.free: G.game.town.crime("guard", global_position, 1)
	var u := flat(global_position - by.global_position).normalized()
	if horse != null:
		launch(u * 4 + Vector3(0, 3, 0))
		return true
	if boss and stun > 0:
		boss_cut()
		return true
	if kind == "soma" and wind < 0 and dmg < 3 and randf() < .38: # 소마는 흘린다
		acting = .28
		h.play("Sword_Block", .04, 2.4, true)
		Snd.at("clash%d" % (randi() % 3), eye(), 2)
		FX.sparks(get_parent(), h.tip_pos(.45))
		if randf() < .5:
			seq = [["a", "up", "b"][randi() % 3]]
			next_move(.55)
		return false
	if dmg >= 3 and kind in ["sh", "bow", "spear"] and not boss:
		by.cut(self, "back")
		return true
	poise -= dmg
	Snd.at("clash%d" % (randi() % 3), eye(), 1)
	FX.sparks(get_parent(), h.tip_pos(.45) if kind != "bow" else center())
	if poise <= 0:
		poise = 0
		stagger(1.9 if not boss else 1.5)
		velocity = u * 4.0
		Snd.at("hurt", global_position, -4)
		return true
	var heavy: bool = kind in ["brute", "soma"] or boss
	if wind >= 0 and (not heavy or c.get("brk", false)):
		stop_attack()
		cd = .6
	if wind < 0 and not (kind == "brute"):
		acting = .26
		h.play("Sword_Block" if not kind in ["spear", "bow"] else "Hit_Chest", .04, 2.2, true)
		velocity = u * (3.0 + dmg * 1.2)
	return true
## 보스의 체력 한 칸
func boss_cut() -> void:
	if ai == A.DOWN or dead: return
	hpb -= 1
	stun = 0
	poise = pmax
	Snd.at("cut", eye(), 2)
	FX.blood(get_parent(), center(), G.player.fdir())
	G.game.slowmo(.28, .45)
	G.player.shake = .2
	G.player.add_ki(12)
	velocity = flat(global_position - G.player.global_position).normalized() * 9
	stop_attack()
	acting = .8
	h.play("Hit_Knockback", .05, 1.1, true)
	cd = 1.1
	if hpb <= 0:
		if kind == "soma":
			ai = A.DOWN
			velocity = Vector3.ZERO
			h.play("Kneel_Wounded_Loop", .3)
		else: G.player.cut(self, "kneel")
		G.game.boss_down(self)
	else: G.game.boss_phase(self)
func pick() -> void:
	if fixed: return
	var o: Array = []
	for q in G.game.WAY:
		var D: float = q.distance_to(global_position)
		if D > 12 and D < 62: o.append(q)
	tx = o[randi() % o.size()] if o.size() else home
	ag.target_position = tx

func look_tick(d: float) -> void:
	var p = G.player
	var v: Vector3 = p.global_position - global_position
	var L := v.length()
	seen = false
	if p.st == p.S.DEAD or p.hidden: return
	if not G.game.town.hostile(self):
		met = maxf(0, met - d * .5)
		return
	var dy := v.y
	v.y = 0
	var dt := v.normalized().dot(Vector3(sin(face), 0, cos(face)))
	var R: float = (24.0 if ai == A.ALERT else 9.5 if p.speed > 6 else 6.5) + 17 * p.light * (1 - .24 * G.up("ink"))
	R *= (.62 if p.crouch else 1.0) * (.66 if dy > 2.4 and kind != "bow" else 1.0) * (1.35 if kind == "bow" else 1.0)
	if L < R and (dt > .40 or (ai == A.ALERT and L < 11) or L < 1.0):
		var c: Vector3 = p.global_position + Vector3(0, .75 if p.crouch else 1.35, 0)
		if G.see(eye(), c) or (not p.crouch and G.see(eye(), p.global_position + Vector3(0, .5, 0))): seen = true
	if ai == A.ALERT: return
	if seen:
		met += d * (.50 + 2.4 * (1 - L / R)) * (2.2 if L < 3 else 1.0)
		if met > .4: suspect(p.global_position, 5)
		if met >= 1: raise(true)
	else: met = maxf(0, met - d * .16)
	if ai == A.PATROL:
		for g in G.guards:
			if g.dead and not g.found and not g.carried and g.global_position.distance_to(global_position) < 11 and G.see(eye(), g.global_position + Vector3(0, .4, 0)):
				g.found = true
				suspect(g.global_position, 10)
				met = .5
				say("body")
				Snd.at("whistle", eye(), 0)
				break

func _physics_process(d: float) -> void:
	var p = G.player
	if dead:
		if carried:
			global_position = p.global_position
			h.rotation = Vector3(0, p.face + PI / 2, 0)
			h.global_position += p.global_position + Vector3(0, 1.50, 0) - p.fdir() * .06 - h.bone_pos("pelvis")
			return
		velocity = Vector3(move_toward(velocity.x, 0, d * 7), velocity.y - 18 * d, move_toward(velocity.z, 0, d * 7))
		if not is_on_floor() or velocity.length() > 1: move_and_slide()
		return
	var far: float = global_position.distance_to(p.global_position)
	h.visible = far < 120
	h.ap.active = far < 75 or ai == A.ALERT
	if far > 110 and ai == A.PATROL and not boss: return
	think -= d
	if think < 0 and far < 75 and not calm and ai != A.DOWN:
		look_tick(.1)
		think = .1
	var v := Vector3.ZERO
	var tf := face
	held -= d
	stun -= d
	acting -= d
	if fierce:
		fier_t -= d
		if fier_t < 0: fierce = false
	if horse != null:
		ride_ai(d)
		return
	# 추락
	if is_on_floor():
		if top - global_position.y > 4.2 and held <= 0 and not calm:
			top = global_position.y
			FX.dust(get_parent(), global_position, 14)
			if global_position.y < City.BED + .7: FX.splash(get_parent(), global_position)
			G.game.hud.say("추락", .7)
			down = true
			die(false)
			return
		top = global_position.y
	else: top = maxf(top, global_position.y)
	if held > 0:
		move(Vector3.ZERO, d)
		return
	if stun > 0:
		if flung > 0:
			flung -= d
			var was := flat(velocity)
			velocity.y -= 17 * d
			move_and_slide()
			h.rotation.y = face
			if is_on_wall() and was.length() > 3.2 and not fell:
				fell = true
				Snd.at("crash" if randf() < .4 else "body", eye(), 3)
				FX.dust(get_parent(), global_position + Vector3(0, 1, 0), 10)
				G.game.hitstop(.05)
				stun = maxf(stun, 3.0)
				if was.length() > 8.5 and kind != "brute": die(false)
			if is_on_floor() and velocity.y <= 0:
				velocity.x = move_toward(velocity.x, 0, d * 26)
				velocity.z = move_toward(velocity.z, 0, d * 26)
			return
		if down and stun < 1.0 and h.cur != "LayToIdle": h.play("LayToIdle", .2, 1.5, true)
		move(velocity.move_toward(Vector3.ZERO, d * 12), d)
		if stun < .1 and poise <= 0: poise = pmax * .6
		if stun < .1: down = false
		return
	if calm or ai == A.DOWN:
		move(Vector3.ZERO, d)
		return
	bark_t -= d
	if bark_t < 0:
		bark_t = randf_range(18, 45)
		if ai == A.PATROL and far < 18 and far > 4: say("idle")
	match ai:
		A.PATROL:
			wait -= d
			if is_instance_valid(leader) and leader:
				var lf := Vector3(sin(leader.face), 0, cos(leader.face))
				var q: Vector3 = leader.global_position - lf * 1.7 * idx + Vector3(lf.z, 0, -lf.x) * (.7 if idx % 2 else -.7)
				var L := q.distance_to(global_position)
				if L > .5: v = nav(q, minf(2.6, L * 1.2))
				else: tf = leader.face
			elif fixed:
				if way.size() and global_position.distance_to(way[wi]) < 1.0:
					wi = (wi + 1) % way.size()
					wait = randf_range(1.5, 4)
				var q: Vector3 = way[wi] if way.size() else home
				if wait <= 0 and flat(q - global_position).length() > .8 and kind != "bow": v = nav(q, 1.45)
				else: tf = (hface if way.is_empty() else face) + sin(Time.get_ticks_msec() * .0006 + home.x) * (.8 if way.is_empty() else .02)
			else:
				if tx == Vector3.ZERO or global_position.distance_to(tx) < 2.2:
					if randf() < .5: wait = randf_range(1, 4)
					pick()
				if wait <= 0: v = nav(tx, 1.55)
		A.SUS:
			stt -= d
			if global_position.distance_to(tx) > 1.6 and kind != "bow": v = nav(tx, 2.4)
			else: tf = face + sin(stt * 2.1) * d * 2.4
			if stt <= 0:
				ai = A.PATROL
				met = 0
				say("lost")
				if not fixed and leader == null: pick()
		A.FLEE:
			stt -= d
			v = nav(tx, 6.0)
			if stt <= 0:
				ai = A.SUS
				stt = 6
				met = .3
				h.sword(false)
		A.ALERT:
			v = fight(d, p)
			tf = INF
	if v.length() > .2 and ai != A.ALERT: tf = atan2(v.x, v.z)
	if tf != INF: face = lerp_angle(face, tf, minf(1, d * 6))
	move(v, d)
	anim(Vector2(velocity.x, velocity.z).length())

func choose() -> Array:
	var lv: int = G.game.M.get("lv", 0)
	var o: Array = []
	match kind:
		"sh":
			o = [["a"], ["b"], ["a", "b"]]
			if lv > 0: o.append(["thrust"])
		"cap": o = [["a", "b", "up"], ["thrust"], ["b", "spin"], ["a", "thrust"]]
		"spear": o = [["spear"], ["sweep"], ["sweep", "spear"], ["spearr"]]
		"brute": o = [["heavy"], ["spin"], ["heavy", "spin"]]
		"soma":
			o = [["a", "b", "up"], ["iai"], ["b", "a"]]
			if hpb <= 3: o += [["thrust"], ["a", "b", "spin"], ["iai", "up"]]
			if hpb <= 2: o += [["iai", "iai", "spin"], ["a", "b", "up", "thrust"], ["heavy"]]
		_: o = [["a"]]
	return (o[randi() % o.size()] as Array).duplicate()
func next_move(k := 1.0) -> void:
	mv = MV[seq.pop_front()]
	windt = mv.wind * k * (.86 if kind in ["cap", "soma"] else 1.0) * (.86 if kind == "soma" and hpb <= 2 else 1.0)
	wind = 0
	rec = 0
	glinted = false
	if mv.has("ready"): h.play(mv.ready, .1)
	else: h.play(mv.anim, .10, maxf(.12, mv.strike / windt), true)
func fight(d: float, p) -> Vector3:
	var to: Vector3 = p.global_position - global_position
	var dy := to.y
	to.y = 0
	var L := to.length()
	cd -= d
	thr -= d
	if p.st == p.S.DEAD or p.st == p.S.SPECIAL: return Vector3.ZERO
	if seen:
		lost = 0
		tx = p.global_position
	else:
		lost += d
		if lost < 1.0 and not p.hidden: tx = p.global_position
	if not boss and not G.game.town.hostile(self): lost += d * 6
	if lost > 7.0 and not boss:
		ai = A.SUS
		stt = 9
		met = .6
		h.sword(false)
		stop_attack()
		say("lost")
		return Vector3.ZERO
	var f := Vector3(sin(face), 0, cos(face))
	if (seen or L < 4) and rec <= 0: face = lerp_angle(face, atan2(to.x, to.z), minf(1, d * (3.6 if wind >= 0 else 9.0)))
	# 공격 진행
	if wind >= 0:
		wind += d
		if not glinted and wind > windt * .42:
			glinted = true
			G.game.glint(self, mv.get("red", false))
		if wind >= windt:
			wind = -1
			rec = .46
			if mv.has("ready"): h.play(mv.anim, .03, 1.5, true)
			else: h.ap.speed_scale = 1.55
			h.trail_on = true
			h.trail_col = Color(1.0, .30, .22) if mv.get("red", false) else Color(.8, .88, 1.0)
			Snd.at(("heavy%d" if mv.get("red", false) else "swing%d") % (randi() % 3), eye(), 1)
			get_tree().create_timer(.09, false).timeout.connect(contact)
		return f * (1.5 if L > float(mv.reach) * .75 else 0.0)
	if rec > 0:
		rec -= d
		if rec < .26: h.trail_on = false
		if rec <= .12 and seq.size():
			next_move(.62)
			return Vector3.ZERO
		if rec > .34 and L > 1.35: return f * minf(mv.lunge, (L - 1.2) / .09)
		return Vector3.ZERO
	h.trail_on = false
	if acting > 0: return velocity.move_toward(Vector3.ZERO, d * 12)
	if kind == "bow": return bow_fight(d, p, to, L)
	# 높은 곳의 상대에게는 돌을 던진다
	if absf(dy) > 1.6 and L < 18:
		if seen and thr < 0:
			thr = randf_range(2.4, 4.2)
			acting = .6
			h.play("OverhandThrow", .1, 1.6, true)
			get_tree().create_timer(.36, false).timeout.connect(rock)
		return Vector3.ZERO if L < 7 else nav(tx, 4.6)
	var near: float = CF[kind].near
	var tk: int = 1 if G.game.M.get("lv", 0) < 2 else 2
	if kind == "soma" and cd <= 0 and L > 4.2 and L < 9 and seen: # 멀리서 발도
		seq = ["iai"] if randf() < .6 else ["iai", "up"]
		next_move()
		return Vector3.ZERO
	if L < near + .35 and absf(dy) < 1.4:
		if cd <= 0 and (boss or G.game.attackers < tk):
			seq = choose()
			next_move()
			return Vector3.ZERO
		var ring := Vector3(to.z, 0, -to.x).normalized() * side * 1.1
		if randf() < d * .3: side = -side
		return ring + (-to.normalized() * 1.6 if L < near - .3 and not boss else Vector3.ZERO)
	if L < 6.5 and seen:
		var want: float = near if cd < .5 and (boss or G.game.attackers < tk) else 4.2 + (get_instance_id() % 7) * .18
		var ring := Vector3(to.z, 0, -to.x).normalized() * side * 1.2
		return to.normalized() * clampf((L - want) * 2.2, -1.5, 4.4) + ring
	return nav(tx, CF[kind].sp) if global_position.distance_to(tx) > 1.0 else Vector3.ZERO
func bow_fight(d: float, p, to: Vector3, L: float) -> Vector3:
	if acting <= 0 and cd <= 0 and seen and L < 34:
		cd = randf_range(2.6, 3.8)
		acting = 1.35
		h.play("Bow_Aim", .1, 1.7, true)
		G.game.glint(self, false)
		get_tree().create_timer(.98, false).timeout.connect(shoot)
		return Vector3.ZERO
	if fixed: return Vector3.ZERO
	if L < 6: return -to.normalized() * 3.4
	if L > 16 or not seen: return nav(tx, 4.6)
	return Vector3(to.z, 0, -to.x).normalized() * side * .9
func shoot() -> void:
	if dead or stun > 0 or held > 0 or ai != A.ALERT: return
	h.play("Bow_Shoot", .03, 1.0, true)
	var q := preload("res://scripts/proj.gd").new()
	q.kind = "arrow"
	q.from = self
	var a := eye() + Vector3(sin(face), 0, cos(face)) * .6
	var b: Vector3 = G.player.global_position + Vector3(0, 1.0, 0)
	b += G.player.velocity * minf(.35, a.distance_to(b) / 42.0) * .7
	q.v = (b - a).normalized() * 40
	get_parent().add_child(q)
	q.global_position = a
	Snd.at("swing1", a, 3)
func contact() -> void:
	if dead or stun > 0 or held > 0: return
	var p = G.player
	var to: Vector3 = p.global_position - global_position
	var L := Vector2(to.x, to.z).length()
	var red: bool = mv.get("red", false)
	if L > float(mv.reach) + .15 or absf(to.y) > 1.5 or Vector3(sin(face), 0, cos(face)).dot(Vector3(to.x, 0, to.z).normalized()) < (.25 if not mv.anim in ["Slash_Spin", "Spear_Sweep"] else -1.0):
		cd = randf_range(.7, 1.5)
		return
	var r: String = p.hurt(self, false, red)
	match r:
		"parry":
			seq = []
			if kind in ["sh", "spear", "bow"]:
				poise = 0
				stagger(2.1)
			else:
				poise -= 2.0
				if poise <= 0:
					poise = 0
					stagger(1.9 if not boss else 1.6)
				else:
					acting = .5
					rec = 0
					h.trail_on = false
					h.play("Hit_Chest", .05, 1.0, true)
			G.game.hud.say("받아쳤다", .5)
		"hit":
			if not boss and randf() < .6: seq = []
	cd = randf_range(.8, 1.9) * (.65 if kind in ["cap", "soma"] else 1.0)
func rock() -> void:
	if dead or stun > 0: return
	var q := preload("res://scripts/proj.gd").new()
	q.kind = "rock"
	var a := eye()
	var b: Vector3 = G.player.global_position + Vector3(0, 1, 0) + G.player.velocity * .25
	var T := clampf(a.distance_to(b) / 15.0, .3, 1.4)
	q.v = (b - a) / T + Vector3(0, 6 * T, 0)
	get_parent().add_child(q)
	q.global_position = a
	Snd.at("swing0", a, -4)

func nav(p: Vector3, sp: float) -> Vector3:
	if ag.target_position.distance_to(p) > .6: ag.target_position = p
	if ag.is_navigation_finished(): return Vector3.ZERO
	var v := ag.get_next_path_position() - global_position
	v.y = 0
	return v.normalized() * sp if v.length() > .05 else Vector3.ZERO
func move(v: Vector3, d: float) -> void:
	var p = G.player
	var pv := flat(global_position - p.global_position)
	if pv.length() < 1.15 and held <= 0 and ai == A.ALERT and p.st != p.S.KILL and absf(global_position.y - p.global_position.y) < 1.2:
		v += (pv.normalized() if pv.length() > .05 else Vector3(1, 0, 0)) * 3.0
	if ai == A.ALERT and Engine.get_physics_frames() % 2 == 0:
		for g in G.guards:
			if g == self or g.dead: continue
			var gv := flat(global_position - g.global_position)
			if gv.length() < 1.3 and gv.length() > .02: v += gv.normalized() * 1.8
	var c := flat(velocity).move_toward(v, d * (26 if rec <= 0 else 160))
	velocity = Vector3(c.x, -1.5 if is_on_floor() else velocity.y - 19 * d, c.z)
	move_and_slide()
	h.rotation.y = face
	var s := Vector2(velocity.x, velocity.z).length()
	step -= d * s
	if step < 0 and s > .5:
		step = 1.5
		if global_position.distance_to(p.global_position) < 30: Snd.at("step%d" % (randi() % 3), global_position, -10 if s > 3 else -15, .1)
func anim(v: float) -> void:
	if acting > 0 or wind >= 0 or rec > .05 or dead: return
	if ai == A.FLEE: h.play("Sprint_Loop", .15, v / 7.0)
	elif ai == A.ALERT:
		if kind == "spear": h.play("Spear_Idle_Loop" if v < .3 else "Walk_Spear" if v < 2.2 else "Jog_Spear", .18, 1.0 if v < .3 else v / (1.7 if v < 2.2 else 4.4))
		elif kind == "bow": h.play("Idle_Loop" if v < .3 else "Walk_Loop" if v < 2.2 else "Jog_Fwd_Loop", .18, 1.0 if v < .3 else v / (1.7 if v < 2.2 else 4.4))
		else: h.play("Sword_Idle" if v < .3 else "Walk_Sword" if v < 2.2 else "Jog_Sword", .18, 1.0 if v < .3 else v / (1.7 if v < 2.2 else 4.4))
	elif v < .25: h.play("Idle_Lantern_Loop" if lamp else ("Spear_Idle_Loop" if kind == "spear" and ai == A.SUS else "Idle_FoldArms_Loop" if fixed and not kind in ["spear", "bow"] else "Idle_Loop"), .3)
	else: h.play("Walk_Lantern" if lamp else "Walk_Loop", .25, clampf(v / 1.7, .5, 1.7))
func _process(_d: float) -> void:
	if lamp and is_instance_valid(lamp):
		lamp.global_position = lamp.global_position.lerp(h.hand_xf().origin + Vector3(sin(face), 0, cos(face)) * .10 + Vector3(0, -.42, 0), .5)
		lamp.rotation = Vector3(0, face, 0)
