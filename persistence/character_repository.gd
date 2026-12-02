@abstract
extends RefCounted

@abstract func load_progress(slot: String) -> Dictionary
@abstract func save_progress(slot: String, data: Dictionary) -> Error
