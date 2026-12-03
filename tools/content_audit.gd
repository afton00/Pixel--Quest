extends RefCounted

const Items = preload("res://items/catalog.tres")
const Bag = preload("res://items/bag.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Missions = preload("res://quests/catalog.tres")
const Regions = preload("res://world/regions/catalog.tres")
const RegionCatalog = preload("res://world/region_catalog.gd")
const ClassCatalog = preload("res://characters/progression/class_catalog.gd")
const MissionCatalog = preload("res://quests/mission_catalog.gd")

func check_project() -> PackedStringArray:
	var issues := check_regions(Regions)
	issues.append_array(check_classes(Classes, Missions))
	issues.append_array(check_missions(Missions))
	var item_ids := _unique_ids(Items.definitions, "item", issues)
	for item in Items.definitions:
		if item == null:
			continue
		if item.title.is_empty() or item.category.is_empty() or item.rarity.is_empty() or item.stack_limit < 1 or item.stack_limit > 99999:
			issues.append("Item %s tem metadados ou limite de pilha inválidos." % item.id)
		if item.category == "equipment" and item.equipment_slot.is_empty():
			issues.append("Equipamento %s precisa de um slot." % item.id)
	for legacy_id in Bag.LEGACY_IDS:
		if not item_ids.has(legacy_id):
			issues.append("Item legado ausente: %s." % legacy_id)
	return issues

func check_classes(catalog: ClassCatalog, missions: MissionCatalog) -> PackedStringArray:
	var issues := PackedStringArray()
	var class_ids := _unique_ids(catalog.definitions, "classe", issues)
	if catalog.starter_classes.is_empty():
		issues.append("O catálogo precisa de ao menos uma classe inicial.")
	for id in catalog.starter_classes:
		if not class_ids.has(id):
			issues.append("Classe inicial %s ausente do catálogo." % id)
	var selectable_ids: Dictionary[String, bool] = {}
	for id in catalog.selectable_classes:
		if selectable_ids.has(id) or not class_ids.has(id):
			issues.append("Classe selecionável ausente ou repetida: %s." % id)
		selectable_ids[id] = true
	if catalog.selectable_classes.size() > 20:
		issues.append("O intervalo de seleção de classe comporta até 20 entradas.")
	for definition in catalog.definitions:
		if definition == null:
			continue
		if definition.title.is_empty():
			issues.append("Classe %s sem título." % definition.id)
		_check_abilities(definition.abilities, definition.id, issues)
		_check_abilities(definition.active_abilities, definition.id, issues)
		if not definition.active_abilities.is_empty() and definition.active_abilities.size() != 6:
			issues.append("Classe %s precisa de seis habilidades para a barra atual." % definition.id)
		_check_talents(definition.talents, missions, definition.id, issues)
		_unique_ids(definition.specializations, "especialização de " + definition.id, issues)
		for specialization in definition.specializations:
			if specialization == null:
				continue
			var available := false
			for talent in definition.talents:
				if talent != null and talent.id == specialization.required_talent:
					available = true
					break
			if not specialization.required_talent.is_empty() and not available:
				issues.append("Especialização %s exige um talento ausente da classe base." % specialization.id)
			_check_abilities(specialization.abilities, specialization.id, issues)
			_check_talents(specialization.talents, missions, specialization.id, issues)
	return issues

func check_missions(catalog: MissionCatalog) -> PackedStringArray:
	var issues := PackedStringArray()
	_unique_ids(catalog.definitions, "missão", issues)
	for mission in catalog.definitions:
		if mission == null:
			continue
		if not mission.valid() or mission.title.is_empty():
			issues.append("Missão %s tem título ou transição inválida." % mission.id)
			continue
		var reachable: Dictionary[int, bool] = {0: true}
		for stage in range(mission.objectives.size()):
			if reachable.has(stage):
				for rule in mission.transitions:
					if rule.from == stage:
						reachable[rule.to] = true
		if not reachable.has(mission.objectives.size() - 1):
			issues.append("Missão %s tem conclusão inalcançável." % mission.id)
	return issues

func check_regions(catalog: RegionCatalog) -> PackedStringArray:
	var issues := PackedStringArray()
	var ids := _unique_ids(catalog.definitions, "região", issues)
	_unique_ids(catalog.portals, "portal", issues)
	var node_names: Dictionary[String, bool] = {}
	if not ids.has(catalog.fallback_id):
		issues.append("Região inicial %s ausente do catálogo." % catalog.fallback_id)
	for region in catalog.definitions:
		if region == null:
			continue
		if region.title.is_empty() or region.node_name.is_empty() or node_names.has(region.node_name):
			issues.append("Região %s tem título ou nome de nó inválido." % region.id)
		node_names[region.node_name] = true
		if not region.spawn.is_finite() or not region.contains(region.spawn) or not (region.min_xz.x < region.max_xz.x and region.min_xz.y < region.max_xz.y):
			issues.append("Região %s tem limites ou entrada inválidos." % region.id)
		if region.scene == null and not ResourceLoader.exists(region.geometry_path, "Script"):
			issues.append("Geometria ausente para %s." % region.id)
	var codes: Dictionary[int, bool] = {}
	for portal in catalog.portals:
		if portal == null:
			continue
		if portal.travel_code < 0 or portal.travel_code > 65535 or codes.has(portal.travel_code):
			issues.append("Código repetido ou inválido no portal %s." % portal.id)
		codes[portal.travel_code] = true
		if not ids.has(portal.source_region) or not ids.has(portal.destination_region):
			issues.append("Portal %s aponta para uma região ausente." % portal.id)
		if not portal.entrance.is_finite() or not portal.arrival.is_finite() or not is_finite(portal.radius) or portal.radius <= 0.0:
			issues.append("Portal %s tem posição ou alcance inválido." % portal.id)
	if issues.is_empty():
		for portal in catalog.portals:
			if catalog.region_at(portal.entrance).id != portal.source_region or catalog.region_at(portal.arrival).id != portal.destination_region:
				issues.append("Posições do portal %s estão fora das regiões declaradas." % portal.id)
	return issues

func _unique_ids(definitions: Array, kind: String, issues: PackedStringArray) -> Dictionary[String, bool]:
	var seen: Dictionary[String, bool] = {}
	for definition: Resource in definitions:
		if definition == null or definition.id.strip_edges().is_empty() or seen.has(definition.id):
			issues.append("Definição de %s ausente ou com ID vazio/duplicado." % kind)
			continue
		seen[definition.id] = true
	return seen

func _check_abilities(definitions: Array, owner: String, issues: PackedStringArray) -> void:
	_unique_ids(definitions, "habilidade de " + owner, issues)
	for ability: Resource in definitions:
		if ability == null:
			continue
		if not is_finite(ability.cost) or not is_finite(ability.cooldown) or not is_finite(ability.reach) or minf(ability.cost, minf(ability.cooldown, ability.reach)) < 0.0 or ability.damage < 0 or ability.healing < 0:
			issues.append("Habilidade %s de %s tem custo, recarga, alcance ou dano inválido." % [ability.id, owner])

func _check_talents(definitions: Array, missions: MissionCatalog, owner: String, issues: PackedStringArray) -> void:
	_unique_ids(definitions, "talento de " + owner, issues)
	for talent: Resource in definitions:
		if talent == null or (talent.mission_id.is_empty() and talent.mission_stage == 0):
			continue
		var mission := missions.find(talent.mission_id)
		if mission == null or talent.mission_stage < 0 or talent.mission_stage >= mission.objectives.size():
			issues.append("Talento %s de %s exige estágio de missão inválido." % [talent.id, owner])
