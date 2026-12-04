extends RefCounted

static func offset(space: PhysicsDirectSpaceState3D, at: Vector3, lift: float, drop: float, mask: int = 1) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * lift, at - Vector3.UP * drop, mask)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < .56:
		return 0.0
	return float(hit.position.y) - at.y
