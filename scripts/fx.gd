class_name FX
extends RefCounted
static func soft(sz := 64) -> GradientTexture2D:
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5,.5); g.fill_to = Vector2(1,.5); g.width = sz; g.height = sz; var r := Gradient.new(); r.colors = PackedColorArray([Color(1,1,1,1),Color(1,1,1,0)]); g.gradient = r; return g
static func burst(par: Node, p: Vector3, col: Color, n: int, v: float, size: float, life := .5, grav := -9.0, add := true) -> void:
	var q := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 180; m.initial_velocity_min = v * .3; m.initial_velocity_max = v; m.gravity = Vector3(0, grav, 0); m.scale_min = .4; m.scale_max = 1.2; m.damping_min = 1; m.damping_max = 3
	var c := CurveTexture.new(); var cu := Curve.new(); cu.add_point(Vector2(0,1)); cu.add_point(Vector2(1,0)); c.curve = cu; m.scale_curve = c; q.process_material = m
	var d := QuadMesh.new(); d.size = Vector2(size, size); var s := StandardMaterial3D.new(); s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_PIXEL; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_texture = soft(); s.albedo_color = col; if add: s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	d.material = s; q.draw_pass_1 = d; q.amount = n; q.lifetime = life; q.one_shot = true; q.explosiveness = 1.0; par.add_child(q); q.global_position = p; q.emitting = true; par.get_tree().create_timer(life + .4).timeout.connect(q.queue_free)
static func sparks(par: Node, p: Vector3) -> void:
	burst(par, p, Color(3.0, 1.9, .8), 26, 6.5, .035, .45)
	var l := OmniLight3D.new(); l.light_color = Color(1,.75,.4); l.light_energy = 3; l.omni_range = 5; par.add_child(l); l.global_position = p; var t := l.create_tween(); t.tween_property(l, "light_energy", 0.0, .16); t.tween_callback(l.queue_free)
static func smoke(par: Node, p: Vector3) -> void:
	var q := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .6; m.direction = Vector3.UP; m.spread = 180; m.initial_velocity_min = 2; m.initial_velocity_max = 6.5; m.damping_min = 4; m.damping_max = 7; m.gravity = Vector3(0,.12,0); m.scale_min = 2.2; m.scale_max = 4.4; m.angle_max = 360
	var g := GradientTexture1D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0,.1,.7,1]); gr.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,.75),Color(1,1,1,.55),Color(1,1,1,0)]); g.gradient = gr; m.color_ramp = g; q.process_material = m
	var d := QuadMesh.new(); var s := StandardMaterial3D.new(); s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_texture = soft(128); s.albedo_color = Color(.42,.45,.55); s.vertex_color_use_as_albedo = true; s.proximity_fade_enabled = true; s.proximity_fade_distance = .7; d.material = s; q.draw_pass_1 = d; q.amount = 46; q.lifetime = 7; q.one_shot = true; q.explosiveness = .96; par.add_child(q); q.global_position = p; q.emitting = true; par.get_tree().create_timer(7.5).timeout.connect(q.queue_free)
static func petals(par: Node, snow := false) -> GPUParticles3D:
	var q := GPUParticles3D.new(); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(22, 7, 22); m.direction = Vector3(1,-.2,0); m.spread = 14; m.initial_velocity_min = 1.0; m.initial_velocity_max = 2.4; m.gravity = Vector3(0,-.16,0); m.angle_max = 360; m.angular_velocity_min = -160; m.angular_velocity_max = 160; m.scale_min = .6; m.scale_max = 1.3; m.turbulence_enabled = true; m.turbulence_noise_strength = .7; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .03; m.turbulence_influence_max = .10; m.particle_flag_rotate_y = true; q.process_material = m
	var d := QuadMesh.new(); d.size = Vector2(.045,.034); d.orientation = PlaneMesh.FACE_Y; var s := StandardMaterial3D.new(); s.albedo_color = Color(1,.78,.85); s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.emission_enabled = true; s.emission = Color(.55,.34,.40); s.emission_energy_multiplier = .22; s.backlight_enabled = true; s.backlight = Color(.5,.4,.4); d.material = s; q.draw_pass_1 = d; q.amount = 420; q.lifetime = 9; q.preprocess = 8; q.visibility_aabb = AABB(Vector3(-40,-15,-40), Vector3(80,30,80)); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(q)
	if snow:
		s.albedo_color = Color(.95, .97, 1.0); s.emission = Color(.5, .55, .65); d.size = Vector2(.045, .045); q.amount = 1100; m.gravity = Vector3(0, -.5, 0); m.initial_velocity_max = 1.6; m.spread = 40
	return q
static func puff(par: Node, p: Vector3, col: Color, n: int, v: float, size: float, life: float, grav := -1.0) -> void:
	burst(par, p, col, n, v, size, life, grav, false)
static func dust(par: Node, p: Vector3, n := 9) -> void:
	puff(par, p + Vector3(0, .1, 0), Color(.42, .42, .48, .38), n, 1.7, .32, .7, .3)
static func straw(par: Node, p: Vector3) -> void:
	puff(par, p, Color(.62, .47, .22, 1), 34, 4.2, .07, 1.1, -7)
## 튀는 피: 벤 방향으로 뻗는 줄기와 방울
static func blood(par: Node, p: Vector3, dir: Vector3, k := 1.0) -> void:
	var q := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = (dir + Vector3(0, .55, 0)).normalized()
	m.spread = 24
	m.initial_velocity_min = 2.0 * k
	m.initial_velocity_max = 7.5 * k
	m.gravity = Vector3(0, -11, 0)
	m.scale_min = .3
	m.scale_max = 1.3
	m.particle_flag_align_y = true
	q.process_material = m
	var d := QuadMesh.new()
	d.size = Vector2(.035, .17)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(.30, .010, .008)
	s.albedo_texture = soft()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = .25
	d.material = s
	q.draw_pass_1 = d
	q.amount = int(46 * k)
	q.lifetime = .75
	q.one_shot = true
	q.explosiveness = .93
	par.add_child(q)
	q.global_position = p
	q.emitting = true
	par.get_tree().create_timer(1.3).timeout.connect(q.queue_free)
	puff(par, p, Color(.26, .01, .01, .5), int(9 * k), 1.6, .22, .5, -2)
## 한 줄기 칼빛
static func slash(par: Node, a: Vector3, b: Vector3, col := Color(.75, .85, 1.1), life := .35) -> void:
	var y := b - a
	var L := y.length()
	if L < .1: return
	y /= L
	var m := MeshInstance3D.new()
	var c := SphereMesh.new()
	c.radius = .016
	c.height = L * 1.6
	c.radial_segments = 6
	c.rings = 10
	m.mesh = c
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = col
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(m)
	var x := y.cross(Vector3(.1, .95, .2)).normalized()
	m.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2)
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3(.02, 1.1, .02), life).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)
static func boom(par: Node, p: Vector3) -> void:
	burst(par, p, Color(5.0, 2.4, .7), 70, 13, .30, .55, -5)
	burst(par, p, Color(3.0, 1.3, .4), 50, 7, .07, 1.3, -9)
	puff(par, p, Color(.10, .09, .10, .85), 34, 5.0, 1.5, 2.2, 1.4)
	var l := OmniLight3D.new()
	l.light_color = Color(1, .6, .25)
	l.light_energy = 14
	l.omni_range = 17
	par.add_child(l)
	l.global_position = p + Vector3(0, 1, 0)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, .7)
	t.tween_callback(l.queue_free)
static func steam(par: Node, p: Vector3) -> void:
	var q := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 14
	m.initial_velocity_min = .35
	m.initial_velocity_max = .7
	m.gravity = Vector3(.1, .15, 0)
	m.scale_min = .6
	m.scale_max = 1.8
	var g := GradientTexture1D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0, .25, 1])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, .20), Color(1, 1, 1, 0)])
	g.gradient = gr
	m.color_ramp = g
	q.process_material = m
	var d := QuadMesh.new()
	d.size = Vector2(.35, .35)
	var s := StandardMaterial3D.new()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_texture = soft()
	s.vertex_color_use_as_albedo = true
	d.material = s
	q.draw_pass_1 = d
	q.amount = 14
	q.lifetime = 2.4
	q.visibility_range_end = 40
	par.add_child(q)
	q.global_position = p

static var STAR: Shader
## 날이 번쩍이는 별빛
static func star(par: Node, p: Vector3, col: Color, size: float, life := .3) -> void:
	if STAR == null:
		STAR = Shader.new()
		STAR.code = "shader_type spatial;render_mode unshaded,blend_add,cull_disabled,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;uniform vec4 col:source_color;uniform float k=1.0;void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}void fragment(){vec2 u=UV*2.0-1.0;float a=.55;u=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*u;float r=length(u);float s=.010/(abs(u.x*u.y)*9.0+.010)*pow(max(0.0,1.0-r),2.0)+.25*pow(max(0.0,1.0-r*2.6),2.0);ALBEDO=col.rgb*1.7;ALPHA=clamp(s*k,0.0,1.0);}"
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = STAR
	s.set_shader_parameter("col", col)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(m)
	m.global_position = p
	var t := m.create_tween()
	t.tween_method(func(v): s.set_shader_parameter("k", v), 1.0, 0.0, life)
	t.tween_callback(m.queue_free)
static func _p(par: Node, n: int, life: float, dirv: Vector3, spread: float, v0: float, v1: float, grav: Vector3, size: float, s0: float, s1: float, ramp: Array, tex := true, add := false, R := .3) -> GPUParticles3D:
	var q := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = R
	m.direction = dirv
	m.spread = spread
	m.initial_velocity_min = v0
	m.initial_velocity_max = v1
	m.gravity = grav
	m.scale_min = s0
	m.scale_max = s1
	m.angle_max = 360
	var g := GradientTexture1D.new()
	var gr := Gradient.new()
	var of := PackedFloat32Array()
	var co := PackedColorArray()
	for i in ramp.size():
		of.append(ramp[i][0])
		co.append(ramp[i][1])
	gr.offsets = of
	gr.colors = co
	g.gradient = gr
	m.color_ramp = g
	q.process_material = m
	var d := QuadMesh.new()
	d.size = Vector2(size, size)
	var s := StandardMaterial3D.new()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.vertex_color_use_as_albedo = true
	if tex: s.albedo_texture = soft()
	if add:
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		s.proximity_fade_enabled = true
		s.proximity_fade_distance = .6
	d.material = s
	q.draw_pass_1 = d
	q.amount = n
	q.lifetime = life
	par.add_child(q)
	return q
## 불에서 오르는 연기와 불티
static func column(par: Node, k: float) -> GPUParticles3D:
	var q := _p(par, 26, 3.6, Vector3.UP, 12, .9, 1.9, Vector3(.35, .5, .1), .9 * k, .7, 2.6, [[0, Color(.9, .35, .1, 0)], [.12, Color(.30, .16, .10, .55)], [.4, Color(.07, .065, .07, .50)], [1, Color(.05, .05, .06, 0)]], true, false, .35 * k)
	q.position.y = 1.1 * k
	return q
static func embers(par: Node, k: float) -> GPUParticles3D:
	var q := _p(par, 30, 1.9, Vector3.UP, 28, 1.2, 3.8, Vector3(.5, .7, .2), .032, .5, 1.4, [[0, Color(3.0, 1.5, .4, 1)], [.6, Color(2.4, .7, .1, 1)], [1, Color(1, .1, 0, 0)]], true, true, .5 * k)
	q.position.y = .5
	return q
static func hoof(par: Node, p: Vector3) -> void: puff(par, p + Vector3(0, .08, 0), Color(.40, .40, .46, .34), 7, 1.9, .28, .6, .2)
static func splash(par: Node, p: Vector3) -> void:
	burst(par, p, Color(.62, .74, .92, .75), 46, 5.2, .06, .7, -12, false)
	Snd.at("splash%d" % (randi() % 2), p, 2)
## 부서진 조각
static func debris(par: Node, p: Vector3, v: Vector3, n: int, mat: String) -> void:
	var M := load("res://mat/%s.tres" % mat)
	for i in n:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = .4
		var c := CollisionShape3D.new()
		var x := BoxShape3D.new()
		var sz := Vector3(randf_range(.05, .12), randf_range(.02, .04), randf_range(.18, .52))
		x.size = sz
		c.shape = x
		b.add_child(c)
		var m := MeshInstance3D.new()
		var g := BoxMesh.new()
		g.size = sz
		m.mesh = g
		m.material_override = M
		b.add_child(m)
		par.add_child(b)
		b.global_position = p + Vector3(randf_range(-.25, .25), randf_range(-.2, .3), randf_range(-.25, .25))
		b.rotation = Vector3(randf(), randf(), randf()) * TAU
		b.linear_velocity = v + Vector3(randf_range(-3, 3), randf_range(1.5, 4.5), randf_range(-3, 3))
		b.angular_velocity = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14))
		var t := b.create_tween()
		t.tween_interval(randf_range(5, 8))
		t.tween_property(m, "scale", Vector3(.01, .01, .01), .5)
		t.tween_callback(b.queue_free)
static var marks: Array = []
static func decal(par: Node, p: Vector3, tex: String, size: float, life := 45.0, a := 1.0) -> void:
	var r := G.ray(p + Vector3(0, .5, 0), p - Vector3(0, 3, 0))
	if r.is_empty(): return
	var d := Decal.new()
	d.texture_albedo = load("res://art/tex/%s.png" % tex)
	d.size = Vector3(size, 1.2, size)
	d.modulate = Color(1, 1, 1, a)
	d.upper_fade = .3
	d.lower_fade = .3
	d.distance_fade_enabled = true
	d.distance_fade_begin = 40
	d.cull_mask = 1
	par.add_child(d)
	d.global_position = r.position
	d.rotation.y = randf() * TAU
	marks.append(d)
	marks = marks.filter(func(q): return is_instance_valid(q))
	if marks.size() > 40: marks.pop_front().queue_free()
	var t := d.create_tween()
	t.tween_interval(life)
	t.tween_property(d, "modulate:a", 0.0, 4)
	t.tween_callback(d.queue_free)
static func scorch(par: Node, p: Vector3, s: float) -> void: decal(par, p, "scorch", s, 90)
