extends RefCounted

const HAMMER_BASE = 10
const HAMMER_BONUS = 10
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
	var coins:=0

	func _init(medicine, power, money:=0):
		kits=medicine
		charges=power
		coins=money
		if coins>0:
			title="零钱袋 × %d"%coins if kits==0 else "救援物资"
			desc="获得 %d 金币"%coins if kits==0 else "急救包 × %d  +  %d 金币"%[kits,coins]
		elif charges>0:
			title="强击电芯 × %d"%charges
			desc="维修锤按 X 强化，增幅命中消耗 1 枚"
		else:
			title="急救包 × %d"%kits
			desc="按 H 恢复最多 %d 点生命"%KIT_HEAL
			enhanced=kits>=3

	func grant(owner):
		owner.medkits+=kits
		owner.strikes+=charges
		owner.coins+=coins
		owner.notify("已收下  "+title+"    /    "+desc)

# Only tunnel caches roll cells. A stable roll per room survives closing and
# reopening the box, changing equipment and entering from the other end.
static func cache_choices(unused:Array, room_seed:int) -> Array:
	var first=Supplies.new(1,0,2) if unused.is_empty() else get_def(unused[posmod(room_seed,unused.size())])
	var rng=RandomNumberGenerator.new()
	rng.seed=("cells/%d"%room_seed).hash()
	var third=Supplies.new(0,8) if rng.randf()<0.5 else Supplies.new(0,0,3)
	return [first,Supplies.new(2,0),third]

static func hall_fallback(i:int) -> Supplies:
	return [Supplies.new(1,0,2),Supplies.new(2,0),Supplies.new(0,0,3)][i]

# Cabinets always have a cell slot. Dealers have a separate supply list.
static func cabinet_stock(seed_value:int,station:int,extra:bool) -> Array:
	var item=defs()[posmod(seed_value+station+int(extra),defs().size())]
	return [
		{"item":Supplies.new(2 if extra else 1,0),"price":3 if extra else 2},
		{"item":Supplies.new(0,8 if extra else 5),"price":4 if extra else 3},
		{"item":item,"price":6}
	]

static func dealer_stock(seed_value:int,station:int,dealer:int) -> Array:
	var item=defs()[posmod(seed_value+station+2+dealer,defs().size())]
	return [
		{"item":Supplies.new(1,0),"price":2},
		{"item":Supplies.new(3,0),"price":5},
		{"item":item,"price":5}
	]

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
