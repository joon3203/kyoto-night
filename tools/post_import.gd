@tool
extends EditorScenePostImport
## GLB 재질을 이름이 같은 res://mat/*.tres 로 바꾼다.
func _post_import(scene: Node) -> Object:
	_go(scene)
	return scene
func _go(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m:
				var who := get_source_file().get_file().get_basename()
				var nm := m.resource_name if m.resource_name != "" else String(n.mesh.get("surface_%d/name" % i))
				for p in ["res://mat/%s_%s.tres" % [who, nm], "res://mat/%s.tres" % nm]:
					if ResourceLoader.exists(p):
						n.mesh.surface_set_material(i, load(p))
						break
	for c in n.get_children():
		_go(c)
