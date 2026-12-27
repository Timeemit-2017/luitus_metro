extends RefCounted

const Items = preload("res://items.gd")

var gear = []
var stats = {}

func _init():
	recalc()

func recalc():
	stats = {"speed_mult": 1.0, "damage": Items.HAMMER_BASE, "reach": 2.75, "dash_cd_mult": 1.0, "max_hp_bonus": 0}
	for id in gear:
		Items.get_def(id).modify(stats)

func equip(id):
	gear.append(id)
	recalc()

func unequip_last():
	var id = gear.pop_back()
	recalc()
	return id

func set_gear(ids):
	gear = ids.duplicate()
	recalc()

func unused_ids():
	var out = []
	for d in Items.defs():
		if not d.id in gear:
			out.append(d.id)
	return out

func can_swap():
	return not gear.is_empty() and gear.size() < Items.defs().size()

func has_ability(ability):
	for id in gear:
		if ability in Items.get_def(id).abilities():
			return true
	return false

func speed(base):
	return base * stats["speed_mult"]

func damage():
	return stats["damage"]

func reach():
	return stats["reach"]

func dash_cooldown(base):
	return base * stats["dash_cd_mult"]

func max_hp_bonus():
	return stats["max_hp_bonus"]
