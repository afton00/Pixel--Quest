extends SceneTree

const RegionalSurvey = preload("res://education/field/regional_survey.gd")
const Entry = preload("res://client/entry.tscn")
const Appearance = preload("res://characters/appearance.gd")
const Progress = preload("res://persistence/progress_store.gd")
const Profiles = preload("res://characters/profiles.gd")
const Preferences = preload("res://ui/settings/preferences.gd")
const Recovery = preload("res://persistence/recovery.gd")
const Coast = preload("res://world/cistern.gd")
const Forest = preload("res://world/exploration.gd")
const Expedition = preload("res://quests/expedition.gd")

var checks := 0
var failures := 0
var output := ""
var graphical := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func settle(amount: int = 4) -> void:
	for index in amount:
		await process_frame

func capture(name: String) -> void:
	if graphical and not output.is_empty():
		await RenderingServer.frame_post_draw
		var file := output.path_join(name + ".png")
		check(root.get_texture().get_image().save_png(file) == OK, "captura " + name)

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	graphical = DisplayServer.get_name() != "headless"
	if not output.is_empty() and (not graphical or DirAccess.make_dir_recursive_absolute(output) != OK):
		printerr("Capturas precisam de uma janela e de um diretório gravável.")
		quit(2)
		return
	var id := Crypto.new().generate_random_bytes(6).hex_encode()
	var prefix := "user://interface_04_" + id
	var menu := Entry.instantiate()
	menu.profile_path = prefix + ".cfg"
	root.add_child(menu)
	current_scene = menu
	await settle()
	check(menu.pages.home.visible and menu.stage.hero != null, "entrada inicial e modelo 3D")
	check(menu.home_art.visible and not menu.stage.visible and menu.play_button.text == "Criar personagem",
		"entrada sem personagem prioriza a criação e pausa a prévia 3D")
	await capture("01-menu")
	menu.play_button.pressed.emit()
	check(menu.pages.creation.visible and menu.stage.visible and not menu.home_art.visible,
		"ação inicial abre a seleção de classe com prévia")
	check(root.gui_get_focus_owner() == menu.editor.class_buttons[menu.editor.selected],
		"seleção de classe recebe o foco inicial")
	for page in ["access", "account", "news", "credits", "settings", "servers"]:
		menu.show_page(page)
		check(menu.pages[page].visible, "rota " + page)
	check(menu.valid_address("wss://localhost:17450") and not menu.valid_address("ws://localhost:17450"), "entrada privada valida o endereço")
	await settle()
	await capture("02-servidores")
	menu.show_page("creation")
	menu.editor.select_class("guardian")
	if graphical:
		await settle()
		await capture("03a-guardiao")
	menu.editor.select_class("arcanist")
	if graphical:
		await settle()
		await capture("03b-arcanista")
	menu.editor.select_class("explorer")
	var active_classes: Array = menu.editor.class_buttons.values().filter(func(button: Button) -> bool: return button.button_pressed)
	check(active_classes.size() == 1 and menu.editor.class_buttons.explorer.button_pressed,
		"a troca de classe destaca somente a escolha atual")
	check(menu.stage.hero.visual_class == "explorer", "três classes carregam modelos")
	menu.editor.demo_requested.emit()
	check(menu.stage.hero.actions.current_animation == &"arco", "a classe demonstra uma pose real")
	await settle()
	if graphical:
		var controls: ScrollContainer = menu.pages.creation.get_parent().get_parent()
		check(controls.get_global_rect().encloses(menu.editor.advance.get_global_rect()),
			"ação de personalização aparece sem rolagem")
	await capture("03-classes")
	menu.editor.set_step(true)
	var back := InputEventAction.new()
	back.action = &"ui_cancel"
	back.pressed = true
	root.push_input(back)
	check(menu.pages.creation.visible and menu.editor.details_page.visible,
		"Esc volta da personalização à seleção de classe")
	menu.editor.set_step(true)
	menu.editor.change_option(2, 3)
	check(menu.stage.hero.appearance[3] == 2, "cor dos olhos muda na prévia 3D")
	await settle()
	await capture("04-personalizacao")
	var choices := menu.editor.choices.duplicate() as PackedInt32Array
	menu.create_character("Bruma de Cedro", menu.editor.selected, choices)
	check(menu.pages.roster.visible and menu.store.entries.size() == 1, "criação chega à lista")
	var profile: Dictionary = menu.store.entries[0]
	var roster := Profiles.new()
	check(roster.load_profiles(menu.profile_path) == OK and roster.entries[0].appearance == choices, "perfil relê aparência")
	var archive := prefix + ".nexoria"
	var code := Recovery.export_profile(archive, profile, {})
	check(not code.is_empty() and Recovery.open_profile(archive, code).profile.class_id == "explorer", "cópia criptografada conserva a origem")
	menu.confirm_deletion()
	check(menu.delete_prompt.visible and menu.store.entries.size() == 1, "remoção precisa de confirmação")
	menu.delete_prompt.hide()
	await settle()
	if graphical:
		for resolution in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080),
				Vector2i(1920, 800), Vector2i(960, 540), Vector2i(844, 390)]:
			root.size = resolution
			await settle()
			check(root.get_visible_rect().encloses(menu.view_tools.get_global_rect()),
				"ações da prévia cabem em %s" % resolution)
		root.size = Vector2i(1280, 720)
		await settle()
	await capture("05-personagens")
	menu.show_page("home")
	check(menu.play_button.text == "Continuar aventura", "entrada usa ação de continuidade após criar perfil")
	menu.play_button.pressed.emit()
	await scene_changed
	var game := current_scene
	for index in 12:
		await physics_frame
	var actor = game.session.own_player()
	check(actor.alias == profile.alias and actor.visual_class == "explorer" and actor.appearance == choices, "mundo abre com origem local")
	check(game.hud.combat_book.actions.size() == 6 and game.hud.map_view.ink != null, "HUD tem seis habilidades e minimapa")
	game.hud.combat_book.actions[0].pressed.emit()
	for index in 12:
		await physics_frame
	check(game.session.advanced_view(1).abilities[0].remaining > 0.0 and game.hud.combat_book.actions[0].disabled, "habilidade consome recarga real")
	await capture("06-hud")
	check(game.hud.quick_bar.get_child_count() == 4, "rodapé concentra quatro ações de navegação")
	if game.saga_cinematic.active():
		root.push_input(back)
		check(not game.saga_cinematic.active(), "Esc encerra apresentação ativa antes do menu")
	root.push_input(back)
	var field_popup: PopupMenu = game.hud.field_menu.get_popup()
	check(field_popup.visible, "Esc abre menu de campo")
	await settle()
	if graphical:
		check(field_popup.size.y >= floori(field_popup.get_contents_minimum_size().y),
			"menu de campo abre acima dos atalhos sem recortar as opções")
	await capture("06b-menu-de-campo")
	for index in field_popup.item_count:
		if field_popup.get_item_metadata(index) == &"knowledge":
			field_popup.index_pressed.emit(index)
			break
	field_popup.hide()
	check(game.hud.knowledge_panel.visible, "menu de campo abre a Biblioteca real")
	game.hud.close_overlay()
	actor.bag.give("mist_leaf", 3)
	actor.bag.give("tide_charm")
	game.toggle_overlay(&"bag")
	await settle()
	game.hud.bag_contents.search.text = "folha"
	game.hud.bag_contents.rebuild()
	check(game.hud.bag_contents.grid.get_child_count() == 1, "bolsa filtra os itens reais")
	await capture("07-bolsa")
	game.hud.close_overlay()
	game.toggle_overlay(&"gear")
	await settle()
	game.hud.equipment_view.charm.pressed.emit()
	await physics_frame
	await physics_frame
	check(actor.bag.charm and game.hud.equipment_view.preview.hero._show_tide_charm, "equipar atualiza o modelo 3D")
	await capture("08-equipamento")
	game.hud.close_overlay()
	game.toggle_overlay(&"talent")
	await settle()
	check(game.hud.combat_book.body.find_child("TalentDetails0", true, false) != null, "abre as trilhas da classe")
	await capture("09-talentos")
	game.hud.close_overlay()
	actor.position = game.world.GUIDE + Vector3(0, 0, .7)
	check(game.talk_to_guide() and game.hud.dialogue_panel.visible, "diálogo real de Iara")
	await settle()
	await capture("10-dialogo")
	game.hud.dialogue_action.pressed.emit()
	game.toggle_overlay(&"journal")
	check(game.hud.mission_book.stages.get("archive_water") == 1 or game.quest_stage == 1, "diário acompanha a missão real")
	await settle()
	await capture("11-diario")
	game.hud.close_overlay()
	game.toggle_overlay(&"atlas")
	await settle()
	game.hud.atlas.select(2)
	check(game.hud.atlas.chart.region == "forest" and game.hud.atlas.chart.visible, "Atlas navega para Floresta")
	game.hud.atlas.select(4 + RegionalSurvey.IDS.size())
	check(game.hud.atlas.art.visible and "planejada" in game.hud.atlas.details.text, "regiões futuras são identificadas")
	game.hud.atlas.select(0)
	await capture("12-mapa")
	game.hud.close_overlay()
	game.irrigation.adjust(0, 4)
	game.irrigation.adjust(1, 8)
	game.irrigation.try_flow()
	game.toggle_overlay(&"knowledge")
	check("1/2 evidências" in game.hud.library.notes.text, "Biblioteca recebe evidência real da irrigação")
	await settle()
	await capture("13-biblioteca")
	game.hud.close_overlay()
	actor.position = game.world.SENTINEL + Vector3(2.3, 0, 0)
	game.session.record_encounters(actor)
	check(actor.exploration.has("bestiary_sentinel"), "autoridade registra criatura encontrada")
	await settle(12)
	game.toggle_overlay(&"bestiary")
	await settle()
	await capture("14-bestiario")
	game.hud.close_overlay()
	actor.position = Appearance.WORKBENCH + Vector3(.8, 0, .1)
	game.toggle_overlay(&"professions")
	for index in 4:
		await physics_frame
	check(not game.hud.craft_button.disabled, "oficina exige distância e matéria-prima")
	game.hud.craft_button.pressed.emit()
	check(actor.bag.count(Appearance.DYE) == 1 and actor.bag.count("mist_leaf") == 2, "oficina usa o comando validado")
	game.hud.close_overlay()
	game.toggle_overlay(&"visual")
	await settle()
	await capture("15-configuracoes")
	game.session.mark_progress(actor)
	game.session.flush_progress()
	var disk := Progress.new(Progress.LOCAL_DIRECTORY)
	var key: String = profile.credential.sha256_text()
	var progress := disk.load_progress(key)
	check(progress.get("appearance") == choices and progress.exploration.has("bestiary_sentinel"), "salvamento mantém progressão da UI")
	var scaled := Preferences.load_values()
	scaled.hud_scale = 95
	scaled.hud_opacity = 80
	game.hud.apply_preferences(scaled)
	check(is_equal_approx(game.hud.quick_bar.get_parent().scale.x, .95), "configuração redimensiona a HUD")
	game.hud.apply_preferences(Preferences.load_values())
	if graphical:
		game.hud.close_overlay()
		for resolution in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080),
				Vector2i(1920, 800), Vector2i(960, 540), Vector2i(844, 390)]:
			root.size = resolution
			await settle()
			check(root.get_visible_rect().encloses(game.hud.quick_bar.get_global_rect()),
				"atalhos da HUD cabem em %s" % resolution)
			var map_box: PanelContainer = game.hud.map_view.get_parent().get_parent()
			var objective_box: PanelContainer = game.hud.objective.get_parent().get_parent()
			check(not map_box.get_global_rect().intersects(objective_box.get_global_rect()),
				"minimapa e diário se ajustam sem sobreposição em %s" % resolution)
		root.size = Vector2i(1280, 720)
		for tier in [0, 1, 2]:
			check(game.pixel_render.apply_profile(tier, false), "aplica perfil no Vale")
			await settle()
			await capture("18-vale-perfil-%d" % tier)
		actor.position = Coast.ENTRY + Vector3(0, 0, -8.3)
		game.session.expedition.phase = Expedition.Phase.WARDEN
		game.session.expedition.boss.synchronize(true, 66, 2)
		game.camera.focus(actor.position, 1.0)
		await settle()
		if is_instance_valid(game.saga_cinematic._caption_layer):
			var caption: Control = game.saga_cinematic._caption_layer.get_child(0)
			check(not game.hud.boss_panel.get_global_rect().intersects(caption.get_global_rect()),
				"legenda de chegada respeita o espaço do chefe")
		await capture("16-cisterna")
		for tier in [0, 1, 2]:
			check(game.pixel_render.apply_profile(tier, false), "aplica perfil na Cisterna")
			await settle()
			await capture("19-cisterna-perfil-%d" % tier)
		game.pixel_render.apply_profile(1, false)
		actor.position = Forest.FOREST_STONE + Vector3(0, .04, 3.0)
		game.camera.focus(actor.position, 1.0)
		await settle(8)
		await capture("17-floresta")
	game.toggle_overlay(&"menu")
	await scene_changed
	check(current_scene.get_script().resource_path == "res://client/entry.gd", "transição retorna ao menu")
	for temporary in [prefix + ".cfg", archive, disk.path_for(key)]:
		DirAccess.remove_absolute(temporary)
	print("Interfaces 04: %d/%d verificações" % [checks - failures, checks])
	await settle()
	quit(0 if failures == 0 else 1)
