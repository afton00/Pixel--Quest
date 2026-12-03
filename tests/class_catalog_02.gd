extends SceneTree

const Build = preload("res://characters/progression/character_build.gd")
const Journal = preload("res://quests/mission_journal.gd")

const CLASSES := {
	"guardian": ["Corte Ascendente", "Impacto de Escudo", "Investida", "Contra-Ataque", "Golpe Sísmico", "Fortaleza Ancestral"],
	"explorer": ["Disparo Preciso", "Flecha Perfurante", "Chuva de Flechas", "Armadilha Espinhosa", "Salto Evasivo", "Disparo Elemental"],
	"arcanist": ["Projétil Arcano", "Explosão Flamejante", "Muralha de Gelo", "Corrente Elétrica", "Barreira Arcana", "Tempestade Elemental"],
}
const MECHANICS := {
	"guardian": ["melee", "shield", "dash_hit", "counter", "quake", "fortress"],
	"explorer": ["projectile", "pierce", "volley", "trap", "evade", "elemental_arrow"],
	"arcanist": ["bolt", "burst", "wall", "chain", "barrier", "storm"],
}

var failures: int = 0

func _initialize() -> void:
	var build := Build.new()
	var missions := Journal.new()
	check(build.definition.id == "ash_warden", "kit inicial legado continua disponível")
	build.initialize(1)
	check(build.definition.id == "moss_scout", "segundo kit legado continua disponível")
	if build.has_method("select_class") and build.has_method("active_ability"):
		check_catalog(build)
		check_talent_restore(build, missions)
	else:
		check(false, "personagem pode selecionar uma classe com seis habilidades ativas")
	print("Etapa 02 / catálogo de classes: %d falhas" % failures)
	quit(int(failures > 0))

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func check_catalog(build: Build) -> void:
	var ids: Dictionary[String, bool] = {}
	for class_id: String in CLASSES:
		var selected: bool = build.call("select_class", class_id)
		check(selected, "classe selecionável: " + class_id)
		if not selected:
			continue
		check(build.definition.specializations.size() == 2, "duas especializações: " + class_id)
		check(build.definition.get("weapon_style") != "", "estilo de arma definido: " + class_id)
		for slot in range(6):
			var ability: Resource = build.call("active_ability", slot)
			check(ability != null and ability.title == CLASSES[class_id][slot], "habilidade na posição %d: %s" % [slot, class_id])
			if ability == null:
				continue
			check(ability.get("mechanic") == MECHANICS[class_id][slot], "mecânica da habilidade " + ability.id)
			check(not ids.has(ability.id), "ID exclusivo da habilidade " + ability.id)
			check(build.ability(ability.id) == ability, "habilidade consultável por ID")
			ids[ability.id] = true
		check(build.call("active_ability", -1) == null and build.call("active_ability", 6) == null, "posições fora da barra são inválidas")
		check(build.ability("basic_attack") != null and build.ability("dash") != null and build.ability("area_seal") != null, "comandos comuns continuam registrados")
	check(not build.call("select_class", "classe_desconhecida") and build.definition.id == "arcanist", "ID inválido preserva a classe selecionada")

func check_talent_restore(build: Build, missions: Journal) -> void:
	if not build.call("select_class", "guardian"):
		return
	var original: float = build.call("ability_value", "guardian_corte", "damage")
	check(not build.specialize("guardian_bastiao"), "especialização exige talento da sua trilha")
	check(not build.call("learn", "guardian_guarda_firme", missions, 200), "talento exige pré-requisito mesmo com XP suficiente")
	check(build.call("learn", "guardian_aco_temperado", missions, 0), "talento inicial pode ser aprendido")
	check(build.call("ability_value", "guardian_corte", "damage") > original, "talento aumenta o dano da habilidade")
	check(not build.call("learn", "guardian_guarda_firme", missions, 79), "XP abaixo do limiar impede aprendizado")
	check(build.call("learn", "guardian_guarda_firme", missions, 80), "pré-requisito e XP liberam o talento")
	check(build.specialize("guardian_bastiao"), "talento de trilha libera sua especialização")
	var raw := {"class": "guardian", "specialization": "guardian_bastiao", "talents": PackedStringArray([
		"guardian_muralha_viva", "explorer_pontaria", "guardian_guarda_firme", "guardian_aco_temperado", "guardian_aco_temperado"])}
	build.call("restore", raw, missions, false, 160)
	check(build.specialization != null and build.specialization.id == "guardian_bastiao", "restauração resolve especialização após o pré-requisito")
	check(build.encode().talents == PackedStringArray(["guardian_aco_temperado", "guardian_guarda_firme", "guardian_muralha_viva"]), "restauração ordena dependências e descarta IDs inválidos ou duplicados")
	build.call("restore", raw, missions, false, 79)
	check(build.specialization == null and build.encode().talents == PackedStringArray(["guardian_aco_temperado"]), "restauração revalida XP e especialização")
	build.initialize(0)
	missions.set_stage("archive_water", 3)
	build.call("restore", null, missions, true, 0)
	check(build.has_talent("trail_step"), "indicador antigo restaura Passo da Trilha")
