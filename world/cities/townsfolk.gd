extends Node3D

const Plan = preload("res://world/cities/city_plan.gd")
const Meshwork = preload("res://world/cities/mesh_builder.gd")

var _town: Node3D
var _plan: Plan
var _walkers: Array[Dictionary] = []

func configure(town: Node3D, plan: Plan) -> void:
	_town = town
	_plan = plan
	call_deferred("_prepare_routes")

func _prepare_routes() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_inside_tree():
		return
	var map: RID = _town.navigation.get_navigation_map()
	var arrival := _plan.center + Plan.ARRIVAL
	for retry in 30:
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point_owner(map, arrival) == _town.navigation.get_rid():
			break
		await tree.physics_frame
		if not is_inside_tree():
			return
	for index in mini(6, _plan.lots.size()):
		var lot := int(index * _plan.lots.size() / 6.0)
		var at := _plan.doorstep(lot, 1.09)
		var meeting := _plan.center + Vector3(-2.4 + index * .79, .05, -.89)
		var path := NavigationServer3D.map_get_path(map, at, meeting, true)
		if path.size() < 2 or path[0].distance_to(at) > 1.0 or path[-1].distance_to(meeting) > 1.0:
			continue
		var worker := Node3D.new()
		add_child(worker)
		worker.position = to_local(path[0])
		var model := Meshwork.new()
		var uniform := _plan.roof.lerp(_plan.trim, index * .14)
		var skin := Color("#bf8c6e").lerp(Color("#885a4b"), (index % 3) * .37)
		for side: float in [-1.0, 1.0]:
			model.box(Vector3(side * .12, .22, 0), Vector3(.17, .43, .22), Color("#493d43"), "leather")
			model.box(Vector3(side * .27, .72, 0), Vector3(.14, .44, .20), uniform, "linen")
		model.box(Vector3(0, .68, 0), Vector3(.43, .57, .28), uniform, "linen")
		model.box(Vector3(0, 1.13, 0), Vector3(.32, .32, .31), skin, "skin")
		model.box(Vector3(0, 1.30, 0), Vector3(.41, .12, .36), uniform.darkened(.18), "linen")
		model.box(Vector3(0, .66, .19), Vector3(.16, .20, .11), Color("#ba9064"), "leather")
		model.finish(worker, 37.0)
		_walkers.append({"node": worker, "path": path, "target": 1, "step": 1, "wait": index * .8})

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for entry in _walkers:
		if entry.wait > 0.0:
			entry.wait -= delta
			continue
		var worker: Node3D = entry.node
		var path: PackedVector3Array = entry.path
		var target: Vector3 = path[entry.target]
		var movement := target - worker.global_position
		if movement.length_squared() < .012:
			if entry.target + entry.step not in range(path.size()):
				entry.step *= -1
				entry.wait = 1.4
			entry.target += entry.step
		else:
			worker.rotation.y = atan2(movement.x, movement.z)
			worker.global_position = worker.global_position.move_toward(target, delta * 1.35)
