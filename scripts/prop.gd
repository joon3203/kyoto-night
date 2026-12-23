class_name Prop
extends RigidBody3D
## 들고, 차고, 던질 수 있는 물건
const SZ := {"barrel": Vector3(.62,.75,.62), "crate": Vector3(.9,.60,.62), "oke": Vector3(.72,.60,.72), "sign": Vector3(.4,1.6,.3), "andon": Vector3(.34,1.7,.34), "pot": Vector3(.5,.6,.5)}
var kind := "barrel"
var v: Node3D
var held := false
var flying := 0.0
var by_player := false
var hit: Array = []
var lamp: OmniLight3D
var gone := false
func setup(k: String, n: Node3D) -> void:
	kind = k
	v = n
	mass = 9
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	collision_layer = 1
	collision_mask = 1
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 3
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = SZ[k]
	c.shape = b
	c.position.y = b.size.y / 2
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = c.position
	add_child(c)
	body_entered.connect(_bump)
func adopt() -> void:
	v.reparent(self)
	v.transform = Transform3D(v.transform.basis, Vector3.ZERO)
func center() -> Vector3: return global_transform * Vector3(0, SZ[kind].y * .5, 0)
func light_up() -> void:
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1, .56, .24)
	lamp.light_energy = 2.4
	lamp.omni_range = 9
	lamp.position.y = 1.4
	add_child(lamp)
func grab() -> void:
	held = true
	freeze = true
	collision_layer = 0
	collision_mask = 0
func launch(vel: Vector3) -> void:
	held = false
	freeze = false
	sleeping = false
	flying = 1.6
	by_player = true
	hit = []
	linear_velocity = vel
	angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
	collision_mask = 1
	collision_layer = 0
	get_tree().create_timer(.18, false).timeout.connect(func(): if is_instance_valid(self) and not held: collision_layer = 1)
func drop() -> void:
	held = false
	freeze = false
	sleeping = false
	collision_layer = 1
	collision_mask = 1
func _bump(_b) -> void:
	if flying > 0 and linear_velocity.length() > 3.0 and flying < 1.55: shatter.call_deferred()
func _physics_process(d: float) -> void:
	if flying <= 0: return
	flying -= d
	var c := center()
	var s := linear_velocity.length()
	if s < 4: return
	for g in G.guards:
		if g.dead or g.gone or g in hit or g.global_position.distance_to(c - Vector3(0, .9, 0)) > 1.25: continue
		hit.append(g)
		g.launch(linear_velocity.normalized() * 6.5 + Vector3(0, 2.4, 0), true)
		if kind == "andon": Fire.on_person(g)
		shatter()
		return
	for n in G.folk:
		if not is_instance_valid(n) or n in hit or n.is_down() or n.center().distance_to(c) > 1.1: continue
		hit.append(n)
		n.knock(linear_velocity.normalized() * 5 + Vector3(0, 2.2, 0), by_player)
		if kind == "andon": Fire.on_person(n)
		shatter()
		return
func shatter() -> void:
	if gone: return
	gone = true
	var p := center()
	Snd.at("crash", p, 3)
	G.noise(p, 15)
	FX.debris(get_parent(), p, linear_velocity * .3, 9 if kind != "pot" else 6, "deck" if kind != "pot" else "stone")
	FX.dust(get_parent(), p, 8)
	if kind == "andon": G.game.town.ignite(p, 1.0, true)
	elif kind == "barrel": FX.splash(get_parent(), p)
	elif randf() < .4: G.game.town.drop_coin(p)
	G.game.town.props.erase(self)
	if G.player.item == self: G.player.item = null
	queue_free()
