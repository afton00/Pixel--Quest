extends Node3D
## Animated additions follow region lifetime and use the same epoch as the regional sky.

const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Work = preload("res://world/professions/catalog.gd")
const Forest = preload("res://world/forest/primordial_layout.gd")
const BRASS := Color("#b18b5e")
const WOOD := Color("#594334")
const HERBS := ["grama", "arbusto", "flor", "samambaia", "cipo", "junco", "cultivo", "fungo", "magica", "arvore"]
const PALETTES := ["#668851","#53744b","#cf8e78","#77a06b","#60875d","#7caa8e","#c8ad69","#a7746d","#69a9b2","#58714c"]

var region: Resource
var rack: Node3D
var stationary: Array[Node3D] = []
var rotors: Array[Node3D] = []
var lamps: Array[Node3D] = []
var flags: Array[Node3D] = []
var foliage: Array[Node3D] = []
var currents: Array[Node3D] = []
var _last_ripple := Vector3.INF
var _next_update := .0
var _water_y := -INF

func build(definition: Resource) -> void:
	region = definition
	var at := Work.station_for(region)
	if at.is_finite() and region.id != "awakening_valley":
		rack = _joint(self, at)
		_box(rack, Vector3(0,.66,0), Vector3(1.45,.13,.63), BRASS, "wood")
		for side: float in [-1.0, 1.0]:
			_box(rack, Vector3(side*.54,.32,0), Vector3(.17,.64,.46), WOOD, "bark")
		_box(rack, Vector3(-.46,.75,.05), Vector3(.32,.16,.31), Color("#819c96"), "metal")
		_box(rack, Vector3(.29,.75,.05), Vector3(.37,.19,.26), Color("#b96749"), "clay")
		Geo.marker(rack, Vector3.UP*1.38, "OFÍCIOS · "+Work.specialty(region.id), Color("#f2c982")).visibility_range_end = 7.0
	var origin: Vector3 = at if at.is_finite() else region.spawn
	if region.id == "awakening_valley":
		origin = Vector3(6.9, .0, 4.6)
	if region.id == "tide_cistern":
		origin = Vector3(43.8, .0, 3.1)
	var is_city: bool = region.city != null
	for index in HERBS.size():
		if region.id == "tide_cistern" and index not in [5,7,8]:
			continue
		var ground := _ground(origin + Vector3((index % 5 - 2) * .69, 0, 2.65 + (index / 5) * .57))
		var root := _joint(self, ground)
		var plant := _joint(root, Vector3.UP * .14)
		var tint := Color(PALETTES[index])
		match index:
			7:
				_box(root, Vector3.UP*.12, Vector3(.08,.24,.08), Color("#b69c7e"), "wood")
				_box(plant, Vector3.UP*.11, Vector3(.23,.085,.21), tint, "petals")
			9:
				_box(root, Vector3.UP*.43, Vector3(.14,.86,.16), WOOD, "bark")
				plant.position.y = .77
				for leaf in 3:
					_box(plant, Vector3((leaf-1)*.15, leaf*.075, 0), Vector3(.45,.30,.37), tint.lightened(.09*leaf), "leaves")
			2, 6, 8:
				for blade in 3:
					var x := (blade - 1) * .12
					_box(plant, Vector3(x,.09,0), Vector3(.04,.22,.045), tint.darkened(.3), "leaves")
					_box(plant, Vector3(x,.23,.018), Vector3(.11,.07,.105), tint, "petals" if index != 8 else "crystal")
			_:
				for blade in range(-1, 2):
					var leaf := _box(plant, Vector3(blade*.065,.035,0), Vector3(.055,.28,.08), tint.lightened(blade*.07), "leaves")
					leaf.rotation.z = blade * .45
		foliage.append(plant)
	if is_city or region.id in ["awakening_valley", "knowledge_academy", "tide_cistern"]:
		_build_machinery(origin, is_city)
	if region.id == "primordial_forest":
		_water_y = Forest.WATER_HEIGHT
	elif region.landscape != null:
		_water_y = region.landscape.waterline

func _build_machinery(origin: Vector3, city: bool) -> void:
	for offset: Vector3 in [Vector3(-1.65,0,2.0), Vector3(2.4,0,2.5)]:
		var foot := _ground(origin + offset)
		var base := _joint(self, foot)
		_box(base, Vector3.UP * .59, Vector3(.095,1.18,.095), WOOD, "wood")
		var lamp := _joint(base, Vector3.UP*1.18)
		_box(lamp, Vector3.ZERO, Vector3(.19,.23,.19), Color("#efad57"), "metal")
		_box(lamp, Vector3.UP*.15, Vector3(.29,.075,.28), WOOD, "wood")
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ffbf74")
		glow.light_energy = 0.0
		glow.omni_range = 3.3
		lamp.add_child(glow)
		lamps.append(glow)
	if region.id == "tide_cistern":
		for index in 3:
			var hook := _joint(self, origin + Vector3(index*.43, 1.86, 2.7))
			for link in 4:
				var loop := _box(hook, Vector3(0,-link*.11,0), Vector3(.115,.12,.059), BRASS, "metal")
				loop.rotation.y = link * PI*.5
			flags.append(hook)
		return
	var axis := _joint(self, _ground(origin + Vector3(2.53, 0, -.49)) + Vector3.UP*.77)
	for index in 8:
		var spoke := _joint(axis, Vector3.ZERO)
		spoke.rotation.z = index * TAU/8.0
		_box(spoke, Vector3.UP*.35, Vector3(.067,.70,.085), BRASS, "wood")
		_box(spoke, Vector3.UP*.66, Vector3(.15,.15,.11), WOOD, "metal")
	rotors.append(axis)
	if city:
		var flag := _joint(self, _ground(origin+Vector3(-2.65,0,.17)) + Vector3.UP*2.22)
		_box(flag, Vector3.DOWN*.88, Vector3(.074,1.76,.072), WOOD, "wood")
		var banner := _joint(flag, Vector3.ZERO)
		_box(banner, Vector3(.23,-.18,0), Vector3(.48,.40,.049), region.city.trim, "leaves")
		flags.append(banner)
		var basin := _joint(self, _ground(origin+Vector3(2.55,0,2.1)))
		_box(basin, Vector3.UP*.1, Vector3(.99,.2,.80), BRASS, "stone")
		var water := _box(basin, Vector3.UP*.23, Vector3(.83,.035,.67), Color("#629b99"), "water")
		water.material_override = Art.water(basin.global_position.x, .5, Color("#396173"), Color("#73bcaa"))
		for index in 3:
			var spray := _box(basin, Vector3(.11*(index-1),.36,0), Vector3(.039,.27,.042), Color("#8fd4cf"), "water")
			currents.append(spray)
		if region.city.style in ["port","island"]:
			var hull := _joint(self, region.city.center + Vector3(2.3,.04,25.4))
			_box(hull, Vector3.ZERO, Vector3(.72,.25,1.7), WOOD, "wood")
			_box(hull, Vector3.UP*.46, Vector3(.065,.94,.07), BRASS, "wood")
			_box(hull, Vector3(.19,.68,0), Vector3(.41,.39,.046), region.city.trim, "leaves")
			stationary.append(hull)

func update(focus: Vector3, epoch: float, wind: float, profile: int, indoor: bool, delta: float) -> void:
	visible = not indoor
	if indoor:
		return
	_next_update -= delta
	if _next_update > .0:
		return
	_next_update = .078 if profile == 0 else .040 if profile == 1 else .020
	var time := fposmod(epoch, 3600.0)
	var night := 1.0-smoothstep(-.17,.36,sin((fposmod(epoch,720.0)*24.0/720.0-6.0)*TAU/24.0))
	for index in foliage.size():
		var plant := foliage[index]
		var motion := (.19+wind)*float([.42,.74,1.0][profile])
		plant.rotation.z = sin(time*(1.7+index*.027) + index*1.45)*.17*motion
		plant.rotation.x = cos(time*1.9+index*2.1)*.088*motion
	for wheel in rotors:
		wheel.rotation.z = -time*.84
	for index in flags.size():
		flags[index].rotation.z = sin(time*3.3+index*.77)*(.09+wind*.28)
		flags[index].rotation.y = sin(time*2.33)*wind*.35
	for index in lamps.size():
		var lamp := lamps[index] as OmniLight3D
		lamp.visible = night > .10 and lamp.global_position.distance_squared_to(focus) < 38.0
		lamp.light_energy = night*(.68+sin(time*9.0+index*.91)*.07) if profile > 0 else night*.37
	for index in currents.size():
		currents[index].scale.y = .60+absf(sin(time*3.0+index*.59))*.86
	for prop in stationary:
		prop.rotation.z = sin(time*1.3)*.074
		prop.position.y = .04+sin(time*1.8)*.045
	if _water_y > -INF and absf(focus.y-_water_y) < .37 and _wet(focus):
		if not _last_ripple.is_finite() or _last_ripple.distance_squared_to(focus) > .23:
			_last_ripple = focus
			_ripple(focus)

func _wet(focus: Vector3) -> bool:
	if region.id == "primordial_forest":
		return Forest.shore_distance(Vector2(focus.x,focus.z)) < -.3
	return region.landscape != null and region.landscape.shore(region.landscape.local_at(focus)) < -.3

func _ripple(at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = .43
	mesh.outer_radius = .465
	mesh.rings = 5
	mesh.ring_segments = 24
	ring.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color("#b2e5d9a0")
	ring.material_override = paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = Vector3(at.x,_water_y+.017,at.z)
	ring.scale = Vector3(.2,.14,.2)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(ring,"scale",Vector3(1.5,.14,1.5),.66)
	tween.tween_property(paint,"albedo_color:a",0.0,.65)
	tween.chain().tween_callback(ring.queue_free)

func _ground(at: Vector3) -> Vector3:
	if region.landscape != null:
		return region.landscape.world_at(region.landscape.local_at(at),-.01)
	if region.id == "primordial_forest":
		return Vector3(at.x,Forest.ground_height(Vector2(at.x,at.z)),at.z)
	return at

static func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var point := Node3D.new()
	point.position = at
	parent.add_child(point)
	return point

static func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color, family: String) -> MeshInstance3D:
	var mesh := Geo.new().box(parent,at,size,tint)
	mesh.material_override = Art.material(tint,family)
	return mesh
