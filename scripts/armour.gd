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


## What a man's kit shows on him (UnitKits), for the kinds without a fixed suit: his helm or coif,
## his mail, brigandine, plates or leather jack, his mail or plate leggings.
static func from_kit(skel: Skeleton3D, kit: Dictionary) -> void:
	var iron := Sword.crunchy(Color(0.36, 0.35, 0.33), 16, 0.6, 1.0)
	iron.metallic = 0.55
	iron.roughness = 0.55
	var mail := Sword.crunchy(Color(0.43, 0.43, 0.42), 16, 0.6, 1.0)
	mail.metallic = 0.45
	mail.roughness = 0.7
	var black := Sword.crunchy(Color(0.16, 0.15, 0.15), 16, 0.6, 1.0)
	black.metallic = 0.6
	var leather := Sword.crunchy(Color(0.3, 0.21, 0.14))
	var padding := Sword.crunchy(Color(0.62, 0.56, 0.44))
	var B := func(bone: String, size: Vector3, mat: Material, at: Vector3) -> void:
		Blocky.box_on(skel, bone, size, mat, at)
	match _id(kit, "head"):
		"coif":
			B.call("Head", Vector3(0.29, 0.08, 0.29), padding, Vector3(0, 0.26, -0.01))
			B.call("Head", Vector3(0.29, 0.24, 0.05), padding, Vector3(0, 0.15, -0.13))
		"nasal_helm":
			B.call("Head", Vector3(0.28, 0.11, 0.28), iron, Vector3(0, 0.27, 0))
			B.call("Head", Vector3(0.04, 0.13, 0.03), iron, Vector3(0, 0.15, 0.15))
		"kettle_helm":
			B.call("Head", Vector3(0.28, 0.12, 0.28), iron, Vector3(0, 0.27, 0))
			B.call("Head", Vector3(0.42, 0.03, 0.42), iron, Vector3(0, 0.22, 0))
		"bascinet":
			B.call("Head", Vector3(0.3, 0.32, 0.3), iron, Vector3(0, 0.14, 0))
			B.call("Head", Vector3(0.22, 0.03, 0.02), Armour._dark(), Vector3(0, 0.15, 0.155))
		"great_helm":
			B.call("Head", Vector3(0.3, 0.34, 0.3), black, Vector3(0, 0.12, 0))
			B.call("Head", Vector3(0.24, 0.03, 0.02), Armour._dark(), Vector3(0, 0.15, 0.155))
		"turban_helm":
			var cloth := Sword.crunchy(Color(0.89, 0.86, 0.79), 16, 0.8, 1.0)
			B.call("Head", Vector3(0.3, 0.1, 0.3), cloth, Vector3(0, 0.25, 0))         # the wrap
			B.call("Head", Vector3(0.22, 0.08, 0.22), iron, Vector3(0, 0.33, 0))       # the iron crown
			B.call("Head", Vector3(0.05, 0.1, 0.05), iron, Vector3(0, 0.41, 0))        # its spike
			B.call("Head", Vector3(0.04, 0.12, 0.03), iron, Vector3(0, 0.16, 0.15))    # the nasal
	match _id(kit, "body"):
		"mail_hauberk":
			B.call("spine_03", Vector3(0.46, 0.32, 0.3), mail, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.4, 0.26, 0.28), mail, Vector3(0, 0.06, 0))
			for s in ["l", "r"]:
				B.call("upperarm_" + s, Vector3(0.17, 0.22, 0.17), mail, Vector3(0, -0.06, 0))
		"brigandine":
			B.call("spine_03", Vector3(0.44, 0.3, 0.28), leather, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.38, 0.22, 0.26), leather, Vector3(0, 0.08, 0))
			for s in ["l", "r"]:
				B.call("upperarm_" + s, Vector3(0.16, 0.12, 0.16), iron, Vector3(0, 0.02, 0))
		"plate_harness":
			B.call("spine_03", Vector3(0.48, 0.38, 0.32), black, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.42, 0.26, 0.3), black, Vector3(0, 0.08, 0))
		"leather_jack":
			B.call("spine_03", Vector3(0.44, 0.3, 0.28), leather, Vector3(0, 0.1, 0))
		"lamellar_coat":
			var plates := Sword.crunchy(Color(0.47, 0.42, 0.3), 8, 0.55, 1.0)   # small plates, laced
			plates.metallic = 0.4
			B.call("spine_03", Vector3(0.46, 0.32, 0.3), plates, Vector3(0, 0.1, 0))
			B.call("spine_01", Vector3(0.42, 0.3, 0.29), plates, Vector3(0, 0.0, 0))
			for s in ["l", "r"]:
				B.call("upperarm_" + s, Vector3(0.17, 0.1, 0.17), plates, Vector3(0, 0.04, 0))   # shoulder plates
	match _id(kit, "legs"):
		"mail_chausses":
			for s in ["l", "r"]:
				B.call("thigh_" + s, Vector3(0.18, 0.3, 0.18), mail, Vector3(0, -0.2, 0))
		"plate_greaves":
			for s in ["l", "r"]:
				B.call("calf_" + s, Vector3(0.16, 0.3, 0.16), black, Vector3(0, -0.2, 0))


## Whether a kit covers the head (a helm or a coif): the hair goes under it.
static func covers_head(kit: Dictionary) -> bool:
	return _id(kit, "head") != ""


## A metal helm, not a coif: no gang mark goes over it.
static func helmed(kit: Dictionary) -> bool:
	return _id(kit, "head") in ["nasal_helm", "kettle_helm", "bascinet", "great_helm", "turban_helm"]


static func _id(kit: Dictionary, slot: String) -> String:
	return (kit[slot] as Item).id if kit.has(slot) else ""
