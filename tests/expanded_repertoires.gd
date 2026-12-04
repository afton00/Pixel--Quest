extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Build = preload("res://characters/progression/character_build.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Work = preload("res://world/professions/catalog.gd")
const Habitat = preload("res://world/fauna/habitats.gd")
const Fauna = preload("res://world/fauna/ambient_rig.gd")
const Cinema = preload("res://world/campaign/cinematic.gd")
const Cuts = preload("res://world/campaign/cut_catalog.gd")
const Tools = preload("res://world/professions/tool_visuals.gd")
const Labor = preload("res://tools/animation_laboratory/subject.gd")
const Talk = preload("res://characters/npcs/profession_motion.gd")
const Store = preload("res://persistence/progress_store.gd")
const Progress = preload("res://persistence/session_progress.gd")
const Hero = preload("res://characters/explorer.gd")
const Lesson = preload("res://education/irrigation.gd")

var count := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, note: String) -> void:
	count += 1
	if not value:
		failures += 1
		printerr("FAIL: " + note)

func run() -> void:
	set_meta("nexoria_animation_demo", true)
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var session: Session = game.session
	session.set_physics_process(false)
	var actor := session.own_player()
	actor.position = session.dummy.position + Vector3(0,.05,-1.4)
	actor.heading = Vector3.BACK
	await physics_frame
	check(Classes.selectable_classes.size() == 10, "dez classes no catálogo de criação")
	var cue_history: Array[Dictionary] = []
	session.combat_visual.connect(func(data: Dictionary) -> void: cue_history.append(data))
	for id: String in Classes.selectable_classes.slice(3):
		var skills := Classes.find(id)
		check(skills.active_abilities.size() == 6 and skills.specializations.size() == 2, "barra e especializações: " + id)
		check(actor.progression.select_class(id), "seleção de " + id)
		actor.set_class_appearance(id)
		check(actor.skeleton.visual_slots.torso.has_node("ClassInsignia") and
			Weapons.ROWS.has(actor.weapon_family()), "visual e arma inicial em " + id)
		actor.experience = 200
		for slot in 6:
			actor.reset_vitals()
			actor.heading = Vector3.BACK
			actor.position = session.dummy.position + Vector3(0,.05,-1.4)
			actor.dash_left = 0.0
			session.dummy.assign_health(session.dummy.MAX_HEALTH)
			cue_history.clear()
			check(session.perform_advanced(1, 100 + slot), "%s executa %s sob autoridade" % [id, skills.active_abilities[slot].title])
			check(session.advanced.cooldown_left(actor, skills.active_abilities[slot].id) > 0.0
				and not session.perform_advanced(1, 100 + slot), "recarga impede repetição de %s" % skills.active_abilities[slot].id)
			check(actor.energy < actor.max_energy() or actor.mana < actor.max_mana(), "habilidade consome recurso real")
			check(not cue_history.is_empty() and cue_history[0].kind == "actor_pose", "ação publica pose")
			session.advanced.tick(session.players, .37)
			session.advanced.tick(session.players, .42)
		session.advanced.cancel_owned(actor)
		for spec in skills.specializations:
			check(actor.progression.learn(spec.required_talent, actor.missions, actor.experience), "talento de " + spec.id)
	var profiles := Labor.catalog(0)
	check(profiles.size() == 10, "as novas classes estão no laboratório")
	actor.position = Work.STATION + Vector3(0,.05,1.0)
	actor.velocity = Vector3.ZERO
	for index in Work.JOBS.size():
		var job: Array = Work.JOBS[index]
		for material: String in job[3]:
			if actor.bag.count(material) < int(job[3][material]):
				actor.bag.give(material, job[3][material])
		var amount := actor.bag.count(job[4])
		check(session.exp_action(Work.BEGIN, index) and session.workshop.busy(1), "preparo de " + String(job[1]))
		check(actor.actions.current_animation == &"oficio" and actor._held_tool != null
			and Tools.HANDLES.has(job[2]), "ferramenta 3D de " + String(job[1]))
		session.workshop.tick(session.players, Work.TIME * .6)
		check(actor.bag.count(job[4]) == amount, "sem produção antes da janela")
		session.workshop.tick(session.players, Work.TIME * .5)
		check(actor.bag.count(job[4]) == amount + 1 and actor.exploration.get("work_" + String(job[0]), 0) == 1,
			"produto e contagem de " + String(job[1]))
	var ore := actor.bag.count("work_ore")
	check(session.exp_action(Work.BEGIN, 0), "coleta pode recomeçar")
	actor.position += Vector3.RIGHT * 3.3
	session.workshop.tick(session.players, Work.TIME * 2)
	check(not session.workshop.busy(1) and actor.bag.count("work_ore") == ore, "sair da bancada cancela sem conceder item")
	check(not session.exp_action(Work.EQUIP, 0), "distância protege equipamento")
	actor.position = Work.STATION + Vector3(0,.05,1.0)
	for index in Weapons.ROWS.size():
		var family: String = Weapons.ROWS.keys()[index]
		var recipe := Weapons.materials_for(family)
		for id: String in recipe:
			if actor.bag.count(id) < recipe[id]:
				actor.bag.give(id, recipe[id] - actor.bag.count(id))
		check(session.exp_action(Work.FORGE, index), "receita de " + family)
		session.workshop.tick(session.players, Work.TIME * 1.1)
		check(actor.exploration.get("recipe_" + Weapons.item(family), 0) == 1, "primeira produção registra a receita de " + family)
		check(session.exp_action(Work.EQUIP, index) and actor.equipped_weapon() == family, "equipamento de " + family)
		var basic := session.advanced._skill_strike(actor, 1, actor.progression.ability("basic_attack"))
		check(is_equal_approx(basic.reach, float(Weapons.ROWS[family][3]))
			and is_equal_approx(basic.speed, float(Weapons.ROWS[family][6])), "alcance e velocidade de " + family)
	var saver := Progress.new()
	var test_save := "user://expanded-repertoire-test"
	var slot_key := "repertoires".sha256_text()
	saver.repository = Store.new(test_save)
	var lesson := Lesson.new()
	game.add_child(lesson)
	saver.mark(1)
	saver.capture(1, slot_key, actor, lesson)
	check(saver.flush() == OK, "grava classe, equipamento e ofícios")
	var restored := Hero.new()
	var reader := Progress.new()
	reader.repository = Store.new(test_save)
	reader.restore(slot_key, restored, null)
	check(restored.exploration.get("recipe_weapon_stellar_bow", 0) == 1, "receita registrada sobrevive à recarga do perfil")
	check(restored.progression.definition.id == "astral_weaver" and restored.equipped_weapon() == "stellar_bow"
		and restored.exploration.get("work_engineering") == 1, "restauração conserva dados novos")
	restored.free()
	var habitat := Habitat.new()
	root.add_child(habitat)
	habitat.update(Vector3(8, .04, 80), 290, 0.0)
	check(habitat._active.has("horse") and habitat._active.has("glider"), "fauna surge perto da rota real")
	habitat.update(Vector3(-26, .04, 51), 291, 0.0)
	check(habitat._active.has("fish") and habitat._active.has("otter") and not habitat._active.has("horse"), "lagoa e descarregamento")
	for id: String in Fauna.SPECIES:
		var model := Fauna.new()
		habitat.add_child(model)
		model.build(id)
		for pose: String in Fauna.POSES:
			check(is_finite(model.animate(.7, pose, .16)), "%s e pose %s" % [id, pose])
	var phases := 0
	for profession: String in Talk.ROUTINES:
		for index in Talk.ROUTINES[profession].size():
			phases += 1
			check(Talk.work_cycle(profession, 1.3, index).size() == 5, "etapa observável do ofício")
	print("Etapas de NPC exercitadas: %d" % phases)
	check(Cuts.SHOTS.size() == 11, "onze categorias de cinemática")
	for id: String in Cuts.SHOTS:
		game.saga_cinematic.play_scene(game.camera, actor.position, id, id, actor)
		check(game.saga_cinematic.active() and game.saga_cinematic.current_id == id, "câmera para " + id)
		game.saga_cinematic.stop()
		check(game.camera.current and not game.saga_cinematic.active(), "pular restaura câmera em " + id)
	root.remove_child(habitat)
	habitat.queue_free()
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("Repertórios ampliados: %d/%d verificações" % [count - failures, count])
	quit(int(failures > 0))
