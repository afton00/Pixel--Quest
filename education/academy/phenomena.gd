extends RefCounted

const TOPICS := [
	["Força e energia", "Força (N)", 2.0, 20.0, 8.0, "Massa (kg)", 1.0, 10.0, 4.0],
	["Gravidade e trajetória", "Velocidade inicial (m/s)", 4.0, 16.0, 10.0, "Gravidade (m/s²)", 2.0, 16.0, 9.8],
	["Pressão", "Força (N)", 10.0, 100.0, 40.0, "Área (cm²)", 5.0, 60.0, 20.0],
	["Circuitos", "Tensão (V)", 1.0, 20.0, 8.0, "Resistência (Ω)", 1.0, 20.0, 4.0],
	["Engrenagens", "Dentes da motora", 8.0, 32.0, 16.0, "Dentes da movida", 8.0, 40.0, 24.0],
	["Algoritmos", "Passos adiante", 1.0, 8.0, 4.0, "Repetições", 1.0, 8.0, 4.0],
	["Astronomia", "Raio orbital (UA)", .5, 2.0, 1.0, "Inclinação (°)", 0.0, 45.0, 8.0],
	["Ecossistemas", "População inicial de presas", 6.0, 40.0, 24.0, "População inicial de predadores", 1.0, 20.0, 5.0],
	["Água e proporção", "Vazão (L/s)", 1.0, 10.0, 3.0, "Capacidade (L)", 5.0, 40.0, 18.0],
	["Materiais", "Massa (g)", 40.0, 250.0, 125.0, "Volume (cm³)", 50.0, 250.0, 160.0],
	["Mudanças de estado", "Energia fornecida (kJ/kg)", 20.0, 3200.0, 860.0, "Massa de água (kg)", .5, 2.5, 1.0],
]

static func duration(topic: int, a: float, b: float) -> float:
	match topic:
		1: return 2.0 * a * sin(PI / 4.0) / b
		5: return a * b + b
		6: return sqrt(a * a * a) * 5.0
		7: return 28.0
		8: return b / a
	return 4.0

static func read(topic: int, a: float, b: float, time: float, alternate: bool = false) -> Dictionary:
	match topic:
		0:
			var acceleration := a / b
			var speed := acceleration * time
			return {"x": .5 * acceleration * time * time, "v": speed, "acc": acceleration, "energy": .5 * b * speed * speed}
		1:
			var speed := a / sqrt(2.0)
			return {"x": speed * time, "y": maxf(0.0, speed * time - .5 * b * time * time)}
		2:
			return {"pressure": a / (b / 10000.0)}
		3:
			var equivalent := b * .5 if alternate else b * 2.0
			return {"resistance": equivalent, "current": a / equivalent, "power": a * a / equivalent}
		4:
			return {"ratio": a / b, "driver": time * TAU, "driven": -time * TAU * a / b}
		5:
			var instructions := roundi(a) + 1
			var steps := mini(floori(time), roundi(b) * instructions)
			var turns := floori(float(steps) / instructions)
			var position := Vector2.ZERO
			for index in turns:
				position += Vector2.RIGHT.rotated(float(index) * PI / 2.0) * a
			position += Vector2.RIGHT.rotated(float(turns) * PI / 2.0) * (steps % instructions)
			return {"position": position, "turns": turns, "step": steps}
		6:
			var period := sqrt(a * a * a)
			var angle := time / (5.0 * period) * TAU
			return {"period": period, "position": Vector3(cos(angle) * a, sin(angle) * a * sin(deg_to_rad(b)), sin(angle) * a * cos(deg_to_rad(b)))}
		7:
			var prey := a
			var predators := b
			for tick in floori(time * 4.0):
				var next_prey := prey + .25 * (.38 * prey * (1.0 - prey / 70.0) - .025 * prey * predators)
				predators = maxf(0.0, predators + .25 * (.012 * prey * predators - .23 * predators))
				prey = maxf(0.0, next_prey)
			return {"prey": prey, "predators": predators}
		8:
			return {"volume": minf(b, a * time), "fraction": clampf(a * time / b, 0.0, 1.0)}
		9:
			return {"density": a / b, "floats": a < b, "fraction": minf(a / b, 1.0)}
		10:
			# Enthalpy per kilogram from ice at −10 °C. Ambient pressure is 1 atm.
			var energy := a * clampf(time / 3.0, 0.0, 1.0)
			if energy < 20.9:
				return {"temperature": -10.0 + energy / 2.09, "solid": 1.0, "steam": 0.0, "energy": energy * b}
			if energy < 354.45:
				return {"temperature": 0.0, "solid": 1.0 - (energy - 20.9) / 333.55, "steam": 0.0, "energy": energy * b}
			if energy < 772.85:
				return {"temperature": (energy - 354.45) / 4.184, "solid": 0.0, "steam": 0.0, "energy": energy * b}
			var steam := clampf((energy - 772.85) / 2257.0, 0.0, 1.0)
			var temperature := 100.0 + maxf(0, energy - 3029.85) / 2.01
			return {"temperature": temperature, "solid": 0.0, "steam": steam, "energy": energy * b}
	return {}
