extends SceneTree

const Irrigation = preload("res://education/irrigation.gd")
const Bag = preload("res://items/bag.gd")

const Mission = preload("res://quests/mission_definition.gd")
const Missions = preload("res://quests/mission_catalog.gd")
const Journal = preload("res://quests/mission_journal.gd")
const Explorer = preload("res://characters/explorer.gd")
const Build = preload("res://characters/progression/character_build.gd")
const Classes = preload("res://characters/progression/class_catalog.gd")
const ClassDefinition = preload("res://characters/progression/class_definition.gd")
const Talent = preload("res://characters/progression/talent.gd")
const Specialization = preload("res://characters/progression/specialization.gd")
const Regions = preload("res://world/regions/catalog.tres")
const RegionCatalog = preload("res://world/region_catalog.gd")
const Portal = preload("res://world/region_portal.gd")
const Region = preload("res://world/region_definition.gd")
const Coast = preload("res://world/cistern.gd")
const Session = preload("res://networking/session.gd")
const Identity = preload("res://networking/session_identity.gd")
const Store = preload("res://persistence/progress_store.gd")
const Repository = preload("res://persistence/character_repository.gd")
const Progress = preload("res://persistence/session_progress.gd")
const Document = preload("res://persistence/progress_document.gd")
const Inventory = preload("res://ui/components/inventory_contents.tscn")
const Catalog = preload("res://items/item_catalog.gd")
const Item = preload("res://items/item_definition.gd")

class RetryRepository extends Repository:
	var fail := true
	var saved: Dictionary = {}

	func load_progress(slot: String) -> Dictionary:
		return saved.get(slot, {})

	func save_progress(slot: String, data: Dictionary) -> Error:
		if fail:
			return ERR_CANT_CREATE
		saved[slot] = data.duplicate(true)
		return OK

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	test_items()
	test_rpc_contract()
	test_learning()
	test_missions()
	test_classes()
	test_regions()
	test_identity()
	test_persistence()
	test_repository_injection()
	test_inventory_component()
	print("Fase 5: %d/%d verificações passaram" % [checks - failures, checks])
	quit(int(failures > 0))

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func test_items() -> void:
	var bag := Bag.new()
	check(bag.has_method("item_definition"), "catálogo consulta itens por ID estável")
	if not bag.has_method("item_definition"):
		return
	var charm: Resource = bag.call("item_definition", "tide_charm")
	check(charm.category == "equipment" and charm.rarity == "rare", "item contém categoria e raridade")
	check(bag.call("give", "mist_leaf", 8) and not bag.call("give", "mist_leaf"), "limite de pilha é respeitado")
	check(not bag.call("take", "mist_leaf", 9) and bag.call("take", "mist_leaf", 2), "remoção é atômica")
	check(not bag.call("give", "unknown") and not bag.call("give", "mist_leaf", -1), "rejeita IDs ou quantidades inválidos")
	bag.restore({"items": Vector3i(6, 1, 1), "cartography": 5, "cistern": true, "equipped_charm": true})
	check(bag.call("count", "mist_leaf") == 6 and bag.call("equipped_item", "amulet") == "tide_charm", "migra bolsa 0.5.0")
	check(bag.call("equipment_attribute", "cistern_damage") == 8, "atributos vêm do equipamento ativo")
	var restored := Bag.new()
	restored.restore(bag.encode())
	check(restored.count(Bag.HERB) == 6 and restored.charm, "bolsa compatível com IDs inteiros e estado atual")

func test_rpc_contract() -> void:
	# Godot hashes RPC configuration together with the node path.
	var lines := FileAccess.get_file_as_string("res://networking/session.gd").split("\n")
	var manifest := ""
	for index in range(lines.size() - 1):
		if lines[index].begins_with("@rpc"):
			manifest += lines[index] + "\n" + lines[index + 1] + "\n"
	check(manifest == FileAccess.get_file_as_string("res://tests/rpc_050.txt"), "assinaturas e canais RPC continuam na sessão")

func test_learning() -> void:
	var lesson := Irrigation.new()
	var record: Variant = lesson.get("learning")
	check(record != null, "irrigação registra evidências de aprendizagem")
	if record == null:
		lesson.free()
		return
	var objective := "direct_proportion"
	lesson.try_flow()
	check(record.status(objective).attempt_count == 1, "erro de calibração registra tentativa")
	check(not record.mastered(objective) and not record.status(objective).feedback.is_empty(), "erro fornece feedback sem domínio")
	lesson.adjust(0, 4)
	lesson.adjust(1, 8)
	check(lesson.try_flow() and not record.mastered(objective), "primeira calibração não satisfaz todo o objetivo")
	lesson.adjust(0, 6)
	lesson.adjust(1, 12)
	check(lesson.try_flow() and record.mastered(objective), "transfere a proporção a uma segunda vazão")
	lesson.try_flow()
	check(record.status(objective).attempt_count == 3, "objetivo finalizado não acumula tentativas")
	lesson.free()


func test_missions() -> void:
	var catalog := Missions.new()
	for index in range(500):
		var mission := Mission.new()
		mission.id = "campaign_%d" % index
		mission.category = "cooperative"
		mission.reward_xp = 7
		mission.objectives = ["Aceitar", "Cooperar", "Concluída"]
		mission.transitions = [
			{"from": 0, "to": 1, "event": "accept"},
			{"from": 1, "to": 2, "event": "complete", "min_participants": 2,
				"requires": PackedStringArray(["proof"])},
		]
		catalog.definitions.append(mission)
	var journal := Journal.new(catalog)
	var other := Journal.new(catalog)
	var last := "campaign_499"
	check(catalog.find(last) != null and journal.advance(last, "accept"), "catálogo indexa 500 missões")
	check(not journal.advance(last, "complete", ["proof"]) and not journal.advance(last, "complete", [], 2), "missão cooperativa exige presença e evidência")
	check(journal.advance(last, "complete", ["proof"], 2) and not journal.advance(last, "complete", ["proof"], 2), "transição terminal é idempotente")
	check(other.stage(last) == 0, "diários têm estados isolados")
	other.restore(journal.encode())
	check(other.stage(last) == 2 and other.stage("campaign_498") == 0 and other.completed_experience() == 7, "diário preserva estágio e recompensa de uma missão configurada")

func test_classes() -> void:
	var actor := Explorer.new()
	actor.progression.initialize(1)
	check(actor.progression.definition.id == "moss_scout", "kit inicial seleciona a classe por ID")
	actor.kit = 1
	check(actor.imprint(0) and actor.progression.definition.id == "moss_scout", "troca de equipamento preserva a classe")
	check(not actor.progression.learn("trail_step", actor.missions), "talento exige concluir a missão")
	actor.quest_stage = 3
	check(actor.progression.learn("trail_step", actor.missions) and not actor.progression.learn("trail_step", actor.missions), "talento é aprendido uma vez")
	check(actor.dash() and is_equal_approx(actor.energy, 81.0), "esquiva aplica modificador do talento")
	var catalog := Classes.new()
	var starter := Build.DEFAULT_CATALOG.starter(0).duplicate() as ClassDefinition
	starter.attributes = starter.attributes.duplicate()
	starter.attributes["max_health"] = 160.0
	starter.attributes["max_mana"] = 120.0
	starter.attributes["max_energy"] = 110.0
	var specialization := Specialization.new()
	specialization.id = "pathfinder"
	specialization.required_talent = "trail_step"
	specialization.attributes = {"speed": 0.5}
	starter.specializations = [specialization]
	var tide_talent := Talent.new()
	tide_talent.id = "tide_step"
	tide_talent.mission_id = "tide_cistern"
	tide_talent.mission_stage = 1
	starter.talents.append(tide_talent)
	catalog.definitions.append(starter)
	catalog.starter_classes = ["ash_warden"]
	var build := Build.new(catalog)
	actor.progression = build
	actor.reset_vitals()
	check(actor.health == 160 and actor.mana == 120.0 and actor.energy == 110.0, "classe selecionada inicializa os três atributos")
	check(not build.specialize("pathfinder"), "especialização respeita talento exigido")
	build.learn("trail_step", actor.missions)
	check(build.specialize("pathfinder") and is_equal_approx(build.attribute("speed"), 5.9), "especialização aplica atributos")
	var restored := Build.new(catalog)
	restored.restore(build.encode(), actor.missions, false)
	check(restored.specialization != null and restored.specialization.id == "pathfinder", "especialização restaura pelo ID")
	check(not build.learn("tide_step", actor.missions), "tesouro da Cisterna condiciona o talento")
	actor.restore_bag({"cartography": 5, "cistern": true})
	check(build.learn("tide_step", actor.missions), "missão migrada da bolsa habilita o talento")
	actor.free()

func test_regions() -> void:
	check(Regions.region_at(Vector3.ZERO).id == "awakening_valley", "localiza o Vale")
	check(Regions.region_at(Coast.ENTRY).id == "tide_cistern", "localiza a Cisterna")
	check(not Regions.can_travel("enter_cistern", Coast.PORTAL, ["archive_open"]), "portal exige a carta além da irrigação")
	check(Regions.can_travel("enter_cistern", Coast.PORTAL, ["archive_open", "valley_chart"]) and Regions.can_travel("leave_cistern", Coast.EXIT), "portais antigos continuam acessíveis")
	var catalog := RegionCatalog.new()
	catalog.fallback_id = Regions.fallback_id
	catalog.definitions.assign(Regions.definitions)
	var third := Region.new()
	third.id = "highlands"
	third.min_xz = Vector2(90, 90)
	third.max_xz = Vector2(150, 150)
	third.priority = 20
	catalog.definitions.append(third)
	var portal := Portal.new()
	portal.id = "highland_pass"
	portal.travel_code = 2
	portal.source_region = "awakening_valley"
	portal.destination_region = third.id
	portal.entrance = Vector3(8, 0, 0)
	portal.arrival = Vector3(100, 0, 120)
	portal.requirements = ["pass"]
	catalog.portals.assign(Regions.portals)
	catalog.portals.append(portal)
	check(catalog.region_at(Vector3(100, 0, 120)) == third, "nova região tem precedência sem alterar a Cisterna existente")

	check(catalog.nearby_portal(portal.entrance) == portal, "interface encontra um portal adicional")
	check(catalog.travel_destination(2, portal.entrance, ["pass"]) == portal and catalog.travel_destination(2, portal.entrance) == null, "servidor roteia novo portal sem índices especiais")

func test_identity() -> void:
	var credential := "a".repeat(64)
	var scoped := Identity.scoped_credential(credential, "alpha")
	var identity := Identity.new()
	check(scoped != credential and scoped != Identity.scoped_credential(credential, "beta"), "credencial é isolada pelo escopo do servidor")
	check(not identity.register(1, "Vigia", 0, "", true).is_empty(), "WSS exige credencial")
	check(identity.register(1, "Vigia", 0, scoped, true).is_empty(), "perfil válido estabelece a sessão")
	check(not identity.register(2, "Vigia", 0, scoped, true).is_empty(), "recusa credencial já conectada")
	identity.release(1)
	check(identity.register(2, "Vigia", 0, scoped, true).is_empty(), "libera credencial após desconectar")

func test_persistence() -> void:
	var dir := "user://fase05-%d" % Time.get_ticks_usec()
	var slot := "b".repeat(64)
	var store := Store.new(dir)
	var cfg := ConfigFile.new()
	var legacy := {"kit": 0, "quest": 3, "talent": true, "bells": false, "irrigation_stage": 1,
		"flow": Vector2i(6, 12), "repaired": true, "expansion": {"items": Vector3i(2, 1, 1), "cartography": 5, "cistern": true}}
	cfg.set_value("personagem", "progresso", legacy)
	DirAccess.make_dir_recursive_absolute(dir)
	check(cfg.save(store.path_for(slot)) == OK and store.load_progress(slot) == legacy, "lê arquivo .cfg escrito pela 0.5.0")
	var actor := Explorer.new()
	var lesson := Irrigation.new()
	var progress := Progress.new()
	progress.repository = store
	check(progress.restore(slot, actor, lesson) and actor.experience == 175 and actor.trail_step, "personagem legado conserva XP, talento e passagem")
	check(actor.missions.stage("valley_cartography") == 5 and actor.missions.stage("tide_cistern") == 1, "progresso legado da expedição migra para o diário")
	check(lesson.learning.mastered("direct_proportion") and lesson.learning.status("direct_proportion").attempt_count == 0, "migração registra evidência histórica sem inventar tentativas")
	var retry := RetryRepository.new()
	progress.repository = retry
	actor.experience += 7
	progress.mark(1)
	progress.capture(1, slot, actor, lesson)
	check(progress.flush() == ERR_CANT_CREATE, "falha do repositório é reportada")
	var reconnect := Explorer.new()
	check(progress.restore(slot, reconnect, lesson) and reconnect.experience == 182, "reconexão lê gravação pendente após falha")
	retry.fail = false
	check(progress.flush() == OK and retry.saved.has(slot), "repetição grava pendência após reconexão")
	var upgraded: Dictionary = retry.saved[slot]
	var portable := Document.encode(upgraded)
	check(Document.decode(JSON.parse_string(JSON.stringify(portable))) == upgraded, "payload PostgreSQL reproduz os tipos após round-trip JSON")
	check(store.save_progress(slot, upgraded) == OK and store.load_progress(slot) == upgraded, "arquivo novo conserva todos os dados")
	cfg.set_value("personagem", "versao", 999)
	cfg.save(store.path_for(slot))
	check(store.load_progress(slot).is_empty() and store.save_progress(slot, upgraded) == ERR_FILE_UNRECOGNIZED, "versão desconhecida é preservada")
	DirAccess.remove_absolute(store.path_for(slot))
	DirAccess.remove_absolute(dir)
	actor.free()
	reconnect.free()
	lesson.free()

func test_inventory_component() -> void:
	var catalog := Catalog.new()
	catalog.definitions.assign(Bag.DEFAULT_CATALOG.definitions)
	var ring := Item.new()
	ring.id = "test_ring"
	ring.title = "Anel de teste"
	ring.category = "equipment"
	ring.equipment_slot = "ring"
	ring.attributes = {"stamina": 3}
	catalog.definitions.append(ring)
	var bag := Bag.new(catalog)
	check(bag.give(ring.id) and bag.equip(ring.id) and bag.equipment_attribute("stamina") == 3, "equipamento adicional funciona sem ID inteiro")
	var view := Inventory.instantiate()
	root.add_child(view)
	view.show_inventory(bag, false)
	check(view.grid.get_child_count() == 1 and view.grid.get_child(0).tooltip_text == ring.title,
		"cena reutilizável apresenta item novo")
	check(bag.take(ring.id) and bag.equipped_item("ring").is_empty(), "remover último item libera o slot")
	view.show_inventory(bag, false)
	check(view.grid.get_child_count() == 0 and "Nenhum item" in view.details.text, "grade remove itens adicionais esgotados")
	view.free()


func test_repository_injection() -> void:
	var session := Session.new()
	var repository := RetryRepository.new()
	repository.fail = false
	session.progress.repository = repository
	session.profile = {"alias": "Vigia", "kit": 0, "credential": "c".repeat(64)}
	var lesson := Irrigation.new()
	root.add_child(lesson)
	session.solo_lesson = lesson
	root.add_child(session)
	check(session.start(Session.Mode.SOLO, Session.DEFAULT_PORT, false) == OK, "sessão aceita repositório alternativo")
	var actor := session.own_player()
	lesson.try_flow()
	session.mark_progress(actor)
	session.flush_progress()
	var slot := Identity.slot_key(session.profile.credential)
	check(repository.saved.has(slot) and repository.saved[slot].learning.direct_proportion.attempt_count == 1, "sessão persiste tentativa malsucedida pelo contrato")
	session.mode = Session.Mode.CLIENT
	session.connected = true
	session.apply_bag({"vitals": Vector3(160, 120, 110)})
	check(actor.max_health() == 160 and actor.max_mana() == 120.0 and actor.max_energy() == 110.0, "réplica usa atributos enviados pelo servidor")
	session.free()
	lesson.free()
