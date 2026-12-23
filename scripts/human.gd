class_name Human
extends Node3D
## 인물 겉모습: 모델, 동작, 손에 든 것, 칼 궤적
static var lib: AnimationLibrary
static var tips := {}
static var hero_hip := 0.0
var kind := "hero"
var ap: AnimationPlayer
var sk: Skeleton3D
var hand: MeshInstance3D
var hilt: MeshInstance3D
var body: MeshInstance3D
var cur := ""
var hb := -1
var drawn := false
var trail: MeshInstance3D
var tm: ImmediateMesh
var pts: Array = []
var trail_on := false
var trail_col := Color(.75, .86, 1.0)
var tip := Vector3(0, .8, 0)
const UPPER := ["clavicle_r","upperarm_r","lowerarm_r","hand_r","index_01_r","index_02_r","index_03_r","middle_01_r","middle_02_r","middle_03_r","ring_01_r","ring_02_r","ring_03_r","pinky_01_r","pinky_02_r","pinky_03_r","thumb_01_r","thumb_02_r","thumb_03_r"]
const LEFT := ["clavicle_l","upperarm_l","lowerarm_l","hand_l"]

func setup(k: String) -> void:
	kind = k
	var s: Node3D = load("res://art/char/%s.glb" % kind).instantiate()
	add_child(s)
	sk = s.find_children("*", "Skeleton3D", true, false)[0]
	hand = s.find_child("SwordHand", true, false)
	hilt = s.find_child("SwordHilt", true, false)
	body = s.find_child("Body", true, false)
	if lib == null: _make_lib()
	for o in s.find_children("*", "AnimationPlayer", true, false): o.free()
	ap = AnimationPlayer.new()
	s.add_child(ap)
	ap.root_node = ap.get_path_to(s)
	ap.add_animation_library("", lib)
	ap.playback_default_blend_time = .15
	hb = sk.find_bone("hand_r")
	var hip := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y
	if kind == "hero": hero_hip = hip
	elif hero_hip > 0: sk.motion_scale = hip / hero_hip
	sword(kind in ["spear", "bow"])
	tm = ImmediateMesh.new()
	trail = MeshInstance3D.new()
	trail.mesh = tm
	trail.top_level = true
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	trail.material_override = m
	if hand and kind != "bow":
		if not tips.has(kind):
			var rest := sk.get_bone_global_rest(hb)
			var far := 0.0
			for i in hand.mesh.get_surface_count():
				for v in hand.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var q: Vector3 = rest.affine_inverse() * v
					if q.length() > far:
						far = q.length()
						tips[kind] = q
		tip = tips[kind]

static func _make_lib() -> void:
	var s: Node = load("res://art/char/hero.glb").instantiate()
	var a: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	lib = AnimationLibrary.new()
	var src := a.get_animation_library(a.get_animation_library_list()[0])
	for n in src.get_animation_list():
		var an: Animation = src.get_animation(n).duplicate(true)
		var nn := String(n) # 임포터가 떼어 낸 _Loop 꼬리를 되돌린다
		if an.loop_mode != Animation.LOOP_NONE and not nn.ends_with("_Loop"): nn += "_Loop"
		if nn == "Sword_Idle": an.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(nn, an)
	s.free()
	_mix("Walk_Lantern", "Walk_Loop", "Idle_Lantern_Loop", UPPER)
	_mix("Jog_Sword", "Jog_Fwd_Loop", "Sword_Idle", UPPER)
	_mix("Walk_Sword", "Walk_Loop", "Sword_Idle", UPPER)
	_mix("Walk_Umbrella", "Walk_Formal_Loop", "Umbrella_Idle_Loop", UPPER)
	_mix("Jog_Spear", "Jog_Fwd_Loop", "Spear_Idle_Loop", UPPER + LEFT)
	_mix("Walk_Spear", "Walk_Loop", "Spear_Idle_Loop", UPPER + LEFT)

static func _mix(name_: String, legs: String, arms: String, bones: Array) -> void:
	var b: Animation = lib.get_animation(legs).duplicate(true)
	var c: Animation = lib.get_animation(arms)
	for t in range(b.get_track_count() - 1, -1, -1):
		var bn := String(b.track_get_path(t).get_concatenated_subnames())
		if bn in bones and b.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var ct := c.find_track(b.track_get_path(t), Animation.TYPE_ROTATION_3D)
			if ct < 0: continue
			while b.track_get_key_count(t) > 0: b.track_remove_key(t, 0)
			b.rotation_track_insert_key(t, 0, c.rotation_track_interpolate(ct, 0))
	lib.add_animation(name_, b)

func play(n: String, blend := .15, sp := 1.0, restart := false) -> void:
	if cur == n and not restart and (ap.is_playing() or not lib.get_animation(n).loop_mode):
		ap.speed_scale = sp
		return
	cur = n
	if restart: ap.stop(true)
	ap.play(n, blend)
	ap.speed_scale = sp
func at_time(t: float) -> void: ap.seek(t, true)
func alen(n: String) -> float: return lib.get_animation(n).length
func sword(v: bool) -> void:
	drawn = v
	if hand: hand.visible = v or kind in ["spear", "bow"]
	if hilt: hilt.visible = not v
func hand_xf() -> Transform3D: return sk.global_transform * sk.get_bone_global_pose(hb)
func tip_pos(k := 1.0) -> Vector3: return hand_xf() * (tip * k)
func bone_pos(n: String) -> Vector3: return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))).origin
func glow_layer() -> void:
	for m in [body, hand, hilt]:
		if m: m.layers = 3
## 옷감 색을 바꾼 마을 사람
func tint(c: Color, c2: Color) -> void:
	for i in body.mesh.get_surface_count():
		var m := body.mesh.surface_get_material(i)
		if m == null: continue
		var nm := m.resource_name
		if nm.ends_with("kimono") or nm.ends_with("obi"):
			var q: StandardMaterial3D = m.duplicate()
			q.albedo_color = c if nm.ends_with("kimono") else c2
			body.set_surface_override_material(i, q)
func _process(_d: float) -> void:
	tm.clear_surfaces()
	if not trail_on and pts.is_empty(): return
	if trail_on: pts.append([tip_pos(1.02), tip_pos(.30)])
	else: pts.pop_front()
	while pts.size() > 15: pts.pop_front()
	if pts.size() < 3: return
	tm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := pts.size()
	for i in n - 1:
		var a0: Array = pts[maxi(0, i - 1)]
		var a1: Array = pts[i]
		var a2: Array = pts[i + 1]
		var a3: Array = pts[mini(n - 1, i + 2)]
		for q in 4:
			var u := q / 4.0
			var k := pow((i + u) / (n - 1), 1.8)
			tm.surface_set_color(Color(trail_col, k * .62))
			tm.surface_add_vertex((a1[0] as Vector3).cubic_interpolate(a2[0], a0[0], a3[0], u))
			tm.surface_set_color(Color(trail_col, 0))
			tm.surface_add_vertex((a1[1] as Vector3).cubic_interpolate(a2[1], a0[1], a3[1], u).lerp((a1[0] as Vector3).cubic_interpolate(a2[0], a0[0], a3[0], u), .35))
	tm.surface_end()
