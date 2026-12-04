extends SceneTree

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var weather_script := load("res://world/regional_weather.gd") as Script
	check(weather_script != null and weather_script.can_instantiate(), "clima regional carregável")
	if weather_script == null or not weather_script.can_instantiate():
		quit(1)
		return
	var weather: Node3D = weather_script.new()
	var morning: Dictionary = weather.sample(300.0)
	for region: String in ["vale_mill_basin", "forest_deep_wood", "mountain_kingdom", "ancestral_marsh", "giants_canyon"]:
		var continuous := true
		for threshold in [180.0, 360.0, 540.0, 720.0]:
			var before: Dictionary = weather.sample_for(region, threshold - .01, 12.0)
			var after: Dictionary = weather.sample_for(region, threshold + .01, 12.0)
			for metric in ["fog", "wind", "rain", "shelter"]:
				continuous = continuous and absf(float(before[metric]) - float(after[metric])) < .004
		check(continuous, "transições meteorológicas contínuas em " + region)
	var rain: Dictionary = weather.sample(395.0)
	var mist: Dictionary = weather.sample(605.0)
	check(morning.weather == "breeze" and morning.hour == 10.0, "manhã com vento e hora contínua")
	check(rain.weather == "rain" and rain.event == "shelter" and rain.shelter == 1.0, "chuva desloca fauna e patrulheira para abrigo")
	check(mist.weather == "mist" and mist.event == "mist_watch" and mist.hour > 20.0, "vigília na neblina ao anoitecer")
	check(weather.sample(395.0) == rain, "relógio do servidor determina o mesmo evento para todos os observadores")
	check(weather.sample(720.0).hour == 0.0 and weather.sample(720.0).weather != weather.sample(0.0).weather,
		"hora reinicia com alternância de condições no dia seguinte")
	check(weather.sample(360.0).shelter < weather.sample(367.0).shelter and weather.sample(367.0).shelter < rain.shelter,
		"deslocamento para o abrigo progride após a mudança do tempo")

	var atmosphere := WorldEnvironment.new()
	var initial := Environment.new()
	initial.fog_density = 0.008
	atmosphere.environment = initial
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffd1a2")
	sun.light_energy = 0.88
	sun.rotation_degrees = Vector3(-49, -32, 0)
	root.add_child(atmosphere)
	root.add_child(sun)
	root.add_child(weather)
	weather.configure(atmosphere, sun)
	weather.update_view("primordial_forest", Vector3(2, 0, 82), 300.0, 0.016)
	var day_energy: float = sun.light_energy
	check(atmosphere.environment != initial and weather.get_child_count() > 0, "floresta ativa ambiente independente e efeitos próximos")
	var ranger: Node3D = weather.find_child("Patrulheira", true, false)
	var bird: Node3D = weather.find_child("Ave0", true, false)
	var deer: Node3D = weather.find_child("CervoDoMusgo", true, false)
	var lume: Node3D = weather.find_child("LumeDeResina", true, false)
	var rain_batch: MultiMeshInstance3D = weather.get_node("Chuva")
	check(ranger != null and ranger.global_position.distance_to(Vector3(0, 0, 83)) < 0.1, "patrulha em serviço junto da estação")
	check(bird != null and bird.position.y > 0.24 and deer != null and not rain_batch.visible, "fauna ocupa a clareira em tempo seco")
	var dry_lume := lume.position if lume != null else Vector3.ZERO
	var dry_glow := lume_glow(lume)
	check(lume != null and dry_lume.distance_to(Vector3(11.45, 0, 79.55)) < 0.9, "lume-de-resina circula o piso dos Arcos da Memória")
	weather.update_view("primordial_forest", Vector3(2, 0, 82), 395.0, 0.016)
	check(ranger != null and ranger.global_position.distance_to(Vector3(-3.6, 0, 84)) < 0.1, "patrulheira se recolhe sob o telhado")
	check(bird != null and bird.position.y < 0.20 and deer != null and is_equal_approx(deer.position.z, 71.1), "chuva interrompe voo e dispersa o cervo")
	check(rain_batch.visible and rain_batch.multimesh.visible_instance_count > 100, "chuva carrega lote visual limitado")
	check(lume != null and lume.position.distance_to(Vector3(8.90, 0, 79.75)) < 0.2 and lume.position.x < dry_lume.x - 1.3,
		"lume-de-resina fica sob o lintel durante a chuva")
	weather.update_view("primordial_forest", Vector3(0, 0, 83), 605.0, 0.016)
	check(sun.light_energy < day_energy and atmosphere.environment.fog_density > initial.fog_density, "noite mais escura com neblina")
	var dusk_lume := lume.position if lume != null else Vector3.ZERO
	check(lume_glow(lume) > dry_glow + 0.35, "núcleo de resina se ilumina ao anoitecer")
	weather.update_view("primordial_forest", Vector3(0, 0, 43), 605.0, 0.016)
	check(weather.find_child("Patrulheira", true, false) == null, "entidade distante é descarregada")
	check(weather.find_child("LumeDeResina", true, false) == null, "lume-de-resina é descarregado longe das ruínas")
	weather.update_view("primordial_forest", Vector3(12, 0, 79), 605.0, 0.016)
	var revisited: Node3D = weather.find_child("LumeDeResina", true, false)
	check(revisited != null and revisited != lume and revisited.position.is_equal_approx(dusk_lume),
		"lume retorna em estado determinístico, independente da posição e do histórico do cliente")
	weather.update_view("awakening_valley", Vector3.ZERO, 605.0, 0.016)
	check(atmosphere.environment != initial and not weather.get_node("FaunaETurno").visible,
		"o Vale tem iluminação própria sem fauna da floresta")
	weather.update_view("unknown", Vector3.ZERO, 605.0, 0.016)
	check(atmosphere.environment == initial and is_equal_approx(sun.light_energy, 0.88) and sun.light_color == Color("#ffd1a2"),
		"saída restaura a atmosfera original")
	check(weather.get_child_count() == 0 and weather.wind_strength == 0.0, "saída libera os nós e o vento local")
	weather.free()
	atmosphere.free()
	sun.free()
	print("Clima regional Etapa 05: %d/%d verificações passaram" % [checks - failures, checks])
	quit(int(failures != 0))

func lume_glow(actor: Node3D) -> float:
	if actor == null:
		return 0.0
	var core := actor.get_node("Nucleo") as MeshInstance3D
	var material := core.material_override as ShaderMaterial
	return material.get_shader_parameter("glow")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)
