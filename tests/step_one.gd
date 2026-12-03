extends SceneTree

const Identity = preload("res://networking/session_identity.gd")
const Store = preload("res://persistence/progress_store.gd")
const Region = preload("res://world/region_definition.gd")
const RegionCatalog = preload("res://world/region_catalog.gd")
const Portal = preload("res://world/region_portal.gd")
const Lesson = preload("res://education/irrigation.gd")
const Session = preload("res://networking/session.gd")
const Expedition = preload("res://quests/expedition.gd")
const Roster = preload("res://networking/player_roster.gd")
const ImportDocument = preload("res://persistence/progress_document.gd")
const Main = preload("res://client/main.tscn")

const SLOT := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const RUNTIME := "res://world/region_runtime.gd"
const MIGRATION := "res://tools/export_progress.gd"
const AUDIT := "res://tools/content_audit.gd"

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	test_admission()
	test_store()
	test_migration()
	test_regions()
	test_session_travel()
	test_snapshot()
	test_catalogs()
	test_learning_independence()
	print("Etapa 01: %d/%d verificações passaram" % [checks - failures, checks])
	quit(int(failures != 0))

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func test_admission() -> void:
	var identity := Identity.new()
	check(identity.has_method("begin_admission"), "servidor reserva vaga de conexão sem criar personagem")
	if not identity.has_method("begin_admission"):
		return
	var token: int = identity.call("begin_admission", 2, 1)
	check(token > 0 and not identity.registered.has(2), "conexão pendente não é registrada")
	check(identity.call("begin_admission", 3, 1) == 0, "pendente conta no limite")
	check(not identity.call("complete_admission", 3, "Vigia", 0, SLOT, true).is_empty(), "perfil sem conexão pendente é recusado")
	check(not identity.call("complete_admission", 2, "Vigia", 0, "", true).is_empty(), "perfil inválido não recebe autoridade")
	check(not identity.call("is_pending", 2), "perfil recusado não pode repetir a admissão")
	check(identity.call("begin_admission", 3, 1) == 0, "conexão recusada ocupa vaga até sair")
	identity.release(2)
	var renewed: int = identity.call("begin_admission", 2, 1)
	check(renewed > token and not identity.call("is_pending", 2, token), "temporizador antigo não atinge nova conexão")
	check(identity.call("complete_admission", 2, "Vigia", 0, SLOT, true).is_empty(), "credencial válida autoriza entrada")
	check(not identity.call("is_pending", 2) and identity.registered.has(2), "identidade passa de pendente para ativa")

func state() -> Dictionary:
	return {"kit": 0, "quest": 0, "irrigation_stage": 0, "flow": Vector2i.ZERO,
		"repaired": false, "talent": false, "bells": false}

func test_store() -> void:
	var folder := "user://etapa01-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(folder)
	var store := Store.new(folder)
	var cfg := ConfigFile.new()
	cfg.set_value("personagem", "progresso", {"kit": 0})
	cfg.save(store.path_for(SLOT))
	var original := FileAccess.get_file_as_string(store.path_for(SLOT))
	check(store.save_progress(SLOT, state()) == ERR_FILE_CORRUPT, "arquivo legível com dados inválidos é preservado")
	check(FileAccess.get_file_as_string(store.path_for(SLOT)) == original, "falha de escrita conserva os bytes do arquivo")
	DirAccess.remove_absolute(store.path_for(SLOT))
	cfg.set_value("personagem", "versao", ImportDocument.VERSION)
	var malformed := state()
	malformed["learning"] = {"direct_proportion": {"attempt_count": "invalid"}}
	cfg.set_value("personagem", "progresso", malformed)
	cfg.save(store.path_for(SLOT))
	check(store.inspect(SLOT).error == ERR_FILE_CORRUPT and store.save_progress(SLOT, state()) == ERR_FILE_CORRUPT, "bloco pedagógico inválido também é protegido")
	DirAccess.remove_absolute(store.path_for(SLOT))
	check(store.save_progress(SLOT, state()) == OK and store.load_progress(SLOT) == state(), "gravação e leitura de perfil válido")
	if OS.get_name() == "Linux":
		check(FileAccess.get_unix_permissions(store.path_for(SLOT)) == (FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER), "progresso pedagógico é privado no sistema de arquivos")
	DirAccess.remove_absolute(store.path_for(SLOT))
	DirAccess.remove_absolute(folder)

func make_catalog() -> RegionCatalog:
	var catalog := RegionCatalog.new()
	var source := Node3D.new()
	var scene := PackedScene.new()
	scene.pack(source)
	source.free()
	for n in range(20):
		var region := Region.new()
		region.id = "region_%02d" % n
		region.title = region.id
		region.node_name = region.id
		region.scene = scene
		region.min_xz = Vector2(100 * n - 40, -40)
		region.max_xz = Vector2(100 * n + 40, 40)
		region.spawn = Vector3(100 * n, 0, 0)
		catalog.definitions.append(region)
	catalog.fallback_id = "region_00"
	var portal := Portal.new()
	portal.id = "toward_last"
	portal.travel_code = 55
	portal.source_region = catalog.fallback_id
	portal.destination_region = "region_19"
	portal.entrance = Vector3.ZERO
	portal.arrival = Vector3(1900, 0, 0)
	portal.requirements = ["archive_open"]
	catalog.portals.append(portal)
	return catalog

func test_regions() -> void:
	check(ResourceLoader.exists(RUNTIME), "gerenciador de regiões desacopla residência e catálogo")
	if not ResourceLoader.exists(RUNTIME):
		return
	var container := Node3D.new()
	root.add_child(container)
	var runtime: Variant = load(RUNTIME).new(make_catalog(), container, false)
	check(runtime.mount_initial() == OK and container.get_child_count() == 1, "20 regiões registradas montam apenas a inicial")
	var loaded: Array[String] = []
	runtime.region_loaded.connect(func(id: String, _node: Node3D) -> void: loaded.append(id))
	check(runtime.prepare_travel(55, Vector3.ZERO, []) == null and loaded.is_empty(), "portal bloqueado não carrega a região")
	check(runtime.prepare_travel(55, Vector3.ZERO, ["archive_open"]) != null and loaded == ["region_19"], "portal monta destino antes da viagem")
	runtime.refresh([Vector3(1900, 0, 0), Vector3(1800, 0, 0)])
	check(container.get_child_count() == 3 and runtime.get_scene("region_18") != null, "duas regiões concorrentes residem no mesmo mundo")
	runtime.refresh([Vector3(1800, 0, 0)])
	check(runtime.get_scene("region_19") == null and container.get_child_count() == 2, "descarrega região vazia e preserva a ocupada")
	runtime.refresh([])
	check(container.get_child_count() == 1, "região inicial permanece montada")
	container.free()

func test_catalogs() -> void:
	check(ResourceLoader.exists(AUDIT), "existe auditoria reproduzível de catálogos")
	if not ResourceLoader.exists(AUDIT):
		return
	var audit: Variant = load(AUDIT).new()
	check(audit.check_project().is_empty(), "catálogos reais e referências cruzadas válidos")
	var catalog := make_catalog()
	check(audit.check_regions(catalog).is_empty(), "catálogo de vinte regiões é aceito")
	catalog.definitions[19].id = catalog.fallback_id
	check(not audit.check_regions(catalog).is_empty(), "auditoria rejeita IDs duplicados e destinos órfãos")

func test_learning_independence() -> void:
	var game: Node = Main.instantiate()
	root.add_child(game)
	var actor: CharacterBody3D = game.session.own_player()
	check(game.session.expedition.validate_snapshot(game.session.expedition.snapshot()), "snapshot real preserva valores inteiros codificados como floats")
	var experience: int = actor.experience
	game.irrigation.adjust(0, 4)
	game.irrigation.adjust(1, 8)
	game.test_irrigation()
	game.irrigation.adjust(0, 6)
	game.irrigation.adjust(1, 12)
	game.test_irrigation()
	check(game.irrigation.learning.mastered(Lesson.OBJECTIVE.id), "avaliação pedagógica autoritativa constata domínio")
	check(actor.experience == experience, "domínio pedagógico não concede XP por si só")
	game.free()


func test_session_travel() -> void:
	var game_world := Node3D.new()
	root.add_child(game_world)
	var session := Session.new()
	game_world.add_child(session)
	var runtime: Variant = load(RUNTIME).new(make_catalog(), game_world, false)
	runtime.mount_initial()
	session.set("region_runtime", runtime)
	session.start(Session.Mode.SOLO, Session.DEFAULT_PORT, false)
	var actor := session.own_player()
	actor.position = Vector3.ZERO
	check(not session.exp_action(Expedition.TRAVEL, 55) and actor.position == Vector3.ZERO, "fluxo do jogo rejeita viagem sem requisito")
	session.open_archive()
	check(session.exp_action(Expedition.TRAVEL, 55) and actor.position == Vector3(1900, 0, 0), "ação de viagem legada aceita novo portal pelo catálogo")
	check(runtime.get_scene("region_19") != null, "geometria existe antes da chegada")
	session.mode = Session.Mode.CLIENT
	session.disconnected("Teste de encerramento")
	check(runtime.get_scene("region_19") == null and runtime.get_scene("region_00") != null, "desconexão libera a região dinâmica e preserva a residente")
	game_world.free()

func test_snapshot() -> void:
	var roster := Roster.new()
	check(roster.has_method("validate_snapshot"), "replicação valida o snapshot antes de criar atores")
	if not roster.has_method("validate_snapshot"):
		return
	var actor := preload("res://characters/explorer.gd").new()
	var state := Roster.encode(actor)
	var validator := Callable(roster, "validate_snapshot")
	check(validator.call({123: state}, 12), "vetor 0.5.0 continua válido")
	check(not validator.call({123: "invalid"}, 12), "valor de formato inesperado é rejeitado")
	state[0] = NAN
	check(not validator.call({123: state}, 12), "posição não finita é rejeitada")
	check(not validator.call({"123": Roster.encode(actor)}, 12), "identificador de peer precisa ser inteiro")
	actor.free()

func test_migration() -> void:
	check(ResourceLoader.exists(MIGRATION), "há pré-verificação local para migração de personagens")
	if not ResourceLoader.exists(MIGRATION):
		return
	var folder := "user://export-etapa01-%d" % Time.get_ticks_usec()
	var store := Store.new(folder)
	store.save_progress(SLOT, state())
	var exporter := load(MIGRATION)
	var healthy: Dictionary = exporter.collect(folder, "vale_test")
	check(healthy.issues.is_empty() and healthy.records.size() == 1, "migração enumera um personagem válido")
	var record: Dictionary = healthy.records[0]
	check(record.realm_id == "vale_test" and record.slot_hash == SLOT and ImportDocument.decode(record.payload) == state(), "envelope PostgreSQL preserva o slot e os dados")
	var destination := folder.path_join("staged.jsonl")
	check(exporter.write_records(destination, healthy.records) == OK and exporter.write_records(destination, healthy.records) == ERR_ALREADY_EXISTS, "export cria JSONL e preserva saída existente")
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(destination))
	check(ImportDocument.decode(parsed.payload) == state(), "JSONL é reversível")
	var damage := ConfigFile.new()
	damage.set_value("personagem", "versao", 99)
	damage.save(store.path_for("bb".repeat(32)))
	var unhealthy: Dictionary = exporter.collect(folder, "vale_test")
	check(unhealthy.issues.size() == 1 and unhealthy.records.size() == 1, "pré-verificação aponta arquivo incompatível sem perder os válidos")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
