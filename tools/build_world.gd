extends SceneTree
## 거리 전체를 조립해 res://world.scn 으로 굽는다. godot --headless --path . -s tools/build_world.gd
const B := "res://art/bld/"
var wr: Node3D; var rng := RandomNumberGenerator.new(); var cache := {}; var lamps: Node3D; var cb := {}; var bodies: Node3D; var houses: Node3D; var veg: Node3D; var propn: Node3D
var used: Array[Rect2] = []; var occ: Array = []; var homes: Array = []; var marks: Node3D; var rsv: Array = []
const W := {"a": 5.7, "b": 7.6, "c": 5.7, "d": 9.5, "e": 7.6, "f": 7.6}
const H := {"a": 4.75, "b": 5.6, "c": 5.5, "d": 4.9, "e": 5.9, "f": 4.8}
const H1 := {"a": 2.75, "b": 2.85, "c": 2.75, "d": 2.85, "e": 2.75, "f": 2.75}
func inst(n: String, p: Vector3, yaw := 0.0, par: Node = null, s := 1.0) -> Node3D:
	if not cache.has(n): cache[n] = load(B + n + ".glb")
	var i: Node3D = cache[n].instantiate(); (par if par else houses).add_child(i); i.owner = wr; i.name = "%s_%d" % [n, i.get_index()]
	i.position = p; i.rotation.y = yaw; i.scale = Vector3.ONE * s
	return i
func shape(sh: Shape3D, xf: Transform3D) -> void:
	var ce := Vector2i(floori(xf.origin.x / 50), floori(xf.origin.z / 50)); if not cb.has(ce): var sb := StaticBody3D.new(); bodies.add_child(sb); sb.owner = wr; sb.name = "C%d" % sb.get_index(); cb[ce] = sb
	var c := CollisionShape3D.new(); c.shape = sh; cb[ce].add_child(c); c.owner = wr; c.transform = xf
func bbox(c: Vector3, sz: Vector3, xf := Transform3D()) -> void:
	var b := BoxShape3D.new(); b.size = sz; shape(b, xf * Transform3D(Basis(), c))
func hull(pts: PackedVector3Array, xf := Transform3D()) -> void:
	var h := ConvexPolygonShape3D.new(); h.points = pts; shape(h, xf)
func roof(xf: Transform3D, x0: float, x1: float, z0: float, z1: float, y: float, sl: float) -> void:
	var zm := (z0 + z1) / 2; var r := y + (z1 - z0) / 2 * sl
	hull(PackedVector3Array([Vector3(x0,y-.12,z0),Vector3(x1,y-.12,z0),Vector3(x0,y-.12,z1),Vector3(x1,y-.12,z1),Vector3(x0,y,z0),Vector3(x1,y,z0),Vector3(x0,y,z1),Vector3(x1,y,z1),Vector3(x0,r,zm),Vector3(x1,r,zm)]), xf)
func lamp(p: Vector3, kind: String, rot := 0.0, on := true) -> void:
	if kind == "andon": occupy(p.x, p.z, .5)
	var l: Node3D = load("res://scripts/lamp.gd").new(); l.name = "L%d" % lamps.get_child_count(); l.kind = kind; l.start_on = on; lamps.add_child(l); l.owner = wr; l.position = p; l.rotation.y = rot
var prox := {}
## 달그림자용 단순 형상
func proxy(t: String, w: float, h: float) -> Mesh:
	if prox.has(t): return prox[t]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := func(p: Array, f: Array): for q in f: for k in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3.UP); st.add_vertex(p[q[k]])
	var F := [[0,1,2,3],[7,6,5,4],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]]; var a := w / 2 - .05
	solid.call([Vector3(-a,0,-.3),Vector3(a,0,-.3),Vector3(a,0,-10.9),Vector3(-a,0,-10.9),Vector3(-a,h,-.3),Vector3(a,h,-.3),Vector3(a,h,-10.9),Vector3(-a,h,-10.9)], F)
	var y: float = H1[t] + .5; solid.call([Vector3(-a,y-.45,1.0),Vector3(a,y-.45,1.0),Vector3(a,y-.1,-.4),Vector3(-a,y-.1,-.4),Vector3(-a,y-.38,1.0),Vector3(a,y-.38,1.0),Vector3(a,y,-.4),Vector3(-a,y,-.4)], F)
	var b := w / 2 + .38; var r := h + 5.5 * .48 + .1
	for s in [[.88, -5.5], [-5.5, -11.88]]: var y0: float = h - .2 if s[0] > 0 else r; var y1: float = r if s[0] > 0 else h - .2; solid.call([Vector3(-b,y0-.08,s[0]),Vector3(b,y0-.08,s[0]),Vector3(b,y1-.08,s[1]),Vector3(-b,y1-.08,s[1]),Vector3(-b,y0,s[0]),Vector3(b,y0,s[0]),Vector3(b,y1,s[1]),Vector3(-b,y1,s[1])], F)
	var m := StandardMaterial3D.new(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; st.set_material(m); prox[t] = st.commit(); return prox[t]
func machiya(t: String, p: Vector3, yaw: float, lit := 0.45) -> void:
	var i := inst("machiya_" + t, p, yaw); var w: float = W[t]; var h: float = H[t]; var xf := i.transform
	homes.append([xf, w, h]); bbox(Vector3(0, h / 2 - 1.0, -5.5), Vector3(w, h + 2.0, 11), xf)
	roof(xf, -w/2-.38, w/2+.38, -11.9, .9, h - .16, .48)
	var oc := OccluderInstance3D.new(); var ob := BoxOccluder3D.new(); ob.size = Vector3(w - .2, h + .6, 9.5); oc.occluder = ob; houses.add_child(oc); oc.owner = wr; oc.transform = xf * Transform3D(Basis(), Vector3(0, h / 2, -5.5))
	for mi in i.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.owner = wr if mi.owner == null else mi.owner
	wr.set_editable_instance(i, true)
	var px := MeshInstance3D.new(); px.mesh = proxy(t, w, h); px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; houses.add_child(px); px.name = "shadow_%d" % px.get_index(); px.owner = wr; px.transform = xf
	var y: float = H1[t] + .55
	hull(PackedVector3Array([Vector3(-w/2-.1,y,0),Vector3(w/2+.1,y,0),Vector3(-w/2-.1,y-.42,1.08),Vector3(w/2+.1,y-.42,1.08),Vector3(-w/2-.1,y-.25,0),Vector3(w/2+.1,y-.25,0),Vector3(-w/2-.1,y-.54,1.08),Vector3(w/2+.1,y-.54,1.08)]), xf)
	for c in i.find_children("LAMP*", "", true, false):
		if t != "f" and rng.randf() < lit: lamp(xf * (c as Node3D).position, "chochin", yaw)
	used.append(Rect2(Vector2((xf * Vector3(0,0,-5.5)).x - 7, (xf * Vector3(0,0,-5.5)).z - 7), Vector2(14, 14)))
	if rng.randf() < .16:
		var s := -1.0 if rng.randf() < .5 else 1.0; var pn: String = ["oke", "barrel", "crate", "bench", "sign"][rng.randi() % 5]; var q := xf * Vector3(s * (w / 2 - .7), 0, .62 if pn != "sign" else .5)
		inst(pn, Vector3(q.x, City.height(q.x, q.z), q.z), yaw, propn); if pn == "bench": bbox(Vector3(0, .5, 0), Vector3(.8, 1.0, .6), Transform3D(Basis(Vector3.UP, yaw), Vector3(q.x, City.height(q.x, q.z), q.z)))
## a→b 로 집을 채운다. yaw는 정면(+z)이 향하는 방향
func occupy(x: float, z: float, rad: float) -> void: occ.append(Vector3(x, z, rad))
func free_at(x: float, z: float, rad: float) -> bool:
	for o in occ: if Vector2(o.x - x, o.y - z).length() < o.z + rad: return false
	for h in homes:
		var q: Vector3 = h[0].affine_inverse() * Vector3(x, 0, z)
		if absf(q.x) < h[1] / 2 + rad * .6 and q.z < .25 + rad * .5 and q.z > -11.2 - rad * .6: return false
	return true
## 그 자리 지붕 높이 (없으면 -1)
func surf(x: float, z: float) -> float:
	for h in homes:
		var q: Vector3 = h[0].affine_inverse() * Vector3(x, h[0].origin.y, z)
		if absf(q.x) < h[1] / 2 + .2 and q.z < .85 and q.z > -11.85: return h[0].origin.y + h[2] - .16 + (6.4 - absf(q.z + 5.5)) * .48
	return -1.0
func mark(k: String, p: Vector3, yaw := 0.0, m := {}) -> void:
	var n := Marker3D.new(); marks.add_child(n); n.owner = wr; n.name = "%s_%d" % [k, n.get_index()]; n.position = p; n.rotation.y = yaw; n.set_meta("k", k)
	for q in m: n.set_meta(q, m[q])
func prop(n: String, x: float, z: float, yaw: float, col := Vector3.ZERO, rad := .7, y := INF, vis := 85.0) -> Node3D:
	var p := Vector3(x, City.height(x, z) if y == INF else y, z); var i := inst(n, p, yaw, propn)
	for m in i.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = vis; m.owner = wr
	wr.set_editable_instance(i, true)
	if col != Vector3.ZERO: bbox(Vector3(0, col.y / 2, 0), col, i.transform)
	occupy(x, z, rad)
	for c in i.find_children("LAMP*", "", true, false): lamp(i.transform * (c as Node3D).position, "chochin", yaw)
	return i
func shop(kind: String, p: Vector3, yaw: float) -> void:
	var i := inst("shop_" + kind, p, yaw); var xf := i.transform; var w := 7.6; var h := 5.7
	homes.append([xf, w, h]); used.append(Rect2(Vector2((xf * Vector3(0,0,-5.5)).x - 7, (xf * Vector3(0,0,-5.5)).z - 7), Vector2(14, 14)))
	for mi in i.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.owner = wr
	wr.set_editable_instance(i, true)
	var px := MeshInstance3D.new(); px.mesh = proxy("b", w, h); px.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; houses.add_child(px); px.name = "shadow_%d" % px.get_index(); px.owner = wr; px.transform = xf
	bbox(Vector3(0, h / 2, -8.1), Vector3(w, h, 5.8), xf); bbox(Vector3(0, 4.35, -2.6), Vector3(w, 2.75, 5.2), xf); bbox(Vector3(0, .25, -3.15), Vector3(w, .6, 4.2), xf); bbox(Vector3(0, .05, -.5), Vector3(w, .26, 1.2), xf)
	for s in [-1, 1]: bbox(Vector3(s * (w / 2 - .06), 1.5, -2.6), Vector3(.16, 3, 5.2), xf); bbox(Vector3(s * (w / 2 - .32), 1.2, -2.6), Vector3(.45, 2.2, 3.4), xf)
	bbox(Vector3(0, 1.5, 0), Vector3(.16, 3, .16), xf)
	if kind == "soba": bbox(Vector3(-1.0, .6, -1.05), Vector3(4.2, 1.0, .55), xf)
	roof(xf, -w/2-.38, w/2+.38, -11.9, .9, h - .16, .48); var y := 3.5
	hull(PackedVector3Array([Vector3(-w/2-.1,y,0),Vector3(w/2+.1,y,0),Vector3(-w/2-.1,y-.42,1.08),Vector3(w/2+.1,y-.42,1.08),Vector3(-w/2-.1,y-.25,0),Vector3(w/2+.1,y-.25,0),Vector3(-w/2-.1,y-.54,1.08),Vector3(w/2+.1,y-.54,1.08)]), xf)
	for c in i.find_children("LAMP*", "", true, false): lamp(xf * (c as Node3D).position, "chochin", yaw)
	lamp(xf * Vector3(0, 2.35, -2.4), "room"); mark("keeper", xf * Vector3(0, .57, -2.9) if kind != "soba" else xf * Vector3(-1.0, .57, -1.9), yaw, {"shop": kind})
func row(a: Vector2, b: Vector2, yaw: float, lit := .45, shops := []) -> void:
	var L := a.distance_to(b); var d := (b - a) / L; var t := 0.0
	while L - t > 5.8:
		var ty: String = ["a","b","c","d","e","f","b","a","e"][rng.randi() % 9]
		if W[ty] > L - t: ty = "a"
		if W[ty] > L - t: break
		var c: Vector2 = a + d * (t + W[ty] / 2); var hit := 0.0
		for q in rsv:
			var g0: float = (Vector2(q.x, q.z) - a).dot(d); var off := absf((Vector2(q.x, q.z) - a).dot(Vector2(-d.y, d.x)))
			if off < 9 and absf(g0 - (t + W[ty] / 2)) < W[ty] / 2 + 3.95: hit = g0 + 3.98
		if hit > 0: t = hit; continue
		t += W[ty] + .16
		if rng.randf() < .13 and L - t > 8: t += 1.9
		var f := Vector2(sin(yaw), cos(yaw)); var g := minf(City.height(c.x, c.y), City.height(c.x - f.x * 3, c.y - f.y * 3))
		for q in [-.5, .5]: var e: Vector2 = c + d * W[ty] * q; g = minf(g, City.height(e.x, e.y) + .12)
		if W[ty] == 7.6 and shops.size() and rng.randf() < .42: shop(shops[rng.randi() % shops.size()], Vector3(c.x, g, c.y), yaw)
		else: machiya(ty, Vector3(c.x, g, c.y), yaw, lit)
func tree(n: String, x: float, z: float, s := 1.0, y := INF) -> void:
	if not free_at(x, z, .8): return
	occupy(x, z, .9); var p := Vector3(x, City.height(x, z) if y == INF else y, z); inst(n, p, rng.randf() * TAU, veg, s * rng.randf_range(.88, 1.15)); bbox(Vector3(0, 1.2, 0), Vector3(.4, 2.4, .4), Transform3D(Basis(), p))
func kura(x: float, z: float, yaw: float) -> void:
	occupy(x - sin(yaw) * 3.75, z - cos(yaw) * 3.75, 5.0)
	var i := inst("kura", Vector3(x, City.height(x, z), z), yaw); bbox(Vector3(0, 2.3, -3.75), Vector3(6.2, 4.8, 7.7), i.transform); roof(i.transform, -3.4, 3.4, -8.05, .55, 4.62, .56)
func fill(x0: float, z0: float, x1: float, z1: float, n: int) -> void:
	for k in n:
		var x := rng.randf_range(x0 + 2, x1 - 2); var z := rng.randf_range(z0 + 2, z1 - 2); tree(["pine_a", "sakura_b", "pine_a", "sakura_a"][rng.randi() % 4], x, z, .75)
func walls(x0: float, z0: float, x1: float, z1: float, gates: Array) -> void:
	## gates: [변, 위치] 변 0=북 1=동 2=남 3=서
	for side in 4:
		var hz := side % 2 == 0; var L := x1 - x0 if hz else z1 - z0; var n := int(round(L / 4.0)); var st := L / n; var fx := z0 if side == 0 else z1 if side == 2 else x1 if side == 1 else x0
		for i in n:
			var u := (x0 if hz else z0) + st * (i + .5); var skip := false
			for g in gates: if g[0] == side and absf(u - g[1]) < 3.6: skip = true
			if skip: continue
			var p := Vector3(u, 0, fx) if hz else Vector3(fx, 0, u); p.y = City.height(p.x, p.z); var w := inst("wall", p, 0.0 if hz else PI / 2); w.scale.x = st / 4.0
			bbox(Vector3(0, 1.0, 0), Vector3(st, 2.4, .6), Transform3D(Basis(Vector3.UP, 0.0 if hz else PI / 2), p)); roof(Transform3D(Basis(Vector3.UP, 0.0 if hz else PI / 2), p), -st/2, st/2, -.58, .58, 2.2, .5)
		for g in gates:
			if g[0] != side: continue
			var p := Vector3(g[1], 0, fx) if hz else Vector3(fx, 0, g[1]); p.y = City.height(p.x, p.z); var yaw: float = [PI, PI / 2, 0.0, -PI / 2][side]; var i := inst("gate", p, yaw)
			for s in [-1, 1]: bbox(Vector3(s * 2.25, 1.9, -.6), Vector3(.5, 3.8, 2.0), i.transform); bbox(Vector3(s * 3.3, 1.2, 0), Vector3(1.9, 2.4, .6), i.transform)
			roof(i.transform, -3.5, 3.5, -2.9, 1.3, 3.85, .55)
			for s in [-1, 1]:
				var w := inst("wall", i.transform * Vector3(s * 3.25, 0, 0), yaw); w.scale.x = .45
				lamp(i.transform * Vector3(s * 2.2, 2.35, .62), "chochin", yaw)
func hall(p: Vector3, yaw: float) -> void:
	var i := inst("hall", p, yaw); var xf := i.transform
	bbox(Vector3(0, .25, -6), Vector3(22, .5, 17), xf); bbox(Vector3(0, .9, -6), Vector3(20.4, .55, 15.4), xf); bbox(Vector3(0, 3.4, -6), Vector3(17, 4.8, 12), xf)
	for q in 4: bbox(Vector3(0, .12 + .135 * q, 1.9 + .36 * (3 - q)), Vector3(5, .24 + .27 * q, .4), xf)
	hull(PackedVector3Array([Vector3(-11,5.7,2.5),Vector3(11,5.7,2.5),Vector3(-11,5.7,-14.5),Vector3(11,5.7,-14.5),Vector3(-6.3,7.6,-2.2),Vector3(6.3,7.6,-2.2),Vector3(-6.3,7.6,-9.8),Vector3(6.3,7.6,-9.8)]), xf); roof(xf, -6.8, 6.8, -9.9, -2.1, 7.5, .62)
	for c in i.find_children("LAMP*", "", true, false): lamp(xf * (c as Node3D).position, "chochin", yaw)
func bridge(z: float) -> void:
	inst("bridge", Vector3(-60, 0, z))
	for k in 24:
		var a := -30.0 + 60.0 * k / 24; var c := a + 2.5; var f := func(x: float) -> float: return 1.3 * (1 - pow(x / 30.0, 2))
		hull(PackedVector3Array([Vector3(a,f.call(a),-3.5),Vector3(a,f.call(a),3.5),Vector3(c,f.call(c),-3.5),Vector3(c,f.call(c),3.5),Vector3(a,f.call(a)-.5,-3.5),Vector3(a,f.call(a)-.5,3.5),Vector3(c,f.call(c)-.5,-3.5),Vector3(c,f.call(c)-.5,3.5)]), Transform3D(Basis(), Vector3(-60, 0, z)))
		for s in [-1, 1]: bbox(Vector3((a + c) / 2, f.call((a + c) / 2) + .5, s * 3.42), Vector3(2.5, 1.0, .12), Transform3D(Basis(), Vector3(-60, 0, z)))
	for x in [-20.0, 20.0, 0.0]: for s in [-1, 1]: if (x == 0) or true: lamp(Vector3(-60 + x, 1.3 * (1 - pow(x / 30.0, 2)) - .02, z + s * 3.05), "andon", 0, s * (1 if x != 0 else -1) > 0)
func terrain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var col := PackedVector3Array()
	for zone in [[-230.0, City.RV0], [City.RV1, 290.0]]:
		var nx := int((zone[1] - zone[0]) / 2.5); var nz := int(400 / 2.5)
		for i in nx: for j in nz:
			var x: float = zone[0] + i * 2.5; var z := -200 + j * 2.5; var v := [Vector2(x,z),Vector2(x+2.5,z),Vector2(x+2.5,z+2.5),Vector2(x,z+2.5)].map(func(q): return Vector3(q.x, City.ground(q.x, q.y), q.y))
			for k in [0,1,2,0,2,3]:
				var q: Vector3 = v[k]; var e := .5; st.set_normal(Vector3(City.ground(q.x-e,q.z)-City.ground(q.x+e,q.z), 2*e, City.ground(q.x,q.z-e)-City.ground(q.x,q.z+e)).normalized()); st.set_uv(Vector2(q.x,q.z)*.3); st.set_tangent(Plane(1,0,0,1)); st.add_vertex(q); col.append(q)
	var m := MeshInstance3D.new(); m.name = "Ground"; m.mesh = st.commit(); wr.add_child(m); m.owner = wr
	# 마스크: r=판석 g=자갈 b=이끼 a=>.5 이면 남북 방향 길
	var sc := 2.0; var S := Vector2i(int((City.X1-City.X0)*sc), int((City.Z1-City.Z0)*sc)); var im := Image.create(S.x, S.y, false, Image.FORMAT_RGBA8); im.fill(Color(0,0,.45,0))
	var rc := func(r, c: Color): im.fill_rect(Rect2i(int((r[0]-City.X0)*sc), int((r[1]-City.Z0)*sc), int((r[2]-r[0])*sc), int((r[3]-r[1])*sc)), c)
	for pass_ in ["d", "p"]:
		for s in City.STREETS:
			if s[4] == pass_:
				var ns: bool = s[3]-s[1] > s[2]-s[0]; rc.call([s[0]-.8,s[1]-.8,s[2]+.8,s[3]+.8], Color(0,0,.12,1.0 if ns else 0.0)); if s[4] == "p": rc.call(s, Color(1,0,0,1.0 if ns else 0.0))
	rc.call([-150,-74,-112,-14], Color(0,1,0,0)); rc.call([132,-40,214,40], Color(0,1,0,0)); rc.call([-133.4,-60,-128.6,-14], Color(1,0,0,1)); rc.call([128,-2.4,176,2.4], Color(1,0,0,0)); rc.call([176,60,214,112], Color(0,1,0,0)); rc.call([80,-82,115,-50], Color(0,.3,0,0))
	im.save_png("res://art/tex/mask.png")
	var g := ShaderMaterial.new(); g.shader = load("res://shaders/ground.gdshader"); var T := "res://art/tex/"
	for q in [["pa","paving_a.jpg"],["pn","paving_n.png"],["pr","paving_r.jpg"],["da","dirt_a.jpg"],["dn","dirt_n.png"],["ga","gravel_a.jpg"],["gn","gravel_n.png"],["ma","moss_a.jpg"],["noise","noise.png"]]: g.set_shader_parameter(q[0], load(T+q[1]))
	g.set_shader_parameter("mask", ImageTexture.create_from_image(im)); g.set_shader_parameter("rect", Vector4(City.X0,City.Z0,City.X1-City.X0,City.Z1-City.Z0)); m.material_override = g; ResourceSaver.save(g, "res://mat/ground.tres"); m.material_override = load("res://mat/ground.tres")
	var cs := ConcavePolygonShape3D.new(); cs.set_faces(col); shape(cs, Transform3D())
	# 강바닥, 석축, 물
	var bed := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(62, 420); bed.mesh = pm; bed.name = "Bed"; wr.add_child(bed); bed.owner = wr; bed.position = Vector3(-60, City.BED, 0); bed.material_override = load("res://mat/bed.tres"); bbox(Vector3(-60, City.BED - .5, 0), Vector3(62, 1, 420))
	var w := MeshInstance3D.new(); var wp := PlaneMesh.new(); wp.size = Vector2(52, 420); w.mesh = wp; w.name = "Water"; wr.add_child(w); w.owner = wr; w.position = Vector3(-60, City.BED + .42, 0); var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/water.gdshader"); wm.set_shader_parameter("n1", load("res://art/tex/plaster_n.png")); wm.set_shader_parameter("noise", load("res://art/tex/noise.png")); ResourceSaver.save(wm, "res://mat/water.tres"); w.material_override = load("res://mat/water.tres")
	for s in [[City.RV0, 1], [City.RV1, -1]]:
		var wl := MeshInstance3D.new(); var sf := SurfaceTool.new(); sf.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 84:
			var a := -210.0 + 5 * j; var x: float = s[0]; var bx: float = x + s[1] * .55; var vs := [Vector3(bx,City.BED,a),Vector3(bx,City.BED,a+5),Vector3(x,.0,a+5),Vector3(x,.0,a)]; var u := [Vector2(0,4.1),Vector2(5,4.1),Vector2(5,0),Vector2(0,0)]; var o := [0,2,1,0,3,2] if s[1] < 0 else [0,1,2,0,2,3]
			for k in o: sf.set_normal(Vector3(s[1], .13, 0).normalized()); sf.set_uv(u[k]*.42); sf.add_vertex(vs[k])
		sf.generate_tangents(); wl.mesh = sf.commit(); wl.name = "Bank"; wr.add_child(wl); wl.owner = wr; wl.material_override = load("res://mat/ishigaki.tres"); bbox(Vector3(s[0] - s[1] * 1.0, -2.6, 0), Vector3(2, 5.1, 420))
		var cp := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(.7, .22, 420); cp.mesh = cb; wr.add_child(cp); cp.owner = wr; cp.position = Vector3(s[0] - s[1] * .2, .05, 0); cp.material_override = load("res://mat/ishi3.tres"); cp.name = "Curb"
		# 강가 길(둔치)
		var pr := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(5, .7, 420); pr.mesh = pb; wr.add_child(pr); pr.owner = wr; pr.position = Vector3(s[0] + s[1] * 2.7, City.BED + .35, 0); pr.material_override = load("res://mat/ground.tres"); pr.name = "Path"; bbox(pr.position, pb.size)
	# 강둑 계단
	for q in [[-30.0, -72.0, 1], [-30.0, 22.0, 1], [-90.0, -60.0, -1], [-90.0, 24.0, -1]]:
		for k in 14:
			var p := Vector3(q[0] - q[2] * .95, City.BED + .7 + .12 + k * .245, q[1] + k * .36); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.9, 1.0 + k * .245, .38); b.mesh = bm; wr.add_child(b); b.owner = wr; b.position = p - Vector3(0, bm.size.y / 2 - .12, 0); b.material_override = load("res://mat/ishi3.tres"); b.name = "Stair"
		var a0 := Vector3(q[0] - q[2] * .95, City.BED + .7, q[1] - .3); hull(PackedVector3Array([a0+Vector3(-.95,0,0),a0+Vector3(.95,0,0),a0+Vector3(-.95,3.45,5.1),a0+Vector3(.95,3.45,5.1),a0+Vector3(-.95,0,5.1),a0+Vector3(.95,0,5.1)]))
	# 산 능선
	for r in [[-900.0,-620.0,900.0,-620.0,150.0,3.0],[620.0,-900.0,520.0,900.0,170.0,1.0],[-620.0,900.0,-640.0,-900.0,120.0,6.0],[420.0,-700.0,330.0,700.0,78.0,9.0]]:
		var s2 := SurfaceTool.new(); s2.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 90; var hh := func(t): return r[4] * (.55 + .24 * sin(t * 9 + r[5]) + .13 * sin(t * 23 + r[5] * 2) + .05 * sin(t * 57) + .02 * sin(t * 171))
		for k in N:
			var a := float(k) / N; var b := float(k + 1) / N; var P := Vector3(lerpf(r[0],r[2],a),-20,lerpf(r[1],r[3],a)); var Q := Vector3(lerpf(r[0],r[2],b),-20,lerpf(r[1],r[3],b))
			for v in [P, Q, Q + Vector3(0,hh.call(b)+20,0), P, Q + Vector3(0,hh.call(b)+20,0), P + Vector3(0,hh.call(a)+20,0)]: s2.set_normal(Vector3.UP); s2.add_vertex(v)
		var mi := MeshInstance3D.new(); mi.mesh = s2.commit(); mi.name = "Hills"; wr.add_child(mi); mi.owner = wr; var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.disable_fog = true; mm.cull_mode = BaseMaterial3D.CULL_DISABLED; mm.albedo_color = Color(.085,.115,.20) if r[4] < 100 else Color(.115,.155,.26); mi.material_override = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const COL := {"stall": Vector3(2.6,1.0,1.1), "yatai": Vector3(2.4,1.2,1.2), "cart": Vector3(1.5,1.1,3.0), "crate": Vector3(.95,.62,.65), "barrel": Vector3(.7,.75,.7), "sake": Vector3(1.9,1.4,.65), "bench": Vector3(1.6,.45,.55), "oke": Vector3(1.0,1.75,.9), "wood_pile": Vector3(1.4,.7,.55), "basket": Vector3(1.2,.9,.85), "sign": Vector3(.4,2.4,.3), "board_notice": Vector3(2.0,2.2,.3), "hokora": Vector3(1.0,1.6,1.0), "jizo": Vector3(.5,1.1,.45), "well": Vector3(1.4,.8,1.4), "keg": Vector3(.6,.62,.6), "nobori_a": Vector3(.3,.4,.3), "nobori_b": Vector3(.3,.4,.3), "nobori_c": Vector3(.3,.4,.3)}
const WIDE := {"stall": 3.2, "yatai": 3.6, "cart": 2.2, "sake": 2.4, "bench": 2.2, "board_notice": 2.6, "laundry": 5.0, "scaffold": 4.4, "hay": 3.6}
const ZONE := {
	"market": ["stall","stall","yatai","sake","crate","nobori_a","nobori_b","cart","barrel","bench","nobori_c","crate"],
	"geisha": ["nobori_a","bench","pot","nobori_c","sign","barrel","pot"],
	"work": ["cart","wood_pile","crate","barrel","basket","oke","crate","sake","keg"],
	"alley": ["sake","sign","basket","bench","pot","barrel","nobori_b"],
	"quiet": ["jizo","bush","wood_pile","hokora","pot","bush","basket","barrel"]}
func put(n: String, x: float, z: float, yaw: float, y := INF) -> void:
	prop(n, x, z, yaw, Vector3.ZERO if n in ["barrel","crate","oke","pot","sign"] else COL.get(n, Vector3.ZERO), WIDE.get(n, 1.2) * .5, y); var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(x, City.height(x, z) if y == INF else y, z))
	match n:
		"yatai":
			mark("npc", xf * Vector3(.1, 0, -.95), yaw, {"role": "soba", "pose": "Idle_Talking_Loop"}); if rng.randf() < .8: mark("npc", xf * Vector3(-.4, 0, 1.15), yaw + PI, {"role": "guest", "pose": "Idle_Loop"})
		"stall": mark("npc", xf * Vector3(rng.randf_range(-.6,.6), 0, -1.0), yaw, {"role": "vendor", "pose": ["Idle_Talking_Loop","Idle_FoldArms_Loop"][rng.randi() % 2]})
		"bench":
			if rng.randf() < .6: mark("npc", xf * Vector3(-.35, 0, .02), yaw, {"role": "rest", "pose": "Sitting_Idle_Loop"})
		"basket": mark("hide", xf.origin, yaw, {"kind": "basket"})
		"keg": mark("keg", xf.origin, yaw)
		"jizo": mark("jizo", xf.origin, yaw)
## 길가를 따라 소품을 놓는다
func dress(a: Vector2, b: Vector2, yaw: float, zone: String, gap: float) -> void:
	var L := a.distance_to(b); var d := (b - a) / L; var t := rng.randf_range(.5, gap); var last := ""
	while t < L - 1:
		var n: String = ZONE[zone][rng.randi() % ZONE[zone].size()]
		if n == last: n = ZONE[zone][rng.randi() % ZONE[zone].size()]
		var w: float = WIDE.get(n, 1.2); var c := a + d * (t + w / 2)
		if n == "cart": w = 3.4; c = a + d * (t + w / 2)
		if t + w < L and free_at(c.x, c.y, w * .42): put(n, c.x, c.y, yaw + (PI / 2 if n == "cart" else 0.0)); last = n; t += w + rng.randf_range(gap * .35, gap)
		else: t += 1.0
func rope(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .022; c.bottom_radius = .022; c.height = a.distance_to(b); c.radial_segments = 6; c.rings = 1; m.mesh = c; m.material_override = load("res://mat/straw.tres"); propn.add_child(m); m.owner = wr; m.name = "rope"
	var y := (b - a).normalized(); var x := y.cross(Vector3.UP).normalized(); m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2); mark("rope", a, 0, {"a": a, "b": b})
func beam(a: Vector3, b: Vector3, n: String) -> void:
	var d := b - a; var x := d.normalized(); var z := x.cross(Vector3.UP).normalized(); var bs := Basis(x, z.cross(x), z); var i := inst(n, (a + b) / 2, 0, propn); i.transform = Transform3D(bs * Basis.from_scale(Vector3(d.length(), 1, 1)), (a + b) / 2)
	bbox(Vector3.ZERO, Vector3(d.length(), .13, .62 if n == "board" else .46), Transform3D(bs, (a + b) / 2)); mark("beam", (a + b) / 2, 0, {"a": a, "b": b})
func hay(x: float, z: float, yaw := 0.0) -> void:
	prop("hay", x, z, yaw, Vector3.ZERO, 2.0); bbox(Vector3(0, .22, 0), Vector3(3.0, .44, 2.2), Transform3D(Basis(Vector3.UP, yaw), Vector3(x, City.height(x, z), z))); mark("hide", Vector3(x, City.height(x, z), z), yaw, {"kind": "hay"})
func tower(x: float, z: float, hx: float, hz: float) -> void:
	var g := City.height(x, z); var i := prop("tower", x, z, 0, Vector3.ZERO, 2.2, INF, 400); var H := 11.5
	for s in [-1, 1]: for t in [-1, 1]: bbox(Vector3(x + s * 1.1, g + H / 2, z + t * 1.1), Vector3(.35, H, .35))
	bbox(Vector3(x, g + H, z), Vector3(2.7, .14, 2.7)); bbox(Vector3(x, g + H / 2, z + .78), Vector3(.6, H - .3, .25))
	hull(PackedVector3Array([Vector3(x-1.7,g+H+2.3,z-1.7),Vector3(x+1.7,g+H+2.3,z-1.7),Vector3(x-1.7,g+H+2.3,z+1.7),Vector3(x+1.7,g+H+2.3,z+1.7),Vector3(x,g+H+3.2,z)]))
	mark("bell", Vector3(x, g + H, z), 0); hay(hx, hz); var best := 0
	for k in 48:
		var an := k * 2.399; var D := 19.0 + fmod(k * 3.7, 13.0); var q := Vector2(x + cos(an) * D, z + sin(an) * D); var sy := surf(q.x, q.y); var ok := true
		if sy < 0 or best >= 3: continue
		for m in marks.get_children(): if m.get_meta("k") == "rope" and (m.get_meta("b") as Vector3).distance_to(Vector3(q.x, sy, q.y)) < 14: ok = false
		if ok: rope(Vector3(x + cos(an) * 1.25, g + H + 2.05, z + sin(an) * 1.25), Vector3(q.x, sy + 1.9, q.y)); best += 1
func scatter(n: String, rects: Array, cnt: int, vis: float, smin: float, smax: float, shadow := false) -> void:
	var mesh: Mesh = null; var g: Node = load(B + n + ".glb").instantiate(); mesh = g.find_children("*", "MeshInstance3D", true, false)[0].mesh if not g is MeshInstance3D else g.mesh; g.free(); var cells := {}
	for k in cnt:
		var r: Array = rects[rng.randi() % rects.size()]; var x := rng.randf_range(r[0], r[2]); var z := rng.randf_range(r[1], r[3])
		if not free_at(x, z, .25): continue
		var y: float = City.ground(x, z) if r.size() < 5 else r[4]; var c := Vector2i(floori(x / 32), floori(z / 32)); if not cells.has(c): cells[c] = []
		cells[c].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(smin, smax)), Vector3(x, y, z)))
	for c in cells:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = cells[c].size(); for k in cells[c].size(): mm.set_instance_transform(k, cells[c][k])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = vis; mi.visibility_range_end_margin = 6; mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; veg.add_child(mi); mi.owner = wr; mi.name = "%s_mm_%d" % [n, mi.get_index()]
func dressing() -> void:
	var N := PI; var S := 0.0; var E := PI / 2; var Wt := -PI / 2
	# 망루와 짚더미, 줄
	tower(46, -24, 46, -19.2); tower(0, -65, 5.2, -65); tower(97, 121, 97, 116); tower(-128, 74, -122.5, 74)
	hay(186.8, 84, PI / 2); hay(60, 38); hay(-60 + 34.5, 52, PI / 2) ; hay(-140, -8.8 + 70); hay(121.9, -61, PI / 2)
	# 거리
	for q in [[-17,67],[77,117]]: dress(Vector2(q[0],-5.6), Vector2(q[1],-5.6), S, "market", 2.6); dress(Vector2(q[0],5.6), Vector2(q[1],5.6), N, "market", 2.8)
	for q in [[9,66],[82,132]]: dress(Vector2(68.3,q[0]), Vector2(68.3,q[1]), E, "geisha", 4.5); dress(Vector2(75.7,q[0]), Vector2(75.7,q[1]), Wt, "geisha", 5.0)
	dress(Vector2(68.3,-40), Vector2(68.3,-9), E, "geisha", 4.0); dress(Vector2(75.7,-9), Vector2(75.7,-40), Wt, "market", 5.0)
	for q in [[-130,-97],[-83,-49],[-40,-9],[9,69],[82,132]]: dress(Vector2(19.9,q[0]), Vector2(19.9,q[1]), E, "work" if q[0] < 50 else "quiet", 4.5); dress(Vector2(124.6,q[0]), Vector2(124.6,q[1]), Wt, "quiet" if q[0] > 0 else "work", 8.0)
	dress(Vector2(-17,-85.9), Vector2(66,-85.9), N, "work", 6.0); dress(Vector2(-17,-94.1), Vector2(116,-94.1), S, "work", 7.0); dress(Vector2(-17,-46.3), Vector2(66,-46.3), S, "quiet", 6.0)
	dress(Vector2(-17,71.9), Vector2(116,71.9), S, "alley", 6.0); dress(Vector2(-17,78.1), Vector2(66,78.1), N, "quiet", 8.0); dress(Vector2(130,71.6), Vector2(172,71.6), S, "geisha", 5.0)
	for q in [[-130,-98],[9,69],[82,130]]: dress(Vector2(-100.6,q[0]), Vector2(-100.6,q[1]), E, "alley", 4.0)
	dress(Vector2(-150,-93.9), Vector2(-104,-93.9), S, "market", 4.0); dress(Vector2(-150,5.4), Vector2(-104,5.4), N, "work", 6.0)
	# 하나미코지 등 줄, 비탈길 등 줄
	for z in [12, 21, 39, 48, 57, -14, -26]: inst("lines", Vector3(72, 0, z), 0, propn); lamp(Vector3(72, 4.2, z), "lines")
	for x in [6, 34, 52, 92]: var i := inst("lines", Vector3(x, .35, 0), PI / 2, propn); i.scale = Vector3(1.36, 1, 1); lamp(Vector3(x, 4.5, 0), "lines")
	for x in [140, 154, 167]: inst("lines", Vector3(x, City.height(x, 75), 75), PI / 2, propn); lamp(Vector3(x, City.height(x, 75) + 4.2, 75), "lines")
	# 안뜰
	for c in [[27,9,66,69],[78,9,116,69],[-17,9,17,69],[-17,82,17,133],[27,82,66,133],[78,82,116,133]]:
		var x0: float = c[0] + 13; var x1: float = c[2] - 13; var z0: float = c[1] + 13; var z1: float = c[3] - 13; if x1 - x0 < 4: x0 = c[0] + 12; x1 = c[2] - 12
		for n in ["laundry","well","basket","laundry","wood_pile","bush","crate","bush","bamboos","jizo","barrel"]:
			for tr in 14:
				var x := rng.randf_range(x0, x1); var z := rng.randf_range(z0, z1)
				if free_at(x, z, WIDE.get(n, 1.6) * .5): put(n, x, z, rng.randi() % 4 * PI / 2); break
	for q in [[-15,-28],[9,-24],[33,-24],[60,-24],[100,-24],[88,-24],[-8,-112],[40,-113],[95,-113],[-12,-68],[40,-66],[54,-66]]:
		for n in ["laundry","bush","crate","well","wood_pile","basket"]:
			if rng.randf() < .55: continue
			for tr in 10: var x: float = q[0] + rng.randf_range(-5, 5); var z: float = q[1] + rng.randf_range(-3.5, 3.5); if free_at(x, z, WIDE.get(n, 1.6) * .5): put(n, x, z, rng.randi() % 4 * PI / 2); break
	# 서쪽 뜰 (옛 도장 터 포함)
	put("board_notice", -88.4, -80, -PI / 2); put("board_notice", 64.5, -5.4, S); put("board_notice", 128.5, 7.5, Wt); prop("grave", -138.0, 113.0, 0, Vector3(.6,1.2,.6), 1.0); prop("grave", -139.6, 113.4, .1, Vector3(.6,1.2,.6), 1.0); mark("grave", Vector3(-138, 0, 113.8), PI); put("jizo", -134.5, 112.6, 0); put("jizo", -133.7, 112.6, 0)
	for q in [[-150,30],[-122,58],[-148,92],[-122,122],[-150,126]]: prop("bamboos", q[0], q[1], rng.randf() * 6, Vector3.ZERO, 1.5)
	# 신사와 탑
	for k in 5: put("jizo", 147 + k * .9, 12.5, PI)
	put("hokora", 152, -13, 0); put("hokora", 168, 22, PI); put("board_notice", 143, -6.6, S); for q in [[162,-22],[186,24],[206,-20],[208,100],[186,104]]: prop("bamboos", q[0], q[1], rng.randf() * 6, Vector3.ZERO, 1.5)
	# 둔소: 화약통과 짐
	for q in [[88,-58],[89,-58.4],[106,-56]]: put("keg", q[0], q[1], 0)
	for q in [["crate",87,-60],["crate",114,-60],["wood_pile",92,-51.5],["basket",80.5,-60],["basket",114,-66],["cart",101,-55]]: put(q[0], q[1], q[2], 0)
	put("keg", -104, -60, 0) if free_at(-104, -60, .5) else mark("none", Vector3.ZERO)
	# 강: 배
	for q in [[-83,-60,.1],[-80.6,-22,1.5],[-82,28,1.6],[-38,-30,1.5],[-37.5,64,1.62],[-39,-112,1.5],[-82,92,1.45],[-52,20,.6]]: var i := prop("boat", q[0], q[1], q[2], Vector3.ZERO, 2.5, City.BED + .22, 160); bbox(Vector3(0,.45,0), Vector3(5.2,.5,1.4), i.transform); mark("boat", i.position, q[2])
	# 지붕: 대나무 다리, 빨래터
	var nb := 0
	for st in [[22.0,true,3.9,[-122,-104,-76,-58,-34,-20,16,30,44,60,88,104,122]],[122.0,true,3.7,[-122,-104,-34,-18,16,34,52,90,110]],[72.0,true,5.0,[-118,-103,-34,-20,17,34,52,64,88,112]],[-44.75,false,3.2,[-10,2,14,32,46,60]],[75.0,false,5.0,[-8,8,34,54,84,104,136,150,164]],[-90.0,false,6.1,[-10,6,34,52]],[0.0,false,7.2,[-8,12,40,58,88,108]]]:
		for v in st[3]:
			for off in [0.0, 2.0, -2.0, 3.5]:
				var a := Vector3(st[0] - st[2], 0, v + off) if st[1] else Vector3(v + off, 0, st[0] - st[2]); var b := Vector3(st[0] + st[2], 0, v + off) if st[1] else Vector3(v + off, 0, st[0] + st[2]); a.y = surf(a.x, a.z); b.y = surf(b.x, b.z)
				if a.y < 0 or b.y < 0 or absf(a.y - b.y) > 1.6: continue
				a.y += .10; b.y += .10; beam(a, b, "board" if nb % 3 == 0 else "pole"); nb += 1; break
	var hn := 0
	for h in homes:
		hn += 1; if hn % 4 != 3 or h[0].origin.z < -135 or h[0].origin.z > 135: continue
		var q: Vector3 = h[0] * Vector3(0, h[2] - .16 + 6.4 * .48 - .78, -5.5); var i := inst("drying", q, h[0].basis.get_euler().y, propn); bbox(Vector3(0,.95,0), Vector3(3.3,.1,2.3), i.transform)
	# 풀
	scatter("grass", [[27,20,66,58],[78,20,116,58],[-7,20,7,58],[-6,92,6,122],[38,92,56,122],[88,92,106,122],[-155,20,-114,134],[134,-40,212,-6],[134,6,212,40],[180,44,226,72],[182,98,226,122],[-148,-68,-113,-58],[-10,-74,10,-58],[30,-30,64,-18]], 5200, 48, .7, 1.5)
	scatter("grass", [[-89.4,-136,-85.2,136,City.BED+.7],[-34.8,-136,-30.8,136,City.BED+.7]], 1500, 48, .8, 1.7); scatter("bush", [[134,-40,212,-12],[134,12,212,40],[182,98,226,122],[180,46,226,70],[-155,22,-114,66],[-155,84,-114,134]], 170, 90, .8, 1.7, true)
	# 이야기 나누는 사람들과 산책하는 사람들
	for q in [[60,-2.6],[33,3.0],[90,2.4],[70.5,18],[73.4,46],[4,-3.2],[-96.6,30],[-120,-88.2],[146,73.6],[24,50]]:
		if free_at(q[0], q[1], .8): var a := rng.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * .55; var c := Vector3(q[0], City.height(q[0], q[1]), q[1]); mark("npc", c + o, atan2(-o.x, -o.z), {"role": "talk", "pose": "Idle_Talking_Loop"}); mark("npc", c - o, atan2(o.x, o.z), {"role": "talk", "pose": "Idle_Loop"}); occupy(q[0], q[1], 1)
	for q in [[72,24],[72,52],[40,0],[100,0],[10,0],[22,40],[72,-30],[150,75],[-98,40],[-130,-90],[60,75],[158,0]]: mark("npc", Vector3(q[0], City.height(q[0], q[1]), q[1]), 0, {"role": "walk", "pose": "Walk_Formal_Loop"})
	for q in [[69.4,9.0],[21.0,34],[-96,24],[124,22],[-150,4.4],[40,80],[101,-46.8],[20.8,-52]]: occupy(q[0], q[1], 1.6)
	for q in [[69.0,31],[79,-3],[23.8,22],[160,-3.2],[-96.5,60],[132,72.2],[45,40],[-134,109],[3,-60],[-104,-12]]: mark("cat", Vector3(q[0], City.height(q[0], q[1]), q[1]), rng.randf() * TAU)
	print("beams ", nb, " marks ", marks.get_child_count(), " props ", propn.get_child_count())
func _init() -> void:
	rng.seed = 20261223
	wr = Node3D.new(); wr.name = "World"
	for q in ["houses", "veg", "propn", "lamps", "marks"]:
		var n := Node3D.new(); n.name = q.capitalize(); wr.add_child(n); n.owner = wr; set(q, n)
	bodies = Node3D.new(); bodies.name = "Collision"; wr.add_child(bodies); bodies.owner = wr
	terrain(); bridge(-90); bridge(0)
	var N := PI; var S := 0.0; var E := PI / 2; var Wt := -PI / 2
	rsv = [Vector3(77.1, 0, 30)]; shop("lamp", Vector3(77.1, 0, 30), Wt)
	# 동쪽 구획: 세로길 x=-19,19 | 25,68 | 76,118.5 , 가로길
	var xs := [[-19.0,19.0],[25.0,68.0],[76.0,118.5]]; var zs := [[-134.0,-95.0],[-85.0,-47.0],[-42.5,-6.0],[6.0,71.0],[79.0,136.0]]
	for xi in xs.size(): for zi in zs.size():
		var x: Array = xs[xi]; var z: Array = zs[zi]
		if xi == 2 and zi == 1: continue
		var lit := .75 if xi >= 1 and zi in [2,3] else .45
		var mk := ["soba", "cloth", "sake"]
		row(Vector2(x[0]+.3, z[0]+1.1), Vector2(x[1]-.3, z[0]+1.1), N, lit, mk if zi == 3 else []); row(Vector2(x[0]+.3, z[1]-1.1), Vector2(x[1]-.3, z[1]-1.1), S, lit, mk if zi in [0, 2] else [])
		if z[1]-z[0] > 38 and x[1]-x[0] > 30:
			row(Vector2(x[0]+1.1, z[0]+13.2), Vector2(x[0]+1.1, z[1]-13.2), Wt, lit, ["cloth", "sake"] if xi == 2 and zi == 3 else []); row(Vector2(x[1]-1.1, z[0]+13.2), Vector2(x[1]-1.1, z[1]-13.2), E, lit)
			fill(x[0]+14, z[0]+14, x[1]-14, z[1]-14, 6); if z[1]-z[0] > 50: kura((x[0]+x[1])/2, (z[0]+z[1])/2, S)
	# 서쪽: 폰토초
	for z in [[-134.0,-96.0],[7.0,70.0],[80.0,134.0]]: row(Vector2(-102.1, z[0]), Vector2(-102.1, z[1]), E, .7); 
	row(Vector2(-168,-96.1), Vector2(-114,-96.1), S, .6); row(Vector2(-153,-83.9), Vector2(-102,-83.9), N, .6, []); row(Vector2(-168, 7.1), Vector2(-114, 7.1), N, .6); row(Vector2(-161.1,-84), Vector2(-161.1,-8), E, .3)
	row(Vector2(-168,20), Vector2(-168,134), E, .2); fill(-155, 24, -118, 66, 9); fill(-155, 82, -118, 134, 9); kura(-140, 44, 0.4); kura(-136, 100, -PI/2)
	# 도사 번저
	walls(-150,-70,-111,-13,[[2,-131.0],[1,-40.0]]); hall(Vector3(-131,0,-42), 0); kura(-143,-20,PI/2); fill(-148,-68,-113,-58,5); tree("pine_a",-120,-24,1.1); tree("sakura_a",-141,-34,1.0)
	for q in [[-134.4,-20],[-127.6,-20],[-134.4,-29],[-127.6,-29]]: inst("toro", Vector3(q[0],0,q[1]), 0, propn); lamp(Vector3(q[0],1.52,q[1]), "stone"); bbox(Vector3(q[0],.9,q[1]), Vector3(.6,1.8,.6))
	# 신센구미 둔소
	walls(77.6,-83.4,117,-48.4,[[3,-66.0],[2,97.0]]); machiya("d", Vector3(97,0,-71.5), S, 1); machiya("b", Vector3(106,0,-71.4), S, 1); kura(85,-72,S); tree("pine_a",82,-55,1); tree("pine_a",112,-55,.9)
	for q in [[91,-58],[103,-58],[84,-64],[110,-64]]: lamp(Vector3(q[0],0,q[1]), "andon"); bbox(Vector3(q[0],.8,q[1]), Vector3(.4,1.6,.4))
	# 야사카 신사
	inst("torii", Vector3(133.4, 0, 0), PI/2); for s in [-1,1]: bbox(Vector3(133.4,2.5,s*2.6), Vector3(.6,5,.6))
	for k in 15: inst("steps", Vector3(131.6+k*.42, k*.16, 0), PI/2, propn)
	hull(PackedVector3Array([Vector3(131.2,0,-2.1),Vector3(131.2,0,2.1),Vector3(137.7,2.44,-2.1),Vector3(137.7,2.44,2.1),Vector3(137.7,0,-2.1),Vector3(137.7,0,2.1)]))
	hall(Vector3(176,2.4,0), -PI/2); fill(140,-40,205,-14,16); fill(140,14,205,38,14); fill(194,-14,214,14,6)
	for k in 6: for s in [-1,1]: var q := Vector3(141+k*4.6,2.4,s*3.6); inst("toro", q, 0, propn); lamp(q+Vector3(0,1.52,0),"stone",0,(k+s)%2==0); bbox(q+Vector3(0,.9,0), Vector3(.6,1.8,.6))
	# 탑으로 오르는 비탈길
	row(Vector2(127,80.1), Vector2(173,80.1), N, .9); row(Vector2(127,69.9), Vector2(173,69.9), S, .9)
	var pg := inst("pagoda", Vector3(196,9.0,84)); var y := 1.1
	bbox(Vector3(0,.5,0), Vector3(10.7,1.1,10.7), pg.transform)
	for k in 4: for a in 4: bbox(Vector3(0,.135+.135*k,5.45+.32*(3-k)), Vector3(3,.27+.27*k,.34), pg.transform * Transform3D(Basis(Vector3.UP, a*PI/2), Vector3()))
	for t in 5:
		var w := 6.6-.62*t; var h := 3.9 if t == 0 else 2.75; var hw := w/2; var ov := 2.35-.1*t; var tw := (6.6-.62*(t+1))/2+.35 if t < 4 else .1; var rs := 1.55 if t < 4 else 2.4
		bbox(Vector3(0,y+(h+.6)/2,0), Vector3(w,h+.6,w), pg.transform); var o := hw+ov; var ye := y+h+.62; var pk := PackedVector3Array()
		for sx in [-1,1]: for sz in [-1,1]: pk.append(Vector3(sx*o,ye-.1,sz*o)); pk.append(Vector3(sx*o,ye+.06,sz*o)); pk.append(Vector3(sx*tw,ye+rs,sz*tw))
		hull(pk, pg.transform); y += h+.62+rs-.12
	for a in 4: var q := Vector3(196,9,84)+Vector3(sin(a*PI/2+.785),0,cos(a*PI/2+.785))*9.4; inst("toro", q, 0, propn); lamp(q+Vector3(0,1.52,0),"stone"); bbox(q+Vector3(0,.9,0), Vector3(.6,1.8,.6))
	fill(206,56,226,112,14); fill(180,98,206,122,8); fill(180,48,206,66,7)
	# 가로수: 강가 버들과 벚나무, 신사 앞
	var z := -132.0
	while z < 136:
		if absf(z+90) > 7 and absf(z) > 7 and absf(z+70) > 4 and absf(z-24) > 4: tree("willow_a" if rng.randf() < .45 else "sakura_a", -27.6, z, .95)
		if absf(z+90) > 8 and absf(z) > 8 and absf(z+58) > 4 and absf(z-26) > 4 and rng.randf() < .7: tree("sakura_a" if rng.randf() < .5 else "willow_a", -92.0, z+3, .8)
		z += rng.randf_range(8, 13)
	for q in [[127.6,-12],[128.2,11],[127.5,30],[128,-28]]: tree("sakura_a", q[0], q[1], 1.05)
	# 거리 등롱
	for q in [[67.2,-30],[76.8,-14],[67.2,14],[76.8,26],[67.2,40],[76.8,56],[67.2,64],[-18,-8],[-18,8],[26,-7],[60,7],[84,-7],[110,7],[-18,-84],[30,-84],[64,-96],[-102,-82],[-102,8],[-114,-96],[128,68],[143,82],[158,68],[172,82],[20,40],[26,-60],[-20,40],[-20,100],[18,90],[80,80],[-88.8,-40],[-88.8,46],[118,-30],[126,40],[118,100],[19.4,20],[24.6,58],[19.4,-30],[24.6,-112],[19.4,112],[118.9,-110],[125.1,8],[118.9,66],[125.1,122],[-10,-42.8],[44,-46.9],[-24,-55],[-24,24],[-24,122],[-98.6,50],[-94.9,108],[-130,-84.8],[-140,-5.6],[-159.4,-40],[46,30],[0,40],[97,40],[46,100],[0,108],[-130,48],[-142,108]]:
		var p := Vector3(q[0], City.height(q[0],q[1]), q[1]); lamp(p, "andon", 0, rng.randf() < .8); bbox(p+Vector3(0,.8,0), Vector3(.4,1.6,.4))
	dressing()
	# 바깥 경계
	for q in [[City.X0-1,0,2,400],[City.X1+1,0,2,400]]: bbox(Vector3(q[0],10,q[1]), Vector3(q[2],60,q[3]))
	for q in [City.Z0-1, City.Z1+1]: bbox(Vector3(30,10,q), Vector3(500,60,2))
	# 바깥쪽 배경 집
	for x in [[-19.0,19.0],[25.0,68.0],[76.0,118.5]]: for zz in [[-153.0,S],[155.0,N]]: row(Vector2(x[0],zz[0]), Vector2(x[1],zz[0]), zz[1], .2)
	# 길찾기 메시
	var nr := NavigationRegion3D.new(); nr.name = "Nav"; wr.add_child(nr); nr.owner = wr; var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nm.cell_size = .25; nm.cell_height = .2; nm.agent_radius = .5; nm.agent_height = 1.8; nm.agent_max_climb = .4; nm.agent_max_slope = 40; nm.region_min_size = 60; nm.filter_baking_aabb = AABB(Vector3(-171,-6,-141), Vector3(402,17,282)); get_root().add_child(wr)
	await process_frame; await physics_frame
	var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(nm, src, wr); NavigationServer3D.bake_from_source_geometry_data(nm, src); nr.navigation_mesh = nm
	print("nav polys ", nm.get_polygon_count(), " lamps ", lamps.get_child_count(), " houses ", houses.get_child_count(), " veg ", veg.get_child_count(), " shapes ", bodies.get_child_count())
	var ps := PackedScene.new(); ps.pack(wr); print("save ", ResourceSaver.save(ps, "res://world.scn", ResourceSaver.FLAG_COMPRESS)); quit()
