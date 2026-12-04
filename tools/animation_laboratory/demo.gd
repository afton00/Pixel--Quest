extends CanvasLayer

const Look = preload("res://ui/components/hud_theme.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Coast = preload("res://world/cistern.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Fauna = preload("res://world/forest_ambient_actors.gd")
const Work = preload("res://world/professions/catalog.gd")
const CutCatalog = preload("res://world/campaign/cut_catalog.gd")
const Academy = preload("res://world/academy/layout.gd")
const Borough = preload("res://world/cities/plans/vale_bairro.tres")
const Residents = preload("res://characters/npcs/residents.tres")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Species = preload("res://combat/creatures/catalog.tres")
const Exped = preload("res://quests/expedition.gd")
const Dungeons = preload("res://world/dungeons/director.gd")
const Plan = preload("res://world/dungeons/layout.gd")

const SCENES := [
	"Pátio de combate", "Elias na horta", "Ezra na ferraria", "Lívia na escola", "Cervo e floresta",
	"Criatura florestal", "Quadrúpede", "Autômato", "Mestre Dente de Galena", "Guardião das Marés",
	"Arconte da Ressonância", "Coro da Salmoura", "Academia do Conhecimento", "Casa dos Ofícios", "Lagoa da Floresta",
]

var game: Node3D
var panel: PanelContainer
var where: OptionButton
var clock := -1.0

func start(main: Node3D) -> void:
	game = main
	layer = 5
	var dock := VBoxContainer.new()
	dock.theme = Look.theme()
	dock.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	dock.anchor_left = .34
	dock.anchor_right = .66
	dock.offset_top = 13
	add_child(dock)
	var toggle := Look.button("Demonstração de animações  ·  F8")
	toggle.pressed.connect(_toggle)
	dock.add_child(toggle)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.style(Look.INK, Look.LINE, .98, 12))
	dock.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var hero := OptionButton.new()
	for index in Classes.selectable_classes.size():
		hero.add_item(Classes.find(Classes.selectable_classes[index]).title)
	hero.item_selected.connect(_class)
	box.add_child(hero)
	where = OptionButton.new()
	for title: String in SCENES:
		where.add_item(title)
	where.item_selected.connect(visit)
	box.add_child(where)
	var daylight := OptionButton.new()
	for title: String in ["Clima dinâmico", "Manhã com vento", "Chuva no fim da tarde", "Noite"]:
		daylight.add_item(title)
	daylight.item_selected.connect(func(index: int) -> void:
		clock = float([-1, 194, 503, 682][index]))
	box.add_child(daylight)
	var replay := OptionButton.new()
	replay.add_item("Revisitar uma cinemática")
	for shot: Array in CutCatalog.SHOTS.values():
		replay.add_item(shot[0])
	replay.item_selected.connect(func(index: int) -> void:
		if index > 0:
			panel.hide()
			var actor: CharacterBody3D = game.session.own_player()
			game.saga_cinematic.play_scene(game.camera, actor.global_position,
				CutCatalog.SHOTS.keys()[index - 1], "Demonstração · Esc para sair", actor))
	box.add_child(replay)
	var hint := Look.copy("WASD mover · Shift sprint · J atacar · K guarda · H aparar · Espaço esquivar · 1–6 habilidades · E/R interagir", 14)
	box.add_child(hint)
	var restart := Look.button("Reiniciar encontro")
	restart.pressed.connect(func() -> void: visit(where.selected))
	box.add_child(restart)
	_class(0)
	visit(0)
	panel.show()

func _toggle() -> void:
	panel.visible = not panel.visible

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		_toggle()
		get_viewport().set_input_as_handled()

func _class(index: int) -> void:
	var actor: CharacterBody3D = game.session.own_player()
	game.session.advanced.cancel_owned(actor)
	var id: String = Classes.selectable_classes[index]
	actor.progression.select_class(id)
	actor.set_class_appearance(id)
	actor.reset_vitals()
	actor.attack_cooldown = 0.0

func visit(index: int) -> void:
	var session: Node = game.session
	var actor: CharacterBody3D = session.own_player()
	session.dungeons.detach(1)
	session.expedition.reset()
	actor.reset_vitals()
	actor.attack_cooldown = 0.0
	game.hud.close_overlay()
	game.saga_cinematic.stop()
	session.resident_clock = Callable()
	if index in [1, 2, 3]:
		session.resident_clock = func() -> float: return 281.0
		var citizen: Dictionary = Residents.named(["elias", "ezra", "livia"][index - 1])
		var lot := Routine.lot_for(Borough, citizen, Routine.State.WORK)
		var at := Routine.indoor_target(Borough, lot, citizen, Routine.State.WORK) if Routine.indoor(Borough, lot, Routine.State.WORK) else Routine.exterior_target(Borough, lot, citizen, Routine.State.WORK)
		_land(at + Vector3(.58, .04, .74))
	elif index == 4:
		_land(Fauna.DEER_GLADE + Vector3(1.2, .06, 1.9))
	elif index in [5, 6, 7]:
		var id: String = ["bramo_da_serapilheira", "queixo_de_jacaranda", "contador_de_dentes"][index - 5]
		_land(Plan.VALE_PORTAL + Vector3.UP * .02)
		if session.exp_action(Dungeons.TRAIN, Species.definitions.find(Species.find(id))):
			_land(session.dungeons.run_for(1).global_position + Vector3(1.5, .05, 5.3), false)
	elif index == 8:
		_instance(Plan.GALLERY, true)
	elif index == 9:
		session.expedition.boss.activate()
		session.expedition.set_phase(Exped.Phase.WARDEN, 3)
		session.expedition.contributors[1] = true
		for guard in session.expedition.guards:
			guard.health = 0
			guard.refresh()
		_land(Coast.BOSS + Vector3(.82, .04, 2.48))
	elif index in [10, 11]:
		_instance(Plan.GALLERY if index == 10 else Plan.CISTERN, false)
	elif index == 12:
		_land(Academy.station(6) + Vector3(.85, .07, 1.48))
	elif index == 13:
		_land(Work.STATION + Vector3(.46, .06, 1.22))
	elif index == 14:
		_land(Vector3(-25.0, .05, 59.5))
	else:
		session.dummy.health = session.dummy.MAX_HEALTH
		session.dummy.refresh()
		_land(Valley.DUMMY + Vector3(-.4, .04, 1.55))
	game.hud.show_toast(SCENES[index])

func _instance(kind: int, mini: bool) -> void:
	var session: Node = game.session
	var actor: CharacterBody3D = session.own_player()
	if kind == Plan.CISTERN:
		actor.bag.cleared = true
	_land(Plan.entry(kind) + Vector3.UP * .04)
	if not session.exp_action(Dungeons.CREATE, kind):
		return
	var run: Dungeons.Run = session.dungeons.run_for(1)
	for id in [1, 2]:
		session.dungeons.hit(1, actor, run.enemies[id], 400)
	_land(run.global_position + Plan.SUM_LEVER, false)
	run.weights = Vector2i(4, 6) if kind == Plan.CISTERN else Vector2i(8, 4)
	session.exp_action(Dungeons.INTERACT, 3)
	for unit: Dungeons.Enemy in run.enemies.values():
		if unit.species.rank != "mini":
			continue
		if mini:
			_land(unit.global_position + Vector3(.64, .02, 2.20), false)
			return
		session.dungeons.hit(1, actor, unit, 400)
	_land(run.global_position + Plan.BOSS_AT + Vector3(.92, .04, 3.28), false)

func _land(point: Vector3, region: bool = true) -> void:
	var actor: CharacterBody3D = game.session.own_player()
	if region:
		game.session.region_runtime.prepare_position(point)
	game.session._relocate(actor, point)
	actor.heading = Vector3(0, 0, -1)
	game.camera.focus(point, 1.0)
