extends VBoxContainer

const Campus = preload("res://world/academy/layout.gd")
const Catalog = preload("res://world/regions/catalog.tres")
const Routes = preload("res://ui/journals/frontier_routes.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const MapView = preload("res://ui/valley_map.gd")
const CARTA = preload("res://assets/ui/chronicle/cartography.png")
const DEFAULT_REGIONS := ["valley", "road", "forest", "cistern"]
const PLANNED := [
	"Deserto das Civilizações", "Cidade dos Inventores", "Reino Vulcânico", "Arquipélago Perdido",
	"Cavernas Cristalinas", "Planícies Celestiais", "Capital da Sabedoria", "Bosque dos Elementos", "Terras Congeladas",
	"Reino Submerso", "Ilhas Flutuantes", "Fronteira Tecnológica",
	"Ruínas do Tempo", "Terras Corrompidas", "Santuário do Conhecimento",
]
var urban_ids := PackedStringArray()
var academy_at := -1
var chart: MapView
var selector: OptionButton
var details: Label
var art: TextureRect
var overview: Routes

func _ready() -> void:
	var tools := HBoxContainer.new()
	add_child(tools)
	selector = OptionButton.new()
	selector.accessibility_name = "Região do mapa"
	selector.fit_to_longest_item = false
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for label in ["Vale do Despertar", "Caminho dos Marcos", "Floresta Primordial", "Cisterna das Marés"]:
		selector.add_item(label)
	for id: String in Survey.IDS:
		selector.add_item(Survey.layout_for(id).title)
	for label in PLANNED:
		selector.add_item(label + " · Planejada")
	for region in Catalog.definitions:
		if region.city != null:
			urban_ids.append(region.id)
			selector.add_item(region.title)
	academy_at = selector.item_count
	selector.add_item(Campus.TITLE)
	selector.item_selected.connect(select)
	tools.add_child(selector)
	for step: float in [-.25, .25]:
		var button := Look.button("−" if step < 0 else "+")
		button.accessibility_name = "Diminuir zoom" if step < 0 else "Aumentar zoom"
		button.pressed.connect(change_zoom.bind(step))
		tools.add_child(button)
	var clear := Look.button("Remover marca")
	clear.pressed.connect(func() -> void:
		chart.pins.erase(chart.region_key())
		chart.refresh())
	tools.add_child(clear)
	var routes := Look.button("Rotas")
	routes.pressed.connect(show_routes)
	tools.add_child(routes)
	overview = Routes.new()
	add_child(overview)
	overview.selected.connect(focus_region)
	chart = MapView.new()
	chart.interactive = true
	add_child(chart)
	chart.custom_minimum_size = Vector2(350, 232)
	art = Look.image(CARTA, 194)
	add_child(art)
	details = Look.copy("", 14)
	add_child(details)
	select(0)

func change_zoom(step: float) -> void:
	if not chart.visible:
		return
	chart.zoom = clampf(chart.zoom + step, 1.0, 2.5)
	chart.refresh()

func focus_region(id: String) -> void:
	var index := academy_at if id == Campus.ID else DEFAULT_REGIONS.find(id)
	if index < 0 and id in Survey.IDS:
		index = DEFAULT_REGIONS.size() + Survey.IDS.find(id)
	if index < 0 and id in urban_ids:
		index = DEFAULT_REGIONS.size() + Survey.IDS.size() + PLANNED.size() + urban_ids.find(id)
	if index >= 0:
		selector.select(index)
		select(index)

func show_routes() -> void:
	art.hide()
	chart.hide()
	overview.show()
	details.text = "Linha contínua · Caminho a pé     Tracejada · Portal
Selecione uma área para abrir a carta. A ligação lilás indica viagem rápida."

func select(index: int) -> void:
	overview.hide()
	var frontier_index := index - DEFAULT_REGIONS.size()
	var in_frontier := frontier_index >= 0 and frontier_index < Survey.IDS.size()
	var planned_index := frontier_index - Survey.IDS.size()
	var urban_index := planned_index - PLANNED.size()
	var in_town := urban_index in range(urban_ids.size())
	chart.visible = index < DEFAULT_REGIONS.size() or in_frontier or in_town or index == academy_at
	art.visible = not chart.visible
	chart.center_offset = Vector2.ZERO
	chart.zoom = 1.0
	if index == academy_at:
		chart.region = Campus.ID
	elif in_frontier:
		chart.region = Survey.IDS[frontier_index]
	elif in_town:
		chart.region = urban_ids[urban_index]
	elif index < DEFAULT_REGIONS.size():
		chart.region = DEFAULT_REGIONS[index]
	else:
		details.text = "%s · Região planejada para o continente. A ilustração pertence ao acervo conceitual." % PLANNED[planned_index]
	update_legend()
	chart.refresh()

func update_legend() -> void:
	if not chart.visible:
		return
	if chart.region == Campus.ID:
		details.text = "Pontos claros · Bancadas    Ponto dourado · Regresso ao Vale"
	elif chart.region in urban_ids:
		var plan := Catalog.find(chart.region).city
		details.text = plan.culture + "\n● Estação Cívica   • Entrada de estabelecimento   ◆ Sua marca"
	elif chart.region in Survey.IDS and not chart.frontier_marks.has(Survey.discovery_key(chart.region)):
		details.text = "Território por descobrir · Visite a região para revelar o percurso e as paradas de campo."
	else:
		details.text = "Seta · Você   ◆ Missão   ● Descoberta   ● Portal   ◆ Sua marca\nClique para marcar. Arraste com o botão direito para mover a carta."

func sync(local: MapView) -> void:
	chart.walker = local.walker
	chart.facing = local.facing
	chart.companions = local.companions
	chart.cartography = local.cartography
	chart.spent_herbs = local.spent_herbs
	chart.field_notes = local.field_notes
	chart.frontier_marks = local.frontier_marks
	overview.receive(local.frontier_marks)
	update_legend()
	chart.pins = local.pins
	chart.quest_marker = local.quest_marker
	chart.refresh()
