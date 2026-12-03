extends SceneTree

const HUD = preload("res://ui/hud.gd")
const Wardrobe = preload("res://ui/components/appearance_panel.gd")

class PreviewActor extends CharacterBody3D:
	var visuals: Node3D
	var mounted: bool = false
	var visual_class: String = "explorer"

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var hud := HUD.new()
	root.add_child(hud)
	var panel := hud.appearance_panel
	var actor := PreviewActor.new()
	root.add_child(actor)
	actor.visuals = Node3D.new()
	actor.add_child(actor.visuals)
	var model := MeshInstance3D.new()
	model.mesh = BoxMesh.new()
	actor.visuals.add_child(model)
	var untouched := MeshInstance3D.new()
	untouched.mesh = BoxMesh.new()
	actor.add_child(untouched)
	var previous_layers := model.layers
	var requested: Array[Vector2i] = []
	hud.appearance_requested.connect(func(slot: int, value: int) -> void:
		requested.append(Vector2i(slot, value)))

	check(not hud.shade.visible and not panel.visible, "guarda-roupa inicia fechado")
	hud.toggle_appearance()
	check(hud.shade.visible and panel.visible and panel.is_visible_in_tree(), "atalho abre a edição")
	check(panel.choice_buttons.size() == 11, "as onze categorias estão acessíveis")
	check(panel.choice_buttons.all(func(row: Array) -> bool: return row.size() == 3), "cada categoria exibe três variantes")
	var selected: Button = panel.choice_buttons[6][2]
	check(selected.disabled, "sessão sem suporte exibe campos indisponíveis")
	selected.pressed.emit()
	check(requested.is_empty(), "estado indisponível não despacha comandos")

	hud.set_appearance(PackedInt32Array(), true)
	var initial: Button = panel.choice_buttons[0][0]
	check(not initial.disabled and not initial.button_pressed, "perfil sem personalização aceita a primeira escolha")
	initial.pressed.emit()
	check(requested == [Vector2i(0, 0)], "o estilo padrão também pode ser a primeira escolha")
	requested.clear()

	var values := PackedInt32Array()
	values.resize(11)
	hud.set_appearance(values, true)
	check(not selected.disabled and panel.choice_buttons[6][0].button_pressed, "estado autoritativo inicial aparece")
	selected.pressed.emit()
	check(requested == [Vector2i(6, 2)], "controle envia categoria e valor exatos")
	check(not selected.button_pressed and panel.choice_buttons[6][0].button_pressed, "destaque aguarda confirmação da sessão")
	values[6] = 2
	hud.set_appearance(values, true)
	check(selected.button_pressed and not panel.choice_buttons[6][0].button_pressed, "confirmação troca o destaque")
	selected.pressed.emit()
	check(requested.size() == 1, "selecionar o valor ativo não reenvia comando")

	panel.show_actor(actor, 1.0 / 60.0)
	check(panel._preview.world_3d == actor.get_world_3d(), "retrato usa a cena 3D do ator")
	check(panel.choice_buttons[1][0].text == "Cachos presos", "cabelo usa os nomes da classe do ator")
	check((model.layers & Wardrobe.PREVIEW_LAYER) != 0 and untouched.layers == previous_layers,
		"apenas as malhas do avatar aparecem no retrato")
	var replacement := MeshInstance3D.new()
	replacement.mesh = BoxMesh.new()
	actor.visuals.add_child(replacement)
	panel.show_actor(actor, 1.0 / 60.0)
	check((replacement.layers & Wardrobe.PREVIEW_LAYER) != 0, "equipamento novo entra imediatamente no retrato")

	hud.toggle_combat_book()
	check(not panel.visible and hud.combat_book.visible, "sobreposição de combate fecha a aparência")
	check(panel._preview.render_target_update_mode == SubViewport.UPDATE_DISABLED, "fechar libera o custo da câmera")
	check(model.layers == previous_layers and replacement.layers == previous_layers, "fechar restaura máscaras das malhas")
	hud.close_overlay()
	check(not hud.shade.visible and hud.prompt.visible, "fechar restaura o HUD normal")
	print("Aparência Etapa 03: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("Falha na interface de aparência: ", label)
