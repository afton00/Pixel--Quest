extends RefCounted

# Torso anticipation/release, left and right arc at contact, crouch and cape.
const SCHOOLS := {
	&"chama": [Vector3(-.28,-.28,-.16), Vector3(.47,.28,-.23), Vector3(-1.63,.35,.49), Vector3(-1.14,.68,-.58), .09,.72],
	&"cristal_de_gelo": [Vector3(.16,.50,.15), Vector3(.34,-.38,.03), Vector3(-1.51,-.24,.85), Vector3(-.70,.32,-.32), .14,.29],
	&"descarga": [Vector3(-.17,-.76,-.27), Vector3(.18,.59,.11), Vector3(-1.11,-.47,.68), Vector3(-1.96,.83,-.43), .07,.46],
	&"correnteza": [Vector3(.11,.54,-.11), Vector3(.32,-.70,.16), Vector3(-1.77,-.29,.53), Vector3(-.69,.51,-.72), .08,.69],
	&"rocha": [Vector3(-.38,-.20,.17), Vector3(.61,.28,-.12), Vector3(-.62,.29,.66), Vector3(-1.17,.38,-.29), .19,.42],
	&"rajada": [Vector3(.16,-.43,-.28), Vector3(-.32,.48,.33), Vector3(-1.93,-.15,1.05), Vector3(-1.28,.29,-.91), .05,.95],
	&"fluxo_arcano": [Vector3(-.12,.26,.10), Vector3(.25,-.26,.12), Vector3(-1.04,-.28,.67), Vector3(-1.82,.41,-.47), .07,.48],
	&"constelacao": [Vector3(-.19,.12,.20), Vector3(-.40,-.26,-.10), Vector3(-1.59,.28,1.19), Vector3(-2.25,-.20,-.89), .06,.88],
	&"tempo": [Vector3(.19,.46,-.10), Vector3(-.15,-.46,.04), Vector3(-1.82,.53,.51), Vector3(-.62,.54,-.71), .03,.50],
	&"cura": [Vector3(.31,-.08,.10), Vector3(-.10,.07,.04), Vector3(-1.74,-.17,.27), Vector3(-1.72,.16,-.31), .11,.28],
	&"protecao": [Vector3(.31,.09,.07), Vector3(-.21,.12,.03), Vector3(-1.97,.10,.71), Vector3(-1.07,-.22,-.9), .12,.65],
	&"invocacao": [Vector3(.41,-.28,-.13), Vector3(.18,.43,.26), Vector3(-1.34,.37,1.03), Vector3(-2.10,.24,-.02), .11,.57],
	&"area": [Vector3(.17,.14,.12), Vector3(.64,.07,-.12), Vector3(-.99,.30,.66), Vector3(-1.46,.44,-.26), .17,.82],
	&"verde": [Vector3(.22,-.19,.03), Vector3(-.03,.34,-.17), Vector3(-1.90,.38,.66), Vector3(-1.14,-.37,-.75), .12,.76],
}
const ELEMENT := {
	"fire": &"chama", "ice": &"cristal_de_gelo", "lightning": &"descarga", "water": &"correnteza",
	"earth": &"rocha", "wind": &"rajada", "arcane": &"fluxo_arcano", "astral": &"constelacao",
	"time": &"tempo", "life": &"cura", "nature": &"verde",
}
const ULTIMATES := {
	"guardian": [&"protecao", "#eed28e", 8, .29, "fortress"],
	"explorer": [&"rajada", "#9de1b3", 3, .22, "arrow"],
	"arcanist": [&"descarga", "#eac1fa", 6, .28, "arc"],
	"alchemist": [&"chama", "#ffac69", 5, .27, "ampoules"],
	"duelist": [&"rajada", "#ef9aa7", 2, .18, "blades"],
	"artificer": [&"invocacao", "#ffc774", 4, .32, "cogs"],
	"druid": [&"verde", "#ace78b", 7, .31, "leaves"],
	"chronomancer": [&"tempo", "#a8e0ed", 12, .28, "clock"],
	"sentinel": [&"rocha", "#abc5f0", 4, .28, "spires"],
	"astral_weaver": [&"constelacao", "#c2a9ff", 9, .34, "stars"],
}

static func choose(element: String, mechanic: String) -> StringName:
	match mechanic:
		"heal": return &"cura"
		"barrier": return &"protecao"
		"turret": return &"invocacao"
		"stasis": return &"tempo"
		"trap", "volley": return &"area" if element != "physical" else &""
	return ELEMENT.get(element, &"")

static func recognizes(key: StringName) -> bool:
	return SCHOOLS.has(key) or (key.begins_with("suprema_") and ULTIMATES.has(String(key).trim_prefix("suprema_")))

static func pose(key: StringName, contact: bool) -> Dictionary:
	var ultimate: Array = ULTIMATES.get(String(key).trim_prefix("suprema_"), [])
	if not ultimate.is_empty():
		key = ultimate[0]
	var row: Array = SCHOOLS[key]
	var multiplier := 1.17 if not ultimate.is_empty() else 1.0
	var spine_value: Vector3 = row[1 if contact else 0]
	var left: Vector3 = row[2] if contact else Vector3(float(row[3].x) * .55, -row[2].y * .6, row[2].z * .42)
	var right: Vector3 = row[3] if contact else Vector3(float(row[2].x) * .54, -row[3].y * .5, row[3].z * .54)
	if not ultimate.is_empty():
		if ultimate[4] == "arrow":
			left += Vector3(-.14,.38,-.42)
			right += Vector3(.32,-.38,.16) if contact else Vector3(-.27,.33,-.18)
			spine_value.y -= .45
		elif ultimate[4] == "blades":
			left += Vector3(.26,.10,.35)
			right += Vector3(-.12,.40,.12)
			spine_value.x += .40
	return {&"hips": Vector3(0, -row[4] * (1.0 if contact else .73), -.045 if contact else .087),
		&"spine": spine_value * multiplier, &"head": Vector3(-spine_value.x * .54, -spine_value.y * .40, -spine_value.z * .67),
		&"left_arm": left * multiplier, &"right_arm": right * multiplier,
		&"left_elbow": Vector3(-.19 if contact else -1.21, left.y * .28, .15),
		&"right_elbow": Vector3(-.12 if contact else -1.31, right.y * .30, -.12),
		&"cape": Vector3(-row[5] * (1.0 if contact else .36), .16 * spine_value.y, -spine_value.z),
		&"foot_left": Vector3(0, .04, .11 if contact else -.07),
		&"foot_right": Vector3(0, 0, -.18 if contact else .06)}
