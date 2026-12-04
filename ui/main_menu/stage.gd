extends SubViewportContainer

const Explorer = preload("res://characters/explorer.gd")
const Geo = preload("res://world/geometry.gd")
const Masonry = preload("res://world/cities/mesh_builder.gd")
const Preferences = preload("res://ui/settings/preferences.gd")

var stage: Node3D
var viewport: SubViewport
var hero: Explorer
var camera: Camera3D
var motes: Node3D
var elapsed := 0.0
var angle := 0.52
var view_scale := 4.2
var animate := true

func _ready() -> void:
	stretch = true
	set_quality(Preferences.video().x)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	add_child(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	var world := WorldEnvironment.new()
	var ambiance := Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = Color("#243b49")
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = Color("#b6c7d6")
	ambiance.ambient_light_energy = .61
	ambiance.fog_enabled = true
	ambiance.fog_light_color = Color("#557889")
	ambiance.fog_density = .02
	world.environment = ambiance
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-37, -31, 0)
	key.light_color = Color("#ffd199")
	key.light_energy = .72
	key.shadow_enabled = true
	stage.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, 147, 0)
	rim.light_color = Color("#a2cbd8")
	rim.light_energy = .28
	stage.add_child(rim)
	var altar_light := OmniLight3D.new()
	altar_light.position = Vector3(1.8, 2.0, 0.1)
	altar_light.omni_range = 5.0
	altar_light.light_color = Color("#79e0cd")
	altar_light.light_energy = .82
	stage.add_child(altar_light)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	if DisplayServer.get_name() != "headless":
		build_terrace()
	else:
		motes = Node3D.new()
		stage.add_child(motes)
	present(0, "explorer")
	update_view()
	visibility_changed.connect(sync_visibility)
	sync_visibility()

func set_quality(index: int) -> void:
	stretch_shrink = 2 if index == 0 else 1

func sync_visibility() -> void:
	var active := is_visible_in_tree()
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if active else SubViewport.UPDATE_DISABLED
	stage.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	set_process(active)

func build_terrace() -> void:
	var g := Geo.new()
	g.scenery = true
	var slate := Color("#626e74")
	var edge := Color("#a5906c")
	var moss := Color("#557854")
	g.family_override = "stone"
	g.box(stage, Vector3(0, -.54, -1), Vector3(13, 1, 9), slate)
	g.family_override = "paving"
	g.box(stage, Vector3(0, -.16, -.3), Vector3(5.5, .25, 7.3), Color("#847868"))
	g.cylinder(stage, Vector3(0, -.04, 0), 1.03, .1, edge, 12)
	g.cylinder(stage, Vector3(0, -.004, 0), .91, .055, slate, 12)
	var arch := Masonry.new()
	g.family_override = "brick"
	for side in [-1, 1]:
		var x: float = 3.0 * side
		g.box(stage, Vector3(x, 1.3, -2.8), Vector3(.55, 2.7, .72), slate)
		g.box(stage, Vector3(x, 2.65, -2.8), Vector3(.76, .21, .99), edge)
		g.box(stage, Vector3(x, .16, -2.8), Vector3(.83, .31, 1.0), edge)
		g.box(stage, Vector3(x + side * 2.0, .43, -3), Vector3(3.3, .9, .64), slate)
		for index in 4:
			var angle_step := (index + .5) * PI / 9.0
			var offset := Vector3(side * cos(angle_step) * 2.98, 2.52 + sin(angle_step) * 1.12, -2.8)
			arch.bevel(offset, Vector3(.51, .66, .72), slate.lightened(index * .035),
				"brick", Basis(Vector3.BACK, side * angle_step * .54))
			arch.bevel(offset + Vector3(0, -.05, .34), Vector3(.17, .50, .07), edge,
				"metal", Basis(Vector3.BACK, side * angle_step * .54))
		g.box(stage, Vector3(x * .8, 1.75, -2.43), Vector3(.38, 1.21, .06), Color("#1f5352"))
		g.box(stage, Vector3(x * .8, 1.62, -2.38), Vector3(.115, .30, .05), edge)
		g.family_override = "wood"
		for index in range(5):
			var at := Vector3(side * (3.7 + (index % 2) * .95), 0, 2.0 - index * 1.35)
			arch.bevel(at + Vector3.UP * .42, Vector3(.22, .85, .25), Color("#655646"), "bark")
			arch.canopy(at + Vector3.UP * .92, Vector3(.95, .83, .89), moss.darkened(index * .05))
			arch.canopy(at + Vector3.UP * 1.41, Vector3(.65, .65, .63), moss.lightened(.12))
		g.family_override = "brick"
	var keystone := Vector3(0, 3.69, -2.79)
	arch.bevel(keystone, Vector3(.58, .66, .83), edge, "stone")
	arch.bevel(keystone + Vector3(0, 0, .41), Vector3(.19, .19, .082), Color("#86dbca"),
		"crystal", Basis(Vector3.BACK, PI * .25))
	arch.finish(stage)
	g.family_override = "cliff"
	for index in range(13):
		var ridge := Vector3(index * 2.7 - 16, -1.8, -8.7 - sin(index * .8) * 3.0)
		g.rock(stage, ridge, Vector3(5, 5 + (index % 4) * 1.7, 4.7), Color("#4a6570"))
	for index in range(18):
		var stone := Vector3((index % 3 - 1) * 1.13, -.016, (index / 3) * .64 - 2.7)
		g.box(stage, stone, Vector3(.99, .08, .50), slate.lightened(float(index % 4) * .045))
	motes = Node3D.new()
	stage.add_child(motes)
	var sparks := Geo.new()
	for index in range(24):
		var speck := sparks.box(motes, Vector3.ZERO, Vector3.ONE * (.025 + (index % 4) * .008), Color("#efd895"))
		speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func present(kit: int, class_id: String, appearance: PackedInt32Array = PackedInt32Array(), charm: bool = false) -> void:
	if is_instance_valid(hero):
		hero.free()
	hero = Explorer.new()
	hero.kit = kit
	hero.heading = Vector3(.48, 0, .87)
	hero.set_class_appearance(class_id)
	hero.restore_appearance(appearance)
	hero.set_tide_charm_appearance(charm)
	stage.add_child(hero)
	hero.build_model()

func rotate_hero() -> void:
	angle += PI / 4.0
	update_view()

func zoom(step: float) -> void:
	view_scale = clampf(view_scale + step, 2.5, 6.0)
	update_view()

func _process(delta: float) -> void:
	if animate:
		elapsed += delta
	update_view()

func update_view() -> void:
	if not is_instance_valid(hero):
		return
	var distance := 7.0
	var orbit := .92 if hero.visual_class == "explorer" else .30
	camera.position = Vector3(sin(orbit) * distance, 2.4, cos(orbit) * distance)
	camera.size = view_scale
	camera.look_at(Vector3(0, 1.02, 0.0))
	var yaw := angle + sin(elapsed * .68) * .16
	hero.heading = Vector3(sin(yaw), 0, cos(yaw))
	for index in motes.get_child_count():
		var mote := motes.get_child(index) as Node3D
		var time := elapsed * .44 + index * 2.399
		mote.position = Vector3(cos(time) * (1.5 + (index % 5) * .71),
			.34 + float(index % 9) * .30 + sin(time * 1.9) * .2, sin(time) * 3.25)
