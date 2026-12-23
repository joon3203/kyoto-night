extends Node3D
## 화약통: 수리검이나 칼에 맞으면 터진다
var on := true
var vis_node: Node3D
func center() -> Vector3: return global_position + Vector3(0, .35, 0)
func struck() -> void:
	if not on: return
	on = false
	G.kegs.erase(self)
	if is_instance_valid(vis_node) and vis_node: vis_node.visible = false
	var p := center()
	FX.boom(get_parent(), p)
	Snd.at("boom", p, 9)
	G.game.hitstop(.06)
	var pl = G.player
	var D: float = pl.global_position.distance_to(p)
	pl.shake = clampf(1.0 - D / 30.0, 0, .6)
	if D < 3.6:
		pl.inv = 0 if pl.st != pl.S.SPECIAL else 1
		if pl.st == pl.S.BLOCK: pl.go(pl.S.MOVE)
		pl.hurt(null, true, true)
	G.noise(p, 40)
	for g in G.guards:
		if g.dead or g.gone: continue
		var v: Vector3 = g.global_position - global_position
		if v.length() < 5.2:
			if g.boss: g.stagger(2)
			else:
				g.velocity = Vector3(v.x, 0, v.z).normalized() * 9 + Vector3(0, 6, 0)
				g.die(true, "back")
		elif v.length() < 9: g.stagger(1.6)
	for k in G.kegs.duplicate():
		if k.global_position.distance_to(p) < 5: get_tree().create_timer(.18, false).timeout.connect(k.struck)
