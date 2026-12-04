extends RefCounted

const Geo = preload("res://world/geometry.gd")
const HANDLES := {
	"picareta": [Color("#bdc9c8"), Vector3(.36,.075,.065), .46, -.32],
	"enxada": [Color("#a6b9b0"), Vector3(.19,.12,.09), .64, .24],
	"vara": [Color("#bc9c69"), Vector3(.025,.30,.023), .81, -.15],
	"serrote": [Color("#b6c2b9"), Vector3(.075,.34,.05), .25, -.42],
	"martelo": [Color("#b4b3cb"), Vector3(.23,.12,.095), .36, .08],
	"alicate": [Color("#8e9f9a"), Vector3(.13,.17,.074), .23, .32],
	"frasco": [Color("#75c3b3"), Vector3(.12,.20,.112), .16, .03],
	"chave": [Color("#d4b17a"), Vector3(.136,.15,.07), .25, .25],
	"colher": [Color("#c58d6d"), Vector3(.097,.19,.075), .28, .05],
	"pincel": [Color("#d8c8a0"), Vector3(.085,.095,.071), .19, -.22],
	"prancheta": [Color("#efd8a9"), Vector3(.23,.30,.027), .16, -.31],
	"lupa": [Color("#a2dcd9"), Vector3(.16,.16,.046), .24, .08],
	"lançadeira": [Color("#d88fac"), Vector3(.068,.28,.13), .21, .60],
	"machadinha": [Color("#a8b7c3"), Vector3(.23,.14,.098), .36, .18],
}

static func new_tool(hand: Node3D, type: StringName) -> Node3D:
	var holder := Node3D.new()
	hand.add_child(holder)
	var spec: Array = HANDLES[type]
	var shape := Geo.new()
	shape.box(holder, Vector3(0, spec[2] * .31, 0), Vector3(.052, spec[2] * .65, .052), Color("#76513b"))
	var tip := shape.box(holder, Vector3(0, spec[2] * .62, -.018), spec[1], spec[0])
	tip.rotation.z = spec[3]
	holder.rotation.x = -.57
	if type == &"vara":
		shape.box(holder, Vector3(0,.43,-.095), Vector3(.012,.23,.013), Color("#e3d9b7"))
	return holder
