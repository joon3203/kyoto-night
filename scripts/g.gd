extends Node
## 전역 상태: 저장, 능력, 임무
signal lamp_out(pos: Vector3)
const SAVE := "user://kyoto3.json"
const UPS := [["neko","고양이 걸음","발소리가 40% 작아진다."],["ink","먹물 옷","등불 아래서도 덜 보인다."],["shu","수리검 주머니","수리검을 4개 더 지닌다."],["smk","화약 장인","연막을 2개 더 지닌다."],["hp","굳은살","한 번 더 버틴다."],["run","바람 발","달리기와 도약이 빨라진다."],["par","유수의 칼","받아치기 판정이 길어진다."],["edge","벼린 날","적의 자세가 더 빨리 무너진다."],["moon","달의 숨","기를 30 품고 밤을 시작한다."]]
var sv := {"m": 0, "up": {}, "q": 1, "sens": 1.0, "mem": [], "yen": 0, "cats": [], "end": ""}
var player: CharacterBody3D
var game: Node3D
var guards: Array = []
var smokes: Array = []
var beams: Array = []
var ropes: Array = []
var hays: Array = []
var hides: Array = []
var kegs: Array = []
var folk: Array = []
var touch := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary: sv.merge(d, true)
	sv.m = int(sv.m); sv.q = int(sv.q)
	var A := {"fwd":[KEY_W,KEY_UP],"back":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"run":[KEY_SHIFT],"crouch":[KEY_C],"jump":[KEY_SPACE],"roll":[KEY_CTRL,KEY_ALT],"shuriken":[KEY_F],"stone":[KEY_Q],"smoke":[KEY_R],"map":[KEY_M],"pause":[KEY_ESCAPE],"grapple":[KEY_G],"moon":[KEY_V],"use":[KEY_E],"iai":[KEY_X],"kick":[KEY_Z],"strip":[KEY_T],"sheath":[KEY_H],"lock":[KEY_TAB],"call":[KEY_B],"attack":[],"parry":[]}
	for a in A:
		InputMap.add_action(a, .3)
		for k in A[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for q in [["attack",MOUSE_BUTTON_LEFT],["parry",MOUSE_BUTTON_RIGHT],["grapple",MOUSE_BUTTON_MIDDLE],["kick",MOUSE_BUTTON_XBUTTON1]]:
		var e := InputEventMouseButton.new(); e.button_index = q[1]; InputMap.action_add_event(q[0], e)
	for q in [["attack",JOY_BUTTON_X],["parry",JOY_BUTTON_LEFT_SHOULDER],["jump",JOY_BUTTON_A],["roll",JOY_BUTTON_B],["crouch",JOY_BUTTON_RIGHT_STICK],["run",JOY_BUTTON_LEFT_STICK],["shuriken",JOY_BUTTON_RIGHT_SHOULDER],["stone",JOY_BUTTON_PADDLE1],["smoke",JOY_BUTTON_DPAD_DOWN],["pause",JOY_BUTTON_START],["map",JOY_BUTTON_BACK],["grapple",JOY_BUTTON_DPAD_UP],["moon",JOY_BUTTON_DPAD_RIGHT],["use",JOY_BUTTON_Y],["iai",JOY_BUTTON_DPAD_LEFT],["kick",JOY_BUTTON_PADDLE2],["lock",JOY_BUTTON_PADDLE3],["strip",JOY_BUTTON_PADDLE4]]:
		var e := InputEventJoypadButton.new(); e.button_index = q[1]; InputMap.action_add_event(q[0], e)
	for q in [["fwd",JOY_AXIS_LEFT_Y,-1],["back",JOY_AXIS_LEFT_Y,1],["left",JOY_AXIS_LEFT_X,-1],["right",JOY_AXIS_LEFT_X,1]]:
		var e := InputEventJoypadMotion.new(); e.axis = q[1]; e.axis_value = q[2]; InputMap.action_add_event(q[0], e)
func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(sv))
func up(k: String) -> int: return int(sv.up.get(k, 0))
func mission(n: int) -> Dictionary:
	if n < Story.CH.size(): return Story.CH[n]
	var r := RandomNumberGenerator.new()
	r.seed = n * 977
	var K := ["sanjo", "hana", "tosa", "tower", "shrine", "ikeda", "shijo", "south", "shop", "dojo"]
	var a: String
	var b: String
	while true:
		a = K[r.randi() % K.size()]
		b = K[r.randi() % K.size()]
		if a != b and City.PLACES[a][1].distance_to(City.PLACES[b][1]) > 110: break
	var A: String = City.PLACES[a][0]
	var B: String = City.PLACES[b][0]
	var d := {"t": "%d번째 밤" % (n + 1), "no": "이어지는 밤", "from": a, "g": mini(10, 6 + (n - 5) / 2), "lv": 3}
	match n % 3:
		0:
			d["i"] = "밀서 한 통. %s에서 %s까지." % [A, B]
			d["steps"] = [[b, "%s까지 밀서를 전하라" % B, ""]]
			if n % 2 == 0: d["time"] = int(City.PLACES[a][1].distance_to(City.PLACES[b][1]) / 1.7)
		1:
			d["i"] = "%s에 새 조장이 왔다. 소마가 지우던 자리를 다시 채우는 자다." % B
			d["steps"] = [[b, "%s의 조장을 쓰러뜨려라" % B, "", "hunt"]]
		_:
			d["i"] = "%s 근처에서 끌려간 사람이 있다." % B
			d["steps"] = [[b, "%s에 붙잡힌 사람을 구하라" % B, "", "rescue"]]
	return d
func ray(a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask); return player.get_world_3d().direct_space_state.intersect_ray(q)
func see(a: Vector3, b: Vector3) -> bool:
	for s in smokes:
		if Geometry3D.get_closest_point_to_segment(s, a, b).distance_to(s) < 3.6: return false
	return ray(a, b).is_empty()
func noise(p: Vector3, r: float) -> void:
	for g in guards: if is_instance_valid(g): g.hear(p, r)
