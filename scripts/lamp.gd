extends Node3D
## 끌 수 있는 등불
@export var kind := "chochin"
@export var start_on := true
var on := true; var decor := false; var li: OmniLight3D; var mesh: Node3D; var base := 1.0; var ph := 0.0
const LIT := preload("res://mat/lantern.tres"); const OFF := preload("res://mat/lantern_off.tres")
const R := {"chochin": 8.5, "andon": 8.0, "stone": 6.5, "hand": 9.5, "room": 7.0, "lines": 9.5, "memory": 6.0}
func center() -> Vector3:
	return global_position + (Vector3(0, 1.42, 0) if kind == "andon" else Vector3.ZERO)
func radius() -> float: return R[kind]
func _ready() -> void:
	add_to_group("lamp"); decor = kind in ["room", "lines"]; ph = randf() * 20
	if kind == "chochin" or kind == "andon":
		mesh = load("res://art/bld/%s.glb" % kind).instantiate(); add_child(mesh)
	li = OmniLight3D.new(); add_child(li); li.light_color = Color(1.0, .56, .24); li.omni_range = R[kind]; li.omni_attenuation = 1.25; li.light_size = .12; li.light_volumetric_fog_energy = 1.7
	base = {"chochin": 2.1, "andon": 2.0, "stone": 1.3, "hand": 2.6, "room": 1.9, "lines": 1.5, "memory": 1.6}[kind]; li.light_energy = base; li.light_specular = .8
	li.position = Vector3(0, 1.42, 0) if kind == "andon" else Vector3(0, -.12, 0); li.distance_fade_enabled = true; li.distance_fade_begin = 70; li.distance_fade_length = 25; li.shadow_bias = .06
	if kind == "lines": li.light_volumetric_fog_energy = .6
	if not start_on: set_on(false)
func set_on(v: bool) -> void:
	on = v; li.visible = v
	if mesh:
		for m: MeshInstance3D in mesh.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				if m.mesh.surface_get_material(i) == LIT or m.get_surface_override_material(i): m.set_surface_override_material(i, null if v else OFF)
func _process(_d: float) -> void:
	if on:
		var t := Time.get_ticks_msec() * .001 + ph; li.light_energy = base * (.93 + .05 * sin(t * 7.3) + .04 * sin(t * 13.1))
		if mesh and kind == "chochin": mesh.rotation.x = sin(t * 1.3) * .05; mesh.rotation.z = sin(t * .9) * .04
