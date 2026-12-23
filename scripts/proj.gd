extends Node3D
## 던지거나 쏜 것: 수리검(shu), 유인용 돌(stone), 경비가 던진 돌(rock), 화살(arrow)
var kind := "shu"
var v := Vector3.ZERO
var target = null
var from = null
var t := 0.0
var back := false
func _ready() -> void:
	var m := MeshInstance3D.new()
	match kind:
		"shu":
			var c := CylinderMesh.new()
			c.top_radius = .07
			c.bottom_radius = .07
			c.height = .008
			c.radial_segments = 4
			m.mesh = c
			m.material_override = load("res://mat/steel.tres")
		"arrow":
			var c := CylinderMesh.new()
			c.top_radius = .008
			c.bottom_radius = .012
			c.height = .85
			c.radial_segments = 5
			m.mesh = c
			m.rotation.x = -PI / 2
			m.material_override = load("res://mat/bamboo.tres")
		_:
			var s := SphereMesh.new()
			s.radius = .05
			s.height = .09
			s.radial_segments = 7
			s.rings = 4
			m.mesh = s
			m.material_override = load("res://mat/stone.tres")
	add_child(m)
func _physics_process(d: float) -> void:
	t += d
	if kind in ["stone", "rock"]: v.y -= 12 * d
	elif kind == "shu" and is_instance_valid(target) and target:
		var c: Vector3 = target.center() if target.has_method("center") else target.global_position + Vector3(0, 1.2, 0)
		v = (c - global_position).normalized() * 34
		if global_position.distance_to(c) < .8:
			_hit()
			return
	var a := global_position
	var b := a + v * d
	if kind == "arrow": look_at(b + v, Vector3.UP if absf(v.normalized().y) < .95 else Vector3.RIGHT)
	else: rotation.y += d * 40
	var p = G.player
	if kind in ["rock", "arrow"] and not back and p:
		var c: Vector3 = p.global_position + Vector3(0, 1.0 if not p.crouch else .6, 0)
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < .62:
			var r: String = p.hurt(null, true)
			if r == "parry" and kind == "arrow" and is_instance_valid(from) and from and not from.dead: # 화살 되돌리기
				back = true
				v = (from.global_position + Vector3(0, 1.2, 0) - a).normalized() * 46
				G.game.hud.say("화살 되돌리기", .8)
				return
			if r != "miss":
				queue_free()
				return
	if back and is_instance_valid(from) and from and not from.dead:
		if global_position.distance_to(from.global_position + Vector3(0, 1.2, 0)) < 1.3:
			FX.blood(get_parent(), from.global_position + Vector3(0, 1.2, 0), v.normalized())
			Snd.at("cut", from.global_position, 2)
			from.die(false, "back")
			queue_free()
			return
	var h := G.ray(a, b)
	if h and t > .03:
		if kind == "stone":
			Snd.at("stone", h.position, 4)
			G.noise(h.position, 17)
			FX.puff(get_parent(), h.position, Color(.4, .4, .42, .6), 8, 2, .05, .4)
		else: Snd.at("stone", h.position, -4)
		queue_free()
		return
	global_position = b
	if t > 4: queue_free()
func _hit() -> void:
	if target.is_in_group("lamp"):
		target.set_on(false)
		Snd.at("douse", global_position, 2)
		FX.burst(get_parent(), global_position, Color(2.4, 1.2, .4), 14, 2.2, .04, .7, -4)
		G.noise(global_position, 8.5)
	elif target.has_method("struck"): target.struck()
	queue_free()
