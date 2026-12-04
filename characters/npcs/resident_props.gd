extends RefCounted

const Builder = preload("res://world/cities/mesh_builder.gd")
const WOOD := Color("#865b42")
const STEEL := Color("#b5c4bd")
const LINEN := Color("#dfc191")
const BRAND := Color("#688582")

static func for_action(occupation: String, activity: String, phase: int, terrain: String) -> String:
	if activity in ["carry", "eat", "read"]:
		return {"carry": "fish_crate" if occupation == "fish" else "crate", "eat": "meal", "read": "folio"}[activity]
	match occupation:
		"farm": return ["seeds", "ewer", "hoe", "harvest", "crate", "sprig"][phase % 6]
		"forge": return ["hammer", "hammer", "tongs", "blade", "plate"][phase % 5]
		"fish": return "fish_crate" if phase % 5 == 4 else "rod"
		"market": return "ledger" if phase % 5 == 4 else "crate"
		"teach": return "lens" if phase % 5 == 4 else "folio" if phase % 5 == 3 else "slate"
		"research": return "sample" if phase % 5 in [2, 4] else "lens" if phase % 5 != 1 else "slate"
		"engineer": return "spanner" if phase % 4 != 1 else "gear"
		"patrol": return "lantern" if terrain in ["ancestral_marsh", "mountain_kingdom"] else "staff"
	return ""

static func build(parent: Node3D, kind: String, region: String) -> void:
	var mesh := Builder.new()
	mesh.use_world_coordinates = false
	var timber := WOOD.darkened(.18) if region == "ancestral_marsh" else WOOD.lightened(.14) if region == "mountain_kingdom" else WOOD
	match kind:
		"crate", "fish_crate", "harvest":
			mesh.box(Vector3(0,.05,.11), Vector3(.29,.17,.24), timber, "wood")
			for side in [-1, 1]:
				mesh.box(Vector3(side * .105,.05,.24), Vector3(.031,.17,.025), LINEN.darkened(.23), "wood")
			if kind != "crate":
				var pigment := Color("#8aad7b") if kind == "harvest" else Color("#98c8cb")
				for index in 3:
					mesh.box(Vector3((index - 1) * .081,.151,.12), Vector3(.041,.095,.13), pigment.lightened(index * .07), "linen")
		"folio", "ledger", "slate", "plate":
			mesh.box(Vector3(0,.025,.105), Vector3(.23,.059,.26), timber if kind != "plate" else STEEL, "leather")
			mesh.box(Vector3(0,.062,.105), Vector3(.203,.029,.222), BRAND if kind == "slate" else LINEN, "linen")
			for index in 3:
				mesh.box(Vector3(.0,.080,.053 + index * .049), Vector3(.12,.009,.013), timber, "leather")
		"gear", "lens", "sample", "seeds", "ewer", "meal", "sprig", "lantern":
			var pigment := Color("#83bdb2") if kind in ["sample", "sprig"] else LINEN if kind in ["meal", "seeds", "lantern"] else BRAND
			mesh.drum(Vector3(0,.052,.107), Vector3(.15,.15,.15), pigment, "crystal" if kind in ["lens", "sample"] else "wood", 8)
			mesh.box(Vector3(0,.136,.107), Vector3(.081,.028,.091), STEEL, "metal")
			if kind in ["ewer", "lantern"]:
				mesh.box(Vector3(.085,.115,.107), Vector3(.11,.039,.045), STEEL, "metal")
		_:
			var shaft := .60 if kind in ["rod", "staff"] else .35
			mesh.box(Vector3(0,.022,shaft * .43), Vector3(.052,.05,shaft), timber, "wood")
			var head := Vector3(.22,.095,.113) if kind in ["hammer", "hoe"] else Vector3(.090,.047,.22)
			mesh.box(Vector3(0,.029,shaft * .88), head, STEEL, "metal")
			if kind == "rod":
				mesh.box(Vector3(.025,-.12,.54), Vector3(.012,.30,.013), LINEN, "linen")
	mesh.finish(parent, 0, false)
