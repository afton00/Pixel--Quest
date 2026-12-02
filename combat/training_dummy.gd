extends Node3D

const Geo = preload("res://world/geometry.gd")
const MAX_HEALTH: int = 60

var health: int = MAX_HEALTH
var respawn: float = 0.0
var model: Node3D
var body_collision: StaticBody3D
var label: Label3D
var reactive: float = 0.0

func setup(draw: bool) -> void:
	body_collision = Geo.obstacle(self, Vector3(0, 0.62, 0), Vector3(0.66, 1.24, 0.44))
	if not draw:
		return
	var g := Geo.new()
	var wood := Color("#65473c")
	var straw := Color("#c9a164")
	var slate := Color("#3c554f")
	model = Node3D.new()
	add_child(model)
	g.cylinder(self, Vector3(0, 0.045, 0), 0.53, 0.09, slate)
	g.box(model, Vector3(0, 0.65, 0), Vector3(0.17, 1.3, 0.17), wood)
	g.box(model, Vector3(0, 1.24, 0), Vector3(1.24, 0.16, 0.16), wood)
	g.box(model, Vector3(0, 1.18, 0), Vector3(0.66, 0.65, 0.43), straw)
	g.box(model, Vector3(0, 1.69, 0), Vector3(0.37, 0.33, 0.33), straw.lightened(0.15))
	g.box(model, Vector3(0, 1.73, 0), Vector3(0.46, 0.12, 0.41), slate)
	g.box(model, Vector3(0, 1.14, 0.23), Vector3(0.38, 0.41, 0.11), wood)
	g.box(model, Vector3(0, 1.14, 0.30), Vector3(0.23, 0.25, 0.06), Color("#b85f42"))
	g.box(model, Vector3(0, 1.14, 0.34), Vector3(0.085, 0.085, 0.025), Color("#f3d399"))
	label = Geo.marker(self, Vector3(0, 2.12, 0), "", Color("#fbe4b2"))
	refresh()

func tick(delta: float) -> void:
	if health > 0:
		return
	respawn -= delta
	if respawn <= 0:
		assign_health(MAX_HEALTH)

func hit(amount: int) -> void:
	assign_health(maxi(0, health - amount))
	if health == 0:
		respawn = 4.0

func assign_health(new_health: int) -> void:
	if health == new_health:
		return
	if new_health < health:
		reactive = 0.24
	health = new_health
	body_collision.set_deferred("collision_layer", 1 if health > 0 else 0)
	refresh()

func refresh() -> void:
	if model != null:
		model.visible = health > 0
		label.text = "ALVO  %d / %d" % [health, MAX_HEALTH] if health > 0 else "REPOSICIONANDO…"

func _process(delta: float) -> void:
	if model != null:
		reactive = maxf(0.0, reactive - delta)
		model.rotation.z = sin(reactive * 45.0) * reactive * 0.9
