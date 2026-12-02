extends RefCounted

const Explorer = preload("res://characters/explorer.gd")
const Dummy = preload("res://combat/training_dummy.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Expedition = preload("res://quests/expedition.gd")
const Coast = preload("res://world/cistern.gd")

const DIRECTION_MIN_DOT := 0.40

static func cast_seal(id: int, actor: Explorer, dummy: Dummy, sentinel: Sentinel, expedition: Expedition) -> bool:
	if actor == null or actor.health <= 0 or actor.magic_cooldown > 0.0:
		return false
	var skill := actor.progression.ability("area_seal")
	if skill == null or actor.mana < skill.cost:
		return false
	actor.mana -= skill.cost
	actor.magic_cooldown = skill.cooldown
	if Coast.in_cistern(actor.position):
		expedition.hit(id, actor, skill.reach, skill.damage, false)
	else:
		if actor.position.distance_to(sentinel.position) <= skill.reach:
			sentinel.hurt(skill.damage)
		if dummy.health > 0 and actor.position.distance_to(dummy.position) <= skill.reach:
			dummy.hit(skill.damage)
	return true

static func attack(id: int, actor: Explorer, dummy: Dummy, sentinel: Sentinel, expedition: Expedition) -> bool:
	if actor == null or actor.health <= 0 or actor.attack_cooldown > 0:
		return false
	var skill := actor.progression.ability("basic_attack")
	if skill == null:
		return false
	actor.attack_cooldown = skill.cooldown
	var hit := false
	if Coast.in_cistern(actor.position):
		hit = expedition.hit(id, actor, skill.reach, skill.damage, true)
	else:
		var toward := dummy.position - actor.position
		toward.y = 0
		hit = dummy.health > 0 and toward.length() <= skill.reach and actor.heading.dot(toward.normalized()) >= DIRECTION_MIN_DOT
		if hit:
			dummy.hit(skill.damage)
		else:
			var toward_sentinel := sentinel.position - actor.position
			toward_sentinel.y = 0.0
			if toward_sentinel.length() <= skill.reach and actor.heading.dot(toward_sentinel.normalized()) >= DIRECTION_MIN_DOT:
				hit = sentinel.hurt(skill.damage)
	return hit
