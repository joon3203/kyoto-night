extends Node
## 자동 점검: godot --path . res://tools/test.tscn -- 시나리오…
var g
var p
var shots := false
var want: Array = []
var ks := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	shots = "--shot" in OS.get_cmdline_user_args()
	want = Array(OS.get_cmdline_user_args()).filter(func(q): return not q.begins_with("--"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	get_viewport().disable_3d = shots
	run.call_deferred()
func fr(n: int) -> void:
	for i in n: await get_tree().physics_frame
func shot(n: String, warm := 0) -> void:
	if not shots: return
	if warm:
		get_viewport().disable_3d = false
		for i in warm: await RenderingServer.frame_post_draw
	get_viewport().disable_3d = false
	g.lamp_shadows()
	var ts := Engine.time_scale
	get_tree().paused = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/t_" + n + ".jpg", .92)
	get_tree().paused = false
	get_viewport().disable_3d = true
	print("shot ", n, " prim %.1fM dc %d " % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)], Time.get_ticks_msec())
func key(a: String, v := true) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)
func tap(a: String) -> void:
	for v in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = v
		Input.parse_input_event(e)
func clear() -> void:
	g.town.heat = 0
	for x in G.guards:
		if is_instance_valid(x): x.queue_free()
	G.guards.clear()
	g.chase = false
	g.boss = null
func tp(x: float, z: float, yaw: float, y := INF) -> void:
	p.reset(Vector3(x, City.height(x, z) + .1 if y == INF else y, z), yaw)
	p.yaw = yaw
	p.face = yaw + PI
	p.cam_yaw = yaw
	p.ctrl = true
	g.state = "play"
func has(s: String) -> bool: return want.is_empty() or s in want
func calm(n := 0) -> void:
	g.stroll()
	g.hud.fade = 0
	g.hud.cht = 0
	clear()
	g.town.ev_t = 999
	g.town.rain_to = 0.0
	g.town.rain = 0.0
	g.tips = []
	await fr(4)
func run() -> void:
	await fr(4)
	p = g.player
	g.fixed = true
	for q in want: await call("s_" + q) if has_method("s_" + q) else null
	print("done ", Time.get_ticks_msec())
	get_tree().quit()
func s_title() -> void:
	g.hud.fade = 0
	await fr(20)
	await shot("title")
## 온 지붕을 달리는 자동 주자: 목표를 향해 앞으로 달리기만 하며 상태를 적는다
func track(name_: String, a: Vector3, b: Vector3, n: int, sh: Array = []) -> void:
	await calm()
	var y := atan2(-(b.x - a.x), -(b.z - a.z))
	tp(a.x, a.z, y, a.y)
	await fr(12)
	key("fwd")
	key("run")
	var seen := {}
	var last := -1
	var str_ := ""
	var stuck := 0
	var lp: Vector3 = p.global_position
	for i in n:
		p.yaw = atan2(-(b.x - p.global_position.x), -(b.z - p.global_position.z))
		await fr(1)
		if p.st != last:
			last = p.st
			seen[last] = seen.get(last, 0) + 1
			str_ += p.S.keys()[last][0] + p.S.keys()[last][1] + " "
			if p.S.keys()[last] in sh:
				await fr(9)
				await shot(name_ + "_" + p.S.keys()[last])
		if i % 20 == 0:
			if lp.distance_to(p.global_position) < .3: stuck += 1
			lp = p.global_position
		if Vector2(p.global_position.x - b.x, p.global_position.z - b.z).length() < 1.5: break
		if p.st == p.S.DEAD: break
	key("fwd", false)
	key("run", false)
	print("track %s: end %v goal %v  dist %.1f stuck %d hp %d leaps %d | %s" % [name_, p.global_position, b, Vector2(p.global_position.x - b.x, p.global_position.z - b.z).length(), stuck, p.hp, p.stats.leap, str_])
func s_park() -> void:
	await track("street_roof", Vector3(72, 0, 34), Vector3(48, 0, 34), 500, ["PATH", "LEAP"])
	await track("roofs_n", Vector3(65, 9, 60), Vector3(65, 0, -40), 900, ["LEAP"])
	await track("roofs_x", Vector3(65, 9, 20), Vector3(12, 0, 20), 700, ["LEAP"])
	await track("up_pagoda", Vector3(196, 9.2, 100), Vector3(196, 0, 84), 900, ["HANG"])
	await track("gate", Vector3(97, 0, -40), Vector3(80, 0, -70), 600)
	await track("tosa", Vector3(-110, 0, 10), Vector3(-140, 0, -40), 700)
func s_climb() -> void:
	var ok := 0
	var n := 0
	for q in [[69.3,30.0,PI/2],[74.7,20.0,-PI/2],[40.0,4.6,PI],[-131.0,-11.0,0.0],[22.0,30.0,PI/2],[150.0,72.5,0.0],[196,96.0,0.0],[-98,20,PI/2],[-98,60,-PI/2],[22,-60,-PI/2],[122,20,PI/2],[97,-46,0.4]]:
		await calm()
		tp(q[0], q[1], q[2])
		await fr(6)
		var y0: float = p.global_position.y
		var x0: Vector3 = p.global_position
		key("fwd")
		key("run")
		var hist := ""
		var last := -1
		for i in 190:
			await fr(1)
			if p.st != last:
				last = p.st
				hist += p.S.keys()[last] + " "
		key("fwd", false)
		key("run", false)
		var dy: float = p.global_position.y - y0
		n += 1
		if dy > 1.5: ok += 1
		print("climb ", q, " dy %.2f moved %.1f  %s" % [dy, x0.distance_to(p.global_position), hist])
	print("climb ok ", ok, "/", n)
func s_moves() -> void:
	# 갈고리
	await calm()
	tp(72, 34, PI / 2)
	p.pitch = .42
	await fr(20)
	print("grapple aim ", p.gaim.get("p", "none"))
	if p.gaim:
		var y0: float = p.global_position.y
		await shot("grap0")
		p.grapple()
		await fr(14)
		await shot("grap1")
		await fr(110)
		print("grapple dy %.1f st %s" % [p.global_position.y - y0, p.S.keys()[p.st]])
	# 줄타기
	print("ropes ", G.ropes.size(), " beams ", G.beams.size(), " hays ", G.hays.size(), " hides ", G.hides.size(), " bells ", g.bells.size())
	for i in mini(4, G.ropes.size()):
		await calm()
		var r: Dictionary = G.ropes[i]
		var v: Vector3 = r.b - r.a
		var o: Vector3 = r.a - Vector3(v.x, 0, v.z).normalized() * .8
		tp(o.x, o.z, atan2(-v.x, -v.z), o.y - 1.2)
		await fr(45)
		tap("jump")
		await fr(40)
		var s: String = p.S.keys()[p.st]
		if i == 0: await shot("zip")
		await fr(260)
		print("zip %d a %v b %v: mid %s end %v st %s hp %d" % [i, r.a, r.b, s, p.global_position, p.S.keys()[p.st], p.hp])
	# 다이브
	for i in mini(3, G.hays.size()):
		await calm()
		var hy: Vector3 = G.hays[i]
		var best := Vector3.ZERO
		for k in 24:
			var q := hy + Vector3(sin(k * TAU / 24), 0, cos(k * TAU / 24)) * 4.5
			var t: Vector3 = g.top_at(q.x, q.z)
			if t.y > hy.y + 3 and (best == Vector3.ZERO or t.y > best.y): best = t
		if best == Vector3.ZERO:
			print("no roof near hay ", hy)
			continue
		var v := hy - best
		tp(best.x, best.z, atan2(-v.x, -v.z), best.y + .1)
		await fr(20)
		tap("jump")
		await fr(24)
		if i == 0: await shot("dive")
		await fr(150)
		print("dive from %v to %v: st %s hp %d hidden %s" % [best, hy, p.S.keys()[p.st], p.hp, p.hidden])
	# 벽 달리기
	var okw := 0
	for q in [[67.6,40,.2],[67.6,20,.2],[76.8,60,-.2],[17.6,30,.2],[26.4,-20,-.2],[43.6,-20,.2],[-102.4,30,.2],[117.6,20,.2]]:
		await calm()
		tp(q[0], q[1], q[2])
		key("fwd")
		key("run")
		await fr(16)
		tap("jump")
		var hist := ""
		var last := -1
		for i in 70:
			await fr(1)
			if p.st != last:
				last = p.st
				hist += p.S.keys()[last] + " "
				if p.st == p.S.WALLRUN:
					okw += 1
					if okw == 1:
						await fr(9)
						await shot("wallrun")
		print("wall ", q, " ", hist)
		key("fwd", false)
		key("run", false)
	await calm()
	tp(72, 40, 0)
	key("fwd")
	key("run")
	await fr(30)
	tap("crouch")
	await fr(8)
	print("slide ", p.S.keys()[p.st])
	await shot("slide")
	key("fwd", false)
	key("run", false)
	# 들보
	if G.beams.size():
		await calm()
		var b: Dictionary = G.beams[3]
		tp(b.a.x, b.a.z, atan2(-(b.b.x - b.a.x), -(b.b.z - b.a.z)), b.a.y + .3)
		key("fwd")
		await fr(160)
		key("fwd", false)
		print("beam a %v b %v now %v" % [b.a, b.b, p.global_position])
func face_to(e) -> void: p.yaw = atan2(-(e.global_position.x - p.global_position.x), -(e.global_position.z - p.global_position.z))
func live() -> Array: return G.guards.filter(func(x): return is_instance_valid(x) and not x.dead and not x.gone)
## 자동 검객
func auto_fight(maxf_: int, nm: String, every := 0) -> void:
	var i := 0
	var par := 0
	var dod := 0
	var sn := 0
	var fin := 0
	while live().size() and i < maxf_ and p.st != p.S.DEAD and g.state in ["play"]:
		await fr(1)
		i += 1
		var L := live()
		L.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
		var th = null
		for w in L:
			if w.wind >= 0 and w.windt - w.wind < .10 and w.global_position.distance_to(p.global_position) < 4: th = w
		if th and th.mv.get("red", false):
			p.roll()
			dod += 1
			await fr(4)
		elif th:
			if p.st != p.S.BLOCK:
				key("parry")
				p.pcd = 0
				p.block()
				par += 1
		elif i % 5 == 0:
			key("parry", false)
			var t = p.finish_target()
			if t: fin += 1
			if L.is_empty(): continue
			face_to(t if t else L[0])
			if L[0].global_position.distance_to(p.global_position) > 3.2: key("fwd")
			else: key("fwd", false)
			if p.ki >= 100: p.moon_slash()
			elif p.st != p.S.ATTACK or (p.hit_done and p.t < .15): p.attack()
		if every and i % every == 0 and sn < 8:
			sn += 1
			await shot(nm + str(sn))
	key("fwd", false)
	key("parry", false)
	print("fight %s: left %d frames %d par %d dodge %d fin %d hp %d ki %d kills %d state %s" % [nm, live().size(), i, par, dod, fin, p.hp, p.ki, g.kills, g.state])
func s_fight() -> void:
	for set_ in [["sh"], ["cap"], ["spear"], ["brute"], ["sh", "spear", "sh", "brute"]]:
		await calm()
		tp(72, 34, 0)
		for i in set_.size():
			var e = g.spawn(set_[i], Vector3(70.5 + i * 1.5, 0, 28), 0, false, i == 0)
			e.fierce_to(999)
			e.raise(false)
		p.hp = 6
		p.draw_sword()
		await auto_fight(3000, "f_" + set_[0] + str(set_.size()), 45 if shots and set_.size() > 1 else 0)
func s_kill() -> void:
	await calm()
	tp(72, 34, 0)
	var e = g.spawn("sh", Vector3(72, 0, 31), PI, true, true)
	p.crouch = true
	await fr(20)
	print("vuln ", e.vulnerable(), " tgt ", p.stealth_target())
	await shot("sneak")
	p.attack()
	await fr(22)
	await shot("kill")
	await fr(70)
	print("stealth kill ", e.dead, " chase ", g.chase, " st ", p.S.keys()[p.st])
	await calm()
	tp(63, 34, -PI / 2, 9)
	await fr(20)
	e = g.spawn("sh", Vector3(70.4, 0, 34), 0, true, true)
	await fr(6)
	print("above y ", p.global_position.y, " tgt ", p.stealth_target())
	# 시신
	await calm()
	tp(72, 34, 0)
	e = g.spawn("sh", Vector3(72, 0, 33), PI, true, false)
	await fr(4)
	e.die(true)
	await fr(80)
	g.scan()
	print("near ", g.near.txt if g.near else "none")
	if g.near: g.use()
	await fr(30)
	await shot("carry")
	print("carry ", p.carry != null)
	tap("use")
	await fr(20)
	print("dropped ", p.carry == null)
	# 활
	await calm()
	tp(72, 34, 0)
	e = g.spawn("bow", Vector3(72, 0, 18), 0, true, false)
	await fr(3)
	e.raise(false)
	await fr(420)
	print("archer: hp ", p.hp)
	# 월광참
	await calm()
	tp(72, 34, 0)
	g.town.heat = 3
	for i in 5: g.spawn("sh", Vector3(72 + cos(i * 1.25) * 3.5, 0, 30 + sin(i * 1.25) * 3.5), 0, true, false).raise(false)
	for x in live(): x.fierce_to(999)
	await fr(8)
	p.ki = 100
	p.moon_slash()
	await fr(20)
	await shot("moon1")
	await fr(20)
	await shot("moon2")
	await fr(140)
	print("moon: left ", live().size(), " st ", p.S.keys()[p.st], " dark ", g.dark)
func s_quick() -> void:
	await calm()
	tp(72, 34, 0)
	var e = g.spawn("sh", Vector3(72, 0, 33), PI, true, false)
	await fr(4)
	e.die(true)
	await fr(80)
	p.pick_body(e)
	await fr(40)
	await shot("carry")
	await calm()
	tp(72, 34, 0)
	g.town.heat = 3
	for i in 5: g.spawn("sh", Vector3(72 + cos(i * 1.25) * 3.5, 0, 30 + sin(i * 1.25) * 3.5), 0, true, false).raise(false)
	for x in live(): x.fierce_to(999)
	await fr(8)
	p.ki = 100
	p.moon_slash()
	await fr(20)
	await shot("moon1")
	await fr(24)
	await shot("moon2")
	await fr(120)
	await calm()
	tp(69.6, 40, .25)
	key("fwd")
	key("run")
	await fr(30)
	await shot("run")
	tap("crouch")
	await fr(10)
	await shot("slide")
	key("fwd", false)
	key("run", false)
	await calm()
	tp(67.6, 40, .2)
	key("fwd")
	key("run")
	await fr(16)
	tap("jump")
	await fr(12)
	await shot("wall")
	key("fwd", false)
	key("run", false)
	await calm()
	tp(72, 34, 0)
	for i in 2: g.spawn("sh", Vector3(71 + i, 0, 26), PI, false, i == 0)
	await fr(4)
	g.iai()
	await fr(100)
	await shot("iai")
func s_iai() -> void:
	for ok in [true, false]:
		await calm()
		tp(72, 34, 0)
		for i in 3: g.spawn("sh", Vector3(71 + i, 0, 26), PI, false, i == 0)
		await fr(4)
		print("iai group ", g.iai_group().size())
		g.iai()
		var n := 0
		while g.state == "iai" and n < 1500:
			await fr(1)
			n += 1
			if n == 100: await shot("iai%d" % int(ok))
			if ok:
				for e in live():
					if e.h.cur in ["Sword_Regular_A", "Spear_Thrust"] and not g.iai_press and n % 8 == 0: g.iai_press = true
		print("iai press=%s: left %d state %s hp %d n %d" % [ok, live().size(), g.state, p.hp, n])
func s_story() -> void:
	OS.get_cmdline_user_args()
	for m in 5:
		g.begin(m)
		var n := 0
		while g.state != "play" and n < 6000:
			await fr(1)
			n += 1
		print("ch ", m, " state ", g.state, " guards ", live().size(), " pos ", p.global_position)
		var guard_ := 0
		while g.state != "won" and guard_ < 12000:
			await fr(1)
			guard_ += 1
			p.inv = 5
			if g.state == "play" and guard_ % 40 == 0:
				if g.wave >= 0 or (g.boss and is_instance_valid(g.boss)):
					for e in live():
						if not e.boss: e.die(true)
						elif e.stun <= 0: e.boss_cut()
				else:
					for e in live(): 
						if e.alert(): e.die(true)
					var q: Vector3 = g.goal()
					p.global_position = q + Vector3(.5, .1, 0)
			if g.state == "choice":
				print("choice at ", guard_)
				g.choose("k" if "killend" in want else "s")
			if g.end_kind != "" and g.state == "play" and guard_ % 60 == 0:
				p.global_position = Vector3(74, .1, 30)
				await fr(12)
				g.scan()
				if g.near: g.use()
		print("ch ", m, " -> ", g.state, " frames ", guard_, " step ", g.step)
func s_hunt() -> void:
	for m in [5, 6, 7, 8, 12]:
		g.begin(m)
		g.hud.cht = 0
		await fr(30)
		print("m", m, " ", g.M.t, " / ", g.M.steps[0][1], " guards ", live().size(), " kinds ", live().map(func(e): return e.kind))
		for i in 60:
			for e in live(): 
				if e.boss: e.boss_cut()
				elif i > 20: e.die(true)
			p.inv = 5
			if i > 25: p.global_position = g.goal() + Vector3(.4, .1, 0)
			await fr(20)
			if g.state == "won": break
		print("   -> ", g.state)
func s_flow() -> void:
	g.begin(1)
	while g.state != "play": await fr(1)
	for i in 8:
		p.inv = -1
		if p.st != p.S.DEAD: p.go(p.S.MOVE)
		p.hurt(null)
	print("st ", p.S.keys()[p.st], " ", g.state)
	await get_tree().create_timer(3.4, true, false, true).timeout
	print("lost ", g.state, " panel ", g.hud.panel != null)
	g.begin(1)
	while g.state != "play": await fr(1)
	print("again hp ", p.hp, " ", p.S.keys()[p.st])
	g.pause(true)
	print("pause ", get_tree().paused)
	g.pause(false)
	g.title()
	await fr(10)
	print("title ", g.state)
	# 상호작용 전부 눌러 보기
	await calm()
	G.sv.yen = 100
	var n := 0
	for d in g.inter.duplicate():
		var q: Vector3 = g.ipos(d)
		if q == Vector3.INF: continue
		p.go(p.S.MOVE)
		p.hidden = false
		var t: String = d.t.call() if d.t is Callable else d.t
		if t == "": continue
		if p.st == p.S.HIDE: p.leave_hide()
		d.f.call()
		n += 1
		await fr(2)
		if p.st == p.S.HIDE: p.leave_hide()
		await fr(2)
	print("interactions ", n, " yen ", G.sv.yen, " cats ", G.sv.cats.size(), " mem ", G.sv.mem.size())
	for k in G.kegs.duplicate(): k.struck()
	await fr(30)
	print("kegs left ", G.kegs.size(), " npcs ", g.talks.size(), " coins ", g.coins.size())
	for q in [[184.6, 90.6], [186.4, 90.6]]: print("tower scene top ", g.top_at(q[0], q[1]).y)
	for i in 10: print("mem ", i, " ", g.mems[i].global_position)
func s_scenes() -> void:
	for id in (["1a", "2b", "3c", "4b", "5a", "5b", "6s"] if not "short" in want else ["1a", "2b", "5b"]):
		g.clean()
		if id in ["5b"]: g.set_snow(true)
		if id == "6s":
			Look.dawn(g.env, 1)
			g.end_kind = "s"
		run_scene(id)
		g.hud.cht = 0
		var i := 0
		for k in ([0, 2, 3] if id != "4b" else [0, 3]):
			while i < k:
				g.press = true
				await fr(14)
				if g.hud.dlg: g.hud.dlg.k = 999
				g.press = true
				await fr(24)
				i += 1
			await get_tree().create_timer(.5, true, false, true).timeout
			await fr(50)
			g.hud.fade = 0
			if g.hud.dlg: g.hud.dlg.k = 999
			await shot("sc%s_%d" % [id, k])
		while g.state == "scene" and i < 60:
			g.press = true
			if g.hud.letter != "" and shots and i < 50:
				g.hud.lett = 3
				await fr(4)
				await shot("letter" + id)
				i = 50
			await fr(12)
			if not running_scene: break
		print("scene ", id, " ok")
var running_scene := false
func run_scene(id: String) -> void:
	running_scene = true
	await g.scene(id)
	running_scene = false
func s_look() -> void:
	for q in [["hana",72,52,0.0,-.05],["shop",73.2,34,-2.2,-.02],["lane",48,-20,0.0,-.05],["shijo",60,0,PI/2,-.05],["back",84,20,0.0,-.03],["bridge",-34,0,PI/2,-.04],["west",-98,20,0.0,-.05],["slope",140,75.5,-PI/2,.06],["shrine",145,0,-PI/2,0.0]]:
		g.stroll()
		g.hud.cht = 0
		g.hud.fade = 0
		g.tips = []
		clear()
		tp(q[1], q[2], q[3])
		p.pitch = q[4]
		await fr(60)
		g.hud.fade = 0
		await shot("l_" + q[0])
	g.hud.mapv = true
	await fr(4)
	await shot("map")
	g.hud.mapv = false
func prof(a: Vector3, d: Vector3) -> void:
	for y in [.25, .6, 1.0, 1.5, 2.0, 2.5, 3.0, 3.6, 4.4, 5.5, 6.5]:
		var r := G.ray(a + Vector3(0, y, 0), a + Vector3(0, y, 0) + d * 5)
		if r: print("  y%.2f hit %.2f n %v" % [y, (r.position - a - Vector3(0, y, 0)).length(), r.normal])
		else: print("  y%.2f -" % y)
	var s := "  top:"
	for k in range(0, 24): 
		var q := a + d * k * .25
		var r := G.ray(Vector3(q.x, a.y + 14, q.z), Vector3(q.x, a.y - 1, q.z))
		s += " %.1f" % ((r.position.y - a.y) if r else -9.0)
	print(s)
func s_prof() -> void:
	await calm()
	for q in [[Vector3(67.2, 0, 34), Vector3.LEFT], [Vector3(18.2, 0, 30), Vector3.LEFT], [Vector3(150, 0, 73), Vector3.FORWARD], [Vector3(196, 9, 90.5), Vector3.FORWARD], [Vector3(196, 9.8, 89.9), Vector3.FORWARD], [Vector3(18, 5.9, 19.5), Vector3.LEFT]]:
		if q[0].y == 0: q[0].y = City.height(q[0].x, q[0].z)
		print(q[0])
		prof(q[0], q[1])
func s_ledge() -> void:
	await calm()
	for q in [[Vector3(67.2, 0, 34), Vector3.LEFT], [Vector3(18.2, 0, 30), Vector3.LEFT]]:
		var b: Vector3 = q[0]
		var n: Vector3 = -q[1]
		print(b, " ", p.ledge(b, q[1], 6.8, 1.2))
		for i in 17:
			var o := i * .2
			var pp := b + n * o
			var s := "o%.1f " % o
			var r := G.ray(b + Vector3(0, 1, 0), pp + Vector3(0, 1, 0))
			if i > 0 and r: s += " side-block %s" % r.collider.name
			r = G.ray(pp + Vector3(0, 1.4, 0), pp + Vector3(0, 7.6, 0))
			if r: s += " up %.2f" % r.position.y
			else:
				for k in [.45, .8, 1.15, 1.5]:
					var z: Vector3 = pp - n * k
					r = G.ray(z + Vector3(0, 7.5, 0), z + Vector3(0, .7, 0))
					s += " k%.2f:%s" % [k, ("%.2f n%.2f" % [r.position.y, r.normal.y]) if r else "-"]
					if r:
						var u := G.ray(r.position + Vector3(0, .15, 0), r.position + Vector3(0, 1.7, 0))
						if u: s += "(blocked %.2f)" % u.position.y
			print(s)
func s_stuck() -> void:
	await calm()
	tp(17.94, 19.5, PI / 2, 6.0)
	key("fwd")
	key("run")
	for i in 40:
		await fr(1)
		if i % 6 == 0:
			var cc = p.get_last_slide_collision()
			print(p.S.keys()[p.st], " el %.2f t %.2f " % [p.el, p.t], p.path, p.global_position, " v ", p.velocity, " fl ", p.is_on_floor(), " wall ", p.is_on_wall(), " he ", p.hold_edge, " ", (cc.get_normal() if cc else ""), " ", (cc.get_position() if cc else ""))
	key("fwd", false)
	key("run", false)
func s_gaps() -> void:
	for tr in [[Vector3(65, 9, 60), Vector3(65, 0, -40)], [Vector3(48, 9, 60), Vector3(48, 0, -60)], [Vector3(-105, 9, 60), Vector3(-105, 0, -60)], [Vector3(80, 9, 100), Vector3(80, 0, -20)], [Vector3(10, 9, 90), Vector3(120, 0, 90)]]:
		await calm()
		var b: Vector3 = tr[1]
		var y := atan2(-(b.x - tr[0].x), -(b.z - tr[0].z))
		tp(tr[0].x, tr[0].z, y, tr[0].y)
		await fr(20)
		key("fwd")
		key("run")
		var last := -1
		var s := ""
		for i in 1000:
			p.yaw = atan2(-(b.x - p.global_position.x), -(b.z - p.global_position.z))
			await fr(1)
			if p.st != last:
				last = p.st
				s += "%s(%.0f,%.1f,%.0f) " % [p.S.keys()[last], p.global_position.x, p.global_position.y, p.global_position.z]
			if Vector2(p.global_position.x - b.x, p.global_position.z - b.z).length() < 2: break
		key("fwd", false)
		key("run", false)
		print("GAP ", s, "\n")
func s_probe() -> void:
	await calm()
	for z in [84.0, 86, 87, 87.5, 88, 88.5, 89, 89.5, 90, 91, 92]: print("pag z ", z, " ", g.top_at(196, z).y)
	for q in [[46,-24],[47,-23],[45,-25],[47.2,-24]]:
		var r := G.ray(Vector3(q[0], 14, q[1]), Vector3(q[0], 9, q[1]))
		print("tower ", q, " top ", g.top_at(q[0], q[1]).y, " deck ", r.position.y if r else -1)
	for b in g.bells: print("bell ", b)
func s_brute() -> void:
	await calm()
	tp(72, 34, 0)
	var e = g.spawn("brute", Vector3(72, 0, 28), 0, false, false)
	e.raise(false)
	p.hp = 6
	auto_fight(1500, "b")
	for i in 60:
		await fr(25)
		if not is_instance_valid(e) or e.dead: break
		print("poise %.1f stun %.1f wind %.1f D %.1f st %s hp %d mv %s" % [e.poise, e.stun, e.wind, e.global_position.distance_to(p.global_position), p.S.keys()[p.st], p.hp, e.mv.get("anim", "")])

func s_town() -> void:
	g.stroll()
	g.hud.cht = 0
	g.tips = []
	var T = g.town
	T.ev_t = 999
	await fr(10)
	print("props ", T.props.size(), " horses ", T.horses.size(), " fuel ", T.fuel.size(), " folk ", G.folk.size(), " guards ", live().size())
	# 중립
	clear()
	tp(72, 40, 0)
	var e = g.spawn("sh", Vector3(72, 0, 35), 0, true, false)
	await fr(120)
	print("neutral: ai ", e.ai, " met ", e.met)
	# 소매치기
	var n = T.person(Vector3(72, 0, 45), "talk", "man", 0)
	await fr(3)
	tp(72, 43.6, PI)
	n.hyaw = 0
	n.face = 0
	await fr(4)
	print("prompt ", n.prompt(), " behind ", n.behind())
	var y0: int = G.sv.yen
	n.use()
	await fr(60)
	print("stole ", G.sv.yen - y0, " heat ", T.heat)
	# 주먹
	n.brave = false
	n.to(n.M.NORMAL)
	tp(72, 43.8, PI)
	for i in 5:
		p.attack()
		await fr(26)
	print("punch: st ", n.m, " hp ", n.hp, " heat ", T.heat, " guard ai ", e.ai)
	await fr(120)
	print("heat ", T.heat, " guards ", live().size(), " alert ", live().filter(func(x): return x.alert()).size())
	# 옷 갈아입기
	n.to(n.M.DOWN, 90)
	e.queue_free()
	G.guards.erase(e)
	tp(n.global_position.x + .8, n.global_position.z, PI)
	print("strip ", p.strip_target() != null)
	p.strip()
	await fr(80)
	print("look ", p.look, " heat ", T.heat)
	await shot("disguise")
	# 발차기
	await calm()
	tp(72, 40, 0)
	e = g.spawn("sh", Vector3(72, 0, 38.4), 0, true, false)
	await fr(4)
	p.kick()
	await fr(12)
	await shot("kick")
	await fr(50)
	print("kick: dist ", e.global_position.distance_to(p.global_position), " down ", e.down, " heat ", T.heat)
	# 물건
	await calm()
	var q = T.props.filter(func(b): return b.kind == "barrel")[0]
	var o: Vector3 = q.global_position
	tp(o.x, o.z + 1.0, 0, o.y + .1)
	await fr(6)
	g.scan()
	print("near ", g.near.txt if g.near else "-")
	p.lift(q)
	await fr(30)
	await shot("lift")
	tp(72, 40, 0)
	p.item = q
	q.grab()
	e = g.spawn("sh", Vector3(72, 0, 31), 0, true, false)
	await fr(6)
	p.throw_item()
	await fr(70)
	print("throw: down ", e.down, " prop left ", is_instance_valid(q))
	# 불
	await calm()
	var hy: Vector3 = G.hays[5]
	tp(hy.x + 5, hy.z + 3, atan2(5, 3))
	T.ignite(hy + Vector3(1.2, 0, 0), 1.0, true)
	await fr(150)
	print("fires ", T.fires.size())
	await shot("fire")
	await fr(700)
	print("fires later ", T.fires.size())
	# 말
	await calm()
	var b = T.horses[0]
	tp(b.global_position.x + 1.2, b.global_position.z, 0)
	await fr(6)
	g.scan()
	print("near ", g.near.txt if g.near else "-")
	p.mount_up(b)
	await fr(20)
	await shot("horse")
	b.global_position = Vector3(72, .1, 60)
	b.face = PI
	p.yaw = 0
	key("fwd")
	key("run")
	for i in 3: e = g.spawn("sh", Vector3(71.4 + i * .6, 0, 26 - i * 2), 0, true, false)
	await fr(70)
	await shot("gallop")
	var mx := 0.0
	for i in 150:
		await fr(1)
		mx = maxf(mx, b.sp)
	print("horse z ", b.global_position.z, " max ", mx, " down ", live().filter(func(x): return x.down).size(), " dead ", 3 - live().size())
	tap("crouch")
	await fr(30)
	print("jump off ", p.S.keys()[p.st], " y ", p.global_position.y)
	key("fwd", false)
	key("run", false)
	for k in ["thief", "brawl", "harass", "ronin", "runaway", "fire", "drunk"]:
		await calm()
		tp(72, 20, 0)
		T.start_event(k)
		await fr(200)
		print("event ", k, " folk ", G.folk.size(), " guards ", live().size(), " heat ", T.heat)
	# 수배 5단계
	await calm()
	T.heat_up(5, "kill")
	p.inv = 999
	for i in 6:
		await fr(180)
		p.inv = 999
		print("wanted: heat %.1f cold %.1f alert %d riders %d" % [T.heat, T.cold, live().filter(func(x): return x.alert()).size(), live().filter(func(x): return x.horse != null).size()])
	await shot("wanted")
func s_counter() -> void:
	for k in ["sh", "cap", "brute"]:
		await calm()
		tp(72, 34, 0)
		var e = g.spawn(k, Vector3(72, 0, 31.5), 0, false, false)
		e.fierce_to(99)
		e.raise(false)
		for i in 500:
			await fr(1)
			if e.wind >= 0 and e.windt - e.wind < .06 and not e.mv.get("red", false):
				p.pcd = 0
				p.go(p.S.MOVE)
				p.block()
				await fr(12)
				if p.counter > 0:
					p.attack()
					await fr(9)
					await shot("counter_" + k)
					await fr(50)
					break
		print("counter ", k, " dead ", e.dead, " poise ", e.poise if not e.dead else 0)
func s_throw() -> void:
	for k in ["barrel", "crate", "oke", "pot", "sign"]:
		await calm()
		var L: Array = g.town.props.filter(func(b): return b.kind == k)
		if L.is_empty():
			print(k, " none")
			continue
		var q = L[0]
		tp(72, 40, 0)
		await fr(20)
		p.item = q
		q.grab()
		var e = g.spawn("sh", Vector3(72, 0, 31), 0, true, false)
		await fr(6)
		p.throw_item()
		var s := ""
		for i in 50:
			await fr(1)
			if is_instance_valid(q): s = "%v fl %.2f hits %d" % [q.global_position, q.flying, q.get_contact_count()]
		print(k, " down ", e.down, " last ", s, " e ", e.global_position)
var fc: Camera3D
func eyecam(a: Vector3, b: Vector3, fov := 50.0) -> void:
	if fc == null:
		fc = Camera3D.new()
		fc.far = 900
		add_child(fc)
	fc.fov = fov
	fc.look_at_from_position(a, b)
	fc.current = true
func s_close() -> void:
	await calm()
	var T = g.town
	g.hud.visible = false
	var b = T.horses[0]
	b.global_position = Vector3(72, .05, 40)
	b.face = PI
	tp(72, 41, 0)
	p.mount_up(b)
	await fr(30)
	eyecam(Vector3(75.4, 1.5, 37.6), Vector3(72, 1.1, 40), 45)
	await shot("c_horse")
	p.cam.current = true
	key("fwd")
	key("run")
	await fr(75)
	var h0: Vector3 = b.global_position
	eyecam(h0 + Vector3(3.8, .9, -2.8), h0 + Vector3(0, 1.1, 0), 50)
	await shot("c_gallop")
	p.ride_slash()
	await fr(13)
	h0 = b.global_position
	eyecam(h0 + Vector3(2.4, 1.6, -4.4), h0 + Vector3(0, 1.2, 0), 50)
	await shot("c_slash")
	key("fwd", false)
	key("run", false)
	p.cam.current = true
	# 말 탄 대원
	T.heat = 4
	p.inv = 999
	p.cam.current = true
	for i in 2:
		var gg = g.spawn("sh", Vector3(71 + i * 2, 0, 16), 0, false, false)
		gg.ride(T.add_horse(Vector3(71 + i * 2, .1, 12), 0))
		gg.fierce_to(99)
		gg.raise(false)
	await fr(64)
	await shot("c_riders")
	g.hud.visible = true
	print("riders y ", live().map(func(x): return x.global_position))

func s_rain() -> void:
	await calm()
	var T = g.town
	g.hud.visible = false
	# 불
	# 비
	T.rain_to = 1.0
	T.rain = 1.0
	T.wet = 1.0
	T.thunder = 99
	T.rfx.restart()
	tp(72, 40, 0)
	p.cam.current = true
	await fr(80)
	await shot("c_rain", 9)
	eyecam(Vector3(70.6, 1.1, 38), Vector3(73.5, .6, 28), 55)
	await fr(40)
	await shot("c_rain2", 9)
	g.hud.visible = true

func s_act() -> void:
	await calm()
	g.hud.fade = 0
	tp(72, 34, 0)
	for i in 3: g.spawn("sh", Vector3(71 + i, 0, 30.6 - (i % 2)), 0, false, false).fierce_to(99)
	for x in live(): x.raise(false)
	await fr(5)
	p.kick()
	await fr(16)
	eyecam(p.global_position + Vector3(3.6, 1.2, -1.2), p.global_position + Vector3(0, 1.0, -1.8), 55)
	await shot("a_kick")
	p.cam.current = true
	await calm()
	tp(72, 34, 0)
	var T = g.town
	T.heat = 4
	for i in 2:
		var gg = g.spawn("sh", Vector3(71 + i * 2, 0, 15), 0, false, false)
		gg.ride(T.add_horse(Vector3(71 + i * 2, .1, 15), 0))
		gg.fierce_to(99)
		gg.raise(false)
	await fr(75)
	await shot("a_riders")
