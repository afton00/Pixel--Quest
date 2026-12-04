extends Node3D

const STYLES := {
	"Folhas": ["#b4a0679e", Vector3(-.34,-.42,.21), Vector3(.10,.03,.09), 2.8],
	"Pólen": ["#ecce7799", Vector3(.23,.08,.19), Vector3(.041,.038,.045), 2.0],
	"Poeira": ["#cbb39495", Vector3(.79,.09,.19), Vector3(.065,.035,.05), 1.12],
	"Sementes": ["#c2bd858c",Vector3(.58,.13,-.24),Vector3(.055,.038,.07),2.4],
	"Vaga-lumes": ["#edff9ddd",Vector3(.31,.14,.21),Vector3(.064,.062,.061),1.85],
	"Insetos": ["#c4a672a0",Vector3(.34,.09,-.23),Vector3(.039,.044,.058),.9],
	"Neve": ["#dff7f6cf",Vector3(.27,-.62,.21),Vector3(.062,.062,.060),4.7],
	"Cinza": ["#d4a593a6",Vector3(.43,-.21,.11),Vector3(.056,.049,.053),3.0],
	"Areia": ["#e2ad7680",Vector3(1.41,.023,.34),Vector3(.091,.026,.039),1.8],
	"Gotas": ["#a5dfec90",Vector3(.47,-.94,.27),Vector3(.031,.093,.031),3.2],
	"Névoa": ["#b2cfd026",Vector3(.28,.012,.18),Vector3(1.35,.13,.65),.72],
	"Vapor": ["#c9e7e439",Vector3(.15,.36,.21),Vector3(.22,.13,.21),1.75],
	"Espuma": ["#d0f1dc78",Vector3(.15,-.13,.42),Vector3(.089,.031,.09),.54],
	"Centelhas": ["#a4dce4ac",Vector3(.23,.13,.36),Vector3(.044,.064,.047),2.1],
	"Nuvens": ["#dfecf43a",Vector3(.49,0,.14),Vector3(3.5,.44,1.7),1.6],
}
const COUNTS := [7, 14, 23]
var _mesh: MultiMesh
var _cache := ""
var _base := BoxMesh.new()
var _last_light := -1
var _limit := 0.0
var _lightning: MeshInstance3D

func _ready() -> void:
	var display := MultiMeshInstance3D.new()
	_mesh = MultiMesh.new()
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.mesh = _base
	_mesh.instance_count = 50
	_mesh.custom_aabb = AABB(Vector3(-16, -1, -16),Vector3(32,13,32))
	_mesh.visible_instance_count = 0
	display.multimesh = _mesh
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pigment := StandardMaterial3D.new()
	pigment.vertex_color_use_as_albedo = true
	pigment.albedo_color = Color.WHITE
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	display.material_override = pigment
	add_child(display)

static func selection(region: String, climate: Dictionary) -> Array[String]:
	var weather := str(climate.get("weather","clear"))
	var dark := float(climate.get("hour",12.0)) < 6.0 or float(climate.get("hour",12.0)) >= 19.0
	if region == "tide_cistern" or region.begins_with("dungeon"):
		return ["Vapor", "Espuma", "Centelhas"]
	if weather == "dust":
		return ["Areia", "Poeira", "Nuvens"]
	if weather == "snow":
		return ["Neve", "Névoa", "Nuvens"]
	if weather in ["rain", "storm"]:
		return ["Gotas", "Névoa", "Nuvens"]
	if weather == "mist":
		return ["Névoa", "Espuma", "Vaga-lumes" if dark else "Pólen"]
	if region == "galeria_cristalina":
		return ["Centelhas", "Poeira", "Vapor"]
	if region in ["giants_canyon","cidade_inventores"]:
		return ["Poeira", "Cinza", "Nuvens"]
	if region in ["primordial_forest", "forest_deep_wood", "bosque_elementos"]:
		return ["Folhas", "Vaga-lumes" if dark else "Insetos", "Centelhas" if dark else "Pólen"]
	return ["Sementes", "Vaga-lumes" if dark else "Pólen", "Nuvens"]

func update(focus: Vector3, time: float, delta: float, region: String, climate: Dictionary, quality: int, flashes: bool) -> void:
	_limit -= delta
	var series := selection(region, climate)
	var key := "|".join(series)
	if _limit > 0 and _cache == key:
		return
	_limit = .07 if quality == 0 else .035
	_cache = key
	global_position = Vector3(snappedf(focus.x, 3.0), floorf(focus.y), snappedf(focus.z, 3.0))
	var count: int = COUNTS[quality]
	_mesh.visible_instance_count = count+3
	for index in count+3:
		var style: Array = STYLES[series[index % 3]]
		var speed: Vector3 = style[1]
		var cloud: bool = series[index % 3] == "Nuvens"
		var phase := time * (1.0 + (index%5)*.046)
		var x := fposmod(index*3.811+speed.x*phase, 26.0)-13.0
		var z := fposmod(index*6.131+speed.z*phase, 26.0)-13.0
		var y := .12 + fposmod(index*.447+speed.y*phase, style[3]) + (7.3 if cloud else .0)
		var size: Vector3 = style[2] * (1.0+ (index%4)*.12)
		var fade := .62 + sin(phase*2.3+index)*.21
		var color := Color(style[0])
		color.a *= fade
		_mesh.set_instance_color(index,color)
		_mesh.set_instance_transform(index,Transform3D(Basis(Vector3.UP, index*.53 + sin(phase*.94)*.34).scaled(size),Vector3(x,y,z)))
	var band := floori(time/8.0)
	if flashes and climate.get("weather") == "storm" and band != _last_light and fposmod(time,8.0) < .20:
		_last_light = band
		_flash(Vector3(7.0,-.2,-6.0))
	elif not flashes and is_instance_valid(_lightning):
		_lightning.queue_free()

func _flash(at: Vector3) -> void:
	_lightning = MeshInstance3D.new()
	var draw := ImmediateMesh.new()
	draw.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for offset: Vector3 in [Vector3(1.9,8.8,0),Vector3(.7,6.2,0),Vector3(1.1,6.2,.1),Vector3(-.1,3.0,0),Vector3(.3,3.1,.1),Vector3.ZERO]:
		draw.surface_add_vertex(at+offset)
	draw.surface_end()
	_lightning.mesh = draw
	var pigment := StandardMaterial3D.new()
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.albedo_color = Color("#c8e9ee")
	_lightning.material_override = pigment
	_lightning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lightning)
	create_tween().tween_callback(_lightning.queue_free).set_delay(.12)
