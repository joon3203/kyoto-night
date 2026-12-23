class_name Fire
extends Node3D
## 번지는 불
var life := 14.0
var full := 14.0
var size := 1.0
var tick := 0.0
var hurt_t := 0.0
var who = null
var fl: Array = []
var li: OmniLight3D
var smoke: GPUParticles3D
var spark: GPUParticles3D
var target := {}
static func on_person(q) -> void:
	if not is_instance_valid(q) or q.get("burning"): return
	q.burning = true
	var f := Fire.new()
	f.who = q
	f.size = .55
	f.life = 4.5
	G.game.box.add_child(f)
	f.global_position = q.global_position
func _ready() -> void:
	full = life
	var n := 5 if who == null else 3
	for i in n:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.center_offset = Vector3(0, .5, 0)
		m.mesh = q
		m.material_override = G.game.town.fire_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var a := i * 2.4
		m.position = Vector3(cos(a), 0, sin(a)) * (.42 * size if i else 0.0)
		m.set_meta("s", Vector3(1.5, 2.3, 1) * size * (1.0 if i == 0 else randf_range(.5, .8)))
		fl.append(m)
	li = OmniLight3D.new()
	li.light_color = Color(1, .48, .16)
	li.omni_range = 11 * size + 3
	li.light_volumetric_fog_energy = 2.0
	li.position.y = 1.2 * size
	li.shadow_enabled = G.sv.q > 0 and who == null
	add_child(li)
	smoke = FX.column(self, size)
	spark = FX.embers(self, size)
	Snd.at("ignite", global_position, 2)
func _process(d: float) -> void:
	life -= d * (1.0 + 1.6 * G.game.town.rain)
	var k := clampf(life / 3.0, 0, 1) * clampf((full - life) * 1.4, 0, 1)
	var t := Time.get_ticks_msec() * .001
	for m in fl: m.scale = (m.get_meta("s") as Vector3) * Vector3(k, k, 1) + Vector3(.01, .01, 0)
	li.light_energy = 2.5 * size * k * (.85 + .1 * sin(t * 11 + position.x) + .08 * sin(t * 23))
	if who != null:
		if not is_instance_valid(who):
			queue_free()
			return
		global_position = who.global_position + Vector3(0, .35 if not who.get("dead") else .05, 0)
	if life < 2.5:
		smoke.emitting = false
		spark.emitting = false
	if life <= 0:
		if who != null and is_instance_valid(who): who.burning = false
		G.game.town.fires.erase(self)
		queue_free()
func _physics_process(d: float) -> void:
	if who != null:
		if is_instance_valid(who) and who.has_method("burn_tick"): who.burn_tick(d)
		return
	tick -= d
	if tick > 0: return
	tick = .35
	if life > 2 and life < full - 1.2: G.game.town.spread(self)
	var p := global_position
	var R := 1.25 * size
	var pl = G.player
	if pl.global_position.distance_to(p) < R and pl.st != pl.S.ROLL: pl.hurt(null, true, true)
	for g in G.guards:
		if not g.dead and not g.gone and not g.burning and g.global_position.distance_to(p) < R: on_person(g)
	for n in G.folk:
		if is_instance_valid(n) and not n.burning and n.global_position.distance_to(p) < R: on_person(n)
	for k in G.kegs.duplicate():
		if k.global_position.distance_to(p) < 2.6: k.struck()
	for h in G.game.town.horses:
		if is_instance_valid(h) and h.rider == null and h.global_position.distance_to(p) < 9: h.bolt(p)
