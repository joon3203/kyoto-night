extends Node3D
var V := [
 [Vector3(72,1.7,44),Vector3(73,2.6,20),"hana"],[Vector3(6,2.2,1),Vector3(60,2.6,-1),"shijo"],[Vector3(70.5,1.6,33),Vector3(78,1.5,29.5),"lamp"],
 [Vector3(30,13,45),Vector3(60,4,10),"roof"],[Vector3(46,14,-6),Vector3(46,8,-24),"tower"],[Vector3(22,1.8,66),Vector3(22,3,20),"work"],[Vector3(-45,2,40),Vector3(-85,-2,18),"river"],[Vector3(40,2,55),Vector3(52,1.5,30),"yard"]]
func _ready() -> void:
	add_child(load("res://world.scn").instantiate()); Look.setup(self); var c := Camera3D.new(); add_child(c); c.fov = 62; c.far = 1500
	var want := OS.get_cmdline_user_args()
	for v in V:
		if want.size() and not v[2] in want: continue
		c.look_at_from_position(v[0], v[1])
		for i in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/v_%s.jpg" % v[2], .92); print(v[2], " ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " dc ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " t ", Time.get_ticks_msec())
	get_tree().quit()
