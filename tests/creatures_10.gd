extends SceneTree

const CreatureCatalog = preload("res://combat/creatures/catalog.tres")
const Rig = preload("res://combat/creatures/rig.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Items = preload("res://items/catalog.tres")
const Wildlife = preload("res://world/dungeons/wildlife_catalog.tres")
const Regions = preload("res://world/regions/catalog.tres")

var checks := 0
var failed := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", detail)

func verify() -> void:
	check(CreatureCatalog.definitions.size() >= 100 and CreatureCatalog.valid(), "catálogo com mais de cem definições válidas")
	var categories := {}
	var rewards := {}
	var geometries := {}
	var host := Node3D.new()
	root.add_child(host)
	var target := CharacterBody3D.new()
	host.add_child(target)
	for species in CreatureCatalog.definitions:
		categories[species.category] = true
		check(Items.find(species.material_item) != null and not rewards.has(species.material_item), species.id + " recompensa singular")
		check(species.rare_item.is_empty() or Items.find(species.rare_item) != null, species.id + " equipamento cadastrado")
		rewards[species.material_item] = true
		var rig := Rig.new()
		host.add_child(rig)
		rig.build(species)
		check(rig.skeleton.get_bone_count() >= 4 and rig.animation.get_animation_list().size() == Rig.CLIPS.size() and rig.animation.has_animation("distancia"),
			species.id + " possui esqueleto e clipes")
		var geometry := PackedStringArray()
		for index in rig.skeleton.get_bone_count():
			geometry.append(str(rig.skeleton.get_bone_rest(index)))
		for limb: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			geometry.append("%s %s %s %s" % [limb.mesh.get_class(), limb.position, limb.scale, limb.rotation])
		var key := "/".join(geometry).sha256_text()
		check(not geometries.has(key), species.id + " geometria distinta de " + String(geometries.get(key, "")))
		geometries[key] = species.id
		for pose: String in Rig.CLIPS:
			rig.pose(pose)
			rig.animation.advance(.10)
		rig.free()
		var unit := Enemy.new()
		host.add_child(unit)
		unit.setup(species, Vector3.ZERO, 1, false)
		var first: Dictionary = species.attacks[0]
		target.position = Vector3.BACK * (unit.attack_distance(first) * .92)
		unit._engage(target, .02)
		check(unit.state == Enemy.State.WINDUP and unit.pattern.shape == first.shape and unit.pattern.damage == first.damage,
			species.id + " inicia o preparo com o ataque de dados")
		unit.free()
	check(categories.size() == 15, "quinze categorias previstas")
	for habitat in Wildlife.habitats:
		check(Regions.region_at(habitat.at).id == habitat.region, "habitat colocado em região carregável")
		for id: String in habitat.species:
			check(CreatureCatalog.find(id) != null, id + " pode aparecer no habitat")
	host.free()
	print("Criaturas 10: %d/%d verificações" % [checks - failed, checks])
	quit(int(failed > 0))
