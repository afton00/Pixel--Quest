extends Node3D
## Film inserts use campaign instruments and documents. They are local to the camera scene.

const Geo = preload("res://world/geometry.gd")
const Palette = preload("res://art/surfaces.gd")
const MINT := Color("#8dd5c2")
const PAPER := Color("#e8cc99")
const RUST := Color("#975d48")
const TINT := Color("#a68bc6")

# Stage props, lighting tint and movement come from each chapter's object of study.
const CHAPTERS := [
	["sluice", "#83ced2", -.18], ["map", "#e9bc84", .25],
	["gauge", "#7eb8e7", -.31], ["leaves", "#abda88", .12],
	["grain", "#d6ae64", .21], ["gears", "#e3a46e", -.22],
	["beam", "#d4caa8", -.13], ["compass", "#e0a879", .31],
	["scales", "#deb382", .16], ["strata", "#ce9b86", -.14],
	["calcite", "#a7e3d2", -.24], ["bottles", "#86c8d8", .22],
	["lantern", "#ffcb8a", .17], ["gnomon", "#eec497", -.23],
	["marker", "#83cbb6", .15], ["soil", "#bd9372", -.21],
	["program", "#9ddfc9", .28], ["records", "#e2ae87", -.17],
	["network", "#adc1ed", .19], ["archive", "#ffd39a", -.18],
]

const SIDE := {"collect": "records", "secret": "calcite", "experiment": "gauge", "build": "gears",
	"solve": "scales", "investigate": "map", "team": "network", "choice": "records", "explore": "compass"}

const EPISODES := {
	"field_amina": ["strata", "#c9a48f", -.24], "field_asilo": ["records", "#7bb3c6", .19],
	"field_breno": ["grain", "#b8bb74", -.17], "field_caio": ["lantern", "#ffc48c", .22],
	"field_custodia": ["records", "#cf9d82", -.19], "field_academia_dupla": ["network", "#87c6ae", .15],
	"field_amir": ["bottles", "#9ac4ce", -.25], "field_ayla": ["leaves", "#a6bf7f", .17],
	"field_caetano": ["grain", "#cab080", -.21], "field_celina": ["records", "#ddc29f", .18],
	"field_duet": ["calcite", "#93c4cb", -.14], "field_rafa": ["program", "#a9b9cb", .22],
	"field_ravi": ["strata", "#cf9279", -.24], "field_ivan": ["lantern", "#9ccad7", .23],
	"field_noemi": ["records", "#ccadc3", -.16], "field_otto": ["gears", "#d6a670", .16],
	"field_tiago": ["grain", "#e3bf86", -.18], "field_ramon": ["bottles", "#b7a8d9", .22],
	"field_mateus": ["compass", "#e6bd81", -.21], "field_odete": ["scales", "#d9b295", .20],
	"field_yuna": ["beam", "#b5bfad", -.23],
	"field_epilogo_custodia": ["lantern", "#e1b189", .26],
	"field_epilogo_reparacao": ["scales", "#ecca97", -.26],
	"field_epilogo_rede": ["archive", "#c4e4d1", .29],
}

var _geo := Geo.new()
var _piece: Node3D
var _move: AnimationPlayer
var _light: OmniLight3D

static func art_for(chapter: int, kind: String, episode := "") -> Array:
	if chapter in range(1, CHAPTERS.size() + 1):
		return CHAPTERS[chapter - 1]
	return EPISODES.get(episode, [SIDE.get(kind, "records"), "#d7b397", 0.0])

func build(art: Array, stage: int, conclusion: bool, toward: Vector3) -> void:
	var pigment := Color(art[1])
	_light = OmniLight3D.new()
	_light.position = Vector3(.04, 1.65, .26)
	_light.light_color = pigment
	_light.omni_range = 3.4
	_light.light_energy = .04
	add_child(_light)
	_piece = Node3D.new()
	_piece.name = "Objeto"
	_piece.position.y = .18
	add_child(_piece)
	var horizontal := toward.slide(Vector3.UP)
	if horizontal.length_squared() > .04:
		rotation.y = atan2(horizontal.x, horizontal.z)
	_box(self, Vector3(0, .10, 0), Vector3(.74, .14, .56), RUST.darkened(.28), "wood")
	var signature := String(art[0])
	match signature:
		"sluice", "bottles", "marker":
			for index in (3 if signature != "marker" else 2):
				var at := Vector3((index - 1) * .23, .04, .02)
				_box(_piece, at, Vector3(.17, .09, .27), pigment.darkened(.5), "metal")
				var height := .15 + index * .08
				_box(_piece, at + Vector3.UP * height * .5, Vector3(.096, height, .12), MINT, "crystal")
				if signature == "marker":
					_box(_piece, at + Vector3.UP * .26, Vector3(.026, .42, .035), PAPER, "wood")
		"map", "records", "archive":
			for index in range(3 if signature == "archive" else 2):
				var sheet := _box(_piece, Vector3(0, .04 + index * .026, 0), Vector3(.55, .028, .40), PAPER.darkened(.11 * index), "linen")
				sheet.rotation.y = -.16 + index * .18
			for index in 4:
				var line := _box(_piece, Vector3(-.11 + index * .06, .113, index * .042 - .09), Vector3(.23, .013, .018), RUST, "ink")
				line.rotation.y = -.40 if signature == "map" else 0.0
		"gauge", "compass", "gnomon":
			var face := _geo.cylinder(_piece, Vector3.UP * .073, .24, .08, pigment, 12)
			face.material_override = Palette.material(pigment, "metal")
			for index in 8:
				var axis := Vector3(cos(TAU * index / 8.0), 0, sin(TAU * index / 8.0))
				_box(_piece, axis * .184 + Vector3.UP * .126, Vector3(.031, .029, .026), PAPER, "metal")
			var needle := _box(_piece, Vector3.UP * (.16 if signature != "gnomon" else .21), Vector3(.028, .037, .28), RUST, "metal")
			needle.rotation = Vector3(.78 if signature == "gnomon" else .0, stage * .40, .0)
		"grain", "soil", "strata", "leaves":
			for index in 6:
				var at := Vector3((index % 3 - 1) * .18, .04 + absf(float(index - 3)) * .026, (index / 3 - .5) * .15)
				var fragment := _box(_piece, at, Vector3(.17, .07 + index * .030, .13), pigment.darkened(index * .067), "moss" if signature == "leaves" else "stone")
				fragment.rotation.y = index * .37
		"beam", "scales":
			_box(_piece, Vector3.UP * .19, Vector3(.058, .38, .065), RUST, "wood")
			var beam := _box(_piece, Vector3.UP * .31, Vector3(.57, .066, .06), pigment, "wood")
			beam.rotation.z = -.18 + stage * .04
			for side: float in [-1, 1]:
				_box(beam, Vector3(side * .25, -.083, 0), Vector3(.13, .12, .127), PAPER, "metal")
		"gears":
			for index in 2:
				var center := Vector3((index - .5) * .31, .14, .01)
				var wheel := _geo.cylinder(_piece, center, .145, .076, pigment, 8)
				for tooth in 8:
					var angle := tooth * TAU / 8.0
					_box(wheel, Vector3(cos(angle) * .143, 0, sin(angle) * .143), Vector3.ONE * .064, PAPER, "metal")
		"program", "network":
			for index in (5 if signature == "network" else 6):
				var angle := index * TAU / 5.0
				var point := Vector3(cos(angle) * .22, .079, sin(angle) * .18) if signature == "network" else Vector3((index % 3 - 1) * .16, .05, (index / 3 - .5) * .17)
				_box(_piece, point, Vector3(.086, .083, .084), TINT.lerp(MINT, index / 6.0), "metal")
				_box(_piece, point + Vector3.UP * .055, Vector3(.039, .028, .038), pigment, "crystal")
		"calcite", "lantern":
			for index in 3:
				var height := .30 + index * .11
				var shard := _geo.rock(_piece, Vector3((index - 1) * .15, height * .43, 0), Vector3(.12, height, .13), pigment)
				shard.material_override = Palette.material(pigment, "crystal", false, .72)
				shard.rotation.z = (index - 1) * .40
	_timeline(stage, conclusion, float(art[2]))

func _timeline(stage: int, conclusion: bool, angle: float) -> void:
	_move = AnimationPlayer.new()
	add_child(_move)
	var bank := AnimationLibrary.new()
	var clip := Animation.new()
	clip.length = 1.38 if conclusion else .96
	var u := (stage % 3 - 1) * .035
	var angles := Vector3(.0, angle * (1.4 if conclusion else .55), u)
	var values := [Vector3(.0, .06, .0), Vector3(.0, .25 + u, .0), Vector3(.0, .22, .0)]
	var points := [0.0, clip.length * .57, clip.length]
	_track(clip, ^"Objeto:position", points, values)
	_track(clip, ^"Objeto:rotation", points, [-angles * .70, angles, angles * .48])
	_track(clip, NodePath(String(_light.name) + ":light_energy"), points, [.04, .76 if conclusion else .42, .26])
	bank.add_animation(&"revelar", clip)
	_move.add_animation_library(&"", bank)
	_move.play(&"revelar")

static func _track(clip: Animation, path: NodePath, times: Array, values: Array) -> void:
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, path)
	clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	for index in times.size():
		clip.track_insert_key(track, times[index], values[index])

func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color, material: String) -> MeshInstance3D:
	var part := _geo.box(parent, at, size, tint)
	part.material_override = Palette.material(tint, material)
	return part
