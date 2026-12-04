extends RefCounted

## Stride, idle accents and cloth dynamics are authored independently for each class.
const WALK := {
	"alchemist": Vector4(.65, .80, .15, .32), "duelist": Vector4(.74, .91, .24, .48),
	"artificer": Vector4(.70, .85, .22, .19), "druid": Vector4(.74, .88, .13, .31),
	"chronomancer": Vector4(.66, .86, .075, .24), "sentinel": Vector4(.70, .88, .21, .24),
	"astral_weaver": Vector4(.76, .90, .065, .27),
}
# Chest, head, left and right shoulder in the class's idle stance.
const REST := {
	"alchemist": [Vector3(.16,.18,.03), Vector3(.13,-.17,.04), Vector3(-.62,.25,.39), Vector3(-.17,-.30,-.24)],
	"duelist": [Vector3(.035,-.38,-.14), Vector3(.01,.36,.04), Vector3(-.18,.15,.52), Vector3(-.33,-.26,-.38)],
	"artificer": [Vector3(.21,-.095,.025), Vector3(.17,.10,-.047), Vector3(-.14,.37,.15), Vector3(-.51,-.23,-.24)],
	"druid": [Vector3(-.06,.17,.09), Vector3(-.13,-.15,.03), Vector3(-.32,.26,.33), Vector3(-.54,-.42,-.36)],
	"chronomancer": [Vector3(-.015,-.27,.055), Vector3(-.04,.36,-.03), Vector3(-.41,.33,.46), Vector3(-.34,-.38,-.42)],
	"sentinel": [Vector3(.05,.33,-.074), Vector3(.04,-.29,.045), Vector3(-.72,-.07,.35), Vector3(-.25,-.16,-.20)],
	"astral_weaver": [Vector3(-.16,.04,.034), Vector3(-.18,.10,-.025), Vector3(-.36,.28,.58), Vector3(-.78,-.48,-.38)],
}
# Interval, amplitude, preferred hand (0 left, 1 right), and fabric weight.
const HABITS := {
	"guardian": Vector4(9.5,.46,0,.52), "explorer": Vector4(8.8,.41,0,.83),
	"arcanist": Vector4(10.8,.65,1,1.03), "alchemist": Vector4(7.8,.71,0,.65),
	"duelist": Vector4(8.1,.53,1,.67), "artificer": Vector4(9.2,.68,1,.36),
	"druid": Vector4(10.2,.77,0,1.24), "chronomancer": Vector4(9.8,.55,0,.92),
	"sentinel": Vector4(11.0,.48,1,.54), "astral_weaver": Vector4(12.1,.88,1,1.39),
}

static func rest(class_id: String, inherited: Dictionary) -> Dictionary:
	if not REST.has(class_id):
		return inherited
	var row: Array = REST[class_id]
	return {&"spine": row[0], &"head": row[1], &"left_arm": row[2], &"right_arm": row[3],
		&"left_elbow": row[2] * .55, &"right_elbow": row[3] * .67}
