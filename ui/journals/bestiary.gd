extends VBoxContainer

const Catalog = preload("res://combat/creatures/catalog.tres")
const CreatureRig = preload("res://combat/creatures/rig.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Warden = preload("res://combat/tide_warden.gd")
const Icons = preload("res://ui/components/icon_atlas.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const ENTRIES := {
	"sentinel": ["Sentinela de Musgo", "Vale do Despertar", "Sentinela", "Patrulha o pátio, prepara uma investida e recua depois do golpe."],
	"cistern_guard": ["Vigia da Cisterna", "Cisterna das Marés", "Guardião", "Guarda os corredores. A aproximação pode provocar uma investida."],
	"warden": ["Guardião das Marés", "Cisterna das Marés", "Chefe", "Alterna pulsos ao redor de si e ondas que atravessam a câmara. O ritmo acelera quando perde metade da vida."],
}
var observed: Dictionary = {}
var victories: PackedStringArray
var visible_ids: PackedStringArray
var details: Label
var list: ItemList
var selected := 0
var illustration: TextureRect
var preview: SubViewportContainer
var turntable: Node3D
var motion := true
var creature: Node3D
var rendered_id := ""

func _ready() -> void:
	add_child(Look.copy("Criaturas fictícias registradas por encontros do personagem.", 15))
	list = ItemList.new()
	list.custom_minimum_size.y = 104
	add_child(list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	illustration = Look.image(null, 106)
	row.add_child(illustration)
	preview = SubViewportContainer.new()
	preview.stretch = true
	preview.stretch_shrink = 2
	preview.custom_minimum_size = Vector2(172, 124)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(preview)
	build_preview()
	details = Look.copy("", 16, Look.IVORY)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	list.item_selected.connect(func(index: int) -> void:
		selected = index
		render())
	refresh()
	set_process(false)
	visibility_changed.connect(sync_preview)

func build_preview() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	preview.add_child(viewport)
	turntable = Node3D.new()
	viewport.add_child(turntable)
	var space := WorldEnvironment.new()
	var backdrop := Environment.new()
	backdrop.background_mode = Environment.BG_COLOR
	backdrop.background_color = Color("#172a34")
	backdrop.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	backdrop.ambient_light_color = Color("#a6ccdf")
	backdrop.ambient_light_energy = .80
	space.environment = backdrop
	viewport.add_child(space)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-33, 143, 0)
	light.light_color = Color("#ffd6b2")
	viewport.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.25
	camera.position = Vector3(2.1, 1.75, 4.6)
	viewport.add_child(camera)
	camera.look_at(Vector3(0, .75, 0))

func sync_preview() -> void:
	set_process(motion and is_visible_in_tree() and preview.visible)
	if is_visible_in_tree():
		render()

func _process(delta: float) -> void:
	turntable.rotate_y(delta * .30)

func display_creature(id: String) -> void:
	preview.visible = observed.has(id)
	set_process(motion and is_visible_in_tree() and preview.visible)
	if not preview.visible or not is_visible_in_tree() or id == rendered_id:
		return
	rendered_id = id
	turntable.rotation.y = 0.0
	if is_instance_valid(creature):
		creature.free()
	var species := Catalog.find(id)
	if species != null:
		var model := CreatureRig.new()
		creature = model
		turntable.add_child(model)
		model.build(species)
		model.scale *= .62 if species.rank == "boss" else .82
		return
	if id == "warden":
		var model := Warden.new()
		creature = model
		turntable.add_child(model)
		model.build(true)
		model.synchronize(true, Warden.MAX_HEALTH, 0)
	else:
		var model := Sentinel.new()
		model.display_name = ENTRIES[id][0]
		creature = model
		turntable.add_child(model)
		model.build(true)
	var tag := (creature as Warden).label if creature is Warden else (creature as Sentinel).tag
	if tag != null:
		tag.visible = false

func observe(id: String) -> void:
	if observed.has(id) or (not ENTRIES.has(id) and Catalog.find(id) == null):
		return
	observed[id] = true
	refresh()

func receive_victories(keys: PackedStringArray) -> void:
	if victories != keys:
		victories = keys.duplicate()
		if is_visible_in_tree():
			render()

func refresh() -> void:
	list.clear()
	visible_ids = PackedStringArray(ENTRIES.keys())
	for id: String in ENTRIES:
		var entry: Array = ENTRIES[id]
		list.add_item(entry[0] if observed.has(id) else "Criatura por descobrir")
	for species in Catalog.definitions:
		if observed.has(species.id):
			visible_ids.append(species.id)
			list.add_item(species.title)
	selected = clampi(selected, 0, visible_ids.size() - 1)
	list.select(selected)
	render()

func render() -> void:
	var id: String = visible_ids[selected]
	var species := Catalog.find(id)
	var entry: Array = ENTRIES.get(id, [])
	illustration.texture = Icons.icon(id)
	illustration.visible = observed.has(id)
	display_creature(id)
	details.text = "%d/%d encontros registrados\n\n" % [observed.size(), ENTRIES.size() + Catalog.definitions.size()]
	if species != null:
		const ELEMENT := {"arcane": "arcano", "lightning": "eletricidade", "fire": "fogo", "ice": "gelo", "physical": "físico", "nature": "natureza"}
		details.text += "%s · %s\n%s\n\n%s\n\nFraqueza · %s\nResistência · %s" % [species.title, species.category,
			species.habitat, species.description, ELEMENT.get(species.weakness, species.weakness), ELEMENT.get(species.resistance, species.resistance)]
		if "victory_" + id in victories:
			details.text += "\nVitória registrada"
	elif observed.has(id):
		details.text += "%s · %s\n%s\n\n%s" % [entry[0], entry[2], entry[1], entry[3]]
	else:
		details.text += "Aproxime-se de criaturas durante a exploração para registrar seus comportamentos."
