extends RefCounted

const Art = preload("res://art/surfaces.gd")
const Geo = preload("res://world/geometry.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const RangedMotion = preload("res://characters/equipment/ranged_motion.gd")
const STEEL := Color("#bfcfce")
const BRONZE := Color("#d1a56c")
const GRIP := Color("#664940")

# Title, physical shape, animation, reach, recovery, force, projectile speed.
const ROWS := {
	"sword": ["Espada", "blade", "cut", 2.10, .42, 1.0, 0.0],
	"greatsword": ["Espadão", "broad", "heavy", 2.64, .66, 1.30, 0.0],
	"dagger": ["Adaga", "blade", "quick", 1.63, .28, .72, 0.0],
	"rapier": ["Florete", "foil", "thrust", 2.52, .37, .88, 0.0],
	"axe": ["Machado", "axe", "chop", 2.06, .55, 1.15, 0.0],
	"hammer": ["Martelo", "hammer", "slam", 2.12, .61, 1.24, 0.0],
	"spear": ["Lança", "spear", "pike", 3.03, .48, .98, 0.0],
	"halberd": ["Alabarda", "poleaxe", "sweep", 2.87, .60, 1.22, 0.0],
	"shield": ["Escudo", "shield", "bash", 1.84, .49, .91, 0.0],
	"dual": ["Lâminas duplas", "blade", "dual", 1.92, .33, .82, 0.0],
	"relic": ["Relíquia de combate", "focus", "sigil", 2.43, .51, 1.10, 0.0],
	"bow": ["Arco", "bow", "bow", 8.65, .49, .95, 18.0],
	"crossbow": ["Besta", "crossbow", "brace", 10.10, .73, 1.25, 23.0],
	"throwing": ["Bumerangue ritual", "throwing", "throw", 7.15, .46, .88, 15.0],
	"staff": ["Cajado", "staff", "cast", 7.70, .53, .95, 16.0],
	"vial": ["Ampola", "vial", "toss", 7.25, .48, .87, 13.0],
	"focus": ["Catalisador", "focus", "focus", 8.1, .49, .95, 17.0],
	"device": ["Dispositivo tecnológico", "device", "aim", 8.8, .58, 1.04, 20.0],
	"sunblade": ["Espadão do Sol de Calcita", "broad", "sunrise", 2.77, .72, 1.44, 0.0],
	"tide_lance": ["Lança das Duas Marés", "spear", "undertow", 3.18, .57, 1.18, 0.0],
	"stellar_bow": ["Arco dos Sete Astros", "bow", "starlight", 9.70, .53, 1.04, 20.0],
}
const LEGENDARY := {
	"sunblade": ["greatsword", "#edbb69", {"work_ingot": 2, "work_gear": 1, "work_note": 1}],
	"tide_lance": ["spear", "#7cd9d2", {"work_wood": 2, "work_ingot": 1, "work_note": 1}],
	"stellar_bow": ["bow", "#b9a5ff", {"work_frame": 2, "work_cloth": 1, "work_note": 1}],
}

const COSTUMES := {
	"alchemist": ["explorer", "#e0aa58", "apron"],
	"duelist": ["explorer", "#ce666b", "collar"],
	"artificer": ["guardian", "#d18a49", "pack"],
	"druid": ["arcanist", "#79b878", "leaves"],
	"chronomancer": ["arcanist", "#7db6c5", "clock"],
	"sentinel": ["guardian", "#5780bd", "pauldrons"],
	"astral_weaver": ["arcanist", "#b085d6", "mantle"],
}

static func default_for(id: String) -> String:
	var definition := Classes.find(id)
	return definition.default_weapon if definition != null else ""

static func item(family: String) -> String:
	return "weapon_" + family

static func family_for_item(id: String) -> String:
	var family := id.trim_prefix("weapon_") if id.begins_with("weapon_") else ""
	return family if ROWS.has(family) else ""

static func pattern(family: String) -> String:
	return ROWS[family][2] if ROWS.has(family) else "cut"

static func base_family(family: String) -> String:
	return LEGENDARY[family][0] if LEGENDARY.has(family) else family

static func materials_for(family: String) -> Dictionary:
	if LEGENDARY.has(family):
		return LEGENDARY[family][2]
	return {"work_frame": 1, "work_cloth": 1} if float(ROWS[family][6]) > 0.0 else {"work_ingot": 1, "work_wood": 1}

static func tint(id: String) -> Color:
	return Color(COSTUMES[id][1]) if COSTUMES.has(id) else Color.WHITE

static func build(slots: Dictionary, family: String, id: String) -> void:
	if not ROWS.has(family):
		return
	var base := base_family(family)
	var hand: Node3D = slots.left_hand if base in ["bow", "shield"] else slots.right_hand
	var tone := Color(LEGENDARY[family][1]) if LEGENDARY.has(family) else tint(id)
	var item_holder := Node3D.new()
	item_holder.name = "HeroPiece"
	hand.add_child(item_holder)
	_form(item_holder, family, tone)
	if float(ROWS[family][6]) > 0.0:
		install_ranged(item_holder, base, tone)
	if LEGENDARY.has(family):
		_signature(item_holder, family, tone)
	if family == "dual":
		var second := Node3D.new()
		second.name = "HeroPiece"
		slots.left_hand.add_child(second)
		_form(second, "dagger", tone)

static func costume(slots: Dictionary, id: String) -> void:
	if not COSTUMES.has(id):
		return
	var tone := tint(id)
	var at := Node3D.new()
	at.name = "ClassInsignia"
	slots.torso.add_child(at)
	match COSTUMES[id][2]:
		"pack":
			_part(at, Vector3(0, .16, .25), Vector3(.38, .48, .19), GRIP)
			for side: float in [-1, 1]:
				_part(at, Vector3(side * .20, .20, .22), Vector3(.13, .34, .15), tone)
		"leaves", "mantle":
			for i: int in range(-2, 3):
				var pin := _part(at, Vector3(i * .09, .32 - absi(i) * .023, -.17), Vector3(.075, .18, .05), tone)
				pin.rotation.z = i * .25
		"pauldrons":
			for x: float in [-.29, .29]:
				_part(at, Vector3(x, .30, -.032), Vector3(.16, .16, .32), tone)
		"clock":
			_part(at, Vector3(0, .12, -.23), Vector3(.20, .24, .085), BRONZE)
			_part(at, Vector3(0, .12, -.28), Vector3(.13, .17, .055), tone).rotation.z = PI * .25
		"apron":
			_part(at, Vector3(0, .04, -.19), Vector3(.24, .42, .062), tone)
		_:
			_part(at, Vector3(0, .25, -.19), Vector3(.24, .12, .073), tone).rotation.z = .37

static func _form(parent: Node3D, family: String, tint_color: Color) -> void:
	var tone := BRONZE if tint_color == Color.WHITE else tint_color
	var shape: String = ROWS[family][1]
	var length := 1.29 if shape in ["staff", "spear", "poleaxe"] else (.92 if shape == "broad" else .60)
	if family in ["dagger", "dual"]:
		length = .37
	match shape:
		"bow":
			_part(parent, Vector3.ZERO, Vector3(.085, .29, .089), GRIP)
		"crossbow", "device":
			_part(parent, Vector3(0,0,-.19), Vector3(.15,.14,.61), GRIP)
			_part(parent, Vector3(0,.055,-.29), Vector3(.17,.071,.36), STEEL)
			_part(parent, Vector3(0,.01,-.40), Vector3(.29,.09,.13), tone)
		"shield":
			_part(parent, Vector3(0,0,-.07), Vector3(.51,.60,.12), tone)
			_part(parent, Vector3(0,0,-.15), Vector3(.19,.21,.07), STEEL).rotation.z = PI * .25
		"focus", "vial", "throwing":
			_part(parent, Vector3(0,0,-.12), Vector3(.14,.19,.19), tone)
			if shape == "vial":
				_part(parent, Vector3(0,.11,-.12), Vector3(.075,.066,.081), GRIP)
			elif shape == "throwing":
				_part(parent, Vector3(0,.09,-.20), Vector3(.086,.26,.09), STEEL).rotation.x = .82
			else:
				_part(parent, Vector3(0,.057,-.19), Vector3(.11,.15,.12), STEEL).rotation.z = .58
		_:
			var blade := shape in ["blade", "foil", "broad"]
			_part(parent, Vector3(0,.06,0), Vector3(.09,.28,.09), GRIP)
			if blade:
				var wide := .062 if shape == "foil" else (.19 if shape == "broad" else .12)
				_part(parent, Vector3(0,.20,0), Vector3(wide + .10,.064,.12), tone)
				_part(parent, Vector3(0,.20 + length * .5,0), Vector3(wide,length,.055), STEEL)
			else:
				_part(parent, Vector3(0,.08 + length * .27,0), Vector3(.076,length,.073), GRIP)
				var bounds := Vector3(.33,.26,.16) if shape in ["axe","poleaxe"] else Vector3(.20,.28,.15)
				var head := _part(parent, Vector3(.085 if shape == "axe" else 0,.12 + length * .72,0), bounds, tone)
				head.rotation.z = .70 if shape in ["spear","staff"] else .0
			parent.rotation = Vector3(-.83, .16, -.30)

static func _signature(holder: Node3D, family: String, tint_color: Color) -> void:
	if family == "stellar_bow":
		for side: float in [-1.0, 1.0]:
			for index in 3:
				var seal := _part(holder, Vector3(0, side * (.16 + index * .107), -.073),
					Vector3(.062,.063,.052), tint_color.lightened(index * .075))
				seal.rotation.x = PI * .25
	else:
		for index in 4:
			var rune := _part(holder, Vector3(.0, .32 + index * .12, -.039), Vector3(.038,.053,.029), tint_color)
			rune.rotation.z = PI * .25
		if family == "tide_lance":
			for side: float in [-1, 1]:
				_part(holder, Vector3(side * .076, 1.10, 0), Vector3(.078,.22,.073), tint_color).rotation.z = side * -.51

static func install_ranged(holder: Node3D, family: String, pigment: Color) -> void:
	var mechanism := RangedMotion.new()
	mechanism.name = "Mecanismo"
	holder.add_child(mechanism)
	mechanism.build(family, BRONZE if pigment == Color.WHITE else pigment)

static func _part(parent: Node3D, at: Vector3, dims: Vector3, color: Color) -> MeshInstance3D:
	var node := Geo.new().box(parent, at, dims, color)
	node.material_override = Art.material(color, "metal" if color != GRIP else "wood")
	return node
