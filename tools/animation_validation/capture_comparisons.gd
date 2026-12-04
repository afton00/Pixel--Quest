extends SceneTree
## Runs from the current tree or the Etapa 10 checkout with equal camera, clock and actions.

const Game = preload("res://client/main.tscn")
const Regions = preload("res://world/regions/catalog.tres")
const Valley = preload("res://world/awakening_valley.gd")
const Forest = preload("res://world/forest_ambient_actors.gd")
const Campus = preload("res://world/academy/layout.gd")
const Academy = preload("res://education/academy/curriculum.tres")
const Residents = preload("res://characters/npcs/residents.tres")
const Resident = preload("res://characters/npcs/resident_rig.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Dungeon = preload("res://world/dungeons/layout.gd")
const Director = preload("res://world/dungeons/director.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Species = preload("res://combat/creatures/catalog.tres")
const Saga = preload("res://quests/campaign/runtime.gd")
const Look = preload("res://ui/components/hud_theme.gd")

const PLAY_AREA := Valley.DUMMY + Vector3(-.53, .06, 1.58)
const LABELS := [
	"Movimentação", "Combate", "Combos", "Classes", "NPCs em atividade", "Animais",
	"Monstros", "Minibosses", "Bosses", "Mudanças de fase", "Vegetação", "Água", "Cidades",
	"Clima", "Dia e noite", "Academia", "Masmorras", "Cinemáticas", "Efeitos visuais",
]
const FRAMES := 20

var game: Node3D
var actor: CharacterBody3D
var active: Node3D
var unit: Enemy
var resident: Resident
var current_label: Label
var clock := 300.0
var stage := Vector3.ZERO
var output := ""
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if output.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	set_meta("nexoria_animation_demo", true)
	game = Game.instantiate()
	root.add_child(game)
	var demo: Node = game.get("animation_demo")
	if demo != null:
		demo.panel.hide()
	game.session.set_physics_process(false)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	game.hud.visible = false
	actor = game.session.own_player()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var banner := PanelContainer.new()
	banner.position = Vector2(18, 16)
	banner.add_theme_stylebox_override("panel", Look.style(Look.INK, Look.LINE, .94, 8))
	layer.add_child(banner)
	current_label = Look.title("", 18, Look.GOLD)
	banner.add_child(current_label)
	for index in LABELS.size():
		_arrange(index)
		current_label.text = "%02d   %s" % [index + 1, LABELS[index]]
		for frame in FRAMES:
			_step(index, frame)
			await process_frame
			if frame == 7 or frame == 15:
				await RenderingServer.frame_post_draw
				var at := "%02d-%02d.png" % [index + 1, frame]
				if root.get_texture().get_image().save_png(output.path_join(at)) != OK:
					errors += 1
		print("Comparativo %02d · %s" % [index + 1, LABELS[index]])
	quit(int(errors > 0))

func _arrange(index: int) -> void:
	if is_instance_valid(active):
		active.queue_free()
	active = Node3D.new()
	game.add_child(active)
	unit = null
	resident = null
	game.hud.close_overlay()
	game.hud.visible = false
	game.saga_cinematic.stop()
	game.session.dungeons.detach(1)
	actor.velocity = Vector3.ZERO
	actor.dash_left = 0.0
	actor.attack_cooldown = 0.0
	actor.progression.select_class("guardian")
	actor.set_class_appearance("guardian")
	actor.reset_vitals()
	clock = 300.0
	var at := PLAY_AREA
	var zoom := 6.4
	match index:
		5: at = Forest.DEER_GLADE + Vector3(0, .06, 1.85)
		10, 13: at = Vector3(4.7, .10, 81.0)
		11: at = Vector3(-25.1, .10, 59.0)
		12: at = Vector3(47, .07, -42.7)
		14: at = Vector3(5.6, .05, 6.3)
		15:
			at = Campus.station(6) + Vector3(.65, .04, 1.52)
			zoom = 7.3
		16:
			_land(Dungeon.GALLERY_PORTAL)
			if game.session.exp_action(Director.CREATE, Dungeon.GALLERY):
				var run: Node3D = game.session.dungeons.run_for(1)
				at = run.global_position + Dungeon.ARRIVAL
				zoom = 8.6
			else:
				errors += 1
		17:
			actor.quest_stage = 3
			at = Saga.point(Saga.Catalog.find("field_01"), 0)
	_land(at)
	stage = at
	game.camera.zoom_target = zoom
	game.camera.size = zoom
	game.camera.focus(at, 1.0)
	actor.heading = (Valley.DUMMY - actor.position).slide(Vector3.UP).normalized()
	if index in [4, 6, 7, 8, 9, 15]:
		actor.heading = Vector3.FORWARD
	match index:
		4:
			resident = Resident.new()
			active.add_child(resident)
			resident.build(Residents.named("ezra"))
			resident.position = at + Vector3(-.86, 0, -.62)
			resident.rotation.y = .68
		6, 7, 8, 9:
			unit = Enemy.new()
			active.add_child(unit)
			var key: String = ["caranguejo_calcita", "mestre_dente", "arconte_ressonancia", "coro_das_cisternas"][index - 6]
			unit.setup(Species.find(key), at + Vector3(-.69, -.04, -1.39), 401, true)
			# Replicas in the real encounter use the same rig and frame payload.
			unit.heading = Vector3(.28, 0, .96)
		15:
			var scene: Node3D = game.session.region_runtime.get_scene(Campus.ID)
			if scene.has_method("preview"):
				var exercise := Academy.find(6)
				scene.preview({"academy": 6, "case": 0, "values": exercise.cases[0].answer, "tested": true, "passed": true})
		17:
			if not game.session.exp_action(Saga.OPEN, Saga.code(Saga.Catalog.definitions.find(Saga.Catalog.find("field_01")), 0)):
				errors += 1
	_climate(at, clock)

func _step(index: int, frame: int) -> void:
	match index:
		0:
			var travel := Vector3(.68, 0, -.33) if frame < 10 else Vector3(-.37, 0, .9)
			actor.position += travel * (.078 if frame < 10 else .132)
			actor.heading = travel.normalized()
			actor.motion = .68 if frame < 10 else 1.27
		1, 2:
			if frame in ([3, 11] if index == 1 else [2, 8, 14]):
				actor.position = stage
				actor.attack_cooldown = 0.0
				game.session.attack(1)
		3:
			if frame in [0, 7, 14]:
				var id: String = ["guardian", "explorer", "arcanist"][mini(2, frame / 7)]
				actor.progression.select_class(id)
				actor.set_class_appearance(id)
				actor.pose_attack()
		4:
			resident.move_pose(.084, 0.0, Routine.State.WORK, 0.0)
		6, 7, 8:
			if frame == 1:
				unit._engage(actor, .08)
			if not unit.pattern.is_empty():
				unit.pattern.left = maxf(.001, float(unit.pattern.left) - .075)
			if frame == 12:
				unit.state = Enemy.State.STRIKE
			unit._visual(.084)
		9:
			if frame in [3, 11]:
				unit.hit_by(1, actor, unit.health)
			unit._visual(.084)
		12, 14:
			clock = lerpf(294.0, 638.0, smoothstep(0.0, FRAMES - 1.0, frame))
		13: clock = 395.0
		18:
			if frame in [2, 12]:
				actor.attack_cooldown = 0.0
				game.session.attack(1)
	if index in [5, 10, 11, 12, 13, 14]:
		_climate(actor.position, clock + frame * .08)

func _land(at: Vector3) -> void:
	actor.position = at
	actor.motion = 0.0
	game.session.region_runtime.prepare_position(at)
	game.session.region_runtime.refresh([at])
	game.world.update_biome(Regions.region_at(at).id == "tide_cistern")
	if game.world.valley_scenery != null:
		game.world.valley_scenery.visible = Regions.region_at(at).id != Campus.ID and Dungeon.slot_at(at) < 0

func _climate(at: Vector3, epoch: float) -> void:
	var region := Regions.region_at(at)
	game._update_city_view(region, at)
	var climate: Dictionary = game.regional_weather.sample_urban(region.city, epoch) if region.city != null else {}
	game.update_regional_weather(region.id if Dungeon.slot_at(at) < 0 else "dungeon", at, epoch, .084, climate)
	if game.has_method("_update_landmarks"):
		game._update_landmarks(region, at, epoch, .084)
		if is_instance_valid(game._city_view):
			game._city_view.animate_at(at, climate.hour, 1, true, .084)
