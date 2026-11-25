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
	# block style: every piece is a box placed in body terms (x right, y up, z forward), sized to
	# sit over the block body (head cube 0.24 x 0.26, centred 0.11 above the head bone)
	var B := func(bone: String, size: Vector3, mat: Material, at: Vector3) -> void:
		Blocky.box_on(skel, bone, size, mat, at)
	match kind:
		"halberdier":
			# kettle hat: a flat iron cap and a wide brim
			B.call("Head", Vector3(0.28, 0.12, 0.28), iron, Vector3(0, 0.27, 0))
			B.call("Head", Vector3(0.42, 0.03, 0.42), iron, Vector3(0, 0.22, 0))
			# brigandine over chest and belly, iron studs on the shoulders
			B.call("spine_03", Vector3(0.44, 0.3, 0.28), leather, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.38, 0.22, 0.26), leather, Vector3(0, 0.08, 0))
			for s in ["l", "r"]:
				B.call("upperarm_" + s, Vector3(0.16, 0.12, 0.16), iron, Vector3(0, 0.02, 0))
		"knight":
			# great helm: a black box over the whole head, a dark eye slit and a ridge on top
			B.call("Head", Vector3(0.3, 0.34, 0.3), black, Vector3(0, 0.12, 0))
			B.call("Head", Vector3(0.24, 0.03, 0.02), _dark(), Vector3(0, 0.15, 0.155))
			B.call("Head", Vector3(0.04, 0.06, 0.26), black, Vector3(0, 0.31, 0))
			# plate over the body, a red tabard skirt
			B.call("spine_03", Vector3(0.48, 0.38, 0.32), black, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.42, 0.26, 0.3), black, Vector3(0, 0.08, 0))
			B.call("pelvis", Vector3(0.42, 0.34, 0.3), cloth, Vector3(0, -0.1, 0))
			for s in ["l", "r"]:
				B.call("upperarm_" + s, Vector3(0.2, 0.16, 0.2), black, Vector3(0, 0.03, 0))
				B.call("lowerarm_" + s, Vector3(0.14, 0.22, 0.14), black, Vector3(0, -0.12, 0))
				B.call("thigh_" + s, Vector3(0.19, 0.3, 0.19), black, Vector3(0, -0.2, 0))
				B.call("calf_" + s, Vector3(0.16, 0.3, 0.16), black, Vector3(0, -0.2, 0))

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
