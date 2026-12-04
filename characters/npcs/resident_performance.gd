extends RefCounted

const EXPRESSIONS := {
	"greet": ["alegre", .9], "explain": ["atento", 1.15], "ponder": ["preocupado", 1.0],
	"surprise": ["surpreso", .83], "affirm": ["alegre", 1.02], "farewell": ["alegre", .96],
}

static func line(opening: String, text: String) -> Dictionary:
	var duration := clampf(float(text.length()) / 65.0, .54, 8.0)
	return {"gesture": opening, "mood": EXPRESSIONS[opening][0], "duration": duration}

static func choice(effect: String, node: String) -> String:
	match effect:
		"careful", "accept", "favor_start", "favor_finish", "conclusion": return "affirm"
		"rash", "archive": return "ponder"
		"first", "second", "third": return "affirm" if node == "conclusion" else "ponder"
		"confidence": return "surprise"
		"question": return "ponder"
	return "explain"

static func farewell() -> Dictionary:
	return {"gesture": "farewell", "mood": "alegre", "duration": float(EXPRESSIONS.farewell[1])}

static func pulse(gesture: String, age: float) -> float:
	var span: float = EXPRESSIONS[gesture][1]
	return smoothstep(0.0, .18, age) * (1.0 - smoothstep(span * .53, span, age))
