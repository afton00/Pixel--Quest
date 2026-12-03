extends Control

const Campus = preload("res://world/academy/layout.gd")
const City = preload("res://world/cities/city_plan.gd")
const DungeonPlan = preload("res://world/dungeons/layout.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Frontier = preload("res://world/frontier/layout.gd")
const Coast = preload("res://world/cistern.gd")
const Vale = preload("res://world/awakening_valley.gd")
const Forest = preload("res://world/forest/primordial_layout.gd")
const Landmarks = preload("res://world/forest/primordial_landmarks.gd")
const South = preload("res://world/valley_south/route.gd")
const World = preload("res://world/exploration.gd")
const Catalog = preload("res://world/regions/catalog.tres")
const WATER := Color("#4d9dab")
const PATH := Color("#aa9066")
const MARKER := Color("#f4c976")
const PEOPLE := Color("#98e6cb")

var frontier: Frontier
var urban: City
var frontier_marks: Dictionary = {}
var walker := Vector3.ZERO
var facing := Vector3.FORWARD
var underground := false
var forest := false
var cartography := 0
var field_notes: Array = []
var companions: Array[Vector3] = []
var zoom := 1.0
var heading_up := false
var region := ""
var dungeon_slot := -1
var dungeon_stage := 0
var center_offset := Vector2.ZERO
var pins: Dictionary
var quest_marker: Variant
var interactive := false
var ink: Control
var chart := Rect2()
var display_region := ""
var displayed_frontier: Frontier
var focus_point := Vector2.ZERO
var map_offset := Vector2.ZERO
var map_scale := 1.0
var spent_herbs := 0

func _ready() -> void:
	custom_minimum_size = Vector2(166, 116)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	ink = Control.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink)
	ink.draw.connect(draw_map)
	resized.connect(refresh)

func region_key() -> String:
	if dungeon_slot >= 0:
		return "dungeon"
	if not region.is_empty():
		return region
	if Campus.EXTENT.has_point(xz(walker - Campus.ORIGIN)):
		return Campus.ID
	if urban != null:
		return urban.id
	if frontier != null:
		return frontier.id
	if forest:
		return "forest"
	if underground:
		return "cistern"
	return "road" if walker.z > 13.0 else "valley"

func refresh() -> void:
	if ink != null:
		ink.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		center_offset += event.relative
		refresh()
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				zoom = clampf(zoom + (.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -.15), 1.0, 2.5)
			MOUSE_BUTTON_LEFT:
				pins[region_key()] = chart.position + ((event.position - focus_point - center_offset) / zoom - map_offset) / map_scale
			_:
				return
		refresh()
		accept_event()

func project(point: Vector2) -> Vector2:
	return (point - chart.position) * map_scale + map_offset

func on_chart(point: Vector3) -> bool:
	return chart.has_point(xz(point))

func xz(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func path(points: Array, tint: Color, thickness: float) -> void:
	var projected := PackedVector2Array()
	for point: Vector2 in points:
		projected.append(project(point))
	ink.draw_polyline(projected, tint, thickness, true)

func dot(point: Vector3, tint: Color, radius: float = 3.1) -> void:
	var at := project(xz(point))
	ink.draw_circle(at, radius + 1.1, Color("#17242b"))
	ink.draw_circle(at, radius, tint)

func draw_map() -> void:
	display_region = region_key()
	displayed_frontier = frontier if frontier != null and frontier.id == display_region else Survey.layout_for(display_region)
	var definition := Catalog.find(display_region)
	var local_city: City = definition.city if definition != null else null
	if display_region == "dungeon":
		chart = Rect2(DungeonPlan.origin(dungeon_slot).x - 15.0, -77.0, 30.0, 92.0)
	elif display_region == Campus.ID:
		chart = Rect2(xz(Campus.ORIGIN) + Campus.EXTENT.position, Campus.EXTENT.size)
	elif local_city != null:
		chart = local_city.footprint()
		if local_city.style in ["port", "island"]:
			chart.size.y += 8
	elif displayed_frontier != null:
		chart = Rect2(displayed_frontier.origin, Vector2(displayed_frontier.extent))
	else:
		match display_region:
			"forest": chart = Rect2(-38, 36, 76, 80)
			"cistern": chart = Rect2(37, -13, 18, 26)
			"road": chart = Rect2(-13, 12, 26, 25)
			_: chart = Rect2(-17, -14, 34, 28)
	map_scale = minf(size.x / chart.size.x, size.y / chart.size.y)
	map_offset = (size - chart.size * map_scale) * .5
	ink.draw_rect(Rect2(Vector2.ZERO, size), Color("#101e25"))
	var yaw := 0.0
	focus_point = Vector2.ZERO
	var player := project(xz(walker))
	if heading_up and not facing.is_zero_approx():
		yaw = -atan2(facing.x, -facing.z) if not interactive else 0.0
	if not interactive and (zoom > 1.0 or heading_up):
		focus_point = size * .5 - player.rotated(yaw) * zoom
	ink.draw_set_transform(focus_point + center_offset, yaw, Vector2.ONE * zoom)
	var bounds := Rect2(map_offset, chart.size * map_scale)
	ink.draw_rect(bounds, Color("#233c37"))
	for index in range(1, 9):
		var grid := bounds.position + bounds.size * index / 9.0
		ink.draw_line(Vector2(grid.x, bounds.position.y), Vector2(grid.x, bounds.end.y), Color("#324840"), 1.0)
		ink.draw_line(Vector2(bounds.position.x, grid.y), Vector2(bounds.end.x, grid.y), Color("#324840"), 1.0)
	if display_region == "dungeon":
		draw_dungeon()
	elif display_region == Campus.ID:
		draw_campus()
	elif local_city != null:
		draw_city(local_city)
	elif displayed_frontier != null:
		draw_frontier(displayed_frontier)
	else:
		match display_region:
			"forest": draw_forest()
			"cistern": draw_cistern()
			"road": draw_road()
			_: draw_valley()
	for portal in Catalog.portals:
		if on_chart(portal.entrance):
			dot(portal.entrance, MARKER, 3.3)
	if quest_marker is Vector3 and on_chart(quest_marker):
		var tracked := project(xz(quest_marker))
		diamond(tracked, Color("#f6dca5"), 5)
	for member in companions:
		if on_chart(member):
			dot(member, Color("#a6a5f2"), 2.9)
	if pins.has(display_region):
		diamond(project(pins[display_region]), Color("#ea97ba"), 5)
	if on_chart(walker):
		var direction := xz(facing).normalized()
		if direction.is_zero_approx():
			direction = Vector2.UP
		ink.draw_circle(player, 6.25, Color("#19262c"))
		ink.draw_colored_polygon(PackedVector2Array([player + direction * 7.0,
			player + direction.rotated(2.48) * 5.0, player + direction.rotated(-2.48) * 5.0]), Color("#fff8dd"))
	ink.draw_set_transform(Vector2.ZERO)
	var heading := "↑" if heading_up and not interactive else "N"
	ink.draw_string(ThemeDB.fallback_font, Vector2(7, 17), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f0d7ab"))

func draw_city(city: City) -> void:
	var center := xz(city.center)
	for z: float in [-20.5, -11.8, 0.0, 11.8, 20.5]:
		path([center + Vector2(-24.7, z), center + Vector2(24.7, z)], PATH.darkened(.18), 2.0)
	for x: float in [-23.45, 0.0, 23.45]:
		path([center + Vector2(x, -21.4), center + Vector2(x, 21.4)], PATH.darkened(.14), 2.0)
	if city.style == "riverside":
		path([center + Vector2(0, 4), center + Vector2(0, 22)], WATER, 4.5)
		for z: float in [8.7, 14.16, 20.31]:
			path([center + Vector2(-1.5, z), center + Vector2(1.5, z)], PATH, 2.1)
	elif city.style in ["port", "island"]:
		var start := project(center + Vector2(-25, 22))
		ink.draw_rect(Rect2(start, Vector2(50, 8) * map_scale), WATER.darkened(.25))
		for x: float in [-9, 9]:
			path([center + Vector2(x, 22), center + Vector2(x, 29)], PATH, 3.4)
	for index in city.lots.size():
		var size := xz(city.dimensions(index))
		var start := project(center + xz(city.lot_origin(index)) - size * .5)
		var tint := city.roof.lightened(.18) if city.has_interior(index) else city.green
		ink.draw_rect(Rect2(start, size * map_scale), tint)
		if interactive:
			dot(city.doorstep(index), PEOPLE, 1.65)
	dot(city.center + City.DEPOT, MARKER)
	if interactive:
		name_at(center + xz(City.DEPOT), "Estação Cívica")

func name_at(point: Vector2, text: String) -> void:
	var at := project(point) + Vector2(7, -5)
	ink.draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color("#12232b"))
	ink.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e4d4ae"))

func diamond(at: Vector2, tint: Color, radius: float) -> void:
	ink.draw_colored_polygon(PackedVector2Array([at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius]), tint)

func draw_forest() -> void:
	# The lake's east and west bounds and connected streams come from the terrain layout.
	var outline := PackedVector2Array()
	for index in range(24):
		outline.append(project(Forest.LAKE + Vector2.from_angle(TAU * index / 24.0) * Forest.LAKE_RADIUS))
	ink.draw_colored_polygon(outline, WATER.darkened(.25))
	path(Forest.RIVER, WATER, 4.0)
	path(Forest.ROAD, PATH, 3.0)
	for trail: Array in [Forest.WEST_PATH, Forest.EAST_PATH]:
		path(trail, PATH.darkened(.18), 2.0)
	var ridge := PackedVector2Array()
	for point: Vector2 in Landmarks.RIDGE_TOP:
		ridge.append(project(point))
	ink.draw_colored_polygon(ridge, Color("#5d6663"))
	dot(World.STATION_AT, PEOPLE)
	if interactive:
		name_at(xz(World.STATION_AT), "Estação")
		name_at(Forest.LAKE, "Lago")
		name_at(Landmarks.RIDGE_CENTER, "Crista")
	for site in World.SITES:
		dot(site.position, PEOPLE if field_notes.has(site.id) else Color("#739187"), 2.7)

func draw_cistern() -> void:
	var corner := project(Vector2(38, -12))
	ink.draw_rect(Rect2(corner, project(Vector2(54, 12)) - corner), Color("#384958"))
	path([Vector2(38, Coast.LOCK.z), Vector2(44.4, Coast.LOCK.z)], PATH, 2.0)
	path([Vector2(47.6, Coast.LOCK.z), Vector2(54, Coast.LOCK.z)], PATH, 2.0)
	for valve in Coast.SWITCHES:
		dot(valve, PEOPLE)
	dot(Coast.BOSS, Color("#e6918c"))
	dot(Coast.CHEST, MARKER)

func draw_road() -> void:
	path(South.ROAD, PATH, 5.0)
	path(South.OVERLOOK, PATH.darkened(.24), 3.0)
	ink.draw_circle(project(Vector2(-10.26, 26.4)), 8, WATER.darkened(.25))

func draw_valley() -> void:
	var cottage := project(Vector2(-7.35, -9.2))
	var cottage_end := project(Vector2(-3.85, -6.5))
	ink.draw_rect(Rect2(cottage, cottage_end - cottage), Color("#866f62"))
	var market := project(Vector2(-5.13, -.35))
	var market_end := project(Vector2(-3.71, 1.33))
	ink.draw_rect(Rect2(market, market_end - market), Color("#916d66"))
	for at: Vector2 in Vale.TREE_SPOTS:
		ink.draw_circle(project(at), map_scale * .62, Color("#567352"), true, -1.0, true)
	ink.draw_circle(project(xz(Vale.DUMMY) + Vector2(0, .35)), map_scale * 2.44, Color("#786b56"))
	path([Vector2(-10.3, -14), Vector2(-10.3, 14)], WATER, 10.0)
	path([Vector2(0, 13), Vector2(0, -10), Vector2(-5, -8)], PATH, 5.0)
	path([Vector2(-17, 3.9), Vector2(-11.3, 3.9), Vector2(-7.6, 3.9), Vector2(-2.5, 1.8), Vector2(8, 1.8)], PATH, 3.0)
	path([Vector2(8, 1.8), Vector2(9.1, 5.95), Vector2(16.7, 5.95)], PATH, 2.8)
	dot(Vector3(15.4, 0, 5.95), MARKER, 2.1)
	for person in [Vale.GUIDE, Coast.MIRO, Coast.AYLA]:
		dot(person, PEOPLE)
	dot(Vale.VALVE, MARKER)
	for index in Coast.HERBS.size():
		var herb := Coast.HERBS[index]
		if (spent_herbs & (1 << index)) == 0 and walker.distance_squared_to(herb) < 16.0:
			dot(herb, Color("#93a95c"), 1.6)
	if interactive:
		name_at(xz(Vale.DUMMY), "Pátio")
		name_at(xz(Coast.PORTAL), "Arquivo")
		name_at(Vector2(9.4, 7.7), "Bairro do Canal →")
		name_at(xz(Coast.AYLA), "Hortas")
	if cartography > 0:
		for index in mini(Coast.MARKS.size(), cartography - 1):
			dot(Coast.MARKS[index], Color("#b8a47a"), 2.8)

func draw_frontier(area: Frontier) -> void:
	var at := project(area.origin)
	var far := project(area.origin + Vector2(area.extent))
	ink.draw_rect(Rect2(at, far - at), area.ground_color.darkened(.58))
	if interactive and not frontier_marks.has(Survey.discovery_key(area.id)) and not area.contains(walker):
		return
	for offset_y in range(8, area.extent.y, 8):
		for offset_x in range(8, area.extent.x, 8):
			var point := Vector2(offset_x, offset_y)
			var height := area.elevation(point)
			var fill := area.ground_color.darkened(.61 - clampf(height / 60.0, -.03, .29))
			var cell := project(area.origin + point - Vector2(4, 4))
			ink.draw_rect(Rect2(cell, Vector2.ONE * map_scale * 8.2), fill)
	if not area.watercourse.is_empty():
		draw_local_path(area.origin, area.watercourse, WATER.darkened(.10), 4.0)
		var shore := PackedVector2Array()
		for index in 22:
			shore.append(project(area.origin + area.pool + Vector2.from_angle(TAU * index / 22.0) * area.pool_radius))
		ink.draw_colored_polygon(shore, WATER.darkened(.27))
	draw_local_path(area.origin, area.main_road, PATH, 3.0)
	for trail in area.trails:
		draw_local_path(area.origin, trail, PATH.darkened(.31), 1.6)
	var step := int(frontier_marks.get(Survey.progress_key(area.id), 0))
	for index in area.stations.size():
		var point := area.world_at(area.stations[index])
		dot(point, PEOPLE if index < step else MARKER, 3.2)
		if interactive and index < 2:
			name_at(xz(point), ["Início", "Medição"][index])

func draw_local_path(origin: Vector2, points: PackedVector2Array, tint: Color, thickness: float) -> void:
	var placed: Array[Vector2] = []
	for point in points:
		placed.append(point + origin)
	path(placed, tint, thickness)


func draw_campus() -> void:
	var center := xz(Campus.ORIGIN)
	var waterline := project(center + Vector2(-69, -3.6))
	ink.draw_rect(Rect2(waterline, Vector2(138.0, 7.2) * map_scale), WATER)
	for sign: float in [-1, 1]:
		for z: float in [7.9, 17.75]:
			path([center + Vector2(-68, sign * z), center + Vector2(68, sign * z)], PATH, 2)
	for x: float in [-49, 0, 49]:
		path([center + Vector2(x, -4), center + Vector2(x, 4)], PATH, 3)
	for section: Array in Campus.PAVILIONS:
		var at: Vector2 = center + section[1] - Vector2(9.25, 6.8)
		ink.draw_rect(Rect2(project(at), Vector2(18.5, 13.6) * map_scale), Color(section[3]).darkened(.24))
	for index in Campus.STATIONS.size():
		dot(Campus.station(index), PEOPLE, 1.55)
	dot(Campus.RETURN_POST, MARKER, 3.1)
	if interactive:
		name_at(center + Vector2(-57, 14), "Jardim")
		name_at(center + Vector2(33.5, -11), "Observatório")
		name_at(center + Vector2(-12, 28), "Biblioteca")

func draw_dungeon() -> void:
	var x := DungeonPlan.origin(dungeon_slot).x
	var top := project(Vector2(x - 9, -76))
	var bottom := project(Vector2(x + 9, 14))
	ink.draw_rect(Rect2(top, bottom - top), PATH.darkened(.38))
	for index in DungeonPlan.GATES.size():
		var z: float = DungeonPlan.GATES[index]
		ink.draw_line(project(Vector2(x - 9, z)), project(Vector2(x + 9, z)), WATER if dungeon_stage > index else MARKER, 2.0)
	dot(Vector3(x, 0, DungeonPlan.LOBBY_RETURN.z), WATER)
	if dungeon_stage == 4:
		dot(Vector3(x, 0, DungeonPlan.CHEST.z), MARKER)
