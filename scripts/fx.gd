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
