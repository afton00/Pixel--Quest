extends RefCounted

# Trunk wind-up/strike, armed shoulder wind-up/strike, hip weight shift and off hand.
const MOTION := {
	&"cut": [Vector3(.03,-.52,-.09), Vector3(.28,.73,.10), Vector3(.52,-.69,-.54), Vector3(-1.23,.68,-.31), .06, .42],
	&"heavy": [Vector3(-.32,-.29,-.13), Vector3(.55,.29,.13), Vector3(-2.05,-.38,-.44), Vector3(-1.34,.31,-.21), .14, .74],
	&"chop": [Vector3(-.17,-.86,-.24), Vector3(.44,.83,.24), Vector3(-1.74,-.69,-.67), Vector3(-1.12,.91,-.34), .11, .62],
	&"quick": [Vector3(.15,-.28,.13), Vector3(.18,.55,-.22), Vector3(-.38,-.60,-.41), Vector3(-.92,.77,-.52), .035, .22],
	&"thrust": [Vector3(.05,-.50,.04), Vector3(.26,-.22,.11), Vector3(-.41,-.37,-.63), Vector3(-1.50,.14,-.17), .095, .29],
	&"bash": [Vector3(.05,.49,.11), Vector3(.28,-.53,-.12), Vector3(-.56,.40,.33), Vector3(-1.60,-.25,.43), .092, .50],
	&"dual": [Vector3(.10,-.67,-.24), Vector3(.19,.70,.27), Vector3(-1.08,-.48,-.34), Vector3(-1.40,.73,-.62), .073, .90],
	&"aim": [Vector3(.02,-.39,.12), Vector3(-.19,-.42,.23), Vector3(-1.11,-.21,-.38), Vector3(-1.64,-.12,-.26), .047, .73],
	&"bow": [Vector3(-.05,-.72,.05), Vector3(-.14,-.81,.16), Vector3(-.85,-.40,.76), Vector3(-1.44,.25,.39), .053, .53],
	&"throw": [Vector3(-.26,.41,-.21), Vector3(.38,-.31,.09), Vector3(-1.78,.41,-.52), Vector3(-1.61,-.15,-.33), .075, .33],
	&"cast": [Vector3(-.25,-.38,.15), Vector3(.32,.26,-.10), Vector3(-1.91,-.33,-.74), Vector3(-1.69,.31,-.54), .070, .88],
	&"life": [Vector3(.13,-.12,.03), Vector3(-.21,.04,.08), Vector3(-.65,-.37,-.66), Vector3(-1.58,.23,-.82), .048, 1.25],
	&"time": [Vector3(.28,.57,.20), Vector3(-.14,-.46,-.04), Vector3(-.92,-.22,-.25), Vector3(-1.52,-.52,-.88), .065, 1.11],
	&"slam": [Vector3(-.40,.18,.12), Vector3(.77,.27,-.15), Vector3(-2.24,.42,-.44), Vector3(-1.13,.42,-.28), .16, 1.04],
	&"pike": [Vector3(.23,-.51,-.17), Vector3(.31,.13,.02), Vector3(-.63,-.60,-.67), Vector3(-1.44,.39,-.18), .14, .87],
	&"sweep": [Vector3(-.11,.63,-.14), Vector3(.43,-.75,.28), Vector3(-.75,.57,-.69), Vector3(-1.52,-.31,-.85), .13, 1.08],
	&"sigil": [Vector3(.26,.44,-.05), Vector3(-.06,-.46,-.34), Vector3(-.79,.60,-.22), Vector3(-1.34,-.77,-.58), .062, .97],
	&"brace": [Vector3(.24,-.36,.24), Vector3(-.33,-.29,.20), Vector3(-1.15,-.36,-.46), Vector3(-1.71,-.20,-.43), .082, 1.13],
	&"toss": [Vector3(-.17,-.35,-.16), Vector3(.28,.54,.13), Vector3(-1.17,-.35,-.69), Vector3(-1.40,.49,-.38), .055, .49],
	&"focus": [Vector3(.20,.27,.14), Vector3(-.16,-.39,.04), Vector3(-.51,-.42,-.55), Vector3(-1.82,-.31,-.46), .062, 1.18],
	&"deploy": [Vector3(.37,.06,-.20), Vector3(.62,.19,.02), Vector3(-1.36,.24,-.58), Vector3(-.67,.16,-.26), .147, .78],
}

const TOOLS := {
	&"picareta": [&"heavy", .58], &"enxada": [&"chop", .70], &"vara": [&"throw", .76],
	&"serrote": [&"thrust", .48], &"martelo": [&"heavy", .73], &"alicate": [&"deploy", .69],
	&"frasco": [&"life", .67], &"chave": [&"cast", .60], &"colher": [&"cut", .58],
	&"pincel": [&"quick", .36], &"prancheta": [&"aim", .59], &"lupa": [&"life", .53],
	&"lançadeira": [&"dual", .55], &"machadinha": [&"chop", .62],
}

static func accepts(key: StringName) -> bool:
	return MOTION.has(key) or TOOLS.has(key)

static func pose(key: StringName, combo: int, contact: bool) -> Dictionary:
	var tool: Array = TOOLS.get(key, [])
	var effort := 1.0 if tool.is_empty() else float(tool[1])
	var row: Array = MOTION[key if tool.is_empty() else tool[0]]
	var left := key in [&"bash", &"bow"] or (key == &"dual" and combo == 2)
	var main := &"left_arm" if left else &"right_arm"
	var elbow := &"left_elbow" if left else &"right_elbow"
	var other := &"right_arm" if left else &"left_arm"
	var arc: Vector3 = row[3 if contact else 2] * effort
	var spine: Vector3 = row[1 if contact else 0] * effort
	if combo > 1:
		var direction := -1.0 if combo == 2 else 1.0
		arc += Vector3(-.22 if combo == 3 else .09, direction * .25, direction * .20)
		spine.y += direction * .22
	return {
		&"hips": Vector3(0, -row[4] * (.71 if contact else .44), row[4] * (-1.0 if contact else 1.0)),
		&"spine": spine, &"head": Vector3(-spine.x * .42, -spine.y * .55, -spine.z * .52),
		main: arc, elbow: Vector3(-.28 if contact else -1.18, arc.y * .24, arc.z * .14),
		other: Vector3(-row[5], -.31 if left else .31, -.45 if left else .45),
		&"cape": Vector3(-row[4] * 4.0, spine.y * -.27, spine.z),
		&"foot_left": Vector3(0, 0, -row[4] if left else 0),
		&"foot_right": Vector3(0, 0, -row[4] if not left else 0),
	}
