class_name Town
extends Node
## 거리의 규칙: 수배, 목격자, 물건과 불, 말, 날씨, 돌발 사건
const NAME := {"steal": "절도", "threat": "협박", "rob": "강도", "punch": "폭행", "fire": "방화", "guard": "대원 습격", "kill": "대원 살해", "trample": "말로 침", "horse": "말 도둑"}
var free := false
var heat := 0.0
var cold := 0.0
var need := 12.0
var spawn_t := 0.0
var wanted_look := "ren"
var props: Array = []
var fires: Array = []
var fuel: Array = []
var horses: Array = []
var fire_mat: ShaderMaterial
var ev_t := 14.0
var ev := ""
var thief = null
var victim = null
var purse_back := 0
var harass: Array = []
var harassed = null
var ronin = null
var rain := 0.0
var rain_to := 0.0
var wet := 0.0
var rfx: GPUParticles3D
var rcol: GPUParticlesCollisionHeightField3D
var rsnd: AudioStreamPlayer
var fsnd: AudioStreamPlayer3D
var thunder := 20.0
var flash := 0.0
var last := {}
var seen_t := 0.0
const HP := [[69.4, 9.0, 0.0], [21.0, 34.0, 1.57], [-96.0, 24.0, -1.57], [124.0, 22.0, -1.57], [-150.0, 4.4, 3.14], [40.0, 80.0, 3.14], [101.0, -46.8, 0.0], [20.8, -52.0, 1.57]]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	fire_mat = ShaderMaterial.new()
	fire_mat.shader = load("res://shaders/fire.gdshader")
	fire_mat.set_shader_parameter("noise", load("res://art/tex/noise.png"))
	rsnd = Snd.loop("rain", -60)
	fsnd = AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = Snd.st("fire").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	fsnd.stream = s
	fsnd.unit_size = 7
	fsnd.max_distance = 60
	add_child(fsnd)
	make_rain()
## 밤을 새로 시작할 때
func reset(v: bool, wx := "") -> void:
	free = v
	heat = 0
	cold = 0
	ev = ""
	ev_t = 10
	thief = null
	victim = null
	harassed = null
	harass = []
	ronin = null
	purse_back = 0
	wanted_look = "ren"
	for a in [props, fires, horses]:
		for q in a: if is_instance_valid(q): q.queue_free()
		a.clear()
	setup_props()
	setup_horses()
	if wx == "": wx = "rain" if randf() < .45 else "clear"
	rain_to = 1.0 if wx == "rain" else 0.0
	rain = rain_to
	wet = maxf(rain, .30 if wx == "damp" or v else .15)
var masters: Array = []
func setup_props() -> void:
	var P: Node3D = G.game.world.get_node("Propn")
	if masters.is_empty():
		for n in P.get_children():
			var k := String(n.name).split("_")[0]
			if k in ["barrel", "crate", "oke", "pot", "sign"]: masters.append([k, n])
			for f in [["hay", 2.0, 26.0], ["stall", 1.6, 22.0], ["yatai", 1.6, 22.0], ["laundry", 1.8, 12.0], ["nobori", .9, 10.0], ["cart", 1.2, 18.0], ["wood", 1.2, 24.0], ["basket", .8, 12.0], ["sake", 1.2, 16.0]]:
				if k == f[0]: fuel.append({"n": n, "p": n.position, "r": f[1], "t": f[2], "on": false})
	for q in fuel: # 탄 것을 되돌린다
		if q.on: char_it(q.n, false)
		q.on = false
	for q in masters:
		var n: Node3D = q[1]
		n.visible = false
		var b := Prop.new()
		var c: Node3D = n.duplicate()
		c.visible = true
		b.setup(q[0], c)
		G.game.box.add_child(b)
		b.add_child(c)
		c.position = Vector3.ZERO
		c.rotation = Vector3.ZERO
		b.global_transform = Transform3D(n.global_transform.basis.orthonormalized(), n.global_position)
		props.append(b)
func setup_horses() -> void:
	for q in HP: add_horse(Vector3(q[0], City.height(q[0], q[1]) + .1, q[1]), q[2])
func add_horse(p: Vector3, y: float) -> Horse:
	var b := Horse.new()
	b.face = y
	b.position = p
	G.game.box.add_child(b)
	b.v.rotation.y = y
	horses.append(b)
	return b
func money(n: int) -> void:
	G.sv.yen += n
	Snd.ui("coin", 0)
	G.game.hud.toast("+%d냥" % n)
func drop_coin(p: Vector3) -> void:
	var n := randi_range(1, 4)
	money(n)

# ───────────── 수배 ─────────────
func hostile(g) -> bool:
	if g == ronin or g.get("fierce"): return true
	if not free: return G.player.look != "sh" or g.boss or g.global_position.distance_to(G.player.global_position) < 2.6 or G.player.h.drawn
	return heat > 0 and G.player.look == wanted_look
func crime(kind: String, p: Vector3, lv: int) -> void:
	var now := Time.get_ticks_msec()
	var saw := false
	for g in G.guards:
		if g.dead or g.gone or g.held > 0 or g.global_position.distance_to(p) > 26: continue
		if G.see(g.eye(), G.player.global_position + Vector3(0, 1.3, 0)):
			saw = true
			if free: g.fierce_to(12)
			if not g.alert(): g.raise(true)
			break
	if saw:
		heat_up(lv, kind)
		return
	if last.get(kind, -99999) > now - 2500: return
	last[kind] = now
	var L: Array = G.folk.filter(func(n): return is_instance_valid(n) and not n.scripted and n.m in [n.M.NORMAL, n.M.GAWK, n.M.FLEE] and n.global_position.distance_to(p) < 22 and G.see(n.center() + Vector3(0, .3, 0), p + Vector3(0, 1.2, 0)))
	if L.is_empty():
		if free and lv > 0: G.game.hud.toast("본 사람이 없다")
		return
	L.shuffle()
	var told := false
	for n in L:
		if not told and not n.brave and (lv >= 2 or randf() < .7):
			told = true
			n.report(lv)
			if free: G.game.hud.toast("목격자가 신고하러 달린다")
		elif lv >= 2 or randf() < .5: n.scare(p)
		else:
			n.gawk = p
			n.to(n.M.GAWK, randf_range(3, 6))
func reported(lv: int, g) -> void:
	g.suspect(G.player.global_position, 20)
	if free:
		heat_up(lv, "")
		if g.global_position.distance_to(G.player.global_position) < 30: g.raise(true)
	else: g.met = .9
func heat_up(lv: int, kind: String) -> void:
	if not free: return
	var was := int(ceil(heat))
	heat = minf(5, maxf(heat + lv * .32, lv))
	cold = 0
	wanted_look = G.player.look
	if int(ceil(heat)) > was:
		Snd.ui("gong", -4)
		G.game.hud.say("수배" + ("  " + NAME[kind] if NAME.has(kind) else ""), 1.6)
		G.game.hud.heat_fx = 1.0
		spawn_t = minf(spawn_t, 2.5)
func clear_heat(why: String) -> void:
	heat = 0
	cold = 0
	G.game.hud.say(why, 1.8)
	Snd.koto(7, -2)
	for g in G.guards:
		if not g.dead and g.alert() and not g.boss: g.lost = 99
		g.fierce = false
func on_look() -> void:
	if not free or heat <= 0: return
	if G.guards.any(func(g): return not g.dead and g.seen and g.alert()): return
	if G.player.look != wanted_look: clear_heat("옷을 바꿔 수배를 벗었다")
func heat_tick(d: float) -> void:
	if heat <= 0: return
	G.game.M["lv"] = clampi(int(heat) - 1, 0, 3)
	var eyes := G.guards.any(func(g): return not g.dead and g.alert() and g.seen)
	need = 9.0 + 4.0 * heat
	if eyes: cold = 0
	else: cold += d * (1.6 if G.player.hidden else 1.0)
	if cold > need:
		clear_heat("수배가 풀렸다")
		return
	spawn_t -= d
	var lvl := int(ceil(heat))
	var alive := G.guards.filter(func(g): return not g.dead and not g.gone and (g.alert() or g.ai == g.A.SUS)).size()
	if spawn_t < 0 and G.guards.size() < 24 and alive < [0, 2, 4, 6, 8, 10][lvl]:
		spawn_t = [9, 9, 8, 7, 6, 5][lvl]
		var o: Array = G.game.WAY.filter(func(q): return q.distance_to(G.player.global_position) > 26 and q.distance_to(G.player.global_position) < 60 and not on_screen(q))
		if o.is_empty(): return
		var q: Vector3 = o[randi() % o.size()]
		var kinds: Array = [["sh"], ["sh", "sh"], ["sh", "spear"], ["sh", "spear", "cap"], ["RIDER", "RIDER", "sh"], ["RIDER", "RIDER", "brute", "cap"]][lvl]
		for i in kinds.size():
			var rid: bool = kinds[i] == "RIDER"
			var g = G.game.spawn("sh" if rid else kinds[i], q + Vector3(randf_range(-1, 1), 0, i * 1.5), 0, false, i == 0 and not rid)
			if rid:
				var hs := add_horse(q + Vector3(randf_range(-1.5, 1.5), .1, i * 2.4), 0)
				g.ride(hs)
			g.temp = true
			g.suspect(G.player.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 25)
			if rid: g.raise(false)
		Snd.at("whistle", q, 4)
	if lvl >= 3 and randf() < d * .02:
		G.game.roof_archers(1)
func on_screen(p: Vector3) -> bool:
	var c := get_viewport().get_camera_3d()
	return c and not c.is_position_behind(p) and c.unproject_position(p).x > 0 and c.unproject_position(p).x < get_viewport().get_visible_rect().size.x and G.see(c.global_position, p + Vector3(0, 1.4, 0))

# ───────────── 불 ─────────────
func ignite(p: Vector3, size := 1.0, mine := false) -> void:
	var r := G.ray(p + Vector3(0, .6, 0), p - Vector3(0, 6, 0))
	var q: Vector3 = r.position if r else p
	for f in fires: if is_instance_valid(f) and f.global_position.distance_to(q) < .9: return
	if fires.size() >= 14: return
	var f := Fire.new()
	f.size = size
	f.life = 9.0
	G.game.box.add_child(f)
	f.global_position = q
	fires.append(f)
	FX.scorch(G.game.box, q, 2.4 * size)
	if mine: crime("fire", q, 2)
	for n in G.folk:
		if is_instance_valid(n) and n.global_position.distance_to(q) < 15 and n.m == n.M.NORMAL:
			if randf() < .35: n.say("fire", 3)
			n.scare(q, 7)
	G.noise(q, 24)
	catch_near(q, 1.7)
func catch_near(p: Vector3, R: float) -> bool:
	for q in fuel:
		if q.on or Vector2(q.p.x - p.x, q.p.z - p.z).length() > R + q.r * .6 or absf(q.p.y - p.y) > 3: continue
		q.on = true
		var f := Fire.new()
		f.size = clampf(q.r, .8, 1.7)
		f.life = q.t
		f.target = q
		G.game.box.add_child(f)
		f.global_position = q.p + Vector3(0, .15, 0)
		fires.append(f)
		get_tree().create_timer(4.0, false).timeout.connect(func(): char_it(q.n, true))
		return true
	return false
func spread(f) -> void:
	if fires.size() < 14 and randf() < .10 * (1.0 - rain * .75): catch_near(f.global_position, 2.7 * f.size)
	for b in props.duplicate():
		if is_instance_valid(b) and not b.held and b.center().distance_to(f.global_position) < 1.5 * f.size and randf() < .2:
			b.gone = true
			FX.debris(G.game.box, b.center(), Vector3(0, 2, 0), 5, "dark")
			props.erase(b)
			b.queue_free()
func char_it(n: Node3D, v: bool) -> void:
	if not is_instance_valid(n): return
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = load("res://mat/charred.tres") if v else null

# ───────────── 날씨 ─────────────
func make_rain() -> void:
	rfx = GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(15, 1, 15)
	m.direction = Vector3(.10, -1, .04)
	m.spread = 1.5
	m.initial_velocity_min = 17
	m.initial_velocity_max = 21
	m.gravity = Vector3(0, -6, 0)
	m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rfx.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(.011, .50)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = Color(.70, .80, 1.0, .30)
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.disable_receive_shadows = true
	s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	s.distance_fade_min_distance = .8
	s.distance_fade_max_distance = 5.0
	q.material = s
	rfx.draw_pass_1 = q
	rfx.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	rfx.amount = 5200
	rfx.lifetime = .85
	rfx.preprocess = .85
	rfx.visibility_aabb = AABB(Vector3(-18, -22, -18), Vector3(36, 26, 36))
	rfx.emitting = false
	rfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rfx)
	rcol = GPUParticlesCollisionHeightField3D.new()
	rcol.size = Vector3(44, 40, 44)
	rcol.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	rcol.follow_camera_enabled = true
	add_child(rcol)
	rcol.visible = false
func sky_tick(d: float) -> void:
	rain = move_toward(rain, rain_to, d * .06)
	wet = move_toward(wet, 1.0 if rain > .3 else .28, d * (.12 if rain > .3 else .012))
	RenderingServer.global_shader_parameter_set("wet", wet)
	RenderingServer.global_shader_parameter_set("rain", rain)
	var on := rain > .05
	rfx.emitting = on
	rcol.visible = on
	rfx.amount_ratio = clampf(rain, .05, 1) * [.45, .8, 1.0][G.sv.q]
	rsnd.volume_db = lerpf(rsnd.volume_db, -11.0 if on and G.game.state != "title" else -60.0, minf(1, d * 1.5))
	var c := get_viewport().get_camera_3d()
	if c: rfx.global_position = c.global_position + Vector3(0, 11, 0) - c.global_basis.z * 5
	var e: Environment = G.game.env.env
	e.volumetric_fog_density = lerpf(.010, .017, rain)
	flash = maxf(0, flash - d * 3.2)
	if on:
		thunder -= d
		if thunder < 0:
			thunder = randf_range(22, 48)
			flash = 1.0
			get_tree().create_timer(randf_range(.6, 2.2), false).timeout.connect(func(): Snd.ui("thunder", -4))
	G.game.env.moon.light_energy = (.95 if G.game.end_kind == "" else 1.5) * (1.0 - .35 * rain) + flash * 5.0
func fire_snd() -> void:
	var b = null
	var bd := 60.0
	for f in fires:
		if is_instance_valid(f) and f.global_position.distance_to(G.player.global_position) < bd:
			bd = f.global_position.distance_to(G.player.global_position)
			b = f
	if b:
		fsnd.global_position = b.global_position
		if not fsnd.playing: fsnd.play()
	elif fsnd.playing: fsnd.stop()

# ───────────── 돌발 ─────────────
func tick(d: float) -> void:
	heat_tick(d)
	fire_snd()
	if not free: return
	ev_tick(d)
	ev_t -= d
	if ev_t < 0 and heat < 1.5 and not G.game.chase:
		ev_t = randf_range(20, 34)
		start_event("")
func spot(a := 16.0, b := 34.0):
	var p: Vector3 = G.player.global_position
	var o: Array = G.game.WAY.filter(func(q): return q.distance_to(p) > a and q.distance_to(p) < b + 14 and absf(q.y - p.y) < 6)
	o.sort_custom(func(x, y): return x.distance_to(p) < y.distance_to(p))
	return o[randi() % mini(3, o.size())] if o.size() else null
func person(p: Vector3, role: String, model: String, y := 0.0):
	var n = preload("res://scripts/npc.gd").new()
	n.role = role
	n.model = model
	n.pose = "Idle_Loop" if role != "walk" else "Walk_Formal_Loop"
	n.position = p
	n.rotation.y = y
	n.temp = true
	G.game.folk.add_child(n)
	G.game.talk_to(n)
	return n
func start_event(k: String) -> void:
	var q = spot()
	if q == null: return
	if k == "": k = ["thief", "thief", "brawl", "brawl", "harass", "harass", "ronin", "runaway", "fire", "drunk"][randi() % 10]
	if k == ev: k = "drunk"
	ev = k
	match k:
		"thief":
			if is_instance_valid(thief) and thief: return
			victim = person(q, "talk", "haru")
			victim.vic = "victim"
			thief = person(q + Vector3(1.4, 0, .6), "thief", "man")
			thief.brave = false
			thief.make_ag()
			thief.to(thief.M.THIEF)
			thief.away(G.player.global_position)
			thief.purse = 14
			G.game.hud.bark(victim, "도둑이야! 저놈 잡아 주세요!", 5)
			Snd.at("yell", q, 4)
			G.game.hud.mark(thief, "소매치기", 18)
		"brawl":
			var a = person(q, "talk", "man")
			var b = person(q + Vector3(1.2, 0, 0), "talk", "man")
			for x in [[a, b], [b, a]]:
				x[0].foe = x[1]
				x[0].hp = 5
				x[0].make_ag()
				x[0].to(x[0].M.FIGHT, 30)
			G.game.hud.bark(a, "술값은 네가 낸다며!", 4)
			for n in G.folk:
				if n != a and n != b and n.global_position.distance_to(q) < 14 and n.m == n.M.NORMAL:
					n.gawk = q
					n.to(n.M.GAWK, 14)
		"harass":
			harassed = person(q, "thanks", "haru" if randf() < .5 else "man")
			harassed.cower_only = true
			harassed.to(harassed.M.COWER, 60)
			harass = []
			for i in 2:
				var g = G.game.spawn("sh", q + Vector3(cos(i * 2.2), 0, sin(i * 2.2)) * 1.7, -i * 2.2 - PI / 2, true, i == 0)
				g.temp = true
				harass.append(g)
			G.game.hud.bark(harass[0], "통금에 나다닌 벌이다. 있는 대로 내놔.", 6)
			G.game.hud.mark(harassed, "곤경에 처한 사람", 25)
		"ronin":
			if ronin and is_instance_valid(ronin): return
			ronin = G.game.spawn("cap", q, 0, true, false)
			ronin.temp = true
			ronin.calm = true
			G.game.hud.bark(ronin, "거기 칼 찬 놈. 한 수 겨루지.", 6)
			G.game.hud.mark(ronin, "떠돌이 검객", 25)
			var r = ronin
			G.game.add_inter(r, 2.6, func(): return "승부를 받는다  (이기면 15냥)" if is_instance_valid(r) and not r.dead and r.calm else "", func(): duel(r), 2)
		"runaway":
			var b := add_horse(q, randf() * TAU)
			b.tied = false
			b.runaway = true
			Snd.at("neigh", q, 5)
			G.game.hud.mark(b, "고삐 풀린 말", 22)
		"fire":
			var L := fuel.filter(func(f): return not f.on and f.p.distance_to(G.player.global_position) > 14 and f.p.distance_to(G.player.global_position) < 45)
			if L.size():
				ignite(L[randi() % L.size()].p)
				Snd.at("bell", q + Vector3(0, 8, 0), 4)
		"drunk":
			var n = person(q, "drunk", "man")
			n.make_ag()
			n.brave = false
			n.to(n.M.DRUNK)
			n.purse = randi_range(8, 16)
func duel(r) -> void:
	if not is_instance_valid(r) or r.dead: return
	r.calm = false
	G.game.iai([r])
func thief_down() -> void:
	thief = null
	purse_back = 14
	money(14)
	G.game.hud.hint("지갑을 되찾았다. 주인에게 돌려주거나, 그냥 가져도 된다.", 7)
	if is_instance_valid(victim) and victim: G.game.hud.mark(victim, "지갑 주인", 25)
func return_purse(n) -> void:
	G.sv.yen = maxi(0, G.sv.yen - purse_back)
	purse_back = 0
	n.vic = null
	n.talk = 4
	G.game.hud.bark(n, ["정말 돌려주시는 거예요…? 이거라도 받아 주세요.", "요즘 세상에 이런 분이 다 있네. 받아요, 받아."][randi() % 2], 5)
	G.player.shu += 4
	G.player.smk += 1
	G.player.add_ki(40)
	G.game.hud.toast("수리검 +4   연막 +1")
func ev_tick(_d: float) -> void:
	if harassed and is_instance_valid(harassed) and harass.size() and harass.all(func(g): return not is_instance_valid(g) or g.dead or g.stun > 0 or g.global_position.distance_to(harassed.global_position) > 12):
		var n = harassed
		harassed = null
		harass = []
		n.cower_only = false
		n.calm_down()
		n.talk = 4
		n.say("thanks", 4)
		money(10)
	if ronin and is_instance_valid(ronin) and ronin.dead:
		ronin = null
		money(15)
	for g in G.guards.duplicate():
		if is_instance_valid(g) and g.temp and g.global_position.distance_to(G.player.global_position) > 95 and not g.alert():
			G.guards.erase(g)
			g.queue_free()
