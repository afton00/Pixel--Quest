extends Node3D

const Layout = preload("res://world/frontier/layout.gd")
const Geo = preload("res://world/geometry.gd")

var area: Layout
var animals: Array[Node3D] = []
var names := ["Lebre da Várzea", "Cervo das Nascentes", "Cabra-do-penhasco", "Garça da Bacia", "Lagarto do Paredão"]

func populate(terrain: Layout) -> void:
	area = terrain
	var g := Geo.new()
	for index in 3:
		var animal := Node3D.new()
		animal.name = "Fauna_%d" % index
		add_child(animal)
		animals.append(animal)
		var hue: Color = [Color("#a4875e"), Color("#9d7350"), Color("#abb0aa"), Color("#e8d7b1"), Color("#ad8759")][area.biome]
		var special := area.biome == Layout.Biome.WETLAND
		var slither := area.biome == Layout.Biome.CANYON
		var size := 1.04 if area.biome in [Layout.Biome.WOODLAND, Layout.Biome.ALPINE] else .65
		var torso := g.box(animal, Vector3(0, .44, .08), Vector3(.37, .30, .78), hue)
		if special:
			g.box(animal, Vector3(0, .62, -.22), Vector3(.14, .41, .17), hue)
			g.box(animal, Vector3(0, .79, -.36), Vector3(.16, .17, .21), hue.lightened(.15))
			g.box(animal, Vector3(0, .77, -.52), Vector3(.068, .063, .27), Color("#daab65"))
			for direction: float in [-1.0, 1.0]:
				g.box(animal, Vector3(direction * .12, .21, .07), Vector3(.035, .45, .034), Color("#c39362"))
		else:
			g.box(animal, Vector3(0, .51, -.36), Vector3(.26, .26, .35), hue.lightened(.14))
			for direction: float in [-1.0, 1.0]:
				for z: float in [-.19, .37]:
					g.box(animal, Vector3(direction * .14, .20, z), Vector3(.075, .37, .09), hue.darkened(.21))
				if not slither:
					g.box(animal, Vector3(direction * .11, .73, -.32), Vector3(.08, .28, .064), hue.darkened(.12))
			g.box(animal, Vector3(0, .38, .54), Vector3(.13, .13, .33), hue)
		if slither:
			torso.scale.z = 1.3
			animal.scale = Vector3(.67, .39, 1.02)
		else:
			animal.scale = Vector3.ONE * size
		animal.hide()

func follow(observer: Vector3, epoch: float, state: Dictionary) -> void:
	var daylight: float = float(state.get("hour", 12.0))
	var sheltered: bool = float(state.get("shelter", 0.0)) > .52
	for index in animals.size():
		var critter := animals[index]
		var activity := daylight > 5.5 and daylight < 20.0
		var center := area.stations[index]
		var t := epoch / (8 + float(index) * 2.1) + index
		var direction := Vector2(sin(t), cos(t))
		var excursion := 3.9 if activity and not sheltered else .55
		var point := center + Vector2(2.8, -1.0) + direction * excursion
		var at := area.world_at(point)
		critter.visible = observer.distance_squared_to(at) < 31.0 * 31.0 and (activity or area.biome == Layout.Biome.WETLAND)
		if not critter.visible:
			continue
		critter.global_position = at + Vector3.UP * (.035 + .037 * absf(sin(t * 8.0)))
		critter.rotation.y = atan2(-cos(t), sin(t))
