extends Node

signal changed

const DEMAND := Vector2i(1, 2)

var stage: int = 0
var flow := Vector2i.ZERO
var completed: bool = false
var feedback: String = ""

func budget() -> int:
	return 12 if stage == 0 else 18

func adjust(channel: int, change: int) -> bool:
	if completed or channel < 0 or channel > 1:
		return false
	var updated := clampi(flow[channel] + clampi(change, -18, 18), 0, budget() - flow[1 - channel])
	if flow[channel] == updated:
		return false
	flow[channel] = updated
	feedback = ""
	changed.emit()
	return true

func try_flow() -> bool:
	if completed:
		return false
	var total := flow.x + flow.y
	if total < budget():
		feedback = "Ainda restam %d L/min no reservatório. Use toda a vazão disponível antes de testar." % (budget() - total)
	elif flow.y * DEMAND.x != flow.x * DEMAND.y:
		feedback = "Na Horta da Trilha há o dobro de canteiros. Para dar a mesma água a cada canteiro, envie o dobro da vazão para lá."
	elif stage == 0:
		stage = 1
		flow = Vector2i.ZERO
		feedback = "Funcionou! Agora chegam 18 L/min. Mantenha a mesma proporção com a nova vazão."
		changed.emit()
		return true
	else:
		completed = true
		feedback = "Irrigação restaurada. Cada canteiro recebe 6 L/min. A trilha do arquivo está aberta!"
		changed.emit()
		return true
	changed.emit()
	return false

func receive_state(stage_index: int, channel_flow: Vector2i, repaired: bool, explanation: String) -> void:
	stage = stage_index
	flow = channel_flow
	completed = repaired
	feedback = explanation
	changed.emit()
