extends SceneTree

const Forest = preload("res://world/forest/primordial_forest.tscn")
const Layout = preload("res://world/forest/primordial_layout.gd")
const GROUND_POINTS := [Vector3(0, 0, 39), Vector3(0, 0, 43),
	Vector3(-11, 0, 61), Vector3(12, 0, 69), Vector3(0, 0, 83), Vector3(17, 0, 92),
	Vector3(-25, 0, 91), Vector3(-19, 0.13, 62), Vector3(-13, 0.13, 82.8),
	Vector3(30, 3.6, 110), Vector3(29.73, 1.81, 99.08), Vector3(-26, -0.61, 51.1)]

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var forest := Forest.instantiate()
	root.add_child(forest)
	forest.build(false)
	var actor := traveler()
	forest.add_child(actor)
	await physics_frame
	await physics_frame
	for spot: Vector3 in GROUND_POINTS:
		var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 7.0, spot - Vector3.UP * 2.0, 1)
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
		verify(not hit.is_empty(), "chão em %s" % spot)
		verify(not hit.is_empty() and absf(hit.position.y - spot.y) <= 0.25, "altura do chão em %s" % spot)
	verify(await walk(actor, Layout.ROAD), "estrada até o norte")
	verify(await walk(actor, Layout.EAST_PATH), "clareira, ruínas e encosta")
	verify(await walk(actor, Layout.WEST_PATH), "ponte do lago e trilha à gruta")
	verify(await walk(actor, Layout.SECRET_PATH), "ponte do atalho e trilha secreta")
	var reached_summit := await walk(actor, [Vector2(29.73, 93.8), Vector2(29.73, 109.5)])
	verify(reached_summit and actor.position.y > 3.55, "subida navegável")
	print("Geometria da Floresta: %d/%d verificações passaram" % [checks - failures, checks])
	quit(1 if failures > 0 else 0)

func traveler() -> CharacterBody3D:
	var actor := CharacterBody3D.new()
	actor.position = Vector3(0, 0.1, 38)
	actor.collision_layer = 2
	actor.floor_snap_length = 0.20
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.825
	actor.add_child(collider)
	return actor

func walk(actor: CharacterBody3D, anchors: Array) -> bool:
	var first: Vector2 = anchors.front()
	actor.position = Vector3(first.x, maxf(0.12, Layout.ground_height(first) + 0.10), first.y)
	if first.y == Layout.START_Z:
		actor.position.z += 0.37
	actor.velocity = Vector3.ZERO
	await physics_frame
	await physics_frame
	for index in range(1, anchors.size()):
		var target: Vector2 = anchors[index]
		var delta := 1.0 / Engine.physics_ticks_per_second
		var steps := ceili(4.0 / delta)
		for tick in range(steps):
			var distance := target - Vector2(actor.position.x, actor.position.z)
			if distance.length() <= 0.15:
				break
			await physics_frame
			var movement := distance.normalized() * 4.4
			var down := maxf(-12.0, actor.velocity.y - 15.5 * delta)
			actor.velocity = Vector3(movement.x, down, movement.y)
			actor.move_and_slide()
			if tick == steps - 1:
				printerr("A trilha não chegou em ", target, " (posição final ", actor.position, ").")
				return false
	return true

func verify(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("Geometria da Floresta: ", message)
