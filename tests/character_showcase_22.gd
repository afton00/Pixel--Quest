extends SceneTree

const Showcase = preload("res://tools/character_showcase/showcase.tscn")
const Shapes = preload("res://world/cities/mesh_builder.gd")
const Species = preload("res://combat/creatures/catalog.tres")
const Residents = preload("res://characters/npcs/residents.tres")

var failures := 0
var checks := 0
var output := ""

func _initialize() -> void:
	run.call_deferred()

func check(passed: bool, description: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		printerr("FAIL: " + description)

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_empty() and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK):
		printerr("As capturas exigem uma janela e um diretório gravável.")
		quit(2)
		return
	var gallery := Showcase.instantiate()
	root.add_child(gallery)
	gallery.pause.button_pressed = true
	gallery.effects.button_pressed = false
	check(gallery.showcase_mode and gallery.stage.camera.current, "cena abre no modo galeria")
	var shape := Shapes.beveled_mesh()
	check(shape == Shapes.beveled_mesh() and shape.get_aabb().size.is_equal_approx(Vector3.ONE),
		"chanfro usa malha unitária compartilhada")
	var vertices: PackedVector3Array = shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(not vertices.has(Vector3.ONE * .5), "canto da caixa removido pelo chanfro")
	var hero: Node3D = gallery.specimen.hero
	var shoulder: Node3D = hero.skeleton.visual_slots.shoulder_right
	check(shoulder.get_node("TrajeDaClasse").get_child_count() > 1, "ombreira em camadas fixa ao encaixe original")
	var grip: Node3D = hero.skeleton.visual_slots.right_hand.get_node("HeroPiece")
	gallery.equipment.button_pressed = false
	check(not grip.visible, "visibilidade da arma responde ao inspetor")
	gallery.equipment.button_pressed = true
	check(grip.visible and not gallery.finish_note.text.is_empty(), "arma e material inspecionáveis")
	var previous := Vector3.ZERO
	for index in gallery.view_menu.item_count:
		gallery.view_menu.select(index)
		gallery.view_menu.item_selected.emit(index)
		var position: Vector3 = gallery.stage.camera.position
		check(position.is_finite() and position.distance_to(previous) > .2, "vista distinta %d" % index)
		previous = position
	gallery.skeleton_visible.button_pressed = true
	check(gallery.outline.visible and gallery.outline.mesh.get_surface_count() == 1, "ossos visíveis em pausa")
	gallery.skeleton_visible.button_pressed = false
	gallery.view_menu.select(0)
	gallery.view_menu.item_selected.emit(0)
	await capture("01-guardiao", gallery)
	for id in ["explorer", "arcanist"]:
		var index: int = gallery.names.values().find(id)
		check(index >= 0, "classe inicial presente: " + id)
		if index >= 0:
			gallery.subject_menu.select(index)
			gallery.subject_menu.item_selected.emit(index)
			var actor: Node3D = gallery.specimen.hero
			check(not actor.weapon_socket.visible and not actor.shield_socket.visible,
				"inspeção conserva armas legadas ocultas: " + id)
			var expected_hand: String = "left_hand" if id == "explorer" else "right_hand"
			check(actor.skeleton.visual_slots[expected_hand].has_node("HeroPiece"),
				"arma de classe no encaixe esperado: " + id)
			if id == "explorer" and not output.is_empty():
				for clip in gallery.clip_menu.item_count:
					if gallery.clip_menu.get_item_metadata(clip) == "arco":
						gallery.clip_menu.select(clip)
						gallery.clip_menu.item_selected.emit(clip)
						break
				gallery.view_menu.select(1)
				gallery.view_menu.item_selected.emit(1)
			await capture("01-" + id, gallery)
			gallery.view_menu.select(0)
			gallery.view_menu.item_selected.emit(0)

	gallery.category.select(1)
	gallery.category.item_selected.emit(1)
	for id in ["iara", "miro", "ayla"]:
		var citizen := Residents.campaign_member(id)
		var index: int = gallery.names.values().find(id)
		check(not citizen.is_empty() and index >= 0, "NPC narrativo disponível: " + id)
		if index >= 0:
			gallery.subject_menu.select(index)
			gallery.subject_menu.item_selected.emit(index)
			check(gallery.specimen.resident.head != null and gallery.finishes.item_count > 0, "rig e material: " + id)
			if id == "iara":
				await capture("02-iara", gallery)

	gallery.category.select(2)
	gallery.category.item_selected.emit(2)
	var fox_index: int = gallery.names.values().find("fox")
	check(fox_index >= 0, "raposa presente no catálogo ambiente")
	if fox_index >= 0:
		gallery.subject_menu.select(fox_index)
		gallery.subject_menu.item_selected.emit(fox_index)
		await capture("02-raposa", gallery)

	var creature_count := 0
	for category in range(3, 6):
		gallery.category.select(category)
		gallery.category.item_selected.emit(category)
		for index in gallery.subject_menu.item_count:
			gallery.subject_menu.select(index)
			gallery.subject_menu.item_selected.emit(index)
			var rig: Node3D = gallery.specimen.creature
			if rig == null:
				check(gallery.specimen.warden != null and gallery.finishes.item_count > 0, "Cisterna representada na galeria")
				await capture("03-guardiao-das-mares", gallery)
				continue
			creature_count += 1
			check(rig.skeleton.get_bone_count() > 0 and rig.animation.get_animation_list().size() == 20,
				"catálogo preserva rig e clipes de " + rig.model.id)
			check(gallery.finishes.item_count > 0, "materiais presentes em " + rig.model.id)
			if rig.model.rank == "boss":
				await capture("04-" + rig.model.id, gallery)
	check(creature_count == 112 and creature_count == Species.definitions.size(), "112 criaturas do catálogo visitáveis")
	print("Prompt 22 · %d/%d verificações" % [checks - failures, checks])
	quit(1 if failures else 0)

func capture(id: String, gallery: Node3D) -> void:
	if output.is_empty():
		return
	gallery._advance(.34)
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output.path_join(id + ".png"))
	check(result == OK, "captura " + id)
