extends SceneTree
const T := "res://art/tex/"
func tex(n): return load(T + n) if ResourceLoader.exists(T + n) else null
func std(n: String, t: String, o := {}) -> void:
	var m := StandardMaterial3D.new()
	m.resource_name = n
	if t != "":
		m.albedo_texture = tex(t + "_a.jpg")
		if tex(t + "_n.png"):
			m.normal_enabled = true
			m.normal_texture = tex(t + "_n.png")
			m.normal_scale = o.get("ns", 1.0)
		if tex(t + "_r.jpg"):
			m.roughness_texture = tex(t + "_r.jpg")
	m.roughness = o.get("r", 1.0)
	m.metallic = o.get("m", 0.0)
	m.metallic_specular = o.get("sp", 0.5)
	m.albedo_color = o.get("c", Color.WHITE)
	var s = o.get("uv", 1.0)
	m.uv1_scale = Vector3(s, s, s)
	if o.get("tri", false): m.uv1_triplanar = true; m.uv1_world_triplanar = true
	if o.get("two", false): m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if o.get("vc", false): m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = o.get("srgb", false)
	if o.has("e"): m.emission_enabled = true; m.emission = o.e; m.emission_energy_multiplier = o.get("ee", 1.0)
	if o.get("rim", 0.0) > 0: m.rim_enabled = true; m.rim = o.rim; m.rim_tint = 0.6
	if o.has("sss"): m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = o.sss; m.subsurf_scatter_skin_mode = true
	if o.has("aniso"): m.anisotropy_enabled = true; m.anisotropy = o.aniso
	ResourceSaver.save(m, "res://mat/%s.tres" % n)
func sh(n: String, s: String, p: Dictionary) -> void:
	var m := ShaderMaterial.new(); m.resource_name = n; m.shader = load("res://shaders/%s.gdshader" % s)
	for k in p: m.set_shader_parameter(k, p[k])
	ResourceSaver.save(m, "res://mat/%s.tres" % n)
func _init() -> void:
	std("wood", "wood", {c = Color(1.25,1.15,1.05), r = .85}); std("plank", "plank", {c = Color(1.35,1.25,1.2)}); std("deck", "deck", {r = .9}); std("plaster", "plaster"); std("white", "white"); std("earth", "earth")
	std("kawara", "kawara", {c = Color(1.05,1.1,1.2), r = .72, sp = .6}); std("ishigaki", "ishigaki", {ns = 1.2}); std("stone", "gravel", {c = Color(.75,.76,.78), ns = .35}); std("bamboo", "bamboo", {r = .9, two = true}); std("bark", "bark"); std("moss", "moss"); std("ishi3", "ishigaki", {tri = true, uv = .55}); std("bed", "gravel", {tri = true, uv = .5, c = Color(.42,.44,.46), r = .6})
	std("straw", "straw", {two = true}); std("metal", "", {c = Color(.10,.11,.11), r = .42, m = .85}); std("gold", "", {c = Color(.72,.52,.22), r = .34, m = 1.0}); std("dark", "", {c = Color(.006,.005,.005), r = 1.0, sp = .1})
	std("vermil", "wood", {c = Color(5.2,.85,.42), r = .7})
	for q in [["a", Color(.07,.12,.30)], ["b", Color(.42,.06,.045)], ["c", Color(.17,.21,.13)]]: std("solid_" + q[0], "", {c = q[1], r = .45})
	for q in [["noren_a", Color(.07,.12,.30)], ["noren_b", Color(.42,.06,.045)], ["noren_c", Color(.17,.21,.13)], ["cl_w", Color(.80,.78,.73)], ["cl_f", Color(.72,.27,.20)]]: sh(q[0], "cloth", {tex = tex("cloth_a.jpg"), nrm = tex("cloth_n.png"), tint = q[1]})
	std("flower", "", {c = Color(.70,.15,.10), r = .6}); sh("leaf", "leaf", {tex = tex("leaf.png"), sway = .05})
	std("paper_dark", "paper", {c = Color(.30,.30,.33)})
	sh("paper_lit", "paper", {tex = tex("paper_a.jpg")}); sh("lantern", "paper", {tex = tex("paper_a.jpg"), energy = 3.4, glow = Color(1.0,.42,.12)})
	std("lantern_off", "paper", {c = Color(.42,.36,.30)})
	sh("sakura", "leaf", {tex = tex("sakura.png"), glow = .035, sway = .10}); sh("pine", "leaf", {tex = tex("pine.png"), tint = Color(1.3,1.3,1.2), sway = .03}); sh("willow", "leaf", {tex = tex("willow.png"), sway = .34})
	std("charred", "wood", {c = Color(.055,.045,.04), r = .95})
	# 말
	std("horse_main", "cloth", {c = Color(.235,.105,.050), uv = 2.0, ns = .25, r = .85, sp = .3, rim = .35}); std("horse_dark", "cloth", {c = Color(.10,.045,.025), uv = 2.0, ns = .25, r = .85, sp = .3, rim = .35}); std("horse_light", "cloth", {c = Color(.30,.15,.075), uv = 2.0, ns = .25, r = .85, sp = .3, rim = .35})
	std("horse_hair", "wood", {c = Color(.10,.085,.08), r = .5, aniso = .8, rim = .5}); std("horse_hoof", "", {c = Color(.09,.075,.06), r = .45}); std("horse_muz", "", {c = Color(.06,.042,.035), r = .6}); std("horse_eye", "", {c = Color(.012,.008,.006), r = .06, sp = .9})
	std("horse_cloth", "cloth", {c = Color(.42,.05,.04), uv = 2.0, two = true}); std("horse_saddle", "", {c = Color(.045,.028,.022), r = .28, sp = .7, two = true}); std("horse_cord", "cloth", {c = Color(.55,.40,.16), uv = 6.0}); std("horse_iron", "", {c = Color(.25,.25,.27), r = .35, m = .9})
	# 인물
	std("skin", "", {vc = true, c = Color(1.24,1.02,.86), r = .46, sss = .45, sp = .5, rim = .45}); std("eye", "", {vc = true, r = .08, sp = .7}); std("hair", "wood", {c = Color(.13,.12,.14), r = .42, aniso = .8, rim = .5})
	std("kimono", "cloth", {c = Color(.075,.095,.19), two = true, rim = .35}); std("hakama", "cloth", {c = Color(.050,.060,.115), two = true, rim = .3}); std("wrap", "cloth", {c = Color(.10,.10,.13), two = true}); std("scarf", "cloth", {c = Color(.58,.045,.03), two = true, rim = .3}); std("obi", "cloth", {c = Color(.33,.05,.045), two = true})
	std("tabi", "cloth", {c = Color(.07,.07,.09)}); std("cord", "cloth", {c = Color(.12,.10,.18), uv = 3.0}); std("saya", "", {c = Color(.02,.012,.016), r = .16, sp = .7}); std("steel", "", {c = Color(.80,.84,.90), r = .15, m = 1.0})
	for w in ["sh", "cap"]:
		std(w + "_kimono", "cloth", {c = Color(.06,.06,.075), two = true}); std(w + "_hakama", "cloth", {c = Color(.21,.22,.27) if w == "sh" else Color(.085,.085,.10), two = true}); std(w + "_white", "cloth", {c = Color(.85,.84,.80), two = true}); std(w + "_tabi", "cloth", {c = Color(.8,.78,.74)})
	sh("sh_haori", "haori", {tex = tex("cloth_a.jpg"), nrm = tex("cloth_n.png"), base = Color(.22,.56,.68), hem = Color(.92,.92,.88)}); sh("cap_haori", "haori", {tex = tex("cloth_a.jpg"), nrm = tex("cloth_n.png"), base = Color(.035,.035,.05), hem = Color(.60,.08,.05)})
	for w in {"haru": [Color(.62,.25,.15), Color(.10,.15,.28), Color(.8,.78,.74)], "man": [Color(.16,.21,.32), Color(.12,.12,.14), Color(.55,.50,.42)], "spear": [Color(.06,.06,.07), Color(.16,.15,.15), Color(.1,.1,.1)], "bow": [Color(.22,.13,.09), Color(.12,.10,.09), Color(.2,.18,.15)], "soma": [Color(.05,.055,.08), Color(.085,.12,.25), Color(.85,.83,.8)]}.keys():
		var q = {"haru": [Color(.62,.25,.15), Color(.10,.15,.28), Color(.8,.78,.74)], "man": [Color(.16,.21,.32), Color(.12,.12,.14), Color(.55,.50,.42)], "spear": [Color(.06,.06,.07), Color(.16,.15,.15), Color(.1,.1,.1)], "bow": [Color(.22,.13,.09), Color(.12,.10,.09), Color(.2,.18,.15)], "soma": [Color(.05,.055,.08), Color(.085,.12,.25), Color(.85,.83,.8)]}[w]
		std(w + "_kimono", "cloth", {c = q[0], two = true, rim = .25}); std(w + "_hakama", "cloth", {c = q[1], two = true}); std(w + "_obi", "cloth", {c = q[1] if w == "haru" else Color(.33,.05,.045), two = true}); std(w + "_tabi", "cloth", {c = q[2]}); std(w + "_white", "cloth", {c = Color(.85,.84,.80), two = true})
	sh("spear_haori", "haori", {tex = tex("cloth_a.jpg"), nrm = tex("cloth_n.png"), base = Color(.05,.17,.19), hem = Color(.75,.72,.62)}); sh("soma_haori", "haori", {tex = tex("cloth_a.jpg"), nrm = tex("cloth_n.png"), base = Color(.80,.83,.86), hem = Color(.22,.56,.68)})
	var fn := FastNoiseLite.new(); fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fn.frequency = .012; fn.fractal_octaves = 5
	var im := fn.get_seamless_image(512, 512); im.save_png("res://art/tex/noise.png")
	quit()
