extends Resource

@export var id: String
@export var title: String
@export var category: String
@export var habitat: String
@export_multiline var description: String
@export var body: String
@export var feature: String
@export var structure: int = 0
@export var pigment := Color.CORNFLOWER_BLUE
@export var mineral := Color.AQUAMARINE
@export var texture_family := "cliff"
@export var size: float = 1.0
@export var vitality: int = 45
@export var speed: float = 2.5
@export var sight: float = 7.0
@export var leash: float = 10.0
@export var behavior := "territorial"
@export var rank := "common"
@export var weakness := "fire"
@export var resistance := "ice"
@export var material_item: String
@export var rare_item: String
@export var experience: int = 12
@export var attacks: Array[Dictionary] = []

func modifier(element: String) -> float:
	if element == weakness:
		return 1.42
	if element == resistance:
		return .64
	return 1.0

func valid() -> bool:
	if id.is_empty() or title.is_empty() or habitat.is_empty() or vitality <= 0 or size <= 0 or weakness == resistance:
		return false
	if attacks.size() < 2 or material_item.is_empty() or speed <= 0 or leash < sight:
		return false
	for attack in attacks:
		if attack.get("shape", "") not in ["circle", "cone", "line", "ring", "rect", "cross"] or float(attack.get("windup", 0)) < .42:
			return false
		if int(attack.get("damage", 0)) <= 0 or float(attack.get("reach", 0)) <= 0:
			return false
	return true
