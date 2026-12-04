extends RefCounted
## Additional geometry expresses the spell without changing its warning or area of damage.

const Geo = preload("res://world/geometry.gd")
const ATLAS = preload("res://assets/effects/school_glyphs.png")
const SHADER = preload("res://shaders/combat/school_glyph.gdshader")
const CELLS := {
	"fire": Vector2(0,0), "ice": Vector2(1,0), "lightning": Vector2(2,0), "water": Vector2(3,0),
	"earth": Vector2(0,1), "wind": Vector2(1,1), "arcane": Vector2(2,1), "astral": Vector2(3,1),
	"time": Vector2(0,2), "life": Vector2(1,2), "nature": Vector2(2,2), "protection": Vector2(3,2),
	"summon": Vector2(0,3), "area": Vector2(1,3), "slash": Vector2(2,3), "dissolve": Vector2(3,3),
}
static var _quad: QuadMesh

static func glyph(parent: Node3D, key: String, tint: Color, size: float, duration: float, angle := .0) -> void:
	if not CELLS.has(key):
		return
	if _quad == null:
		_quad = QuadMesh.new()
	var mark := MeshInstance3D.new()
	mark.mesh = _quad
	mark.position.y = .12
	mark.rotation = Vector3(-PI * .5, angle, .0)
	mark.scale = Vector3.ONE * size
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("atlas", ATLAS)
	material.set_shader_parameter("cell", CELLS[key])
	material.set_shader_parameter("tint", tint)
	mark.material_override = material
	parent.add_child(mark)
	var animation := mark.create_tween()
	animation.tween_method(func(phase: float) -> void:
		material.set_shader_parameter("age", phase)
		mark.scale = Vector3.ONE * size * lerpf(.79, 1.14, smoothstep(.0, 1.0, phase)), 0.0, 1.0, duration)
	animation.tween_callback(mark.queue_free)

const VARIANTS := {
	"fire": [5,Vector3(.093,.20,.09),1.6,.48],
	"ice": [6,Vector3(.102,.31,.081),.45,.54],
	"lightning": [5,Vector3(.071,.24,.067),2.1,.29],
	"water": [7,Vector3(.10,.065,.12),.99,.52],
	"earth": [4,Vector3(.15,.18,.14),.33,.56],
	"wind": [6,Vector3(.063,.063,.19),2.6,.42],
	"arcane": [4,Vector3(.089,.089,.089),.85,.49],
	"astral": [7,Vector3(.073,.076,.074),1.21,.55],
	"time": [9,Vector3(.060,.114,.054),.44,.62],
	"life": [5,Vector3(.075,.106,.071),.90,.55],
	"nature": [6,Vector3(.07,.136,.053),.57,.61],
}

static func create(parent: Node3D, school: String, mechanism: String, tint: Color, radius: float, quality: float) -> void:
	if not VARIANTS.has(school) or quality <= .35:
		return
	var row: Array = VARIANTS[school]
	var amount := maxi(3, roundi(row[0] * quality))
	var orbit := clampf(radius * .50, .35, 2.7)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint.lightened(.20)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var duration: float = row[3]
	for index in amount:
		var theta := float(index) * TAU / amount
		var direction := Vector3(sin(theta), 0, cos(theta))
		var size: Vector3 = row[1]
		var mark := Geo.new().box(parent, direction * orbit * .48 + Vector3.UP * .07, size, tint)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.material_override = material
		mark.rotation = Vector3(sin(theta) * .5, theta, .34)
		var spread := 1.28 if mechanism in ["barrier", "wall"] else 1.0
		var endpoint := direction.rotated(Vector3.UP, .28 * float(row[2])) * orbit * spread
		endpoint.y = float(row[2]) * (.24 + float(index % 2) * .11) + .06
		var tween := mark.create_tween().set_parallel()
		tween.tween_property(mark, "position", endpoint, duration).set_ease(Tween.EASE_OUT)
		tween.tween_property(mark, "rotation:y", .51 + theta + row[2], duration)
		tween.tween_property(mark, "scale", Vector3.ONE * .08, duration * .64).set_delay(duration * .35)
		tween.chain().tween_callback(mark.queue_free)
