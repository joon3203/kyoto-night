extends Node3D
## 밤의 진행: 이야기 장면, 임무, 순찰, 상호작용, 연출
var world: Node3D
var hud
var player
var env: Dictionary
var pet: GPUParticles3D
var beam: MeshInstance3D
var box: Node3D
var folk: Node3D
var town: Town
var tc: Camera3D
var state := "title"
var M: Dictionary = Story.CH[0]
var step := 0
var tl := 0.0
var elt := 0.0
var chase := false
var spots := 0
var kills := 0
var attackers := 0
var boss = null
var warn := 0.0
var reinf := 0.0
var tips: Array = []
var kl := 0
# 시간과 화면
var slow := 0.0
var slv := 1.0
var hs := 0.0
var dark := 0.0
var dk := 0.0
var lastus := 0
var fixed := false
var ft := 0.0
var fn := 0
var auto := true
var ls := 0.0
var ta := 0.0
var link := 0
var linkt := 0.0
# 사건
var wave := -1
var waves: Array = []
var tag: Array = []
var hostage = null
var end_kind := ""
var snowing := false
# 상호작용
var inter: Array = []
var near = null
var npcs: Array = []
var bells: Array = []
var jizos: Array = []
var cats: Array = []
var mems: Array = []
var coins: Array = []
var keg_at: Array = []
var talks: Array = []
var folk_ready := false
var doors: Array = []
var knock := 0.0
# 장면
var press := false
var iai_press := false
var actors := {}
var WAY: Array = []
const Q := ["낮음", "보통", "높음"]

func _ready() -> void:
	get_window().title = "교토의 밤"
	G.game = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	world = load("res://world.scn").instantiate()
	add_child(world)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	env = Look.setup(self)
	box = Node3D.new()
	box.name = "Actors"
	box.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(box)
	folk = Node3D.new()
	folk.name = "Folk"
	folk.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(folk)
	for x in [-24.5, 22.0, 72.0, 122.0]:
		for z in [-125.0, -90.0, -45.0, 0.0, 38.0, 75.0, 115.0]:
			if not (x == 122.0 and z == -45.0): WAY.append(Vector3(x, 0, z))
	for q in [[-98,-90],[-98,-45],[-98,0],[-98,38],[-98,75],[-130,-90],[-157,-90],[-157,-45],[-157,0],[-130,0],[148,75],[168,75],[150,0],[-60,0],[-60,-90]]:
		WAY.append(Vector3(q[0], 1.3 if q[0] == -60 else City.height(q[0], q[1]), q[1]))
	town = Town.new()
	add_child(town)
	player = preload("res://scripts/player.gd").new()
	box.add_child(player)
	player.ctrl = false
	player.global_position = Vector3(72, 0, 34)
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	pet = FX.petals(self)
	pet.process_mode = Node.PROCESS_MODE_PAUSABLE
	make_beam()
	tc = Camera3D.new()
	tc.fov = 50
	tc.far = 1600
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = false
	at.dof_blur_amount = .035
	tc.attributes = at
	add_child(tc)
	gather()
	quality(G.sv.q)
	title()

func make_beam() -> void:
	beam = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = .9
	cy.bottom_radius = .9
	cy.height = 46
	cy.cap_top = false
	cy.cap_bottom = false
	beam.mesh = cy
	var sh := Shader.new()
	sh.code = "shader_type spatial;render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;void fragment(){float e=pow(abs(dot(NORMAL,VIEW)),2.0);ALBEDO=vec3(1.0,.55,.2);ALPHA=e*.05*smoothstep(0.0,.7,UV.y);}"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	beam.material_override = sm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	beam.visible = false

# ───────────────────────── 거리의 물건과 사람 ─────────────────────────
func gather() -> void:
	for m in world.get_node("Marks").get_children():
		var p: Vector3 = m.position
		match m.get_meta("k"):
			"beam": G.beams.append({"a": m.get_meta("a"), "b": m.get_meta("b")})
			"rope": G.ropes.append({"a": m.get_meta("a"), "b": m.get_meta("b")})
			"hide":
				G.hides.append(p)
				if m.get_meta("kind") == "hay": G.hays.append(p)
			"bell": bells.append(p)
			"jizo": jizos.append(p)
			"cat": cats.append([p, m.rotation.y])
			"keg": keg_at.append(p)
			"npc", "keeper": npcs.append(m)
	for h in world.get_node("Houses").get_children():
		if String(h.name).begins_with("machiya"): doors.append(h.global_transform * Vector3(0, 0, .8))
	for p in bells: add_inter(p, 1.9, "종을 친다", ring.bind(p), 2.4)
	for p in jizos: add_inter(p, 1.5, "지장보살에게 빈다", pray.bind(p))
	for p in G.hides: add_inter(p, 2.3 if p in G.hays else 1.6, hide_text.bind(p), hide_in.bind(p))
	for i in cats.size():
		var c: Node3D = load("res://art/bld/cat.glb").instantiate()
		folk.add_child(c)
		c.position = cats[i][0]
		c.rotation.y = cats[i][1]
		var col: Color = [Color(.9, .85, .78), Color(.12, .12, .13), Color(.65, .40, .20), Color(.45, .44, .43)][i % 4]
		var mi: MeshInstance3D = c if c is MeshInstance3D else c.find_children("*", "MeshInstance3D", true, false)[0]
		for s in mi.mesh.get_surface_count():
			var q := StandardMaterial3D.new()
			var gold: bool = mi.mesh.surface_get_material(s).resource_name == "gold"
			q.albedo_color = Color(.8, .7, .2) if gold else col
			q.roughness = .3 if gold else .9
			if gold:
				q.emission_enabled = true
				q.emission = Color(.7, .6, .15)
			mi.set_surface_override_material(s, q)
		add_inter(cats[i][0], 1.4, "고양이를 쓰다듬는다", pet_cat.bind(i, c))
	for m in world.find_children("STEAM*", "", true, false): FX.steam(world, m.global_position)
	place_memories()
func add_inter(p, r: float, txt, fnc: Callable, dy := 1.6) -> Dictionary:
	var d := {"p": p, "r": r, "t": txt, "f": fnc, "dy": dy}
	inter.append(d)
	return d
func fill_folk() -> void:
	if folk_ready: return
	folk_ready = true
	for m in npcs:
		var n := preload("res://scripts/npc.gd").new()
		var kp: bool = m.get_meta("k") == "keeper"
		var shop: String = m.get_meta("shop") if kp else ""
		if shop == "lamp": continue
		n.role = "keeper" if kp else m.get_meta("role")
		n.pose = ("Idle_FoldArms_Loop" if shop == "soba" else "Seiza_Loop") if kp else m.get_meta("pose")
		n.model = "haru" if (n.role in ["walk", "talk", "rest"] and randf() < .5) or shop == "cloth" else "man"
		n.position = m.position
		n.rotation.y = m.rotation.y
		folk.add_child(n)
		if n.role == "rest": n.global_position.y -= .02
		talks.append(n)
		if kp or n.role in ["soba", "vendor"]:
			var k: String = shop if kp else ("soba" if n.role == "soba" else "shu")
			add_inter(n, 3.6 if kp else 2.2, trade_text.bind(k), trade.bind(k, n), 2.0)
		else: talk_to(n)
func talk_to(n) -> void: add_inter(n, 1.9, n.prompt, n.use)
func top_at(x: float, z: float) -> Vector3:
	var r := G.ray(Vector3(x, 60, z), Vector3(x, -6, z))
	return r.position if r else Vector3(x, City.height(x, z), z)
func place_memories() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var P := [Vector2(46, 24), Vector2(46, -24), Vector2(82, 40), Vector2(176, 0), Vector2(196, 90.6), Vector2(-131, -48), Vector2(-60, 3.2), Vector2(-86.5, 58), Vector2(22, 118), Vector2(-136.4, 113.6)]
	for i in P.size():
		var q := top_at(P[i].x, P[i].y)
		if i == 0: q = Vector3(46, 0, 24)
		if i == 1: q = Vector3(47.3, 11.57, -22.8)
		if i == 4: q = Vector3(196, 24.6, 88.42)
		if i == 8: q = top_at(12.0, 128.0)
		var l := preload("res://scripts/lamp.gd").new()
		l.kind = "memory"
		l.start_on = i in saved("mem")
		add_child(l)
		l.global_position = q + Vector3(0, .30, 0)
		var m: Node3D = load("res://art/bld/tsuri.glb").instantiate()
		l.add_child(m)
		l.mesh = m
		l.set_on(i in saved("mem"))
		mems.append(l)
		add_inter(q, 1.7, mem_text.bind(i), light_memory.bind(i))
func saved(k: String) -> Array:
	return (G.sv[k] as Array).map(func(v): return int(v))
func mem_text(i: int) -> String: return "" if i in saved("mem") else "기억의 등불을 켠다"
func light_memory(i: int) -> void:
	if i in saved("mem"): return
	G.sv.mem.append(i)
	G.save()
	mems[i].set_on(true)
	Snd.ui("light", 2)
	Snd.koto(7, -4)
	FX.burst(self, mems[i].global_position, Color(2.4, 1.4, .5), 24, 2.0, .04, 1.2, -1)
	hud.memory(Story.MEM[i][0], Story.MEM[i][1], G.sv.mem.size())
	player.add_ki(25)
	if G.sv.mem.size() == 10: hud.hint("기억의 등불이 모두 켜졌다. 셋이 함께이던 밤들이, 교토 위에 별처럼 떠 있다.", 9)
func hide_text(p: Vector3) -> String:
	if player.carry: return "시신을 숨긴다"
	return "" if chase and G.guards.any(func(g): return not g.dead and g.seen) else "숨는다"
func hide_in(p: Vector3) -> void:
	if player.carry: player.drop_body()
	elif player.st == player.S.MOVE: player.enter_hide(p)
func ring(p: Vector3) -> void:
	Snd.at("bell", p + Vector3(0, 1.5, 0), 12)
	hud.say("종소리에 순찰이 몰려온다", 1.8)
	for g in G.guards:
		if not g.dead and not g.fixed and g.global_position.distance_to(p) < 75: g.suspect(Vector3(p.x, 0, p.z) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 16)
var prayed := {}
func pray(p: Vector3) -> void:
	player.go(player.S.THROW, 1.9)
	player.face = atan2(p.x - player.global_position.x, p.z - player.global_position.z)
	player.h.play("Pray", .15, 1.3, true)
	Snd.koto(4, -6)
	if prayed.has(p): return
	prayed[p] = true
	player.hp = mini(player.mhp, player.hp + 1)
	player.add_ki(15)
	hud.say("마음이 가라앉는다", 1.4)
func pet_cat(i: int, c: Node3D) -> void:
	player.go(player.S.THROW, 1.7)
	player.face = atan2(c.global_position.x - player.global_position.x, c.global_position.z - player.global_position.z)
	player.h.play("Fixing_Kneeling", .2, 1.0, true)
	Snd.at("meow", c.global_position, 0)
	Snd.at("purr", c.global_position, 3)
	if not i in saved("cats"):
		G.sv.cats.append(i)
		G.save()
	hud.say("골골골  (고양이 %d/%d)" % [G.sv.cats.size(), cats.size()], 1.6)
	player.hp = mini(player.mhp, player.hp + 1)
const GOODS := {"soba": ["소바를 먹는다 (체력 회복)", 5], "sake": ["연막 두 개를 산다", 8], "cloth": ["어둠빛 옷감을 두른다 (4분간 덜 보인다)", 10], "shu": ["수리검 네 개를 산다", 6]}
var robbed_at := {}
func trade_text(k: String) -> String:
	if player.h.drawn and not chase: return "돈을 내놓으라고 위협한다"
	return "%s  %d냥" % GOODS[k]
func trade(k: String, n) -> void:
	if player.h.drawn:
		if robbed_at.has(n):
			hud.bark(n, "아까 다 가져갔잖아요…!", 2.5)
			return
		robbed_at[n] = true
		n.say("beg", 3)
		n.acting = 5
		n.h.play("Hands_Up_Loop", .15)
		town.money(randi_range(18, 32))
		town.crime("rob", player.global_position, 2)
		return
	if G.sv.yen < GOODS[k][1]:
		hud.bark(n, "냥이 모자란데.", 2.5)
		return
	if k == "soba" and player.hp >= player.mhp:
		hud.bark(n, "배부른 얼굴인데? 이따 와.", 2.5)
		return
	G.sv.yen -= GOODS[k][1]
	G.save()
	Snd.ui("coin", 0)
	match k:
		"soba":
			player.hp = player.mhp
			player.go(player.S.THROW, 1.2)
			player.h.play("Consume", .15, 1.2, true)
			hud.bark(n, "뜨끈하지? 사람은 배로 버티는 거야.", 3)
		"sake": player.smk += 2
		"cloth": player.cloak = 240
		"shu": player.shu += 4
func scatter_coins() -> void:
	for c in coins:
		if is_instance_valid(c.n): c.n.queue_free()
	coins.clear()
	inter = inter.filter(func(d): return not d.has("coin"))
	for i in 26:
		var x := randf_range(-160, 205)
		var z := randf_range(-125, 125)
		if x > -92 and x < -28: continue
		var q := top_at(x, z)
		if q.y > 16: continue
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = .09
		c.bottom_radius = .09
		c.height = .05
		n.mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(.9, .7, .25)
		m.metallic = 1
		m.roughness = .3
		m.emission_enabled = true
		m.emission = Color(.8, .5, .12)
		m.emission_energy_multiplier = 1.4
		n.material_override = m
		box.add_child(n)
		n.global_position = q + Vector3(0, .12, 0)
		coins.append({"n": n, "p": n.global_position})

# ───────────────────────── 화면 설정 ─────────────────────────
func title() -> void:
	state = "title"
	Engine.time_scale = 1
	hud.fade = 1.0
	hud.bars = 0
	hud.dlg = {}
	player.visible = false
	Look.dawn(env, 0)
	Snd.scene("theme")
	Snd.hot = false
	tc.current = true
	tc.fov = 50
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	var b := [["밤으로 나선다" if G.sv.m == 0 else "이어서 나선다", func(): brief(G.sv.m)]]
	b.append(["밤거리", stroll])
	if G.sv.m > 0:
		b.append(["처음부터", func():
			G.sv.m = 0
			G.sv.up = {}
			G.sv.yen = 0
			G.save()
			brief(0)])
	b.append(["화질: " + Q[G.sv.q], func():
		auto = false
		quality((G.sv.q + 1) % 3)
		G.save()
		title()])
	b.append(["나가기", func(): get_tree().quit()])
	hud.show_panel("교토의 밤", "이야기를 따라가거나, 밤거리에 풀려나 아무 일이나 벌이거나.", b, [], true)
func quality(q: int) -> void:
	ft = 0
	fn = 0
	G.sv.q = q
	var v := get_viewport()
	var mt := RenderingServer.get_current_rendering_driver_name() == "metal"
	var e: Environment = env.env
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if mt else Viewport.SCALING_3D_MODE_FSR2
	v.scaling_3d_scale = [.5, .60, .78][q]
	if DisplayServer.get_name() == "headless" or "--shot" in OS.get_cmdline_user_args():
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = 1
		v.msaa_3d = Viewport.MSAA_2X
	e.ssil_enabled = q > 1
	e.volumetric_fog_enabled = q > 0
	e.ssr_enabled = q > 0
	env.moon.directional_shadow_max_distance = [55, 80, 110][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
	v.mesh_lod_threshold = [4.0, 2.0, 1.0][q]
func place(k: String) -> Vector3:
	var p: Vector3 = City.PLACES[k][1]
	return Vector3(p.x, City.height(p.x, p.z) + .05, p.z)
func goal() -> Vector3:
	if M.is_empty() or M.get("free", false): return Vector3.INF
	if end_kind != "": return Vector3(74.0, 0, 30)
	return place(M.steps[step][0])

# ───────────────────────── 이야기 장면 ─────────────────────────
const WHO := {"h": ["haru", Color.WHITE, Color.WHITE], "s": ["soma", Color.WHITE, Color.WHITE], "t": ["man", Color(.10, .11, .15), Color(.3, .06, .05)], "g": ["man", Color(.30, .28, .25), Color(.15, .14, .13)]}
const SET := {
	"shop": {"r": [76.55, .19, 30.1, PI / 2], "h": [79.45, .57, 31.1, -PI / 2, "Seiza_Work_Loop"]},
	"tosa": {"r": [-131, 0, -33.6, PI], "t": [-131, 0, -36.0, 0, "Idle_FoldArms_Loop"]},
	"tower": {"r": [184.6, 9, 90.6, PI / 2], "g": [186.4, 9, 90.6, -PI / 2, "Seiza_Loop"]},
	"shrine": {"r": [158, 2.4, 0, -PI / 2]},
	"ikeda": {"r": [-128, 0, -88.4, 0], "t": [-128, 0, -86.3, PI, "Idle_Talking_Loop"], "s": [-124.2, 0, -90.2, -1.9, "Sword_Idle"]},
	"south": {"r": [22, 0, 112, 0]},
	"mibu": {"r": [97, 0, -68.6, PI]},
	"dojo": {"r": [-138, 0, 114.7, PI]},
	"shrine2": {"r": [160, 2.4, 0, PI / 2], "s": [165.4, 2.4, 0, -PI / 2, "Idle_FoldArms_Loop"]},
	"shopend": {"r": [73.6, 0, 30.2, PI / 2], "h": [75.4, 0, 29.6, -PI / 2, "Idle_Loop"], "s": [73.5, 0, 28.6, PI / 2, "Idle_Loop"]}}
func scene(id: String) -> void:
	var S: Dictionary = Story.SC[id]
	state = "scene"
	Snd.hot = false
	hud.close()
	hud.bars = 1.0
	hud.fade = 1.0
	player.cine = {}
	player.velocity = Vector3.ZERO
	if player.st == player.S.HIDE: player.leave_hide()
	player.carry = null
	if player.item: player.put_item()
	if player.st == player.S.RIDE: player.dismount()
	player.undress()
	player.go(player.S.LOCK)
	player.ctrl = false
	player.crouch = false
	player.visible = true
	player.h.trail_on = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if S.has("mu"): Snd.scene(S.mu)
	else: Snd.scene("")
	for g in G.guards:
		if g != boss or id == "5b": g.queue_free()
	G.guards = G.guards.filter(func(g): return is_instance_valid(g) and not g.is_queued_for_deletion())
	var who := {}
	for l in S.l: who[l[0]] = true
	actors = {"r": player.h}
	if SET.has(S.at):
		var st: Dictionary = SET[S.at]
		player.global_position = Vector3(st.r[0], st.r[1] if st.r[1] > 0 else City.height(st.r[0], st.r[2]), st.r[2])
		player.face = st.r[3]
		for k in st:
			if k == "r" or not (who.has(k) or (id == "6s" and k == "s")): continue
			if k == "t" and id == "3c": continue
			var n := preload("res://scripts/npc.gd").new()
			n.scripted = true
			n.model = WHO[k][0]
			n.pose = st[k][4]
			box.add_child(n)
			n.global_position = Vector3(st[k][0], st[k][1] if st[k][1] > 0 else City.height(st[k][0], st[k][2]), st[k][2])
			n.face = st[k][3]
			n.h.rotation.y = st[k][3]
			if k in ["t", "g"]: n.h.tint(WHO[k][1], WHO[k][2])
			if k == "s": n.h.sword(st[k][4] == "Sword_Idle")
			n.set_meta("actor", true)
			actors[k] = n.h
	elif S.at == "duelend" and boss and is_instance_valid(boss):
		actors["s"] = boss.h
		var f := Vector3(sin(boss.face), 0, cos(boss.face))
		player.global_position = boss.global_position + f * 2.0
		player.global_position.y = boss.global_position.y
		player.face = boss.face + PI
	player.h.rotation = Vector3(0, player.face, 0)
	player.h.sword(false)
	player.h.play("Idle_Loop", .2)
	for i in player.scarf.size(): player.scarf[i] = player.global_position + Vector3(0, 1.4, 0)
	shop_dark(S.get("dark", false) or (G.sv.m == 4 and end_kind == "" and id != "3d"))
	tc.current = true
	(tc.attributes as CameraAttributesPractical).dof_blur_far_enabled = true
	(tc.attributes as CameraAttributesPractical).dof_blur_far_distance = 5.0
	(tc.attributes as CameraAttributesPractical).dof_blur_far_transition = 9.0
	for n in folk.get_children(): n.visible = n.global_position.distance_to(player.global_position) > 9
	lsp = ""
	await real(.35)
	var i := 0
	var fast := "--fast" in OS.get_cmdline_user_args()
	for l in S.l:
		if l[0] == "@douse":
			for q in get_tree().get_nodes_in_group("lamp"):
				if q.on and q.global_position.distance_to(player.global_position) < 9: q.set_on(false)
			Snd.ui("douse", 0)
			await real(1.1 if not fast else .05)
			continue
		if l[0] == "@letter":
			hud.dlg = {}
			hud.letter = l[1]
			hud.lett = 0
			Snd.koto(3, -8)
			await wait_press(1.0)
			hud.letter = ""
			continue
		frame_shot(l[0], i)
		i += 1
		for k in actors:
			if k == l[0] and k != "r" and not actors[k].cur in ["Kneel_Wounded_Loop", "Seiza_Work_Loop", "Seiza_Loop"]: actors[k].play("Idle_Talking_Loop", .35)
			elif actors[k].cur == "Idle_Talking_Loop": actors[k].play("Idle_Loop", .4)
		hud.dlg = {"w": Story.NAME[l[0]], "t": l[1], "k": 0.0}
		await wait_press(.12)
	hud.dlg = {}
	(tc.attributes as CameraAttributesPractical).dof_blur_far_enabled = false
	hud.fade = 1.0
	hud.bars = 0
	for n in folk.get_children(): n.visible = true
	for c in box.get_children():
		if c.has_meta("actor"): c.queue_free()
	actors = {}
	player.go(player.S.MOVE)
	player.cam.current = true
	player.yaw = player.face + PI
	player.pitch = -.1
	Snd.scene("")
func real(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func wait_press(mn: float) -> void:
	if "--fast" in OS.get_cmdline_user_args():
		await real(.02)
		return
	await real(mn)
	press = false
	while true:
		await get_tree().process_frame
		if press:
			press = false
			if hud.letter == "" and hud.dlg and int(hud.dlg.k) < (hud.dlg.t as String).length(): hud.dlg.k = 999.0
			else: break
	Snd.ui("type", 0)
## 말하는 이에 맞춰 카메라를 놓는다
func frame_shot(w: String, i: int) -> void:
	if w != "n" and actors.has(w):
		var o := lsp if lsp != w and actors.has(lsp) else ("r" if w != "r" else "")
		if o == "":
			for k in actors: if k != w: o = k
		if o != "": look_each(w, o)
		lsp = w
		look_o = o
	var a: Vector3 = (actors.get(w, player.h) as Human).bone_pos("head") + Vector3(0, .06, 0)
	var other: Human = null
	if w != "n" and look_o != "" and actors.has(look_o): other = actors[look_o]
	(tc.attributes as CameraAttributesPractical).dof_blur_far_distance = 9.0 if w == "n" else 4.0
	var side := 1.0 if w == "r" else -1.0
	if w == "n":
		var b := a
		for k in actors:
			if k != "r": b = actors[k].bone_pos("head")
		var m := (a + b) / 2
		var u := (b - a)
		u.y = 0
		if u.length() < .5: u = Vector3(sin(player.face), 0, cos(player.face))
		u = u.normalized()
		var s := Vector3(u.z, 0, -u.x)
		var sg := -1.0 if i % 2 else 1.0
		var D := 3.4 + a.distance_to(b) * .5
		var from := m + s * D * sg - u * 1.4 + Vector3(0, .25, 0)
		if G.ray(m, from): from = m - s * D * sg - u * 1.4 + Vector3(0, .25, 0)
		if G.ray(m, from):
			var r := G.ray(m, from)
			from = m.lerp(r.position, .85)
		tc.fov = 42
		tc.look_at_from_position(from, m + Vector3(0, -.15, 0))
		return
	var dir := Vector3(sin(player.face), 0, cos(player.face))
	if other: dir = other.bone_pos("head") - a
	dir.y = 0
	dir = dir.normalized()
	var c := a
	var best := 0.0
	for ang in [.50 * side, -.50 * side, .15, .95 * side, -.95 * side, 1.4 * side, -1.4 * side]:
		var D := 1.45 if i % 3 or w == "r" else 1.9
		var q := a + dir.rotated(Vector3.UP, ang) * D + Vector3(0, .02, 0)
		var r := G.ray(a, q)
		var L := D if r.is_empty() else a.distance_to(r.position) * .8
		if L > best + .25:
			best = L
			c = a.lerp(q, L / D)
		if best > 1.4: break
	tc.fov = 36
	tc.look_at_from_position(c, a + Vector3(0, -.10, 0))
var lsp := ""
var look_o := ""
func look_each(w: String, o: String) -> void:
	for q in [[w, o], [o, w]]:
		var h: Human = actors[q[0]]
		if h.cur in ["Kneel_Wounded_Loop", "Seiza_Work_Loop", "Seiza_Loop"]: continue
		var v: Vector3 = actors[q[1]].global_position - h.global_position
		if q[0] == "r": player.face = atan2(v.x, v.z)
		elif h.get_parent().get("face") != null: h.get_parent().face = atan2(v.x, v.z)
		h.rotation.y = atan2(v.x, v.z)
func shop_dark(v: bool) -> void:
	for l in get_tree().get_nodes_in_group("lamp"):
		if l.global_position.distance_to(Vector3(77.5, 2, 30)) < 6.5 and l.kind != "lines" and l.kind != "hand": l.set_on(not v)
	var s = world.get_node("Houses").get_children().filter(func(q): return String(q.name).begins_with("shop_lamp"))
	if s.is_empty(): return
	var mi: MeshInstance3D = s[0] if s[0] is MeshInstance3D else s[0].find_children("*", "MeshInstance3D", true, false)[0]
	for i in mi.mesh.get_surface_count():
		var nm: String = mi.mesh.surface_get_material(i).resource_name
		if nm == "lantern": mi.set_surface_override_material(i, load("res://mat/lantern_off.tres") if v else null)
		if nm == "paper_lit": mi.set_surface_override_material(i, load("res://mat/paper_dark.tres") if v else null)

# ───────────────────────── 밤의 시작과 끝 ─────────────────────────
func brief(n: int) -> void:
	G.sv.m = n
	G.save()
	state = "brief"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var m := G.mission(n)
	if m.has("pre"):
		begin(n)
		return
	hud.show_panel(m.t, m.get("i", "") + ("\n\n제한 시간 %d분 %02d초" % [m.time / 60, int(m.time) % 60] if m.has("time") else ""), [["밤으로 나선다", func(): begin(n)]])
func clean() -> void:
	step = 0
	elt = 0
	chase = false
	spots = 0
	kills = 0
	kl = 0
	boss = null
	reinf = 0
	wave = -1
	waves = []
	tag = []
	hostage = null
	end_kind = ""
	dark = 0
	hs = 0
	slow = 0
	link = 0
	prayed = {}
	Engine.time_scale = 1
	G.smokes.clear()
	for g in G.guards:
		if is_instance_valid(g): g.queue_free()
	G.guards.clear()
	for c in box.get_children():
		if c != player: c.queue_free()
	for k in G.kegs:
		if is_instance_valid(k): k.queue_free()
	G.kegs.clear()
	for v in world.get_node("Propn").get_children():
		if String(v.name).begins_with("keg"): v.visible = true
	for p in keg_at:
		var k := preload("res://scripts/keg.gd").new()
		add_child(k)
		k.global_position = p
		for v in world.get_node("Propn").get_children():
			if String(v.name).begins_with("keg") and v.position.distance_to(p) < .3: k.vis_node = v
		G.kegs.append(k)
	for l in get_tree().get_nodes_in_group("lamp"):
		if world.is_ancestor_of(l):
			l.visible = true
			if l.on != l.start_on: l.set_on(l.start_on)
	shop_dark(false)
	Look.dawn(env, 0)
	set_snow(false)
	folk.visible = true
	fill_folk()
	for n in folk.get_children(): n.queue_free() if n.get("temp") else null
	scatter_coins()
	robbed_at = {}
	inter = inter.filter(func(q): return not q.has("door") and not (not q.p is Vector3 and (not is_instance_valid(q.p) or q.p.is_queued_for_deletion() or q.p.get("temp"))))
	for n in folk.get_children(): n.queue_free() if n.has_meta("extra") else null
	door_at = Vector3.INF
	town.reset(M.get("free", false), M.get("wx", "clear" if not M.get("free", false) else ""))
func begin(n: int) -> void:
	G.sv.m = n
	M = G.mission(n)
	clean()
	hud.close()
	hud.fade = 1.0
	get_tree().paused = false
	tl = M.get("time", 0)
	var p := place(M.from)
	player.visible = true
	player.reset(p, 0)
	hud.chapter(M.get("no", ""), M.t)
	if M.has("snow"): set_snow(true)
	if M.has("pre"): await scene(M.pre)
	player.reset(p, 0)
	var g := goal()
	player.yaw = atan2(-(g.x - p.x), -(g.z - p.z))
	player.face = player.yaw + PI
	player.cam_yaw = player.yaw
	player.cam.current = true
	if n == 4: shop_dark(true)
	populate(p, g)
	start_play()
	if n == 0: tips = ["마우스로 둘러보고 WASD로 움직인다. 꽃잎이 흐르는 쪽이 목적지다.", "Shift를 누른 채 달리면 난간을 넘고, 벽을 오르고, 지붕 사이를 스스로 건너뛴다.", "G로 갈고리를 던진다. 화면 가운데 표시가 뜨는 곳이면 어디든 닿는다.", "C로 웅크리면 소리가 나지 않는다. 달리다 누르면 미끄러진다.", "뒤에서 다가가거나 위에서 뛰어내려 왼쪽 클릭하면 암살한다.", "흰 빛은 오른쪽 클릭으로 받아치고, 붉은 빛은 Ctrl로 굴러 피한다.", "자세가 무너진 적을 베면 처형한다. 기가 차면 V로 월광참."]
	else: tips = []
	if n == 1: tips = ["혼자 있는 무리 앞에서 X를 누르면 일섬 승부를 건다.", "짚더미가 아래에 보이면 높은 곳에서 Space로 뛰어내려라."]
	hud.tt = 0
func start_play() -> void:
	state = "play"
	player.ctrl = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.say(M.t, 2.6)
	Snd.koto(9, -2)
	warn = 0
func stroll() -> void:
	M = {"free": true, "t": "밤거리", "steps": [["shop", "", ""]], "g": 7, "lv": 0}
	clean()
	hud.close()
	hud.fade = 1
	var p := place("hana")
	player.visible = true
	player.reset(p, 0)
	player.cam.current = true
	populate(p, Vector3.INF)
	start_play()
	extra_walkers()
	story_door()
	tips = ["여기선 뭐든 건드려도 된다. 다만 누가 보고 있는지는 살펴라.", "뒤에서 E면 소매치기, 물건 앞에서 E면 들어 올린다. 왼쪽 클릭으로 던진다.", "Z는 발차기. 사람도 물건도 난간 밖으로 날아간다.", "수배되면 쓰러진 사람의 옷을 T로 갈아입어라. 안 보이는 곳에서.", "말은 E로 타고 B로 부른다. 달리다 Space를 누르면 뛰고, C를 누르면 안장에서 몸을 날린다.", "H로 칼을 뽑고 넣는다. 가로등을 들어 던지면 불이 붙는다."]
func extra_walkers() -> void:
	for i in 16:
		var q: Vector3 = WAY[randi() % WAY.size()]
		if absf(q.x + 60) < 32: continue
		var n = town.person(q + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), "walk", "haru" if randf() < .5 else "man")
		n.temp = false
		n.set_meta("extra", true)
		if n.model == "haru" and town.rain_to > 0: n.umbrella()
func story_door() -> void:
	var n: int = G.sv.m
	var m := G.mission(n)
	var d := add_inter(place(m.from), 2.4, "이야기를 잇는다:  " + m.t, func():
		inter = inter.filter(func(q): return not q.has("door"))
		brief(n), 2)
	d["door"] = true
	door_at = place(m.from)
var door_at := Vector3.INF
func set_snow(v: bool) -> void:
	if v == snowing: return
	snowing = v
	pet.queue_free()
	pet = FX.petals(self, v)
	pet.process_mode = Node.PROCESS_MODE_PAUSABLE
func populate(p: Vector3, g: Vector3) -> void:
	var W := WAY.duplicate()
	W.shuffle()
	var k := 0
	for q in W:
		if k >= M.g: break
		if q.distance_to(p) < 42: continue
		group(q, 1 if randf() < .30 else 2 if randf() < .70 else 3)
		k += 1
	if M.get("free", false): return
	var kind: String = M.steps[0][3] if (M.steps[0] as Array).size() > 3 else ""
	if M.lv > 0 and kind == "" and not M.steps[0][0] in ["mibu", "ikeda", "shrine"]: post(g, 2)
	if M.lv > 0: roof_archers(2 + M.lv)
	if M.has("camp"):
		for q in [[97, -46, 0.0, true], [92, -61, 0.0, false], [103, -61, 0.0, true], [84, -58, 1.5, false]]: spawn("spear" if not q[3] else "sh", Vector3(q[0], 0, q[1]), q[2], true, q[3])
		var a = spawn("cap", Vector3(97, 0, -64), 0, true, false)
		a.way = [Vector3(97, 0, -64), Vector3(110, 0, -60), Vector3(97, 0, -53), Vector3(82, 0, -62)]
		var b = spawn("brute", Vector3(110, 0, -54), 0, true, false)
		b.way = [Vector3(112, 0, -52), Vector3(112, 0, -68), Vector3(84, 0, -53)]
	if kind == "hunt":
		var q: Vector3 = g + Vector3(2, 0, 2)
		boss = spawn("cap", q, 0, true, false, true)
		for i in 3: spawn(["sh", "spear", "brute"][i], q + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 3.2, randf() * TAU, true, i == 0)
	if kind == "rescue":
		hostage = preload("res://scripts/npc.gd").new()
		hostage.role = "thanks"
		hostage.model = "haru" if randf() < .5 else "man"
		hostage.pose = "Seiza_Loop"
		hostage.position = g + Vector3(1.0, 0, 0)
		box.add_child(hostage)
		for i in 4:
			tag.append(spawn(["sh", "spear", "sh", "cap"][i], g + Vector3(cos(i * 1.57 + .5), 0, sin(i * 1.57 + .5)) * 3.6, randf() * TAU, true, i == 0))
func spawn(kind: String, p: Vector3, face: float, fixed: bool, lamp: bool, bs := false, y := INF):
	var g := preload("res://scripts/guard.gd").new()
	g.kind = kind
	g.face = face
	g.fixed = fixed
	g.want_lamp = lamp and kind != "bow" and kind != "spear"
	g.boss = bs
	g.position = Vector3(p.x, y if y != INF else (City.height(p.x, p.z) + .1 if absf(p.x + 60) > 30 else 1.4), p.z)
	box.add_child(g)
	G.guards.append(g)
	return g
func pick_kind(i: int) -> String:
	var lv: int = M.lv
	var r := randf()
	if i == 0: return "cap" if r < .04 + .05 * lv else "sh"
	if r < .16 * lv: return "spear"
	if r < .16 * lv + .05 * maxf(0, lv - 1): return "brute"
	return "sh"
func group(q: Vector3, n: int):
	var L = null
	for i in n:
		var g = spawn(pick_kind(i), q + Vector3(randf_range(-1, 1), 0, i * 1.6), randf() * TAU, false, i == 0)
		if i == 0:
			L = g
			g.pick.call_deferred()
		else:
			g.leader = L
			g.idx = i
	return L
func post(p: Vector3, n: int) -> void:
	for i in n:
		var a := i * PI + .6
		spawn("sh", p + Vector3(cos(a), 0, sin(a)) * 6.0, -a + PI / 2, true, i == 0)
func roof_archers(n: int) -> void:
	var o := [[60, 13], [84, -13], [33, 60], [131, 62], [160, 86], [10, -80], [-108, 14], [34, -100], [84, 62], [128, 84], [-108, -100], [12, 13]]
	o.shuffle()
	for q in o.slice(0, n):
		var t := top_at(q[0], q[1])
		if t.y > 3.5 and t.y < 14 and t.distance_to(player.global_position) > 35: spawn("bow", t, randf() * TAU, true, false, false, t.y + .1)

func arrive() -> void:
	var s: Array = M.steps[step]
	var kind: String = s[3] if s.size() > 3 else ""
	if kind in ["wave", "duel", "hunt"]: return
	if kind == "rescue":
		if tag.any(func(g): return is_instance_valid(g) and not g.dead) or chase:
			if warn <= 0:
				warn = 4
				hud.say("지키는 자들부터 쓰러뜨려라", 1.6)
			return
		hud.bark(hostage, Story.LINES.thanks[randi() % 2], 4)
		G.sv.yen += 10
		Snd.ui("coin", 0)
		win()
		return
	if chase and s[2] != "3b" and s[2] != "5b":
		if warn <= 0:
			warn = 3.5
			hud.say("추격자부터 떨쳐내라", 1.6)
		return
	Snd.fanfare()
	if s[2] != "": await scene(s[2])
	if step < M.steps.size() - 1:
		step += 1
		var nk: String = M.steps[step][3] if (M.steps[step] as Array).size() > 3 else ""
		if nk == "wave": start_wave()
		elif nk == "duel": start_duel()
		else:
			for i in M.g: 
				var q: Vector3 = WAY[randi() % WAY.size()]
				if q.distance_to(player.global_position) > 30: group(q, 2)
			var g := goal()
			player.yaw = atan2(-(g.x - player.global_position.x), -(g.z - player.global_position.z))
			start_play()
			hud.say("빠져나가라", 1.6)
		return
	win()
func win() -> void:
	if M.has("post"): await scene(M.post)
	state = "won"
	player.ctrl = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Snd.hot = false
	Snd.scene("theme")
	var rk := "그림자" if spots == 0 and kills == 0 else "소리 없는 칼" if spots == 0 else "바람" if spots < 3 else "수라"
	var n: int = G.sv.m + 1
	var y := 12 + (8 if spots == 0 else 0)
	G.sv.yen += y
	G.save()
	var o := G.UPS.filter(func(q): return G.up(q[0]) < 2)
	o.shuffle()
	var ups := []
	for q in o.slice(0, 3):
		ups.append([q[1], q[2], func():
			G.sv.up[q[0]] = G.up(q[0]) + 1
			brief(n)])
	hud.show_panel(M.t, "이 밤의 이름은 “%s”.\n%d분 %02d초, 들킨 횟수 %d번, 벤 사람 %d명, 도약 %d번. 품삯 %d냥." % [rk, int(elt) / 60, int(elt) % 60, spots, kills, player.stats.leap, y] + ("\n하나를 익혀라." if ups.size() else ""), [] if ups.size() else [["다음 밤", func(): brief(n)]], ups)
func lose(s: String) -> void:
	if state != "play": return
	if town.free:
		var cut := mini(G.sv.yen, 5 + G.sv.yen / 5)
		G.sv.yen -= cut
		G.save()
		s = "눈을 뜨니 강가였다. 주머니에서 %d냥이 사라졌다." % cut
	state = "lost"
	slowmo(.35, 1.0)
	Snd.hot = false
	if s == "": s = ["밀서는 빗물에 젖었다. 등롱 가게의 불은 아침까지 켜져 있었다.", "마지막으로 본 것은 하늘이 아니라, 멀리 켜진 등불 하나였다.", "하루는 세 그릇을 지었고, 세 그릇이 모두 식었다."][randi() % 3]
	await real(2.4)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_panel("쓰러지다", s, [["다시 거리로" if M.get("free", false) else "다시 이 밤으로", func(): stroll() if M.get("free", false) else begin(G.sv.m)], ["처음 화면", title]])

# 이케다야 앞 버티기
func start_wave() -> void:
	waves = [["sh", "sh", "spear"], ["sh", "spear", "sh", "sh"], ["cap", "brute", "sh", "spear", "sh"]]
	wave = -1
	M.erase("time") if not M.is_read_only() else null
	tl = 0
	player.global_position = Vector3(-128, .05, -89)
	player.yaw = -PI / 2
	start_play()
	player.hp = player.mhp
	next_wave()
func next_wave() -> void:
	wave += 1
	if wave >= waves.size():
		wave = -1
		waves = []
		await real(1.0)
		await scene("3c")
		win()
		return
	hud.say(["막아라", "두 번째 무리", "마지막 무리"][wave], 1.6)
	Snd.ui("gong", 0)
	player.hp = mini(player.mhp, player.hp + 2)
	for i in waves[wave].size():
		var s := 1.0 if i % 2 else -1.0
		var g = spawn(waves[wave][i], Vector3(-128 + s * (13 + i * 1.2), 0, -90 + (i % 3) * 1.6 - 1.6), -s * PI / 2, false, false)
		g.raise.call_deferred(false)
func start_duel() -> void:
	player.global_position = Vector3(160, 2.45, 0)
	player.yaw = -PI / 2
	player.face = PI / 2
	player.hp = player.mhp
	boss = spawn("soma", Vector3(165.4, 2.4, 0), -PI / 2, true, false, true)
	start_play()
	hud.say("소마", 2.0)
	Snd.scene("duel")
	Snd.ui("gong", 0)
	boss.raise.call_deferred(false)
func boss_phase(b) -> void:
	petal_burst(b.global_position)
	Snd.ui("gong", -3)
	if b.kind == "soma":
		var t: String = ["하루는… 웃나?", "그 발놀림, 지붕에서 배웠나.", "많이 늘었구나."][clampi(b.hpb - 1, 0, 2)]
		hud.bark(b, t, 4.5)
	else: hud.say("조장  %d/%d" % [b.hpb, b.hpm], .8)
func boss_down(b) -> void:
	petal_burst(b.global_position)
	if b.kind != "soma":
		hud.say("쓰러뜨렸다", 1.8)
		Snd.fanfare()
		if M.steps[step].size() > 3 and M.steps[step][3] == "hunt":
			await real(2.2)
			win()
		return
	state = "scene"
	player.ctrl = false
	player.go(player.S.LOCK)
	slowmo(.3, 1.2)
	await real(1.6)
	await scene("5c")
	state = "choice"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.go(player.S.LOCK)
	player.ctrl = false
	hud.bars = 1
	tc.current = true
	hud.show_panel("", "눈이 내린다. 소마는 고개를 숙이고 있다.", [["칼을 거둔다", func(): choose("s")], ["벤다", func(): choose("k")]])
func choose(k: String) -> void:
	hud.close()
	if k == "k":
		state = "scene"
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		player.cam.current = true
		player.h.sword(true)
		player.h.play("Exec_Pass", .1, .9, true)
		await real(.15)
		Snd.ui("heavy1", 0)
		FX.slash(box, player.global_position + Vector3(0, 1, 0), boss.global_position + Vector3(0, 1, 0))
		await real(.9)
		Snd.ui("click", 0)
		await real(.4)
	await scene("5" + k)
	epilogue(k)
func epilogue(k: String) -> void:
	end_kind = k
	G.sv.end = k
	G.sv.m = 5
	G.save()
	for g in G.guards:
		if is_instance_valid(g): g.queue_free()
	G.guards.clear()
	boss = null
	folk.visible = false
	Look.dawn(env, 1)
	for l in get_tree().get_nodes_in_group("lamp"):
		if world.is_ancestor_of(l) and l.global_position.distance_to(Vector3(77, 2, 30)) > 6 : l.set_on(false)
	shop_dark(true)
	set_snow(false)
	player.reset(Vector3(72, .05, 62), 0)
	player.cam_yaw = 0
	player.cam.current = true
	Snd.scene("ending")
	hud.fade = 1
	hud.chapter("새벽", "돌아가는 길")
	if k == "s":
		var n := preload("res://scripts/npc.gd").new()
		n.scripted = true
		n.model = "soma"
		box.add_child(n)
		n.global_position = Vector3(73.3, 0, 63.2)
		n.set_meta("follow", true)
		actors["follow"] = n
	state = "play"
	player.ctrl = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.hint("등롱 가게로 돌아가, 꺼진 등불을 켠다.", 9)
	var d := add_inter(Vector3(75.2, 0, 30), 3.4, "등불을 켠다", light_home, 2.5)
	d["end"] = true
func light_home() -> void:
	inter = inter.filter(func(d): return not d.has("end"))
	state = "scene"
	player.ctrl = false
	player.go(player.S.LOCK)
	player.h.play("Interact", .2, .8, true)
	await real(.9)
	shop_dark(false)
	Snd.ui("light", 4)
	Snd.koto(9, 0)
	await real(1.8)
	for c in box.get_children():
		if c.has_meta("follow"): c.queue_free()
	actors = {}
	await scene("6" + end_kind)
	state = "won"
	Snd.scene("ending")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tc.current = true
	tc.fov = 40
	tc.look_at_from_position(Vector3(70.2, 1.8, 34.5), Vector3(78, 1.9, 29.6))
	player.visible = false
	hud.show_panel("세 그릇" if end_kind == "s" else "엎어 둔 그릇", "교토의 밤, 끝.\n\n그 뒤로도 밀서는 계속 왔고, 등롱 가게의 불은 한 번도 꺼지지 않았다.\n기억의 등불 %d/10   고양이 %d/%d" % [G.sv.mem.size(), G.sv.cats.size(), cats.size()], [["이어지는 밤", func(): brief(5)], ["마지막 밤을 다시", func(): brief(4)], ["처음 화면", title]])

# ───────────────────────── 일섬 승부 ─────────────────────────
func iai_group() -> Array:
	if chase or player.st != player.S.MOVE or M.is_empty(): return []
	var L: Array = G.guards.filter(func(g): return not g.dead and not g.gone and not g.boss and g.kind != "bow" and g.global_position.distance_to(player.global_position) < 15 and absf(g.global_position.y - player.global_position.y) < 1.5)
	if L.is_empty(): return []
	L.sort_custom(func(a, b): return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	if not G.see(player.global_position + Vector3(0, 1.4, 0), L[0].eye()): return []
	if town.free and town.heat <= 0 and not player.h.drawn: return []
	return L.filter(func(g): return g.global_position.distance_to(L[0].global_position) < 7).slice(0, 3)
func iai(who: Array = []) -> void:
	var L := who if who.size() else iai_group()
	if L.is_empty() or state != "play": return
	state = "iai"
	player.ctrl = false
	player.crouch = false
	player.go(player.S.LOCK)
	player.velocity = Vector3.ZERO
	hud.bars = 1
	hud.say("일섬 승부", 1.4)
	Snd.ui("gong", 0)
	Snd.scene("none")
	var a: Vector3 = player.global_position
	var u: Vector3 = L[0].global_position - a
	u.y = 0
	u = u.normalized()
	player.face = atan2(u.x, u.z)
	player.h.rotation.y = player.face
	player.h.sword(true)
	player.h.play("Iai_Ready_Loop", .3)
	for i in L.size():
		var g = L[i]
		g.calm = true
		g.drop_lamp()
		g.h.sword(true)
		g.stop_attack()
		g.face = atan2(-u.x, -u.z)
		var e: Vector3 = a + u * (6.0 + i * 1.7) + Vector3(-u.z, 0, u.x) * [0.0, 1.5, -1.5][i]
		if G.ray(a + Vector3(0, 1, 0), e + Vector3(0, 1, 0)): e = g.global_position
		e.y = City.height(e.x, e.z) if absf(e.x + 60) > 30 else a.y
		create_tween().tween_property(g, "global_position", e, .9)
		g.h.play("Walk_Sword", .2)
	hud.bark(L[0], ["혼자라고? 간이 부었군.", "덤벼라, 밀사.", "이름이나 듣고 베어 주지."][randi() % 3], 3)
	player.cine = {"yaw": 1.05, "dist": 5.6, "fov": 48, "t": 99.0, "pitch": -.02}
	await real(1.1)
	for g in L: g.h.play("Sword_Idle" if g.kind != "spear" else "Spear_Idle_Loop", .3)
	hud.hint("칼이 번쩍이는 순간 왼쪽 클릭. 먼저 움직이면 진다.", 4)
	var win_ := true
	for i in L.size():
		var g = L[i]
		if not is_instance_valid(g) or g.dead: continue
		iai_press = false
		var w := randf_range(1.1, 2.9) if i == 0 else randf_range(.30, .65)
		var fe := randf_range(.4, w - .2) if i == 0 and randf() < .5 else -1.0
		var t := 0.0
		var early := false
		while t < w:
			await get_tree().process_frame
			t += minf(get_process_delta_time(), .05)
			if fe > 0 and t > fe: # 속임수
				fe = -1
				Snd.at("step1", g.global_position, 3)
				var f := Vector3(sin(g.face), 0, cos(g.face))
				var tw := create_tween()
				tw.tween_property(g, "global_position", g.global_position + f * .5, .12)
				tw.tween_property(g, "global_position", g.global_position, .3)
			if iai_press and i == 0:
				early = true
				break
		if early:
			win_ = false
			break
		iai_press = false
		glint(g, false)
		Snd.ui("glint", 4)
		var mv: String = "Spear_Thrust" if g.kind == "spear" else "Sword_Regular_A"
		g.h.play(mv, .05, .5, true)
		var f2: Vector3 = (player.global_position - g.global_position)
		f2.y = 0
		create_tween().tween_property(g, "global_position", g.global_position + f2.normalized() * maxf(0, f2.length() - 1.5), .46).set_ease(Tween.EASE_IN)
		t = 0
		var lim := .50 if i == 0 else .46
		while t < lim and not iai_press:
			await get_tree().process_frame
			t += minf(get_process_delta_time(), .05)
		if not iai_press:
			win_ = false
			break
		var p0: Vector3 = player.global_position
		var v: Vector3 = g.global_position - p0
		v.y = 0
		v = v.normalized()
		player.face = atan2(v.x, v.z)
		player.h.rotation.y = player.face
		player.h.play("Iai_Slash", .02, 1.3, true)
		player.h.trail_on = true
		var e: Vector3 = g.global_position + v * 1.3
		if G.ray(g.global_position + Vector3(0, 1, 0), e + Vector3(0, 1, 0)): e = p0
		FX.slash(box, p0 + Vector3(0, 1.1, 0), e + Vector3(0, 1.1, 0))
		Snd.at("heavy1", p0, 3)
		create_tween().tween_property(player, "global_position", e, .07)
		hitstop(.10)
		await real(.16)
		player.cut(g, ["spin", "back", "kneel"][randi() % 3], true)
		petal_burst(g.global_position)
		slowmo(.3, .4)
		await real(.45)
		player.h.trail_on = false
		player.h.play("Iai_Ready_Loop", .15)
	player.cine = {}
	hud.bars = 0
	Snd.scene("")
	state = "play"
	player.ctrl = true
	player.go(player.S.MOVE)
	player.armed = 6
	for g in L:
		if is_instance_valid(g) and not g.dead:
			g.calm = false
			g.raise(false)
	if win_:
		player.add_ki(45)
		hud.say("일섬", 1.2)
	else:
		player.inv = 0
		player.hurt(L[0])
		hud.say("한발 늦었다", 1.2)

# ───────────────────────── 연출 ─────────────────────────
func slowmo(v: float, s: float) -> void:
	slv = v
	slow = s
func hitstop(s: float) -> void: hs = maxf(hs, s)
func spotted() -> void:
	chase = true
	spots += 1
	if town.free: return
	if wave < 0 and boss == null: hud.say("들켰다", 1.2)
func glint(g, red: bool) -> void:
	var p: Vector3 = g.h.tip_pos(.8) if g.kind != "bow" else g.eye()
	FX.star(box, p, Color(1, .16, .08) if red else Color(.80, .90, 1.0), 1.7 if red else 1.05, .5 if red else .28)
	Snd.at("red" if red else "glint", p, 2 if red else -4)
	hud.warn(g, red)
func smash(p: Vector3, r: float) -> void:
	for q in town.props.duplicate():
		if is_instance_valid(q) and not q.held and q.center().distance_to(p + Vector3(0, .6, 0)) < r * .62: q.shatter()
	for k in G.kegs.duplicate():
		if k.global_position.distance_to(p) < r: k.struck()
func combo_kill() -> void:
	link = link + 1 if linkt > 0 else 1
	linkt = 4.5
func on_kill(g) -> void:
	if g in tag and hostage and tag.all(func(q): return not is_instance_valid(q) or q.dead): hud.say("이제 풀어 줘라", 1.8)
	if randf() < .5:
		G.sv.yen += 1
	if wave >= 0 and G.guards.all(func(q): return q.dead or q == g):
		await real(1.4)
		if state == "play" and wave >= 0: next_wave()
func on_dive() -> void: hud.say("", 0)
func petal_burst(p: Vector3) -> void:
	FX.burst(box, p + Vector3(0, .8, 0), Color(1, 1, 1, .95) if snowing else Color(1, .72, .80, .95), 90, 6.5, .06, 2.4, -1.6, false)
func pause(v: bool) -> void:
	if v and state == "play":
		state = "pause"
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.show_panel("잠시 숨는다", ("거리는 그대로 있다." if M.get("free", false) else M.steps[step][1] + "." if end_kind == "" else "등불을 켜러 간다."), [["계속", func(): pause(false)], ["이 밤을 다시" if not M.get("free", false) else "밤거리를 새로", func(): begin(G.sv.m) if not M.get("free", false) else stroll()],
			["화질: " + Q[G.sv.q], func():
				auto = false
				quality((G.sv.q + 1) % 3)
				G.save()
				state = "play"
				pause(true)],
			["감도: %.1f" % G.sv.sens, func():
				G.sv.sens = G.sv.sens + .1 if G.sv.sens < 1.95 else .4
				G.save()
				state = "play"
				pause(true)],
			["처음 화면", title]])
	elif not v and state == "pause":
		state = "play"
		hud.close()
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _input(e: InputEvent) -> void:
	if state in ["scene"] and (e.is_action_pressed("attack") or e.is_action_pressed("use") or e.is_action_pressed("jump")): press = true
	if state == "iai" and e.is_action_pressed("attack"): iai_press = true
	if e.is_action_pressed("pause"):
		if hud.mapv:
			hud.mapv = false
			get_tree().paused = false
		else: pause(state == "play")
	elif e.is_action_pressed("map") and state == "play":
		hud.mapv = not hud.mapv
		get_tree().paused = hud.mapv
	elif state == "play" and not get_tree().paused:
		if e.is_action_pressed("use"): use()
		elif e.is_action_pressed("iai"): iai()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not "--shot" in OS.get_cmdline_user_args(): pause(true)

# ───────────────────────── 상호작용 ─────────────────────────
func ipos(d: Dictionary) -> Vector3:
	if d.p is Vector3: return d.p
	return d.p.global_position if is_instance_valid(d.p) else Vector3.INF
func scan() -> void:
	near = null
	var p: Vector3 = player.global_position
	if not player.st in [player.S.MOVE]: return
	if player.item:
		near = {"p": p, "txt": "내려놓는다    왼쪽 클릭  던진다", "f": player.put_item, "dy": 1.0}
		return
	if player.carry:
		near = {"p": p, "txt": "시신을 숨긴다" if player.near_any_hide(2.6) else "내려놓는다", "f": player.drop_body, "dy": 1.0}
		return
	var bs := 99.0
	var f: Vector3 = player.fwd()
	for d in inter:
		var q := ipos(d)
		var v := q - p
		if absf(v.y) > d.dy or Vector2(v.x, v.z).length() > d.r: continue
		var t: String = d.t.call() if d.t is Callable else d.t
		if t == "": continue
		var s := Vector2(v.x, v.z).length() - f.dot(v.normalized()) * .8
		if s < bs:
			bs = s
			near = {"p": q, "txt": t, "f": d.f, "dy": d.dy}
	for g in G.guards:
		if g.dead and not g.gone and not g.carried and g.global_position.distance_to(p) < 1.7 and not chase and bs > 1:
			near = {"p": g.global_position, "txt": "시신을 옮긴다", "f": player.pick_body.bind(g), "dy": 1}
			return
	for b in town.horses:
		if is_instance_valid(b) and b.rider != player and b.global_position.distance_to(p) < (2.0 if b.rider == null else 2.6) and bs > .9:
			near = {"p": b.global_position, "txt": "끌어내리고 탄다" if b.rider else "말을 진정시킨다" if b.runaway else "말에 탄다" if b.owned or not b.tied else "말을 훔쳐 탄다", "f": player.mount_up.bind(b), "dy": 2}
			return
	if near == null:
		var bd := 1.35
		for q in town.props:
			if not is_instance_valid(q) or q.held: continue
			var D: float = q.global_position.distance_to(p + f * .5)
			if D < bd and absf(q.global_position.y - p.y) < 1:
				bd = D
				near = {"p": q.global_position, "txt": "들어 올린다", "f": player.lift.bind(q), "dy": 1}
		if near: return
		for l in get_tree().get_nodes_in_group("lamp"):
			if l.kind == "andon" and l.on and l.visible and l.global_position.distance_to(p) < 1.6:
				near = {"p": l.global_position, "txt": "등불을 집어 든다", "f": take_lamp.bind(l), "dy": 1}
				return
	if near == null and knock <= 0 and not chase:
		for q in doors:
			if q.distance_to(p) < 1.5:
				near = {"p": q, "txt": "문을 두드린다", "f": knock_door.bind(q), "dy": 1}
				return
func take_lamp(l) -> void:
	var b := Prop.new()
	var v: Node3D = load("res://art/bld/andon.glb").instantiate()
	b.setup("andon", v)
	box.add_child(b)
	b.add_child(v)
	b.light_up()
	b.global_position = l.global_position
	town.props.append(b)
	l.visible = false
	l.on = false
	player.lift(b)
func knock_door(q: Vector3) -> void:
	knock = 8
	player.go(player.S.THROW, .7)
	player.face = atan2(q.x - player.global_position.x, q.z - player.global_position.z)
	player.h.play("Interact", .15, 1.6, true)
	Snd.at("knock", q, 4)
	G.noise(q, 11)
	await get_tree().create_timer(1.6, false).timeout
	hud.bark_at(q + Vector3(0, 1.6, 0), Story.LINES.door[randi() % 4], 3)
func use() -> void:
	if player.st == player.S.RIDE and player.ctrl:
		player.dismount()
		return
	if near and player.ctrl: (near.f as Callable).call()

# ───────────────────────── 매 프레임 ─────────────────────────
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var rd := clampf((now - lastus) / 1e6, 0, .1)
	lastus = now
	if fixed: rd = 1.0 / 60
	slow -= rd
	hs -= rd
	if hs > 0: Engine.time_scale = .04
	else: Engine.time_scale = lerpf(maxf(Engine.time_scale, .1), slv if slow > 0 else 1.0, minf(1, rd * (25 if slow > 0 else 9)))
	dk = lerpf(dk, dark, minf(1, rd * 9))
	var e: Environment = env.env
	e.adjustment_brightness = lerpf(1.0, .72, dk)
	e.adjustment_saturation = lerpf(1.18, .15, dk)
	e.adjustment_contrast = lerpf(1.07, 1.22, dk)
	ls -= rd
	if ls < 0:
		ls = .5
		lamp_shadows()
	Snd.crowd.volume_db = lerpf(Snd.crowd.volume_db, (-19.0 - clampf(Vector2(player.global_position.x - 50, player.global_position.z).length() - 40, 0, 60) * .5) if state == "play" and not chase and end_kind == "" else -60.0, minf(1, rd))
	town.sky_tick(rd)
	if state == "title":
		ta += rd
		tc.global_position = Vector3(70.4 + sin(ta * .07) * .6, 1.75 + sin(ta * .11) * .12, 37.5)
		tc.look_at(Vector3(77.0, 2.35, 28.4))
		pet.global_position = tc.global_position + Vector3(2, 3, -6)
		return
	pet.global_position = player.global_position + Vector3(0, 4, 0)
	var gl := goal()
	if gl == Vector3.INF and door_at != Vector3.INF and state == "play":
		beam.visible = true
		beam.global_position = door_at + Vector3(0, 23, 0)
	else: beam.visible = state == "play" and gl != Vector3.INF and wave < 0 and not (boss and is_instance_valid(boss) and boss.alert())
	if gl != Vector3.INF:
		beam.global_position = gl + Vector3(0, 23, 0)
		pet.global_position -= (gl - player.global_position).normalized() * 6
	if state != "play" or get_tree().paused: return
	var d := rd * Engine.time_scale
	if gl != Vector3.INF:
		var w: Vector3 = gl - player.global_position
		w.y = 0
		(pet.process_material as ParticleProcessMaterial).direction = w.normalized() + Vector3(0, -.12 if not snowing else -.9, 0)
	perf(rd)
	elt += d
	warn -= rd
	knock -= d
	linkt -= rd
	if linkt <= 0: link = 0
	attackers = 0
	var ch := false
	for g in G.guards:
		if g.dead: continue
		if g.alert(): ch = true
		if g.attacking(): attackers += 1
	if chase and not ch and kills == kl and not town.free: hud.say("따돌렸다", 1.4)
	if not ch: kl = kills
	chase = ch
	town.tick(d)
	Snd.hot = ch and Snd.mood == ""
	if chase and boss == null and wave < 0 and not town.free:
		reinf += d
		if reinf > 26 and G.guards.filter(func(g): return not g.dead).size() < 26:
			reinf = 0
			var o := WAY.filter(func(q): return q.distance_to(player.global_position) > 38 and q.distance_to(player.global_position) < 75)
			if o.size():
				var L = group(o[randi() % o.size()], 2)
				L.suspect(player.global_position, 18)
	if tl > 0:
		tl -= d
		if tl <= 0:
			lose("한발 늦었다. 멀리서 문 부서지는 소리가 들린다.")
			return
	if Engine.get_process_frames() % 6 == 0: scan()
	for c in coins:
		if c.n.visible and c.p.distance_to(player.global_position + Vector3(0, .4, 0)) < 1.2:
			c.n.visible = false
			G.sv.yen += 2
			Snd.ui("coin", -4)
	if hostage and is_instance_valid(hostage) and tag.all(func(q): return not is_instance_valid(q) or q.dead): pass
	if actors.has("follow") and is_instance_valid(actors.follow): follow(actors.follow, d)
	if gl != Vector3.INF and end_kind == "":
		var q: Vector3 = gl - player.global_position
		if Vector2(q.x, q.z).length() < 2.8 and absf(q.y) < 2 and player.st in [player.S.MOVE, player.S.AIR, player.S.ROLL]: arrive()
	if tips.size() and hud.tt <= -1.5: hud.hint(tips.pop_front(), 7.5)
func follow(n, d: float) -> void:
	var v: Vector3 = player.global_position + player.fdir().rotated(Vector3.UP, 1.4) * 1.2 - player.fdir() * .5 - n.global_position
	v.y = 0
	var L := v.length()
	if L > .4:
		var sp := minf(7.0, L * 2.2)
		n.global_position += v.normalized() * sp * d
		n.face = lerp_angle(n.face, atan2(v.x, v.z), minf(1, d * 6))
		n.h.play("Walk_Loop" if sp < 2.6 else "Jog_Fwd_Loop", .2, sp / (1.7 if sp < 2.6 else 4.4))
	else: n.h.play("Idle_Loop", .3)
	n.h.rotation.y = n.face
func perf(rd: float) -> void:
	ft += rd
	fn += 1
	if ft < 5.0: return
	if auto and fn / ft < 38 and G.sv.q > 0 and elt > 4 and slow < 0:
		quality(G.sv.q - 1)
		G.save()
		hud.hint("화면이 끊겨서 화질을 '%s'으로 낮췄다. Esc에서 바꿀 수 있다." % Q[G.sv.q], 6)
	ft = 0
	fn = 0
func lamp_shadows() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var L := get_tree().get_nodes_in_group("lamp").filter(func(l): return l.on and l.li)
	var p := c.global_position + -c.global_basis.z * 4
	L.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	var n: int = [2, 5, 9][G.sv.q]
	for i in L.size(): L[i].li.shadow_enabled = i < n and L[i].kind != "lines"
