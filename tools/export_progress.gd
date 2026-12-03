extends SceneTree

const Store = preload("res://persistence/progress_store.gd")
const Document = preload("res://persistence/progress_document.gd")
const Profiles = preload("res://characters/profiles.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var source := ""
	var realm := ""
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):
			source = arg.trim_prefix("--source=")
		elif arg.begins_with("--realm="):
			realm = arg.trim_prefix("--realm=")
		elif arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if source.is_empty() or realm.strip_edges().is_empty():
		printerr("Informe --source=DIRETÓRIO e --realm=MUNDO. Use --output=ARQUIVO apenas para gerar JSONL.")
		quit(2)
		return
	var result := collect(source, realm)
	for issue: String in result.issues:
		printerr(issue)
	print("Migração: %d personagens válidos, %d problemas." % [result.records.size(), result.issues.size()])
	if not result.issues.is_empty():
		quit(1)
		return
	if not output.is_empty():
		var written := write_records(output, result.records)
		if written != OK:
			printerr("Falha ao gravar a exportação: %s." % error_string(written))
			quit(1)
			return
		print("Exportação JSONL concluída.")
	quit(0)

static func collect(source: String, realm: String) -> Dictionary:
	var records: Array[Dictionary] = []
	var issues := PackedStringArray()
	var directory := DirAccess.open(source)
	if directory == null or realm.strip_edges().is_empty():
		issues.append("Diretório de origem ou mundo inválido.")
		return {"records": records, "issues": issues}
	var store := Store.new(source)
	for filename in directory.get_files():
		if filename.get_extension() != "cfg":
			continue
		var slot := filename.get_basename()
		if not Profiles.valid_credential(slot):
			issues.append("Nome de slot inválido: %s." % filename)
			continue
		var result := store.inspect(slot)
		if result.error != OK:
			issues.append("Slot %s: %s." % [slot, error_string(result.error)])
			continue
		var document := Document.encode(result.progress)
		if Document.decode(JSON.parse_string(JSON.stringify(document))) != result.progress:
			issues.append("Slot %s contém dados que não podem ser convertidos sem perda." % slot)
			continue
		records.append({"realm_id": realm, "slot_hash": slot, "payload": document})
	return {"records": records, "issues": issues}

static func write_records(path: String, records: Array[Dictionary]) -> Error:
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var temporary := path + "." + Crypto.new().generate_random_bytes(8).hex_encode() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var result := OK
	if OS.get_name() in ["Linux", "macOS", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		result = FileAccess.set_unix_permissions(temporary, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	if result == OK:
		for record in records:
			file.store_line(JSON.stringify(record))
		file.flush()
		result = file.get_error()
	file.close()
	if result == OK:
		result = ERR_ALREADY_EXISTS if FileAccess.file_exists(path) else DirAccess.rename_absolute(temporary, path)
	if result != OK:
		DirAccess.remove_absolute(temporary)
	return result
