class_name Shapes
extends RefCounted
## The collision shapes a fighter stands in and is struck on.


static func capsule_shape(r: float, h: float) -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = h
	return c


static func ball_shape(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


