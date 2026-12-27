extends RefCounted

const HAMMER_BASE = 10
const HAMMER_BONUS = 10
const CELL_BONUS = 10
const COAT_BONUS = 20
const KIT_HEAL = 30
const CAR_HEAL = 20

class ItemEffect:
	var id = ""
	var title = ""
	var desc = ""

	func grant(owner):
		owner.equip_item(id)
		owner.notify("已装备  "+title+"    /    "+desc)

	func modify(_stats):
		pass

	func abilities():
		return []

	func on_equip(_owner):
		pass

	func on_unequip(owner):
		owner.hp = mini(owner.hp, owner.max_hp)


class Boots extends ItemEffect:
	func _init():
		id = "boots"
		title = "检修靴"
		desc = "移动速度提高 30%"

	func modify(stats):
		stats["speed_mult"] *= 1.3


class Hammer extends ItemEffect:
	func _init():
		id = "hammer"
		title = "重型锤头"
		desc = "每段锤击的基础伤害增加 %d 点"%HAMMER_BONUS

	func modify(stats):
		stats["damage"] += HAMMER_BONUS


class Coat extends ItemEffect:
	func _init():
		id = "coat"
		title = "绝缘外套"
		desc = "生命上限增加 %d 点并回满生命"%COAT_BONUS

	func modify(stats):
		stats["max_hp_bonus"] += COAT_BONUS

	func on_equip(owner):
		owner.hp = owner.max_hp


class Knees extends ItemEffect:
	func _init():
		id = "knees"
		title = "弹簧护膝"
		desc = "冲刺冷却缩短一半"

	func modify(stats):
		stats["dash_cd_mult"] *= 0.5


class Grip extends ItemEffect:
	func _init():
		id = "grip"
		title = "伸缩锤柄"
		desc = "攻击半径提升至 4 米"

	func modify(stats):
		stats["reach"] = 4.0


class Battery extends ItemEffect:
	func _init():
		id = "battery"
		title = "储能电池"
		desc = "断电时也能开启任务柜"

	func abilities():
		return ["offline_power"]


# Consumables never enter the gear pool or the carriage exchange.
class Supplies:
	var title: String
	var desc: String
	var kits: int
	var charges: int
	var enhanced:=false

	func _init(medicine, power):
		kits=medicine
		charges=power
		if kits==0:
			title="强击电芯 × %d"%charges
			desc="挥锤首次命中的一段基础伤害 +%d"%CELL_BONUS
		elif charges==0:
			title="急救包 × %d"%kits
			desc="按 H 恢复最多 %d 点生命"%KIT_HEAL
		else:
			title="应急套装"
			if kits>=3:
				title="急救加强套装"
				enhanced=true
			elif charges>4:
				title="加量应急套装"
				enhanced=true
			desc="急救包 × %d  +  强击电芯 × %d"%[kits,charges]

	func grant(owner):
		owner.medkits+=kits
		owner.strikes+=charges
		owner.notify("已收下  "+title+"    /    "+desc)

static func cache_choices(unused, room_seed):
	var first=Supplies.new(1,4) if unused.is_empty() else get_def(unused[posmod(room_seed,unused.size())])
	return [first,Supplies.new(2,0),Supplies.new(0,8)]

# Each station carries one distinct piece of gear for this run.
static func shop_stock(seed_value:int,station:int) -> Array:
	var item=defs()[posmod(seed_value+station,defs().size())]
	return [
		{"item":Supplies.new(1,0),"price":2},
		{"item":Supplies.new(0,5),"price":3},
		{"item":item,"price":6}
	]

static func counter_stock(seed_value:int,station:int,counter:String,dealer:int) -> Array:
	var stock=shop_stock(seed_value,station)
	if counter=="shop":return stock
	# The three counters at one station never sell the same equipment.
	var index=seed_value+station
	if counter=="shop_alt":
		return [{"item":Supplies.new(2,0),"price":3},
			{"item":Supplies.new(0,8),"price":4},
			{"item":defs()[posmod(index+1,defs().size())],"price":6}]
	return [{"item":Supplies.new(1,4),"price":3},
		{"item":Supplies.new(1+dealer,10-4*dealer),"price":5},
		{"item":defs()[posmod(index+2+dealer,defs().size())],"price":5}]

static var _defs = []

static func defs():
	if _defs.is_empty():
		_defs = [Boots.new(), Hammer.new(), Coat.new(), Knees.new(), Grip.new(), Battery.new()]
	return _defs

static func get_def(id):
	for d in defs():
		if d.id == id:
			return d
	return null
