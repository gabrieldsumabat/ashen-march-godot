class_name Armour
extends RefCounted
## Low-poly armour built in code and hung on the skeleton's bones, so it moves and falls with the
## body. Shapes are kept simple and chunky to match the Valheim-like look.

static func dress(skel: Skeleton3D, kind: String) -> void:
	var iron := Sword.crunchy(Color(0.36, 0.35, 0.33), 16, 0.6, 1.0)
	iron.metallic = 0.55
	iron.roughness = 0.55
	var black := Sword.crunchy(Color(0.16, 0.15, 0.15), 16, 0.6, 1.0)
	black.metallic = 0.6
	black.roughness = 0.5
	var cloth := Sword.crunchy(Color(0.38, 0.12, 0.1), 16, 0.6, 1.0)   # dull red
	var leather := Sword.crunchy(Color(0.26, 0.19, 0.13))
	match kind:
		"halberdier":
			# kettle hat: a domed cap with a wide brim
			_on(skel, "Head", _sphere(0.15, 0.13), iron, Vector3(0, 0.13, 0.0))
			_on(skel, "Head", _cyl(0.24, 0.24, 0.02, 10), iron, Vector3(0, 0.1, 0.0))
			# brigandine over the chest and belly
			_on(skel, "spine_03", _box(0.42, 0.34, 0.3), leather, Vector3(0, 0.08, 0.0))
			_on(skel, "spine_01", _box(0.38, 0.24, 0.27), leather, Vector3(0, 0.05, 0.0))
			for s in ["l", "r"]:
				_on(skel, "upperarm_" + s, _sphere(0.1, 0.08), iron, Vector3(0, 0.04, 0))
		"knight":
			# great helm: a flat-topped barrel with a dark eye slit
			_on(skel, "Head", _cyl(0.14, 0.15, 0.32, 8), black, Vector3(0, 0.1, 0.0))
			_on(skel, "Head", _box(0.22, 0.025, 0.05), _dark(), Vector3(0, 0.13, 0.13))
			_on(skel, "Head", _box(0.04, 0.12, 0.04), black, Vector3(0, 0.28, 0.0))   # crest ridge
			_on(skel, "spine_03", _box(0.46, 0.4, 0.34), black, Vector3(0, 0.08, 0.0))
			_on(skel, "spine_01", _box(0.42, 0.26, 0.3), black, Vector3(0, 0.05, 0.0))
			_on(skel, "pelvis", _box(0.44, 0.3, 0.32), cloth, Vector3(0, -0.12, 0.0))     # tabard skirt
			for s in ["l", "r"]:
				_on(skel, "upperarm_" + s, _sphere(0.14, 0.11), black, Vector3(0, 0.04, 0))
				_on(skel, "lowerarm_" + s, _cyl(0.065, 0.055, 0.24, 6), black, Vector3(0, 0.13, 0))
				_on(skel, "thigh_" + s, _cyl(0.1, 0.085, 0.3, 6), black, Vector3(0, 0.18, 0))
				_on(skel, "calf_" + s, _cyl(0.075, 0.065, 0.3, 6), black, Vector3(0, 0.18, 0))


static func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.02)
	return m


static func _on(skel: Skeleton3D, bone: String, mesh: Mesh, mat: Material, offset: Vector3) -> void:
	if skel.find_bone(bone) < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = offset
	att.add_child(mi)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(top: float, bottom: float, h: float, seg: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _sphere(r: float, h: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h * 2.0
	s.radial_segments = 8
	s.rings = 4
	s.is_hemisphere = false
	return s
