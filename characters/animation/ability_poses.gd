extends RefCounted
## Local poses layered over the established semantic combat cue.

const BY_MECHANIC := {
	"melee": &"corte", "shield": &"escudada", "quake": &"sismico", "fortress": &"fortaleza",
	"pierce": &"perfurante", "elemental_arrow": &"elemental", "volley": &"chuva", "trap": &"armadilha",
	"evade": &"rolar", "burst": &"fogo", "wall": &"gelo", "chain": &"corrente",
	"barrier": &"barreira", "storm": &"tempestade", "projectile": &"tiro", "bolt": &"orbe",
}

# Each row pairs anticipation and contact. Offsets are local radians, except hip translation.
const PAIRS := {
	&"corte": [
		{&"hips": Vector3(0,-.03,.07), &"spine": Vector3(-.24,-.76,-.1), &"right_arm": Vector3(-1.32,-.70,-.52), &"right_elbow": Vector3(-.96,0,0)},
		{&"hips": Vector3(0,-.08,-.09), &"spine": Vector3(.46,.79,.14), &"right_arm": Vector3(-1.63,.63,-.48), &"right_elbow": Vector3(-.11,0,0)}],
	&"escudada": [
		{&"spine": Vector3(-.07,.57,.14), &"left_arm": Vector3(-.50,.48,.25), &"left_elbow": Vector3(-1.38,0,-.11)},
		{&"hips": Vector3(-.03,-.05,-.08), &"spine": Vector3(.31,-.58,-.11), &"left_arm": Vector3(-1.47,-.37,.39), &"left_elbow": Vector3(-.14,0,-.16)}],
	&"sismico": [
		{&"spine": Vector3(-.36,-.01,-.15), &"right_arm": Vector3(-2.20,.21,-.29), &"left_arm": Vector3(-1.65,-.11,.28)},
		{&"hips": Vector3(0,-.17,-.10), &"spine": Vector3(.72,.17,.19), &"head": Vector3(.15,-.08,0), &"right_arm": Vector3(-.72,0,-.16), &"left_arm": Vector3(-.63,0,.22)}],
	&"fortaleza": [
		{&"hips": Vector3(0,-.14,.09), &"spine": Vector3(.40,0,0), &"left_arm": Vector3(-.60,.51,.19), &"left_elbow": Vector3(-1.21,0,0)},
		{&"hips": Vector3(0,-.08,0), &"spine": Vector3(-.18,-.21,.08), &"head": Vector3(-.17,.21,0), &"left_arm": Vector3(-2.12,.20,.38), &"right_arm": Vector3(-1.36,-.32,-.55), &"cape": Vector3(-.65,0,.21)}],
	&"perfurante": [
		{&"spine": Vector3(.15,-.72,.17), &"left_arm": Vector3(-1.27,.12,.54), &"right_arm": Vector3(-.43,.67,-.60), &"right_elbow": Vector3(-1.64,0,0)},
		{&"spine": Vector3(.27,-.62,.11), &"left_arm": Vector3(-1.45,.45,.28), &"right_arm": Vector3(-.71,-.91,-.84), &"right_elbow": Vector3(-.54,0,0)}],
	&"elemental": [
		{&"spine": Vector3(-.13,-.44,-.13), &"left_arm": Vector3(-1.17,.37,.70), &"right_arm": Vector3(-1.00,.41,-.42), &"right_elbow": Vector3(-1.49,0,0)},
		{&"spine": Vector3(-.22,-.86,.23), &"head": Vector3(-.15,.54,-.08), &"left_arm": Vector3(-1.61,.27,.44), &"right_arm": Vector3(-.86,-.72,-1.01), &"cape": Vector3(-.41,-.09,.24)}],
	&"chuva": [
		{&"hips": Vector3(0,-.08,.05), &"spine": Vector3(.14,-.40,-.19), &"left_arm": Vector3(-.67,.13,.43), &"right_elbow": Vector3(-1.27,0,0)},
		{&"spine": Vector3(-.34,-.61,.29), &"head": Vector3(-.30,.47,0), &"left_arm": Vector3(-2.31,.24,.49), &"right_arm": Vector3(-1.57,-.72,-.72), &"right_elbow": Vector3(-.45,0,0)}],
	&"armadilha": [
		{&"hips": Vector3(0,-.06,0), &"head": Vector3(.31,0,-.07), &"right_arm": Vector3(-.83,.55,-.38), &"right_elbow": Vector3(-1.40,0,0)},
		{&"hips": Vector3(0,-.18,-.03), &"spine": Vector3(.74,.31,-.14), &"right_arm": Vector3(-.69,-.06,-.13), &"right_elbow": Vector3(-.16,0,0), &"left_arm": Vector3(-.35,-.27,.44)}],
	&"rolar": [
		{&"hips": Vector3(.04,-.07,0), &"spine": Vector3(.33,.22,-.41), &"head": Vector3(.32,0,.19), &"left_arm": Vector3(-.46,0,.67)},
		{&"hips": Vector3(.08,-.30,.06), &"spine": Vector3(.56,-.15,-1.01), &"head": Vector3(.39,.15,.48), &"right_arm": Vector3(-.95,.15,-.31), &"right_elbow": Vector3(-1.08,0,0), &"foot_right": Vector3(0,.17,.15)}],
	&"fogo": [
		{&"spine": Vector3(-.22,-.30,-.12), &"head": Vector3(.14,.27,0), &"right_arm": Vector3(-1.72,-.37,-.41), &"left_elbow": Vector3(-1.65,0,0)},
		{&"hips": Vector3(0,-.11,-.08), &"spine": Vector3(.41,.38,-.26), &"left_arm": Vector3(-1.81,.13,.38), &"right_arm": Vector3(-1.02,.46,-.46), &"cape": Vector3(-.71,0,-.25)}],
	&"gelo": [
		{&"spine": Vector3(.12,.52,.19), &"right_arm": Vector3(-1.80,-.19,-.65), &"left_arm": Vector3(-.83,.59,.63), &"left_elbow": Vector3(-.91,0,0)},
		{&"hips": Vector3(0,-.10,-.07), &"spine": Vector3(.59,-.26,-.09), &"right_arm": Vector3(-.51,.46,-.23), &"left_arm": Vector3(-1.46,-.46,.77), &"head": Vector3(.13,.21,.10)}],
	&"corrente": [
		{&"spine": Vector3(.10,-.53,-.31), &"left_arm": Vector3(-.70,.25,.70), &"right_arm": Vector3(-1.01,.36,-.78), &"right_elbow": Vector3(-1.27,0,0)},
		{&"spine": Vector3(.13,.77,.12), &"right_arm": Vector3(-1.51,.94,-.82), &"left_arm": Vector3(-1.17,-.42,.51), &"right_elbow": Vector3(-.19,0,0)}],
	&"barreira": [
		{&"hips": Vector3(0,-.08,0), &"head": Vector3(.28,.04,0), &"left_arm": Vector3(-.81,.56,.19), &"right_arm": Vector3(-.78,-.47,-.29)},
		{&"spine": Vector3(-.28,.08,0), &"head": Vector3(-.19,0,0), &"left_arm": Vector3(-1.70,-.14,1.10), &"right_arm": Vector3(-1.58,.05,-1.04), &"cape": Vector3(-.48,0,.13)}],
	&"tiro": [
		{&"spine": Vector3(-.09,-.68,.02), &"head": Vector3(.12,-.37,0), &"left_arm": Vector3(-.93,-.12,.63), &"right_elbow": Vector3(-1.52,0,0)},
		{&"hips": Vector3(0,-.03,.07), &"spine": Vector3(.08,-.74,.14), &"left_arm": Vector3(-1.61,.12,.25), &"right_arm": Vector3(-1.02,-.15,-.92), &"right_elbow": Vector3(-.45,0,0)}],
	&"orbe": [
		{&"hips": Vector3(0,-.06,.06), &"spine": Vector3(-.13,.26,0), &"left_arm": Vector3(-1.44,.44,.52), &"right_arm": Vector3(-.63,-.26,-.60), &"right_elbow": Vector3(-1.4,0,0)},
		{&"spine": Vector3(.30,-.25,.21), &"left_arm": Vector3(-.94,-.27,.76), &"right_arm": Vector3(-1.74,.41,-.42), &"right_elbow": Vector3(-.17,0,0), &"foot_right": Vector3(0,.01,-.12)}],
	&"tempestade": [
		{&"hips": Vector3(0,-.13,.08), &"spine": Vector3(.38,-.36,-.10), &"right_arm": Vector3(-.67,.34,-.37), &"right_elbow": Vector3(-1.59,0,0)},
		{&"spine": Vector3(-.34,.24,.13), &"head": Vector3(-.29,-.18,0), &"right_arm": Vector3(-2.47,-.09,-.19), &"left_arm": Vector3(-1.02,-.28,.97), &"cape": Vector3(-.77,.22,.28)}],
}
