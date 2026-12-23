class_name Look
extends RefCounted
## 밤 하늘, 달빛, 안개, 후처리
const MOON := Vector3(-0.46, 0.44, 0.60)
static func setup(par: Node) -> Dictionary:
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e
	var sk := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader"); sm.set_shader_parameter("noise", load("res://art/tex/noise.png")); sm.set_shader_parameter("moon", MOON)
	sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.30, .40, .72); e.ambient_light_energy = .68
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.75; e.tonemap_white = 6.0
	e.ssao_enabled = true; e.ssao_radius = 1.3; e.ssao_intensity = 2.6; e.ssao_light_affect = .15
	e.ssil_enabled = true; e.ssil_intensity = 1.2; e.ssil_radius = 6.0
	e.ssr_enabled = true; e.ssr_max_steps = 72; e.ssr_fade_in = .1; e.ssr_fade_out = 3.0; e.ssr_depth_tolerance = .5
	e.glow_enabled = true; e.glow_intensity = .75; e.glow_strength = 1.05; e.glow_bloom = .05; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; e.glow_hdr_threshold = .95
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(.085, .115, .205); e.fog_light_energy = 1.0; e.fog_density = .0042; e.fog_sky_affect = .0; e.fog_height = 3.0; e.fog_height_density = .016
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = .010; e.volumetric_fog_albedo = Color(.72, .80, 1.0); e.volumetric_fog_length = 90; e.volumetric_fog_anisotropy = .35; e.volumetric_fog_ambient_inject = .25; e.volumetric_fog_sky_affect = .0
	e.adjustment_enabled = true; e.adjustment_contrast = 1.07; e.adjustment_saturation = 1.18
	par.add_child(we)
	var m := DirectionalLight3D.new(); m.light_color = Color(.62, .74, 1.0); m.light_energy = .95; m.light_angular_distance = .6; m.shadow_enabled = true; m.directional_shadow_max_distance = 95; m.directional_shadow_split_1 = .07; m.directional_shadow_split_2 = .2; m.directional_shadow_split_3 = .5; m.shadow_blur = 1.2; m.light_volumetric_fog_energy = .8; m.directional_shadow_blend_splits = true
	par.add_child(m); m.look_at_from_position(MOON * 50, Vector3.ZERO)
	return {"env": e, "moon": m}
## 0=밤, 1=새벽
static func dawn(d: Dictionary, k: float) -> void:
	var e: Environment = d.env; var m: DirectionalLight3D = d.moon
	(e.sky.sky_material as ShaderMaterial).set_shader_parameter("dawn", k)
	m.light_color = Color(.62, .74, 1.0).lerp(Color(1.0, .70, .48), k); m.light_energy = lerpf(.95, 1.5, k)
	m.look_at_from_position(MOON.lerp(Vector3(.75, .20, -.25), k) * 50, Vector3.ZERO)
	e.ambient_light_color = Color(.30, .40, .72).lerp(Color(.62, .56, .66), k); e.ambient_light_energy = lerpf(.64, 1.0, k)
	e.fog_light_color = Color(.085, .115, .205).lerp(Color(.62, .44, .42), k)
