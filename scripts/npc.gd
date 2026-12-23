extends Node3D
## 마을 사람. 말을 걸고, 밀치고, 훔치고, 쫓기고, 신고하고, 맞서 싸운다
enum M {NORMAL, FLEE, COWER, REPORT, FIGHT, FLY, DOWN, UP, HANDS, GAWK, THIEF, DRUNK, SHOCK}
var role := "talk"
var pose := "Idle_Loop"
var model := "man"
var h: Human
var ag: NavigationAgent3D
var home := Vector3.ZERO
var hyaw := 0.0
var face := 0.0
var tx := Vector3.ZERO
var wait := 0.0
var talk := 0.0
var li := 0
var scripted := false
var umb: Node3D
var m: int = M.NORMAL
var mt := 0.0
var vel := Vector3.ZERO
var burning := false
var purse := 0
var brave := false
var robbed := false
var stripped := false
var hp := 2
var lv := 0
var foe = null
var acting := 0.0
var cool := 0.0
var temp := false
var col := Color.WHITE
var vic = null
var peak := 0.0
var gawk := Vector3.ZERO
var cower_only := false
const C := [Color(.16,.21,.32), Color(.30,.20,.14), Color(.20,.26,.18), Color(.36,.12,.10), Color(.34,.30,.24), Color(.12,.13,.16), Color(.45,.36,.16)]
const CW := [Color(.62,.25,.15), Color(.42,.14,.24), Color(.22,.30,.42), Color(.55,.45,.22), Color(.36,.42,.30), Color(.60,.40,.46)]
func _ready() -> void:
	h = Human.new()
	add_child(h)
	h.setup(model)
	if not scripted:
		col = CW[randi() % CW.size()] if model == "haru" else C[randi() % C.size()]
		h.tint(col, C[randi() % C.size()] * .7)
		h.scale = Vector3.ONE * randf_range(.95, 1.04)
		G.folk.append(self)
		purse = randi_range(2, 9)
		brave = model == "man" and randf() < .38 and role != "keeper"
	home = global_position
	hyaw = rotation.y
	face = hyaw
	rotation.y = 0
	h.rotation.y = face
	h.play(pose)
	h.ap.advance(randf() * 2.5)
	li = randi()
	if role == "walk":
		make_ag()
		if model == "haru" and randf() < .7: umbrella()
func umbrella() -> void:
	umb = load("res://art/bld/umbrella.glb").instantiate()
	umb.top_level = true
	add_child(umb)
	pose = "Walk_Umbrella"
func make_ag() -> void:
	if ag: return
	ag = NavigationAgent3D.new()
	ag.path_desired_distance = .7
	ag.target_desired_distance = .8
	add_child(ag)
func _exit_tree() -> void: G.folk.erase(self)
func is_down() -> bool: return m in [M.FLY, M.DOWN]
func busy() -> bool: return m != M.NORMAL
func center() -> Vector3: return global_position + Vector3(0, .3 if m == M.DOWN else 1.2, 0)
func say(k: String, d := 2.6) -> void:
	if G.player.global_position.distance_to(global_position) < 30: G.game.hud.bark(self, Story.LINES[k][randi() % Story.LINES[k].size()], d)
func speak() -> void:
	var L: Array = Story.LINES.get(role, Story.LINES.talk)
	li += 1
	G.game.hud.bark(self, L[li % L.size()], 3.6)
	Snd.ui("type", -2)
	talk = 3.2
func to(s: int, t := 0.0) -> void:
	m = s
	mt = t
	if umb and s != M.NORMAL and is_instance_valid(umb):
		umb.queue_free()
		umb = null
		if pose == "Walk_Umbrella": pose = "Walk_Formal_Loop"

# ── 손대기
func behind() -> bool:
	var v: Vector3 = G.player.global_position - global_position
	v.y = 0
	return v.normalized().dot(Vector3(sin(face), 0, cos(face))) < -.25
func prompt() -> String:
	if scripted or m == M.FLY: return ""
	if m == M.DOWN: return "" if robbed else "지갑을 뒤진다"
	if m == M.HANDS: return "" if robbed else "돈을 빼앗는다"
	if m == M.THIEF: return ""
	if vic == "victim" and G.game.town.purse_back > 0: return "지갑을 돌려준다"
	if m in [M.FLEE, M.REPORT, M.COWER]: return "붙잡아 막는다" if m == M.REPORT else ""
	if G.player.h.drawn and not G.game.chase: return "칼로 위협한다"
	if behind() and not robbed and role != "keeper": return "소매치기"
	return "말을 건다"
func use() -> void:
	match prompt():
		"지갑을 뒤진다", "돈을 빼앗는다":
			robbed = true
			G.player.reach(self, "PickUp_Table" if m != M.DOWN else "Fixing_Kneeling", .8)
			G.game.town.money(purse + (3 if m == M.HANDS else 0))
			G.game.town.crime("steal", global_position, 1)
			if m == M.HANDS: to(M.FLEE, 9)
		"지갑을 돌려준다":
			G.game.town.return_purse(self)
		"붙잡아 막는다":
			G.player.reach(self, "Shove", .5)
			knock(G.player.fdir() * 2.5 + Vector3(0, 1.5, 0), true, false)
			G.game.hud.say("입을 막았다", 1.0)
		"칼로 위협한다":
			if brave and randf() < .4: anger()
			else:
				to(M.HANDS, 7)
				say("beg")
			G.game.town.crime("threat", global_position, 1)
		"소매치기":
			G.player.reach(self, "Interact", .55)
			robbed = true
			if G.player.speed < 3.2 and randf() < .86:
				G.game.town.money(purse)
				get_tree().create_timer(randf_range(6, 12), false).timeout.connect(notice)
			else:
				say("caught")
				G.game.town.crime("steal", global_position, 1)
				if brave: anger()
				else: scare(G.player.global_position)
		"말을 건다":
			if m == M.NORMAL: speak()
func notice() -> void:
	if m == M.NORMAL and G.player.global_position.distance_to(global_position) < 40: say("robbed", 3)
func anger() -> void:
	foe = G.player
	make_ag()
	to(M.FIGHT, 14)
	say("angry")
func scare(from: Vector3, t := 9.0) -> void:
	if scripted or m in [M.FLY, M.DOWN, M.REPORT, M.THIEF, M.HANDS]: return
	if m != M.FLEE: if randf() < .45: say("scared")
	make_ag()
	gawk = from
	to(M.FLEE if not cower_only and randf() < .8 else M.COWER, randf_range(t * .7, t * 1.2))
	away(from)
func away(from: Vector3) -> void:
	var u := global_position - from
	u.y = 0
	u = u.normalized().rotated(Vector3.UP, randf_range(-.6, .6))
	var q := global_position + u * 26
	var bd := INF
	tx = q
	for w in G.game.WAY:
		if w.distance_to(global_position) > 8 and w.distance_to(from) > global_position.distance_to(from) and w.distance_to(q) < bd:
			bd = w.distance_to(q)
			tx = w
func report(level: int) -> void:
	if m in [M.FLY, M.DOWN, M.FIGHT, M.HANDS]: return
	lv = level
	make_ag()
	to(M.REPORT, 26)
	say("report")
## 날려 보낸다
func knock(v: Vector3, by_player := true, hurt := true) -> void:
	if scripted: return
	if hurt: hp -= 1
	vel = v
	peak = global_position.y
	if v.length() > .1: face = atan2(-v.x, -v.z)
	to(M.FLY)
	h.play("Death_Back", .06, 1.5, true)
	Snd.at("hurt", global_position, -3)
	if by_player and is_instance_valid(G.game.town.thief) and G.game.town.thief == self: G.game.town.thief_down()
func punched(dir: Vector3, hard: bool) -> void:
	hp -= 2 if hard else 1
	Snd.at("punch%d" % int(hard), center(), 3)
	FX.puff(get_parent(), center() + Vector3(0, .3, 0), Color(.8, .75, .7, .5), 5, 1.6, .06, .3)
	if hp <= 0 or hard:
		if hp <= 0: hp = 0
		knock(dir * (4.6 if hard else 3.2) + Vector3(0, 2.0, 0), true, false)
	else:
		acting = .5
		h.play("Hit_Head" if randf() < .5 else "Hit_Chest", .04, 1.2, true)
		if m == M.NORMAL:
			if brave: anger()
			else: scare(global_position - dir * 2)
func burn_tick(_d: float) -> void:
	if m in [M.FLY, M.DOWN]: return
	if m != M.FLEE: scare(global_position + Vector3(randf() - .5, 0, randf() - .5))
	mt = maxf(mt, 1)
	if randf() < .008:
		burning = false
		hp = 0
		knock(Vector3(0, 1, 0), false)
func ground_y() -> float:
	var r := G.ray(global_position + Vector3(0, .9, 0), global_position - Vector3(0, 14, 0))
	return r.position.y if r else City.height(global_position.x, global_position.z)

func _process(_d: float) -> void:
	if umb and is_instance_valid(umb):
		umb.visible = h.visible
		var x := h.hand_xf()
		umb.global_transform = Transform3D(Basis.from_euler(Vector3(.12, face, .10)), x.origin + Vector3(0, -.05, 0))
func _physics_process(d: float) -> void:
	if scripted: return
	var p = G.player
	var far: float = global_position.distance_to(p.global_position)
	h.visible = far < 75
	h.ap.active = far < 60
	if far > 95 and not m in [M.FLY, M.THIEF]:
		if temp and far > 110: queue_free()
		if m == M.REPORT: to(M.NORMAL)
		return
	talk -= d
	mt -= d
	acting -= d
	cool -= d
	match m:
		M.FLY: fly_tick(d); return
		M.DOWN:
			if mt <= 0:
				if hp <= 0 and stripped: return
				to(M.UP, 1.1)
				hp = 2
				h.play("LayToIdle", .25, 1.3, true)
			return
		M.UP:
			if mt <= 0:
				if brave and foe == null and randf() < .5: anger()
				else: scare(p.global_position)
			return
	if acting > 0: return
	match m:
		M.FLEE:
			if mt <= 0 and not burning: calm_down()
			elif go_to(tx, 5.4, d): away(gawk if gawk != Vector3.ZERO else p.global_position)
			h.play("Sprint_Loop", .2, .82)
		M.COWER:
			h.play("Cower_Loop", .2)
			if mt <= 0: calm_down()
		M.HANDS:
			turn(p.global_position, d)
			h.play("Hands_Up_Loop", .2)
			if mt <= 0 or far > 9 or not p.h.drawn: scare(p.global_position)
		M.GAWK:
			turn(gawk, d)
			h.play("Point_Loop" if (li % 3) == 0 and mt > 2 else "Idle_Talking_Loop", .25)
			if mt <= 0: calm_down()
		M.REPORT: report_tick(d)
		M.FIGHT: fight_tick(d)
		M.THIEF:
			if tx == Vector3.ZERO or global_position.distance_to(tx) < 2 or go_to(tx, 6.1, d): away(p.global_position)
			h.play("Sprint_Loop", .2, .95)
			if far > 80: queue_free()
		M.DRUNK:
			if tx == Vector3.ZERO or global_position.distance_to(tx) < 2: tx = G.game.WAY[randi() % G.game.WAY.size()]
			go_to(tx, .8, d)
			h.play("Drunk_Loop", .3, .9)
			if randf() < d * .05: say("drunk", 3)
			if randf() < d * .012: knock(Vector3(sin(face), 1, cos(face)), false, false)
		_: normal_tick(d, far)
func calm_down() -> void:
	gawk = Vector3.ZERO
	foe = null
	to(M.NORMAL)
	if role != "walk": 
		make_ag()
		role = "walk"
		pose = "Walk_Formal_Loop"
	tx = Vector3.ZERO
func turn(q: Vector3, d: float) -> void:
	var v := q - global_position
	face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * 6))
	h.rotation.y = face
func fly_tick(d: float) -> void:
	vel.y -= 17 * d
	peak = maxf(peak, global_position.y)
	var a := global_position + Vector3(0, .5, 0)
	var fl := Vector3(vel.x, 0, vel.z)
	if fl.length() > .2:
		var r := G.ray(a, a + fl.normalized() * (fl.length() * d + .35))
		if r:
			if fl.length() > 3.5:
				Snd.at("body", a, 2)
				FX.dust(get_parent(), r.position, 6)
			vel.x = 0
			vel.z = 0
	global_position += vel * d
	var g := ground_y()
	if global_position.y <= g + .02 and vel.y < 0:
		global_position.y = g
		if vel.y < -3: Snd.at("body", global_position, 0)
		vel.x = move_toward(vel.x, 0, d * 60)
		vel.z = move_toward(vel.z, 0, d * 60)
		vel.y = 0
		if Vector2(vel.x, vel.z).length() < .3:
			to(M.DOWN, 5.0 if hp > 0 else 38.0)
			if g < City.BED + .6: FX.splash(get_parent(), global_position)
	h.rotation.y = face
func report_tick(d: float) -> void:
	var b = null
	var bd := 90.0
	for g in G.guards:
		if g.dead or g.gone or g.boss: continue
		var D: float = g.global_position.distance_to(global_position)
		if D < bd:
			bd = D
			b = g
	if mt <= 0 or b == null:
		calm_down()
		return
	if bd < 4.0:
		G.game.hud.bark(self, "저기예요, 저 사람이에요!", 3)
		h.play("Point_Loop", .15)
		acting = 1.6
		turn(G.player.global_position, 1)
		G.game.town.reported(lv, b)
		gawk = G.player.global_position
		to(M.GAWK, 5)
		return
	go_to(b.global_position, 5.0, d)
	h.play("Sprint_Loop", .2, .78)
func fight_tick(d: float) -> void:
	if foe == null or not is_instance_valid(foe) or mt <= 0:
		calm_down()
		return
	var pl: bool = foe == G.player
	if not pl and foe.is_down():
		say("won")
		calm_down()
		return
	if pl and (G.player.h.drawn or G.player.st == G.player.S.DEAD):
		scare(G.player.global_position)
		return
	var v: Vector3 = foe.global_position - global_position
	v.y = 0
	turn(foe.global_position, d)
	if v.length() > 1.25:
		go_to(foe.global_position, 3.6, d)
		h.play("Jog_Fwd_Loop", .2, .85)
	elif cool <= 0:
		cool = randf_range(1.0, 1.9)
		acting = .55
		h.play("Punch_Cross" if randf() < .5 else "Melee_Hook", .08, 1.35, true)
		get_tree().create_timer(.27, false).timeout.connect(land_punch)
	else: h.play("Idle_Loop", .25)
func land_punch() -> void:
	if m != M.FIGHT or foe == null or not is_instance_valid(foe) or foe.global_position.distance_to(global_position) > 1.9: return
	if foe == G.player: G.player.punched(self)
	else: foe.punched(Vector3(sin(face), 0, cos(face)), randf() < .25)
func normal_tick(d: float, far: float) -> void:
	var p = G.player
	if G.game.chase and far < 13 and p.h.drawn and role != "keeper":
		scare(p.global_position)
		return
	if p.st == p.S.RIDE and p.mount and p.mount.sp > 7 and far < 7: # 말이 달려오면 비킨다
		var u: Vector3 = global_position - p.global_position
		var f: Vector3 = p.mount.fdir()
		var s := signf(f.cross(u).y)
		if u.normalized().dot(f) > .5:
			global_position += Vector3(f.z, 0, -f.x) * s * 4.2 * d
			if far < 5 and randf() < d * 2: say("dodge", 1.6)
	if talk > 0:
		if pose != "Sitting_Idle_Loop": turn(p.global_position, d)
		h.play("Idle_Talking_Loop" if pose != "Sitting_Idle_Loop" else "Sitting_Talking_Loop", .25)
		return
	if role == "walk" and ag:
		wait -= d
		if tx == Vector3.ZERO or global_position.distance_to(tx) < 1.8:
			var o: Array = G.game.WAY.filter(func(q): return q.distance_to(global_position) > 9 and q.distance_to(global_position) < 48)
			tx = o[randi() % o.size()] if o.size() else home
			wait = randf_range(0, 6)
		if wait > 0: h.play("Umbrella_Idle_Loop" if umb else "Idle_Loop", .3)
		else:
			if go_to(tx, 1.15, d): tx = Vector3.ZERO
			h.play(pose, .3, .9)
	else:
		face = lerp_angle(face, hyaw, minf(1, d * 4))
		h.rotation.y = face
		h.play(pose, .4)
## 도착했으면 true
func go_to(p: Vector3, sp: float, d: float) -> bool:
	make_ag()
	if ag.target_position.distance_to(p) > .6: ag.target_position = p
	if ag.is_navigation_finished(): return true
	var n := ag.get_next_path_position()
	var v := n - global_position
	v.y = 0
	if v.length() > .05:
		global_position += v.normalized() * sp * d
		face = lerp_angle(face, atan2(v.x, v.z), minf(1, d * (5 if sp < 2 else 10)))
	global_position.y = move_toward(global_position.y, maxf(City.height(global_position.x, global_position.z) if absf(global_position.x + 60) > 30 else n.y - .2, n.y - .35), d * maxf(3, sp))
	h.rotation.y = face
	return false
