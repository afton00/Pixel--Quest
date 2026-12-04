extends CharacterBody3D

const Build = preload("res://characters/progression/character_build.gd")
const Journal = preload("res://quests/mission_journal.gd")
const Bag = preload("res://items/bag.gd")
const Rig = preload("res://characters/explorer_rig.gd")
const WeaponTrail = preload("res://art/weapon_trail.gd")
const WorkTools = preload("res://world/professions/tool_visuals.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Appearance = preload("res://characters/appearance.gd")
const HeroAssets = preload("res://characters/hero_assets.gd")
const HeroMotion = preload("res://characters/animation/hero_motion.gd")
const WeaponPoses = preload("res://characters/animation/weapon_poses.gd")
const Spells = preload("res://characters/animation/spell_motion.gd")
const AbilityPoses = preload("res://characters/animation/ability_poses.gd")
const TrailMount = preload("res://characters/trail_mount.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const Profiles = preload("res://characters/profiles.gd")
const Geo = preload("res://world/geometry.gd")
const SPEED: float = 5.4
const DASH_SPEED: float = 11.5
const DASH_LENGTH: float = 0.18

var heading := Vector3.FORWARD
var health: int = 100
var alias: String = Profiles.FALLBACK
var kit: int = 0
var experience: int = 0
var missions := Journal.new()
var quest_stage: int:
	get:
		return missions.stage("archive_water")
	set(value):
		missions.set_stage("archive_water", value)
var progression := Build.new()
var trail_step: bool:
	get:
		return progression.has_talent("trail_step")
	set(value):
		progression.sync_talent("trail_step", value)
var bells_completed: bool:
	get:
		return missions.stage("bell_vigil") == 2
	set(value):
		missions.set_stage("bell_vigil", 2 if value else 0)
var bag := Bag.new()
var campaign_choices: Dictionary = {}
var exploration: Dictionary[String, int] = {}
var appearance := PackedInt32Array()
var _show_tide_charm: bool
var mounted: bool = false
var mount_model: TrailMount
var energy: float = 100.0
var mana: float = 80.0
var replica_vitals := Vector3.ZERO
var magic_cooldown: float = 0.0
var guarding: bool = false
var sprinting: bool = false
var torso_mesh: MeshInstance3D
var cape_mesh: MeshInstance3D
var weapon_socket: Node3D
var shield_socket: Node3D
var weapon: MeshInstance3D
var shield: MeshInstance3D
var visual_class: String = ""
var _replica_weapon := ""
var _held_tool: Node3D
var _saddle_blend := 0.0
var _mount_approach := 0.0
var actions: AnimationPlayer
var pose_weight: float = 0.0
var pose_combo: int = 1
var pose_variant: StringName
var visual_wind := 0.0
var secondary_motion := 1.0
var _gait_direction := Vector3.BACK
var _pace_change := 0.0
var _reaction := 0.0
var _reaction_side := 1.0
var _charge_fade_weight: float
var _last_stride_at := Vector3.ZERO
var _ground_heights := Vector2.ZERO
var _foot_offsets := Vector2.ZERO
var _fall_time := 0.0
var _grounded_once := false
var _descent := 0.0
var _off_balance := 0.0
var _pendulum: Node3D
var _visual_pause := 0.0
var _pose_speed := 1.0
var _trail: WeaponTrail
var _ranged_motion: Weapons.RangedMotion
var smoothed_motion: float = 0.0
var idle_time: float = 0.0
var guard_weight: float = 0.0
var dash_left: float = 0.0
var dash_cooldown: float = 0.0
var attack_cooldown: float = 0.0
var combat_dash_speed: float = 0.0
var combat_move_factor: float = 1.0
var dash_direction := Vector3.FORWARD
var motion: float = 0.0
var replica_position := Vector3.ZERO
var replica_heading := Vector3.FORWARD
var visuals: Node3D
var skeleton: Rig
var stride: float = 0.0
var label: Label3D
var ring: MeshInstance3D

func restore_bag(state: Dictionary) -> void:
	var before := equipped_weapon()
	bag.restore(state)
	if before != equipped_weapon():
		_refresh_hero_model()
	set_tide_charm_appearance(bag.charm)
	# Legacy snapshots and files expose expedition stages through the bag.
	missions.set_stage(Bag.CARTOGRAPHY.id, bag.map_stage)
	missions.set_stage(Bag.CISTERN_MISSION.id, int(bag.cleared))

func model_family() -> String:
	if visual_class in Appearance.CLASS_MODELS or Weapons.COSTUMES.has(visual_class):
		return visual_class
	if not appearance.is_empty():
		return "explorer" if kit == 1 else "guardian"
	return ""

func equipped_weapon() -> String:
	return Weapons.family_for_item(bag.equipped_item("weapon"))

func weapon_family() -> String:
	var equipped := _replica_weapon if not _replica_weapon.is_empty() else equipped_weapon()
	return Weapons.default_for(visual_class) if equipped.is_empty() else equipped

func refresh_equipment() -> void:
	_refresh_hero_model()

func apply_weapon_style(value: String) -> void:
	var family := value if Weapons.ROWS.has(value) else ""
	if _replica_weapon != family:
		_replica_weapon = family
		refresh_equipment()

func restore_appearance(raw: Variant) -> void:
	if Appearance.valid(raw) and appearance != raw:
		appearance = raw.duplicate()
		_refresh_hero_model()

func set_tide_charm_appearance(enabled: bool) -> void:
	if _show_tide_charm != enabled:
		_show_tide_charm = enabled
		if skeleton != null:
			HeroAssets.show_tide_charm(skeleton.visual_slots, enabled)

func restore_exploration(raw: Variant) -> void:
	exploration.clear()
	if raw is Dictionary:
		for key: Variant in raw:
			if key is String and not key.is_empty() and raw[key] is int and raw[key] > 0:
				exploration[key] = raw[key]

func set_mounted(enabled: bool) -> void:
	if mounted == enabled:
		return
	mounted = enabled
	if visuals == null:
		return
	if enabled and mount_model == null:
		mount_model = TrailMount.new()
		visuals.add_child(mount_model)
		mount_model.build()
	if mount_model != null and enabled:
		_mount_approach = 1.0
		mount_model.position = Vector3(1.24, 0, .78)
		mount_model.show()
	elif not enabled:
		_mount_approach = .0
	_show_equipped_weapons()
	if label != null:
		label.position.y = 3.07 if enabled else 2.19

func max_health() -> int:
	return maxi(1, roundi(replica_vitals.x if replica_vitals.x > 0.0 else progression.attribute("max_health", 100.0)))

func max_mana() -> float:
	return replica_vitals.y if replica_vitals.y > 0.0 else maxf(1.0, progression.attribute("max_mana", 80.0))

func max_energy() -> float:
	return replica_vitals.z if replica_vitals.z > 0.0 else maxf(1.0, progression.attribute("max_energy", 100.0))

func reset_vitals() -> void:
	health = max_health()
	mana = max_mana()
	energy = max_energy()

func setup(draw: bool) -> void:
	reset_vitals()
	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.65
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.825
	add_child(collider)
	if draw:
		build_model()

func simulate(input: Vector2, delta: float) -> void:
	dash_cooldown = maxf(0, dash_cooldown - delta)
	magic_cooldown = maxf(0, magic_cooldown - delta)
	mana = minf(max_mana(), mana + progression.attribute("mana_regen", 7.0) * delta)
	energy = minf(max_energy(), energy + progression.attribute("energy_regen", 24.0) * delta)
	attack_cooldown = maxf(0, attack_cooldown - delta)
	var direction := Vector3(input.x, 0, input.y)
	if direction.length_squared() > 0.01 and dash_left <= 0 and not guarding:
		heading = direction.normalized()
	var speed := progression.attribute("speed", SPEED) * combat_move_factor
	if mounted:
		speed *= 1.65
	elif guarding:
		speed *= 0.48
	elif sprinting:
		speed *= 1.32
	if dash_left > 0:
		dash_left -= delta
		direction = dash_direction
		speed = combat_dash_speed if combat_dash_speed > 0.0 else progression.attribute("dash_speed", DASH_SPEED)
	else:
		combat_dash_speed = 0.0
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.5 if is_on_floor() else velocity.y - 24.0 * delta
	move_and_slide()
	if is_on_floor():
		_grounded_once = true
	_descent = _descent + delta if _grounded_once and not is_on_floor() and velocity.y < -2.8 else 0.0
	motion = clampf(Vector2(get_real_velocity().x, get_real_velocity().z).length() / SPEED, 0.0, 1.30)

func airborne_strike_available() -> bool:
	return _descent >= .065 and not mounted and not is_on_floor()

func dash() -> bool:
	var skill := progression.ability("dash")
	if skill == null:
		return false
	var cost := maxf(0.0, progression.attribute("dash_cost", skill.cost))
	if dash_cooldown > 0.0 or energy < cost:
		return false
	energy -= cost
	combat_dash_speed = 0.0
	dash_direction = heading
	dash_left = progression.attribute("dash_duration", DASH_LENGTH)
	dash_cooldown = skill.cooldown
	return true

func _physics_process(delta: float) -> void:
	if is_instance_valid(mount_model) and mount_model.visible:
		mount_model.sample_ground(get_world_3d().direct_space_state, delta)
	if skeleton == null or mounted:
		_ground_heights = Vector2.ZERO
		return
	var space := get_world_3d().direct_space_state
	for side in 2:
		var ankle := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.legs[side].z).origin)
		ankle.y = global_position.y
		var ray := PhysicsRayQueryParameters3D.create(ankle + Vector3.UP * .24, ankle - Vector3.UP * .38, collision_mask)
		var hit := space.intersect_ray(ray)
		_ground_heights[side] = clampf(float(hit.position.y) - ankle.y, -.17, .18) if not hit.is_empty() and hit.normal.y > .64 else 0.0

func pause_visual(seconds: float) -> void:
	if actions != null:
		_visual_pause = maxf(_visual_pause, clampf(seconds, 0.0, .085))
		actions.speed_scale = 0.0

func show_weapon_trail(tint: Color) -> void:
	if skeleton == null or mounted or is_instance_valid(_held_tool):
		return
	var family := Weapons.base_family(weapon_family())
	var profile: Array = Weapons.ROWS.get(family, [])
	if profile.is_empty() or profile[6] > 0.0:
		return
	var hand: Node3D = skeleton.visual_slots.left_hand if family == "shield" else skeleton.visual_slots.right_hand
	var held := hand.get_node_or_null("HeroPiece") as Node3D
	var tip := Vector3(0, .77, 0)
	if held == null:
		held = weapon_socket
	else:
		match family:
			"shield": tip = Vector3(0, .19, -.14)
			"dagger", "dual": tip.y = .55
			"greatsword": tip.y = 1.09
			"spear", "halberd": tip.y = 1.22
			"relic": tip = Vector3(0, .08, -.28)
	if not is_instance_valid(_trail):
		_trail = WeaponTrail.new()
		_trail.top_level = true
		add_child(_trail)
		_trail.global_transform = Transform3D.IDENTITY
	_trail.begin(held, tip, tint)

func _process(delta: float) -> void:
	if visuals == null:
		return
	if _visual_pause > 0.0:
		_visual_pause = maxf(0.0, _visual_pause - delta)
		if _visual_pause > 0.0:
			return
		actions.speed_scale = _pose_speed
		_last_stride_at = global_position
	var desired_yaw := atan2(-heading.x, -heading.z)
	visuals.rotation.y = lerp_angle(visuals.rotation.y, desired_yaw, 1.0 - exp(-19.0 * delta))
	var offset := global_position - _last_stride_at
	_last_stride_at = global_position
	if offset.length_squared() > 1.0 or mounted:
		_fall_time = 0.0
	elif offset.y < -2.6 * delta:
		_fall_time += delta
	else:
		if _fall_time > .09 and is_on_floor() and not actions.is_playing():
			play_pose(&"pouso")
		_fall_time = 0.0
	_foot_offsets = _foot_offsets.lerp(_ground_heights, 1.0 - exp(-22.0 * delta))
	var slope := clampf((_foot_offsets.y - _foot_offsets.x) * 3.4, -.78, .78)
	var balance := slope + _pace_change * .23
	_off_balance = lerpf(_off_balance, balance, 1.0 - exp(-9.0 * delta))
	if is_instance_valid(_pendulum):
		_pendulum.rotation.z = sin(idle_time * 7.7) * (.031 + visual_wind * .13) * secondary_motion + _off_balance * .29
		_pendulum.rotation.x = smoothed_motion * -.23 + sin(idle_time * 8.4) * smoothed_motion * .10
	var travel := Vector3(offset.x, 0, offset.z)
	var step := travel.length()
	if step <= .72:
		stride += step
		if step > .001:
			_gait_direction = visuals.global_basis.inverse() * -travel / step
	else:
		_gait_direction = Vector3.BACK
	_pace_change = lerpf(_pace_change, motion - smoothed_motion, 1.0 - exp(-9.0 * delta))
	smoothed_motion = lerpf(smoothed_motion, motion, 1.0 - exp(-13.0 * delta))
	idle_time += delta
	_reaction = move_toward(_reaction, 0.0, delta * 4.8)
	guard_weight = lerpf(guard_weight, 1.0 if guarding else 0.0, 1.0 - exp(-16.0 * delta))
	_apply_visual_pose(delta)
	if ring != null:
		ring.scale.x = 1.0 + pose_weight * 0.10 + guard_weight * 0.13
		ring.scale.z = ring.scale.x

func _apply_visual_pose(delta: float) -> void:
	var pose := actions.current_animation
	if pose != &"oficio" and is_instance_valid(_held_tool):
		_clear_tool()
	var phase := 0.0
	var weight := clampf(pose_weight, 0.0, 1.0)
	if pose != &"":
		var timing: Vector2 = HeroMotion.CLIPS[pose]
		phase = minf(actions.current_animation_position / timing.x, 1.0)
	elif _charge_fade_weight > 0.0:
		_charge_fade_weight = move_toward(_charge_fade_weight, 0.0, delta / .16)
		pose = &"carga"
		phase = 1.0
		weight = _charge_fade_weight
	var style := model_family()
	skeleton.locomotion(stride, 0.0 if mounted else smoothed_motion, idle_time, pose,
		weight, guard_weight, style, phase, pose_combo, pose_variant, _gait_direction,
		angle_difference(visuals.rotation.y, atan2(-heading.x, -heading.z)), _pace_change, visual_wind,
		secondary_motion, _reaction * _reaction_side, float(get_instance_id() % 19), _foot_offsets, _off_balance)
	if is_instance_valid(_ranged_motion):
		_ranged_motion.animate(pose, phase, weight, idle_time)
	var approaching := mounted and _mount_approach > .0
	_mount_approach = move_toward(_mount_approach, .0, delta * (2.5 + smoothed_motion * 1.1))
	_saddle_blend = move_toward(_saddle_blend, 1.0 if mounted and not approaching else 0.0, delta * 4.2)
	var seated := smoothstep(0.0, 1.0, _saddle_blend)
	if mount_model != null:
		var approach := smoothstep(.0, 1.0, _mount_approach)
		var departure := (1.0 - seated) * .94 if not mounted else .0
		mount_model.position = Vector3(1.24 * approach + departure, .0, .78 * approach)
		mount_model.rotation.y = -.74 * approach + departure * .38
		var turn := angle_difference(visuals.rotation.y, desired_yaw_for_mount())
		var elevation := mount_model.animate(delta, maxf(smoothed_motion * seated, .72 if approaching else .0),
			visual_wind * secondary_motion, turn)
		skeleton.position.y = (.53 + elevation) * seated
		skeleton.position.x = sin(PI * seated) * -.20
		skeleton.rotation = mount_model.incline() * seated * .59
		if seated > 0.0:
			skeleton.riding_pose(stride, smoothed_motion, seated)
		mount_model.visible = mounted or seated > 0.0

func desired_yaw_for_mount() -> float:
	return atan2(-heading.x, -heading.z)

func projectile_origin(fallback: Vector3) -> Vector3:
	var base := Weapons.base_family(weapon_family())
	if skeleton == null or mounted or base not in ["bow", "crossbow", "throwing", "staff", "vial", "focus", "device"]:
		return fallback
	_apply_visual_pose(0.0)
	var hand := skeleton.shield_hand if base == "bow" else skeleton.sword_hand
	var wrist := skeleton.get_bone_global_pose(hand.bone_idx)
	var point := skeleton.to_global(wrist * Vector3(0, 0, -.18))
	if is_instance_valid(_ranged_motion):
		skeleton.force_update_all_bone_transforms()
		point = _ranged_motion.muzzle.global_position
	# Keep interpolation from placing the projectile behind the chest on turning or delayed snapshots.
	return point if point.distance_squared_to(fallback) <= 2.25 else fallback

func pose_attack() -> void:
	play_pose(&"golpe", 0.0, 1, true)

func play_pose(action: StringName, phase: float = 0.0, combo: int = 1, contact: bool = false,
		variant: StringName = &"", reaction_side: float = 1.0, tempo: float = 1.0) -> void:
	if actions == null:
		return
	if action == &"encerrar_oficio":
		if actions.current_animation == &"oficio":
			actions.stop()
			pose_weight = 0.0
		_clear_tool()
		return
	if action == &"oficio" and WorkTools.HANDLES.has(variant):
		_clear_tool()
		var regions: Resource = load("res://world/regions/catalog.tres")
		var region: Resource = regions.region_at(global_position)
		_held_tool = WorkTools.new_tool(skeleton.sword_hand, variant, region.id)
		_show_equipped_weapons()
	if action == &"cancelar_ataque":
		if actions.current_animation in [&"golpe", &"finalizacao", &"arco", &"selo", &"golpe_aereo", &"suprema", &"interagir"]:
			actions.stop()
			pose_weight = 0.0
		return
	if action == &"cancelar_carga":
		if actions.current_animation == &"carga":
			_charge_fade_weight = clampf(pose_weight, 0.0, 1.0)
			actions.stop()
			pose_weight = 0.0
		return
	if not HeroMotion.CLIPS.has(action):
		return
	if action == &"bloqueio":
		_reaction = .38
		_reaction_side = clampf(reaction_side, -1.0, 1.0)
	if action in [&"dano", &"dano_costas"]:
		_reaction = .74
		_reaction_side = clampf(reaction_side, -1.0, 1.0)
		# Light hits add a recoil without replacing an action still in flight.
		if actions.is_playing() and actions.current_animation not in [&"dano", &"dano_costas", &"gesto", &"interagir", &"pouso"]:
			return
	_charge_fade_weight = 0.0
	pose_variant = variant if AbilityPoses.PAIRS.has(variant) or WeaponPoses.accepts(variant) or Spells.recognizes(variant) else &""
	pose_combo = clampi(combo, 1, 3)
	var timing: Vector2 = HeroMotion.CLIPS[action]
	var start := timing.y if contact else timing.x * clampf(phase, 0.0, 0.99)
	_pose_speed = clampf(tempo, .45, 3.25)
	actions.speed_scale = _pose_speed if _visual_pause <= 0.0 else 0.0
	actions.play(action)
	actions.seek(start, true)

func react_pose_active() -> bool:
	return actions != null and actions.current_animation in [&"dano", &"dano_costas", &"derrota", &"atordoado", &"bloqueio", &"guarda_quebrada", &"aparo", &"contra"]

func take_damage(amount: int, use_legacy_guard: bool = true) -> void:
	if use_legacy_guard and guarding and energy >= 12:
		energy -= 12.0
		amount = maxi(1, int(amount * 0.25))
	health = maxi(0, health - amount)
	play_pose(&"derrota" if health == 0 else &"dano")

func set_tag(title: String, own: bool) -> void:
	if visuals == null:
		return
	if label == null:
		label = Geo.marker(self, Vector3(0, 3.07 if mounted else 2.19, 0), title, Color("#fff1bc"))
	label.text = title
	label.visible = not own
	if own and ring == null:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.43
		mesh.outer_radius = 0.49
		mesh.rings = 24
		mesh.ring_segments = 6
		var g := Geo.new()
		ring = g.put(self, Vector3(0, 0.062, 0), mesh, Color("#c38e66"))
		ring.scale.y = 0.18
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_model() -> void:
	visuals = Node3D.new()
	visuals.rotation.y = atan2(-heading.x, -heading.z)
	add_child(visuals)
	skeleton = Rig.new()
	skeleton.name = "Rig"
	visuals.add_child(skeleton)
	skeleton.build(accent())
	torso_mesh = skeleton.torso
	cape_mesh = skeleton.cloak
	weapon_socket = Node3D.new()
	weapon_socket.position = Vector3(.065, 0, -.015)
	weapon_socket.rotation = Vector3(-.81, .05, -.37)
	skeleton.sword_hand.add_child(weapon_socket)
	shield_socket = Node3D.new()
	shield_socket.position = Vector3(-.11, .157, -.145)
	shield_socket.rotation = Vector3(.10, -.21, -.14)
	skeleton.shield_hand.add_child(shield_socket)
	mount_equipment()
	actions = AnimationPlayer.new()
	add_child(actions)
	var clips := AnimationLibrary.new()
	for title: StringName in HeroMotion.CLIPS:
		var timing: Vector2 = HeroMotion.CLIPS[title]
		add_clip(clips, title, timing.x, timing.y)
	actions.add_animation_library(&"", clips)
	_last_stride_at = position
	_refresh_hero_model()

func add_clip(clips: AnimationLibrary, title: StringName, duration: float, accent: float) -> void:
	var clip := Animation.new()
	clip.length = 3.06 if title == &"carga" else duration
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, NodePath(".:pose_weight"))
	clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	clip.track_insert_key(track, 0.0, 0.0)
	clip.track_insert_key(track, accent, 1.0)
	if title == &"carga":
		clip.track_insert_key(track, 2.90, 1.0)
	elif title == &"oficio":
		clip.track_insert_key(track, .24, .60)
		clip.track_insert_key(track, .48, .32)
		clip.track_insert_key(track, 1.03, .38)
		clip.track_insert_key(track, 1.29, .83)
	clip.track_insert_key(track, clip.length, 0.0)
	clips.add_animation(title, clip)

func imprint(new_kit: int) -> bool:
	if not Profiles.valid_kit(new_kit):
		return false
	if new_kit != kit:
		kit = new_kit
		if visuals != null:
			mount_equipment()
			Kit.paint(torso_mesh, accent())
			Kit.paint(cape_mesh, accent())
			_refresh_hero_model()
	return true

func accent() -> Color:
	return Kit.SAGE if kit == 1 else Kit.AMBER

func set_class_appearance(class_id: String) -> void:
	if visual_class == class_id:
		return
	visual_class = class_id
	_refresh_hero_model()

func _refresh_hero_model() -> void:
	if skeleton == null:
		return
	var family := model_family()
	skeleton.show_legacy_parts(family.is_empty())
	if not family.is_empty():
		HeroAssets.mount(skeleton.visual_slots, family, appearance if not appearance.is_empty() else Appearance.defaults(), weapon_family())
	else:
		HeroAssets.unmount(skeleton.visual_slots)
	HeroAssets.show_tide_charm(skeleton.visual_slots, _show_tide_charm)
	_pendulum = skeleton.visual_slots.carry.get_node_or_null("TrajeDaClasse/Pendente") as Node3D
	var armed: Node3D = skeleton.visual_slots.left_hand if Weapons.base_family(weapon_family()) == "bow" else skeleton.visual_slots.right_hand
	_ranged_motion = armed.get_node_or_null("HeroPiece/Mecanismo") as Weapons.RangedMotion
	_show_equipped_weapons()

func _clear_tool() -> void:
	if is_instance_valid(_held_tool):
		_held_tool.queue_free()
		_held_tool = null
		_show_equipped_weapons()

func _show_equipped_weapons() -> void:
	var advanced_model := visual_class in Appearance.CLASS_MODELS or Weapons.COSTUMES.has(visual_class)
	weapon_socket.visible = not mounted and not advanced_model and not is_instance_valid(_held_tool)
	shield_socket.visible = weapon_socket.visible
	HeroAssets.show_weapons(skeleton.visual_slots, not mounted and advanced_model and not is_instance_valid(_held_tool))

func mount_equipment() -> void:
	if is_instance_valid(weapon):
		weapon_socket.remove_child(weapon)
		weapon.queue_free()
	if is_instance_valid(shield):
		shield_socket.remove_child(shield)
		shield.queue_free()
		shield = null
	weapon = Kit.part(weapon_socket, &"Mallet" if kit == 1 else &"Blade")
	shield = Kit.part(shield_socket, &"Ward" if kit == 1 else &"Kite")
