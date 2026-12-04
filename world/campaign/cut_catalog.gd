extends RefCounted

const Motifs = preload("res://world/campaign/scene_motifs.gd")

# Camera distance, elevated offset, length and light tint for each narrative event.
const SHOTS := {
	"intro": ["O Universo do Conhecimento", Vector3(6.6, 6.9, 7.0), 8.6, 2.6, "#f2be85"],
	"region": ["Travessia", Vector3(6.1, 6.5, 7.5), 9.1, 2.15, "#c7e5c7"],
	"city": ["Portas abertas", Vector3(6.6, 5.6, 7.1), 9.3, 2.25, "#f1ce9b"],
	"key_person": ["Encontro", Vector3(3.8, 3.7, 5.4), 5.2, 0.0, "#ffcf9b"],
	"revelation": ["Um registro recuperado", Vector3(4.1, 4.4, 5.7), 6.0, 2.4, "#dfbdeb"],
	"miniboss": ["Vigia da passagem", Vector3(5.4, 4.6, 6.5), 7.1, 1.6, "#e2ad72"],
	"boss": ["Na câmara do guardião", Vector3(6.1, 5.5, 7.5), 8.7, 1.8, "#b2e7e7"],
	"transformation": ["A arena mudou", Vector3(5.7, 5.0, 6.9), 8.4, 1.6, "#d5a9ed"],
	"chapter_end": ["Capítulo concluído", Vector3(5.4, 5.4, 6.2), 7.5, 2.65, "#edc78a"],
	"science": ["Descoberta científica", Vector3(3.75, 4.3, 5.3), 5.8, 2.4, "#a5e2ca"],
	"major_event": ["O Arquivo se abre", Vector3(6.3, 5.4, 7.1), 8.7, 2.45, "#8be0d8"],
}


# Speaker, specimen and destination shots share the actual project's narrative stations.
const PAGE_SHOTS := {
	"dialogue": "key_person", "choice": "key_person", "rescue": "key_person", "escort": "key_person",
	"experiment": "science", "solve": "science", "build": "science", "team": "science",
	"explore": "region", "combat": "miniboss", "investigate": "revelation", "collect": "revelation",
	"secret": "major_event",
}

const FINALES := {
	"field_20": [Vector3(7.8, 7.2, 8.2), 10.5, "#f5d8a1", .96, "O Arquivo se abre ao Vale"],
	"field_epilogo_rede": [Vector3(5.5, 6.1, 8.3), 9.2, "#a7ded4", .84, "As cópias voltam a circular"],
	"field_epilogo_custodia": [Vector3(4.6, 5.2, 6.8), 7.6, "#e8aa6c", .88, "O turno passa à próxima guardiã"],
	"field_epilogo_reparacao": [Vector3(6.6, 6.3, 6.2), 8.2, "#ddb9da", .92, "Os depoimentos ficam em registro"],
}

static func sequence(page: Dictionary, advance: bool) -> Dictionary:
	var kind := String(page.get("kind", "dialogue"))
	var pose := String(PAGE_SHOTS.get(kind, "key_person"))
	if advance and page.get("completed", false):
		pose = "major_event" if page.get("chapter", 0) == 20 else "chapter_end"
	var label := String(page.get("label", page.get("title", "")))
	var chapter := int(page.get("chapter", 0))
	var story := String(page.get("title", ""))
	var title := "%02d  ·  %s" % [chapter, story] if chapter > 0 else story
	var stage := (int(page.get("code", 0)) % 256) / 16
	var episode := String(page.get("id", ""))
	var art := Motifs.art_for(chapter, kind, episode)
	var ending: Array = FINALES.get(episode, FINALES["field_20"] if chapter == 20 else []) if advance and page.get("completed", false) else []
	var angle := float(art[2]) + (stage % 3 - 1) * .09
	var detail := kind in ["experiment", "solve", "build", "collect", "investigate", "team", "secret"]
	var subtitle := label
	if not advance and kind in ["dialogue", "choice", "rescue", "escort"]:
		subtitle = String(page.get("speaker", label))
	return {"id": pose, "title": title, "subtitle": subtitle, "angle": angle,
		"linger": not advance, "detail": detail, "insert": detail or (advance and page.get("completed", false)),
		"art": art, "stage": stage, "conclusion": page.get("completed", false), "finale": ending,
		"gesture": "conclusion" if advance and page.get("completed", false) else kind,
		"speaker": String(page.get("speaker", ""))}
