extends Node3D

const Survey = preload("res://education/field/regional_survey.gd")
const Regions = preload("res://world/regions/catalog.tres")
const RegionRuntime = preload("res://world/region_runtime.gd")
const Campaign = preload("res://world/cistern.gd")
const Expansion = preload("res://quests/expedition.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Dungeons = preload("res://world/dungeons/director.gd")
const DungeonPlan = preload("res://world/dungeons/layout.gd")
const Saga = preload("res://quests/campaign/runtime.gd")
const SagaStations = preload("res://world/campaign/stations.gd")
const SagaCinematic = preload("res://world/campaign/cinematic.gd")
const Academy = preload("res://education/academy/workshop.gd")
const AcademyMap = preload("res://world/academy/layout.gd")
const Campus = preload("res://world/academy/campus.gd")
const Residents = preload("res://characters/npcs/resident_dialogue.gd")
const Ranger = preload("res://world/forest_ambient_actors.gd")
const AmbientHabitats = preload("res://world/fauna/habitats.gd")
const Cities = preload("res://world/cities/city_commands.gd")
const Settlement = preload("res://world/cities/settlement.gd")
const Geo = preload("res://world/geometry.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Session = preload("res://networking/session.gd")
const CameraRig = preload("res://client/follow_camera.gd")
const Irrigation = preload("res://education/irrigation.gd")
const PixelRender = preload("res://art/pixel_render.gd")
const AudioFX = preload("res://art/combat_audio.gd")
const HeroUltimate = preload("res://art/hero_ultimate.gd")
const ConditionFX = preload("res://art/condition_visual.gd")
const SpellMotion = preload("res://characters/animation/spell_motion.gd")
const AdvancedFX = preload("res://art/advanced_combat_fx.gd")
const StageCombat = preload("res://networking/stage_combat.gd")
const World = preload("res://world/exploration.gd")
const Landmarks = preload("res://world/ambience/landmarks.gd")
const Work = preload("res://world/professions/catalog.gd")
const WorkshopPanel = preload("res://ui/components/workshop_panel.gd")
const Appearance = preload("res://characters/appearance.gd")
const Weather = preload("res://world/regional_weather.gd")
const PixelFX = preload("res://art/combat_fx.gd")
const Transfer = preload("res://ui/loading/scene_transfer.gd")
const Preferences = preload("res://ui/settings/preferences.gd")
const Explorer = preload("res://characters/explorer.gd")
const AnimationDemo = preload("res://tools/animation_laboratory/demo.gd")
const DemoProgress = preload("res://tools/animation_laboratory/demo_progress.gd")
const HUD = preload("res://ui/hud.gd")

var saga_stations: SagaStations
var saga_cinematic: SagaCinematic
var world: Valley
var campaign: Campaign
var session: Session
var camera: CameraRig
var hud: HUD
var pixel_render: PixelRender
var last_health: int = 100
var _shown_bag: Dictionary = {}
var _shown_achievements: Dictionary = {}
var _shown_level := 1
var _previous_player_position := Vector3.INF
var last_guard: bool = false
var irrigation: Irrigation
var quest_stage: int = 0
var departing: bool = false
var save_dir_override: String = ""
var animation_demo: AnimationDemo
var workshop_panel: WorkshopPanel
var _landmarks: Landmarks
var _landmark_region := ""
var regional_weather: Weather
var _frontier_fauna: AmbientHabitats
var _city_view: Settlement
var _forest_wind: float = -1.0
var _scenic_region := ""
var _scenic_targets: Dictionary[int, int] = {}
var _noted_archive := false
var _cinematic_preference := true

func _ready() -> void:
	var from_menu := get_tree().has_meta("nexoria_profile")
	var mode := Session.Mode.CLIENT if get_tree().get_meta("nexoria_join", false) else Session.Mode.SOLO
	var port := Session.DEFAULT_PORT
	var remote_url := ""
	var tls_certificate := ""
	var tls_key := ""
	var tls_ca := ""
	var bind_address := "127.0.0.1"
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--server" and not from_menu:
			mode = Session.Mode.SERVER
		elif argument == "--join" and not from_menu:
			mode = Session.Mode.CLIENT
		elif argument.begins_with("--save-dir="):
			save_dir_override = argument.trim_prefix("--save-dir=")
		elif argument.begins_with("--remote="):
			remote_url = argument.trim_prefix("--remote=")
		elif argument.begins_with("--tls-cert="):
			tls_certificate = argument.trim_prefix("--tls-cert=")
		elif argument.begins_with("--tls-key="):
			tls_key = argument.trim_prefix("--tls-key=")
		elif argument.begins_with("--tls-ca="):
			tls_ca = argument.trim_prefix("--tls-ca=")
		elif argument.begins_with("--bind="):
			bind_address = argument.trim_prefix("--bind=")
		elif argument.begins_with("--port="):
			var value := argument.get_slice("=", 1)
			if not value.is_valid_int() or value.to_int() < 1024 or value.to_int() > 65535:
				printerr("Porta inválida. Use --port=1024 a --port=65535.")
				get_tree().quit(2)
				return
			port = value.to_int()
	if get_tree().has_meta("nexoria_remote"):
		remote_url = get_tree().get_meta("nexoria_remote")
		get_tree().remove_meta("nexoria_remote")
	var demonstration := mode == Session.Mode.SOLO and get_tree().has_meta("nexoria_animation_demo")
	if get_tree().has_meta("nexoria_animation_demo"):
		get_tree().remove_meta("nexoria_animation_demo")
	var dedicated := mode == Session.Mode.SERVER
	var region_runtime := RegionRuntime.new(Regions, self, not dedicated)
	if region_runtime.mount_initial() != OK:
		printerr("Nexoria: não foi possível preparar as regiões iniciais.")
		get_tree().quit(2)
		return
	world = region_runtime.get_scene("awakening_valley") as Valley
	campaign = region_runtime.get_scene("tide_cistern") as Campaign

	session = Session.new()
	session.region_runtime = region_runtime
	session.name = "Session"
	session.save_dir_override = save_dir_override
	if demonstration:
		session.progress.repository = DemoProgress.new()
	session.remote_url = remote_url
	session.tls_certificate = tls_certificate
	session.tls_key = tls_key
	session.tls_ca = tls_ca
	session.bind_address = bind_address
	if get_tree().has_meta("nexoria_profile"):
		session.profile = get_tree().get_meta("nexoria_profile")
		get_tree().remove_meta("nexoria_profile")
	if get_tree().has_meta("nexoria_join"):
		get_tree().remove_meta("nexoria_join")
	add_child(session)
	session.expedition_changed.connect(campaign.show_encounter)
	session.archive_opened.connect(update_world_irrigation)
	if not dedicated:
		Preferences.apply(Preferences.load_values())
		configure_input()
		regional_weather = Weather.new()
		_frontier_fauna = AmbientHabitats.new()
		add_child(_frontier_fauna)
		regional_weather.configure(world.valley_light, world.key_light)
		add_child(regional_weather)
		camera = CameraRig.new()
		add_child(camera)
		pixel_render = PixelRender.new()
		pixel_render.name = "MundoPixel3D"
		add_child(pixel_render)
		saga_stations = SagaStations.new()
		add_child(saga_stations)
		saga_cinematic = SagaCinematic.new()
		add_child(saga_cinematic)
		hud = HUD.new()
		add_child(hud)
		hud.set_visual_settings(pixel_render.profile, pixel_render.dithering)
		workshop_panel = WorkshopPanel.new()
		workshop_panel.name = "BancadaDeOficios"
		hud.shade.add_child(workshop_panel)
		workshop_panel.hide()
		workshop_panel.command.connect(func(action: int, index: int) -> void: session.exp_action(action, index))
		workshop_panel.close_requested.connect(hud.close_overlay)
		session.bag_changed.connect(workshop_panel.refresh)
		session.bag_changed.connect(_show_inventory_change)
		hud.saga_panel.visibility_changed.connect(func() -> void:
			if not hud.saga_panel.visible:
				saga_cinematic.stop())
		session.campaign_page.connect(show_saga_page)
		session.dungeon_menu.connect(hud.show_dungeon_menu)
		session.campaign_learning.connect(hud.library.receive_campaign)
		hud.visual_requested.connect(pixel_render.store_profile)
		irrigation = Irrigation.new()
		irrigation.name = "Irrigacao"
		session.solo_lesson = irrigation
		add_child(irrigation)
		if mode == Session.Mode.SOLO:
			hud.library.use_record(irrigation.learning)
			hud.academy_journal.local = irrigation.learning
		irrigation.changed.connect(update_irrigation)
		session.irrigation_progress.connect(irrigation.receive_state)
		hud.adjust_requested.connect(adjust_irrigation)
		hud.test_requested.connect(test_irrigation)
		hud.close_requested.connect(close_valve)
		session.status_changed.connect(hud.set_status)
		session.status_changed.connect(func(_message: String) -> void:
			if mode == Session.Mode.CLIENT and not session.connected and session.multiplayer.multiplayer_peer == null:
				hud.offer_reconnect())
		hud.reconnect_requested.connect(reconnect)
		session.player_count_changed.connect(hud.set_player_count)
		session.own_player_changed.connect(camera.track)
		session.own_player_changed.connect(on_player_change)
		session.combat_view_changed.connect(hud.set_advanced_combat)
		session.combat_visual.connect(show_advanced_effect)
		hud.advanced_command.connect(session.request_advanced)
		session.attack_fx.connect(show_strike)
		session.combat_pose.connect(show_pose_effect)
		session.quest_changed.connect(update_quest)
		session.vigil_changed.connect(world.show_vigil)
		session.saved_status.connect(hud.show_toast)
		session.expedition_note.connect(hud.show_toast)
		session.exploration_feedback.connect(hud.show_exploration_feedback)
		session.exploration_feedback.connect(func(result: Dictionary) -> void:
			if result.has("recipe") or result.has("refinement"):
				var actor := session.own_player()
				if actor != null:
					var refined := result.has("refinement")
					var item := actor.bag.item_definition(result.get("refinement", result.get("recipe", "")))
					if item != null:
						_presentation_effect(actor, "refinement" if refined else "recipe", item.rarity,
							"APERFEIÇOADO" if refined else "RECEITA REGISTRADA")
						workshop_panel.refresh()
				return
			var campus := session.region_runtime.get_scene(AcademyMap.ID) as Campus
			if campus != null and result.has("academy"):
				campus.preview(result))
		hud.exp_requested.connect(session.exp_action)
		session.phrase_received.connect(hud.add_phrase)
		hud.quest_requested.connect(advance_quest)
		hud.overlay_requested.connect(toggle_overlay)
		hud.equip_requested.connect(session.equip)
		hud.appearance_requested.connect(session.request_appearance)
		session.appearance_changed.connect(hud.set_appearance)
		hud.phrase_requested.connect(chat)
		hud.talent_requested.connect(session.learn_trail)
		hud.action_requested.connect(hud_action)
		hud.craft_requested.connect(func() -> void: session.request_hero_action(Appearance.CRAFT))
	else:
		set_physics_process(false)
		set_process_unhandled_input(false)
	var result := session.start(mode, port, not dedicated)
	if result == OK and demonstration:
		animation_demo = AnimationDemo.new()
		add_child(animation_demo)
		animation_demo.start(self)
	if result != OK:
		printerr("Nexoria: falha ao iniciar modo %s na porta %d (%s)" % [mode, port, error_string(result)])
		if dedicated:
			get_tree().quit(2)
		else:
			hud.set_status("FALHA AO ABRIR A CONEXÃO")
			hud.offer_reconnect()

func configure_input() -> void:
	Preferences.configure_navigation()
	bind_keys("move_up", [KEY_W, KEY_UP])
	bind_keys("move_down", [KEY_S, KEY_DOWN])
	bind_keys("move_left", [KEY_A, KEY_LEFT])
	bind_keys("move_right", [KEY_D, KEY_RIGHT])
	bind_keys("interact", [KEY_E])
	bind_keys("talk_resident", [KEY_R])
	bind_keys("dash", [KEY_SPACE])
	bind_keys("attack", [KEY_J])
	bind_keys("guard", [KEY_K])
	bind_keys("sprint", [KEY_SHIFT])
	bind_keys("magic", [KEY_F])
	bind_keys("journal", [KEY_L])
	bind_keys("gear", [KEY_I])
	bind_keys("visual", [KEY_V])
	bind_keys("atlas", [KEY_N])
	bind_keys("bag", [KEY_B])
	bind_keys("consume_herb", [KEY_Q])
	bind_keys("talent", [KEY_T])
	bind_keys("chat", [KEY_C])
	bind_keys("combat_book", [KEY_P])
	bind_keys("charged_attack", [KEY_G])
	bind_keys("parry", [KEY_H])
	bind_keys("practice_projectile", [KEY_X])
	bind_keys("trail_mount", [KEY_M])
	bind_keys("character_appearance", [KEY_U])
	bind_keys("player_gesture", [KEY_Y])
	for index in range(6):
		bind_keys("class_skill_%d" % index, [KEY_1 + index])
	if InputMap.action_get_events("guard").size() == 1:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("guard", input)
	bind_keys("zoom_in", [KEY_EQUAL, KEY_KP_ADD])
	bind_keys("zoom_out", [KEY_MINUS, KEY_KP_SUBTRACT])
	if InputMap.action_get_events("attack").size() == 1:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", input)

	var pad := {&"interact": JOY_BUTTON_A, &"dash": JOY_BUTTON_B, &"attack": JOY_BUTTON_X,
		&"magic": JOY_BUTTON_Y, &"guard": JOY_BUTTON_LEFT_SHOULDER, &"charged_attack": JOY_BUTTON_RIGHT_SHOULDER,
		&"talk_resident": JOY_BUTTON_RIGHT_STICK, &"journal": JOY_BUTTON_BACK, &"combat_book": JOY_BUTTON_START}
	for action: StringName in pad:
		Preferences.bind_button(action, pad[action])
	bind_stick(&"move_left", JOY_AXIS_LEFT_X, -1.0)
	bind_stick(&"move_right", JOY_AXIS_LEFT_X, 1.0)
	bind_stick(&"move_up", JOY_AXIS_LEFT_Y, -1.0)
	bind_stick(&"move_down", JOY_AXIS_LEFT_Y, 1.0)

func bind_stick(action: StringName, index: JoyAxis, direction: float) -> void:
	var input := InputEventJoypadMotion.new()
	input.axis = index
	input.axis_value = direction
	if not InputMap.action_has_event(action, input):
		InputMap.action_add_event(action, input)

func bind_keys(action: StringName, keys: Array[int]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var input := InputEventKey.new()
		input.physical_keycode = key as Key
		InputMap.action_add_event(action, input)

func _physics_process(delta: float) -> void:
	if hud == null:
		return
	var actor := session.own_player()
	if actor == null:
		return
	camera.motion_effects = hud.preferences.combat_motion
	_cinematic_preference = hud.preferences.motion and camera.motion_effects
	if not _cinematic_preference and saga_cinematic.active():
		saga_cinematic.stop()
	actor.secondary_motion = [.47, .83, 1.0][pixel_render.profile] if hud.preferences.combat_fx else .35
	var modal := hud.shade.visible or hud.field_menu.get_popup().visible
	var direction := Vector2.ZERO
	if not modal:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	session.move_local(CameraRig.map_direction(direction),
		not modal and (Input.is_action_pressed("guard") or hud.guard_held), not modal and Input.is_action_pressed("sprint"))
	if actor.health != last_health:
		var restored := actor.health > last_health
		PixelFX.emit_at(self, actor.position + Vector3.UP * .13, &"cura" if restored else &"terra", 1.9, .34)
		last_health = actor.health
	if actor.guarding and not last_guard:
		PixelFX.emit_at(self, actor.position + Vector3.UP * .16, &"escudo", 1.78, .36)
	last_guard = actor.guarding
	var level := 1 + floori(actor.experience / 100.0)
	if level > _shown_level:
		_presentation_effect(actor, "level", "legendary", "NÍVEL %d" % level)
	_shown_level = level
	if _previous_player_position.is_finite() and _previous_player_position.distance_squared_to(actor.position) > 16.0 * 16.0:
		_presentation_effect(actor, "arrive", "uncommon")
	_previous_player_position = actor.position
	hud.show_actor(actor, camera)
	var instance := _player_dungeon()
	if instance != null and DungeonPlan.slot_at(actor.position) == instance.slot:
		if _frontier_fauna != null:
			_frontier_fauna.update(actor.position, .0, .0, "dungeon", delta)
		_show_dungeon(actor, instance, delta)
		saga_cinematic.fit_caption(hud.boss_panel)
		return
	hud.map_view.dungeon_slot = -1
	camera.encounter_zoom = 0.0
	var region := Regions.region_at(actor.position)
	_update_travel_scene(actor, region)
	session.population.target_observer = actor.position
	var in_forest := region.id == World.FOREST
	var in_cistern := region.id == "tide_cistern"
	if in_cistern and session.expedition.boss.active and session.expedition.boss.health == 0:
		_play_defeat_shot(session.expedition.boss, "Guardião das Marés", actor)
	elif region.id == "awakening_valley":
		if session.sentinel.health == 0:
			_play_defeat_shot(session.sentinel, session.sentinel.display_name, actor, "miniboss")
		else:
			_scenic_targets.erase(session.sentinel.get_instance_id())
	var in_academy := region.id == AcademyMap.ID
	hud.academy_allowed = session.academy_available()
	hud.saga_allowed = session.campaign_available()
	if hud.saga_allowed:
		saga_stations.update_view(actor, session.mode == Session.Mode.CLIENT, delta)
	if hud.saga_allowed and actor.quest_stage == Quest.DONE and hud.mission_book.tracking == "archive_water":
		var next := Saga.select_main(actor)
		if not next.is_empty():
			hud.mission_book.tracking = next
	var frontier := region.landscape
	_update_city_view(region, actor.position)
	match region.id:
		"giants_canyon": camera.height_target = 29.5
		"mountain_kingdom": camera.height_target = 20.0
		_: camera.height_target = CameraRig.OFFSET.y
	hud.show_vigil(session.mode == Session.Mode.CLIENT and not in_cistern and not in_forest and not in_academy and frontier == null and region.city == null, session.archive_open, actor.bells_completed,
		session.vigil_mask, session.vigil_progress)
	var epoch := session.world_epoch()
	var weather_region := region.id
	var climate := {}
	if region.city != null:
		if session.mode == Session.Mode.SOLO and session.resident_clock.is_valid():
			epoch = float(session.resident_clock.call())
		climate = Weather.sample_urban(region.city, epoch)
		if is_instance_valid(_city_view):
			_city_view.animate_at(actor.position, climate.hour, pixel_render.profile, hud.preferences.motion, delta, epoch)
		if region.city.room_at(actor.position) >= 0:
			weather_region = ""
	if in_forest or frontier != null or region.city != null:
		world.update_biome(false)
	update_regional_weather(weather_region, actor.position, epoch, delta, climate if not weather_region.is_empty() else {})
	var visible_epoch := animation_demo.clock if animation_demo != null and animation_demo.clock >= .0 else epoch
	if _frontier_fauna != null:
		var wildlife_weather := Weather.sample_for(region.id, visible_epoch, actor.position.y)
		_frontier_fauna.update(actor.position, visible_epoch, float(wildlife_weather.get("shelter", .0)), "" if in_forest else region.id, delta)
	_update_landmarks(region, actor.position, visible_epoch, delta)
	world.update_biome(in_cistern)
	if world.valley_scenery != null:
		world.valley_scenery.visible = not in_cistern and not in_academy and (region.city == null or
			(region.id == Cities.Plan.HUB and actor.position.x < 35.5 and region.city.room_at(actor.position) < 0))
	campaign.show_region(in_cistern)
	hud.show_campaign(actor, in_cistern, session.expedition.phase, session.expedition.mask, session.expedition.online, in_forest)
	hud.map_view.companions = companion_positions(actor)
	var wilderness_target := session.dungeons.wildlife.near(actor.position, 7.1)
	if wilderness_target != null:
		_show_creature_target(wilderness_target)
	else:
		update_target(actor, in_cistern)
	saga_cinematic.fit_caption(hud.boss_panel)
	hud.show_frontier(actor, frontier)
	var conditions := Weather.sample_for(region.id, epoch, actor.position.y)
	if region.city != null:
		conditions = climate
	hud.show_region_context(region.title, in_forest, conditions)
	if region.city != null:
		hud.show_city_context(region.city, actor, session.population)
	if in_academy:
		hud.show_academy_context()
		var campus := session.region_runtime.get_scene(AcademyMap.ID) as Campus
		if campus != null:
			campus.show_near(actor.position)
	campaign.show_profile(actor.bag, session.archive_open and actor.bag.map_stage == 5)
	if actor.global_position.distance_to(Valley.GUIDE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Falar com Iara Vidal"
	elif actor.global_position.distance_to(Valley.VALVE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Ajustar comporta"
	else:
		hud.prompt.text = campaign_interaction(actor, false)
		if region.city != null and session.residents_available():
			var residents := session.population.nearby(actor.position, region.id)
			if not residents.is_empty():
				var hint: String = "[ R ] Falar · " + residents[0].citizen.name
				hud.prompt.text = hint if hud.prompt.text.is_empty() else hint + "    " + hud.prompt.text
		elif in_forest and _ranger_near(actor.position):
			hud.prompt.text = "[ R ] Falar com a Patrulheira    " + hud.prompt.text

func _update_city_view(region: Resource, at: Vector3) -> void:
	var city := session.region_runtime.get_scene(region.id) as Settlement
	if city != _city_view and is_instance_valid(_city_view):
		_city_view.show_at(Vector3.ZERO)
	_city_view = city
	hud.map_view.urban = region.city
	if is_instance_valid(city):
		city.show_at(at)

func _unhandled_input(event: InputEvent) -> void:
	if camera != null and event.is_action_pressed("ui_cancel"):
		camera.dismiss_intro()
		if saga_cinematic != null and saga_cinematic.active():
			saga_cinematic.stop()
			if not hud.shade.visible:
				get_viewport().set_input_as_handled()
				return
	if hud == null:
		return
	if event.is_action_pressed("combat_book"):
		hud.toggle_combat_book()
		return
	if event.is_action_pressed("character_appearance"):
		hud.toggle_appearance()
		return
	if event.is_action_released("charged_attack"):
		session.request_advanced(StageCombat.CHARGE_RELEASE)
		return
	for key: StringName in [&"journal", &"gear", &"bag", &"talent", &"chat", &"visual", &"atlas"]:
		if event.is_action_pressed(key):
			toggle_overlay(key)
			return
	if hud.shade.visible:
		if event.is_action_pressed("interact") and hud.resident_panel.visible and hud.resident_view.show_entire_line():
			return
		if event.is_action_pressed("interact") and hud.dialogue_panel.visible and hud.dialogue_text.visible_ratio < 1.0:
			hud.dialogue_text.visible_ratio = 1.0
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			hud.close_overlay()
		return
	if event.is_action_pressed("ui_cancel"):
		hud.field_menu.show_popup()
		get_viewport().set_input_as_handled()
		return
	for index in range(6):
		if event.is_action_pressed("class_skill_%d" % index):
			session.request_advanced(StageCombat.CAST_FIRST + index)
			return
	if event.is_action_pressed("charged_attack"):
		session.request_advanced(StageCombat.CHARGE_BEGIN)
	elif event.is_action_pressed("parry"):
		session.request_advanced(StageCombat.PARRY)
	elif event.is_action_pressed("practice_projectile"):
		session.request_advanced(StageCombat.PRACTICE)
	elif event.is_action_pressed("player_gesture"):
		session.request_hero_action(Appearance.GESTURE)
	elif event.is_action_pressed("trail_mount") and session.world_available():
		var actor := session.own_player()
		if actor == null:
			return
		if actor.bag.count(World.SADDLE) == 0:
			hud.show_toast("Obtenha a sela na Estação dos Rastros.")
		elif actor.mounted or World.in_mount_range(actor.position):
			session.exp_action(World.MOUNT, 0)
		else:
			hud.show_toast("Chame o Cedrilho no Caminho dos Marcos ou em uma trilha aberta da Floresta.")
	elif event.is_action_pressed("talk_resident"):
		var resident_viewer := session.own_player()
		if resident_viewer != null:
			talk_to_residents(resident_viewer)
	elif event.is_action_pressed("interact"):
		var actor := session.own_player()
		if actor != null and not talk_to_guide() and not interact():
			if campaign_interaction(actor, true).is_empty():
				talk_to_residents(actor)
	elif event.is_action_pressed("dash"):
		session.request_dash()
	elif event.is_action_pressed("attack"):
		session.request_attack()
	elif event.is_action_pressed("magic"):
		session.request_magic()
	elif event.is_action_pressed("consume_herb"):
		hud_action(&"herb")
	elif event.is_action_pressed("zoom_in"):
		camera.zoom(-1.4)
	elif event.is_action_pressed("zoom_out"):
		camera.zoom(1.4)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(-1.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(1.4)

func interact() -> bool:
	var actor := session.own_player()
	if actor == null or actor.global_position.distance_to(Valley.VALVE) > Valley.INTERACTION_DISTANCE:
		return false
	session.request_hero_action(Appearance.INSPECT)
	hud.show_irrigation(irrigation)
	hud.set_valve_open(true)
	return true

func adjust_irrigation(channel: int, quantity: int) -> void:
	if session.mode == Session.Mode.SOLO:
		irrigation.adjust(channel, quantity)
	else:
		session.request_valve(channel, quantity)

func test_irrigation() -> void:
	if session.mode == Session.Mode.SOLO:
		irrigation.try_flow()
	else:
		session.request_valve(-1, 0)

func update_irrigation() -> void:
	if session.mode == Session.Mode.SOLO:
		var current := session.own_player()
		if current != null:
			session.mark_progress(current)
	if irrigation.completed and session.mode == Session.Mode.SOLO:
		session.open_archive()
		var actor := session.own_player()
		if actor != null:
			session.inform_repair(actor)
	update_world_irrigation()
	hud.show_irrigation(irrigation)
	if irrigation.completed:
		hud.show_toast("IRRIGAÇÃO RESTAURADA  ·  PROPORCIONALIDADE DIRETA")

func update_world_irrigation() -> void:
	var flow := irrigation.flow if irrigation != null else Vector2i.ZERO
	world.update_irrigation(flow, session.archive_open)
	world.set_bells_visible(session.mode == Session.Mode.CLIENT and session.archive_open)

func on_player_change(body: CharacterBody3D) -> void:
	_shown_bag = body.bag.encode() if body != null else {}
	_shown_achievements = body.exploration.duplicate() if body != null else {}
	_shown_level = 1 + floori(body.experience / 100.0) if body != null else 1
	_previous_player_position = Vector3.INF
	if body == null:
		session.population.target_observer = Vector3.INF
		hud.close_overlay()
		hud.prompt.text = ""
		hud.set_appearance(PackedInt32Array(), false)
		saga_stations.clear_view()
		update_regional_weather("", Vector3.ZERO, session.world_epoch(), 0.0)
	else:
		hud.set_appearance(body.appearance, session.hero_available())
		var key := String(session.profile.get("credential", ""))
		var fingerprint := key.sha256_text() if not key.is_empty() else String(session.profile.alias).sha256_text()
		hud.academy_journal.account(fingerprint)

func _show_inventory_change() -> void:
	var actor := session.own_player()
	if actor == null:
		return
	var current := actor.bag.encode()
	var gained := ""
	var used := ""
	var worn := ""
	if not _shown_bag.is_empty():
		for slot: String in current.equipment:
			if current.equipment[slot] != _shown_bag.equipment.get(slot, ""):
				worn = current.equipment[slot]
				break
		for id: String in current.stacks:
			if int(current.stacks[id]) > int(_shown_bag.stacks.get(id, 0)):
				gained = id
				if actor.bag.item_definition(id).rarity == "rare":
					break
		for id: String in _shown_bag.stacks:
			if int(current.stacks.get(id, 0)) < int(_shown_bag.stacks[id]) and actor.bag.item_definition(id).category == "consumable":
				used = id
				break
	_shown_bag = current
	for id: String in actor.exploration:
		if id.begins_with("achievement_") and not _shown_achievements.has(id):
			_shown_achievements[id] = actor.exploration[id]
			_presentation_effect(actor, "achievement", "rare", "CONQUISTA DESBLOQUEADA")
			return
	var item_id := worn if not worn.is_empty() else gained if not gained.is_empty() else used
	if not item_id.is_empty():
		var event := "equip" if not worn.is_empty() else "reward" if not gained.is_empty() else "consume"
		var item := actor.bag.item_definition(item_id)
		if event == "equip" and item.equipment_slot == "armor":
			_presentation_effect(actor, "equip_armor", item.rarity, item.title)
		else:
			_presentation_effect(actor, event, item.rarity)

func _presentation_effect(actor: CharacterBody3D, event: String, rarity: String, label_text: String = "") -> void:
	var density: float = [.44, .75, 1.0][pixel_render.profile] if hud.preferences.combat_fx else .30
	AdvancedFX.show(self, {"kind": event, "at": actor.global_position, "rarity": rarity, "label": label_text}, density)
	AudioFX.play(self, event, actor.global_position)

func update_regional_weather(region_id: String, focus: Vector3, epoch: float, delta: float, climate: Dictionary = {}) -> void:
	if animation_demo != null and animation_demo.clock >= 0.0:
		epoch = animation_demo.clock
		if not climate.is_empty():
			climate = climate.duplicate()
			climate.hour = Weather.sample(epoch).hour
	regional_weather.visual_quality = pixel_render.profile
	regional_weather.lightning_allowed = hud.preferences.combat_fx
	regional_weather.update_view(region_id, focus, epoch, delta, climate)
	for actor: Explorer in session.players.values():
		actor.visual_wind = regional_weather.wind_strength
	var habitat := session.region_runtime.get_scene(region_id)
	if is_instance_valid(habitat) and habitat.has_method("atmosphere"):
		habitat.call("atmosphere", focus, epoch, Weather.sample_for(region_id, epoch, focus.y))
	if get_viewport().use_occlusion_culling != (region_id == "giants_canyon"):
		get_viewport().use_occlusion_culling = region_id == "giants_canyon"
	var forest := session.region_runtime.get_scene(World.FOREST)
	if region_id != World.FOREST or forest == null:
		_forest_wind = -1.0
	elif not is_equal_approx(_forest_wind, regional_weather.wind_strength) and forest.has_method("set_wind"):
		_forest_wind = regional_weather.wind_strength
		forest.call("set_wind", _forest_wind)

func close_valve() -> void:
	hud.set_valve_open(false)

func show_strike(id: int, hit: bool) -> void:
	var actor := session.own_player()
	var attacker: Node3D = session.players.get(id)
	if attacker != null:
		var facing := atan2(attacker.heading.x, attacker.heading.z)
		PixelFX.emit_at(self, attacker.position + attacker.heading * .68 + Vector3.UP * .17, &"espada", 2.45, .24, -facing - PI * .5)
		if hit:
			PixelFX.emit_at(self, attacker.position + attacker.heading * 1.25 + Vector3.UP * .19, &"explosao", 1.52, .30)
	if actor != null and attacker == actor and hit:
		hud.show_toast("ACERTO  ·  20 DE DANO")

func talk_to_guide() -> bool:
	var actor := session.own_player()
	if actor == null or actor.global_position.distance_to(Valley.GUIDE) > Valley.INTERACTION_DISTANCE:
		return false
	if not session.request_hero_action(Appearance.INSPECT):
		actor.play_pose(&"gesto")
	world.greet()
	hud.open_dialogue(quest_stage)
	return true

func advance_quest(action: int) -> void:
	session.quest_action(action, irrigation.completed)

func update_quest(stage: int) -> void:
	quest_stage = stage
	hud.show_quest(stage)
	if stage == Quest.DONE:
		hud.show_toast("MISSÃO CONCLUÍDA · +70 XP")
	elif stage == Quest.ACCEPTED:
		hud.show_toast("MISSÃO ACEITA · ÁGUA PARA O ARQUIVO")

func toggle_journal() -> void:
	toggle_overlay(&"journal")

func toggle_overlay(key: StringName) -> void:
	if key == &"menu":
		if departing:
			return
		departing = true
		if session.mode == Session.Mode.CLIENT and session.connected:
			await session.leave_server()
		get_tree().set_meta("nexoria_returning", true)
		var transfer := Transfer.new()
		transfer.failed.connect(func() -> void:
			departing = false
			get_tree().remove_meta("nexoria_returning")
			hud.show_toast("Falha ao retornar ao menu."))
		transfer.travel(get_tree(), "res://client/entry.tscn", "Retornando ao menu")
		return
	var panel: PanelContainer
	match key:
		&"journal": panel = hud.journal_panel
		&"gear": panel = hud.gear_panel
		&"bag": panel = hud.bag_panel
		&"visual": panel = hud.visual_panel
		&"talent":
			if not session.owner_combat_view.get("class", "") in ["", "ash_warden", "moss_scout"]:
				if hud.combat_book.visible and hud.combat_book.tab == 1:
					hud.close_overlay()
				else:
					hud.open_overlay(hud.combat_book)
					hud.combat_book.change_tab(1)
					hud.combat_book.focus_entry()
				return
			panel = hud.talent_panel
		&"atlas": panel = hud.atlas_panel
		&"knowledge": panel = hud.knowledge_panel
		&"bestiary": panel = hud.bestiary_panel
		&"professions": panel = hud.professions_panel
		&"chat": panel = hud.chat_panel
	if panel != null:
		if panel.visible:
			hud.close_overlay()
		else:
			hud.open_overlay(panel)

func reconnect() -> void:
	if departing or session.mode != Session.Mode.CLIENT or session.connected:
		return
	departing = true
	get_tree().set_meta("nexoria_profile", session.profile.duplicate())
	get_tree().set_meta("nexoria_join", true)
	if not session.remote_url.is_empty():
		get_tree().set_meta("nexoria_remote", session.remote_url)
	var transfer := Transfer.new()
	transfer.failed.connect(func() -> void:
		departing = false
		for key in ["nexoria_profile", "nexoria_join", "nexoria_remote"]:
			if get_tree().has_meta(key):
				get_tree().remove_meta(key)
		hud.show_toast("Falha ao preparar a reconexão."))
	transfer.travel(get_tree(), "res://client/main.tscn", "Reconectando à sessão")

func hud_action(action: StringName) -> void:
	if hud.shade.visible and action != &"charge_release":
		return
	match action:
		&"attack": session.request_attack()
		&"dash": session.request_dash()
		&"magic": session.request_magic()
		&"charge_begin": session.request_advanced(StageCombat.CHARGE_BEGIN)
		&"charge_release": session.request_advanced(StageCombat.CHARGE_RELEASE)
		&"herb": session.exp_action(Expansion.USE, 0)

func companion_positions(own: CharacterBody3D) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	var region_id := Regions.region_at(own.position).id
	for member: CharacterBody3D in session.players.values():
		if member != own and Regions.region_at(member.position).id == region_id:
			positions.append(member.position)
	return positions

func update_target(actor: CharacterBody3D, in_cistern: bool) -> void:
	var boss := session.expedition.boss
	if in_cistern and boss.active:
		var phase := 1 if boss.health <= boss.MAX_HEALTH * .5 else 0
		var key := boss.get_instance_id()
		if boss.health > 0 and boss.position.distance_squared_to(actor.position) < 42.0 and session.mode == Session.Mode.SOLO:
			var old := int(_scenic_targets.get(key, -1))
			if old != phase:
				_scenic_targets[key] = phase
				_show_story_cut("boss" if old < 0 else "transformation", boss.position, "Guardião das Marés", boss)
		var alert := " · Evite a corrente!" if boss.cross_attack else " · Afaste-se do pulso!"
		hud.show_target("warden", "Guardião das Marés", boss.health, boss.MAX_HEALTH,
			"Fase %d%s" % [2 if boss.health <= boss.MAX_HEALTH * .5 else 1, alert if boss.windup else ""])
		return
	var closest: Node3D
	var distance := 5.0 * 5.0
	var guards: Array[Node3D] = []
	if in_cistern:
		guards.assign(session.expedition.guards)
	else:
		guards.append(session.sentinel)
	for guard in guards:
		var candidate := actor.position.distance_squared_to(guard.position)
		if candidate < distance and guard.health > 0:
			closest = guard
			distance = candidate
	if closest == null:
		hud.show_target("", "", 0, 1, "")
	else:
		var note := "Investida" if closest.phase == closest.WARN else ("Recuperando" if closest.phase == closest.RECOVER else "Sentinela")
		hud.show_target("cistern_guard" if in_cistern else "sentinel", closest.display_name, closest.health, closest.MAX_HEALTH, note)

func chat(index: int) -> void:
	var actor := session.own_player()
	if actor != null:
		if session.mode == Session.Mode.SOLO:
			hud.add_phrase(actor.alias, Session.PHRASES[index])
			session.request_hero_action(Appearance.GESTURE)
		else:
			session.quick_phrase(index)

func show_advanced_effect(event: Dictionary) -> void:
	var kind := String(event.get("kind", ""))
	if kind == "actor_pose":
		return
	var source: Explorer = session.players.get(event.get("peer", 0))
	var shown := event
	var at: Vector3 = event.get("at", Vector3.ZERO)
	if kind == "launch" and source != null and event.has("flight"):
		shown = event.duplicate()
		shown.at = source.projectile_origin(at)
	var own := session.own_player()
	var vivid := bool(hud.preferences.combat_fx)
	var density := float([.44, .75, 1.0][pixel_render.profile]) if vivid else .30
	if kind == "suprema" and source != null and SpellMotion.ULTIMATES.has(String(event.get("ultimate", ""))):
		var previous := source.get_node_or_null("FormaSuprema")
		if previous != null:
			source.remove_child(previous)
			previous.queue_free()
		var temporary := HeroUltimate.new()
		temporary.name = "FormaSuprema"
		source.add_child(temporary)
		temporary.build(String(event.ultimate), float(event.get("duration", .80)), density, true)
	if kind == "status" and event.has("target"):
		_show_condition(event)
	if source != null and vivid and pixel_render.profile > 0 and kind in ["swing", "riposte"]:
		var palette: Array = AdvancedFX.ELEMENTS.get(event.get("element", "physical"), AdvancedFX.ELEMENTS.physical)
		source.show_weapon_trail(palette[1])
	if own != null and vivid and hud.preferences.motion and kind in ["critical", "parry"]:
		if source == own or own.global_position.distance_squared_to(at) < .65:
			own.pause_visual(.060 if kind == "critical" else .038)
	AdvancedFX.show(self, shown, density)
	AudioFX.play(self, kind, at)
	if own != null and ((source == own and kind in ["parry", "critical", "block"]) or
			(kind == "critical" and own.global_position.distance_squared_to(at) < 4.0)):
		camera.impact(.075 if kind == "critical" else .042)
	if session.hero_available():
		return
	var actor: CharacterBody3D = session.players.get(event.get("peer", 0))
	if actor == null:
		return
	match event.get("kind"):
		"swing", "riposte":
			actor.play_pose(&"golpe")
		"dash":
			actor.play_pose(&"esquiva")
		"launch":
			if event.get("mechanic") != "volley":
				actor.play_pose(&"selo")
		"buff", "summon":
			actor.play_pose(&"selo")

func _show_condition(event: Dictionary) -> void:
	var condition: String = event.get("status", "")
	if not ConditionFX.COLORS.has(condition):
		return
	var receiver := String(event.target)
	var enemy: Node3D
	var size := 1.0
	var duration := maxf(.20, float(event.duration))
	match receiver:
		"dummy": enemy = session.dummy
		"sentinel":
			enemy = session.sentinel
			size = 1.20
		"warden":
			enemy = session.expedition.boss
			size = 1.75
			if condition == "freeze":
				duration *= .42
		_:
			var index := receiver.trim_prefix("guard_")
			if receiver.begins_with("guard_") and index.is_valid_int() and int(index) >= 0 and int(index) < session.expedition.guards.size():
				enemy = session.expedition.guards[int(index)]
	if enemy == null:
		return
	var node_name := "Condicao_" + condition
	var accent := enemy.get_node_or_null(node_name) as ConditionFX
	if accent == null:
		accent = ConditionFX.new()
		accent.name = node_name
		enemy.add_child(accent)
	accent.sustain(condition, size, duration)

func show_pose_effect(id: int, action: StringName) -> void:
	var actor: Node3D = session.players.get(id)
	if actor == null:
		return
	var at := actor.position + Vector3.UP * .13
	if action == &"selo":
		PixelFX.emit_at(self, at, &"arcano", 5.9, .48)
		PixelFX.emit_at(self, at + Vector3.UP * .04, &"projetil", .86, .32, 0.0, actor.heading * 2.55)
	elif action == &"esquiva" or action == &"dash":
		PixelFX.emit_at(self, at, &"vento", 2.25, .34, 0.0, -actor.heading * .66)

func campaign_interaction(actor: CharacterBody3D, activate: bool) -> String:
	var at := actor.position
	if session.dungeons_available():
		var instance := _player_dungeon()
		if instance != null:
			var interaction := instance.nearby(at)
			if not interaction.is_empty():
				return exp_prompt(activate, Dungeons.INTERACT, interaction.target, interaction.label)
			return ""
		var portal := DungeonPlan.portal(at)
		if portal >= 0:
			return exp_prompt(activate, Dungeons.LOBBY, portal, DungeonPlan.TITLES[portal])
	var region := Regions.region_at(at)
	var station := Work.station_for(region)
	if station.is_finite() and at.distance_squared_to(station) <= Work.REACH * Work.REACH:
		if activate:
			workshop_panel.present(actor, region.id)
			hud.open_overlay(workshop_panel)
		return "[ E ] Casa dos Ofícios"
	if session.campaign_available():
		var site := Saga.nearby(actor, session.mode == Session.Mode.CLIENT, hud.mission_book.tracking)
		if not site.is_empty():
			return exp_prompt(activate, Saga.OPEN, site.code, site.label)
	if session.academy_available():
		var academy_prompt := academy_interaction(actor, region.id, activate)
		if not academy_prompt.is_empty():
			return academy_prompt
	var city := region.city
	if city != null and session.cities_available():
		if session.residents_available():
			var samples := resident_samples(actor, city.id)
			if not samples.is_empty():
				if activate:
					if samples.size() == 1:
						session.exp_action(Residents.OBSERVE, samples[0].code)
					else:
						hud.show_resident_samples(samples)
				return "[ E ] Registrar observação do caderno"
		var place := Cities.interaction(city, at)
		if place.is_empty():
			return ""
		if place.action == Cities.TRANSIT:
			if activate:
				hud.show_city_transit(city)
			return "[ E ] " + place.label
		return exp_prompt(activate, place.action, place.lot, place.label)
	if Campaign.close_to(at, Campaign.MIRO, 2.15):
		if activate:
			session.request_hero_action(Appearance.INSPECT)
			hud.open_cartographer(actor.bag.map_stage)
		return "[ E ] Falar com Miro"
	if Campaign.close_to(at, Campaign.AYLA, 1.85):
		if activate:
			session.request_hero_action(Appearance.INSPECT)
			hud.open_herbalist()
		return "[ E ] Falar com Ayla"
	if session.hero_available() and Campaign.close_to(at, Appearance.WORKBENCH, 1.55):
		if activate:
			session.request_hero_action(Appearance.CRAFT)
		return "[ E ] Preparar Tinta de Bruma · 1 folha"
	for point in range(Campaign.HERBS.size()):
		if (actor.bag.collected & (1 << point)) == 0 and Campaign.close_to(at, Campaign.HERBS[point]):
			return exp_prompt(activate, Expansion.PICK, point, "Colher Folha de Bruma")
	var mark: int = actor.bag.map_stage - 1
	if mark in range(Campaign.MARKS.size()) and Campaign.close_to(at, Campaign.MARKS[mark]):
		return exp_prompt(activate, Expansion.MARK, mark, "Registrar " + Campaign.TITLES[mark])
	var route := Regions.nearby_portal(at)
	if route != null:
		if route.frontier and not session.frontier_available():
			return "Esta rota requer uma sessão com a expansão da Etapa 05."
		if Regions.can_travel(route.id, at, World.facts(actor, Expansion.travel_facts(actor, session.archive_open))):
			return exp_prompt(activate, Expansion.TRAVEL, route.travel_code, route.prompt)
		if not route.blocked_prompt.is_empty() and (route.id != "enter_cistern" or session.archive_open):
			return route.blocked_prompt
	if session.frontier_available():
		var area := Regions.region_at(at).landscape
		if area != null:
			var observation := Survey.nearby(actor, area)
			if observation >= 0:
				return exp_prompt(activate, Survey.OBSERVE, observation, Survey.prompt(actor, area, observation))
	if session.world_available():
		var point := World.nearby(actor)
		if point >= 0:
			return exp_prompt(activate, World.INTERACT, point, World.title(actor, point))
	if session.expedition.phase == 1:
		for index in range(2):
			if Campaign.close_to(at, Campaign.SWITCHES[index]):
				return exp_prompt(activate, Expansion.SWITCH, index, "Abrir válvula")
	if session.expedition.phase == 3 and not actor.bag.cleared and Campaign.close_to(at, Campaign.CHEST):
		return exp_prompt(activate, Expansion.CLAIM, 0, "Abrir o tesouro")
	return ""

func exp_prompt(activate: bool, action: int, target: int, label: String) -> String:
	if activate:
		session.exp_action(action, target)
	return "[ E ] " + label

func resident_samples(actor: CharacterBody3D, region_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for citizen: Dictionary in Residents.Catalog.in_region(region_id):
		if actor.missions.stage(Residents.Catalog.mission_id(citizen)) != Residents.Quest.FIELD:
			continue
		if actor.position.distance_squared_to(Residents.station_point(citizen)) <= 3.4:
			result.append(citizen)
	return result

func talk_to_residents(actor: CharacterBody3D) -> void:
	if not session.residents_available():
		return
	var city := Regions.region_at(actor.position).city
	if city == null:
		if _ranger_near(actor.position):
			var state := Weather.sample(session.world_epoch())
			hud.show_forest_ranger(state.hour, state.shelter >= .76, actor.bag.count(World.SADDLE) > 0)
		return
	var nearby := session.population.nearby(actor.position, city.id)
	if nearby.size() == 1:
		session.exp_action(Residents.OPEN, nearby[0].citizen.code)
	elif not nearby.is_empty():
		hud.show_resident_picker(nearby)
	else:
		hud.show_resident_directory(city, session.population.stages.get(city.id, []))

func _ranger_near(at: Vector3) -> bool:
	var state := Weather.sample(session.world_epoch())
	return at.distance_squared_to(Ranger.STATION.lerp(Ranger.STATION_SHELTER, state.shelter)) <= 2.15 * 2.15


func academy_interaction(actor: CharacterBody3D, region: String, activate: bool) -> String:
	var at := actor.position
	if region == AcademyMap.ID:
		if AcademyMap.close(at, AcademyMap.RETURN_POST):
			return exp_prompt(activate, Academy.TRAVEL, AcademyMap.RETURN_ROUTE, "Regressar ao Vale")
		if AcademyMap.close(at, AcademyMap.PHENOMENA):
			if activate:
				hud.open_overlay(hud.phenomena_panel)
			return "[ E ] Explorar a Bancada de fenômenos"
		if AcademyMap.close(at, AcademyMap.BOARD) or AcademyMap.close(at, AcademyMap.LIBRARY):
			if activate:
				hud.show_academy_journal()
			return "[ E ] Consultar Biblioteca Pessoal"
		for role in 2:
			var post: Vector3 = [AcademyMap.CREW_NORTH, AcademyMap.CREW_SOUTH][role]
			if AcademyMap.close(at, post):
				if activate:
					hud.show_academy_crew(role)
				return "[ E ] Calibrar apoio da ponte"
	else:
		var next_mark: int = actor.bag.map_stage - 1
		if next_mark in range(Campaign.MARKS.size()) and Campaign.close_to(at, Campaign.MARKS[next_mark]):
			return ""
	var code := Academy.nearby(at, irrigation.completed, actor.bag.map_stage)
	if code < 0:
		return ""
	return exp_prompt(activate, Academy.OPEN, code, Academy.Curriculum.find(code).title)

func show_saga_page(page: Dictionary) -> void:
	if page.has("notice"):
		hud.close_overlay()
		hud.show_toast(page.notice)
		if page.get("completed", false):
			hud.show_toast("%s · +%d XP" % [page.notice, page.reward])
		return
	var actor := session.own_player()
	if actor == null:
		return
	if not hud.saga_panel.visible:
		hud.open_overlay(hud.saga_panel)
		if page.scene and _cinematic_preference:
			hud.saga_panel.offset_top = -46.0
			var subject := saga_stations.scene_subject(page.code)
			if saga_stations.uses_valley_guide(page.speaker, page.point) and is_instance_valid(world.guide_model):
				subject = world.guide_model
				world.greet()
			saga_cinematic.play_page(camera, page, actor, subject, false)
		else:
			hud.saga_panel.offset_top = -230.0
	var result_model: Node3D
	if page.has("readings") or page.get("advanced", false):
		result_model = saga_stations.show_result(page, hud.preferences.motion)
	if page.get("advanced", false) and _cinematic_preference and session.mode == Session.Mode.SOLO:
		saga_cinematic.play_page(camera, page, actor, result_model, true)
	if page.get("advanced", false):
		if page.get("completed", false):
			var next := Saga.select_main(actor)
			if not next.is_empty():
				hud.mission_book.tracking = next
	elif page.get("blocked", "").is_empty():
		hud.mission_book.tracking = page.id
	hud.saga_dialogue.display(page, hud.preferences.text_size, hud.preferences.motion)

func _player_dungeon() -> Dungeons.Run:
	return session.dungeons.replica if session.mode == Session.Mode.CLIENT else session.dungeons.run_for(1)

func _show_dungeon(actor: CharacterBody3D, instance: Dungeons.Run, delta: float) -> void:
	if is_instance_valid(_landmarks):
		_landmarks.hide()
	update_regional_weather("dungeon", actor.position, session.world_epoch(), delta)
	if world.valley_scenery != null:
		world.valley_scenery.visible = false
	campaign.show_region(false)
	camera.height_target = CameraRig.OFFSET.y
	camera.encounter_zoom = 13.6 if instance.stage == 3 and instance.kind != DungeonPlan.TRIAL else 0.0
	hud.show_vigil(false, false, false, 0, 0.0)
	hud.show_dungeon(instance)
	hud.map_view.companions = companion_positions(actor)
	saga_stations.clear_view()
	hud.prompt.text = campaign_interaction(actor, false)
	for unit: Dungeons.Enemy in instance.enemies.values():
		if unit.health <= 0 and unit.species.rank in ["mini", "boss"] and unit._chapter_age < 1.55:
			_play_defeat_shot(unit, unit.species.title, actor, "miniboss" if unit.species.rank == "mini" else "boss")
	var target := instance.unit_near(actor.position)
	if target == null:
		hud.show_target("", "", 0, 1, "")
		return
	_show_creature_target(target)

func _play_defeat_shot(unit: Node3D, title: String, actor: Node3D, category := "boss") -> void:
	if session.mode != Session.Mode.SOLO or not _cinematic_preference or actor.global_position.distance_squared_to(unit.global_position) > 56.0:
		return
	var id := unit.get_instance_id()
	if _scenic_targets.get(id, -1) == -2:
		return
	_scenic_targets[id] = -2
	_show_story_cut(category, unit.global_position, title + " · vitória", unit)

func _show_creature_target(target: Dungeons.Enemy) -> void:
	if session.mode == Session.Mode.SOLO and target.species.rank in ["boss", "mini"] and _cinematic_preference:
		var actor := session.own_player()
		var id := target.get_instance_id()
		if target.global_position.distance_squared_to(actor.global_position) < 42.0:
			var old := int(_scenic_targets.get(id, -1))
			if old != target.phase:
				_scenic_targets[id] = target.phase
				var event := "transformation" if old >= 0 else "boss" if target.species.rank == "boss" else "miniboss"
				_show_story_cut(event, target.global_position, target.species.title, target)
	var text := "Núcleo protegido" if target.warded else "Fase %d" % (target.phase + 1) if target.species.rank == "boss" else ""
	if target.state == Dungeons.Enemy.State.WINDUP:
		text = String(target.pattern.get("label", "Golpe iminente"))
	hud.show_target(target.species.id, target.species.title, target.health, target.species.vitality, text)

func _update_travel_scene(actor: CharacterBody3D, region: Resource) -> void:
	if animation_demo != null or session.mode != Session.Mode.SOLO or not _cinematic_preference:
		return
	if region.id != _scenic_region:
		var event := "intro" if _scenic_region.is_empty() else "city" if region.city != null else "region"
		_scenic_region = region.id
		_show_story_cut(event, actor.global_position, region.title, actor)
	if session.archive_open and not _noted_archive:
		_noted_archive = true
		_show_story_cut("major_event", actor.global_position, "O canal volta a mover a comporta.", actor)

func _show_story_cut(event: String, at: Vector3, title: String, subject: Node3D = null) -> void:
	if not camera.is_inside_tree() or not _cinematic_preference or (hud.shade.visible and not hud.saga_panel.visible):
		return
	if DisplayServer.get_name() == "headless":
		return
	saga_cinematic.play_scene(camera, at, event, title, session.own_player(), subject)

func _update_landmarks(region: Resource, at: Vector3, epoch: float, delta: float) -> void:
	if _landmark_region != region.id:
		_landmark_region = region.id
		if is_instance_valid(_landmarks):
			_landmarks.queue_free()
		_landmarks = Landmarks.new()
		_landmarks.name = "AmbienteRegional"
		add_child(_landmarks)
		_landmarks.build(region)
	var indoors: bool = region.city != null and region.city.room_at(at) >= 0
	_landmarks.update(at, epoch, regional_weather.wind_strength, pixel_render.profile, indoors, delta)
