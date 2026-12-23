extends CanvasLayer
var F: Font = load("res://fonts/SongMyung-Regular.ttf")
var FB: Font = load("res://fonts/GowunBatang-Bold.ttf")
var c: Control
var hurt := 0.0
var msg := ""
var mt := 0.0
var tip := ""
var tt := 0.0
var panel: Control
var mapv := false
var fade := 0.0
var bars := 0.0
var bk := 0.0
var edge := 0.0
var dlg := {}
var letter := ""
var lett := 0.0
var barks: Array = []
var chap := ["", ""]
var cht := 0.0
var mem := []
var memt := 0.0
var reds: Array = []
var kit := 0.0
var toasts: Array = []
var heat_fx := 0.0
var tags: Array = []
func toast(s: String) -> void:
	toasts.append({"s": s, "t": 2.6})
	if toasts.size() > 4: toasts.pop_front()
func mark(n, s: String, d: float) -> void: tags.append({"n": n, "s": s, "t": d})
func lantern(o: Vector2, k: float, r := 11.0) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a := i / 20.0 * TAU
		pts.append(o + Vector2(cos(a) * r * (.78 + .1 * absf(sin(a))), sin(a) * r * 1.18))
	c.draw_colored_polygon(pts, Color(.14, .13, .20, .85).lerp(Color(1, .26, .12), k))
	if k > .1: c.draw_circle(o, r * .45, Color(1, .82, .5, k))
	for y in [-1.22, 1.08]: c.draw_rect(Rect2(o + Vector2(-r * .42, y * r), Vector2(r * .84, 3)), Color(.05, .04, .06, .95))
	for y in [-.55, 0.0, .55]: c.draw_line(o + Vector2(-r * .72, y * r), o + Vector2(r * .72, y * r), Color(.1, .02, .02, .45), 1)
const INK := Color(.96,.93,.86)
const RED := Color(.86,.20,.14)
const FIRE := Color(1,.62,.26)
const MOON := Color(.62,.80,1.0)
func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_paint)
func say(s: String, d := 2.0) -> void:
	msg = s
	mt = d
func hint(s: String, d := 8.0) -> void:
	tip = s
	tt = d
func bark(n, s: String, d := 2.4) -> void:
	barks = barks.filter(func(b): return b.n != n)
	barks.append({"n": n, "p": Vector3.ZERO, "s": s, "t": d})
func bark_at(p: Vector3, s: String, d := 2.4) -> void: barks.append({"n": null, "p": p, "s": s, "t": d})
func warn(g, red: bool) -> void:
	if red: reds.append({"g": g, "t": .55})
func chapter(a: String, b: String) -> void:
	chap = [a, b]
	cht = 3.4
func memory(a: String, b: String, n: int) -> void:
	mem = [a, b, n]
	memt = 9.0
func _process(d: float) -> void:
	if Engine.time_scale > 0: d = minf(d / Engine.time_scale, .05)
	hurt = maxf(0, hurt - d * 1.3)
	edge = maxf(0, edge - d * 2.2)
	mt -= d
	tt -= d
	memt -= d
	if cht > 0:
		cht -= d
		if cht < .9: fade = move_toward(fade, 0, d * .8)
	else: fade = move_toward(fade, 0, d * .9)
	bk = lerpf(bk, bars, minf(1, d * 5))
	if dlg: dlg.k += d * 26
	lett += d
	for b in barks: b.t -= d
	barks = barks.filter(func(b): return b.t > 0 and (b.n == null or is_instance_valid(b.n)))
	for b in reds: b.t -= d
	reds = reds.filter(func(b): return b.t > 0 and is_instance_valid(b.g))
	kit += d
	heat_fx = maxf(0, heat_fx - d * .8)
	for b in toasts: b.t -= d
	toasts = toasts.filter(func(b): return b.t > 0)
	for b in tags: b.t -= d
	tags = tags.filter(func(b): return b.t > 0 and is_instance_valid(b.n) and b.n != null and not b.n.get("dead"))
	c.queue_redraw()
func txt(p: Vector2, s: String, sz: int, col := INK, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, f: Font = null) -> void:
	var q: Font = f if f else F
	if al == HORIZONTAL_ALIGNMENT_CENTER: p.x -= w / 2
	elif al == HORIZONTAL_ALIGNMENT_RIGHT: p.x -= w
	c.draw_string_outline(q, p, s, al, w, sz, 5, Color(.02,.03,.08,.75 * col.a))
	c.draw_string(q, p, s, al, w, sz, col)
func para(p: Vector2, s: String, sz: int, col: Color, w: float, f: Font, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_multiline_string_outline(f, p, s, al, w, sz, -1, 4, Color(.02,.03,.08,.7 * col.a), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	c.draw_multiline_string(f, p, s, al, w, sz, -1, col, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
func key(p: Vector2, k: String, s: String, a := 1.0) -> void:
	var w := FB.get_string_size(k, 0, -1, 17).x + 16
	var W := w + 10 + FB.get_string_size(s, 0, -1, 19).x
	var o := p - Vector2(W / 2, 0)
	c.draw_rect(Rect2(o - Vector2(10, 21), Vector2(W + 20, 31)), Color(.02,.03,.08,.55 * a))
	c.draw_rect(Rect2(o + Vector2(0, -17), Vector2(w, 23)), Color(INK, .92 * a))
	c.draw_string(FB, o + Vector2(8, 1), k, 0, -1, 17, Color(.05,.06,.12, a))
	c.draw_string(FB, o + Vector2(w + 10, 1), s, 0, -1, 19, Color(INK, a))
func at(cam: Camera3D, p: Vector3) -> Vector2: return Vector2(-999, -999) if cam.is_position_behind(p) else cam.unproject_position(p)
func _paint() -> void:
	var S := c.size
	var g = G.game
	if g == null: return
	if bk > .01:
		var bh := S.y * .105 * bk
		c.draw_rect(Rect2(0, 0, S.x, bh), Color.BLACK)
		c.draw_rect(Rect2(0, S.y - bh, S.x, bh + 1), Color.BLACK)
	_play(S, g)
	if fade > 0: c.draw_rect(Rect2(Vector2.ZERO, S), Color(0,0,0,fade))
	if cht > 0:
		var a := clampf(cht * 1.4, 0, 1) * clampf((3.4 - cht) * 1.6, 0, 1)
		txt(Vector2(S.x/2, S.y*.45), chap[0], 24, Color(FIRE, a), 1, 700, FB)
		txt(Vector2(S.x/2, S.y*.45 + 76), chap[1], 66, Color(INK, a), 1, 1200)
		return
	if dlg: _talk(S)
	if letter != "": _letter(S)
	if memt > 0: _memory(S)
func _talk(S: Vector2) -> void:
	var s: String = (dlg.t as String).substr(0, int(dlg.k))
	var w := minf(S.x * .66, 980)
	var x := (S.x - w) / 2
	var y := S.y * .775
	for i in 12: c.draw_rect(Rect2(0, S.y * .66 + i * S.y * .02, S.x, S.y), Color(0,0,.02,.055))
	if dlg.w != "":
		var wn: float = F.get_string_size(dlg.w, 0, -1, 30).x
		txt(Vector2(S.x/2, y - 22), dlg.w, 30, FIRE, 1, 400)
		c.draw_line(Vector2(S.x/2 - wn/2 - 46, y - 31), Vector2(S.x/2 - wn/2 - 14, y - 31), Color(FIRE,.6), 1.2, true)
		c.draw_line(Vector2(S.x/2 + wn/2 + 14, y - 31), Vector2(S.x/2 + wn/2 + 46, y - 31), Color(FIRE,.6), 1.2, true)
	para(Vector2(x, y + 22), s, 27, INK if dlg.w != "" else Color(.80,.86,.97), w, FB, HORIZONTAL_ALIGNMENT_CENTER)
	if s.length() >= (dlg.t as String).length(): txt(Vector2(S.x - 60, S.y - 34 + 4 * sin(kit * 4)), "▼", 17, Color(INK,.7), 2, 100)
func _letter(S: Vector2) -> void:
	var a := clampf(lett * 1.6, 0, 1)
	c.draw_rect(Rect2(Vector2.ZERO, S), Color(0,0,.02,.6 * a))
	var W := 560.0
	var L := letter.count("\n") + 1
	var H := minf(S.y * .84, 120.0 + L * 40)
	var o := Vector2((S.x - W) / 2, (S.y - H) / 2 + (1 - a) * 24)
	c.draw_rect(Rect2(o + Vector2(7, 10), Vector2(W, H)), Color(0,0,0,.45 * a))
	c.draw_rect(Rect2(o, Vector2(W, H)), Color(.90,.85,.73,a))
	for i in 5: c.draw_rect(Rect2(o + Vector2(W * i / 5.0, 0), Vector2(1.5, H)), Color(.55,.46,.33,.28 * a))
	c.draw_multiline_string(FB, o + Vector2(48, 78), letter, 0, W - 96, 22, -1, Color(.10,.08,.10,a), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	if lett > 1.4: txt(Vector2(S.x/2, o.y + H + 40), "왼쪽 클릭으로 접는다", 17, Color(INK,.7), 1, 400, FB)
func _memory(S: Vector2) -> void:
	var a := clampf(memt, 0, 1) * clampf((9 - memt) * 2, 0, 1)
	var o := Vector2(S.x - 480, 150)
	c.draw_rect(Rect2(o - Vector2(26, 44), Vector2(470, 178)), Color(.02,.03,.08,.70 * a))
	c.draw_rect(Rect2(o - Vector2(26, 44), Vector2(3, 178)), Color(FIRE, a))
	txt(o, mem[0], 28, Color(FIRE, a))
	txt(o + Vector2(420, 0), "%d/10" % mem[2], 18, Color(INK,.7 * a), 2, 100, FB)
	para(o + Vector2(0, 36), mem[1], 19, Color(INK, a), 415, FB)
func _play(S: Vector2, g) -> void:
	if g.state == "title": return
	if mapv:
		_map(S)
		return
	var p = G.player
	var cam: Camera3D = p.cam
	if g.state == "iai":
		if mt > 0: txt(Vector2(S.x/2, S.y*.27), msg, 44, Color(INK, clampf(mt*2.5,0,1)), 1, 900)
		if tt > 0: txt(Vector2(S.x/2, S.y*.95), tip, 20, Color(INK, clampf(tt*2,0,1)), 1, 1100, FB)
		_barks(cam)
		return
	if not g.state in ["play", "pause", "lost"]: return
	var ctr := S / 2
	if p.gaim and p.ctrl and p.st in [0, 1, 10, 11, 12] and p.item == null:
		var q := at(cam, p.gaim.p)
		var r := 13.0 + sin(kit * 7) * 1.5
		c.draw_arc(q, r, 0, TAU, 30, Color(0,0,0,.5), 5, true)
		c.draw_arc(q, r, 0, TAU, 30, MOON if not p.gaim.has("g") else FIRE, 2.4, true)
		c.draw_circle(q, 2.6, INK)
		txt(q + Vector2(24, 6), "G", 17, INK, 0, -1, FB)
	if hurt > 0 or p.hp == 1:
		var a := maxf(hurt * .55, (.16 + .06 * sin(Time.get_ticks_msec() * .006)) if p.hp == 1 else 0.0)
		for i in 14: c.draw_rect(Rect2(Vector2.ONE * i * 9, S - Vector2.ONE * i * 18), Color(.62,.03,.02,a * pow(1 - i / 14.0, 2)), false, 9)
	if edge > 0:
		for i in 12: c.draw_rect(Rect2(Vector2.ONE * i * 9, S - Vector2.ONE * i * 18), Color(.55,.78,1.0,edge * .30 * pow(1 - i / 12.0, 2)), false, 9)
	_barks(cam)
	for b in reds:
		var q := at(cam, b.g.eye() + Vector3(0, .55, 0))
		var k: float = b.t / .55
		c.draw_arc(q, 14 + 34 * k, 0, TAU, 36, Color(1,.22,.12, 1 - k * .5), 3.5, true)
		txt(q + Vector2(0, 11), "危", 32, Color(1,.30,.18), 1, 60)
	if g.state == "lost": return
	# 임무
	if not g.M.get("free", false):
		txt(Vector2(42,60), g.M.t if g.end_kind == "" else "새벽", 34)
		txt(Vector2(44,90), g.M.steps[g.step][1] if g.end_kind == "" else "등롱 가게의 등불을 켜라", 19, Color(INK,.82), 0, -1, FB)
	else:
		txt(Vector2(42,60), "밤거리", 34)
		txt(Vector2(44,90), "기억의 등불 %d/10   고양이 %d/%d" % [G.sv.mem.size(), G.sv.cats.size(), g.cats.size()], 19, Color(INK,.82), 0, -1, FB)
	var tw = g.town
	if tw.free:
		var hv: float = tw.heat
		for i in 5:
			var on := clampf(hv - i, 0, 1)
			if on > 0: on = 1.0
			if on > 0 and tw.cold > 2: on *= .55 + .45 * sin(kit * 8)
			lantern(Vector2(S.x - 52 - (4 - i) * 31, 56), on, 11.0 + (5 * heat_fx if i == int(ceil(hv)) - 1 else 0.0))
		if hv > 0:
			var tx_: String = "쫓는 눈이 있다" if tw.cold < 1 else "숨어 있어라" if p.look == tw.wanted_look else "다른 차림이다"
			txt(Vector2(S.x - 42, 98), tx_, 17, RED.lightened(.35) if tw.cold < 1 else INK, 2, 300, FB)
			if tw.cold >= 1: c.draw_rect(Rect2(S.x - 184, 106, 142 * (1 - tw.cold / tw.need), 3), FIRE)
	if p.look != "ren": txt(Vector2(112, S.y - 108), "변장: " + ("신센구미 대원" if p.look == "sh" else "마을 사람"), 15, Color(.85,.82,.65), 0, -1, FB)
	for i in toasts.size(): txt(Vector2(S.x - 42, S.y - 176 - (toasts.size() - 1 - i) * 26), toasts[i].s, 18, Color(1, .88, .62, clampf(toasts[i].t * 1.6, 0, 1)), 2, 460, FB)
	for b in tags:
		var tp: Vector3 = b.n.global_position + Vector3(0, 2.5, 0)
		if cam.is_position_behind(tp): continue
		var tu := cam.unproject_position(tp)
		var ta := clampf(b.t, 0, 1)
		txt(tu, b.s, 16, Color(FIRE, ta), 1, 260, FB)
		c.draw_colored_polygon(PackedVector2Array([tu + Vector2(-5, 7), tu + Vector2(5, 7), tu + Vector2(0, 14)]), Color(FIRE, ta))
	if p.lock and is_instance_valid(p.lock):
		var lu := at(cam, p.lock.center())
		for i in 4:
			var a := kit * .8 + i * PI / 2
			c.draw_arc(lu, 26, a, a + .8, 8, Color(1, .9, .75, .85), 2.2, true)
	if g.tl > 0: txt(Vector2(44,130), "%d:%02d" % [int(g.tl) / 60, int(g.tl) % 60], 34, RED if g.tl < 30 else FIRE)
	var gl: Vector3 = g.goal()
	if gl != Vector3.INF and g.wave < 0 and not (g.boss and is_instance_valid(g.boss) and g.boss.alert()):
		var q := gl + Vector3(0, 3.2, 0)
		var D: float = p.global_position.distance_to(gl)
		if D > 6:
			var v := cam.unproject_position(q)
			if cam.is_position_behind(q): v = Vector2(S.x - v.x, S.y * .84)
			v = v.clamp(Vector2(130,150), S - Vector2(130,170))
			c.draw_colored_polygon(PackedVector2Array([v+Vector2(0,-9),v+Vector2(7,0),v+Vector2(0,9),v+Vector2(-7,0)]), FIRE)
			txt(v + Vector2(0,32), "%s  %dm" % [City.PLACES[g.M.steps[g.step][0]][0] if g.end_kind == "" else "등롱 가게", int(D)], 17, Color(1,.88,.68), 1, 260, FB)
	# 체력: 불꽃
	for i in p.mhp:
		var o := Vector2(112 + i * 25, S.y - 58)
		var on: bool = i < p.hp
		var fl := PackedVector2Array()
		for k in 17:
			var a := k / 16.0 * TAU
			var r := 8.0 * (1 - .35 * cos(a))
			fl.append(o + Vector2(sin(a) * r * .8, cos(a) * r - (9 * pow(maxf(0, -cos(a)), 4))))
		c.draw_colored_polygon(fl, FIRE if on else Color(.2,.21,.32,.8))
		if on: c.draw_circle(o + Vector2(0,3), 3.2, Color(1,.93,.72))
	# 달: 밝기가 차오르고, 둘레로 기가 찬다
	var mo := Vector2(70, S.y - 72)
	var L: float = p.light * (.65 if p.crouch else 1.0)
	c.draw_circle(mo, 24, Color(.10,.12,.24,.85))
	var k0 := clampf(L, 0, 1)
	var pg := PackedVector2Array()
	for k in 17:
		var a := -PI/2 + PI * k / 16
		pg.append(mo + Vector2(cos(a), sin(a)) * 21)
	for k in 17:
		var a := PI/2 - PI * k / 16
		pg.append(mo + Vector2(cos(a) * (1 - 2 * k0), sin(a)) * 21)
	if k0 > .03: c.draw_colored_polygon(pg, Color(1,.94,.76))
	c.draw_arc(mo, 30, 0, TAU, 48, Color(.12,.14,.28,.85), 5, true)
	var kk: float = p.ki / 100.0
	var full := kk >= 1
	if kk > .01: c.draw_arc(mo, 30, -PI/2, -PI/2 + TAU * kk, 48, MOON.lightened(.25 + .25 * sin(kit * 7)) if full else MOON.darkened(.1), 5.5 if full else 4.0, true)
	txt(Vector2(112, S.y - 84), "V  월광참" if full else "쫓기는 중" if g.chase else "숨었다" if p.hidden else "어둠 속" if L < .2 else "희미하게 보임" if L < .5 else "환히 드러남", 19, MOON.lightened(.3) if full else RED.lightened(.25) if g.chase else INK)
	if p.cloak > 0: txt(Vector2(112, S.y - 108), "어둠빛 옷감  %d초" % int(p.cloak), 15, Color(.72,.70,.95), 0, -1, FB)
	# 도구
	var it := [["수리검","F",p.shu],["돌","Q",p.stones],["연막","R",p.smk]]
	for i in 3:
		var y := S.y - 104 + i * 31
		txt(Vector2(S.x - 42, y), str(it[i][2]), 25, INK if it[i][2] > 0 else Color(INK,.35), 2, 60)
		txt(Vector2(S.x - 84, y - 2), "%s  %s" % [it[i][1], it[i][0]], 17, Color(INK,.75), 2, 160, FB)
	txt(Vector2(S.x - 42, S.y - 138), "%d냥" % G.sv.yen, 18, Color(1,.85,.5), 2, 160, FB)
	# 경비의 시선
	for e in G.guards:
		if not is_instance_valid(e) or e.dead or e.gone or (e.met < .05 and not e.alert()): continue
		var w: Vector3 = e.global_position - p.global_position
		if w.length() > 75: continue
		var a: float = atan2(w.x, w.z) - (p.cam_yaw + PI)
		a = -a - PI / 2
		var R := minf(S.x, S.y) * .27
		var al := clampf(1.3 - w.length() / 60, .25, 1)
		var col: Color = RED if e.alert() else Color(1,.86,.5)
		if not e.alert() or w.length() > 5:
			c.draw_arc(ctr, R, a - .13, a + .13, 14, Color(0,0,0,.35 * al), 8, true)
			c.draw_arc(ctr, R, a - .13 * e.met, a + .13 * e.met, 14, Color(col, al), 5, true)
		var hp3: Vector3 = e.global_position + Vector3(0, 2.15, 0)
		if not cam.is_position_behind(hp3) and w.length() < 40 and G.see(cam.global_position, hp3):
			var u := cam.unproject_position(hp3)
			if e.alert():
				if e.stun > 0: txt(u, "◇", 30, Color(.7,.92,1), 1, 40)
				elif w.length() > 6: txt(u, "!", 28, col, 1, 40)
			else: txt(u, "?", 18 + int(14 * e.met), Color(col, .4 + .6 * e.met), 1, 40)
	c.draw_circle(ctr, 2, Color(1,1,1,.45))
	# 할 수 있는 일
	if p.ctrl:
		var sg = p.stealth_target() if p.st == p.S.MOVE else null
		var fg = p.finish_target() if sg == null and p.st in [p.S.MOVE, p.S.ATTACK, p.S.BLOCK] else null
		if sg or fg:
			var u := at(cam, (sg if sg else fg).global_position + Vector3(0, 1.3, 0))
			c.draw_arc(u, 17 + (3 * sin(kit * 12) if fg else 0.0), 0, TAU, 28, RED, 3, true)
			key(u + Vector2(0, 50), "왼쪽 클릭", "암살" if sg else ("연참" if p.chain > 0 else "처형"))
		elif p.st == p.S.RIDE: key(Vector2(S.x/2, S.y * .80), "E", "내린다")
		elif g.near and g.state == "play": key(Vector2(S.x/2, S.y * .70), "E", g.near.txt)
		elif p.st == p.S.HIDE: key(Vector2(S.x/2, S.y * .70), "왼쪽 클릭", "지나가는 자를 끌어들인다")
		elif not g.chase and g.iai_group().size(): key(Vector2(S.x/2, S.y * .70), "X", "일섬 승부")
	if p.ctrl and p.st == p.S.MOVE and not p.item:
		var sb = p.strip_target()
		if sb: key(Vector2(S.x/2, S.y * .70 + 40), "T", "제복을 입는다" if sb.get("model") == null or sb.model == "sh" else "옷을 뺏어 입는다")
	if g.link >= 2: txt(Vector2(S.x - 60, S.y * .42), "%d연참" % g.link, 40 + mini(16, g.link * 4), Color(FIRE, clampf(g.linkt, 0, 1)), 2, 400)
	if mt > 0: txt(Vector2(S.x/2, S.y*.27), msg, 44, Color(INK, clampf(mt*2.5,0,1)), 1, 900)
	if tt > 0: txt(Vector2(S.x/2, S.y-150), tip, 21, Color(INK, clampf(tt*2,0,1)), 1, 1100, FB)
	if g.boss and is_instance_valid(g.boss) and g.boss.alert() and not g.boss.dead:
		var n: int = g.boss.hpm
		txt(Vector2(S.x/2, S.y-88), "소마" if g.boss.kind == "soma" else "신센구미 조장", 26, INK, 1, 400)
		for i in n: c.draw_rect(Rect2(S.x/2 - n * 34 + i*68 + 3, S.y-74, 62, 6), RED if i < g.boss.hpb else Color(.2,.2,.3,.8))
	if g.wave >= 0: txt(Vector2(S.x/2, 62), "남은 적  %d" % G.guards.filter(func(e): return is_instance_valid(e) and not e.dead).size(), 24, INK, 1, 400)
func _barks(cam: Camera3D) -> void:
	for b in barks:
		var q: Vector3 = b.p if b.n == null else b.n.global_position + Vector3(0, 2.15 if b.n.get("pose") == null or not String(b.n.pose).contains("Si") else 1.7, 0)
		var D := cam.global_position.distance_to(q)
		if D > 32 or cam.is_position_behind(q): continue
		var u := cam.unproject_position(q)
		var sz := int(clampf(23 - D * .35, 15, 22))
		var w := FB.get_string_size(b.s, 0, -1, sz).x
		var a := clampf(b.t * 2, 0, 1)
		c.draw_rect(Rect2(u - Vector2(w/2 + 10, sz + 5), Vector2(w + 20, sz + 14)), Color(.02,.03,.08,.55 * a))
		c.draw_string(FB, u - Vector2(w/2, 0), b.s, 0, -1, sz, Color(INK, a))
func _map(S: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, S), Color(.03,.04,.09,.9)); var W = City.X1 - City.X0; var H = City.Z1 - City.Z0; var k = minf((S.x - 120) / W, (S.y - 130) / H); var o = (S - Vector2(W, H) * k) / 2 + Vector2(0,14); var f = func(x: float, z: float) -> Vector2: return o + Vector2(x - City.X0, z - City.Z0) * k
	c.draw_rect(Rect2(o, Vector2(W,H) * k), Color(.80,.72,.56)); c.draw_rect(Rect2(f.call(City.RV0, City.Z0), Vector2(60, H) * k), Color(.35,.52,.62))
	for h in G.game.world.get_node("Houses").get_children():
		if not String(h.name).begins_with("machiya"): continue
		var a: Vector3 = h.global_transform * Vector3(-3.4,0,0); var b: Vector3 = h.global_transform * Vector3(3.4,0,-11); if a.z < City.Z0 or a.z > City.Z1: continue
		c.draw_rect(Rect2(f.call(minf(a.x,b.x), minf(a.z,b.z)), Vector2(absf(a.x-b.x), absf(a.z-b.z)) * k), Color(.42,.35,.30))
	for z in [-90.0, 0.0]: c.draw_rect(Rect2(f.call(-91, z - 3.5), Vector2(62,7) * k), Color(.55,.24,.14))
	for r in [[-150,-70,39,57,Color(.24,.42,.33)],[77.6,-83.4,39.4,35,Color(.62,.18,.13)],[134,-38,78,76,Color(.68,.50,.22)],[186,74,20,20,Color(.68,.50,.22)]]: c.draw_rect(Rect2(f.call(r[0],r[1]), Vector2(r[2],r[3]) * k), Color(r[4], .75))
	for n in City.PLACES: var q: Vector3 = City.PLACES[n][1]; if n in ["hana","south"]: txt(f.call(q.x, q.z), City.PLACES[n][0], 18, INK, 1, 200, FB)
	for n in ["tosa","tower","shrine","ikeda","mibu","sanjo","shijo"]: var q: Vector3 = City.PLACES[n][1]; txt(f.call(q.x - (36 if n in ["sanjo","shijo"] else 0), q.z + (0 if n != "sanjo" else 0)), City.PLACES[n][0], 19, INK, 1, 220, FB)
	for m in G.game.mems.size():
		var q: Vector3 = G.game.mems[m].global_position; var on: bool = m in G.game.saved("mem"); c.draw_circle(f.call(q.x, q.z), 6, Color(.1,.05,.02)); c.draw_circle(f.call(q.x, q.z), 4.4, FIRE if on else Color(.75,.72,.66))
	for q in G.game.bells: var u2: Vector2 = f.call(q.x, q.z); c.draw_rect(Rect2(u2 - Vector2(5,5), Vector2(10,10)), Color(.2,.12,.08)); c.draw_rect(Rect2(u2 - Vector2(3,3), Vector2(6,6)), Color(.85,.65,.25))
	for i in 3: txt(Vector2(S.x/2 - 300 + i * 230, S.y - 22), ["● 기억의 등불 %d/10" % G.sv.mem.size(), "■ 망루와 종", "고양이 %d/%d" % [G.sv.cats.size(), G.game.cats.size()]][i], 17, Color(INK,.85), 0, -1, FB)
	var gl: Vector3 = G.game.goal(); if gl != Vector3.INF: c.draw_circle(f.call(gl.x, gl.z), 10, INK); c.draw_circle(f.call(gl.x, gl.z), 7, RED)
	var pp: Vector3 = G.player.global_position; var a = Vector2(-sin(G.player.yaw), -cos(G.player.yaw)); var u: Vector2 = f.call(pp.x, pp.z); c.draw_colored_polygon(PackedVector2Array([u + a*17, u - a*9 + a.orthogonal()*10, u - a*9 - a.orthogonal()*10]), Color(.10,.22,.62)); txt(Vector2(S.x/2, 52), "교토  (M으로 닫기)", 28, INK, 1, 500)
func close() -> void: if panel: panel.queue_free(); panel = null
func btn(s: String, f: Callable, main := true, w := 0) -> Button:
	var b = Button.new(); b.text = s; b.add_theme_font_override("font", FB); b.add_theme_font_size_override("font_size", 22); b.custom_minimum_size = Vector2(w, 54); b.pressed.connect(func(): Snd.koto(6, -8); f.call())
	for q in [["normal", 1.0],["hover",1.25],["pressed",.85],["focus",1.25]]:
		var x = StyleBoxFlat.new(); x.bg_color = (Color(.72,.14,.10) if main else Color(.13,.16,.32,.92)) * q[1]; x.bg_color.a = .95; x.set_content_margin_all(14); x.content_margin_left = 26; x.content_margin_right = 26; x.set_corner_radius_all(3); if q[0] == "focus": x.set_border_width_all(2); x.border_color = FIRE
		b.add_theme_stylebox_override(q[0], x)
	for q in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(q, INK)
	return b
func lab(s: String, sz: int, f: Font = null, w := 0) -> Label:
	var l = Label.new(); l.text = s; l.add_theme_font_override("font", f if f else F); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", INK); l.add_theme_color_override("font_shadow_color", Color(0,0,.03,.8)); l.add_theme_constant_override("shadow_offset_y", 2)
	if w: l.custom_minimum_size.x = w; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
func show_panel(title: String, body: String, btns: Array, ups := [], big := false) -> void:
	close(); panel = Control.new(); panel.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(panel)
	var bg = TextureRect.new(); var gt = GradientTexture2D.new(); var gr = Gradient.new(); gr.colors = PackedColorArray([Color(.015,.022,.06,.93),Color(.015,.022,.06,.0 if big else .72)]); gt.gradient = gr; gt.fill_to = Vector2(.72,0) if big else Vector2(1,0); bg.texture = gt; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(bg)
	var v = VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER_LEFT); v.position = Vector2(110, 0); v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.offset_left = 110; v.add_theme_constant_override("separation", 20); panel.add_child(v); v.add_child(lab(title, 124 if big else 60)); v.add_child(lab(body, 21, FB, 640))
	if ups.size():
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
		for q in ups: var b = btn("%s\n\n%s" % [q[0], q[1]], q[2], false, 280); b.custom_minimum_size.y = 150; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_child(b)
	var r = HBoxContainer.new(); r.add_theme_constant_override("separation", 12); v.add_child(r); var first = true
	for q in btns: var b = btn(q[0], q[1], first); r.add_child(b); if first: b.grab_focus.call_deferred(); first = false
	if big:
		var gl = GridContainer.new(); gl.columns = 4; gl.add_theme_constant_override("h_separation", 22); gl.add_theme_constant_override("v_separation", 5); v.add_child(gl)
		for q in ["WASD  Shift","이동, 질주 (난간·벽·지붕 틈을 알아서 넘는다)","왼쪽 클릭","주먹 또는 칼 · 누르면 강공 · 무너지면 처형","Space  C","점프·매달리기·다이브, 웅크리기·미끄러지기","오른쪽 클릭","받아치기 (직후 왼쪽 클릭이면 반격)","E  T","상호작용, 쓰러진 사람 옷 뺏기","Z  Ctrl","발차기, 구르기","G  B","갈고리, 말 부르기","H  Tab","칼 뽑기·넣기, 상대 고정","V  X","월광참, 일섬 승부","F  Q  R","수리검, 돌, 연막","M","지도","Esc","멈춤"]: var l = lab(q, 15, FB); l.modulate.a = .72 if gl.get_child_count() % 2 else 1.0; gl.add_child(l)
