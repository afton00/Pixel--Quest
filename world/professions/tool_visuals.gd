extends RefCounted

const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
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

const REGIONAL_MATERIALS := {
	"primordial_forest": [Color("#493a32"), Color("#a4be92"), "bark"],
	"vale_mill_basin": [Color("#ad7848"), Color("#e6c58e"), "wood"],
	"forest_deep_wood": [Color("#5b5037"), Color("#90a86d"), "bark"],
	"mountain_kingdom": [Color("#59636e"), Color("#bdd8e2"), "metal"],
	"ancestral_marsh": [Color("#5e7662"), Color("#9fcabb"), "linen"],
	"giants_canyon": [Color("#9c5b42"), Color("#daba8d"), "wood"],
}

static func new_tool(hand: Node3D, type: StringName, region: String = "") -> Node3D:
	var holder := Node3D.new()
	hand.add_child(holder)
	var spec: Array = HANDLES[type]
	var shape := Geo.new()
	var handle := shape.box(holder, Vector3(0, spec[2] * .31, 0), Vector3(.052, spec[2] * .65, .052), Color("#76513b"))
	var tip := shape.box(holder, Vector3(0, spec[2] * .62, -.018), spec[1], spec[0])
	if REGIONAL_MATERIALS.has(region):
		var materials: Array = REGIONAL_MATERIALS[region]
		handle.material_override = Art.material(materials[0], materials[2])
		var pigment: Color = spec[0]
		tip.material_override = Art.material(pigment.lerp(materials[1], .48), "metal")
		shape.box(holder, Vector3(0, spec[2] * .43, 0), Vector3(.069, .087, .069), materials[1])
		_specialty_detail(tip, type, region, materials[1])
	tip.rotation.z = spec[3]
	holder.rotation.x = -.57
	if type == &"vara":
		shape.box(holder, Vector3(0,.43,-.095), Vector3(.012,.23,.013), Color("#e3d9b7"))
	return holder

static func _specialty_detail(tip: Node3D, type: StringName, region: String, color: Color) -> void:
	var geo := Geo.new()
	match region:
		"primordial_forest":
			if type == &"machadinha":
				geo.box(tip, Vector3(.10, .04, 0), Vector3(.08, .14, .073), color).rotation.z = -.44
		"forest_deep_wood":
			if type == &"machadinha":
				geo.box(tip, Vector3(-.11, .02, 0), Vector3(.10, .10, .057), color)
				geo.box(tip, Vector3(.10, -.027, 0), Vector3(.055, .052, .07), color.lightened(.12))
		"vale_mill_basin":
			if type == &"enxada":
				for side: float in [-1.0, 1.0]:
					geo.box(tip, Vector3(side * .07, -.075, 0), Vector3(.031, .08, .045), color)
		"mountain_kingdom":
			if type == &"picareta":
				for side: float in [-1.0, 1.0]:
					geo.box(tip, Vector3(side * .17, -.034, 0), Vector3(.092, .045, .048), color).rotation.z = -side * .65
		"ancestral_marsh":
			if type == &"vara":
				geo.box(tip, Vector3(0, .05, .024), Vector3(.061, .053, .059), color)
		"giants_canyon":
			if type == &"pincel":
				geo.box(tip, Vector3(0, .063, 0), Vector3(.102, .065, .063), color)
